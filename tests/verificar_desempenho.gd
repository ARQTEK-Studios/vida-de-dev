extends SceneTree
## Desempenho profissional (ADR 0036): painel de carreira em Contratos com entrada real.
##   godot --headless -s tests/verificar_desempenho.gd
##   godot -s tests/verificar_desempenho.gd --resolution 844x390 -- --capturas
## --save=<arquivo> carrega uma cópia de save antigo. Save em memória.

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
	var pasta: String = "/tmp/promocoes-v1/6a/capturas/%dx%d/" % [tam.x, tam.y]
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


func sem_sobreposicao(etapa: String) -> void:
	var filhos: Array[Control] = []
	for item in (no("Corpo") as Control).get_children():
		if item is Control and (item as Control).is_visible_in_tree():
			filhos.append(item)
	for i in filhos.size():
		for k in range(i + 1, filhos.size()):
			verificar(not filhos[i].get_global_rect().intersects(filhos[k].get_global_rect()), "%s: %s e %s separados" % [etapa, filhos[i].name, filhos[k].name])
	var abas := no("Abas") as Control
	verificar(abas.size.x <= 536.5, "%s: abas cabem na faixa" % etapa)


func sem_promocao(etapa: String) -> void:
	for b in app().find_children("*", "Button", true, false):
		var t := (b as Button).text.to_lower()
		verificar(not (t.contains("promo") or t.contains("promover")), "%s: sem botão de promoção (%s)" % [etapa, t])


func nova_partida() -> void:
	game.state = Simulation.nova_partida({"semente": 42})
	game.rodando = false
	var vaga := Catalogo.vaga("zapfood_pl")
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(game.state)
	load("res://tests/apoio_carreira.gd").qualificar(game.state, vaga)
	ProcessoSeletivo.candidatar(game.state, vaga)
	var c := ProcessoSeletivo.situacao(game.state, "zapfood_pl")
	c["etapa"] = "entrevista"
	ProcessoSeletivo.registrar_entrevista(game.state, c["id"], 100, 0)
	game.responder_proposta(str(c["id"]), true)
	var s: GameState = game.state
	s.dia = int(s.emprego["inicio_dia"])
	while not Trabalho.dia_util(s):
		s.dia += 1
	s.emprego["contrato"] = "CLT remoto"
	s.emprego["chefe"] = "nara"
	s.energia = 100
	s.estresse = 10
	s.minuto = int(Trabalho.horario(s)["inicio"])
	Trabalho.preparar(s)
	Banco.atualizar(s)
	cel.abrir_app("empregos")
	await acomodar()


func trabalhar(s: GameState) -> void:
	Trabalho.agir(s, "iniciar")
	Trabalho.agir(s, "onboarding", 0)
	Trabalho.agir(s, "esperar_daily")
	Trabalho.agir(s, "entrar_daily")
	Trabalho.agir(s, "daily", 0)
	for n in 2:
		s.energia = 100
		Trabalho.atualizar(s)
		var pend := EventosDinamicos.decisao_obrigatoria(s)
		if not pend.is_empty():
			for o: Dictionary in EventosDinamicos.opcoes(s, pend):
				if bool(o["disponivel"]) and bool(EventosDinamicos.executar(s, "decidir", {"evento": str(pend["id"]), "opcao": str(o["id"])}, -1, 20)["ok"]):
					break
		var tarefas: Array = s.trabalho["sprint"]["tarefas"]
		for i in tarefas.size():
			if str(tarefas[i]["etapa"]) != "concluida":
				Trabalho.agir(s, "tarefa", i)
				break
		var j: Dictionary = s.trabalho["jornada"]
		var guarda := 0
		while j.has("desafio") and guarda < 4:
			guarda += 1
			var d: Dictionary = j["desafio"]
			Trabalho.agir(s, "responder", int(d["correta"]) if n == 0 else int(d.get("parcial", d["correta"])))
		if str(j["fase"]) == "interrupcao":
			Trabalho.agir(s, "interrupcao", 0)


func conferir_painel(etapa: String) -> void:
	var a := Desempenho.avaliar(game.state)
	verificar(no("PainelCarreira") != null, "%s: painel de carreira" % etapa)
	verificar(texto("CargoAtual") == str(a["cargo"]), "%s: cargo atual" % etapa)
	verificar(texto("SalarioCarreira").contains(Finance.formatar_moeda(int(a["salario"]), game.state.moeda)), "%s: salário atual" % etapa)
	verificar(texto("ValorDesempenho") == "%d/100" % int(a["valor"]), "%s: desempenho" % etapa)
	verificar(texto("TempoEmpresa").begins_with(str(a["dias"])), "%s: tempo de empresa" % etapa)
	limites(etapa)
	sem_sobreposicao(etapa)
	sem_promocao(etapa)


func conferir_avaliacao(etapa: String) -> void:
	var a := Desempenho.avaliar(game.state)
	verificar(no("TopoAvaliacao") != null, "%s: detalhe da avaliação" % etapa)
	verificar(texto("ValorAvaliacao") == "%d/100" % int(a["valor"]), "%s: nota no detalhe" % etapa)
	var resumo := texto("ResumoAvaliacao")
	verificar(resumo.contains(str(a["cargo"])) and resumo.contains(Finance.formatar_moeda(int(a["salario"]), game.state.moeda)), "%s: cargo e salário no detalhe" % etapa)
	for c: Dictionary in a["componentes"]:
		var linha := no("Componente_" + str(c["id"])) as Control
		verificar(linha != null, "%s: componente %s" % [etapa, c["id"]])
		if linha == null:
			continue
		verificar((linha.get_node("Nome") as Label).text.contains("%d%%" % int(c["peso"])), "%s: peso de %s" % [etapa, c["id"]])
		verificar((linha.get_node("Valor") as Label).text == "%d/100" % int(c["valor"]), "%s: valor de %s" % [etapa, c["id"]])
	limites(etapa)
	sem_sobreposicao(etapa)
	sem_promocao(etapa)


func fluxo(entrada: String) -> void:
	var q := "gif-%s-" % entrada
	cel.abrir_app("empregos")
	await acomodar()
	await captura(q + "1")
	await acionar(no("AbaCarreira") as Control, entrada)
	conferir_painel(entrada)
	await captura(q + "2")
	await acionar(no("VerAvaliacao") as Control, entrada)
	conferir_avaliacao(entrada)
	await captura(q + "3")
	var rol := no("ComposicaoDesempenho") as ScrollContainer
	if rol == null:
		return
	if entrada == "teclado":
		verificar(root.gui_get_focus_owner() == no("Componente_qualidade"), "teclado: foco no primeiro componente")
		for i in 5:
			await tecla(KEY_DOWN)
			if i == 2:
				await captura(q + "4")
		verificar(root.gui_get_focus_owner() == no("Componente_tempo"), "teclado: setas percorrem os componentes")
		verificar(rol.scroll_vertical > 0, "teclado: a lista acompanha o foco")
		verificar(texto("Aviso") == str(Desempenho.avaliar(game.state)["componentes"][5]["detalhe"]), "teclado: detalhe do componente focado")
	elif entrada == "mouse":
		var p := root.get_final_transform() * rol.get_global_rect().get_center()
		for i in 6:
			for apertado in [true, false]:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_WHEEL_DOWN
				e.pressed = apertado
				e.position = p
				e.global_position = p
				Input.parse_input_event(e)
				await acomodar(1)
		verificar(rol.scroll_vertical > 0, "mouse: roda rola a composição")
		await captura(q + "4")
	else:
		var r := rol.get_global_rect()
		var ini := root.get_final_transform() * (r.get_center() + Vector2(0, 40))
		var t := InputEventScreenTouch.new()
		t.position = ini
		t.pressed = true
		Input.parse_input_event(t)
		await acomodar(2)
		var pos := ini
		for i in 10:
			var d := InputEventScreenDrag.new()
			var passo := root.get_final_transform().basis_xform(Vector2(0, -8))
			pos += passo
			d.position = pos
			d.relative = passo
			Input.parse_input_event(d)
			await acomodar(1)
		var f := InputEventScreenTouch.new()
		f.position = pos
		f.pressed = false
		Input.parse_input_event(f)
		await acomodar()
		verificar(rol.scroll_vertical > 0, "toque: arrastar rola a composição")
		await captura(q + "4")
	await captura(q + "5")
	if entrada == "teclado":
		await tecla(KEY_ESCAPE)
	else:
		await acionar(no("VoltarCarreira") as Control, entrada)
	verificar(no("PainelCarreira") != null and no("TopoAvaliacao") == null, "%s: volta ao painel" % entrada)
	verificar(cel.painel_aberto(), "%s: celular continua aberto" % entrada)
	await captura(q + "6")


func rodar() -> void:
	capturas = OS.get_cmdline_user_args().has("--capturas")
	create_timer(400.0 if capturas else 120.0).timeout.connect(func() -> void:
		printerr("Desempenho: tempo excedido.")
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
	verificar(no("AbaCarreira") == null, "flag desligada: sem aba Carreira")
	verificar(not game.state.emprego.has("desempenho"), "flag desligada: sem registro")
	await captura("00-flag-desligada")

	flags["desempenho_v1"] = true
	await nova_partida()
	verificar(no("AbaCarreira") != null and (no("AbaCarreira") as Control).visible, "flag ligada: aba Carreira")
	await clicar(no("AbaCarreira") as Control)
	conferir_painel("contrato novo")
	verificar(texto("UltimaSprint") == Desempenho.texto("sem_historico"), "contrato novo sem sprint")
	await captura("01-contrato-novo")
	trabalhar(game.state)
	var d := Desempenho.estado(game.state)
	verificar(not (d.get("dailies", {}) as Dictionary).is_empty(), "daily registrada")
	verificar(not (d.get("sprints", {}) as Dictionary).is_empty(), "entregas registradas")
	for entrada in ["mouse", "toque", "teclado"]:
		await fluxo(entrada)

	# Persistência.
	var nota := int(Desempenho.avaliar(game.state)["valor"])
	root.get_node("SaveSystem").escrever(game.state.to_dict())
	verificar(game.continuar(), "carregar o save")
	game.rodando = false
	verificar(int(Desempenho.avaliar(game.state)["valor"]) == nota, "nota persiste")

	# Compatibilidade com os demais lotes.
	for f in ["rpg_social_v1", "negociacao_salarial_v1", "banco_horas_v1", "jornada_flexivel_v2", "empresas_v1"]:
		flags[f] = true
	cel.abrir_app("empregos")
	await acomodar()
	verificar(no("NegociarSalario") != null and no("BancoHoras") != null and (no("AbaEmpresa") as Control).visible, "demais lotes continuam visíveis")
	limites("compatibilidade")
	sem_sobreposicao("compatibilidade")
	await captura("02-compatibilidade")
	await clicar(no("NegociarSalario") as Control)
	verificar(no("PainelSalario") != null, "negociação salarial continua abrindo")
	await clicar(no("AbaCarreira") as Control)
	conferir_painel("compatibilidade")
	await clicar(no("AbaEmpresa") as Control)
	verificar(no("PainelCarreira") == null and str(app().call("aba")) == "empresa", "aba Empresa continua")
	await clicar(no("AbaCarreira") as Control)
	await tecla(KEY_ESCAPE)
	verificar(str(app().call("aba")) == "contratos", "Esc volta aos contratos")

	var lista := ContratosV2.contratos(game.state)
	var outro: Dictionary = lista[0].duplicate(true)
	outro["id"] = "outro"
	lista.append(outro)
	app().call("mostrar_contratos", lista)
	app().call("selecionar", "outro")
	await acomodar()
	verificar(not (no("AbaCarreira") as Control).visible, "vínculo de demonstração sem carreira")

	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--save="):
			continue
		var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--save=")))
		verificar(bruto is Dictionary, "cópia do save legível")
		if not bruto is Dictionary:
			continue
		root.get_node("SaveSystem").escrever(bruto)
		verificar(game.continuar(), "cópia do save carrega")
		game.rodando = false
		Trabalho.preparar(game.state)
		var a := Desempenho.avaliar(game.state)
		verificar(bool(a["disponivel"]), "cópia do save tem avaliação")
		print("Save copiado: desempenho %d (%s)" % [int(a["valor"]), str(a.get("faixa", ""))])
		for c: Dictionary in a["componentes"]:
			print("  %s %d · %s" % [c["id"], int(c["valor"]), c["detalhe"]])
		cel.abrir_app("empregos")
		await acomodar()
		await clicar(no("AbaCarreira") as Control)
		conferir_painel("save copiado")
		await captura("03-save-copiado")
		await clicar(no("VerAvaliacao") as Control)
		conferir_avaliacao("save copiado")
		await captura("04-save-copiado-avaliacao")
		root.get_node("SaveSystem").escrever(game.state.to_dict())
		verificar(game.continuar(), "cópia recarrega com desempenho")
		game.rodando = false
		verificar(int(Desempenho.avaliar(game.state)["valor"]) == int(a["valor"]), "cópia mantém a nota")

	game.state = Simulation.nova_partida({"semente": 42})
	cel.abrir_app("empregos")
	await acomodar()
	verificar(not (no("AbaCarreira") as Control).visible, "sem contrato: sem aba Carreira")

	for f in antes:
		flags[f] = antes[f]
	settings.reduzir_movimento = reduzir
	print("Desempenho: %d verificações, %d falhas" % [verificacoes, falhas])
	quit(0 if falhas == 0 else 1)
