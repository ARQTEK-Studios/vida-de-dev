class_name Desempenho
extends RefCounted
## Indicador de desempenho profissional 0–100 por contrato (sublote 6A, ADR 0036).
## Só observa: não concede nem retira XP, confiança, dinheiro ou reputação.
## O histórico mora em emprego.desempenho e cada registro tem chave idempotente.

const ARQUIVO := "res://data/carreira/desempenho_v1.json"
const FLAG := "desempenho_v1"
const COMPONENTES := ["qualidade", "habilidades", "confianca", "sprints", "equipe", "tempo"]

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
		if lido is Dictionary:
			_dados = Releases._inteiros(lido)
		else:
			push_error("Configuração de desempenho ilegível: %s" % ARQUIVO)
	return _dados


static func ativo() -> bool:
	return MotorD20.habilitado(FLAG)


static func texto(id: String) -> String:
	return str(dados()["textos"].get(id, id))


static func _cfg(secao: String) -> Dictionary:
	return dados()[secao]


static func _neutro() -> int:
	return int(dados()["sem_dados"])


static func contrato_id(s: GameState) -> String:
	return NegociacaoSalarial.contrato_id(s)


static func _do_contrato(s: GameState) -> bool:
	return str(s.trabalho.get("vinculo", "")) == str(s.emprego.get("candidatura", "emprego"))


static func _novo(s: GameState) -> Dictionary:
	var d := {
		"versao": 1, "contrato": contrato_id(s), "desde_dia": s.dia,
		"sprints": {}, "ordem_sprints": [], "dailies": {}, "ordem_dailies": [],
		"colegas": [], "extra": {"confianca": 0, "xp": 0, "cards": {}},
	}
	_recuperar(s, d)
	return d


## Estado persistido do contrato atual. Cria e recupera o histórico existente uma vez.
static func garantir(s: GameState) -> Dictionary:
	if not ativo() or s.emprego.is_empty() or not _do_contrato(s):
		return {}
	var d := estado(s)
	if d.is_empty():
		d = _novo(s)
		s.emprego["desempenho"] = d
	return d


static func estado(s: GameState) -> Dictionary:
	var d: Variant = s.emprego.get("desempenho", {})
	if d is Dictionary and not (d as Dictionary).is_empty() and str(d.get("contrato", "")) == contrato_id(s):
		return d
	return {}


static func _sprint(d: Dictionary, numero: int) -> Dictionary:
	var k := str(numero)
	var lista: Dictionary = d["sprints"]
	if not lista.has(k):
		lista[k] = {"numero": numero, "tentativas": 0, "pontos_tentativas": 0, "entregas": 0,
			"bugs": 0, "pontos": 0, "no_prazo": 0, "com_prazo": 0, "fechada": false,
			"cumprida": false, "dia": 0, "recuperada": false, "chaves": {}}
		var ordem: Array = d["ordem_sprints"]
		ordem.append(k)
		while ordem.size() > int(dados()["historico_maximo"]):
			lista.erase(ordem.pop_front())
	return lista[k]


static func _atividade(card: Dictionary) -> bool:
	return str(card.get("tipo", "atividade")) not in ["bug", QuadroSprint.TIPO_DEPLOY]


## Saves anteriores: recupera tentativas da sprint atual e entregas já registradas nas releases.
static func _recuperar(s: GameState, d: Dictionary) -> void:
	if not _do_contrato(s):
		return
	var notas: Dictionary = _cfg("qualidade")["nota_tentativa"]
	var vistos := {}
	var sprint: Dictionary = s.trabalho.get("sprint", {})
	var atual := int(s.trabalho.get("sprint_numero", 0))
	var e: Dictionary = s.trabalho.get("entregas", {})
	for c: Dictionary in sprint.get("tarefas", []):
		if int(c.get("tentativas", 0)) > 0:
			vistos[str(c.get("codigo", ""))] = true
	var por_feature := {}
	for codigo in e.get("bugs", {}):
		var b: Dictionary = e["bugs"][codigo]
		var fid := str(b.get("feature", ""))
		por_feature[fid] = int(por_feature.get(fid, 0)) + int(b.get("quantidade", 0))
	for rid in e.get("ordem", []):
		var r: Dictionary = e["releases"][rid]
		var numero := int(r.get("sprint", 0))
		if numero <= 0 or numero >= atual:
			continue
		for t: Dictionary in r.get("tickets", []):
			var codigo := str(t.get("codigo", ""))
			if vistos.has(codigo):
				continue
			vistos[codigo] = true
			var fid := str(t.get("feature", ""))
			var q := int(por_feature.get(fid, 0))
			por_feature.erase(fid)
			var sp := _sprint(d, numero)
			sp["recuperada"] = true
			sp["entregas"] = int(sp["entregas"]) + 1
			sp["tentativas"] = int(sp["tentativas"]) + 1
			sp["pontos_tentativas"] = int(sp["pontos_tentativas"]) + int(notas["correta" if q == 0 else "parcial"])
			sp["bugs"] = int(sp["bugs"]) + q
			sp["pontos"] = int(sp["pontos"]) + int(t.get("pontos", 0))
	for c: Dictionary in sprint.get("tarefas", []):
		var n := int(c.get("tentativas", 0))
		if n <= 0 or QuadroSprint.eh_deploy(c):
			continue
		var sp := _sprint(d, atual)
		sp["recuperada"] = true
		var bugs := int(c.get("bugs", 0))
		var feita := str(c.get("etapa", "")) == "concluida"
		var erradas := n - (1 if feita else 0)
		var nota := 0
		if feita:
			var parcial := bugs - erradas * QuadroSprint.BUGS_ERRADA > 0
			nota = int(notas["parcial" if parcial else "correta"])
		sp["tentativas"] = int(sp["tentativas"]) + n
		sp["pontos_tentativas"] = int(sp["pontos_tentativas"]) + nota + erradas * int(notas["errada"])
		sp["bugs"] = int(sp["bugs"]) + bugs
		if feita and _atividade(c):
			sp["entregas"] = int(sp["entregas"]) + 1
			sp["pontos"] = int(sp["pontos"]) + int(c.get("pontos", 0))


# ---------- Observação ----------

static func em_extra(s: GameState) -> bool:
	return JornadaFlexivel.em_hora_extra(s)


## Chamado por Trabalho._confianca com a variação efetiva.
static func observar_confianca(s: GameState, delta: int) -> void:
	if delta == 0 or not ativo() or not em_extra(s):
		return
	var d := garantir(s)
	if not d.is_empty():
		d["extra"]["confianca"] = int(d["extra"]["confianca"]) + delta


static func observar_xp(s: GameState, xp: int) -> void:
	if xp <= 0 or not ativo() or not em_extra(s):
		return
	var d := garantir(s)
	if not d.is_empty():
		d["extra"]["xp"] = int(d["extra"]["xp"]) + xp


static func registrar_tentativa(s: GameState, card: Dictionary, resposta: String, r: Dictionary) -> void:
	var d := garantir(s)
	if d.is_empty():
		return
	var sprint: Dictionary = s.trabalho["sprint"]
	var codigo := str(card.get("codigo", card.get("id", "")))
	var concluiu := bool(r.get("concluiu", false))
	if em_extra(s):
		var cards: Dictionary = d["extra"]["cards"]
		if concluiu:
			cards[codigo] = int(s.trabalho.get("sprint_numero", 0))
		var bug_id := int(r.get("bug_card", -1))
		if bug_id >= 0 and bug_id < (sprint["tarefas"] as Array).size():
			cards[str(sprint["tarefas"][bug_id].get("codigo", ""))] = int(s.trabalho.get("sprint_numero", 0))
		while cards.size() > int(dados()["extra_maximo"]):
			cards.erase(cards.keys()[0])
		return
	if QuadroSprint.eh_deploy(card):
		return
	var sp := _sprint(d, int(s.trabalho.get("sprint_numero", 0)))
	var chave := "%s:%d" % [codigo, int(card.get("tentativas", 0))]
	if (sp["chaves"] as Dictionary).has(chave):
		return
	sp["chaves"][chave] = true
	var notas: Dictionary = _cfg("qualidade")["nota_tentativa"]
	sp["tentativas"] = int(sp["tentativas"]) + 1
	sp["pontos_tentativas"] = int(sp["pontos_tentativas"]) + int(notas.get(resposta, 0))
	sp["bugs"] = int(sp["bugs"]) + int(r.get("bugs", 0))
	if concluiu and _atividade(card):
		sp["entregas"] = int(sp["entregas"]) + 1
		sp["pontos"] = int(sp["pontos"]) + int(card.get("pontos", 0))
		var f := QuadroSprint.feature(sprint, str(card.get("feature", "")))
		if f.has("prazo_dia"):
			sp["com_prazo"] = int(sp["com_prazo"]) + 1
			if s.dia <= int(f["prazo_dia"]):
				sp["no_prazo"] = int(sp["no_prazo"]) + 1


static func registrar_daily(s: GameState, valor: int) -> void:
	if not ativo() or em_extra(s):
		return
	var d := garantir(s)
	if not d.is_empty():
		_daily(d, s.dia, "concluida", valor == 2)


static func registrar_colega(s: GameState, valor: int) -> void:
	if not ativo() or em_extra(s):
		return
	var d := garantir(s)
	if d.is_empty():
		return
	var notas: Array = _cfg("equipe")["nota_colega"]
	_colega(d, "interrupcao:%d" % s.dia, int(notas[clampi(valor, 0, notas.size() - 1)]))


static func registrar_justificativa(s: GameState, valor: int) -> void:
	if valor != 2 or not ativo() or em_extra(s):
		return
	var d := garantir(s)
	if not d.is_empty():
		_colega(d, "justificativa:%d" % s.dia, int(_cfg("equipe")["nota_justificativa_culpa"]))


static func _colega(d: Dictionary, chave: String, nota: int) -> void:
	var lista: Array = d["colegas"]
	for c: Dictionary in lista:
		if str(c["chave"]) == chave:
			return
	lista.append({"chave": chave, "nota": nota})
	while lista.size() > int(dados()["historico_maximo"]):
		lista.pop_front()


static func _daily(d: Dictionary, dia: int, status: String, conflito := false) -> void:
	var k := str(dia)
	var lista: Dictionary = d["dailies"]
	if lista.has(k):
		return
	var cfg := _cfg("equipe")
	var nota := int(cfg["nota_daily_conflito"]) if conflito else int(cfg["nota_daily"].get(status, 0))
	lista[k] = {"status": status, "nota": nota}
	var ordem: Array = d["ordem_dailies"]
	ordem.append(k)
	while ordem.size() > int(dados()["historico_maximo"]):
		lista.erase(ordem.pop_front())


## Fechamento do dia: registra a participação na daily daquele dia.
static func registrar_dia(s: GameState, j: Dictionary) -> void:
	if not ativo():
		return
	var status := str((j.get("agenda_daily", {}) as Dictionary).get("status", ""))
	if status in ["concluida", "recusada", "faltou"]:
		var d := garantir(s)
		if not d.is_empty():
			_daily(d, int(j.get("dia", s.dia)), status)


## Fechamento da sprint. Atividades concluídas em hora extra ficam fora da nota.
static func registrar_sprint(s: GameState, sprint: Dictionary, cumprida: bool, confianca_antes: int) -> void:
	var d := garantir(s)
	if d.is_empty():
		return
	var sp := _sprint(d, int(s.trabalho.get("sprint_numero", sprint.get("numero", 0))))
	if bool(sp["fechada"]):
		return
	var cards_extra: Dictionary = d["extra"]["cards"]
	var fora := 0
	for c: Dictionary in sprint.get("tarefas", []):
		if not _atividade(c):
			continue
		var feita := str(c.get("etapa", "")) == "concluida"
		var extra := feita and cards_extra.has(str(c.get("codigo", "")))
		if extra:
			fora += 1
		# Pendências e entregas em hora extra contam como prazo perdido.
		if (not feita or extra) and QuadroSprint.feature(sprint, str(c.get("feature", ""))).has("prazo_dia"):
			sp["com_prazo"] = int(sp["com_prazo"]) + 1
	var meta := cumprida and fora == 0
	if cumprida and not meta:
		var ganho := int(s.trabalho.get("confianca", 60)) - confianca_antes
		var sem_extra := maxi(0, confianca_antes - 8) - confianca_antes
		d["extra"]["confianca"] = int(d["extra"]["confianca"]) + ganho - sem_extra
	sp["fechada"] = true
	sp["cumprida"] = meta
	sp["dia"] = s.dia


## Guarda a última avaliação na candidatura de origem ao encerrar o contrato.
static func arquivar(s: GameState) -> void:
	if not ativo() or estado(s).is_empty():
		return
	var c := ProcessoSeletivo.candidatura(s, str(s.emprego.get("candidatura", "")))
	if c.is_empty() or c.has("desempenho_final"):
		return
	var a := avaliar(s)
	c["desempenho_final"] = {"valor": int(a["valor"]), "dia": s.dia, "dias": int(a["dias"])}


# ---------- Cálculo ----------

static func _recentes(d: Dictionary, ordem: String, mapa: String, n: int, filtro := Callable()) -> Array:
	var saida: Array = []
	var chaves: Array = d.get(ordem, [])
	for i in range(chaves.size() - 1, -1, -1):
		var item: Dictionary = d[mapa][chaves[i]]
		if filtro.is_valid() and not filtro.call(item):
			continue
		saida.append(item)
		if saida.size() >= n:
			break
	return saida


static func _media(partes: Array) -> int:
	var soma := 0
	var peso := 0
	for p: Array in partes:
		soma += int(p[0]) * int(p[1])
		peso += int(p[1])
	return _neutro() if peso <= 0 else clampi(roundi(float(soma) / peso), 0, 100)


static func _pct(a: int, b: int) -> int:
	return clampi(roundi(100.0 * a / b), 0, 100) if b > 0 else 0


static func _media_simples(soma: int, n: int) -> int:
	return clampi(roundi(float(soma) / n), 0, 100) if n > 0 else _neutro()


static func _ultimos(lista: Array, n: int) -> Array:
	return lista.slice(maxi(0, lista.size() - n))


static func _release_extra(r: Dictionary, cards: Dictionary) -> bool:
	if cards.is_empty():
		return false
	for t: Dictionary in r.get("tickets", []):
		if cards.has(str(t.get("codigo", ""))):
			return true
	for c in r.get("correcoes", []):
		if cards.has(str(c)):
			return true
	return false


static func _decisoes(s: GameState) -> Array:
	var lista: Array = []
	var ev := EventosDinamicos.estado(s)
	for id in ev.get("ordem", []):
		var x: Dictionary = ev["eventos"][id]
		if str(x.get("tipo", "")) == "incidente" or str(x.get("decisao", "")).is_empty():
			continue
		lista.append(x)
	return _ultimos(lista, int(dados()["janela_eventos"]))


static func _qualidade(s: GameState, d: Dictionary) -> Dictionary:
	var cfg := _cfg("qualidade")
	var pesos: Dictionary = cfg["pesos"]
	var tent := 0
	var soma := 0
	var entregas := 0
	var bugs := 0
	var pontos := 0
	for sp: Dictionary in _recentes(d, "ordem_sprints", "sprints", int(dados()["janela_sprints"]), func(x): return int(x["tentativas"]) > 0):
		tent += int(sp["tentativas"])
		soma += int(sp["pontos_tentativas"])
		entregas += int(sp["entregas"])
		bugs += int(sp["bugs"])
		pontos += int(sp["pontos"])
	var partes: Array = []
	if tent > 0:
		partes.append([_media_simples(soma, tent), int(pesos["entregas"])])
		var taxa := roundi(100.0 * bugs / maxi(1, pontos))
		partes.append([maxi(0, 100 - taxa * int(cfg["penalidade_por_bug_percentual"])), int(pesos["retrabalho"])])

	var cards: Dictionary = d["extra"]["cards"]
	var deploys := 0
	var nota_deploy := 0
	var e := Releases.estado_entrega(s)
	for rid in _ultimos(e.get("ordem", []), int(dados()["janela_sprints"])):
		var r: Dictionary = e["releases"][rid]
		if _release_extra(r, cards):
			continue
		for t: Dictionary in r.get("tentativas", []):
			if str(t.get("tipo", "")) == "deploy" and bool(t.get("concluida", false)):
				deploys += 1
				nota_deploy += int(cfg["nota_deploy"].get(str(t.get("resultado", "")), 0))
	var ev := EventosDinamicos.estado(s)
	var incidentes_lista: Array = []
	for id in ev.get("ordem", []):
		var x: Dictionary = ev["eventos"][id]
		if str(x.get("tipo", "")) == "incidente":
			incidentes_lista.append(x)
	var incidentes := 0
	var penal := 0
	for x: Dictionary in _ultimos(incidentes_lista, int(dados()["janela_eventos"])):
		incidentes += 1
		var sev := str(x.get("severidade", "P3"))
		for p in x.get("picos", []):
			sev = str(p) if str(p) < sev else sev
		var valor := int(cfg["penalidade_incidente"].get(sev, 0))
		if str(x.get("estado", "")) == "resolvido" and not cards.has(str(x.get("bug", ""))):
			valor = int(valor * (100 - int(cfg["recuperacao_incidente_resolvido"])) / 100.0)
		penal += valor
	if deploys > 0 or incidentes > 0:
		var base := _media_simples(nota_deploy, deploys) if deploys > 0 else 100
		partes.append([maxi(0, base - penal), int(pesos["producao"])])

	var dc: Dictionary = cfg["decisao"]
	var decisoes := _decisoes(s)
	var soma_dec := 0
	for x: Dictionary in decisoes:
		var escolha := str(x["decisao"])
		if (dc["risco_opcoes"] as Array).has(escolha):
			soma_dec += int(dc["risco"])
			continue
		var op := EventosDinamicos._opcao(str(x["tipo"]), escolha)
		var prop: Dictionary = op.get("proposta", {})
		var saldo := int(prop.get("reputacao", 0)) + int(prop.get("confianca", 0))
		soma_dec += clampi(int(dc["base"]) + saldo * int(dc["por_ponto"]), 0, 100)
	if not decisoes.is_empty():
		partes.append([_media_simples(soma_dec, decisoes.size()), int(pesos["decisoes"])])
	if partes.is_empty():
		return {"valor": _neutro(), "sem_dados": true, "detalhe": texto("sem_dados")}
	return {"valor": _media(partes), "sem_dados": false,
		"detalhe": texto("detalhe_qualidade") % [entregas, bugs, deploys, incidentes, decisoes.size()]}


static func _vaga(s: GameState, cargo: String) -> Dictionary:
	var c := Carreira.contrato(s, contrato_id(s))
	var vaga := {"nivel": cargo, "stack": str(c.get("especialidade", s.emprego.get("stack", ""))),
		"cargo": Promocoes.titulo_origem(s.emprego), "empresa": str(s.emprego.get("empresa", ""))}
	if s.emprego.has("empresa_id"):
		vaga["empresa_id"] = s.emprego["empresa_id"]
	return vaga


static func _habilidades(s: GameState, d: Dictionary, cargo: String) -> Dictionary:
	var av := Carreira.avaliar(s, _vaga(s, cargo))
	if not bool(av["valida"]):
		return {"valor": _neutro(), "sem_dados": true, "detalhe": texto("sem_dados"), "habilidades": []}
	var valor := int(av["compatibilidade"])
	var xp_extra := int(d["extra"].get("xp", 0))
	if xp_extra > 0:
		var xp := int(s.progressao.get("xp", 0))
		var niveis := Progressao.nivel_por_xp(xp) - Progressao.nivel_por_xp(maxi(0, xp - xp_extra))
		var pontos_extra := niveis * (Progressao.PONTOS_TECNICOS_POR_LEVEL + Progressao.PONTOS_LIVRES_POR_LEVEL)
		var nao_usados := Progressao.saldo(s, Progressao.POOL_TECNICOS) + Progressao.saldo(s, Progressao.POOL_LIVRES)
		var desconto := maxi(0, pontos_extra - nao_usados)
		if desconto > 0:
			var coberto := 0
			var exigido := 0
			for h: Dictionary in av["habilidades"]:
				coberto += maxi(0, mini(int(h["atual"]), int(h["exigido"])) - Progressao.MIN_ATRIBUTO)
				exigido += maxi(0, int(h["exigido"]) - Progressao.MIN_ATRIBUTO)
			if exigido > 0:
				valor = mini(valor, clampi(floori(100.0 * maxi(0, coberto - desconto) / exigido), 0, 100))
	return {"valor": valor, "sem_dados": false, "habilidades": av["habilidades"],
		"detalhe": texto("detalhe_habilidades") % [int(av["atendidas"]), (av["habilidades"] as Array).size(), str(av["cargo_nome"])]}


static func _confianca(s: GameState, d: Dictionary) -> Dictionary:
	var base := int(s.trabalho.get("confianca", 60)) if _do_contrato(s) else 60
	return {"valor": clampi(base - int(d["extra"].get("confianca", 0)), 0, 100), "sem_dados": false,
		"detalhe": texto("detalhe_confianca")}


static func _sprints(d: Dictionary) -> Dictionary:
	var pesos: Dictionary = _cfg("sprints")["pesos"]
	var lista := _recentes(d, "ordem_sprints", "sprints", int(dados()["janela_sprints"]), func(x): return bool(x["fechada"]))
	if lista.is_empty():
		return {"valor": _neutro(), "sem_dados": true, "detalhe": texto("sem_dados")}
	var cumpridas := 0
	var no_prazo := 0
	var com_prazo := 0
	for sp: Dictionary in lista:
		cumpridas += 1 if bool(sp["cumprida"]) else 0
		no_prazo += int(sp["no_prazo"])
		com_prazo += int(sp["com_prazo"])
	var partes: Array = [[_pct(cumpridas, lista.size()), int(pesos["meta"])]]
	if com_prazo > 0:
		partes.append([_pct(no_prazo, com_prazo), int(pesos["prazo"])])
	return {"valor": _media(partes), "sem_dados": false,
		"detalhe": texto("detalhe_sprints") % [cumpridas, lista.size(), no_prazo, com_prazo]}


static func _equipe(s: GameState, d: Dictionary) -> Dictionary:
	var cfg := _cfg("equipe")
	var pesos: Dictionary = cfg["pesos"]
	var partes: Array = []
	var dailies := _recentes(d, "ordem_dailies", "dailies", int(dados()["janela_dias"]))
	var presentes := 0
	var soma_d := 0
	for x: Dictionary in dailies:
		soma_d += int(x["nota"])
		presentes += 1 if str(x["status"]) == "concluida" else 0
	if not dailies.is_empty():
		partes.append([_media_simples(soma_d, dailies.size()), int(pesos["reunioes"])])
	var colegas := _ultimos(d.get("colegas", []), int(dados()["janela_dias"]))
	var ajudas := 0
	var soma_c := 0
	for c: Dictionary in colegas:
		soma_c += int(c["nota"])
		ajudas += 1 if int(c["nota"]) > 0 else 0
	if not colegas.is_empty():
		partes.append([_media_simples(soma_c, colegas.size()), int(pesos["colegas"])])
	var colab: Array = cfg["eventos_colaboracao"]
	var risco: Array = _cfg("qualidade")["decisao"]["risco_opcoes"]
	var notas: Dictionary = cfg["nota_evento"]
	var colaboracoes := 0
	var oportunidades := 0
	var soma_e := 0
	for x: Dictionary in _decisoes(s):
		var opcoes: Array = (EventosDinamicos.dados()["eventos"].get(str(x["tipo"]), {}) as Dictionary).get("opcoes", [])
		var tem := false
		for o: Dictionary in opcoes:
			tem = tem or colab.has(str(o.get("id", "")))
		if not tem:
			continue
		oportunidades += 1
		var escolha := str(x["decisao"])
		if colab.has(escolha):
			colaboracoes += 1
			soma_e += int(notas["colaborou"])
		elif risco.has(escolha):
			soma_e += int(notas["risco"])
		else:
			soma_e += int(notas["outra"])
	if oportunidades > 0:
		partes.append([_media_simples(soma_e, oportunidades), int(pesos["eventos"])])
	if partes.is_empty():
		return {"valor": _neutro(), "sem_dados": true, "detalhe": texto("sem_dados")}
	return {"valor": _media(partes), "sem_dados": false,
		"detalhe": texto("detalhe_equipe") % [presentes, dailies.size(), ajudas, colegas.size(), colaboracoes]}


static func dias_de_empresa(s: GameState) -> int:
	return maxi(0, s.dia - int(s.emprego.get("inicio_dia", s.dia)))


static func _tempo(s: GameState) -> Dictionary:
	var teto := int(_cfg("tempo")["dias_para_100"])
	var dias := dias_de_empresa(s)
	return {"valor": _pct(dias, teto), "sem_dados": false, "detalhe": texto("detalhe_tempo") % [dias, teto]}


static func faixa(valor: int) -> String:
	for f: Dictionary in dados()["faixas"]:
		if valor >= int(f["minimo"]):
			return str(f["nome"])
	return ""


## Avaliação somente leitura. cargo_pretendido vazio usa o cargo atual.
static func avaliar(s: GameState, cargo_pretendido := "") -> Dictionary:
	if s == null or s.emprego.is_empty():
		return {"disponivel": false, "valor": 0, "componentes": [], "motivo": "sem_contrato"}
	if not cargo_pretendido.is_empty() and CatalogoCargos.cargo(cargo_pretendido).is_empty():
		return {"disponivel": false, "valor": 0, "componentes": [], "motivo": "cargo_invalido"}
	var d := estado(s)
	if d.is_empty():
		d = _novo(s)
	var c := Carreira.contrato(s, contrato_id(s))
	var atual := str(c.get("cargo_id", ""))
	var alvo := cargo_pretendido if not cargo_pretendido.is_empty() else atual
	var proprio := _do_contrato(s)
	var vazio := {"valor": _neutro(), "sem_dados": true, "detalhe": texto("sem_dados")}
	var partes := {
		"qualidade": _qualidade(s, d) if proprio else vazio.duplicate(),
		"habilidades": _habilidades(s, d, alvo),
		"confianca": _confianca(s, d),
		"sprints": _sprints(d),
		"equipe": _equipe(s, d) if proprio else vazio.duplicate(),
		"tempo": _tempo(s),
	}
	var componentes: Array = []
	var soma := 0
	var total_peso := 0
	for id: String in COMPONENTES:
		var p: Dictionary = partes[id]
		var peso := int(dados()["pesos"][id])
		p["id"] = id
		p["nome"] = texto(id)
		p["peso"] = peso
		p["contribuicao"] = roundi(int(p["valor"]) * peso / 100.0)
		componentes.append(p)
		soma += int(p["valor"]) * peso
		total_peso += peso
	var valor := clampi(roundi(float(soma) / maxi(1, total_peso)), 0, 100)
	var fechadas := _recentes(d, "ordem_sprints", "sprints", 1, func(x): return bool(x["fechada"]))
	var ultima := {}
	if not fechadas.is_empty():
		ultima = {"numero": int(fechadas[0]["numero"]), "cumprida": bool(fechadas[0]["cumprida"])}
	return {
		"disponivel": true, "contrato": contrato_id(s), "valor": valor, "faixa": faixa(valor),
		"cargo_id": atual, "cargo": str(s.emprego.get("cargo", "")) if not str(s.emprego.get("cargo", "")).is_empty() else str(c.get("cargo_nome", "")),
		"cargo_nome": str(c.get("cargo_nome", "")),
		"cargo_pretendido": alvo, "salario": int(s.emprego.get("salario", 0)),
		"dias": dias_de_empresa(s), "componentes": componentes, "ultima_sprint": ultima,
	}
