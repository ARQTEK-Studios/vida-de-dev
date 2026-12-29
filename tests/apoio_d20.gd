extends RefCounted
## Expediente pronto para o piloto do D20, depois da daily.

static func partida(area := "back") -> GameState:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	s.dia = 8
	s.candidaturas = [{"id": "c1", "vaga": "v-teste", "empresa": "Firma do Café", "empresa_id": "firma", "cargo": "Dev", "stack": area, "nivel": "pleno", "etapa": "contratada", "dia_resultado": 1}]
	s.emprego = {"candidatura": "c1", "empresa": "Firma do Café", "empresa_id": "firma", "stack": area, "contrato": "PJ remoto", "inicio_dia": 1}
	Trabalho.preparar(s)
	s.minuto = 540
	Trabalho.agir(s, "iniciar")
	Trabalho.agir(s, "onboarding", 0)
	Trabalho.agir(s, "esperar_daily")
	Trabalho.agir(s, "entrar_daily")
	Trabalho.agir(s, "daily", 0)
	s.minuto = 660
	s.energia = 100
	s.estresse = 10
	s.trabalho["manual"] = false
	return s


static func acao() -> Dictionary:
	var a := MotorD20.acao("prototipo_melhoria")
	a.erase("flag")
	a["vinculos"] = {"empresa_id": "firma", "contrato_id": "c1", "sprint_id": "1", "release_id": "r1"}
	return a


static func flag(ligada: bool) -> void:
	MotorD20.dados()["feature_flags"]["piloto_d20"] = ligada


static func carregar(s: GameState) -> GameState:
	return GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
