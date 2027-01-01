extends SceneTree
## Sono V1 no jogo real: entradas, transições, pausa, interrupção e despertar.
##   godot --headless -s tests/verificar_sono_v1.gd
##   godot -s tests/verificar_sono_v1.gd -- --capturas [--gif] [--tam=1688x780]
## Usa save em memória. Capturas em _arquivo_local/relatorios_validacao/sono_v1/<LxA>/.

var falhas := 0
var total := 0
var game: Node
var casa: Node
var save: Node
var settings: Node
var capturas := false
var pasta := ""
var descansos := 0


func _init() -> void:
	rodar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
	total += 1
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func janela() -> bool:
	return DisplayServer.get_name() != "headless"


func acomodar(n := 4) -> void:
	for i in n:
		await process_frame


func captura(nome: String) -> void:
	if not (capturas and janela()):
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta + nome + ".png")


func clicar_em(p_local: Vector2) -> void:
	var mover := InputEventMouseMotion.new()
	mover.position = p_local
	mover.global_position = p_local
	root.push_input(mover, true)
	await acomodar(1)
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertado
		e.position = p_local
		e.global_position = p_local
		if apertado:
			e.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(e, true)
		await acomodar(2)


func tocar_em(p_local: Vector2) -> void:
	var p := root.get_final_transform() * p_local
	for apertado in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = p
		t.pressed = apertado
		Input.parse_input_event(t)
		await acomodar(2)


func tecla(codigo: Key) -> void:
	for apertado in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.physical_keycode = codigo
		e.pressed = apertado
		Input.parse_input_event(e)
		await acomodar(2)


func centro(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas() * (c.size * 0.5)


func esperar_cutscene(limite_ms := 10000) -> CutsceneSono:
	var inicio := Time.get_ticks_msec()
	while cena() == null and Time.get_ticks_msec() - inicio < limite_ms:
		await process_frame
	return cena()


func cena() -> CutsceneSono:
	if not game.sono_em_andamento():
		return null
	return game.fluxo_sono.get("cena") as CutsceneSono


func controlar() -> CutsceneSono:
	var c := cena()
	if c != null:
		c.set_process(false)
		c.sem_foco = false
		c.suspensa = false
	return c


func fechar_cena() -> void:
	if is_instance_valid(current_scene):
		var antiga := current_scene
		current_scene = null
		root.remove_child(antiga)
		antiga.free()
	await acomodar(2)


func abrir_casa(minuto := 21 * 60, moradia := "quitinete", grupo := "brasil", lugar := "Paraíba") -> void:
	await fechar_cena()
	game.limpar_pausas()
	paused = false
	game.descanso_pendente = {}
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	s.dia = 6
	s.minuto = minuto
	s.energia = 80
	s.estresse = 80
	s.humor = 60
	s.regiao_grupo = grupo
	s.regiao_lugar = lugar
	game.state = s
	game.chegada_pendente = false
	casa = load("res://scenes/casa/casa.tscn").instantiate()
	root.add_child(casa)
	current_scene = casa
	await acomodar(6)
	var quarto := casa.get_node("%Quarto") as CompositorMoradia
	if moradia != quarto.moradia:
		quarto.configurar(moradia, CatalogoMoradiasV1.layout_inicial(), grupo, lugar, minuto)
	game.rodando = true
	descansos = 0


func ir_ate(t: float) -> void:
	var c := cena()
	if c == null:
		verificar(false, "cutscene ausente ao avançar para %.2f" % t)
		return
	# A janela de teste pode perder o foco do sistema; a pausa por foco é testada à parte.
	c.sem_foco = false
	c.avancar(maxf(0.0, t - c.tempo))
	await acomodar(1)


func concluir() -> void:
	var c := cena()
	if c == null:
		verificar(false, "cutscene ausente ao concluir")
		return
	c.sem_foco = false
	if c.tempo < c.instante_preto():
		c.avancar(c.instante_preto() - c.tempo)
	c.avancar(c.fim() - c.tempo)
	await acomodar(2)


func conferir_camadas(c: CutsceneSono, contexto: String) -> void:
	var palco := c.get_node("Palco") as Control
	var camera := palco.get_node("Camera") as Node2D
	var janela_no := camera.get_node("Janela") as Control
	var vista := janela_no.get_node("Paisagem") as TextureRect
	var interior := camera.get_node("Interior") as Sprite2D
	var coberta := palco.get_node("Coberta") as Sprite2D
	verificar(camera.get_index() < coberta.get_index() and janela_no.get_index() < interior.get_index(), contexto + ": ordem das camadas")
	verificar(c.get_node("Olhos").get_index() > palco.get_index(), contexto + ": pálpebras por cima")
	verificar(is_equal_approx(palco.scale.x, palco.scale.y) and is_equal_approx(camera.scale.x, camera.scale.y), contexto + ": escala proporcional")
	var fim_quarto := camera.position + Vector2(844, 390) * camera.scale
	verificar(camera.position.x <= 0.0 and camera.position.y <= 0.0 and fim_quarto.x >= 844.0 and fim_quarto.y >= 390.0, contexto + ": quarto cobre a tela")
	verificar(coberta.position.y + 246.0 >= 390.0, contexto + ": coberta cobre a base")
	verificar(vista.texture != null and interior.texture != null and coberta.texture != null, contexto + ": três texturas carregadas")
	if vista.texture != null:
		var original := vista.texture.get_size()
		verificar(absf(vista.size.x / vista.size.y - original.x / original.y) < 0.01, contexto + ": paisagem sem distorção")
		verificar(Rect2(vista.position, vista.size).grow(0.01).encloses(Rect2(Vector2.ZERO, janela_no.size)), contexto + ": paisagem cobre a janela")
	verificar(interior.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and vista.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and coberta.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, contexto + ": filtro Nearest")
	verificar(c.find_children("*", "Button", true, false).is_empty() and c.find_children("*", "Label", true, false).is_empty(), contexto + ": sem interface na cutscene")
	verificar(c.find_children("*", "FiguraPersonagem", true, false).is_empty(), contexto + ": sem avatar")


func texto_aviso() -> String:
	if not is_instance_valid(current_scene):
		return ""
	var aviso := current_scene.get_node_or_null("Palco/AvisoDescanso")
	if aviso == null:
		return ""
	var partes: Array[String] = []
	for l in aviso.find_children("*", "Label", true, false):
		partes.append((l as Label).text)
	return " | ".join(partes)


func rodar() -> void:
	capturas = OS.get_cmdline_user_args().has("--capturas")
	create_timer(180.0, true, false, true).timeout.connect(func() -> void:
		printerr("Sono V1: tempo excedido.")
		quit(1))
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nvar dados: Dictionary = {}\nvar gravacoes := 0\nfunc escrever(d: Dictionary) -> Error:\n\tdados = JSON.parse_string(JSON.stringify(d))\n\tgravacoes += 1\n\treturn OK\nfunc ler() -> Dictionary:\n\treturn dados.duplicate(true)\nfunc tem_save() -> bool:\n\treturn not dados.is_empty()\n"
	verificar(memoria.reload() == OK, "save isolado")
	save = root.get_node("SaveSystem")
	save.set_script(memoria)
	settings = root.get_node("Settings")
	var reduzir_antes: bool = settings.reduzir_movimento
	settings.reduzir_movimento = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tam=") and janela():
			var p := arg.trim_prefix("--tam=").split("x")
			DisplayServer.window_set_size(Vector2i(int(p[0]), int(p[1])))
	if janela():
		await create_timer(0.5).timeout
	var tam := DisplayServer.window_get_size()
	pasta = ProjectSettings.globalize_path("res://_arquivo_local/relatorios_validacao/sono_v1/%dx%d/" % [tam.x, tam.y])
	if capturas:
		DirAccess.make_dir_recursive_absolute(pasta)
	game = root.get_node("Game")
	game.evento.connect(func(nome: String) -> void:
		if nome == "descanso_concluido":
			descansos += 1)

	# 1. Ação inválida: fora de casa ou em pausa manual.
	await abrir_casa()
	var s: GameState = game.state
	s.trabalho["jornada"] = {"dia": s.dia, "local": "escritorio", "fase": "quadro"}
	var antes := JSON.stringify(s.to_dict())
	verificar(not game.iniciar_sono(casa), "fora de casa não abre cutscene")
	igual_texto(JSON.stringify(s.to_dict()), antes, "ação inválida não altera o estado")
	s.trabalho["jornada"] = {}
	casa.call("_pausar")
	await acomodar()
	casa.call("_dormir")
	verificar(cena() == null and s.dia == 6, "pausa manual impede dormir")
	casa.call("_retomar_jogo")
	await acomodar()

	# 2. Mouse: fluxo completo, entrada bloqueada, pausa anterior preservada.
	await abrir_casa(12 * 60)
	s = game.state
	game.pausar("teste_anterior", game.TIPO_AUTOMATICA)
	var botao := casa.get_node("%Dormir") as Button
	var pos_botao := centro(botao)
	await clicar_em(pos_botao)
	await esperar_cutscene()
	var c := controlar()
	verificar(c != null, "mouse abre a cutscene")
	if c == null:
		await finalizar(reduzir_antes)
		return
	verificar(not (casa.get_node("Palco") as Control).visible, "casa e HUD ocultos")
	verificar(game.tem_motivo(game.MOTIVO_CUTSCENE), "pausa da cutscene adquirida")
	verificar(str(c.dados["periodo"]) == "dia", "meio-dia mostra dia")
	var minuto := s.minuto
	game._process(5.0)
	verificar(s.minuto == minuto, "tempo passivo parado durante a cutscene")
	await clicar_em(pos_botao)
	await tocar_em(pos_botao)
	await tecla(KEY_ESCAPE)
	await tecla(KEY_ENTER)
	verificar(cena() == c and s.dia == 6 and not game.pausa_manual(), "clique, toque e teclas não atravessam")
	verificar(not game.iniciar_sono(casa), "reentrância bloqueada")
	game.dormir()
	verificar(s.dia == 6, "chamada direta durante a cutscene não dorme")
	await ir_ate(0.3)
	conferir_camadas(c, "início")
	var camera := c.get_node("Palco/Camera") as Node2D
	var coberta := c.get_node("Palco/Coberta") as Sprite2D
	var cam0 := camera.position
	var cob0 := coberta.position
	await ir_ate(1.2)
	verificar(camera.position != cam0 and coberta.position != cob0, "câmera e coberta se movem")
	verificar((camera.get_node("Janela") as Control).position == Vector2(304, 87), "janela acompanha o quarto")
	await ir_ate(2.5)
	var cam_repouso := camera.position
	await ir_ate(3.2)
	verificar(camera.position == cam_repouso, "câmera parada no descanso")
	conferir_camadas(c, "descanso")
	await ir_ate(5.0)
	verificar(c.abertura() > 0.0 and c.abertura() < 1.0, "pálpebras parcialmente fechadas")
	await ir_ate(5.99)
	verificar(s.dia == 6 and descansos == 0, "nada aplicado antes do preto")
	var gravacoes := int(save.get("gravacoes"))
	await ir_ate(6.0)
	verificar(s.dia == 7 and descansos == 1, "sono aplicado no preto completo")
	verificar(is_zero_approx(c.abertura()), "pálpebras totalmente fechadas")
	verificar(int(save.get("gravacoes")) == gravacoes + 1, "um salvamento no sono")
	verificar(texto_aviso() == "", "aviso espera o despertar")
	c.escureceu.emit()
	game.dormir()
	verificar(s.dia == 7 and descansos == 1, "callback repetido não repete o sono")
	var player := c.get_node("Palco/AnimationPlayer") as AnimationPlayer
	verificar(player.get_animation("dormir").loop_mode == Animation.LOOP_NONE, "animação sem loop")
	await ir_ate(6.4)
	verificar(cena() == null, "retorno automático")
	verificar((casa.get_node("Palco") as Control).visible, "casa e HUD restaurados")
	verificar(not game.tem_motivo(game.MOTIVO_CUTSCENE) and game.tem_motivo("teste_anterior"), "libera só a pausa adquirida")
	verificar(texto_aviso().contains("Energia: +20") and texto_aviso().contains("Estresse: -24"), "aviso com valores reais: " + texto_aviso())
	verificar((casa.get_node("%Hora") as Label).text == GameClock.formatar_hora(s.minuto), "HUD mostra o horário de despertar")
	verificar((casa.get_node("%Data") as Label).text == GameClock.formatar_data_compacta(7), "HUD mostra a nova data")
	var salvo: Dictionary = save.call("ler")
	verificar(int(salvo.get("dia", 0)) == 7, "save contém o dia seguinte")
	game.retomar("teste_anterior")
	await acomodar(10)
	verificar(s.dia == 7 and descansos == 1, "não repete depois de terminar")

	# 3. Teclado e toque; mudanças de imóvel e país sem reiniciar.
	await abrir_casa(21 * 60)
	s = game.state
	botao = casa.get_node("%Dormir") as Button
	botao.grab_focus()
	await tecla(KEY_ENTER)
	await esperar_cutscene()
	c = controlar()
	verificar(c != null, "teclado abre a cutscene")
	if c != null:
		verificar(str(c.dados["periodo"]) == "noite", "21h mostra noite")
		await ir_ate(2.5)
		await captura("quitinete-noite")
		await ir_ate(5.2)
		await captura("palpebras")
		await ir_ate(6.0)
		await captura("tela-escura")
		if janela() and capturas:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var escura := true
			for x in range(0, img.get_width(), maxi(1, int(img.get_width() / 12.0))):
				for y in range(0, img.get_height(), maxi(1, int(img.get_height() / 8.0))):
					var cor := img.get_pixel(x, y)
					if cor.r > 0.02 or cor.g > 0.02 or cor.b > 0.02:
						escura = false
			verificar(escura, "tela capturada totalmente preta")
		await concluir()
		game.rodando = false
		await captura("despertar")

	var quarto := casa.get_node("%Quarto") as CompositorMoradia
	for caso in [["apartamento", "europa", "Portugal", 12 * 60, "pt", "apartamento-dia"], ["casa", "brasil", "São Paulo", 12 * 60, "neutro_jardim", "casa-dia"], ["desconhecido", "europa", "Irlanda", 21 * 60, "neutro_urbano", "fallback-noite"]]:
		quarto.configurar(str(caso[0]), CatalogoMoradiasV1.layout_inicial(), str(caso[1]), str(caso[2]), int(caso[3]))
		s.regiao_grupo = str(caso[1])
		s.regiao_lugar = str(caso[2])
		s.minuto = int(caso[3])
		s.energia = 80
		s.estresse = 80
		var layout_antes := quarto.layout.duplicate(true)
		await acomodar(3)
		await tocar_em(centro(botao))
		await esperar_cutscene()
		c = controlar()
		verificar(c != null, "toque abre a cutscene: " + str(caso[0]))
		if c != null:
			var esperado := str(caso[0]) if str(caso[0]) != "desconhecido" else "neutro"
			verificar(str(c.dados["quarto"]) == esperado and str(c.dados["paisagem"]) == str(caso[4]), "nova residência resolvida: %s" % str(c.dados))
			await ir_ate(2.5)
			conferir_camadas(c, str(caso[5]))
			await captura(str(caso[5]))
			await concluir()
		verificar(quarto.layout == layout_antes, "mobília preservada")

	# 4. Fim do dia.
	await abrir_casa(23 * 60)
	s = game.state
	verificar((casa.get_node("%FimDoDia") as Control).visible, "painel de fim do dia visível")
	await clicar_em(centro(casa.get_node("%DormirAgora") as Button))
	await esperar_cutscene()
	c = controlar()
	verificar(c != null, "Dormir do fim do dia abre a cutscene")
	if c != null:
		await concluir()
		verificar(s.dia == 7 and descansos == 1, "fim do dia dorme uma vez")
		verificar(not (casa.get_node("%FimDoDia") as Control).visible and not game.tem_motivo(game.MOTIVO_FIM_DO_DIA), "fim do dia liberado")
		verificar(int(Simulation.ultimo_descanso["estresse"]) == 62, "penalidade de quem apagou preservada")

	# 5. Pausa, segundo plano e foco.
	await abrir_casa()
	s = game.state
	game.iniciar_sono(casa)
	c = controlar()
	await ir_ate(1.0)
	game.pausar(game.MOTIVO_MANUAL, game.TIPO_MANUAL)
	paused = true
	c.avancar(2.0)
	verificar(is_equal_approx(c.tempo, 1.0), "pausa manual congela a cutscene")
	paused = false
	game.retomar(game.MOTIVO_MANUAL)
	c.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	c.avancar(2.0)
	verificar(is_equal_approx(c.tempo, 1.0) and s.dia == 6, "segundo plano congela a cutscene")
	c.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	c.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	c.avancar(2.0)
	verificar(is_equal_approx(c.tempo, 1.0), "perda de foco congela a cutscene")
	c.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	c.avancar(0.5)
	verificar(is_equal_approx(c.tempo, 1.5), "retoma de onde parou")

	# 6. Interrupções.
	game.interromper_sono()
	game.interromper_sono()
	await acomodar(2)
	verificar(cena() == null and s.dia == 6 and descansos == 0, "interrupção antes do preto não aplica sono")
	verificar(not game.tem_motivo(game.MOTIVO_CUTSCENE), "interrupção libera a pausa")
	verificar((casa.get_node("Palco") as Control).visible, "interrupção restaura a interface")

	game.iniciar_sono(casa)
	c = controlar()
	await ir_ate(6.0)
	game.interromper_sono()
	await acomodar(2)
	verificar(cena() == null and s.dia == 7 and descansos == 1, "interrupção depois do preto mantém um único sono")
	verificar(not game.tem_motivo(game.MOTIVO_CUTSCENE), "interrupção depois do preto libera a pausa")

	game.salvar()
	game.iniciar_sono(casa)
	c = controlar()
	await ir_ate(1.0)
	verificar(game.continuar(), "carregar save interrompe a cutscene")
	await acomodar(2)
	verificar(cena() == null and (game.state as GameState).dia == 7, "carregar não aplica sono pendente")
	verificar(not game.tem_motivo(game.MOTIVO_CUTSCENE), "carregar não deixa pausa")
	verificar(game.continuar() and (game.state as GameState).dia == 7, "recarregar não repete o sono")

	# 7. Reduzir movimento.
	settings.reduzir_movimento = true
	await abrir_casa(10 * 60)
	s = game.state
	game.iniciar_sono(casa)
	c = controlar()
	verificar(c != null and c.reduzida, "variante com reduzir movimento")
	if c != null:
		camera = c.get_node("Palco/Camera") as Node2D
		coberta = c.get_node("Palco/Coberta") as Sprite2D
		cam0 = camera.position
		cob0 = coberta.position
		await ir_ate(0.4)
		verificar(camera.position == cam0 and coberta.position == cob0, "reduzir movimento mantém a imagem parada")
		await captura("reduzir-movimento")
		await ir_ate(1.0)
		verificar(s.dia == 7 and descansos == 1, "reduzir movimento aplica o sono no preto")
		await concluir()
		verificar(cena() == null and descansos == 1 and not game.tem_motivo(game.MOTIVO_CUTSCENE), "reduzir movimento termina e libera")
	settings.reduzir_movimento = false

	# 8. Celular (API antiga).
	await abrir_casa()
	s = game.state
	casa.call("_abrir_celular")
	await acomodar(8)
	var cel := casa.get_node_or_null("Palco/Celular")
	verificar(cel != null, "celular aberto")
	if cel != null:
		s.trabalho["jornada"] = {"dia": s.dia, "local": "rua", "fase": "trajeto"}
		cel.call("dormir")
		verificar(cena() == null and s.dia == 6, "celular fora de casa não abre cutscene")
		s.trabalho["jornada"] = {}
		cel.call("dormir")
		await esperar_cutscene()
		c = controlar()
		verificar(c != null, "celular abre a mesma cutscene")
		if c != null:
			verificar(not (cel.get_node("Camada") as CanvasLayer).visible, "celular oculto durante a cutscene")
			await concluir()
			await acomodar(20)
			verificar(s.dia == 7 and descansos == 1, "celular dorme uma vez")
			verificar(not casa.has_node("Palco/Celular"), "celular fecha ao acordar")
			verificar(texto_aviso().contains("Energia: +20"), "celular mostra o aviso ao acordar")

	# 9. Saída da cena durante a cutscene.
	await abrir_casa()
	s = game.state
	game.iniciar_sono(casa)
	await fechar_cena()
	verificar(not game.sono_em_andamento() and not game.tem_motivo(game.MOTIVO_CUTSCENE), "sair da cena libera a trava e a pausa")
	verificar(s.dia == 6, "sair da cena antes do preto não dorme")

	# 10. Expediente concluído em casa.
	await abrir_casa(19 * 60)
	s = game.state
	s.dia = 8
	s.emprego = {"candidatura": "c1", "empresa": "Firma do Café", "stack": "back", "contrato": "PJ remoto", "inicio_dia": 1}
	Trabalho.preparar(s)
	s.trabalho["jornada"]["fase"] = "concluido"
	s.trabalho["jornada"]["fechada"] = true
	s.trabalho["jornada"]["iniciou"] = true
	s.trabalho["jornada"]["local"] = "casa"
	await fechar_cena()
	var trabalho := load("res://scenes/trabalho/trabalho.tscn").instantiate() as Control
	root.add_child(trabalho)
	current_scene = trabalho
	await acomodar(10)
	var botao_trabalho: Button = null
	for b in trabalho.find_children("*", "Button", true, false):
		if (b as Button).text == "Dormir e começar outro dia":
			botao_trabalho = b as Button
	verificar(botao_trabalho != null, "botão de dormir no expediente")
	if botao_trabalho != null:
		await clicar_em(centro(botao_trabalho))
		c = controlar()
		verificar(c != null, "expediente abre a mesma cutscene")
		if c != null:
			verificar(s.dia == 8, "expediente espera o preto")
			await concluir()
			await create_timer(0.8).timeout
			await acomodar(6)
			verificar(s.dia == 9 and descansos == 1, "expediente dorme uma vez")
			verificar(current_scene != null and current_scene.scene_file_path == "res://scenes/casa/casa.tscn", "expediente volta para a casa")
			verificar(texto_aviso().contains("Descanso concluído"), "casa mostra o aviso vindo do expediente: " + texto_aviso())

	# 11. Tempo real, sem avançar manualmente.
	await abrir_casa(21 * 60, "quitinete", "europa", "Portugal")
	s = game.state
	var gif := OS.get_cmdline_user_args().has("--gif") and janela()
	if gif:
		DirAccess.make_dir_recursive_absolute(pasta + "quadros/")
	var inicio := Time.get_ticks_msec()
	await clicar_em(centro(casa.get_node("%Dormir") as Button))
	c = await esperar_cutscene()
	verificar(c != null, "execução em tempo real abre a cutscene")
	var quadro := 0
	var proximo := 0.0
	while cena() != null and Time.get_ticks_msec() - inicio < 12000:
		c = cena()
		# A janela de teste pode perder o foco; a pausa por foco já foi verificada acima.
		c.sem_foco = false
		if gif and c.tempo >= proximo:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(pasta + "quadros/%03d.png" % quadro)
			quadro += 1
			proximo = c.tempo + 0.2
		await process_frame
	var duracao := float(Time.get_ticks_msec() - inicio) / 1000.0
	print("Sono V1: execução em tempo real %.2f s" % duracao)
	verificar(cena() == null and s.dia == 7 and descansos == 1, "tempo real termina sozinho")
	verificar(duracao <= 10.0, "duração ativa de até 10 s (%.2f)" % duracao)
	if not gif:
		verificar(duracao >= 6.0 and duracao <= 7.5, "duração próxima de 6,4 s (%.2f)" % duracao)
	if gif:
		game.rodando = false
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(pasta + "quadros/%03d.png" % quadro)
	await finalizar(reduzir_antes)


func igual_texto(a: String, b: String, mensagem: String) -> void:
	verificar(a == b, mensagem)


func finalizar(reduzir_antes: bool) -> void:
	await fechar_cena()
	settings.reduzir_movimento = reduzir_antes
	print("Sono V1: %d verificações, %d falhas" % [total, falhas])
	quit(0 if falhas == 0 else 1)
