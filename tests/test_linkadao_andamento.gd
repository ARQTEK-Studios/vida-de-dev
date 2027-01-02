extends "res://tests/caso_de_teste.gd"
## ARQ-79 item 1: textos do andamento para N = 0, 1, 2 e 3 dias, save antigo sem dia_envio e
## candidatura ignorada (flag oculta sem_resposta) idêntica à normal.
## A regra fica em core/: o rodar_testes não tem autoloads e não compila a cena do celular.


func _estado(dia: int) -> GameState:
	var s := Simulation.nova_partida({"origem": "bootcamp", "semente": 7, "regiao_grupo": "brasil", "regiao_lugar": "Paraíba"})
	s.dia = dia
	return s


func _enviada(dia_envio: int, ignorada := false) -> Dictionary:
	return {"etapa": "enviada", "dia_envio": dia_envio, "sem_resposta": ignorada}


func test_andamento_por_dias() -> void:
	var s := _estado(5)
	igual(Linkadao.texto_andamento(s, _enviada(5)), "Em análise · enviada hoje", "N=0")
	igual(Linkadao.texto_andamento(s, _enviada(4)), "Em análise · enviada há 1 dia", "N=1")
	igual(Linkadao.texto_andamento(s, _enviada(3)), "Em análise · enviada há 2 dias", "N=2")
	igual(Linkadao.texto_andamento(s, _enviada(2)), "Em análise · enviada há 3 dias", "N=3")


func test_andamento_nunca_negativo() -> void:
	igual(Linkadao.texto_andamento(_estado(5), _enviada(6)), "Em análise · enviada hoje", "envio no futuro")


func test_andamento_sem_dia_envio() -> void:
	igual(Linkadao.texto_andamento(_estado(5), {"etapa": "enviada"}), "Em análise", "save sem dia_envio")


func test_andamento_ignorada_igual_a_normal() -> void:
	var s := _estado(6)
	var normal := Linkadao.texto_andamento(s, _enviada(3, false))
	igual(Linkadao.texto_andamento(s, _enviada(3, true)), normal, "a flag oculta não muda o texto")
	igual(normal, "Em análise · enviada há 3 dias")
