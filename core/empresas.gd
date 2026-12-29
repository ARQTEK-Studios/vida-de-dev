class_name Empresas
extends RefCounted
## Evolução corporativa, Lote 5 (ADR 0032). Cada empresa tem estado próprio em s.empresas,
## evolui sozinha em ciclos diário, semanal, mensal e de sprint, e recebe influência
## limitada do jogador na empresa em que ele trabalha. As identidades são as do Linkadão
## (id_proposto) e, para as empresas antigas das vagas fixas, o nome com prefixo "legado:".
## Nada aqui promove, demite ou cria contrato. Ler a tela não atualiza nada: só
## Simulation.dormir chama novo_dia.

const CAMINHO := "res://data/empresas/empresas_v1.json"
const FLAG := "empresas_v1"
const VERSAO := 1
const INDICADORES: Array[String] = ["saude", "maturidade", "satisfacao", "divida", "clima", "crescimento"]
const PREFIXO_LEGADO := "legado:"

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		_dados = bruto if bruto is Dictionary else {}
	return _dados


static func ativa() -> bool:
	return MotorD20.habilitado(FLAG)


# ---------- Identidade ----------

## Id estável da empresa: o do Linkadão quando ela está no catálogo, senão o nome antigo.
static func id_de(nome: String, empresa_id: String = "") -> String:
	if not empresa_id.is_empty() and not CatalogoLinkadao.empresa(empresa_id).is_empty():
		return empresa_id
	var e := Linkadao.empresa_da_vaga({"empresa": nome})
	if not e.is_empty():
		return str(e["id_proposto"])
	if nome.is_empty():
		return ""
	return PREFIXO_LEGADO + nome


static func id_empregador(s: GameState) -> String:
	if s.emprego.is_empty():
		return ""
	return id_de(str(s.emprego.get("empresa", "")), str(s.emprego.get("empresa_id", "")))


## Todas as empresas que o jogo já conhece, na ordem do catálogo.
static func catalogo() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var setores: Dictionary = dados()["setores"]
	for e in CatalogoLinkadao.empresas():
		lista.append({
			"id": str(e["id_proposto"]), "nome": str(e["nome_ficticio"]), "origem": "linkadao",
			"perfil": str(setores.get(str(e.get("setor", "")), dados()["perfil_padrao"])),
		})
	var legado: Dictionary = dados()["legado"]
	for nome: String in legado:
		lista.append({"id": PREFIXO_LEGADO + nome, "nome": nome, "origem": "legado", "perfil": str(legado[nome])})
	return lista


static func _info(id: String) -> Dictionary:
	for e in catalogo():
		if str(e["id"]) == id:
			return e
	if id.begins_with(PREFIXO_LEGADO):
		return {"id": id, "nome": id.substr(PREFIXO_LEGADO.length()), "origem": "legado", "perfil": str(dados()["perfil_padrao"])}
	return {}


static func perfil(id_perfil: String) -> Dictionary:
	var perfis: Dictionary = dados()["perfis"]
	return perfis.get(id_perfil, perfis[str(dados()["perfil_padrao"])])


# ---------- Sorteio determinístico ----------

## Divisão inteira que trunca para zero, como "/" entre inteiros, sem o aviso do Godot.
static func _div(a: int, b: int) -> int:
	return int(float(a) / float(b))

static func _hash(valor: Variant) -> int:
	return JSON.stringify(valor).sha256_text().substr(0, 8).hex_to_int()


## 0 a 99, sempre o mesmo para a mesma semente, empresa, dia e motivo.
static func _sorteio(s: GameState, partes: Array) -> int:
	var chave: Array = [s.semente]
	chave.append_array(partes)
	return posmod(_hash(chave), 100)


# ---------- Estado ----------

static func _inicial(s: GameState, info: Dictionary) -> Dictionary:
	var p := perfil(str(info["perfil"]))
	var faixas: Dictionary = p["iniciais"]
	var ind := {}
	for k in INDICADORES:
		var f: Array = faixas[k]
		var a := int(f[0])
		var b := int(f[1])
		ind[k] = a + posmod(_hash([s.semente, str(info["id"]), k, "inicial"]), b - a + 1)
	return {
		"id": str(info["id"]), "nome": str(info["nome"]), "perfil": str(info["perfil"]),
		"origem": str(info["origem"]), "ind": ind, "criada_dia": s.dia,
		"ultimo_evento": {}, "historico": [],
		"influencia": {}, "eventos_total": 0,
	}


static func _estado(s: GameState) -> Dictionary:
	if s.empresas.is_empty():
		s.empresas = {
			"versao": VERSAO, "dia": s.dia - 1, "lista": {}, "fila": [], "aplicados": {},
			"economia": {"mes": -1, "fase": 0},
		}
	return s.empresas


static func _garantir(s: GameState, id: String) -> Dictionary:
	var st := _estado(s)
	var lista: Dictionary = st["lista"]
	if not lista.has(id):
		var info := _info(id)
		if info.is_empty():
			return {}
		lista[id] = _inicial(s, info)
	return lista[id]


static func _garantir_todas(s: GameState) -> void:
	for e in catalogo():
		_garantir(s, str(e["id"]))
	var emp := id_empregador(s)
	if not emp.is_empty():
		_garantir(s, emp)


static func _ajustar(c: Dictionary, k: String, delta: int) -> int:
	var ind: Dictionary = c["ind"]
	var antes := int(ind[k])
	ind[k] = clampi(antes + delta, 0, 100)
	return int(ind[k]) - antes


static func _efeitos(c: Dictionary, efeitos: Dictionary) -> Dictionary:
	var feito := {}
	for k: String in efeitos:
		if INDICADORES.has(k):
			var real := _ajustar(c, k, int(efeitos[k]))
			if real != 0:
				feito[k] = real
	return feito


# ---------- Ciclos ----------

## Chamado uma vez por noite, depois de s.dia avançar. Processa cada dia pendente uma única
## vez (o dia processado fica salvo); carregar o save não repete nada.
static func novo_dia(s: GameState) -> Array[String]:
	var saida: Array[String] = []
	if not ativa():
		return saida
	var st := _estado(s)
	_garantir_todas(s)
	var ultimo := int(st["dia"])
	# Se a flag foi ligada no meio do jogo, o passado não é simulado em massa.
	ultimo = maxi(ultimo, s.dia - 1)
	for dia in range(ultimo + 1, s.dia + 1):
		_processar_dia(s, dia)
		st["dia"] = dia
	if not saida.has("empresas_atualizadas"):
		saida.append("empresas_atualizadas")
	return saida


static func _processar_dia(s: GameState, dia: int) -> void:
	var st: Dictionary = s.empresas
	var semanal := dia % 7 == 0
	var mensal := dia % 30 == 0
	if mensal:
		_atualizar_economia(s, dia)
	var emp := id_empregador(s)
	var lista: Dictionary = st["lista"]
	for id: String in lista:
		var c: Dictionary = lista[id]
		var p := perfil(str(c["perfil"]))
		if id == emp:
			_influencia_jogador(s, c, dia)
		_ciclo_diario(s, c, dia)
		if semanal:
			_ciclo_semanal(s, c, p, dia)
		if mensal:
			_ciclo_mensal(s, c, p, dia)
		if dia % int(p.get("sprint_dias", 14)) == 0:
			_ciclo_sprint(s, c, dia)


## Meio da faixa inicial do perfil: é para onde a empresa volta quando nada acontece.
static func _base(p: Dictionary, k: String) -> int:
	var f: Array = p["iniciais"][k]
	return roundi((int(f[0]) + int(f[1])) * 0.5)


## Aproxima o indicador do alvo: um quinto da distância por ciclo, no máximo passo_max.
## Perto do alvo, anda 1 ponto com chance proporcional à distância.
static func _aproximar(s: GameState, c: Dictionary, k: String, alvo: int, dia: int) -> void:
	var m: Dictionary = dados()["motor"]
	var dif := clampi(alvo, 0, 100) - int(c["ind"][k])
	if dif == 0:
		return
	var passo := clampi(roundi(dif * float(m["peso_alvo"])), -int(m["passo_max"]), int(m["passo_max"]))
	if passo == 0 and _sorteio(s, [str(c["id"]), k, dia, "deriva"]) < mini(90, absi(dif) * 20):
		passo = signi(dif)
	_ajustar(c, k, passo)


static func _ciclo_diario(s: GameState, c: Dictionary, dia: int) -> void:
	var ind: Dictionary = c["ind"]
	var alvo := clampi(50 + _div(int(ind["maturidade"]) - int(ind["divida"]), 2) + _div(int(ind["clima"]) - 50, 4), 10, 90)
	var dif := alvo - int(ind["satisfacao"])
	if dif != 0 and _sorteio(s, [str(c["id"]), "satisfacao", dia, "deriva"]) < mini(60, absi(dif) * 4):
		_ajustar(c, "satisfacao", signi(dif))


static func _ciclo_semanal(s: GameState, c: Dictionary, p: Dictionary, dia: int) -> void:
	var ind: Dictionary = c["ind"]
	var fase := int(s.empresas["economia"]["fase"])
	var alvo_div := _base(p, "divida") + _div(50 - int(ind["maturidade"]), 3) + _div(int(ind["crescimento"]) - 50, 4)
	_aproximar(s, c, "divida", alvo_div, dia)
	_aproximar(s, c, "clima", _div(int(ind["saude"]) + int(ind["satisfacao"]) + 100 - int(ind["divida"]), 3), dia)
	var alvo_cresc := _base(p, "crescimento") + _div(int(ind["satisfacao"]) - 50, 2) + fase * int(dados()["motor"]["economia_amplitude"])
	_aproximar(s, c, "crescimento", alvo_cresc, dia)
	var vol := int(p.get("volatilidade", 1))
	var r := _sorteio(s, [str(c["id"]), dia, "crescimento"])
	if r < 20:
		_ajustar(c, "crescimento", -vol)
	elif r >= 80:
		_ajustar(c, "crescimento", vol)
	_eventos(s, c, "semanal", dia)


static func _atualizar_economia(s: GameState, dia: int) -> void:
	var mes := _div(dia, 30)
	var eco: Dictionary = s.empresas["economia"]
	if int(eco["mes"]) == mes:
		return
	eco["mes"] = mes
	eco["fase"] = posmod(_hash([s.semente, "economia", mes]), 3) - 1


static func _ciclo_mensal(s: GameState, c: Dictionary, p: Dictionary, dia: int) -> void:
	var ind: Dictionary = c["ind"]
	var fase := int(s.empresas["economia"]["fase"])
	var amp := int(dados()["motor"]["economia_amplitude"])
	_aproximar(s, c, "saude", _base(p, "saude") + _div(int(ind["crescimento"]) - 50, 2) + _div(int(ind["satisfacao"]) - 50, 4) + fase * amp, dia)
	_aproximar(s, c, "maturidade", _base(p, "maturidade") + _div(int(ind["clima"]) - 50, 4) - _div(int(ind["divida"]) - 50, 5), dia)
	_eventos(s, c, "mensal", dia)


## Entrega simulada dos outros times da empresa. A janela de influência do jogador recomeça.
static func _ciclo_sprint(s: GameState, c: Dictionary, dia: int) -> void:
	if _sorteio(s, [str(c["id"]), dia, "sprint"]) < int(c["ind"]["clima"]):
		_ajustar(c, "divida", -1)
	else:
		_ajustar(c, "divida", 1)
		_ajustar(c, "satisfacao", -1)
	c["influencia"] = {}


# ---------- Eventos corporativos ----------

static func _atende(c: Dictionary, quando: Dictionary) -> bool:
	var ind: Dictionary = c["ind"]
	var minimos: Dictionary = quando.get("min", {})
	for k: String in minimos:
		if int(ind[k]) < int(minimos[k]):
			return false
	var maximos: Dictionary = quando.get("max", {})
	for k: String in maximos:
		if int(ind[k]) > int(maximos[k]):
			return false
	return true


static func disponivel(c: Dictionary, tipo: String, dia: int) -> bool:
	var cfg: Dictionary = dados()["eventos"][tipo]
	if not _atende(c, cfg.get("quando", {})):
		return false
	var ultimo := int((c["ultimo_evento"] as Dictionary).get(tipo, -100000))
	return dia - ultimo >= int(cfg["intervalo"])


## No máximo um evento corporativo por empresa em cada ciclo.
static func _eventos(s: GameState, c: Dictionary, ciclo: String, dia: int) -> void:
	var catalogo_ev: Dictionary = dados()["eventos"]
	for tipo: String in catalogo_ev:
		var cfg: Dictionary = catalogo_ev[tipo]
		if str(cfg["ciclo"]) != ciclo or not disponivel(c, tipo, dia):
			continue
		if _sorteio(s, [str(c["id"]), tipo, dia, "evento"]) >= int(cfg["probabilidade"]):
			continue
		aplicar_evento(s, c, tipo, dia)
		return


## Aplica um evento uma vez. O id é empresa:tipo:dia; repetir a chamada não faz nada.
static func aplicar_evento(s: GameState, c: Dictionary, tipo: String, dia: int) -> Dictionary:
	for h: Dictionary in c["historico"]:
		if str(h["tipo"]) == tipo and int(h["dia"]) == dia:
			return {}
	var cfg: Dictionary = dados()["eventos"][tipo]
	var feito := _efeitos(c, cfg["efeitos"])
	var item := {"empresa": str(c["id"]), "tipo": tipo, "dia": dia, "efeitos": feito}
	_empilhar(c["historico"], item, int(dados()["limites"]["historico"]))
	(c["ultimo_evento"] as Dictionary)[tipo] = dia
	c["eventos_total"] = int(c.get("eventos_total", 0)) + 1
	return detalhar(s, item)


## Nome e frase do evento. A frase sai do id, então não precisa ficar no save.
static func detalhar(s: GameState, item: Dictionary) -> Dictionary:
	var cfg: Dictionary = dados()["eventos"].get(str(item["tipo"]), {})
	var frases: Array = cfg.get("frases", [""])
	var d := item.duplicate(true)
	d["id"] = "%s:%s:%d" % [str(item.get("empresa", "")), str(item["tipo"]), int(item["dia"])]
	d["nome"] = str(cfg.get("nome", ""))
	d["frase"] = str(frases[posmod(_hash([s.semente, str(d["id"]), "frase"]), frases.size())])
	return d


static func _empilhar(lista: Array, item: Dictionary, limite: int) -> void:
	lista.push_front(item)
	while lista.size() > limite:
		lista.pop_back()


# ---------- Influência do jogador ----------

## Registro vindo de outro sistema (fim de sprint, refatoração). A chave é única: registrar
## duas vezes o mesmo fato não muda nada. Aplicado na próxima noite.
static func registrar(s: GameState, tipo: String, chave: String) -> void:
	if not ativa() or s.emprego.is_empty():
		return
	var st := _estado(s)
	var k := "%s|%s" % [tipo, chave]
	if (st["aplicados"] as Dictionary).has(k):
		return
	for f: Dictionary in st["fila"]:
		if str(f["chave"]) == k:
			return
	(st["fila"] as Array).append({"chave": k, "tipo": tipo, "empresa": id_empregador(s), "dia": s.dia})


## Fatos já registrados por Releases e EventosDinamicos, lidos pelo id que cada um já tem.
static func _fatos(s: GameState) -> Array[Dictionary]:
	var fatos: Array[Dictionary] = []
	var e: Dictionary = s.trabalho.get("entregas", {})
	var contrato := str(e.get("contrato_id", s.trabalho.get("vinculo", "")))
	for h: Dictionary in e.get("historico_producao", []):
		var tent := str(h.get("tentativa_id", ""))
		if tent.is_empty():
			continue
		match str(h.get("tipo", "")):
			"deploy":
				if h.has("correcao"):
					continue
				var com_bugs := not (h.get("bugs", []) as Array).is_empty()
				fatos.append({"chave": "deploy|%s:%s" % [contrato, tent], "tipo": "release_com_bugs" if com_bugs else "release_limpa"})
			"rollback":
				fatos.append({"chave": "rollback|%s:%s" % [contrato, tent], "tipo": "rollback"})
	var d: Dictionary = s.trabalho.get("eventos_dinamicos", {})
	var eventos: Dictionary = d.get("eventos", {})
	for id in d.get("ordem", []):
		var ev: Dictionary = eventos.get(id, {})
		if str(ev.get("tipo", "")) != "incidente":
			continue
		var grave := (ev.get("picos", []) as Array).has("P0") or (ev.get("picos", []) as Array).has("P1")
		fatos.append({"chave": "incidente|%s" % str(ev["id"]), "tipo": "incidente_grave" if grave else "incidente_leve"})
		if str(ev.get("estado", "")) == "resolvido":
			fatos.append({"chave": "incidente_resolvido|%s" % str(ev["id"]), "tipo": "incidente_resolvido_grave" if grave else "incidente_resolvido_leve"})
	return fatos


static func _influencia_jogador(s: GameState, c: Dictionary, dia: int) -> void:
	var st: Dictionary = s.empresas
	var aplicados: Dictionary = st["aplicados"]
	var novos: Array[Dictionary] = []
	for f in _fatos(s):
		if not aplicados.has(str(f["chave"])):
			novos.append(f)
	var fila: Array = st["fila"]
	var resto: Array = []
	for f: Dictionary in fila:
		if str(f["empresa"]) == str(c["id"]):
			novos.append(f)
		else:
			resto.append(f)
	st["fila"] = resto
	var regras: Dictionary = dados()["jogador"]
	var limite := int(regras["limite_por_sprint"])
	var janela: Dictionary = c["influencia"]
	for f in novos:
		var chave := str(f["chave"])
		if aplicados.has(chave):
			continue
		aplicados[chave] = dia
		var efeitos: Dictionary = regras.get(str(f["tipo"]), {})
		for k: String in efeitos:
			if not INDICADORES.has(k):
				continue
			var ja := int(janela.get(k, 0))
			var pedido := int(efeitos[k])
			var permitido := clampi(ja + pedido, -limite, limite) - ja
			if permitido != 0:
				janela[k] = ja + _ajustar(c, k, permitido)


# ---------- Leitura (não altera o save) ----------

static func situacao(ind: Dictionary) -> String:
	for regra: Dictionary in dados()["situacoes"]:
		if _atende({"ind": ind}, regra["quando"]):
			return str(regra["texto"])
	return ""


static func texto_economia(fase: int) -> String:
	if fase > 0:
		return "Mercado aquecido"
	if fase < 0:
		return "Mercado em baixa"
	return "Mercado estável"


## Tudo o que a tela da empresa mostra. Sem estado salvo, calcula os valores iniciais
## sem gravar nada.
static func visao(s: GameState, id: String) -> Dictionary:
	var c: Dictionary = {}
	if not s.empresas.is_empty():
		c = (s.empresas.get("lista", {}) as Dictionary).get(id, {})
	if c.is_empty():
		var info := _info(id)
		if info.is_empty():
			return {}
		c = _inicial(s, info)
	var p := perfil(str(c["perfil"]))
	var nomes: Dictionary = dados()["indicadores"]
	var indicadores: Array[Dictionary] = []
	for k in INDICADORES:
		indicadores.append({"id": k, "nome": str(nomes[k]), "valor": int(c["ind"][k]), "inverso": k == "divida"})
	var fase := int(s.empresas.get("economia", {}).get("fase", 0)) if not s.empresas.is_empty() else 0
	var historico: Array[Dictionary] = []
	for h: Dictionary in c["historico"]:
		historico.append(detalhar(s, h))
	return {
		"id": str(c["id"]), "nome": str(c["nome"]), "perfil": str(p["nome"]), "descricao": str(p["descricao"]),
		"indicadores": indicadores, "situacao": situacao(c["ind"]), "economia": texto_economia(fase),
		"historico": historico,
	}


static func indicador(s: GameState, id: String, k: String) -> int:
	var v := visao(s, id)
	for i: Dictionary in v.get("indicadores", []):
		if str(i["id"]) == k:
			return int(i["valor"])
	return -1


## Indicadores derivados, preparados para o Lote 6 (promoções). Nada aqui decide carreira.
static func derivados(s: GameState) -> Dictionary:
	var id := id_empregador(s)
	if id.is_empty() or not ativa():
		return {}
	var v := visao(s, id)
	var ind := {}
	for i: Dictionary in v["indicadores"]:
		ind[str(i["id"])] = int(i["valor"])
	var orcamento := _div(int(ind["saude"]) * 2 + int(ind["crescimento"]), 3)
	var estabilidade := _div(int(ind["maturidade"]) + 100 - int(ind["divida"]), 2)
	var abertura := clampi(orcamento - _div(100 - int(ind["clima"]), 2), 0, 100)
	return {
		"empresa_id": id, "orcamento": orcamento, "estabilidade": estabilidade,
		"pressao_demandas": int(ind["crescimento"]), "abertura_promocao": abertura,
	}


## Peso extra no sorteio de eventos do expediente (Lote 4). Empresa crescendo pede mais ao PO;
## caixa apertado ou dívida alta deixam o ambiente mais frágil. Zero com a flag desligada.
static func ajuste_peso(s: GameState, tipo: String, canal: String) -> int:
	var id := id_empregador(s)
	if id.is_empty() or not ativa() or s.empresas.is_empty():
		return 0
	var c: Dictionary = (s.empresas.get("lista", {}) as Dictionary).get(id, {})
	if c.is_empty():
		return 0
	var ind: Dictionary = c["ind"]
	var extra := 0
	if canal == "po" and int(ind["crescimento"]) >= 70:
		extra += 2
	if tipo in ["ambiente", "integracao"] and (int(ind["saude"]) <= 30 or int(ind["divida"]) >= 75):
		extra += 2
	return extra
