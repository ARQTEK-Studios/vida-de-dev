extends SceneTree
## Auditoria B1 de menus (ARQ-65 B1.1; ARQ-68 B1.4 estende ao Linkadão e ao Kanban).
## Abre menus, telas e popups em 844x390, 1920x1080 e 2400x1080. Headless reporta
## fonte abaixo do piso, alvo abaixo de 44x44, controle fora do painel, sobreposição
## e contraste. As telas B1 usam a variação FonteA/FonteB: rode duas vezes,
## com `-- --fonte=a` e `-- --fonte=b` (padrão b). Com `-- --capturas` grava PNGs
## em /tmp/. Nunca grava no save real: o SaveSystem é substituído por um stub em memória.

const RESOLUCOES := [Vector2i(844, 390), Vector2i(1920, 1080), Vector2i(2400, 1080)]
const PISO_FONTE := 14
const PISO_CORPO := 16
const ALVO_MIN := 44.0
const CONTRASTE_MIN := 4.5

var falhas := 0
var achados := 0
var capturas := false
var game: Node
var save: Node


func _init() -> void:
	rodar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func reportar(ok: bool, mensagem: String) -> void:
	if not ok:
		achados += 1
		print("ACHADO: " + mensagem)


func acomodar(n := 8) -> void:
	for i in n:
		await process_frame


func captura(nome: String) -> void:
	if capturas and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var res := "%dx%d" % [root.size.x, root.size.y]
		root.get_texture().get_image().save_png("/tmp/menus-b1-%s-%s.png" % [res, nome])


func _luminancia(c: Color) -> float:
	var canal := func(v: float) -> float:
		return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * canal.call(c.r) + 0.7152 * canal.call(c.g) + 0.0722 * canal.call(c.b)


func _contraste(a: Color, b: Color) -> float:
	var la := _luminancia(a)
	var lb := _luminancia(b)
	if la < lb:
		var t := la
		la = lb
		lb = t
	return (la + 0.05) / (lb + 0.05)


func _fundo_do(controle: Control) -> Color:
	var no: Node = controle
	while no != null:
		if no is PanelContainer:
			var sb := (no as PanelContainer).get_theme_stylebox("panel")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.0:
				return (sb as StyleBoxFlat).bg_color
		if no is ColorRect:
			return (no as ColorRect).color
		no = no.get_parent()
	return Color(0.086, 0.129, 0.239, 1.0)


func _tamanho_fonte(controle: Control) -> int:
	if controle.has_theme_font_size_override("font_size"):
		return controle.get_theme_font_size("font_size")
	var t := controle.theme
	while t != null:
		if t.has_font_size("font_size", controle.get_class()):
			return t.get_font_size("font_size", controle.get_class())
		t = null
	var ut: Node = root.get_node_or_null("UiTheme")
	return ut.get("tema").default_font_size if ut != null and ut.get("tema") != null else 20


func _alvo_interativo(controle: Control) -> bool:
	return controle is BaseButton or controle is LineEdit or controle is OptionButton or controle is HSlider or controle is VSlider


func _painel_mais_proximo(controle: Control) -> Node:
	var no: Node = controle.get_parent()
	while no != null:
		if no is PanelContainer:
			return no
		no = no.get_parent()
	return root


func auditar_arvore(raiz: Control, rotulo: String) -> void:
	var pilha: Array[Control] = [raiz]
	while not pilha.is_empty():
		var c: Control = pilha.pop_back()
		for filho in c.get_children():
			if filho is Control:
				pilha.push_back(filho)
		if c == raiz or not c.visible:
			continue
		var onde := "%s/%s" % [rotulo, c.get_path()]
		# Fonte abaixo do piso
		if c is Label or c is BaseButton or c is LineEdit:
			var tam := _tamanho_fonte(c)
			var piso := PISO_CORPO if c is Label else PISO_FONTE
			reportar(tam >= piso, "%s fonte %d < %d" % [onde, tam, piso])
			# Contraste do texto
			if c.has_theme_color_override("font_color"):
				var cor: Color = c.get_theme_color("font_color")
				var razao := _contraste(cor, _fundo_do(c))
				reportar(razao >= CONTRASTE_MIN, "%s contraste %.2f < %.1f" % [onde, razao, CONTRASTE_MIN])
		# Alvo de toque
		if _alvo_interativo(c) and c.visible:
			var r: Rect2 = c.get_global_rect()
			reportar(r.size.x >= ALVO_MIN and r.size.y >= ALVO_MIN, "%s alvo %.0fx%.0f < 44x44" % [onde, r.size.x, r.size.y])
		# Fora do painel
		var painel := _painel_mais_proximo(c)
		if painel != root:
			var rp: Rect2 = (painel as Control).get_global_rect()
			var rc: Rect2 = c.get_global_rect()
			reportar(rp.grow(-1).encloses(rc), "%s fora do painel (%.0f,%.0f %.0fx%.0f)" % [onde, rc.position.x, rc.position.y, rc.size.x, rc.size.y])
		# Sobreposição com irmãos
		for irmao in c.get_parent().get_children():
			if irmao is Control and irmao != c and irmao.visible and c.get_index() < irmao.get_index():
				var ri: Rect2 = c.get_global_rect().intersection(irmao.get_global_rect())
				if ri.size.x > 2 and ri.size.y > 2 and not (irmao is PanelContainer):
					reportar(false, "%s sobrepoe %s (%.0fx%.0f)" % [onde, irmao.get_path(), ri.size.x, ri.size.y])


func abrir_caminho(caminho: String, rotulo: String) -> Node:
	var cena: PackedScene = load(caminho)
	var no := cena.instantiate()
	root.add_child(no)
	current_scene = no
	await acomodar()
	if no is Control:
		auditar_arvore(no, rotulo)
	await captura(rotulo)
	return no


func caso_borda(rotulo: String) -> void:
	# Nomes mais longos dos dados, dinheiro negativo e de 7 dígitos,
	# lista vazia e lista cheia, em um painel de teste.
	var painel := PanelContainer.new()
	painel.name = rotulo
	var caixa := VBoxContainer.new()
	painel.add_child(caixa)
	root.add_child(painel)
	await acomodar(4)
	var textos := FileAccess.get_file_as_string("res://data/linkadao/textos_v1.json")
	var dados: Variant = JSON.parse_string(textos)
	var maior := ""
	if dados is Dictionary:
		for v in dados.values():
			if v is Array:
				for item in v:
					if item is Dictionary and item.get("empresa", "") is String and (item["empresa"] as String).length() > maior.length():
						maior = item["empresa"]
	var l := Label.new()
	l.text = maior if not maior.is_empty() else "NomeLongoDeEmpresaParaTesteDeBorda123456"
	caixa.add_child(l)
	var dinheiro := Label.new()
	dinheiro.text = "Negativo: %s | 7 digitos: %s" % [Finance.formatar_reais(-123456789), Finance.formatar_reais(999999999)]
	caixa.add_child(dinheiro)
	var vazia := VBoxContainer.new()
	caixa.add_child(vazia)
	for i in 30:
		var b := Button.new()
		b.text = "Item %d de lista cheia" % i
		vazia.add_child(b)
	auditar_arvore(painel, rotulo)
	await captura(rotulo)
	painel.queue_free()
	await acomodar(2)


func rodar() -> void:
	create_timer(110).timeout.connect(func(): quit(1))
	capturas = OS.get_cmdline_user_args().has("--capturas")
	# Save isolado em memória: nunca toca user://save.json
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nvar dados: Dictionary = {}\nfunc escrever(d: Dictionary) -> Error:\n\tdados = d.duplicate(true)\n\treturn OK\nfunc ler() -> Dictionary:\n\treturn dados.duplicate(true)\nfunc tem_save() -> bool:\n\treturn not dados.is_empty()\n"
	verificar(memoria.reload() == OK, "save isolado em memoria")
	save = root.get_node("SaveSystem")
	save.set_script(memoria)
	game = root.get_node("Game")
	game.state = Simulation.nova_partida({"semente": 42})
	game.chegada_pendente = false
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(game.state)

	for res in RESOLUCOES:
		root.size = res
		await acomodar(4)
		print("== resolucao %dx%d ==" % [res.x, res.y])
		var inicial = await abrir_caminho("res://scenes/menu/tela_inicial.tscn", "menu-inicial")
		inicial.queue_free()
		await acomodar(2)
		var opcoes = await abrir_caminho("res://scenes/opcoes/opcoes.tscn", "opcoes")
		opcoes.queue_free()
		await acomodar(2)
		var novo = await abrir_caminho("res://scenes/novo_jogo/novo_jogo.tscn", "novo-jogo")
		novo.queue_free()
		await acomodar(2)
		var casa = await abrir_caminho("res://scenes/casa/casa.tscn", "casa-hud")
		# Pausa: modal sobre a HUD
		game.limpar_pausas()
		game.pausar("auditoria_b1", Game.TIPO_MANUAL)
		game.rodando = true
		await acomodar()
		auditar_arvore(casa, "casa-pausa")
		await captura("casa-pausa")
		game.retomar("auditoria_b1")
		casa.queue_free()
		await acomodar(2)
		var celular = await abrir_caminho("res://scenes/celular/celular.tscn", "celular-home")
		# App bloqueado: AbreFácil indisponivel
		auditar_arvore(celular, "celular-home")
		# Linkadão V4 (ARQ-68 B1.4): as 4 telas fixas do app, auditadas no painel
		celular.abrir_app("vagas")
		await acomodar()
		var app = celular.app()
		auditar_arvore(app, "linkadao-vagas")
		await captura("linkadao-vagas")
		if not game.state.vagas.is_empty():
			app.abrir_detalhe(str(game.state.vagas[0]["id"]))
			await acomodar()
			auditar_arvore(app, "linkadao-detalhe-vaga")
			await captura("linkadao-detalhe-vaga")
			app.fechar_detalhe()
			await acomodar()
		app.trocar_aba("candidaturas")
		await acomodar()
		auditar_arvore(app, "linkadao-candidaturas")
		await captura("linkadao-candidaturas")
		var candidaturas: Array = Linkadao.candidaturas(game.state)
		if not candidaturas.is_empty():
			app.abrir_candidatura(str(candidaturas[0]["id"]))
			await acomodar()
			auditar_arvore(app, "linkadao-detalhe-candidatura")
			await captura("linkadao-detalhe-candidatura")
			app.fechar_detalhe_candidatura()
			await acomodar()
		celular.queue_free()
		await acomodar(2)
		await abrir_caminho("res://scenes/teste/teste_tecnico.tscn", "teste-tecnico")
		root.get_child(root.get_child_count() - 1).queue_free()
		await acomodar(2)
		await abrir_caminho("res://scenes/entrevista/entrevista.tscn", "entrevista")
		root.get_child(root.get_child_count() - 1).queue_free()
		await acomodar(2)
		await abrir_caminho("res://scenes/trabalho/trabalho.tscn", "trabalho-kanban")
		root.get_child(root.get_child_count() - 1).queue_free()
		await acomodar(2)
		await caso_borda("casos-de-borda")
		# Popup sobre a tela
		var popup: Control = load("res://ui/popup_notificacao.gd").new()
		root.add_child(popup)
		await acomodar()
		if popup.has_method("mostrar"):
			popup.mostrar(PopupNotificacao.Tipo.INFORMACAO, "Auditoria B1", "Mensagem de popup para auditoria B1.")
		await acomodar()
		auditar_arvore(popup, "popup")
		await captura("popup")
		popup.queue_free()
		await acomodar(2)

	verificar(not save.tem_save(), "nenhum save real foi gravado")
	print("== fim: %d achados, %d falhas ==" % [achados, falhas])
	quit(1 if falhas > 0 else 0)
