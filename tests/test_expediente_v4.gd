extends "res://tests/caso_de_teste.gd"
## Expediente V4: voltar ao quadro preserva o desafio; indicadores oficiais; XP único.


func partida() -> GameState:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	s.dia = 8
	s.candidaturas = [{"id": "c1", "vaga": "v-teste", "empresa": "Firma do Quadro", "cargo": "Dev Back-end Pleno", "stack": "back", "nivel": "pleno", "etapa": "contratada", "dia_resultado": 1}]
	s.emprego = {"candidatura": "c1", "empresa": "Firma do Quadro", "stack": "back", "contrato": "PJ remoto", "inicio_dia": 1}
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	Trabalho.preparar(s)
	s.minuto = 540
	Trabalho.agir(s, "iniciar")
	Trabalho.agir(s, "onboarding", 0)
	Trabalho.agir(s, "esperar_daily")
	Trabalho.agir(s, "entrar_daily")
	Trabalho.agir(s, "daily", 0)
	return s


func test_indicadores_zero_sem_divisao() -> void:
	var vazio := {"tarefas": []}
	var ind := QuadroSprint.indicadores(vazio)
	igual(int(ind["esforco"]), 0)
	igual(float(ind["progresso"]), 0.0)
	igual(int(ind["restantes"]), 0)


func test_voltar_preserva_desafio_sem_xp_nem_bug() -> void:
	var s := partida()
	s.minuto = 600
	s.energia = 100
	Trabalho.agir(s, "tarefa", 1)
	var d: Dictionary = s.trabalho["jornada"]["desafio"]
	Trabalho.agir(s, "selecionar", int(d["correta"]))
	var xp_antes := int(s.progressao["xp"])
	var cards_antes: int = s.trabalho["sprint"]["tarefas"].size()
	var prazo := int(d["prazo"])
	Trabalho.agir(s, "voltar_desafio")
	igual(str(s.trabalho["jornada"]["fase"]), "quadro")
	verdadeiro(s.trabalho["jornada"].has("desafio"), "desafio permanece")
	igual(int(s.trabalho["jornada"]["desafio"]["selecao"]), int(d["correta"]))
	igual(int(s.trabalho["jornada"]["desafio"]["prazo"]), prazo)
	igual(int(s.progressao["xp"]), xp_antes)
	igual(s.trabalho["sprint"]["tarefas"].size(), cards_antes)
	Trabalho.agir(s, "tarefa", 1)
	igual(str(s.trabalho["jornada"]["fase"]), "desafio")
	igual(int(s.trabalho["jornada"]["desafio"]["selecao"]), int(d["correta"]), "retoma a mesma seleção")
	igual(int(s.trabalho["jornada"]["desafio"]["prazo"]), prazo, "retoma o mesmo prazo")


func test_selecionar_nao_paga_xp() -> void:
	var s := partida()
	s.minuto = 600
	s.energia = 100
	var xp := int(s.progressao["xp"])
	Trabalho.agir(s, "tarefa", 1)
	var d: Dictionary = s.trabalho["jornada"]["desafio"]
	Trabalho.agir(s, "selecionar", 0)
	igual(int(s.progressao["xp"]), xp)
	igual(str(s.trabalho["sprint"]["tarefas"][1]["etapa"]), "andamento")
	verdadeiro(d.has("opcoes"))
