class_name EntradaTrabalho
extends RefCounted
## Validação única da entrada no expediente (ADR 0027). Contratos, casa e relógio usam estas
## consultas. As regras continuam em Trabalho, Transporte e AgendaTrabalho.
## Consultas não gravam nada. Cada contexto é um GameState com o vínculo e a jornada dele.

const DISPONIVEL := "disponivel"
const CONTINUAR := "continuar"
const INDISPONIVEL := "indisponivel"
const INATIVO := "inativo"


static func id_de(s: GameState) -> String:
	if s == null or s.emprego.is_empty():
		return ""
	var id := str(s.emprego.get("candidatura", ""))
	return id if not id.is_empty() else "emprego_atual"


static func contextos(s: GameState) -> Array[GameState]:
	var lista: Array[GameState] = []
	if s != null and not s.emprego.is_empty():
		lista.append(s)
	return lista


static func contexto(lista: Array[GameState], id: String) -> GameState:
	for s in lista:
		if s != null and not s.emprego.is_empty() and id_de(s) == id:
			return s
	return null


## Cópia de leitura para calcular outro dia ou uma jornada ainda não preparada.
static func projetar(s: GameState, emprego: Dictionary = {}, trabalho: Variant = null) -> GameState:
	var p := GameState.new()
	p.dia = s.dia
	p.minuto = s.minuto
	p.regiao_grupo = s.regiao_grupo
	p.regiao_lugar = s.regiao_lugar
	p.saldo = s.saldo
	p.aluguel = s.aluguel
	p.energia = s.energia
	p.semente = s.semente
	p.veiculos = s.veiculos.duplicate()
	p.progressao = s.progressao.duplicate(true)
	p.fim_de_jogo = s.fim_de_jogo.duplicate(true)
	p.candidaturas = s.candidaturas.duplicate(true)
	p.emprego = (s.emprego if emprego.is_empty() else emprego).duplicate(true)
	if emprego.is_empty():
		p.dias_de_trabalho = s.dias_de_trabalho.duplicate()
	else:
		p.dias_de_trabalho.assign(p.emprego.get("dias_de_trabalho", [1, 2, 3, 4, 5]))
	if trabalho is Dictionary:
		p.trabalho = (trabalho as Dictionary).duplicate(true)
	else:
		p.trabalho = s.trabalho.duplicate(true)
	return p


static func _leitura(s: GameState) -> GameState:
	var vinculo := str(s.emprego.get("candidatura", "emprego"))
	var j: Dictionary = s.trabalho.get("jornada", {})
	if str(s.trabalho.get("vinculo", "")) == vinculo and int(j.get("dia", 0)) == s.dia:
		return s
	var p := projetar(s)
	var t: Dictionary = p.trabalho
	if str(t.get("vinculo", "")) != vinculo:
		t = {"vinculo": vinculo}
		p.trabalho = t
	t["jornada"] = {"dia": s.dia, "fase": "pronto", "local": "casa", "fechada": false}
	return p


static func _inativo(s: GameState) -> bool:
	var status := str(s.emprego.get("status", ""))
	if status in ["inativo", "encerrado", "encerrada"]:
		return true
	var id := str(s.emprego.get("candidatura", ""))
	if id.is_empty():
		return false
	for c in s.candidaturas:
		if str(c.get("id", "")) == id:
			return str(c.get("etapa", "")) in ["encerrada", "demitido", "proposta_recusada", "proposta_expirada"]
	return false


static func listar(s: GameState) -> Array[Dictionary]:
	return listar_contextos(contextos(s))


static func listar_contextos(lista: Array[GameState]) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for s in lista:
		if s != null and not s.emprego.is_empty():
			r.append(consultar(s, id_de(s)))
	return r


static func disponiveis(lista: Array[Dictionary]) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for e in lista:
		if str(e.get("estado", "")) in [DISPONIVEL, CONTINUAR]:
			r.append(e)
	return r


static func consultar(original: GameState, id: String) -> Dictionary:
	if original == null or original.emprego.is_empty() or id.is_empty() or id_de(original) != id:
		return {"id": id, "estado": INATIVO, "motivo": "Este contrato não está ativo.", "proximo": {}}
	var s := _leitura(original)
	var c: Dictionary = ContratosV2.contratos(s)[0]
	var h := Trabalho.horario(s)
	var inicio := int(h["inicio"])
	var fim := int(h["fim"])
	var j: Dictionary = s.trabalho.get("jornada", {})
	var fase := str(j.get("fase", "pronto"))
	var remoto := Trabalho.remoto(s)
	var modalidade := str(c["modalidade"])
	if modalidade == "Híbrido":
		modalidade = "Híbrido · remoto hoje" if remoto else "Híbrido · presencial hoje"
	elif remoto and modalidade != "Remoto":
		modalidade = "%s · remoto hoje" % modalidade
	var e := {
		"id": id, "empresa": str(c["empresa"]), "cargo": str(c["cargo"]),
		"modalidade": modalidade, "remoto": remoto,
		"jornada": "%s · %s" % [ContratosV2.texto_dias(c["dias"]), ContratosV2.texto_horario(c)],
		"dias": c["dias"], "inicio": inicio, "fim": fim, "fase": fase,
		"estado": INDISPONIVEL, "motivo": "", "proximo": {},
		"atraso": maxi(0, s.minuto - inicio),
		"reuniao": _reuniao(s, j, inicio),
		"transporte": "Sem deslocamento" if remoto else "Precisa de transporte",
		"pode_pedir_home": not remoto and fase == "pronto" and Trabalho.dia_util(s) \
			and int(s.trabalho.get("pedido_dia", 0)) != s.dia and s.minuto < inicio,
	}
	if fase == "trajeto":
		e["transporte"] = "Em trânsito · chegada às %s" % GameClock.formatar_hora(int(j.get("chegada", s.minuto)))
	elif fase == "retorno":
		e["transporte"] = "Retorno para casa pendente"
	elif not remoto and str(j.get("local", "casa")) == "escritorio":
		e["transporte"] = "No escritório"

	if Consequencias.encerrado(s):
		e["estado"] = INATIVO
		e["motivo"] = "A partida terminou."
		return e
	if _inativo(s):
		e["estado"] = INATIVO
		e["motivo"] = "Este contrato não está ativo."
		return e
	var comeco := maxi(int(s.emprego.get("inicio_dia", 1)), int(s.emprego.get("trabalho_inicio_dia", 1)))
	if s.dia < comeco:
		e["estado"] = INATIVO
		e["motivo"] = "Este contrato começa em %s." % GameClock.formatar_data(comeco)
		e["proximo"] = proximo(s)
		return e
	if Progressao.gate_pendente(s):
		e["motivo"] = "Distribua os pontos iniciais para abrir o expediente."
		return e

	# Expediente em andamento, trajeto ou retorno: continua de onde parou.
	if fase in ["trajeto", "retorno"]:
		e["estado"] = CONTINUAR
		e["motivo"] = str(e["transporte"])
		return e
	if bool(j.get("fechada", false)) or fase == "concluido":
		e["motivo"] = "O expediente de hoje terminou."
	elif bool(j.get("iniciou", false)) and Trabalho.dia_util(s):
		e["estado"] = CONTINUAR
		e["motivo"] = "Expediente em andamento"
		return e
	elif fase == "aguardando" and Trabalho.dia_util(s):
		e["estado"] = CONTINUAR
		e["motivo"] = "Aguardando o início no escritório"
		return e
	elif not Trabalho.dia_util(s):
		e["motivo"] = "Hoje não há expediente neste contrato."
	elif s.minuto >= fim:
		e["motivo"] = "O expediente de hoje terminou."
	elif remoto:
		if Trabalho.pode_iniciar(s):
			e["estado"] = DISPONIVEL
		else:
			e["motivo"] = "A entrada ainda não foi liberada."
	elif fase == "pronto":
		# O domínio permite sair para o escritório antes do aviso de 120 minutos.
		e["estado"] = DISPONIVEL
	if str(e["estado"]) == DISPONIVEL:
		e["motivo"] = "Disponível · %d min de atraso" % int(e["atraso"]) if int(e["atraso"]) > 0 else "Disponível"
	else:
		e["proximo"] = proximo(s)
	return e


static func _reuniao(s: GameState, j: Dictionary, inicio: int) -> String:
	if not Trabalho.dia_util(s):
		return "Sem reunião hoje"
	var a: Dictionary = j.get("agenda_daily", {})
	if a.is_empty():
		if s.dia < int(s.emprego.get("daily_inicio_dia", 1)):
			return "Sem reunião hoje"
		return "Daily às %s" % GameClock.formatar_hora(inicio + 45)
	match str(a.get("status", "")):
		"agendada", "convocada":
			return "Daily às %s" % GameClock.formatar_hora(int(a.get("hora", inicio + 45)))
		"adiada":
			return "Daily às %s (adiada)" % GameClock.formatar_hora(int(a.get("proxima", inicio + 45)))
		"em_andamento":
			return "Daily em andamento"
	return "Sem outra reunião hoje"


## Próxima liberação, considerando a modalidade efetiva de cada dia.
static func proximo(s: GameState) -> Dictionary:
	if s == null or s.emprego.is_empty():
		return {}
	var p := GameState.new()
	p.emprego = s.emprego
	p.dias_de_trabalho = s.dias_de_trabalho
	p.regiao_grupo = s.regiao_grupo
	p.regiao_lugar = s.regiao_lugar
	p.trabalho = {"home_dia": s.trabalho.get("home_dia", 0)}
	var j: Dictionary = s.trabalho.get("jornada", {})
	for dia in range(s.dia, s.dia + 370):
		if not Trabalho.dia_util_em(p, dia):
			continue
		p.dia = dia
		var abre := maxi(Trabalho.aviso_entrada(p), 0)
		if dia == s.dia:
			if bool(j.get("fechada", false)) or bool(j.get("iniciou", false)) or s.minuto >= abre:
				continue
		else:
			var acorda := Trabalho.hora_acordar(p)
			abre = maxi(abre, acorda)
		return {"dia": dia, "minuto": abre, "empresa": str(s.emprego.get("empresa", "")),
			"remoto": Trabalho.remoto(p)}
	return {}


static func primeiro_proximo(lista: Array[Dictionary]) -> Dictionary:
	var melhor: Dictionary = {}
	for e in lista:
		var p: Dictionary = e.get("proximo", {})
		if p.is_empty():
			continue
		if melhor.is_empty() or int(p["dia"]) < int(melhor["dia"]) \
				or (int(p["dia"]) == int(melhor["dia"]) and int(p["minuto"]) < int(melhor["minuto"])):
			melhor = p
	return melhor


static func texto_proximo(p: Dictionary, dia_atual: int) -> String:
	if p.is_empty():
		return ""
	var quando := "hoje" if int(p["dia"]) == dia_atual else GameClock.formatar_data_compacta(int(p["dia"]))
	return "Próximo horário: %s, %s · %s" % [quando, GameClock.formatar_hora(int(p["minuto"])), str(p["empresa"])]


static func transportes(original: GameState, id: String) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var e := consultar(original, id)
	if str(e["estado"]) != DISPONIVEL or bool(e.get("remoto", true)):
		return r
	var s := original
	for modo in Transporte.MODOS:
		if modo == "pe":
			continue
		var dados: Dictionary = Transporte.MODOS[modo]
		var chegada := mini(GameClock.FIM_DIA, s.minuto + int(dados["minutos"]))
		var custo := Transporte.custo(s, str(modo), false)
		var motivo := ""
		if Transporte.proprio(str(modo)) and not s.veiculos.has(str(modo)):
			motivo = "Compre na Garagem"
		elif s.saldo < custo:
			motivo = "Saldo insuficiente"
		r.append({"modo": str(modo), "nome": str(dados["nome"]), "minutos": int(dados["minutos"]),
			"custo": custo, "energia": int(dados["energia"]), "chegada": chegada,
			"atraso": maxi(0, chegada - int(e["inicio"])),
			"disponivel": Transporte.pode_viajar(s, str(modo), false), "motivo": motivo,
			"reserva": Transporte.proprio(str(modo))})
	return r


## Só informa sobreposição. Não aplica consequência.
static func conflitos(lista: Array[Dictionary]) -> Array[String]:
	var r: Array[String] = []
	for i in lista.size():
		for k in range(i + 1, lista.size()):
			var a: Dictionary = lista[i]
			var b: Dictionary = lista[k]
			if int(a.get("inicio", 0)) < int(b.get("fim", 0)) and int(b.get("inicio", 0)) < int(a.get("fim", 0)):
				r.append("%s e %s têm jornada no mesmo horário." % [str(a.get("empresa", "")), str(b.get("empresa", ""))])
	return r


static func iniciar(s: GameState, id: String) -> Array[String]:
	var e := consultar(s, id)
	if str(e["estado"]) != DISPONIVEL or not bool(e["remoto"]):
		return []
	return Trabalho.agir(s, "iniciar")


static func viajar(s: GameState, id: String, modo: String) -> Array[String]:
	var e := consultar(s, id)
	if str(e["estado"]) != DISPONIVEL or bool(e["remoto"]):
		return []
	return Trabalho.viajar(s, modo, false)


## "Agora não" existente: libera o relógio sem penalidade nova.
static func adiar(s: GameState, id: String) -> Array[String]:
	if s == null or s.emprego.is_empty() or id_de(s) != id:
		return []
	return Trabalho.agir(s, "adiar_entrada")


static func pedir_home(s: GameState, id: String) -> Array[String]:
	var e := consultar(s, id)
	if not bool(e.get("pode_pedir_home", false)):
		return []
	return Trabalho.agir(s, "home")
