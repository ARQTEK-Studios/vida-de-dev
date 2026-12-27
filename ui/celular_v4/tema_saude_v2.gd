extends RefCounted
## Tema local da Saúde V2. Não altera os outros aplicativos.

static func cor(tipo: String) -> Color:
	match tipo:
		"beneficio":
			return Paleta.VERDE
		"informacao":
			return Paleta.CIANO
		"negativo":
			return Paleta.VERMELHO.lightened(0.2)
		"selecionado":
			return TemaCelularV4.OURO
		"secundario":
			return Paleta.CINZA_CLARO
		_:
			return TemaCelularV4.CREME


static func caixa(fundo: Color, borda: Color, largura := 1, margem := 6) -> StyleBoxFlat:
	var sb := TemaCelularV4.caixa(fundo, borda, largura, 5)
	sb.content_margin_left = margem
	sb.content_margin_right = margem
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


static func _botao(t: Theme, nome: String, fonte: Font, fundo: Color, borda: Color, texto: Color, tamanho: int) -> void:
	t.set_type_variation(nome, "Button")
	t.set_font("font", nome, fonte)
	t.set_font_size("font_size", nome, tamanho)
	var normal := caixa(fundo, borda, 1, 8)
	normal.content_margin_top = 0
	normal.content_margin_bottom = 0
	t.set_stylebox("normal", nome, normal)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = fundo.lightened(0.1)
	hover.border_color = TemaCelularV4.OURO
	t.set_stylebox("hover", nome, hover)
	var pressionado: StyleBoxFlat = normal.duplicate()
	pressionado.bg_color = fundo.darkened(0.12)
	t.set_stylebox("pressed", nome, pressionado)
	t.set_stylebox("hover_pressed", nome, hover)
	var desativado: StyleBoxFlat = normal.duplicate()
	desativado.bg_color = TemaCelularV4.FUNDO
	desativado.border_color = TemaCelularV4.LILAS.darkened(0.55)
	t.set_stylebox("disabled", nome, desativado)
	var foco := caixa(Color(0, 0, 0, 0), Paleta.PAPEL, 1, 0)
	foco.draw_center = false
	foco.set_expand_margin_all(1)
	t.set_stylebox("focus", nome, foco)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(k, nome, texto)
	t.set_color("font_disabled_color", nome, Paleta.CINZA_CLARO.darkened(0.25))


static func criar(fonte: Font) -> Theme:
	var t := TemaCelularV4.criar(fonte)
	t.default_font_size = 16
	var fundo := TemaCelularV4.FUNDO
	var lilas := TemaCelularV4.LILAS
	var ouro := TemaCelularV4.OURO
	var cartao := fundo.lerp(TemaCelularV4.CARD, 0.35)

	_botao(t, "SaudeBotao", fonte, fundo, lilas, TemaCelularV4.CREME, 16)
	_botao(t, "SaudePrincipal", fonte, ouro, ouro, fundo, 16)
	_botao(t, "SaudeConcluido", fonte, fundo, Paleta.VERDE.darkened(0.3), Paleta.VERDE, 16)
	t.set_color("font_disabled_color", "SaudeConcluido", Paleta.VERDE)
	var concluido := caixa(fundo, Paleta.VERDE.darkened(0.3), 1, 8)
	concluido.content_margin_top = 0
	concluido.content_margin_bottom = 0
	t.set_stylebox("disabled", "SaudeConcluido", concluido)

	var paineis := {
		"SaudeCartao": [cartao, lilas, 1],
		"SaudeCartaoSelecionado": [cartao, ouro, 2],
		"SaudeCartaoConcluido": [cartao, Paleta.VERDE.darkened(0.25), 1],
		"SaudeCartaoIndisponivel": [fundo, lilas.darkened(0.4), 1],
		"SaudeModal": [fundo, ouro, 1],
	}
	for nome in paineis:
		var p: Array = paineis[nome]
		t.set_type_variation(nome, "PanelContainer")
		t.set_stylebox("panel", nome, caixa(p[0], p[1], int(p[2]), 7))

	t.set_type_variation("SaudeFundo", "Panel")
	t.set_stylebox("panel", "SaudeFundo", caixa(fundo, lilas, 1, 0))

	var tamanhos := {
		"SaudeTitulo": [27, TemaCelularV4.CREME],
		"SaudeSecao": [18, TemaCelularV4.CREME],
		"SaudeTexto": [17, TemaCelularV4.CREME],
		"SaudePequeno": [14, Paleta.CINZA_CLARO],
	}
	for nome in tamanhos:
		_rotulo(t, nome, fonte, int(tamanhos[nome][0]), tamanhos[nome][1])
	for tipo in ["beneficio", "informacao", "negativo", "selecionado", "secundario", "normal"]:
		_rotulo(t, "Saude_" + tipo, fonte, 16, cor(tipo))
		_rotulo(t, "SaudeP_" + tipo, fonte, 14, cor(tipo))
		_rotulo(t, "SaudeG_" + tipo, fonte, 19, cor(tipo))

		var selo := caixa(fundo, cor(tipo).darkened(0.15), 1, 3)
		selo.set_corner_radius_all(6)
		selo.content_margin_top = 0
		selo.content_margin_bottom = 0
		t.set_type_variation("SaudeSelo_" + tipo, "PanelContainer")
		t.set_stylebox("panel", "SaudeSelo_" + tipo, selo)

	var trilho := caixa(fundo.lerp(lilas, 0.18), lilas.darkened(0.15), 1, 0)
	trilho.set_corner_radius_all(7)
	for tipo in ["beneficio", "informacao", "negativo", "selecionado"]:
		var nome := "SaudeBarra_" + str(tipo)
		t.set_type_variation(nome, "ProgressBar")
		t.set_stylebox("background", nome, trilho)
		var cheio := caixa(cor(tipo), cor(tipo), 0, 0)
		cheio.set_corner_radius_all(7)
		cheio.set_expand_margin_all(-1)
		t.set_stylebox("fill", nome, cheio)

	# Abas tradicionais: largura pelo texto, alinhadas à esquerda e ligadas à linha.
	t.set_type_variation("SaudeAbas", "TabContainer")
	var painel := StyleBoxFlat.new()
	painel.bg_color = Color(0, 0, 0, 0)
	painel.border_color = lilas
	painel.border_width_top = 1
	painel.content_margin_top = 7
	painel.content_margin_bottom = 0
	painel.content_margin_left = 0
	painel.content_margin_right = 0
	t.set_stylebox("panel", "SaudeAbas", painel)
	t.set_stylebox("tabbar_background", "SaudeAbas", StyleBoxEmpty.new())
	for estado in ["tab_selected", "tab_unselected", "tab_hovered", "tab_disabled", "tab_focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = ouro if estado == "tab_selected" else fundo
		if estado == "tab_hovered":
			sb.bg_color = TemaCelularV4.CARD
		sb.border_color = ouro if estado == "tab_selected" else lilas
		sb.border_width_left = 1
		sb.border_width_right = 1
		sb.border_width_top = 1
		sb.border_width_bottom = 0
		sb.corner_radius_top_left = 5
		sb.corner_radius_top_right = 5
		sb.anti_aliasing = false
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		if estado == "tab_focus":
			sb.draw_center = false
			sb.border_color = Paleta.PAPEL
		t.set_stylebox(estado, "SaudeAbas", sb)
	t.set_font("font", "SaudeAbas", fonte)
	t.set_font_size("font_size", "SaudeAbas", 17)
	t.set_color("font_selected_color", "SaudeAbas", fundo)
	t.set_color("font_unselected_color", "SaudeAbas", TemaCelularV4.CREME)
	t.set_color("font_hovered_color", "SaudeAbas", ouro)
	t.set_color("font_outline_color", "SaudeAbas", Color(0, 0, 0, 0))
	t.set_constant("side_margin", "SaudeAbas", 0)
	t.set_constant("h_separation", "SaudeAbas", 0)

	var scroll := caixa(fundo, fundo, 0, 0)
	scroll.content_margin_left = 2
	scroll.content_margin_right = 2
	t.set_stylebox("scroll", "VScrollBar", scroll)
	var grabber := caixa(lilas, lilas, 0, 0)
	grabber.content_margin_left = 2
	grabber.content_margin_right = 2
	t.set_stylebox("grabber", "VScrollBar", grabber)
	t.set_stylebox("grabber_highlight", "VScrollBar", grabber)
	t.set_stylebox("grabber_pressed", "VScrollBar", grabber)
	return t


static func _rotulo(t: Theme, nome: String, fonte: Font, tamanho: int, c: Color) -> void:
	t.set_type_variation(nome, "Label")
	t.set_font("font", nome, fonte)
	t.set_font_size("font_size", nome, tamanho)
	t.set_color("font_color", nome, c)
	t.set_constant("line_spacing", nome, -3)
