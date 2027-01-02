extends Control
## Desktop do expediente V4: quadro da sprint e Editor de Gambiarra.
## Só apresenta. Regras, XP, Fibonacci, bugs e daily continuam em Trabalho / QuadroSprint.
signal agir(acao: String, valor: int)
signal navegar(destino: String)
var _conteudo: Control
var _relogio: Label
var _tempo: Label
var _chat := false
var _fase := ""
var _aviso_zlack := ""
var _aviso_ate_ms := 0
var _animacao := 0.0
var _preview: Control
var _executando := false
var _progresso_execucao := 0.0
var _aba_evidencia := "codigo"
var _resultado_aberto := false
var _resultado_aviso := ""
var _confirmar_voltar := false
var _aviso_energia: Label
var _aviso_energia_base := ""
const Tema := preload("res://ui/expediente_v4/tema_expediente_v4.gd")
const Piloto := preload("res://core/piloto_d20.gd")
const Motor := preload("res://core/motor_d20.gd")
const PainelD20 := preload("res://ui/painel_d20.gd")


func _abrir_d20() -> void:
	var s := Game.state
	if s == null or not Piloto.habilitado() or Game.pausa_manual():
		return
	var pai := get_parent()
	if pai == null or pai.get_node_or_null("PainelD20") != null:
		return
	var id := Piloto.id_tentativa(s.trabalho, s.dia)
	var painel: Control = PainelD20.new()
	painel.name = "PainelD20"
	painel.configurar(id, Piloto.montar(s, s.emprego, s.trabalho), Game.executar_piloto_d20, _bloqueio_d20.bind(id))
	painel.fechou.connect(func():
		atualizar()
		var b := _conteudo.get_node_or_null("AbrirD20") as Button
		if b != null:
			b.grab_focus())
	pai.add_child(painel)


func _abrir_entregas() -> void:
	var s := Game.state
	if s == null or not Releases.ativa(s) or Game.pausa_manual():
		return
	var pai := get_parent()
	if pai == null or pai.get_node_or_null("PainelD20") != null or pai.get_node_or_null("PainelEntregas") != null:
		return
	var painel: Control = load("res://ui/painel_entregas.gd").new()
	painel.name = "PainelEntregas"
	painel.connect("fechou", func():
		atualizar()
		var b := _conteudo.get_node_or_null("AbrirEntregas") as Button
		if b != null:
			b.grab_focus())
	pai.add_child(painel)


func _abrir_equipe(tela := "equipe", membro := "") -> void:
	var s := Game.state
	if s == null or not Responsabilidades.ativa() or Game.pausa_manual():
		return
	var pai := get_parent()
	if pai == null:
		return
	for nome in ["PainelD20", "PainelEntregas", "PainelEquipe"]:
		if pai.get_node_or_null(nome) != null:
			return
	var painel: Control = load("res://ui/painel_equipe.gd").new()
	painel.name = "PainelEquipe"
	painel.call("abrir_em", tela, membro)
	painel.connect("fechou", func():
		atualizar()
		var b := _conteudo.get_node_or_null("AbrirEquipe") as Button
		if b != null:
			b.grab_focus())
	pai.add_child(painel)


func _abrir_eventos() -> void:
	var controlador := Game.get_node_or_null("ControladorEventos")
	if controlador != null:
		controlador.call("abrir")


func _bloqueio_d20(estrategia: String, id: String) -> String:
	var s := Game.state
	if s == null:
		return "invalida"
	if id != Piloto.id_tentativa(s.trabalho, s.dia):
		return "contrato_mudou"
	return Piloto.bloqueio(s, s.emprego, s.trabalho, Piloto.montar(s, s.emprego, s.trabalho), estrategia)


func _ready() -> void:
	clip_contents = true
	_conteudo = Control.new()
	_conteudo.name = "Conteudo"
	_conteudo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_conteudo)
	Game.evento.connect(_evento)
	Game.tempo_mudou.connect(_tick)
	atualizar()


func _process(delta: float) -> void:
	if Settings.reduzir_movimento or not visible or not Game.rodando:
		return
	_animacao += delta
	if is_instance_valid(_preview):
		_preview.queue_redraw()


func _evento(nome: String) -> void:
	if nome in ["trabalho_atualizado", "dia_novo"] and visible:
		atualizar.call_deferred()


func _tick(s: GameState) -> void:
	if is_instance_valid(_relogio) and _fase == "quadro":
		_relogio.text = GameClock.formatar_hora(s.minuto)
		if s.trabalho.has(EquipeExpediente.CHAVE) and s.minuto % 15 == 0:
			for t: Dictionary in s.trabalho["sprint"]["tarefas"]:
				if t.has("responsavel"):
					var b := _conteudo.find_child(str(t["codigo"]).replace(".", "_"), true, false) as Button
					if b != null:
						b.text = _texto_card_equipe(t)
	if is_instance_valid(_tempo):
		var d: Dictionary = s.trabalho.get("jornada", {}).get("desafio", {})
		_tempo.text = ("%d min de jogo" % maxi(0, int(d["prazo"]) - s.minuto)) if d.has("prazo") else "Sem cronômetro"
	if visible and s.trabalho.get("jornada", {}).get("desafio", {}).has("prazo"):
		var d: Dictionary = s.trabalho["jornada"]["desafio"]
		if s.minuto >= int(d["prazo"]) and str(s.trabalho["jornada"].get("fase", "")) in ["desafio", "quadro"]:
			_resultado_aberto = true
			agir.emit("tempo_esgotado", 0)


func _caixa(pai: Control, rect: Rect2, cor: Color) -> ColorRect:
	var c := ColorRect.new()
	c.position = rect.position
	c.size = rect.size
	c.color = cor
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(c)
	return c


func _label(pai: Control, texto: String, rect: Rect2, tamanho: int = 16, cor: Color = Paleta.PAPEL) -> Label:
	var l := Label.new()
	l.text = texto
	l.position = rect.position
	l.size = rect.size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	l.size = rect.size
	return l


## B1 body text is 16 px. A one-line label that would cut its text at 16 px uses 14 px.
func _reduzir_se_cortar(l: Label) -> void:
	if _largura_texto(l, l.text) > l.size.x:
		l.add_theme_font_size_override("font_size", 14)


func _largura_texto(l: Label, texto: String) -> float:
	return l.get_theme_font("font").get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x


func _icone(pai: Control, nome: String, pos: Vector2, cor: Color = Paleta.PAPEL) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Tema.icone(nome)
	t.position = pos
	t.size = Vector2(16, 16)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.modulate = cor
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(t)
	return t


func _botao(pai: Control, texto: String, rect: Rect2, callback: Callable, primario := false) -> Button:
	var b := Button.new()
	b.text = texto
	b.position = rect.position
	b.size = rect.size
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Tema.pintar(b, primario, rect.size.y < 42.0)
	b.pressed.connect(callback)
	pai.add_child(b)
	b.size = rect.size
	return b


func atualizar() -> void:
	if not is_inside_tree():
		return
	var painel := get_parent().get_node_or_null("PainelD20") if get_parent() != null else null
	if painel == null and get_parent() != null:
		painel = get_parent().get_node_or_null("PainelEntregas")
	if painel == null and get_parent() != null:
		painel = get_parent().get_node_or_null("PainelEquipe")
	if painel != null:
		painel.call_deferred("_isolar_fundo")
	for c in _conteudo.get_children():
		_conteudo.remove_child(c)
		c.queue_free()
	_tempo = null
	_preview = null
	_relogio = null
	_aviso_energia = null
	var s := Game.state
	var j: Dictionary = s.trabalho.get("jornada", {})
	_fase = str(j.get("fase", ""))
	if _fase == "desafio":
		_resultado_aberto = false
	if _fase not in ["quadro", "desafio"]:
		_chat = false
		_confirmar_voltar = false
	# Teste de fonte A/B (ARQ-68 B1.4): só o quadro; chat, desafio e resultado não.
	_conteudo.theme = UiTheme.tema_fonte_ab() if _fase == "quadro" and not _chat and not _resultado_aberto else null
	_caixa(_conteudo, Rect2(0, 0, size.x, size.y), Paleta.FUNDO_TERMINAL)
	var aviso := str(s.trabalho.get("aviso", ""))
	if _fase == "quadro" and not aviso.is_empty() and aviso != _aviso_zlack:
		_aviso_zlack = aviso
		_aviso_ate_ms = Time.get_ticks_msec() + 4000
		get_tree().create_timer(4.0).timeout.connect(func():
			if is_instance_valid(self) and Time.get_ticks_msec() >= _aviso_ate_ms:
				atualizar())
	if _resultado_aberto:
		_tela_resultado()
		return
	if _chat:
		_chat_view()
	elif _fase == "quadro":
		_quadro()
	elif _fase == "desafio":
		_minigame()


func _cabecalho_base() -> void:
	var cab := _caixa(_conteudo, Rect2(10, 8, 824, 42), Paleta.FUNDO_MENU)
	cab.name = "Cabecalho"
	_caixa(_conteudo, Rect2(10, 49, 824, 1), Paleta.LILAS)


func _medidor_cabecalho(icone: String, nome: String, valor: int, x: float, largura: float, cor: Color) -> void:
	_icone(_conteudo, icone, Vector2(x, 12), cor)
	# Two 21 px rows at 16 px: values on y 8..29, labels on y 29..50.
	_label(_conteudo, str(valor), Rect2(x + 18, 8, 28, 21), 16, Paleta.PAPEL)
	var rotulo := _label(_conteudo, nome, Rect2(x - 2, 29, largura, 21), 16, cor)
	rotulo.name = "Rotulo" + nome
	rotulo.autowrap_mode = TextServer.AUTOWRAP_OFF
	rotulo.tooltip_text = nome
	rotulo.accessibility_name = nome


func _quadro() -> void:
	var s := Game.state
	var j: Dictionary = s.trabalho["jornada"]
	var sprint: Dictionary = s.trabalho["sprint"]
	var numero := int(s.trabalho.get("sprint_numero", 1))
	_cabecalho_base()
	var titulo_sprint := _label(_conteudo, "%s / Sprint %d" % [str(s.emprego.get("empresa", "Expediente")), numero], Rect2(16, 8, 204, 21), 16, Paleta.AMARELO)
	titulo_sprint.clip_text = true
	_reduzir_se_cortar(titulo_sprint)
	var atual_cab := QuadroSprint.feature_atual(sprint)
	# The second row is empty under the date and clock, so the feature name can use it.
	_label(_conteudo, str(atual_cab.get("nome", atual_cab.get("id", "Sem feature"))), Rect2(16, 29, 280, 21), 16, Paleta.CINZA_CLARO).clip_text = true
	# 14 px: "Qua 30/10/24" needs 100 px at 16 px and only 88 fit before the clock (B1 inventory).
	_label(_conteudo, GameClock.formatar_data_compacta(s.dia), Rect2(224, 10, 88, 19), 14, Paleta.PAPEL)
	_icone(_conteudo, "relogio", Vector2(312, 12), Paleta.AMARELO)
	_relogio = _label(_conteudo, GameClock.formatar_hora(s.minuto), Rect2(330, 8, 44, 21), 16, Paleta.AMARELO)
	_relogio.name = "Relogio"
	_relogio.autowrap_mode = TextServer.AUTOWRAP_OFF
	# Each label sits under its own icon; both groups must end before the XP block (x=498).
	_medidor_cabecalho("energia", "Energia", s.energia, 376, 54, Paleta.VERDE)
	_medidor_cabecalho("estresse", "Estresse", s.estresse, 436, 60, Paleta.ROSA)
	var com_cargo := Responsabilidades.ativa()
	if Progressao.ativa(s):
		var largura_xp := 110 if com_cargo else 196
		# With the team button (responsabilidades_v1) one line at 14 px does not fit: the label
		# wraps to the empty second header row and the XP track moves down (ARQ-84 B1.11).
		var nivel := _label(_conteudo, "Nv %d · %d/%d XP" % [Progressao.level(s), Progressao.xp_da_faixa(s), Progressao.xp_da_proxima(s)], Rect2(498, 8, largura_xp + 4 if com_cargo else 198, 34 if com_cargo else 21), 14 if com_cargo else 16, Paleta.AMARELO)
		if com_cargo:
			nivel.clip_text = false
			nivel.add_theme_constant_override("line_spacing", 0)
		else:
			nivel.clip_text = true
		var trilho := _caixa(_conteudo, Rect2(498, 42 if com_cargo else 32, largura_xp, 6 if com_cargo else 8), Paleta.AZUL_NOITE)
		trilho.name = "TrilhoXp"
		var faixa := maxi(1, Progressao.xp_da_proxima(s))
		var w := int(float(largura_xp) * float(Progressao.xp_da_faixa(s)) / float(faixa))
		_caixa(_conteudo, Rect2(498, 42 if com_cargo else 32, clampi(w, 0, largura_xp), 6 if com_cargo else 8), Paleta.AMARELO)
	if com_cargo:
		var equipe := EquipeExpediente.ativa(s)
		var rotulo_eq := Equipe.ui("abrir") if equipe else Equipe.ui("abrir_cargo")
		if equipe:
			var pend := EquipeExpediente.impedimentos(s).size() + EquipeExpediente.revisoes(s).size()
			if pend > 0:
				rotulo_eq += " (%d)" % pend
		var be := _botao(_conteudo, rotulo_eq, Rect2(612, 8, 84, 42), _abrir_equipe.bind("equipe" if equipe else "cargo", ""))
		be.name = "AbrirEquipe"
	var zlack := _botao(_conteudo, "Zlack", Rect2(700, 6, 128, 44), func():
		_chat = not _chat
		atualizar())
	zlack.name = "Zlack"
	zlack.icon = Tema.icone("zlack")
	# Métricas oficiais: planejado + retrabalho = esforço; concluído/esforço; restante.
	_caixa(_conteudo, Rect2(10, 54, 824, 32), Paleta.FUNDO_MENU)
	var dia_sprint := mini(int(sprint.get("decorridos", 0)) + 1, int(sprint.get("dias", QuadroSprint.DIAS_SPRINT)))
	var dias := int(sprint.get("dias", QuadroSprint.DIAS_SPRINT))
	var atual := QuadroSprint.feature_atual(sprint)
	var prazo := GameClock.formatar_data_compacta(int(atual.get("prazo_dia", s.dia))) if not atual.is_empty() else "—"
	var ind := QuadroSprint.indicadores(sprint)
	var esforco := int(ind["esforco"])
	var texto_ind := "Planejado %d pts · Retrabalho +%d · Concluído %d/%d · Restante %d pts · Dia %d/%d · prazo %s" % [
		int(ind["planejados"]), int(ind["retrabalho"]), int(ind["concluidos"]), esforco, int(ind["restantes"]), dia_sprint, dias, prazo]
	var li := _label(_conteudo, texto_ind, Rect2(16, 54, 808, 18), 16, Paleta.CINZA_CLARO)
	li.name = "Indicadores"
	li.clip_text = true
	if QuadroSprint.corrida(sprint):
		var plano: Dictionary = sprint.get("planejamento", {})
		li.text += " · Sprint até %s" % GameClock.formatar_data_compacta(int(sprint["fim_dia"]))
		li.mouse_filter = Control.MOUSE_FILTER_PASS
		li.tooltip_text = "Sprint de %s a %s: 5 dias corridos.\n%d dia(s) de trabalho e %d de descanso.\nCapacidade: %d pontos de complexidade. %d h %02d min disponíveis, já descontadas reuniões, almoço e reserva para release.\nCada atividade é um bloco de 90 min." % [
			GameClock.formatar_data_compacta(int(sprint["inicio_dia"])), GameClock.formatar_data_compacta(int(sprint["fim_dia"])),
			int(plano.get("dias_trabalho", 0)), int(plano.get("dias_livres", 0)), int(sprint.get("capacidade", 0)),
			int(int(plano.get("minutos_disponiveis", 0)) / 60.0), int(plano.get("minutos_disponiveis", 0)) % 60]
		if s.dia < int(sprint["inicio_dia"]):
			li.text = texto_ind.replace("Dia %d/%d" % [dia_sprint, dias], "Começa %s" % GameClock.formatar_data_compacta(int(sprint["inicio_dia"])))
		elif _largura_texto(li, li.text) > li.size.x:
			var data_fim := Calendario.data(int(sprint["fim_dia"]))
			li.text = texto_ind + " · fim %02d/%02d" % [int(data_fim["dia"]), int(data_fim["mes"])]
			if _largura_texto(li, li.text) > li.size.x:
				li.text = texto_ind
	li.autowrap_mode = TextServer.AUTOWRAP_OFF
	_caixa(_conteudo, Rect2(16, 72, 400, 8), Paleta.AZUL_NOITE)
	var progresso := 0.0 if esforco == 0 else float(ind["progresso"])
	var barra := _caixa(_conteudo, Rect2(16, 72, int(400.0 * progresso), 8), Paleta.VERDE)
	barra.name = "BarraProgresso"
	var caixa_daily := _caixa(_conteudo, Rect2(10, 90, 824, 22), Paleta.FUNDO_MENU)
	var texto_daily := AgendaTrabalho.descricao(s).split("\n")[0]
	if AgendaTrabalho.bloqueia_bloco(s):
		texto_daily = "Daily primeiro; tickets depois.  " + texto_daily
	# ARQ-84 B1.11: the daily line wraps instead of being cut; the band grows when it needs two lines.
	var daily := _label(_conteudo, texto_daily, Rect2(16, 90, 560, 22), 16, Paleta.PAPEL)
	daily.name = "Daily"
	daily.clip_text = false
	daily.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var com_entregas := Releases.ativa(s)
	var com_d20 := Piloto.habilitado() or com_entregas
	var rect_daily := Rect2(430, 75, 198, 44) if com_d20 else Rect2(640, 88, 188, 44)
	if Piloto.habilitado():
		daily.size.x = 408
		var id_d20 := Piloto.id_tentativa(s.trabalho, s.dia)
		var feita := not Motor.tentativa(s, id_d20).is_empty()
		var d20 := _botao(_conteudo, Motor.texto("ver_resultado" if feita else "abrir"), Rect2(636, 75, 192, 44), _abrir_d20)
		d20.name = "AbrirD20"
	if com_entregas:
		var entregas := _botao(_conteudo, str(Releases.dados()["textos"]["abrir"]), Rect2(636, 75, 192, 44), _abrir_entregas)
		entregas.name = "AbrirEntregas"
		if Piloto.habilitado():
			daily.size.x = 270
			rect_daily = Rect2(290, 75, 170, 44)
			var piloto := _conteudo.get_node("AbrirD20") as Button
			piloto.position.x = 466
			piloto.size.x = 164
	if EventosDinamicos.ativa(s):
		var abertos := 0
		var dados_ev := EventosDinamicos.estado(s)
		for id_ev in dados_ev.get("ordem", []):
			var ev: Dictionary = dados_ev["eventos"][id_ev]
			if EventosDinamicos.aberto(ev) and str(ev["canal"]) != "daily":
				abertos += 1
		var rotulo := "Eventos (%d)" % abertos if abertos > 0 else "Eventos"
		var entregas_b := _conteudo.get_node("AbrirEntregas") as Button
		entregas_b.position.x = 658
		entregas_b.size.x = 170
		var eventos_b := _botao(_conteudo, rotulo, Rect2(550, 75, 100, 44), _abrir_eventos)
		eventos_b.name = "AbrirEventos"
		eventos_b.tooltip_text = "Eventos e incidentes"
		daily.size.x = 270
		rect_daily = Rect2(290, 75, 252, 44)
		if Piloto.habilitado():
			# Four controls on one row only fit with the 14 px floor.
			var piloto_b := _conteudo.get_node("AbrirD20") as Button
			for botao: Button in [piloto_b, eventos_b, entregas_b]:
				botao.add_theme_font_size_override("font_size", 14)
			entregas_b.position.x = 668
			entregas_b.size.x = 160
			eventos_b.position.x = 574
			eventos_b.size.x = 88
			piloto_b.position.x = 418
			piloto_b.size.x = 150
			rect_daily = Rect2(290, 75, 120, 44)
	# The daily line narrows when the row has buttons; check after its final width is set.
	_reduzir_se_cortar(daily)
	# Two lines at 14 px need ~16 px more than the one-line band; the columns move down with it.
	var extra_daily := 0.0
	if _largura_texto(daily, daily.text) > daily.size.x:
		extra_daily = 16.0
		caixa_daily.size.y += extra_daily
		daily.size.y += extra_daily
	if AgendaTrabalho.pode_entrar(s) and EnergiaAtividade.ativa():
		var sem_energia := Trabalho.motivo_energia_daily(s)
		if sem_energia.is_empty():
			var entrar := _botao(_conteudo, EnergiaAtividade.rotulo(EnergiaAtividade.texto("entrar_daily"), Trabalho.custo_daily(s)), rect_daily, func(): agir.emit("entrar_daily", 0))
			entrar.name = "EntrarDaily"
		else:
			var sair := _botao(_conteudo, EnergiaAtividade.texto("daily_sair"), rect_daily, func(): agir.emit("daily_sem_energia", 0))
			sair.name = "DailySemEnergia"
			sair.tooltip_text = sem_energia
			_explicar_no_foco(sair, EnergiaAtividade.texto("entrar_daily"), sem_energia)
	elif AgendaTrabalho.pode_entrar(s):
		_botao(_conteudo, "Entrar na daily", rect_daily, func(): agir.emit("entrar_daily", 0))
	elif j.get("agenda_daily", {}).get("status", "") in ["agendada", "adiada"]:
		_botao(_conteudo, "Aguardar chamada", rect_daily, func(): agir.emit("esperar_daily", 0))
	var y_col := (123.0 if com_d20 else 116.0) + extra_daily
	var aviso_visivel := not _aviso_zlack.is_empty() and Time.get_ticks_msec() < _aviso_ate_ms
	var falta_energia := EnergiaAtividade.ativa() and _falta_energia_no_quadro(s)
	if falta_energia and _eh_motivo_energia(_aviso_zlack):
		aviso_visivel = false
	if aviso_visivel:
		var aviso_l := _label(_conteudo, "# Zlack · " + _aviso_zlack, Rect2(16, (120 if com_d20 else 112) + extra_daily, 812, 18), 16, Paleta.VERDE)
		aviso_l.name = "ZlackAviso"
		aviso_l.clip_text = true
		aviso_l.autowrap_mode = TextServer.AUTOWRAP_OFF
		y_col = (139.0 if com_d20 else 130.0) + extra_daily
	var bloqueado := AgendaTrabalho.bloqueia_bloco(s) or s.energia < 10 or s.minuto > JornadaFlexivel.limite_acoes(s) - 90
	var motivo := ""
	if AgendaTrabalho.bloqueia_bloco(s):
		motivo = "Daily primeiro; tickets depois."
	elif s.energia < 10:
		motivo = "Energia baixa: faça uma pausa ou almoce."
	elif s.minuto > JornadaFlexivel.limite_acoes(s) - 90:
		motivo = "Sem tempo para outro bloco de 90 min."
	if EnergiaAtividade.ativa():
		bloqueado = AgendaTrabalho.bloqueia_bloco(s) or s.minuto > JornadaFlexivel.limite_acoes(s) - 90
		motivo = ""
		if AgendaTrabalho.bloqueia_bloco(s):
			motivo = "Daily primeiro; tickets depois."
		elif bloqueado:
			motivo = "Sem tempo para outro bloco de 90 min."
	if falta_energia:
		var y_energia := y_col - 3.0
		_caixa(_conteudo, Rect2(10, y_energia, 824, 18), Paleta.FUNDO_MENU)
		var cadeado := _icone(_conteudo, "cadeado", Vector2(14, y_energia + 1), Paleta.ROSA)
		cadeado.name = "CadeadoAviso"
		_aviso_energia_base = EnergiaAtividade.texto("aviso_energia", {"energia": s.energia})
		_aviso_energia = _label(_conteudo, _aviso_energia_base, Rect2(34, y_energia, 796, 18), 16, Paleta.ROSA)
		_aviso_energia.name = "AvisoEnergia"
		_aviso_energia.clip_text = true
		_aviso_energia.autowrap_mode = TextServer.AUTOWRAP_OFF
		_aviso_energia.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		y_col = y_energia + 21.0
	var contextual := ContinuidadeExpediente.acao_contextual(s)
	var h_rodape := 44.0
	var y_acao := 338.0
	var h_col := y_acao - y_col - 6.0
	var xs := [10.0, 288.0, 564.0]
	var ws := [270.0, 268.0, 270.0]
	var cores := [Paleta.AZUL_FOCO, Paleta.AMARELO, Paleta.VERDE]
	var nomes := ["A fazer", "Em andamento", "Concluído"]
	var vazios := ["Nada para puxar.", "Nenhuma atividade em andamento", "Nada concluído ainda."]
	for col in 3:
		var x: float = xs[col]
		var w: float = ws[col]
		_caixa(_conteudo, Rect2(x, y_col, w, h_col), Paleta.LILAS)
		_caixa(_conteudo, Rect2(x + 1, y_col + 1, w - 2, h_col - 2), Paleta.FUNDO_MENU)
		_label(_conteudo, "%s · %d pts" % [nomes[col], QuadroSprint.soma_coluna(sprint, col)], Rect2(x + 8, y_col + 2, w - 16, 20), 16, cores[col])
		var scroll := ScrollContainer.new()
		scroll.name = "Coluna%d" % col
		scroll.position = Vector2(x + 4, y_col + 24)
		scroll.size = Vector2(w - 8, h_col - 28)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.clip_contents = true
		if EnergiaAtividade.ativa():
			scroll.follow_focus = true
		_conteudo.add_child(scroll)
		var lista := VBoxContainer.new()
		lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lista.add_theme_constant_override("separation", 5)
		scroll.add_child(lista)
		var quantidade := 0
		for t in sprint["tarefas"]:
			if QuadroSprint.coluna(t) != col:
				continue
			if com_entregas and QuadroSprint.eh_deploy(t):
				continue
			quantidade += 1
			lista.add_child(_card(t, col, bloqueado, motivo, str(t.get("feature", "")) == str(atual.get("id", "-"))))
		if col == 0 and not contextual.is_empty():
			_contextual(lista, contextual)
			continue
		if quantidade == 0:
			var vazio := Label.new()
			vazio.text = vazios[col]
			vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vazio.add_theme_font_size_override("font_size", 16)
			vazio.add_theme_color_override("font_color", Paleta.CINZA_CLARO)
			lista.add_child(vazio)
	_rodape_quadro(j, y_acao, h_rodape)


func _rodape_quadro(j: Dictionary, y_acao: float, h_rodape: float) -> void:
	_caixa(_conteudo, Rect2(10, y_acao, 824, h_rodape), Paleta.FUNDO_MENU)
	var larguras := [126, 110, 156, 92, 102, 98, 92]
	var textos := ["Pausa 15 min", "Almoço 1h", "Cumprir restante", "Casa", "Celular", "Pausar", "Menu"]
	var nomes := ["Pausa", "Almoco", "Cumprir", "Casa", "Celular", "Pausar", "Menu"]
	var icones := ["pausa", "relogio", "check", "casa", "celular", "pausa", "menu"]
	var x := 10.0
	for i in 7:
		var b := _botao(_conteudo, textos[i], Rect2(x, y_acao, larguras[i], h_rodape), _acao_rodape.bind(i))
		b.name = nomes[i]
		b.icon = Tema.icone(icones[i])
		b.expand_icon = false
		if i == 0:
			b.disabled = int(j.get("pausas", 0)) >= 2
			b.tooltip_text = "Pausa de 15 min. Restam %d." % maxi(0, 2 - int(j.get("pausas", 0)))
		elif i == 1:
			b.disabled = bool(j.get("almoco", false))
			b.tooltip_text = "Almoço de 1h, uma vez por dia."
		elif i == 2 and EnergiaAtividade.ativa():
			var custo := Trabalho.custo_cumprir_restante(Game.state)
			if custo > 0:
				b.text = "%s\n%s" % [EnergiaAtividade.texto("cumprir"), EnergiaAtividade.texto("custo", {"custo": custo})]
				b.add_theme_font_size_override("font_size", 14)
		elif i == 3:
			b.disabled = not Trabalho.pode_dormir(Game.state)
			b.tooltip_text = "Voltar à casa" if not b.disabled else "Ainda não dá para ir para casa."
		x += float(larguras[i]) + 8.0


func _acao_rodape(i: int) -> void:
	match i:
		0:
			agir.emit("pausa", 0)
		1:
			agir.emit("almoco", 0)
		2:
			agir.emit("cumprir", 0)
		3:
			navegar.emit("casa")
		4:
			navegar.emit("celular")
		5:
			navegar.emit("pausar")
		6:
			navegar.emit("menu")


func _linha_equipe(t: Dictionary) -> String:
	var s := Game.state
	var f := QuadroSprint.feature(s.trabalho["sprint"], str(t.get("feature", "")))
	var prazo := GameClock.formatar_data_compacta(int(f.get("prazo_dia", s.trabalho["sprint"].get("fim_dia", s.dia))))
	return "%s · %s · %s" % [EquipeExpediente.responsavel(s, t), EquipeExpediente.situacao_card(s, t), prazo]


func _texto_card_equipe(t: Dictionary) -> String:
	var tipo := "bug" if str(t.get("tipo", "")) == "bug" else "atividade"
	var r := "%s\n%s · %d pts · %s" % [str(t.get("titulo", "")), str(t.get("codigo", "")), int(t.get("pontos", 1)), tipo]
	if int(t.get("bugs", 0)) > 0:
		r += " · %d bugs" % int(t["bugs"])
	return r + "\n" + _linha_equipe(t)


func _card(t: Dictionary, col: int, bloqueado: bool, motivo: String, destaque: bool) -> Button:
	var com_equipe := EquipeExpediente.ativa(Game.state)
	if com_equipe and t.has("responsavel") and col != 2:
		var be := Button.new()
		be.name = str(t["codigo"]).replace(".", "_")
		be.text = _texto_card_equipe(t)
		var alerta := t.has("impedimento") or t.has("revisao_pendente")
		Tema.pintar_card(be, Paleta.ROSA if alerta else Paleta.AZUL_FOCO, Paleta.PAPEL, false)
		be.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		be.tooltip_text = EquipeExpediente.motivo_card(Game.state, t)
		var tela := "impedimentos" if t.has("impedimento") else ("revisoes" if t.has("revisao_pendente") else "perfil")
		be.pressed.connect(_abrir_equipe.bind(tela, str(t["responsavel"])))
		return be
	var custo := 0
	var motivo_energia := ""
	if col != 2 and EnergiaAtividade.ativa():
		custo = EnergiaAtividade.custo_card(Game.state, t)
		motivo_energia = ContinuidadeExpediente.motivo_card(Game.state, t)
		if not motivo_energia.is_empty():
			bloqueado = true
			if motivo.is_empty():
				motivo = motivo_energia
	var bug := str(t.get("tipo", "atividade")) == "bug"
	var etapa := str(t.get("etapa", "a_fazer"))
	var estado := "Concluído" if col == 2 else ("Bloqueado" if bloqueado else ("Continuar" if etapa == "andamento" else "Iniciar"))
	var deploy := QuadroSprint.eh_deploy(t)
	var tipo := "bug" if bug else ("deploy" if deploy else "atividade")
	var codigo := str(t.get("codigo", "T-%02d" % (int(t["id"]) + 1)))
	var titulo := str(t.get("titulo", ""))
	var b := Button.new()
	b.name = codigo.replace(".", "_")
	if deploy:
		# Sem pontos: o deploy fecha a sprint, não entra no esforço.
		b.text = "%s\n%s · %s · %s" % [titulo, codigo, tipo, estado]
	else:
		b.text = "%s\n%s · %d pts · %s · %s" % [titulo, codigo, int(t.get("pontos", 1)), tipo, estado]
	if int(t.get("bugs", 0)) > 0 and not bug:
		b.text += " · %d bug%s" % [int(t["bugs"]), "" if int(t["bugs"]) == 1 else "s"]
	var sem_energia := not motivo_energia.is_empty() and ContinuidadeExpediente.dependencia_pendente(Game.state, t).is_empty()
	if custo > 0:
		b.text += "\n" + EnergiaAtividade.texto("custo", {"custo": custo})
		if not motivo_energia.is_empty() and not sem_energia:
			b.text += " · " + motivo_energia
	if com_equipe and not deploy:
		b.text += "\n" + _linha_equipe(t)
	var faixa: Color = Paleta.VERMELHO if bug else (Paleta.AMARELO if (destaque or deploy) and col != 2 else Paleta.LILAS)
	var texto: Color = Paleta.ROSA if bug else (Paleta.AMARELO if (destaque or deploy) and col != 2 else Paleta.PAPEL)
	if col == 2:
		faixa = Paleta.VERDE.darkened(0.3)
		texto = Paleta.VERDE
	Tema.pintar_card(b, faixa, texto, col == 2)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = col == 2 or bloqueado
	var estimativa: String = str(QuadroSprint.ESTIMATIVA.get(int(t.get("pontos", 1)), "?"))
	b.tooltip_text = motivo if b.disabled and col != 2 and not motivo.is_empty() else ("Complexidade: %d pts. Estimativa de planejamento: %s. Execução: um bloco de 90 min com um desafio." % [int(t.get("pontos", 1)), estimativa])
	if sem_energia:
		_bloquear_energia(b, codigo, motivo_energia)
	if col != 2:
		b.pressed.connect(func(): agir.emit("tarefa", int(t["id"])))
	return b


func _eh_motivo_energia(texto: String) -> bool:
	if texto.is_empty():
		return false
	for chave in ["esgotado", "insuficiente"]:
		var prefixo := str(EnergiaAtividade.dados()["textos"][chave]).get_slice("{", 0)
		if texto.begins_with(prefixo):
			return true
	return false


func _falta_energia_no_quadro(s: GameState) -> bool:
	if AgendaTrabalho.pode_entrar(s) and not Trabalho.motivo_energia_daily(s).is_empty():
		return true
	for t: Dictionary in s.trabalho["sprint"]["tarefas"]:
		if QuadroSprint.coluna(t) == 2 or (Releases.ativa(s) and QuadroSprint.eh_deploy(t)):
			continue
		if _eh_motivo_energia(ContinuidadeExpediente.motivo_card(s, t)):
			return true
	var a := ContinuidadeExpediente.refinamento_disponivel(s)
	return not a.is_empty() and _eh_motivo_energia(str(a.get("motivo", "")))


func _bloquear_energia(b: Button, atividade: String, motivo: String) -> void:
	var cadeado := _icone(b, "cadeado", Vector2.ZERO, Paleta.ROSA)
	cadeado.name = "Cadeado"
	cadeado.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	cadeado.offset_left = -22
	cadeado.offset_right = -6
	cadeado.offset_top = 5
	cadeado.offset_bottom = 21
	var estilo := b.get_theme_stylebox("disabled").duplicate() as StyleBox
	estilo.content_margin_right = 26
	b.add_theme_stylebox_override("disabled", estilo)
	b.tooltip_text = motivo
	b.set_meta("sem_energia", true)
	_explicar_no_foco(b, atividade, motivo)


## Teclado e toque: o foco ou o toque explicam o bloqueio na mensagem única do quadro.
func _explicar_no_foco(b: Button, atividade: String, motivo: String) -> void:
	b.focus_mode = Control.FOCUS_ALL
	var detalhe := EnergiaAtividade.texto("foco_energia", {"atividade": atividade, "motivo": motivo})
	b.focus_entered.connect(func():
		if is_instance_valid(_aviso_energia):
			_aviso_energia.text = detalhe)
	b.focus_exited.connect(func():
		if is_instance_valid(_aviso_energia):
			_aviso_energia.text = _aviso_energia_base)
	b.gui_input.connect(func(evento: InputEvent):
		var toque := evento is InputEventScreenTouch and (evento as InputEventScreenTouch).pressed
		var clique := evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed \
			and (evento as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
		if (toque or clique) and b.disabled:
			b.grab_focus())


func _contextual(lista: VBoxContainer, a: Dictionary) -> void:
	var desc := Label.new()
	desc.name = "DescricaoContextual"
	desc.text = str(a["descricao"])
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", Paleta.PAPEL)
	lista.add_child(desc)
	if str(a["tipo"]) == "aguardar":
		return
	_botao_contextual(lista, a, "AcaoContextual", true)
	if a.has("alternativa"):
		_botao_contextual(lista, a["alternativa"], "AcaoAlternativa", false)


func _botao_contextual(lista: VBoxContainer, a: Dictionary, nome: String, primario: bool) -> void:
	var b := Button.new()
	b.name = nome
	b.text = str(a["rotulo"])
	if int(a.get("custo", 0)) > 0:
		b.text += "\n" + EnergiaAtividade.texto("custo", {"custo": int(a["custo"])})
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0, 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Tema.pintar(b, primario, false)
	var motivo := str(a.get("motivo", ""))
	b.disabled = not motivo.is_empty()
	b.tooltip_text = motivo
	b.pressed.connect(_executar_contextual.bind(a))
	lista.add_child(b)
	if EnergiaAtividade.ativa() and _eh_motivo_energia(motivo):
		_bloquear_energia(b, str(a["rotulo"]), motivo)
	elif not motivo.is_empty():
		var l := Label.new()
		l.name = "Motivo" + nome
		l.text = motivo
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", Paleta.ROSA)
		lista.add_child(l)


func _executar_contextual(a: Dictionary) -> void:
	match str(a["tipo"]):
		"preparar_deploy":
			if bool(a.get("abrir_ciclo", false)):
				var e := Releases.estado_entrega(Game.state)
				Game.executar_entrega("ciclo", {"release_id": str(Releases.atual(Game.state).get("id", ""))}, int(e.get("revisao", 0)))
			_abrir_entregas()
		"continuar_recuperacao":
			_abrir_entregas()
		"investigar_incidente":
			var controlador := Game.get_node_or_null("ControladorEventos")
			if controlador != null:
				var painel: Control = controlador.call("abrir")
				if painel != null:
					painel.call("_abrir_evento", str(a["evento"]))
		"iniciar_refinamento":
			var jornada := Game.get_node_or_null("ControladorJornada")
			if jornada != null and not Game.pausa_manual():
				jornada.call("abrir_refinamento", atualizar)


func _chat_view() -> void:
	var s := Game.state
	_cabecalho_base()
	_label(_conteudo, "# Zlack · sala do time", Rect2(16, 14, 500, 28), 18, Paleta.AMARELO)
	_botao(_conteudo, "Voltar", Rect2(700, 6, 128, 44), func():
		_chat = false
		atualizar())
	var chefe := Catalogo.chefe(str(s.emprego.get("chefe", "")))
	_label(_conteudo, "# geral · a família que marca reunião", Rect2(16, 64, 800, 28), 18, Paleta.AZUL_FOCO)
	_label(_conteudo, "%s: Bom dia! O verde do status entrega sprint?" % chefe["nome"], Rect2(16, 100, 800, 36), 16)
	_label(_conteudo, "%s: %s" % [Trabalho.colega(s)["nome"], Trabalho.colega(s)["fala"]], Rect2(16, 140, 800, 36), 16)
	_label(_conteudo, "Agenda: " + AgendaTrabalho.descricao(s), Rect2(16, 184, 800, 36), 16, Paleta.AMARELO)
	_label(_conteudo, str(s.trabalho.get("aviso", "Nenhuma cobrança nova. Aproveite.")), Rect2(16, 228, 800, 48), 16, Paleta.VERDE)


func _minigame() -> void:
	var s := Game.state
	var d: Dictionary = s.trabalho["jornada"]["desafio"]
	var card: Dictionary = {}
	var tarefas: Array = s.trabalho.get("sprint", {}).get("tarefas", [])
	var id_card := int(d.get("tarefa", -1))
	if id_card >= 0 and id_card < tarefas.size():
		card = tarefas[id_card]
	_cabecalho_base()
	var margem_titulo := 54.0
	var janela := Control.new()
	janela.name = "Avatar"
	janela.position = Vector2(12, 8)
	janela.size = Vector2(40, 40)
	janela.clip_contents = true
	janela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_conteudo.add_child(janela)
	var figura := FiguraPersonagem.new()
	figura.definir(s.personagem)
	figura.definir_base(Expressoes.do_jogador(s))
	figura.position = figura.posicao_do_rosto(janela.size)
	janela.add_child(figura)
	_label(_conteudo, "EDITOR DE GAMBIARRA", Rect2(margem_titulo, 10, 220, 22), 16, Paleta.AMARELO)
	var stack := str(d.get("stack", DesafiosTrabalho.stack(s)))
	var codigo := str(card.get("codigo", "T"))
	var pts := int(card.get("pontos", 1))
	_label(_conteudo, "%s · %s · %d pt" % [codigo, stack, pts], Rect2(margem_titulo, 28, 280, 18), 16, Paleta.CINZA_CLARO).clip_text = true
	_icone(_conteudo, "relogio", Vector2(500, 20), Paleta.AMARELO)
	_tempo = _label(_conteudo, "%d min de jogo" % maxi(0, int(d.get("prazo", s.minuto)) - s.minuto), Rect2(520, 16, 160, 24), 16, Paleta.AMARELO)
	_tempo.name = "Tempo"
	_tick(s)
	var zlack := _botao(_conteudo, "Zlack", Rect2(700, 6, 128, 44), func():
		_chat = not _chat
		atualizar())
	zlack.name = "Zlack"
	zlack.icon = Tema.icone("zlack")
	_caixa(_conteudo, Rect2(10, 54, 824, 34), Paleta.AZUL_NOITE)
	var briefing := _label(_conteudo, str(d.get("titulo", card.get("titulo", ""))) + " · " + str(d["pergunta"]), Rect2(16, 54, 812, 34), 16, Paleta.PAPEL)
	briefing.name = "Briefing"
	briefing.clip_text = false
	_evidencia(d, card)
	_respostas(d)
	_rodape_editor(s, d)
	if _confirmar_voltar:
		_modal_voltar()


func _evidencia(d: Dictionary, card: Dictionary) -> void:
	_caixa(_conteudo, Rect2(10, 92, 360, 240), Paleta.LILAS)
	_caixa(_conteudo, Rect2(11, 93, 358, 238), Paleta.FUNDO_MENU)
	var codigo_btn := _botao(_conteudo, "Código", Rect2(16, 96, 100, 44), func():
		_aba_evidencia = "codigo"
		atualizar())
	codigo_btn.icon = Tema.icone("codigo")
	var logs_btn := _botao(_conteudo, "Logs", Rect2(120, 96, 90, 44), func():
		_aba_evidencia = "logs"
		atualizar())
	logs_btn.icon = Tema.icone("logs")
	var tipo := str(d.get("tipo", "codigo"))
	if tipo in ["cor", "login", "dashboard", "pipeline"]:
		_preview = Control.new()
		_preview.name = "Preview"
		_preview.position = Vector2(18, 144)
		_preview.size = Vector2(344, 180)
		_preview.draw.connect(_desenhar_preview.bind(_preview))
		_conteudo.add_child(_preview)
		return
	var scroll := ScrollContainer.new()
	scroll.name = "Evidencia"
	scroll.position = Vector2(16, 144)
	scroll.size = Vector2(348, 180)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_conteudo.add_child(scroll)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(lista)
	var linhas := _linhas_evidencia(d, card)
	for i in linhas.size():
		var linha := Label.new()
		linha.text = "%2d  %s" % [i + 1, linhas[i]]
		linha.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		linha.add_theme_font_size_override("font_size", 14)
		linha.add_theme_color_override("font_color", Paleta.AZUL_FOCO if _aba_evidencia == "logs" else Paleta.PAPEL)
		lista.add_child(linha)


func _linhas_evidencia(d: Dictionary, card: Dictionary) -> PackedStringArray:
	var saida := PackedStringArray()
	if _aba_evidencia == "logs":
		saida.append("ticket %s aberto" % str(card.get("codigo", d.get("tarefa", ""))))
		if d.has("item"):
			saida.append("catalogo %s" % str(d["item"]))
		saida.append(str(d.get("titulo", card.get("titulo", "atividade"))))
		saida.append(str(d.get("pergunta", "")))
		saida.append("stack %s · nível %s" % [str(d.get("stack", "")), str(d.get("nivel", ""))])
		saida.append("prazo %d min de jogo" % maxi(0, int(d.get("prazo", 0)) - Game.state.minuto))
		return saida
	saida.append("// %s · %s" % [str(card.get("codigo", "")), str(d.get("stack", ""))])
	if d.has("item"):
		saida.append("caso: %s" % str(d["item"]))
	saida.append("titulo: %s" % str(d.get("titulo", card.get("titulo", ""))))
	saida.append("pedido: %s" % str(d.get("pergunta", "")))
	saida.append("tipo: %s" % str(d.get("tipo", "codigo")))
	return saida


func _respostas(d: Dictionary) -> void:
	_caixa(_conteudo, Rect2(378, 92, 456, 240), Paleta.LILAS)
	_caixa(_conteudo, Rect2(379, 93, 454, 238), Paleta.FUNDO_MENU)
	var pergunta := _label(_conteudo, str(d["pergunta"]), Rect2(386, 96, 440, 40), 16, Paleta.AMARELO)
	pergunta.name = "Pergunta"
	pergunta.clip_text = false
	var scroll := ScrollContainer.new()
	scroll.name = "Respostas"
	scroll.position = Vector2(386, 138)
	scroll.size = Vector2(440, 186)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_conteudo.add_child(scroll)
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 5)
	scroll.add_child(lista)
	for i in d["opcoes"].size():
		var bloqueada: bool = d.get("eliminadas", []).has(i)
		var selecionada: bool = int(d.get("selecao", -1)) == i
		var b := Button.new()
		b.name = "Opcao%d" % i
		b.text = str(d["opcoes"][i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Tema.pintar_opcao(b, selecionada, bloqueada)
		b.disabled = bloqueada or _executando
		var indice: int = i
		b.pressed.connect(func():
			if _executando:
				return
			agir.emit("selecionar", indice))
		lista.add_child(b)


func _rodape_editor(s: GameState, d: Dictionary) -> void:
	_caixa(_conteudo, Rect2(10, 338, 824, 44), Paleta.FUNDO_MENU)
	var nivel := DesafiosTrabalho.nivel(s, d)
	var skill := _label(_conteudo, "Skill %d/5" % nivel, Rect2(16, 348, 80, 24), 16, Paleta.VERDE)
	skill.name = "Skill"
	var nomes := ["N1 Dica", "N2 +tempo", "N3 −bug", "N5 Claudete"]
	var icones := ["dica", "mais_tempo", "cadeado", "cadeado"]
	var precisa := [1, 2, 3, 5]
	for i in 4:
		var b := _botao(_conteudo, nomes[i], Rect2(100 + i * 92, 338, 88, 44), func(): agir.emit("poder", i))
		b.name = "Poder%d" % i
		b.icon = Tema.icone(icones[i])
		var usado: bool = d.get("poderes", []).has(i)
		var bloqueado: bool = not d.has("poderes") or nivel < precisa[i] or usado or (i == 3 and str(d.get("stack", "")) != "dados")
		b.disabled = bloqueado or _executando
		var motivo := "Nível %d%s. Uso único por desafio." % [precisa[i], " em Dados e IA" if i == 3 else " na especialidade"]
		if nivel < precisa[i]:
			motivo = "Bloqueado: skill %d/5, precisa de N%d." % [nivel, precisa[i]]
		elif i == 3 and str(d.get("stack", "")) != "dados":
			motivo = "Claudete só entra em Dados e IA."
		elif usado:
			motivo = "Este poder já foi usado neste desafio."
		b.tooltip_text = motivo
	var voltar := _botao(_conteudo, "Voltar", Rect2(560, 338, 100, 44), func():
		_confirmar_voltar = true
		atualizar())
	voltar.name = "Voltar"
	voltar.icon = Tema.icone("voltar")
	var executar_txt := "Adicionar etapa ▶" if str(d.get("tipo", "")) == "pipeline" and int(d.get("passo", 0)) < 2 else "Executar ▶"
	var executar := _botao(_conteudo, executar_txt, Rect2(666, 338, 162, 44), func(): _executar(d), true)
	executar.name = "Executar"
	executar.icon = Tema.icone("executar")
	executar.disabled = int(d.get("selecao", -1)) < 0 or _executando or _confirmar_voltar
	if EnergiaAtividade.ativa():
		var card: Dictionary = s.trabalho["sprint"]["tarefas"][int(d["tarefa"])]
		var custo := EnergiaAtividade.custo_etapa(s, card, d)
		var motivo := EnergiaAtividade.motivo(s, custo)
		var n := EnergiaAtividade.etapas(d)
		var linha := EnergiaAtividade.texto("custo", {"custo": custo})
		if n > 1:
			linha = EnergiaAtividade.texto("etapa", {"etapa": int(d.get("passo", 0)) + 1, "total": n, "custo": custo})
		executar.text = executar_txt + "\n" + EnergiaAtividade.texto("custo", {"custo": custo})
		executar.add_theme_font_size_override("font_size", 14)
		var aviso := _label(_conteudo, linha, Rect2(290, 12, 204, 34), 16, Paleta.VERDE)
		aviso.name = "CustoEnergia"
		aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if not motivo.is_empty():
			executar.disabled = true
			executar.tooltip_text = motivo
			(_conteudo.get_node("Poder3") as Button).disabled = true
			aviso.text = EnergiaAtividade.texto("editor_bloqueado", {"custo": maxi(custo, int(EnergiaAtividade.cfg()["bloqueio_ate"]) + 1), "energia": s.energia})
			aviso.tooltip_text = motivo
			aviso.add_theme_color_override("font_color", Paleta.ROSA)
			aviso.add_theme_font_size_override("font_size", 14)


func _modal_voltar() -> void:
	var fundo := ColorRect.new()
	fundo.name = "ModalVoltar"
	fundo.position = Vector2.ZERO
	fundo.size = size
	fundo.color = Color(Paleta.FUNDO_TERMINAL, 0.72)
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	_conteudo.add_child(fundo)
	_caixa(_conteudo, Rect2(172, 120, 500, 150), Paleta.FUNDO_MENU)
	var aberto: Dictionary = Game.state.trabalho.get("jornada", {}).get("desafio", {})
	if EnergiaAtividade.ativa() and not EnergiaAtividade.executou(aberto) and int(aberto.get("passo", 0)) == 0:
		_label(_conteudo, EnergiaAtividade.texto("cancelar_aviso"), Rect2(188, 132, 468, 56), 16, Paleta.PAPEL)
		_botao(_conteudo, EnergiaAtividade.texto("ficar_editor"), Rect2(180, 210, 150, 42), func():
			_confirmar_voltar = false
			atualizar())
		var cancelar := _botao(_conteudo, EnergiaAtividade.texto("cancelar"), Rect2(336, 210, 170, 42), func():
			_confirmar_voltar = false
			agir.emit("cancelar_desafio", 0))
		cancelar.name = "CancelarDesafio"
		_botao(_conteudo, EnergiaAtividade.texto("voltar_quadro"), Rect2(512, 210, 152, 42), func():
			_confirmar_voltar = false
			agir.emit("voltar_desafio", 0), true)
		return
	_label(_conteudo, "O ticket continua em andamento. O tempo do desafio segue. Nada é executado ao voltar.", Rect2(188, 132, 468, 56), 16, Paleta.PAPEL)
	_botao(_conteudo, "Ficar no editor", Rect2(188, 210, 220, 42), func():
		_confirmar_voltar = false
		atualizar())
	_botao(_conteudo, "Voltar ao quadro", Rect2(424, 210, 228, 42), func():
		_confirmar_voltar = false
		agir.emit("voltar_desafio", 0), true)


func _tela_resultado() -> void:
	var s := Game.state
	_cabecalho_base()
	_label(_conteudo, "RESULTADO DO TICKET", Rect2(16, 14, 500, 28), 18, Paleta.AMARELO)
	var aviso := _resultado_aviso if not _resultado_aviso.is_empty() else str(s.trabalho.get("aviso", ""))
	var corpo := _label(_conteudo, aviso, Rect2(24, 70, 796, 140), 16, Paleta.PAPEL)
	corpo.name = "Resultado"
	var xp: Dictionary = s.trabalho.get("ultimo_xp", {})
	var xp_txt := "XP deste ticket: nenhum crédito novo."
	if not xp.is_empty() and int(xp.get("xp", 0)) > 0:
		xp_txt = "XP creditado: +%d · %s" % [int(xp["xp"]), str(xp.get("card", ""))]
	_label(_conteudo, xp_txt, Rect2(24, 220, 796, 28), 16, Paleta.VERDE)
	_botao(_conteudo, "Voltar ao quadro", Rect2(300, 338, 244, 44), func():
		_resultado_aberto = false
		_resultado_aviso = ""
		navegar.emit("resultado_fechado"), true)


func _desenhar_preview(c: Control) -> void:
	var d: Dictionary = Game.state.trabalho.get("jornada", {}).get("desafio", {})
	if d.is_empty():
		return
	var escolhido := int(d.get("selecao", -1))
	var escolha := str(d["opcoes"][escolhido]) if escolhido >= 0 and escolhido < d.get("opcoes", []).size() else ""
	var tipo := str(d.get("tipo", "codigo"))
	c.draw_rect(Rect2(0, 0, c.size.x, c.size.y), Paleta.TINTA)
	var fonte: Font = get_theme_default_font()
	if tipo in ["cor", "login", "dashboard"]:
		var mobile: bool = d.get("stack", "") == "mobile"
		var x := 90 if mobile else 12
		var w := 160 if mobile else 320
		c.draw_rect(Rect2(x, 8, w, 180), Paleta.PAPEL)
		c.draw_rect(Rect2(x, 8, w, 18), Paleta.AZUL)
		c.draw_string(fonte, Vector2(x + 7, 22), "Login" if tipo == "login" else "Preview.app", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Paleta.PAPEL)
		var texto_escolha := escolha.to_lower()
		if tipo == "cor":
			var cor := Paleta.LILAS
			var rotulo := "Prévia do pedido"
			if escolhido >= 0:
				cor = Paleta.AZUL if texto_escolha.contains("azul") else Paleta.VERMELHO
				rotulo = "ENTRAR" if texto_escolha.contains("entrar") or texto_escolha.contains("branco") or texto_escolha.contains("azul") else escolha
			c.draw_rect(Rect2(x + 10, 70, w - 20, 35), cor)
			c.draw_string(fonte, Vector2(x + 20, 94), rotulo.substr(0, 22), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Paleta.PAPEL)
		elif tipo == "login":
			var rotulado := texto_escolha.contains("rótulo") or texto_escolha.contains("rotul")
			var oculto := texto_escolha.contains("oculta") or texto_escolha.contains("proteg")
			for i in 2:
				c.draw_rect(Rect2(x + 9, 40 + i * 32, w - 18, 24), Paleta.CINZA_CLARO)
				var campo := "Campo"
				if escolhido >= 0:
					campo = ("E-mail" if i == 0 else ("••••••" if oculto else "senha")) if rotulado else "???"
				c.draw_string(fonte, Vector2(x + 13, 58 + i * 32), campo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Paleta.TINTA)
			c.draw_rect(Rect2(x + 9, 140, w - 18, 28), Paleta.AZUL)
			c.draw_string(fonte, Vector2(x + 16, 160), "Entrar", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Paleta.PAPEL)
		else:
			for i in 3:
				c.draw_rect(Rect2(x + 16 + i * int((w - 32) / 3.0), 140 - i * 22, 22, 24 + i * 22), Paleta.AZUL if texto_escolha.contains("gráfico") or texto_escolha.contains("indicador") else Paleta.LILAS)
			c.draw_string(fonte, Vector2(x + 8, 176), "Prévia do painel" if escolhido < 0 else escolha.substr(0, 28), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Paleta.TINTA)
	elif tipo == "pipeline":
		var passos: Array = d.get("fluxo", []).duplicate()
		passos.append(escolha if not escolha.is_empty() else "Escolha o próximo nó")
		for i in passos.size():
			c.draw_rect(Rect2(8, 8 + i * 44, 328, 38), Paleta.AZUL)
			c.draw_string(fonte, Vector2(16, 32 + i * 44), passos[i], HORIZONTAL_ALIGNMENT_LEFT, 310, 16, Paleta.PAPEL)
	else:
		c.draw_string(fonte, Vector2(12, 24), str(d.get("pergunta", "")), HORIZONTAL_ALIGNMENT_LEFT, 320, 16, Paleta.PAPEL)
	if _executando:
		c.draw_rect(Rect2(0, c.size.y - 6, c.size.x * _progresso_execucao, 6), Paleta.VERDE)


func _executar(d: Dictionary) -> void:
	if _executando:
		return
	var escolha := int(d.get("selecao", -1))
	if escolha < 0:
		return
	if d.get("eliminadas", []).has(escolha):
		return
	_resultado_aviso = ""
	if Settings.reduzir_movimento:
		agir.emit("responder", escolha)
		_marcar_resultado()
		return
	_executando = true
	_progresso_execucao = 0
	for b in _conteudo.find_children("*", "Button", true, false):
		b.disabled = true
	var tween := create_tween()
	tween.tween_property(self, "_progresso_execucao", 1.0, 0.65)
	tween.tween_callback(func():
		_executando = false
		var atual: Dictionary = Game.state.trabalho.get("jornada", {}).get("desafio", {})
		if atual == d and visible and Game.rodando:
			agir.emit("responder", escolha)
			_marcar_resultado()
		else:
			atualizar())


func _marcar_resultado() -> void:
	var j: Dictionary = Game.state.trabalho.get("jornada", {})
	# Pipeline intermediária continua no editor. Resultado só depois da avaliação final.
	if str(j.get("fase", "")) == "desafio" and j.has("desafio"):
		_resultado_aberto = false
		return
	_resultado_aberto = true
	_resultado_aviso = str(Game.state.trabalho.get("aviso", ""))


func abrir_resultado_se_preciso() -> void:
	if _resultado_aberto:
		_resultado_aviso = str(Game.state.trabalho.get("aviso", ""))
		atualizar()
