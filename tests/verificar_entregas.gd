extends SceneTree
## Telas do lote 3: mouse, toque, teclado e layout em 844×390.
##   godot --headless -s tests/verificar_entregas.gd
##   godot --resolution 844x390 -s tests/verificar_entregas.gd -- --capturas

const A := preload("res://tests/apoio_entregas.gd")
const D20 := preload("res://tests/apoio_d20.gd")
var falhas := 0
var checagens := 0
var game: Node
var settings: Node
var palco: Control
var painel: Control
var capturas := false
var pasta := "/tmp/entregas"


func _init() -> void:
	rodar.call_deferred()
	create_timer(180.0).timeout.connect(func() -> void:
		printerr("FALHA: tempo esgotado em verificar_entregas")
		quit(1))


func verificar(ok: bool, mensagem: String) -> void:
	checagens += 1
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func _f(n := 3) -> void:
	for i in range(n):
		await process_frame


func no(nome: String) -> Control:
	if not is_instance_valid(painel):
		return null
	return painel.find_child(nome, true, false) as Control


func texto(nome: String) -> String:
	var n := no(nome)
	return (n as Label).text if n is Label else ""


func estado() -> String:
	return JSON.stringify(game.state.to_dict())


func captura(nome: String) -> void:
	if not capturas or DisplayServer.get_name() == "headless":
		return
	await _f(2)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/%dx%d-%s.png" % [pasta, img.get_width(), img.get_height(), nome])


func mouse(nome: String) -> void:
	if DisplayServer.get_name() != "headless":
		await _f(2)
	var b := no(nome)
	verificar(b != null, "mouse: " + nome)
	if b == null:
		return
	var p := b.get_global_rect().get_center()
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	root.push_input(m, true)
	await _f(1)
	for pressionado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressionado
		e.position = p
		e.global_position = p
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressionado else 0
		if pressionado:
			var movimento := InputEventMouseMotion.new()
			movimento.position = p
			movimento.global_position = p
			root.push_input(movimento, true)
		root.push_input(e, true)
		await _f(1)


func toque(nome: String) -> void:
	var b := no(nome)
	verificar(b != null, "toque: " + nome)
	if b == null:
		return
	var p := b.get_global_rect().get_center()
	for pressionado in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.pressed = pressionado
		e.position = p
		root.push_input(e, true)
		await _f(1)
	await _f(2)


func tecla(codigo: Key) -> void:
	for pressionado in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.physical_keycode = codigo
		e.pressed = pressionado
		Input.parse_input_event(e)
		await _f(2)


func esperar_protecao() -> void:
	await create_timer(0.34).timeout


func conferir(contexto: String) -> void:
	verificar(is_instance_valid(painel), contexto + ": painel aberto")
	if not is_instance_valid(painel):
		return
	var area := painel.get_global_rect().grow(0.5)
	var rodape := no("Rodape")
	verificar(rodape != null and area.encloses(rodape.get_global_rect()), contexto + ": rodapé fixo visível")
	var botoes: Array[Button] = []
	for c: Control in painel.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c is ScrollBar or c.get_parent() is ScrollBar:
			continue
		var sc := _scroll(c)
		if sc == null:
			verificar(area.encloses(c.get_global_rect()), "%s: %s dentro do painel %s" % [contexto, c.name, str(c.get_global_rect())])
		else:
			verificar(c.get_global_rect().position.x >= sc.get_global_rect().position.x - 1 and c.get_global_rect().end.x <= sc.get_global_rect().end.x + 1, "%s: %s na largura da rolagem" % [contexto, c.name])
		if c is Label:
			var l := c as Label
			var fonte := l.get_theme_font("font")
			var tamanho := l.get_theme_font_size("font_size")
			if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
				if not l.clip_text:
					verificar(fonte.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x <= l.size.x + 1.0, "%s: texto cabe em %s: %s" % [contexto, l.name, l.text])
			else:
				var linhas := l.get_line_count()
				var altura := float(linhas) * fonte.get_height(tamanho) + float(maxi(0, linhas - 1)) * float(l.get_theme_constant("line_spacing"))
				verificar(altura <= l.size.y + 4.0, "%s: altura do texto em %s: %s" % [contexto, l.name, l.text])
		if c is Button:
			botoes.append(c)
			verificar(c.size.x >= 44 and c.size.y >= 44, "%s: alvo %s %s" % [contexto, c.name, str(c.size)])
			verificar((c as Button).pressed.get_connections().size() > 0, contexto + ": botão com função " + str(c.name))
	for i in botoes.size():
		for j in range(i + 1, botoes.size()):
			verificar(not _visivel(botoes[i]).intersects(_visivel(botoes[j])), "%s: sobreposição %s/%s" % [contexto, botoes[i].name, botoes[j].name])


func _visivel(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var sc := _scroll(c)
	return r.intersection(sc.get_global_rect()) if sc != null else r


func _scroll(c: Control) -> ScrollContainer:
	var n := c.get_parent()
	while n != null and n != painel:
		if n is ScrollContainer:
			return n as ScrollContainer
		n = n.get_parent()
	return null


func _pixels(t: Texture2D) -> PackedByteArray:
	if t == null:
		return PackedByteArray()
	var img: Image
	if t is AtlasTexture:
		var atlas := t as AtlasTexture
		img = atlas.atlas.get_image().get_region(Rect2i(atlas.region))
	else:
		img = t.get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img.get_data()

func nova(parcial := false, cenario := "") -> GameState:
	if is_instance_valid(painel):
		painel.fechar()
	for c in palco.get_children():
		palco.remove_child(c)
		c.queue_free()
	game.limpar_pausas()
	var s := A.partida(true, parcial, cenario)
	game.state = s
	await _f(2)
	return s


func abrir() -> Control:
	var quadro: Control = load("res://ui/computador_trabalho.gd").new()
	quadro.size = Vector2(844, 390)
	palco.add_child(quadro)
	await _f(3)
	var anterior := painel
	painel = quadro
	await acionar("AbrirEntregas", "mouse")
	painel = palco.get_node_or_null("PainelEntregas")
	verificar(painel != null, "quadro abre as entregas")
	if painel == null:
		painel = anterior
	await _f(3)
	return quadro


func mostrar(nome: String) -> void:
	var b := no(nome)
	if b == null:
		return
	var sc := _scroll(b)
	if sc != null:
		sc.ensure_control_visible(b)
	await _f(2)


func acionar(nome: String, modo: String) -> void:
	await esperar_protecao()
	await mostrar(nome)
	var b := no(nome) as Button
	verificar(b != null, "%s: existe %s" % [modo, nome])
	if b == null:
		return
	verificar(not b.disabled, "%s: habilitado %s (%s)" % [modo, nome, b.tooltip_text])
	match modo:
		"mouse":
			await mouse(nome)
		"toque":
			await toque(nome)
		"teclado":
			b.grab_focus()
			await _f(1)
			await tecla(KEY_ENTER)
	await _f(3)


func tela() -> String:
	return str(painel.get("_tela")) if is_instance_valid(painel) else ""


func verificar_tela(esperada: String, captura_nome: String) -> void:
	await _f(3)
	igual_tela(esperada)
	conferir(captura_nome)
	await captura(captura_nome)


func igual_tela(esperada: String) -> void:
	verificar(tela() == esperada, "tela esperada %s, veio %s" % [esperada, tela()])


func rodar() -> void:
	capturas = OS.get_cmdline_user_args().has("--capturas")
	DirAccess.make_dir_recursive_absolute(pasta)
	game = root.get_node("Game")
	settings = root.get_node("Settings")
	settings.reduzir_movimento = true
	D20.flag(false)
	A.flag(true)
	palco = Control.new()
	palco.set_anchors_preset(Control.PRESET_CENTER)
	palco.offset_left = -422
	palco.offset_right = 422
	palco.offset_top = -195
	palco.offset_bottom = 195
	root.add_child(palco)
	await _f()

	var modos := ["mouse", "toque", "teclado"]
	for modo: String in modos:
		var s := await nova(false, "microsservicos")
		await abrir()
		if painel == null:
			continue
		verificar(game.pausa_automatica(), "painel pausa o relógio")
		await verificar_tela("resumo", modo + "-01-sprint")
		await acionar("Preparar", modo)
		await verificar_tela("preparacao", modo + "-02-preparacao")
		await acionar("Escolha_blue_green", modo)
		verificar(str(painel.get("_escolha")) == "blue_green", modo + ": escolhe blue-green")
		await acionar("Confirmar", modo)
		verificar(str(Releases.atual(s)["estado"]) == "pronta_para_deploy", modo + ": confirma estratégia")
		settings.reduzir_movimento = false
		await acionar("Publicar", modo)
		if modo == "mouse" and tela() == "rolagem":
			await verificar_tela("rolagem", modo + "-03-rolagem")
		var minuto := s.minuto
		if no("Pular") != null:
			await acionar("Pular", modo)
		await _f(3)
		verificar(s.minuto == minuto, "animação não altera o tempo")
		settings.reduzir_movimento = true
		await verificar_tela("resultado", modo + "-04-resultado")
		await acionar("Continuar", modo)
		await verificar_tela("resumo", modo + "-05-resumo")

		# Garante uma versão publicada para exercitar rollback e sustentação.
		if str(Releases.atual(s)["estado"]) == "falha_publicacao":
			A.fazer(s, "investigar")
			A.publicar(s, 20, "blue_green")
			painel.call("_montar")
		await acionar("AbrirRollback", modo)
		await verificar_tela("rollback", modo + "-06-rollback")
		await acionar("Voltar", modo)
		await acionar("AbrirSustentacao", modo)
		await verificar_tela("sustentacao", modo + "-07-sustentacao")
		await acionar("Atividade_documentacao", modo)
		var reg: Dictionary = Releases.estado_entrega(s)["sustentacao"].get("1", {})
		verificar((reg.get("usadas", []) as Array).has("documentacao"), modo + ": atividade de sustentação")
		await tecla(KEY_ESCAPE)
		await _f(2)
		verificar(tela() == "resumo", modo + ": Esc volta ao resumo")
		await acionar("AbrirRollback", modo)
		await acionar("FazerRollback", modo)
		await _f(3)
		verificar(tela() == "resultado", modo + ": resultado do rollback")
		conferir(modo + " rollback resultado")
		await tecla(KEY_ESCAPE)
		await _f(2)
		await tecla(KEY_ESCAPE)
		await _f(2)
		verificar(not is_instance_valid(painel) or not painel.is_inside_tree(), modo + ": fecha o painel")

	# Canary publicado mostra o tempo para ampliar a exposição.
	var parcial_ex := await nova(false, "microsservicos")
	verificar(bool(A.publicar(parcial_ex, 20, "canary")["ok"]), "publica canary")
	await abrir()
	var expandir := no("Expandir") as Button
	verificar(expandir != null and expandir.text == "Ampliar para 100% · 15 min", "botão de ampliar mostra o tempo")
	conferir("canary publicado")
	await acionar("Expandir", "toque")
	verificar(int(Releases.estado_entrega(parcial_ex)["producao"]["exposicao"]) == 100, "amplia a exposição para 100%")

	# Daily durante a publicação fecha o painel e libera o convite.
	var d := await nova()
	d.trabalho["jornada"]["agenda_daily"] = {"hora": 700, "limite": 730, "proxima": 700, "status": "agendada", "alerta": false, "chamadas": 0, "adiamentos": 0}
	d.minuto = 680
	await abrir()
	await acionar("Preparar", "mouse")
	await acionar("Confirmar", "mouse")
	await acionar("Publicar", "mouse")
	await _f(3)
	verificar(str(d.trabalho["jornada"]["agenda_daily"]["status"]) == "convocada", "daily chamada durante o deploy")
	verificar(palco.get_node_or_null("PainelEntregas") == null, "painel sai da frente da daily")
	painel = null

	# Os dois acessos do quadro cabem quando as duas flags estão ligadas.
	D20.flag(true)
	var limpo := await nova()
	game.tempo_mudou.emit(limpo)
	var quadro: Control = load("res://ui/computador_trabalho.gd").new()
	quadro.size = Vector2(844, 390)
	palco.add_child(quadro)
	await _f(3)
	var b1 := quadro.find_child("AbrirD20", true, false) as Control
	var b2 := quadro.find_child("AbrirEntregas", true, false) as Control
	verificar(b1 != null and b2 != null and not b1.get_global_rect().intersects(b2.get_global_rect()), "acessos do quadro sem sobreposição")
	await captura("quadro-duas-flags")
	quadro.queue_free()
	await _f(2)

	D20.flag(false)
	A.flag(false)
	var desligado := D20.partida()
	game.state = desligado
	quadro = load("res://ui/computador_trabalho.gd").new()
	quadro.size = Vector2(844, 390)
	palco.add_child(quadro)
	await _f(3)
	verificar(quadro.find_child("AbrirEntregas", true, false) == null, "flag desligada esconde as entregas")
	print("verificar_entregas: %d verificações, %d falhas" % [checagens, falhas])
	quit(1 if falhas > 0 else 0)
