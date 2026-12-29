extends "res://tests/caso_de_teste.gd"
## ADR 0034: RPG Social, jornada flexível e banco de horas. Flags desligadas preservam a suíte.

const Dialogo := preload("res://core/dialogo_entrevista.gd")


func _flags(social: bool, jornada: bool, banco: bool) -> void:
	MotorD20.dados()["feature_flags"]["rpg_social_v1"] = social
	MotorD20.dados()["feature_flags"]["jornada_flexivel_v2"] = jornada
	MotorD20.dados()["feature_flags"]["banco_horas_v1"] = banco


func _restaurar() -> void:
	_flags(false, false, false)


func _partida() -> GameState:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	s.dia = 8
	s.emprego = {"candidatura": "emprego1", "empresa": "Firma do Café", "contrato": "CLT remoto",
		"escala": "Seg a sex, 9h às 18h", "inicio_dia": 1, "salario": 800000, "pagamento": "clt", "chefe": ""}
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	Trabalho.preparar(s)
	return s


func _ligar_tudo() -> void:
	_flags(true, true, true)


func test_flags_desligadas_preservam_entrevista_e_fechamento() -> void:
	_restaurar()
	var s := _partida()
	var sessao := Dialogo.nova_sessao(s, {"id": "c1", "stack": "back", "nivel": "pleno", "recrutador": "lia", "entrevista_em": 1000}, {}, 3)
	var opcao: Dictionary = Dialogo.pergunta_atual(sessao)["opcoes"][0]
	var tecnico := int(opcao["impressao"])
	var r := Dialogo.escolher(sessao, str(opcao["id"]), s)
	igual(int(r["delta"]), tecnico, "sem flag o delta técnico segue 1:1")
	igual(int(r.get("delta_tecnico", tecnico)), tecnico)
	s.minuto = 540
	Trabalho.agir(s, "iniciar")
	if str(s.trabalho["jornada"]["fase"]) == "onboarding":
		Trabalho.agir(s, "onboarding", 0)
	s.minuto = 1080
	Trabalho.atualizar(s)
	verdadeiro(bool(s.trabalho["jornada"]["fechada"]), "flag desligada fecha no horário")
	_restaurar()


func test_politica_social_faces_e_entrevista() -> void:
	_flags(true, false, false)
	var p := {"bonus_tecnico": 0, "bonus_contexto": 0, "dificuldade": 8}
	igual(str(MotorD20.calcular_social(p, 1)["resultado"]), "falha_critica")
	igual(str(MotorD20.calcular_social(p, 4)["resultado"]), "falha_critica")
	igual(str(MotorD20.calcular_social(p, 5)["resultado"]), "falha")
	igual(str(MotorD20.calcular_social(p, 20)["resultado"]), "sucesso_critico")
	igual(str(MotorD20.calcular(p, 4)["resultado"]), "falha", "política operacional intacta")
	igual(RpgSocial.impressao_final(5, "falha_critica"), 3)
	igual(RpgSocial.impressao_final(2, "sucesso_critico"), 4)
	igual(RpgSocial.impressao_final(-3, "sucesso_critico"), -1)
	igual(RpgSocial.impressao_final(4, "sucesso"), 5)
	var s := _partida()
	var faces := {"falha_critica": 1, "falha": 5, "sucesso": 19, "sucesso_critico": 20}
	for resultado: String in faces:
		var sessao := Dialogo.nova_sessao(s, {"id": "c-" + resultado, "stack": "back", "nivel": "pleno", "recrutador": "lia", "entrevista_em": 2000}, {}, 9)
		sessao["impressao"] = 50
		var opcao := {}
		for o: Dictionary in Dialogo.pergunta_atual(sessao)["opcoes"]:
			if int(o["impressao"]) == 5 or opcao.is_empty():
				opcao = o
				if int(o["impressao"]) == 5:
					break
		var tecnico := int(opcao["impressao"])
		var r := Dialogo.escolher(sessao, str(opcao["id"]), s, int(faces[resultado]))
		igual(int(r["delta_tecnico"]), tecnico, "classificação técnica preservada")
		var obtido := str(r["social"]["resultado"])
		igual(int(r["delta"]), RpgSocial.impressao_final(tecnico, obtido), resultado)
		igual(obtido, resultado, "face de teste define o resultado social")
		verdadeiro(r.has("social"), "rolagem persistida na resposta")
	_restaurar()


func test_daily_reage_sem_mudar_efeito_tecnico() -> void:
	_flags(true, false, false)
	var s := _partida()
	s.minuto = 540
	Trabalho.agir(s, "iniciar")
	if str(s.trabalho["jornada"]["fase"]) == "justificativa":
		Trabalho.agir(s, "justificar", 0)
	Trabalho.agir(s, "onboarding", 0)
	Trabalho.agir(s, "esperar_daily")
	Trabalho.agir(s, "entrar_daily")
	var antes := int(s.trabalho["confianca"])
	Trabalho.agir(s, "daily", 0)
	igual(int(s.trabalho["confianca"]), antes + 2, "confiança da daily permanece")
	verdadeiro(not RpgSocial.tentativa(s, "daily:%s:%d" % [str(s.trabalho.get("vinculo", "")), s.dia]).is_empty())
	_restaurar()


func test_jornada_flexivel_e_hora_extra() -> void:
	_flags(false, true, false)
	var s := _partida()
	s.minuto = 540
	Trabalho.agir(s, "iniciar")
	if str(s.trabalho["jornada"]["fase"]) == "justificativa":
		Trabalho.agir(s, "justificar", 0)
	Trabalho.agir(s, "onboarding", 0)
	Trabalho.agir(s, "esperar_daily")
	Trabalho.agir(s, "entrar_daily")
	Trabalho.agir(s, "daily", 1)
	s.minuto = 1080
	Trabalho.atualizar(s)
	verdadeiro(not bool(s.trabalho["jornada"]["fechada"]), "não fecha sozinho")
	verdadeiro(JornadaFlexivel.decisao_pendente(s))
	Trabalho.agir(s, "continuar_hora_extra")
	verdadeiro(JornadaFlexivel.em_hora_extra(s))
	Trabalho.gastar_tempo_entrega(s, 90)
	verdadeiro(s.minuto > 1080, "continuou depois do horário")
	verdadeiro(int(JornadaFlexivel.estado(s).get("minutos_extra_hoje", 0)) > 0)
	var extra_antes_almoco := int(JornadaFlexivel.estado(s)["minutos_extra_hoje"])
	Trabalho.agir(s, "almoco")
	igual(int(JornadaFlexivel.estado(s)["minutos_extra_hoje"]), extra_antes_almoco, "almoço não vira hora extra")
	Trabalho.agir(s, "encerrar")
	verdadeiro(bool(s.trabalho["jornada"]["fechada"]))
	_restaurar()


func test_desgaste_progressivo_faixas() -> void:
	igual(JornadaFlexivel.multiplicador_centesimos(0), 100)
	igual(JornadaFlexivel.multiplicador_centesimos(120), 125)
	igual(JornadaFlexivel.multiplicador_centesimos(240), 150)
	igual(JornadaFlexivel.aplicar_multiplicador(8, 0), 8)
	igual(JornadaFlexivel.aplicar_multiplicador(8, 120), 10)
	igual(JornadaFlexivel.aplicar_multiplicador(8, 240), 12)
	_flags(false, true, false)
	var s := _partida()
	s.minuto = 540
	Trabalho.agir(s, "iniciar")
	if str(s.trabalho["jornada"]["fase"]) == "justificativa":
		Trabalho.agir(s, "justificar", 0)
	Trabalho.agir(s, "onboarding", 0)
	Trabalho.agir(s, "esperar_daily")
	Trabalho.agir(s, "entrar_daily")
	Trabalho.agir(s, "daily", 1)
	s.minuto = 1080
	Trabalho.atualizar(s)
	Trabalho.agir(s, "continuar_hora_extra")
	var energia := s.energia
	Trabalho.gastar_tempo_entrega(s, 120, 8, 0)
	igual(energia - s.energia, 8, "até 2 h o desgaste permanece 1,00x")
	energia = s.energia
	Trabalho.gastar_tempo_entrega(s, 60, 8, 0)
	igual(energia - s.energia, 10, "acima de 2 h o desgaste vai a 1,25x")
	Trabalho.gastar_tempo_entrega(s, 60, 8, 0)
	energia = s.energia
	Trabalho.gastar_tempo_entrega(s, 60, 8, 0)
	igual(energia - s.energia, 12, "acima de 4 h o desgaste vai a 1,50x")
	_restaurar()


func test_pagamento_obrigatorio_e_fechamento() -> void:
	_ligar_tudo()
	igual(BancoHoras.pagamento_centavos(1200, 5000, false), 150000, "20 h * R$ 50 * 1,5 = R$ 1.500")
	igual(BancoHoras.pagamento_centavos(1200, 5000, true), 200000, "crítico 2x = R$ 2.000")
	var s := _partida()
	BancoHoras.estado(s)["horas_regulares"] = 160
	igual(BancoHoras.valor_hora_de(s), 5000)
	var casos := [
		{"dado": 19, "status": "pago", "centavos": 150000, "banco": 0, "pendente": 0},
		{"dado": 20, "status": "pago", "centavos": 200000, "banco": 0, "pendente": 0},
		{"dado": 5, "status": "banco", "centavos": 0, "banco": 1200, "pendente": 0},
		{"dado": 1, "status": "pendente_proximo", "centavos": 0, "banco": 0, "pendente": 1200},
	]
	for caso: Dictionary in casos:
		var p := _partida()
		BancoHoras.estado(p)["horas_regulares"] = 160
		var d := BancoHoras.estado(p)
		d["conjuntos"] = {"he:teste": {"id": "he:teste", "mes": 0, "minutos": 1200, "valor_hora": 5000,
			"salario": 800000, "status": "pendente", "pago": false, "historico": [], "reuniao_dia": p.dia}}
		var saldo := p.saldo
		var r := BancoHoras.negociar_fechamento(p, int(caso["dado"]))
		verdadeiro(bool(r["ok"]), str(caso))
		igual(str(r["conjunto"]["status"]), str(caso["status"]))
		igual(p.saldo - saldo, int(caso["centavos"]))
		igual(int(BancoHoras.estado(p)["saldo_minutos"]), int(caso["banco"]))
		igual(BancoHoras.minutos_pendentes(p), int(caso["pendente"]))
		var de_novo := BancoHoras.negociar_fechamento(p, 20)
		if str(caso["status"]) == "pago":
			verdadeiro(not bool(de_novo.get("ok", false)) or bool(de_novo.get("repetida", false)) or str(de_novo.get("motivo", "")) == "sem_conjunto")
			igual(p.saldo - saldo, int(caso["centavos"]), "sem pagamento duplicado")
	_restaurar()


func test_reavaliacao_mes_seguinte_e_save() -> void:
	_ligar_tudo()
	var s := _partida()
	var d := BancoHoras.estado(s)
	d["conjuntos"] = {"he:1": {"id": "he:1", "mes": Calendario.indice_mes(s.dia), "minutos": 1200,
		"valor_hora": 5000, "salario": 800000, "status": "pendente", "pago": false, "historico": [], "reuniao_dia": s.dia}}
	BancoHoras.negociar_fechamento(s, 1)
	igual(str(d["conjuntos"]["he:1"]["status"]), "pendente_proximo")
	var salvo := s.to_dict()
	var carregado := GameState.from_dict(salvo)
	igual(int(carregado.trabalho["banco_horas"]["conjuntos"]["he:1"]["minutos"]), 1200)
	var face := int(RpgSocial.tentativa(carregado, "hora_extra:he:1").get("dado", 0))
	igual(face, 1, "não rerrola ao carregar")
	# A falha crítica ficou para o ciclo seguinte: a reavaliação ocorre no fechamento posterior.
	s.dia = Calendario.inicio_mes(Calendario.indice_mes(s.dia) + 2)
	BancoHoras.ao_novo_dia(s)
	var aberto := BancoHoras.conjunto_aberto(s)
	verdadeiro(not aberto.is_empty(), "reavaliação legítima no ciclo seguinte")
	igual(int(aberto["minutos"]), 1200)
	_restaurar()


func test_banco_nao_rerrola_e_nao_debita_negado() -> void:
	_ligar_tudo()
	var s := _partida()
	BancoHoras.estado(s)["saldo_minutos"] = 480
	var negado := BancoHoras.solicitar(s, "folga_dia", s.dia + 1, 480, 1)
	verdadeiro(bool(negado["ok"]))
	igual(bool(negado["solicitacao"]["aprovado"]), false)
	igual(int(BancoHoras.estado(s)["saldo_minutos"]), 480, "negado não debita")
	var outra := BancoHoras.solicitar(s, "folga_dia", s.dia + 1, 480, 20)
	verdadeiro(bool(outra.get("repetida", false)), "mesma negociação não rerrola")
	igual(int(outra["tentativa"]["dado"]), 1)
	var ok := BancoHoras.solicitar(s, "sair_cedo", s.dia + 2, 60, 20)
	verdadeiro(bool(ok["solicitacao"]["aprovado"]))
	igual(int(BancoHoras.estado(s)["saldo_minutos"]), 420)
	var agenda := AgendaCalendario.eventos(s, s.dia + 2)
	var achou := false
	for e: Dictionary in agenda:
		if str(e.get("categoria", "")) == "banco_horas":
			achou = true
	verdadeiro(achou, "Agenda atualizada")
	_restaurar()


func test_promocao_e_d20_operacional_intactos() -> void:
	var p := {"bonus_tecnico": 0, "bonus_contexto": 0, "dificuldade": 11}
	igual(str(MotorD20.calcular(p, 1)["resultado"]), "falha_critica")
	igual(str(MotorD20.calcular(p, 2)["resultado"]), "falha")
	_restaurar()
