extends SceneTree
## Piloto D20 com entrada real.
##   godot --headless -s tests/verificar_d20.gd
##   godot --resolution 844x390 -s tests/verificar_d20.gd -- --capturas

const Apoio := preload("res://tests/apoio_d20.gd")
var falhas := 0
var checagens := 0
var game: Node
var cena: Control
var _capturas := false


func _init() -> void:
	rodar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
	checagens += 1
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func _f(n := 4) -> void:
	for i in n:
		await process_frame


func _clicar(nome: String) -> void:
	if nome in ["Pular", "Fechar"]:
		await create_timer(0.32).timeout
	var b := cena.find_child(nome, true, false) as Button
	verificar(b != null and b.is_visible_in_tree(), "botão visível: " + nome)
	if b == null:
		return
	if DisplayServer.get_name() != "headless":
		await create_timer(0.12).timeout
		b = cena.find_child(nome, true, false) as Button
		if b == null:
			verificar(false, "botão disponível: " + nome)
			return
	var p: Vector2 = b.get_global_rect().get_center()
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
		if pressionado:
			e.button_mask = MOUSE_BUTTON_MASK_LEFT
			var movimento := InputEventMouseMotion.new()
			movimento.position = p
			movimento.global_position = p
			root.push_input(movimento, true)
		root.push_input(e, true)
		await _f(2)
	await _f(3)


func _esc() -> void:
	for pressionado in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = pressionado
		Input.parse_input_event(e)
		await _f(2)


func _painel() -> Control:
	return cena.find_child("PainelD20", true, false) as Control


func _texto(nome: String) -> String:
	var p := _painel()
	if p == null:
		return ""
	var n := p.find_child(nome, true, false)
	if n is Label:
		return (n as Label).text
	if n != null and n.get_node_or_null("Texto") is Label:
		return (n.get_node("Texto") as Label).text
	return ""


func captura(nome: String) -> void:
	await _f(3)
	if not _capturas or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var pasta := "/tmp/d20-capturas"
	DirAccess.make_dir_recursive_absolute(pasta)
	img.save_png("%s/%dx%d-%s.png" % [pasta, img.get_width(), img.get_height(), nome])


func preparar() -> GameState:
	if cena != null and is_instance_valid(cena):
		cena.queue_free()
		await _f(2)
	game.limpar_pausas()
	game.contrato_expediente = ""
	game.state = Apoio.partida()
	return await abrir_cena()


func abrir_cena() -> GameState:
	cena = load("res://scenes/trabalho/trabalho.tscn").instantiate()
	root.add_child(cena)
	current_scene = cena
	await _f(6)
	game.rodando = false
	return game.state


func conferir_layout(contexto: String) -> void:
	var p := _painel()
	verificar(p != null, contexto + ": painel aberto")
	if p == null:
		return
	var area := Rect2(Vector2.ZERO, Vector2(844, 390))
	var palco := cena.get_node("Palco") as Control
	var botoes: Array[Button] = []
	for no in p.find_children("*", "Control", true, false):
		var c := no as Control
		if not c.is_visible_in_tree():
			continue
		var r := Rect2(palco.get_global_transform().affine_inverse() * c.get_global_rect().position, c.size)
		if c is Button:
			botoes.append(c)
			verificar(c.size.y >= 44.0 and c.size.x >= 44.0, "%s: alvo de toque %s %s" % [contexto, c.name, str(c.size)])
		if c.get_parent() is ScrollBar or c is ScrollBar:
			continue
		var rolavel := _dentro_de_scroll(c, p)
		if not rolavel:
			verificar(area.grow(0.5).encloses(r), "%s: %s dentro do palco %s" % [contexto, c.name, str(r)])
		else:
			var sc := _scroll_de(c, p)
			verificar(c.get_global_rect().end.x <= sc.get_global_rect().end.x + 1.0 and c.get_global_rect().position.x >= sc.get_global_rect().position.x - 1.0, "%s: %s cabe na largura da rolagem" % [contexto, c.name])
		if c is Label:
			var l := c as Label
			var linhas := l.get_line_count()
			var altura := float(linhas) * l.get_theme_font("font").get_height(l.get_theme_font_size("font_size")) + float(maxi(0, linhas - 1)) * float(l.get_theme_constant("line_spacing"))
			verificar(altura <= l.size.y + 4.0, "%s: texto cabe em %s (%d linhas, %.1f > %.1f): %s" % [contexto, l.name, linhas, altura, l.size.y, l.text])
	for i in botoes.size():
		for j in range(i + 1, botoes.size()):
			verificar(not botoes[i].get_global_rect().intersects(botoes[j].get_global_rect()), "%s: botões sem sobreposição %s / %s" % [contexto, botoes[i].name, botoes[j].name])


func _scroll_de(c: Control, p: Control) -> ScrollContainer:
	var n := c.get_parent()
	while n != null and n != p:
		if n is ScrollContainer:
			return n as ScrollContainer
		n = n.get_parent()
	return null


func _dentro_de_scroll(c: Control, p: Control) -> bool:
	return _scroll_de(c, p) != null


func rodar() -> void:
	_capturas = OS.get_cmdline_user_args().has("--capturas")
	game = root.get_node("Game")
	var settings := root.get_node("Settings")
	settings.reduzir_movimento = false

	# Os eventos dinâmicos abrem sozinhos depois da rolagem e cobrem o quadro.
	# O piloto é verificado isolado, como nos outros verificadores do expediente.
	MotorD20.dados()["feature_flags"]["eventos_v1"] = false
	Apoio.flag(false)
	var s := await preparar()
	verificar(cena.find_child("AbrirD20", true, false) == null, "flag desligada esconde o piloto")
	await captura("01-desligado")

	Apoio.flag(true)
	s = await preparar()
	var abrir := cena.find_child("AbrirD20", true, false) as Button
	verificar(abrir != null, "flag ligada mostra o piloto")
	if abrir != null:
		verificar(abrir.size.y >= 40.0, "botão de abertura com altura de toque")
		for outro in abrir.get_parent().get_children():
			if outro != abrir and outro is Button:
				verificar(not abrir.get_global_rect().intersects((outro as Button).get_global_rect()), "abertura não cobre " + str(outro.name))
		var indicadores := cena.find_child("Indicadores", true, false) as Label
		verificar(abrir.global_position.y >= indicadores.global_position.y + indicadores.get_theme_font("font").get_height(indicadores.get_theme_font_size("font_size")) - 1.0, "abertura fica abaixo dos indicadores")
	await captura("02-quadro")

	var antes := JSON.stringify(s.to_dict())
	await _clicar("AbrirD20")
	verificar(_painel() != null, "clique abre o painel")
	verificar(game.tem_motivo("d20"), "painel pausa o relógio")
	verificar(JSON.stringify(s.to_dict()) == antes, "abrir não altera o estado")
	conferir_layout("antes")
	await captura("03-antes")
	var chance := _texto("Probabilidade")
	await _clicar("Escolha_planejada")
	verificar(_texto("Tempo") == "Tempo: 45 min", "estratégia muda o tempo")
	verificar(_texto("Probabilidade") != chance, "estratégia muda a probabilidade")
	await _esc()
	verificar(_painel() == null, "Esc fecha o painel")
	verificar(not game.tem_motivo("d20"), "fechar libera a pausa")
	verificar(JSON.stringify(s.to_dict()) == antes, "fechar sem rolar não altera o estado")

	await _clicar("AbrirD20")
	await _clicar("Escolha_planejada")
	var minuto := s.minuto
	await _clicar("Rolar")
	var id := PilotoD20.id_tentativa(s.trabalho, s.dia)
	var t := MotorD20.tentativa(s, id)
	verificar(not t.is_empty() and bool(t.get("aplicada", false)), "rolagem registrada e aplicada")
	verificar(s.minuto == minuto + 45, "tempo consumido uma vez")
	var gravado: Dictionary = root.get_node("SaveSystem").ler()
	verificar(not gravado.is_empty() and GameState.from_dict(gravado).d20 == s.d20, "resultado gravado antes do fim da animação")
	await captura("04-animacao")
	await _esc()
	verificar(_painel() == null, "fechar durante a animação")
	var depois := JSON.stringify(s.to_dict())

	await _clicar("AbrirD20")
	verificar(_texto("Resultado") == MotorD20.texto(str(t.get("resultado", ""))), "reabrir mostra o resultado salvo")
	verificar(_texto("Mensagem") == str(t.get("mensagem", "")), "reabrir mostra a mesma mensagem")
	verificar(_painel() != null and _painel().find_child("Rolar", true, false) == null, "sem botão para rolar de novo")
	conferir_layout("resultado")
	await captura("05-resultado")
	verificar(JSON.stringify(s.to_dict()) == depois, "reabrir não repete consequências")

	cena.queue_free()
	await _f(2)
	verificar(not game.tem_motivo("d20"), "sair da cena libera a pausa")
	verificar(game.continuar(), "save carregado")
	game.limpar_pausas()
	s = await abrir_cena()
	await _clicar("AbrirD20")
	verificar(_texto("Resultado") == MotorD20.texto(str(t.get("resultado", ""))), "carregar mostra o mesmo resultado")
	verificar(MotorD20.tentativa(s, id) == t, "tentativa igual após carregar")
	await _clicar("Fechar")

	# Movimento reduzido: resultado imediato. Percorre os quatro resultados.
	settings.reduzir_movimento = true
	for face in [1, 2, 12, 20]:
		s = await preparar()
		s.energia = 25
		s.estresse = 85
		s.progressao["atributos"]["back"] = 30
		id = PilotoD20.id_tentativa(s.trabalho, s.dia)
		var r := PilotoD20.executar(s, s.emprego, s.trabalho, id, "direta", face)
		verificar(bool(r.get("ok", false)), "face %d" % face)
		cena._computador.atualizar()
		await _f(2)
		await _clicar("AbrirD20")
		verificar(not _texto("Resultado").is_empty(), "resultado imediato com movimento reduzido")
		conferir_layout("face %d" % face)
		await captura("06-face-%02d" % face)
		await _clicar("Fechar")

	s = await preparar()
	await _clicar("AbrirD20")
	await _clicar("Rolar")
	verificar(not _texto("Resultado").is_empty(), "rolagem com movimento reduzido mostra o resultado na hora")
	await _clicar("Fechar")
	settings.reduzir_movimento = false

	# Sem tempo: o botão fica desativado e o motivo aparece.
	s = await preparar()
	s.minuto = int(Trabalho.horario(s)["fim"]) - 20
	await _clicar("AbrirD20")
	var rolar := cena.find_child("Rolar", true, false) as Button
	verificar(rolar != null and rolar.disabled, "sem tempo desativa a rolagem")
	verificar(_texto("Aviso") == MotorD20.texto("sem_tempo"), "motivo do bloqueio aparece")
	await captura("07-bloqueado")
	await _clicar("Escolha_rapida")
	rolar = cena.find_child("Rolar", true, false) as Button
	verificar(rolar != null and not rolar.disabled, "estratégia rápida ainda cabe")

	# Falha de gravação desfaz tudo.
	game.salvar()
	var temp := ProjectSettings.globalize_path("user://save.json.tmp")
	DirAccess.make_dir_recursive_absolute(temp)
	antes = JSON.stringify(s.to_dict())
	await _clicar("Rolar")
	verificar(JSON.stringify(s.to_dict()) == antes, "falha ao salvar desfaz a tentativa")
	verificar(_texto("Aviso") == MotorD20.texto("falha_salvar"), "falha ao salvar aparece")
	DirAccess.remove_absolute(temp)
	await _clicar("Rolar")
	verificar(not MotorD20.tentativa(s, PilotoD20.id_tentativa(s.trabalho, s.dia)).is_empty(), "nova tentativa grava após a falha")
	await create_timer(3.6).timeout
	verificar(not _texto("Resultado").is_empty(), "animação termina no resultado")
	await _clicar("Fechar")

	# Quadro antes da daily: os dois botões precisam caber lado a lado.
	s = await preparar()
	s.minuto = 560
	s.trabalho["jornada"]["agenda_daily"] = {"hora": 585, "proxima": 585, "limite": 615, "status": "agendada", "alerta": false, "chamadas": 0, "adiantamentos": 0}
	cena._computador.atualizar()
	await _f(3)
	abrir = cena.find_child("AbrirD20", true, false) as Button
	var daily_b: Button = null
	for b in cena._computador._conteudo.get_children():
		if b is Button and (b as Button).text == "Aguardar chamada":
			daily_b = b
	verificar(abrir != null and daily_b != null, "quadro antes da daily mostra os dois botões")
	if abrir != null and daily_b != null:
		verificar(not abrir.get_global_rect().intersects(daily_b.get_global_rect()), "D20 e daily sem sobreposição")
	await captura("08-antes-da-daily")

	Apoio.flag(false)
	print("verificar_d20: %d verificações, %d falhas" % [checagens, falhas])
	quit(1 if falhas > 0 else 0)
