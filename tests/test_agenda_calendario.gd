extends "res://tests/caso_de_teste.gd"

const Agenda = preload("res://core/agenda_calendario.gd")

func partida() -> GameState:
	var s := GameState.new()
	s.dia = 8
	s.minuto = 9 * 60
	s.emprego = {"candidatura": "a", "empresa": "Codeify IT Services", "contrato": "CLT remoto", "salario": 300000, "inicio_dia": 1, "pagamento": "clt"}
	Trabalho.preparar(s)
	Banco.atualizar(s)
	return s

func por_categoria(lista: Array[Dictionary], categoria: String) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for e in lista:
		if e["categoria"] == categoria:
			r.append(e)
	return r

func achar(lista: Array[Dictionary], id: String) -> Dictionary:
	for e in lista:
		if e["id"] == id:
			return e
	return {}

func test_grades_de_quatro_cinco_e_seis_semanas() -> void:
	var casos := [[2027, 2, 4, 28], [2024, 1, 5, 31], [2024, 9, 6, 30], [2024, 2, 5, 29], [2025, 2, 5, 28], [2028, 2, 5, 29]]
	for c in casos:
		var mes: int = (int(c[0]) - 2024) * 12 + int(c[1]) - 1
		var grade: Array[int] = Agenda.grade(mes)
		igual(grade.size(), int(c[2]) * 7, str(c))
		var dias: Array[int] = []
		for i in grade.size():
			if grade[i] > 0:
				dias.append(int(Calendario.data(grade[i])["dia"]))
				igual(i % 7, GameClock.dia_da_semana(grade[i]) - 1)
		igual(dias.size(), int(c[3]), str(c))
		igual(dias[0], 1)
		igual(dias[-1], int(c[3]))
	igual(Calendario.dias_no_mes(2100, 2), 28)
	igual(Calendario.dias_no_mes(2000, 2), 29)

func test_navegacao_entre_meses_e_anos() -> void:
	var jan := Calendario.absoluto(2024, 1, 31)
	igual(Agenda.mover_mes(jan, 1), Calendario.absoluto(2024, 2, 29))
	igual(Agenda.mover_mes(Calendario.absoluto(2025, 1, 31), 1), Calendario.absoluto(2025, 2, 28))
	var dez := Calendario.absoluto(2024, 12, 15)
	igual(Agenda.mover_mes(dez, 1), Calendario.absoluto(2025, 1, 15))
	igual(Agenda.mover_mes(Calendario.absoluto(2025, 1, 15), -1), dez)
	igual(Agenda.mover_mes(5, -1), 5)

func test_expediente_daily_e_feriados() -> void:
	var s := partida()
	var hoje: Array[Dictionary] = Agenda.eventos(s, s.dia)
	igual(por_categoria(hoje, "expediente").size(), 1)
	var daily := achar(hoje, "daily:8")
	igual(daily.get("minuto"), 585)
	igual(daily.get("duracao"), 15)
	igual(daily.get("acao"), "")
	s.minuto = 585
	Trabalho.atualizar(s)
	igual(achar(Agenda.eventos(s, 8), "daily:8").get("acao"), "daily")
	igual(achar(Agenda.eventos(s, 9), "daily:9").get("acao"), "")
	s.minuto = 615
	Trabalho.atualizar(s)
	igual(achar(Agenda.eventos(s, 8), "daily:8").get("status"), "perdido")
	igual(achar(Agenda.eventos(s, 8), "daily:8").get("acao"), "")
	var feriado := Calendario.absoluto(2024, 5, 1)
	var lista: Array[Dictionary] = Agenda.eventos(s, feriado)
	igual(por_categoria(lista, "feriado").size(), 1)
	igual(por_categoria(lista, "expediente").size(), 0)
	igual(por_categoria(Agenda.eventos(s, 13), "expediente").size(), 0)

func test_integracao_ordem_e_duplicatas() -> void:
	var s := partida()
	s.candidaturas.append({"id": "c1", "empresa": "Empresa A", "etapa": "entrevista", "entrevista_em": 8 * 1440 + 600, "prazo": 10 * 1440 + 1380, "acertos": 5})
	s.candidaturas.append({"id": "c2", "empresa": "Empresa B", "etapa": "teste", "prazo": 8 * 1440 + 1380})
	s.candidaturas.append({"id": "c3", "empresa": "Empresa C", "etapa": "proposta", "proposta": {"prazo": 8 * 1440 + 1380}})
	s.trabalho["jornada"]["fase"] = "interrupcao"
	var mes: Dictionary = Agenda.intervalo(s, 1, 31)
	var ids := {}
	for dia in mes:
		var anterior := -100
		for e in mes[dia]:
			verdadeiro(not ids.has(e["id"]), "duplicado: " + str(e["id"]))
			ids[e["id"]] = true
			igual(int(e["dia"]), int(dia))
			var ordem: int = Agenda.ordem(e)
			verdadeiro(ordem >= anterior, "ordem cronológica")
			anterior = ordem
	var categorias := {}
	for dia in mes:
		for e in mes[dia]:
			categorias[e["categoria"]] = true
	for c in ["expediente", "daily", "entrevista", "reuniao", "atividade", "sprint", "conta", "pagamento", "feriado", "prazo"]:
		verdadeiro(categorias.has(c), "categoria " + c)
	igual(por_categoria(mes[15], "pagamento").size(), 1)
	igual(por_categoria(mes[30], "conta").size(), 1)
	igual(achar(mes[8], "entrevista:c1").get("acao"), "")
	s.minuto = 585
	igual(achar(Agenda.eventos(s, 8), "entrevista:c1").get("acao"), "entrevista")
	s.minuto = 661
	igual(achar(Agenda.eventos(s, 8), "entrevista:c1").get("acao"), "")

func test_contas_e_pagamentos_sem_duplicar() -> void:
	var s := partida()
	s.dividas.append({"nome": "Parcela", "parcela": 1000, "restantes": 2})
	Banco.atualizar(s)
	igual(por_categoria(Agenda.eventos(s, 30), "conta").size(), 2)
	igual(por_categoria(Agenda.eventos(s, 60), "conta").size(), 2)
	igual(por_categoria(Agenda.eventos(s, 90), "conta").size(), 1)
	igual(achar(Agenda.eventos(s, 60), "conta:aluguel:60").get("acao"), "")
	Banco.pagar_conta(s, "aluguel:30")
	igual(achar(Agenda.eventos(s, 30), "conta:aluguel:30").get("status"), "concluido")
	s.dia = 15
	Banco.atualizar(s)
	var pagamentos: Array[Dictionary] = por_categoria(Agenda.eventos(s, 15), "pagamento")
	igual(pagamentos.size(), 1)
	if not pagamentos.is_empty():
		igual(pagamentos[0]["status"], "concluido")
	var fevereiro := Calendario.absoluto(2024, 2, 29)
	igual(por_categoria(Agenda.eventos(s, fevereiro), "pagamento").size(), 1)

func test_consulta_nao_altera_estado_e_save_preserva_eventos() -> void:
	var s := partida()
	var antes := JSON.stringify(s.to_dict())
	for mes in range(0, 14):
		Agenda.intervalo(s, Calendario.inicio_mes(mes), Calendario.fim_mes(mes))
	igual(JSON.stringify(s.to_dict()), antes)
	var dados: Dictionary = JSON.parse_string(antes)
	var carregado := GameState.from_dict(dados)
	igual(JSON.stringify(Agenda.intervalo(carregado, 1, 31)), JSON.stringify(Agenda.intervalo(s, 1, 31)))
	igual(int(carregado.to_dict()["schema_version"]), GameState.SCHEMA_VERSION)

func test_dia_vazio_e_save_sem_jornada() -> void:
	var s := GameState.new()
	igual(Agenda.eventos(s, 2).size(), 0)
	s.dia = 2
	s.emprego = {"candidatura": "a", "contrato": "PJ remoto", "inicio_dia": 1}
	var antes := JSON.stringify(s.to_dict())
	igual(por_categoria(Agenda.eventos(s, 2), "daily").size(), 1)
	igual(JSON.stringify(s.to_dict()), antes)
	s.fim_de_jogo = {"tipo": "burnout"}
	Banco.emitir_contas(s)
	for e in Agenda.eventos(s, 30):
		igual(e["acao"], "")
