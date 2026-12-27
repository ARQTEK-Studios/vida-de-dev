extends CanvasLayer
## Coordena uma apresentação de Sono V1 para qualquer ponto de entrada.
## A regra continua em Game.dormir(); esta camada só adia a chamada até o preto completo.

var cena: CutsceneSono
var dono: Node
var ao_terminar: Callable
var aplicado := false

var _estado: GameState
var _dia := 0
var _ocultos: Array[Dictionary] = []
var _encerrado := false
var _adquiriu_pausa := false
var _falhou := false
var _saindo := false
var _foco: WeakRef


func abrir(origem: Node, termino: Callable) -> void:
	name = "FluxoSono"
	layer = 85
	process_mode = Node.PROCESS_MODE_ALWAYS
	dono = origem
	ao_terminar = termino
	_estado = Game.state
	_dia = Game.state.dia
	var moradia := CatalogoSono.MORADIA_JOGAVEL
	var compositor := _compositor(dono)
	if compositor != null:
		moradia = compositor.moradia
	cena = CutsceneSono.new()
	cena.preparar(CatalogoSono.resolver(Game.state, moradia))
	add_child(cena)
	cena.escureceu.connect(_aplicar)
	cena.concluida.connect(_terminar)
	dono.add_child(self)
	var foco := get_viewport().gui_get_focus_owner()
	if foco != null:
		_foco = weakref(foco)
		foco.release_focus()
	_adquiriu_pausa = true
	Game.cutscene_iniciar()
	_ocultar_interface()
	cena.iniciar(Settings.reduzir_movimento)


func _compositor(no: Node) -> CompositorMoradia:
	if no is CompositorMoradia:
		return no as CompositorMoradia
	for filho in no.get_children():
		var achado := _compositor(filho)
		if achado != null:
			return achado
	return null


func _ocultar(no: Node) -> void:
	if no == self or no == dono:
		return
	if no is CanvasItem or no is CanvasLayer:
		var visivel := bool(no.get("visible"))
		for item in _ocultos:
			if item["ref"].get_ref() == no:
				if visivel:
					item["visivel"] = true
					no.set("visible", false)
				return
		_ocultos.append({"ref": weakref(no), "visivel": visivel})
		no.set("visible", false)


func _ocultar_interface() -> void:
	for filho in dono.get_children():
		if filho != self:
			_ocultar(filho)
	# Camadas globais (toasts, convites) e o celular, que desenha em CanvasLayer próprio.
	for no in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var camada := no as CanvasLayer
		if camada != self and camada.layer < 90:
			_ocultar(camada)


func _restaurar() -> void:
	for item in _ocultos:
		var no: Node = item["ref"].get_ref() as Node
		if is_instance_valid(no):
			no.set("visible", bool(item["visivel"]))
	_ocultos.clear()
	if _foco != null:
		var foco := _foco.get_ref() as Control
		if is_instance_valid(foco) and foco.is_inside_tree() and foco.is_visible_in_tree():
			foco.grab_focus()


func _aplicar() -> void:
	if _encerrado or aplicado:
		return
	aplicado = true
	if Game.state == _estado and Game.state.dia == _dia and Game.pode_iniciar_sono():
		Game.aplicar_sono_da_cutscene()
		if is_inside_tree() and not _encerrado:
			_ocultar_interface()
	else:
		_falhou = true


func _terminar() -> void:
	if _encerrado:
		return
	var sucesso := aplicado and not _falhou
	var callback := ao_terminar
	_limpar()
	if callback.is_valid():
		callback.call(sucesso)
	if sucesso and is_instance_valid(dono) and dono.is_inside_tree():
		Game.mostrar_descanso_pendente(dono)


## Interrupção antes do preto: nada é aplicado. Depois do preto: o sono já salvo permanece.
func interromper() -> void:
	if _encerrado:
		return
	if is_instance_valid(cena):
		cena.cancelar()
	var sucesso := aplicado and not _falhou
	var callback := ao_terminar
	_limpar()
	if _saindo or not is_instance_valid(dono) or not dono.is_inside_tree():
		Game.descanso_pendente = {}
		return
	if not sucesso and callback.is_valid():
		callback.call(false)
	elif sucesso:
		# O sono já ocorreu; conclui o retorno sem reaplicar a regra.
		if callback.is_valid():
			callback.call(true)
		Game.mostrar_descanso_pendente(dono)


func _limpar() -> void:
	if _encerrado:
		return
	_encerrado = true
	_restaurar()
	if _adquiriu_pausa:
		_adquiriu_pausa = false
		Game.cutscene_finalizar()
	Game.liberar_fluxo_sono(self)
	if is_instance_valid(cena):
		cena.liberar()
	visible = false
	if not _saindo and get_parent() != null and is_inside_tree():
		get_parent().remove_child(self)
	queue_free()


func _exit_tree() -> void:
	if _encerrado:
		return
	_saindo = true
	interromper()
