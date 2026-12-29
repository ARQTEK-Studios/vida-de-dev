extends CanvasLayer
## Abre os eventos dinâmicos em qualquer cena de jogo, inclusive depois de carregar o save.
## Decisões obrigatórias mantêm o relógio parado pelo motivo próprio do Game.

const EV := preload("res://core/eventos_dinamicos.gd")
var _palco: Control
var _vistos: Dictionary = {}


func _ready() -> void:
	layer = 39
	_palco = Control.new()
	_palco.name = "Palco"
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_palco.offset_left = -422
	_palco.offset_top = -195
	_palco.offset_right = 422
	_palco.offset_bottom = 195
	add_child(_palco)


func painel() -> Control:
	return _palco.get_node_or_null("PainelEventos") as Control


func abrir() -> Control:
	if Game.state == null or not EV.ativa(Game.state) or Game.pausa_manual():
		return null
	var existente := painel()
	if existente != null:
		return existente
	var p: Control = load("res://ui/painel_eventos.gd").new()
	p.name = "PainelEventos"
	_palco.add_child(p)
	return p


func _cena_permitida() -> bool:
	var cena := get_tree().current_scene
	if cena == null:
		return false
	var caminho := cena.scene_file_path
	return caminho.begins_with("res://scenes/trabalho/") or caminho.begins_with("res://scenes/casa/") \
		or caminho.begins_with("res://scenes/celular/")


func _process(_delta: float) -> void:
	var s: GameState = Game.state
	if s == null or not EV.ativa(s):
		return
	var p := painel()
	if p != null:
		p.visible = not Game.pausa_manual()
		return
	if not _cena_permitida() or Game.pausa_manual() or get_tree().paused or Game.sono_em_andamento():
		return
	var j: Dictionary = s.trabalho.get("jornada", {})
	var status := str(j.get("agenda_daily", {}).get("status", ""))
	if str(j.get("fase", "")) != "quadro" or bool(j.get("fechada", false)) or status in ["convocada", "em_andamento"]:
		return
	var ev: Dictionary = EV.decisao_obrigatoria(s)
	if ev.is_empty():
		# Eventos opcionais e incidentes menores aparecem uma vez; depois ficam na lista.
		var d: Dictionary = EV.estado(s)
		for id in d.get("ordem", []):
			var outro: Dictionary = d["eventos"][id]
			if EV.aberto(outro) and str(outro["canal"]) != "daily" and not bool(outro.get("apresentado", false)) \
					and int(outro["dia"]) == s.dia:
				ev = outro
				break
	if ev.is_empty():
		return
	if Game.tem_motivo("refinamento"):
		return
	var cena := get_tree().current_scene
	for nome in ["PainelEntregas", "PainelD20"]:
		if cena.find_child(nome, true, false) != null:
			return
	var novo := abrir()
	if novo != null:
		ev["apresentado"] = true
		if str(novo.get("_ev_id")) != str(ev["id"]):
			novo.call("_abrir_evento", str(ev["id"]))
