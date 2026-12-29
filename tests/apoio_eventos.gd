extends RefCounted
## Partida com os eventos dinâmicos ligados. Cada teste desliga as flags ao terminar.

const A := preload("res://tests/apoio_entregas.gd")


static func flag(ligada: bool) -> void:
	MotorD20.dados()["feature_flags"]["eventos_v1"] = ligada
	if not ligada:
		A.flag(false)


static func partida(concluir: bool = false) -> GameState:
	flag(false)
	var s := A.partida(concluir)
	flag(true)
	return s


static func incidente(cenario: String = "monolito_replicado", estrategia: String = "direto") -> GameState:
	flag(false)
	var s := A.partida(true, true, cenario)
	A.publicar(s, 20, estrategia, true)
	flag(true)
	return s


static func criar(s: GameState, tipo: String) -> Dictionary:
	return EventosDinamicos.criar(s, tipo)


static func fazer(s: GameState, ev: Dictionary, op: String, dado: int = 0) -> Dictionary:
	return EventosDinamicos.executar(s, "decidir", {"evento": str(ev["id"]), "opcao": op}, -1, dado)


static func investigar(s: GameState, ev: Dictionary) -> void:
	for fonte in ["logs", "metricas"]:
		EventosDinamicos.executar(s, "investigar", {"evento": str(ev["id"]), "fonte": fonte})


static func ids(s: GameState, ev: Dictionary) -> Array:
	var lista: Array = []
	for op: Dictionary in EventosDinamicos.opcoes(s, ev):
		lista.append(str(op["id"]))
	return lista


static func incidente_atual(s: GameState) -> Dictionary:
	var d := EventosDinamicos.estado(s)
	for id in d.get("ordem", []):
		var ev: Dictionary = d["eventos"][id]
		if str(ev["tipo"]) == "incidente" and EventosDinamicos.aberto(ev):
			return ev
	return {}
