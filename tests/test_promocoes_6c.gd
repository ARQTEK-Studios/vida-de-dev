extends "res://tests/caso_de_teste.gd"
## ADR 0038: reunião, proposta e alteração contratual da promoção (6C).

const P := preload("res://tests/apoio_promocoes.gd")


func _inicio() -> Dictionary:
	var antes := P.ligar()
	P.abrir_oportunidades()
	return antes


func _proposta(s: GameState, resultado := "sucesso") -> Dictionary:
	var f := P.face(s, "senior", resultado)
	verdadeiro(f > 0, "face para %s" % resultado)
	var r := Promocoes.avaliar(s, "senior", "", f)
	verdadeiro(bool(r["ok"]), str(r))
	return Promocoes.proposta(s)


func _folha(s: GameState, mes: int) -> Dictionary:
	for f in s.folhas:
		if int(f["mes"]) == mes and str(f["candidatura"]) == str(s.emprego["candidatura"]):
			return f
	return {}


func test_quatro_resultados() -> void:
	var antes := _inicio()
	for resultado in MotorD20.RESULTADOS:
		var s := P.partida()
		var salario := int(s.emprego["salario"])
		var confianca := int(s.trabalho["confianca"])
		var p := _proposta(s, resultado)
		var reg := Promocoes.ultima(s)
		igual(str(reg["resultado"]), resultado)
		igual(p.is_empty(), resultado.begins_with("falha"), resultado)
		igual(Promocoes.cargo_atual(s), "pleno", "sem aceite o cargo não muda")
		igual(int(s.emprego["salario"]), salario)
		igual(int(s.trabalho["confianca"]), confianca, "confiança não muda sem aprovação")
		verdadeiro(not str(reg["fala"]).contains("{"), str(reg["fala"]))
		verdadeiro(not MotorD20.tentativa(s, str(reg["id"])).is_empty(), "D20 registrado")
	P.restaurar(antes)


func test_confianca_configuravel() -> void:
	var antes := _inicio()
	igual(int(Promocoes.dados()["confianca_falha_critica"]), 0)
	Promocoes.dados()["confianca_falha_critica"] = -2
	var s := P.partida()
	var c := int(s.trabalho["confianca"])
	Promocoes.avaliar(s, "senior", "", 1)
	igual(int(s.trabalho["confianca"]), c - 2)
	P.restaurar(antes)


func test_cooldown_e_reroll() -> void:
	var antes := _inicio()
	var s := P.partida()
	Promocoes.avaliar(s, "senior", "", 1)
	var id := str(Promocoes.ultima(s)["id"])
	var t := P.carregar(s)
	igual(str(Promocoes.ultima(t)["id"]), id)
	verdadeiro(not bool(Promocoes.avaliar(t, "senior", "", 20)["ok"]), "sem reroll após carregar")
	t.dia += 29
	verdadeiro(not bool(Promocoes.resumo(t)["disponivel"]))
	t.dia += 1
	verdadeiro(bool(Promocoes.resumo(t)["disponivel"]))
	P.restaurar(antes)


func test_argumentos_do_historico() -> void:
	var antes := _inicio()
	var s := P.partida()
	var d := Desempenho.estado(s)
	var sp := Desempenho._sprint(d, 1)
	sp["entregas"] = 7
	sp["fechada"] = true
	sp["cumprida"] = true
	Desempenho._daily(d, s.dia, "concluida")
	var ops := Promocoes.opcoes(s, "senior")
	igual(ops.size(), 3)
	igual(Promocoes.opcoes(s, "senior"), ops, "ordem estável")
	var vistos := {}
	for i in 12:
		s.emprego["promocoes"] = {"total": i, "historico": [], "carreira": [], "proposta": {}, "convite": {}}
		for o: Dictionary in Promocoes.opcoes(s, "senior"):
			vistos[str(o["id"])] = str(o["texto"])
			verdadeiro(not str(o["texto"]).contains("{"))
	verdadeiro(str(vistos.get("qualidade", "")).contains("7"), "usa as entregas registradas")
	verdadeiro(not bool(Promocoes.avaliar(s, "senior", "inexistente", 20)["ok"]))
	P.restaurar(antes)


func test_aceite_vigencia_e_folha() -> void:
	var antes := _inicio()
	for vaga in ["zapfood_pl", "datacaju_pl"]:
		var s := P.partida(vaga)
		var salario := int(s.emprego["salario"])
		var p := _proposta(s)
		var id := str(p["id"])
		var faixa := Promocoes.faixa_salarial(s, "senior")
		var novo := int(p["salario"])
		verdadeiro(novo > salario and novo >= faixa[0] and novo <= faixa[1], "dentro da faixa")
		verdadeiro(not str(p["responsabilidades"]).is_empty())
		var vig := Promocoes.vigencia(s)
		var mes_atual := Banco.mes_de(s.dia)
		verdadeiro(bool(Promocoes.aceitar(s, id)["ok"]))
		igual(Promocoes.cargo_atual(s), "senior")
		igual(str(s.emprego["cargo"]), str(p["titulo"]))
		igual(int(s.emprego["salario"]), salario, "salário espera a vigência")
		igual(QuadroSprint.nivel_do_emprego(s), "pleno", "expediente mantém o nível anterior")
		verdadeiro(not bool(Promocoes.aceitar(s, id)["ok"]), "sem aplicação duplicada")
		var t := P.carregar(s)
		verdadeiro(not bool(Promocoes.aceitar(t, id)["ok"]), "sem duplicidade após carregar")
		igual((Promocoes.estado(t)["carreira"] as Array).size(), 1)
		t.dia = int(vig["vigencia_dia"])
		Banco.atualizar(t)
		igual(int(t.emprego["salario"]), novo)
		igual(int(_folha(t, mes_atual)["salario"]), salario, "folha anterior preservada")
		igual(int(_folha(t, int(vig["mes"]))["salario"]), novo)
		verdadeiro(bool(Promocoes.estado(t)["carreira"][0]["aplicado"]))
		verdadeiro(NegociacaoSalarial.pendente(t).is_empty())
		t.dia = int(vig["pagamento_dia"])
		var saldo := t.saldo
		Banco.atualizar(t)
		verdadeiro(t.saldo > saldo, "pagamento creditado")
		var msgs := 0
		for m in t.mensagens:
			if str(m.get("acao", {}).get("tipo", "")) == "promocao":
				msgs += 1
		igual(msgs, 2, "notificações de proposta e aceite")
	P.restaurar(antes)


func test_recusa() -> void:
	var antes := _inicio()
	var s := P.partida()
	var p := _proposta(s)
	verdadeiro(bool(Promocoes.recusar(s, str(p["id"]))["ok"]))
	igual(Promocoes.cargo_atual(s), "pleno")
	igual(str(Promocoes.ultima(s)["situacao"]), "recusada")
	verdadeiro(NegociacaoSalarial.pendente(s).is_empty())
	verdadeiro(not bool(Promocoes.aceitar(s, str(p["id"]))["ok"]))
	P.restaurar(antes)


func test_negociacao_da_proposta() -> void:
	var antes := _inicio()
	Promocoes.dados()["negociacao"]["desempenho_minimo"] = 0
	var s := P.partida()
	var p := _proposta(s)
	var valor := int(p["salario"])
	var r := Promocoes.negociar(s, str(p["id"]))
	igual(str(r["categoria"]), "negociada")
	verdadeiro(int(p["salario"]) > valor)
	verdadeiro(not bool(Promocoes.negociar(s, str(p["id"]))["ok"]), "uma negociação")
	Promocoes.aceitar(s, str(p["id"]))
	igual(int(NegociacaoSalarial.pendente(s)["salario"]), int(p["salario"]))
	Promocoes.dados()["negociacao"]["desempenho_minimo"] = 101
	var t := P.partida()
	var q := _proposta(t)
	var v2 := int(q["salario"])
	igual(str(Promocoes.negociar(t, str(q["id"]))["categoria"]), "mantida")
	igual(int(q["salario"]), v2)
	P.restaurar(antes)


func test_critico_melhora_posicao() -> void:
	var antes := _inicio()
	var a := _proposta(P.partida(), "sucesso")
	var b := _proposta(P.partida(), "sucesso_critico")
	verdadeiro(int(b["salario"]) > int(a["salario"]))
	P.restaurar(antes)


func test_conflito_com_reajuste_pendente() -> void:
	var antes := _inicio()
	var f: Dictionary = MotorD20.dados()["feature_flags"]
	f["rpg_social_v1"] = true
	f["negociacao_salarial_v1"] = true
	var s := P.partida()
	var r := RpgSocial.negociar_salario(s, 20, "entregas")
	verdadeiro(bool(r["ok"]))
	var reajuste := int(NegociacaoSalarial.pendente(s)["salario"])
	var p := _proposta(s)
	igual(int(p["reajuste_incorporado"]), reajuste)
	verdadeiro(int(p["salario"]) > reajuste)
	verdadeiro(not bool(NegociacaoSalarial.resumo(s)["disponivel"]))
	Promocoes.aceitar(s, str(p["id"]))
	igual(str(NegociacaoSalarial.ultima(s)["substituido_por"]), str(p["id"]))
	igual(int(NegociacaoSalarial.pendente(s)["salario"]), int(p["salario"]))
	s.dia = int(NegociacaoSalarial.pendente(s)["vigencia_dia"])
	Banco.atualizar(s)
	igual(int(s.emprego["salario"]), int(p["salario"]))
	var t := P.partida()
	_proposta(t)
	igual(str(NegociacaoSalarial.resumo(t)["motivo"]), Promocoes.texto("bloqueio_salario"))
	Promocoes.dados()["conflito_reajuste"] = "bloquear"
	var u := P.partida()
	RpgSocial.negociar_salario(u, 20, "entregas")
	verdadeiro(not bool(Promocoes.resumo(u)["disponivel"]), "modo bloquear")
	P.restaurar(antes)


func test_avaliacao_espontanea() -> void:
	var antes := _inicio()
	var cfg: Dictionary = Promocoes.dados()["espontanea"]
	cfg["chance"] = 100
	cfg["desempenho_minimo"] = 0
	var s := P.partida()
	verdadeiro(Promocoes.ao_novo_dia(s).is_empty(), "antes do intervalo")
	s.dia += int(cfg["intervalo_dias"])
	var ev := Promocoes.ao_novo_dia(s)
	verdadeiro(ev.has("promocao_convite") and ev.has("mensagem_nova"))
	igual(str(Promocoes.convite(s)["cargo"]), "senior")
	verdadeiro(Promocoes.ao_novo_dia(s).is_empty(), "sem convite duplicado")
	var t := P.carregar(s)
	var r := Promocoes.avaliar(t, "senior", "", 20)
	igual(str(r["resultado"]["origem"]), "espontanea")
	verdadeiro(Promocoes.convite(t).is_empty())
	s.dia += int(cfg["prazo_dias"]) + 1
	Promocoes.ao_novo_dia(s)
	verdadeiro(Promocoes.convite(s).is_empty(), "convite expira")
	t.dia += int(Promocoes.dados()["proposta"]["prazo_dias"]) + 1
	Promocoes.ao_novo_dia(t)
	verdadeiro(Promocoes.proposta(t).is_empty(), "proposta expira")
	igual(str(Promocoes.ultima(t)["situacao"]), "expirada")
	P.restaurar(antes)


func test_dormir_dispara_espontanea() -> void:
	var antes := _inicio()
	var cfg: Dictionary = Promocoes.dados()["espontanea"]
	cfg["chance"] = 100
	cfg["desempenho_minimo"] = 0
	cfg["intervalo_dias"] = 1
	var s := P.partida()
	var ev := Simulation.dormir(s)
	verdadeiro(ev.has("promocao_convite"))
	P.restaurar(antes)


func test_historico_profissional_preservado() -> void:
	var antes := _inicio()
	var s := P.partida()
	var id := Promocoes.contrato_id(s)
	Promocoes.aceitar(s, str(_proposta(s)["id"]))
	Banco.encerrar_emprego(s)
	var c := ProcessoSeletivo.candidatura(s, id)
	c["etapa"] = "encerrada"
	s.emprego = {}
	var t := P.carregar(s)
	igual(str(Carreira.contrato(t, id)["cargo_id"]), "senior")
	igual((ProcessoSeletivo.candidatura(t, id)["promocoes"]["carreira"] as Array).size(), 1)
	P.restaurar(antes)


func test_especialidade_de_dados_preservada() -> void:
	var antes := _inicio()
	var s := P.partida("datacaju_pl")
	s.emprego["cargo"] = "Engenharia de Dados Pleno"
	var p := _proposta(s)
	Promocoes.aceitar(s, str(p["id"]))
	igual(CatalogoCargos.especialidade_da_vaga(Promocoes._vaga(s, "tech_lead")), "engenharia_dados")
	P.restaurar(antes)


func test_cargo_na_vigencia_e_compatibilidade() -> void:
	var antes := _inicio()
	Promocoes.dados()["proposta"]["cargo_na_vigencia"] = true
	var f: Dictionary = MotorD20.dados()["feature_flags"]
	for k in ["rpg_social_v1", "negociacao_salarial_v1", "jornada_flexivel_v2", "banco_horas_v1"]:
		f[k] = true
	var s := P.partida()
	var p := _proposta(s)
	Promocoes.aceitar(s, str(p["id"]))
	igual(Promocoes.cargo_atual(s), "pleno")
	s.minuto = int(Trabalho.horario(s)["inicio"])
	Trabalho.agir(s, "iniciar")
	Trabalho.agir(s, "onboarding", 0)
	Trabalho.agir(s, "esperar_daily")
	Trabalho.agir(s, "entrar_daily")
	Trabalho.agir(s, "daily", 0)
	s.minuto = int(Trabalho.horario(s)["fim"])
	Trabalho.atualizar(s)
	Trabalho.agir(s, "continuar_hora_extra")
	verdadeiro(JornadaFlexivel.em_hora_extra(s))
	s.dia = int(NegociacaoSalarial.pendente(s)["vigencia_dia"])
	Banco.atualizar(s)
	igual(Promocoes.cargo_atual(s), "senior")
	var t := P.carregar(s)
	igual(Promocoes.cargo_atual(t), "senior")
	verdadeiro(bool(Desempenho.avaliar(t)["disponivel"]))
	P.restaurar(antes)


func test_cargo_avancado_por_promocao() -> void:
	var antes := _inicio()
	var s := P.partida()
	Promocoes.aceitar(s, str(_proposta(s)["id"]))
	s.dia = maxi(Promocoes.proxima_disponivel(s), int(NegociacaoSalarial.pendente(s)["vigencia_dia"]))
	Banco.atualizar(s)
	var r := Promocoes.avaliar(s, "tech_lead", "", 20)
	verdadeiro(bool(r["ok"]), str(r))
	verdadeiro(bool(Promocoes.aceitar(s, str(Promocoes.proposta(s).get("id", "")))["ok"]))
	igual(Promocoes.cargo_atual(s), "tech_lead")
	igual(QuadroSprint.nivel_do_emprego(s), "pleno")
	verdadeiro(not CatalogoCargos.disponivel("tech_lead"), "feed continua fechado")
	igual((Promocoes.estado(s)["carreira"] as Array).size(), 2)
	P.restaurar(antes)
