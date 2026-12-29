extends SceneTree
## DEV Lab V2A: sprint de cinco dias corridos no quadro.
##   godot --headless -s tests/verificar_sprint_cinco_dias.gd
##   godot -s tests/verificar_sprint_cinco_dias.gd -- --capturas
const A := preload("res://tests/apoio_entregas.gd")
var falhas := 0
var game: Node
var cena: Control

func _init() -> void:
	rodar.call_deferred()

func verificar(ok: bool, mensagem: String) -> void:
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)

func acomodar() -> void:
	for i in 8:
		await process_frame

func abrir(s: GameState) -> void:
	if cena != null:
		cena.queue_free()
		await process_frame
	game.state = s
	cena = load("res://scenes/trabalho/trabalho.tscn").instantiate()
	root.add_child(cena)
	current_scene = cena
	await acomodar()
	game.rodando = false

func captura(nome: String) -> void:
	await acomodar()
	var desktop: Control = cena._computador
	var li := desktop._conteudo.get_node_or_null("Indicadores") as Label
	verificar(li != null, nome + ": indicadores visíveis")
	if li:
		var fonte := li.get_theme_font("font")
		var largura := fonte.get_string_size(li.text, HORIZONTAL_ALIGNMENT_LEFT, -1, li.get_theme_font_size("font_size")).x
		verificar(largura <= li.size.x + 1.0, "%s: texto dos indicadores cabe (%.0f/%.0f): %s" % [nome, largura, li.size.x, li.text])
		print(nome, " :: ", li.text)
	var periodo := desktop._conteudo.get_node_or_null("PeriodoSprint") as Label
	if periodo:
		var fonte_p := periodo.get_theme_font("font")
		var largura_p := fonte_p.get_string_size(periodo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, periodo.get_theme_font_size("font_size")).x
		verificar(largura_p <= periodo.size.x + 1.0, "%s: período cabe: %s" % [nome, periodo.text])
		verificar(desktop.get_global_rect().encloses(periodo.get_global_rect()), nome + ": período dentro do desktop")
		print(nome, " :: ", periodo.text)
	if OS.get_cmdline_user_args().has("--capturas") and DisplayServer.get_name() != "headless":
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		var pasta := ProjectSettings.globalize_path("res://_arquivo_local/relatorios_validacao/sprint_cinco_dias/")
		DirAccess.make_dir_recursive_absolute(pasta)
		root.get_texture().get_image().save_png(pasta + nome + ".png")

func rodar() -> void:
	create_timer(60).timeout.connect(func(): quit(1))
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nfunc escrever(_dados: Dictionary) -> Error:\n\treturn OK\n"
	verificar(memoria.reload() == OK, "save isolado")
	root.get_node("SaveSystem").set_script(memoria)
	root.get_node("Settings").reduzir_movimento = true
	game = root.get_node("Game")
	var flags: Dictionary = (MotorD20.dados()["feature_flags"] as Dictionary).duplicate()

	var s := A.partida(false)
	await abrir(s)
	igual_sprint(s, 8, 12, "segunda a sexta")
	await captura("01-segunda-a-sexta")

	A.concluir_atividades(s)
	verificar(bool(A.publicar(s)["ok"]), "publicação antecipada")
	igual_sprint(s, 8, 12, "deploy mantém a sprint")
	await abrir(s)
	await captura("02-deploy-antes-do-fim")

	for i in 5:
		A.proximo_dia(s)
	# A próxima sprint começou no sábado e termina na quarta.
	igual(int(s.trabalho["sprint_numero"]), 2, "segunda sprint")
	igual_sprint(s, 13, 17, "sábado a quarta")
	await abrir(s)
	await captura("03-sprint-com-fim-de-semana")

	var f := A.partida(false)
	f.dia = 12
	f.trabalho = {}
	Trabalho.preparar(f)
	f.minuto = 540
	Trabalho.agir(f, "iniciar")
	Trabalho.agir(f, "onboarding", 2)
	f.trabalho["jornada"]["fase"] = "quadro"
	f.trabalho["jornada"]["agenda_daily"]["status"] = "concluida"
	igual_sprint(f, 12, 16, "sexta a terça")
	await abrir(f)
	await captura("04-sexta-a-terca")

	var antiga := A.partida(false)
	var sprint: Dictionary = antiga.trabalho["sprint"]
	for chave in ["calendario", "fim_dia", "capacidade", "planejamento"]:
		sprint.erase(chave)
	sprint["dias"] = 10
	antiga = GameState.from_dict(JSON.parse_string(JSON.stringify(antiga.to_dict())))
	Trabalho.preparar(antiga)
	igual(int(antiga.trabalho["sprint"]["dias"]), 10, "sprint anterior preservada")
	await abrir(antiga)
	await captura("05-sprint-anterior")

	MotorD20.dados()["feature_flags"] = flags
	print("Sprint de cinco dias: %d falhas" % falhas)
	quit(0 if falhas == 0 else 1)

func igual(a: Variant, b: Variant, mensagem: String) -> void:
	verificar(a == b, "%s: esperado %s, veio %s" % [mensagem, str(b), str(a)])

func igual_sprint(s: GameState, inicio: int, fim: int, mensagem: String) -> void:
	var sprint: Dictionary = s.trabalho["sprint"]
	igual(int(sprint.get("inicio_dia", 0)), inicio, mensagem + " (início)")
	igual(int(sprint.get("fim_dia", 0)), fim, mensagem + " (fim)")
