class_name RequisitosCarreiraV4
extends PanelContainer
## Compatibilidade técnica da vaga: percentual, dificuldade estimada e cada habilidade atual e
## exigida. Só apresenta o que Carreira calculou; nunca bloqueia (ADR 0028, revisão 2026-12-27).


func montar(c: Dictionary) -> void:
	name = "RequisitosCarreira"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := TemaCelularV4.caixa(TemaCelularV4.FUNDO, TemaCelularV4.LILAS, 2, 4)
	sb.set_content_margin_all(6)
	add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	if not bool(c.get("valida", false)):
		var erro := _rotulo(str(c.get("mensagem", CatalogoCargos.texto("indisponivel"))), 16, TemaCelularV4.CORAL, true)
		erro.name = "Mensagem"
		col.add_child(erro)
		return

	col.add_child(_rotulo(CatalogoCargos.texto("titulo_compatibilidade"), 16, TemaCelularV4.LILAS))
	var pct := int(c.get("compatibilidade", 0))
	var resumo := _rotulo(str(c.get("mensagem", "")), 16, TemaCelularV4.VERDE if pct >= 100 else TemaCelularV4.OURO, true)
	resumo.name = "Compatibilidade"
	col.add_child(resumo)
	var dificuldade := _rotulo(CatalogoCargos.texto("dificuldade") % str(c.get("dificuldade", "")).to_lower(), 16, TemaCelularV4.CREME, true)
	dificuldade.name = "Dificuldade"
	col.add_child(dificuldade)
	var lista := VBoxContainer.new()
	lista.name = "Habilidades"
	lista.add_theme_constant_override("separation", 0)
	lista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(lista)
	for h in c["habilidades"]:
		var linha := _rotulo("%s %s" % ["✓" if bool(h["atende"]) else "×",
			CatalogoCargos.texto("habilidade_comparada") % [str(h["nome"]), int(h["atual"]), int(h["exigido"])]],
			16, TemaCelularV4.VERDE if bool(h["atende"]) else TemaCelularV4.CORAL, true)
		linha.name = "Habilidade_" + str(h["id"])
		lista.add_child(linha)
	var aviso := _rotulo(str(c.get("aviso", "")), 16, Paleta.DESATIVADO, true)
	aviso.name = "Aviso"
	col.add_child(aviso)


func _rotulo(texto: String, tamanho: int, cor: Color, quebra := false) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_constant_override("line_spacing", 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if quebra:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
