extends SceneTree
## Lote 5 (ADR 0032): aba Empresa do app Contratos, com o celular real e entrada real.
##   godot --headless -s tests/verificar_empresas.gd
##   godot -s tests/verificar_empresas.gd --resolution 844x390 -- --capturas
## Capturas em _arquivo_local/relatorios_validacao/empresas/<LxA>/. Não escreve no save.

var falhas := 0
var verificacoes := 0
var game: Node
# Sem o tipo Celular: tipar aqui compila celular.gd antes dos autoloads (Game) existirem.
var cel
var capturas := false


func _init() -> void:
	rodar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
	verificacoes += 1
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func janela() -> bool:
	return DisplayServer.get_name() != "headless"


func acomodar(n := 6) -> void:
	for i in n:
		await process_frame
	if janela():
		await create_timer(0.3).timeout


func captura(nome: String) -> void:
	if not (capturas and janela()):
		return
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var tam := DisplayServer.window_get_size()
	var pasta := ProjectSettings.globalize_path("res://_arquivo_local/relatorios_validacao/empresas/%dx%d/" % [tam.x, tam.y])
	DirAccess.make_dir_recursive_absolute(pasta)
	root.get_texture().get_image().save_png(pasta + nome + ".png")


func app() -> Control:
	return cel.call("app") as Control


func no(caminho: String) -> Node:
	return app().find_child(caminho, true, false)


func texto(caminho: String) -> String:
	var l := no(caminho) as Label
	return l.text if l != null else ""


func visivel(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var pai := c.get_parent()
	while pai:
		if pai is ScrollContainer:
			r = r.intersection((pai as Control).get_global_rect())
		pai = pai.get_parent()
	return r


func clicar(c: Control) -> void:
	verificar(c != null and c.is_visible_in_tree(), "alvo visível: %s" % (str(c.name) if c else "nulo"))
	if c == null:
		return
	var p := root.get_final_transform() * visivel(c).get_center()
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	Input.parse_input_event(m)
	await acomodar(2)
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
	await acomodar()


func tocar(c: Control) -> void:
	verificar(c != null and c.is_visible_in_tree(), "alvo visível ao toque: %s" % (str(c.name) if c else "nulo"))
	if c == null:
		return
	var p := root.get_final_transform() * visivel(c).get_center()
	for apertado in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = p
		t.pressed = apertado
		Input.parse_input_event(t)
		await acomodar(2)
	await acomodar()


func _dentro_de_rolagem(c: Control) -> bool:
	var pai := c.get_parent()
	while pai != null and pai != app():
		if pai is ScrollContainer:
			return true
		pai = pai.get_parent()
	return false


func _recortado(c: Control) -> bool:
	var pai := c.get_parent()
	while pai != null and pai != app():
		if pai is Control and (pai as Control).clip_contents:
			return true
		pai = pai.get_parent()
	return false


## Nada sai do painel; rótulos e barras ficam dentro do cartão; o corpo não cobre o rodapé.
func limites(etapa: String) -> void:
	var area := app().get_global_rect().grow(0.5)
	for item in app().find_children("*", "Control", true, false):
		var c := item as Control
		if not c.is_visible_in_tree() or c.get_global_rect().size == Vector2.ZERO:
			continue
		if _dentro_de_rolagem(c) or _recortado(c):
			continue
		verificar(area.encloses(c.get_global_rect()), "%s: %s dentro do painel" % [etapa, c.name])
		if (c is Label or c is ColorRect) and c.get_parent() is Panel:
			var pai := c.get_parent() as Control
			verificar(pai.get_global_rect().grow(0.5).encloses(c.get_global_rect()), "%s: %s dentro do cartão %s" % [etapa, c.name, pai.name])
	var rodape := no("Rodape") as Control
	var corpo := no("Corpo") as Control
	var corpo_fim := 0.0
	for item in corpo.get_children():
		var n := item as Control
		if n != null and n.is_visible_in_tree():
			corpo_fim = maxf(corpo_fim, n.get_global_rect().end.y)
	verificar(corpo_fim <= rodape.get_global_rect().position.y + 0.5, "%s: corpo não cobre o rodapé" % etapa)
	# Os três blocos da aba não se sobrepõem.
	var blocos: Array[Control] = []
	for nome in ["CartaoEmpresa", "MuralEmpresa", "IndicadoresEmpresa"]:
		var b := no(nome) as Control
		if b != null:
			blocos.append(b)
	for i in blocos.size():
		for j in range(i + 1, blocos.size()):
			verificar(not blocos[i].get_global_rect().grow(-0.5).intersects(blocos[j].get_global_rect().grow(-0.5)),
				"%s: %s não cobre %s" % [etapa, blocos[i].name, blocos[j].name])


func contratar(vaga_id: String) -> Dictionary:
	load("res://tests/apoio_carreira.gd").qualificar(game.state, Catalogo.vaga(vaga_id))
	ProcessoSeletivo.candidatar(game.state, Catalogo.vaga(vaga_id))
	var c := ProcessoSeletivo.situacao(game.state, vaga_id)
	c["etapa"] = "entrevista"
	ProcessoSeletivo.registrar_entrevista(game.state, c["id"], 100, 0)
	game.responder_proposta(str(c["id"]), true)
	return c


func conferir_aba(etapa: String) -> void:
	var v: Dictionary = app().call("empresa_mostrada")
	verificar(not v.is_empty(), "%s: empresa encontrada" % etapa)
	verificar(texto("NomeEmpresa") == str(v.get("nome", "?")), "%s: nome da empresa" % etapa)
	verificar(texto("PerfilEmpresa").begins_with(str(v.get("perfil", "?"))), "%s: perfil corporativo" % etapa)
	verificar(texto("Situacao") == str(v.get("situacao", "?")), "%s: situação atual" % etapa)
	for ind: Dictionary in v.get("indicadores", []):
		var id := str(ind["id"])
		verificar(texto("Valor_" + id) == str(ind["valor"]), "%s: valor de %s" % [etapa, id])
		var barra := no("Barra_" + id) as Control
		var trilho := no("Trilho_" + id) as Control
		verificar(barra != null and trilho != null and absf(barra.size.x - roundf(trilho.size.x * int(ind["valor"]) / 100.0)) <= 0.5,
			"%s: barra de %s proporcional" % [etapa, id])
		verificar(texto("Valor_" + id).length() > 0 and (no("Nome_" + id) as Label).get_theme_font_size("font_size") >= 14,
			"%s: texto de %s legível" % [etapa, id])
	var hist: Array = v.get("historico", [])
	var itens := app().find_children("Comunicado*", "Label", true, false)
	verificar(itens.size() == hist.size(), "%s: %d comunicados mostrados" % [etapa, hist.size()])
	if hist.is_empty():
		verificar(no("SemComunicados") != null, "%s: mural vazio explicado" % etapa)
	else:
		verificar((itens[0] as Label).text.contains(str((hist[0] as Dictionary)["frase"])), "%s: comunicado mais recente primeiro" % etapa)
	limites(etapa)


func rodar() -> void:
	capturas = OS.get_cmdline_user_args().has("--capturas")
	var limite := 300.0 if capturas else 90.0
	create_timer(limite).timeout.connect(func() -> void:
		printerr("Empresas: excedeu %d s." % int(limite))
		quit(1))
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nfunc escrever(_dados: Dictionary) -> Error:\n\treturn OK\n"
	memoria.reload()
	root.get_node("SaveSystem").set_script(memoria)
	var settings := root.get_node("Settings")
	var reduzir: bool = settings.reduzir_movimento
	settings.reduzir_movimento = true
	if janela():
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(-20, -20), Vector2(-10, -20), Vector2(-10, -10)]))
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		await create_timer(0.5).timeout
	var flags: Dictionary = MotorD20.dados()["feature_flags"]
	var flag_antes := bool(flags.get("empresas_v1", false))
	game = root.get_node("Game")
	game.state = Simulation.nova_partida({"semente": 42})
	game.rodando = false
	cel = load("res://scenes/celular/celular.tscn").instantiate() as Control
	root.add_child(cel)
	await acomodar()

	# 1. Flag desligada: o app continua com as duas abas de antes.
	flags["empresas_v1"] = false
	contratar("technorte_jr")
	cel.abrir_app("empregos")
	await acomodar()
	var aba := no("AbaEmpresa") as Control
	verificar(aba != null and not aba.is_visible_in_tree(), "flag desligada: aba Empresa escondida")
	verificar(game.state.empresas.is_empty(), "flag desligada: nenhum estado de empresa")

	# 2. Flag ligada, empresa recém-conhecida (sem estado salvo): a tela não grava nada.
	flags["empresas_v1"] = true
	cel.abrir_app("empregos")
	await acomodar()
	aba = no("AbaEmpresa") as Control
	verificar(aba != null and aba.is_visible_in_tree(), "flag ligada: aba Empresa no app Contratos")
	await clicar(aba)
	verificar(app().call("aba") == "empresa", "aba Empresa por clique")
	verificar(game.state.empresas.is_empty(), "abrir a aba não cria nem atualiza estado")
	conferir_aba("sem histórico")
	await captura("01-empresa-sem-historico")

	# 3. Depois de meses: indicadores e comunicados mudaram só pela passagem das noites.
	for i in 240:
		game.state.dia += 1
		Empresas.novo_dia(game.state)
	var id := Empresas.id_empregador(game.state)
	var c: Dictionary = game.state.empresas["lista"][id]
	if (c["historico"] as Array).is_empty():
		Empresas.aplicar_evento(game.state, c, "investimento", game.state.dia)
	var foto := JSON.stringify(game.state.empresas)
	cel.abrir_app("empregos")
	await acomodar()
	await tocar(no("AbaEmpresa") as Control)
	verificar(app().call("aba") == "empresa", "aba Empresa por toque")
	conferir_aba("com histórico")
	verificar(JSON.stringify(game.state.empresas) == foto, "ler a aba não altera a empresa")
	await captura("02-empresa-com-historico")

	# 4. Rolagem dos comunicados não mexe no estado; Voltar retorna a Meus contratos.
	var rol := no("ListaComunicados") as ScrollContainer
	verificar(rol != null, "mural com rolagem própria")
	if rol != null:
		rol.scroll_vertical = 400
		await acomodar()
		await captura("03-empresa-mural-rolado")
	verificar(JSON.stringify(game.state.empresas) == foto, "rolar o mural não altera a empresa")
	await clicar(no("Voltar") as Control)
	verificar(app().call("aba") == "contratos", "Voltar sai da aba Empresa")

	# 5. Crise: a situação muda com os indicadores reais.
	c["ind"]["saude"] = 12
	Empresas.aplicar_evento(game.state, c, "crise_financeira", game.state.dia + 1)
	cel.abrir_app("empregos")
	await acomodar()
	await clicar(no("AbaEmpresa") as Control)
	verificar(texto("Situacao") == str(Empresas.dados()["situacoes"][0]["texto"]), "situação de crise financeira")
	verificar((no("Valor_saude") as Label).get_theme_color("font_color") == TemaCelularV4.CORAL, "saúde baixa em destaque")
	conferir_aba("crise")
	await captura("04-empresa-em-crise")

	flags["empresas_v1"] = flag_antes
	settings.reduzir_movimento = reduzir
	print("Empresas: %d verificações, %d falhas" % [verificacoes, falhas])
	quit(0 if falhas == 0 else 1)
