extends SceneTree
## Negociação Salarial V1 (ADR 0035): app Contratos e Videochamada V3 com entrada real.
##   godot --headless -s tests/verificar_negociacao_salarial.gd
##   godot -s tests/verificar_negociacao_salarial.gd --resolution 844x390 -- --capturas
## Capturas e quadros de GIF em /tmp/negociacao-salarial/capturas/<LxA>/. Save em memória.

var falhas := 0
var verificacoes := 0
var game: Node
# Sem o tipo Celular: tipar aqui compila celular.gd antes dos autoloads (Game) existirem.
var cel
var capturas := false


func _init() -> void:
	rodar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
	verificacoes += 1
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func janela() -> bool:
	return DisplayServer.get_name() != "headless"


func acomodar(n := 6) -> void:
	for i in n:
		await process_frame
	if janela():
		await create_timer(0.3).timeout


func captura(nome: String) -> void:
	if not (capturas and janela()):
		return
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var tam := DisplayServer.window_get_size()
	var pasta: String = "/tmp/negociacao-salarial/capturas/%dx%d/" % [tam.x, tam.y]
	DirAccess.make_dir_recursive_absolute(pasta)
	root.get_texture().get_image().save_png(pasta + nome + ".png")


func app() -> Control:
	return cel.call("app") as Control


func no(caminho: String) -> Node:
	return app().find_child(caminho, true, false)


func texto(caminho: String) -> String:
	var l := no(caminho) as Label
	return l.text if l != null else ""


func visivel(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var pai := c.get_parent()
	while pai:
		if pai is ScrollContainer:
			r = r.intersection((pai as Control).get_global_rect())
		pai = pai.get_parent()
	return r


func clicar(c: Control) -> void:
	verificar(c != null and c.is_visible_in_tree(), "alvo visível: %s" % (str(c.name) if c else "nulo"))
	if c == null:
		return
	var p := root.get_final_transform() * visivel(c).get_center()
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	Input.parse_input_event(m)
	await acomodar(2)
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertado
		e.position = p
		e.global_position = p
		if apertado:
			e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)
		await acomodar(2)
	await acomodar()


func tocar(c: Control) -> void:
	verificar(c != null and c.is_visible_in_tree(), "alvo visível ao toque: %s" % (str(c.name) if c else "nulo"))
	if c == null:
		return
	var p := root.get_final_transform() * visivel(c).get_center()
	for apertado in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = p
		t.pressed = apertado
		Input.parse_input_event(t)
		await acomodar(2)
	await acomodar()


func tecla(k: Key) -> void:
	for apertado in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = apertado
		Input.parse_input_event(e)
		await acomodar(2)
	await acomodar()


func ui() -> Node:
	return game.get_node("ControladorJornada")


func chamada() -> Control:
	return ui().call("chamada_salario") as Control


func respostas() -> Array[Button]:
	return chamada().call("respostas")


func limites(etapa: String) -> void:
	var area := app().get_global_rect().grow(0.5)
	for item in app().find_children("*", "Control", true, false):
		var c := item as Control
		if not c.is_visible_in_tree() or c.get_global_rect().size == Vector2.ZERO:
			continue
		var pai := c.get_parent()
		var recortado := false
		while pai != null and pai != app():
			if pai is ScrollContainer or (pai is Control and (pai as Control).clip_contents):
				recortado = true
			pai = pai.get_parent()
		if recortado:
			continue
		verificar(area.encloses(c.get_global_rect()), "%s: %s dentro do painel" % [etapa, c.name])
		if c.get_parent() is Panel:
			verificar((c.get_parent() as Control).get_global_rect().grow(0.5).encloses(c.get_global_rect()), "%s: %s dentro do cartão" % [etapa, c.name])
	var rodape := no("Rodape") as Control
	for item in (no("Corpo") as Control).get_children():
		var n := item as Control
		if n != null and n.is_visible_in_tree():
			verificar(n.get_global_rect().end.y <= rodape.get_global_rect().position.y + 0.5, "%s: %s não cobre o rodapé" % [etapa, n.name])


func limites_chamada(etapa: String) -> void:
	var c := chamada()
	verificar(c != null and c.is_visible_in_tree(), "%s: chamada visível" % etapa)
	if c == null:
		return
	var area := c.get_global_rect().grow(0.5)
	verificar(c.size == Vector2(844, 390), "%s: chamada em 844×390" % etapa)
	for b in respostas():
		verificar(area.encloses(b.get_global_rect()), "%s: resposta dentro da chamada" % etapa)
	var r := c.find_child("ResultadoSalario", true, false) as Control
	if r != null:
		verificar(area.encloses(r.get_global_rect()), "%s: resultado dentro da chamada" % etapa)
	verificar(root.find_child("PainelD20", true, false) == null, "%s: sem animação do D20" % etapa)


func nova_partida() -> void:
	game.state = Simulation.nova_partida({"semente": 42})
	game.rodando = false
	var vaga := Catalogo.vaga("zapfood_pl")
	load("res://tests/apoio_carreira.gd").qualificar(game.state, vaga)
	ProcessoSeletivo.candidatar(game.state, vaga)
	var c := ProcessoSeletivo.situacao(game.state, "zapfood_pl")
	c["etapa"] = "entrevista"
	ProcessoSeletivo.registrar_entrevista(game.state, c["id"], 100, 0)
	game.responder_proposta(str(c["id"]), true)
	game.state.dia = int(game.state.emprego["inicio_dia"])
	game.state.emprego["salario"] = 400000
	game.state.emprego["chefe"] = "nara"
	game.state.energia = 80
	game.state.estresse = 10
	Trabalho.preparar(game.state)
	Banco.atualizar(game.state)
	cel.abrir_app("empregos")
	await acomodar()


func face(resultado: String, argumento: String) -> int:
	var p := RpgSocial.previa(game.state, "salario", NegociacaoSalarial.modificadores(game.state, argumento))
	for f in range(1, 21):
		if str(MotorD20.calcular_social(p, f)["resultado"]) == resultado:
			return f
	return 0


func fluxo(resultado: String, entrada: String, pct: int) -> void:
	await nova_partida()
	var q := "gif-%s-" % resultado
	await captura(q + "1")
	await acionar(no("NegociarSalario") as Control, entrada)
	verificar(no("PainelSalario") != null, "%s: painel salarial por %s" % [resultado, entrada])
	verificar(texto("SalarioAtual").contains(Finance.formatar_moeda(400000, game.state.moeda)), "%s: salário atual" % resultado)
	verificar(texto("UltimaNegociacao").contains("nenhuma"), "%s: sem negociação anterior" % resultado)
	verificar(texto("DisponibilidadeSalario").begins_with("Disponível"), "%s: disponível" % resultado)
	limites(resultado + " painel")
	await captura(q + "2")
	await acionar(no("ConversarGestor") as Control, entrada)
	limites_chamada(resultado)
	if chamada() == null:
		return
	verificar(game.tem_motivo("negociacao_salarial"), "%s: relógio parado na chamada" % resultado)
	var botoes := respostas()
	verificar(botoes.size() == 3, "%s: três respostas" % resultado)
	var estilos := {}
	for b in botoes:
		estilos[str(b.theme_type_variation)] = true
	verificar(estilos.size() == 1, "%s: respostas com o mesmo estilo" % resultado)
	await captura(q + "3")
	var alvo := botoes[1]
	if entrada == "teclado":
		await tecla(KEY_DOWN)
		verificar(root.gui_get_focus_owner() == alvo, "%s: seta move o foco" % resultado)
		await captura(q + "4")
	chamada().set("dado_teste", face(resultado, str(alvo.get_meta("opcao"))))
	await acionar(alvo, entrada)
	var reg: Dictionary = chamada().call("resultado_salario")
	verificar(str(reg.get("resultado", "")) == resultado, "%s: resultado" % resultado)
	verificar(int(reg.get("salario_depois", 0)) == 400000 + 4000 * pct, "%s: reajuste de %d%%" % [resultado, pct])
	var salvo: Dictionary = root.get_node("SaveSystem").ler()
	var gravado: Array = salvo.get("emprego", {}).get("negociacao_salarial", {}).get("historico", [])
	verificar(gravado.size() == 1 and str(gravado[0]["resultado"]) == resultado, "%s: gravado antes da reação" % resultado)
	var resumo := chamada().find_child("ResultadoSalario", true, false) as Label
	verificar(resumo != null and resumo.text.begins_with(NegociacaoSalarial.texto(resultado)), "%s: resultado exibido" % resultado)
	if pct > 0 and resumo != null:
		verificar(resumo.text.contains("Vigência"), "%s: vigência exibida" % resultado)
	limites_chamada(resultado + " resultado")
	await captura("resultado-%s" % resultado)
	await captura(q + "5")
	await acionar(respostas()[0], entrada)
	verificar(chamada() == null and not game.tem_motivo("negociacao_salarial"), "%s: chamada encerrada" % resultado)
	verificar(no("PainelSalario") != null, "%s: volta ao painel" % resultado)
	verificar(texto("UltimaNegociacao").contains(GameClock.formatar_data(game.state.dia)), "%s: data da última" % resultado)
	verificar((no("ConversarGestor") as Button).disabled, "%s: cooldown bloqueia" % resultado)
	verificar(texto("DisponibilidadeSalario").contains(GameClock.formatar_data(game.state.dia + 90)), "%s: próxima data" % resultado)
	limites(resultado + " depois")
	await captura(q + "6")
	await captura("painel-%s" % resultado)


func acionar(c: Control, entrada: String) -> void:
	match entrada:
		"toque":
			await tocar(c)
		"teclado":
			if c != null and root.gui_get_focus_owner() != c:
				c.grab_focus()
				await acomodar(2)
			await tecla(KEY_ENTER)
		_:
			await clicar(c)


func rodar() -> void:
	capturas = OS.get_cmdline_user_args().has("--capturas")
	create_timer(400.0 if capturas else 120.0).timeout.connect(func() -> void:
		printerr("Negociação salarial: tempo excedido.")
		quit(1))
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nvar dados := {}\nfunc escrever(d: Dictionary) -> Error:\n\tdados = JSON.parse_string(JSON.stringify(d))\n\treturn OK\nfunc ler() -> Dictionary:\n\treturn dados\nfunc tem_save() -> bool:\n\treturn not dados.is_empty()\n"
	memoria.reload()
	root.get_node("SaveSystem").set_script(memoria)
	var settings := root.get_node("Settings")
	var reduzir: bool = settings.reduzir_movimento
	settings.reduzir_movimento = true
	if janela():
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(-20, -20), Vector2(-10, -20), Vector2(-10, -10)]))
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		await create_timer(0.5).timeout
	var flags: Dictionary = MotorD20.dados()["feature_flags"]
	var antes := flags.duplicate()
	game = root.get_node("Game")
	game.state = Simulation.nova_partida({"semente": 42})
	game.rodando = false
	cel = load("res://scenes/celular/celular.tscn").instantiate() as Control
	root.add_child(cel)
	await acomodar()

	await nova_partida()
	verificar(no("AcoesRpg") == null, "flags desligadas: sem ações")
	for f in ["rpg_social_v1", "negociacao_salarial_v1", "banco_horas_v1", "jornada_flexivel_v2"]:
		flags[f] = true
	cel.abrir_app("empregos")
	await acomodar()
	verificar(no("NegociarSalario") != null and no("BancoHoras") != null, "contrato único mostra as ações")
	limites("contrato único")
	await captura("01-contrato-unico")

	# Vários contratos: ações só no vínculo ativo real.
	var lista := ContratosV2.contratos(game.state)
	var outro: Dictionary = lista[0].duplicate(true)
	outro["id"] = "outro"
	outro["empresa"] = "Outra Firma"
	lista.append(outro)
	app().call("mostrar_contratos", lista)
	await acomodar()
	verificar(no("NegociarSalario") != null and no("BancoHoras") != null, "vários contratos mostram as ações")
	limites("vários contratos")
	await captura("02-varios-contratos")
	app().call("selecionar", "outro")
	await acomodar()
	verificar(no("AcoesRpg") == null, "vínculo de demonstração sem ações")
	app().call("selecionar", str(lista[0]["id"]))
	await acomodar()
	await clicar(no("NegociarSalario") as Control)
	verificar(no("PainelSalario") != null, "painel abre no layout de vários contratos")
	await clicar(no("Voltar") as Control)
	verificar(no("PainelSalario") == null, "Voltar fecha o painel salarial")

	# Sair antes de responder não consome a solicitação.
	await nova_partida()
	await clicar(no("NegociarSalario") as Control)
	await clicar(no("ConversarGestor") as Control)
	await tecla(KEY_ESCAPE)
	var v3: VideochamadaV3 = chamada().call("chamada") if chamada() != null else null
	verificar(v3 != null and v3.confirmacao_aberta(), "Esc pede confirmação na chamada")
	verificar(cel.painel_aberto(), "Esc não fecha o celular por trás")
	if v3 != null:
		await captura("03-sair-antes")
		await clicar(v3._confirmacao_sair)
	verificar(chamada() == null and NegociacaoSalarial.historico(game.state).is_empty(), "sair antes não consome")

	await fluxo("sucesso_critico", "mouse", 10)
	await fluxo("sucesso", "toque", 5)
	await fluxo("falha", "teclado", 0)
	await fluxo("falha_critica", "mouse", 0)
	verificar(int(game.state.trabalho["confianca"]) == 57, "falha crítica tira 3 de confiança")

	# Vigência e recarga.
	await fluxo("sucesso_critico", "mouse", 10)
	var reg := NegociacaoSalarial.ultima(game.state)
	verificar(game.continuar(), "carregar o save")
	game.rodando = false
	verificar(str(NegociacaoSalarial.ultima(game.state).get("id", "")) == str(reg["id"]), "resultado persiste")
	verificar(not bool(game.negociar_salario(20, "entregas")["ok"]), "sem nova rolagem após carregar")
	game.state.dia = int(reg["vigencia_dia"])
	Banco.atualizar(game.state)
	cel.abrir_app("empregos")
	await acomodar()
	verificar(texto("Salario") == Finance.formatar_moeda(440000, game.state.moeda), "contrato mostra o novo salário")
	await captura("04-contrato-reajustado")
	await clicar(no("NegociarSalario") as Control)
	verificar(texto("ResultadoNegociacao").contains("em vigor desde"), "painel indica vigência aplicada")
	await captura("05-painel-em-vigor")
	game.state.dia = int(reg["pagamento_dia"])
	var saldo: int = game.state.saldo
	Banco.atualizar(game.state)
	verificar(game.state.saldo > saldo, "pagamento creditado no banco")
	game.state.dia = int(reg["dia"]) + 90
	cel.abrir_app("empregos")
	await acomodar()
	await clicar(no("NegociarSalario") as Control)
	verificar(not (no("ConversarGestor") as Button).disabled, "liberado após 90 dias")

	# Teto.
	await nova_partida()
	var teto := NegociacaoSalarial.teto(game.state)
	game.state.emprego["salario"] = teto - 10000
	cel.abrir_app("empregos")
	await acomodar()
	await clicar(no("NegociarSalario") as Control)
	ui().set("dado_teste", 20)
	await clicar(no("ConversarGestor") as Control)
	ui().set("dado_teste", 0)
	await clicar(respostas()[0])
	var lim: Dictionary = chamada().call("resultado_salario")
	verificar(int(lim.get("salario_depois", 0)) == teto and str(lim.get("categoria", "")) == "limitado", "teto limita o reajuste")
	await captura("06-teto")
	await clicar(respostas()[0])

	for f in antes:
		flags[f] = antes[f]
	settings.reduzir_movimento = reduzir
	print("Negociação salarial: %d verificações, %d falhas" % [verificacoes, falhas])
	quit(0 if falhas == 0 else 1)
