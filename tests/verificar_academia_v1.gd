extends SceneTree
## Academia V1 no jogo real: casa → celular → Saúde → Academia → cutscene → retorno.
##   godot --headless -s tests/verificar_academia_v1.gd
##   godot -s tests/verificar_academia_v1.gd -- --capturas [--tam=1688x780]
## Capturas em _arquivo_local/relatorios_validacao/academia_v1/<LxA>/. Não escreve no save.

const Consumo = preload("res://core/consumo_autocuidado.gd")

var falhas := 0
var game: Node
var casa: Node
var cel
var capturas := false
var pasta := ""


func _init() -> void:
	rodar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func janela() -> bool:
	return DisplayServer.get_name() != "headless"


func acomodar(n := 6) -> void:
	for i in n:
		await process_frame


func captura(nome: String) -> void:
	if not (capturas and janela()):
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(pasta + nome + ".png")


func clicar(c: Control) -> void:
	verificar(c != null and c.is_visible_in_tree(), "alvo visível: %s" % (str(c.name) if c else "nulo"))
	if c == null:
		return
	await clicar_em(c.get_global_rect().get_center())


func clicar_em(p_local: Vector2) -> void:
	var p := root.get_final_transform() * p_local
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertado
		e.position = p
		e.global_position = p
		if apertado:
			e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)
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
	var e := InputEventKey.new()
	e.keycode = codigo
	e.physical_keycode = codigo
	e.pressed = true
	Input.parse_input_event(e)
	await acomodar(1)
	var s := e.duplicate() as InputEventKey
	s.pressed = false
	Input.parse_input_event(s)
	await acomodar(2)


func saude() -> Control:
	return cel.call("app") as Control


func cena() -> CutsceneAutocuidado:
	return cel.call("cutscene") as CutsceneAutocuidado


func foto() -> Dictionary:
	var s: GameState = game.state
	return {"energia": s.energia, "humor": s.humor, "estresse": s.estresse, "saldo": s.saldo, "minuto": s.minuto,
		"extrato": s.extrato.size(), "acoes": (s.saude.get("acoes_dia", []) as Array).duplicate()}


func abrir_saude() -> void:
	if cel == null or not is_instance_valid(cel):
		casa.call("_abrir_celular")
		await acomodar(10)
		cel = casa.get_node_or_null("Palco/Celular")
	cel.abrir_app("saude")
	await acomodar(6)


func abrir_academia() -> Button:
	saude().call("_abrir_atividade", "academia")
	await acomodar(4)
	return saude().find_child("ConfirmarSaude", true, false) as Button


func rodar() -> void:
	capturas = OS.get_cmdline_user_args().has("--capturas")
	var limite := 300.0 if capturas else 120.0
	create_timer(limite).timeout.connect(func() -> void:
		printerr("Academia V1: excedeu %d s." % int(limite))
		quit(1))
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nfunc escrever(_dados: Dictionary) -> Error:\n\treturn OK\n"
	memoria.reload()
	root.get_node("SaveSystem").set_script(memoria)
	var settings := root.get_node("Settings")
	var reduzir: bool = settings.reduzir_movimento
	settings.reduzir_movimento = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tam=") and janela():
			var p := arg.trim_prefix("--tam=").split("x")
			DisplayServer.window_set_size(Vector2i(int(p[0]), int(p[1])))
	if janela():
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(-20, -20), Vector2(-10, -20), Vector2(-10, -10)]))
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		await create_timer(0.5).timeout
	var tam := DisplayServer.window_get_size()
	pasta = ProjectSettings.globalize_path("res://_arquivo_local/relatorios_validacao/academia_v1/%dx%d/" % [tam.x, tam.y])
	if capturas:
		DirAccess.make_dir_recursive_absolute(pasta)
	game = root.get_node("Game")
	game.state = Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(game.state)
	var s: GameState = game.state
	s.regiao_grupo = "brasil"
	s.regiao_lugar = "Paraíba"
	s.dia = 6
	s.minuto = 600
	s.energia = 10
	s.humor = 50
	s.estresse = 40
	s.personagem["corpo"] = "musculoso"
	s.personagem["pele"] = "8a5a3a"
	game.chegada_pendente = false
	casa = load("res://scenes/casa/casa.tscn").instantiate()
	root.add_child(casa)
	current_scene = casa
	await acomodar(20)
	game.rodando = false

	# 1. Sem energia: não abre a cena e nada muda.
	await abrir_saude()
	var antes := foto()
	var ok: Button = await abrir_academia()
	verificar(ok != null and ok.disabled, "sem energia: Confirmar bloqueado")
	saude().call("_iniciar_cutscene", Consumo.previa(s, "academia"))
	await acomodar()
	verificar(cena() == null and foto() == antes, "sem requisito: sem cutscene e sem efeito")
	saude().call("_fechar_modal")
	await acomodar()

	# 2. Válida: duplo toque abre uma cena só; relógio parado; nada aplicado antes do fim.
	s.energia = 80
	saude().call("_mostrar")
	await acomodar()
	antes = foto()
	game.rodando = true
	ok = await abrir_academia()
	verificar(ok != null and not ok.disabled, "Confirmar disponível")
	await captura("00-confirmacao")
	var inicio := Time.get_ticks_msec()
	ok.pressed.emit()
	ok.pressed.emit() # duplo toque
	await acomodar(2)
	var c := cena()
	verificar(c != null and c.ativa(), "cutscene aberta")
	if c == null:
		quit(1)
		return
	verificar(cel.find_children("CutsceneAutocuidado", "", true, false).size() == 1, "uma cena só, mesmo com duplo toque")
	verificar(not (cel.get_node("Camada/Overlay/Palco") as Control).visible, "telefone e painel ocultos durante a cena")
	verificar(game.tem_motivo(game.MOTIVO_CUTSCENE), "relógio pausado pelo motivo da cutscene")
	var fundo := c.find_child("Fundo", true, false) as TextureRect
	verificar(fundo != null and fundo.texture.resource_path.ends_with("/cenarios/br.png"), "fundo do Brasil (Paraíba)")
	var bracos := c.find_children("*", "Sprite2D", true, false)
	verificar(bracos.size() == 2, "dois braços (halteres no próprio sprite)")
	verificar(c.find_children("*", "Button", true, false).is_empty() and c.find_children("*", "Label", true, false).is_empty(), "sem CTA, texto ou menu sobre o treino")
	# Entrada atrás da cena: clique, toque e Esc não fazem nada.
	var fechar_saude := saude().find_child("FecharSaude", true, false) as Control
	if fechar_saude:
		await clicar_em(fechar_saude.get_global_rect().get_center())
		await tocar_em(fechar_saude.get_global_rect().get_center())
	await tecla(KEY_ESCAPE)
	verificar(cena() != null and cel.painel_aberto() and cel.app_atual() == "saude", "clique, toque e Esc não atravessam a cena")
	var minuto := s.minuto
	var quadros := [0.6, 1.9, 2.6, 4.0, 5.9, 6.6, 8.0]
	var feitos := 0
	while cena() != null and (Time.get_ticks_msec() - inicio) < 12000:
		var t := (Time.get_ticks_msec() - inicio) / 1000.0
		if feitos < quadros.size() and t >= float(quadros[feitos]):
			await captura("cena-%02d" % feitos)
			feitos += 1
		verificar(foto() == antes or cena() == null, "nada aplicado durante a cena")
		await process_frame
	game.rodando = false
	var total := (Time.get_ticks_msec() - inicio) / 1000.0
	print("Academia V1: cutscene ativa por %.2f s (planejado %.2f s)" % [total, 8.8])
	verificar(cena() == null, "cutscene terminou sozinha, sem repetir")
	verificar(total <= 10.0 or capturas, "duração total ≤ 10 s em execução ativa (%.2f s)" % total)
	verificar(total >= 8.0, "8 s de movimento (%.2f s)" % total)
	verificar(not game.tem_motivo(game.MOTIVO_CUTSCENE), "relógio liberado ao sair")
	verificar((cel.get_node("Camada/Overlay/Palco") as Control).visible and cel.app_atual() == "saude", "volta para a Saúde")
	var depois := foto()
	var custo := Consequencias.custo_cuidado(s, "academia")
	verificar(depois["energia"] == antes["energia"] - 15 and depois["humor"] == antes["humor"] + 8 and depois["estresse"] == antes["estresse"] - 12, "efeitos aplicados uma vez: %s → %s" % [str(antes), str(depois)])
	verificar(depois["saldo"] == antes["saldo"] - custo and depois["extrato"] == antes["extrato"] + 1, "um débito")
	verificar(depois["minuto"] == minuto + 60, "60 min de jogo, uma vez (o relógio não andou durante a cena)")
	verificar((depois["acoes"] as Array).count("academia") == 1, "registrada uma vez no dia")
	var status := saude().find_child("StatusSaude", true, false) as Label
	verificar(status != null and status.text.begins_with("Treino concluído:"), "retorno com as variações reais: %s" % (status.text if status else ""))
	await captura("10-retorno")
	var de_novo: Button = await abrir_academia()
	verificar(de_novo == null or de_novo.disabled, "segunda vez no mesmo dia bloqueada")
	saude().call("_fechar_modal")

	# 3. Reduzir movimento: quadro parado breve e o mesmo efeito, uma vez.
	settings.reduzir_movimento = true
	s.dia = 7
	s.minuto = 600
	s.energia = 80
	s.saude["acoes_dia"] = []
	saude().call("_mostrar")
	await acomodar()
	antes = foto()
	ok = await abrir_academia()
	inicio = Time.get_ticks_msec()
	ok.pressed.emit()
	await acomodar(2)
	verificar(cena() != null, "cena com reduzir movimento")
	while cena() != null and (Time.get_ticks_msec() - inicio) < 5000:
		await process_frame
	total = (Time.get_ticks_msec() - inicio) / 1000.0
	verificar(cena() == null and total < 3.0, "reduzir movimento: prévia breve (%.2f s)" % total)
	verificar(foto()["energia"] == antes["energia"] - 15, "mesma regra com reduzir movimento")

	# 4. App sai no meio da cena: nada aplicado e o relógio volta.
	settings.reduzir_movimento = false
	s.dia = 9
	s.minuto = 600
	s.energia = 80
	s.saude["acoes_dia"] = []
	saude().call("_mostrar")
	await acomodar()
	antes = foto()
	ok = await abrir_academia()
	ok.pressed.emit()
	await acomodar(4)
	cel.abrir_app("banco")
	await acomodar(4)
	verificar(cena() == null and foto() == antes and not game.tem_motivo(game.MOTIVO_CUTSCENE), "saída no meio da cena: sem efeito e relógio liberado")
	cel.queue_free()
	casa.queue_free()
	await acomodar()

	# 5. Composições: quatro físicos × Pintada e três peles; países do catálogo.
	if capturas and janela():
		for corpo in CatalogoAcademia.CORPOS:
			for pele in ["pintada", "f2d0b0", "c08552", "5a3a24"]:
				var ap := {"corpo": corpo, "pele": "f2b48a" if pele == "pintada" else pele, "cores_personalizadas": [] if pele == "pintada" else ["pele"]}
				await compor("corpo-%s-%s" % [corpo, pele], CutsceneAcademia.configuracao(ap, "neutro"))
		for chave in ["br", "us", "pt", "de", "ar", "co", "mx", "cl", "es", "neutro"]:
			await compor("pais-%s" % chave, CutsceneAcademia.configuracao({"corpo": "medio", "pele": "c08552", "cores_personalizadas": ["pele"]}, chave))

	settings.reduzir_movimento = reduzir
	print("Academia V1: %d falhas" % falhas)
	quit(0 if falhas == 0 else 1)


## Composição parada no alto da rosca, sem fluxo de jogo (só imagem).
func compor(nome: String, config: Dictionary) -> void:
	var camada := CanvasLayer.new()
	camada.layer = 50
	root.add_child(camada)
	var c := CutsceneAutocuidado.new()
	c.configurar(config)
	camada.add_child(c)
	for lado in config["quadro_parado"]:
		(c.find_child(str(lado), true, false) as Node2D).position = config["quadro_parado"][lado]
	(c.find_child("Transicao", true, false) as CanvasItem).modulate.a = 0.0
	await acomodar(3)
	await captura(nome)
	camada.queue_free()
	await acomodar(1)
