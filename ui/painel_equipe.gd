extends "res://ui/painel_entregas.gd"
## Minha equipe e responsabilidades do cargo (ADRs 0040 e 0041). Só apresenta e envia ações ao Game.

const EQ := preload("res://core/equipe.gd")
const EX := preload("res://core/equipe_expediente.gd")
const ABAS := ["equipe", "distribuicao", "capacidade", "impedimentos", "revisoes", "cargo"]

var _membro := ""
var _card := ""
var _alvo := ""
var _aviso := ""
var _sobrecarga := false


func _ready() -> void:
	_contrato = str(Game.state.trabalho.get("vinculo", ""))
	if not EX.ativa(Game.state):
		_tela = "cargo"
	elif _tela == "resumo":
		_tela = "equipe"
	position = Vector2.ZERO
	size = Vector2(844, 390)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100
	theme = UiTheme.tema
	_foco_anterior = get_viewport().gui_get_focus_owner()
	_ativo = true
	Game.pausar(PAUSA, Game.TIPO_AUTOMATICA)
	_isolar_fundo()
	name = "PainelEquipe"
	Game.tempo_mudou.connect(_ao_mudar_tempo)
	_montar()


func abrir_em(tela: String, membro := "") -> void:
	_tela = tela
	_membro = membro


func _t2(chave: String, valores: Dictionary = {}) -> String:
	return EQ.ui(chave, valores)


func _input(event: InputEvent) -> void:
	if not _ativo or not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _sobrecarga:
			_sobrecarga = false
			_montar()
		elif _tela == "perfil":
			_ir("equipe")
		else:
			fechar()


func _ir(tela: String) -> void:
	_aviso = ""
	_sobrecarga = false
	super._ir(tela)


func _agir_equipe(operacao: String, p: Dictionary = {}) -> void:
	if _confirmando or Time.get_ticks_msec() < _protegido_ate:
		return
	var e: Dictionary = EX.estado(Game.state)
	_confirmando = true
	var r: Dictionary = Game.executar_equipe(operacao, p, int(e.get("revisao", 0)))
	_confirmando = false
	_proteger_toque()
	if not _ativo:
		return
	if not bool(r.get("ok", false)):
		_sobrecarga = bool(r.get("confirmar", false))
		_erro = str(r.get("motivo", ""))
		_aviso = ""
		_montar()
		return
	_erro = ""
	_sobrecarga = false
	_aviso = str(r.get("mensagem", ""))
	if operacao == "delegar":
		_card = ""
		_alvo = ""
	_montar()


func _montar() -> void:
	if not is_inside_tree():
		return
	var foco := get_viewport().gui_get_focus_owner()
	var nome_foco := str(foco.name) if foco != null and is_ancestor_of(foco) else ""
	var posicoes: Dictionary = {}
	for anterior in find_children("*", "ScrollContainer", true, false):
		posicoes[str(anterior.name)] = (anterior as ScrollContainer).scroll_vertical
	for c in get_children():
		remove_child(c)
		c.queue_free()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fundo := ColorRect.new()
	fundo.name = "Fundo"
	fundo.color = Paleta.FUNDO_TERMINAL
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var margem := MarginContainer.new()
	margem.name = "Margem"
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 10)
	margem.add_theme_constant_override("margin_top", 6)
	margem.add_theme_constant_override("margin_bottom", 6)
	add_child(margem)
	var raiz := _vertical(margem, "Raiz", 4)
	raiz.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var s: GameState = Game.state
	var com_equipe: bool = EX.ativa(s)

	var cab := PanelContainer.new()
	cab.name = "Cabecalho"
	cab.add_theme_stylebox_override("panel", _estilo(Paleta.FUNDO_MENU, Paleta.LILAS, 10, 3))
	raiz.add_child(cab)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	cab.add_child(linha)
	var titulo := _label(_t2("titulo") if com_equipe else _t2("aba_cargo"), 11, Paleta.AMARELO, "Titulo")
	titulo.add_theme_font_override("font", UiTheme.FONTE_TITULO)
	_uma_linha(titulo)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(titulo)
	var local := _label("%s · %s · %s" % [CatalogoCargos.nome_cargo(Responsabilidades.cargo_atual(s)),
		str(s.emprego.get("empresa", "")), GameClock.formatar_hora(s.minuto)], 17, Paleta.PAPEL, "Empresa")
	_uma_linha(local)
	local.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	local.custom_minimum_size.x = 420
	linha.add_child(local)

	if com_equipe:
		var abas := HBoxContainer.new()
		abas.name = "Abas"
		abas.add_theme_constant_override("separation", 4)
		raiz.add_child(abas)
		for aba: String in ABAS:
			var rotulo := _t2("aba_" + aba)
			if aba == "impedimentos":
				rotulo += " (%d)" % EX.impedimentos(s).size()
			elif aba == "revisoes":
				rotulo += " (%d)" % EX.revisoes(s).size()
			var b := Button.new()
			b.name = "Aba_" + aba
			b.text = rotulo
			var sel := _tela == aba or (_tela == "perfil" and aba == "equipe")
			Tema.pintar(b, sel, true)
			b.custom_minimum_size = Vector2(0, 28)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 16)
			b.pressed.connect(_ir.bind(aba))
			abas.add_child(b)

	var corpo := HBoxContainer.new()
	corpo.name = "Corpo"
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 8)
	raiz.add_child(corpo)
	_rodape = HBoxContainer.new()
	_rodape.name = "Rodape"
	_rodape.custom_minimum_size.y = 40
	_rodape.add_theme_constant_override("separation", 8)
	raiz.add_child(_rodape)

	match _tela:
		"perfil":
			_tela_perfil(corpo, s)
		"distribuicao":
			_tela_distribuicao(corpo, s)
		"capacidade":
			_tela_capacidade(corpo, s)
		"impedimentos":
			_tela_impedimentos(corpo, s)
		"revisoes":
			_tela_revisoes(corpo, s)
		"cargo":
			_tela_cargo(corpo, s)
		_:
			_tela_equipe(corpo, s)
	for b in _rodape.get_children():
		if b is Button:
			(b as Button).custom_minimum_size.y = 40

	var alvo: Control = null
	if _sobrecarga:
		alvo = find_child("CancelarSobrecarga", true, false) as Control
	elif not nome_foco.is_empty():
		var anterior := find_child(nome_foco, true, false) as Button
		if anterior != null and not anterior.disabled:
			alvo = anterior
	if alvo == null:
		for no in find_children("*", "Button", true, false):
			if not (no as Button).disabled:
				alvo = no
				break
	_configurar_foco(alvo)
	_restaurar_rolagem.call_deferred(posicoes)


func _rodape_equipe(extra := "") -> void:
	if _tela == "perfil":
		_acao_rodape("Voltar", _t2("aba_equipe"), _ir.bind("equipe"))
	else:
		_acao_rodape("Fechar", _t2("voltar"), fechar)
	var msg := _erro
	var cor := Paleta.ROSA
	if msg.is_empty():
		msg = _aviso if not _aviso.is_empty() else extra
		cor = Paleta.VERDE if not _aviso.is_empty() else Paleta.CINZA_CLARO
	var l := _label(msg, 16, cor, "Aviso")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rodape.add_child(l)


func _retrato(pai: Control, m: Dictionary, lado: Vector2) -> Control:
	var janela := Control.new()
	janela.name = "Retrato"
	janela.custom_minimum_size = lado
	janela.size = lado
	janela.clip_contents = true
	janela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	janela.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pai.add_child(janela)
	var fundo := ColorRect.new()
	fundo.color = Paleta.AZUL_NOITE
	fundo.size = lado
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	janela.add_child(fundo)
	var figura := FiguraPersonagem.new()
	figura.definir(Aparencia.normalizar(m["aparencia"]))
	figura.definir_base(Expressoes.do_estado(int(m["energia"]), int(m["estresse"]), int(m["humor"])))
	figura.position = figura.posicao_do_rosto(lado).floor()
	figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	janela.add_child(figura)
	return janela


func _linha(pai: Control, nome := "Linha") -> HBoxContainer:
	var h := HBoxContainer.new()
	h.name = nome
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(h)
	return h


func _barra(pai: Control, rotulo: String, valor: int, cor: Color, texto_barra := "") -> void:
	var h := _linha(pai, "Barra")
	var l := _label(texto_barra if not texto_barra.is_empty() else "%s %d" % [rotulo, valor], 15, Paleta.PAPEL)
	_uma_linha(l)
	l.custom_minimum_size.x = 104 if texto_barra.is_empty() else 140
	h.add_child(l)
	var trilho := ProgressBar.new()
	trilho.show_percentage = false
	trilho.value = valor
	trilho.custom_minimum_size = Vector2(60, 8)
	trilho.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trilho.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Paleta.AZUL_NOITE
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = cor
	trilho.add_theme_stylebox_override("background", fundo)
	trilho.add_theme_stylebox_override("fill", cheio)
	h.add_child(trilho)


func _tempo(minutos: int) -> String:
	return "%dh%02d" % [int(minutos / 60.0), minutos % 60]


func _cargo_de(m: Dictionary) -> String:
	return "%s · %s" % [CatalogoCargos.nome_cargo(str(m["cargo"])), str(CatalogoCargos.especialidade(str(m["especialidade"])).get("nome", m["especialidade"]))]


func _rotulo_acao(s: GameState, chave: String, id: String) -> String:
	return EnergiaAtividade.rotulo(_t2(chave), EX.custo_acao(s, id))


func _botao_acao(pai: Control, s: GameState, nome: String, chave: String, id: String, operacao: String, p: Dictionary, motivo := "") -> Button:
	if motivo.is_empty():
		motivo = EX.motivo_acao(s, id)
	var b := _opcao(pai, nome, _rotulo_acao(s, chave, id), _agir_equipe.bind(operacao, p), false, motivo)
	b.custom_minimum_size.y = 30
	b.add_theme_font_size_override("font_size", 16)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


func _resumo_card(s: GameState, c: Dictionary) -> String:
	var f := QuadroSprint.feature(s.trabalho["sprint"], str(c.get("feature", "")))
	var prazo := GameClock.formatar_data_compacta(int(f.get("prazo_dia", s.trabalho["sprint"]["fim_dia"])))
	var r := "%s · %d pts · %s · %s" % [str(c["codigo"]), int(c["pontos"]), EX.situacao_card(s, c), prazo]
	if int(c.get("bugs", 0)) > 0:
		r += " · %d bugs" % int(c["bugs"])
	return r


func _desempenho(lista: Control, s: GameState) -> void:
	var e: Dictionary = EX.estado(s)
	var ind := Desempenho.avaliar(s)
	var individual := str(int(ind.get("valor", 0))) if bool(ind.get("disponivel", false)) else _t2("sem_dados")
	_add(lista, "%s: %s" % [_t2("individual"), individual], Paleta.PAPEL, 17, "DesempenhoIndividual")
	_add(lista, "%s: %d" % [_t2("time"), EQ.desempenho(e, EX.cards(s))], Paleta.PAPEL, 17, "DesempenhoEquipe")
	_add(lista, "%s: %d/%d" % [_t2("lideranca"), EX.lideranca(s), int(EQ.cfg("lideranca")["limite_por_sprint"])], Paleta.CINZA_CLARO, 16, "Lideranca")


func _tela_equipe(corpo: HBoxContainer, s: GameState) -> void:
	var e: Dictionary = EX.estado(s)
	var esq := _coluna(corpo, "Membros", 2.0)
	var dir := _coluna(corpo, "Resumo", 1.0)
	var membros: Array = e["membros"]
	for i in membros.size():
		var m: Dictionary = membros[i]
		var h := _linha(esq, "Membro%d" % i)
		_retrato(h, m, Vector2(48, 52))
		var carga: Dictionary = EQ.carga(m, EX.cards(s))
		var txt := "%s · %s\n%s · %s · %s %d" % [str(m["nome"]), _cargo_de(m), EX.situacao_membro(s, m),
			_t2("carga", {"n": int(carga["pontos"])}), _t2("energia"), int(m["energia"])]
		var b := _opcao(h, "Perfil%d" % i, txt, _ver_perfil.bind(str(m["id"])))
		b.custom_minimum_size.y = 52
		b.add_theme_font_size_override("font_size", 16)
	_secao(dir, _t2("titulo"))
	_desempenho(dir, s)
	_rodape_equipe()
	var motivo := Responsabilidades.motivo(s, "conduzir_reuniao")
	if motivo.is_empty() and int(e.get("reuniao_dia", 0)) == s.dia:
		motivo = EQ.texto("reuniao_repetida")
	if motivo.is_empty():
		motivo = EX.motivo_acao(s, "reuniao")
	_acao_rodape("Reuniao", _rotulo_acao(s, "reuniao", "reuniao"), _agir_equipe.bind("reuniao", {}), true, motivo)


func _ver_perfil(id: String) -> void:
	_membro = id
	_ir("perfil")


func _tela_perfil(corpo: HBoxContainer, s: GameState) -> void:
	var m: Dictionary = EQ.membro(EX.estado(s), _membro)
	if m.is_empty():
		_tela_equipe(corpo, s)
		return
	var esq := _coluna(corpo, "Perfil", 1.0)
	var dir := _coluna(corpo, "Atividades", 1.3)
	var h := _linha(esq, "Identidade")
	_retrato(h, m, Vector2(64, 72))
	var v := _vertical(h, "Dados", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add(v, str(m["nome"]), Paleta.AMARELO, 21, "NomeMembro")
	_add(v, _cargo_de(m), Paleta.PAPEL, 16)
	var j: Dictionary = m["jornada"]
	_add(v, _t2("jornada", {"a": GameClock.formatar_hora(int(j["inicio"])), "b": GameClock.formatar_hora(int(j["fim"]))}), Paleta.CINZA_CLARO, 15)
	_add(v, _t2("produtividade", {"n": int(m["produtividade"])}), Paleta.CINZA_CLARO, 15)
	var cores := {"energia": Paleta.VERDE, "humor": Paleta.AMARELO, "estresse": Paleta.ROSA, "confianca": Paleta.AZUL_FOCO, "satisfacao": Paleta.LILAS}
	for k: String in EQ.INDICADORES:
		_barra(esq, _t2(k), int(m[k]), cores[k])
	_secao(esq, _t2("habilidades"))
	var hab: Array[String] = []
	for k: String in Progressao.HARD:
		hab.append("%s %d" % [str(Progressao.NOMES[k]), int(m["habilidades"].get(k, 1))])
	_add(esq, " · ".join(hab), Paleta.PAPEL, 16, "Habilidades")
	_secao(dir, _t2("atribuicoes"))
	var lista: Array = EX.cards(s)
	if (m["atividades"] as Array).is_empty():
		_add(dir, _t2("sem_atribuicoes"), Paleta.CINZA_CLARO, 16)
	for codigo in m["atividades"]:
		var c: Dictionary = EQ.card_por_codigo(lista, str(codigo))
		if c.is_empty():
			continue
		var n := str(codigo).replace(".", "_")
		_add(dir, "%s\n%s" % [str(c["titulo"]), _resumo_card(s, c)], Paleta.PAPEL, 16)
		var acoes := _linha(dir, "Acoes_" + n)
		var motivo := Responsabilidades.motivo(s, "mentorar")
		if motivo.is_empty() and bool(c.get("mentoria", false)):
			motivo = EQ.texto("ja_mentorado", {"codigo": codigo})
		_botao_acao(acoes, s, "Mentorar_" + n, "mentorar", "mentoria", "mentoria", {"codigo": codigo}, motivo)
		_botao_acao(acoes, s, "Devolver_" + n, "devolver", "devolver", "devolver", {"codigo": codigo}, Responsabilidades.motivo(s, "delegar"))
	var t: Dictionary = m["totais"]
	_secao(dir, _t2("historico"))
	_add(dir, "%s %d · %s %d · %s %d" % [_t2("entregas"), int(t["entregas"]), _t2("bugs"), int(t["bugs"]), _t2("retrabalho"), int(t["retrabalho"])], Paleta.PAPEL, 16, "Totais")
	var hist: Array = m["historico"]
	if hist.is_empty():
		_add(dir, _t2("sem_historico"), Paleta.CINZA_CLARO, 15)
	for i in range(hist.size() - 1, maxi(-1, hist.size() - 6), -1):
		var x: Dictionary = hist[i]
		var tipo := str(x["tipo"])
		_add(dir, "%s · %s" % [str(x["codigo"]), _t2(tipo + "_r" if tipo in ["bugs", "retrabalho"] else tipo)], Paleta.CINZA_CLARO, 15)
	_rodape_equipe()


func _tela_distribuicao(corpo: HBoxContainer, s: GameState) -> void:
	var e: Dictionary = EX.estado(s)
	var esq := _coluna(corpo, "Cards", 1.2)
	var meio := _coluna(corpo, "Profissionais", 1.0)
	var dir := _coluna(corpo, "Previa", 1.0)
	_secao(esq, _t2("atividades"))
	var lista: Array = EX.delegaveis(s)
	if lista.is_empty():
		_add(esq, _t2("sem_atividades"), Paleta.CINZA_CLARO, 16)
	for c: Dictionary in lista:
		var codigo := str(c["codigo"])
		var hab := str(Progressao.NOMES.get(EQ.habilidade_card(c), ""))
		var b := _opcao(esq, "Card_" + codigo.replace(".", "_"), "%s\n%s · %d pts · %s" % [str(c["titulo"]), codigo, int(c["pontos"]), hab],
			_escolher_card.bind(codigo), _card == codigo)
		b.custom_minimum_size.y = 40
		b.add_theme_font_size_override("font_size", 15)
		b.set_drag_forwarding(_arrastar.bind(codigo, b), Callable(), Callable())
	_secao(meio, _t2("profissionais"))
	var membros: Array = e["membros"]
	for i in membros.size():
		var m: Dictionary = membros[i]
		var id := str(m["id"])
		var livre := maxi(0, EX.disponivel(s, m) - int(EQ.carga(m, EX.cards(s))["minutos"]))
		var h := _linha(meio, "Alvo%d" % i)
		_retrato(h, m, Vector2(40, 44))
		var b := _opcao(h, "Destino%d" % i, "%s · %s\n%s" % [str(m["nome"]), CatalogoCargos.nome_cargo(str(m["cargo"])), _t2("livre_tempo", {"t": _tempo(livre)})],
			_escolher_alvo.bind(id), _alvo == id)
		b.custom_minimum_size.y = 44
		b.add_theme_font_size_override("font_size", 15)
		b.set_drag_forwarding(Callable(), _pode_soltar, _soltar.bind(id))
	_secao(dir, _t2("previa"))
	var pv: Dictionary = {}
	if not _card.is_empty() and not _alvo.is_empty():
		pv = EX.previa(s, _card, _alvo)
	if pv.is_empty():
		_add(dir, _t2("escolha"), Paleta.CINZA_CLARO, 16, "PreviaVazia")
	elif not bool(pv["ok"]):
		_add(dir, str(pv["motivo"]), Paleta.ROSA, 16)
	else:
		var m: Dictionary = EQ.membro(e, _alvo)
		_add(dir, "%s → %s" % [_card, str(m["nome"])], Paleta.PAPEL, 18, "Par")
		_add(dir, _t2("chance", {"n": int(pv["probabilidade"])}), Paleta.VERDE if int(pv["probabilidade"]) >= 60 else Paleta.AMARELO, 16, "Chance")
		_add(dir, _t2("duracao", {"t": _tempo(int(pv["duracao"]))}), Paleta.PAPEL, 16)
		_add(dir, _t2("capacidade", {"t": _tempo(int(pv["restante"]))}), Paleta.PAPEL, 16)
		for a: String in pv["avisos"]:
			_add(dir, "! " + a, Paleta.ROSA, 16)
	_rodape_equipe(_t2("dica"))
	if _sobrecarga:
		_acao_rodape("CancelarSobrecarga", _t2("cancelar"), func():
			_sobrecarga = false
			_erro = ""
			_montar())
		_acao_rodape("ConfirmarSobrecarga", _t2("confirmar_sobrecarga"),
			_agir_equipe.bind("delegar", {"codigo": _card, "membro": _alvo, "confirmar_sobrecarga": true}), true)
		return
	var motivo := _t2("escolha")
	if not pv.is_empty():
		motivo = str(pv.get("motivo", ""))
		if motivo.is_empty():
			motivo = Responsabilidades.motivo(s, "delegar")
		if motivo.is_empty():
			motivo = EX.motivo_acao(s, "delegar")
	_acao_rodape("Confirmar", _rotulo_acao(s, "confirmar", "delegar"), _agir_equipe.bind("delegar", {"codigo": _card, "membro": _alvo}), true, motivo)


func _escolher_card(codigo: String) -> void:
	_card = codigo
	_sobrecarga = false
	_erro = ""
	_aviso = ""
	_montar()


func _escolher_alvo(id: String) -> void:
	_alvo = id
	_sobrecarga = false
	_erro = ""
	_aviso = ""
	_montar()


func _arrastar(_pos: Vector2, codigo: String, origem: Control) -> Variant:
	var previa := PanelContainer.new()
	previa.name = "Arrastando"
	previa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	previa.add_theme_stylebox_override("panel", _estilo(Paleta.FUNDO_MENU, Paleta.AMARELO, 8, 4))
	var l := _label(codigo, 18, Paleta.AMARELO)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	previa.add_child(l)
	origem.set_drag_preview(previa)
	previa.z_as_relative = false
	previa.z_index = z_index + 1
	return {"card_equipe": codigo}


func _pode_soltar(_pos: Vector2, dados: Variant) -> bool:
	return dados is Dictionary and (dados as Dictionary).has("card_equipe")


## Soltar prepara a delegação. A confirmação continua explícita.
func _soltar(_pos: Vector2, dados: Variant, id: String) -> void:
	_card = str(dados["card_equipe"])
	_escolher_alvo.call_deferred(id)


func _tela_capacidade(corpo: HBoxContainer, s: GameState) -> void:
	var e: Dictionary = EX.estado(s)
	var esq := _coluna(corpo, "Capacidade", 2.0)
	var dir := _coluna(corpo, "ResumoCapacidade", 1.0)
	var membros: Array = e["membros"]
	for i in membros.size():
		var m: Dictionary = membros[i]
		var total: int = EX.disponivel(s, m)
		var carga: Dictionary = EQ.carga(m, EX.cards(s))
		var usado := int(carga["minutos"])
		var pct := 100 if total <= 0 and usado > 0 else int(usado * 100 / float(maxi(1, total)))
		var h := _linha(esq, "Capacidade%d" % i)
		_retrato(h, m, Vector2(40, 44))
		var v := _vertical(h, "Dados", 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_add(v, "%s · %s · %s" % [str(m["nome"]), EX.situacao_membro(s, m), _t2("carga", {"n": int(carga["pontos"])})], Paleta.PAPEL, 16)
		_barra(v, "", mini(pct, 100), Paleta.ROSA if pct > 100 else Paleta.VERDE, "%s/%s · %d%%" % [_tempo(usado), _tempo(total), pct])
		_add(v, _t2("capacidade", {"t": _tempo(maxi(0, total - usado))}), Paleta.CINZA_CLARO, 15)
	_secao(dir, _t2("aba_capacidade"))
	_desempenho(dir, s)
	for x: Dictionary in e["sprints"]:
		_add(dir, "Sprint %d: %d/%d pts · %d" % [int(x["sprint"]), int(x["pontos"]), int(x["total"]), int(x["desempenho"])], Paleta.CINZA_CLARO, 15)
	_rodape_equipe()


func _tela_impedimentos(corpo: HBoxContainer, s: GameState) -> void:
	var lista := _coluna(corpo, "Impedimentos")
	_secao(lista, _t2("aba_impedimentos"))
	var itens: Array = EX.impedimentos(s)
	if itens.is_empty():
		_add(lista, _t2("sem_impedimentos"), Paleta.CINZA_CLARO, 17, "Vazio")
	for c: Dictionary in itens:
		var m: Dictionary = EQ.membro(EX.estado(s), str(c["responsavel"]))
		var codigo := str(c["codigo"])
		var h := _linha(lista, "Impedimento_" + codigo.replace(".", "_"))
		_retrato(h, m, Vector2(40, 44))
		var v := _vertical(h, "Dados", 2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_add(v, "%s · %s" % [str(m["nome"]), str(c["impedimento"]["motivo"])], Paleta.ROSA, 17)
		_add(v, "%s · %s" % [str(c["titulo"]), _resumo_card(s, c)], Paleta.PAPEL, 15)
		var acoes := _linha(v)
		_botao_acao(acoes, s, "Resolver_" + codigo.replace(".", "_"), "resolver", "impedimento", "impedimento", {"codigo": codigo}, Responsabilidades.motivo(s, "gerir_impedimentos"))
		_botao_acao(acoes, s, "Devolver_" + codigo.replace(".", "_"), "devolver", "devolver", "devolver", {"codigo": codigo}, Responsabilidades.motivo(s, "delegar"))
	_rodape_equipe()


func _tela_revisoes(corpo: HBoxContainer, s: GameState) -> void:
	var lista := _coluna(corpo, "Revisoes")
	_secao(lista, _t2("aba_revisoes"))
	var itens: Array = EX.revisoes(s)
	if itens.is_empty():
		_add(lista, _t2("sem_revisoes"), Paleta.CINZA_CLARO, 17, "Vazio")
	for c: Dictionary in itens:
		var m: Dictionary = EQ.membro(EX.estado(s), str(c["responsavel"]))
		var codigo := str(c["codigo"])
		var n := codigo.replace(".", "_")
		var h := _linha(lista, "Revisao_" + n)
		_retrato(h, m, Vector2(40, 44))
		var v := _vertical(h, "Dados", 2)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_add(v, "%s · %s" % [str(m["nome"]), str(c["titulo"])], Paleta.PAPEL, 17)
		_add(v, _resumo_card(s, c), Paleta.CINZA_CLARO, 15)
		var acoes := _linha(v)
		var motivo := Responsabilidades.motivo(s, "revisar_codigo")
		_botao_acao(acoes, s, "Aprovar_" + n, "aprovar", "revisar", "aprovar", {"codigo": codigo}, motivo)
		_botao_acao(acoes, s, "Ajustar_" + n, "ajustar", "revisar", "ajustar", {"codigo": codigo}, motivo)
	_rodape_equipe()


func _tela_cargo(corpo: HBoxContainer, s: GameState) -> void:
	var cargo := Responsabilidades.cargo_atual(s)
	var cfg := Responsabilidades.cargo(cargo)
	var esq := _coluna(corpo, "Responsabilidades")
	var dir := _coluna(corpo, "Permissoes")
	_secao(esq, Responsabilidades.texto("responsabilidades") % CatalogoCargos.nome_cargo(cargo))
	for r in cfg.get("responsabilidades", []):
		_add(esq, "• " + str(r), Paleta.PAPEL, 17)
	_secao(dir, _t2("permissoes"))
	for p in cfg.get("permissoes", []):
		_add(dir, "• " + Responsabilidades.nome_permissao(str(p)), Paleta.PAPEL, 16)
	_rodape_equipe()
