extends "res://tests/caso_de_teste.gd"
const AppVagas = preload("res://scenes/celular/app_vagas.gd")
## ARQ-79 item 1: andamento da candidatura — textos para N = 0, 1, 3 dias desde o
## dia_envio, save antigo sem dia_envio e ghosting (sem_resposta) idêntico à
## candidatura normal (enviada).


func _estado(dia: int) -> GameState:
	var s := Simulation.nova_partida({"origem": "bootcamp", "semente": 7, "regiao_grupo": "brasil", "regiao_lugar": "Paraíba"})
	s.dia = dia
	return s


func test_andamento_n0_n1_n3() -> void:
	var s := _estado(5)
	igual(AppVagas.texto_andamento(s, {"dia_envio": 5, "etapa": "enviada"}), "Enviada hoje", "N=0")
	igual(AppVagas.texto_andamento(s, {"dia_envio": 4, "etapa": "enviada"}), "Enviada há 1 dia", "N=1")
	igual(AppVagas.texto_andamento(s, {"dia_envio": 2, "etapa": "enviada"}), "Enviada há 3 dias", "N=3")


func test_andamento_sem_dia_envio() -> void:
	var s := _estado(5)
	igual(AppVagas.texto_andamento(s, {"etapa": "enviada"}), "Enviada", "save sem dia_envio")


func test_andamento_ghosted_igual_ao_normal() -> void:
	var s := _estado(6)
	var normal := AppVagas.texto_andamento(s, {"dia_envio": 3, "etapa": "enviada"})
	var ghost := AppVagas.texto_andamento(s, {"dia_envio": 3, "etapa": "sem_resposta"})
	igual(ghost, normal, "sem_resposta deve parecer enviada")
	igual(ghost, "Enviada há 3 dias")


func test_textos_do_card_e_do_andamento_existem_no_catalogo() -> void:
	# Item 2: o card da vaga mostra o requisito com texto do catálogo.
	verdadeiro(not CatalogoLinkadao.texto("card.requisito", "").is_empty(), "card.requisito")
	verdadeiro(CatalogoLinkadao.texto("card.requisito", "").contains("%s"), "card.requisito tem %s")
	verdadeiro(not CatalogoLinkadao.texto("andamento.hoje", "").is_empty(), "andamento.hoje")
	verdadeiro(not CatalogoLinkadao.texto("andamento.um_dia", "").is_empty(), "andamento.um_dia")
	verdadeiro(CatalogoLinkadao.texto("andamento.dias", "").contains("%d"), "andamento.dias tem %d")
	verdadeiro(not CatalogoLinkadao.texto("andamento.sem_data", "").is_empty(), "andamento.sem_data")
