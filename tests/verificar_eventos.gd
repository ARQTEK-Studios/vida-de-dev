extends "res://tests/verificar_entregas.gd"
## Telas do lote 4: dailys, reuniões, eventos e incidentes.
##   godot --headless -s tests/verificar_eventos.gd
##   godot --resolution 844x390 -s tests/verificar_eventos.gd -- --capturas

const T := preload("res://tests/apoio_eventos.gd")
var controlador: Node
var quadro_atual: Control
var quadros_gif := 0
var fluxo := ""


func limpar() -> void:
	if is_instance_valid(controlador) and controlador.painel() != null:
		var p: Control = controlador.painel()
		# Fecha sem a restrição da decisão obrigatória, só para trocar de cenário.
		p.call("_ir", "lista")
		var s: GameState = game.state
		for id in EventosDinamicos.estado(s).get("ordem", []):
			EventosDinamicos.evento(s, str(id))["reconhecido"] = true
		p.fechar()
	painel = null
	for c in palco.get_children():
		palco.remove_child(c)
		c.queue_free()
	game.limpar_pausas()
	await _f(2)


func preparar_cena(s: GameState) -> void:
	game.state = s
	quadro_atual = load("res://ui/computador_trabalho.gd").new()
	quadro_atual.size = Vector2(844, 390)
	palco.add_child(quadro_atual)
	await _f(3)


func foto(nome: String) -> void:
	await _f(3)
	if is_instance_valid(painel):
		if no("ReuniaoEvento") != null:
			var area := painel.get_global_rect().grow(0.5)
			for c: Control in painel.find_children("Opcao_*", "Button", true, false):
				verificar(c.size.x >= 44 and c.size.y >= 42, nome + ": alvo " + str(c.name))
				verificar(c.get_global_rect().position.x >= area.position.x and c.get_global_rect().end.x <= area.end.x, nome + ": largura " + str(c.name))
		else:
			conferir(nome)
	if not nome.begins_with("toque-") and not nome.begins_with("teclado-"):
		await captura(nome)
	await quadro_gif()


func quadro_gif() -> void:
	if not capturas or fluxo.is_empty() or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/gif-%s-%03d.png" % [pasta, fluxo, quadros_gif])
	quadros_gif += 1


func iniciar_fluxo(nome: String) -> void:
	fluxo = nome
	quadros_gif = 0


func abrir_eventos(modo: String) -> void:
	painel = quadro_atual
	await acionar("AbrirEventos", modo)
	painel = controlador.painel()
	verificar(painel != null, "quadro abre eventos e incidentes")
	await _f(3)


func rodar() -> void:
	pasta = "/tmp/eventos"
	capturas = OS.get_cmdline_user_args().has("--capturas")
	DirAccess.make_dir_recursive_absolute(pasta)
	game = root.get_node("Game")
	settings = root.get_node("Settings")
	settings.reduzir_movimento = true
	D20.flag(false)
	palco = Control.new()
	palco.set_anchors_preset(Control.PRESET_CENTER)
	palco.offset_left = -422
	palco.offset_right = 422
	palco.offset_top = -195
	palco.offset_bottom = 195
	root.add_child(palco)
	await _f()
	controlador = game.get_node_or_null("ControladorEventos")
	verificar(controlador != null, "controlador global instalado")
	if controlador == null:
		quit(1)
		return

	for modo: String in ["mouse", "toque", "teclado"]:
		await limpar()
		var s := T.partida(false)
		await preparar_cena(s)
		iniciar_fluxo("po" if modo == "mouse" else "")
		await foto(modo + "-01-quadro")
		var ev := T.criar(s, "po_urgente")
		game._sincronizar_pausas_automaticas()
		verificar(game.tem_motivo("evento_dinamico"), "decisão obrigatória congela o relógio")
		await abrir_eventos(modo)
		verificar(no("ReuniaoEvento") != null, "PO usa a videochamada")
		await foto(modo + "-02-po")
		await tecla(KEY_ESCAPE)
		verificar(controlador.painel() != null, "Esc não fecha decisão obrigatória")
		var antes := (s.trabalho["sprint"]["tarefas"] as Array).size()
		await acionar("Opcao_alternativa", modo)
		igual_tela("resultado")
		verificar((s.trabalho["sprint"]["tarefas"] as Array).size() == antes + 1, "alternativa adiciona card")
		verificar(not game.tem_motivo("evento_dinamico"), "decisão libera a pausa do evento")
		await foto(modo + "-03-po-resultado")
		await acionar("Continuar", modo)
		verificar(controlador.painel() == null, "continua para o quadro")

		# Incidente: investigação, mitigação e hotfix.
		await limpar()
		s = T.incidente()
		await preparar_cena(s)
		iniciar_fluxo("incidente" if modo == "mouse" else "")
		ev = T.criar(s, "incidente")
		game._sincronizar_pausas_automaticas()
		await abrir_eventos(modo)
		await foto(modo + "-04-incidente")
		verificar((no("Opcao_hotfix") as Button).disabled, "hotfix exige investigação")
		await acionar("Investigar_logs", modo)
		await acionar("Investigar_metricas", modo)
		await foto(modo + "-05-investigacao")
		verificar(not (no("Opcao_hotfix") as Button).disabled, "investigação libera hotfix")
		await acionar("Opcao_mitigacao", modo)
		await foto(modo + "-06-mitigacao")
		await acionar("Confirmar", modo)
		verificar(str(ev["estado"]) == "mitigado" or str(ev["estado"]) == "aberto", "mitigação executada")
		await foto(modo + "-07-mitigacao-resultado")
		await acionar("Continuar", modo)
		if bool(ev.get("requer_investigacao", false)):
			await acionar("Investigar_logs", modo)
		# Resultado determinístico para a captura final, pela mesma regra do domínio.
		var xp := int(s.progressao.get("xp", 0))
		if modo == "mouse":
			await acionar("Opcao_hotfix", modo)
			await foto(modo + "-08-hotfix")
			settings.reduzir_movimento = false
			await acionar("Confirmar", modo)
			if tela() == "rolagem":
				await foto(modo + "-09-rolagem")
				await acionar("Pular", modo)
			settings.reduzir_movimento = true
		else:
			await acionar("Opcao_hotfix", modo)
			await acionar("Confirmar", modo)
		igual_tela("resultado")
		verificar(int(s.progressao.get("xp", 0)) == xp, "hotfix não concede XP")
		await foto(modo + "-10-hotfix-resultado")
		await acionar("Continuar", modo)

	# Rollback e roll-forward.
	for escolha: String in ["rollback", "roll_forward"]:
		await limpar()
		var s := T.incidente("monolito_replicado" if escolha == "rollback" else "legado_irreversivel")
		var ev := T.criar(s, "incidente")
		T.investigar(s, ev)
		await preparar_cena(s)
		iniciar_fluxo(escolha)
		await abrir_eventos("mouse")
		await acionar("Evento0", "mouse")
		if escolha == "roll_forward":
			verificar(no("Opcao_rollback") == null, "rollback indisponível com migração irreversível")
		await acionar("Opcao_" + escolha, "mouse")
		await foto(escolha + "-01-escolha")
		await acionar("Confirmar", "mouse")
		igual_tela("resultado")
		await foto(escolha + "-02-resultado")
		await acionar("Continuar", "mouse")
		if controlador.painel() != null:
			await acionar("Voltar", "mouse")
		else:
			await abrir_eventos("mouse")
		await foto(escolha + "-03-lista")
		await acionar("AbrirHistorico", "mouse")
		igual_tela("historico")
		await foto(escolha + "-04-historico")
		await acionar("Voltar", "mouse")
		await acionar("Fechar", "mouse")

	# Reunião com o gestor e evento opcional.
	await limpar()
	var g := T.partida(false)
	load("res://tests/apoio_entregas.gd").posicionar_sprint(g, 2 if "g" == "d" else 3)
	T.criar(g, "gestor_prazo")
	await preparar_cena(g)
	iniciar_fluxo("gestor")
	await abrir_eventos("mouse")
	verificar(no("ReuniaoEvento") != null, "gestor usa a videochamada")
	await foto("gestor-01")
	await acionar("Opcao_replanejar", "mouse")
	await foto("gestor-02")
	await acionar("Continuar", "mouse")

	await limpar()
	var o := T.partida(false)
	var opcional := T.criar(o, "ambiente")
	await preparar_cena(o)
	iniciar_fluxo("")
	await abrir_eventos("mouse")
	await acionar("Evento0", "mouse")
	await foto("opcional-01")
	await acionar("Opcao_diagnosticar", "mouse")
	await foto("opcional-02")
	await acionar("Confirmar", "mouse")
	verificar(str(opcional["estado"]) == "concluido", "evento opcional concluído")
	await foto("opcional-03")
	await acionar("Continuar", "mouse")

	# Daily contextual na videochamada existente.
	await limpar()
	var d := T.partida(false)
	load("res://tests/apoio_entregas.gd").posicionar_sprint(d, 2 if "d" == "d" else 3)
	Trabalho.fechar_antes_de_dormir(d)
	d.dia += 1
	while not Trabalho.dia_util(d):
		d.dia += 1
	d.minuto = 540
	Trabalho.preparar(d)
	Trabalho.agir(d, "iniciar")
	Trabalho.agir(d, "esperar_daily")
	Trabalho.agir(d, "entrar_daily")
	game.state = d
	var chamada: Control = load("res://ui/videochamada_trabalho.gd").new()
	chamada.size = Vector2(844, 390)
	chamada.connect("agir", func(acao: String, valor: int): game.acao_trabalho(acao, valor))
	palco.add_child(chamada)
	await _f(3)
	chamada.atualizar()
	painel = chamada
	iniciar_fluxo("daily")
	await _f(3)
	await captura("daily-01")
	await quadro_gif()
	var respostas: Array = chamada.respostas()
	verificar(respostas.size() == 3, "daily tem três respostas")
	verificar(str(chamada.get("_conteudo")["texto"]).contains("sprint"), "daily mostra o contexto da sprint")
	await acionar("Resposta0", "mouse")
	verificar(str(d.trabalho["jornada"]["fase"]) == "quadro", "resposta conclui a daily")
	chamada.visible = false
	painel = null
	quadro_atual = load("res://ui/computador_trabalho.gd").new()
	quadro_atual.size = Vector2(844, 390)
	palco.add_child(quadro_atual)
	await _f(3)
	await captura("daily-02")
	await quadro_gif()
	iniciar_fluxo("")

	# Abertura automática na cena real do expediente.
	await limpar()
	var automatico := T.partida(false)
	game.state = automatico
	var cena: Node = load("res://scenes/trabalho/trabalho.tscn").instantiate()
	root.add_child(cena)
	current_scene = cena
	await _f(4)
	var novo := T.criar(automatico, "po_escopo")
	await _f(4)
	painel = controlador.painel()
	verificar(painel != null and str(painel.get("_ev_id")) == str(novo["id"]), "evento obrigatório abre automaticamente")
	await foto("automatico-01")
	if painel != null:
		await acionar("Opcao_recusar", "mouse")
		await acionar("Continuar", "mouse")
	current_scene = null
	root.remove_child(cena)
	cena.queue_free()
	await _f(3)

	await limpar()
	T.flag(false)
	var desligado := D20.partida()
	await preparar_cena(desligado)
	verificar(quadro_atual.find_child("AbrirEventos", true, false) == null, "flag desligada esconde os eventos")
	print("verificar_eventos: %d verificações, %d falhas" % [checagens, falhas])
	quit(1 if falhas > 0 else 0)
