extends "res://tests/caso_de_teste.gd"
## Academia V1: resolução regional do fundo, regra aprovada e montagem da cutscene.

const Consumo = preload("res://core/consumo_autocuidado.gd")


func test_matriz_regional_do_catalogo_atual() -> void:
	var matriz := CatalogoAcademia.matriz()
	var total := 0
	for grupo in Catalogo.REGIOES:
		total += (Catalogo.REGIOES[grupo]["lugares"] as Array).size()
	igual(matriz.size(), total, "uma linha por lugar do catálogo")
	var esperado := {
		"brasil": "br", "eua": "us",
		"Argentina": "ar", "Chile": "cl", "Colômbia": "co", "México": "mx", "Uruguai": "neutro",
		"Portugal": "pt", "Espanha": "es", "Alemanha": "de", "Holanda": "neutro", "Irlanda": "neutro", "Polônia": "neutro",
	}
	for linha in matriz:
		var lugar := str(linha["lugar"])
		var grupo := str(linha["grupo"])
		var arte := str(linha["arte"])
		if grupo == "brasil":
			igual(arte, "neutro" if CatalogoAcademia.BRASIL_SEM_LITORAL.has(lugar) else "br", "Brasil · " + lugar)
		elif grupo == "eua":
			igual(arte, "us", "EUA · " + lugar)
		else:
			igual(arte, str(esperado.get(lugar, "?")), grupo + " · " + lugar)
		verdadeiro(ResourceLoader.exists(CatalogoAcademia.caminho_fundo(arte)), "fundo existe: " + arte)
	for chave in CatalogoAcademia.CHAVES_RESERVADAS:
		var usada := false
		for linha in matriz:
			usada = usada or str(linha["arte"]) == chave
		verdadeiro(not usada, "%s fica reservado (o jogo não tem esse país)" % chave)


func test_fallback_neutro() -> void:
	igual(CatalogoAcademia.resolver_fundo_academia("brasil", "Paraíba"), "br")
	igual(CatalogoAcademia.resolver_fundo_academia("brasil", "Amazonas"), "neutro", "sem litoral: neutro")
	igual(CatalogoAcademia.resolver_fundo_academia("brasil", "Lugar Inventado"), "neutro", "lugar fora do catálogo")
	igual(CatalogoAcademia.resolver_fundo_academia("marte", "Base 1"), "neutro", "grupo desconhecido")
	igual(CatalogoAcademia.resolver_fundo_academia("", ""), "neutro", "sem residência")
	igual(CatalogoAcademia.resolver_fundo_academia("europa", "Irlanda"), "neutro", "país sem arte")
	igual(CatalogoAcademia.caminho_fundo("xx"), CatalogoAcademia.PASTA + "/cenarios/neutro.png", "recurso ausente: neutro")
	igual(CatalogoAcademia.corpo_valido("atlético"), "medio")


func test_mudanca_de_residencia_muda_o_fundo() -> void:
	var s := Simulation.nova_partida({"semente": 42})
	s.regiao_grupo = "brasil"
	s.regiao_lugar = "Paraíba"
	igual(CatalogoAcademia.chave_do_estado(s), "br")
	s.regiao_grupo = "europa"
	s.regiao_lugar = "Portugal"
	igual(CatalogoAcademia.chave_do_estado(s), "pt", "a próxima sessão lê a residência nova")
	igual(CutsceneAcademia.montar(s)["chave_fundo"], "pt")


func test_regra_aprovada_aplicada_uma_vez() -> void:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	s.minuto = 600
	s.energia = 80
	s.humor = 50
	s.estresse = 40
	var saldo := s.saldo
	var custo := Consequencias.custo_cuidado(s, "academia")
	verdadeiro(custo > 0, "academia tem custo")
	var p := Consumo.previa(s, "academia")
	igual(str(p["estado"]), "disponivel")
	var copia := p.duplicate(true)
	igual(Consumo.validar(s, copia, ""), "", "validar a cópia não consome a confirmação original")
	igual(s.energia, 80, "validar não aplica nada")
	igual(Consumo.validar(s, p, ""), "")
	verdadeiro(not Consequencias.cuidar(s, "academia").is_empty())
	igual(s.energia, 65)
	igual(s.humor, 58)
	igual(s.estresse, 28)
	igual(s.saldo, saldo - custo)
	igual(s.minuto, 660, "60 minutos de jogo")
	igual(Consumo.validar(s, p, ""), "Esta confirmação já foi encerrada.", "a mesma confirmação não paga duas vezes")
	verdadeiro(Consequencias.cuidar(s, "academia").is_empty(), "uma vez por dia")


func test_bloqueios_sem_efeito() -> void:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	s.minuto = 600
	s.energia = 10
	var antes := JSON.stringify(s.to_dict())
	igual(Consequencias.motivo_bloqueio(s, "academia"), "Energia insuficiente.")
	verdadeiro(Consequencias.cuidar(s, "academia").is_empty())
	s.energia = 80
	s.saldo = 0
	verdadeiro(Consequencias.motivo_bloqueio(s, "academia").begins_with("Saldo insuficiente"))
	s.saldo = int(JSON.parse_string(antes)["saldo"])
	s.energia = 10
	igual(JSON.stringify(s.to_dict()), antes, "bloqueios não mudam nada")


func test_cutscene_monta_quatro_corpos_e_animacao() -> void:
	for corpo in CatalogoAcademia.CORPOS:
		var c := CutsceneAcademia.configuracao({"corpo": corpo, "pele": "8a5a3a", "cores_personalizadas": ["pele"]}, "br")
		igual(str(c["corpo"]), corpo)
		igual((c["atores"] as Array).size(), 2, "dois braços (cada um com o halter)")
		for ator in c["atores"]:
			var t := ator["textura"] as Texture2D
			verdadeiro(t != null and t.get_size() == Vector2(180, 176), "%s %s 180×176" % [corpo, ator["nome"]])
	var anim := CutsceneAcademia.animacao()
	igual(anim.length, 8.0)
	igual(anim.loop_mode, Animation.LOOP_NONE)
	igual(anim.get_track_count(), 2)
	igual(anim.track_get_key_count(0), 7, "duas repetições de 4 chaves (o fim da primeira é o começo da segunda)")
	for t in anim.get_track_count():
		for k in anim.track_get_key_count(t):
			var pos: Vector2 = anim.track_get_key_value(t, k)
			verdadeiro(pos.y >= 390.0, "a base do braço fica abaixo da tela em toda chave")


func test_recoloracao_preserva_halter_e_pintada() -> void:
	var original := (load(CatalogoAcademia.caminho_braco("medio", "direito")) as Texture2D).get_image()
	original.convert(Image.FORMAT_RGBA8)
	var mascara := (load(CatalogoAcademia.caminho_mascara("medio", "direito")) as Texture2D).get_image()
	var pintada := CutsceneAcademia.textura_braco("medio", "direito", Color(0, 0, 0, 0)).get_image()
	pintada.convert(Image.FORMAT_RGBA8)
	igual(pintada.get_data(), original.get_data(), "Pintada usa o PNG original")
	for pele in ["f2d0b0", "c08552", "5a3a24"]:
		var img := CutsceneAcademia.textura_braco("medio", "direito", Color.html(pele)).get_image()
		img.convert(Image.FORMAT_RGBA8)
		var mudou_pele := 0
		var mudou_fora := 0
		var alpha_diferente := 0
		for y in original.get_height():
			for x in original.get_width():
				var a := original.get_pixel(x, y)
				var b := img.get_pixel(x, y)
				if absf(a.a - b.a) > 0.01:
					alpha_diferente += 1
				if a.a == 0.0:
					continue
				if mascara.get_pixel(x, y).r >= 0.5:
					if not a.is_equal_approx(b):
						mudou_pele += 1
				elif not a.is_equal_approx(b):
					mudou_fora += 1
		verdadeiro(mudou_pele > 100, "pele %s recolorida" % pele)
		igual(mudou_fora, 0, "halter e equipamento intactos com pele %s" % pele)
		igual(alpha_diferente, 0, "transparência preservada com pele %s" % pele)


## Cruzar a daily: mesma política já aprovada para os outros cuidados. A confirmação avisa
## do evento obrigatório e a atividade mantém a duração; ao passar o horário, o agendador
## registra a daily (convocada ou perdida) uma vez, sem atravessar em silêncio.
func test_academia_cruzando_a_daily_convoca() -> void:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	s.dia = 8
	s.candidaturas = [{"id": "c1", "vaga": "v-teste", "empresa": "Firma do Café", "cargo": "Dev", "stack": "back", "nivel": "pleno", "etapa": "contratada", "dia_resultado": 1}]
	s.emprego = {"candidatura": "c1", "empresa": "Firma do Café", "stack": "back", "contrato": "PJ remoto", "inicio_dia": 1}
	Trabalho.preparar(s)
	var chamada := Trabalho.minuto_da_chamada(s)
	verdadeiro(chamada > 0, "há daily hoje")
	s.minuto = chamada - 30
	s.energia = 80
	var previa := Consumo.previa(s, "academia")
	var avisou := false
	for aviso in previa["avisos"]:
		avisou = avisou or str(aviso).begins_with("Há um evento obrigatório")
	verdadeiro(avisou, "a confirmação avisa da daily antes de começar")
	var eventos := Consequencias.cuidar(s, "academia")
	verdadeiro(not eventos.is_empty(), "academia aplicada")
	verdadeiro(eventos.has("daily_convocada") or eventos.has("daily_perdida"), "o agendador registra a daily: %s" % str(eventos))
	var status := str(s.trabalho["jornada"]["agenda_daily"].get("status", ""))
	verdadeiro(status != "agendada", "a daily não fica para trás como agendada (%s)" % status)
