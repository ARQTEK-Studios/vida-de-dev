extends "res://tests/verificar_continuidade.gd"
## Integração do expediente com todas as flags relacionadas ligadas ao mesmo tempo (ADR 0039).
##   godot --headless -s tests/verificar_integracao_expediente.gd
##   godot --resolution 844x390 -s tests/verificar_integracao_expediente.gd -- --capturas

const FLAGS := ["piloto_d20", "entregas_v1", "eventos_v1", "empresas_v1", "rpg_social_v1",
	"jornada_flexivel_v2", "banco_horas_v1", "negociacao_salarial_v1", "desempenho_v1",
	"promocoes_v1", "continuidade_v1"]


func eventos() -> Control:
	return game.get_node("ControladorEventos").call("painel") as Control


func jornada_ui() -> CanvasLayer:
	return game.get_node("ControladorJornada") as CanvasLayer


func abertos(s: GameState) -> Array:
	var lista: Array = []
	var d := EventosDinamicos.estado(s)
	for id in d.get("ordem", []):
		var ev: Dictionary = d["eventos"][id]
		if EventosDinamicos.aberto(ev) and str(ev["canal"]) != "daily":
			lista.append(ev)
	return lista


## Segura a geração natural até o momento do teste.
func segurar(s: GameState) -> void:
	var d := EventosDinamicos._init_estado(s)
	for ev: Dictionary in abertos(s):
		EventosDinamicos._encerrar(s, ev, "dispensado", "")
	d["por_dia"][str(s.dia)] = int(EventosDinamicos.dados()["limites"]["por_dia"])
	game._sincronizar_pausas_automaticas()


func liberar(s: GameState) -> void:
	var d := EventosDinamicos._init_estado(s)
	d["por_dia"][str(s.dia)] = 0
	d["ultimo"] = -1


func partida(concluir := true) -> GameState:
	var s := C.partida(concluir)
	s.emprego["salario"] = 500000
	s.emprego["nivel"] = "pleno"
	segurar(s)
	return s


## Um minuto do relógio, como o Game faria ao retomar.
func tique(s: GameState) -> void:
	var lista := Simulation.avancar_tempo(s, 1)
	game._sincronizar_pausas_automaticas()
	game._emitir(lista)
	game.tempo_mudou.emit(s)


func obrigatorio(s: GameState) -> Dictionary:
	var ev := E.criar(s, "po_urgente")
	verificar(not ev.is_empty(), "evento obrigatório criado")
	game._sincronizar_pausas_automaticas()
	game.tempo_mudou.emit(s)
	return ev


func sem_evento(contexto: String) -> void:
	await _f(6)
	verificar(eventos() == null, contexto + ": evento não cobre a tela")


## Responde o evento aberto pela interface e volta ao quadro.
func resolver_evento(s: GameState, contexto: String) -> void:
	await _f(6)
	var p := eventos()
	verificar(p != null, contexto + ": evento aparece depois")
	if p == null:
		return
	painel = p
	var ev := EventosDinamicos.evento(s, str(p.get("_ev_id")))
	verificar(not ev.is_empty(), contexto + ": evento identificado")
	if ev.is_empty():
		return
	if str(ev["tipo"]) == "incidente":
		if no("Depois") != null:
			await acionar("Depois", "mouse")
		p = eventos()
		if p != null:
			p.call("fechar")
	elif not bool(ev["obrigatorio"]):
		await acionar("Dispensar", "mouse")
		p = eventos()
		if p != null:
			p.call("fechar")
	else:
		var escolha := ""
		for op: Dictionary in EventosDinamicos.opcoes(s, ev):
			var b := botao("Opcao_" + str(op["id"]))
			if b != null and not b.disabled and (escolha.is_empty() or not bool(op["d20"])):
				escolha = str(op["id"])
		verificar(not escolha.is_empty(), contexto + ": há resposta disponível")
		if escolha.is_empty():
			return
		await acionar("Opcao_" + escolha, "mouse")
		if no("Confirmar") != null and EventosDinamicos.aberto(ev):
			await acionar("Confirmar", "mouse")
		await _f(4)
		verificar(not EventosDinamicos.aberto(ev), contexto + ": evento decidido")
		if eventos() != null:
			painel = eventos()
			if no("Continuar") != null:
				await acionar("Continuar", "mouse")
			elif no("Fechar") != null:
				await acionar("Fechar", "mouse")
	await _f(4)
	verificar(eventos() == null, contexto + ": painel de eventos fechado")
	verificar(not game.tem_motivo("evento_dinamico"), contexto + ": relógio liberado")
	await atualizar()


func card(s: GameState, i: int) -> String:
	return str(C.tarefa(s, i)["codigo"]).replace(".", "_")


func convocar(s: GameState) -> Dictionary:
	var a: Dictionary = s.trabalho["jornada"]["agenda_daily"]
	a["status"] = "convocada"
	a["hora"] = s.minuto
	a["limite"] = s.minuto + 30
	a["alerta"] = false
	return a


func rodar() -> void:
	pasta = "/tmp/continuidade-ajustes/capturas"
	capturas = OS.get_cmdline_user_args().has("--capturas")
	DirAccess.make_dir_recursive_absolute(pasta)
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nvar dados := {}\nfunc escrever(d: Dictionary) -> Error:\n\tdados = JSON.parse_string(JSON.stringify(d))\n\treturn OK\nfunc ler() -> Dictionary:\n\treturn dados\nfunc tem_save() -> bool:\n\treturn not dados.is_empty()\n"
	memoria.reload()
	root.get_node("SaveSystem").set_script(memoria)
	game = root.get_node("Game")
	settings = root.get_node("Settings")
	settings.reduzir_movimento = true
	await _f(2)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(-20, -20), Vector2(-10, -20), Vector2(-10, -10)]))
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		await create_timer(0.5).timeout

	var antes := C.ligar()
	for f: String in FLAGS:
		verificar((MotorD20.dados()["feature_flags"] as Dictionary).has(f), "flag existe: " + f)
		C.flag(f, true)
	for f: String in FLAGS:
		verificar(MotorD20.habilitado(f), "flag ligada: " + f)

	# Quadro com todas as flags.
	var s := partida(false)
	C.tarefa(s, 0)["pontos"] = 2
	C.tarefa(s, 1)["pontos"] = 3
	C.tarefa(s, 2)["pontos"] = 5
	await abrir_cena(s)
	for nome: String in ["AbrirD20", "AbrirEventos", "AbrirEntregas"]:
		dentro(no(nome), nome)
	verificar(botao(card(s, 0)).text.contains("−4 energia"), "desenvolvimento simples custa 4")
	verificar(botao(card(s, 1)).text.contains("−8 energia"), "intermediário custa 8")
	verificar(botao(card(s, 2)).text.contains("−12 energia"), "complexo custa 12")
	verificar(no("AvisoEnergia") == null, "sem aviso com energia cheia")
	await foto("01-quadro-integrado")

	# Aviso único de energia.
	s.energia = 7
	await atualizar()
	verificar(quadro().find_children("AvisoEnergia", "", true, false).size() == 1, "uma mensagem de energia")
	verificar(not botao(card(s, 0)).disabled, "card simples liberado com 7")
	var bloqueado := botao(card(s, 1))
	verificar(bloqueado.disabled and (bloqueado.get_node("Cadeado") as TextureRect).texture == TemaExpedienteV4.icone("cadeado"), "cadeado no card bloqueado")
	verificar(bloqueado.text.contains("−8 energia") and not bloqueado.text.contains("Precisa"), "card mostra só o custo")
	verificar(bloqueado.tooltip_text.contains("Precisa de 8"), "tooltip explica o bloqueio")
	var repetidas := 0
	for b: Button in quadro().find_children("*", "Button", true, false):
		if b.text.contains("Precisa de") or b.text.contains("Energia em"):
			repetidas += 1
	for l: Label in quadro().find_children("*", "Label", true, false):
		if l.name != "AvisoEnergia" and (l.text.contains("Precisa de") or l.text.contains("Energia em")):
			repetidas += 1
	verificar(repetidas == 0, "nenhuma mensagem repetida")
	await foto("02-aviso-unico")
	await toque(card(s, 1))
	verificar(C.fase(s) == "quadro", "toque não abre card bloqueado")
	verificar(texto("AvisoEnergia").contains("Precisa de 8"), "toque explica na mensagem única: " + texto("AvisoEnergia"))
	await foto("03-toque-explica")
	botao(card(s, 0)).grab_focus()
	await _f(2)
	verificar(texto("AvisoEnergia").begins_with("Energia insuficiente"), "mensagem volta ao sair do foco")
	await tecla(KEY_TAB)
	verificar(botao(card(s, 1)).has_focus(), "teclado alcança o card bloqueado")
	verificar(texto("AvisoEnergia").contains("Precisa de 8"), "foco explica o bloqueio")
	await foto("04-foco-teclado")
	await mostrar(card(s, 2))
	var pos := botao(card(s, 2)).get_global_rect().get_center()
	var m := InputEventMouseMotion.new()
	m.position = pos
	m.global_position = pos
	root.push_input(m, true)
	await _f(2)
	verificar(root.gui_get_hovered_control() == botao(card(s, 2)), "mouse alcança o tooltip do card")

	# D20.
	s = partida(false)
	await abrir_cena(s)
	await acionar("AbrirD20", "mouse")
	painel = cena.find_child("PainelD20", true, false) as Control
	verificar(painel != null, "D20 abre")
	liberar(s)
	await acionar("Rolar", "mouse")
	verificar(not abertos(s).is_empty(), "D20 gera evento naturalmente")
	await sem_evento("D20")
	await foto("05-d20-com-evento-aguardando")
	await acionar("Fechar", "mouse")
	await resolver_evento(s, "D20")

	s = partida(false)
	await abrir_cena(s)
	await acionar("AbrirD20", "mouse")
	painel = cena.find_child("PainelD20", true, false) as Control
	obrigatorio(s)
	await sem_evento("D20 com obrigatório")
	painel.call("_montar")
	await _f(3)
	verificar(botao("Rolar") == null or botao("Rolar").disabled, "D20 espera a decisão obrigatória")
	await acionar("Fechar", "mouse")
	await resolver_evento(s, "D20 obrigatório")
	await acionar("AbrirD20", "mouse")
	painel = cena.find_child("PainelD20", true, false) as Control
	verificar(botao("Rolar") != null and not botao("Rolar").disabled, "D20 liberado depois do evento")
	await acionar("Fechar", "mouse")

	# Deploy.
	s = partida()
	await abrir_cena(s)
	await acionar("AcaoContextual", "mouse")
	painel = entregas()
	liberar(s)
	await acionar("Preparar", "mouse")
	tique(s)
	verificar(not abertos(s).is_empty(), "preparação gera evento naturalmente")
	await sem_evento("preparação")
	await foto("06-deploy-com-evento-aguardando")
	await acionar("Voltar", "mouse")
	await acionar("Fechar", "mouse")
	await resolver_evento(s, "preparação")
	s = partida()
	A.preparar(s)
	await abrir_cena(s)
	await acionar("AbrirEntregas", "mouse")
	painel = entregas()
	await acionar("Escolher", "mouse")
	liberar(s)
	await acionar("Publicar", "mouse")
	tique(s)
	verificar(not abertos(s).is_empty(), "deploy gera evento naturalmente")
	await sem_evento("deploy")
	await foto("07-resultado-deploy")
	await acionar("Continuar", "mouse")
	await acionar("Fechar", "mouse")
	await resolver_evento(s, "deploy")

	# Refinamento.
	s = partida()
	C.publicar(s)
	await abrir_cena(s)
	verificar(botao("AcaoContextual").text.contains("−6 energia"), "refinamento mostra custo")
	s.energia = 5
	await atualizar()
	verificar(botao("AcaoContextual").disabled and botao("AcaoContextual").has_node("Cadeado"), "refinamento com cadeado")
	verificar(no("MotivoAcaoContextual") == null and no("AvisoEnergia") != null, "refinamento usa a mensagem única")
	await foto("08-refinamento-sem-energia")
	s.energia = 100
	await atualizar()
	jornada_ui().set("dado_teste", 18)
	await acionar("AcaoContextual", "mouse")
	jornada_ui().set("dado_teste", 0)
	painel = chamada()
	limites_chamada(painel, "refinamento integrado")
	liberar(s)
	await acionar("Resposta1", "mouse")
	verificar(no("ResultadoRefinamento") != null, "refinamento integrado concluído")
	verificar(not abertos(s).is_empty(), "refinamento gera evento naturalmente")
	await sem_evento("refinamento")
	await foto("09-refinamento-com-evento-aguardando")
	await acionar("Resposta0", "mouse")
	await resolver_evento(s, "refinamento")
	verificar(ContinuidadeExpediente.pendentes(s) > 0, "tickets refinados no quadro")

	s = partida()
	C.publicar(s)
	await abrir_cena(s)
	await acionar("AcaoContextual", "mouse")
	painel = chamada()
	s.energia = 4
	var confianca := int(s.trabalho["confianca"])
	await acionar("Resposta3", "mouse")
	verificar(botao("Resposta0").text == EnergiaAtividade.texto("reuniao_sair"), "refinamento oferece saída sem energia")
	await foto("10-refinamento-saida")
	await acionar("Resposta0", "mouse")
	verificar(chamada() == null and int(s.trabalho["confianca"]) == confianca and s.energia == 4, "saída do refinamento sem penalidade")

	# Daily.
	s = partida(false)
	var a := convocar(s)
	await abrir_cena(s)
	await acionar("EntrarDaily", "mouse")
	await atualizar()
	verificar(C.fase(s) == "daily", "daily aberta")
	liberar(s)
	game.tempo_mudou.emit(s)
	await sem_evento("daily")
	obrigatorio(s)
	await sem_evento("daily com obrigatório")
	painel = cena.get("_videochamada") as Control
	await foto("11-daily-integrada")
	var escolha_daily := ""
	for b: Button in painel.call("respostas"):
		if not b.disabled and escolha_daily.is_empty():
			escolha_daily = str(b.name)
	segurar(s)
	var d := EventosDinamicos.estado(s)
	d["por_dia"][str(s.dia)] = 0
	await acionar(escolha_daily, "mouse")
	verificar(str(a["status"]) == "concluida", "daily concluída")
	verificar(not abertos(s).is_empty(), "evento surge depois da daily")
	await resolver_evento(s, "daily")

	s = partida(false)
	a = convocar(s)
	s.energia = 4
	await abrir_cena(s)
	verificar(no("DailySemEnergia") != null and no("AvisoEnergia") != null, "daily sem energia no quadro")
	verificar(not texto("Daily").contains("Energia em"), "linha da daily não repete o aviso")
	await foto("12-daily-sem-energia")
	confianca = int(s.trabalho["confianca"])
	await acionar("DailySemEnergia", "mouse")
	verificar(str(a["status"]) == "recusada" and int(s.trabalho["confianca"]) == confianca, "daily sem penalidade")

	# Onboarding e call do colega.
	var n := 13
	for fase: String in ["onboarding", "interrupcao"]:
		s = partida(false)
		s.trabalho["jornada"]["fase"] = fase
		await abrir_cena(s)
		obrigatorio(s)
		await sem_evento(fase)
		s.energia = 3
		await atualizar()
		painel = cena.get("_videochamada") as Control
		verificar(botao("Resposta0").text == EnergiaAtividade.texto("reuniao_sair"), fase + ": saída sem energia")
		for b: Button in painel.call("respostas"):
			verificar(str(b.get_meta("opcao", "")) != "2", fase + ": saída penalizada substituída")
		limites_chamada(painel, fase)
		await foto("%d-%s-sem-energia" % [n, fase])
		n += 1
		confianca = int(s.trabalho["confianca"])
		if fase == "onboarding":
			await acionar("Resposta0", "mouse")
		else:
			var v3: Node = painel.call("chamada")
			await tecla(KEY_ESCAPE)
			verificar(bool(v3.call("confirmacao_aberta")), "Esc confirma a saída")
			await acionar("Sair", "mouse")
			await _f(4)
		verificar(C.fase(s) == "quadro" and int(s.trabalho["confianca"]) == confianca, fase + ": sem penalidade")
		await resolver_evento(s, fase)

	# Resultado do ticket.
	s = partida(false)
	await abrir_cena(s)
	await acionar(card(s, 0), "mouse")
	await acionar("Opcao%d" % int(C.desafio(s)["correta"]), "mouse")
	liberar(s)
	await acionar("Executar", "mouse")
	verificar(bool(quadro().get("_resultado_aberto")), "resultado do ticket aberto")
	verificar(not abertos(s).is_empty(), "ticket gera evento naturalmente")
	await sem_evento("resultado do ticket")
	await foto("15-resultado-ticket")
	quadro().set("_resultado_aberto", false)
	await atualizar()
	await resolver_evento(s, "resultado do ticket")

	# Outras chamadas do controlador de jornada.
	s = partida(false)
	await abrir_cena(s)
	jornada_ui().call("abrir_banco")
	obrigatorio(s)
	await sem_evento("banco de horas")
	jornada_ui().set("_modo", "")
	jornada_ui().call("_mostrar_camada", false)
	await resolver_evento(s, "banco de horas")

	# Fim do expediente com evento obrigatório pendente.
	s = partida(false)
	await abrir_cena(s)
	obrigatorio(s)
	s.minuto = int(Trabalho.horario(s)["fim"])
	game._sincronizar_pausas_automaticas()
	game.tempo_mudou.emit(s)
	await _f(6)
	verificar(JornadaFlexivel.decisao_pendente(s), "decisão de fim de expediente")
	verificar(eventos() == null, "evento sem tempo não trava o fim do expediente")
	await atualizar()
	await foto("16-fim-expediente")
	var botoes: Array = jornada_ui().get("_botoes").get_children()
	(botoes[0] as Button).pressed.emit()
	await _f(4)
	verificar(bool(s.trabalho["jornada"]["fechada"]), "expediente encerrado")

	s = partida(false)
	await abrir_cena(s)
	obrigatorio(s)
	await _f(6)
	verificar(eventos() != null, "evento obrigatório aberto")
	s.minuto = int(Trabalho.horario(s)["fim"])
	game._sincronizar_pausas_automaticas()
	game.tempo_mudou.emit(s)
	await _f(6)
	verificar(eventos() == null and jornada_ui().visible, "fim do expediente assume depois do evento expirado")

	# Hora extra e desempenho.
	s = partida(false)
	s.minuto = int(Trabalho.horario(s)["fim"])
	Trabalho.atualizar(s)
	await abrir_cena(s)
	game.tempo_mudou.emit(s)
	await _f(4)
	botoes = jornada_ui().get("_botoes").get_children()
	(botoes[botoes.size() - 1] as Button).pressed.emit()
	await _f(4)
	verificar(JornadaFlexivel.em_hora_extra(s), "hora extra iniciada")
	await atualizar()
	var indice := 0
	await acionar(card(s, indice), "mouse")
	await acionar("Opcao%d" % int(C.desafio(s)["correta"]), "mouse")
	await acionar("Executar", "mouse")
	var sp: Dictionary = Desempenho.estado(s)["sprints"][str(s.trabalho["sprint_numero"])]
	verificar(int(sp["entregas"]) == 1 and int(sp["no_prazo"]) == 1, "entrega em hora extra conta no prazo")
	quadro().set("_resultado_aberto", false)
	await atualizar()
	await foto("17-hora-extra")

	# Capacidade esgotada.
	s = partida()
	C.publicar(s)
	A.posicionar_sprint(s, 4)
	s.minuto = int(Trabalho.horario(s)["fim"]) - 40
	C.refinar(s)
	await abrir_cena(s)
	verificar(texto("DescricaoContextual").contains("Próximo objetivo"), "próximo objetivo no quadro")
	await foto("18-proximo-objetivo")

	# Quarto ciclo.
	s = partida()
	for i in 3:
		s.minuto = 660
		C.publicar(s)
		C.refinar(s)
		A.concluir_atividades(s)
	s.minuto = 660
	C.publicar(s)
	await abrir_cena(s)
	verificar(no("AcaoContextual") != null and botao("AcaoContextual").text.begins_with("Iniciar refinamento"), "quarto refinamento disponível")
	await foto("19-quarto-refinamento")

	# Rollback.
	s = partida()
	C.publicar(s)
	await abrir_cena(s)
	await acionar("AbrirEntregas", "mouse")
	painel = entregas()
	painel.call("_ir", "rollback")
	await _f(4)
	verificar(no("FazerRollback") != null and botao("FazerRollback").text.contains("−8 energia"), "rollback das entregas custa 8")
	await foto("20-rollback-entregas")
	var t := C.partida(false)
	A.concluir_atividades(t, true)
	segurar(t)
	verificar(bool(A.publicar(t, 20, "direto", true)["ok"]), "publicação com bug")
	var inc := E.criar(t, "incidente")
	inc["severidade"] = "P0"
	inc["reconhecido"] = true
	inc["apresentado"] = true
	t.energia = 100
	E.investigar(t, inc)
	inc["severidade"] = "P0"
	t.energia = 100
	await abrir_cena(t)
	painel = game.get_node("ControladorEventos").call("abrir")
	painel.call("_abrir_evento", str(inc["id"]))
	await _f(4)
	verificar(no("Opcao_rollback") != null and botao("Opcao_rollback").text.contains("−8 energia"), "rollback do incidente custa 8")
	verificar(botao("Opcao_hotfix").text.contains("−15 energia"), "hotfix crítico mantém custo próprio")
	await foto("21-rollback-incidente")

	# Save e carga com todas as flags.
	var salvo := C.carregar(s)
	Trabalho.preparar(salvo)
	verificar(ContinuidadeExpediente.ciclo_ativo(salvo), "save carregado com todas as flags")

	# DevLab.
	await fechar_cena()
	var estudo := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(estudo)
	estudo.energia = 60
	estudo.progressao["atributos"]["front"] = 100
	game.state = estudo
	var lab: Control = load("res://ui/devlab/devlab.gd").new()
	root.add_child(lab)
	lab.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lab.offset_left = -422
	lab.offset_right = 422
	lab.offset_top = -195
	lab.offset_bottom = 195
	lab.call("configurar", Estudos.catalogo(), Estudos.perfil(estudo))
	lab.call("mostrar_trilhas", "front")
	await _f(4)
	var vistos := {}
	for b: Button in lab.find_children("*", "Button", true, false):
		for custo in [4, 8, 12]:
			if b.text.contains("−%d energia" % custo):
				vistos[custo] = true
	verificar(vistos.size() == 3, "DevLab mostra 4, 8 e 12")
	await foto("22-devlab-basico")
	for custo in [8, 12]:
		for b: Button in lab.find_children("*", "Button", true, false):
			if b.text.contains("−%d energia" % custo):
				var sc := _scroll(b)
				if sc != null:
					sc.scroll_vertical = int(b.position.y)
				break
		await foto("22-devlab-%d" % custo)
	lab.queue_free()
	await _f(2)

	C.restaurar(antes)
	print("verificar_integracao_expediente: %d verificações, %d falhas" % [checagens, falhas])
	quit(1 if falhas > 0 else 0)
