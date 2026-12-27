extends "res://tests/caso_de_teste.gd"
## Sono V1: resolução de imóvel, localidade e período; recuperação, calendário e contratos.


func _estado() -> GameState:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	s.dia = 6
	s.minuto = 12 * 60
	return s


func test_tipos_de_imovel_e_fallback() -> void:
	var s := _estado()
	for par in [["quitinete", "quitinete"], ["kitnet", "quitinete"], ["apartamento", "apartamento"], ["casa", "casa"], ["desconhecido", "neutro"], ["", "neutro"]]:
		var r := CatalogoSono.resolver(s, str(par[0]))
		igual(str(r["quarto"]), str(par[1]), "imóvel " + str(par[0]))
		verdadeiro(str(r["caminho_quarto"]).ends_with("/quartos/%s.png" % par[1]))
		verdadeiro(str(r["caminho_coberta"]).ends_with("/cobertas/%s.png" % par[1]))
		verdadeiro(ResourceLoader.exists(str(r["caminho_quarto"])))
		verdadeiro(ResourceLoader.exists(str(r["caminho_coberta"])))
	igual(str(CatalogoSono.resolver(s)["quarto"]), "quitinete", "residência jogável atual")


func test_arte_ausente_usa_neutro() -> void:
	var s := _estado()
	s.regiao_grupo = "europa"
	s.regiao_lugar = "Portugal"
	var sem_coberta := func(c: String) -> bool:
		return not c.ends_with("/cobertas/apartamento.png") and ResourceLoader.exists(c)
	var r := CatalogoSono.resolver(s, "apartamento", sem_coberta)
	igual(str(r["quarto"]), "neutro")
	verdadeiro(bool(r["fallback_quarto"]))
	var sem_pais := func(c: String) -> bool:
		return not c.ends_with("/paisagens/dia/pt.png") and ResourceLoader.exists(c)
	r = CatalogoSono.resolver(s, "quitinete", sem_pais)
	igual(str(r["paisagem"]), "neutro_urbano")
	verdadeiro(bool(r["fallback_paisagem"]))
	s.regiao_grupo = "brasil"
	s.regiao_lugar = "Paraíba"
	var sem_oficial := func(c: String) -> bool:
		return not c.contains("/moradias/v1/paisagens/") and ResourceLoader.exists(c)
	igual(str(CatalogoSono.resolver(s, "quitinete", sem_oficial)["paisagem"]), "br")
	var nada := func(_c: String) -> bool:
		return false
	r = CatalogoSono.resolver(s, "casa", nada)
	igual(str(r["caminho_quarto"]), "")
	igual(str(r["caminho_paisagem"]), "")


func test_todas_as_localidades_em_dia_e_noite() -> void:
	var s := _estado()
	var paises := {
		"Argentina": "ar", "Chile": "cl", "Colômbia": "co", "México": "mx",
		"Portugal": "pt", "Espanha": "es", "Alemanha": "de",
	}
	var total := 0
	for grupo in Catalogo.REGIOES:
		for l in Catalogo.REGIOES[grupo]["lugares"]:
			var lugar := str(l["nome"])
			s.regiao_grupo = str(grupo)
			s.regiao_lugar = lugar
			for minuto in [8 * 60, 12 * 60, 18 * 60, 21 * 60]:
				s.minuto = minuto
				var fase := "noite" if minuto >= 19 * 60 else "dia"
				var oficial := CatalogoMoradiasV1.id_regiao(str(grupo), lugar)
				var esperado := "neutro_urbano"
				if oficial != "":
					esperado = "oficial_" + oficial
				elif str(grupo) == "eua":
					esperado = "us"
				elif paises.has(lugar):
					esperado = str(paises[lugar])
				for moradia in ["quitinete", "apartamento"]:
					var r := CatalogoSono.resolver(s, moradia)
					igual(str(r["paisagem"]), esperado, "%s/%s %s %d" % [grupo, lugar, moradia, minuto])
					igual(str(r["periodo"]), fase)
					verdadeiro(ResourceLoader.exists(str(r["caminho_paisagem"])), str(r["caminho_paisagem"]))
					verdadeiro(str(r["paisagem"]) not in CatalogoSono.RESERVADAS)
					igual(bool(r["fallback_paisagem"]), esperado == "neutro_urbano")
				var casa := CatalogoSono.resolver(s, "casa")
				igual(str(casa["paisagem"]), "neutro_jardim", "casa em " + lugar)
				verdadeiro(str(casa["caminho_paisagem"]).contains("/paisagens/%s/" % fase))
			total += 1
	verdadeiro(total > 0)


func test_periodos_do_relogio() -> void:
	for par in [[0, "dia"], [420, "dia"], [539, "dia"], [540, "dia"], [1019, "dia"], [1020, "dia"], [1139, "dia"], [1140, "noite"], [1380, "noite"], [1439, "noite"]]:
		igual(CatalogoSono.periodo(int(par[0])), str(par[1]), "minuto %d" % int(par[0]))


func test_residencia_prevalece_e_nao_altera_estado() -> void:
	var s := _estado()
	s.regiao_grupo = "europa"
	s.regiao_lugar = "Irlanda"
	s.emprego = {"empresa": "Firma", "pais": "Portugal", "contrato": "PJ remoto"}
	s.saldo = 99999999
	var antes := JSON.stringify(s.to_dict())
	var r := CatalogoSono.resolver(s)
	igual(str(r["paisagem"]), "neutro_urbano", "país da empresa não muda a vista")
	igual(str(r["quarto"]), "quitinete", "saldo não muda o imóvel")
	igual(JSON.stringify(s.to_dict()), antes, "resolver não altera o estado")
	s.regiao_lugar = "Alemanha"
	igual(str(CatalogoSono.resolver(s, "apartamento")["paisagem"]), "de")
	for lugar in ["Japão", "Canadá", "França", "Lugar Inventado"]:
		s.regiao_lugar = lugar
		igual(str(CatalogoSono.resolver(s)["paisagem"]), "neutro_urbano", lugar)
		igual(str(CatalogoSono.resolver(s, "casa")["paisagem"]), "neutro_jardim", lugar)


func test_recuperacao_limites_e_arredondamento() -> void:
	for par in [[0, 45], [30, 75], [50, 95], [80, 100], [100, 100]]:
		var r := Balanceamento.sono(int(par[0]), 0, false)
		igual(int(r["energia"]), int(par[1]))
		igual(int(r["delta_energia"]), int(par[1]) - int(par[0]))
	for par in [[100, 70], [80, 56], [50, 35], [20, 14], [0, 0]]:
		igual(int(Balanceamento.sono(50, int(par[0]), false)["estresse"]), int(par[1]))
	# Indicadores são inteiros. 33 × 0,70 = 23,1 → 24; 1 × 0,70 = 0,7 → 1.
	for estresse in range(101):
		var r := Balanceamento.sono(50, estresse, false)
		var esperado := ceili(float(estresse) * 0.70 - 0.000001)
		igual(int(r["estresse"]), esperado, "estresse %d" % estresse)
		igual(int(r["delta_estresse"]), esperado - estresse)


func test_mudanca_de_mes_ano_dia_e_noite() -> void:
	var casos := [
		[Calendario.absoluto(2024, 1, 31), [2024, 2, 1]],
		[Calendario.absoluto(2024, 2, 29), [2024, 3, 1]],
		[Calendario.absoluto(2024, 12, 31), [2025, 1, 1]],
	]
	for caso in casos:
		for minuto in [10 * 60, 21 * 60, 23 * 60]:
			var s := _estado()
			s.dia = int(caso[0])
			s.minuto = int(minuto)
			s.energia = 80
			s.estresse = 80
			var xp := s.progressao.duplicate(true)
			var eventos := Simulation.dormir(s)
			verdadeiro(eventos.has("descanso_concluido"))
			var d := Calendario.data(s.dia)
			igual([int(d["ano"]), int(d["mes"]), int(d["dia"])], caso[1])
			igual(s.minuto, GameClock.INICIO_DIA)
			igual(int(Simulation.ultimo_descanso["delta_energia"]), 20)
			igual(int(Simulation.ultimo_descanso["estresse"]), 62 if int(minuto) >= GameClock.FIM_DIA else 56)
			igual(s.progressao, xp, "sono não concede XP")
			var volta := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
			igual(volta.dia, s.dia)
			igual(volta.energia, s.energia)
			igual(volta.estresse, s.estresse)


func test_contratos_e_agenda_preservados() -> void:
	# O jogo mantém um vínculo por vez; cada contrato é testado separadamente.
	var contratos := [
		["CLT presencial", 420, 300],
		["CLT presencial", 480, 360],
		["CLT presencial", 540, 420],
		["CLT híbrido", 540, 420],
		["PJ remoto", 420, 420],
	]
	for c in contratos:
		for minuto in [8 * 60, 12 * 60, 20 * 60]:
			var s := _estado()
			s.dia = 8 # segunda-feira
			s.minuto = int(minuto)
			s.candidaturas = [{"id": "c1", "vaga": "v-teste", "empresa": "Firma do Café", "cargo": "Dev", "stack": "back", "nivel": "pleno", "etapa": "contratada", "dia_resultado": 1}]
			s.emprego = {"candidatura": "c1", "empresa": "Firma do Café", "stack": "back", "contrato": str(c[0]), "inicio_dia": 1, "entrada_minuto": int(c[1])}
			Trabalho.preparar(s)
			var eventos := Simulation.dormir(s)
			var contexto := "%s entrada %d às %d" % [c[0], int(c[1]), int(minuto)]
			verdadeiro(eventos.has("dia_novo"), contexto)
			igual(s.dia, 9, contexto)
			igual(s.minuto, int(c[2]), contexto)
			verdadeiro(bool(s.trabalho["jornada"].get("fechada", false)), contexto + ": dia anterior fechado")
			igual(int(s.trabalho.get("daily_falta_dia", 0)), 8, contexto + ": daily não realizada registrada uma vez")
			Trabalho.preparar(s)
			igual(int(s.trabalho["jornada"].get("dia", 0)), 9, contexto + ": nova jornada")
