extends "res://tests/caso_de_teste.gd"
## ADR 0035: Negociação Salarial V1.


func _flags(ligar: bool) -> void:
	var f: Dictionary = MotorD20.dados()["feature_flags"]
	f["rpg_social_v1"] = ligar
	f["negociacao_salarial_v1"] = ligar
	f["jornada_flexivel_v2"] = ligar
	f["banco_horas_v1"] = ligar
	f["empresas_v1"] = false


func _partida(pagamento := "clt") -> GameState:
	_flags(true)
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	s.dia = 8
	s.energia = 80
	s.estresse = 10
	s.emprego = {"candidatura": "emprego1", "vaga": "zapfood_pl", "empresa": "ZapFood", "cargo": "Pleno Mobile",
		"nivel": "pleno", "contrato": "CLT remoto" if pagamento == "clt" else "PJ remoto",
		"escala": "Seg a sex, 9h às 18h", "inicio_dia": 1, "salario": 300000, "pagamento": pagamento, "chefe": "tito"}
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	Trabalho.preparar(s)
	Banco.atualizar(s)
	return s


func _face(s: GameState, resultado: String, argumento := "entregas") -> int:
	var p := RpgSocial.previa(s, "salario", NegociacaoSalarial.modificadores(s, argumento))
	for face in range(1, 21):
		if str(MotorD20.calcular_social(p, face)["resultado"]) == resultado:
			return face
	return 0


func _negociar(s: GameState, resultado: String) -> Dictionary:
	var face := _face(s, resultado)
	verdadeiro(face > 0, "há face para %s" % resultado)
	return RpgSocial.negociar_salario(s, face, "entregas")


func _folha(s: GameState, mes: int) -> Dictionary:
	for f in s.folhas:
		if int(f["mes"]) == mes and str(f["candidatura"]) == "emprego1":
			return f
	return {}


func test_flag_desligada() -> void:
	var s := _partida()
	_flags(false)
	verdadeiro(not NegociacaoSalarial.ativa(), "flag desligada por padrão")
	verdadeiro(not bool(RpgSocial.negociar_salario(s, 20)["ok"]), "sem flag não negocia")
	verdadeiro(not s.emprego.has("negociacao_salarial"), "sem flag não grava")
	MotorD20.dados()["feature_flags"]["negociacao_salarial_v1"] = true
	verdadeiro(not NegociacaoSalarial.ativa(), "depende do RPG Social")
	_flags(false)


func test_quatro_resultados() -> void:
	var esperado := {"sucesso_critico": 330000, "sucesso": 315000, "falha": 300000, "falha_critica": 300000}
	for resultado: String in esperado:
		var s := _partida()
		var r := _negociar(s, resultado)
		var reg: Dictionary = r["resultado"]
		igual(str(reg["resultado"]), resultado)
		igual(int(reg["salario_depois"]), int(esperado[resultado]), resultado)
		igual(int(s.emprego["salario"]), 300000, "sem efeito imediato")
		igual(int(r["tentativa"]["dificuldade"]), 18)
		igual(int(s.trabalho["confianca"]), 57 if resultado == "falha_critica" else 60)
		verdadeiro(not str(reg["fala"]).contains("{"), "fala preenchida")
	_flags(false)


func test_cooldown_e_duplicidade() -> void:
	var s := _partida()
	_negociar(s, "falha")
	var de_novo := RpgSocial.negociar_salario(s, 20, "entregas")
	verdadeiro(not bool(de_novo["ok"]), "sem segunda negociação")
	s.dia = 8 + 89
	verdadeiro(not bool(NegociacaoSalarial.resumo(s)["disponivel"]), "89 dias ainda bloqueia")
	s.dia = 8 + 90
	Banco.atualizar(s)
	verdadeiro(bool(NegociacaoSalarial.resumo(s)["disponivel"]), "90 dias libera")
	_negociar(s, "sucesso")
	igual(NegociacaoSalarial.historico(s).size(), 2)
	_flags(false)


func test_vigencia_clt_e_pj() -> void:
	for pagamento in ["clt", "dia_10", "quinto_util"]:
		var s := _partida(pagamento)
		var mes := Banco.mes_de(s.dia)
		var reg: Dictionary = _negociar(s, "sucesso_critico")["resultado"]
		igual(int(reg["mes"]), mes + 1)
		igual(int(reg["vigencia_dia"]), Calendario.inicio_mes(mes + 1))
		s.dia = Calendario.fim_mes(mes)
		Banco.atualizar(s)
		igual(int(s.emprego["salario"]), 300000, "ciclo atual intacto")
		s.dia = Calendario.inicio_mes(mes + 1)
		Banco.atualizar(s)
		igual(int(s.emprego["salario"]), 330000)
		igual(int(_folha(s, mes)["salario"]), 300000, "folha anterior sem retroativo")
		var nova := _folha(s, mes + 1)
		igual(int(nova["salario"]), 330000)
		var pago := int(nova["dia_adiantamento"]) if pagamento == "clt" else int(nova["dia_saldo"])
		igual(int(reg["pagamento_dia"]), pago, pagamento)
		s.dia = int(nova["dia_saldo"])
		Banco.atualizar(s)
		igual(int(nova["pago_adiantamento"]) + int(nova["pago_saldo"]), int(nova["liquido"]), "pagamento creditado")
		igual(int(s.emprego["salario"]), 330000, "aplicado uma vez")
	_flags(false)


func test_salto_de_meses_respeita_vigencia() -> void:
	var s := _partida()
	var mes := Banco.mes_de(s.dia)
	_negociar(s, "sucesso")
	s.dia = Calendario.inicio_mes(mes + 2)
	Banco.atualizar(s)
	igual(int(_folha(s, mes)["salario"]), 300000)
	igual(int(_folha(s, mes + 1)["salario"]), 315000)
	igual(int(_folha(s, mes + 2)["salario"]), 315000)
	_flags(false)


func test_teto_limita_e_fala_acompanha() -> void:
	var s := _partida()
	var teto := NegociacaoSalarial.teto(s)
	verdadeiro(teto > 300000, "teto do cargo existe")
	s.emprego["salario"] = teto - 10000
	var reg: Dictionary = _negociar(s, "sucesso_critico")["resultado"]
	igual(int(reg["salario_depois"]), teto)
	igual(str(reg["categoria"]), "limitado")
	verdadeiro(str(reg["fala"]).contains(NegociacaoSalarial.percentual_texto(teto - 10000, teto)), "fala usa o valor aplicado")
	var t := _partida()
	t.emprego["salario"] = teto + 5000
	var cheio: Dictionary = _negociar(t, "sucesso")["resultado"]
	igual(int(cheio["salario_depois"]), teto + 5000, "nunca reduz")
	igual(str(cheio["categoria"]), "no_teto")
	verdadeiro(NegociacaoSalarial.pendente(t).is_empty())
	t.emprego["nivel"] = ""
	t.emprego["cargo"] = "Cargo desconhecido"
	igual(NegociacaoSalarial.teto(t), 0, "cargo sem faixa não ganha teto inventado")
	_flags(false)


func test_modificadores_existentes() -> void:
	var s := _partida()
	s.trabalho["confianca"] = 90
	s.trabalho["eventos_dinamicos"] = {"reputacao": 80}
	var nomes: Array = []
	for m: Dictionary in NegociacaoSalarial.modificadores(s, "entregas"):
		nomes.append(str(m["nome"]))
	verdadeiro("confianca" in nomes and "desempenho" in nomes and "argumento" in nomes)
	verdadeiro(not NegociacaoSalarial.indicadores(s).has("financeiro"), "sem empresas_v1 não há contexto financeiro")
	MotorD20.dados()["feature_flags"]["empresas_v1"] = true
	s.emprego["empresa"] = str(CatalogoLinkadao.empresas()[0]["nome_ficticio"])
	verdadeiro(NegociacaoSalarial.indicadores(s).has("financeiro"), "orçamento derivado das empresas")
	_flags(false)


func test_persistencia_sem_nova_rolagem() -> void:
	var s := _partida()
	var reg: Dictionary = RpgSocial.negociar_salario(s, 0, "confianca")["resultado"]
	var c := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	var lido := NegociacaoSalarial.ultima(c)
	igual(str(lido["id"]), str(reg["id"]))
	igual(str(lido["fala"]), str(reg["fala"]))
	verdadeiro(lido["dia"] is int, "inteiros normalizados")
	verdadeiro(not bool(RpgSocial.negociar_salario(c, 20, "entregas")["ok"]), "carregar não rola de novo")
	_flags(false)


func test_hora_extra_mantem_valor_da_epoca() -> void:
	var s := _partida()
	BancoHoras.estado(s)["horas_regulares"] = 100
	var j: Dictionary = s.trabalho["jornada"]
	j["hora_extra"] = true
	var fim := int(Trabalho.horario(s)["fim"])
	JornadaFlexivel.registrar_trabalho(s, 60, fim)
	s.emprego["salario"] = 400000
	JornadaFlexivel.registrar_trabalho(s, 60, fim + 60)
	var dia: Dictionary = JornadaFlexivel.estado(s)["dias"][str(s.dia)]
	igual(int(dia["valor_hora"]), 3000)
	igual((dia["faixas"] as Array).size(), 2)
	var mes := Calendario.indice_mes(s.dia)
	s.dia += 1
	JornadaFlexivel.registrar_trabalho(s, 60, fim)
	var c := BancoHoras.consolidar_mes(s, mes)
	igual(int(c["minutos"]), 180)
	igual(BancoHoras.pagamento_conjunto(c, true), (3000 + 4000 + 4000) * 2)
	_flags(false)


func test_catalogo_de_falas() -> void:
	var s := _partida()
	var falas := {}
	for chefe in ["nara", "beto", "iris", "tito"]:
		s.emprego["chefe"] = chefe
		for cat in ["sucesso_critico", "sucesso", "falha", "falha_critica", "limitado", "no_teto"]:
			for i in 8:
				falas[NegociacaoSalarial._resposta(s, "%s%d" % [cat, i], cat, 100000, 105000)] = true
	verdadeiro(falas.size() >= 20, "catálogo variado")
	igual(NegociacaoSalarial.opcoes(s).size(), 3)
	_flags(false)
