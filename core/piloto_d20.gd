class_name PilotoD20
extends RefCounted
## Única operação piloto do D20 (ADR 0029): protótipo opcional, uma vez por contrato e por dia.
## Recebe o emprego e o trabalho do contrato; não cria, conclui nem corrige tickets ou bugs.

const FLAG := "piloto_d20"


static func habilitado() -> bool:
	return MotorD20.habilitado(FLAG)


static func id_tentativa(trabalho: Dictionary, dia: int) -> String:
	var acao := str(MotorD20.dados().get("piloto", {}).get("acao", ""))
	return JSON.stringify([acao, str(trabalho.get("vinculo", "")), dia])


static func montar(s: GameState, emprego: Dictionary, trabalho: Dictionary) -> Dictionary:
	var config: Dictionary = MotorD20.dados().get("piloto", {})
	var a := MotorD20.acao(str(config.get("acao", "")))
	if a.is_empty():
		return {}
	var contrato := str(trabalho.get("vinculo", ""))
	var candidatura: Dictionary = {}
	var candidatura_id := str(emprego.get("candidatura", ""))
	if not candidatura_id.is_empty():
		for c: Dictionary in s.candidaturas:
			if str(c.get("id", "")) == candidatura_id:
				candidatura = c
				break
	# A especialidade só escolhe qual habilidade da Evolução será usada; o valor vem da Evolução.
	var mapa: Dictionary = config.get("habilidade_por_especialidade", {})
	var especialidade := ""
	for origem: Dictionary in [emprego, candidatura]:
		for campo in ["especialidade", "stack"]:
			var v := str(origem.get(campo, ""))
			if especialidade.is_empty() and mapa.has(v):
				especialidade = v
	if especialidade.is_empty():
		especialidade = DesafiosTrabalho.area_do_emprego(emprego, s.candidaturas)
	a["habilidade"] = str(mapa.get(especialidade, a["habilidade"]))

	var empresa := str(emprego.get("empresa_id", candidatura.get("empresa_id", "")))
	if empresa.is_empty():
		empresa = str(emprego.get("empresa", ""))
	a["vinculos"] = {
		"empresa_id": empresa,
		"contrato_id": contrato,
		"sprint_id": str(int(trabalho.get("sprint_numero", 0))) if trabalho.has("sprint_numero") else "",
		"release_id": "",
	}
	var j: Dictionary = trabalho.get("jornada", {})
	for c: Dictionary in a.get("condicoes", []):
		match str(c.get("id", "")):
			"manual":
				c["ativa"] = bool(trabalho.get("manual", false))
			"interrupcao":
				c["ativa"] = bool(j.get("interrupcao", false))

	# Contexto somente para leitura; não entra no registro da tentativa.
	var contexto := {"vinculos": (a["vinculos"] as Dictionary).duplicate(true), "empresa_nome": str(emprego.get("empresa", ""))}
	var sprint: Variant = trabalho.get("sprint", {})
	if sprint is Dictionary and sprint.has("tarefas"):
		var abertos := 0
		for card: Variant in sprint["tarefas"]:
			if card is Dictionary and str(card.get("tipo", "")) == "bug" and str(card.get("etapa", "")) != "concluida":
				abertos += 1
		contexto["cards_bug_abertos"] = abertos
	a["contexto_visual"] = contexto
	return a


static func bloqueio(s: GameState, emprego: Dictionary, trabalho: Dictionary, a: Dictionary, estrategia := "") -> String:
	if not habilitado():
		return "desligado"
	if s == null or emprego.is_empty() or trabalho.is_empty() or not s.fim_de_jogo.is_empty():
		return "sem_expediente"
	if str(trabalho.get("vinculo", "")) != str(emprego.get("candidatura", "emprego")):
		return "contrato_mudou"
	if not Progressao.ativa(s) or Progressao.gate_pendente(s):
		return "sem_progressao"
	var j: Dictionary = trabalho.get("jornada", {})
	if int(j.get("dia", 0)) != s.dia or not bool(j.get("iniciou", false)) or bool(j.get("fechada", false)) \
			or str(j.get("fase", "")) != "quadro" or not j.get("desafio", {}).is_empty():
		return "sem_expediente"
	if trabalho.has("eventos_dinamicos"):
		if not EventosDinamicos.decisao_obrigatoria(s).is_empty() \
				or not (EventosDinamicos.estado(s).get("pendente", {}) as Dictionary).is_empty():
			return "evento_pendente"
	if not (trabalho.get("entregas", {}).get("pendente", {}) as Dictionary).is_empty():
		return "sem_tempo"
	if EnergiaAtividade.ativa():
		var maior := 0
		for c: Dictionary in (a.get("consequencias", {}) as Dictionary).values():
			maior = maxi(maior, -int(c.get("energia", 0)))
		if not EnergiaAtividade.motivo(s, maior).is_empty():
			return "sem_energia"
	elif s.energia < 10:
		return "sem_energia"
	var p := MotorD20.previa(s, a, estrategia)
	if not p["ok"]:
		return str(p["motivo"])
	var fim := s.minuto + int(p["tempo"])
	var limite := mini(int(Trabalho.horario(s)["fim"]), GameClock.FIM_DIA)
	if fim > limite:
		return "sem_tempo"
	var agenda: Dictionary = j.get("agenda_daily", {})
	var status := str(agenda.get("status", ""))
	if status == "convocada" or status == "em_andamento":
		return "sem_tempo"
	if status in ["agendada", "adiada"] and fim > int(agenda.get("proxima", agenda.get("hora", limite))):
		return "sem_tempo"
	return ""


## id_esperado evita que uma tela antiga role em outro contrato ou em outro dia.
static func executar(s: GameState, emprego: Dictionary, trabalho: Dictionary, id_esperado: String, estrategia := "", dado_teste := 0) -> Dictionary:
	if not habilitado():
		return {"ok": false, "motivo": "desligado"}
	if s == null:
		return {"ok": false, "motivo": "invalida"}
	var id := id_tentativa(trabalho, s.dia)
	var existente := MotorD20.tentativa(s, id_esperado)
	if not existente.is_empty() and bool(existente.get("aplicada", false)):
		return {"ok": true, "repetida": true, "tentativa": existente, "eventos": []}
	if id_esperado != id:
		return {"ok": false, "motivo": "contrato_mudou"}
	var a := montar(s, emprego, trabalho)
	var motivo := bloqueio(s, emprego, trabalho, a, estrategia)
	if not motivo.is_empty():
		return {"ok": false, "motivo": motivo}
	return MotorD20.executar(s, id, a, estrategia, trabalho, dado_teste)
