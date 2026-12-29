extends SceneTree
## Painéis da jornada flexível, da reunião de horas e do banco. Flags ligadas só nesta sessão.
##   HOME=... godot -s tests/verificar_rpg_social_jornada.gd -- --rpg-social-v1 --jornada-flexivel-v2 --banco-horas-v1 --capturas
## Capturas em /tmp/rpg-social/capturas/. Não escreve no save do usuário.

var falhas := 0
var verificacoes := 0
var game: Node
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
		await create_timer(0.25).timeout


func captura(nome: String) -> void:
	if not (capturas and janela()):
		return
	await acomodar()
	await RenderingServer.frame_post_draw
	var tam := DisplayServer.window_get_size()
	var pasta := "/tmp/rpg-social/capturas/%dx%d" % [tam.x, tam.y]
	DirAccess.make_dir_recursive_absolute(pasta)
	root.get_texture().get_image().save_png("%s/%s.png" % [pasta, nome])
	# Sequência curta para o GIF do fluxo.
	root.get_texture().get_image().save_png("%s/%s-quadro.png" % [pasta, nome])


func clicar(c: Control) -> void:
	verificar(c != null and c.is_visible_in_tree(), "alvo visível")
	if c == null:
		return
	var p := root.get_final_transform() * c.get_global_rect().get_center()
	var m := InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = true
	m.position = p
	m.global_position = p
	Input.parse_input_event(m)
	await acomodar(2)
	m = InputEventMouseButton.new()
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = false
	m.position = p
	m.global_position = p
	Input.parse_input_event(m)
	await acomodar(3)


func botao_com(ui: Node, trecho: String) -> Button:
	for b in ui.find_children("*", "Button", true, false):
		if str(b.text).contains(trecho):
			return b
	return null


func rodar() -> void:
	create_timer(40).timeout.connect(func(): quit(1))
	capturas = OS.get_cmdline_user_args().has("--capturas")
	MotorD20.dados()["feature_flags"]["rpg_social_v1"] = true
	MotorD20.dados()["feature_flags"]["jornada_flexivel_v2"] = true
	MotorD20.dados()["feature_flags"]["banco_horas_v1"] = true
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nfunc escrever(_dados: Dictionary) -> Error:\n\treturn OK\n"
	verificar(memoria.reload() == OK, "save isolado")
	root.get_node("SaveSystem").set_script(memoria)
	root.get_node("Settings").reduzir_movimento = true
	if OS.get_cmdline_user_args().has("--escala2"):
		DisplayServer.window_set_size(Vector2i(1688, 780))
	else:
		root.size = Vector2i(844, 390)
		DisplayServer.window_set_size(Vector2i(844, 390))
	game = root.get_node("Game")
	game.state = Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	game.state.dia = 8
	game.state.emprego = {"candidatura": "emprego1", "empresa": "Firma do Café", "contrato": "CLT remoto",
		"escala": "Seg a sex, 9h às 18h", "inicio_dia": 1, "salario": 800000, "pagamento": "clt", "chefe": ""}
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(game.state)
	Trabalho.preparar(game.state)
	game.state.minuto = 540
	var cena: Control = load("res://scenes/trabalho/trabalho.tscn").instantiate()
	root.add_child(cena)
	current_scene = cena
	await acomodar()
	game.rodando = false
	game.acao_trabalho("iniciar")
	if str(game.state.trabalho["jornada"]["fase"]) == "justificativa":
		game.acao_trabalho("justificar", 0)
	game.acao_trabalho("onboarding", 0)
	game.acao_trabalho("esperar_daily")
	game.acao_trabalho("entrar_daily")
	game.acao_trabalho("daily", 1)
	game.state.minuto = 1080
	game._emitir(Trabalho.atualizar(game.state))
	game._sincronizar_pausas_automaticas()
	var ui: CanvasLayer = game.get_node("ControladorJornada")
	ui._atualizar(game.state)
	await acomodar()
	verificar(ui.visible, "painel de fim de expediente visível")
	verificar(botao_com(ui, "Encerrar") != null, "botão encerrar")
	verificar(botao_com(ui, "Continuar") != null, "botão continuar")
	await captura("fim-expediente")
	await clicar(botao_com(ui, "Continuar"))
	verificar(JornadaFlexivel.em_hora_extra(game.state), "continuou em hora extra")
	await captura("hora-extra")
	game.acao_trabalho("encerrar")
	verificar(bool(game.state.trabalho["jornada"]["fechada"]), "encerrou depois da hora extra")

	var d := BancoHoras.estado(game.state)
	d["conjuntos"] = {"he:1": {"id": "he:1", "mes": 0, "minutos": 1200, "valor_hora": 5000,
		"salario": 800000, "status": "pendente", "pago": false, "historico": [], "reuniao_dia": game.state.dia}}
	ui._modo = ""
	ui._atualizar(game.state)
	game._sincronizar_pausas_automaticas()
	await acomodar()
	verificar(ui.visible, "reunião de horas visível")
	await captura("reuniao-horas")
	await clicar(botao_com(ui, "Conversar"))
	await captura("reuniao-horas-resultado")
	verificar(str(BancoHoras.estado(game.state)["conjuntos"]["he:1"].get("status", "")) != "pendente", "reunião registrou resultado")

	BancoHoras.estado(game.state)["saldo_minutos"] = 480
	ui.abrir_banco()
	await acomodar()
	verificar(ui.visible, "banco de horas visível")
	verificar(botao_com(ui, "Folga de um dia") != null, "pedido de folga")
	await captura("banco-horas")
	cena.queue_free()
	await process_frame
	print("RPG social, jornada e banco: %d verificações, %d falhas" % [verificacoes, falhas])
	quit(0 if falhas == 0 else 1)
