extends "res://tests/caso_de_teste.gd"
const ApoioCarreira = preload("res://tests/apoio_carreira.gd")
## Contratos V2: modelo de exibição. Só leitura; nada aqui muda save, saldo ou confiança.


func _proposta(s: GameState, vaga_id := "technorte_jr", mudancas := {}) -> Dictionary:
	var v := Catalogo.vaga(vaga_id).duplicate(true)
	v.merge(mudancas, true)
	ApoioCarreira.qualificar(s, v)
	ProcessoSeletivo.candidatar(s, v)
	var c := ProcessoSeletivo.situacao(s, str(v["id"]))
	c["etapa"] = "entrevista"
	ProcessoSeletivo.registrar_entrevista(s, c["id"], 100, 0)
	return c


func test_sem_contrato() -> void:
	var s := GameState.new()
	var lista := ContratosV2.contratos(s)
	igual(lista.size(), 0)
	igual(ContratosV2.total_contratado(lista), 0)
	verdadeiro(not ContratosV2.motivo_expediente(s, lista, "").is_empty(), "sem contrato bloqueia o atalho")
	igual(ContratosV2.sobreposicoes(lista).size(), 0)


func test_um_contrato_com_id_estavel_e_campos() -> void:
	var s := GameState.new()
	var c := _proposta(s)
	Contratacao.aceitar(s, c["id"])
	var lista := ContratosV2.contratos(s)
	igual(lista.size(), 1)
	var k: Dictionary = lista[0]
	igual(k["id"], c["id"], "id é a candidatura, não o nome nem o índice")
	igual(k["empresa"], c["empresa"])
	igual(k["salario"], int(c["proposta"]["salario"]))
	igual(k["regime"], "CLT")
	igual(k["modalidade"], "Presencial")
	igual(k["status"], ContratosV2.STATUS_AGUARDANDO, "antes do início")
	igual(ContratosV2.total_contratado(lista), 0, "aguardando início não entra no total")
	verdadeiro(ContratosV2.motivo_expediente(s, lista, k["id"]).begins_with("Este contrato começa em"))
	s.dia = int(k["inicio_dia"])
	lista = ContratosV2.contratos(s)
	igual(lista[0]["status"], ContratosV2.STATUS_ATIVO)
	igual(ContratosV2.total_contratado(lista), int(c["proposta"]["salario"]))
	igual(ContratosV2.ativos(lista), 1)
	igual(ContratosV2.contrato(lista, c["id"])["empresa"], c["empresa"])
	igual(ContratosV2.contrato(lista, c["empresa"]), {}, "nome da empresa não seleciona")


func test_atalho_de_expediente_respeita_dia_util() -> void:
	var s := GameState.new()
	var c := _proposta(s)
	Contratacao.aceitar(s, c["id"])
	s.dia = int(s.emprego["inicio_dia"])
	var lista := ContratosV2.contratos(s)
	igual(ContratosV2.motivo_expediente(s, lista, c["id"]), "", "dia útil libera o atalho")
	while Trabalho.dia_util(s):
		s.dia += 1
	igual(ContratosV2.motivo_expediente(s, lista, c["id"]), "Hoje não há expediente neste contrato.")
	verdadeiro(not ContratosV2.motivo_expediente(s, lista, "outro").is_empty(), "id desconhecido não abre")


func test_soma_e_sobreposicao_com_varios_vinculos() -> void:
	# O jogo ainda não cria dois vínculos; o modelo já soma e avisa para o lote futuro.
	var a := {"id": "c1", "empresa": "VendeEx", "salario": 670000, "status": "ativo", "dias": [1, 2, 3, 4, 5], "inicio_min": 540, "fim_min": 1080}
	var b := {"id": "c2", "empresa": "NuBug", "salario": 750000, "status": "ativo", "dias": [1, 3], "inicio_min": 600, "fim_min": 1140}
	var c := {"id": "c3", "empresa": "Madrugada", "salario": 100000, "status": "aguardando", "dias": [6], "inicio_min": 0, "fim_min": 300}
	var lista: Array[Dictionary] = [a, b, c]
	igual(ContratosV2.total_contratado(lista), 1420000)
	igual(ContratosV2.ativos(lista), 2)
	var avisos := ContratosV2.sobreposicoes(lista)
	igual(avisos.size(), 1)
	verdadeiro(avisos[0].contains("VendeEx") and avisos[0].contains("NuBug"))
	b["dias"] = [6]
	igual(ContratosV2.sobreposicoes(lista).size(), 0, "dias diferentes não se sobrepõem")


func test_propostas_pendentes_e_respondidas() -> void:
	var s := GameState.new()
	var c1 := _proposta(s)
	var c2 := _proposta(s, "kaboom_jr")
	var pendentes := ContratosV2.propostas(s)
	igual(pendentes.size(), 2)
	igual(pendentes[0]["id"], c1["id"])
	igual(pendentes[0]["prazo_dia"], 3)
	verdadeiro(int(pendentes[0]["salario"]) > 0)
	Contratacao.recusar(s, c2["id"])
	igual(ContratosV2.propostas(s).size(), 1)
	var resp := ContratosV2.propostas_respondidas(s)
	igual(resp.size(), 1)
	igual(resp[0]["situacao"], "Recusada")
	Contratacao.aceitar(s, c1["id"])
	igual(ContratosV2.propostas(s).size(), 0)
	var situacoes := {}
	for r in ContratosV2.propostas_respondidas(s):
		situacoes[r["id"]] = r["situacao"]
	igual(situacoes.get(c1["id"], ""), "Aceita")
	igual(situacoes.get(c2["id"], ""), "Recusada")


func test_leitura_nao_muda_estado() -> void:
	var s := GameState.new()
	var c := _proposta(s)
	Contratacao.aceitar(s, c["id"])
	var antes := JSON.stringify(s.to_dict())
	var lista := ContratosV2.contratos(s)
	ContratosV2.propostas(s)
	ContratosV2.propostas_respondidas(s)
	ContratosV2.motivo_expediente(s, lista, c["id"])
	igual(JSON.stringify(s.to_dict()), antes, "selecionar e ler não consome tempo, energia nem confiança")


func test_textos_de_apoio() -> void:
	igual(ContratosV2.texto_dias([1, 2, 3, 4, 5]), "Seg a Sex")
	igual(ContratosV2.texto_dias([1, 3, 5]), "Seg, Qua, Sex")
	igual(ContratosV2.regime("PJ remoto"), "PJ")
	igual(ContratosV2.modalidade("CLT híbrido"), "Híbrido")
	igual(ContratosV2.frase("jornada", "abc"), ContratosV2.frase("jornada", "abc"), "frase estável")
	verdadeiro(not ContratosV2.frase("varios", "x").is_empty())
