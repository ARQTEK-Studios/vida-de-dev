extends Control
## Painel reutilizável do D20 (ADR 0029). 844×390. Só apresenta; quem chama grava a rolagem.
## configurar(id, ação, rolar, bloqueio): rolar(id, estratégia) devolve o resultado do Game;
## bloqueio(estratégia) devolve a chave do motivo, ou "".
signal fechou

const Motor := preload("res://core/motor_d20.gd")
const Tema := preload("res://ui/expediente_v4/tema_expediente_v4.gd")
const Apresentador := preload("res://ui/d20_apresentador.gd")
const PAUSA := "d20"

var _id := ""
var _acao: Dictionary = {}
var _estrategia := ""
var _rolar: Callable
var _bloqueio: Callable
var _animando := false
var _confirmando := false
var _protegido_ate := 0
var _erro := ""
var _apresentador: Control
var _contexto: VBoxContainer
var _rodape: HBoxContainer
var _tentativa: Dictionary = {}
var _qualidade: Dictionary = {}
var _cabecalho_longo := ""
var _foco_anterior: Control
var _focos_bloqueados: Dictionary = {}
var _ativo := false


func configurar(id: String, acao: Dictionary, rolar: Callable, bloqueio: Callable = Callable()) -> void:
	_id = id
	_acao = acao.duplicate(true)
	_estrategia = str(acao.get("estrategia_padrao", ""))
	_rolar = rolar
	_bloqueio = bloqueio
	if is_inside_tree():
		_montar()


func _ready() -> void:
	name = "PainelD20"
	position = Vector2.ZERO
	size = Vector2(844, 390)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100
	theme = UiTheme.tema
	_foco_anterior = get_viewport().gui_get_focus_owner()
	_ativo = true
	Game.pausar(PAUSA, Game.TIPO_AUTOMATICA)
	_isolar_fundo()
	_montar()


func _exit_tree() -> void:
	if _ativo:
		_ativo = false
		Game.retomar(PAUSA)
	_restaurar_focos()


func _restaurar_focos() -> void:
	# Guarda ids: o quadro recria controles enquanto o painel está aberto.
	for id: int in _focos_bloqueados:
		var no: Object = instance_from_id(id)
		if no is Control:
			(no as Control).focus_mode = _focos_bloqueados[id]
	_focos_bloqueados.clear()


func _isolar_fundo() -> void:
	var pai := get_parent()
	if pai == null or not _ativo:
		return
	for irmao in pai.get_children():
		if irmao == self:
			continue
		var lista: Array = irmao.find_children("*", "Control", true, false)
		lista.append(irmao)
		for no: Node in lista:
			if no is Control and (no as Control).focus_mode != Control.FOCUS_NONE:
				_focos_bloqueados[no.get_instance_id()] = (no as Control).focus_mode
				(no as Control).focus_mode = Control.FOCUS_NONE


func fechar() -> void:
	if not _ativo:
		return
	_animando = false
	_ativo = false
	Game.retomar(PAUSA)
	_restaurar_focos()
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()
	fechou.emit()


func _input(event: InputEvent) -> void:
	if not _ativo or not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		fechar()


func _terminar_animacao() -> void:
	if is_instance_valid(_apresentador) and _apresentador.rodando:
		_apresentador.pular()


func _t(chave: String) -> String:
	return Motor.texto(chave)


func _sinal(n: int) -> String:
	return Apresentador.sinal(n)


func _montar() -> void:
	var foco := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var nome_foco := str(foco.name) if foco != null and is_ancestor_of(foco) else ""
	var posicoes: Dictionary = {}
	for anterior in find_children("*", "ScrollContainer", true, false):
		posicoes[str(anterior.name)] = (anterior as ScrollContainer).scroll_vertical
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_apresentador = null
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var fundo := ColorRect.new()
	fundo.name = "Fundo"
	fundo.color = Paleta.FUNDO_TERMINAL
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var margem := MarginContainer.new()
	margem.name = "Margem"
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado in ["left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 12)
	margem.add_theme_constant_override("margin_top", 8)
	margem.add_theme_constant_override("margin_bottom", 6)
	add_child(margem)
	var raiz := _vertical(margem, "Raiz", 6)
	raiz.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var s := Game.state
	var t := Motor.tentativa(s, _id)
	var resolvida := not t.is_empty()
	var p: Dictionary = t if resolvida else Motor.previa(s, _acao, _estrategia)
	var vinculos: Dictionary = t.get("vinculos", {}) if resolvida else _acao.get("vinculos", {})
	var contexto: Dictionary = _acao.get("contexto_visual", {})
	_qualidade = Motor.qualidade(vinculos, contexto, t)
	_tentativa = t

	_cabecalho(raiz, p, vinculos, contexto)
	var pipeline: Array = _qualidade.get("pipeline", [])
	if not pipeline.is_empty():
		_pipeline(raiz, pipeline)

	var corpo := HBoxContainer.new()
	corpo.name = "Corpo"
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 10)
	corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(corpo)

	var rodape := HBoxContainer.new()
	rodape.name = "Rodape"
	rodape.custom_minimum_size.y = 44
	rodape.add_theme_constant_override("separation", 10)
	raiz.add_child(rodape)
	_rodape = rodape

	if resolvida:
		_montagem_resultado(corpo, t)
	else:
		_montagem_preparacao(corpo, p)

	if resolvida:
		var aviso := _label(_t("salvo"), 18, Paleta.CINZA_CLARO, "Aviso")
		aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rodape.add_child(aviso)
		if not Motor.validar_payload(Motor.payload(t)):
			aviso.text = _t("resultado_invalido")
			_liberar_continuar()
		else:
			_apresentador = Apresentador.new()
			_apresentador.name = "Dado"
			_apresentador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_apresentador.size_flags_stretch_ratio = 2.1
			corpo.add_child(_apresentador)
			corpo.move_child(_apresentador, 1)
			_apresentador.revelado.connect(_ao_revelar)
			var pular := _botao(_t("pular"), _ao_pular, true, "Pular")
			rodape.add_child(pular)
			_apresentador.apresentar(Motor.payload(t), Settings.reduzir_movimento, not _animando)
	else:
		var voltar := _botao(_t("voltar"), fechar, false, "Fechar")
		voltar.custom_minimum_size.x = 156
		rodape.add_child(voltar)
		var aviso_txt := _erro
		var motivo := ""
		if _bloqueio.is_valid():
			motivo = str(_bloqueio.call(_estrategia))
		if aviso_txt.is_empty() and not motivo.is_empty():
			aviso_txt = _t(motivo)
		var cor_aviso := Paleta.ROSA
		if aviso_txt.is_empty():
			aviso_txt = _t("antes")
			cor_aviso = Paleta.CINZA_CLARO
		var aviso := _label(aviso_txt, 17, cor_aviso, "Aviso")
		aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rodape.add_child(aviso)
		var rolar := _botao(_t("rolar"), _ao_rolar, true, "Rolar")
		rolar.icon = Apresentador.icone("dado")
		rolar.disabled = not motivo.is_empty() or not bool(p.get("ok", false)) or not _rolar.is_valid()
		rodape.add_child(rolar)

	var foco_alvo: Control = null
	for nome in ["Pular", "Rolar", "Fechar"]:
		var b := find_child(nome, true, false) as Button
		if b != null and not b.disabled:
			foco_alvo = b
			break
	if not nome_foco.is_empty():
		var anterior_foco := find_child(nome_foco, true, false) as Control
		if anterior_foco != null and anterior_foco is Button and not (anterior_foco as Button).disabled:
			foco_alvo = anterior_foco
	_configurar_foco(foco_alvo)
	if not resolvida:
		_restaurar_rolagem.call_deferred(posicoes)


func _restaurar_rolagem(posicoes: Dictionary) -> void:
	for nome: String in posicoes:
		var sc := find_child(nome, true, false) as ScrollContainer
		if sc != null:
			sc.scroll_vertical = int(posicoes[nome])


func _cabecalho(raiz: VBoxContainer, p: Dictionary, vinculos: Dictionary, contexto: Dictionary) -> void:
	var painel := PanelContainer.new()
	painel.name = "Cabecalho"
	painel.custom_minimum_size.y = 32
	painel.add_theme_stylebox_override("panel", _estilo(Paleta.FUNDO_MENU, Paleta.LILAS, 10, 2))
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(painel)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(linha)

	var ic := Apresentador.imagem(Apresentador.icone("dado"), Vector2(20, 20))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(ic)
	var titulo := _label(str(p.get("titulo", _acao.get("titulo", ""))), 23, Paleta.AMARELO, "Titulo")
	_uma_linha(titulo)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(titulo)

	var empresa := Motor.nome_empresa(Game.state, vinculos)
	var origem: Dictionary = contexto.get("vinculos", {})
	if not contexto.is_empty() and str(origem.get("contrato_id", "")) == str(vinculos.get("contrato_id", "")) \
			and str(origem.get("empresa_id", "")) == str(vinculos.get("empresa_id", "")) \
			and not str(contexto.get("empresa_nome", "")).is_empty():
		empresa = str(contexto["empresa_nome"])
	var partes: Array[String] = []
	if not empresa.is_empty():
		partes.append(empresa)
	var sprint := str(vinculos.get("sprint_id", ""))
	if not sprint.is_empty() and sprint != "0":
		partes.append(_t("sprint") % sprint)
	var release := str(vinculos.get("release_id", ""))
	if not release.is_empty():
		partes.append(_t("release") % release)
	var local := _label(" · ".join(partes), 19, Paleta.PAPEL, "Empresa")
	_uma_linha(local)
	local.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	local.custom_minimum_size.x = minf(380.0, ceilf(UiTheme.FONTE_TEXTO.get_string_size(local.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x) + 2.0)
	linha.add_child(local)

	# Textos longos do cabeçalho continuam acessíveis no conteúdo rolável.
	_cabecalho_longo = ""
	var largura_titulo := UiTheme.FONTE_TEXTO.get_string_size(titulo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
	var largura_local := UiTheme.FONTE_TEXTO.get_string_size(local.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	if largura_local > 380.0 or largura_titulo > 760.0 - local.custom_minimum_size.x:
		_cabecalho_longo = titulo.text + "\n" + local.text


func _pipeline(raiz: VBoxContainer, etapas: Array) -> void:
	var painel := PanelContainer.new()
	painel.name = "Pipeline"
	painel.custom_minimum_size.y = 30
	painel.add_theme_stylebox_override("panel", _estilo(Paleta.FUNDO_MENU, Paleta.LILAS, 8, 2))
	raiz.add_child(painel)
	var sc := ScrollContainer.new()
	sc.name = "Etapas"
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	painel.add_child(sc)
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_theme_constant_override("separation", 16)
	sc.add_child(linha)
	for etapa: Variant in etapas:
		if not etapa is Dictionary:
			continue
		var estado := str(etapa.get("estado", "pendente"))
		var cor := Paleta.CINZA_CLARO
		if estado == "concluido":
			cor = Paleta.VERDE
		elif estado == "falhou":
			cor = Paleta.ROSA
		var l := _label("%s: %s" % [str(etapa.get("nome", "")), _t("pipeline_" + estado)], 18, cor)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		linha.add_child(l)


func _montagem_preparacao(corpo: HBoxContainer, p: Dictionary) -> void:
	var esquerda := _painel(corpo, "Preparacao", 1.1)
	esquerda.add_child(_label(_t("escolhas"), 23, Paleta.AMARELO, "TituloEscolhas"))
	var escolhas := _scroll(esquerda, "Escolhas")
	var lista := _vertical(escolhas, "Lista", 5)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not _cabecalho_longo.is_empty():
		lista.add_child(_label(_cabecalho_longo, 17, Paleta.CINZA_CLARO, "CabecalhoCompleto"))
	var descricao := _label(str(p.get("descricao", _acao.get("descricao", ""))), 18, Paleta.PAPEL, "Descricao")
	lista.add_child(descricao)

	var estrategias: Dictionary = _acao.get("estrategias", {})
	for chave: Variant in estrategias:
		var e: Dictionary = estrategias[chave]
		lista.add_child(_botao_estrategia(str(chave), e))

	var direita := _painel(corpo, "Risco", 1.0)
	if not bool(p.get("ok", false)):
		direita.add_child(_label(_t(str(p.get("motivo", "invalida"))), 19, Paleta.ROSA, "Erro"))
		return

	var topo := HBoxContainer.new()
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	direita.add_child(topo)
	var nome := _label(_t("previsao"), 23, Paleta.AMARELO, "Acao")
	_uma_linha(nome)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(nome)
	var dif := _label(_t("cd") % int(p["dificuldade"]), 23, Paleta.AMARELO, "Dificuldade")
	dif.autowrap_mode = TextServer.AUTOWRAP_OFF
	topo.add_child(dif)

	var meio := HBoxContainer.new()
	meio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meio.add_theme_constant_override("separation", 8)
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	direita.add_child(meio)

	var vitrine := Control.new()
	vitrine.name = "Vitrine"
	vitrine.custom_minimum_size.x = 144
	vitrine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.add_child(vitrine)
	var plataforma := Apresentador.imagem(Apresentador.textura("plataforma.png"), Vector2.ZERO)
	plataforma.name = "PlataformaPrevia"
	vitrine.add_child(plataforma)
	var dado := Apresentador.imagem(Apresentador.textura_face(20), Vector2.ZERO)
	dado.name = "Dado"
	vitrine.add_child(dado)
	var ajustar := func() -> void:
		var lado := minf(160.0, floorf(vitrine.size.y - 22.0))
		lado = maxf(lado, 64.0)
		var topo_dado := maxf(0.0, floorf((vitrine.size.y - lado - 18.0) / 2.0))
		dado.size = Vector2(lado, lado)
		dado.position = Vector2(floorf((vitrine.size.x - lado) / 2.0), topo_dado)
		plataforma.size = Vector2(vitrine.size.x, floorf(vitrine.size.x / 4.0))
		plataforma.position = Vector2(0, minf(vitrine.size.y - plataforma.size.y, topo_dado + floorf(lado * 0.80)))
	vitrine.resized.connect(ajustar)

	var info_scroll := _scroll(meio, "Modificadores")
	var info := _vertical(info_scroll, "Lista", 3)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_modificadores(info, p)
	_resumo(info, p)

	var tempo := _label(_t("tempo") % int(p["tempo"]), 18, Paleta.CINZA_CLARO, "Tempo")
	var escolhida: Dictionary = estrategias.get(_estrategia, {})
	if escolhida.has("exposicao"):
		tempo.text += " · " + _t("exposicao") % str(escolhida["exposicao"])
	info.add_child(tempo)

	var alerta := str(_qualidade.get("texto", ""))
	if not alerta.is_empty():
		direita.add_child(_linha_qualidade(alerta, bool(_qualidade.get("alerta", false))))
	else:
		direita.add_child(_label(_t("criticos"), 17, Paleta.CINZA_CLARO, "Criticos"))


func _botao_estrategia(id_e: String, e: Dictionary) -> Button:
	var selecionada := id_e == _estrategia
	var b := Button.new()
	b.name = "Escolha_" + id_e
	Tema.pintar_opcao(b, selecionada, false)
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(_escolher.bind(id_e))

	var margem := MarginContainer.new()
	margem.name = "Conteudo"
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_theme_constant_override("margin_left", 10)
	margem.add_theme_constant_override("margin_right", 10)
	margem.add_theme_constant_override("margin_top", 2)
	margem.add_theme_constant_override("margin_bottom", 2)
	b.add_child(margem)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_child(linha)

	var marca := _label(">", 20, Paleta.AMARELO if selecionada else Paleta.LILAS)
	marca.text = ">" if selecionada else "-"
	marca.autowrap_mode = TextServer.AUTOWRAP_OFF
	marca.custom_minimum_size.x = 10
	marca.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	linha.add_child(marca)
	var tex := Apresentador.icone(str(e.get("icone", "dado")))
	if tex != null:
		var ic := Apresentador.imagem(tex, Vector2(20, 20))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(ic)

	var textos := _vertical(linha, "Textos", 0)
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nome := _label(str(e.get("nome", id_e)), 21, Paleta.AMARELO if selecionada else Paleta.PAPEL, "Nome")
	textos.add_child(nome)
	var previa := Motor.previa(Game.state, _acao, id_e)
	var detalhe := ""
	if bool(previa.get("ok", false)):
		detalhe = _t("escolha_detalhe") % [_sinal(int(e.get("modificador", 0))), int(previa["tempo"]), int(previa["probabilidade"])]
	else:
		detalhe = _t(str(previa.get("motivo", "invalida")))
	if e.has("exposicao"):
		detalhe += " · " + _t("exposicao") % str(e["exposicao"])
	textos.add_child(_label(detalhe, 17, Paleta.CINZA_CLARO, "Detalhe"))
	b.tooltip_text = ""
	b.accessibility_name = "%s, %s" % [nome.text, detalhe]
	margem.minimum_size_changed.connect(func() -> void:
		if is_instance_valid(b) and is_instance_valid(margem):
			b.custom_minimum_size.y = maxf(48.0, margem.get_combined_minimum_size().y))
	return b


func _montagem_resultado(corpo: HBoxContainer, t: Dictionary) -> void:
	var esquerda := _painel(corpo, "PainelModificadores", 1.0)
	esquerda.get_parent().custom_minimum_size.x = 194
	var topo := HBoxContainer.new()
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	esquerda.add_child(topo)
	var dif := _label(_t("cd") % int(t.get("dificuldade", 0)), 28, Paleta.AMARELO, "Dificuldade")
	dif.autowrap_mode = TextServer.AUTOWRAP_OFF
	topo.add_child(dif)
	esquerda.add_child(_label(_t("modificadores"), 18, Paleta.LILAS))
	var sc := _scroll(esquerda, "Modificadores")
	var lista := _vertical(sc, "Lista", 3)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modificadores(lista, t)
	_resumo(lista, t)

	var direita := _painel(corpo, "PainelContexto", 1.2)
	direita.get_parent().custom_minimum_size.x = 230
	_contexto = direita
	_preencher_contexto(false)


func _preencher_contexto(revelado_agora: bool) -> void:
	if not is_instance_valid(_contexto):
		return
	for c in _contexto.get_children():
		_contexto.remove_child(c)
		c.queue_free()
	var t := _tentativa
	_contexto.add_child(_label(_t("contexto"), 22, Paleta.AMARELO, "TituloContexto"))
	var sc := _scroll(_contexto, "Consequencias")
	var lista := _vertical(sc, "Lista", 3)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not _cabecalho_longo.is_empty():
		lista.add_child(_label(_cabecalho_longo, 17, Paleta.CINZA_CLARO, "CabecalhoCompleto"))
	lista.add_child(_label("%s · %d\u00a0min" % [_t("escolhida") % str(t.get("estrategia_nome", "")), int(t.get("tempo", 0))], 18, Paleta.PAPEL, "EstrategiaEscolhida"))

	if revelado_agora:
		var c: Dictionary = t.get("consequencia", {})
		lista.add_child(_separador())
		lista.add_child(_label(_t("consequencias"), 20, Paleta.AMARELO))
		var efeitos: Dictionary = t.get("efeitos", {})
		var partes: Array[String] = []
		for par in [["xp", "xp"], ["energia", "energia_efeito"], ["estresse", "estresse_efeito"], ["humor", "humor"], ["confianca", "confianca"]]:
			var n := int(efeitos.get(par[0], 0))
			if n != 0:
				partes.append("%s %s" % [_sinal(n), _t(str(par[1]))])
		var efeito_txt := " · ".join(partes) if not partes.is_empty() else _t("nenhuma")
		var conteudo := "%s\n%s" % [str(c.get("descricao", "")), efeito_txt]
		lista.add_child(_label(conteudo, 18, Paleta.PAPEL, "Texto"))
		lista.add_child(_label(_t("margem") % _sinal(int(t.get("margem", 0))), 17, Paleta.CINZA_CLARO, "Margem"))

	lista.add_child(_separador())
	lista.add_child(_label(_t("qualidade"), 20, Paleta.AMARELO))
	var q := str(_qualidade.get("texto", ""))
	if not q.is_empty():
		lista.add_child(_label(q, 18, Paleta.ROSA if bool(_qualidade.get("alerta", false)) else Paleta.VERDE, "Qualidade"))
	var release := str((t.get("vinculos", {}) as Dictionary).get("release_id", ""))
	if release.is_empty():
		lista.add_child(_label(_t("sem_publicacao"), 17, Paleta.CINZA_CLARO, "SemPublicacao"))
	lista.add_child(_label(_t("dado_nao_corrige"), 17, Paleta.CINZA_CLARO))

func _ao_revelar(id: String) -> void:
	if id != _id or not _ativo:
		return
	var estava_animando := _animando
	_animando = false
	_preencher_contexto(true)
	if estava_animando:
		_proteger_toque()
	_liberar_continuar()


func _liberar_continuar() -> void:
	if not is_instance_valid(_rodape):
		return
	for c in _rodape.get_children():
		_rodape.remove_child(c)
		c.queue_free()
	var mensagem := str(_qualidade.get("mensagem", _tentativa.get("mensagem", "")))
	var sc := _scroll(_rodape, "RolagemMensagem")
	sc.follow_focus = false
	var l := _label(mensagem, 19, Paleta.AMARELO, "Mensagem")
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.add_child(l)
	var continuar := _botao(_t("fechar"), _ao_continuar, true, "Fechar")
	_rodape.add_child(continuar)
	_configurar_foco(continuar)


func _modificadores(pai: Control, p: Dictionary) -> void:
	var lista := pai
	var mods: Array = p.get("modificadores", [])
	for i in mods.size():
		var m: Dictionary = mods[i]
		var valor := int(m["valor"])
		var cor := Paleta.PAPEL
		if valor > 0:
			cor = Paleta.VERDE
		elif valor < 0:
			cor = Paleta.ROSA
		_par(lista, str(m["nome"]), _sinal(valor), cor, "Modificador%d" % i)


func _resumo(pai: Control, p: Dictionary) -> void:
	pai.add_child(_separador())
	var soma := int(p["bonus_tecnico"]) + int(p["bonus_contexto"])
	_par(pai, _t("total_curto"), _sinal(soma), Paleta.AMARELO, "Total")
	var chance := HBoxContainer.new()
	chance.add_theme_constant_override("separation", 5)
	chance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(chance)
	var n := _label(_t("chance_curta") % int(p["probabilidade"]), 26, Paleta.VERDE, "Probabilidade")
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	n.tooltip_text = _t("chance") % int(p["probabilidade"])
	chance.add_child(n)
	var d := _label(_t("chance_descricao"), 16, Paleta.PAPEL, "DescricaoChance")
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chance.add_child(d)


func _par(pai: Control, nome: String, valor: String, cor: Color, id: String) -> void:
	var linha := HBoxContainer.new()
	linha.name = id
	linha.add_theme_constant_override("separation", 4)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(linha)
	var n := _label(nome, 18, Paleta.PAPEL, "Nome")
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(n)
	var v := _label(valor, 18, cor, "Valor")
	v.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha.add_child(v)


func _linha_qualidade(texto_q: String, alerta: bool) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.name = "LinhaQualidade"
	linha.add_theme_constant_override("separation", 6)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := Apresentador.imagem(Apresentador.icone("alerta" if alerta else "check"), Vector2(20, 20))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(ic)
	var l := _label(texto_q, 18, Paleta.ROSA if alerta else Paleta.VERDE, "Qualidade")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(l)
	return linha


func _configurar_foco(alvo: Control) -> void:
	var focaveis: Array[Control] = []
	for no in find_children("*", "Button", true, false):
		var b := no as Button
		if not b.disabled:
			focaveis.append(b)
	for i in focaveis.size():
		var atual := focaveis[i]
		var proximo := focaveis[(i + 1) % focaveis.size()]
		var anterior := focaveis[posmod(i - 1, focaveis.size())]
		atual.focus_next = atual.get_path_to(proximo)
		atual.focus_previous = atual.get_path_to(anterior)
		atual.focus_neighbor_right = atual.focus_next
		atual.focus_neighbor_bottom = atual.focus_next
		atual.focus_neighbor_left = atual.focus_previous
		atual.focus_neighbor_top = atual.focus_previous
	if alvo != null:
		alvo.grab_focus()


func _escolher(id: String) -> void:
	if not Motor.tentativa(Game.state, _id).is_empty():
		return
	_estrategia = id
	_erro = ""
	_montar()


func _proteger_toque() -> void:
	_protegido_ate = Time.get_ticks_msec() + 300


func _ao_pular() -> void:
	if Time.get_ticks_msec() < _protegido_ate:
		return
	if is_instance_valid(_apresentador) and _apresentador.pausado():
		return
	_terminar_animacao()


func _ao_continuar() -> void:
	if _animando or Time.get_ticks_msec() < _protegido_ate:
		return
	fechar()


func _ao_rolar() -> void:
	if _animando or _confirmando or not _rolar.is_valid():
		return
	if not Motor.tentativa(Game.state, _id).is_empty():
		_montar()
		return
	_confirmando = true
	var r: Dictionary = _rolar.call(_id, _estrategia)
	_confirmando = false
	if not bool(r.get("ok", false)):
		_erro = _t(str(r.get("motivo", "invalida")))
		_montar()
		return
	_erro = ""
	_animando = not Settings.reduzir_movimento and not bool(r.get("repetida", false))
	_proteger_toque()
	_montar()


func _estilo(fundo: Color, borda: Color, horizontal: int, vertical: int) -> StyleBoxFlat:
	var e := Tema.caixa(fundo, borda, 1)
	e.content_margin_left = horizontal
	e.content_margin_right = horizontal
	e.content_margin_top = vertical
	e.content_margin_bottom = vertical
	return e


func _painel(pai: Control, nome: String, proporcao: float) -> VBoxContainer:
	var p := PanelContainer.new()
	p.name = nome
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = proporcao
	p.add_theme_stylebox_override("panel", _estilo(Paleta.FUNDO_MENU, Paleta.LILAS, 10, 6))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(p)
	return _vertical(p, "Coluna", 4)


func _vertical(pai: Control, nome: String, separacao: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.name = nome
	v.add_theme_constant_override("separation", separacao)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(v)
	return v


func _separador() -> HSeparator:
	var s := HSeparator.new()
	s.add_theme_constant_override("separation", 3)
	var linha := StyleBoxLine.new()
	linha.color = Paleta.AZUL_NOITE
	linha.thickness = 1
	s.add_theme_stylebox_override("separator", linha)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _label(texto_l: String, tamanho: int, cor: Color, nome := "") -> Label:
	var l := Label.new()
	if not nome.is_empty():
		l.name = nome
	l.text = texto_l
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", UiTheme.FONTE_TEXTO)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_constant_override("line_spacing", -2)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _uma_linha(l: Label) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.clip_text = true
	l.tooltip_text = l.text
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _scroll(pai: Control, nome: String) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.name = nome
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pai.add_child(sc)
	return sc


func _botao(texto_b: String, callback: Callable, primario: bool, nome: String) -> Button:
	var b := Button.new()
	b.name = nome
	b.text = texto_b
	Tema.pintar(b, primario)
	b.custom_minimum_size = Vector2(182, 44)
	b.add_theme_font_size_override("font_size", 21)
	b.pressed.connect(callback)
	return b
