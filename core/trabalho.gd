class_name Trabalho
extends RefCounted
## Máquina de estados do expediente. Tudo persiste: viagem, desafio, sprint e resumo.
## Aparência de colega: chaves ausentes vêm de Aparencia.padrao(). Todo colega declara um
## cabelo com arte no Paper Doll; o padrão "baguncado" não tem arte e cairia no BonecoDev.
const COLEGAS := [
	{"nome": "Nina", "fala": "Vamos reproduzir antes de culpar a rede.", "ajuda": 2, "aparencia": {"sexo": "f", "cabelo": "cacheado", "pele": "8a5a3a", "cor_roupa": "3f8fd6"}},
	{"nome": "Beto", "fala": "Na minha máquina funciona. Ela aceita visitas.", "ajuda": 1, "aparencia": {"cabelo": "curto", "barba": true, "corpo": "gordo", "cor_roupa": "3fa060"}},
	{"nome": "Lia", "fala": "Esse TODO já pode votar.", "ajuda": 3, "aparencia": {"sexo": "f", "altura": "alto", "cabelo": "longo", "cor_roupa": "8e5bd6"}},
	{"nome": "Caio", "fala": "Abri um ticket para descobrir onde abre ticket.", "ajuda": 1, "aparencia": {"cabelo": "curto", "oculos": true, "corpo": "magro", "pele": "c08552", "cor_roupa": "f2c14e"}},
]
## Entrada antecipada (Expediente V2, ADR 0025): a partir de 30 minutos DE JOGO antes do
## início do contrato a entrada conta como pontual. Em tempo real: 30 s no ritmo normal,
## 20 s no rápido e 10 s no máximo. Não é uma janela em segundos reais.
const JANELA_ENTRADA := 30
## Presencial recebe o aviso para sair 2 horas de jogo antes do início (o trajeto mais longo).
const ANTECEDENCIA_PRESENCIAL := 120

static func horario(s: GameState) -> Dictionary:
	var escala := str(s.emprego.get("escala", ""))
	var inicio := 540
	if escala.contains("7h às 16h"):
		inicio = 420
	elif escala.contains("8h às 17h") or escala.contains("daily às 8h"):
		inicio = 480
	return {"inicio": int(s.emprego.get("entrada_minuto", inicio)), "fim": int(s.emprego.get("saida_minuto", inicio + 540))}

static func dia_util(s: GameState) -> bool:
	return dia_util_em(s, s.dia)

## Mesmo critério de dia_util para qualquer dia (planejamento de prazo das features).
static func dia_util_em(s: GameState, dia: int) -> bool:
	return not s.emprego.is_empty() and dia >= maxi(int(s.emprego.get("inicio_dia", 1)), int(s.emprego.get("trabalho_inicio_dia", 1))) and GameClock.eh_dia_util(dia, s.dias_de_trabalho) and (dia < int(s.emprego.get("feriados_inicio_dia", 1)) or Feriados.nome(dia, Feriados.pais(s)).is_empty())

static func remoto(s: GameState) -> bool:
	if int(s.trabalho.get("home_dia", 0)) == s.dia:
		return true
	var contrato := str(s.emprego.get("contrato", "")).to_lower()
	if contrato.contains("híbrido"):
		return GameClock.dia_da_semana(s.dia) in [2, 4] # escritório seg/qua/sex
	return contrato.contains("remoto")

static func hora_acordar(s: GameState) -> int:
	return mini(GameClock.INICIO_DIA, int(horario(s)["inicio"]) - 120) if dia_util(s) and not remoto(s) else GameClock.INICIO_DIA

static func preparar(s: GameState) -> void:
	if s.emprego.is_empty():
		return
	var vinculo := str(s.emprego.get("candidatura", "emprego"))
	if s.trabalho.get("vinculo", "") != vinculo:
		var anteriores: Array = (s.trabalho.get("entregas_anteriores", []) as Array).duplicate(true)
		if s.trabalho.has("entregas"):
			anteriores.append((s.trabalho["entregas"] as Dictionary).duplicate(true))
		var eventos_anteriores: Array = (s.trabalho.get("eventos_dinamicos_anteriores", []) as Array).duplicate(true)
		if s.trabalho.has("eventos_dinamicos"):
			eventos_anteriores.append((s.trabalho["eventos_dinamicos"] as Dictionary).duplicate(true))
		s.trabalho = {"vinculo": vinculo, "onboarding": false, "manual": false, "confianca": 60,
			"sprint_numero": 0, "historico": [], "resumo": "", "ultimo_dia": s.dia - 1}
		if not anteriores.is_empty():
			s.trabalho["entregas_anteriores"] = anteriores
		if not eventos_anteriores.is_empty():
			s.trabalho["eventos_dinamicos_anteriores"] = eventos_anteriores
		_nova_sprint(s)
	# Expediente V2: sprint de save antigo vira quadro com pontos, sem mudar dias nem estado.
	if not QuadroSprint.eh_v2(s.trabalho.get("sprint", {})):
		QuadroSprint.migrar_legado(s)
	# Recupera o calendário se a data avançou sem passar pelo encerramento do dia.
	while QuadroSprint.corrida(s.trabalho.get("sprint", {})) and s.dia > int(s.trabalho["sprint"]["fim_dia"]):
		var vencida: Dictionary = s.trabalho["sprint"]
		vencida["decorridos"] = int(vencida["dias"])
		s.trabalho["resumo"] = "Sprint encerrada pelo calendário."
		_encerrar_sprint_v2(s, int(vencida["fim_dia"]) + 1)
		_registrar_historico(s)
	QuadroSprint.sincronizar_calendario(s)
	# Backlog zerado antes do prazo (inclusive em saves que já estavam assim): card de deploy.
	if not Releases.ativa(s):
		QuadroSprint.garantir_deploy(s.trabalho["sprint"])
	var j: Dictionary = s.trabalho.get("jornada", {})
	if int(j.get("dia", 0)) != s.dia:
		s.trabalho["aviso"] = ""
		s.trabalho["jornada"] = {"dia": s.dia, "fase": "pronto", "local": "casa", "daily": false,
			"pausas": 0, "almoco": false, "blocos": 0, "entregas": 0, "atraso": 0,
			"interrupcao": false, "fechada": false, "colega": posmod(s.semente + s.dia, COLEGAS.size())}

	AgendaTrabalho.preparar(s)
	if Releases.ativa(s):
		Releases.sincronizar(s)
	if ContinuidadeExpediente.ativa():
		ContinuidadeExpediente.sincronizar(s)
	if Desempenho.ativo():
		Desempenho.garantir(s)
	if EquipeExpediente.habilitada():
		EquipeExpediente.sincronizar(s)

## Sprint de cinco dias corridos com features e atividades em pontos Fibonacci (QuadroSprint).
## Pendências da sprint anterior entram primeiro, com a feature de origem.
static func _nova_sprint(s: GameState, pendencias: Dictionary = {}, inicio: int = -1) -> void:
	var t := s.trabalho
	t["sprint_numero"] = int(t.get("sprint_numero", 0)) + 1
	t["sprint"] = QuadroSprint.criar_sprint(s, int(t["sprint_numero"]), pendencias.get("cards", []), pendencias.get("features", []), inicio)
	if t.has(EquipeExpediente.CHAVE) and EquipeExpediente.habilitada():
		EquipeExpediente.sincronizar(s)

static func colega(s: GameState) -> Dictionary:
	return COLEGAS[int(s.trabalho.get("jornada", {}).get("colega", 0)) % COLEGAS.size()]

static func _nota(s: GameState, texto: String) -> void:
	s.trabalho["aviso"] = texto

static func _confianca(s: GameState, delta: int) -> void:
	s.trabalho["confianca"] = clampi(int(s.trabalho.get("confianca", 60)) + delta, 0, 100)

static func _gastar(s: GameState, minutos: int, energia: int = 0, estresse: int = 0, trabalho_efetivo := false) -> Array[String]:
	var custo := {"energia": energia, "estresse": estresse}
	if trabalho_efetivo:
		custo = JornadaFlexivel.desgastar_trabalho(s, energia, estresse, minutos)
	s.energia = clampi(s.energia - int(custo["energia"]), 0, 100)
	s.estresse = clampi(s.estresse + int(custo["estresse"]), 0, 100)
	# Expediente V2, lote 3: ação que avança o relógio não atravessa a chamada da daily.
	# Para no minuto da convocação; o saldo de duração fica em jornada.saldo_acao e retoma
	# depois da daily, sem perder nem duplicar minutos.
	var limite := minuto_da_chamada(s)
	if limite >= 0 and s.minuto < limite and s.minuto + minutos > limite:
		var usado := limite - s.minuto
		var j: Dictionary = s.trabalho.get("jornada", {})
		j["saldo_acao"] = {"minutos": minutos - usado}
		_nota(s, "A daily chamou no meio do caminho. O resto continua depois.")
		var inicio_parcial := s.minuto
		var parcial := Simulation.avancar_tempo(s, usado)
		if trabalho_efetivo:
			JornadaFlexivel.registrar_trabalho(s, s.minuto - inicio_parcial, inicio_parcial)
		return parcial
	var inicio := s.minuto
	var eventos := Simulation.avancar_tempo(s, minutos)
	if trabalho_efetivo:
		JornadaFlexivel.registrar_trabalho(s, s.minuto - inicio, inicio)
	return eventos


## Tempo das entregas do lote 3, pela mesma regra das demais ações do expediente.
static func gastar_tempo_entrega(s: GameState, minutos: int, energia: int = 0, estresse: int = 0) -> Array[String]:
	return _gastar(s, minutos, energia, estresse, true)

## Consome o saldo de uma ação interrompida pela daily. Energia e estresse já foram
## cobrados na primeira parte; aqui só o tempo restante anda.
static func _retomar_saldo(s: GameState) -> Array[String]:
	var j: Dictionary = s.trabalho.get("jornada", {})
	var saldo: Dictionary = j.get("saldo_acao", {})
	j.erase("saldo_acao")
	var minutos := int(saldo.get("minutos", 0))
	if minutos <= 0:
		return []
	return _gastar(s, minutos)

## Minuto em que a daily agendada ou adiada vai chamar hoje, ou -1.
static func minuto_da_chamada(s: GameState) -> int:
	var j: Dictionary = s.trabalho.get("jornada", {})
	var a: Dictionary = j.get("agenda_daily", {})
	if a.is_empty() or not dia_util(s) or j.get("fechada", false) or str(a.get("status", "")) not in ["agendada", "adiada"]:
		return -1
	return int(a.get("proxima", a.get("hora", -1)))

const XP_POR_PONTO := 50
const DURACAO_DAILY := 15

## Concede XP de uma atividade concluída: 50 por ponto Fibonacci, uma vez por card
## (ID de evento estável no motor de progressão). Bug não paga XP. Sem retroativo.
static func _pagar_xp(s: GameState, card: Dictionary) -> Array[String]:
	if str(card.get("tipo", "atividade")) == "bug" or card.get("xp_pago", false):
		return []
	var evento := "trabalho:%s:%s" % [str(s.emprego.get("candidatura", "emprego")), str(card.get("codigo", card.get("id", "")))]
	var quantidade := XP_POR_PONTO * maxi(1, int(card.get("pontos", 1)))
	if card.has("progresso_equipe") or card.has("executor"):
		quantidade = EquipeExpediente.xp_jogador(card, quantidade)
		if quantidade <= 0:
			card["xp_pago"] = true
			return []
	var r := Progressao.conceder_xp(s, quantidade, evento)
	if not r["ok"]:
		# Evento já creditado (save/load ou replay): marca o card e não paga de novo.
		if str(r.get("motivo", "")) == "evento_repetido":
			card["xp_pago"] = true
		return []
	card["xp_pago"] = true
	s.trabalho["ultimo_xp"] = {"xp": quantidade, "card": str(card.get("codigo", "")), "de": int(r["de"]), "para": int(r["para"]), "minuto": s.minuto, "dia": s.dia}
	var ev: Array[String] = ["progressao", "xp_ganho"]
	if int(r["niveis"]) > 0:
		ev.append("level_up")
	return ev

## Registra a entrada uma vez só. O atraso é o minuto efetivo da confirmação (ou da chegada,
## no presencial) menos o início do contrato; entrar antes ou exatamente no horário é pontual.
static func _entrar(s: GameState, chegada: int = -1) -> void:
	var j: Dictionary = s.trabalho["jornada"]
	if j.get("iniciou", false):
		return
	var momento := s.minuto if chegada < 0 else chegada
	j["local"] = "casa" if remoto(s) else "escritorio"
	j["entrada_minuto"] = momento
	j["atraso"] = maxi(0, momento - int(horario(s)["inicio"]))
	if BancoHoras.cobre(s, s.dia, momento):
		j["atraso"] = 0
	j["iniciou"] = true
	j.erase("entrada_adiada")
	if int(j["atraso"]) > 0:
		_confianca(s, -mini(12, ceili(int(j["atraso"]) / 15.0)))
		_nota(s, "Chegou %d min atrasado. O chefe já mandou um 'bom dia?'" % int(j["atraso"]))
	j["fase"] = "quadro" if s.trabalho.get("onboarding", false) else "onboarding"
	if int(j["atraso"]) > 0 or s.trabalho.get("daily_pendente", false):
		AgendaTrabalho.exigir_justificativa(s, str(j["fase"]))

static func atualizar(s: GameState) -> Array[String]:
	if s.emprego.is_empty():
		return []
	preparar(s)
	var j: Dictionary = s.trabalho["jornada"]
	var eventos: Array[String] = []
	if j.get("fase", "") == "trajeto" and s.minuto >= int(j.get("chegada", 0)):
		if j.get("volta", false):
			j["local"] = "casa"
			j["fase"] = "concluido"
			_nota(s, "Em casa. O trânsito fechou mais uma sprint.")
		elif s.minuto < int(horario(s)["inicio"]):
			j["local"] = "escritorio"
			j["fase"] = "aguardando"
		else:
			_entrar(s, int(j["chegada"]))
		eventos.append("trabalho_atualizado")
	if j.get("fase", "") == "aguardando" and s.minuto >= int(horario(s)["inicio"]):
		_entrar(s, int(horario(s)["inicio"]))
		eventos.append("trabalho_atualizado")
	eventos.append_array(AgendaTrabalho.atualizar(s))
	var status_daily := str(j.get("agenda_daily", {}).get("status", ""))
	if j.has("saldo_acao") and status_daily in ["concluida", "recusada", "faltou", "dispensada"] \
			and str(j.get("fase", "")) != "daily":
		eventos.append_array(_retomar_saldo(s))
	if s.trabalho.has("entregas"):
		Releases.retomar(s)
	if s.trabalho.has("eventos_dinamicos"):
		EventosDinamicos.retomar(s)
	if s.trabalho.has(EquipeExpediente.CHAVE):
		eventos.append_array(EquipeExpediente.atualizar(s))
	if j.get("desafio", {}).has("prazo") and s.minuto >= int(j["desafio"]["prazo"]) \
			and str(j.get("fase", "")) in ["desafio", "quadro"]:
		eventos.append_array(agir(s, "tempo_esgotado"))
	if dia_util(s) and s.minuto >= int(horario(s)["fim"]) and not j.get("fechada", false) and j.get("fase", "") != "trajeto":
		if JornadaFlexivel.ativa() and j.get("iniciou", false) and s.minuto < GameClock.FIM_DIA:
			if not j.get("hora_extra", false) and not j.get("escolheu_fim", false):
				eventos.append("trabalho_atualizado")
			elif s.minuto >= GameClock.FIM_DIA:
				_fechar_dia(s)
				eventos.append("trabalho_atualizado")
		else:
			_fechar_dia(s)
			eventos.append("trabalho_atualizado")
	if JornadaFlexivel.ativa() and s.minuto >= GameClock.FIM_DIA and not j.get("fechada", false) and j.get("fase", "") != "trajeto" and dia_util(s):
		_fechar_dia(s)
		eventos.append("trabalho_atualizado")
	if EventosDinamicos.ativa(s):
		eventos.append_array(EventosDinamicos.atualizar(s))
	var sair := aviso_entrada(s)
	if dia_util(s) and s.minuto >= sair and s.minuto < int(horario(s)["fim"]) and not j.get("lembrete", false):
		j["lembrete"] = true
		eventos.append("hora_trabalho")
	return eventos

## Minuto em que a decisão de entrada é oferecida: remoto na abertura da janela de entrada,
## presencial com a antecedência do trajeto. Remoto não tem deslocamento.
static func aviso_entrada(s: GameState) -> int:
	var inicio := int(horario(s)["inicio"])
	return inicio - (JANELA_ENTRADA if remoto(s) else ANTECEDENCIA_PRESENCIAL)


## Decisão de entrada aberta: o relógio fica congelado (pausa automática "expediente")
## até o jogador entrar, sair para o trabalho ou escolher "Agora não".
static func decisao_entrada_pendente(s: GameState) -> bool:
	if s == null or s.emprego.is_empty() or not dia_util(s):
		return false
	var j: Dictionary = s.trabalho.get("jornada", {})
	if j.is_empty() or int(j.get("dia", 0)) != s.dia:
		return false
	return str(j.get("fase", "")) == "pronto" and not j.get("iniciou", false) and not j.get("fechada", false) \
		and not j.get("entrada_adiada", false) and s.minuto >= aviso_entrada(s) and s.minuto < int(horario(s)["fim"])


## Remoto pode iniciar da abertura da janela até o fim do expediente.
static func pode_iniciar(s: GameState) -> bool:
	if Progressao.gate_pendente(s):
		return false
	var j: Dictionary = s.trabalho.get("jornada", {})
	return dia_util(s) and remoto(s) and str(j.get("fase", "")) == "pronto" and not j.get("iniciou", false) \
		and s.minuto >= int(horario(s)["inicio"]) - JANELA_ENTRADA and s.minuto < int(horario(s)["fim"])


static func _fechar_dia(s: GameState) -> void:
	var t := s.trabalho
	var j: Dictionary = t["jornada"]
	if j.get("fechada", false):
		return
	var agenda: Dictionary = j.get("agenda_daily", {})
	if agenda.get("status", "") not in ["concluida", "dispensada", "recusada"]:
		if BancoHoras.cobre(s, s.dia):
			agenda["alerta"] = false
			agenda["status"] = "dispensada"
		else:
			s.trabalho["daily_pendente"] = true
			s.trabalho["daily_falta_dia"] = s.dia
			agenda["alerta"] = false
			agenda["status"] = "faltou"
	j["fechada"] = true
	Desempenho.registrar_dia(s, j)
	if not j.get("iniciou", false):
		if BancoHoras.cobre(s, s.dia):
			j["iniciou"] = false
		else:
			_confianca(s, -15)
			s.estresse = clampi(s.estresse + 4, 0, 100)
			s.humor = clampi(s.humor - 4, 0, 100)
	elif s.minuto < int(horario(s)["fim"]) and not BancoHoras.cobre(s, s.dia, s.minuto):
		_confianca(s, -5)
	if t.has(EquipeExpediente.CHAVE):
		EquipeExpediente.atualizar(s)
	var sprint: Dictionary = t["sprint"]
	# O dia terminou com uma entrega interrompida: o resultado já sorteado é aplicado uma vez.
	if t.has("entregas") and not (t["entregas"].get("pendente", {}) as Dictionary).is_empty():
		Releases.concluir_pendente(s)
	if t.has("eventos_dinamicos"):
		EventosDinamicos.fechar_dia(s)
	var corrida := QuadroSprint.corrida(sprint)
	if corrida:
		sprint["decorridos"] = clampi(s.dia - int(sprint["inicio_dia"]) + 1, 0, int(sprint["dias"]))
	else:
		sprint["decorridos"] = int(sprint["decorridos"]) + 1
	t["resumo"] = "%s · %d entrega(s), %d min de atraso. Confiança: %d/100." % [
		"Expediente encerrado" if j.get("iniciou", false) else "Falta registrada", int(j["entregas"]), int(j["atraso"]), int(t["confianca"])]
	var deploy := not corrida and QuadroSprint.eh_v2(sprint) and QuadroSprint.deploy_concluido(sprint)
	var terminou := s.dia >= int(sprint["fim_dia"]) if corrida else int(sprint["decorridos"]) >= int(sprint["dias"])
	if (terminou or deploy) and QuadroSprint.eh_v2(sprint):
		_encerrar_sprint_v2(s, s.dia + 1, deploy)
	elif int(sprint["decorridos"]) >= int(sprint["dias"]):
		var entregas := int(sprint["entregas"])
		var meta := int(sprint["dias"]) * 2
		_confianca(s, 8 if entregas >= meta else -8)
		Consequencias.avaliar_sprint(s, entregas >= meta)
		t["resumo"] += "\nReview da sprint %d: %d/%d entregas. %s" % [int(t["sprint_numero"]), entregas, meta,
			"A meta foi entregue. Vem outra." if entregas >= meta else "Pendências voltam ao backlog da próxima sprint."]
		var pendentes: Array[Dictionary] = []
		for tarefa in sprint["tarefas"]:
			if tarefa["etapa"] != "concluida":
				pendentes.append(tarefa.duplicate(true))
		_nova_sprint(s, {}, s.dia + 1)
		# Reaproveita pendências dentro da capacidade, sem backlog infinito.
		for i in mini(pendentes.size(), s.trabalho["sprint"]["tarefas"].size()):
			pendentes[i]["id"] = i
			s.trabalho["sprint"]["tarefas"][i] = pendentes[i]
	_registrar_historico(s)
	j.erase("desafio")
	j["fase"] = "retorno" if j.get("local", "casa") != "casa" else "concluido"
	t["ultimo_dia"] = s.dia

static func _registrar_historico(s: GameState, descanso: bool = false) -> void:
	var t := s.trabalho
	var item := {"dia": s.dia, "texto": t["resumo"]}
	if descanso:
		item["descanso"] = true
	t["historico"].append(item)
	if t["historico"].size() > 30:
		t["historico"].pop_front()


static func _encerrar_sprint_v2(s: GameState, proximo_inicio: int, deploy: bool = false) -> void:
	var t := s.trabalho
	var sprint: Dictionary = t["sprint"]
	if t.has("entregas"):
		Releases.encerrar_sprint(s)
	var ind := QuadroSprint.indicadores(sprint)
	var cumprida := QuadroSprint.meta_cumprida(sprint)
	if t.has("continuidade"):
		cumprida = ContinuidadeExpediente.meta_original(sprint)
	var sem_trabalho := QuadroSprint.corrida(sprint) and int(sprint.get("planejamento", {}).get("dias_trabalho", 1)) == 0
	var mensagem := ""
	if sem_trabalho:
		mensagem = "Sprint sem dias de trabalho no contrato. As pendências continuam no backlog."
	else:
		_confianca(s, 8 if cumprida else -8)
		Desempenho.registrar_sprint(s, sprint, cumprida)
		Empresas.registrar(s, "meta_cumprida" if cumprida else "meta_perdida", "%s:%d" % [str(t.get("vinculo", "")), int(t["sprint_numero"])])
		Consequencias.avaliar_sprint(s, cumprida)
		if deploy:
			mensagem = "Deploy feito no dia %d de %d. A próxima sprint começa amanhã." % [int(sprint["decorridos"]), int(sprint["dias"])]
		elif cumprida:
			mensagem = "As features planejadas foram entregues."
		else:
			mensagem = "Pendências voltam ao backlog da próxima sprint."
	t["resumo"] += "\nReview da sprint %d: %d de %d pontos (%d de retrabalho). %s" % [int(t["sprint_numero"]),
		int(ind["concluidos"]), int(ind["esforco"]), int(ind["retrabalho"]), mensagem]
	if t.has(EquipeExpediente.CHAVE):
		EquipeExpediente.encerrar_sprint(s, sprint)
	var proximas := QuadroSprint.pendencias(sprint)
	if t.has("eventos_dinamicos"):
		proximas = EventosDinamicos.carregar_backlog(s, proximas)
	if t.has("continuidade") or ContinuidadeExpediente.ativa():
		proximas = ContinuidadeExpediente.encerrar_sprint(s, sprint, proximas, proximo_inicio)
	_nova_sprint(s, proximas, proximo_inicio)


static func fechar_antes_de_dormir(s: GameState) -> void:
	if s.emprego.is_empty():
		return
	preparar(s)
	if dia_util(s):
		_fechar_dia(s)
		return
	# Fim de semana e feriado contam no calendário, sem gerar falta nem trabalho.
	var t := s.trabalho
	var sprint: Dictionary = t.get("sprint", {})
	if not QuadroSprint.corrida(sprint) or s.dia < int(sprint["inicio_dia"]):
		return
	sprint["decorridos"] = clampi(s.dia - int(sprint["inicio_dia"]) + 1, 0, int(sprint["dias"]))
	if s.dia >= int(sprint["fim_dia"]):
		if t.has("entregas") and not (t["entregas"].get("pendente", {}) as Dictionary).is_empty():
			Releases.concluir_pendente(s)
		if t.has("eventos_dinamicos"):
			EventosDinamicos.fechar_dia(s)
		t["resumo"] = "Dia de descanso."
		_encerrar_sprint_v2(s, s.dia + 1)
		_registrar_historico(s, true)

static func pode_dormir(s: GameState) -> bool:
	var j: Dictionary = s.trabalho.get("jornada", {})
	return j.get("local", "casa") == "casa" and j.get("fase", "") != "trajeto"

static func viajar(s: GameState, modo: String, volta: bool = false) -> Array[String]:
	if Progressao.gate_pendente(s):
		return []
	preparar(s)
	if s.emprego.is_empty() or not dia_util(s):
		return []
	var j: Dictionary = s.trabalho["jornada"]
	if volta:
		if j["fase"] != "retorno":
			return []
	elif j["fase"] != "pronto" or remoto(s) or s.minuto >= int(horario(s)["fim"]):
		return []
	if not Transporte.pode_viajar(s, modo, volta):
		return []
	var tentativas := "tentativas_volta" if volta else "tentativas_ida"
	var tentativa := int(j.get(tentativas, 0))
	if modo == "app":
		j[tentativas] = tentativa + 1
		if Transporte.cancela(s, tentativa, volta):
			j["cancelamento_comprovado"] = true
			_nota(s, "Motorista cancelou após 20 min. Sem cobrança. Peça outro ou troque o transporte.")
			var eventos := _gastar(s, 20, 0, 5)
			eventos.append_array(["motorista_cancelou", "trabalho_atualizado"])
			return eventos
	var custo := Transporte.custo(s, modo, volta)
	if custo > 0:
		Banco.registrar(s, -custo, "%s · %s" % [Transporte.MODOS[modo]["nome"], "volta" if volta else ("combustível ida e volta" if Transporte.proprio(modo) else "ida")], "transporte")
	if not volta:
		j["transporte"] = modo
	j["volta"] = volta
	if volta:
		j["transporte_volta"] = modo
	j["fase"] = "trajeto"
	j["local"] = "rua"
	j["chegada"] = mini(GameClock.FIM_DIA, s.minuto + int(Transporte.MODOS[modo]["minutos"]))
	s.energia = maxi(0, s.energia - int(Transporte.MODOS[modo]["energia"]))
	_nota(s, "A caminho %s. Chegada prevista às %s." % ["de casa" if volta else "do trabalho", GameClock.formatar_hora(int(j["chegada"]))])
	return ["trabalho_atualizado", "banco_atualizado"]

static func desafio(s: GameState, id: int) -> Dictionary:
	if QuadroSprint.eh_v2(s.trabalho["sprint"]) or CatalogoCargos.eh_novo(QuadroSprint.nivel_do_emprego(s)):
		return QuadroSprint.criar_desafio(s, id)
	return DesafiosTrabalho.criar(s, id, s.trabalho["sprint"]["tarefas"][id]["etapa"] == "revisao")

static func agir(s: GameState, acao: String, valor: int = 0) -> Array[String]:
	if s.emprego.is_empty():
		return []
	# Distribuição inicial pendente bloqueia o expediente: sem carreira, sem trabalho e sem XP.
	if Progressao.gate_pendente(s):
		return []
	preparar(s)
	if acao != "tempo_esgotado":
		atualizar(s)
	var eventos: Array[String] = []
	var t := s.trabalho
	var j: Dictionary = t["jornada"]
	var fase := str(j["fase"])
	if acao == "esperar" and fase in ["trajeto", "aguardando"]:
		var ate := int(j["chegada"]) if fase == "trajeto" else int(horario(s)["inicio"])
		eventos.append_array(_gastar(s, maxi(0, ate - s.minuto)))
		eventos.append("trabalho_atualizado")
		return eventos
	if not dia_util(s):
		return []
	if acao == "adiar_daily":
		return AgendaTrabalho.adiar(s)
	if acao == "recusar_daily":
		return AgendaTrabalho.recusar(s)
	if acao == "daily_sem_energia":
		return _daily_sem_energia(s)
	if acao == "reuniao_sem_energia":
		return _reuniao_sem_energia(s)
	if acao == "adiar_entrada":
		# "Agora não": o relógio volta a andar; entrar depois do início conta atraso real.
		if not decisao_entrada_pendente(s):
			return []
		j["entrada_adiada"] = true
		return ["trabalho_atualizado"]
	if acao == "esperar_daily" and fase == "quadro":
		var a: Dictionary = j["agenda_daily"]
		if a["status"] not in ["agendada", "adiada"]:
			return []
		eventos.append_array(_gastar(s, maxi(0, int(a["proxima"]) - s.minuto)))
		eventos.append("trabalho_atualizado")
		return eventos
	if not EventosDinamicos.decisao_obrigatoria(s).is_empty() \
			and acao in ["tarefa", "pausa", "almoco", "cumprir", "interrupcao", "encerrar"]:
		_nota(s, "Há uma decisão pendente em Eventos e incidentes.")
		return []
	if t.has("eventos_dinamicos") and not (EventosDinamicos.estado(s).get("pendente", {}) as Dictionary).is_empty() \
			and acao in ["tarefa", "pausa", "almoco", "cumprir", "interrupcao"]:
		_nota(s, "Há uma ação interrompida pela daily. Conclua a reunião para continuar.")
		return []
	if acao == "entrar_daily" and AgendaTrabalho.pode_entrar(s):
		var sem_energia := motivo_energia_daily(s)
		if not sem_energia.is_empty():
			_nota(s, sem_energia)
			return []
		if not j.get("iniciou", false):
			_entrar(s)
		var retorno := str(j.get("retorno_justificativa", "quadro")) if j["fase"] == "justificativa" else str(j["fase"])
		j["retorno_daily"] = retorno
		j["agenda_daily"]["status"] = "em_andamento"
		j["agenda_daily"]["alerta"] = false
		if j["fase"] == "justificativa":
			j["retorno_justificativa"] = "daily"
		else:
			j["fase"] = "daily"
		EventosDinamicos.criar_daily(s)
		return ["trabalho_atualizado"]
	if acao == "justificar" and fase == "justificativa" and valor in [0, 1, 2]:
		var comprovado: bool = j.get("cancelamento_comprovado", false)
		var bonus: int = 2 if valor == 0 else ((4 if comprovado else -3) if valor == 1 else -4)
		_confianca(s, bonus)
		Desempenho.registrar_justificativa(s, valor)
		s.estresse = clampi(s.estresse + (-3 if bonus > 0 else 4), 0, 100)
		t["daily_pendente"] = false
		j["justificou"] = true
		j["fase"] = str(j.get("retorno_justificativa", "quadro"))
		j.erase("retorno_justificativa")
		var resposta := "Assumiu o atraso e combinou um plano. O chefe valorizou a transparência." if valor == 0 else (("Cancelamento confirmado. O chefe aceitou o imprevisto." if comprovado else "Não há corrida cancelada. A desculpa não convenceu.") if valor == 1 else "Culpar o colega não entregou o ticket nem a desculpa.")
		_nota(s, "%s Confiança: %s%d." % [resposta, "+" if bonus > 0 else "", bonus])
		eventos.append_array(_gastar(s, 5))
		eventos.append("trabalho_atualizado")
		return eventos
	if acao == "home" and fase == "pronto" and not remoto(s) and int(t.get("pedido_dia", 0)) != s.dia and s.minuto < int(horario(s)["inicio"]):
		t["pedido_dia"] = s.dia
		var autorizado := posmod(s.semente + s.dia, 5) < 3
		if autorizado:
			t["home_dia"] = s.dia
		_nota(s, "Home office autorizado hoje. A VPN acredita na sua história." if autorizado else "Pedido negado. O chefe precisa ver sua cadeira ocupada.")
		return ["trabalho_atualizado"]
	if acao == "iniciar" and pode_iniciar(s):
		_entrar(s)
		return ["trabalho_atualizado"]
	if acao == "continuar_hora_extra":
		return JornadaFlexivel.continuar(s)
	if acao == "encerrar" and j.get("iniciou", false) and not j["fechada"]:
		if JornadaFlexivel.ativa():
			return JornadaFlexivel.encerrar(s)
		_fechar_dia(s)
		return ["trabalho_atualizado"]
	if j["fechada"] or (s.minuto >= int(horario(s)["fim"]) and not JornadaFlexivel.em_hora_extra(s)):
		return []
	if t.has("entregas") and not (t["entregas"].get("pendente", {}) as Dictionary).is_empty() \
			and acao in ["tarefa", "pausa", "almoco", "cumprir", "interrupcao"]:
		_nota(s, "Há uma entrega interrompida pela daily. Conclua a reunião para continuar.")
		return []
	if acao == "onboarding" and fase == "onboarding" and valor in [0, 1, 2]:
		var custo_onboarding := 3
		if EnergiaAtividade.ativa():
			custo_onboarding = custo_reuniao(s, "onboarding", valor)
			if custo_onboarding > 0 and not EnergiaAtividade.motivo(s, custo_onboarding).is_empty():
				_nota(s, EnergiaAtividade.motivo(s, custo_onboarding))
				return []
		t["onboarding"] = true
		t["manual"] = valor == 0
		j["fase"] = "quadro"
		_confianca(s, 3 if valor == 0 else -3)
		_nota(s, "Acesso liberado. O manual ajuda a revisar: teste antes do deploy." if valor == 0 else "Pulou o manual. Agora todo erro é uma descoberta.")
		eventos.append_array(_gastar(s, 30 if valor != 2 else 5, custo_onboarding))
	elif acao == "daily" and fase == "daily" and valor in [0, 1, 2]:
		if not motivo_energia_daily(s).is_empty():
			_nota(s, motivo_energia_daily(s))
			return []
		if not EventosDinamicos.daily_permitida(s, valor):
			_nota(s, "Esta opção não está mais disponível. Escolha outra.")
			return []
		var resultado_daily := EventosDinamicos.responder_daily(s, valor)
		j["daily"] = true
		j["agenda_daily"]["status"] = "concluida"
		j["agenda_daily"]["alerta"] = false
		j["fase"] = str(j.get("retorno_daily", "quadro"))
		j.erase("retorno_daily")
		# Lote 3: o minigame aberto antes da daily continua de onde parou; os 15 min da
		# reunião não comem o cronômetro nem o bloco de 90 min.
		if j["fase"] == "desafio" and j.has("desafio"):
			var aberto: Dictionary = j["desafio"]
			if aberto.has("prazo"):
				aberto["prazo"] = int(aberto["prazo"]) + DURACAO_DAILY
			if aberto.has("inicio"):
				aberto["inicio"] = int(aberto["inicio"]) + DURACAO_DAILY
		_confianca(s, -3 if valor == 2 else 2)
		Desempenho.registrar_daily(s, valor)
		j["ajuda"] = valor == 1
		_nota(s, str(colega(s)["fala"]) if valor == 1 else "Daily concluída. Os cinco minutinhos custaram quinze.")
		if not resultado_daily.is_empty():
			_nota(s, resultado_daily)
		var daily := Balanceamento.desgaste("daily")
		if EnergiaAtividade.ativa():
			daily["energia"] = EnergiaAtividade.custo("daily")
		var reacao_daily := RpgSocial.reagir(s, "daily:%s:%d" % [str(s.trabalho.get("vinculo", "")), s.dia], "daily")
		if not reacao_daily.is_empty():
			_nota(s, reacao_daily)
		eventos.append_array(_gastar(s, DURACAO_DAILY, int(daily["energia"]), int(daily["estresse"]) + (Balanceamento.DAILY_CONFLITO_ESTRESSE if valor == 2 else 0), true))
		eventos.append_array(_retomar_saldo(s))
		if EnergiaAtividade.ativa() and str(j["fase"]) == "desafio" and j.has("desafio"):
			var retomado: Dictionary = j["desafio"]
			var card_retomado: Dictionary = t["sprint"]["tarefas"][int(retomado["tarefa"])]
			var motivo_retomada := EnergiaAtividade.motivo(s, EnergiaAtividade.custo_etapa(s, card_retomado, retomado))
			if not motivo_retomada.is_empty():
				j["fase"] = "quadro"
				_nota(s, EnergiaAtividade.texto("retomada_bloqueada", {"motivo": motivo_retomada}))
	elif acao == "tarefa" and fase == "quadro":
		var tarefas: Array = t["sprint"]["tarefas"]
		var sem_energia_bloco := s.energia < 10 and not EnergiaAtividade.ativa()
		if valor < 0 or valor >= tarefas.size() or tarefas[valor]["etapa"] == "concluida" or sem_energia_bloco or AgendaTrabalho.bloqueia_bloco(s) or s.minuto > JornadaFlexivel.limite_acoes(s) - 90:
			return []
		var tarefa: Dictionary = tarefas[valor]
		if tarefa.has("responsavel") and not EquipeExpediente.ativa(s):
			Equipe.liberar(EquipeExpediente.estado(s), tarefa)
		if EnergiaAtividade.ativa():
			var motivo_card := ContinuidadeExpediente.motivo_card(s, tarefa)
			if not motivo_card.is_empty():
				_nota(s, motivo_card)
				return []
		if Releases.ativa(s) and QuadroSprint.eh_deploy(tarefa):
			return []
		if Releases.ativa(s) and (j.has("saldo_acao") or not (Releases.estado_entrega(s).get("pendente", {}) as Dictionary).is_empty()):
			return []
		# Retoma o mesmo desafio se o jogador voltou ao quadro sem responder.
		if j.has("desafio") and int(j["desafio"].get("tarefa", -1)) == valor:
			j["fase"] = "desafio"
			return ["trabalho_atualizado"]
		j["desafio"] = desafio(s, valor)
		if EnergiaAtividade.ativa():
			j["desafio"]["energia_total"] = EnergiaAtividade.base_card(s, tarefa)
			j["desafio"]["etapa_anterior"] = str(tarefa["etapa"])
			j["desafio"]["etapas_pagas"] = 0
		tarefa.erase("resultado_aplicado")
		if tarefa["etapa"] != "revisao":
			tarefa["etapa"] = "andamento"
		j["fase"] = "desafio"
	elif acao == "voltar_desafio" and fase == "desafio":
		# Não avalia, não gera bug e não concede XP. O desafio permanece para retomar.
		j["fase"] = "quadro"
		return ["trabalho_atualizado"]
	elif acao == "cancelar_desafio" and fase == "desafio" and EnergiaAtividade.ativa():
		var aberto_c: Dictionary = j.get("desafio", {})
		if aberto_c.is_empty() or EnergiaAtividade.executou(aberto_c) or int(aberto_c.get("passo", 0)) > 0:
			return []
		var card_c: Dictionary = t["sprint"]["tarefas"][int(aberto_c["tarefa"])]
		card_c["etapa"] = str(aberto_c.get("etapa_anterior", "andamento"))
		j.erase("desafio")
		j["fase"] = "quadro"
		_nota(s, EnergiaAtividade.texto("cancelado"))
		return ["trabalho_atualizado"]
	elif acao == "selecionar" and fase == "desafio":
		var d: Dictionary = j["desafio"]
		if valor < 0 or valor >= d["opcoes"].size() or d.get("eliminadas", []).has(valor):
			return []
		d["selecao"] = valor
	elif acao == "poder" and fase == "desafio":
		if valor == 3 and EnergiaAtividade.ativa() and j.has("desafio"):
			var dp: Dictionary = j["desafio"]
			var cp: Dictionary = t["sprint"]["tarefas"][int(dp["tarefa"])]
			if not EnergiaAtividade.motivo(s, EnergiaAtividade.custo_etapa(s, cp, dp)).is_empty():
				return []
		if not DesafiosTrabalho.poder(s, valor):
			return []
		if valor == 3:
			return agir(s, "responder", int(j["desafio"]["correta"]))
	elif acao in ["responder", "tempo_esgotado"] and j.has("desafio") and fase in ["desafio", "quadro"]:
		var atual: Dictionary = j["desafio"]
		if acao == "tempo_esgotado":
			if not atual.has("prazo") or s.minuto < int(atual["prazo"]):
				return []
			valor = -1
		elif valor < 0 or valor >= atual["opcoes"].size() or atual.get("eliminadas", []).has(valor):
			return []
		if atual.has("prazo") and s.minuto >= int(atual["prazo"]):
			valor = -1
		if int(atual.get("inicio", s.minuto)) > JornadaFlexivel.limite_acoes(s) - 90:
			j.erase("desafio")
			j["fase"] = "quadro"
			_nota(s, "O horário acabou para este bloco. A tarefa continua na próxima jornada.")
			return ["trabalho_atualizado"]
		var d: Dictionary = j["desafio"]
		if d.get("aplicado", false):
			return []
		var tarefa: Dictionary = t["sprint"]["tarefas"][int(d["tarefa"])]
		if EnergiaAtividade.ativa():
			var motivo_exec := EnergiaAtividade.motivo(s, EnergiaAtividade.custo_etapa(s, tarefa, d))
			if valor == -1 and (not EnergiaAtividade.executou(d) or not motivo_exec.is_empty()):
				tarefa["etapa"] = str(d.get("etapa_anterior", tarefa["etapa"])) if not EnergiaAtividade.executou(d) else "andamento"
				j.erase("desafio")
				j["fase"] = "quadro"
				_nota(s, EnergiaAtividade.texto("expirado"))
				return ["trabalho_atualizado"]
			if not motivo_exec.is_empty():
				_nota(s, motivo_exec)
				return []
		if d.get("tipo", "") == "pipeline" and valor >= 0:
			d["fluxo"].append(str(d["opcoes"][valor]))
			d["qualidade"] = maxi(int(d["qualidade"]), 0 if valor == int(d["correta"]) else (1 if valor == int(d["parcial"]) else 2))
			if int(d["passo"]) < 2:
				if EnergiaAtividade.ativa():
					EnergiaAtividade.cobrar_etapa(s, tarefa, d)
				d["passo"] = int(d["passo"]) + 1
				DesafiosTrabalho.preparar_pipeline(d)
				return ["trabalho_atualizado"]
			valor = int(d["correta"]) if int(d["qualidade"]) == 0 else (int(d["parcial"]) if int(d["qualidade"]) == 1 else posmod(int(d["correta"]) + 2, 4))
		var acertou := valor == int(d["correta"])
		var parcial := valor >= 0 and valor == int(d.get("parcial", -2))
		d["aplicado"] = true
		# F7: todo resultado de ticket limpa o crédito anterior, inclusive bug, deploy,
		# errada e tempo esgotado — _pagar_xp só grava quando há XP novo.
		s.trabalho.erase("ultimo_xp")
		if QuadroSprint.eh_v2(t["sprint"]):
			# Expediente V2: um desafio decide o card. Correta conclui; parcial conclui com 2 bugs;
			# errada (ou tempo esgotado) não conclui e abre 10 bugs. Bugs viram card de retrabalho.
			var resposta := "correta" if acertou else ("parcial" if parcial else "errada")
			var r := QuadroSprint.aplicar_resultado(s, int(d["tarefa"]), resposta)
			if bool(tarefa.get("equipe", false)) and int(r["bug_card"]) >= 0:
				t["sprint"]["tarefas"][int(r["bug_card"])]["equipe"] = true
			Desempenho.registrar_tentativa(s, tarefa, resposta, r)
			if r["concluiu"]:
				EventosDinamicos.concluir_card(s, tarefa)
				ContinuidadeExpediente.concluir_card(s, tarefa)
			if r["concluiu"] and str(tarefa.get("tipo", "atividade")) not in ["bug", QuadroSprint.TIPO_DEPLOY]:
				Consequencias.registrar_entrega(s)
				j["entregas"] = int(j["entregas"]) + 1
				# Lote 3: XP é a única recompensa de progressão (50 por ponto, uma vez por atividade).
				eventos.append_array(_pagar_xp(s, tarefa))
			_confianca(s, 1 if acertou else (-1 if parcial else -2))
			s.humor = clampi(s.humor + (3 if acertou else (0 if parcial else -3)), 0, 100)
		elif acertou or parcial:
			if tarefa["etapa"] == "revisao" and acertou:
				Consequencias.registrar_entrega(s)
				tarefa["bug"] = false
				tarefa["etapa"] = "concluida"
				j["entregas"] = int(j["entregas"]) + 1
				t["sprint"]["entregas"] = int(t["sprint"]["entregas"]) + 1
			else:
				tarefa["etapa"] = "revisao"
			if parcial:
				tarefa["bug"] = true
			_confianca(s, 1 if acertou else -1)
			if acertou:
				s.humor = clampi(s.humor + 3, 0, 100)
		else:
			_confianca(s, -2)
			s.humor = clampi(s.humor - 3, 0, 100)
		if not QuadroSprint.eh_v2(t["sprint"]):
			tarefa["tentativas"] = int(tarefa["tentativas"]) + 1
		j["blocos"] = int(j["blocos"]) + 1
		j.erase("desafio")
		j["fase"] = "interrupcao" if int(j["blocos"]) == 2 and not j["interrupcao"] else "quadro"
		if QuadroSprint.eh_v2(t["sprint"]):
			if bool(d.get("deploy", false)):
				_nota(s, (("Deploy no ar. A sprint continua até o fim do prazo. " if QuadroSprint.corrida(t["sprint"]) else "Deploy no ar. O review da sprint sai no fim do expediente e a próxima começa amanhã. ") if acertou
					else "Deploy falhou e voltou pelo rollback. Nada quebrou em produção, mas o card voltou para A fazer. ") + str(d["explicacao"]))
			else:
				_nota(s, ("Boa! Concluída sem bug. " if acertou else ("Concluída, mas abriu 2 bugs. " if parcial else ("Tempo esgotado: 10 bugs. " if valor == -1 else "Não concluiu e abriu 10 bugs. "))) + str(d["explicacao"]))
				if Releases.ativa(s):
					Releases.sincronizar(s)
					if QuadroSprint.meta_cumprida(t["sprint"]) and str(Releases.atual(s).get("estado", "")) == "em_desenvolvimento":
						_nota(s, "Atividades concluídas: a release está disponível para preparação. A sprint continua até o fim do prazo. " + str(s.trabalho.get("aviso", "")))
				elif QuadroSprint.garantir_deploy(t["sprint"]):
					_nota(s, "Backlog zerado antes do prazo: o card de deploy apareceu no A fazer. " + str(s.trabalho.get("aviso", "")))
		else:
			_nota(s, ("Boa! " if acertou else ("Funciona, mas gerou bug. Corrija na revisão. " if parcial else ("Tempo esgotado. " if valor == -1 else "Retrabalho. "))) + str(d["explicacao"]))
		# Desgaste pela tabela central (Balanceamento): complexidade pelos pontos do card, card de
		# bug é retrabalho. Correta, parcial ou errada desgastam igual; o erro já cobra em bugs.
		var reducao := (4 if t.get("manual", false) else 0) + (int(colega(s)["ajuda"]) if j.get("ajuda", false) else 0)
		var chave := Balanceamento.chave_trabalho(int(tarefa.get("pontos", 1)), str(tarefa.get("tipo", "atividade")) == "bug")
		var custo := Balanceamento.energia_trabalho(chave, reducao)
		if EnergiaAtividade.ativa():
			custo = EnergiaAtividade.base_etapa(s, tarefa, d)
		var estresse_bloco := int(Balanceamento.desgaste(chave)["estresse"])
		eventos.append_array(_gastar(s, mini(maxi(0, 90 - (s.minuto - int(d.get("inicio", s.minuto)))), JornadaFlexivel.limite_acoes(s) - s.minuto), custo, estresse_bloco, true))
	elif acao == "interrupcao" and fase == "interrupcao" and valor in [0, 1, 2]:
		var custo_interrupcao := 2
		if EnergiaAtividade.ativa():
			custo_interrupcao = custo_reuniao(s, "interrupcao", valor)
			if custo_interrupcao > 0 and not EnergiaAtividade.motivo(s, custo_interrupcao).is_empty():
				_nota(s, EnergiaAtividade.motivo(s, custo_interrupcao))
				return []
		j["interrupcao"] = true
		j["fase"] = "quadro"
		_nota(s, ["Você ajudou o colega. A reunião ganhou ata e perdeu o mistério.", "Alinhou para depois. O foco sobreviveu.", "Ignorou o chamado. O colega mandou um 'oi sumido'."][valor])
		_confianca(s, [2, 1, -3][valor])
		Desempenho.registrar_colega(s, valor)
		var reacao_colega := RpgSocial.reagir(s, "interrupcao:%s:%d" % [str(s.trabalho.get("vinculo", "")), s.dia], "conversa")
		if not reacao_colega.is_empty():
			_nota(s, reacao_colega)
		eventos.append_array(_gastar(s, [30, 5, 0][valor], custo_interrupcao, [0, 1, 4][valor]))
	elif acao == "pausa" and fase == "quadro" and int(j["pausas"]) < 2:
		j["pausas"] = int(j["pausas"]) + 1
		s.humor = clampi(s.humor + 3, 0, 100)
		JornadaFlexivel.quebrar_sequencia(s)
		eventos.append_array(_gastar(s, 15, -15, -5))
		_nota(s, "Pausa feita. O café não resolve o legado, mas ajuda.")
	elif acao == "almoco" and fase == "quadro" and not j["almoco"]:
		j["almoco"] = true
		s.humor = clampi(s.humor + 5, 0, 100)
		JornadaFlexivel.quebrar_sequencia(s)
		eventos.append_array(_gastar(s, 60, -25, -8))
		_nota(s, "Almoço concluído. Uma hora sem mastigar requisito.")
	elif acao == "cumprir" and fase == "quadro":
		var proximo := EventosDinamicos.proximo_minuto(s)
		if proximo > s.minuto and not EventosDinamicos.candidatos(s).is_empty():
			eventos.append_array(_gastar(s, proximo - s.minuto))
		else:
			var alvo := JornadaFlexivel.limite_acoes(s) if JornadaFlexivel.em_hora_extra(s) else int(horario(s)["fim"])
			var custo_cumprir := 5
			if EnergiaAtividade.ativa() and custo_cumprir_restante(s) == 0:
				custo_cumprir = 0
			eventos.append_array(_gastar(s, maxi(0, alvo - s.minuto), custo_cumprir, 2, true))
	else:
		return []
	eventos.append("trabalho_atualizado")
	return eventos


# ---------- Energia (ADR 0039) ----------

static func custo_daily(s: GameState) -> int:
	return EnergiaAtividade.efetivo(s, EnergiaAtividade.custo("daily"), DURACAO_DAILY)


static func motivo_energia_daily(s: GameState) -> String:
	if not EnergiaAtividade.ativa():
		return ""
	return EnergiaAtividade.motivo(s, custo_daily(s))


## Onboarding e call do colega mantêm o custo anterior; a saída da chamada não cobra.
static func custo_reuniao(_s: GameState, tipo: String, valor: int) -> int:
	return 0 if valor == 2 else EnergiaAtividade.mantido(tipo)


## Encerrar o expediente nunca fica bloqueado. Sem energia suficiente, não há cobrança.
static func custo_cumprir_restante(s: GameState) -> int:
	var alvo := JornadaFlexivel.limite_acoes(s) if JornadaFlexivel.em_hora_extra(s) else int(horario(s)["fim"])
	var custo := EnergiaAtividade.efetivo(s, EnergiaAtividade.mantido("cumprir"), maxi(0, alvo - s.minuto))
	return custo if EnergiaAtividade.motivo(s, custo).is_empty() else 0


## Saída explícita da daily quando falta energia.
static func _daily_sem_energia(s: GameState) -> Array[String]:
	if motivo_energia_daily(s).is_empty():
		return []
	var j: Dictionary = s.trabalho["jornada"]
	var a: Dictionary = j.get("agenda_daily", {})
	var status := str(a.get("status", ""))
	if j.get("fechada", false) or status not in ["convocada", "adiada", "em_andamento"]:
		return []
	if status == "em_andamento":
		if str(j.get("fase", "")) != "daily":
			return []
		var ev := EventosDinamicos.daily(s)
		if not ev.is_empty():
			EventosDinamicos._encerrar(s, ev, "dispensado", EnergiaAtividade.texto("daily_saiu"))
		j["fase"] = str(j.get("retorno_daily", "quadro"))
		j.erase("retorno_daily")
		if str(j["fase"]) == "desafio":
			j["fase"] = "quadro"
	a["status"] = "recusada"
	a["alerta"] = false
	a["sem_energia"] = true
	_nota(s, EnergiaAtividade.texto("daily_saiu"))
	var eventos := _retomar_saldo(s)
	eventos.append("trabalho_atualizado")
	return eventos


## Motivo de falta de energia da conversa aberta. Vazio se a conversa pode seguir.
static func motivo_energia_reuniao(s: GameState) -> String:
	if not EnergiaAtividade.ativa():
		return ""
	var fase := str(s.trabalho.get("jornada", {}).get("fase", ""))
	if fase == "daily":
		return motivo_energia_daily(s)
	if fase in ["onboarding", "interrupcao"]:
		return EnergiaAtividade.motivo(s, custo_reuniao(s, fase, 0))
	return ""


## Saída do onboarding ou da call do colega só por falta de energia. Sem penalidade.
static func _reuniao_sem_energia(s: GameState) -> Array[String]:
	var j: Dictionary = s.trabalho["jornada"]
	var fase := str(j.get("fase", ""))
	if fase == "daily":
		return _daily_sem_energia(s)
	if j.get("fechada", false) or fase not in ["onboarding", "interrupcao"] or motivo_energia_reuniao(s).is_empty():
		return []
	if fase == "onboarding":
		s.trabalho["onboarding"] = true
		s.trabalho["manual"] = false
	else:
		j["interrupcao"] = true
	j["reuniao_sem_energia"] = fase
	j["fase"] = "quadro"
	_nota(s, EnergiaAtividade.texto("reuniao_saiu"))
	return ["trabalho_atualizado"]
