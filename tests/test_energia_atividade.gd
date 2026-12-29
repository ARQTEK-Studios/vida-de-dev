extends "res://tests/caso_de_teste.gd"
## ADR 0039: consumo de energia das atividades.

const C := preload("res://tests/apoio_continuidade.gd")
const A := preload("res://tests/apoio_entregas.gd")
const E := preload("res://tests/apoio_eventos.gd")


func _card(s: GameState, i := 1, pontos := 3) -> Dictionary:
	var card := C.tarefa(s, i)
	card["pontos"] = pontos
	return card


func _estudo() -> GameState:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	s.dia = 8
	s.minuto = 600
	s.energia = 100
	return s


func _resposta_estudo(d: Dictionary, classe: String) -> Dictionary:
	for a in d["alternativas"]:
		if str(a["classe"]) == classe:
			return {"alternativa": str(a["id"])}
	return {}


func test_tabela_candidata() -> void:
	var esperado := {"daily": 2, "code_review": 4, "correcao_simples": 5, "refinamento": 6,
		"desenvolvimento_simples": 4, "desenvolvimento_intermediario": 8, "estudo_basico": 4,
		"estudo_intermediario": 8, "estudo_avancado": 12, "rollback": 8, "desenvolvimento_complexo": 12,
		"deploy": 10, "decisao_arquitetural": 12, "incidente_critico": 15}
	for k in esperado:
		igual(EnergiaAtividade.custo(k), int(esperado[k]), k)
	igual(EnergiaAtividade.base_release("preparacao") + EnergiaAtividade.base_release("deploy"), 10)
	igual(EnergiaAtividade.chave_card({"tipo": "bug", "pontos": 10}), "correcao_simples")
	igual(EnergiaAtividade.chave_card({"pontos": 1}), "desenvolvimento_simples")
	igual(EnergiaAtividade.chave_card({"pontos": 2}), "desenvolvimento_simples")
	igual(EnergiaAtividade.chave_card({"pontos": 3}), "desenvolvimento_intermediario")
	igual(EnergiaAtividade.chave_card({"pontos": 5}), "desenvolvimento_complexo")
	igual(EnergiaAtividade.chave_card({"pontos": 1, "categoria": "arquitetura"}), "decisao_arquitetural")
	igual(EnergiaAtividade.chave_card({"pontos": 1, "categoria": "code_review"}), "code_review")


func test_faixas_de_energia() -> void:
	var antes := C.ligar()
	for energia in [0, 5, 6, 25, 100]:
		var s := C.partida(false)
		var card := _card(s)
		s.energia = energia
		var motivo := ContinuidadeExpediente.motivo_card(s, card)
		igual(motivo.is_empty(), energia >= 8, "energia %d" % energia)
		Trabalho.agir(s, "tarefa", 1)
		igual(C.fase(s), "desafio" if energia >= 8 else "quadro", "energia %d" % energia)
		igual(s.energia, energia, "abrir não cobra")
	igual(EnergiaAtividade.motivo_valor(5, 2).is_empty(), false, "5% bloqueia mesmo com custo 2")
	igual(EnergiaAtividade.motivo_valor(6, 2), "")
	C.restaurar(antes)


func test_energia_inferior_igual_e_superior_ao_custo() -> void:
	var antes := C.ligar()
	for energia in [7, 8, 9]:
		var s := C.partida(false)
		_card(s)
		s.energia = energia
		C.executar(s, 1)
		if energia < 8:
			igual(s.energia, energia)
			igual(str(C.tarefa(s, 1)["etapa"]), "a_fazer")
		else:
			igual(s.energia, energia - 8)
			igual(str(C.tarefa(s, 1)["etapa"]), "concluida")
	C.restaurar(antes)


func test_atributo_permanente_nao_substitui_energia() -> void:
	var antes := C.ligar()
	var s := C.partida(false)
	s.progressao["atributos"]["energia"] = 100
	s.energia = 5
	Trabalho.agir(s, "tarefa", 1)
	igual(C.fase(s), "quadro")
	C.restaurar(antes)


func test_consumo_por_tentativa_inclusive_errada() -> void:
	var antes := C.ligar()
	var s := C.partida(false)
	_card(s)
	C.executar(s, 1, false)
	igual(s.energia, 92)
	verdadeiro(str(C.tarefa(s, 1)["etapa"]) != "concluida")
	verdadeiro(Trabalho.agir(s, "responder", 0).is_empty(), "sem cobrança repetida")
	igual(s.energia, 92)
	C.executar(s, 1)
	igual(s.energia, 84)
	C.restaurar(antes)


func test_consumo_por_etapa_do_pipeline() -> void:
	var antes := C.ligar()
	var s := C.partida(false, "devops")
	var card := _card(s, 0, 5)
	igual(EnergiaAtividade.custo_card(s, card), 4, "mostra a primeira etapa")
	Trabalho.agir(s, "tarefa", 0)
	igual(str(C.desafio(s)["tipo"]), "pipeline")
	C.responder(s)
	igual(s.energia, 96)
	C.responder(s, false)
	igual(s.energia, 92)
	C.responder(s)
	igual(s.energia, 88, "as três etapas somam o custo do ticket")
	for total in [4, 5, 8, 12]:
		var soma := 0
		for i in 3:
			soma += EnergiaAtividade.fatia(total, i, 3)
		igual(soma, total)
	C.restaurar(antes)


func test_cancelamento_nao_consome() -> void:
	var antes := C.ligar()
	var s := C.partida(false)
	Trabalho.agir(s, "tarefa", 1)
	Trabalho.agir(s, "selecionar", 0)
	Trabalho.agir(s, "cancelar_desafio")
	igual(C.fase(s), "quadro")
	igual(s.energia, 100)
	igual(str(C.tarefa(s, 1)["etapa"]), "a_fazer")
	verdadeiro(C.desafio(s).is_empty())
	C.restaurar(antes)


func test_prazo_sem_execucao_nao_consome() -> void:
	var antes := C.ligar()
	var s := C.partida(false)
	Trabalho.agir(s, "tarefa", 1)
	s.minuto = int(C.desafio(s)["prazo"])
	Trabalho.agir(s, "tempo_esgotado")
	igual(s.energia, 100)
	igual(str(C.tarefa(s, 1)["etapa"]), "a_fazer")
	C.restaurar(antes)


func test_interrupcao_e_retomada_revalidam_energia() -> void:
	var antes := C.ligar()
	var s := C.partida(false, "devops")
	_card(s, 0, 5)
	Trabalho.agir(s, "tarefa", 0)
	C.responder(s)
	verdadeiro(Trabalho.agir(s, "cancelar_desafio").is_empty(), "etapa paga não é cancelada")
	Trabalho.agir(s, "voltar_desafio")
	s.energia = 3
	Trabalho.agir(s, "tarefa", 0)
	igual(C.fase(s), "quadro")
	s.energia = 50
	var t := C.carregar(s)
	Trabalho.agir(t, "tarefa", 0)
	igual(C.fase(t), "desafio")
	igual(int(C.desafio(t)["passo"]), 1)
	t.energia = 2
	C.responder(t)
	igual(t.energia, 2, "execução recusada sem energia")
	t.energia = 50
	C.responder(t)
	C.responder(t)
	igual(t.energia, 42, "só as etapas restantes")
	C.restaurar(antes)


func test_daily_interrompe_e_retomada_revalida() -> void:
	var antes := C.ligar()
	var s := C.partida(false)
	_card(s)
	Trabalho.agir(s, "tarefa", 1)
	var a: Dictionary = s.trabalho["jornada"]["agenda_daily"]
	a["status"] = "convocada"
	a["hora"] = s.minuto
	a["limite"] = s.minuto + 30
	s.energia = 9
	Trabalho.agir(s, "entrar_daily")
	igual(C.fase(s), "daily")
	Trabalho.agir(s, "daily", 0)
	igual(s.energia, 7)
	igual(C.fase(s), "quadro", "sem energia para retomar")
	verdadeiro(not C.desafio(s).is_empty())
	C.restaurar(antes)


func test_daily_sem_energia_tem_saida() -> void:
	var antes := C.ligar()
	var s := C.partida(false)
	var a: Dictionary = s.trabalho["jornada"]["agenda_daily"]
	a["status"] = "convocada"
	a["hora"] = s.minuto
	a["limite"] = s.minuto + 30
	a["alerta"] = true
	verdadeiro(Trabalho.agir(s, "daily_sem_energia").is_empty(), "só com energia baixa")
	s.energia = 5
	var confianca := int(s.trabalho["confianca"])
	verdadeiro(Trabalho.agir(s, "entrar_daily").is_empty())
	verdadeiro(not Trabalho.agir(s, "daily_sem_energia").is_empty())
	igual(str(a["status"]), "recusada")
	igual(int(s.trabalho["confianca"]), confianca)
	verdadeiro(not AgendaTrabalho.bloqueia_bloco(s))
	igual(s.energia, 5)
	C.restaurar(antes)


func test_daily_em_andamento_sem_energia() -> void:
	var antes := C.ligar()
	var s := C.partida(false)
	var a: Dictionary = s.trabalho["jornada"]["agenda_daily"]
	a["status"] = "convocada"
	a["hora"] = s.minuto
	a["limite"] = s.minuto + 30
	Trabalho.agir(s, "entrar_daily")
	s.energia = 4
	verdadeiro(Trabalho.agir(s, "daily", 0).is_empty())
	Trabalho.agir(s, "daily_sem_energia")
	igual(C.fase(s), "quadro")
	C.restaurar(antes)


func test_reunioes_tem_saida_sem_custo() -> void:
	var antes := C.ligar()
	C.flag("desempenho_v1", true)
	for fase in ["onboarding", "interrupcao"]:
		var s := C.partida(false)
		s.trabalho["jornada"]["fase"] = fase
		verdadeiro(Trabalho.agir(s, "reuniao_sem_energia").is_empty(), fase + ": só com energia baixa")
		s.energia = 3
		var confianca := int(s.trabalho["confianca"])
		var minuto := s.minuto
		var estresse := s.estresse
		verdadeiro(Trabalho.agir(s, fase, 0).is_empty())
		verdadeiro(not Trabalho.agir(s, "reuniao_sem_energia").is_empty(), fase)
		igual(C.fase(s), "quadro")
		igual(s.energia, 3)
		igual(s.minuto, minuto)
		igual(s.estresse, estresse)
		igual(int(s.trabalho["confianca"]), confianca, fase + ": sem penalidade")
		igual((Desempenho.estado(s).get("colegas", []) as Array).size(), 0)
		verdadeiro(Trabalho.agir(s, "reuniao_sem_energia").is_empty(), "uma vez")
	var t := C.partida(false)
	t.trabalho["jornada"]["fase"] = "justificativa"
	t.energia = 0
	verdadeiro(Trabalho.agir(t, "reuniao_sem_energia").is_empty(), "justificativa de outra causa continua")
	C.restaurar(antes)


func test_daily_sem_energia_nao_gera_pendencia() -> void:
	var antes := C.ligar()
	C.flag("desempenho_v1", true)
	var s := C.partida(false)
	var a: Dictionary = s.trabalho["jornada"]["agenda_daily"]
	a["status"] = "convocada"
	a["hora"] = s.minuto
	a["limite"] = s.minuto + 30
	Desempenho.garantir(s)
	Desempenho.estado(s)["dailies"] = {}
	Desempenho.estado(s)["ordem_dailies"] = []
	s.energia = 4
	var confianca := int(s.trabalho["confianca"])
	Trabalho.agir(s, "daily_sem_energia")
	s.minuto = int(Trabalho.horario(s)["fim"])
	Trabalho.atualizar(s)
	verdadeiro(not bool(s.trabalho.get("daily_pendente", false)))
	igual(int(s.trabalho["confianca"]), confianca)
	igual((Desempenho.estado(s)["dailies"] as Dictionary).size(), 0, "desempenho não penaliza")
	s.dia += 1
	s.minuto = 540
	s.energia = 100
	Trabalho.preparar(s)
	Trabalho.agir(s, "iniciar")
	igual(C.fase(s), "quadro", "sem justificativa no dia seguinte")
	C.restaurar(antes)


func test_recusa_com_energia_continua_penalizada() -> void:
	var antes := C.ligar()
	var s := C.partida(false)
	var a: Dictionary = s.trabalho["jornada"]["agenda_daily"]
	a["status"] = "convocada"
	a["hora"] = s.minuto
	a["limite"] = s.minuto + 30
	a["alerta"] = true
	var confianca := int(s.trabalho["confianca"])
	Trabalho.agir(s, "recusar_daily")
	igual(int(s.trabalho["confianca"]), confianca - 3)
	s.trabalho["jornada"]["fase"] = "interrupcao"
	Trabalho.agir(s, "interrupcao", 2)
	igual(int(s.trabalho["confianca"]), confianca - 6)
	C.restaurar(antes)


func test_desenvolvimento_simples() -> void:
	var antes := C.ligar()
	var s := C.partida(false)
	var card := _card(s, 1, 2)
	igual(EnergiaAtividade.custo_card(s, card), 4)
	C.executar(s, 1)
	igual(s.energia, 96)
	C.restaurar(antes)


func test_rollback_custa_8_em_qualquer_origem() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	s.energia = 100
	igual(Releases._energia("rollback"), 8)
	var r := A.fazer(s, "rollback", {}, 20)
	verdadeiro(bool(r["ok"]), str(r))
	igual(s.energia, 92, "rollback pelas entregas")
	for sev in ["P0", "P3"]:
		var t := E.incidente()
		var inc := E.criar(t, "incidente")
		inc["severidade"] = sev
		t.energia = 100
		E.investigar(t, inc)
		igual(t.energia, 90, "investigação é etapa própria")
		inc["severidade"] = sev
		t.energia = 100
		r = E.fazer(t, inc, "rollback", 20)
		verdadeiro(bool(r["ok"]), str(r))
		igual(t.energia, 92, "rollback pelo incidente " + sev)
	C.restaurar(antes)


func test_hora_extra_sem_cobranca_duplicada() -> void:
	var antes := C.ligar()
	C.flag("jornada_flexivel_v2", true)
	var s := C.partida(false)
	var card := _card(s)
	s.minuto = int(Trabalho.horario(s)["fim"])
	Trabalho.atualizar(s)
	Trabalho.agir(s, "continuar_hora_extra")
	verdadeiro(JornadaFlexivel.em_hora_extra(s))
	s.trabalho["jornada"]["extra_consecutiva"] = 240
	s.energia = 100
	var custo := EnergiaAtividade.custo_card(s, card)
	igual(custo, 12, "8 × 1,5")
	C.executar(s, 1)
	igual(s.energia, 100 - custo)
	C.restaurar(antes)


func test_deploy_em_hora_extra() -> void:
	var antes := C.ligar()
	C.flag("jornada_flexivel_v2", true)
	var s := C.partida()
	s.minuto = int(Trabalho.horario(s)["fim"])
	Trabalho.atualizar(s)
	Trabalho.agir(s, "continuar_hora_extra")
	s.trabalho["jornada"]["extra_consecutiva"] = 240
	s.energia = 100
	verdadeiro(bool(A.publicar(s, 20)["ok"]))
	igual(s.energia, 100 - 15, "2 × 1,5 + 8 × 1,5")
	C.restaurar(antes)


func test_recuperacao_nao_e_bloqueada() -> void:
	var antes := C.ligar()
	var s := C.partida(false)
	s.energia = 0
	Trabalho.agir(s, "pausa")
	igual(s.energia, 15)
	s.energia = 0
	Trabalho.agir(s, "almoco")
	igual(s.energia, 25)
	s.energia = 0
	Trabalho.agir(s, "cumprir")
	igual(s.energia, 0, "cumprir sem energia não cobra")
	Simulation.dormir(s)
	igual(s.energia, 45)
	C.restaurar(antes)


func test_estudo_tecnico() -> void:
	var antes := C.ligar()
	var esperado := [4, 4, 8, 12, 12]
	for faixa in range(1, 6):
		igual(int(DevLabRegras.custo(faixa)["energia"]), int(esperado[faixa - 1]), "faixa %d" % faixa)
	var s := _estudo()
	var d := Estudos.desafio("FE-01")
	for energia in [0, 5]:
		s.energia = energia
		verdadeiro(not bool(Estudos.iniciar(s, "FE-01")["ok"]), "estudo com %d" % energia)
	s.energia = 6
	var r := Estudos.iniciar(s, "FE-01")
	verdadeiro(bool(r["ok"]))
	Estudos.cancelar(s, str(r["tentativa_id"]))
	igual(s.energia, 6)
	r = Estudos.iniciar(s, "FE-01")
	var ap := Estudos.aplicar(s, str(r["tentativa_id"]), _resposta_estudo(d, "errada"))
	verdadeiro(bool(ap["ok"]), str(ap))
	igual(s.energia, 2)
	Estudos.aplicar(s, str(r["tentativa_id"]), _resposta_estudo(d, "errada"))
	igual(s.energia, 2)
	C.restaurar(antes)


func test_eventos_e_incidentes() -> void:
	var antes := C.ligar()
	var s := E.partida(false)
	var ev := E.criar(s, "dependencia")
	s.energia = 100
	verdadeiro(bool(E.fazer(s, ev, "atualizar", 20)["ok"]))
	igual(s.energia, 92)
	var t := E.incidente()
	var inc := E.criar(t, "incidente")
	inc["severidade"] = "P0"
	t.energia = 100
	E.investigar(t, inc)
	igual(t.energia, 90)
	inc["severidade"] = "P0"
	t.energia = 14
	verdadeiro(not bool(E.fazer(t, inc, "hotfix", 20)["ok"]))
	igual(t.energia, 14)
	t.energia = 100
	verdadeiro(bool(E.fazer(t, inc, "hotfix", 20)["ok"]))
	igual(t.energia, 85)
	C.restaurar(antes)


func test_decisao_obrigatoria_nao_trava() -> void:
	var antes := C.ligar()
	var s := E.partida(false)
	var ev := E.criar(s, "gestor_qualidade")
	verdadeiro(not ev.is_empty())
	s.energia = 0
	verdadeiro(bool(E.fazer(s, ev, "adiar")["ok"]))
	igual(s.energia, 0)
	C.restaurar(antes)


func test_sustentacao_usa_a_tabela() -> void:
	var antes := C.ligar()
	var s := C.partida()
	igual(Releases.energia_sustentacao(s, "code_review"), 4)
	igual(Releases.energia_sustentacao(s, "refinamento_backlog"), 6)
	s.energia = 100
	verdadeiro(bool(A.fazer(s, "atividade", {"atividade": "code_review"})["ok"]))
	igual(s.energia, 96)
	C.restaurar(antes)


func test_regressao_com_todas_as_flags() -> void:
	var antes := C.ligar()
	for k in ["eventos_v1", "empresas_v1", "rpg_social_v1", "jornada_flexivel_v2", "banco_horas_v1",
			"negociacao_salarial_v1", "desempenho_v1", "promocoes_v1"]:
		C.flag(k, true)
	var s := C.partida()
	var d := EventosDinamicos.estado(s)
	for id in d.get("ordem", []):
		var ev: Dictionary = d["eventos"][id]
		if EventosDinamicos.aberto(ev):
			EventosDinamicos._encerrar(s, ev, "dispensado", "")
	verdadeiro(bool(C.publicar(s)["ok"]))
	d = EventosDinamicos.estado(s)
	for id in d.get("ordem", []):
		var ev: Dictionary = d["eventos"][id]
		if EventosDinamicos.aberto(ev):
			EventosDinamicos._encerrar(s, ev, "dispensado", "")
	var r := C.refinar(s, "estimativa", 18)
	verdadeiro(bool(r["ok"]), str(r))
	var t := C.carregar(s)
	Trabalho.preparar(t)
	verdadeiro(ContinuidadeExpediente.pendentes(t) > 0)
	verdadeiro(t.energia >= 0 and t.energia <= 100)
	C.restaurar(antes)


func test_evento_obrigatorio_sem_tempo_expira() -> void:
	var antes := C.ligar()
	C.flag("jornada_flexivel_v2", true)
	C.flag("piloto_d20", true)
	var s := E.partida(false)
	var ev := E.criar(s, "po_urgente")
	EventosDinamicos.expirar_sem_saida(s)
	igual(str(ev["estado"]), "aberto", "com tempo o evento continua")
	var acao := PilotoD20.montar(s, s.emprego, s.trabalho)
	igual(PilotoD20.bloqueio(s, s.emprego, s.trabalho, acao), "evento_pendente")
	s.minuto = int(Trabalho.horario(s)["fim"])
	EventosDinamicos.expirar_sem_saida(s)
	igual(str(ev["estado"]), "expirado")
	verdadeiro(not Trabalho.agir(s, "encerrar").is_empty())
	C.restaurar(antes)
