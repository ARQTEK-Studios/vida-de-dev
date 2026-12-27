extends "res://tests/verificar_celular_v4_interacao.gd"
## Saúde V2 com mouse, toque e teclado reais e save em memória.
## godot --headless -s tests/verificar_saude_v2.gd
## godot -s tests/verificar_saude_v2.gd -- --escala=1 --capturas --gif
## godot -s tests/verificar_saude_v2.gd -- --escala=2 --capturas

var _quadros_gif := 0

func _assentar() -> void:
	await _f(3)
	if _janela():
		await create_timer(0.08).timeout

func _capturar(nome: String) -> void:
	if not (_capturas and _janela()):
		return
	await _f(3)
	await create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("/tmp/saude-v2/%dx-%s.png" % [_escala, nome])
	_verificar(img.get_size() == Vector2i(844, 390) * _escala, "captura %s tem %s" % [nome, str(img.get_size())])

func _gif_quadro() -> void:
	if not (_gif and _janela()):
		return
	await _f(3)
	await RenderingServer.frame_post_draw
	_quadros_gif += 1
	root.get_texture().get_image().save_png("/tmp/saude-v2/gif-%02d.png" % _quadros_gif)

func _a() -> Control:
	return _celular.app()

func _n(nome: String) -> Control:
	if _a() == null:
		return null
	return _a().find_child(nome, true, false) as Control

func _textos(raiz: Node = null) -> String:
	if raiz == null:
		raiz = _a()
	var t := ""
	for l in raiz.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree():
			t += (l as Label).text + "\n"
	return t

func _estado() -> String:
	return JSON.stringify(_game.state.to_dict())

func _preparar(pet: Dictionary) -> void:
	_game.limpar_pausas()
	_partida()
	var s: GameState = _game.state
	s.pet = NecessidadesPet.normalizar(pet)
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	s.dia = 6
	s.minuto = 9 * 60 + 51
	s.energia = 80
	s.humor = 60
	s.estresse = 40
	Consequencias.preparar(s)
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
		await _clicar(_botao_home("Saúde"))
		await _assentar()
		_verificar(_celular.app_atual() == "saude", "Saúde abre pelo ícone do celular")

func _aba(i: int, toque := false) -> void:
	var abas := _n("AbasSaude") as TabContainer
	var barra := abas.get_tab_bar()
	var p := barra.get_global_transform() * barra.get_tab_rect(i).get_center()
	if toque:
		await _tocar_em(p)
	else:
		await _clicar_em(p)
	_verificar(abas.current_tab == i, "abre a aba %d" % i)

func _usar(nome: String, toque := false) -> void:
	var c := _n(nome)
	_verificar(c != null, "existe controle " + nome)
	if c == null:
		return
	var pai := c.get_parent()
	while pai:
		if pai is ScrollContainer:
			(pai as ScrollContainer).ensure_control_visible(c)
			await _f(3)
		pai = pai.get_parent()
	if toque:
		await _tocar(c)
	else:
		await _clicar(c)

# Com janela, entrega os eventos diretamente à viewport para evitar interferência
# do ponteiro do sistema quando a janela de captura não está em foco.
func _mouse_movimento(p: Vector2) -> void:
	if not _janela():
		await super._mouse_movimento(p)
		return
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	root.push_input(m, true)
	_mover_cursor(p)
	await _f(2)

func _mouse_botao(p: Vector2, apertado: bool, botao := MOUSE_BUTTON_LEFT) -> void:
	if not _janela():
		await super._mouse_botao(p, apertado, botao)
		return
	var e := InputEventMouseButton.new()
	e.button_index = botao
	e.pressed = apertado
	e.position = p
	e.global_position = p
	if apertado and botao == MOUSE_BUTTON_LEFT:
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e, true)
	await _f(2)

func _clicar_em(p: Vector2) -> void:
	if not _janela():
		await super._clicar_em(p)
		return
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	root.push_input(m, true)
	_mover_cursor(p)
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertado
		e.position = p
		e.global_position = p
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if apertado else 0
		root.push_input(e, true)
	await _assentar()

func _tocar_em(p: Vector2) -> void:
	if not _janela():
		await super._tocar_em(p)
		return
	_mover_cursor(p)
	for apertado in [true, false]:
		var t := InputEventScreenTouch.new()
		t.position = p
		t.pressed = apertado
		root.push_input(t, true)
		var m := InputEventMouseButton.new()
		m.device = InputEvent.DEVICE_ID_EMULATION
		m.button_index = MOUSE_BUTTON_LEFT
		m.position = p
		m.global_position = p
		m.pressed = apertado
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if apertado else 0
		root.push_input(m, true)
	await _assentar()

func _geometria(contexto: String) -> void:
	await _f(3)
	var a := _a()
	_verificar(_celular.rect_telefone() == TELEFONE and _celular.rect_painel() == PAINEL, contexto + ": celular à direita e painel à esquerda")
	var painel := Rect2(a.global_position, a.size)
	var rodape := _n("RodapeSaude")
	_verificar(rodape.position == Vector2(14, 314), contexto + ": rodapé fixo")
	var voltar := _n("VoltarSaude").get_global_rect()
	var fechar := _n("FecharSaude").get_global_rect()
	_verificar(painel.encloses(voltar) and painel.encloses(fechar) and not voltar.intersects(fechar), contexto + ": botões do rodapé separados")
	for nome in ["AbasSaude", "StatusSaude", "ConfirmacaoSaude"]:
		var c := _n(nome)
		if c and c.is_visible_in_tree():
			_verificar(not c.get_global_rect().intersects(rodape.get_global_rect()), contexto + ": " + nome + " não cobre o rodapé")
			_verificar(painel.grow(0.5).encloses(c.get_global_rect()), contexto + ": " + nome + " dentro do painel")
	var botoes: Array[Control] = []
	for no in a.find_children("*", "Control", true, false):
		var c := no as Control
		if not c.is_visible_in_tree():
			continue
		if c is Label:
			var l := c as Label
			if l.text.is_empty():
				continue
			_verificar(not l.clip_text, contexto + ": texto sem corte: " + l.text)
			if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
				_verificar(l.get_visible_line_count() < 0 or l.get_line_count() <= l.get_visible_line_count(), contexto + ": linhas completas: " + l.text)
			else:
				var fonte := l.get_theme_font("font")
				var largura := fonte.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
				_verificar(largura <= l.size.x + 1.0, contexto + ": texto cabe: %s (%.0f > %.0f)" % [l.text, largura, l.size.x])
		if c is Button:
			botoes.append(c)
			var b := c as Button
			var sb := b.get_theme_stylebox("normal")
			var fonte_b := b.get_theme_font("font")
			var largura_b := fonte_b.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
			if b.icon:
				largura_b += 23
			_verificar(largura_b <= b.size.x + 1.0, contexto + ": texto do botão cabe: " + b.text)
			if sb != null:
				_verificar(b.size.y >= 22, contexto + ": altura do botão: " + b.text)
		var pai := c.get_parent()
		while pai and pai != a:
			if pai is ScrollContainer:
				var sr := (pai as ScrollContainer).get_global_rect()
				if c is Label or c is Button or c is TextureRect:
					_verificar(c.get_global_rect().end.x <= sr.end.x + 1.0 and c.get_global_rect().position.x >= sr.position.x - 1.0,
						contexto + ": dentro da largura: " + str(c.name))
				break
			pai = pai.get_parent()
	for i in botoes.size():
		for j in range(i + 1, botoes.size()):
			var r1 := _visivel(botoes[i])
			var r2 := _visivel(botoes[j])
			if r1.size.x > 0 and r1.size.y > 0 and r2.size.x > 0 and r2.size.y > 0:
				_verificar(not r1.grow(-0.5).intersects(r2.grow(-0.5)), contexto + ": botões sem sobreposição: %s / %s" % [botoes[i].name, botoes[j].name])

func _rodar() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--escala="):
			_escala = clampi(int(arg.get_slice("=", 1)), 1, 2)
	_capturas = OS.get_cmdline_user_args().has("--capturas")
	_gif = OS.get_cmdline_user_args().has("--gif")
	DirAccess.make_dir_recursive_absolute("/tmp/saude-v2")
	create_timer(180.0, true).timeout.connect(func():
		printerr("Verificação da Saúde V2 excedeu 180 s.")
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
	_preparar({"tipo": "cachorro", "raca": "pug", "nome": "Pipoca"})
	await _abrir_casa()
	if _celular == null or _a() == null:
		_terminar()
		return
	var s: GameState = _game.state
	var antes := _estado()
	_verificar((_n("Valor_energia") as Label).text == "80%", "energia real")
	_verificar((_n("Valor_humor") as Label).text == "60%", "humor real")
	_verificar((_n("Valor_estresse") as Label).text == "40%", "estresse real")
	_verificar(_textos().contains("+3 humor/dia") and _textos().contains("−2 estresse/dia"), "bônus real do pug")
	_verificar(_n("Skill_front") != null and _n("Skill_back") != null, "hard skills da progressão")
	await _geometria("saúde")
	await _capturar("01-saude")
	await _gif_quadro()

	await _aba(1)
	await _geometria("autocuidado")
	await _capturar("02-autocuidado")
	await _gif_quadro()
	await _aba(2, true)
	_verificar(_textos().contains("Pipoca") and _textos().contains("Cachorro · Pug"), "nome, espécie e raça do pet")
	_verificar(_a().find_child("CompositorPet", true, false) is CompositorPet, "sprite real do pet")
	await _geometria("pet")
	await _capturar("03-pet")
	await _gif_quadro()
	await _aba(0)
	_verificar(_estado() == antes, "trocar de aba não altera tempo nem recursos")

	s.energia = 55
	s.humor = 72
	s.estresse = 33
	_game.tempo_mudou.emit(s)
	await _f(4)
	_verificar((_n("Valor_energia") as Label).text == "55%" and (_n("Valor_humor") as Label).text == "72%" and (_n("Valor_estresse") as Label).text == "33%", "indicadores sincronizam com o relógio")
	s.energia = 80
	s.humor = 60
	s.estresse = 40
	_game.tempo_mudou.emit(s)
	await _f(4)

	# Seleção, cancelamento e confirmação da caminhada.
	await _aba(1)
	antes = _estado()
	await _usar("Acao_caminhada")
	_verificar(_n("ConfirmacaoSaude") != null, "caminhada pede confirmação")
	_verificar(_textos().contains("30 min") and _textos().contains("Grátis") and _textos().contains("Energia: 80% → 72%"), "confirmação mostra duração, custo e efeitos")
	_verificar(_estado() == antes, "abrir confirmação não consome")
	await _geometria("confirmação")
	await _capturar("04-caminhada-confirmacao")
	await _gif_quadro()
	await _usar("CancelarSaude")
	_verificar(_n("ConfirmacaoSaude") == null and _estado() == antes, "cancelar não consome")
	await _usar("Acao_caminhada")
	await _tecla(KEY_ESCAPE)
	await _f(3)
	_verificar(_n("ConfirmacaoSaude") == null and _celular.painel_aberto(), "Esc cancela somente a confirmação")

	var minuto := s.minuto
	await _usar("Acao_caminhada", true)
	await _usar("ConfirmarSaude", true)
	_verificar(s.energia == 72 and s.humor == 66 and s.estresse == 30, "caminhada aplica efeitos existentes")
	_verificar(s.minuto == minuto + 30, "caminhada consome 30 minutos")
	_verificar(str(_n("Cartao_caminhada").get_meta("estado")) == "concluido", "cartão concluído")
	_verificar((_n("Acao_caminhada") as Button).disabled, "atividade concluída fica bloqueada")
	antes = _estado()
	await _usar("Acao_caminhada")
	_verificar(_estado() == antes and _n("ConfirmacaoSaude") == null, "repetir atividade concluída não consome")
	await _capturar("05-caminhada-concluida")
	await _gif_quadro()

	# Atividades pendentes. Academia saiu da lista: aprovada em 2026-12-27 (Academia V1, cutscene
	# coberta por verificar_academia_v1.gd).
	for id in ["cinema", "passeio_pet"]:
		_verificar(str(_n("Cartao_" + id).get_meta("estado")) == "indisponivel", id + " aguarda aprovação")
		await _usar("Acao_" + id)
		_verificar(_n("ConfirmacaoSaude") != null and _n("ConfirmarSaude") == null, id + " mostra detalhes sem executar")
		if id == "cinema":
			await _capturar("06-atividade-pendente")
			await _gif_quadro()
		await _usar("CancelarSaude")
		_verificar(_estado() == antes, id + " não consome recursos")

	# Seleção pelo corpo do cartão.
	var rolagem := _n("AbaAutocuidado") as ScrollContainer
	rolagem.scroll_vertical = 0
	await _f(3)
	await _roda(rolagem, 5)
	_verificar(rolagem.scroll_vertical > 0, "autocuidado rola")
	_verificar(_n("RodapeSaude").position == Vector2(14, 314), "rolagem mantém rodapé")
	await _geometria("autocuidado rolado")
	await _capturar("07-outras-atividades")

	# Atividade paga.
	var saldo := s.saldo
	var custo := Consequencias.custo_cuidado(s, "lanche")
	await _usar("Acao_lanche")
	_verificar(_textos().contains(Finance.formatar_curto(custo, s.moeda)), "confirmação mostra custo do lanche")
	await _usar("ConfirmarSaude")
	_verificar(s.saldo == saldo - custo, "lanche cobra uma vez")

	s.saldo = 0
	_game.evento.emit("banco_atualizado")
	await _f(4)
	_verificar(str(_n("Cartao_terapia").get_meta("estado")) == "indisponivel", "terapia bloqueada sem saldo")
	antes = _estado()
	await _usar("Acao_terapia")
	_verificar(_textos().contains("Saldo insuficiente"), "explica saldo insuficiente")
	_verificar((_n("ConfirmarSaude") as Button).disabled, "confirmação bloqueada")
	await _usar("ConfirmarSaude")
	_verificar(_estado() == antes, "atividade sem saldo não consome")
	await _capturar("08-saldo-insuficiente")
	await _usar("VoltarSaude")
	_verificar(_n("ConfirmacaoSaude") == null and _celular.painel_aberto(), "Voltar fecha a confirmação")
	s.saldo = saldo - custo

	# Pet: ações pendentes e cuidado existente.
	await _aba(2)
	antes = _estado()
	for id in ["alimentar", "agua", "brincar", "petisco", "passeio_pet"]:
		await _usar("Pet_" + id)
		_verificar(_n("ConfirmacaoSaude") != null and _n("ConfirmarSaude") == null, id + " permanece pendente")
		await _usar("CancelarSaude")
		_verificar(_estado() == antes, id + " não consome recursos")
	var atencao := float(s.pet["necessidades"]["atencao"])
	await _usar("Pet_pet")
	await _capturar("09-pet-confirmacao")
	await _gif_quadro()
	await _usar("ConfirmarSaude")
	_verificar(float(s.pet["necessidades"]["atencao"]) < atencao, "cuidado existente reduz falta de atenção do pet")
	_verificar((_n("Pet_pet") as Button).disabled, "cuidado do pet concluído")
	await _geometria("pet depois do cuidado")
	await _capturar("10-pet-depois")
	await _gif_quadro()

	# Alertas e limites.
	s.estresse = 96
	s.humor = 10
	s.energia = 0
	_game.tempo_mudou.emit(s)
	await _aba(0)
	await _f(4)
	_verificar(_textos().contains("Estresse crítico") and _textos().contains("Risco de burnout"), "alertas críticos aparecem juntos")
	await _geometria("alertas")
	await _capturar("11-alertas")
	await _gif_quadro()
	var saude_scroll := _n("AbaSaude") as ScrollContainer
	await _roda(saude_scroll, 6)
	_verificar(saude_scroll.scroll_vertical > 0, "saúde rola")

	# Pausa manual.
	s.energia = 50
	s.estresse = 20
	s.humor = 50
	s.saldo = 100000
	_game.pausar("manual", "manual")
	await _aba(1)
	await _f(4)
	_verificar(str(_n("Cartao_terapia").get_meta("estado")) == "indisponivel", "pausa manual bloqueia atividade")
	_game.retomar("manual")
	await _f(4)

	await _usar("VoltarSaude")
	_verificar(not _celular.painel_aberto(), "Voltar fecha o painel")
	await _clicar(_botao_home("Saúde"))
	await _usar("FecharSaude", true)
	_verificar(not _celular.painel_aberto() and _celular.aberto(), "Fechar painel mantém o celular")

	# Peixe: somente fome.
	_preparar({"tipo": "peixe", "raca": "peixe", "nome": "Nemo"})
	await _abrir_casa()
	await _aba(2)
	_verificar((_n("ValorPet_sede") as Label).text == "Não se aplica", "peixe não recebe sede fictícia")
	await _geometria("peixe")
	await _capturar("12-peixe")

	# Sem pet.
	_preparar({})
	await _abrir_casa()
	_verificar(_n("Bonus_pet") == null, "sem pet não há bônus de pet")
	await _aba(1)
	_verificar(str(_n("Cartao_passeio_pet").get_meta("estado")) == "indisponivel", "passeio bloqueado sem pet")
	await _aba(2)
	_verificar(_n("SemPet") != null and _n("AcoesPet") == null and _a().find_child("CompositorPet", true, false) == null, "estado vazio sem ações de pet")
	await _geometria("sem pet")
	await _capturar("13-sem-pet")
	await _gif_quadro()

	# Movimento normal.
	root.get_node("Settings").reduzir_movimento = false
	_preparar({"tipo": "cachorro", "raca": "golden", "nome": "Companheiro com um nome bastante comprido"})
	await _abrir_casa()
	await _aba(2)
	await _geometria("pet com nome longo e movimento")
	await _capturar("14-golden-nome-longo")
	root.get_node("Settings").reduzir_movimento = true
	_terminar()

func _terminar() -> void:
	print("Saúde V2: %d verificações, %d falhas" % [_checagens, _falhas.size()])
	quit(0 if _falhas.is_empty() else 1)
