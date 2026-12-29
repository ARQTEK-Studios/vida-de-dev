extends RefCounted
## Partida com o ciclo de entregas ligado. Cada teste desliga a flag ao terminar.

const D20 := preload("res://tests/apoio_d20.gd")


static func flag(ligada: bool) -> void:
	MotorD20.dados()["feature_flags"]["entregas_v1"] = ligada


static func partida(concluir: bool = true, parcial: bool = false, cenario: String = "") -> GameState:
	flag(true)
	# Os testes de entregas isolam o lote 3; apoio_eventos.gd liga os eventos depois.
	MotorD20.dados()["feature_flags"]["eventos_v1"] = false
	var s := D20.partida()
	Trabalho.preparar(s)
	if concluir:
		concluir_atividades(s, parcial)
	if not cenario.is_empty():
		var r := Releases.atual(s)
		r["cenario_id"] = cenario
		r["cenario"] = (Releases.dados()["cenarios"][cenario] as Dictionary).duplicate(true)
	return s


static func concluir_atividades(s: GameState, parcial: bool = false) -> void:
	var tarefas: Array = s.trabalho["sprint"]["tarefas"]
	var primeiro := true
	for i in tarefas.size():
		var c: Dictionary = tarefas[i]
		if str(c.get("tipo", "atividade")) in ["bug", "deploy"] or str(c["etapa"]) == "concluida":
			continue
		var r := QuadroSprint.aplicar_resultado(s, i, "parcial" if parcial and primeiro else "correta")
		primeiro = false
		if bool(r["concluiu"]):
			Trabalho._pagar_xp(s, c)
	Releases.sincronizar(s)


static func corrigir_bugs(s: GameState) -> void:
	var tarefas: Array = s.trabalho["sprint"]["tarefas"]
	for i in tarefas.size():
		var c: Dictionary = tarefas[i]
		if str(c.get("tipo", "")) == "bug" and str(c["etapa"]) != "concluida":
			QuadroSprint.aplicar_resultado(s, i, "correta")
	Releases.sincronizar(s)


static func fazer(s: GameState, op: String, p: Dictionary = {}, dado: int = 0) -> Dictionary:
	return Releases.executar(s, op, p, -1, dado)


static func preparar(s: GameState, estrategia: String = "direto", excepcional: bool = false) -> Dictionary:
	var r := Releases.atual(s)
	if str(r["estado"]) == "em_desenvolvimento":
		var p := fazer(s, "preparar")
		if not p["ok"]:
			return p
	if excepcional:
		Releases.autorizar_publicacao_excepcional(s, str(r["id"]), "teste", "Publicação excepcional de teste")
	return fazer(s, "confirmar", {"estrategia": estrategia})


static func publicar(s: GameState, dado: int = 15, estrategia: String = "direto", excepcional: bool = false) -> Dictionary:
	var p := preparar(s, estrategia, excepcional)
	if not p["ok"]:
		return p
	return fazer(s, "deploy", {}, dado)


static func proximo_dia(s: GameState) -> void:
	Trabalho.fechar_antes_de_dormir(s)
	s.dia += 1
	while not Trabalho.dia_util(s):
		Trabalho.fechar_antes_de_dormir(s)
		s.dia += 1
	s.minuto = 540
	s.energia = 100
	s.estresse = 10
	Trabalho.preparar(s)
	Trabalho.agir(s, "iniciar")
	Trabalho.agir(s, "esperar_daily")
	Trabalho.agir(s, "entrar_daily")
	Trabalho.agir(s, "daily", 0)
	s.energia = 100
	s.estresse = 10


## Posiciona o calendário da sprint para que hoje tenha `decorridos` dias já passados.
static func posicionar_sprint(s: GameState, decorridos: int) -> void:
	var sprint: Dictionary = s.trabalho["sprint"]
	sprint["decorridos"] = decorridos
	if QuadroSprint.corrida(sprint):
		sprint["inicio_dia"] = s.dia - decorridos
		sprint["fim_dia"] = int(sprint["inicio_dia"]) + int(sprint["dias"]) - 1
