extends SceneTree
## Auditoria B1 de menus (ARQ-65 B1.1; ARQ-68 B1.4; ARQ-73 B1.6).
## Abre os menus, telas e popups do inventário em 844x390, 1920x1080 e 2400x1080 e
## reporta fonte abaixo do piso, alvo abaixo de 44x44, contraste, controle fora do
## painel e sobreposição. "rolagem" e "decorativo" são informativos.
## Argumentos, depois de `--`:
##   --fonte=a|b   variação de fonte das telas B1 (lida pelo UiTheme; padrão b)
##   --res=WxH     roda só uma resolução
##   --capturas    grava PNGs (precisa de display)
##   --saida=DIR   pasta das capturas (padrão /tmp)
## Nunca grava no save real: o SaveSystem é substituído por um stub em memória.

const RESOLUCOES := [Vector2i(844, 390), Vector2i(1920, 1080), Vector2i(2400, 1080)]
const PISO_FONTE := 14
const PISO_CORPO := 16
const ALVO_MIN := 44.0
const CONTRASTE_MIN := 4.5
const TOLERANCIA := 0.5
const TEMPO_LIMITE := 110.0

var falhas := 0
var capturas := false
var saida := "/tmp"
var tela := "inicio"
var contagem := {}
var telas_abertas := 0
# Um erro de script interrompe o bloco sem derrubar o processo: conta os blocos completos.
var completas := 0
var game: Node
var save: Node


func _init() -> void:
	rodar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func achado(categoria: String, mensagem: String) -> void:
	contagem[categoria] = int(contagem.get(categoria, 0)) + 1
	print("ACHADO[%s] %dx%d %s" % [categoria, root.size.x, root.size.y, mensagem])


func acomodar(n := 8) -> void:
	for i in n:
		await process_frame


func sufixo_fonte() -> String:
	var valor: Variant = root.get_node("UiTheme").get("fonte_ab")
	return "base" if valor == null else "fonte-" + str(valor)


func captura(nome: String) -> void:
	if not capturas or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var imagem := root.get_texture().get_image()
	if imagem.get_size() != root.size:
		print("AVISO captura %s: imagem %s, janela %s" % [nome, imagem.get_size(), root.size])
	var arquivo := "%dx%d-%s-%s.png" % [root.size.x, root.size.y, nome, sufixo_fonte()]
	verificar(imagem.save_png(saida.path_join(arquivo)) == OK, "captura " + arquivo)


func _luminancia(c: Color) -> float:
	var canal := func(v: float) -> float:
		return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(canal.call(c.r)) + 0.7152 * float(canal.call(c.g)) + 0.0722 * float(canal.call(c.b))


func _contraste(a: Color, b: Color) -> float:
	var la := _luminancia(a)
	var lb := _luminancia(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _fundo_do(controle: Control) -> Color:
	var no: Node = controle
	while no != null:
		if no is PanelContainer:
			var sb := (no as PanelContainer).get_theme_stylebox("panel")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.0:
				return (sb as StyleBoxFlat).bg_color
		if no is ColorRect:
			return (no as ColorRect).color
		no = no.get_parent()
	return Color(0.086, 0.129, 0.239, 1.0)


func _alvo_interativo(controle: Control) -> bool:
	return controle is BaseButton or controle is LineEdit or controle is Slider


func _de_texto(controle: Control) -> bool:
	return controle is Label or controle is BaseButton or controle is LineEdit or controle is RichTextLabel


func _auditar_controle(c: Control) -> void:
	var onde := "%s %s" % [tela, c.get_path()]
	if c is Label or c is BaseButton or c is LineEdit:
		var texto := str(c.get("text")) if c.get("text") != null else ""
		if not texto.is_empty():
			# get_theme_font_size resolve override, variação e tema herdado.
			var tam := c.get_theme_font_size("font_size")
			if c is Label and (c as Label).label_settings != null:
				tam = (c as Label).label_settings.font_size
			var piso := PISO_CORPO if c is Label else PISO_FONTE
			if tam < piso:
				achado("fonte", "%s %d < %d \"%s\"" % [onde, tam, piso, texto.left(40)])
			if c.has_theme_color_override("font_color"):
				var razao := _contraste(c.get_theme_color("font_color"), _fundo_do(c))
				if razao < CONTRASTE_MIN:
					achado("contraste", "%s %.2f < %.1f \"%s\"" % [onde, razao, CONTRASTE_MIN, texto.left(40)])
	var r := c.get_global_rect()
	if _alvo_interativo(c) and (r.size.x < ALVO_MIN or r.size.y < ALVO_MIN):
		achado("alvo", "%s %.0fx%.0f < 44x44" % [onde, r.size.x, r.size.y])
	var rola := false
	var no := c.get_parent()
	while no != null:
		if no is ScrollContainer:
			rola = true
		if no is PanelContainer:
			if not (no as Control).get_global_rect().grow(TOLERANCIA).encloses(r):
				achado("rolagem" if rola else "fora", "%s fora do painel (%.0f,%.0f %.0fx%.0f)" % [onde, r.position.x, r.position.y, r.size.x, r.size.y])
			break
		no = no.get_parent()
	for irmao in c.get_parent().get_children():
		if irmao is Control and irmao != c and irmao.is_visible_in_tree() and c.get_index() < irmao.get_index():
			var ri := r.intersection((irmao as Control).get_global_rect())
			if ri.size.x > 2 and ri.size.y > 2:
				var categoria := "sobreposicao" if _de_texto(c) and _de_texto(irmao) else "decorativo"
				achado(categoria, "%s sobrepoe %s (%.0fx%.0f)" % [onde, irmao.name, ri.size.x, ri.size.y])


func auditar(raiz: Node) -> void:
	# Percorre todos os nós: CanvasLayer e Node intermediários também têm telas.
	var pilha: Array[Node] = [raiz]
	var total := 0
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		pilha.append_array(no.get_children())
		if no != raiz and no is Control and (no as Control).is_visible_in_tree():
			total += 1
			_auditar_controle(no)
	print("TELA %s %dx%d: %d controles" % [tela, root.size.x, root.size.y, total])
	verificar(total > 0, "%s sem controles visíveis (tela não abriu)" % tela)


func registrar(nome: String, raiz: Node) -> void:
	tela = nome
	await acomodar()
	auditar(raiz)
	await captura(nome)
	telas_abertas += 1


func abrir(caminho: String, nome: String) -> Node:
	tela = nome
	var recurso: Resource = load(caminho)
	var no: Node = (recurso as PackedScene).instantiate() if recurso is PackedScene else (recurso as GDScript).new()
	root.add_child(no)
	current_scene = no
	await registrar(nome, no)
	return no


func fechar(no: Node) -> void:
	if is_instance_valid(no):
		no.queue_free()
	await acomodar(2)
	game.limpar_pausas()


func nova_partida(distribuir := true) -> GameState:
	game.limpar_pausas()
	game.state = Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	game.chegada_pendente = false
	game.rodando = false
	if distribuir:
		load("res://tests/apoio_progressao.gd").concluir_distribuicao(game.state)
	return game.state


func partida_contratada(ate_o_quadro := true) -> GameState:
	var s := nova_partida()
	s.dia = 8
	s.candidaturas = [{"id": "c1", "vaga": "v-teste", "empresa": "VendeEx", "cargo": "Dev Back-end Pleno", "stack": "back", "nivel": "pleno", "etapa": "contratada", "dia_resultado": 1}]
	s.emprego = {"candidatura": "c1", "empresa": "VendeEx", "stack": "back", "contrato": "PJ remoto", "inicio_dia": 1, "chefe": "iris"}
	s.minuto = 540
	s.energia = 100
	Trabalho.agir(s, "iniciar")
	Trabalho.agir(s, "onboarding", 0)
	Trabalho.agir(s, "esperar_daily")
	if ate_o_quadro:
		Trabalho.agir(s, "entrar_daily")
		Trabalho.agir(s, "daily", 0)
	return s


# O teste A/B só vale se a fonte escolhida chegar aos textos (ARQ-73). Fontes com
# override (nomes da home em VT323) e títulos em Press Start 2P ficam de fora.
func verificar_fonte_ab(raiz: Node, nome: String) -> void:
	var ui := root.get_node("UiTheme")
	if not ui.has_method("tema_fonte_ab"):
		return
	var esperada: Font = ui.call("fonte_teste_ab")
	var pilha: Array[Node] = [raiz]
	var conferidos := 0
	while not pilha.is_empty():
		var no: Node = pilha.pop_back()
		pilha.append_array(no.get_children())
		if not (no is Label or no is Button or no is LineEdit) or not (no as Control).is_visible_in_tree():
			continue
		var c := no as Control
		if c.has_theme_font_override("font") or c.theme_type_variation == &"Titulo":
			continue
		conferidos += 1
		verificar(c.get_theme_font("font") == esperada, "%s sem a fonte do teste A/B: %s" % [nome, c.get_path()])
	verificar(conferidos > 0, "%s sem texto para conferir a fonte A/B" % nome)


func telas_b1() -> void:
	nova_partida()
	var casa := await abrir("res://scenes/casa/casa.tscn", "casa-hud")
	for parte in ["ChipTempo", "ChipStatus", "Botoes"]:
		verificar_fonte_ab(casa.get_node("Palco/" + parte), "casa-hud")
	# O modal só abre pelo fluxo da casa; Game.pausar sozinho não o mostra.
	casa._pausar()
	verificar(casa.get_node("Palco/Pausa").visible, "modal de pausa aberto")
	await registrar("casa-pausa", casa)
	for nome_botao in ["Retomar", "AbrirOpcoes", "SalvarESair"]:
		var botao := casa.get_node("%" + nome_botao) as Control
		verificar(botao.size.x >= ALVO_MIN and botao.size.y >= ALVO_MIN, "casa-pausa %s abaixo de 44x44 (%s)" % [nome_botao, botao.size])
	var palco := (casa.get_node("Palco") as Control).get_global_rect()
	var janela := (casa.get_node("Palco/Pausa/Janela") as Control).get_global_rect()
	verificar(palco.grow(TOLERANCIA).encloses(janela), "casa-pausa: janela fora do palco (%s)" % janela)
	verificar_fonte_ab(casa.get_node("Palco/Pausa"), "casa-pausa")
	casa._retomar_jogo()
	await fechar(casa)

	var celular := await abrir("res://scenes/celular/celular.tscn", "celular-home")
	celular.definir_pagina_home(1)
	await registrar("celular-home-pagina2", celular)
	celular.definir_pagina_home(0)
	verificar_fonte_ab(celular.get("_home"), "celular-home")
	celular.abrir_app("vagas")
	await acomodar()
	var app: Node = celular.app()
	await registrar("linkadao-vagas", celular)
	verificar_fonte_ab(app, "linkadao-vagas")
	if not game.state.vagas.is_empty():
		app.abrir_detalhe(str(game.state.vagas[0]["id"]))
		await registrar("linkadao-detalhe-vaga", celular)
		verificar_fonte_ab(app, "linkadao-detalhe-vaga")
		app.fechar_detalhe()
	app.trocar_aba("candidaturas")
	await registrar("linkadao-candidaturas", celular)
	verificar_fonte_ab(app, "linkadao-candidaturas")
	var candidaturas: Array = Linkadao.candidaturas(game.state)
	if not candidaturas.is_empty():
		app.abrir_candidatura(str(candidaturas[0]["id"]))
		await registrar("linkadao-detalhe-candidatura", celular)
		verificar_fonte_ab(app, "linkadao-detalhe-candidatura")
	await fechar(celular)

	var s := partida_contratada()
	verificar(str(s.trabalho["jornada"]["fase"]) == "quadro", "expediente chega ao quadro (Kanban)")
	game.contrato_expediente = ""
	var trabalho := await abrir("res://scenes/trabalho/trabalho.tscn", "trabalho-kanban")
	var quadros := trabalho.find_children("*", "Control", true, false).filter(func(n: Node) -> bool:
		var roteiro: Script = n.get_script()
		return roteiro != null and roteiro.resource_path == "res://ui/computador_trabalho.gd")
	verificar(quadros.size() == 1, "quadro do Kanban encontrado")
	if not quadros.is_empty():
		verificar_fonte_ab(quadros[0].get_node("Conteudo"), "trabalho-kanban")
		# ARQ-84 B1.11: audita o estado com daily pendente, que o fluxo normal não abre.
		var agenda: Dictionary = s.trabalho["jornada"]["agenda_daily"]
		agenda["status"] = "convocada"
		s.minuto = int(agenda.get("hora", s.minuto))
		quadros[0].atualizar()
		await registrar("trabalho-kanban-daily-pendente", trabalho)
		var conteudo: Control = quadros[0].get_node("Conteudo")
		var daily := conteudo.get_node_or_null("Daily") as Label
		verificar(daily != null and not daily.clip_text and daily.autowrap_mode != TextServer.AUTOWRAP_OFF, "kanban daily pendente sem corte (quebra linha)")
		if daily:
			verificar(daily.get_theme_font_size("font_size") >= PISO_FONTE, "kanban daily pendente com fonte >= 14 px")
			verificar(daily.size.y >= daily.get_line_count() * daily.get_line_height(), "kanban daily pendente acomoda as linhas")
			var palco_r := (trabalho.get_node("Palco") as Control).get_global_rect()
			verificar(palco_r.grow(TOLERANCIA).encloses(daily.get_global_rect()), "kanban daily pendente dentro do palco")
			for col in 3:
				var sc := conteudo.get_node_or_null("Coluna%d" % col) as ScrollContainer
				if sc:
					verificar(not daily.get_global_rect().intersects(sc.get_global_rect()), "kanban daily pendente não cobre coluna %d" % col)
		agenda["status"] = "concluida"
		s.minuto = 540
	await fechar(trabalho)
	completas += 1


func telas_demais() -> void:
	nova_partida()
	for par in [["res://scenes/menu/tela_inicial.tscn", "menu-inicial"], ["res://scenes/abertura/abertura.tscn", "abertura"], ["res://scenes/opcoes/opcoes.tscn", "opcoes"]]:
		await fechar(await abrir(par[0], par[1]))
	var novo := await abrir("res://scenes/novo_jogo/novo_jogo.tscn", "novo-jogo-etapa1")
	for i in range(1, novo.ETAPAS.size()):
		novo._mostrar(i)
		await registrar("novo-jogo-etapa%d" % (i + 1), novo)
	await fechar(novo)

	var s := partida_contratada()
	var celular := await abrir("res://scenes/celular/celular.tscn", "celular-home-contratado")
	for id in ["empregos", "banco", "mensagens", "agenda", "transporte", "evolucao", "saude"]:
		celular.abrir_app(id)
		await registrar("app-" + id, celular)
	var abas := celular.app().find_child("AbasSaude", true, false) as TabContainer
	if abas != null:
		for i in range(1, abas.get_tab_count()):
			abas.current_tab = i
			await registrar("app-saude-aba%d" % (i + 1), celular)
	await fechar(celular)

	partida_contratada(false)
	game.contrato_expediente = ""
	var daily := await abrir("res://scenes/trabalho/trabalho.tscn", "videochamada-daily")
	await fechar(daily)

	s = partida_contratada(false)
	var convite: Node = game.get_node("ConviteDaily")
	convite._atualizar(s)
	await registrar("convite-daily", convite)
	convite._atualizar(null)

	var toast: Node = game.get_node("ToastProgresso")
	toast.avisar("Nível 2", "Um ponto de habilidade disponível para distribuir.")
	await registrar("toast-progresso", toast)

	partida_contratada()
	var entrada: CanvasLayer = game.entrada_trabalho_controlador()
	entrada.abrir("contratos", "c1")
	await registrar("entrada-trabalho", entrada)
	entrada.visible = false
	game.limpar_pausas()

	nova_partida()
	await fechar(await abrir("res://ui/devlab/janela_devlab.gd", "devlab"))
	nova_partida(false)
	await fechar(await abrir("res://ui/evolucao_v1/gate_habilidades.gd", "gate-habilidades"))
	for par in [["res://scenes/teste/teste_tecnico.tscn", "teste-tecnico"], ["res://scenes/entrevista/entrevista.tscn", "entrevista"], ["res://scenes/fim_de_jogo/fim_de_jogo.tscn", "fim-de-jogo"]]:
		nova_partida()
		await fechar(await abrir(par[0], par[1]))
	await caso_borda()
	completas += 1


func caso_borda() -> void:
	# Nome longo, dinheiro negativo e de 7 dígitos e lista cheia, em um painel de teste.
	var painel := PanelContainer.new()
	painel.name = "CasosDeBorda"
	var caixa := VBoxContainer.new()
	painel.add_child(caixa)
	root.add_child(painel)
	var nome := Label.new()
	nome.text = "NomeLongoDeEmpresaParaTesteDeBorda123456"
	caixa.add_child(nome)
	var dinheiro := Label.new()
	dinheiro.text = "Negativo: %s | 7 digitos: %s" % [Finance.formatar_reais(-123456789), Finance.formatar_reais(999999999)]
	caixa.add_child(dinheiro)
	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(400, 200)
	caixa.add_child(rolagem)
	var lista := VBoxContainer.new()
	rolagem.add_child(lista)
	for i in 30:
		var b := Button.new()
		b.text = "Item %d de lista cheia" % i
		lista.add_child(b)
	await registrar("casos-de-borda", painel)
	await fechar(painel)

	var popup: Control = load("res://ui/popup_notificacao.gd").new()
	root.add_child(popup)
	await acomodar()
	popup.mostrar(PopupNotificacao.Tipo.INFORMACAO, "Auditoria B1", "Mensagem de popup para auditoria B1.")
	await registrar("popup", popup)
	await fechar(popup)


func rodar() -> void:
	create_timer(TEMPO_LIMITE).timeout.connect(func():
		printerr("FALHA: tempo esgotado na tela %s" % tela)
		quit(2))
	var resolucoes: Array = RESOLUCOES
	for arg in OS.get_cmdline_user_args():
		if arg == "--capturas":
			capturas = true
		elif arg.begins_with("--saida="):
			saida = arg.trim_prefix("--saida=")
		elif arg.begins_with("--res="):
			var partes := arg.trim_prefix("--res=").split("x")
			resolucoes = [Vector2i(int(partes[0]), int(partes[1]))]
	# Save isolado em memória: nunca toca user://save.json
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nvar dados: Dictionary = {}\nfunc escrever(d: Dictionary) -> Error:\n\tdados = d.duplicate(true)\n\treturn OK\nfunc ler() -> Dictionary:\n\treturn dados.duplicate(true)\nfunc tem_save() -> bool:\n\treturn false\n"
	verificar(memoria.reload() == OK, "save isolado em memoria")
	save = root.get_node("SaveSystem")
	save.set_script(memoria)
	root.get_node("Settings").reduzir_movimento = true
	game = root.get_node("Game")

	for res in resolucoes:
		root.size = res
		await acomodar(4)
		print("== resolucao %dx%d (%s) ==" % [res.x, res.y, sufixo_fonte()])
		await telas_b1()
		await telas_demais()

	verificar(completas == 2 * resolucoes.size(), "auditoria interrompida antes do fim")
	print("== resumo: %d telas, %d falhas, achados %s ==" % [telas_abertas, falhas, JSON.stringify(contagem)])
	quit(1 if falhas > 0 else 0)
