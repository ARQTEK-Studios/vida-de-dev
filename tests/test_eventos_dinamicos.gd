extends "res://tests/caso_de_teste.gd"
## Carreira e Produção V1, lote 4: eventos dinâmicos, dailys, PO e incidentes.

const T := preload("res://tests/apoio_eventos.gd")
const A := preload("res://tests/apoio_entregas.gd")
const D20 := preload("res://tests/apoio_d20.gd")


func _fim() -> void:
	T.flag(false)


func _xp(s: GameState) -> int:
	return int(s.progressao.get("xp", 0))


func test_4a_flag_desligada_preserva_save_anterior() -> void:
	T.flag(false)
	var s := A.partida(false)
	Trabalho.atualizar(s)
	verdadeiro(not s.trabalho.has("eventos_dinamicos"))
	var salvo := D20.carregar(s)
	T.flag(true)
	Trabalho.atualizar(salvo)
	verdadeiro(salvo.trabalho.has("eventos_dinamicos"))
	igual(int(salvo.to_dict().get("schema_version", 0)), GameState.SCHEMA_VERSION)
	_fim()


func test_4a_limites_intervalos_e_persistencia() -> void:
	var s := T.partida(false)
	var h := Trabalho.horario(s)
	s.minuto = int(h["inicio"]) + 89
	Trabalho.atualizar(s)
	igual((EventosDinamicos.estado(s)["ordem"] as Array).size(), 0)
	s.minuto = int(h["inicio"]) + 90
	Trabalho.atualizar(s)
	var d := EventosDinamicos.estado(s)
	igual((d["ordem"] as Array).size(), 1)
	var ev: Dictionary = d["eventos"][d["ordem"][0]]
	for chave in ["empresa", "cargo", "sprint", "release", "bugs_abertos", "dias", "infraestrutura"]:
		verdadeiro((ev["contexto"] as Dictionary).has(chave), chave)
	var carregado := D20.carregar(s)
	Trabalho.atualizar(carregado)
	igual((EventosDinamicos.estado(carregado)["ordem"] as Array).size(), 1)
	s = carregado
	d = EventosDinamicos.estado(s)
	ev = d["eventos"][d["ordem"][0]]
	var escolhida := ""
	for op: Dictionary in EventosDinamicos.opcoes(s, ev):
		if bool(op["disponivel"]):
			escolhida = str(op["id"])
			break
	var revisao := int(d["revisao"])
	var r := EventosDinamicos.executar(s, "decidir", {"evento": str(ev["id"]), "opcao": escolhida}, revisao, 15)
	verdadeiro(bool(r["ok"]), str(r))
	verdadeiro(not EventosDinamicos.executar(s, "decidir", {"evento": str(ev["id"]), "opcao": escolhida}, revisao, 15)["ok"])
	s.minuto += 119
	Trabalho.atualizar(s)
	igual((d["ordem"] as Array).size(), 1)
	s.minuto += 1
	Trabalho.atualizar(s)
	igual((d["ordem"] as Array).size(), 2)
	var segundo: Dictionary = d["eventos"][d["ordem"][1]]
	for op: Dictionary in EventosDinamicos.opcoes(s, segundo):
		if bool(op["disponivel"]):
			T.fazer(s, segundo, str(op["id"]), 15)
			break
	s.minuto = int(h["fim"]) - 90
	Trabalho.atualizar(s)
	igual((d["ordem"] as Array).size(), 2)
	_fim()


func test_4a_contexto_da_empresa_e_da_infraestrutura() -> void:
	var s := T.partida(false)
	s.emprego["empresa"] = "Banco Itaquá"
	igual(str(EventosDinamicos.contexto(s)["perfil"]), "critica")
	s.emprego["empresa"] = "ZapFood"
	igual(str(EventosDinamicos.contexto(s)["perfil"]), "comercial")
	var r := Releases.atual(s)
	r["cenario"] = (Releases.dados()["cenarios"]["servidor_unico"] as Dictionary).duplicate(true)
	verdadeiro(T.criar(s, "integracao").is_empty())
	r["cenario"] = (Releases.dados()["cenarios"]["microsservicos"] as Dictionary).duplicate(true)
	verdadeiro(not T.criar(s, "integracao").is_empty())
	_fim()


func test_4a_decisao_obrigatoria_bloqueia_outras_acoes() -> void:
	var s := T.partida(false)
	var ev := T.criar(s, "po_urgente")
	igual(str(EventosDinamicos.decisao_obrigatoria(s).get("id", "")), str(ev["id"]))
	var minuto := s.minuto
	Trabalho.agir(s, "pausa")
	Trabalho.agir(s, "tarefa", 0)
	igual(s.minuto, minuto)
	igual(str(s.trabalho["jornada"]["fase"]), "quadro")
	verdadeiro(not Releases.bloqueio(s).is_empty())
	verdadeiro(not EventosDinamicos.executar(s, "dispensar", {"evento": str(ev["id"])})["ok"])
	verdadeiro(bool(T.fazer(s, ev, "recusar")["ok"]))
	verdadeiro(EventosDinamicos.decisao_obrigatoria(s).is_empty())
	igual(s.minuto, minuto + 5)
	_fim()


func test_4a_acao_interrompida_pela_daily_conclui_uma_vez() -> void:
	var s := T.partida(false)
	var ev := T.criar(s, "dependencia")
	var a: Dictionary = s.trabalho["jornada"]["agenda_daily"]
	a["status"] = "agendada"
	a["hora"] = s.minuto + 10
	a["proxima"] = s.minuto + 10
	a["limite"] = s.minuto + 40
	var antes := int(Releases.atual(s)["cenario"]["cobertura"])
	var r := T.fazer(s, ev, "testes")
	verdadeiro(bool(r["ok"]), str(r))
	verdadeiro(bool(r.get("pendente", false)))
	igual(int(Releases.atual(s)["cenario"]["cobertura"]), antes)
	s = D20.carregar(s)
	Trabalho.agir(s, "entrar_daily")
	Trabalho.agir(s, "daily", 2)
	Trabalho.atualizar(s)
	igual(int(Releases.atual(s)["cenario"]["cobertura"]), antes + 10)
	igual(str(EventosDinamicos.evento(s, str(ev["id"]))["estado"]), "concluido")
	_fim()


func test_4b_daily_contextual_e_unica() -> void:
	var s := T.incidente()
	var inc := T.criar(s, "incidente")
	verdadeiro(not inc.is_empty())
	EventosDinamicos.executar(s, "reconhecer", {"evento": str(inc["id"])})
	A.proximo_dia(s)
	var d := EventosDinamicos.estado(s)
	var dailies := 0
	for id in d["ordem"]:
		var ev: Dictionary = d["eventos"][id]
		if str(ev["canal"]) == "daily" and int(ev["dia"]) == s.dia:
			dailies += 1
			igual(str(ev["tipo"]), "daily_incidente")
			igual(str(ev["estado"]), "concluido")
	igual(dailies, 1)
	EventosDinamicos.criar_daily(s)
	verdadeiro(EventosDinamicos.daily(s).is_empty())
	_fim()


func test_4b_daily_replaneja_o_quadro() -> void:
	var s := T.partida(false)
	A.posicionar_sprint(s, 2)
	Trabalho.fechar_antes_de_dormir(s)
	s.dia += 1
	while not Trabalho.dia_util(s):
		s.dia += 1
	s.minuto = 540
	Trabalho.preparar(s)
	Trabalho.agir(s, "iniciar")
	Trabalho.agir(s, "esperar_daily")
	Trabalho.agir(s, "entrar_daily")
	var ev := EventosDinamicos.daily(s)
	igual(str(ev.get("tipo", "")), "daily_prazo")
	var antes := (s.trabalho["sprint"]["tarefas"] as Array).size()
	var conteudo: Dictionary = load("res://ui/videochamada_trabalho.gd").conteudo(s)
	igual((conteudo["respostas"] as Array).size(), 3)
	verdadeiro(str(conteudo["texto"]).contains("Sprint") or str(conteudo["texto"]).contains("sprint"))
	Trabalho.agir(s, "daily", 0)
	igual((s.trabalho["sprint"]["tarefas"] as Array).size(), antes - 1)
	igual((EventosDinamicos.estado(s)["backlog"] as Array).size(), 1)
	_fim()


func test_4b_po_aceitar_negociar_recusar_e_alternativa() -> void:
	for escolha in ["aceitar", "negociar", "recusar", "alternativa"]:
		var s := T.partida(false)
		var antes := (s.trabalho["sprint"]["tarefas"] as Array).size()
		var confianca := int(s.trabalho["confianca"])
		var estresse := s.estresse
		var bal_antes := _qtd_balanceamento(s)
		var ev := T.criar(s, "po_urgente")
		igual(T.ids(s, ev), ["aceitar", "negociar", "recusar", "alternativa"])
		for op: Dictionary in EventosDinamicos.opcoes(s, ev):
			verdadeiro(not op.has("proposta") and not op.has("correta"))
		var r := T.fazer(s, ev, escolha)
		verdadeiro(bool(r["ok"]), escolha + ": " + str(r))
		var tarefas: Array = s.trabalho["sprint"]["tarefas"]
		match escolha:
			"aceitar":
				igual(tarefas.size(), antes + 1)
				igual(int(tarefas.back()["pontos"]), 3)
			"negociar":
				igual(tarefas.size(), antes)
				igual((EventosDinamicos.estado(s)["backlog"] as Array).size(), 1)
			"recusar":
				igual(tarefas.size(), antes)
				igual((EventosDinamicos.estado(s)["backlog"] as Array).size(), 1)
			"alternativa":
				igual(tarefas.size(), antes + 1)
				igual(int(tarefas.back()["pontos"]), 1)
		for i in tarefas.size():
			igual(int(tarefas[i]["id"]), i)
		# Lote 4 final: a tabela é aplicada uma vez por decisão (antes só era registrada).
		_conferir_balanceamento(s, bal_antes, confianca, estresse)
		verdadeiro(not (EventosDinamicos.estado(s)["balanceamento_pendente"] as Array).is_empty())
	_fim()


func test_4b_mudanca_de_escopo_e_proxima_sprint() -> void:
	var s := T.partida(false)
	var ev := T.criar(s, "po_escopo")
	var codigo := str(ev["contexto"]["alvo_codigo"])
	var antes := int(EventosDinamicos._card(s, codigo)["pontos"])
	verdadeiro(bool(T.fazer(s, ev, "aceitar")["ok"]))
	verdadeiro(int(EventosDinamicos._card(s, codigo)["pontos"]) > antes)

	s = T.partida(false)
	ev = T.criar(s, "po_urgente")
	var alvo := str(ev["contexto"]["alvo_codigo"])
	verdadeiro(bool(T.fazer(s, ev, "negociar")["ok"]))
	verdadeiro(EventosDinamicos._card(s, alvo).is_empty())
	A.posicionar_sprint(s, 4)
	A.proximo_dia(s)
	igual(int(s.trabalho["sprint_numero"]), 2)
	verdadeiro(not EventosDinamicos._card(s, alvo).is_empty())
	verdadeiro((EventosDinamicos.estado(s)["backlog"] as Array).is_empty())
	_fim()


func test_4b_publicacao_excepcional_limitada() -> void:
	var s := T.partida(false)
	A.concluir_atividades(s, true)
	verdadeiro(bool(A.fazer(s, "preparar")["ok"]))
	var ev := T.criar(s, "po_bugs")
	verdadeiro(not ev.is_empty())
	verdadeiro(bool(T.fazer(s, ev, "negociar")["ok"]))
	verdadeiro(not A.fazer(s, "confirmar", {"estrategia": "direto"})["ok"])
	verdadeiro(bool(A.fazer(s, "confirmar", {"estrategia": "canary"})["ok"]))
	verdadeiro(bool(A.fazer(s, "deploy", {}, 15)["ok"]))
	verdadeiro(not A.fazer(s, "expandir")["ok"])
	_fim()


func test_4b_atividade_apos_publicacao_vai_para_proxima_release() -> void:
	var s := T.partida(true)
	verdadeiro(bool(A.publicar(s)["ok"]))
	var ev := T.criar(s, "po_urgente")
	verdadeiro(bool(T.fazer(s, ev, "alternativa")["ok"]))
	var codigo := str((s.trabalho["sprint"]["tarefas"] as Array).back()["codigo"])
	A.concluir_atividades(s)
	A.posicionar_sprint(s, 4)
	A.proximo_dia(s)
	igual(int(s.trabalho["sprint_numero"]), 2)
	var achou := false
	for t: Dictionary in Releases.atual(s)["tickets"]:
		if str(t["codigo"]) == codigo:
			achou = true
	verdadeiro(achou)
	_fim()


func test_4c_incidente_so_para_bug_publicado_e_exposto() -> void:
	var s := T.partida(false)
	A.concluir_atividades(s, true)
	verdadeiro(T.criar(s, "incidente").is_empty())
	A.corrigir_bugs(s)
	verdadeiro(bool(A.publicar(s)["ok"]))
	verdadeiro(T.criar(s, "incidente").is_empty())

	s = T.incidente()
	var prod: Dictionary = Releases.estado_entrega(s)["producao"]
	verdadeiro(not (prod["bugs"] as Array).is_empty())
	var b: Dictionary = prod["bugs"][0]
	b["exposicao"] = 0
	verdadeiro(T.criar(s, "incidente").is_empty())
	b["exposicao"] = 100
	var codigo := str(b["codigo"])
	Releases.estado_entrega(s)["bugs"][codigo]["corrigido"] = true
	verdadeiro(T.criar(s, "incidente").is_empty())
	Releases.estado_entrega(s)["bugs"][codigo]["corrigido"] = false
	var ev := T.criar(s, "incidente")
	verdadeiro(not ev.is_empty())
	verdadeiro(T.criar(s, "incidente").is_empty())
	_fim()


func test_4c_severidade_considera_impacto_exposicao_criticidade_e_duracao() -> void:
	igual(EventosDinamicos.calcular_severidade(1, 10, "média", 0), "P3")
	igual(EventosDinamicos.calcular_severidade(2, 10, "alta", 0), "P2")
	igual(EventosDinamicos.calcular_severidade(2, 100, "alta", 0), "P1")
	igual(EventosDinamicos.calcular_severidade(10, 100, "alta", 0), "P0")
	igual(EventosDinamicos.calcular_severidade(2, 10, "alta", 360), "P1")
	var s := T.incidente("monolito_replicado", "canary")
	var ev := T.criar(s, "incidente")
	var inicial := str(ev["severidade"])
	EventosDinamicos.executar(s, "reconhecer", {"evento": str(ev["id"])})
	A.proximo_dia(s)
	Trabalho.atualizar(s)
	verdadeiro(str(ev["severidade"]) < inicial, inicial + " -> " + str(ev["severidade"]))
	_fim()


func test_4c_investigacao_e_decisao_incorreta() -> void:
	var s := T.incidente()
	var ev := T.criar(s, "incidente")
	verdadeiro(not T.fazer(s, ev, "hotfix", 20)["ok"])
	var tentativas := (s.d20["tentativas"] as Dictionary).size()
	var r := T.fazer(s, ev, "incorreta", 20)
	verdadeiro(bool(r["ok"]), str(r))
	igual((s.d20["tentativas"] as Dictionary).size(), tentativas)
	igual(str(ev["estado"]), "aberto")
	verdadeiro(not (Releases.estado_entrega(s)["producao"]["bugs"] as Array).is_empty())
	T.investigar(s, ev)
	igual(EventosDinamicos.evidencias(s, ev).size(), 2)
	verdadeiro(T.ids(s, ev).has("rollback"))
	_fim()


func test_4c_hotfix_falha_e_sucesso_sem_xp() -> void:
	var s := T.incidente()
	var ev := T.criar(s, "incidente")
	T.investigar(s, ev)
	var xp := _xp(s)
	var confianca := int(s.trabalho["confianca"])
	var estresse := s.estresse
	var bal_antes := _qtd_balanceamento(s)
	var r := T.fazer(s, ev, "hotfix", 1)
	verdadeiro(bool(r["ok"]), str(r))
	igual(str(ev["estado"]), "aberto")
	igual(str(Releases.estado_entrega(s)["producao"]["versao"]), "v1.1.0")
	verdadeiro(not T.fazer(s, ev, "hotfix", 20)["ok"])
	verdadeiro(bool(EventosDinamicos.executar(s, "investigar", {"evento": str(ev["id"]), "fonte": "logs"})["ok"]))
	r = T.fazer(s, ev, "hotfix", 20)
	verdadeiro(bool(r["ok"]), str(r))
	igual(str(ev["estado"]), "resolvido")
	var e := Releases.estado_entrega(s)
	igual(str(e["producao"]["versao"]), "v1.1.1")
	verdadeiro((e["producao"]["bugs"] as Array).is_empty())
	verdadeiro(bool(e["bugs"][str(ev["bug"])]["corrigido"]))
	igual(str(EventosDinamicos._card(s, str(ev["bug"]))["etapa"]), "concluida")
	igual(_xp(s), xp)
	# Lote 4 final: falha e acerto aplicam a tabela; o XP continua sem mudar.
	_conferir_balanceamento(s, bal_antes, confianca, estresse)
	s = D20.carregar(s)
	Trabalho.atualizar(s)
	verdadeiro(EventosDinamicos.incidentes_possiveis(s).is_empty())
	_fim()


func test_4c_mitigacao_e_rollback() -> void:
	var s := T.incidente()
	var ev := T.criar(s, "incidente")
	T.investigar(s, ev)
	var xp := _xp(s)
	verdadeiro(bool(T.fazer(s, ev, "mitigacao", 20)["ok"]))
	igual(str(ev["estado"]), "mitigado")
	igual(int(Releases.estado_entrega(s)["producao"]["bugs"][0]["exposicao"]), 0)
	verdadeiro(not bool(Releases.estado_entrega(s)["bugs"][str(ev["bug"])]["corrigido"]))
	var r := T.fazer(s, ev, "rollback", 20)
	verdadeiro(bool(r["ok"]), str(r))
	igual(str(ev["estado"]), "resolvido")
	igual(str(Releases.estado_entrega(s)["producao"]["versao"]), "v1.0.0")
	igual(_xp(s), xp)
	_fim()


func test_4c_migracao_irreversivel_permite_roll_forward() -> void:
	var s := T.incidente("legado_irreversivel")
	var ev := T.criar(s, "incidente")
	T.investigar(s, ev)
	var lista := T.ids(s, ev)
	verdadeiro(not lista.has("rollback"))
	verdadeiro(lista.has("roll_forward"))
	verdadeiro(not T.fazer(s, ev, "rollback", 20)["ok"])
	var r := T.fazer(s, ev, "roll_forward", 20)
	verdadeiro(bool(r["ok"]), str(r))
	igual(str(ev["estado"]), "resolvido")

	s = T.incidente("servidor_unico")
	ev = T.criar(s, "incidente")
	T.investigar(s, ev)
	verdadeiro(not T.ids(s, ev).has("mitigacao"))
	_fim()


func test_4c_incidente_persiste_na_sprint_seguinte() -> void:
	for escolha in ["hotfix", "rollback"]:
		var s := T.incidente()
		var ev := T.criar(s, "incidente")
		EventosDinamicos.executar(s, "reconhecer", {"evento": str(ev["id"])})
		A.posicionar_sprint(s, 4)
		A.proximo_dia(s)
		igual(int(s.trabalho["sprint_numero"]), 2)
		var atual := str(Releases.atual(s)["id"])
		verdadeiro(EventosDinamicos.aberto(ev))
		T.investigar(s, ev)
		var r := T.fazer(s, ev, escolha, 20)
		verdadeiro(bool(r["ok"]), escolha + ": " + str(r))
		igual(str(ev["estado"]), "resolvido")
		igual(str(Releases.atual(s)["id"]), atual)
		igual(str(Releases.atual(s)["estado"]), "em_desenvolvimento")
	_fim()


func test_4c_reverter_hotfix_reabre_bug() -> void:
	var s := T.incidente()
	var ev := T.criar(s, "incidente")
	T.investigar(s, ev)
	verdadeiro(bool(T.fazer(s, ev, "hotfix", 20)["ok"]))
	var r := A.fazer(s, "rollback", {}, 20)
	verdadeiro(bool(r["ok"]), str(r))
	verdadeiro(not bool(Releases.estado_entrega(s)["bugs"][str(ev["bug"])]["corrigido"]))
	igual(EventosDinamicos.incidentes_possiveis(s).size(), 1)
	_fim()


func test_4d_refatoracao_usa_desafio_e_xp_existente() -> void:
	var s := T.partida(false)
	var r := Releases.atual(s)
	r["cenario"]["divida"] = 2
	var ev := T.criar(s, "gestor_qualidade")
	verdadeiro(bool(T.fazer(s, ev, "refatoracao")["ok"]))
	var tarefas: Array = s.trabalho["sprint"]["tarefas"]
	var indice := tarefas.size() - 1
	var xp := _xp(s)
	Trabalho.agir(s, "tarefa", indice)
	igual(str(s.trabalho["jornada"]["fase"]), "desafio")
	var correta := int(s.trabalho["jornada"]["desafio"]["correta"])
	var d: Dictionary = s.trabalho["jornada"]["desafio"]
	if str(d.get("tipo", "")) == "pipeline":
		for i in 3:
			Trabalho.agir(s, "responder", int(s.trabalho["jornada"]["desafio"]["correta"]))
	else:
		Trabalho.agir(s, "responder", correta)
	igual(str(tarefas[indice]["etapa"]), "concluida")
	igual(_xp(s), xp + 100)
	igual(int(Releases.atual(s)["cenario"]["divida"]), 1)
	verdadeiro(Trabalho._pagar_xp(s, tarefas[indice]).is_empty())
	igual(_xp(s), xp + 100)
	_fim()


func test_4d_contrato_novo_arquiva_eventos() -> void:
	var s := T.partida(false)
	T.criar(s, "po_urgente")
	s.emprego["candidatura"] = "c2"
	Trabalho.preparar(s)
	verdadeiro(not s.trabalho.has("eventos_dinamicos"))
	igual((s.trabalho.get("eventos_dinamicos_anteriores", []) as Array).size(), 1)
	_fim()


func _qtd_balanceamento(s: GameState) -> int:
	return (EventosDinamicos.estado(s).get("balanceamento_pendente", []) as Array).size()


## A mudança real de confiança e estresse é a soma do que foi aplicado depois de "antes".
func _conferir_balanceamento(s: GameState, antes: int, confianca: int, estresse: int) -> void:
	var lista: Array = EventosDinamicos.estado(s)["balanceamento_pendente"]
	var dc := 0
	var de := 0
	for i in range(antes, lista.size()):
		var item: Dictionary = lista[i]
		verdadeiro(bool(item["aplicado"]))
		dc += int(item["efetivo"]["confianca"])
		de += int(item["efetivo"]["estresse"])
	igual(int(s.trabalho["confianca"]), confianca + dc)
	igual(s.estresse, estresse + de)
