extends RefCounted
## Cenários de teste para responsabilidades e equipe. Cargos avançados continuam fora do feed.

const C := preload("res://tests/apoio_continuidade.gd")


static func ligar(equipe := true) -> Dictionary:
	var antes := C.ligar()
	C.flag("responsabilidades_v1", true)
	C.flag("equipe_v1", equipe)
	return antes


static func restaurar(antes: Dictionary) -> void:
	C.restaurar(antes)


static func partida(cargo := "tech_lead", area := "back") -> GameState:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	s.dia = 8
	s.candidaturas = [{"id": "c1", "vaga": "v-teste", "empresa": "Firma do Café", "empresa_id": "firma", "cargo": CatalogoCargos.nome_cargo(cargo), "stack": area, "nivel": cargo, "etapa": "contratada", "dia_resultado": 1}]
	s.emprego = {"candidatura": "c1", "empresa": "Firma do Café", "empresa_id": "firma", "stack": area, "contrato": "PJ remoto", "inicio_dia": 1, "nivel": cargo, "cargo": CatalogoCargos.nome_cargo(cargo), "salario": 900000}
	Trabalho.preparar(s)
	var r := Releases.atual(s)
	if not r.is_empty():
		r["cenario_id"] = "monolito_replicado"
		r["cenario"] = (Releases.dados()["cenarios"]["monolito_replicado"] as Dictionary).duplicate(true)
	s.minuto = 540
	Trabalho.agir(s, "iniciar")
	Trabalho.agir(s, "onboarding", 0)
	Trabalho.agir(s, "esperar_daily")
	Trabalho.agir(s, "entrar_daily")
	Trabalho.agir(s, "daily", 0)
	s.minuto = 600
	s.energia = 100
	s.estresse = 10
	s.trabalho["manual"] = false
	if s.trabalho.has("equipe"):
		s.trabalho["equipe"]["relogio"] = EquipeExpediente.agora(s)
	return s


static func membros(s: GameState) -> Array:
	return EquipeExpediente.estado(s)["membros"]


static func do_cargo(s: GameState, cargo: String) -> Dictionary:
	for m: Dictionary in membros(s):
		if str(m["cargo"]) == cargo:
			return m
	return {}


static func da_equipe(s: GameState) -> Array:
	return EquipeExpediente.cards(s).filter(func(c): return bool(c.get("equipe", false)) and str(c.get("tipo", "")) == "atividade")


## Primeiro card da equipe sem dependência.
static func livre(s: GameState, pontos := 0) -> Dictionary:
	for c: Dictionary in da_equipe(s):
		if c.has("responsavel") or str(c["etapa"]) != "a_fazer" or not Equipe.dependencia(EquipeExpediente.cards(s), c).is_empty():
			continue
		if pontos > 0:
			c["pontos"] = pontos
		return c
	return {}


static func delegar(s: GameState, c: Dictionary, m: Dictionary, confirmar := false) -> Dictionary:
	s.energia = 100
	return EquipeExpediente.executar(s, "delegar", {"codigo": str(c["codigo"]), "membro": str(m["id"]), "confirmar_sobrecarga": confirmar})


static func agir(s: GameState, op: String, c: Dictionary = {}) -> Dictionary:
	s.energia = 100
	return EquipeExpediente.executar(s, op, {"codigo": str(c.get("codigo", ""))})


## Avança só o relógio da equipe, sem encerrar o dia do jogador.
static func avancar(s: GameState, minutos: int, dado := 0) -> void:
	s.minuto += minutos
	EquipeExpediente.atualizar(s, dado)


## Deixa o card a um passo do fim e conclui com a face pedida.
static func concluir(s: GameState, c: Dictionary, dado: int) -> void:
	var m := Equipe.membro(EquipeExpediente.estado(s), str(c["responsavel"]))
	while not Equipe.em_jornada(m, s.minuto):
		s.minuto += 5
		if s.minuto >= GameClock.FIM_DIA:
			s.dia += 1
			s.minuto = GameClock.INICIO_DIA
	EquipeExpediente.estado(s)["relogio"] = EquipeExpediente.agora(s)
	c["progresso"] = int(c["esforco"]) - 1
	avancar(s, 5, dado)


## Face que produz o resultado pedido.
static func face(m: Dictionary, c: Dictionary, tipo: String) -> int:
	var pv := Equipe.previa(m, c)
	for f in range(1, 21):
		if Equipe.classificar(MotorD20.calcular(pv, f)) == tipo:
			return f
	return 0
