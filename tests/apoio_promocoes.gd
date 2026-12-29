extends RefCounted
## Partida com promoções ligadas. Cada teste restaura as flags e a configuração.


static func ligar() -> Dictionary:
	var f: Dictionary = MotorD20.dados()["feature_flags"]
	var antes := {"flags": f.duplicate(), "cfg": Promocoes.dados().duplicate(true)}
	for k in ["eventos_v1", "entregas_v1", "empresas_v1", "rpg_social_v1", "negociacao_salarial_v1", "jornada_flexivel_v2", "banco_horas_v1"]:
		f[k] = false
	f["desempenho_v1"] = true
	f["promocoes_v1"] = true
	return antes


static func restaurar(antes: Dictionary) -> void:
	MotorD20.dados()["feature_flags"] = (antes["flags"] as Dictionary).duplicate()
	Promocoes._dados = (antes["cfg"] as Dictionary).duplicate(true)


static func abrir_oportunidades(chance := 100) -> void:
	var o: Dictionary = Promocoes.dados()["oportunidades"]
	for k in o["chance"]:
		o["chance"][k] = chance
	o["por_tipo_empresa"] = {}
	o["peso_abertura"] = 0


static func partida(vaga_id := "zapfood_pl", qualificar := true) -> GameState:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	var vaga := Catalogo.vaga(vaga_id)
	load("res://tests/apoio_carreira.gd").qualificar(s, vaga)
	ProcessoSeletivo.candidatar(s, vaga)
	var c := ProcessoSeletivo.situacao(s, vaga_id)
	c["etapa"] = "entrevista"
	ProcessoSeletivo.registrar_entrevista(s, c["id"], 100, 0)
	Contratacao.aceitar(s, str(c["id"]))
	s.dia = int(s.emprego["inicio_dia"])
	s.energia = 80
	s.estresse = 10
	if qualificar:
		for h in Progressao.HARD:
			s.progressao["atributos"][h] = 100
	Trabalho.preparar(s)
	Banco.atualizar(s)
	return s


static func face(s: GameState, cargo: String, resultado: String) -> int:
	var p := MotorD20.previa_promocao(int(Promocoes.avaliar_cargo(s, cargo)["desempenho"]))
	for f in range(1, 21):
		if str(MotorD20.calcular_promocao(p, f)["resultado"]) == resultado:
			return f
	return 0


static func carregar(s: GameState) -> GameState:
	return GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
