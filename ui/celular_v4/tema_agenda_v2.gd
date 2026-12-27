extends RefCounted
## Tema local da Agenda V2. Não altera o tema dos outros aplicativos.

static func cor_status(status: String) -> Color:
	match status:
		"concluido":
			return Paleta.VERDE
		"perdido", "atrasado":
			return Paleta.VERMELHO
		"feriado":
			return TemaCelularV4.LILAS
		"recusado", "dispensado", "encerrado":
			return Paleta.CINZA_CLARO
		_:
			return Paleta.CIANO

static func _caixa(fundo: Color, borda: Color, largura: int = 1) -> StyleBoxFlat:
	var sb := TemaCelularV4.caixa(fundo, borda, largura, 2)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	return sb

static func _botao(t: Theme, nome: String, fonte: Font, fundo: Color, borda: Color, texto: Color, tamanho: int, largura: int = 1) -> void:
	t.set_type_variation(nome, "Button")
	t.set_font("font", nome, fonte)
	t.set_font_size("font_size", nome, tamanho)
	t.set_stylebox("normal", nome, _caixa(fundo, borda, largura))
	var hover := _caixa(fundo.lightened(0.08), Paleta.AMARELO if fundo != Paleta.AMARELO else Paleta.PAPEL, largura)
	t.set_stylebox("hover", nome, hover)
	t.set_stylebox("pressed", nome, _caixa(fundo.darkened(0.12), Paleta.AMARELO, largura))
	t.set_stylebox("hover_pressed", nome, hover)
	t.set_stylebox("disabled", nome, _caixa(TemaCelularV4.FUNDO, Paleta.LILAS.darkened(0.55)))
	var foco := _caixa(Color(0, 0, 0, 0), Paleta.PAPEL, 1)
	foco.draw_center = false
	foco.set_expand_margin_all(1)
	t.set_stylebox("focus", nome, foco)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(k, nome, texto)
	t.set_color("font_disabled_color", nome, Paleta.TEXTO_DESATIVADO)

static func _rotulo(t: Theme, nome: String, fonte: Font, tamanho: int, cor: Color) -> void:
	t.set_type_variation(nome, "Label")
	t.set_font("font", nome, fonte)
	t.set_font_size("font_size", nome, tamanho)
	t.set_color("font_color", nome, cor)
	t.set_constant("line_spacing", nome, -2)

static func criar(fonte: Font) -> Theme:
	var t := TemaCelularV4.criar(fonte)
	t.default_font_size = 15
	var fundo := TemaCelularV4.FUNDO
	var card := TemaCelularV4.CARD
	var lilas := TemaCelularV4.LILAS
	var borda := lilas.darkened(0.35)
	_botao(t, "AgendaBotao", fonte, card, lilas, TemaCelularV4.CREME, 16)
	_botao(t, "AgendaPrincipal", fonte, Paleta.AMARELO, Paleta.AMARELO, fundo, 15)
	_botao(t, "AgendaDia", fonte, fundo, borda, TemaCelularV4.CREME, 16)
	_botao(t, "AgendaFimDeSemana", fonte, card.lerp(lilas, 0.10), borda, lilas.lightened(0.25), 16)
	_botao(t, "AgendaFeriado", fonte, card.lerp(lilas, 0.22), lilas, lilas.lightened(0.35), 16)
	_botao(t, "AgendaHoje", fonte, fundo.lerp(Paleta.CIANO, 0.12), Paleta.CIANO, Paleta.CIANO, 16, 2)
	_botao(t, "AgendaSelecionado", fonte, Paleta.AMARELO, Paleta.AMARELO, fundo, 16, 2)
	for nome in ["AgendaDia", "AgendaFimDeSemana", "AgendaFeriado", "AgendaHoje", "AgendaSelecionado"]:
		# O número é desenhado acima dos indicadores.
		for estado in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var sb: StyleBoxFlat = t.get_stylebox(estado, nome)
			sb.content_margin_bottom = 5
	_rotulo(t, "AgendaTitulo", fonte, 23, TemaCelularV4.CREME)
	_rotulo(t, "AgendaMes", fonte, 19, TemaCelularV4.CREME)
	_rotulo(t, "AgendaData", fonte, 18, TemaCelularV4.CREME)
	_rotulo(t, "AgendaNome", fonte, 16, TemaCelularV4.CREME)
	_rotulo(t, "AgendaTexto", fonte, 14, Paleta.CINZA_CLARO)
	_rotulo(t, "AgendaSemana", fonte, 14, Paleta.CINZA_CLARO)
	_rotulo(t, "AgendaSemanaLivre", fonte, 14, lilas)
	_rotulo(t, "AgendaSatira", fonte, 14, lilas.lightened(0.2))
	_rotulo(t, "AgendaLegenda", fonte, 12, Paleta.CINZA_CLARO)
	for st in ["agendado", "concluido", "perdido", "feriado", "encerrado"]:
		_rotulo(t, "AgendaStatus_" + st, fonte, 14, cor_status(st))

	t.set_type_variation("AgendaCartao", "PanelContainer")
	var cartao := TemaCelularV4.caixa(card, borda, 1, 2)
	cartao.content_margin_left = 6
	cartao.content_margin_right = 6
	cartao.content_margin_top = 4
	cartao.content_margin_bottom = 4
	t.set_stylebox("panel", "AgendaCartao", cartao)
	t.set_type_variation("AgendaFundo", "Panel")
	t.set_stylebox("panel", "AgendaFundo", StyleBoxEmpty.new())
	var scroll := _caixa(fundo, fundo, 0)
	scroll.content_margin_left = 2
	scroll.content_margin_right = 2
	t.set_stylebox("scroll", "VScrollBar", scroll)
	var grabber := _caixa(lilas, lilas, 0)
	grabber.content_margin_left = 2
	grabber.content_margin_right = 2
	t.set_stylebox("grabber", "VScrollBar", grabber)
	t.set_stylebox("grabber_highlight", "VScrollBar", grabber)
	t.set_stylebox("grabber_pressed", "VScrollBar", grabber)
	return t

static func variacao_status(status: String) -> String:
	match status:
		"concluido":
			return "AgendaStatus_concluido"
		"perdido", "atrasado":
			return "AgendaStatus_perdido"
		"feriado":
			return "AgendaStatus_feriado"
		"recusado", "dispensado", "encerrado":
			return "AgendaStatus_encerrado"
		_:
			return "AgendaStatus_agendado"
