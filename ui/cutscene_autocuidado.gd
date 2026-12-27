class_name CutsceneAutocuidado
extends Control
## Cutscene decorativa de autocuidado (contrato em ADR 0026, revisão 2026-12-27).
## Só mostra: não toca em saldo, tempo, indicadores nem save. Quem a abre aplica a regra
## da atividade ao receber `concluida` (uma vez). Sem interação: bloqueia toque, clique e
## tecla enquanto estiver aberta. Tela lógica 844×390, centralizada com faixas pretas.
##
## configurar(dados):
##   fundo: Texture2D (estático)
##   atores: Array[{nome, textura, offset: Vector2, posicao: Vector2}] (primeiro plano)
##   animacao: Animation (caminhos "<nome>:position"), duracao: float
##   transicao: float (entrada e saída, cada; até 1 s)
##   estatica: float (duração da prévia parada com "Reduzir movimento")
signal concluida
signal cancelada

const TELA := Vector2(844, 390)
const TRANSICAO_MAXIMA := 1.0

var _palco: Control
var _escuro: ColorRect
var _player: AnimationPlayer
var _duracao := 8.0
var _transicao := 0.4
var _estatica := 1.2
var _ativa := false
var _encerrada := false
var _inicio_ms := 0
var _quadro_parado: Dictionary = {}


func _init() -> void:
	name = "CutsceneAutocuidado"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo_preto := ColorRect.new()
	fundo_preto.name = "Faixas"
	fundo_preto.color = Color.BLACK
	fundo_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo_preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo_preto)
	_palco = Control.new()
	_palco.name = "Palco"
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.clip_contents = true # a base dos braços fica abaixo da tela e não aparece
	_palco.size = TELA
	_palco.set_anchors_preset(Control.PRESET_CENTER)
	_palco.offset_left = -TELA.x / 2.0
	_palco.offset_top = -TELA.y / 2.0
	_palco.offset_right = TELA.x / 2.0
	_palco.offset_bottom = TELA.y / 2.0
	add_child(_palco)
	_escuro = ColorRect.new()
	_escuro.name = "Transicao"
	_escuro.color = Color.BLACK
	_escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_escuro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_escuro)
	_player = AnimationPlayer.new()
	_player.name = "AnimationPlayer"
	_player.process_mode = Node.PROCESS_MODE_ALWAYS


func configurar(dados: Dictionary) -> void:
	var fundo := TextureRect.new()
	fundo.name = "Fundo"
	fundo.texture = dados.get("fundo", null) as Texture2D
	fundo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fundo.stretch_mode = TextureRect.STRETCH_KEEP # 844×390, sem deformação
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.size = TELA
	_palco.add_child(fundo)
	for ator in dados.get("atores", []):
		var sprite := Sprite2D.new()
		sprite.name = str(ator["nome"])
		sprite.texture = ator["textura"] as Texture2D
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.centered = false
		sprite.offset = ator.get("offset", Vector2.ZERO)
		sprite.position = ator.get("posicao", Vector2.ZERO)
		_palco.add_child(sprite)
	_palco.add_child(_player)
	var lib := AnimationLibrary.new()
	var anim := dados.get("animacao", null) as Animation
	if anim != null:
		lib.add_animation("cena", anim)
	_player.add_animation_library("", lib)
	_duracao = float(dados.get("duracao", 8.0))
	_transicao = clampf(float(dados.get("transicao", 0.4)), 0.0, TRANSICAO_MAXIMA)
	_estatica = float(dados.get("estatica", 1.2))
	_quadro_parado = dados.get("quadro_parado", {})
	_player.animation_finished.connect(_ao_terminar_animacao)


## Começa a apresentação. Com "Reduzir movimento": quadro parado breve, sem animar.
func iniciar(reduzir_movimento: bool) -> void:
	if _ativa or _encerrada:
		return
	_ativa = true
	_inicio_ms = Time.get_ticks_msec()
	grab_focus()
	if reduzir_movimento:
		_escuro.modulate.a = 0.0
		for nome in _quadro_parado:
			var no := _palco.get_node_or_null(str(nome)) as Node2D
			if no:
				no.position = _quadro_parado[nome]
		get_tree().create_timer(_estatica, true, false, true).timeout.connect(_concluir)
		return
	_escuro.modulate.a = 1.0
	var t := create_tween()
	t.set_ignore_time_scale(true)
	t.tween_property(_escuro, "modulate:a", 0.0, _transicao)
	t.tween_callback(func() -> void:
		if _player.has_animation("cena"):
			_player.play("cena")
		else:
			_ao_terminar_animacao(&""))


func _ao_terminar_animacao(_nome: StringName) -> void:
	if _encerrada:
		return
	var t := create_tween()
	t.set_ignore_time_scale(true)
	t.tween_property(_escuro, "modulate:a", 1.0, _transicao)
	t.tween_callback(_concluir)


func _concluir() -> void:
	if _encerrada:
		return
	_encerrada = true
	_ativa = false
	concluida.emit()


## Encerramento sem efeitos (saída forçada do fluxo). Nunca emite `concluida` depois.
func cancelar() -> void:
	if _encerrada:
		return
	_encerrada = true
	_ativa = false
	_player.stop()
	cancelada.emit()


func ativa() -> bool:
	return _ativa


func tempo_decorrido() -> float:
	return (Time.get_ticks_msec() - _inicio_ms) / 1000.0


func duracao_planejada(reduzir_movimento: bool) -> float:
	return _estatica if reduzir_movimento else _duracao + 2.0 * _transicao


## Nada atrás da cena recebe entrada: teclas que abririam menus também param aqui.
func _input(event: InputEvent) -> void:
	if _ativa and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch \
			or event is InputEventJoypadButton or event is InputEventAction):
		get_viewport().set_input_as_handled()


func _gui_input(_event: InputEvent) -> void:
	accept_event()
