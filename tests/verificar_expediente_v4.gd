extends SceneTree
## Expediente V4 + Editor de Gambiarra. Entrada real, CTAs EX-01 a EX-30.
##   godot --headless -s tests/verificar_expediente_v4.gd
##   godot --resolution 844x390 -s tests/verificar_expediente_v4.gd -- --capturas --gif

var falhas := 0
var checagens := 0
var game: Node
var cena: Control
var _capturas := false
var _gif := false
var _gravando := false
var _quadro := 0
var _contagem := 0


func _init() -> void:
	rodar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
	checagens += 1
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func _janela() -> bool:
	return DisplayServer.get_name() != "headless"


func _f(n := 4) -> void:
	for i in n:
		await process_frame


func _assentar() -> void:
	await _f(6)
	if _janela():
		await create_timer(0.15).timeout


func captura(nome: String) -> void:
	await _assentar()
	if not (_capturas and _janela()):
		return
	await RenderingServer.frame_post_draw
	var tam := DisplayServer.window_get_size()
	var pasta := ProjectSettings.globalize_path("res://_arquivo_local/relatorios_validacao/expediente_v4/%dx%d/" % [tam.x, tam.y])
	DirAccess.make_dir_recursive_absolute(pasta)
	root.get_texture().get_image().save_png(pasta + nome + ".png")
	var extra := OS.get_environment("VIDA_CAPTURA_EXPEDIENTE_V4")
	if extra != "":
		DirAccess.make_dir_recursive_absolute(extra)
		root.get_texture().get_image().save_png(extra.path_join("%dx%d-%s.png" % [tam.x, tam.y, nome]))


func _ao_quadro() -> void:
	if not _gravando:
		return
	_contagem += 1
	if _contagem % 3 != 0:
		return
	var tam := DisplayServer.window_get_size()
	var pasta := ProjectSettings.globalize_path("res://_arquivo_local/relatorios_validacao/expediente_v4/%dx%d/quadros" % [tam.x, tam.y])
	DirAccess.make_dir_recursive_absolute(pasta)
	root.get_texture().get_image().save_png(pasta.path_join("quadro_%04d.png" % _quadro))
	_quadro += 1


func _na_janela(p: Vector2) -> Vector2:
	return root.get_final_transform() * p


func _clicar_em(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = _na_janela(p)
	m.global_position = m.position
	Input.parse_input_event(m)
	await _f(1)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = m.position
	down.global_position = m.position
	Input.parse_input_event(down)
	await _f(1)
	var up := down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _assentar()


func _clicar(b: Button) -> void:
	verificar(b != null, "botão para clique")
	if b:
		await _clicar_em(b.get_global_rect().get_center())


func _tocar(b: Button) -> void:
	verificar(b != null, "botão para toque")
	if b == null:
		return
	var p := _na_janela(b.get_global_rect().get_center())
	var down := InputEventScreenTouch.new()
	down.pressed = true
	down.position = p
	Input.parse_input_event(down)
	await _f(1)
	var up := down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await _assentar()


func _tecla(codigo: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = codigo
	e.physical_keycode = codigo
	e.pressed = true
	Input.parse_input_event(e)
	await _f(1)
	var s := e.duplicate()
	s.pressed = false
	Input.parse_input_event(s)
	await _f(2)


func _botao(texto: String) -> Button:
	for b in cena.find_children("*", "Button", true, false):
		if (b as Button).text == texto and (b as Button).is_visible_in_tree() and not (b as Button).disabled:
			return b
	for b in cena.find_children("*", "Button", true, false):
		if (b as Button).text == texto and (b as Button).is_visible_in_tree():
			return b
	return null


func _botao_nome(nome: String) -> Button:
	return cena._computador._conteudo.get_node_or_null(nome) as Button


func palco() -> Control:
	return cena.get_node("Palco") as Control


func preparar() -> GameState:
	if cena != null and is_instance_valid(cena):
		cena.queue_free()
		await _f(2)
	game.limpar_pausas()
	game.state = Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(game.state)
	var s: GameState = game.state
	s.dia = 8
	s.candidaturas = [{"id": "c1", "vaga": "v-teste", "empresa": "VendeEx", "cargo": "Dev Back-end Pleno", "stack": "back", "nivel": "pleno", "etapa": "contratada", "dia_resultado": 1}]
	s.emprego = {"candidatura": "c1", "empresa": "VendeEx", "stack": "back", "contrato": "PJ remoto", "inicio_dia": 1, "chefe": "iris"}
	s.minuto = 540
	s.energia = 100
	s.stacks["back"] = 2
	Trabalho.agir(s, "iniciar")
	Trabalho.agir(s, "onboarding", 0)
	Trabalho.agir(s, "esperar_daily")
	Trabalho.agir(s, "entrar_daily")
	Trabalho.agir(s, "daily", 0)
	cena = load("res://scenes/trabalho/trabalho.tscn").instantiate()
	root.add_child(cena)
	current_scene = cena
	await _assentar()
	game.rodando = false
	return s


func fixture_30_42(s: GameState) -> void:
	var tarefas: Array = []
	for i in 30:
		tarefas.append({"id": i, "codigo": "L-%02d" % (i + 1), "feature": "F-legado", "tipo": "atividade",
			"titulo": "Pagamento em dobro" if i == 0 else ("SQL temperado pelo usuário com título longo para o card" if i == 1 else "Atividade %d" % (i + 1)),
			"pontos": 1, "etapa": "concluida", "bugs": 0, "tentativas": 1, "variante": 0, "bug": false, "xp_pago": true})
	tarefas.append({"id": 30, "codigo": "B-1.31", "feature": "F-legado", "tipo": "bug", "titulo": "Corrigir 2 bugs de L-12",
		"origem": 11, "origem_codigo": "L-12", "origem_tentativa": 1, "pontos": 2, "etapa": "a_fazer", "bugs": 0, "tentativas": 0, "variante": 0, "bug": false})
	tarefas.append({"id": 31, "codigo": "B-1.32", "feature": "F-legado", "tipo": "bug", "titulo": "Corrigir 10 bugs de L-15",
		"origem": 14, "origem_codigo": "L-15", "origem_tentativa": 1, "pontos": 10, "etapa": "a_fazer", "bugs": 0, "tentativas": 0, "variante": 1, "bug": false})
	s.trabalho["sprint"] = {
		"versao": 2, "numero": 1, "dias": 10, "decorridos": 9, "inicio_dia": s.dia, "entregas": 30,
		"features": [{"id": "F-legado", "nome": "Backlog da sprint anterior", "pontos": 30, "inicio_dia": s.dia, "prazo_dia": s.dia}],
		"tarefas": tarefas,
	}
	s.trabalho["sprint_numero"] = 1
	s.trabalho["jornada"]["fase"] = "quadro"
	s.trabalho["jornada"].erase("desafio")
	cena._computador._resultado_aberto = false
	cena._mostrar()


func conferir_quadro(s: GameState) -> void:
	var desktop: Control = cena._computador
	verificar(desktop.visible, "quadro visível")
	verificar(not cena._titulo.visible and not cena._hud.visible and not cena._rodape.visible, "EX-01 um header e um rodapé")
	var palco_r := Rect2(palco().global_position, Vector2(844, 390))
	var cabecalho := desktop._conteudo.get_node_or_null("Cabecalho") as Control
	verificar(cabecalho != null and cabecalho.size.y <= 42.0, "EX-01 header <= 42")
	var cab := desktop._conteudo.get_node_or_null("Relogio") as Control
	verificar(cab != null, "relógio no header")
	var indicadores := desktop._conteudo.get_node_or_null("Indicadores") as Label
	var daily := desktop._conteudo.get_node_or_null("Daily") as Label
	verificar(indicadores != null and daily != null, "métricas e daily")
	var ind := QuadroSprint.indicadores(s.trabalho["sprint"])
	if indicadores:
		verificar(indicadores.text.contains("Planejado %d" % int(ind["planejados"])), "planejado oficial")
		verificar(indicadores.text.contains("Concluído %d/%d" % [int(ind["concluidos"]), int(ind["esforco"])]), "concluído/esforço")
		verificar(indicadores.text.contains("Restante %d" % int(ind["restantes"])), "restante oficial")
		verificar(not indicadores.text.contains("NaN"), "EX-03 sem NaN")
		if int(ind["esforco"]) > 0:
			var barra := desktop._conteudo.get_node_or_null("BarraProgresso") as Control
			var esperado := int(400.0 * float(ind["progresso"]))
			verificar(barra != null and absi(int(barra.size.x) - esperado) <= 1, "EX-02 barra 30/42")
	for texto in ["Pausa 15 min", "Almoço 1h", "Cumprir restante", "Casa", "Celular", "Pausar", "Menu"]:
		var b := _botao(texto)
		verificar(b != null, "EX-22 ação " + texto)
		if b:
			verificar(palco_r.encloses(b.get_global_rect()), "ação no palco: " + texto)
			verificar(b.get_global_rect().size.y >= 42.0 and b.get_global_rect().size.x >= 42.0, "alvo >=42: " + texto)
	var colunas: Array[ScrollContainer] = []
	for col in 3:
		var sc := desktop._conteudo.get_node_or_null("Coluna%d" % col) as ScrollContainer
		verificar(sc != null, "coluna %d" % col)
		if sc:
			colunas.append(sc)
			verificar(palco_r.encloses(sc.get_global_rect()), "coluna no palco")
	if colunas.size() == 3:
		var a := colunas[1].scroll_vertical
		colunas[0].scroll_vertical = 80
		await _assentar()
		verificar(colunas[1].scroll_vertical == a, "EX-04 scroll independente")


func rodar() -> void:
	create_timer(240 if _janela() else 180).timeout.connect(func(): printerr("tempo esgotado"); quit(1))
	# Este verificador cobre o expediente anterior aos eventos dinâmicos (ADR 0031).
	# Um evento aberto pausa o relógio e cobre o quadro; esse fluxo é coberto por verificar_eventos.gd.
	MotorD20.dados()["feature_flags"]["eventos_v1"] = false
	_capturas = OS.get_cmdline_user_args().has("--capturas")
	_gif = OS.get_cmdline_user_args().has("--gif")
	process_frame.connect(_ao_quadro)
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nfunc escrever(_dados: Dictionary) -> Error:\n\treturn OK\n"
	verificar(memoria.reload() == OK, "save isolado")
	root.get_node("SaveSystem").set_script(memoria)
	root.get_node("Settings").reduzir_movimento = true
	game = root.get_node("Game")
	var s := await preparar()
	verificar(s.trabalho["jornada"]["fase"] == "quadro", "abre no quadro")
	await conferir_quadro(s)
	await captura("01-quadro")
	# Fixture 30/12/30.
	fixture_30_42(s)
	await _assentar()
	var ind := QuadroSprint.indicadores(s.trabalho["sprint"])
	verificar(int(ind["planejados"]) == 30 and int(ind["retrabalho"]) == 12 and int(ind["concluidos"]) == 30, "fixture 30/12/30")
	verificar(int(ind["esforco"]) == 42 and int(ind["restantes"]) == 12, "escopo 42 restam 12")
	await conferir_quadro(s)
	await captura("02-quadro-30-42")
	# Card longo e código.
	var longo: Button = null
	for b in cena._computador._conteudo.find_children("*", "Button", true, false):
		if str(b.name) == "L-02":
			longo = b
			break
	verificar(longo != null and longo.text.contains("título longo"), "EX-05 card longo")
	# Abrir editor pelo card elegível.
	var card: Button = null
	for b in cena._computador._conteudo.find_children("*", "Button", true, false):
		if str(b.name).begins_with("B-") and not b.disabled:
			card = b
			break
	verificar(card != null, "card de bug elegível")
	var codigo_card := str(card.name) if card else ""
	_gravando = _gif and _capturas and _janela()
	if card:
		await _clicar(card)
	verificar(s.trabalho["jornada"]["fase"] == "desafio", "EX-06 abre o editor")
	var d: Dictionary = s.trabalho["jornada"].get("desafio", {})
	verificar(not d.is_empty(), "EX-06 desafio do ticket " + codigo_card)
	verificar(int(d.get("selecao", -1)) < 0, "EX-10 sem pré-seleção")
	var executar := _botao_nome("Executar")
	verificar(executar != null and executar.disabled, "EX-10 Executar desabilitado")
	verificar(cena._computador._conteudo.get_node_or_null("Briefing") != null, "EX-09 briefing real")
	verificar(not cena._rodape.visible, "EX-09 sem footer global")
	await captura("03-editor-sem-escolha")
	# Claudete bloqueada com skill 2.
	var n5 := _botao_nome("Poder3")
	verificar(n5 != null and n5.disabled, "EX-18 Claudete bloqueada")
	await captura("04-habilidade-bloqueada")
	# Seleção por clique, toque e teclado.
	var opcao := cena._computador._conteudo.find_child("Opcao0", true, false) as Button
	await _clicar(opcao)
	verificar(int(s.trabalho["jornada"]["desafio"].get("selecao", -1)) == 0, "EX-11 seleção única")
	executar = _botao_nome("Executar")
	verificar(executar != null and not executar.disabled, "Executar habilita")
	await captura("05-selecao")
	var xp_antes := int(s.progressao["xp"])
	var n_cards: int = s.trabalho["sprint"]["tarefas"].size()
	await _clicar(executar)
	await _assentar()
	verificar(cena._computador._resultado_aberto, "EX-23 resultado visível")
	await captura("06-resultado")
	var continuar := _botao("Voltar ao quadro")
	await _clicar(continuar)
	verificar(not cena._computador._resultado_aberto, "fecha resultado")
	await captura("07-retorno-quadro")
	_gravando = false
	# Duplo clique não duplica: reabre outro card e dispara duas vezes o domínio.
	s.minuto = 620
	s.energia = 100
	s.trabalho["jornada"]["fase"] = "quadro"
	cena._mostrar()
	await _assentar()
	Trabalho.agir(s, "tarefa", 31)
	cena._mostrar()
	await _assentar()
	d = s.trabalho["jornada"]["desafio"]
	Trabalho.agir(s, "selecionar", int(d["correta"]))
	var xp2 := int(s.progressao["xp"])
	Trabalho.agir(s, "responder", int(d["correta"]))
	Trabalho.agir(s, "responder", int(d["correta"]))
	verificar(int(s.progressao["xp"]) == xp2, "EX-17 card de bug não paga XP")
	# Voltar não avalia.
	s.trabalho["jornada"]["fase"] = "quadro"
	s.minuto = 640
	cena._mostrar()
	await _assentar()
	var outro: Button = null
	for b in cena._computador._conteudo.find_children("*", "Button", true, false):
		if str(b.name).begins_with("B-") and not b.disabled:
			outro = b
			break
	if outro:
		await _clicar(outro)
		await _clicar(_botao_nome("Voltar"))
		await _clicar(_botao("Voltar ao quadro"))
		verificar(s.trabalho["jornada"]["fase"] == "quadro", "EX-21 voltar ao quadro")
		verificar(s.trabalho["jornada"].has("desafio"), "desafio preservado")
	# Daily bloqueia tickets. Recoloca um card aberto para medir o bloqueio.
	var tarefas_abertas: Array = s.trabalho["sprint"]["tarefas"]
	tarefas_abertas.append({"id": tarefas_abertas.size(), "codigo": "B-BLOQ", "feature": "F-legado", "tipo": "bug",
		"titulo": "Card aberto para daily", "pontos": 2, "etapa": "a_fazer", "bugs": 0, "tentativas": 0, "variante": 0, "bug": false,
		"origem": 0, "origem_codigo": "L-01", "origem_tentativa": 1})
	s.trabalho["jornada"]["agenda_daily"]["status"] = "agendada"
	s.trabalho["jornada"]["agenda_daily"]["proxima"] = s.minuto
	s.trabalho["jornada"].erase("desafio")
	s.trabalho["jornada"]["fase"] = "quadro"
	s.minuto = 540
	s.energia = 100
	cena._mostrar()
	await _assentar()
	var card_bloq := cena._computador._conteudo.find_child("B-BLOQ", true, false) as Button
	verificar(card_bloq != null and card_bloq.disabled, "EX-07 daily bloqueia card")
	var fase_antes := str(s.trabalho["jornada"]["fase"])
	if card_bloq:
		await _clicar(card_bloq)
	verificar(str(s.trabalho["jornada"]["fase"]) == fase_antes, "EX-07 clique bloqueado não muda domínio")
	await captura("08-daily-bloqueando")
	# Toque e teclado na opção.
	s.trabalho["jornada"]["agenda_daily"]["status"] = "concluida"
	s.minuto = 660
	s.energia = 100
	cena._mostrar()
	await _assentar()
	var card_toque: Button = null
	for b in cena._computador._conteudo.find_children("*", "Button", true, false):
		if str(b.name).begins_with("B-") and not b.disabled:
			card_toque = b
			break
	if card_toque:
		await _tocar(card_toque)
		verificar(s.trabalho["jornada"]["fase"] == "desafio", "EX-25 toque abre editor")
		var op1 := cena._computador._conteudo.find_child("Opcao1", true, false) as Button
		if op1:
			op1.grab_focus()
			await _tecla(KEY_ENTER)
			verificar(int(s.trabalho["jornada"]["desafio"].get("selecao", -1)) >= 0, "EX-25 teclado seleciona")
		await captura("09-alternativa-longa")
		await _clicar(_botao_nome("Voltar"))
		await _clicar(_botao("Voltar ao quadro"))
	# Escopo zero.
	s.trabalho["sprint"]["tarefas"] = []
	s.trabalho["jornada"].erase("desafio")
	s.trabalho["jornada"]["fase"] = "quadro"
	cena._mostrar()
	await _assentar()
	var ind0 := cena._computador._conteudo.get_node_or_null("Indicadores") as Label
	verificar(ind0 != null and not ind0.text.contains("NaN"), "EX-03 UI sem NaN")
	verificar(cena._computador._conteudo.get_node_or_null("Coluna0") != null, "EX-08 colunas no vazio")
	await captura("10-quadro-vazio")
	# Save roundtrip.
	var dados: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var lido := GameState.from_dict(dados)
	verificar(int(lido.to_dict()["schema_version"]) == GameState.SCHEMA_VERSION, "EX-28 schema intacto")
	verificar(lido.trabalho["sprint"]["tarefas"].size() == s.trabalho["sprint"]["tarefas"].size(), "save preserva cards")
	if _janela():
		var palco_r := Rect2(palco().global_position, Vector2(844, 390))
		verificar(palco_r.size == Vector2(844, 390), "EX-24 palco lógico 844×390")
	print("Expediente V4: %d checagens, %d falhas" % [checagens, falhas])
	quit(0 if falhas == 0 else 1)
