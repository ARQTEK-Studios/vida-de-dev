extends "res://tests/caso_de_teste.gd"
## Entrada unificada no expediente (ADR 0027).

func partida(contrato: String = "CLT remoto", id: String = "emprego1") -> GameState:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	s.dia = 8 # segunda-feira
	s.minuto = 510
	s.emprego = {"candidatura": id, "empresa": "Firma do Café", "cargo": "Desenvolvedor", "contrato": contrato,
		"escala": "Seg a sex, 9h às 18h", "inicio_dia": 1, "salario": 270000, "pagamento": "clt", "chefe": "",
		"dias_de_trabalho": [1, 2, 3, 4, 5]}
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	Trabalho.preparar(s)
	return s


func test_consulta_nao_altera_estado_e_respeita_janela() -> void:
	var s := partida()
	s.minuto = 509
	var antes := JSON.stringify(s.to_dict())
	var e := EntradaTrabalho.consultar(s, "emprego1")
	igual(str(e["estado"]), "indisponivel")
	igual(int(e["proximo"]["minuto"]), 510)
	igual(JSON.stringify(s.to_dict()), antes, "consulta sem gravar")
	s.minuto = 510
	e = EntradaTrabalho.consultar(s, "emprego1")
	igual(str(e["estado"]), "disponivel")
	igual(int(e["atraso"]), 0)
	s.minuto = 552
	igual(int(EntradaTrabalho.consultar(s, "emprego1")["atraso"]), 12)
	s.trabalho = {}
	antes = JSON.stringify(s.to_dict())
	igual(str(EntradaTrabalho.consultar(s, "emprego1")["estado"]), "disponivel", "jornada ainda não preparada")
	igual(JSON.stringify(s.to_dict()), antes, "consulta não prepara a jornada")


func test_entrada_remota_por_id_sem_duplicar() -> void:
	var s := partida()
	var antes := JSON.stringify(s.to_dict())
	verdadeiro(EntradaTrabalho.iniciar(s, "outro").is_empty(), "id desconhecido")
	igual(JSON.stringify(s.to_dict()), antes)
	verdadeiro(not EntradaTrabalho.iniciar(s, "emprego1").is_empty())
	igual(int(s.trabalho["jornada"]["entrada_minuto"]), 510)
	igual(int(s.trabalho["jornada"]["atraso"]), 0)
	igual(str(EntradaTrabalho.consultar(s, "emprego1")["estado"]), "continuar")
	verdadeiro(EntradaTrabalho.iniciar(s, "emprego1").is_empty(), "não inicia duas vezes")


func test_inativos_e_sem_emprego() -> void:
	var vazio := Simulation.nova_partida({"semente": 42})
	igual(EntradaTrabalho.listar(vazio).size(), 0)
	verdadeiro(EntradaTrabalho.iniciar(vazio, "emprego_atual").is_empty())
	var s := partida()
	s.emprego["inicio_dia"] = 10
	igual(str(EntradaTrabalho.consultar(s, "emprego1")["estado"]), "inativo")
	verdadeiro(EntradaTrabalho.iniciar(s, "emprego1").is_empty())
	igual(int(EntradaTrabalho.consultar(s, "emprego1")["proximo"]["dia"]), 10)
	s.emprego["inicio_dia"] = 1
	s.candidaturas.append({"id": "emprego1", "etapa": "encerrada"})
	igual(str(EntradaTrabalho.consultar(s, "emprego1")["estado"]), "inativo")
	verdadeiro(EntradaTrabalho.iniciar(s, "emprego1").is_empty())
	s.candidaturas.clear()
	s.emprego = {}
	igual(str(EntradaTrabalho.consultar(s, "emprego1")["estado"]), "inativo", "contrato encerrado")


func test_hibrido_define_modalidade_por_dia() -> void:
	var s := partida("CLT híbrido")
	for dia in range(8, 13):
		s.dia = dia
		s.minuto = 510
		Trabalho.preparar(s)
		var e := EntradaTrabalho.consultar(s, "emprego1")
		var remoto := dia in [9, 11]
		igual(bool(e["remoto"]), remoto, "dia %d" % dia)
		igual(str(e["modalidade"]), "Híbrido · remoto hoje" if remoto else "Híbrido · presencial hoje")
		igual(Trabalho.aviso_entrada(s), 510 if remoto else 420)
	s.dia = 8
	s.minuto = 510
	Trabalho.preparar(s)
	s.trabalho["home_dia"] = 8
	verdadeiro(bool(EntradaTrabalho.consultar(s, "emprego1")["remoto"]), "home office autorizado")


func test_transporte_usa_regras_existentes() -> void:
	var s := partida("CLT presencial")
	s.minuto = 420
	s.veiculos = ["moto"]
	var e := EntradaTrabalho.consultar(s, "emprego1")
	igual(str(e["estado"]), "disponivel")
	verdadeiro(EntradaTrabalho.iniciar(s, "emprego1").is_empty(), "presencial exige transporte")
	var opcoes := EntradaTrabalho.transportes(s, "emprego1")
	igual(opcoes.size(), 5, "volta a pé não aparece na ida")
	for o in opcoes:
		var modo := str(o["modo"])
		igual(bool(o["disponivel"]), Transporte.pode_viajar(s, modo, false), modo)
		igual(int(o["custo"]), Transporte.custo(s, modo, false), modo)
		igual(int(o["chegada"]), 420 + int(Transporte.MODOS[modo]["minutos"]), modo)
		igual(int(o["energia"]), int(Transporte.MODOS[modo]["energia"]), modo)
	var saldo := s.saldo
	var energia := s.energia
	verdadeiro(EntradaTrabalho.viajar(s, "outro", "moto").is_empty())
	verdadeiro(EntradaTrabalho.viajar(s, "emprego1", "carro").is_empty(), "veículo não comprado")
	verdadeiro(not EntradaTrabalho.viajar(s, "emprego1", "moto").is_empty())
	igual(s.saldo, saldo - Transporte.custo(s, "moto", false))
	igual(s.energia, energia - 7)
	verdadeiro(EntradaTrabalho.viajar(s, "emprego1", "moto").is_empty(), "não cobra duas vezes")
	igual(str(EntradaTrabalho.consultar(s, "emprego1")["estado"]), "continuar")


func test_proximo_horario_e_retorno() -> void:
	var s := partida("CLT híbrido")
	s.dia = 12 # sexta
	s.minuto = 1080
	Trabalho.atualizar(s)
	var e := EntradaTrabalho.consultar(s, "emprego1")
	igual(str(e["estado"]), "indisponivel")
	igual(int(e["proximo"]["dia"]), 15, "próxima segunda")
	igual(int(e["proximo"]["minuto"]), 420)
	s.dia = 8
	s.minuto = 510
	Trabalho.preparar(s)
	s.trabalho["jornada"]["fase"] = "retorno"
	s.trabalho["jornada"]["local"] = "escritorio"
	s.trabalho["jornada"]["fechada"] = true
	igual(str(EntradaTrabalho.consultar(s, "emprego1")["estado"]), "continuar", "retorno para casa")


func test_varios_contextos_iniciam_somente_o_selecionado() -> void:
	var a := partida("CLT remoto", "a")
	var b := partida("CLT remoto", "b")
	b.emprego["empresa"] = "Outra Firma"
	var contextos: Array[GameState] = [a, b]
	var lista := EntradaTrabalho.listar_contextos(contextos)
	igual(EntradaTrabalho.disponiveis(lista).size(), 2)
	igual(EntradaTrabalho.conflitos(lista).size(), 1)
	var antes := JSON.stringify(a.to_dict())
	var alvo := EntradaTrabalho.contexto(contextos, "b")
	verdadeiro(not EntradaTrabalho.iniciar(alvo, "b").is_empty())
	igual(JSON.stringify(a.to_dict()), antes, "outro contrato intacto")
	verdadeiro(bool(b.trabalho["jornada"]["iniciou"]))


func test_agora_nao_e_save_existente() -> void:
	var s := partida()
	Trabalho.atualizar(s)
	verdadeiro(not EntradaTrabalho.adiar(s, "emprego1").is_empty())
	verdadeiro(not Trabalho.decisao_entrada_pendente(s))
	var d := s.to_dict()
	var lido := GameState.from_dict(JSON.parse_string(JSON.stringify(d)))
	igual(int(d["schema_version"]), GameState.SCHEMA_VERSION)
	verdadeiro(not Trabalho.decisao_entrada_pendente(lido), "convite dispensado não volta")
	igual(str(EntradaTrabalho.consultar(lido, "emprego1")["estado"]), "disponivel")
	lido.emprego.erase("candidatura")
	lido.trabalho = {}
	igual(str(EntradaTrabalho.listar(lido)[0]["id"]), "emprego_atual", "save antigo sem candidatura")
