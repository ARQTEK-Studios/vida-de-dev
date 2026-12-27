extends "res://tests/verificar_celular_v4_interacao.gd"
## Agenda V2 com mouse, toque e teclado reais.
## godot --headless -s tests/verificar_agenda_v2.gd
## godot -s tests/verificar_agenda_v2.gd -- --escala=1 --capturas --gif
## godot -s tests/verificar_agenda_v2.gd -- --escala=2 --capturas

var _quadros_gif := 0

func _assentar() -> void:
	await _f(3)
	if _janela():
		await create_timer(0.12).timeout

func _capturar(nome: String) -> void:
	if not (_capturas and _janela()):
		return
	await _f(3)
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("/tmp/agenda-v2/%dx-%s.png" % [_escala, nome])
	_verificar(img.get_size() == Vector2i(844, 390) * _escala, "captura %s tem %s" % [nome, str(img.get_size())])

func _gif_quadro() -> void:
	if not (_gif and _janela()):
		return
	await _f(3)
	await RenderingServer.frame_post_draw
	_quadros_gif += 1
	root.get_texture().get_image().save_png("/tmp/agenda-v2/gif-%02d.png" % _quadros_gif)

func _a() -> Control:
	return _celular.app()

func _n(nome: String) -> Control:
	return _a().find_child(nome, true, false) as Control

func _dia(dia: int) -> Control:
	for c in _a().get("_celulas"):
		if c.visible and int(c.dia) == dia:
			return c
	return null

func _acao(id: String) -> Button:
	for b in _a().find_children("Acao", "Button", true, false):
		if str(b.get_meta("evento", "")) == id:
			return b as Button
	return null

func _textos() -> String:
	var t := ""
	for l in _a().find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			t += (l as Label).text + "\n"
	return t

func _preparar(dia: int = 8, minuto: int = 9 * 60) -> void:
	_game.limpar_pausas()
	_partida()
	var s: GameState = _game.state
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	s.dia = dia
	s.minuto = minuto
	s.emprego = {"candidatura": "a", "empresa": "Codeify IT Services", "contrato": "CLT remoto", "salario": 300000, "inicio_dia": 1, "pagamento": "clt"}
	Trabalho.preparar(s)
	s.trabalho["jornada"]["entrada_adiada"] = true
	Banco.atualizar(s)
	s.candidaturas.append({"id": "c90", "vaga": "v90", "empresa": "Empresa Aurora", "cargo": "Desenvolvedor", "nivel": "junior", "stack": "back",
		"etapa": "entrevista", "entrevista_em": dia * 1440 + 600, "prazo": 0, "recrutador": "lia", "remarcada": false})
	s.candidaturas.append({"id": "c91", "vaga": "v91", "empresa": "Empresa Horizonte", "cargo": "Desenvolvedor", "nivel": "junior", "stack": "back",
		"etapa": "teste", "prazo": (dia + 2) * 1440 + 1380, "remarcada": false})
	_game.chegada_pendente = false

func _abrir_casa() -> void:
	if current_scene and is_instance_valid(current_scene):
		current_scene.queue_free()
		current_scene = null
		await _f(3)
	_casa = load("res://scenes/casa/casa.tscn").instantiate()
	root.add_child(_casa)
	current_scene = _casa
	await _f(15)
	_game.rodando = false
	await _clicar(_casa.get_node("%Celular"))
	_celular = _casa.get_node_or_null("Palco/Celular")
	_verificar(_celular != null, "celular abre pela casa")
	if _celular:
		await _clicar(_botao_home("Agenda"))
		await _assentar()
		_verificar(_celular.app_atual() == "agenda", "Agenda abre pelo ícone do celular")

func _ir_mes(ano: int, mes: int) -> void:
	var alvo := (ano - 2024) * 12 + mes - 1
	var guarda := 0
	while int(_a().get("_mes")) != alvo and guarda < 80:
		guarda += 1
		await _tecla(KEY_PAGEDOWN if int(_a().get("_mes")) < alvo else KEY_PAGEUP)
	await _f(2)
	_verificar(int(_a().get("_mes")) == alvo, "navega até %d/%d" % [mes, ano])

func _geometria(contexto: String) -> void:
	await _f(2)
	var a := _a()
	_verificar(_celular.rect_telefone() == TELEFONE and _celular.rect_painel() == PAINEL, contexto + ": celular à direita e painel à esquerda")
	var cal := _n("Calendario").get_global_rect()
	var lado := _n("Compromissos").get_global_rect()
	var rodape := _n("RodapeAgenda").get_global_rect()
	_verificar(not cal.intersects(lado), contexto + ": calendário e lista separados")
	_verificar(not cal.intersects(rodape) and not lado.intersects(rodape), contexto + ": rodapé separado")
	_verificar(_n("RodapeAgenda").position == TemaCelularV4.PAINEL_RODAPE.position, contexto + ": rodapé fixo")
	var celulas: Array = []
	for c in a.get("_celulas"):
		if c.visible:
			var r: Rect2 = c.get_global_rect()
			_verificar(cal.grow(0.5).encloses(r), contexto + ": dia dentro do calendário")
			_verificar(c.size.y >= 30 and c.size.x >= 36, contexto + ": área de toque do dia")
			for outro in celulas:
				_verificar(not r.intersects(outro), contexto + ": dias sem sobreposição")
			celulas.append(r)
	var scroll := _n("RolagemCompromissos") as ScrollContainer
	for cartao in _n("Lista").get_children():
		var c := cartao as Control
		_verificar(c.get_global_rect().end.x <= scroll.get_global_rect().end.x + 0.5, contexto + ": cartão dentro da largura")
		for l in c.find_children("*", "Label", true, false):
			var label := l as Label
			_verificar(c.get_global_rect().grow(1).encloses(label.get_global_rect()), contexto + ": texto dentro do cartão: " + label.text)
			_verificar(label.get_line_count() <= label.get_visible_line_count() or label.get_visible_line_count() < 0, contexto + ": linhas visíveis: " + label.text)
	await _verificar_painel(contexto)

func _rodar() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--escala="):
			_escala = clampi(int(arg.get_slice("=", 1)), 1, 2)
	_capturas = OS.get_cmdline_user_args().has("--capturas")
	_gif = OS.get_cmdline_user_args().has("--gif")
	DirAccess.make_dir_recursive_absolute("/tmp/agenda-v2")
	create_timer(180.0, true).timeout.connect(func():
		printerr("Verificação da Agenda excedeu 180 s.")
		quit(1))
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nvar dados: Dictionary = {}\nfunc escrever(d: Dictionary) -> Error:\n\tdados = d.duplicate(true)\n\treturn OK\nfunc ler() -> Dictionary:\n\treturn dados.duplicate(true)\n"
	memoria.reload()
	root.get_node("SaveSystem").set_script(memoria)
	_game = root.get_node("Game")
	root.get_node("Settings").reduzir_movimento = true
	root.size = Vector2i(844, 390) * _escala
	if _janela():
		DisplayServer.window_set_size(Vector2i(844, 390) * _escala)
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(-20, -20), Vector2(-10, -20), Vector2(-10, -10)]))
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		await create_timer(0.5).timeout
	_criar_cursor()
	_preparar()
	await _abrir_casa()
	if _celular == null or _a() == null:
		_terminar()
		return

	var s: GameState = _game.state
	var antes := JSON.stringify(s.to_dict())
	_verificar(int(_a().get("_selecionado")) == 8, "abre no dia atual")
	_verificar((_n("Anterior") as Button).disabled, "janeiro de 2024 é o primeiro mês")
	_verificar(_textos().contains("Daily") and _textos().contains("Entrevista · Empresa Aurora"), "mostra compromissos de hoje")
	_verificar(_acao("daily:8") == null and _acao("entrevista:c90") == null, "ações bloqueadas antes do horário")
	await _geometria("janeiro 2024")
	await _capturar("01-hoje")
	await _gif_quadro()

	var canto := _dia(13).get_global_rect().position + Vector2(2, 2)
	await _clicar_em(canto)
	_verificar(int(_a().get("_selecionado")) == 13, "clique no canto seleciona o dia")
	_verificar(_textos().contains("Milagre corporativo detectado."), "dia sem compromissos")
	await _capturar("02-dia-vazio")
	await _gif_quadro()

	await _tocar(_dia(15))
	_verificar(int(_a().get("_selecionado")) == 15, "toque seleciona o dia")
	_verificar(_textos().contains("Adiantamento"), "toque atualiza os compromissos")
	await _gif_quadro()

	await _tecla(KEY_RIGHT)
	_verificar(int(_a().get("_selecionado")) == 16, "seta direita avança um dia")
	await _tecla(KEY_DOWN)
	_verificar(int(_a().get("_selecionado")) == 23, "seta para baixo avança uma semana")
	await _tecla(KEY_LEFT)
	await _tecla(KEY_UP)
	_verificar(int(_a().get("_selecionado")) == 15, "setas voltam ao dia")
	await _tecla(KEY_TAB)
	_verificar(root.gui_get_focus_owner() != null and root.gui_get_focus_owner() != _dia(15), "Tab muda o foco")

	await _clicar(_n("Proximo"))
	_verificar((_n("Mes") as Label).text == "Fevereiro 2024", "próximo mês")
	await _tocar(_dia(Calendario.absoluto(2024, 2, 29)))
	_verificar((_n("DataSelecionada") as Label).text.contains("29"), "seleciona 29 de fevereiro bissexto")
	await _geometria("fevereiro 2024")
	await _capturar("03-fevereiro-bissexto")
	await _gif_quadro()
	await _tocar(_n("Anterior"))
	_verificar((_n("Mes") as Label).text == "Janeiro 2024", "mês anterior por toque")

	await _ir_mes(2024, 5)
	await _clicar(_dia(Calendario.absoluto(2024, 5, 1)))
	_verificar(_textos().contains("Dia do Trabalho") and not _textos().contains("Expediente ·"), "feriado sem expediente")
	await _capturar("04-feriado")
	await _gif_quadro()

	await _ir_mes(2024, 9)
	await _geometria("setembro 2024, seis semanas")
	await _capturar("05-seis-semanas")
	await _ir_mes(2024, 12)
	await _clicar(_n("Proximo"))
	_verificar((_n("Mes") as Label).text == "Janeiro 2025", "dezembro passa para janeiro do ano seguinte")
	await _clicar(_n("Anterior"))
	_verificar((_n("Mes") as Label).text == "Dezembro 2024", "janeiro volta para dezembro anterior")
	await _ir_mes(2027, 2)
	await _geometria("fevereiro 2027, quatro semanas")
	_verificar(_dia(Calendario.absoluto(2027, 2, 28)) != null, "fevereiro comum termina em 28")
	await _capturar("06-quatro-semanas")

	(_n("Hoje") as Button).grab_focus()
	await _tecla(KEY_ENTER)
	await _f(3)
	_verificar(int(_a().get("_selecionado")) == s.dia, "Hoje por teclado retorna à data atual")
	_verificar(JSON.stringify(s.to_dict()) == antes, "navegação não altera o estado da partida")
	await _gif_quadro()

	# Rolagem independente e textos longos.
	s.candidaturas[0]["empresa"] = "Empresa com um nome muito comprido para verificar a quebra automática de linhas dentro do cartão"
	s.candidaturas.append({"id": "c92", "empresa": "Empresa Aurora", "cargo": "Teste", "etapa": "proposta", "proposta": {"prazo": 8 * 1440 + 1380}})
	_game.tempo_mudou.emit(s)
	await _f(4)
	await _geometria("textos longos")
	var cal_antes := _n("Calendario").get_global_rect()
	var rodape_antes := _n("RodapeAgenda").get_global_rect()
	await _roda(_n("RolagemCompromissos"), 5)
	_verificar((_n("RolagemCompromissos") as ScrollContainer).scroll_vertical > 0, "lista de compromissos rola")
	_verificar(_n("Calendario").get_global_rect() == cal_antes and _n("RodapeAgenda").get_global_rect() == rodape_antes, "rolagem mantém calendário e rodapé")
	await _capturar("07-rolagem")
	s.candidaturas[0]["empresa"] = "Empresa Aurora"
	s.candidaturas.pop_back()
	_game.tempo_mudou.emit(s)
	await _f(3)

	# Pagamento com confirmação.
	await _clicar(_dia(30))
	var pagar := _acao("conta:aluguel:30")
	_verificar(pagar != null, "conta emitida oferece pagamento")
	if pagar:
		var saldo := s.saldo
		await _clicar(pagar)
		_verificar(_celular.confirmacao_aberta(), "pagamento pede confirmação")
		if _celular.confirmacao_aberta():
			await _clicar(_celular.confirmacao().find_child("Cancelar", true, false))
		_verificar(s.saldo == saldo, "cancelar não paga")
		await _clicar(_acao("conta:aluguel:30"))
		if _celular.confirmacao_aberta():
			for b in _celular.confirmacao().find_children("*", "Button", true, false):
				if b.name != "Cancelar":
					await _clicar(b)
					break
		_verificar(bool(Banco.conta(s, "aluguel:30").get("paga", false)), "confirmar paga a conta")
		_verificar(_acao("conta:aluguel:30") == null, "conta paga remove a ação")

	await _tocar(_n("Hoje"))
	_verificar(int(_a().get("_selecionado")) == 8, "Hoje por toque")

	# CTA desatualizado: o domínio mudou depois de desenhar o botão.
	s.minuto = 585
	Trabalho.atualizar(s)
	_game.tempo_mudou.emit(s)
	await _f(3)
	_verificar(_acao("daily:8") != null, "daily disponível no horário")
	s.minuto = 615
	var diaria := _acao("daily:8")
	if diaria:
		diaria.pressed.emit()
	_verificar(current_scene == _casa, "CTA desatualizado não abre a daily")
	_verificar(str(s.trabalho["jornada"]["agenda_daily"]["status"]) != "em_andamento", "CTA desatualizado não inicia a daily")
	Trabalho.atualizar(s)
	_game.evento.emit("trabalho_atualizado")
	_game.tempo_mudou.emit(s)
	await _f(3)
	_verificar(_textos().contains("O RH foi informado."), "daily perdida mostra a frase correspondente")

	await _clicar(_n("VoltarAgenda"))
	_verificar(not _celular.painel_aberto(), "Voltar fecha o painel")
	await _clicar(_botao_home("Agenda"))
	await _tocar(_n("FecharAgenda"))
	_verificar(not _celular.painel_aberto() and _celular.aberto(), "Fechar painel mantém o celular")

	# Entrada na daily.
	_preparar(8, 540)
	_game.acao_trabalho("iniciar")
	_game.acao_trabalho("onboarding", 2)
	_game.state.minuto = 585
	Trabalho.atualizar(_game.state)
	_game.acao_trabalho("adiar_daily")
	await _abrir_casa()
	await _capturar("08-daily-disponivel")
	await _gif_quadro()
	diaria = _acao("daily:8")
	_verificar(diaria != null, "daily elegível tem CTA")
	if diaria:
		await _clicar(diaria)
		await _f(10)
	_verificar(current_scene != null and current_scene.scene_file_path == "res://scenes/trabalho/trabalho.tscn", "CTA abre o expediente")
	_verificar(str(_game.state.trabalho["jornada"]["agenda_daily"]["status"]) == "em_andamento", "CTA entra na daily")
	await _capturar("09-entrada-daily")
	await _gif_quadro()

	# Entrada na entrevista por toque.
	_preparar(8, 590)
	_game.state.trabalho["jornada"]["agenda_daily"]["status"] = "concluida"
	await _abrir_casa()
	var entrevista := _acao("entrevista:c90")
	_verificar(entrevista != null, "entrevista elegível tem CTA")
	if entrevista:
		var sc := _n("RolagemCompromissos") as ScrollContainer
		sc.ensure_control_visible(entrevista)
		await _f(3)
		await _tocar(entrevista)
		await _f(10)
	_verificar(current_scene != null and current_scene.scene_file_path == "res://scenes/entrevista/entrevista.tscn", "CTA abre a entrevista")
	_verificar(_game.entrevista_candidatura == "c90", "entrevista correta")
	await _capturar("10-entrada-entrevista")

	# Teste técnico por teclado.
	_preparar(8, 500)
	await _abrir_casa()
	await _clicar(_dia(10))
	var teste := _acao("teste:c91")
	_verificar(teste != null, "teste aberto tem CTA")
	if teste:
		(_n("RolagemCompromissos") as ScrollContainer).ensure_control_visible(teste)
		teste.grab_focus()
		await _f(2)
		await _tecla(KEY_ENTER)
		await _f(10)
	_verificar(current_scene != null and current_scene.scene_file_path == "res://scenes/teste/teste_tecnico.tscn", "teclado abre o teste técnico")

	# Início do expediente.
	_preparar(8, 540)
	await _abrir_casa()
	var iniciar := _acao("expediente:8")
	_verificar(iniciar != null, "expediente elegível tem CTA")
	if iniciar:
		await _clicar(iniciar)
		await _f(10)
		var entrada: Node = _game.get_node_or_null("EntradaTrabalho")
		var aberta := entrada != null and bool(entrada.call("aberto"))
		_verificar(aberta, "CTA da Agenda abre a confirmação unificada")
		if aberta:
			await _clicar(entrada.find_child("Iniciar", true, false) as Control)
			await _f(10)
	_verificar(bool(_game.state.trabalho["jornada"].get("iniciou", false)), "CTA inicia o expediente")
	_verificar(current_scene != null and current_scene.scene_file_path == "res://scenes/trabalho/trabalho.tscn", "início abre o expediente")
	_terminar()

func _terminar() -> void:
	print("Agenda V2: %d verificações, %d falhas" % [_checagens, _falhas.size()])
	quit(0 if _falhas.is_empty() else 1)
