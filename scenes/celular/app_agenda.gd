extends AppCelular
## Agenda V2: calendário mensal somente leitura sobre os sistemas existentes.
## Candidata a aceite visual e funcional.

const Agenda = preload("res://core/agenda_calendario.gd")
const Tema = preload("res://ui/celular_v4/tema_agenda_v2.gd")
const TEXTOS := "res://data/celular_v4/agenda_v2.json"
const CENA_TRABALHO := "res://scenes/trabalho/trabalho.tscn"
const CENA_TESTE := "res://scenes/teste/teste_tecnico.tscn"
const CENA_ENTREVISTA := "res://scenes/entrevista/entrevista.tscn"

const CALENDARIO := Rect2(24, 51, 278, 244)
const LATERAL := Rect2(314, 51, 246, 244)

class CelulaDia extends Button:
	var dia := 0
	var hoje := false
	var selecionado := false
	var feriado := false
	var cores: Array[Color] = []

	func _draw() -> void:
		for i in mini(cores.size(), 4):
			var cor := cores[i]
			if selecionado:
				cor = TemaCelularV4.FUNDO
			draw_rect(Rect2(floorf(size.x / 2.0 - float(mini(cores.size(), 4)) * 5.0 / 2.0) + i * 5.0, size.y - 8.0, 3, 3), cor)
		if feriado:
			var fonte := get_theme_font("font")
			draw_string(fonte, Vector2(size.x - 9.0, 11.0), "F", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, TemaCelularV4.FUNDO if selecionado else TemaCelularV4.LILAS.lightened(0.35))
		if hoje:
			draw_rect(Rect2(floorf(size.x / 2.0) - 7.0, size.y - 11.0, 14, 1), TemaCelularV4.FUNDO if selecionado else Paleta.CIANO)

var _t: Dictionary = {}
var _selecionado := 1
var _mes := 0
var _hoje := 1
var _dados: Dictionary = {}
var _assinatura := ""
var _assinatura_lista := ""
var _anterior: Button
var _proximo: Button
var _botao_hoje: Button
var _voltar: Button
var _fechar: Button
var _rotulo_mes: Label
var _rotulo_dia: Label
var _calendario: Control
var _grade: Control
var _lateral: Control
var _scroll: ScrollContainer
var _lista: VBoxContainer
var _legenda: HBoxContainer
var _aviso: Label
var _celulas: Array[CelulaDia] = []
var _pressionado := false
var _pendente := false
var _saindo := false

func painel_cheio() -> bool:
	return true

func titulo() -> String:
	return "AGENDA"

func subtitulo() -> String:
	return str(_t.get("subtitulo", ""))

func primeiro_foco() -> Control:
	for c in _celulas:
		if c.visible and c.dia == _selecionado:
			return c
	return _botao_hoje

func montar() -> void:
	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(TEXTOS))
	_t = lido if lido is Dictionary else {}
	theme = Tema.criar(UiTheme.FONTE_TEXTO)
	size = Celular.RECT_PAINEL.size
	_hoje = Game.state.dia
	_selecionado = _hoje
	_mes = Calendario.indice_mes(_hoje)

	var icone := TextureRect.new()
	icone.name = "Icone"
	icone.texture = load("res://assets/art/ui/celular_v4/icones/agenda.png")
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por(self, icone, Rect2(32, 23, 22, 22))
	_por(self, _rotulo(_texto("titulo"), "AgendaTitulo", "TituloAgenda"), Rect2(60, 21, 150, 26))

	_anterior = _botao("Anterior", "<", "AgendaBotao", func() -> void: _mudar_mes(-1))
	_anterior.tooltip_text = _texto("anterior")
	_anterior.accessibility_name = _texto("anterior")
	_por(self, _anterior, Rect2(268, 21, 28, 25))
	_rotulo_mes = _rotulo("", "AgendaMes", "Mes")
	_rotulo_mes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rotulo_mes.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_por(self, _rotulo_mes, Rect2(299, 21, 145, 25))
	_proximo = _botao("Proximo", ">", "AgendaBotao", func() -> void: _mudar_mes(1))
	_proximo.tooltip_text = _texto("proximo")
	_proximo.accessibility_name = _texto("proximo")
	_por(self, _proximo, Rect2(447, 21, 28, 25))
	_botao_hoje = _botao("Hoje", _texto("hoje"), "AgendaBotao", _ir_hoje)
	_por(self, _botao_hoje, Rect2(484, 21, 64, 25))

	_calendario = Control.new()
	_calendario.name = "Calendario"
	_calendario.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por(self, _calendario, CALENDARIO)
	for i in 7:
		var semana := _rotulo(str(GameClock.NOMES_DIAS[i]), "AgendaSemanaLivre" if i >= 5 else "AgendaSemana", "Semana%d" % i)
		semana.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_por(_calendario, semana, Rect2(i * 40, 0, 38, 17))
	_grade = Control.new()
	_grade.name = "Grade"
	_grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por(_calendario, _grade, Rect2(0, 18, 278, 207))
	for i in 42:
		var c := CelulaDia.new()
		c.name = "Dia%d" % i
		c.focus_mode = Control.FOCUS_ALL
		c.clip_text = true
		_grade.add_child(c)
		c.pressed.connect(_ao_pressionar_dia.bind(c))
		c.gui_input.connect(_tecla_dia.bind(c))
		_celulas.append(c)

	_legenda = HBoxContainer.new()
	_legenda.name = "Legenda"
	_legenda.add_theme_constant_override("separation", 8)
	_legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por(_calendario, _legenda, Rect2(0, 228, 278, 16))
	_legenda.add_child(_rotulo(_texto("hoje"), "AgendaStatus_agendado", "LegendaHoje"))
	_legenda.add_child(_rotulo(_texto("fim_de_semana"), "AgendaStatus_feriado", "LegendaFolga"))
	_legenda.add_child(_rotulo(_texto("legenda_feriado"), "AgendaStatus_feriado", "LegendaFeriado"))

	var divisor := ColorRect.new()
	divisor.name = "Divisor"
	divisor.color = TemaCelularV4.LILAS.darkened(0.35)
	divisor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por(self, divisor, Rect2(307, 51, 1, 244))

	_lateral = Control.new()
	_lateral.name = "Compromissos"
	_lateral.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por(self, _lateral, LATERAL)
	_rotulo_dia = _rotulo("", "AgendaData", "DataSelecionada")
	_rotulo_dia.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rotulo_dia.clip_text = true
	_por(_lateral, _rotulo_dia, Rect2(0, 0, LATERAL.size.x, 20))
	_scroll = ScrollContainer.new()
	_scroll.name = "RolagemCompromissos"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_por(_lateral, _scroll, Rect2(0, 22, LATERAL.size.x, 222))
	_scroll.get_v_scroll_bar().custom_minimum_size.x = 5
	_lista = VBoxContainer.new()
	_lista.name = "Lista"
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 4)
	_scroll.add_child(_lista)

	_aviso = _rotulo("", "AgendaSatira", "AvisoAgenda")
	_aviso.hide()
	_aviso.clip_text = true
	_por(_calendario, _aviso, Rect2(0, 228, 278, 16))

	var rodape := Control.new()
	rodape.name = "RodapeAgenda"
	rodape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por(self, rodape, TemaCelularV4.PAINEL_RODAPE)
	_voltar = _botao("VoltarAgenda", _texto("voltar"), "AgendaBotao", _ao_voltar)
	_fechar = _botao("FecharAgenda", _texto("fechar"), "AgendaBotao", func() -> void:
		if celular:
			celular.fechar_painel())
	for b in [_voltar, _fechar]:
		b.theme_type_variation = ""
		TemaCelularV4.rodape(b)
		b.add_theme_font_override("font", UiTheme.FONTE_TEXTO)
	var glifo := "res://assets/art/ui/celular_v4/glifos/voltar.png"
	if ResourceLoader.exists(glifo):
		_voltar.icon = load(glifo)
	_por(rodape, _voltar, Rect2(Vector2.ZERO, TemaCelularV4.BOTAO_RODAPE))
	_por(rodape, _fechar, Rect2(Vector2(536 - TemaCelularV4.BOTAO_RODAPE.x, 0), TemaCelularV4.BOTAO_RODAPE))

	Game.tempo_mudou.connect(_ao_tempo)
	_atualizar(true)
	if not Settings.reduzir_movimento:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.18)

func _texto(chave: String) -> String:
	return str(_t.get(chave, chave))

func _mapa(grupo: String, chave: String) -> String:
	var m: Dictionary = _t.get(grupo, {})
	return str(m.get(chave, chave))

func _por(pai: Control, no: Control, r: Rect2) -> void:
	pai.add_child(no)
	no.position = r.position
	no.size = r.size

func _rotulo(texto: String, variacao: String, nome: String = "") -> Label:
	var l := Label.new()
	if not nome.is_empty():
		l.name = nome
	l.theme_type_variation = variacao
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _botao(nome: String, texto: String, variacao: String, acao: Callable) -> Button:
	var b := Button.new()
	b.name = nome
	b.text = texto
	b.theme_type_variation = variacao
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(acao)
	return b

func _ao_voltar() -> void:
	if celular:
		celular.fechar_painel()

func mostrar_aviso(texto: String) -> void:
	_aviso.text = texto
	_aviso.tooltip_text = texto
	_aviso.show()
	_legenda.hide()
	var marca := Time.get_ticks_msec()
	_aviso.set_meta("marca", marca)
	get_tree().create_timer(Celular.TEMPO_AVISO).timeout.connect(func() -> void:
		if is_instance_valid(_aviso) and int(_aviso.get_meta("marca", 0)) == marca:
			_aviso.hide()
			_legenda.show())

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
		_atualizar()

func _ao_tempo(_s: GameState) -> void:
	if _pressionado:
		_pendente = true
		return
	_atualizar()

func atualizar_por_evento(_nome: String) -> void:
	_ao_tempo(Game.state)

func _ir_hoje() -> void:
	_selecionar(Game.state.dia)

func _mudar_mes(passos: int) -> void:
	if _mes + passos < 0:
		return
	_selecionar(Agenda.mover_mes(_selecionado, passos))

func _ao_pressionar_dia(c: CelulaDia) -> void:
	if c.dia > 0:
		_selecionar(c.dia)

func _selecionar(dia: int, focar: bool = false) -> void:
	if dia < 1:
		return
	var mudou := dia != _selecionado
	_selecionado = dia
	_mes = Calendario.indice_mes(dia)
	_atualizar(mudou)
	if focar:
		var f := primeiro_foco()
		if f:
			f.grab_focus()

func _tecla_dia(event: InputEvent, c: CelulaDia) -> void:
	var destino := 0
	if event.is_action_pressed("ui_left", true):
		destino = c.dia - 1
	elif event.is_action_pressed("ui_right", true):
		destino = c.dia + 1
	elif event.is_action_pressed("ui_up", true):
		destino = c.dia - 7
	elif event.is_action_pressed("ui_down", true):
		destino = c.dia + 7
	else:
		return
	c.accept_event()
	if destino >= 1:
		_selecionar(destino, true)

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		return
	if celular and (celular.confirmacao_aberta() or (celular.popup() and celular.popup().aberto())):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_PAGEUP:
				_mudar_mes(-1)
				get_viewport().set_input_as_handled()
			KEY_PAGEDOWN:
				_mudar_mes(1)
				get_viewport().set_input_as_handled()

func _atualizar(forcar: bool = false) -> void:
	var s := Game.state
	if s == null:
		return
	_hoje = s.dia
	var dados := Agenda.intervalo(s, Calendario.inicio_mes(_mes), Calendario.fim_mes(_mes))
	var bloqueado := Game.acao_bloqueada_pela_pausa()
	var assinatura := str([_mes, _selecionado, _hoje, dados, bloqueado])
	if not forcar and assinatura == _assinatura:
		return
	_assinatura = assinatura
	_dados = dados
	_rotulo_mes.text = Calendario.mes_ano(_mes)
	_anterior.disabled = _mes <= 0
	var texto_anterior := _texto("anterior_primeiro_mes") if _anterior.disabled else _texto("anterior")
	_anterior.tooltip_text = texto_anterior
	_anterior.accessibility_name = texto_anterior
	var grade: Array[int] = Agenda.grade(_mes)
	var semanas := int(grade.size() / 7.0)
	var altura := floorf((207.0 - float(semanas - 1) * 2.0) / float(semanas))
	var pais := Feriados.pais(s)
	for i in _celulas.size():
		var c := _celulas[i]
		var dia := grade[i] if i < grade.size() else 0
		c.visible = dia > 0
		c.dia = dia
		if dia == 0:
			continue
		var coluna := i % 7
		var linha := int(i / 7.0)
		c.position = Vector2(coluna * 40, linha * (altura + 2.0))
		c.size = Vector2(38, altura)
		c.text = str(int(Calendario.data(dia)["dia"]))
		c.hoje = dia == _hoje
		c.selecionado = dia == _selecionado
		var feriado := Feriados.nome(dia, pais)
		c.feriado = not feriado.is_empty()
		c.cores.clear()
		for e in dados.get(dia, []):
			if e["categoria"] != "feriado":
				c.cores.append(Tema.cor_status(str(e["status"])))
		var variacao := "AgendaDia"
		if coluna >= 5:
			variacao = "AgendaFimDeSemana"
		if c.feriado:
			variacao = "AgendaFeriado"
		if c.hoje:
			variacao = "AgendaHoje"
		if c.selecionado:
			variacao = "AgendaSelecionado"
		c.theme_type_variation = variacao
		var descricao := "%s, %s" % [GameClock.nome_dia(dia), Calendario.formatar(dia)]
		if c.hoje:
			descricao += " · " + _texto("hoje")
		if coluna >= 5:
			descricao += " · " + _texto("fim_de_semana")
		if c.feriado:
			descricao += " · " + feriado
		c.tooltip_text = descricao
		c.accessibility_name = descricao
		c.queue_redraw()
	var data := "%s, %s" % [GameClock.nome_dia(_selecionado), Calendario.formatar(_selecionado, true)]
	_rotulo_dia.text = data
	_rotulo_dia.tooltip_text = Calendario.formatar(_selecionado)
	var lista: Array = dados.get(_selecionado, [])
	var assinatura_lista := str([_selecionado, lista, bloqueado])
	if forcar or assinatura_lista != _assinatura_lista:
		_assinatura_lista = assinatura_lista
		_montar_lista(lista, forcar)
	_configurar_foco()

func _montar_lista(lista: Array, reiniciar: bool) -> void:
	var foco := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var foco_id := ""
	if foco and _lista.is_ancestor_of(foco):
		foco_id = str(foco.get_meta("evento", ""))
	var rolagem := 0 if reiniciar else _scroll.scroll_vertical
	for filho in _lista.get_children():
		_lista.remove_child(filho)
		filho.queue_free()
	if lista.is_empty():
		var vazio := VBoxContainer.new()
		vazio.name = "Vazio"
		vazio.add_theme_constant_override("separation", 2)
		_lista.add_child(vazio)
		vazio.add_child(_linha(_texto("vazio"), "AgendaNome"))
		vazio.add_child(_linha(_texto("vazio_satira"), "AgendaSatira"))
	for i in lista.size():
		var e: Dictionary = lista[i]
		var cartao := PanelContainer.new()
		cartao.name = "Evento%d" % i
		cartao.theme_type_variation = "AgendaCartao"
		cartao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cartao.mouse_filter = Control.MOUSE_FILTER_PASS
		cartao.set_meta("evento", str(e["id"]))
		_lista.add_child(cartao)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cartao.add_child(col)
		var minuto := int(e["minuto"])
		var horario := _texto("dia_todo")
		if minuto >= 1440:
			horario = _texto("sem_horario")
		elif minuto >= 0:
			horario = GameClock.formatar_hora(minuto)
		var partes: Array[String] = [horario, _mapa("categorias", str(e["categoria"]))]
		var duracao := int(e["duracao"])
		if duracao > 0:
			partes.append(_duracao(duracao))
		col.add_child(_linha(" · ".join(partes), "AgendaTexto"))
		col.add_child(_linha(str(e["nome"]), "AgendaNome"))
		var detalhe := str(e["detalhe"])
		if detalhe.begins_with("nova_chamada:"):
			detalhe = _texto("nova_chamada") % GameClock.formatar_hora(int(detalhe.trim_prefix("nova_chamada:")))
		if e.has("valor"):
			var dinheiro := Finance.formatar_moeda(int(e["valor"]), Game.state.moeda)
			detalhe = dinheiro if detalhe.is_empty() else "%s · %s" % [dinheiro, detalhe]
		if not detalhe.is_empty():
			col.add_child(_linha(detalhe, "AgendaTexto"))
		var status := str(e["status"])
		var categoria := str(e["categoria"])
		var frase := _mapa("satira", categoria)
		if status == "perdido" and categoria in ["daily", "reuniao", "entrevista"]:
			frase = _mapa("satira", "reuniao_perdida")
		var rodape := HBoxContainer.new()
		rodape.add_theme_constant_override("separation", 4)
		rodape.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(rodape)
		var st := _linha(_mapa("status", status), Tema.variacao_status(status))
		st.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rodape.add_child(st)
		var acao := str(e["acao"])
		if not acao.is_empty():
			var b := _botao("Acao", _mapa("acoes", acao), "AgendaPrincipal", _executar.bind(str(e["id"]), acao, int(e["dia"])))
			b.custom_minimum_size = Vector2(0, 24)
			b.size_flags_horizontal = Control.SIZE_SHRINK_END
			b.disabled = Game.acao_bloqueada_pela_pausa()
			b.set_meta("evento", str(e["id"]))
			rodape.add_child(b)
		col.add_child(_linha(frase, "AgendaSatira"))
	_restaurar_rolagem.call_deferred(rolagem, foco_id)

func _restaurar_rolagem(rolagem: int, foco_id: String) -> void:
	if not is_inside_tree():
		return
	_scroll.scroll_vertical = rolagem
	if not foco_id.is_empty():
		for b in _lista.find_children("Acao", "Button", true, false):
			if str(b.get_meta("evento", "")) == foco_id:
				(b as Button).grab_focus()
				return
		var f := primeiro_foco()
		if f:
			f.grab_focus()

func _linha(texto: String, variacao: String) -> Label:
	var l := _rotulo(texto, variacao)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _duracao(minutos: int) -> String:
	if minutos < 60:
		return _texto("duracao") % minutos
	var horas := int(minutos / 60.0)
	var resto := minutos % 60
	if resto == 0:
		return _texto("duracao_horas") % horas
	return _texto("duracao_horas_minutos") % [horas, resto]

func _configurar_foco() -> void:
	var dia := primeiro_foco()
	if dia == null:
		return
	var acoes: Array[Control] = []
	for b in _lista.find_children("Acao", "Button", true, false):
		if not (b as Button).disabled:
			acoes.append(b as Control)
	var direita: Control = acoes[0] if not acoes.is_empty() else _fechar
	for c in _celulas:
		if c.visible:
			c.focus_neighbor_right = c.get_path_to(direita)
			c.focus_next = c.get_path_to(direita)
	# Tab percorre só o dia selecionado; as setas percorrem as datas.
	for c in _celulas:
		c.focus_mode = Control.FOCUS_ALL if c.visible and c.dia == _selecionado else Control.FOCUS_CLICK
	var cadeia: Array[Control] = []
	if not _anterior.disabled:
		cadeia.append(_anterior)
	cadeia.append(_proximo)
	cadeia.append(_botao_hoje)
	cadeia.append(dia)
	cadeia.append_array(acoes)
	cadeia.append(_voltar)
	cadeia.append(_fechar)
	for i in cadeia.size():
		var atual := cadeia[i]
		var proximo := cadeia[(i + 1) % cadeia.size()]
		var anterior := cadeia[posmod(i - 1, cadeia.size())]
		atual.focus_next = atual.get_path_to(proximo)
		atual.focus_previous = atual.get_path_to(anterior)
	_anterior.focus_neighbor_right = _anterior.get_path_to(_proximo)
	_proximo.focus_neighbor_left = _proximo.get_path_to(_anterior if not _anterior.disabled else _proximo)
	_proximo.focus_neighbor_right = _proximo.get_path_to(_botao_hoje)
	_botao_hoje.focus_neighbor_left = _botao_hoje.get_path_to(_proximo)
	for b in [_anterior, _proximo, _botao_hoje]:
		b.focus_neighbor_bottom = b.get_path_to(dia)
	for i in acoes.size():
		var a := acoes[i]
		a.focus_neighbor_left = a.get_path_to(dia)
		a.focus_neighbor_top = a.get_path_to(acoes[i - 1] if i > 0 else _botao_hoje)
		a.focus_neighbor_bottom = a.get_path_to(acoes[i + 1] if i + 1 < acoes.size() else _fechar)
	_voltar.focus_neighbor_top = _voltar.get_path_to(dia)
	_voltar.focus_neighbor_right = _voltar.get_path_to(_fechar)
	_fechar.focus_neighbor_left = _fechar.get_path_to(_voltar)
	_fechar.focus_neighbor_top = _fechar.get_path_to(acoes[-1] if not acoes.is_empty() else dia)

func _evento_atual(id: String, dia: int) -> Dictionary:
	for e in Agenda.eventos(Game.state, dia):
		if str(e["id"]) == id:
			return e
	return {}

func _executar(id: String, acao: String, dia: int) -> void:
	if _saindo:
		return
	var e := _evento_atual(id, dia)
	if e.is_empty() or str(e["acao"]) != acao or Game.acao_bloqueada_pela_pausa() or Consequencias.encerrado(Game.state):
		_recusar()
		return
	var ref := str(e["ref"])
	match acao:
		"daily":
			if Game.acao_trabalho("entrar_daily"):
				_abrir_trabalho()
			else:
				_recusar()
		"iniciar", "expediente":
			var contrato_id := EntradaTrabalho.id_de(Game.state)
			if not bool(Game.entrada_trabalho_controlador().call("abrir_contrato", "agenda", contrato_id)):
				_recusar()
		"transporte":
			celular.abrir_app("transporte")
		"entrevista":
			Game.entrevista_candidatura = ref
			_ir(CENA_ENTREVISTA)
		"teste":
			Game.teste_candidatura = ref
			_ir(CENA_TESTE)
		"proposta":
			celular.abrir_app("empregos")
		"pagar":
			var c := Banco.conta(Game.state, ref)
			celular.confirmar(_texto("confirmar_pagamento"),
				_texto("confirmar_pagamento_texto") % [str(c.get("nome", "")), Finance.formatar_moeda(int(c.get("valor", 0)), Game.state.moeda)],
				_pagar.bind(id, dia, ref), _texto("pagar"))

func _pagar(id: String, dia: int, ref: String) -> void:
	if not is_inside_tree():
		return
	var e := _evento_atual(id, dia)
	if e.is_empty() or str(e["acao"]) != "pagar" or not Game.pagar_conta(ref):
		_recusar()
		return
	_atualizar(true)
	mostrar_aviso(_texto("pagamento_feito"))

func _recusar() -> void:
	_atualizar(true)
	mostrar_aviso(_texto("bloqueado"))

func _abrir_trabalho() -> void:
	var atual := get_tree().current_scene
	if atual and atual.scene_file_path == CENA_TRABALHO:
		_saindo = true
		celular.fechar()
		return
	_ir(CENA_TRABALHO)

func _ir(caminho: String) -> void:
	_saindo = true
	Transicao.ir_para(caminho)
