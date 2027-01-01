class_name EventosEquipe
extends RefCounted
## Eventos de gestão de pessoas (sublote 6E, ADR 0041), executados pelo motor de eventos dinâmicos.


static func catalogo() -> Dictionary:
	return Equipe.dados()["eventos"]


static func eh(tipo: String) -> bool:
	return tipo.begins_with("equipe_") and catalogo().has(tipo)


static func _card_de(s: GameState, m: Dictionary) -> Dictionary:
	for codigo in m["atividades"]:
		var c := Equipe.card_por_codigo(EquipeExpediente.cards(s), str(codigo))
		if not c.is_empty():
			return c
	return {}


## Integrante que motiva o evento, ou vazio.
static func alvo(s: GameState, tipo: String) -> Dictionary:
	if not EquipeExpediente.ativa(s):
		return {}
	var e := EquipeExpediente.estado(s)
	var membros: Array = e.get("membros", [])
	var cfg := Equipe.cfg("eventos_cfg")
	var lista := EquipeExpediente.cards(s)
	for m: Dictionary in membros:
		var c := _card_de(s, m)
		var t: Dictionary = m["totais"]
		match tipo:
			"equipe_ajuda":
				if not c.is_empty() and not bool(c.get("mentoria", false)) and (Equipe.falta_senioridade(m, c) > 0 \
						or not Equipe.compativel(m, c) or int(t["falhas"]) >= int(cfg["ajuda_falhas"])):
					return m
			"equipe_sobrecarga":
				if not c.is_empty() and (bool(m["sobrecarregado"]) or int(m["energia"]) <= int(cfg["sobrecarga_energia"]) \
						or int(m["estresse"]) >= int(cfg["sobrecarga_estresse"])):
					return m
			"equipe_conflito":
				if membros.size() > 1 and int(m["humor"]) <= int(cfg["conflito_humor"]):
					return m
			"equipe_revisao":
				for codigo in m["atividades"]:
					if Equipe.card_por_codigo(lista, str(codigo)).has("revisao_pendente"):
						return m
			"equipe_aumento":
				if int(t["entregas"]) >= int(cfg["aumento_entregas"]):
					return m
			"equipe_promocao":
				if int(t["entregas"]) >= int(cfg["promocao_entregas"]) and not _proximo_cargo(m).is_empty():
					return m
			"equipe_atraso":
				for codigo in m["atividades"]:
					var x := Equipe.card_por_codigo(lista, str(codigo))
					if x.is_empty():
						continue
					var f := QuadroSprint.feature(s.trabalho["sprint"], str(x.get("feature", "")))
					if bool(x.get("atrasada", false)) or x.has("impedimento") or (f.has("prazo_dia") and s.dia > int(f["prazo_dia"])):
						return m
			"equipe_retencao":
				if int(m["satisfacao"]) <= int(cfg["retencao_satisfacao"]):
					return m
	return {}


static func disponivel(s: GameState, tipo: String) -> bool:
	return EquipeExpediente.ativa(s) and Responsabilidades.permitido(s, str(catalogo()[tipo]["permissao"])) \
		and not alvo(s, tipo).is_empty()


static func contexto(s: GameState, tipo: String, c: Dictionary) -> void:
	var e := EquipeExpediente.estado(s)
	var m := alvo(s, tipo)
	var lista := EquipeExpediente.cards(s)
	var card := _card_de(s, m)
	for codigo in m["atividades"]:
		var x := Equipe.card_por_codigo(lista, str(codigo))
		if (tipo == "equipe_revisao" and x.has("revisao_pendente")) or (tipo == "equipe_atraso" and (bool(x.get("atrasada", false)) or x.has("impedimento"))):
			card = x
			break
	var outro: Dictionary = {}
	for x: Dictionary in e["membros"]:
		if str(x["id"]) != str(m["id"]):
			outro = x
			break
	c.merge({"membro_id": str(m["id"]), "membro": str(m["nome"]), "card": str(card.get("codigo", "")),
		"carga": int(Equipe.carga(m, lista)["pontos"]), "energia": int(m["energia"]),
		"outro_id": str(outro.get("id", "")), "outro": str(outro.get("nome", ""))}, true)


static func membro(s: GameState, ev: Dictionary) -> Dictionary:
	return Equipe.membro(EquipeExpediente.estado(s), str(ev["contexto"].get("membro_id", "")))


static func motivo(s: GameState, ev: Dictionary, op: Dictionary) -> String:
	if not EquipeExpediente.ativa(s):
		return Equipe.texto("sem_equipe")
	if membro(s, ev).is_empty():
		return Equipe.texto("membro_invalido")
	var sem := Responsabilidades.motivo(s, str(op["permissao"]))
	if not sem.is_empty():
		return sem
	var c := Equipe.card_por_codigo(EquipeExpediente.cards(s), str(ev["contexto"].get("card", "")))
	match str(op.get("acao", "")):
		"revisar":
			if not c.has("revisao_pendente"):
				return Equipe.texto("sem_revisao")
		"mentoria", "destravar", "devolver", "parear":
			if str(c.get("responsavel", "")) != str(ev["contexto"]["membro_id"]):
				return Equipe.texto("card_invalido")
	return ""


static func custo(ev: Dictionary, escolha: String) -> int:
	for op: Dictionary in catalogo().get(str(ev["tipo"]), {}).get("opcoes", []):
		if str(op["id"]) == escolha:
			return EquipeExpediente.custo(str(op["custo"]))
	return 0


static func previa(s: GameState, ev: Dictionary) -> Dictionary:
	var m := membro(s, ev)
	var extras: Array = []
	var confianca := int(m.get("confianca", 50))
	if confianca >= 70:
		extras.append({"nome": Equipe.ui("confianca"), "valor": 2})
	elif confianca < 35:
		extras.append({"nome": Equipe.ui("confianca"), "valor": -2})
	return RpgSocial.previa(s, "conversa", extras)


## Rolagem social registrada no evento antes de o tempo passar.
static func rolar(s: GameState, ev: Dictionary, op: Dictionary, dado_teste := 0) -> void:
	if not bool(op.get("social", false)) or ev.has("social"):
		return
	var id := "evento:%s:%s" % [str(ev["id"]), str(op["id"])]
	var pv := previa(s, ev)
	if RpgSocial.ativa():
		var r := RpgSocial.rolar(s, id, "conversa", (pv["modificadores"] as Array).filter(func(x): return str(x["nome"]) == Equipe.ui("confianca")), dado_teste)
		if bool(r.get("ok", false)):
			ev["social"] = r["tentativa"]
			return
	var dado := dado_teste if dado_teste > 0 else MotorD20.sortear(s.semente, id)
	var reg := pv.duplicate(true)
	reg.erase("ok")
	reg.merge(MotorD20.calcular_social(pv, dado), true)
	reg["id"] = id
	reg["reacao"] = RpgSocial.reacao(str(reg["resultado"]))
	ev["social"] = reg


static func _proximo_cargo(m: Dictionary) -> String:
	var ordem := ["estagiario", "junior", "pleno", "senior", "especialista"]
	var i := ordem.find(str(m["cargo"]))
	return str(ordem[i + 1]) if i >= 0 and i < ordem.size() - 1 else ""


static func concluir(s: GameState, ev: Dictionary, op: Dictionary) -> Dictionary:
	var e := EquipeExpediente.estado(s)
	var m := membro(s, ev)
	var ctx: Dictionary = ev["contexto"]
	if m.is_empty():
		return {"sucesso": false, "mensagem": Equipe.texto("membro_invalido")}
	var social: Dictionary = ev.get("social", {})
	var sucesso := social.is_empty() or str(social["resultado"]) in ["sucesso", "sucesso_critico"]
	var efeitos: Dictionary = op["npc"] if sucesso else op["npc_falha"]
	Equipe.ajustar(m, efeitos)
	var lista := EquipeExpediente.cards(s)
	var c := Equipe.card_por_codigo(lista, str(ctx.get("card", "")))
	var meu := not c.is_empty() and str(c.get("responsavel", "")) == str(m["id"])
	var msg := EventosDinamicos.formatar(str(op["resultado"] if sucesso else op["falha"]), ctx)
	match str(op.get("acao", "")):
		"mentoria", "parear":
			if sucesso and meu:
				c["mentoria"] = true
		"aliviar":
			var ats: Array = m["atividades"]
			if not ats.is_empty():
				var x := Equipe.card_por_codigo(lista, str(ats[-1]))
				if not x.is_empty():
					EquipeExpediente._devolver(e, x)
			m["sobrecarregado"] = false
		"ambos":
			var o := Equipe.membro(e, str(ctx.get("outro_id", "")))
			if not o.is_empty():
				Equipe.ajustar(o, efeitos)
		"revisar":
			if meu and c.has("revisao_pendente"):
				EquipeExpediente._aprovar(s, e, m, c, str(op["id"]) == "eq_revisar")
		"recomendar_aumento", "aprovar_aumento", "recomendar_promocao":
			if sucesso:
				(m["recomendacoes"] as Array).append({"tipo": str(op["acao"]), "dia": s.dia, "evento": str(ev["id"])})
		"aprovar_promocao":
			var novo := _proximo_cargo(m)
			if not novo.is_empty():
				m["cargo"] = novo
				(m["recomendacoes"] as Array).append({"tipo": "aprovar_promocao", "dia": s.dia, "evento": str(ev["id"])})
		"destravar":
			if sucesso and meu:
				if c.has("impedimento"):
					Equipe.desimpedir(m, c)
				c.erase("atrasada")
				c["mentoria"] = true
		"devolver":
			if meu:
				EquipeExpediente._devolver(e, c)
		"retencao":
			if not sucesso and int(m["satisfacao"]) <= int(Equipe.cfg("eventos_cfg")["retencao_satisfacao"]):
				Equipe.remover(e, lista, str(m["id"]), "saida_voluntaria", s.dia)
				msg += " " + Equipe.texto("saida", {"membro": str(ctx["membro"])})
		"desligar":
			Equipe.remover(e, lista, str(m["id"]), "desligamento", s.dia)
	if not social.is_empty():
		msg = "%s %s" % [msg, str(social.get("reacao", ""))]
	e["revisao"] = int(e["revisao"]) + 1
	return {"sucesso": sucesso, "mensagem": msg.strip_edges()}
