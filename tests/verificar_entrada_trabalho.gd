extends SceneTree
## Unificação de Contratos e Expediente (ADR 0027), com cenas reais e entrada real.
##   godot --headless -s tests/verificar_entrada_trabalho.gd
##   godot -s tests/verificar_entrada_trabalho.gd -- --capturas --escala=1 [--gif]
##   godot -s tests/verificar_entrada_trabalho.gd -- --capturas --escala=2
## Save isolado em memória. Capturas em /tmp/contratos-expediente/<LxA>/.

var falhas := 0
var checagens := 0
var game: Node
var ctrl: CanvasLayer
var capturas := false
var gif := false
var quadro := 0
var pasta := ""
var confirmacoes: Array = []


func _init() -> void:
	rodar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
	checagens += 1
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func janela() -> bool:
	return DisplayServer.get_name() != "headless"


func acomodar(n := 4) -> void:
	for i in n:
		await process_frame


func liberar_intervalo() -> void:
	await create_timer(0.35).timeout
	await acomodar()


func captura(nome: String) -> void:
	if not (capturas and janela()):
		return
	await acomodar(3)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(pasta + nome + ".png")


func filmar(repetir := 1) -> void:
	if not (gif and janela()):
		return
	await acomodar(3)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	for i in repetir:
		img.save_png(pasta + "gif/quadro_%03d.png" % quadro)
		quadro += 1


func ponto(c: Control) -> Vector2:
	var r := c.get_global_rect()
	var pai := c.get_parent()
	while pai:
		if pai is ScrollContainer:
			(pai as ScrollContainer).ensure_control_visible(c)
		pai = pai.get_parent()
	return root.get_final_transform() * r.get_center()


func clicar(c: Control) -> void:
	verificar(c != null and is_instance_valid(c) and c.is_visible_in_tree(), "alvo visível: %s" % (str(c.name) if c != null and is_instance_valid(c) else "nulo"))
	if c == null or not is_instance_valid(c):
		return
	ponto(c)
	await acomodar(2)
	await clicar_em(ponto(c))


func clicar_em(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	Input.parse_input_event(m)
	await acomodar(1)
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
	verificar(c != null and c.is_visible_in_tree(), "alvo visível ao toque")
	if c == null:
		return
	ponto(c)
	await acomodar(2)
	var p := ponto(c)
	for apertado in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = p
		t.pressed = apertado
		Input.parse_input_event(t)
		await acomodar(2)
	await acomodar()


func tecla(codigo: Key) -> void:
	for apertado in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.physical_keycode = codigo
		e.pressed = apertado
		Input.parse_input_event(e)
		await acomodar(2)
	await acomodar()


func no(nome: String) -> Control:
	return ctrl.find_child(nome, true, false) as Control


func aberto() -> bool:
	return bool(ctrl.call("aberto"))


func modo() -> String:
	return str(ctrl.call("modo"))


func texto(nome: String) -> String:
	var l := no(nome) as Label
	return l.text if l != null else ""


func estado(contrato := "CLT remoto", id := "c1", empresa := "Firma do Café", dia := 8, minuto := 500) -> GameState:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	s.dia = dia
	s.minuto = minuto
	if not contrato.is_empty():
		s.emprego = {"candidatura": id, "empresa": empresa, "cargo": "Desenvolvedor", "contrato": contrato,
			"escala": "Seg a sex, 9h às 18h", "inicio_dia": 1, "salario": 270000, "pagamento": "clt",
			"chefe": str(Catalogo.CHEFES[0]["id"]), "dias_de_trabalho": [1, 2, 3, 4, 5]}
		Trabalho.preparar(s)
	return s


func preparar(s: GameState) -> void:
	if aberto():
		ctrl.call("_fechar")
	ctrl.set("contextos_adicionais", [] as Array[GameState])
	if current_scene != null:
		var antiga := current_scene
		current_scene = null
		root.remove_child(antiga)
		antiga.free()
	game.state = s
	game.limpar_pausas()
	game.chegada_pendente = false
	game.contrato_expediente = ""
	game._minutos_acumulados = 0.0
	game.velocidade_id = GameClock.VELOCIDADE_RAPIDO
	var casa: Control = load("res://scenes/casa/casa.tscn").instantiate()
	root.add_child(casa)
	current_scene = casa
	game.rodando = false
	confirmacoes.clear()
	await liberar_intervalo()


func trabalhar() -> Control:
	return current_scene.get_node("Palco/Botoes/Trabalhar") as Control


func abrir_celular(id: String) -> Control:
	var c := current_scene.get_node_or_null("Palco/Celular") as Control
	if c == null:
		current_scene.call("_abrir_celular")
		c = current_scene.get_node_or_null("Palco/Celular") as Control
	c.call("abrir_app", id)
	await acomodar()
	return c


func jornada() -> Dictionary:
	return game.state.trabalho.get("jornada", {})


func cena(caminho: String) -> bool:
	return current_scene != null and current_scene.scene_file_path == caminho


func esperar_trabalho() -> void:
	var inicio := Time.get_ticks_msec()
	while Time.get_ticks_msec() - inicio < 12000:
		await process_frame
		if cena("res://scenes/trabalho/trabalho.tscn") and not aberto():
			break
	await acomodar(6)


func geometria(etapa: String) -> void:
	await acomodar(3)
	var painel := no("Painel")
	var tela := root.get_visible_rect()
	verificar(painel != null and tela.grow(0.5).encloses(painel.get_global_rect()), etapa + ": modal dentro da tela")
	if painel == null:
		return
	verificar(painel.get_global_rect().get_center().distance_to(tela.get_center()) <= 2.0, etapa + ": modal centralizado")
	var rolagem := no("Rolagem") as ScrollContainer
	for item in painel.find_children("*", "Control", true, false):
		var c := item as Control
		if not c.is_visible_in_tree() or rolagem.is_ancestor_of(c):
			continue
		verificar(painel.get_global_rect().grow(0.5).encloses(c.get_global_rect()), "%s: %s dentro do modal" % [etapa, c.name])


func avancar_ate_convite() -> void:
	game.rodando = true
	for i in 200:
		game._process(1.0)
		if game.tem_motivo(game.MOTIVO_EXPEDIENTE):
			break
	await acomodar()


func rodar() -> void:
	var args := OS.get_cmdline_user_args()
	capturas = args.has("--capturas")
	gif = args.has("--gif")
	create_timer(240.0 if capturas else 120.0).timeout.connect(func() -> void:
		printerr("Entrada no trabalho: tempo excedido.")
		quit(1))
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nvar dados: Dictionary = {}\nfunc escrever(d: Dictionary) -> Error:\n\tdados = d.duplicate(true)\n\treturn OK\nfunc ler() -> Dictionary:\n\treturn dados.duplicate(true)\nfunc tem_save() -> bool:\n\treturn not dados.is_empty()\nfunc apagar() -> void:\n\tdados = {}\n"
	memoria.reload()
	root.get_node("SaveSystem").set_script(memoria)
	var settings := root.get_node("Settings")
	var reduzir: bool = settings.reduzir_movimento
	settings.reduzir_movimento = true
	var escala := 2 if args.has("--escala=2") else 1
	if janela():
		DisplayServer.window_set_size(Vector2i(844, 390) * escala)
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(-20, -20), Vector2(-10, -20), Vector2(-10, -10)]))
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	else:
		root.size = Vector2i(844, 390)
	await acomodar(6)
	var tam := DisplayServer.window_get_size() if janela() else Vector2i(844, 390)
	pasta = "/tmp/contratos-expediente/%dx%d/" % [tam.x, tam.y]
	if capturas or gif:
		DirAccess.make_dir_recursive_absolute(pasta + "gif")
	game = root.get_node("Game")
	ctrl = game.call("entrada_trabalho_controlador")
	ctrl.connect("entrada_confirmada", func(id: String, destino: String) -> void: confirmacoes.append([id, destino]))
	var schema: int = GameState.SCHEMA_VERSION

	# Sem contrato: orientação e acesso ao Linkadão.
	await preparar(estado(""))
	verificar((trabalhar() as Button).visible, "Trabalhar aparece sem contrato")
	await clicar(trabalhar())
	verificar(aberto() and modo() == "sem_contrato", "sem contrato mostra orientação")
	await geometria("sem contrato")
	await clicar(no("ProcurarVagas"))
	var cel := current_scene.get_node_or_null("Palco/Celular")
	verificar(not aberto() and cel != null and cel.call("app_atual") == "vagas", "orientação abre o Linkadão")

	# Navegação do celular e rotas antigas.
	await preparar(estado())
	cel = await abrir_celular("inicio")
	var home: Control = cel.call("home")
	var nomes: Array[String] = []
	for b in home.call("botoes"):
		nomes.append(str(b.get_meta("rotulo")))
	verificar(not nomes.has("Expediente"), "ícone Expediente removido")
	verificar(nomes.find("AbreFácil") == 6, "AbreFácil ocupa a posição do Expediente")
	var abrefacil := home.find_child("App_startup", true, false) as Control
	verificar(abrefacil != null and str(abrefacil.get_meta("estado")) == "bloqueado", "AbreFácil indisponível")
	await clicar(abrefacil)
	verificar(not cel.call("painel_aberto"), "AbreFácil não abre painel")
	await captura("06-celular")
	cel.call("abrir_app", "trabalho")
	await acomodar()
	verificar(cel.call("app_atual") == "empregos", "rota antiga trabalho abre Contratos")
	cel.call("abrir_app", "banco")
	cel.call("selecionar_app", "expediente")
	await acomodar()
	verificar(cel.call("app_atual") == "empregos", "rota antiga expediente abre Contratos")

	# Antes da janela: próximo horário.
	await preparar(estado())
	await clicar(trabalhar())
	verificar(aberto() and modo() == "indisponivel", "antes da janela: indisponível")
	verificar(texto("ProximoHorario").contains("08:30"), "informa próximo horário: " + texto("ProximoHorario"))
	await geometria("indisponível")
	await captura("05-indisponivel")
	await tecla(KEY_ESCAPE)
	verificar(not aberto() and not game.tem_motivo(game.MOTIVO_ENTRADA_MODAL), "Esc fecha e libera a pausa")
	verificar(not jornada().has("entrada_adiada"), "fechar antes da janela não dispensa o convite")

	# Convite automático, pausa, bloqueio de fundo e cancelamento.
	await preparar(estado())
	game.state.minuto = 509
	await avancar_ate_convite()
	verificar(game.state.minuto == 510, "convite exatamente às 08:30")
	verificar(aberto() and modo() == "individual", "convite automático individual")
	verificar(texto("Titulo") == "Hora de trabalhar!", "título do convite")
	verificar(texto("Empresa") == "Firma do Café" and texto("Modalidade") == "Remoto", "dados do contrato no convite")
	verificar(texto("Reuniao") == "Daily às 09:45", "próxima reunião")
	await geometria("convite individual")
	await captura("01-convite-individual")
	for i in 5:
		game._process(2.0)
	verificar(game.state.minuto == 510, "relógio congelado durante a decisão")
	verificar(not game.acao_trabalho("iniciar"), "ação de fundo bloqueada")
	verificar(not game.comprar_veiculo("bicicleta"), "compra de fundo bloqueada")
	var fundo_botao := current_scene.get_node("%Celular") as Control
	await clicar_em(root.get_final_transform() * fundo_botao.get_global_rect().get_center())
	verificar(current_scene.get_node_or_null("Palco/Celular") == null and aberto(), "clique no fundo não abre o celular")
	await tecla(KEY_TAB)
	var foco := root.gui_get_focus_owner()
	verificar(foco != null and ctrl.is_ancestor_of(foco), "foco permanece no modal")
	game.pausar("teste_outra_pausa", game.TIPO_AUTOMATICA)
	await clicar(no("AgoraNao"))
	verificar(not aberto(), "Agora não fecha")
	verificar(bool(jornada().get("entrada_adiada", false)), "Agora não usa a regra existente")
	verificar(game.tem_motivo("teste_outra_pausa") and not game.tem_motivo(game.MOTIVO_ENTRADA_MODAL), "outra pausa continua ativa")
	game.retomar("teste_outra_pausa")
	verificar(game.velocidade_id == GameClock.VELOCIDADE_RAPIDO and game.relogio_anda(), "velocidade anterior preservada")
	game.rodando = false
	await liberar_intervalo()
	verificar(not aberto(), "convite dispensado não reaparece")

	# Entrada pela casa, com toque e repetição.
	await clicar(trabalhar())
	verificar(aberto() and modo() == "individual", "Trabalhar reabre a confirmação")
	await tecla(KEY_ESCAPE)
	verificar(not aberto() and not bool(jornada().get("iniciou", false)), "cancelar não inicia")
	await liberar_intervalo()
	await clicar(trabalhar())
	var iniciar := no("Iniciar")
	var p_iniciar := ponto(iniciar)
	await tocar(iniciar)
	await clicar_em(p_iniciar)
	await esperar_trabalho()
	verificar(cena("res://scenes/trabalho/trabalho.tscn"), "entrada remota abre o expediente")
	verificar(bool(jornada().get("iniciou", false)) and int(jornada().get("entrada_minuto", -1)) == 510, "entrada remota registrada às 08:30")
	verificar(int(jornada().get("atraso", -1)) == 0, "sem falso atraso")
	verificar(confirmacoes == [["c1", "mesa"]], "uma confirmação remota: %s" % str(confirmacoes))
	verificar(str(current_scene.get("_contrato_id")) == "c1", "cena do expediente guarda o contrato")
	game.rodando = false
	await captura("03-entrada-remota")

	# Continuar expediente em andamento não inicia de novo.
	game.acao_trabalho("onboarding", 1)
	current_scene.call("_abrir_celular")
	cel = current_scene.get_node("Palco/Celular")
	cel.call("abrir_app", "empregos")
	await liberar_intervalo()
	await clicar(cel.call("app").call("botao_expediente"))
	verificar(aberto() and (no("Iniciar") as Button).text == "Continuar expediente", "contrato em andamento oferece continuar")
	await clicar(no("Iniciar"))
	verificar(not aberto() and cena("res://scenes/trabalho/trabalho.tscn"), "continuar permanece no expediente")
	verificar(int(jornada().get("entrada_minuto", -1)) == 510, "continuar preserva a entrada")

	# Contratos: entrada por teclado.
	var manual := estado("CLT remoto", "c1", "Firma do Café", 8, 520)
	manual.trabalho["jornada"]["entrada_adiada"] = true
	await preparar(manual)
	cel = await abrir_celular("empregos")
	await captura("07-contratos")
	await clicar(cel.call("app").call("botao_expediente"))
	verificar(aberto() and modo() == "individual" and str(ctrl.call("selecionado")) == "c1", "Contratos abre o contrato selecionado")
	(no("Iniciar") as Button).grab_focus()
	await tecla(KEY_ENTER)
	await tecla(KEY_ENTER)
	await esperar_trabalho()
	verificar(cena("res://scenes/trabalho/trabalho.tscn") and bool(jornada().get("iniciou", false)), "Enter inicia pelo Contratos")
	verificar(confirmacoes.size() == 1, "teclado repetido não duplica")
	game.rodando = false

	# Presencial: transporte, voltar e cancelar.
	await preparar(estado("CLT presencial", "c1", "Firma do Café", 8, 419))
	game.state.veiculos.assign(["moto"])
	await avancar_ate_convite()
	verificar(game.state.minuto == 420 and aberto(), "presencial chama 120 minutos antes")
	verificar(texto("Transporte") == "Precisa de transporte", "presencial informa transporte")
	game.rodando = false
	await clicar(no("Iniciar"))
	verificar(modo() == "transporte", "confirmar presencial mostra transporte")
	verificar((no("Transporte_carro") as Button).disabled, "carro não comprado fica bloqueado")
	verificar(not (no("Transporte_moto") as Button).disabled, "moto comprada disponível")
	verificar(no("Transporte_pe") == null, "volta a pé não aparece na ida")
	await geometria("transporte")
	await captura("04-transporte")
	await clicar(no("Voltar"))
	verificar(modo() == "individual" and game.tem_motivo(game.MOTIVO_ENTRADA_MODAL), "Voltar mantém a decisão pausada")
	await clicar(no("Iniciar"))
	var saldo: int = game.state.saldo
	var energia: int = game.state.energia
	var custo := Transporte.custo(game.state, "moto", false)
	await clicar(no("Transporte_moto"))
	await esperar_trabalho()
	verificar(cena("res://scenes/trabalho/trabalho.tscn") and str(jornada().get("fase", "")) == "trajeto", "transporte inicia o trajeto")
	verificar(game.state.saldo == saldo - custo and game.state.energia == energia - 7, "transporte cobra custo e energia uma vez")
	verificar(int(jornada().get("chegada", 0)) == 455, "chegada prevista às 07:35")
	verificar(confirmacoes == [["c1", "porta"]], "sinal de integração para a porta")
	game.rodando = false

	# Cancelamento pelo motorista do app.
	var cancelou := false
	for semente in 40:
		var s := estado("CLT presencial", "c1", "Firma do Café", 8, 430)
		s.semente = semente
		if Transporte.cancela(s, 0, false):
			await preparar(s)
			cancelou = true
			break
	verificar(cancelou, "cenário de cancelamento encontrado")
	await acomodar()
	if not aberto():
		await clicar(trabalhar())
	await clicar(no("Iniciar"))
	saldo = game.state.saldo
	await clicar(no("Transporte_app"))
	verificar(aberto() and modo() == "transporte", "cancelamento do motorista mantém a escolha")
	verificar(game.state.saldo == saldo and game.state.minuto == 450, "cancelamento perde 20 minutos sem cobrar")
	verificar(game.tem_motivo(game.MOTIVO_ENTRADA_MODAL), "relógio continua parado após cancelamento")
	await clicar(no("AgoraNao"))
	verificar(not aberto() and str(jornada().get("fase", "")) == "pronto", "Agora não cancela a saída")

	# Híbrido: segunda presencial, terça remoto.
	await preparar(estado("CLT híbrido", "c1", "Firma do Café", 8, 430))
	await acomodar()
	verificar(aberto() and texto("Modalidade") == "Híbrido · presencial hoje", "híbrido na segunda é presencial")
	await clicar(no("Iniciar"))
	verificar(modo() == "transporte", "híbrido presencial pede transporte")
	await preparar(estado("CLT híbrido", "c1", "Firma do Café", 9, 509))
	await avancar_ate_convite()
	verificar(aberto() and texto("Modalidade") == "Híbrido · remoto hoje", "híbrido na terça é remoto")
	game.rodando = false
	await clicar(no("Iniciar"))
	await esperar_trabalho()
	verificar(bool(jornada().get("iniciou", false)) and str(jornada().get("local", "")) == "casa", "híbrido remoto inicia em casa")
	game.rodando = false

	# Contrato inativo e contrato que mudou com o modal aberto.
	var inativo := estado("CLT remoto", "c1", "Firma do Café", 8, 520)
	inativo.emprego["inicio_dia"] = 10
	await preparar(inativo)
	cel = await abrir_celular("empregos")
	verificar((cel.call("app").call("botao_expediente") as Button).disabled, "contrato futuro bloqueado em Contratos")
	ctrl.call("abrir_contrato", "contratos", "c1")
	await acomodar()
	verificar(modo() == "indisponivel", "contrato futuro não abre")
	await tecla(KEY_ESCAPE)
	await preparar(estado("CLT remoto", "c1", "Firma do Café", 8, 520))
	await acomodar()
	verificar(aberto(), "convite aberto antes de encerrar o contrato")
	game.state.emprego = {}
	await clicar(no("Iniciar"))
	verificar(cena("res://scenes/casa/casa.tscn") and confirmacoes.is_empty(), "contrato encerrado com modal aberto não inicia")

	# Múltiplos contratos: contextos em memória, pois a partida tem um vínculo por vez.
	var principal := estado("CLT remoto", "c1", "Firma do Café", 8, 509)
	var segundo := estado("CLT remoto", "c2", "NuBug", 8, 509)
	await preparar(principal)
	var extras: Array[GameState] = [segundo]
	ctrl.set("contextos_adicionais", extras)
	await filmar()
	game.rodando = true
	for i in 20:
		game._process(1.0)
		if game.tem_motivo(game.MOTIVO_EXPEDIENTE):
			break
	segundo.minuto = principal.minuto
	Trabalho.atualizar(segundo)
	await acomodar()
	verificar(aberto() and modo() == "selecao", "dois expedientes simultâneos mostram seleção")
	verificar((no("Iniciar") as Button).disabled, "seleção exige escolher uma empresa")
	await geometria("múltiplos")
	await captura("02-convite-multiplos")
	await filmar()
	await clicar(no("Contrato_c1"))
	verificar(str(ctrl.call("selecionado")) == "c1", "seleciona a empresa pelo id")
	await filmar()
	game.rodando = false
	await clicar(no("Iniciar"))
	await esperar_trabalho()
	verificar(bool(principal.trabalho["jornada"].get("iniciou", false)), "inicia o contrato selecionado")
	verificar(not bool(segundo.trabalho["jornada"].get("iniciou", false)), "não inicia o outro contrato")
	verificar(not bool(segundo.trabalho["jornada"].get("fechada", false)) and int(segundo.trabalho["confianca"]) == 60, "outro contrato sem penalidade")
	game.rodando = false
	await filmar(2)

	# Contratos com vários vínculos: cada seleção abre somente o próprio id.
	principal = estado("CLT remoto", "c1", "Firma do Café", 8, 520)
	segundo = estado("CLT presencial", "c2", "NuBug", 8, 520)
	principal.trabalho["jornada"]["entrada_adiada"] = true
	segundo.trabalho["jornada"]["entrada_adiada"] = true
	await preparar(principal)
	extras = [segundo]
	ctrl.set("contextos_adicionais", extras)
	cel = await abrir_celular("empregos")
	var lista: Array[Dictionary] = ContratosV2.contratos(principal)
	lista.append_array(ContratosV2.contratos(segundo))
	var app: Control = cel.call("app")
	app.call("mostrar_contratos", lista)
	await acomodar()
	await clicar(app.find_child("Contrato_c2", true, false) as Control)
	await clicar(app.call("botao_expediente"))
	verificar(aberto() and str(ctrl.call("selecionado")) == "c2" and texto("Empresa") == "NuBug", "Contratos abre exclusivamente o segundo contrato")
	await clicar(no("Iniciar"))
	verificar(modo() == "transporte", "segundo contrato presencial mostra transporte")
	await clicar(no("AgoraNao"))
	verificar(not bool(principal.trabalho["jornada"].get("iniciou", false)), "primeiro contrato intacto")

	# Save existente com convite pendente.
	var salvo := estado("CLT remoto", "c1", "Firma do Café", 8, 510)
	Trabalho.atualizar(salvo)
	game.state = salvo
	game.salvar()
	verificar(game.continuar(), "carrega save existente")
	var carregado: GameState = game.state
	await preparar(carregado)
	verificar(aberto() and modo() == "individual", "convite pendente volta ao carregar")
	verificar(GameState.SCHEMA_VERSION == schema, "schema do save preservado")

	ctrl.call("_fechar")
	ctrl.set("contextos_adicionais", [] as Array[GameState])
	game.rodando = false
	game.limpar_pausas()
	settings.reduzir_movimento = reduzir
	print("Entrada no trabalho: %d verificações, %d falhas" % [checagens, falhas])
	quit(0 if falhas == 0 else 1)
