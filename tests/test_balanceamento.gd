extends "res://tests/caso_de_teste.gd"
## Balanceamento de energia e estresse e regra nova de sono (2026-12-27).


func test_sono_exemplos_da_regra() -> void:
	for par in [[10, 55], [30, 75], [50, 95], [80, 100], [100, 100], [0, 45]]:
		igual(int(Balanceamento.sono(par[0], 0, false)["energia"]), par[1], "energia %d" % par[0])
	for par in [[100, 70], [80, 56], [50, 35], [20, 14], [0, 0], [33, 24], [1, 1]]:
		igual(int(Balanceamento.sono(100, par[0], false)["estresse"]), par[1], "estresse %d" % par[0])
	var r := Balanceamento.sono(80, 80, false)
	igual(int(r["delta_energia"]), 20, "só o que de fato recuperou")
	igual(int(r["delta_estresse"]), -24)


func test_apagou_soma_penalidade_e_limites() -> void:
	igual(int(Balanceamento.sono(30, 50, true)["estresse"]), 41)
	igual(int(Balanceamento.sono(30, 100, true)["estresse"]), 76)
	igual(int(Balanceamento.sono(-20, 140, false)["energia"]), 45, "entrada fora do limite é corrigida")
	igual(int(Balanceamento.sono(-20, 140, false)["estresse"]), 70)


func test_dormir_aplica_regra_sem_mexer_no_humor_do_sono() -> void:
	var s := GameState.new()
	s.energia = 30
	s.estresse = 80
	s.humor = 50
	var eventos := Simulation.dormir(s)
	verdadeiro(eventos.has("descanso_concluido"))
	igual(int(Simulation.ultimo_descanso["energia"]), 75)
	igual(int(Simulation.ultimo_descanso["estresse"]), 56)
	igual(s.energia, 75, "sem pet: nada mais mexe na energia à noite")
	# Sem pet, a noite tira 1 ou 2 de humor (regra que já existia, fora do sono); o sono não dá +4.
	verdadeiro(s.humor <= 50, "o sono não aumenta o humor")
	verdadeiro(s.energia >= 0 and s.energia <= 100 and s.estresse >= 0 and s.estresse <= 100 and s.humor >= 0 and s.humor <= 100)


func test_dormir_nao_recupera_duas_vezes_pela_mesma_acao() -> void:
	var s := GameState.new()
	s.energia = 10
	Simulation.dormir(s)
	var dia := s.dia
	igual(s.energia, 55)
	# Fora de casa (em trajeto ou no escritório) não dorme: nada muda.
	s.trabalho["jornada"] = {"dia": s.dia, "local": "escritorio", "fase": "quadro"}
	igual(Simulation.dormir(s).size(), 0)
	igual(s.energia, 55)
	igual(s.dia, dia, "sem sono, o dia não passa e nada recupera")


func test_saude_olha_o_pico_do_dia() -> void:
	var s := Simulation.nova_partida({"origem": "autodidata", "semente": 13})
	s.estresse = 90
	s.humor = 10
	var e := Simulation.dormir(s)
	verdadeiro(s.estresse < 90, "o sono reduziu o estresse")
	verdadeiro(e.has("alerta_saude") and int(s.saude["dias_burnout"]) == 1, "o dia no limite ainda conta para o burnout")


func test_save_preserva_indicadores_depois_de_dormir() -> void:
	var s := GameState.new()
	s.energia = 30
	s.estresse = 80
	Simulation.dormir(s)
	var volta := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	igual(volta.energia, s.energia)
	igual(volta.estresse, s.estresse)
	igual(volta.humor, s.humor)
	verdadeiro(not s.to_dict().has("ultimo_descanso"), "o aviso do descanso não entra no save")


func test_tabela_central_e_chaves() -> void:
	igual(Balanceamento.desgaste("estudo_simples"), {"estresse": 1, "energia": 3})
	igual(Balanceamento.desgaste("trabalho_complexo"), {"estresse": 5, "energia": 9})
	igual(Balanceamento.desgaste("daily"), {"estresse": 1, "energia": 1})
	igual(Balanceamento.desgaste("retrabalho"), {"estresse": 4, "energia": 5})
	igual(Balanceamento.desgaste("nao_existe"), {"estresse": 0, "energia": 0})
	igual(Balanceamento.chave_estudo(1), "estudo_simples")
	igual(Balanceamento.chave_estudo(3), "estudo_intermediario")
	igual(Balanceamento.chave_estudo(5), "estudo_avancado")
	igual(Balanceamento.chave_trabalho(1, false), "trabalho_simples")
	igual(Balanceamento.chave_trabalho(3, false), "trabalho_intermediario")
	igual(Balanceamento.chave_trabalho(8, false), "trabalho_complexo")
	igual(Balanceamento.chave_trabalho(8, true), "retrabalho")
	igual(Balanceamento.energia_trabalho("trabalho_complexo", 0), 9)
	igual(Balanceamento.energia_trabalho("trabalho_complexo", 4), 6, "modo manual reduz na mesma proporção de antes")
	igual(Balanceamento.energia_trabalho("trabalho_simples", 14), 1, "nunca abaixo de 1")

