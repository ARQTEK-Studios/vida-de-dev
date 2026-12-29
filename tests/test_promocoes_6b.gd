extends "res://tests/caso_de_teste.gd"
## ADR 0037: política de promoção do D20, transições, oportunidades e requisitos (6B).

const P := preload("res://tests/apoio_promocoes.gd")


func test_flag_desligada() -> void:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MotorD20.CAMINHO))["feature_flags"]
	igual(bool(f["promocoes_v1"]), false)
	var antes := P.ligar()
	MotorD20.dados()["feature_flags"]["promocoes_v1"] = false
	var s := P.partida()
	verdadeiro(not bool(Promocoes.avaliar(s, "senior", "", 20)["ok"]))
	verdadeiro(not s.emprego.has("promocoes"))
	verdadeiro(Promocoes.ao_novo_dia(s).is_empty())
	MotorD20.dados()["feature_flags"]["promocoes_v1"] = true
	MotorD20.dados()["feature_flags"]["desempenho_v1"] = false
	verdadeiro(not Promocoes.ativa(), "depende do desempenho")
	P.restaurar(antes)


func test_vinte_faces() -> void:
	for desempenho in [0, 25, 50, 75, 100]:
		var bonus := floori(desempenho * 11 / 100.0)
		igual(MotorD20.bonus_promocao(desempenho), bonus)
		var p := MotorD20.previa_promocao(desempenho)
		igual(int(p["dificuldade"]), 20)
		for face in range(1, 21):
			var r := MotorD20.calcular_promocao(p, face)
			var esperado := "sucesso" if face + bonus >= 20 else "falha"
			if face <= 8:
				esperado = "falha_critica"
			elif face == 20:
				esperado = "sucesso_critico"
			igual(str(r["resultado"]), esperado, "desempenho %d face %d" % [desempenho, face])
			igual(int(r["total"]), face + bonus)
	verdadeiro(MotorD20.calcular_promocao(MotorD20.previa_promocao(50), 0).is_empty())
	verdadeiro(MotorD20.calcular_promocao(MotorD20.previa_promocao(50), 21).is_empty())


func test_probabilidades_exatas() -> void:
	var tabela := {0: [5, 55, 40], 25: [15, 45, 40], 50: [30, 30, 40], 75: [45, 15, 40], 100: [60, 0, 40]}
	for desempenho: int in tabela:
		var p := MotorD20.previa_promocao(desempenho)
		var f: Dictionary = p["faces"]
		var t: Array = tabela[desempenho]
		igual(int(p["probabilidade"]), int(t[0]), "aprovação %d" % desempenho)
		igual(int(f["falha"]) * 5, int(t[1]), "falha %d" % desempenho)
		igual(int(f["falha_critica"]) * 5, int(t[2]), "falha crítica %d" % desempenho)
		igual(int(f["sucesso_critico"]) * 5, 5)


func test_desempenho_maximo_com_falha_critica() -> void:
	var p := MotorD20.previa_promocao(100)
	igual(int(p["bonus_tecnico"]), 11)
	for face in range(1, 9):
		igual(str(MotorD20.calcular_promocao(p, face)["resultado"]), "falha_critica")
	igual(str(MotorD20.calcular_promocao(p, 9)["resultado"]), "sucesso")


func test_politicas_social_e_operacional_intactas() -> void:
	var p := {"bonus_tecnico": 30, "bonus_contexto": 0, "dificuldade": 10}
	igual(str(MotorD20.calcular(p, 1)["resultado"]), "falha_critica")
	igual(str(MotorD20.calcular(p, 2)["resultado"]), "sucesso")
	igual(str(MotorD20.calcular_social(p, 4)["resultado"]), "falha_critica")
	igual(str(MotorD20.calcular_social(p, 5)["resultado"]), "sucesso")


func test_sorteio_independente_e_sem_reroll() -> void:
	var antes := P.ligar()
	var s := P.partida()
	var r := MotorD20.registrar_promocao(s, "promocao:x:1", 50, "c")
	igual(int(r["tentativa"]["dado"]), MotorD20.sortear(s.semente, "promocao:x:1"))
	var de_novo := MotorD20.registrar_promocao(s, "promocao:x:1", 100, "c", 20)
	verdadeiro(bool(de_novo["repetida"]))
	igual(int(de_novo["tentativa"]["dado"]), int(r["tentativa"]["dado"]))
	var criticas := 0
	for i in 4000:
		if MotorD20.sortear(42, "promocao:amostra:%d" % i) <= 8:
			criticas += 1
	verdadeiro(criticas > 1450 and criticas < 1750, "distribuição próxima de 40%%: %d" % criticas)
	P.restaurar(antes)


func test_transicoes_nao_lineares_e_configuraveis() -> void:
	var antes := P.ligar()
	igual(Promocoes.transicoes("pleno"), ["senior"] as Array[String])
	verdadeiro(Promocoes.transicoes("senior").size() > 1, "sênior abre mais de um caminho")
	igual(Promocoes.trilha("especialista"), "tecnica")
	igual(Promocoes.trilha("tech_lead"), "lideranca")
	for id in CatalogoCargos.dados()["cargos"]:
		verdadeiro((Promocoes.dados()["transicoes"] as Dictionary).has(id), "transição de %s" % id)
	Promocoes.dados()["transicoes"]["pleno"] = ["senior", "tech_lead", "inexistente", "pleno"]
	igual(Promocoes.transicoes("pleno"), ["senior", "tech_lead"] as Array[String])
	var s := P.partida()
	igual((Promocoes.resumo(s)["cargos"] as Array).size(), 2)
	verdadeiro(not bool(Promocoes.avaliar(s, "cto", "", 20)["ok"]), "fora das transições")
	P.restaurar(antes)


func test_nivel_geral_nao_define_cargo() -> void:
	var antes := P.ligar()
	var s := P.partida()
	Progressao.conceder_xp(s, 100000, "teste:nivel")
	igual(Promocoes.cargo_atual(s), "pleno")
	P.restaurar(antes)


func test_sucesso_critico_sem_requisitos() -> void:
	var antes := P.ligar()
	P.abrir_oportunidades()
	var s := P.partida("zapfood_pl", false)
	verdadeiro(not bool(Promocoes.avaliar_cargo(s, "senior")["atende"]))
	verdadeiro(bool(Promocoes.resumo(s)["disponivel"]), "pode solicitar sem requisitos")
	var r := Promocoes.avaliar(s, "senior", "", 20)
	verdadeiro(bool(r["ok"]))
	igual(str(r["resultado"]["resultado"]), "sucesso_critico")
	igual(str(r["resultado"]["categoria"]), "sem_habilidades")
	verdadeiro(Promocoes.proposta(s).is_empty())
	igual(Promocoes.cargo_atual(s), "pleno")
	P.restaurar(antes)


func test_sem_oportunidade_e_restricao_empresa() -> void:
	var antes := P.ligar()
	P.abrir_oportunidades(0)
	var s := P.partida()
	var r := Promocoes.avaliar(s, "senior", "", 20)
	igual(str(r["resultado"]["categoria"]), "sem_oportunidade")
	verdadeiro(Promocoes.proposta(s).is_empty())
	P.abrir_oportunidades(100)
	MotorD20.dados()["feature_flags"]["empresas_v1"] = true
	var t := P.partida()
	Empresas.novo_dia(t)
	verdadeiro(not Empresas.derivados(t).is_empty())
	Promocoes.dados()["oportunidades"]["abertura_minima"] = 101
	igual(str(Promocoes.avaliar_cargo(t, "senior")["bloqueio"]), "restricao_empresa")
	Promocoes.dados()["oportunidades"]["abertura_minima"] = 0
	Promocoes.dados()["requisitos"]["tempo_minimo_dias"] = 10
	igual(str(Promocoes.avaliar_cargo(t, "senior")["bloqueio"]), "sem_tempo")
	Promocoes.dados()["requisitos"]["tempo_minimo_dias"] = 0
	t.emprego["salario"] = Promocoes.faixa_salarial(t, "senior")[1]
	igual(str(Promocoes.avaliar_cargo(t, "senior")["bloqueio"]), "sem_aumento")
	P.restaurar(antes)


func test_oportunidade_estavel_no_ciclo() -> void:
	var antes := P.ligar()
	var s := P.partida()
	var a := Promocoes.oportunidade(s, "senior")
	s.dia = int(a["ate"])
	igual(Promocoes.oportunidade(s, "senior"), a)
	s.dia += 1
	igual(int(Promocoes.oportunidade(s, "senior")["ciclo"]), int(a["ciclo"]) + 1)
	P.restaurar(antes)


func test_feed_continua_fechado() -> void:
	var antes := P.ligar()
	verdadeiro(CatalogoCargos.novos_disponiveis().is_empty())
	P.restaurar(antes)
