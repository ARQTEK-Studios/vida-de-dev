extends RefCounted
## Tema local do modal de entrada no expediente (ADR 0027).

static func criar(fonte: Font) -> Theme:
	var t := TemaCelularV4.criar(fonte)
	t.default_font_size = 17
	var painel := TemaCelularV4.caixa(TemaCelularV4.FUNDO, TemaCelularV4.LILAS, 1, 2)
	painel.content_margin_left = 14
	painel.content_margin_right = 14
	painel.content_margin_top = 10
	painel.content_margin_bottom = 10
	t.set_type_variation("EntradaPainel", "PanelContainer")
	t.set_stylebox("panel", "EntradaPainel", painel)
	var rotulos := {
		"EntradaTitulo": [26, TemaCelularV4.OURO],
		"EntradaEmpresa": [21, TemaCelularV4.CREME],
		"EntradaTexto": [17, TemaCelularV4.CREME],
		"EntradaSecundario": [15, Paleta.CINZA_CLARO],
		"EntradaDisponivel": [16, TemaCelularV4.VERDE],
		"EntradaAlerta": [16, Paleta.VERMELHO],
		"EntradaSatira": [16, TemaCelularV4.LILAS.lightened(0.25)],
	}
	for nome in rotulos:
		t.set_type_variation(nome, "Label")
		t.set_font("font", nome, fonte)
		t.set_font_size("font_size", nome, int(rotulos[nome][0]))
		t.set_color("font_color", nome, rotulos[nome][1])
		t.set_constant("line_spacing", nome, -2)
	_botao(t, "EntradaPrincipal", fonte, TemaCelularV4.OURO, TemaCelularV4.OURO, TemaCelularV4.FUNDO)
	_botao(t, "EntradaSecundarioBotao", fonte, TemaCelularV4.CARD, TemaCelularV4.LILAS, TemaCelularV4.CREME)
	_botao(t, "EntradaOpcao", fonte, TemaCelularV4.CARD, TemaCelularV4.LILAS, TemaCelularV4.CREME)
	_botao(t, "EntradaOpcaoSelecionada", fonte, TemaCelularV4.CARD.lightened(0.08), TemaCelularV4.OURO, TemaCelularV4.CREME)
	return t


static func _botao(t: Theme, nome: String, fonte: Font, fundo: Color, borda: Color, texto: Color) -> void:
	t.set_type_variation(nome, "Button")
	t.set_font("font", nome, fonte)
	t.set_font_size("font_size", nome, 17)
	for estado in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := TemaCelularV4.caixa(fundo, borda, 1, 2)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		if estado == "hover":
			sb.bg_color = fundo.lightened(0.10)
		elif estado in ["pressed", "hover_pressed"]:
			sb.bg_color = fundo.darkened(0.12)
		elif estado == "disabled":
			sb.bg_color = TemaCelularV4.FUNDO
			sb.border_color = TemaCelularV4.LILAS.darkened(0.55)
		t.set_stylebox(estado, nome, sb)
	var foco := TemaCelularV4.caixa(Color(0, 0, 0, 0), TemaCelularV4.AZUL, 2, 2)
	foco.draw_center = false
	foco.set_expand_margin_all(1)
	t.set_stylebox("focus", nome, foco)
	for chave in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(chave, nome, texto)
	t.set_color("font_disabled_color", nome, Paleta.TEXTO_DESATIVADO)
