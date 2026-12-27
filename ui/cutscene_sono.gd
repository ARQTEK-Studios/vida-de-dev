class_name CutsceneSono
extends CutsceneAutocuidado
## Sono V1 em primeira pessoa. Reaproveita o palco e os sinais de CutsceneAutocuidado.
## Só visual: avisa `escureceu` no preto completo e `concluida` ao terminar.

signal escureceu

const ENTRADA := 0.25
const REDUZIDA_INICIO_FADE := 0.6
const REDUZIDA_PRETO := 1.0
const REDUZIDA_FIM := 1.2

var dados: Dictionary = {}
var tempo := 0.0
var reduzida := false
var suspensa := false
var sem_foco := false

var _config: Dictionary = {}
var _camera: Node2D
var _interior: Sprite2D
var _coberta: Sprite2D
var _vista: TextureRect
var _olhos: ColorRect
var _material: ShaderMaterial
var _escureceu := false
var _descartar_quadro := false


func preparar(resolucao: Dictionary) -> void:
	name = "CutsceneSono"
	dados = resolucao.duplicate(true)
	_config = CatalogoSono.layout()
	get_node("Faixas").name = "Fundo"
	_camera = Node2D.new()
	_camera.name = "Camera"
	var escala_quarto := float(_config.get("room_scale", 1.12))
	_camera.scale = Vector2.ONE * escala_quarto
	_palco.add_child(_camera)

	var quartos: Dictionary = _config.get("rooms", {})
	var info: Dictionary = quartos.get(str(dados.get("quarto", "neutro")), quartos.get("neutro", {}))
	var r: Array = info.get("window", [300, 84, 243, 169])
	var janela := Control.new()
	janela.name = "Janela"
	janela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	janela.clip_contents = true
	janela.position = Vector2(float(r[0]), float(r[1]))
	janela.size = Vector2(float(r[2]), float(r[3]))
	_camera.add_child(janela)
	_vista = TextureRect.new()
	_vista.name = "Paisagem"
	_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vista.stretch_mode = TextureRect.STRETCH_SCALE
	_vista.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_vista.texture = _carregar(str(dados.get("caminho_paisagem", "")))
	janela.add_child(_vista)
	if _vista.texture != null:
		var original := _vista.texture.get_size()
		var fator := maxf(janela.size.x / original.x, janela.size.y / original.y)
		_vista.size = original * fator
		_vista.position = ((janela.size - _vista.size) * 0.5).round()
		# O arredondamento não pode abrir fresta nas bordas da janela.
		_vista.position = _vista.position.min(Vector2.ZERO)
		if _vista.position.x + _vista.size.x < janela.size.x:
			_vista.position.x = janela.size.x - _vista.size.x
		if _vista.position.y + _vista.size.y < janela.size.y:
			_vista.position.y = janela.size.y - _vista.size.y

	_interior = _sprite("Interior", str(dados.get("caminho_quarto", "")))
	_camera.add_child(_interior)
	# O interior já tem a luz quente pintada; de dia recebe só o ajuste leve do pacote.
	_interior.modulate = Paleta.SONO_INTERIOR_DIA if str(dados.get("periodo", "dia")) == "dia" else Color.WHITE
	_coberta = _sprite("Coberta", str(dados.get("caminho_coberta", "")))
	_palco.add_child(_coberta)

	_olhos = ColorRect.new()
	_olhos.name = "Olhos"
	_olhos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_olhos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_material = ShaderMaterial.new()
	_material.shader = load("res://ui/cutscene_sono.gdshader") as Shader
	_olhos.material = _material
	add_child(_olhos)
	move_child(_olhos, _escuro.get_index())

	_palco.add_child(_player)
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_duracao = float(_config.get("duration_seconds", 6.4))
	var lib := AnimationLibrary.new()
	lib.add_animation("dormir", _criar_animacao())
	_player.add_animation_library("", lib)
	resized.connect(_ajustar)
	_ajustar()


func _carregar(caminho: String) -> Texture2D:
	if caminho.is_empty() or not ResourceLoader.exists(caminho):
		return null
	return load(caminho) as Texture2D


func _sprite(nome: String, caminho: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = nome
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.texture = _carregar(caminho)
	return s


func _vetor(chave: String) -> Vector2:
	var v: Array = _config[chave]
	return Vector2(float(v[0]), float(v[1]))


func _criar_animacao() -> Animation:
	var anim := Animation.new()
	anim.length = _duracao
	anim.loop_mode = Animation.LOOP_NONE
	var inicio := _vetor("room_start")
	var repouso := _vetor("room_rest")
	var coberta_inicio := float(_config["blanket_start_y"])
	var coberta_repouso := float(_config["blanket_rest_y"])
	var camera := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(camera, NodePath("Camera:position"))
	anim.track_set_interpolation_type(camera, Animation.INTERPOLATION_LINEAR)
	var coberta := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(coberta, NodePath("Coberta:position"))
	anim.track_set_interpolation_type(coberta, Animation.INTERPOLATION_LINEAR)
	# Chaves monotônicas até o repouso, sem ultrapassar as bordas da tela.
	for i in range(25):
		var t := float(i) / 10.0
		var p := smoothstep(0.0, 1.0, t / 2.4)
		anim.track_insert_key(camera, t, inicio.lerp(repouso, p).round())
		anim.track_insert_key(coberta, t, Vector2(0, roundf(lerpf(coberta_inicio, coberta_repouso, p))))
	anim.track_insert_key(camera, _duracao, repouso)
	anim.track_insert_key(coberta, 3.2, Vector2(0, coberta_repouso - 2.0))
	anim.track_insert_key(coberta, 4.0, Vector2(0, coberta_repouso))
	anim.track_insert_key(coberta, _duracao, Vector2(0, coberta_repouso))
	return anim


func _enter_tree() -> void:
	_ajustar.call_deferred()


func _ajustar() -> void:
	if _palco == null or not is_inside_tree():
		return
	var tela := size if size.x > 0.0 and size.y > 0.0 else get_viewport_rect().size
	var fator := minf(tela.x / TELA.x, tela.y / TELA.y)
	_palco.pivot_offset = TELA * 0.5
	_palco.scale = Vector2.ONE * fator


func iniciar(reduzir_movimento: bool) -> void:
	if _ativa or _encerrada:
		return
	_ativa = true
	reduzida = reduzir_movimento
	tempo = 0.0
	grab_focus()
	_player.play("dormir")
	_player.seek(0.0, true)
	_aplicar_visual()
	var cfg := get_node_or_null("/root/Settings")
	if cfg != null and not cfg.is_connected("mudou", _configuracao_mudou):
		cfg.connect("mudou", _configuracao_mudou)


func _configuracao_mudou() -> void:
	var cfg := get_node_or_null("/root/Settings")
	if cfg == null or not _ativa or reduzida or not bool(cfg.get("reduzir_movimento")):
		return
	# Passa para a variante estática sem repetir o que já aconteceu.
	reduzida = true
	tempo = REDUZIDA_PRETO if _escureceu else 0.2
	_aplicar_visual()


func instante_preto() -> float:
	return REDUZIDA_PRETO if reduzida else float(_config.get("close_end_seconds", 6.0))


func fim() -> float:
	return REDUZIDA_FIM if reduzida else _duracao


func congelada() -> bool:
	if suspensa or sem_foco:
		return true
	if not is_inside_tree():
		return true
	var jogo := get_node_or_null("/root/Game")
	return get_tree().paused or (jogo != null and bool(jogo.call("pausa_manual")))


func _process(delta: float) -> void:
	if not _ativa or _encerrada:
		return
	if congelada():
		return
	if _descartar_quadro:
		_descartar_quadro = false
		return
	avancar(delta)


func avancar(delta: float) -> void:
	if not _ativa or _encerrada or congelada():
		return
	var proximo := minf(tempo + maxf(delta, 0.0), fim())
	if not _escureceu and proximo >= instante_preto():
		tempo = instante_preto()
		_escureceu = true
		_aplicar_visual()
		escureceu.emit()
		# Um quadro preto é apresentado antes de devolver o controle.
		return
	tempo = proximo
	_aplicar_visual()
	if tempo >= fim():
		_concluir()


func _aplicar_visual() -> void:
	if _camera == null:
		return
	var preto := instante_preto()
	if reduzida:
		_camera.position = _vetor("room_rest")
		_coberta.position = Vector2(0, float(_config["blanket_rest_y"]))
		_material.set_shader_parameter("abertura", 0.0 if tempo >= preto else 1.0)
		if tempo < 0.2:
			_escuro.modulate.a = 1.0 - tempo / 0.2
		elif tempo < REDUZIDA_INICIO_FADE:
			_escuro.modulate.a = 0.0
		else:
			_escuro.modulate.a = clampf((tempo - REDUZIDA_INICIO_FADE) / (REDUZIDA_PRETO - REDUZIDA_INICIO_FADE), 0.0, 1.0)
		return
	_player.seek(minf(tempo, _duracao), true)
	var inicio := float(_config.get("close_start_seconds", 4.0))
	var p := clampf((tempo - inicio) / (preto - inicio), 0.0, 1.0)
	_material.set_shader_parameter("abertura", 1.0 - p)
	_escuro.modulate.a = 1.0 - clampf(tempo / ENTRADA, 0.0, 1.0)
	if tempo >= preto:
		_escuro.modulate.a = 1.0


func abertura() -> float:
	return float(_material.get_shader_parameter("abertura")) if _material != null else 0.0


func tempo_decorrido() -> float:
	return tempo


func duracao_planejada(reduzir_movimento: bool) -> float:
	return REDUZIDA_FIM if reduzir_movimento else _duracao


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			suspensa = true
		NOTIFICATION_APPLICATION_RESUMED:
			suspensa = false
			_descartar_quadro = true
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			sem_foco = true
		NOTIFICATION_APPLICATION_FOCUS_IN:
			sem_foco = false
			_descartar_quadro = true


func _concluir() -> void:
	if _encerrada:
		return
	_encerrada = true
	_ativa = false
	_player.stop()
	concluida.emit()


func cancelar() -> void:
	super.cancelar()


func _input(event: InputEvent) -> void:
	if _ativa and not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()


func liberar() -> void:
	if _player != null:
		_player.stop()
	if _interior != null:
		_interior.texture = null
	if _coberta != null:
		_coberta.texture = null
	if _vista != null:
		_vista.texture = null
	if _olhos != null:
		_olhos.material = null
	_material = null


func _exit_tree() -> void:
	var cfg := get_node_or_null("/root/Settings")
	if cfg != null and cfg.is_connected("mudou", _configuracao_mudou):
		cfg.disconnect("mudou", _configuracao_mudou)
	liberar()
