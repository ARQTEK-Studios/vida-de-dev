extends AppCelular
## Saúde V2: indicadores do personagem, autocuidado e companheiro.
## Candidata a aceite visual e funcional. A interface só lê o estado e pede ações a Game.

## Ponto de integração para futuras animações. Emitido somente após uma atividade concluída.
signal animacao_solicitada(atividade: String, animacao: String, envolve_pet: bool)

const Tema = preload("res://ui/celular_v4/tema_saude_v2.gd")
const Atividades = preload("res://core/catalogo_autocuidado.gd")
const Saude = preload("res://core/saude_personagem.gd")
const Bonus = preload("res://core/bonus_saude.gd")
const Consumo = preload("res://core/consumo_autocuidado.gd")
const Inventario = preload("res://core/inventario_pet.gd")
const TEXTOS := "res://data/celular_v4/saude_v2.json"

class BarraSaude extends ProgressBar:
	var cor := Color.WHITE

	func _capsula(r: Rect2, c: Color) -> void:
		if r.size.x <= 0.0 or r.size.y <= 0.0:
			return
		var raio := minf(r.size.x, r.size.y) / 2.0
		var centro := r.get_center()
		if r.size.x <= r.size.y:
			draw_circle(centro, raio, c)
			return
		var esquerda := Vector2(r.position.x + raio, centro.y)
		var direita := Vector2(r.end.x - raio, centro.y)
		draw_rect(Rect2(esquerda.x, r.position.y, direita.x - esquerda.x, r.size.y), c)
		draw_circle(esquerda, raio, c)
		draw_circle(direita, raio, c)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		_capsula(r, TemaCelularV4.LILAS.darkened(0.15))
		_capsula(r.grow(-1), TemaCelularV4.FUNDO.lerp(TemaCelularV4.LILAS, 0.18))
		var proporcao := clampf((value - min_value) / maxf(1.0, max_value - min_value), 0.0, 1.0)
		if proporcao > 0.0:
			_capsula(Rect2(Vector2(2, 2), Vector2(maxf(0.0, (size.x - 4.0) * proporcao), size.y - 4.0)), cor)


var _t: Dictionary = {}
var _abas: TabContainer
var _rolagens: Array[ScrollContainer] = []
var _listas: Array[VBoxContainer] = []
var _rolagem: ScrollContainer
var _status: Label
var _subtitulo: Label
var _modal: Control
var _confirmacao: Dictionary = {}
var _selecionado := ""
var _assinatura := ""
var _confirmar_aposentar := false
var _expandido := true
var _pressionado := false
var _pendente := false
var _aviso_marca := 0
var _compositor: CompositorPet
var _voltar: Button
var _fechar: Button
## Academia V1: cutscene em andamento (guarda contra dupla ativação) e a cena aberta.
var _cena_autocuidado: CutsceneAutocuidado


func painel_cheio() -> bool:
	return true


func titulo() -> String:
	return "SAÚDE"


func subtitulo() -> String:
	var s := Game.state
	if s == null:
		return ""
	if Consequencias.pode_aposentar(s):
		return "Pronto pra aposentar!"
	var risco := Consequencias.risco_atual(s)
	if risco["nivel"] == "critico":
		return "Risco crítico!"
	if risco["nivel"] == "alerta":
		return "Sinal amarelo"
	return "Sinais estáveis"


func montar() -> void:
	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEXTOS))
	_t = lido if lido is Dictionary else {}
	theme = Tema.criar(UiTheme.FONTE_TEXTO)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Celular.RECT_PAINEL.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	Consequencias.preparar(Game.state)

	var fundo := Panel.new()
	fundo.name = "FundoSaude"
	fundo.theme_type_variation = "SaudeFundo"
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por(self, fundo, Rect2(Vector2.ZERO, Celular.RECT_PAINEL.size))

	var coracao := _icone_caminho("res://assets/art/ui/novo_jogo_v2/icones/coracao.png", Vector2(25, 25))
	coracao.name = "Coracao"
	_por(self, coracao, Rect2(16, 10, 25, 25))
	var titulo_l := _rotulo(_x("titulo"), "SaudeTitulo", "TituloSaude")
	titulo_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_por(self, titulo_l, Rect2(49, 7, 180, 31))
	_subtitulo = _rotulo("", "Saude_beneficio", "SubtituloSaude")
	_subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_subtitulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_por(self, _subtitulo, Rect2(235, 9, 333, 28))
	_linha(self, 42, "DivisorCabecalho")

	_abas = TabContainer.new()
	_abas.name = "AbasSaude"
	_abas.theme_type_variation = "SaudeAbas"
	_abas.tab_alignment = TabBar.ALIGNMENT_LEFT
	_por(self, _abas, Rect2(14, 47, 556, 241))
	var nomes := ["AbaSaude", "AbaAutocuidado", "AbaPet"]
	for i in 3:
		var scroll := ScrollContainer.new()
		scroll.name = nomes[i]
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.follow_focus = true
		_abas.add_child(scroll)
		_abas.set_tab_title(i, str(_t["abas"][i]))
		scroll.get_v_scroll_bar().custom_minimum_size.x = 5
		var margem := MarginContainer.new()
		margem.name = "Margem"
		margem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		margem.add_theme_constant_override("margin_right", 3)
		margem.add_theme_constant_override("margin_left", 1)
		margem.add_theme_constant_override("margin_top", 1)
		margem.add_theme_constant_override("margin_bottom", 1)
		scroll.add_child(margem)
		var lista := VBoxContainer.new()
		lista.name = "Lista"
		lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lista.add_theme_constant_override("separation", 4)
		margem.add_child(lista)
		_rolagens.append(scroll)
		_listas.append(lista)
	_rolagem = _rolagens[0]
	_abas.current_tab = 0
	_abas.tab_changed.connect(_ao_trocar_aba)
	var barra := _abas.get_tab_bar()
	barra.focus_mode = Control.FOCUS_ALL

	_status = _rotulo("", "SaudeP_secundario", "StatusSaude")
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_por(self, _status, Rect2(14, 289, 556, 18))
	_linha(self, 307, "DivisorRodape")

	var rodape := Control.new()
	rodape.name = "RodapeSaude"
	rodape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por(self, rodape, Rect2(14, 314, 556, 27))
	_voltar = _botao("VoltarSaude", _x("voltar"), "SaudeBotao", _ao_voltar)
	_fechar = _botao("FecharSaude", _x("fechar"), "SaudeBotao", func() -> void:
		_fechar_modal()
		if celular:
			celular.fechar_painel())
	_por(rodape, _voltar, Rect2(0, 0, 100, 27))
	_por(rodape, _fechar, Rect2(426, 0, 130, 27))

	for id in Atividades.ids():
		if str(Atividades.situacao(Game.state, id)["estado"]) == "disponivel":
			_selecionado = id
			break

	Game.tempo_mudou.connect(_ao_tick)
	Game.evento.connect(_ao_evento)
	Game.controle_temporal_mudou.connect(_ao_controle)
	animacao_solicitada.connect(_ao_animar)
	_mostrar()
	if not Settings.reduzir_movimento:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func primeiro_foco() -> Control:
	return _abas.get_tab_bar() if _abas else null


func voltar() -> bool:
	if _modal != null:
		_fechar_modal()
		return true
	return false


func _ao_voltar() -> void:
	if voltar():
		return
	if celular:
		celular.fechar_painel()


func _ao_trocar_aba(indice: int) -> void:
	_fechar_modal(false)
	_rolagem = _rolagens[indice]
	_confirmar_aposentar = false
	_frase_padrao()
	atualizar_cabecalho_proprio()
	_configurar_foco()


func atualizar_cabecalho_proprio() -> void:
	if _subtitulo == null or Game.state == null:
		return
	var indice := _abas.current_tab if _abas else 0
	var r := Saude.resumo(Game.state)
	var texto := str(r["estado"])
	var tipo := "beneficio"
	if str(r["nivel"]) == "critico":
		tipo = "negativo"
	elif str(r["nivel"]) == "alerta":
		tipo = "selecionado"
	if indice == 1:
		texto = _x("sub_autocuidado")
		tipo = "normal"
	elif indice == 2:
		texto = _x("sub_pet")
		tipo = "normal"
	_subtitulo.text = texto
	_subtitulo.theme_type_variation = "Saude_" + tipo


func mostrar_aviso(texto: String) -> void:
	if _status == null:
		return
	_status.text = texto
	_status.tooltip_text = texto
	_aviso_marca += 1
	var versao_aviso := _aviso_marca
	# Mensagens longas ficam também na área rolável, sem cobrir o rodapé.
	if _abas and _abas.current_tab >= 0 and texto.length() > 78:
		var lista := _listas[_abas.current_tab]
		var anterior := lista.get_node_or_null("AvisoSaude")
		if anterior:
			lista.remove_child(anterior)
			anterior.queue_free()
		var aviso := _paragrafo(texto, "SaudeP_selecionado", "AvisoSaude")
		lista.add_child(aviso)
		lista.move_child(aviso, 0)
		_rolagens[_abas.current_tab].scroll_vertical = 0
		_status.text = _x("recusada") if texto != "" else ""
	get_tree().create_timer(Celular.TEMPO_AVISO + 1.5).timeout.connect(func() -> void:
		if is_inside_tree() and versao_aviso == _aviso_marca:
			_frase_padrao())


func _frase_padrao() -> void:
	if _status == null or _abas == null:
		return
	_aviso_marca += 1
	_status.text = str(_t["frases"][clampi(_abas.current_tab, 0, 2)])
	_status.tooltip_text = ""


func _bloqueio() -> String:
	return "O jogo está pausado." if Game.acao_bloqueada_pela_pausa() else ""


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_pressionado = (event as InputEventMouseButton).pressed
	elif event is InputEventScreenTouch:
		_pressionado = (event as InputEventScreenTouch).pressed
	if not _pressionado and _pendente:
		_aplicar_pendente.call_deferred()


func _aplicar_pendente() -> void:
	if is_inside_tree() and _pendente and not _pressionado:
		_pendente = false
		_sincronizar()


func _ao_tick(_s: GameState) -> void:
	_solicitar()


func _ao_evento(_nome: String) -> void:
	_solicitar()


func _ao_controle() -> void:
	_solicitar()


func _solicitar() -> void:
	if is_queued_for_deletion() or not is_inside_tree() or Game.state == null:
		return
	if _pressionado:
		_pendente = true
		return
	_pendente = true
	_aplicar_pendente.call_deferred()


func _calcular_assinatura() -> String:
	var s := Game.state
	var situacoes: Array = []
	for id in Atividades.ids() + ["alimentar", "agua", "brincar", "petisco"]:
		situacoes.append(Atividades.situacao(s, str(id), _bloqueio()))
	return str([s.get_instance_id(), s.dia, s.energia, s.humor, s.estresse, s.pet, s.progressao,
		s.stacks, s.saude, s.origem, s.saldo, s.aluguel, s.moeda, s.fim_de_jogo,
		Saude.resumo(s), situacoes, Consequencias.pode_aposentar(s)])


func _sincronizar() -> void:
	if Game.state == null:
		return
	if _calcular_assinatura() != _assinatura:
		_mostrar()


func _mostrar() -> void:
	if _listas.is_empty() or Game.state == null:
		return
	var foco := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var foco_nome := ""
	if foco and is_ancestor_of(foco):
		foco_nome = str(foco.name)
	var posicoes: Array[int] = []
	for i in _listas.size():
		posicoes.append(_rolagens[i].scroll_vertical)
		for filho in _listas[i].get_children():
			_listas[i].remove_child(filho)
			filho.queue_free()
	_compositor = null
	_montar_saude(_listas[0])
	_montar_autocuidado(_listas[1])
	_montar_pet(_listas[2])
	_assinatura = _calcular_assinatura()
	if _status.text.is_empty():
		_frase_padrao()
	atualizar_cabecalho_proprio()
	_configurar_foco()
	_restaurar.call_deferred(posicoes, foco_nome)


func _restaurar(posicoes: Array[int], foco_nome: String) -> void:
	if not is_inside_tree():
		return
	if not foco_nome.is_empty() and _modal == null:
		var atual := get_viewport().gui_get_focus_owner()
		if atual == null or not is_instance_valid(atual) or not atual.is_inside_tree():
			var alvo := _abas.get_current_tab_control().find_child(foco_nome, true, false) as Control
			if alvo and alvo.is_visible_in_tree() and alvo.focus_mode != Control.FOCUS_NONE:
				alvo.grab_focus()
	for i in mini(posicoes.size(), _rolagens.size()):
		_rolagens[i].scroll_vertical = posicoes[i]


# ---------- Saúde ----------

func _montar_saude(lista: VBoxContainer) -> void:
	var s := Game.state
	var r := Saude.resumo(s)
	var cores := {"energia": "beneficio", "humor": "informacao", "estresse": "negativo"}
	var icones := {
		"energia": "res://assets/art/ui/evolucao_v1/icones/energia.png",
		"humor": "res://assets/art/ui/evolucao_v1/icones/humor.png",
		"estresse": "res://assets/art/ui/evolucao_v1/icones/qa.png",
	}
	for chave in ["energia", "humor", "estresse"]:
		var cartao := _cartao("SaudeCartao", "Indicador_" + str(chave))
		cartao.custom_minimum_size.y = 27
		lista.add_child(cartao)
		var linha := _h(8)
		cartao.add_child(linha)
		linha.add_child(_icone_caminho(str(icones[chave]), Vector2(21, 21)))
		var nome := _rotulo(_x("dev") % _x(chave), "SaudeTexto")
		nome.custom_minimum_size.x = 151
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		linha.add_child(nome)
		linha.add_child(_barra(float(r[chave]), 100.0, str(cores[chave]), "Barra_" + str(chave)))
		var tipo := str(cores[chave])
		if chave == "energia":
			tipo = "selecionado"
		elif chave == "humor":
			tipo = "beneficio"
		var valor := _rotulo("%d%%" % int(r[chave]), "SaudeG_" + tipo, "Valor_" + str(chave))
		valor.custom_minimum_size.x = 48
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		valor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		linha.add_child(valor)

	var alertas: Array = r["alertas"]
	for i in alertas.size():
		lista.add_child(_paragrafo(str(alertas[i]), "SaudeP_negativo", "Alerta%d" % i))

	var inferior := _h(8)
	inferior.name = "ResumoSaude"
	if alertas.is_empty():
		inferior.custom_minimum_size.y = 118
	lista.add_child(inferior)
	var bonus_card := _cartao("SaudeCartao", "BonusAtivos")
	bonus_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bonus_card.size_flags_stretch_ratio = 0.85
	inferior.add_child(bonus_card)
	var bc := _v(3)
	bonus_card.add_child(bc)
	bc.add_child(_rotulo(_x("bonus"), "SaudeSecao"))
	var ativos := Bonus.ativos(s)
	if ativos.is_empty():
		bc.add_child(_paragrafo(_x("sem_bonus"), "SaudeP_secundario"))
	for b in ativos:
		var linha_b := _h(7)
		linha_b.name = "Bonus_" + str(b["id"])
		bc.add_child(linha_b)
		var textos := _v(0)
		textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if str(b["id"]) == "pet":
			var p := NecessidadesPet.resumo(s)
			var retrato := _icone(CatalogoPets.icone(str(p.get("raca_id", ""))), Vector2(62, 62))
			retrato.name = "RetratoBonusPet"
			linha_b.add_child(retrato)
			linha_b.add_child(_separador())
			for item in _efeitos_bonus(b, false):
				textos.add_child(_paragrafo(str(item[0]), "Saude_" + str(item[1])))
		else:
			textos.add_child(_paragrafo("%s · %s" % [str(b["nome"]), _x(str(b["tipo"]))], "SaudeP_normal"))
			textos.add_child(_paragrafo(str(b.get("descricao", "")), "SaudeP_beneficio"))
		linha_b.add_child(textos)

	var hard_card := _cartao("SaudeCartao", "HardSkills")
	hard_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hard_card.size_flags_stretch_ratio = 1.15
	inferior.add_child(hard_card)
	var hc := _v(2)
	hard_card.add_child(hc)
	hc.add_child(_rotulo(_x("hard"), "SaudeSecao"))
	var skills := Saude.hard_skills(s)
	if skills.is_empty():
		hc.add_child(_paragrafo(_x("sem_hard"), "SaudeP_secundario"))
	for skill in skills:
		var linha_h := _h(5)
		linha_h.name = "Skill_" + str(skill["id"])
		hc.add_child(linha_h)
		linha_h.add_child(_icone_caminho("res://assets/art/ui/expediente_v4/icones/codigo.png", Vector2(16, 16), Paleta.VERDE))
		var nome_h := _rotulo(str(skill["nome"]), "SaudeTexto")
		nome_h.custom_minimum_size.x = 76
		linha_h.add_child(nome_h)
		var barra_h := _barra(float(skill["valor"]), float(skill["maximo"]), "selecionado", "BarraSkill_" + str(skill["id"]))
		barra_h.custom_minimum_size.y = 10
		linha_h.add_child(barra_h)
		var valor_h := _rotulo("%d/%d" % [int(skill["valor"]), int(skill["maximo"])], "Saude_selecionado", "ValorSkill_" + str(skill["id"]))
		valor_h.custom_minimum_size.x = 48
		valor_h.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		linha_h.add_child(valor_h)

	lista.add_child(_paragrafo(_x("estado") % str(r["estado"]), "Saude_" + ("negativo" if str(r["nivel"]) == "critico" else ("selecionado" if str(r["nivel"]) == "alerta" else "beneficio")), "EstadoSaude"))
	if str(r["nivel"]) != "ok":
		lista.add_child(_paragrafo(str(r["risco"]), "SaudeP_secundario"))
	lista.add_child(_paragrafo(_x("limite_fim") % Consequencias.DIAS_LIMITE_SAUDE, "SaudeP_secundario"))
	var relato := str(s.saude.get("ultimo_relato", ""))
	if not relato.is_empty():
		lista.add_child(_paragrafo(relato, "SaudeP_informacao", "UltimoRelato"))
	var stacks := Saude.stacks(s)
	if not stacks.is_empty():
		var partes: Array[String] = []
		for st in stacks:
			partes.append(_x("stack") % [str(st["nome"]), int(st["valor"])])
		lista.add_child(_paragrafo(_x("stacks") + ": " + " · ".join(partes), "SaudeP_secundario", "StacksAnteriores"))
	var meta := Consequencias.meta_aposentadoria(s)
	var divida := Consequencias.dividas_restantes(s) > 0 or not Consequencias.contas_vencidas(s).is_empty()
	lista.add_child(_paragrafo(_x("meta") % [Finance.formatar_curto(s.saldo, s.moeda), Finance.formatar_curto(meta, s.moeda), _x("dividas") if divida else ""], "SaudeP_secundario"))
	if Consequencias.pode_aposentar(s):
		var aposentar := _botao("Aposentar", _x("confirmar_aposentar") if _confirmar_aposentar else _x("aposentar"), "SaudePrincipal", _ao_aposentar)
		aposentar.custom_minimum_size.y = 28
		lista.add_child(aposentar)


func _efeitos_bonus(b: Dictionary, curto: bool) -> Array:
	var lista: Array = []
	if b.is_empty():
		return lista
	var sufixo := "_curto" if curto else ""
	if int(b["humor"]) != 0:
		lista.append([_x("bonus_humor" + sufixo) % int(b["humor"]), "beneficio"])
	if int(b["estresse"]) != 0:
		lista.append([_x("bonus_estresse" + sufixo) % absi(int(b["estresse"])), "beneficio"])
	if int(b["energia"]) != 0:
		lista.append([_x("bonus_energia" + sufixo) % absi(int(b["energia"])), "negativo"])
	return lista


# ---------- Autocuidado ----------

func _montar_autocuidado(lista: VBoxContainer) -> void:
	var grade := GridContainer.new()
	grade.name = "GradeAtividades"
	grade.columns = 2
	grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 6)
	lista.add_child(grade)
	var ids := Atividades.ids()
	for i in mini(4, ids.size()):
		grade.add_child(_cartao_atividade(ids[i]))
	if ids.size() > 4:
		# Deixa as quatro atividades principais completas na primeira tela.
		var separacao := Control.new()
		separacao.name = "EspacoOutras"
		separacao.custom_minimum_size.y = 5
		separacao.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lista.add_child(separacao)
		var alternar := _botao("AlternarOutras", (_x("ocultar") if _expandido else _x("mais")), "SaudeBotao", _alternar_outras)
		alternar.custom_minimum_size.y = 25
		lista.add_child(alternar)
		if _expandido:
			var outras := GridContainer.new()
			outras.name = "OutrasAtividades"
			outras.columns = 2
			outras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			outras.add_theme_constant_override("h_separation", 8)
			outras.add_theme_constant_override("v_separation", 6)
			lista.add_child(outras)
			for i in range(4, ids.size()):
				outras.add_child(_cartao_atividade(ids[i]))
	lista.add_child(_paragrafo(_x("limite"), "SaudeP_secundario"))


func _alternar_outras() -> void:
	_expandido = not _expandido
	_mostrar.call_deferred()


func _cartao_atividade(id: String) -> PanelContainer:
	var s := Game.state
	var d := Atividades.obter(s, id)
	var sit := Atividades.situacao(s, id, _bloqueio())
	var estado := str(sit["estado"])
	var selecionado := _selecionado == id
	var variacao := "SaudeCartao"
	if estado == "concluido":
		variacao = "SaudeCartaoConcluido"
	elif estado == "indisponivel":
		variacao = "SaudeCartaoIndisponivel"
	if selecionado and estado != "concluido":
		variacao = "SaudeCartaoSelecionado"
	var cartao := _cartao(variacao, "Cartao_" + id)
	cartao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cartao.custom_minimum_size.y = 96
	cartao.mouse_filter = Control.MOUSE_FILTER_PASS
	cartao.set_meta("estado", estado)
	cartao.set_meta("selecionado", selecionado)
	cartao.gui_input.connect(_entrada_cartao.bind(id))

	var col := _v(2)
	cartao.add_child(col)
	var topo := _h(6)
	topo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(topo)
	var textura: Texture2D = null
	if id in ["passeio_pet", "pet"] and not s.pet.is_empty():
		textura = CatalogoPets.icone(str(s.pet.get("raca", "")))
	if textura == null:
		textura = _textura(d)
	var icone := _icone(textura, Vector2(44, 42))
	icone.name = "Icone_" + id
	topo.add_child(icone)
	topo.add_child(_separador())

	var info := _v(1)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(info)
	var cabeca := _h(4)
	info.add_child(cabeca)
	var nome := _paragrafo(str(d["nome"]), "SaudeTexto", "Nome_" + id)
	cabeca.add_child(nome)
	var rotulo_estado := estado
	if selecionado and estado == "disponivel":
		rotulo_estado = "selecionado"
	var tipo_estado := "secundario"
	match rotulo_estado:
		"disponivel", "concluido":
			tipo_estado = "beneficio"
		"selecionado":
			tipo_estado = "selecionado"
	var st := _rotulo(str(_t["estados"][rotulo_estado]), "SaudeP_" + tipo_estado, "Estado_" + id)
	st.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cabeca.add_child(st)

	var detalhe := ""
	if bool(d["aprovada"]):
		detalhe = _x("tempo_custo") % [int(d["minutos"]), _preco(int(d["custo"]))]
	else:
		detalhe = _x("pendente")
	info.add_child(_paragrafo(detalhe, "SaudeP_secundario", "Detalhe_" + id))
	var efeitos := HFlowContainer.new()
	efeitos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	efeitos.add_theme_constant_override("h_separation", 4)
	efeitos.add_theme_constant_override("v_separation", 2)
	info.add_child(efeitos)
	for e in d["efeitos"]:
		var selo := PanelContainer.new()
		selo.theme_type_variation = "SaudeSelo_" + str(e[1])
		selo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		selo.add_child(_rotulo(str(e[0]), "SaudeP_" + str(e[1])))
		efeitos.add_child(selo)

	if estado == "indisponivel" and (bool(d["aprovada"]) or (bool(d["exige_pet"]) and s.pet.is_empty())):
		info.add_child(_paragrafo(str(sit["motivo"]), "SaudeP_negativo", "Motivo_" + id))

	var base := _h(0)
	col.add_child(base)
	var espaco := Control.new()
	espaco.custom_minimum_size.x = 36
	espaco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.add_child(espaco)
	var texto_botao := _x("iniciar") if selecionado and estado == "disponivel" else _x("ver")
	var var_botao := "SaudePrincipal" if selecionado and estado == "disponivel" else "SaudeBotao"
	if estado == "concluido":
		texto_botao = str(_t["estados"]["concluido"])
		var_botao = "SaudeConcluido"
	var botao := _botao("Acao_" + id, texto_botao, var_botao, _abrir_atividade.bind(id))
	botao.custom_minimum_size.y = 23
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.disabled = estado == "concluido"
	botao.accessibility_name = "%s · %s" % [str(d["nome"]), str(_t["estados"][rotulo_estado])]
	botao.tooltip_text = str(sit["motivo"])
	base.add_child(botao)
	return cartao


func _entrada_cartao(event: InputEvent, id: String) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var clicou := false
	if event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		clicou = m.button_index == MOUSE_BUTTON_LEFT and not m.pressed
	elif event is InputEventScreenTouch:
		var toque := event as InputEventScreenTouch
		clicou = not toque.pressed and not toque.canceled
	if clicou:
		_selecionado = id
		_mostrar.call_deferred()


# ---------- Pet ----------

func _montar_pet(lista: VBoxContainer) -> void:
	var s := Game.state
	if s.pet.is_empty():
		var vazio := _cartao("SaudeCartao", "SemPet")
		vazio.custom_minimum_size.y = 190
		lista.add_child(vazio)
		var centro := CenterContainer.new()
		centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vazio.add_child(centro)
		var col := _v(5)
		centro.add_child(col)
		col.add_child(_icone_caminho("res://assets/art/ui/novo_jogo_v2/props/sem_pet.png", Vector2(150, 90)))
		for par in [["sem_pet", "SaudeSecao"], ["sem_pet_detalhe", "SaudeP_secundario"], ["sem_pet_bonus", "SaudeP_secundario"]]:
			var l := _rotulo(_x(str(par[0])), str(par[1]))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(l)
		return

	var p := NecessidadesPet.resumo(s)
	var linha := _h(8)
	linha.name = "ConteudoPet"
	linha.custom_minimum_size.y = 208
	lista.add_child(linha)

	var perfil := _cartao("SaudeCartao", "PerfilPet")
	perfil.custom_minimum_size.x = 150
	perfil.size_flags_vertical = Control.SIZE_EXPAND_FILL
	linha.add_child(perfil)
	var pc := _v(0)
	pc.alignment = BoxContainer.ALIGNMENT_CENTER
	perfil.add_child(pc)

	var palco := Control.new()
	palco.name = "PalcoPet"
	palco.custom_minimum_size = Vector2(128, 78)
	palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palco.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pc.add_child(palco)
	_compositor = CompositorPet.new()
	_compositor.name = "CompositorPet"
	palco.add_child(_compositor)
	var tipo := str(p["tipo"])
	var raca := str(p["raca_id"])
	_compositor.definir(raca, tipo)
	_compositor.definir_olhando_direita(true)
	# Mantém o sprite em 1:1 e remove do layout somente a margem transparente.
	var altura_pet := 78.0
	var sprite := CatalogoPets.sprite(raca)
	if sprite != null:
		var imagem := sprite.get_image()
		if imagem != null and not imagem.is_compressed():
			var usado := imagem.get_used_rect()
			if usado.size.y > 0:
				altura_pet = clampf(float(108 - usado.position.y), 56.0, 108.0)
	palco.custom_minimum_size.y = altura_pet
	_compositor.position = Vector2(0, altura_pet - 106.0)

	var nome := str(p["nome"])
	if nome.is_empty():
		nome = str(p["raca"])
	var nome_l := _paragrafo(nome, "SaudeSecao", "NomePet")
	nome_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(nome_l)
	var partes: Array[String] = []
	if not str(p["especie"]).is_empty():
		partes.append(str(p["especie"]))
	if not str(p["raca"]).is_empty():
		partes.append(str(p["raca"]))
	var especie := _paragrafo(" · ".join(partes), "SaudeP_secundario", "EspeciePet")
	especie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(especie)
	var bonus := Bonus.do_pet(s)
	if not bonus.is_empty():
		var titulo_b := _rotulo(_x("bonus_diarios"), "SaudeTexto")
		titulo_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pc.add_child(titulo_b)
		for e in _efeitos_bonus(bonus, true):
			var l := _paragrafo(str(e[0]), "SaudeP_" + str(e[1]))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			pc.add_child(l)

	var direita := _v(5)
	direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(direita)
	var necessidades := _cartao("SaudeCartao", "NecessidadesPet")
	direita.add_child(necessidades)
	var nc := _v(1)
	necessidades.add_child(nc)
	var cab_n := _h(6)
	nc.add_child(cab_n)
	var titulo_n := _rotulo(_x("necessidades"), "SaudeSecao")
	titulo_n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab_n.add_child(titulo_n)
	cab_n.add_child(_rotulo(_x("menor"), "SaudeP_secundario"))
	var valores: Dictionary = p["necessidades"]
	var definicoes := [
		["fome", "fome", "selecionado", "res://assets/art/ui/novo_jogo_v2/icones/fome.png"],
		["sede", "sede", "informacao", "res://assets/art/ui/novo_jogo_v2/icones/sede.png"],
		["estresse", "estresse", "negativo", "res://assets/art/ui/evolucao_v1/icones/qa.png"],
	]
	for d in definicoes:
		var chave := str(d[0])
		var nl := _h(6)
		nl.name = "Necessidade_" + chave
		nl.custom_minimum_size.y = 20
		nc.add_child(nl)
		nl.add_child(_icone_caminho(str(d[3]), Vector2(19, 19)))
		var rot := _rotulo(_x(str(d[1])), "SaudeTexto")
		rot.custom_minimum_size.x = 62
		nl.add_child(rot)
		if valores.has(chave):
			var v := float(valores[chave])
			var b := _barra(v, 100.0, str(d[2]), "BarraPet_" + chave)
			b.custom_minimum_size.y = 11
			nl.add_child(b)
			var vl := _rotulo("%d%%" % roundi(v), "Saude_" + str(d[2]), "ValorPet_" + chave)
			vl.custom_minimum_size.x = 43
			vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			nl.add_child(vl)
		else:
			var ausente := _x("estresse_pendente")
			if chave == "sede" and tipo == "peixe":
				ausente = _x("nao_aplica")
			elif chave != "estresse":
				ausente = _x("sem_dado")
			var al := _rotulo(ausente, "SaudeP_secundario", "ValorPet_" + chave)
			al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			al.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			nl.add_child(al)

	var grade := GridContainer.new()
	grade.name = "AcoesPet"
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 6)
	grade.add_theme_constant_override("v_separation", 5)
	direita.add_child(grade)
	for id in ["alimentar", "agua", "brincar", "petisco"]:
		grade.add_child(_botao_pet(id))

	var compartilhadas := _h(6)
	direita.add_child(compartilhadas)
	compartilhadas.add_child(_botao_pet(Atividades.PASSEIO_PET))
	var cuidado := _botao_pet("pet")
	compartilhadas.add_child(cuidado)

	lista.add_child(_paragrafo(_x("estresse_info"), "SaudeP_secundario", "InfoEstressePet"))
	var outras: Array[String] = []
	if valores.has("atencao"):
		outras.append(_x("atencao") % roundi(float(valores["atencao"])))
	if valores.has("cansaco"):
		outras.append(_x("cansaco") % roundi(float(valores["cansaco"])))
	if not outras.is_empty():
		lista.add_child(_paragrafo(" · ".join(outras), "SaudeP_informacao", "OutrasNecessidadesPet"))
	var inv := Inventario.consultar(s, "alimentar")
	lista.add_child(_paragrafo(_x("inventario") % str(inv["motivo"]), "SaudeP_secundario", "InfoMochila"))


func _botao_pet(id: String) -> Button:
	var s := Game.state
	var d := Atividades.obter(s, id)
	var sit := Atividades.situacao(s, id, _bloqueio())
	var disponivel := str(sit["estado"]) == "disponivel"
	var texto := str(d["nome"]) + " >"
	if id == Atividades.PASSEIO_PET:
		texto = _x("pet_compartilhado")
	elif id == "pet":
		texto = _x("cuidado_existente") % str(d["nome"])
		if str(sit["estado"]) == "concluido":
			texto = _x("cuidado_feito")
	var b := _botao("Pet_" + id, texto, "SaudePrincipal" if disponivel else "SaudeBotao", _abrir_atividade.bind(id))
	b.custom_minimum_size.y = 25
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.icon = _textura(d)
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width", 19)
	b.tooltip_text = str(sit["motivo"])
	b.set_meta("estado", str(sit["estado"]))
	# O botão abre os detalhes mesmo quando a ação está bloqueada; a execução continua impedida.
	if str(sit["estado"]) == "concluido":
		b.disabled = true
		b.theme_type_variation = "SaudeConcluido"
	return b


# ---------- Confirmação ----------

func _abrir_atividade(id: String) -> void:
	if _modal != null:
		return
	var s := Game.state
	if s.pet.is_empty() and Atividades.exige_pet(id) and _abas.current_tab == 2:
		return
	_selecionado = id
	_confirmacao = Consumo.previa(s, id, _bloqueio())
	if _confirmacao.is_empty():
		return
	_mostrar()
	_montar_modal()


func _montar_modal() -> void:
	var d := _confirmacao
	_modal = Control.new()
	_modal.name = "ConfirmacaoSaude"
	_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal.z_index = 20
	_por(self, _modal, Rect2(14, 47, 556, 237))
	var fundo := PanelContainer.new()
	fundo.name = "PainelConfirmacao"
	fundo.theme_type_variation = "SaudeModal"
	_por(_modal, fundo, Rect2(24, 0, 508, 237))
	var col := _v(5)
	fundo.add_child(col)
	var disponivel := str(d["estado"]) == "disponivel"
	col.add_child(_paragrafo((_x("confirmar_titulo") if disponivel else _x("detalhe_titulo")) % str(d["nome"]), "SaudeSecao", "TituloConfirmacao"))

	var scroll := ScrollContainer.new()
	scroll.name = "RolagemConfirmacao"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	col.add_child(scroll)
	var conteudo := _v(2)
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(conteudo)

	if bool(d["aprovada"]):
		var fim := mini(Game.state.minuto + int(d["minutos"]), GameClock.FIM_DIA)
		conteudo.add_child(_paragrafo("%s    %s" % [_x("tempo") % [int(d["minutos"]), GameClock.formatar_hora(fim)], _x("custo") % _preco(int(d["custo"]))], "Saude_selecionado", "CustoConfirmacao"))
		for item in d["indicadores"]:
			var delta := int(item["delta"])
			var texto := ""
			var tipo := "secundario"
			if delta == 0:
				texto = _x("sem_impacto") % [str(item["nome"]), int(item["antes"])]
			else:
				texto = _x("impacto") % [str(item["nome"]), int(item["antes"]), int(item["depois"]), "%s%d" % ["+" if delta > 0 else "−", absi(delta)]]
				var bom := delta < 0 if str(item["chave"]) == "estresse" else delta > 0
				tipo = "beneficio" if bom else "negativo"
			conteudo.add_child(_paragrafo(texto, "Saude_" + tipo))
		for aviso in d["avisos"]:
			conteudo.add_child(_paragrafo(str(aviso), "SaudeP_informacao"))
	else:
		conteudo.add_child(_paragrafo(str(d.get("descricao", "")), "SaudeTexto"))
		for e in d["efeitos"]:
			conteudo.add_child(_paragrafo(str(e[0]), "Saude_" + str(e[1])))

	if not disponivel:
		conteudo.add_child(_paragrafo(str(d["motivo"]), "Saude_negativo", "MotivoConfirmacao"))

	var botoes := _h(8)
	botoes.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(botoes)
	var cancelar := _botao("CancelarSaude", _x("cancelar") if disponivel else _x("voltar_lista"), "SaudeBotao", _fechar_modal)
	cancelar.custom_minimum_size = Vector2(120, 28)
	botoes.add_child(cancelar)
	if bool(d["aprovada"]):
		var ok := _botao("ConfirmarSaude", _x("confirmar"), "SaudePrincipal", _confirmar)
		ok.custom_minimum_size = Vector2(170, 28)
		ok.disabled = not disponivel
		botoes.add_child(ok)
		cancelar.focus_next = cancelar.get_path_to(ok if disponivel else cancelar)
		cancelar.focus_previous = cancelar.focus_next
		cancelar.focus_neighbor_right = cancelar.get_path_to(ok)
		ok.focus_next = ok.get_path_to(cancelar)
		ok.focus_previous = ok.focus_next
		ok.focus_neighbor_left = ok.get_path_to(cancelar)
	_abas.visible = false
	cancelar.grab_focus()


func _fechar_modal(restaurar_foco := true) -> void:
	if not _confirmacao.is_empty():
		_confirmacao["usada"] = true
	_confirmacao = {}
	if _modal != null:
		remove_child(_modal)
		_modal.queue_free()
		_modal = null
	if _abas:
		_abas.visible = true
	if restaurar_foco and _abas and is_inside_tree():
		var pagina := _abas.get_current_tab_control()
		var prefixo := "Pet_" if _abas.current_tab == 2 else "Acao_"
		var alvo := pagina.find_child(prefixo + _selecionado, true, false) as Control
		if alvo and alvo.is_visible_in_tree() and not (alvo is Button and (alvo as Button).disabled):
			alvo.grab_focus()
		else:
			_abas.get_tab_bar().grab_focus()


func _confirmar() -> void:
	if _modal == null or _confirmacao.is_empty():
		return
	var pedido := _confirmacao
	_confirmacao = {}
	var id := str(pedido.get("id", ""))
	if not str(Atividades.VISUAL.get(id, {}).get("cutscene", "")).is_empty():
		_iniciar_cutscene(pedido)
		return
	var motivo: String = Game.confirmar_cuidado_saude(pedido)
	_fechar_modal(false)
	_mostrar()
	if motivo.is_empty():
		animacao_solicitada.emit(id, str(pedido.get("animacao", "")), bool(pedido.get("exige_pet", false)))
		var frases: Dictionary = _t["frases_conclusao"]
		mostrar_aviso(str(frases.get(id, _x("concluida") % str(pedido.get("nome", id)))))
	else:
		mostrar_aviso(motivo)
	var pagina := _abas.get_current_tab_control()
	if pagina:
		_abas.get_tab_bar().grab_focus()


# ---------- Cutscene de autocuidado (Academia V1) ----------

## Valida pela mesma regra da confirmação (sem consumi-la). Recusada: fica na tela, sem efeito.
## Válida: abre a cena e só aplica a atividade ao concluir, uma vez.
func _iniciar_cutscene(pedido: Dictionary) -> void:
	if cutscene_em_andamento():
		return
	var motivo: String = Game.validar_cuidado_saude(pedido)
	_fechar_modal(false)
	if not motivo.is_empty() or celular == null:
		_mostrar()
		mostrar_aviso(motivo if not motivo.is_empty() else "A atividade não está disponível agora.")
		return
	var cena := CutsceneAutocuidado.new()
	cena.configurar(CutsceneAcademia.montar(Game.state))
	_cena_autocuidado = cena
	cena.concluida.connect(_ao_concluir_cutscene.bind(pedido, cena), CONNECT_ONE_SHOT)
	cena.cancelada.connect(_ao_cancelar_cutscene.bind(cena), CONNECT_ONE_SHOT)
	Game.cutscene_iniciar()
	celular.mostrar_cutscene(cena)
	cena.iniciar(Settings.reduzir_movimento)


func cutscene_em_andamento() -> bool:
	return is_instance_valid(_cena_autocuidado)


func _ao_concluir_cutscene(pedido: Dictionary, cena: CutsceneAutocuidado) -> void:
	Game.cutscene_finalizar()
	var s := Game.state
	var antes := {"energia": s.energia, "humor": s.humor, "estresse": s.estresse, "saldo": s.saldo}
	var motivo: String = Game.confirmar_cuidado_saude(pedido)
	_encerrar_cena(cena)
	_mostrar()
	if motivo.is_empty():
		mostrar_aviso(texto_variacoes(antes, Game.state, int(s.dia * 1440 + s.minuto)))
	else:
		mostrar_aviso(motivo)


func _ao_cancelar_cutscene(cena: CutsceneAutocuidado) -> void:
	if _saindo:
		return
	Game.cutscene_finalizar()
	_encerrar_cena(cena)
	_mostrar()


func _encerrar_cena(cena: CutsceneAutocuidado) -> void:
	_cena_autocuidado = null
	if is_instance_valid(cena) and cena.get_parent():
		cena.get_parent().remove_child(cena)
		cena.queue_free()


## Variações reais (depois − antes) e uma frase curta, cabendo na linha de status.
static func texto_variacoes(antes: Dictionary, depois: GameState, semente: int) -> String:
	var partes: Array[String] = []
	for par in [["energia", "Energia"], ["humor", "Humor"], ["estresse", "Estresse"]]:
		var d := int(depois.get(par[0])) - int(antes[par[0]])
		if d != 0:
			partes.append("%s %+d" % [par[1], d])
	var gasto := int(antes["saldo"]) - depois.saldo
	if gasto > 0:
		partes.append("-" + Finance.formatar_moeda(gasto, depois.moeda))
	var texto := "Treino concluído: " + " · ".join(partes) + "."
	var frase := CutsceneAcademia.frase(semente)
	return texto + " " + frase if (texto + " " + frase).length() <= 78 else texto


## Se o app sair da árvore no meio da cena, nada é aplicado e o relógio volta.
var _saindo := false


func _exit_tree() -> void:
	_saindo = true
	if is_instance_valid(_cena_autocuidado):
		var cena := _cena_autocuidado
		_cena_autocuidado = null
		Game.cutscene_finalizar()
		cena.cancelar()
		if cena.get_parent():
			cena.get_parent().remove_child(cena)
		cena.queue_free()


func _ao_animar(_atividade: String, animacao: String, envolve_pet: bool) -> void:
	if envolve_pet and _compositor != null and is_instance_valid(_compositor):
		var tipo := str(Game.state.pet.get("tipo", ""))
		var acao := CatalogoPets.acao_cuidado(tipo) if animacao == "carinho" else animacao
		if CatalogoPets.acao_permitida(tipo, acao):
			_compositor.tocar(acao)


func _ao_aposentar() -> void:
	if not _confirmar_aposentar:
		_confirmar_aposentar = true
		_mostrar.call_deferred()
		mostrar_aviso(_x("aviso_aposentar"))
		return
	_confirmar_aposentar = false
	Game.aposentar()


# ---------- Componentes ----------

func _configurar_foco() -> void:
	if _abas == null:
		return
	var barra := _abas.get_tab_bar()
	for i in _listas.size():
		var cadeia: Array[Control] = [barra]
		for b in _listas[i].find_children("*", "Button", true, false):
			var botao := b as Button
			if not botao.disabled:
				cadeia.append(botao)
		cadeia.append(_voltar)
		cadeia.append(_fechar)
		for j in range(1, cadeia.size()):
			var atual := cadeia[j]
			atual.focus_next = atual.get_path_to(cadeia[(j + 1) % cadeia.size()])
			atual.focus_previous = atual.get_path_to(cadeia[j - 1])
	var atual_lista := _listas[clampi(_abas.current_tab, 0, 2)]
	var primeiro: Control = _voltar
	for b in atual_lista.find_children("*", "Button", true, false):
		if not (b as Button).disabled:
			primeiro = b as Control
			break
	barra.focus_next = barra.get_path_to(primeiro)
	barra.focus_previous = barra.get_path_to(_fechar)


func _x(chave: String) -> String:
	return str(_t.get(chave, chave))


func _preco(custo: int) -> String:
	return _x("gratis") if custo == 0 else Finance.formatar_curto(custo, Game.state.moeda)


func _por(pai: Control, no: Control, r: Rect2) -> void:
	pai.add_child(no)
	no.position = r.position
	no.size = r.size


func _linha(pai: Control, y: float, nome: String) -> void:
	var l := ColorRect.new()
	l.name = nome
	l.color = TemaCelularV4.LILAS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por(pai, l, Rect2(14, y, 556, 1))


func _rotulo(texto: String, variacao: String, nome := "") -> Label:
	var l := Label.new()
	if not nome.is_empty():
		l.name = nome
	l.theme_type_variation = variacao
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _paragrafo(texto: String, variacao: String, nome := "") -> Label:
	var l := _rotulo(texto, variacao, nome)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _botao(nome: String, texto: String, variacao: String, acao: Callable) -> Button:
	var b := Button.new()
	b.name = nome
	b.text = texto
	b.theme_type_variation = variacao
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(acao)
	return b


func _cartao(variacao: String, nome: String) -> PanelContainer:
	var c := PanelContainer.new()
	c.name = nome
	c.theme_type_variation = variacao
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	return c


func _h(separacao: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separacao)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


func _v(separacao: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separacao)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


func _separador() -> ColorRect:
	var s := ColorRect.new()
	s.color = TemaCelularV4.LILAS.darkened(0.35)
	s.custom_minimum_size = Vector2(1, 0)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _barra(valor: float, maximo: float, tipo: String, nome: String) -> ProgressBar:
	var b := BarraSaude.new()
	b.name = nome
	b.cor = Tema.cor(tipo)
	b.min_value = 0
	b.max_value = maximo
	b.value = clampf(valor, 0.0, maximo)
	b.show_percentage = false
	b.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("fill", StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(30, 13)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _textura(d: Dictionary) -> Texture2D:
	var caminho := str(d.get("icone", ""))
	if caminho.is_empty() or not ResourceLoader.exists(caminho):
		return null
	var t: Texture2D = load(caminho)
	var regiao: Array = d.get("regiao", [])
	if t != null and regiao.size() == 4:
		var atlas := AtlasTexture.new()
		atlas.atlas = t
		atlas.region = Rect2(float(regiao[0]), float(regiao[1]), float(regiao[2]), float(regiao[3]))
		return atlas
	return t


func _icone_caminho(caminho: String, tamanho: Vector2, tinta := Color.WHITE) -> TextureRect:
	var t: Texture2D = load(caminho) if ResourceLoader.exists(caminho) else null
	var r := _icone(t, tamanho)
	r.modulate = tinta
	return r


func _icone(t: Texture2D, tamanho: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.custom_minimum_size = tamanho
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r
