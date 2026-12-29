extends "res://tests/caso_de_teste.gd"
## DEV Lab V2A (ADR 0033): sprints de cinco dias corridos.

const A := preload("res://tests/apoio_entregas.gd")


func partida(dia: int = 8, contrato: Array = [1, 2, 3, 4, 5]) -> GameState:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	s.dia = dia
	s.minuto = 540
	s.candidaturas = [{"id": "c1", "vaga": "v-teste", "empresa": "Firma do Café", "cargo": "Dev", "stack": "back", "nivel": "pleno", "etapa": "contratada", "data": 1}]
	s.emprego = {"candidatura": "c1", "empresa": "Firma do Café", "stack": "back", "contrato": "PJ remoto", "inicio_dia": 1, "pais": "Brasil"}
	s.dias_de_trabalho.assign(contrato)
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	Trabalho.preparar(s)
	return s


func passar(s: GameState) -> void:
	Trabalho.fechar_antes_de_dormir(s)
	s.dia += 1
	s.minuto = 540
	Trabalho.preparar(s)


func carregar(s: GameState) -> GameState:
	return GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))


func test_cada_dia_da_semana_inicia_sprint_de_cinco_dias_corridos() -> void:
	for inicio in range(8, 15):
		var s := partida(inicio)
		var sprint: Dictionary = s.trabalho["sprint"]
		igual(int(sprint["dias"]), 5)
		igual(int(sprint["inicio_dia"]), inicio)
		igual(int(sprint["fim_dia"]), inicio + 4)
		igual(AgendaCalendario.fim_sprint(s), inicio + 4)
		for i in 5:
			igual(int(s.trabalho["sprint_numero"]), 1, "início %d, dia %d" % [inicio, s.dia])
			igual(int(s.trabalho["sprint"]["decorridos"]), i)
			igual(int(Releases.indicadores(s)["dias_restantes"]), 5 - i)
			passar(s)
		igual(int(s.trabalho["sprint_numero"]), 2)
		igual(int(s.trabalho["sprint"]["inicio_dia"]), inicio + 5)
		igual(int(s.trabalho["sprint"]["fim_dia"]), inicio + 9)
	var sexta := partida(12)
	igual(GameClock.dia_da_semana(int(sexta.trabalho["sprint"]["inicio_dia"])), 5)
	igual(GameClock.dia_da_semana(int(sexta.trabalho["sprint"]["fim_dia"])), 2)


func test_transicoes_entre_meses_e_anos() -> void:
	var datas := [[2024, 1, 30], [2024, 2, 27], [2024, 12, 30], [2025, 12, 29], [2024, 4, 29]]
	for d: Array in datas:
		var inicio := Calendario.absoluto(int(d[0]), int(d[1]), int(d[2]))
		var s := partida(inicio)
		for ciclo in 3:
			var comeco := inicio + ciclo * 5
			igual(int(s.trabalho["sprint"]["inicio_dia"]), comeco)
			igual(int(s.trabalho["sprint"]["fim_dia"]), comeco + 4)
			for i in 5:
				s = carregar(s)
				passar(s)
			igual(int(s.trabalho["sprint_numero"]), ciclo + 2)
	var ano := partida(Calendario.absoluto(2024, 12, 30))
	igual(Calendario.data(int(ano.trabalho["sprint"]["fim_dia"])), {"ano": 2025, "mes": 1, "dia": 3})


func test_descanso_conta_no_calendario_sem_exigir_trabalho() -> void:
	# Quarta a domingo: termina no domingo.
	var s := partida(10)
	for i in 3:
		passar(s)
	igual(GameClock.dia_da_semana(s.dia), 6)
	s.trabalho["confianca"] = 60
	var confianca := int(s.trabalho["confianca"])
	var falta := int(s.trabalho.get("daily_falta_dia", 0))
	for i in 2:
		verdadeiro(not Trabalho.pode_iniciar(s))
		verdadeiro(Trabalho.agir(s, "iniciar").is_empty())
		Trabalho.atualizar(s)
		var eventos := Simulation.dormir(s)
		verdadeiro(eventos.has("dia_novo"), "sono: %s; fim: %s" % [str(eventos), str(s.fim_de_jogo)])
		igual(int(s.trabalho.get("daily_falta_dia", 0)), falta)
	igual(int(s.trabalho["sprint_numero"]), 2)
	igual(int(s.trabalho["sprint"]["inicio_dia"]), 15)
	igual(int(s.trabalho["confianca"]), confianca - 8, "só o review da sprint altera a confiança")
	for e: Dictionary in AgendaCalendario.eventos(s, 14):
		verdadeiro(str(e["categoria"]) not in ["expediente", "daily"], "domingo sem expediente: " + str(e))
	var fim_registrado := false
	for e: Dictionary in AgendaCalendario.eventos(s, 14):
		if str(e["categoria"]) == "sprint":
			fim_registrado = true
	verdadeiro(fim_registrado, "agenda registra o fim da sprint no domingo")


func test_contrato_com_fim_de_semana_e_feriado() -> void:
	var sabado := partida(13, [6, 7, 1])
	igual(int(sabado.trabalho["sprint"]["planejamento"]["dias_trabalho"]), 3)
	verdadeiro(Trabalho.dia_util(sabado))
	passar(sabado)
	verdadeiro(Trabalho.dia_util(sabado))

	var normal := partida(Calendario.absoluto(2024, 4, 22))
	var feriado := partida(Calendario.absoluto(2024, 4, 29)) # 1º de maio na quarta.
	igual(int(normal.trabalho["sprint"]["planejamento"]["dias_trabalho"]), 5)
	igual(int(feriado.trabalho["sprint"]["planejamento"]["dias_trabalho"]), 4)
	verdadeiro(int(feriado.trabalho["sprint"]["capacidade"]) < int(normal.trabalho["sprint"]["capacidade"]))
	igual(int(feriado.trabalho["sprint"]["dias"]), 5)


func test_capacidade_considera_jornada_reunioes_e_descanso() -> void:
	var s := partida(8)
	s.trabalho["onboarding"] = true
	var base := QuadroSprint.calcular_capacidade(s, 8)
	igual(int(base["dias_trabalho"]), 5)
	igual(int(base["minutos_contratados"]), 5 * 540)
	igual(int(base["minutos_reunioes"]), 5 * Trabalho.DURACAO_DAILY)
	igual(int(base["minutos_almoco"]), 5 * 60)
	igual(int(base["minutos_disponiveis"]), int(base["minutos_contratados"]) - int(base["minutos_reunioes"]) - int(base["minutos_almoco"]) - int(base["minutos_release"]))

	s.trabalho["onboarding"] = false
	var onboarding := QuadroSprint.calcular_capacidade(s, 8)
	igual(int(onboarding["minutos_reunioes"]), int(base["minutos_reunioes"]) + 30)
	s.trabalho["onboarding"] = true

	var sexta := QuadroSprint.calcular_capacidade(s, 12)
	igual(int(sexta["dias_trabalho"]), 3)
	verdadeiro(int(sexta["capacidade"]) < int(base["capacidade"]))

	s.emprego["entrada_minuto"] = 540
	s.emprego["saida_minuto"] = 780
	var curta := QuadroSprint.calcular_capacidade(s, 8)
	verdadeiro(int(curta["capacidade"]) < int(base["capacidade"]))
	igual(int(s.trabalho["sprint"]["capacidade"]), int(QuadroSprint.indicadores(s.trabalho["sprint"])["planejados"]), "capacidade salva não muda no meio da sprint")


func test_sprint_sem_dias_de_trabalho_nao_pune() -> void:
	var s := partida(10, [1]) # quarta a domingo, contrato só na segunda.
	igual(int(s.trabalho["sprint"]["capacidade"]), 0)
	igual((s.trabalho["sprint"]["tarefas"] as Array).size(), 0)
	for i in 5:
		passar(s)
	igual(int(s.trabalho["sprint_numero"]), 2)
	igual(int(s.trabalho["confianca"]), 60)
	igual(int(s.trabalho["sprint"]["planejamento"]["dias_trabalho"]), 1)


func test_primeira_sprint_comeca_com_o_contrato() -> void:
	var s := partida(8)
	s.trabalho = {}
	s.emprego["inicio_dia"] = 11
	Trabalho.preparar(s)
	igual(int(s.trabalho["sprint"]["inicio_dia"]), 11)
	igual(int(s.trabalho["sprint"]["fim_dia"]), 15)
	for i in 3:
		passar(s)
		igual(int(s.trabalho["sprint"]["decorridos"]), 0)
	igual(int(s.trabalho["sprint_numero"]), 1)
	for i in 5:
		passar(s)
	igual(int(s.trabalho["sprint_numero"]), 2)


func test_fechamento_repetido_nao_duplica_review() -> void:
	var s := partida(8)
	for i in 4:
		passar(s)
	s.minuto = 1080
	Trabalho.atualizar(s)
	igual(int(s.trabalho["sprint_numero"]), 2)
	var antes := JSON.stringify(s.trabalho["sprint"])
	var historico := (s.trabalho["historico"] as Array).size()
	Trabalho.fechar_antes_de_dormir(s)
	Trabalho.atualizar(s)
	igual(JSON.stringify(s.trabalho["sprint"]), antes)
	igual((s.trabalho["historico"] as Array).size(), historico)


func test_sprint_anterior_termina_no_calendario_original() -> void:
	var flags: Dictionary = (MotorD20.dados()["feature_flags"] as Dictionary).duplicate()
	_test_sprint_anterior_termina_no_calendario_original()
	MotorD20.dados()["feature_flags"] = flags


func _test_sprint_anterior_termina_no_calendario_original() -> void:
	A.flag(true)
	var s := A.partida(false)
	QuadroSprint.aplicar_resultado(s, 0, "parcial")
	var sprint: Dictionary = s.trabalho["sprint"]
	for chave in ["calendario", "fim_dia", "capacidade", "planejamento"]:
		sprint.erase(chave)
	sprint["dias"] = 10
	sprint["decorridos"] = 7
	Releases.sincronizar(s)
	var antes: Dictionary = carregar(s).trabalho["sprint"].duplicate(true)
	s = carregar(s)
	Trabalho.preparar(s)
	igual(s.trabalho["sprint"], antes, "carregar não recalcula a sprint anterior")
	igual(AgendaCalendario.fim_sprint(s), 10)
	var pendentes := QuadroSprint.pendencias(s.trabalho["sprint"])
	var bugs: Dictionary = (Releases.estado_entrega(s)["bugs"] as Dictionary).duplicate(true)
	var xp := int(s.progressao["xp"])
	for i in 2:
		passar(s)
		igual(int(s.trabalho["sprint_numero"]), 1)
	passar(s)
	igual(int(s.trabalho["sprint_numero"]), 2)
	verdadeiro(QuadroSprint.corrida(s.trabalho["sprint"]))
	igual(int(s.trabalho["sprint"]["inicio_dia"]), 11)
	var atuais: Dictionary = {}
	for c: Dictionary in s.trabalho["sprint"]["tarefas"]:
		atuais[str(c["codigo"])] = c
	for c: Dictionary in pendentes["cards"]:
		verdadeiro(atuais.has(str(c["codigo"])), "pendência preservada " + str(c["codigo"]))
		if atuais.has(str(c["codigo"])):
			igual(int(atuais[str(c["codigo"])]["pontos"]), int(c["pontos"]))
	igual(Releases.estado_entrega(s)["bugs"], carregar_valor(bugs))
	igual(int(s.progressao["xp"]), xp)
	A.flag(true)


func carregar_valor(v: Variant) -> Variant:
	return GameState._inteiros(JSON.parse_string(JSON.stringify(v)))


func test_backlog_acima_da_capacidade_e_preservado() -> void:
	var s := partida(12)
	QuadroSprint.aplicar_resultado(s, 0, "errada")
	var pendentes := QuadroSprint.pendencias(s.trabalho["sprint"])
	for i in 5:
		s = carregar(s)
		passar(s)
	var sprint: Dictionary = s.trabalho["sprint"]
	igual((sprint["tarefas"] as Array).size(), (pendentes["cards"] as Array).size())
	for i in (pendentes["cards"] as Array).size():
		igual(sprint["tarefas"][i], carregar_valor(pendentes["cards"][i]))
	igual(sprint["features"], carregar_valor(pendentes["features"]))


func test_conclusao_antecipada_libera_release_e_preserva_xp() -> void:
	var flags: Dictionary = (MotorD20.dados()["feature_flags"] as Dictionary).duplicate()
	_test_conclusao_antecipada_libera_release_e_preserva_xp()
	MotorD20.dados()["feature_flags"] = flags


func _test_conclusao_antecipada_libera_release_e_preserva_xp() -> void:
	var s := A.partida(false)
	igual(str(Releases.atual(s)["estado"]), "em_desenvolvimento")
	A.concluir_atividades(s)
	var xp := int(s.progressao["xp"])
	verdadeiro(xp > 0)
	for c: Dictionary in s.trabalho["sprint"]["tarefas"]:
		Trabalho._pagar_xp(s, c)
	igual(int(s.progressao["xp"]), xp)
	var disponivel := false
	for a: Dictionary in Releases.atividades(s):
		if bool(a["disponivel"]):
			disponivel = true
	verdadeiro(disponivel, "sustentação disponível")
	verdadeiro(bool(A.publicar(s)["ok"]))
	igual(str(Releases.atual(s)["estado"]) in ["publicada", "em_sustentacao"], true)
	var producao: Dictionary = (Releases.estado_entrega(s)["producao"] as Dictionary).duplicate(true)
	for i in 4:
		s = carregar(s)
		passar(s)
		igual(int(s.trabalho["sprint_numero"]), 1)
	passar(s)
	igual(int(s.trabalho["sprint_numero"]), 2)
	igual(str(Releases.estado_entrega(s)["producao"]["versao"]), str(producao["versao"]))
	igual(int(s.progressao["xp"]), xp)


func test_planejamento_respeita_capacidade_em_todas_as_variacoes() -> void:
	var s := partida(8)
	var variacoes := {}
	for numero in range(1, 21):
		var sprint := QuadroSprint.criar_sprint(s, numero)
		var total := 0
		var codigos := {}
		for c: Dictionary in sprint["tarefas"]:
			total += int(c["pontos"])
			verdadeiro(not codigos.has(str(c["codigo"])))
			codigos[str(c["codigo"])] = true
		igual(total, int(sprint["capacidade"]))
		verdadeiro((sprint["tarefas"] as Array).size() <= int(sprint["planejamento"]["blocos"]))
		var plano: Array = []
		for f: Dictionary in sprint["features"]:
			plano.append(int(f["pontos"]))
		variacoes[str(plano)] = true
	verdadeiro(variacoes.size() > 1, "planejamento varia entre sprints")


func test_data_avancada_recupera_sprint_vencida_uma_vez() -> void:
	var s := partida(8)
	s.dia = 14
	Trabalho.preparar(s)
	igual(int(s.trabalho["sprint_numero"]), 2)
	igual(int(s.trabalho["sprint"]["inicio_dia"]), 13)
	igual(int(s.trabalho["sprint"]["decorridos"]), 1)
	Trabalho.preparar(s)
	igual(int(s.trabalho["sprint_numero"]), 2)
