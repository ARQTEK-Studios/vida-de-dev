class_name Promocoes
extends RefCounted
## Promoções V1 (ADR 0037 e 0038). Avaliação com a política de promoção do MotorD20,
## proposta e alteração contratual só após aceite. Dados opcionais em emprego.promocoes.
## A vigência do salário usa o reajuste pendente da Negociação Salarial V1.

const CAMINHO := "res://data/carreira/promocoes_v1.json"
const FLAG := "promocoes_v1"
const CHAVE := "promocoes"

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		if lido is Dictionary:
			_dados = MotorD20._inteiros(lido)
		else:
			push_error("Configuração de promoções ilegível: %s" % CAMINHO)
	return _dados


static func ativa() -> bool:
	return Desempenho.ativo() and MotorD20.habilitado(FLAG)


static func texto(chave: String, v: Dictionary = {}) -> String:
	return str(dados().get("textos", {}).get(chave, chave)).format(v)


static func _cfg(secao: String) -> Dictionary:
	return dados().get(secao, {})


static func _data(dia: int) -> String:
	return Calendario.formatar(dia)


static func estado(s: GameState) -> Dictionary:
	if s == null or s.emprego.is_empty():
		return {}
	var e: Variant = s.emprego.get(CHAVE, {})
	return e if e is Dictionary else {}


static func _garantir(s: GameState) -> Dictionary:
	if estado(s).is_empty():
		s.emprego[CHAVE] = {"total": 0, "historico": [], "carreira": [], "proposta": {}, "convite": {},
			"espontanea_dia": int(s.emprego.get("inicio_dia", s.dia))}
	return s.emprego[CHAVE]


static func historico(s: GameState) -> Array:
	return estado(s).get("historico", [])


static func ultima(s: GameState) -> Dictionary:
	var h := historico(s)
	return h[-1] if not h.is_empty() else {}


static func proposta(s: GameState) -> Dictionary:
	var p: Variant = estado(s).get("proposta", {})
	return p if p is Dictionary else {}


static func convite(s: GameState) -> Dictionary:
	var c: Variant = estado(s).get("convite", {})
	return c if c is Dictionary else {}


static func contrato_id(s: GameState) -> String:
	return NegociacaoSalarial.contrato_id(s)


static func cargo_atual(s: GameState) -> String:
	return str(Carreira.contrato(s, contrato_id(s)).get("cargo_id", ""))


static func transicoes(cargo: String) -> Array[String]:
	var lista: Array[String] = []
	for alvo in _cfg("transicoes").get(cargo, []):
		var id := str(alvo)
		if id != cargo and not CatalogoCargos.cargo(id).is_empty() and not lista.has(id):
			lista.append(id)
	return lista


static func trilha(cargo: String) -> String:
	var t := _cfg("trilhas")
	if (t.get("tecnica", []) as Array).has(cargo) and cargo != "senior":
		return "tecnica"
	if (t.get("lideranca", []) as Array).has(cargo) and cargo != "senior":
		return "lideranca"
	return "base"


static func _sorteio(s: GameState, partes: Array) -> int:
	var b := JSON.stringify([s.semente, partes]).sha256_buffer()
	return (int(b[0]) * 256 + int(b[1])) % 100


# ---------- Oportunidades e requisitos ----------

static func oportunidade(s: GameState, cargo: String) -> Dictionary:
	var cfg := _cfg("oportunidades")
	var ciclo_dias := maxi(1, int(cfg.get("ciclo_dias", 60)))
	var ciclo := floori(float(s.dia - 1) / ciclo_dias)
	var chance := int((cfg.get("chance", {}) as Dictionary).get(cargo, 0))
	var tipo := NegociacaoSalarial.tipo_empresa(s)
	chance += int((cfg.get("por_tipo_empresa", {}) as Dictionary).get(tipo, 0))
	var d := Empresas.derivados(s)
	var restricao := false
	if not d.is_empty():
		var indice := int(d.get("abertura_promocao", 50))
		chance += roundi((indice - 50) * int(cfg.get("peso_abertura", 0)) / 100.0)
		restricao = indice < int(cfg.get("abertura_minima", 0)) or int(d.get("orcamento", 50)) < int(cfg.get("orcamento_minimo", 0))
	chance = clampi(chance, 0, 100)
	var empresa := str(s.emprego.get("empresa_id", s.emprego.get("empresa", "")))
	var aberta := _sorteio(s, ["oportunidade", empresa, cargo, ciclo]) < chance
	return {"aberta": aberta, "chance": chance, "ciclo": ciclo, "ate": (ciclo + 1) * ciclo_dias, "restricao": restricao}


static func faixa_salarial(s: GameState, cargo: String) -> Array[int]:
	var faixa: Array = CatalogoCargos.cargo(cargo).get("salario", [])
	if faixa.size() < 2:
		return []
	var tipo := NegociacaoSalarial.tipo_empresa(s)
	var mult := 1.0
	if not tipo.is_empty():
		mult = float(GeradorVagas.TIPOS[tipo]["salario"])
	var minimo := Catalogo.salario_da_vaga({"salario": snappedf(float(faixa[0]) * mult, 0.01)}, s.regiao_grupo, s.regiao_lugar)
	var maximo := Catalogo.salario_da_vaga({"salario": snappedf(float(faixa[1]) * mult, 0.01)}, s.regiao_grupo, s.regiao_lugar)
	return [minimo, maximo]


## Salário de referência: o atual ou o reajuste pendente, quando maior.
static func salario_base(s: GameState) -> int:
	var atual := int(s.emprego.get("salario", 0))
	var p := NegociacaoSalarial.pendente(s)
	if not p.is_empty() and str(dados().get("conflito_reajuste", "incorporar")) == "incorporar":
		return maxi(atual, int(p["salario"]))
	return atual


static func _vaga(s: GameState, cargo: String) -> Dictionary:
	return Desempenho._vaga(s, cargo)


## Leitura de um cargo pretendido. Não grava nada.
static func avaliar_cargo(s: GameState, cargo: String) -> Dictionary:
	var av := Carreira.avaliar(s, _vaga(s, cargo))
	var des := Desempenho.avaliar(s, cargo)
	var op := oportunidade(s, cargo)
	var req := _cfg("requisitos")
	var faixa := faixa_salarial(s, cargo)
	var bloqueio := ""
	if not bool(av["valida"]) or faixa.is_empty():
		bloqueio = "sem_habilidades"
	elif bool(req.get("exigir_habilidades", true)) and not bool(av["atende_requisitos"]):
		bloqueio = "sem_habilidades"
	elif bool(op["restricao"]):
		bloqueio = "restricao_empresa"
	elif not bool(op["aberta"]):
		bloqueio = "sem_oportunidade"
	elif Desempenho.dias_de_empresa(s) < int(req.get("tempo_minimo_dias", 0)):
		bloqueio = "sem_tempo"
	elif bool(req.get("exigir_aumento", true)) and faixa[1] <= salario_base(s):
		bloqueio = "sem_aumento"
	var valor := int(des.get("valor", 0))
	return {
		"cargo": cargo, "nome": CatalogoCargos.nome_cargo(cargo), "trilha": trilha(cargo),
		"habilidades": av["habilidades"], "atende": bool(av["atende_requisitos"]), "faltas": str(av["faltas"]),
		"oportunidade": op, "desempenho": valor, "chance": int(MotorD20.previa_promocao(valor)["probabilidade"]),
		"elegivel": bloqueio.is_empty(), "bloqueio": bloqueio,
		"responsabilidades": str(av["responsabilidades"]),
	}


static func proxima_disponivel(s: GameState) -> int:
	var u := ultima(s)
	return s.dia if u.is_empty() else int(u["dia"]) + int(dados().get("cooldown_dias", 30))


static func _promocao_pendente(s: GameState) -> Dictionary:
	var p := NegociacaoSalarial.pendente(s)
	return p if p.has("promocao") else {}


static func resumo(s: GameState) -> Dictionary:
	if s == null or s.emprego.is_empty():
		return {"disponivel": false, "motivo": texto("sem_contrato"), "cargos": []}
	var proxima := proxima_disponivel(s)
	var pend := _promocao_pendente(s)
	var motivo := ""
	if not ativa():
		motivo = texto("desligada")
	elif Consequencias.encerrado(s):
		motivo = texto("encerrado")
	elif s.dia < int(s.emprego.get("inicio_dia", 1)):
		motivo = texto("nao_comecou")
	elif int(s.emprego.get("salario", 0)) <= 0:
		motivo = texto("sem_salario")
	elif not proposta(s).is_empty():
		motivo = texto("proposta_aberta")
	elif not pend.is_empty():
		motivo = texto("aguardando_vigencia", {"data": _data(int(pend["vigencia_dia"]))})
	elif s.dia < proxima:
		motivo = texto("cooldown", {"data": _data(proxima)})
	elif str(dados().get("conflito_reajuste", "")) == "bloquear" and not NegociacaoSalarial.pendente(s).is_empty():
		motivo = texto("aguardando_vigencia", {"data": _data(int(NegociacaoSalarial.pendente(s)["vigencia_dia"]))})
	var cargos: Array = []
	for c in transicoes(cargo_atual(s)):
		cargos.append(avaliar_cargo(s, c))
	if motivo.is_empty() and cargos.is_empty():
		motivo = texto("sem_transicao")
	return {"disponivel": motivo.is_empty(), "motivo": motivo, "proxima": proxima, "cargos": cargos,
		"proposta": proposta(s), "convite": convite(s), "ultima": ultima(s)}


# ---------- Salário ----------

static func _arredondar(v: int) -> int:
	var passo := maxi(1, int(_cfg("salario").get("arredondar_centavos", 1)))
	return roundi(float(v) / passo) * passo


static func posicao_na_faixa(s: GameState, desempenho: int, critico: bool, ajuste := 0) -> int:
	var cfg := _cfg("salario")
	var lo := int(cfg.get("posicao_minima", 0))
	var hi := int(cfg.get("posicao_maxima", 50))
	var pos := lo + roundi((hi - lo) * clampi(desempenho, 0, 100) / 100.0)
	if critico:
		pos += int(cfg.get("bonus_critico", 0))
	var orc := NegociacaoSalarial.orcamento(s)
	if orc >= 0:
		for f: Dictionary in cfg.get("ajuste_orcamento", []):
			if orc <= int(f["ate"]):
				pos += int(f["valor"])
				break
	return clampi(pos + ajuste, 0, 100)


static func salario_na_posicao(s: GameState, cargo: String, posicao: int) -> int:
	var faixa := faixa_salarial(s, cargo)
	if faixa.is_empty():
		return 0
	var base := salario_base(s)
	var valor := faixa[0] + roundi((faixa[1] - faixa[0]) * clampi(posicao, 0, 100) / 100.0)
	var piso := roundi(base * (100 + int(_cfg("salario").get("aumento_minimo_percentual", 0))) / 100.0)
	valor = _arredondar(maxi(valor, piso))
	return maxi(base, mini(faixa[1], maxi(faixa[0], valor)))


# ---------- Conversa ----------

static func _id_proximo(s: GameState) -> String:
	return "promocao:%s:%d" % [contrato_id(s), int(estado(s).get("total", 0)) + 1]


static func _escolha(s: GameState, chave: String, lista: Array) -> String:
	if lista.is_empty():
		return ""
	return str(lista[_sorteio(s, [chave]) % lista.size()])


static func _fatos(s: GameState, cargo: String) -> Dictionary:
	var d := Desempenho.estado(s)
	var entregas := 0
	var cumpridas := 0
	var fechadas := 0
	for sp: Dictionary in Desempenho._recentes(d, "ordem_sprints", "sprints", int(Desempenho.dados()["janela_sprints"])):
		entregas += int(sp["entregas"])
		if bool(sp["fechada"]):
			fechadas += 1
			cumpridas += 1 if bool(sp["cumprida"]) else 0
	var dailies := 0
	for x: Dictionary in Desempenho._recentes(d, "ordem_dailies", "dailies", int(Desempenho.dados()["janela_dias"])):
		dailies += 1 if str(x["status"]) == "concluida" else 0
	var ajudas := 0
	for c: Dictionary in d.get("colegas", []):
		ajudas += 1 if int(c["nota"]) > 0 else 0
	var melhor := ""
	var maior := Progressao.MIN_ATRIBUTO
	for h in Progressao.HARD:
		if Progressao.valor(s, str(h)) > maior:
			maior = Progressao.valor(s, str(h))
			melhor = str(Progressao.NOMES[h])
	return {"cargo": CatalogoCargos.nome_cargo(cargo), "entregas": entregas, "sprints": cumpridas,
		"total_sprints": fechadas, "dailies": dailies, "ajudas": ajudas, "habilidade": melhor,
		"dias": Desempenho.dias_de_empresa(s)}


static func _tem_fato(id: String, f: Dictionary) -> bool:
	match id:
		"qualidade":
			return int(f["entregas"]) > 0
		"habilidades":
			return not str(f["habilidade"]).is_empty()
		"sprints":
			return int(f["total_sprints"]) > 0
		"equipe":
			return int(f["dailies"]) + int(f["ajudas"]) > 0
		"tempo":
			return int(f["dias"]) >= 30
	return true


## Três argumentos do histórico, em ordem determinística e sem indicar o melhor.
static func opcoes(s: GameState, cargo: String) -> Array:
	var f := _fatos(s, cargo)
	var chave := _id_proximo(s) + cargo
	var com: Array = []
	var sem: Array = []
	for a: Dictionary in dados().get("argumentos", []):
		var id := str(a["id"])
		var tem := _tem_fato(id, f)
		var item := {"id": id, "texto": str(a["com" if tem else "sem"]).format(f), "ordem": _sorteio(s, [chave, id])}
		(com if tem else sem).append(item)
	var por_ordem := func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["ordem"]) < int(y["ordem"]) if int(x["ordem"]) != int(y["ordem"]) else str(x["id"]) < str(y["id"])
	com.sort_custom(por_ordem)
	sem.sort_custom(por_ordem)
	var lista := (com + sem).slice(0, 3)
	lista.sort_custom(por_ordem)
	for o: Dictionary in lista:
		o.erase("ordem")
	return lista


static func abertura(s: GameState, cargo: String) -> String:
	var c := convite(s)
	var tipo := "espontanea" if str(c.get("cargo", "")) == cargo else "solicitada"
	return str(_cfg("abertura").get(tipo, "")).format({"cargo": CatalogoCargos.nome_cargo(cargo)})


static func _componente(av: Dictionary, id: String) -> int:
	for c: Dictionary in av["componentes"]:
		if str(c["id"]) == id:
			return int(c["valor"])
	return 50


static func _mais_fraco(av: Dictionary) -> String:
	var pior := ""
	var menor := 101
	for c: Dictionary in av["componentes"]:
		if int(c["valor"]) < menor:
			menor = int(c["valor"])
			pior = str(c["id"])
	return pior


static func _fala(s: GameState, id: String, categoria: String, v: Dictionary) -> String:
	return _escolha(s, id + "|" + categoria, _cfg("respostas").get(categoria, [])).format(v)


static func titulo_cargo(s: GameState, cargo: String) -> String:
	var esp := CatalogoCargos.especialidade_da_vaga(_vaga(s, cargo))
	var nome_esp := str(CatalogoCargos.especialidade(esp).get("nome", ""))
	if nome_esp.is_empty() or cargo in ["cto", "engineering_manager"]:
		return CatalogoCargos.nome_cargo(cargo)
	return texto("cargo_titulo", {"cargo": CatalogoCargos.nome_cargo(cargo), "especialidade": nome_esp})


static func _notificar(s: GameState, tipo: String, v: Dictionary) -> void:
	ProcessoSeletivo.enviar_mensagem(s, texto("remetente", {"empresa": str(s.emprego.get("empresa", ""))}),
		texto("msg_%s_assunto" % tipo, v), texto("msg_" + tipo, v),
		{"tipo": "promocao", "contrato": contrato_id(s)})


# ---------- Avaliação ----------

static func avaliar(s: GameState, cargo: String, argumento := "", dado_teste := 0) -> Dictionary:
	var r := resumo(s)
	if not bool(r["disponivel"]):
		return {"ok": false, "motivo": str(r["motivo"]), "repetida": not ultima(s).is_empty(), "resultado": ultima(s)}
	if not transicoes(cargo_atual(s)).has(cargo):
		return {"ok": false, "motivo": texto("cargo_invalido")}
	var ids: Array[String] = []
	for o: Dictionary in opcoes(s, cargo):
		ids.append(str(o["id"]))
	if argumento.is_empty() and not ids.is_empty():
		argumento = ids[0]
	if not ids.has(argumento):
		return {"ok": false, "motivo": texto("resposta_invalida")}
	Banco._garantir_folhas(s)
	Trabalho.preparar(s)
	var alvo := avaliar_cargo(s, cargo)
	var des := Desempenho.avaliar(s, cargo)
	var id := _id_proximo(s)
	var rolagem := MotorD20.registrar_promocao(s, id, int(alvo["desempenho"]), contrato_id(s), dado_teste)
	if not bool(rolagem.get("ok", false)):
		return rolagem
	var t: Dictionary = rolagem["tentativa"]
	var resultado := str(t["resultado"])
	var aprovado := resultado in ["sucesso", "sucesso_critico"]
	var categoria := resultado
	if aprovado and not bool(alvo["elegivel"]):
		categoria = str(alvo["bloqueio"])
	var v := {"cargo": str(alvo["nome"]), "faltas": str(alvo["faltas"])}
	var fala := _fala(s, id, categoria, v)
	if resultado == "falha":
		fala += " " + str(_cfg("justificativas").get(_mais_fraco(des), ""))
	var delta := 0
	if resultado == "falha_critica" and not bool(rolagem.get("repetida", false)):
		delta = int(dados().get("confianca_falha_critica", 0))
		if delta != 0:
			Trabalho._confianca(s, delta)
	var e := _garantir(s)
	var origem := "espontanea" if str(convite(s).get("cargo", "")) == cargo else "solicitada"
	var registro := {
		"id": id, "dia": s.dia, "origem": origem, "cargo_antes": cargo_atual(s), "cargo": cargo,
		"argumento": argumento, "desempenho": int(alvo["desempenho"]), "dado": int(t["dado"]),
		"resultado": resultado, "categoria": categoria, "confianca": delta, "fala": fala.strip_edges(),
		"situacao": "sem_proposta",
	}
	var eventos: Array[String] = ["promocao_avaliada"]
	if aprovado and bool(alvo["elegivel"]):
		var ca := _cfg("argumento")
		var nota_arg := _componente(des, argumento)
		var ajuste := 0
		if nota_arg >= int(ca.get("bom_desde", 101)):
			ajuste = int(ca.get("bom", 0))
		elif nota_arg <= int(ca.get("ruim_ate", -1)):
			ajuste = int(ca.get("ruim", 0))
		var pos := posicao_na_faixa(s, int(alvo["desempenho"]), resultado == "sucesso_critico", ajuste)
		var pend := NegociacaoSalarial.pendente(s)
		var p := {
			"id": id, "dia": s.dia, "prazo_dia": s.dia + int(_cfg("proposta").get("prazo_dias", 5)),
			"cargo_antes": cargo_atual(s), "cargo": cargo, "titulo": titulo_cargo(s, cargo),
			"salario_antes": int(s.emprego["salario"]), "salario_base": salario_base(s),
			"posicao": pos, "salario": salario_na_posicao(s, cargo, pos),
			"responsabilidades": str(alvo["responsabilidades"]), "critico": resultado == "sucesso_critico",
			"desempenho": int(alvo["desempenho"]), "negociada": false,
			"reajuste_incorporado": int(pend.get("salario", 0)),
		}
		e["proposta"] = p
		registro["situacao"] = "proposta"
		registro["salario_proposto"] = int(p["salario"])
		_notificar(s, "proposta", {"cargo": str(p["titulo"]), "data": _data(int(p["prazo_dia"]))})
		eventos.append("mensagem_nova")
	s.d20["tentativas"][id]["mensagem"] = registro["fala"]
	e["convite"] = {}
	e["total"] = int(e.get("total", 0)) + 1
	var h: Array = e["historico"]
	h.append(registro)
	while h.size() > int(dados().get("historico_maximo", 24)):
		h.pop_front()
	return {"ok": true, "repetida": false, "tentativa": t, "resultado": registro, "mensagem": registro["fala"], "eventos": eventos}


# ---------- Proposta ----------

## Vigência calculada no momento da leitura ou do aceite.
static func vigencia(s: GameState) -> Dictionary:
	var mes := NegociacaoSalarial.mes_de_vigencia(s)
	var pend := NegociacaoSalarial.pendente(s)
	if not pend.is_empty():
		mes = maxi(mes, int(pend["mes"]))
	return {"mes": mes, "vigencia_dia": Calendario.inicio_mes(mes), "pagamento_dia": NegociacaoSalarial.primeiro_pagamento(s, mes)}


static func _registro(s: GameState, id: String) -> Dictionary:
	for item: Dictionary in historico(s):
		if str(item.get("id", "")) == id:
			return item
	return {}


static func _proposta_valida(s: GameState, id: String) -> Dictionary:
	var p := proposta(s)
	if not ativa() or p.is_empty() or str(p["id"]) != id or Consequencias.encerrado(s):
		return {}
	if s.dia > int(p["prazo_dia"]):
		return {}
	return p


static func negociar(s: GameState, id: String) -> Dictionary:
	var p := _proposta_valida(s, id)
	if p.is_empty():
		return {"ok": false, "motivo": texto("sem_proposta")}
	if bool(p.get("negociada", false)):
		return {"ok": false, "motivo": texto("ja_negociada"), "repetida": true}
	var cfg := _cfg("negociacao")
	var minimo := int(cfg.get("desempenho_minimo_critico" if bool(p["critico"]) else "desempenho_minimo", 70))
	var orc := NegociacaoSalarial.orcamento(s)
	var aceita := int(p["desempenho"]) >= minimo and (orc < 0 or orc >= int(cfg.get("orcamento_minimo", 0)))
	var antes := int(p["salario"])
	if aceita:
		var pos := clampi(int(p["posicao"]) + int(cfg.get("ganho_posicao", 0)), 0, 100)
		var novo := salario_na_posicao(s, str(p["cargo"]), pos)
		if novo > antes:
			p["posicao"] = pos
			p["salario"] = novo
		else:
			aceita = false
	p["negociada"] = true
	var cat := "negociada" if aceita else "mantida"
	p["negociacao"] = cat
	var reg := _registro(s, id)
	if not reg.is_empty():
		reg["negociacao"] = cat
		reg["salario_proposto"] = int(p["salario"])
	return {"ok": true, "categoria": cat, "proposta": p, "mensagem": _fala(s, id, cat, {}), "eventos": ["promocao_negociada"]}


static func recusar(s: GameState, id: String) -> Dictionary:
	var p := _proposta_valida(s, id)
	if p.is_empty():
		return {"ok": false, "motivo": texto("sem_proposta")}
	var reg := _registro(s, id)
	if not reg.is_empty():
		reg["situacao"] = "recusada"
	estado(s)["proposta"] = {}
	_notificar(s, "recusada", {"cargo": str(p["titulo"])})
	return {"ok": true, "categoria": "recusada", "mensagem": _fala(s, id, "recusada", {}), "eventos": ["promocao_recusada", "mensagem_nova"]}


static func aceitar(s: GameState, id: String) -> Dictionary:
	var p := _proposta_valida(s, id)
	if p.is_empty():
		return {"ok": false, "motivo": texto("sem_proposta")}
	var e := estado(s)
	for c: Dictionary in e["carreira"]:
		if str(c["id"]) == id:
			return {"ok": false, "motivo": texto("sem_proposta"), "repetida": true}
	Banco._garantir_folhas(s)
	var vig := vigencia(s)
	var salario := maxi(int(p["salario"]), salario_base(s))
	var anterior := NegociacaoSalarial.pendente(s)
	if not s.emprego.has(NegociacaoSalarial.CHAVE):
		s.emprego[NegociacaoSalarial.CHAVE] = {"total": 0, "historico": []}
	var ns: Dictionary = s.emprego[NegociacaoSalarial.CHAVE]
	if not anterior.is_empty():
		for item: Dictionary in NegociacaoSalarial.historico(s):
			if str(item.get("id", "")) == str(anterior["id"]):
				item["substituido_por"] = id
	var na_vigencia := bool(_cfg("proposta").get("cargo_na_vigencia", false))
	ns["reajuste_pendente"] = {"id": id, "salario": salario, "mes": int(vig["mes"]),
		"vigencia_dia": int(vig["vigencia_dia"]), "promocao": str(p["cargo"]), "titulo": str(p["titulo"]),
		"aplicar_cargo": na_vigencia}
	var passo := {"id": id, "dia": s.dia, "de": str(p["cargo_antes"]), "para": str(p["cargo"]),
		"titulo_antes": str(s.emprego.get("cargo", "")), "titulo": str(p["titulo"]),
		"salario_antes": int(s.emprego.get("salario", 0)), "salario": salario,
		"vigencia_dia": int(vig["vigencia_dia"]), "aplicado": false}
	(e["carreira"] as Array).append(passo)
	if not na_vigencia:
		_aplicar_cargo(s, str(p["cargo"]), str(p["titulo"]))
	var reg := _registro(s, id)
	if not reg.is_empty():
		reg["situacao"] = "aceita"
		reg["vigencia_dia"] = int(vig["vigencia_dia"])
		reg["pagamento_dia"] = int(vig["pagamento_dia"])
	e["proposta"] = {}
	_notificar(s, "aceita", {"cargo": str(p["titulo"]), "data": _data(int(vig["vigencia_dia"]))})
	return {"ok": true, "categoria": "aceita", "promocao": passo, "mensagem": _fala(s, id, "aceita", {}),
		"eventos": ["promocao_aceita", "mensagem_nova"]}


static func _aplicar_cargo(s: GameState, cargo: String, titulo: String) -> void:
	var e := estado(s)
	if not e.has("titulo_origem"):
		e["titulo_origem"] = str(s.emprego.get("cargo", ""))
		e["nivel_expediente"] = QuadroSprint.nivel_do_emprego(s)
	s.emprego["nivel"] = cargo
	s.emprego["cargo"] = titulo


## Chamado por NegociacaoSalarial.aplicar_vigencia quando o reajuste é de uma promoção.
static func aplicar_vigencia(s: GameState, pend: Dictionary) -> void:
	for c: Dictionary in estado(s).get("carreira", []):
		if str(c["id"]) == str(pend["id"]) and not bool(c.get("aplicado", false)):
			c["aplicado"] = true
			if bool(pend.get("aplicar_cargo", false)):
				_aplicar_cargo(s, str(pend["promocao"]), str(pend["titulo"]))


## Até o sublote 6D, o expediente mantém o nível anterior à primeira promoção.
static func nivel_expediente(s: GameState) -> String:
	if not bool(_cfg("expediente").get("manter_nivel_anterior", true)):
		return ""
	return str(estado(s).get("nivel_expediente", ""))


static func titulo_origem(emprego: Dictionary) -> String:
	var e: Variant = emprego.get(CHAVE, {})
	if e is Dictionary and (e as Dictionary).has("titulo_origem"):
		return str(e["titulo_origem"])
	return str(emprego.get("cargo", ""))


# ---------- Avaliação espontânea e prazos ----------

static func dispensar_convite(s: GameState) -> Dictionary:
	if not ativa() or convite(s).is_empty():
		return {"ok": false, "motivo": texto("sem_convite")}
	estado(s)["convite"] = {}
	return {"ok": true, "categoria": "dispensado", "eventos": ["promocao_convite"]}


static func ao_novo_dia(s: GameState) -> Array[String]:
	var eventos: Array[String] = []
	if not ativa() or s == null or s.emprego.is_empty() or Consequencias.encerrado(s):
		return eventos
	var p := proposta(s)
	if not p.is_empty() and s.dia > int(p["prazo_dia"]):
		var reg := _registro(s, str(p["id"]))
		if not reg.is_empty():
			reg["situacao"] = "expirada"
		estado(s)["proposta"] = {}
		_notificar(s, "expirada", {"cargo": str(p["titulo"])})
		eventos.append("mensagem_nova")
	var c := convite(s)
	if not c.is_empty() and s.dia > int(c["prazo_dia"]):
		estado(s)["convite"] = {}
	var cfg := _cfg("espontanea")
	if not bool(cfg.get("ativa", false)) or not convite(s).is_empty():
		return eventos
	var desde := int(estado(s).get("espontanea_dia", s.emprego.get("inicio_dia", s.dia)))
	if s.dia - desde < int(cfg.get("intervalo_dias", 45)):
		return eventos
	var r := resumo(s)
	if not bool(r["disponivel"]):
		return eventos
	var e := _garantir(s)
	e["espontanea_dia"] = s.dia
	var melhor := {}
	for alvo: Dictionary in r["cargos"]:
		if bool(alvo["elegivel"]) and int(alvo["desempenho"]) >= int(cfg.get("desempenho_minimo", 65)):
			if melhor.is_empty() or int(alvo["desempenho"]) > int(melhor["desempenho"]):
				melhor = alvo
	if melhor.is_empty() or _sorteio(s, ["espontanea", contrato_id(s), s.dia]) >= int(cfg.get("chance", 50)):
		return eventos
	var prazo := s.dia + int(cfg.get("prazo_dias", 3))
	e["convite"] = {"cargo": str(melhor["cargo"]), "dia": s.dia, "prazo_dia": prazo}
	_notificar(s, "convite", {"cargo": str(melhor["nome"]), "data": _data(prazo)})
	eventos.append("promocao_convite")
	if not eventos.has("mensagem_nova"):
		eventos.append("mensagem_nova")
	return eventos


## Preserva o histórico profissional na candidatura de origem.
static func arquivar(s: GameState) -> void:
	var e := estado(s)
	if e.is_empty():
		return
	var c := ProcessoSeletivo.candidatura(s, str(s.emprego.get("candidatura", "")))
	if c.is_empty() or c.has("promocoes"):
		return
	c["promocoes"] = {"carreira": (e.get("carreira", []) as Array).duplicate(true),
		"avaliacoes": int(e.get("total", 0)), "nivel_final": cargo_atual(s),
		"titulo_final": str(s.emprego.get("cargo", ""))}
