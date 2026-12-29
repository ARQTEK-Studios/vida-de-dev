extends Control
## Apresentação do D20 V1, adaptada do pacote de arte. Recebe um resultado registrado.
## Não sorteia, não grava e não aplica consequências.

signal revelado(attempt_id: String)

const Motor := preload("res://core/motor_d20.gd")
const Pal := preload("res://ui/paleta.gd")
const DIR := "res://assets/art/ui/d20_v1/"
# Chaves do motor -> nomes dos arquivos de efeito do pacote.
const EFEITOS := {
	"sucesso": "sucesso",
	"sucesso_critico": "critico_sucesso",
	"falha": "falha",
	"falha_critica": "critico_falha",
}

static var _manifesto: Dictionary = {}

var tentativa: Dictionary = {}
var tempo := 0.0
var rodando := false
var finalizado := false
var fase := ""
var quadro := -1
var face_exibida := 0

var _dado: TextureRect
var _fx: TextureRect
var _plataforma: TextureRect
var _palco: Control
var _status: Label
var _conta: Label
var _motivo: Label
var _rolagem: Texture2D
var _assentar: Texture2D
var _efeito: Texture2D
var _final: Texture2D
var _sem_foco := false


static func manifesto() -> Dictionary:
	if _manifesto.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "manifest.json"))
		if d is Dictionary:
			_manifesto = d
	return _manifesto


static func textura(arquivo: String) -> Texture2D:
	var caminho := DIR + arquivo
	if ResourceLoader.exists(caminho):
		return load(caminho) as Texture2D
	return null


static func icone(nome: String) -> Texture2D:
	if nome.is_empty() or not nome in ["alerta", "canary", "check", "dado", "urgente", "validar"]:
		return null
	return textura("icone_%s.png" % nome)


static func textura_face(face: int) -> Texture2D:
	var f: Dictionary = manifesto()["face"]
	return textura(str(f["pattern"]) % face)


static func cor(outcome: String) -> Color:
	match outcome:
		"sucesso":
			return Pal.VERDE
		"sucesso_critico":
			return Pal.AMARELO
		"falha":
			return Pal.ROSA
		"falha_critica":
			return Pal.VERMELHO
	return Pal.PAPEL


static func sinal(n: int) -> String:
	if n < 0:
		return "−%d" % absi(n)
	return "+%d" % n


static func imagem(tex: Texture2D, tamanho: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.custom_minimum_size = tamanho
	t.size = tamanho
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func duracao(parte: String) -> float:
	return float(manifesto()["timeline_seconds"][parte])


func duracao_total() -> float:
	return duracao("roll") + duracao("settle") + duracao("reveal") + duracao("fx")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var coluna := VBoxContainer.new()
	coluna.name = "Coluna"
	coluna.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	coluna.add_theme_constant_override("separation", 0)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(coluna)

	_status = _label("Resultado", 28)
	_status.custom_minimum_size.y = 30
	coluna.add_child(_status)

	_palco = Control.new()
	_palco.name = "PalcoDado"
	_palco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(_palco)

	_plataforma = imagem(textura("plataforma.png"), Vector2.ZERO)
	_plataforma.name = "Plataforma"
	_palco.add_child(_plataforma)
	_dado = imagem(null, Vector2.ZERO)
	_dado.name = "SpriteDado"
	_palco.add_child(_dado)
	_fx = imagem(null, Vector2.ZERO)
	_fx.name = "Efeito"
	_palco.add_child(_fx)
	_palco.resized.connect(_posicionar)

	_conta = _label("Conta", 23)
	_conta.custom_minimum_size.y = 27
	coluna.add_child(_conta)
	_motivo = _label("Motivo", 17)
	_motivo.custom_minimum_size.y = 20
	_motivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_motivo.add_theme_color_override("font_color", Pal.CINZA_CLARO)
	coluna.add_child(_motivo)
	set_process(false)


func _label(nome: String, tamanho: int) -> Label:
	var l := Label.new()
	l.name = nome
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_constant_override("line_spacing", 0)
	l.add_theme_color_override("font_color", Pal.PAPEL)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _posicionar() -> void:
	var celula := Vector2(float(manifesto()["cell"][0]), float(manifesto()["cell"][1]))
	var centro := floorf(_palco.size.x / 2.0)
	# A base do sprite é transparente; a plataforma fica atrás dela.
	var topo := clampf(floorf((_palco.size.y - 216.0) / 2.0), 0.0, 40.0)
	_dado.size = celula
	_dado.position = Vector2(centro - celula.x / 2.0, topo)
	_fx.size = celula
	_fx.position = _dado.position
	_plataforma.size = Vector2(264, 66)
	_plataforma.position = Vector2(centro - 132.0, minf(topo + 148.0, maxf(0.0, _palco.size.y - 66.0)))


func _tile(tex: Texture2D, indice: int, parte: String) -> AtlasTexture:
	var m := manifesto()
	var cols := int(m[parte]["columns"])
	var celula := Vector2(float(m["cell"][0]), float(m["cell"][1]))
	var tile := AtlasTexture.new()
	tile.atlas = tex
	tile.region = Rect2(Vector2(posmod(indice, cols), floori(float(indice) / float(cols))) * celula, celula)
	tile.filter_clip = true
	return tile


## imediato: reabertura ou carregamento de uma tentativa já resolvida.
func apresentar(payload: Dictionary, reduzir_movimento := false, imediato := false) -> bool:
	if not is_node_ready() or rodando:
		return false
	if not Motor.validar_payload(payload):
		return false
	if not tentativa.is_empty() and str(tentativa["id"]) == str(payload["id"]):
		return false
	tentativa = payload.duplicate(true)
	var m := manifesto()
	var face := int(tentativa["face"])
	_final = textura_face(face)
	tempo = 0.0
	finalizado = false
	rodando = true
	face_exibida = 0
	_fx.texture = null
	_posicionar()
	if reduzir_movimento or imediato:
		pular()
	else:
		_rolagem = textura(str(m["roll"]["file"]))
		_assentar = textura(str(m["settle"]["pattern"]) % face)
		_efeito = textura(str(m["fx"]["pattern"]) % str(EFEITOS[str(tentativa["outcome"])]))
		avancar(0.0)
		set_process(true)
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_sem_foco = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_sem_foco = false


func pausado() -> bool:
	if _sem_foco:
		return true
	if not is_inside_tree():
		return false
	var game := get_tree().root.get_node_or_null("Game")
	if game == null:
		return false
	if game.pausa_manual():
		return true
	for motivo in ["daily", "entrada_modal", "gate", "reuniao"]:
		if game.tem_motivo(motivo):
			return true
	return false


func _process(delta: float) -> void:
	if not rodando:
		return
	var settings := get_tree().root.get_node_or_null("Settings")
	if settings != null and bool(settings.reduzir_movimento):
		pular()
		return
	if pausado():
		return
	avancar(delta)


func avancar(delta: float) -> void:
	if not rodando:
		return
	tempo += maxf(0.0, delta)
	var m := manifesto()
	var t := tempo
	var face := int(tentativa["face"])
	var modificador := int(tentativa["modificador"])
	if t < duracao("roll"):
		fase = "rolagem"
		var x := t / duracao("roll")
		# Começa rápido e desacelera até o último quadro, que liga ao assentamento.
		var progresso := 1.3 * x - 0.3 * x * x
		_mostrar("roll", _rolagem, mini(int(m["roll"]["frames"]) - 1, floori(progresso * float(m["roll"]["frames"]))))
		_status.text = Motor.texto("rolando")
		_conta.text = Motor.texto("aguardando")
		_conta.add_theme_color_override("font_color", Pal.CINZA_CLARO)
		return
	t -= duracao("roll")
	if t < duracao("settle"):
		fase = "assentamento"
		var i := mini(int(m["settle"]["frames"]) - 1, floori(t / duracao("settle") * float(m["settle"]["frames"])))
		_mostrar("settle", _assentar, i)
		_status.text = Motor.texto("assentando")
		return
	t -= duracao("settle")
	if t < duracao("reveal"):
		fase = "revelacao"
		quadro = -1
		_dado.texture = _final
		face_exibida = face
		_status.text = Motor.texto("face_revelada") % face
		if t < duracao("reveal") * 0.5:
			_conta.text = str(face)
		else:
			_conta.text = Motor.texto("conta_parcial") % [face, sinal(modificador)]
		_conta.add_theme_color_override("font_color", Pal.PAPEL)
		return
	t -= duracao("reveal")
	_renderizar_resultado()
	if t >= duracao("fx"):
		_finalizar()
		return
	fase = "efeito"
	quadro = mini(int(m["fx"]["frames"]) - 1, floori(t / duracao("fx") * float(m["fx"]["frames"])))
	_fx.texture = _tile(_efeito, quadro, "fx")


func _mostrar(parte: String, tex: Texture2D, indice: int) -> void:
	if quadro == indice and _dado.texture is AtlasTexture and (_dado.texture as AtlasTexture).atlas == tex:
		return
	quadro = indice
	_dado.texture = _tile(tex, indice, parte)


func _renderizar_resultado() -> void:
	var face := int(tentativa["face"])
	var modificador := int(tentativa["modificador"])
	var outcome := str(tentativa["outcome"])
	_dado.texture = _final
	face_exibida = face
	_status.text = Motor.texto(outcome)
	_status.add_theme_color_override("font_color", cor(outcome))
	var operacao := ("− %d" % absi(modificador)) if modificador < 0 else ("+ %d" % modificador)
	_conta.text = Motor.texto("conta") % [face, operacao, face + modificador, int(tentativa["cd"])]
	_conta.add_theme_color_override("font_color", cor(outcome))
	_motivo.text = Motor.motivo_resultado(tentativa)


func pular() -> void:
	if not rodando:
		return
	_renderizar_resultado()
	_finalizar()


func _finalizar() -> void:
	if finalizado:
		return
	finalizado = true
	rodando = false
	fase = "final"
	quadro = -1
	_fx.texture = null
	_rolagem = null
	_assentar = null
	_efeito = null
	set_process(false)
	revelado.emit(str(tentativa["id"]))
