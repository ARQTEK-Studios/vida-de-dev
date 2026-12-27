class_name TemaExpedienteV4
extends RefCounted
## Tema local do Expediente V4. Cores só da Paleta. Não altera o tema global.

const ICONES := "res://assets/art/ui/expediente_v4/icones/"
const TOQUE := 42
const RAIO := 3


static func icone(nome: String) -> Texture2D:
	var caminho := ICONES + nome + ".png"
	if ResourceLoader.exists(caminho):
		return load(caminho)
	return null


static func caixa(fundo: Color, borda: Color, largura: int = 1) -> StyleBoxFlat:
	var c := StyleBoxFlat.new()
	c.bg_color = fundo
	c.border_color = borda
	c.set_border_width_all(largura)
	c.set_corner_radius_all(RAIO)
	c.content_margin_left = 8
	c.content_margin_right = 8
	c.content_margin_top = 4
	c.content_margin_bottom = 4
	return c


static func pintar(b: Button, primario := false, compacto := false) -> void:
	b.custom_minimum_size.y = 0 if compacto else TOQUE
	b.add_theme_font_size_override("font_size", 13 if compacto else 15)
	b.clip_text = true
	for estado in ["normal", "hover", "pressed", "disabled", "focus"]:
		var fundo := Paleta.FUNDO_MENU
		var borda := Paleta.LILAS
		if primario:
			fundo = Paleta.AMARELO if estado != "disabled" else Paleta.FUNDO_MENU
			borda = Paleta.AMARELO_ESCURO if estado != "disabled" else Paleta.LILAS
		elif estado in ["hover", "pressed"]:
			fundo = Paleta.AZUL_NOITE
			borda = Paleta.AMARELO
		if estado == "focus":
			borda = Paleta.AZUL_FOCO
		var caixa_estilo := caixa(fundo, borda, 2 if estado in ["focus", "hover"] else 1)
		if estado == "focus":
			caixa_estilo.draw_center = not primario
		b.add_theme_stylebox_override(estado, caixa_estilo)
	var texto := Paleta.TINTA if primario else Paleta.PAPEL
	for chave in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(chave, texto if primario else Paleta.PAPEL)
	b.add_theme_color_override("font_disabled_color", Paleta.TEXTO_DESATIVADO)
	if primario:
		b.add_theme_color_override("font_hover_color", Paleta.TINTA)
		b.add_theme_color_override("font_pressed_color", Paleta.TINTA)
		b.add_theme_color_override("font_focus_color", Paleta.TINTA)


static func pintar_opcao(b: Button, selecionada: bool, bloqueada: bool) -> void:
	b.custom_minimum_size.y = TOQUE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 15)
	for estado in ["normal", "hover", "pressed", "disabled", "focus"]:
		var fundo := Paleta.FUNDO_MENU
		var borda := Paleta.LILAS
		var largura := 1
		if selecionada:
			borda = Paleta.AMARELO
			largura = 2
			fundo = Paleta.AZUL_NOITE
		elif estado == "hover":
			fundo = Paleta.AZUL_NOITE
			borda = Paleta.CINZA_CLARO
		if estado == "focus":
			borda = Paleta.AZUL_FOCO
			largura = 2
		if bloqueada:
			fundo = Paleta.FUNDO_TERMINAL
			borda = Paleta.TEXTO_DESATIVADO
		var caixa_estilo := caixa(fundo, borda, largura)
		if estado == "focus":
			caixa_estilo.draw_center = false
		b.add_theme_stylebox_override(estado, caixa_estilo)
	var cor := Paleta.TEXTO_DESATIVADO if bloqueada else Paleta.PAPEL
	for chave in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(chave, cor)
	b.add_theme_color_override("font_disabled_color", Paleta.TEXTO_DESATIVADO)


static func pintar_card(b: Button, faixa: Color, texto: Color, concluido: bool) -> void:
	b.custom_minimum_size.y = 58
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.clip_text = false
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_font_size_override("font_size", 14)
	for estado in ["normal", "hover", "pressed", "disabled", "focus"]:
		var caixa_estilo := caixa(Paleta.FUNDO_MENU.lightened(0.04 if estado in ["hover", "pressed"] else 0.0), Paleta.AZUL_FOCO if estado in ["hover", "focus"] else faixa, 1)
		caixa_estilo.border_width_left = 4
		caixa_estilo.content_margin_left = 10
		if estado == "focus":
			caixa_estilo.draw_center = false
		b.add_theme_stylebox_override(estado, caixa_estilo)
	for chave in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(chave, texto)
	b.add_theme_color_override("font_disabled_color", texto if concluido else Paleta.CINZA_CLARO)
