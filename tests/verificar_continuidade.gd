extends "res://tests/verificar_entregas.gd"
## Continuidade do expediente, refinamento e energia (ADR 0039) na cena real.
##   godot --headless -s tests/verificar_continuidade.gd
##   godot --resolution 844x390 -s tests/verificar_continuidade.gd -- --capturas

const C := preload("res://tests/apoio_continuidade.gd")
const E := preload("res://tests/apoio_eventos.gd")
var cena: Node
var fluxo := ""
var quadros := 0


func _init() -> void:
	rodar.call_deferred()
	create_timer(600.0).timeout.connect(func() -> void:
		printerr("FALHA: tempo esgotado em verificar_continuidade")
		quit(1))


func captura(nome: String) -> void:
	if not capturas or DisplayServer.get_name() == "headless":
		return
	await _f(3)
	var toast := game.get_node_or_null("ToastProgresso") as CanvasLayer
	if toast != null:
		toast.visible = false
	# Desenha na hora: com a janela encoberta, frame_post_draw pode não chegar.
	RenderingServer.force_draw(false)
	var img := root.get_texture().get_image()
	var destino := "%s/%dx%d" % [pasta, img.get_width(), img.get_height()]
	DirAccess.make_dir_recursive_absolute(destino)
	img.save_png("%s/%s.png" % [destino, nome])


## Pressiona e solta no mesmo quadro para o mouse real da janela não interromper o clique.
func mouse(nome: String) -> void:
	if DisplayServer.get_name() != "headless":
		await _f(2)
	var b := no(nome)
	verificar(b != null, "mouse: " + nome)
	if b == null:
		return
	var p := b.get_global_rect().get_center()
	for pressionado in [true, false]:
		var m := InputEventMouseMotion.new()
		m.position = p
		m.global_position = p
		m.button_mask = 0 if pressionado else MOUSE_BUTTON_MASK_LEFT
		root.push_input(m, true)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressionado
		e.position = p
		e.global_position = p
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressionado else 0
		root.push_input(e, true)
	await _f(2)


func foto(nome: String) -> void:
	await _f(4)
	await captura(nome)
	if not fluxo.is_empty():
		await captura("gif-%s-%02d" % [fluxo, quadros])
		quadros += 1


func iniciar_fluxo(nome: String) -> void:
	fluxo = nome
	quadros = 0


func fechar_cena() -> void:
	var jornada := game.get_node("ControladorJornada")
	if jornada.call("chamada_salario") != null:
		jornada.call("_fechar_salario")
	var eventos: Control = game.get_node("ControladorEventos").call("painel")
	if eventos != null:
		eventos.get_parent().remove_child(eventos)
		eventos.queue_free()
	if is_instance_valid(cena):
		current_scene = null
		root.remove_child(cena)
		cena.queue_free()
	cena = null
	painel = null
	game.limpar_pausas()
	await _f(2)


func abrir_cena(s: GameState) -> void:
	await fechar_cena()
	game.state = s
	game.contrato_expediente = ""
	game.rodando = false
	cena = load("res://scenes/trabalho/trabalho.tscn").instantiate()
	root.add_child(cena)
	current_scene = cena
	game.rodando = false
	await _f(5)
	game.rodando = false
	painel = quadro()


func quadro() -> Control:
	return cena.get("_computador") as Control


func atualizar() -> void:
	cena.call("_agendar")
	await _f(4)
	painel = quadro()


func entregas() -> Control:
	return cena.find_child("PainelEntregas", true, false) as Control


func chamada() -> Control:
	return game.get_node("ControladorJornada").call("chamada_salario") as Control


func botao(nome: String) -> Button:
	return no(nome) as Button


func dentro(c: Control, contexto: String) -> void:
	verificar(c != null, contexto + ": existe")
	if c == null:
		return
	var area := quadro().get_global_rect().grow(0.5)
	verificar(area.encloses(c.get_global_rect()), "%s: dentro do quadro %s" % [contexto, str(c.get_global_rect())])
	verificar(c.size.y >= 24, contexto + ": alvo de toque")


func limites_chamada(c: Control, contexto: String) -> void:
	verificar(c != null and c.is_visible_in_tree(), contexto + ": chamada visível")
	if c == null:
		return
	var area := c.get_global_rect().grow(0.5)
	var rolagem := c.find_child("Respostas", true, false) as Control
	for b: Button in c.call("respostas"):
		verificar(area.encloses(b.get_global_rect()), contexto + ": resposta dentro da chamada")
		if rolagem != null:
			verificar(rolagem.get_global_rect().grow(1).encloses(b.get_global_rect()), "%s: resposta visível sem rolar %s" % [contexto, b.text])


func rodar() -> void:
	pasta = "/tmp/continuidade-expediente/capturas"
	capturas = OS.get_cmdline_user_args().has("--capturas")
	DirAccess.make_dir_recursive_absolute(pasta)
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nvar dados := {}\nfunc escrever(d: Dictionary) -> Error:\n\tdados = JSON.parse_string(JSON.stringify(d))\n\treturn OK\nfunc ler() -> Dictionary:\n\treturn dados\nfunc tem_save() -> bool:\n\treturn not dados.is_empty()\n"
	memoria.reload()
	root.get_node("SaveSystem").set_script(memoria)
	game = root.get_node("Game")
	settings = root.get_node("Settings")
	settings.reduzir_movimento = true
	await _f(2)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(-20, -20), Vector2(-10, -20), Vector2(-10, -10)]))
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		await create_timer(0.5).timeout

	# Flag desligada.
	var antes := C.ligar()
	C.flag("continuidade_v1", false)
	var desligado := C.partida()
	await abrir_cena(desligado)
	verificar(no("AcaoContextual") == null, "flag desligada: sem ação contextual")
	verificar(botao("Cumprir").text == "Cumprir restante", "flag desligada: rodapé original")
	C.flag("continuidade_v1", true)

	# Energia no quadro e no editor.
	var s := C.partida(false)
	C.tarefa(s, 1)["pontos"] = 3
	await abrir_cena(s)
	iniciar_fluxo("energia")
	var nome_card := str(C.tarefa(s, 1)["codigo"]).replace(".", "_")
	verificar(botao(nome_card).text.contains("−8 energia"), "card mostra o custo")
	verificar(botao("Cumprir").text.contains("−5 energia"), "cumprir mostra o custo")
	await foto("01-quadro-custos")
	await acionar(nome_card, "mouse")
	verificar(C.fase(s) == "desafio", "abre o ticket")
	verificar(botao("Executar").text.contains("−8 energia"), "executar mostra o custo")
	dentro(no("Executar"), "executar")
	await foto("02-editor-custo")
	await acionar("Voltar", "mouse")
	dentro(no("CancelarDesafio"), "cancelar")
	await foto("03-cancelar")
	await acionar("CancelarDesafio", "toque")
	verificar(C.fase(s) == "quadro" and s.energia == 100, "cancelar não consome")
	await acionar(nome_card, "teclado")
	verificar(C.fase(s) == "desafio", "teclado abre o ticket")
	await acionar("Opcao%d" % int(C.desafio(s)["correta"]), "mouse")
	await foto("04-selecao")
	await acionar("Executar", "mouse")
	verificar(s.energia == 92, "execução cobra uma vez")
	await foto("05-resultado")
	quadro().set("_resultado_aberto", false)
	s.energia = 5
	await atualizar()
	var outro := str(C.tarefa(s, 0)["codigo"]).replace(".", "_")
	verificar(botao(outro).disabled and botao(outro).tooltip_text.contains("Energia em 5%") and no("AvisoEnergia") != null, "5% bloqueia e explica")
	verificar(not botao("Pausa").disabled and not botao("Almoco").disabled and not botao("Celular").disabled, "recuperação e celular livres")
	await foto("06-sem-energia")
	await acionar("Pausa", "mouse")
	verificar(s.energia == 20, "pausa recupera")
	verificar(not botao(outro).disabled, "recuperação libera o ticket")
	await foto("07-recuperado")
	await acionar(outro, "mouse")
	s.energia = 3
	await atualizar()
	verificar(botao("Executar").disabled and texto("CustoEnergia").contains("tem 3"), "editor bloqueia sem energia")
	await foto("08-editor-bloqueado")
	iniciar_fluxo("")

	# Pipeline por etapa.
	s = C.partida(false, "devops")
	C.tarefa(s, 0)["pontos"] = 5
	await abrir_cena(s)
	await acionar(str(C.tarefa(s, 0)["codigo"]).replace(".", "_"), "mouse")
	verificar(texto("CustoEnergia").contains("Etapa 1/3"), "pipeline mostra a etapa")
	await foto("09-pipeline")

	# Ciclo completo.
	s = C.partida()
	await abrir_cena(s)
	iniciar_fluxo("ciclo")
	dentro(no("AcaoContextual"), "preparar deploy")
	verificar(botao("AcaoContextual").text == "Preparar deploy", "ação de deploy")
	await foto("10-antes-deploy")
	await acionar("AcaoContextual", "mouse")
	painel = entregas()
	verificar(painel != null, "ação abre entregas")
	verificar(botao("Preparar").text.contains("−2 energia"), "preparar mostra custo")
	conferir("entregas")
	await foto("11-entregas")
	await acionar("Preparar", "mouse")
	await acionar("Confirmar", "mouse")
	verificar(botao("Publicar").text.contains("−8 energia"), "publicar mostra custo")
	conferir("publicar")
	await foto("12-publicar")
	A.fazer(s, "deploy", {}, 20)
	painel.call("fechar")
	await atualizar()
	verificar(botao("AcaoContextual").text.begins_with("Iniciar refinamento"), "ação de refinamento")
	dentro(no("AcaoContextual"), "refinamento")
	await foto("13-depois-deploy")
	var jornada := game.get_node("ControladorJornada")
	jornada.set("dado_teste", 18)
	await acionar("AcaoContextual", "mouse")
	jornada.set("dado_teste", 0)
	painel = chamada()
	limites_chamada(painel, "refinamento")
	verificar(game.tem_motivo("refinamento"), "relógio parado no refinamento")
	await foto("14-refinamento")
	var energia := s.energia
	await acionar("Resposta1", "mouse")
	verificar(no("ResultadoRefinamento") != null, "resultado do refinamento")
	verificar(s.energia == energia - 6, "refinamento cobra 6")
	var salvo: Dictionary = root.get_node("SaveSystem").ler()
	verificar((salvo.get("trabalho", {}).get("continuidade", {}).get("refinamentos", []) as Array).size() == 1, "refinamento gravado")
	limites_chamada(painel, "resultado do refinamento")
	await foto("15-resultado-refinamento")
	await acionar("Resposta0", "mouse")
	verificar(chamada() == null and not game.tem_motivo("refinamento"), "chamada encerrada")
	await atualizar()
	verificar(no("AcaoContextual") == null and ContinuidadeExpediente.pendentes(s) > 0, "novas atividades no quadro")
	await foto("16-novas-atividades")
	iniciar_fluxo("")

	# Agenda registra o refinamento.
	await acionar("Celular", "mouse")
	await _f(10)
	var celular := cena.get_node_or_null("Palco/Celular") as Control
	verificar(celular != null, "celular abre no expediente")
	if celular != null:
		painel = celular
		for b: Button in celular.call("home").call("botoes"):
			if str(b.get_meta("rotulo")) == "Agenda":
				await mouse(str(b.name))
				break
		await _f(20)
		verificar(str(celular.call("app_atual")) == "agenda", "Agenda abre pelo celular")
		var registrado := false
		for l: Label in celular.find_children("*", "Label", true, false):
			if l.text.contains(ContinuidadeExpediente.texto("agenda")):
				registrado = true
		var rolagem := celular.find_child("RolagemCompromissos", true, false) as ScrollContainer
		if rolagem != null:
			rolagem.scroll_vertical = int(rolagem.get_v_scroll_bar().max_value)
		verificar(registrado, "Agenda mostra o refinamento")
		await foto("16b-agenda")
		celular.get_parent().remove_child(celular)
		celular.queue_free()
		game.limpar_pausas()
		game.rodando = false
		await atualizar()

	# Segundo ciclo por toque e teclado, e saída sem custo.
	for modo: String in ["toque", "teclado"]:
		s.minuto = 660
		s.energia = 100
		A.concluir_atividades(s)
		C.publicar(s)
		await atualizar()
		await acionar("AcaoContextual", modo)
		painel = chamada()
		verificar(painel != null, modo + ": abre refinamento")
		if painel == null:
			continue
		if modo == "toque":
			var v3: Node = painel.call("chamada")
			await tecla(KEY_ESCAPE)
			verificar(bool(v3.call("confirmacao_aberta")), "Esc pede confirmação")
			v3.emit_signal("encerramento_confirmado")
			await _f(3)
			verificar(chamada() == null and s.energia == 90, "sair antes não consome")
			await atualizar()
			await acionar("AcaoContextual", modo)
			painel = chamada()
		await acionar("Resposta3", modo)
		verificar(no("ResultadoRefinamento") != null, modo + ": refina")
		await acionar("Resposta0", modo)
		await atualizar()
	verificar(ContinuidadeExpediente.ciclo(s) == 4, "terceiro ciclo concluído")
	s.minuto = 660
	A.concluir_atividades(s)
	C.publicar(s)
	await atualizar()
	verificar(no("AcaoContextual") != null and botao("AcaoContextual").text.begins_with("Iniciar refinamento"), "quarto ciclo liberado")
	await foto("17-quarto-ciclo")

	# Falha de deploy.
	s = C.partida()
	C.publicar(s, 1)
	await abrir_cena(s)
	iniciar_fluxo("falha")
	verificar(botao("AcaoContextual").text == "Continuar recuperação", "ação de recuperação")
	await foto("18-falha-deploy")
	await acionar("AcaoContextual", "mouse")
	painel = entregas()
	verificar(botao("InvestigarRodape").text.contains("−5 energia"), "investigação mostra custo")
	conferir("falha")
	await foto("19-recuperacao")
	await acionar("InvestigarRodape", "mouse")
	await foto("20-investigado")
	iniciar_fluxo("")

	# Incidente.
	s = E.incidente()
	var inc := E.criar(s, "incidente")
	A.corrigir_bugs(s)
	inc["reconhecido"] = true
	inc["apresentado"] = true
	await abrir_cena(s)
	verificar(botao("AcaoContextual") != null and botao("AcaoContextual").text == "Investigar incidente", "ação de incidente")
	await foto("21-incidente")
	await acionar("AcaoContextual", "mouse")
	painel = game.get_node("ControladorEventos").call("painel")
	verificar(painel != null and str(painel.get("_ev_id")) == str(inc["id"]), "abre o incidente")
	if painel != null:
		verificar(botao("Investigar_logs") != null and botao("Investigar_logs").text.contains("−5 energia"), "logs mostram custo")
		conferir("incidente")
		await foto("22-painel-incidente")
	C.flag("eventos_v1", false)

	# Sem capacidade e impedimento.
	s = C.partida()
	C.publicar(s)
	A.posicionar_sprint(s, 4)
	s.minuto = int(Trabalho.horario(s)["fim"]) - 40
	await abrir_cena(s)
	await acionar("AcaoContextual", "mouse")
	painel = chamada()
	limites_chamada(painel, "sem capacidade")
	await foto("23-sem-capacidade")
	await acionar("Resposta3", "mouse")
	verificar(texto("ResultadoRefinamento").contains("backlog"), "resultado indica backlog")
	await foto("24-backlog-resultado")
	await acionar("Resposta0", "mouse")
	await atualizar()
	verificar(texto("DescricaoContextual").contains("Próximo objetivo"), "quadro explica o backlog")
	await foto("25-backlog-quadro")
	await acionar("AbrirEntregas", "mouse")
	painel = entregas()
	await acionar("AbrirHistorico", "mouse")
	conferir("histórico")
	await foto("26-historico")

	s = C.partida()
	A.fazer(s, "preparar")
	A.fazer(s, "adiar")
	await abrir_cena(s)
	verificar(no("AcaoAlternativa") != null, "alternativa de backlog")
	await foto("27-impedimento")

	# Daily sem energia.
	s = C.partida(false)
	var a: Dictionary = s.trabalho["jornada"]["agenda_daily"]
	a["status"] = "convocada"
	a["hora"] = s.minuto
	a["limite"] = s.minuto + 30
	a["alerta"] = false
	s.energia = 4
	await abrir_cena(s)
	iniciar_fluxo("daily")
	verificar(no("DailySemEnergia") != null, "saída da daily no quadro")
	await foto("28-daily-quadro")
	a["alerta"] = true
	game.tempo_mudou.emit(s)
	await _f(4)
	var convite := game.get_node("ConviteDaily")
	painel = convite.get("_fundo") as Control
	verificar((convite.get("_entrar") as Button).disabled, "convite bloqueia entrada")
	verificar(botao("NaoParticipar").text == EnergiaAtividade.texto("daily_sair"), "convite oferece saída")
	await foto("29-daily-convite")
	await acionar("NaoParticipar", "mouse")
	verificar(str(a["status"]) == "recusada", "saiu da daily")
	await atualizar()
	await foto("30-daily-saiu")
	iniciar_fluxo("")

	# Daily em andamento.
	s = C.partida(false)
	a = s.trabalho["jornada"]["agenda_daily"]
	a["status"] = "convocada"
	a["hora"] = s.minuto
	a["limite"] = s.minuto + 30
	a["alerta"] = false
	Trabalho.agir(s, "entrar_daily")
	await abrir_cena(s)
	painel = cena.get("_videochamada") as Control
	verificar(botao("Resposta0").text.contains("−2 energia"), "daily mostra custo")
	await foto("31-daily-custo")
	s.energia = 3
	await atualizar()
	painel = cena.get("_videochamada") as Control
	verificar(botao("Resposta1").disabled and not botao("Resposta0").disabled, "daily em andamento tem saída")
	await foto("32-daily-saida")
	await acionar("Resposta0", "mouse")
	verificar(C.fase(s) == "quadro", "saída da daily em andamento")

	# DevLab.
	await fechar_cena()
	var estudo := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(estudo)
	estudo.energia = 60
	game.state = estudo
	var lab: Control = load("res://ui/devlab/devlab.gd").new()
	root.add_child(lab)
	lab.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lab.offset_left = -422
	lab.offset_right = 422
	lab.offset_top = -195
	lab.offset_bottom = 195
	lab.call("configurar", Estudos.catalogo(), Estudos.perfil(estudo))
	lab.call("mostrar_inicio")
	await _f(4)
	var achou := false
	for b: Button in lab.find_children("*", "Button", true, false):
		if b.text.contains("−4 energia"):
			achou = true
	verificar(achou, "DevLab mostra custo no início")
	await foto("33-devlab")
	lab.call("abrir_desafio", "FE-01", "teste")
	await _f(4)
	verificar((lab.get("_confirm") as Button).text.contains("−4 energia"), "DevLab mostra custo ao confirmar")
	await foto("34-devlab-confirmar")
	lab.queue_free()
	await _f(2)

	C.restaurar(antes)
	print("verificar_continuidade: %d verificações, %d falhas" % [checagens, falhas])
	quit(1 if falhas > 0 else 0)
