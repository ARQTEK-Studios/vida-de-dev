extends SceneTree
## Contratos V2 (ADR 0017, revisão 2026-12-27) com o celular real e entrada real.
##   godot --headless -s tests/verificar_contratos_v2.gd
##   godot -s tests/verificar_contratos_v2.gd -- --capturas [--tam=1688x780]
## Capturas em _arquivo_local/relatorios_validacao/contratos_v2/<LxA>/. Não escreve no save.

var falhas := 0
var game: Node
# Sem o tipo Celular: tipar aqui compila celular.gd antes dos autoloads (Game) existirem.
var cel
var capturas := false


func _init() -> void:
	rodar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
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
	var pasta := ProjectSettings.globalize_path("res://_arquivo_local/relatorios_validacao/contratos_v2/%dx%d/" % [tam.x, tam.y])
	DirAccess.make_dir_recursive_absolute(pasta)
	root.get_texture().get_image().save_png(pasta + nome + ".png")


func app() -> Control:
	return cel.call("app") as Control


func bexp() -> Button:
	return app().call("botao_expediente") as Button


func no(caminho: String) -> Node:
	return app().find_child(caminho, true, false)


func texto(caminho: String) -> String:
	var l := no(caminho) as Label
	return l.text if l != null else ""


## Clique real (mouse) e toque real, como no verificador do Celular V4.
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


func tecla(codigo: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = codigo
	e.physical_keycode = codigo
	e.pressed = true
	Input.parse_input_event(e)
	await acomodar(1)
	var s := e.duplicate() as InputEventKey
	s.pressed = false
	Input.parse_input_event(s)
	await acomodar(2)


func visivel(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var pai := c.get_parent()
	while pai:
		if pai is ScrollContainer:
			r = r.intersection((pai as Control).get_global_rect())
		pai = pai.get_parent()
	return r


## Nada visível do app sai do painel (584×354); rótulos ficam dentro do cartão que os contém.
func limites(etapa: String) -> void:
	var area := app().get_global_rect().grow(0.5)
	for item in app().find_children("*", "Control", true, false):
		var c := item as Control
		if not c.is_visible_in_tree() or c.get_global_rect().size == Vector2.ZERO:
			continue
		if _dentro_de_rolagem(c) or _recortado(c):
			continue
		verificar(area.encloses(c.get_global_rect()), "%s: %s dentro do painel" % [etapa, c.name])
		if c is Label and c.get_parent() is Panel:
			var pai := c.get_parent() as Control
			verificar(pai.get_global_rect().grow(0.5).encloses(c.get_global_rect()), "%s: texto %s dentro do cartão %s" % [etapa, c.name, pai.name])
	var rodape := no("Rodape") as Control
	var corpo_fim := 0.0
	# Só os blocos de primeiro nível do corpo: o que está dentro das rolagens pode passar da borda.
	var corpo := no("Corpo") as Control
	for item in corpo.get_children():
		var n := item as Control
		if n != null and n.is_visible_in_tree():
			corpo_fim = maxf(corpo_fim, n.get_global_rect().end.y)
	verificar(corpo_fim <= rodape.get_global_rect().position.y + 0.5, "%s: corpo não cobre o rodapé" % etapa)


## Dentro de um pai com clip_contents (retrato do gestor): o que passa do quadro não é desenhado.
func _recortado(c: Control) -> bool:
	var pai := c.get_parent()
	while pai != null and pai != app():
		if pai is Control and (pai as Control).clip_contents:
			return true
		pai = pai.get_parent()
	return false


func _dentro_de_rolagem(c: Control) -> bool:
	var pai := c.get_parent()
	while pai != null and pai != app():
		if pai is ScrollContainer:
			return true
		pai = pai.get_parent()
	return false


func proposta(vaga_id: String) -> Dictionary:
	load("res://tests/apoio_carreira.gd").qualificar(game.state, Catalogo.vaga(vaga_id))
	ProcessoSeletivo.candidatar(game.state, Catalogo.vaga(vaga_id))
	var c := ProcessoSeletivo.situacao(game.state, vaga_id)
	c["etapa"] = "entrevista"
	ProcessoSeletivo.registrar_entrevista(game.state, c["id"], 100, 0)
	return c


func confirmar_modal() -> void:
	var modal: Node = cel.find_child("Confirmacao", true, false)
	verificar(modal != null, "confirmação existente do celular aparece")
	if modal != null:
		await clicar(modal.find_child("Confirmar", true, false) as Control)


func rodar() -> void:
	capturas = OS.get_cmdline_user_args().has("--capturas")
	var limite := 300.0 if capturas else 90.0
	create_timer(limite).timeout.connect(func() -> void:
		printerr("Contratos V2: excedeu %d s." % int(limite))
		quit(1))
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nfunc escrever(_dados: Dictionary) -> Error:\n\treturn OK\n"
	memoria.reload()
	root.get_node("SaveSystem").set_script(memoria)
	var settings := root.get_node("Settings")
	var reduzir: bool = settings.reduzir_movimento
	settings.reduzir_movimento = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tam=") and janela():
			var p := arg.trim_prefix("--tam=").split("x")
			DisplayServer.window_set_size(Vector2i(int(p[0]), int(p[1])))
	if janela():
		# Mesmo cuidado do verificador do Celular V4: só a entrada sintética conta. O mouse
		# real atravessa a janela (um movimento real entre apertar e soltar cancela o clique).
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(-20, -20), Vector2(-10, -20), Vector2(-10, -10)]))
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		await create_timer(0.5).timeout
	game = root.get_node("Game")
	game.state = Simulation.nova_partida({"semente": 42})
	game.rodando = false
	var schema_antes: int = GameState.SCHEMA_VERSION
	cel = load("res://scenes/celular/celular.tscn").instantiate() as Control
	root.add_child(cel)
	await acomodar()

	# 1. Sem contrato.
	cel.abrir_app("empregos")
	await acomodar()
	verificar(cel.app_atual() == "empregos" and app().has_method("painel_cheio"), "Contratos abre no painel cheio")
	verificar(app().call("aba") == "contratos", "abre em Meus contratos")
	verificar(no("TituloVazio") != null, "estado vazio sem contrato")
	verificar(bexp().disabled, "sem contrato: Abrir expediente bloqueado")
	verificar(str(bexp().tooltip_text).begins_with("Sem contrato"), "motivo compreensível sem contrato")
	limites("sem contrato")
	await captura("01-sem-contrato")

	# 2. Propostas pendentes, seleção por clique e por toque.
	var a := proposta("technorte_jr")
	var b := proposta("kaboom_jr")
	cel.abrir_app("empregos")
	await acomodar()
	await clicar(no("AbaPropostas") as Control)
	verificar(app().call("aba") == "propostas", "aba Propostas por clique")
	verificar(no("Proposta_" + str(a["id"])) != null and no("Proposta_" + str(b["id"])) != null, "duas propostas listadas")
	await tocar(no("Proposta_" + str(b["id"])) as Control)
	verificar(app().call("proposta_selecionada") == str(b["id"]), "toque seleciona a proposta pelo id")
	var borda := (no("Proposta_" + str(b["id"])) as Button).get_theme_stylebox("normal") as StyleBoxFlat
	verificar(borda != null and borda.border_color == TemaCelularV4.OURO, "proposta selecionada com borda dourada")
	verificar(texto("Empresa") == str(b["empresa"]), "detalhe acompanha a proposta selecionada")
	limites("propostas")
	await captura("02-propostas")

	# 3. Recusar com a confirmação existente; segundo pedido não duplica.
	await clicar(no("Recusar") as Control)
	await confirmar_modal()
	await acomodar()
	verificar(b["etapa"] == "proposta_recusada", "recusar pela confirmação")
	var mensagens: int = game.state.mensagens.size()
	verificar(not game.responder_proposta(str(b["id"]), false), "resposta repetida é recusada")
	verificar(game.state.mensagens.size() == mensagens, "sem mensagem duplicada")
	verificar(game.state.emprego.is_empty(), "recusar não cria contrato")

	# 4. Aceitar: um contrato, aguardando início.
	app().call("selecionar_proposta", str(a["id"]))
	await acomodar()
	await clicar(no("Aceitar") as Control)
	await confirmar_modal()
	await acomodar()
	verificar(str(game.state.emprego.get("candidatura", "")) == str(a["id"]), "aceitar contrata")
	verificar(app().call("aba") == "contratos", "volta para Meus contratos")
	verificar(app().call("selecionado") == str(a["id"]), "contrato selecionado pelo id da candidatura")
	verificar(texto("Empresa") == str(a["empresa"]), "empresa no cartão principal")
	var salario := Finance.formatar_moeda(int(a["proposta"]["salario"]), game.state.moeda)
	verificar(texto("Salario") == salario, "remuneração mensal no cartão")
	verificar(texto("Status").contains("Aguardando"), "status aguardando início")
	verificar(no("Gestor") is FiguraPersonagem, "gestor pelo Paper Doll")
	verificar(texto("NomeGestor").begins_with(str(Catalogo.chefe(str(game.state.emprego["chefe"]))["nome"])), "gestor do contrato")
	verificar(bexp().disabled and str(app().call("motivo_expediente")).begins_with("Este contrato começa"), "aguardando início bloqueia com motivo")
	limites("um contrato aguardando")
	await captura("03-contrato-aguardando")

	# 5. Contrato ativo em dia útil: Abrir expediente leva ao Expediente.
	game.state.dia = int(game.state.emprego["inicio_dia"])
	while not Trabalho.dia_util(game.state):
		game.state.dia += 1
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(game.state)
	game.state.minuto = Trabalho.aviso_entrada(game.state)
	cel.abrir_app("empregos")
	await acomodar()
	var antes := JSON.stringify(game.state.to_dict())
	verificar(texto("Status").contains("Ativo"), "status ativo")
	verificar(str((no("Resumo") as Label).text).contains("Contrato ativo"), "cabeçalho: contrato ativo")
	verificar(not bexp().disabled, "dia útil libera Abrir expediente")
	limites("um contrato ativo")
	await captura("04-contrato-ativo")
	verificar(JSON.stringify(game.state.to_dict()) == antes, "abrir e ler não muda o estado")
	await clicar(bexp() as Control)
	var entrada: Node = game.get_node_or_null("EntradaTrabalho")
	verificar(entrada != null and bool(entrada.call("aberto")), "Abrir expediente abre a confirmação unificada")
	verificar(cel.app_atual() == "empregos", "Contratos continua aberto atrás da confirmação")
	if entrada != null and bool(entrada.call("aberto")):
		verificar(str(entrada.call("selecionado")) == str(a["id"]), "confirmação usa o contrato selecionado")
		await clicar(entrada.find_child("AgoraNao", true, false) as Control)
		await create_timer(0.4).timeout
		verificar(not bool(entrada.call("aberto")), "Agora não fecha a confirmação")

	# 6. Dia sem expediente.
	while Trabalho.dia_util(game.state):
		game.state.dia += 1
	cel.abrir_app("empregos")
	await acomodar()
	verificar(bexp().disabled and str(app().call("motivo_expediente")).begins_with("Hoje não há expediente"), "dia sem expediente bloqueia com motivo")
	verificar((no("Aviso") as Label).text.begins_with("Hoje não há expediente"), "motivo visível no aviso")

	# 7. Texto longo não corta nem sobrepõe.
	var empresa_real: String = game.state.emprego["empresa"]
	game.state.emprego["empresa"] = "Consultoria de Sistemas Corporativos e Reuniões Intermináveis S.A."
	game.state.emprego["cargo"] = "Desenvolvedor Back-end .NET Pleno com Foco em Legado Crítico"
	cel.abrir_app("empregos")
	await acomodar()
	var emp := no("Empresa") as Label
	verificar(emp.clip_text and emp.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS and emp.tooltip_text == emp.text, "nome longo com reticências e texto completo na dica")
	verificar(emp.get_global_rect().end.x <= (no("Salario") as Control).get_global_rect().position.x, "nome longo não invade a remuneração")
	limites("textos longos")
	await captura("05-textos-longos")
	game.state.emprego["empresa"] = empresa_real

	# 8. Teclado: Tab percorre, Enter aciona, Esc volta da aba Propostas.
	app().call("trocar_aba", "propostas")
	await acomodar()
	await tecla(KEY_ESCAPE)
	verificar(cel.painel_aberto() and app().call("aba") == "contratos", "Esc em Propostas volta para Meus contratos")
	(no("AbaPropostas") as Button).grab_focus()
	await tecla(KEY_ENTER)
	verificar(app().call("aba") == "propostas", "Enter na aba com foco troca a aba")
	app().call("trocar_aba", "contratos")
	await acomodar()

	# 9. Vários vínculos (lote futuro): lista com rolagem própria, soma e sobreposição.
	var nomes := ["VendeEx", "NuBug", "Startup de IA Generativa para Pets", "Banco Digital Sem Agência", "Madrugada Labs"]
	var lista: Array[Dictionary] = []
	for i in nomes.size():
		lista.append({"id": "c%d" % (i + 1), "empresa": nomes[i], "empresa_id": "", "cargo": ["Back-end .NET Pleno", "Front-end React Sênior", "Engenheiro de Prompt Júnior", "QA Pleno", "DevOps Sênior"][i],
			"salario": [670000, 750000, 320000, 540000, 610000][i], "regime": ["PJ", "CLT", "PJ", "CLT", "PJ"][i], "modalidade": ["Remoto", "Híbrido", "Remoto", "Presencial", "Remoto"][i],
			"escala": "", "dias": [[1, 2, 3, 4, 5], [1, 3], [6, 7], [2, 4], [1, 2, 3, 4, 5]][i], "inicio_dia": 1,
			"status": "aguardando" if i == 4 else "ativo", "chefe": str(Catalogo.CHEFES[i % Catalogo.CHEFES.size()]["id"]),
			"inicio_min": [540, 600, 480, 540, 0][i], "fim_min": [1080, 1140, 720, 1080, 300][i], "pagamento": "dia_10"})
	app().call("mostrar_contratos", lista)
	await acomodar()
	var rolagem := no("ListaContratos") as ScrollContainer
	verificar(rolagem != null and no("DetalheContrato") is ScrollContainer, "lista e detalhe com rolagens separadas")
	verificar(rolagem.get_v_scroll_bar().max_value > rolagem.size.y, "lista extensa rola")
	verificar(str((no("Resumo") as Label).text).contains(Finance.formatar_moeda(670000 + 750000 + 320000 + 540000, game.state.moeda)), "soma só dos ativos no cabeçalho")
	verificar((no("Aviso") as Label).text.contains("mesmo horário"), "aviso de jornadas sobrepostas")
	verificar(bexp().disabled, "vários vínculos não abrem expediente sem regra")
	limites("vários contratos")
	var antes_sel := JSON.stringify(game.state.to_dict())
	for i in 4:
		var id := "c%d" % (i + 1)
		rolagem = no("ListaContratos") as ScrollContainer
		rolagem.ensure_control_visible(no("Contrato_" + id) as Control)
		await acomodar()
		var rolagem_antes := rolagem.scroll_vertical
		if i % 2 == 0:
			await clicar(no("Contrato_" + id) as Control)
		else:
			await tocar(no("Contrato_" + id) as Control)
		verificar(app().call("selecionado") == id, "seleciona %s pelo id" % id)
		verificar((no("ListaContratos") as ScrollContainer).scroll_vertical == rolagem_antes, "lista mantém a rolagem ao selecionar %s" % id)
		verificar(texto("Empresa") == nomes[i], "detalhe de %s" % nomes[i])
		var gestor_esperado := str(Catalogo.chefe(str(lista[i]["chefe"]))["nome"])
		verificar(texto("NomeGestor").begins_with(gestor_esperado), "gestor de %s" % nomes[i])
		var sel := (no("Contrato_" + id) as Button).get_theme_stylebox("normal") as StyleBoxFlat
		verificar(sel.border_color == TemaCelularV4.OURO, "borda dourada em %s" % id)
		await captura("06-varios-%d" % (i + 1))
	verificar(JSON.stringify(game.state.to_dict()) == antes_sel, "trocar seleção não consome tempo, energia nem confiança")

	# 10. Save e schema intactos.
	var ida := GameState.from_dict(game.state.to_dict())
	verificar(JSON.stringify(ida.to_dict()) == JSON.stringify(game.state.to_dict()), "save vai e volta sem campo novo")
	verificar(GameState.SCHEMA_VERSION == schema_antes and not game.state.to_dict().has("contratos"), "schema sem mudança")

	settings.reduzir_movimento = reduzir
	print("Contratos V2: %d falhas" % falhas)
	quit(0 if falhas == 0 else 1)
