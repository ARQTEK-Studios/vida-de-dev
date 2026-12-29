extends CanvasLayer
## Escolha do fim do expediente, reunião de horas extras e pedido de banco.
## Só apresenta. As regras ficam em JornadaFlexivel, BancoHoras e RpgSocial.

var _fundo: Control
var _painel: PanelContainer
var _titulo: Label
var _texto: Label
var _rolagem: ScrollContainer
var _botoes: VBoxContainer
var _modo := ""
var _palco: Control
var _chamada: Control
var _ao_fechar_salario: Callable
## Só para verificadores: face fixa da negociação salarial.
var dado_teste := 0


func _ready() -> void:
	layer = 80
	_fundo = Control.new()
	_fundo.theme = UiTheme.tema
	_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_fundo)
	var sombra := ColorRect.new()
	sombra.color = Color(Paleta.FUNDO_TERMINAL, 0.78)
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sombra.mouse_filter = Control.MOUSE_FILTER_STOP
	_fundo.add_child(sombra)
	_painel = PanelContainer.new()
	_painel.theme_type_variation = "Janela"
	_painel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_painel.offset_left = -260
	_painel.offset_top = -168
	_painel.offset_right = 260
	_painel.offset_bottom = 168
	_fundo.add_child(_painel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_painel.add_child(col)
	_titulo = Label.new()
	_titulo.theme_type_variation = "Titulo"
	_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_titulo)
	_texto = Label.new()
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_texto)
	_rolagem = ScrollContainer.new()
	_rolagem.custom_minimum_size = Vector2(0, 200)
	_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_rolagem)
	_botoes = VBoxContainer.new()
	_botoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_botoes.add_theme_constant_override("separation", 6)
	_rolagem.add_child(_botoes)
	_palco = Control.new()
	_palco.name = "PalcoSalario"
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_palco.offset_left = -422
	_palco.offset_top = -195
	_palco.offset_right = 422
	_palco.offset_bottom = 195
	_fundo.add_child(_palco)
	visible = false
	_fundo.visible = false
	if Game.tempo_mudou.is_connected(_atualizar) == false:
		Game.tempo_mudou.connect(_atualizar)
	if Game.evento.is_connected(_ao_evento) == false:
		Game.evento.connect(_ao_evento)
	_atualizar(Game.state)


func _ao_evento(_nome: String) -> void:
	_atualizar(Game.state)


func _mostrar_camada(ligar: bool) -> void:
	visible = ligar
	if _fundo:
		_fundo.visible = ligar


func _atualizar(_s: GameState) -> void:
	var s := Game.state
	if s == null:
		_mostrar_camada(false)
		return
	if _modo in ["resultado", "banco", "salario"]:
		return
	# Uma decisão obrigatória ainda possível vem antes do fim do expediente.
	EventosDinamicos.expirar_sem_saida(s)
	if not EventosDinamicos.decisao_obrigatoria(s).is_empty():
		_mostrar_camada(false)
		return
	if JornadaFlexivel.decisao_pendente(s):
		_mostrar("fim", RpgSocial.texto("hora_extra"), "O horário da jornada terminou.")
		return
	if BancoHoras.reuniao_pendente(s):
		var c := BancoHoras.conjunto_aberto(s)
		_mostrar("horas", RpgSocial.texto("reuniao_horas"),
			"Há %d min de hora extra pendentes. A conversa com o gestor decide pagamento, banco ou o próximo ciclo." % int(c.get("minutos", 0)))
		return
	_mostrar_camada(false)


func _mostrar(modo: String, titulo: String, texto: String) -> void:
	_modo = modo
	_titulo.text = titulo
	_texto.text = texto
	_limpar_botoes()
	if modo == "fim":
		_botao(RpgSocial.texto("encerrar"), _encerrar)
		_botao(RpgSocial.texto("continuar"), _continuar)
	elif modo == "horas":
		_botao("Conversar com o gestor", _negociar)
	_mostrar_camada(true)
	_focar()


func _limpar_botoes() -> void:
	for filho in _botoes.get_children():
		filho.queue_free()


func _botao(texto: String, acao: Callable) -> void:
	var b := Button.new()
	b.text = texto
	b.theme_type_variation = "Primario"
	b.custom_minimum_size = Vector2(0, 36)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(acao)
	_botoes.add_child(b)


func _focar() -> void:
	if _botoes.get_child_count() == 0:
		return
	var primeiro := _botoes.get_child(0) as Button
	if primeiro:
		primeiro.call_deferred("grab_focus")


func _encerrar() -> void:
	Game.acao_trabalho("encerrar")
	_modo = ""
	_atualizar(Game.state)


func _continuar() -> void:
	Game.acao_trabalho("continuar_hora_extra")
	_modo = ""
	_atualizar(Game.state)


func _negociar() -> void:
	var r := Game.negociar_horas_extras()
	_modo = "resultado"
	_texto.text = str(r.get("mensagem", r.get("motivo", "")))
	_limpar_botoes()
	_botao("Fechar", func():
		_modo = ""
		_atualizar(Game.state))
	_mostrar_camada(true)
	_focar()


func abrir_banco() -> void:
	if Game.state == null or not BancoHoras.ativa():
		return
	_modo = "banco"
	_titulo.text = RpgSocial.texto("banco_titulo")
	var d := BancoHoras.estado(Game.state)
	_texto.text = "Saldo: %d min. Peça autorização ao gestor." % int(d.get("saldo_minutos", 0))
	_limpar_botoes()
	_botao("Entrar 60 min mais tarde", _pedir.bind("entrar_tarde", 60))
	_botao("Sair 60 min mais cedo", _pedir.bind("sair_cedo", 60))
	_botao("Folga parcial (120 min)", _pedir.bind("folga_parcial", 120))
	_botao("Folga de um dia (480 min)", _pedir.bind("folga_dia", 480))
	_botao("Fechar", func():
		_modo = ""
		_mostrar_camada(false))
	_mostrar_camada(true)
	_focar()


## Abre a Videochamada V3 da negociação salarial por cima do celular.
func abrir_salario(ao_fechar := Callable()) -> Control:
	if Game.state == null or _chamada != null or not bool(NegociacaoSalarial.resumo(Game.state)["disponivel"]):
		return null
	_modo = "salario"
	_ao_fechar_salario = ao_fechar
	_painel.visible = false
	_mostrar_camada(true)
	Game.pausar("negociacao_salarial", Game.TIPO_AUTOMATICA)
	_chamada = load("res://ui/videochamada_trabalho.gd").new()
	_chamada.name = "ChamadaSalario"
	_chamada.set("dado_teste", dado_teste)
	_palco.add_child(_chamada)
	_chamada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chamada.connect("salario_encerrado", _fechar_salario)
	_chamada.call("abrir_salario")
	return _chamada


## Abre a Videochamada V3 da avaliação de promoção (ADR 0038).
func abrir_promocao(cargo: String, ao_fechar := Callable()) -> Control:
	if Game.state == null or _chamada != null or not bool(Promocoes.resumo(Game.state)["disponivel"]):
		return null
	if not Promocoes.transicoes(Promocoes.cargo_atual(Game.state)).has(cargo):
		return null
	_modo = "salario"
	_ao_fechar_salario = ao_fechar
	_painel.visible = false
	_mostrar_camada(true)
	Game.pausar("promocao", Game.TIPO_AUTOMATICA)
	_chamada = load("res://ui/videochamada_trabalho.gd").new()
	_chamada.name = "ChamadaPromocao"
	_chamada.set("dado_teste", dado_teste)
	_palco.add_child(_chamada)
	_chamada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chamada.connect("salario_encerrado", _fechar_salario)
	_chamada.call("abrir_promocao", cargo)
	return _chamada


## Abre a Videochamada V3 do refinamento (ADR 0039).
func abrir_refinamento(ao_fechar := Callable()) -> Control:
	if Game.state == null or _chamada != null:
		return null
	var a := ContinuidadeExpediente.refinamento_disponivel(Game.state)
	if a.is_empty() or not str(a["motivo"]).is_empty():
		return null
	_modo = "salario"
	_ao_fechar_salario = ao_fechar
	_painel.visible = false
	_mostrar_camada(true)
	Game.pausar("refinamento", Game.TIPO_AUTOMATICA)
	_chamada = load("res://ui/videochamada_trabalho.gd").new()
	_chamada.name = "ChamadaRefinamento"
	_chamada.set("dado_teste", dado_teste)
	_palco.add_child(_chamada)
	_chamada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chamada.connect("salario_encerrado", _fechar_salario)
	_chamada.call("abrir_refinamento")
	return _chamada


func chamada_salario() -> Control:
	return _chamada


func _fechar_salario() -> void:
	if _chamada == null:
		return
	var pausa := "promocao" if _chamada.name == "ChamadaPromocao" else "negociacao_salarial"
	if _chamada.name == "ChamadaRefinamento":
		pausa = "refinamento"
	_palco.remove_child(_chamada)
	_chamada.queue_free()
	_chamada = null
	_painel.visible = true
	_modo = ""
	Game.retomar(pausa)
	_atualizar(Game.state)
	if _ao_fechar_salario.is_valid():
		_ao_fechar_salario.call()
	_ao_fechar_salario = Callable()


func _pedir(tipo: String, minutos: int) -> void:
	var r := Game.solicitar_banco_horas(tipo, Game.state.dia + 1, minutos)
	_texto.text = str(r.get("mensagem", r.get("motivo", "")))
