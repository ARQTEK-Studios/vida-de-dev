extends RefCounted
## Partida com a continuidade do expediente ligada. Cada teste restaura as flags.

const A := preload("res://tests/apoio_entregas.gd")
const E := preload("res://tests/apoio_eventos.gd")
const D20 := preload("res://tests/apoio_d20.gd")


static func ligar() -> Dictionary:
	var f: Dictionary = MotorD20.dados()["feature_flags"]
	var antes := f.duplicate()
	for k in f:
		f[k] = false
	f["entregas_v1"] = true
	f["continuidade_v1"] = true
	return antes


static func restaurar(antes: Dictionary) -> void:
	MotorD20.dados()["feature_flags"] = antes.duplicate()


static func flag(nome: String, ligada: bool) -> void:
	MotorD20.dados()["feature_flags"][nome] = ligada


static func partida(concluir := true, area := "back", cenario := "monolito_replicado") -> GameState:
	var s := D20.partida(area)
	Trabalho.preparar(s)
	if not cenario.is_empty():
		var r := Releases.atual(s)
		r["cenario_id"] = cenario
		r["cenario"] = (Releases.dados()["cenarios"][cenario] as Dictionary).duplicate(true)
	if concluir:
		A.concluir_atividades(s)
	s.energia = 100
	return s


static func publicar(s: GameState, dado := 20) -> Dictionary:
	s.energia = 100
	return A.publicar(s, dado)


static func refinar(s: GameState, opcao := "aceitar", dado := 0) -> Dictionary:
	s.energia = 100
	return ContinuidadeExpediente.refinar(s, ContinuidadeExpediente.id_refinamento(s), opcao, dado)


static func tipo(s: GameState) -> String:
	return str(ContinuidadeExpediente.acao_contextual(s).get("tipo", ""))


static func tarefa(s: GameState, i: int) -> Dictionary:
	return s.trabalho["sprint"]["tarefas"][i]


static func desafio(s: GameState) -> Dictionary:
	return s.trabalho["jornada"].get("desafio", {})


static func fase(s: GameState) -> String:
	return str(s.trabalho["jornada"]["fase"])


## Executa a etapa atual do desafio aberto.
static func responder(s: GameState, certa := true) -> void:
	var d := desafio(s)
	var i := int(d["correta"])
	if not certa:
		for k in (d["opcoes"] as Array).size():
			if k != int(d["correta"]) and k != int(d["parcial"]):
				i = k
				break
	Trabalho.agir(s, "responder", i)


static func executar(s: GameState, i: int, certa := true) -> void:
	Trabalho.agir(s, "tarefa", i)
	var guarda := 0
	while fase(s) == "desafio" and guarda < 4:
		responder(s, certa)
		guarda += 1


static func carregar(s: GameState) -> GameState:
	return D20.carregar(s)
