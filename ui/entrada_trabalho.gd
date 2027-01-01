extends CanvasLayer
## Controlador único da entrada no expediente (ADR 0027): Contratos, casa e relógio.
## A validação fica em core/entrada_trabalho.gd; aqui ficam o modal, a pausa e a navegação.

## destino: "mesa" (remoto) ou "porta" (presencial). Na casa, a cena anda até o ponto antes da troca.
signal entrada_confirmada(contrato_id: String, destino: String)
signal fechado

const CENA_TRABALHO := "res://scenes/trabalho/trabalho.tscn"
const CENA_CASA := "res://scenes/casa/casa.tscn"
const INTERVALO_DUPLO_MS := 300

## Contextos extras em memória para verificar a seleção com vários vínculos.
## A partida atual tem um vínculo e não preenche esta lista. Não entra no save.
var contextos_adicionais: Array[GameState] = []

var _fundo: Control
var _painel: PanelContainer
var _titulo: Label
var _scroll: ScrollContainer
var _conteudo: VBoxContainer
var _erro: Label
var _rodape: HBoxContainer
var _textos: Dictionary = {}
var _aberto := false
var _travado := false
var _navegando := false
var _modo := ""
var _origem := ""
var _especifico := ""
var _selecionado := ""
var _veio_da_selecao := false
var _ids: Array[String] = []
var _estado: GameState
var _cena_origem: Node
var _foco_anterior: WeakRef
var _aviso := ""
var _bloqueio_ate := 0
var _inicio_navegacao := 0
var _largura := 460.0


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	var arquivo := FileAccess.open("res://data/expediente_v2/entrada.json", FileAccess.READ)
	if arquivo != null:
		var dados: Variant = JSON.parse_string(arquivo.get_as_text())
		if dados is Dictionary:
			_textos = dados
	_fundo = Control.new()
	_fundo.name = "Fundo"
	_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	_fundo.theme = load("res://ui/tema_entrada_trabalho.gd").criar(UiTheme.FONTE_TEXTO)
	_fundo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_fundo)
	var sombra := ColorRect.new()
	sombra.color = Color(TemaCelularV4.FUNDO, 0.78)
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sombra.mouse_filter = Control.MOUSE_FILTER_STOP
	_fundo.add_child(sombra)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundo.add_child(centro)
	_painel = PanelContainer.new()
	_painel.name = "Painel"
	_painel.theme_type_variation = "EntradaPainel"
	_painel.mouse_filter = Control.MOUSE_FILTER_STOP
	centro.add_child(_painel)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	_painel.add_child(coluna)
	_titulo = _rotulo("", "EntradaTitulo")
	_titulo.name = "Titulo"
	coluna.add_child(_titulo)
	_scroll = ScrollContainer.new()
	_scroll.name = "Rolagem"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	coluna.add_child(_scroll)
	_conteudo = VBoxContainer.new()
	_conteudo.name = "Conteudo"
	_conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_conteudo.add_theme_constant_override("separation", 5)
	_scroll.add_child(_conteudo)
	_erro = _rotulo("", "EntradaAlerta")
	_erro.name = "Erro"
	_erro.hide()
	coluna.add_child(_erro)
	_rodape = HBoxContainer.new()
	_rodape.name = "Rodape"
	_rodape.alignment = BoxContainer.ALIGNMENT_END
	_rodape.add_theme_constant_override("separation", 8)
	coluna.add_child(_rodape)
	_fundo.hide()
	get_viewport().gui_focus_changed.connect(_ao_focar)


func aberto() -> bool:
	return _aberto


func modo() -> String:
	return _modo


func selecionado() -> String:
	return _selecionado


func _t(chave: String) -> String:
	return str(_textos.get(chave, chave))


func _contextos() -> Array[GameState]:
	var lista := EntradaTrabalho.contextos(Game.state)
	for c in contextos_adicionais:
		if c != null and not c.emprego.is_empty():
			lista.append(c)
	return lista


func _contexto(id: String) -> GameState:
	return EntradaTrabalho.contexto(_contextos(), id)


func contexto_do_contrato(id: String) -> GameState:
	return _contexto(id)


func _consulta(id: String) -> Dictionary:
	return EntradaTrabalho.consultar(_contexto(id), id)


## origem: "contratos", "casa", "relogio", "agenda". id vazio: considera todos os contratos.
func abrir(origem: String, id: String = "") -> bool:
	if _aberto or _navegando or Game.state == null or Game.pausa_manual():
		return false
	if Consequencias.encerrado(Game.state):
		return false
	var foco := get_viewport().gui_get_focus_owner()
	_foco_anterior = weakref(foco) if foco != null else null
	_estado = Game.state
	_origem = origem
	_especifico = id
	_selecionado = ""
	_veio_da_selecao = false
	_aviso = ""
	_ids.clear()
	_aberto = true
	_travado = false
	Game.pausar(Game.MOTIVO_ENTRADA_MODAL, Game.TIPO_AUTOMATICA)
	var cena := get_tree().current_scene
	if cena != null and cena.scene_file_path == CENA_CASA:
		var moradores := cena.get_node_or_null("%Moradores")
		if moradores != null and moradores.has_method("cancelar_rotas"):
			moradores.call("cancelar_rotas")
	_definir_modo_inicial()
	_fundo.show()
	_renderizar()
	return true


func abrir_contrato(origem: String, id: String) -> bool:
	# Um id vazio vindo de Contratos nunca abre outro contrato.
	if id.is_empty():
		if Game.state != null and Game.state.emprego.is_empty():
			return abrir(origem)
		return false
	return abrir(origem, id)


func _definir_modo_inicial() -> void:
	var todos := EntradaTrabalho.listar_contextos(_contextos())
	if not _especifico.is_empty() or _origem == "contratos":
		var e := _consulta(_especifico)
		_selecionado = _especifico
		_ids = [_especifico]
		_modo = "individual" if str(e["estado"]) in [EntradaTrabalho.DISPONIVEL, EntradaTrabalho.CONTINUAR] else "indisponivel"
		return
	if todos.is_empty():
		_modo = "sem_contrato"
		return
	var disponiveis := EntradaTrabalho.disponiveis(todos)
	if _origem == "relogio":
		# O convite automático só reúne entradas novas; um expediente já iniciado não volta a chamar.
		var novos: Array[Dictionary] = []
		for e in disponiveis:
			if str(e["estado"]) == EntradaTrabalho.DISPONIVEL:
				var c := _contexto(str(e["id"]))
				if c != null and Trabalho.decisao_entrada_pendente(c):
					novos.append(e)
		disponiveis = novos
	_ids.clear()
	for e in disponiveis:
		_ids.append(str(e["id"]))
	if disponiveis.is_empty():
		_modo = "indisponivel"
	elif disponiveis.size() == 1:
		_modo = "individual"
		_selecionado = str(disponiveis[0]["id"])
	else:
		_modo = "selecao"
		_selecionado = ""


func _renderizar() -> void:
	for pai in [_conteudo, _rodape]:
		for filho in pai.get_children():
			pai.remove_child(filho)
			filho.queue_free()
	_erro.visible = not _aviso.is_empty()
	_erro.text = _aviso
	_largura = 460.0
	var foco: Button = null
	match _modo:
		"sem_contrato":
			_titulo.text = _t("titulo_sem_contrato")
			_conteudo.add_child(_rotulo(_t("sem_contrato"), "EntradaTexto"))
			_conteudo.add_child(_rotulo(_t("satira_sem_contrato"), "EntradaSatira"))
			_botao_rodape("Fechar", _t("fechar"), _cancelar, false)
			foco = _botao_rodape("ProcurarVagas", _t("vagas"), _procurar_vagas, true)
		"indisponivel":
			_titulo.text = _t("titulo_indisponivel")
			var lista := EntradaTrabalho.listar_contextos(_contextos())
			if not _especifico.is_empty():
				lista = [_consulta(_especifico)]
			for e in lista:
				if e.has("empresa"):
					_conteudo.add_child(_rotulo(str(e["empresa"]), "EntradaEmpresa"))
				_conteudo.add_child(_rotulo(str(e["motivo"]), "EntradaAlerta"))
			var proximo := EntradaTrabalho.texto_proximo(EntradaTrabalho.primeiro_proximo(lista), Game.state.dia)
			if not proximo.is_empty():
				var l := _rotulo(proximo, "EntradaTexto")
				l.name = "ProximoHorario"
				_conteudo.add_child(l)
			foco = _botao_rodape("Fechar", _t("fechar"), _cancelar, false)
		"selecao":
			_largura = 640.0
			_titulo.text = _t("titulo")
			_conteudo.add_child(_rotulo(_t("selecao"), "EntradaSecundario"))
			var lista: Array[Dictionary] = []
			for id in _ids:
				var e := _consulta(id)
				lista.append(e)
				var b := _opcao_contrato(e)
				_conteudo.add_child(b)
				if foco == null and not b.disabled:
					foco = b
				if id == _selecionado and not b.disabled:
					foco = b
			var conflitos := EntradaTrabalho.conflitos(lista)
			if not conflitos.is_empty():
				_conteudo.add_child(_rotulo(_t("conflito"), "EntradaSatira"))
				for c in conflitos:
					_conteudo.add_child(_rotulo(c, "EntradaAlerta"))
			_botao_rodape("AgoraNao", _t("agora_nao"), _cancelar, false)
			var iniciar := _botao_rodape("Iniciar", _t("iniciar"), _confirmar, true)
			iniciar.disabled = _selecionado.is_empty() or not _pode(_consulta(_selecionado))
			if not _selecionado.is_empty() and str(_consulta(_selecionado).get("estado", "")) == EntradaTrabalho.CONTINUAR:
				iniciar.text = _t("continuar")
		"individual":
			var e := _consulta(_selecionado)
			if not e.has("empresa"):
				_modo = "indisponivel"
				_renderizar()
				return
			var continuar := str(e["estado"]) == EntradaTrabalho.CONTINUAR
			_titulo.text = _t("titulo_continuar") if continuar else _t("titulo")
			var grade := GridContainer.new()
			grade.columns = 2
			grade.add_theme_constant_override("h_separation", 12)
			grade.add_theme_constant_override("v_separation", 2)
			_conteudo.add_child(grade)
			var linhas := [
				["empresa", "Empresa", str(e["empresa"])],
				["cargo", "Cargo", str(e["cargo"]) if not str(e["cargo"]).is_empty() else "—"],
				["modalidade", "Modalidade", str(e["modalidade"])],
				["jornada", "Jornada", str(e["jornada"])],
				["reuniao", "Reuniao", str(e["reuniao"])],
				["transporte", "Transporte", str(e["transporte"])],
			]
			for linha in linhas:
				var chave := _rotulo(_t(str(linha[0])), "EntradaSecundario")
				chave.autowrap_mode = TextServer.AUTOWRAP_OFF
				chave.custom_minimum_size.x = 112
				grade.add_child(chave)
				var valor := _rotulo(str(linha[2]), "EntradaEmpresa" if linha[0] == "empresa" else "EntradaTexto")
				valor.name = str(linha[1])
				valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				valor.custom_minimum_size.x = 280
				if linha[0] in ["empresa", "cargo"]:
					valor.autowrap_mode = TextServer.AUTOWRAP_OFF
					valor.clip_text = true
					valor.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
					valor.tooltip_text = valor.text
					valor.mouse_filter = Control.MOUSE_FILTER_PASS
				grade.add_child(valor)
			var alerta := not _pode(e) or (str(e["estado"]) == EntradaTrabalho.DISPONIVEL and int(e["atraso"]) > 0)
			_conteudo.add_child(_rotulo(str(e["motivo"]), "EntradaAlerta" if alerta else "EntradaDisponivel"))
			_conteudo.add_child(_rotulo(_t("satira_remoto") if bool(e["remoto"]) else _t("satira_presencial"), "EntradaSatira"))
			if _veio_da_selecao:
				_botao_rodape("Voltar", _t("voltar"), _voltar_selecao, false)
			_botao_rodape("AgoraNao", _t("agora_nao"), _cancelar, false)
			foco = _botao_rodape("Iniciar", _t("continuar") if continuar else _t("iniciar"), _confirmar, true)
			foco.disabled = not _pode(e)
		"transporte":
			_largura = 640.0
			_titulo.text = _t("titulo_transporte")
			var c := _contexto(_selecionado)
			var e := _consulta(_selecionado)
			if c != null and e.has("empresa"):
				_conteudo.add_child(_rotulo("%s · %s" % [str(e["empresa"]), str(e["jornada"])], "EntradaTexto"))
				for o in EntradaTrabalho.transportes(c, _selecionado):
					var b := _opcao_transporte(o)
					_conteudo.add_child(b)
					if foco == null and not b.disabled:
						foco = b
				if bool(e.get("pode_pedir_home", false)):
					var home := _botao("PedirHome", _t("home_curto"), _pedir_home, "EntradaSecundarioBotao")
					home.tooltip_text = _t("home")
					_rodape.add_child(home)
					var espaco := Control.new()
					espaco.mouse_filter = Control.MOUSE_FILTER_IGNORE
					espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					_rodape.add_child(espaco)
			_botao_rodape("Voltar", _t("voltar"), _voltar_transporte, false)
			_botao_rodape("AgoraNao", _t("agora_nao"), _cancelar, false)
	_ligar_foco()
	_ajustar_tamanho()
	if foco == null or foco.disabled:
		var focaveis := _focaveis()
		foco = focaveis[0] as Button if not focaveis.is_empty() else null
	if foco != null:
		foco.grab_focus()
	_ajustar_tamanho.call_deferred()


func _pode(e: Dictionary) -> bool:
	return str(e.get("estado", "")) in [EntradaTrabalho.DISPONIVEL, EntradaTrabalho.CONTINUAR]


func _ajustar_tamanho() -> void:
	if not _aberto or not is_inside_tree():
		return
	var tela := get_viewport().get_visible_rect().size
	var largura := minf(_largura, tela.x - 24.0)
	var limite := minf(390.0, tela.y) - 110.0
	if _modo == "transporte":
		limite = minf(390.0, tela.y) - 100.0
	if _erro.visible:
		limite -= _erro.get_combined_minimum_size().y + 8.0
	var altura := _conteudo.get_combined_minimum_size().y
	_scroll.custom_minimum_size = Vector2(largura - 28.0, minf(altura, maxf(80.0, limite)))
	_painel.custom_minimum_size.x = largura


func _opcao_contrato(e: Dictionary) -> Button:
	var id := str(e["id"])
	var sel := id == _selecionado
	var b := _botao("Contrato_" + id, "", _selecionar.bind(id), "EntradaOpcaoSelecionada" if sel else "EntradaOpcao")
	b.custom_minimum_size.y = 66
	b.disabled = not _pode(e)
	var caixa := VBoxContainer.new()
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caixa.offset_left = 10
	caixa.offset_right = -10
	caixa.offset_top = 4
	caixa.offset_bottom = -4
	caixa.add_theme_constant_override("separation", 0)
	b.add_child(caixa)
	var topo := HBoxContainer.new()
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(topo)
	var empresa := _rotulo(str(e.get("empresa", "")), "EntradaEmpresa")
	empresa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_uma_linha(empresa)
	topo.add_child(empresa)
	var status := _rotulo(str(e.get("motivo", "")), "EntradaDisponivel" if _pode(e) else "EntradaAlerta")
	status.autowrap_mode = TextServer.AUTOWRAP_OFF
	topo.add_child(status)
	var meio := _rotulo("%s  |  %s" % [str(e.get("jornada", "")), str(e.get("modalidade", ""))], "EntradaTexto")
	_uma_linha(meio)
	caixa.add_child(meio)
	var fim := _rotulo("%s  |  %s" % [str(e.get("reuniao", "")), str(e.get("transporte", ""))], "EntradaSecundario")
	_uma_linha(fim)
	caixa.add_child(fim)
	b.tooltip_text = "%s\n%s\n%s" % [empresa.text, meio.text, fim.text]
	return b


func _opcao_transporte(o: Dictionary) -> Button:
	var veiculo := str(o["modo"])
	var b := _botao("Transporte_" + veiculo, "", _viajar.bind(veiculo), "EntradaOpcao")
	b.custom_minimum_size.y = 40
	b.disabled = not bool(o["disponivel"])
	var linha := HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	linha.offset_left = 10
	linha.offset_right = -10
	linha.add_theme_constant_override("separation", 8)
	b.add_child(linha)
	var textos := VBoxContainer.new()
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.add_theme_constant_override("separation", -2)
	linha.add_child(textos)
	var nome := str(o["nome"])
	if veiculo == "app":
		nome += " · " + _t("app")
	var n := _rotulo(nome, "EntradaTexto")
	_uma_linha(n)
	textos.add_child(n)
	var detalhe := _t("transporte_detalhe") % [int(o["minutos"]), Finance.formatar_moeda(int(o["custo"]), Game.state.moeda), int(o["energia"])]
	if bool(o["reserva"]):
		detalhe += " · " + _t("reserva")
	var d := _rotulo(detalhe, "EntradaSecundario")
	_uma_linha(d)
	textos.add_child(d)
	var direita := VBoxContainer.new()
	direita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	direita.alignment = BoxContainer.ALIGNMENT_CENTER
	direita.add_theme_constant_override("separation", -2)
	linha.add_child(direita)
	var chegada := _rotulo(_t("chegada") % GameClock.formatar_hora(int(o["chegada"])), "EntradaTexto")
	chegada.autowrap_mode = TextServer.AUTOWRAP_OFF
	chegada.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	direita.add_child(chegada)
	var situacao := _t("pontual")
	var estilo := "EntradaDisponivel"
	if not bool(o["disponivel"]):
		situacao = str(o["motivo"])
		estilo = "EntradaSecundario"
	elif int(o["atraso"]) > 0:
		situacao = _t("atraso") % int(o["atraso"])
		estilo = "EntradaAlerta"
	var st := _rotulo(situacao, estilo)
	st.autowrap_mode = TextServer.AUTOWRAP_OFF
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	direita.add_child(st)
	b.tooltip_text = "%s\n%s\n%s · %s" % [nome, detalhe, chegada.text, situacao]
	if b.disabled:
		linha.modulate = Color(Paleta.PAPEL, 0.55)
	return b


func _selecionar(id: String) -> void:
	if not _aberto or _travado or _modo != "selecao":
		return
	if not _pode(_consulta(id)):
		return
	_selecionado = id
	_renderizar.call_deferred()


func _voltar_selecao() -> void:
	if not _aberto or _travado:
		return
	_modo = "selecao"
	_veio_da_selecao = false
	_aviso = ""
	_renderizar.call_deferred()


func _voltar_transporte() -> void:
	if not _aberto or _travado:
		return
	_modo = "selecao" if _veio_da_selecao else "individual"
	_aviso = ""
	_renderizar.call_deferred()


func _executar(id: String, acao: String, transporte: String = "") -> bool:
	var c := _contexto(id)
	if c == null:
		return false
	if c == Game.state:
		return Game.executar_entrada(id, acao, transporte)
	var eventos: Array[String] = []
	match acao:
		"iniciar":
			eventos = EntradaTrabalho.iniciar(c, id)
		"viajar":
			eventos = EntradaTrabalho.viajar(c, id, transporte)
		"adiar":
			eventos = EntradaTrabalho.adiar(c, id)
		"home":
			eventos = EntradaTrabalho.pedir_home(c, id)
	return not eventos.is_empty()


func _confirmar() -> void:
	if not _aberto or _travado or _modo not in ["individual", "selecao"] or _selecionado.is_empty():
		return
	var id := _selecionado
	var e := _consulta(id)
	if not _pode(e):
		_falhar(str(e.get("motivo", _t("falha"))))
		return
	if str(e["estado"]) == EntradaTrabalho.CONTINUAR:
		_travado = true
		var ctx := _contexto(id)
		var destino_continuar := "mesa" if bool(e.get("remoto", ctx != null and Trabalho.remoto(ctx))) else "porta"
		_seguir_apos_confirmar(id, destino_continuar)
		return
	if not bool(e["remoto"]):
		_modo = "transporte"
		_aviso = ""
		_renderizar.call_deferred()
		return
	_travado = true
	if not _executar(id, "iniciar"):
		_falhar(_t("falha"))
		return
	entrada_confirmada.emit(id, "mesa")
	_seguir_apos_confirmar(id, "mesa")


func _viajar(transporte: String) -> void:
	if not _aberto or _travado or _modo != "transporte":
		return
	var id := _selecionado
	var c := _contexto(id)
	var e := _consulta(id)
	if c == null or str(e["estado"]) != EntradaTrabalho.DISPONIVEL:
		_falhar(str(e.get("motivo", _t("falha"))))
		return
	if bool(e["remoto"]):
		_modo = "individual"
		_aviso = _t("mudou")
		_renderizar.call_deferred()
		return
	_travado = true
	if not _executar(id, "viajar", transporte):
		_falhar(_t("falha"))
		return
	var j: Dictionary = c.trabalho.get("jornada", {})
	if str(j.get("fase", "")) == "pronto":
		# Motorista cancelou: o jogador escolhe outro transporte, com o relógio ainda parado.
		_travado = false
		_aviso = str(c.trabalho.get("aviso", ""))
		_renderizar.call_deferred()
		return
	entrada_confirmada.emit(id, "porta")
	_seguir_apos_confirmar(id, "porta")


func _pedir_home() -> void:
	if not _aberto or _travado or _modo != "transporte":
		return
	var c := _contexto(_selecionado)
	if c == null or not _executar(_selecionado, "home"):
		_falhar(_t("falha"))
		return
	_aviso = str(c.trabalho.get("aviso", ""))
	if Trabalho.remoto(c):
		_modo = "individual"
	_renderizar.call_deferred()


func _falhar(texto: String) -> void:
	_travado = false
	_aviso = texto
	var e := _consulta(_selecionado)
	if not _pode(e) and _modo != "selecao":
		_modo = "indisponivel"
		_especifico = _selecionado
	_renderizar.call_deferred()


## Resolve apenas a apresentação dos outros convites mostrados junto com o escolhido.
## Usa o "Agora não" existente, sem registrar falta, atraso ou encerramento.
func _dispensar_outros(escolhido: String) -> void:
	for id in _ids:
		if id == escolhido:
			continue
		var c := _contexto(id)
		if c != null and Trabalho.decisao_entrada_pendente(c):
			_executar(id, "adiar")


func _seguir_apos_confirmar(id: String, destino: String) -> void:
	var atual := get_tree().current_scene if get_tree() != null else null
	# O convite automático abre com origem "relogio". Se a casa está na tela, ainda assim anda.
	if atual != null and atual.has_method("preparar_caminhada_entrada"):
		_fechar()
		atual.call("preparar_caminhada_entrada", destino, func() -> void: _ir_para_trabalho(id))
		return
	_ir_para_trabalho(id)


func _ir_para_trabalho(id: String) -> void:
	_dispensar_outros(id)
	var c := _contexto(id)
	if c != Game.state:
		# Contexto adicional em memória não substitui o vínculo da partida.
		_fechar()
		return
	Game.contrato_expediente = id
	var atual := get_tree().current_scene
	if atual != null and atual.scene_file_path == CENA_TRABALHO:
		var celular := atual.get_node_or_null("Palco/Celular")
		if celular != null:
			celular.call("fechar")
		_fechar()
		return
	_navegando = true
	_cena_origem = atual
	_inicio_navegacao = Time.get_ticks_msec()
	for b in _focaveis():
		(b as Button).disabled = true
	Transicao.ir_para(CENA_TRABALHO)


func _cancelar() -> void:
	if not _aberto or _travado:
		return
	_travado = true
	if _modo in ["individual", "selecao", "transporte"]:
		for id in _ids:
			var c := _contexto(id)
			if c != null and Trabalho.decisao_entrada_pendente(c):
				_executar(id, "adiar")
	_fechar()


func _procurar_vagas() -> void:
	if not _aberto or _travado:
		return
	_fechar()
	var cena := get_tree().current_scene
	if cena == null:
		return
	var celular := cena.get_node_or_null("Palco/Celular")
	if celular == null:
		if cena.has_method("_abrir_celular"):
			cena.call("_abrir_celular")
			celular = cena.get_node_or_null("Palco/Celular")
	if celular == null:
		var palco := cena.get_node_or_null("Palco")
		if palco != null:
			celular = load("res://scenes/celular/celular.tscn").instantiate()
			palco.add_child(celular)
	if celular != null:
		celular.call("abrir_app", "vagas")


func _fechar() -> void:
	if not _aberto:
		return
	_aberto = false
	_travado = false
	_navegando = false
	_modo = ""
	_fundo.hide()
	_bloqueio_ate = Time.get_ticks_msec() + INTERVALO_DUPLO_MS
	Game.retomar(Game.MOTIVO_ENTRADA_MODAL)
	Game._sincronizar_pausas_automaticas()
	if _foco_anterior != null:
		var foco := _foco_anterior.get_ref() as Control
		if foco != null and foco.is_inside_tree() and foco.is_visible_in_tree() and foco.focus_mode != Control.FOCUS_NONE:
			foco.grab_focus()
	_foco_anterior = null
	fechado.emit()


func _process(_delta: float) -> void:
	if not is_inside_tree():
		return
	if _navegando:
		var atual_nav := get_tree().current_scene
		if atual_nav != null and atual_nav != _cena_origem and atual_nav.scene_file_path == CENA_TRABALHO:
			_fechar()
			_navegando = false
		elif Time.get_ticks_msec() - _inicio_navegacao > 5000:
			_fechar()
			_navegando = false
		return
	if _aberto:
		if Game.state != _estado or Game.state == null:
			_fechar()
			return
		if Consequencias.encerrado(Game.state):
			_fechar()
			return
		_fundo.visible = not (get_tree().paused or Game.pausa_manual())
		if not Game.tem_motivo(Game.MOTIVO_ENTRADA_MODAL):
			Game.pausar(Game.MOTIVO_ENTRADA_MODAL, Game.TIPO_AUTOMATICA)
		# Outra ação do domínio resolveu o convite automático (por exemplo, ao carregar).
		if _origem == "relogio" and _modo in ["individual", "selecao"]:
			var pendente := false
			for id in _ids:
				var c := _contexto(id)
				if c != null and Trabalho.decisao_entrada_pendente(c):
					pendente = true
			if not pendente:
				_fechar()
		return
	_verificar_automatico()


func _verificar_automatico() -> void:
	if Game.state == null or Game.pausa_manual() or get_tree().paused:
		return
	if Game.tem_motivo(Game.MOTIVO_INTRODUCAO) or Game.tem_motivo(Game.MOTIVO_GATE) or Game.tem_motivo(Game.MOTIVO_DAILY):
		return
	var cena := get_tree().current_scene
	# A cena do expediente tem os próprios controles de entrada.
	if cena == null or cena.scene_file_path not in [CENA_CASA, "res://scenes/celular/celular.tscn",
			"res://scenes/entrevista/entrevista.tscn", "res://scenes/teste/teste_tecnico.tscn"]:
		return
	for c in _contextos():
		if Trabalho.decisao_entrada_pendente(c):
			var e := EntradaTrabalho.consultar(c, EntradaTrabalho.id_de(c))
			if str(e["estado"]) == EntradaTrabalho.DISPONIVEL:
				abrir("relogio")
				return


func _input(event: InputEvent) -> void:
	if Game.sono_em_andamento():
		get_viewport().set_input_as_handled()
		return
	if not _aberto:
		if Time.get_ticks_msec() < _bloqueio_ate:
			# Absorve o segundo clique, toque ou Enter de uma confirmação repetida.
			var repetido := false
			if event is InputEventMouseButton:
				repetido = (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
			elif event is InputEventScreenTouch:
				repetido = true
			elif event is InputEventKey:
				repetido = event.is_action("ui_accept") or event.is_action("ui_cancel")
			if repetido:
				get_viewport().set_input_as_handled()
		return
	if get_tree().paused or Game.pausa_manual():
		return
	if event is InputEventKey or event is InputEventAction or event is InputEventJoypadButton:
		var tecla := event as InputEventKey
		var apertado := event.is_pressed()
		var eco := tecla != null and tecla.echo
		if event.is_action("ui_cancel"):
			if apertado and not eco and not _travado:
				if _modo == "transporte":
					_voltar_transporte()
				elif _modo == "individual" and _veio_da_selecao:
					_voltar_selecao()
				else:
					_cancelar()
		elif event.is_action("ui_focus_next") or event.is_action("ui_down") or event.is_action("ui_right"):
			if apertado and not _travado:
				_mover_foco(1)
		elif event.is_action("ui_focus_prev") or event.is_action("ui_up") or event.is_action("ui_left"):
			if apertado and not _travado:
				_mover_foco(-1)
		elif event.is_action("ui_accept"):
			if apertado and not eco and not _travado:
				var foco := get_viewport().gui_get_focus_owner() as Button
				if foco != null and _fundo.is_ancestor_of(foco) and not foco.disabled:
					foco.pressed.emit()
		get_viewport().set_input_as_handled()
	elif _travado and (event is InputEventMouseButton or event is InputEventScreenTouch):
		get_viewport().set_input_as_handled()


func _focaveis() -> Array[Control]:
	var r: Array[Control] = []
	for item in _painel.find_children("*", "Button", true, false):
		var b := item as Button
		if b.is_visible_in_tree() and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
			r.append(b)
	return r


func _mover_foco(passo: int) -> void:
	var lista := _focaveis()
	if lista.is_empty():
		return
	var atual := lista.find(get_viewport().gui_get_focus_owner())
	var proximo := 0
	if atual >= 0:
		proximo = posmod(atual + passo, lista.size())
	elif passo < 0:
		proximo = lista.size() - 1
	lista[proximo].grab_focus()
	if _conteudo.is_ancestor_of(lista[proximo]):
		_scroll.ensure_control_visible(lista[proximo])


func _ligar_foco() -> void:
	var lista := _focaveis()
	for i in lista.size():
		var b := lista[i]
		var anterior := b.get_path_to(lista[posmod(i - 1, lista.size())])
		var proximo := b.get_path_to(lista[(i + 1) % lista.size()])
		b.focus_next = proximo
		b.focus_previous = anterior
		b.focus_neighbor_top = anterior
		b.focus_neighbor_left = anterior
		b.focus_neighbor_bottom = proximo
		b.focus_neighbor_right = proximo


func _ao_focar(c: Control) -> void:
	if not _aberto or c == null or _fundo.is_ancestor_of(c):
		return
	if get_tree().paused or Game.pausa_manual():
		return
	var lista := _focaveis()
	if not lista.is_empty():
		lista[0].grab_focus.call_deferred()


func _rotulo(texto: String, variacao: String) -> Label:
	var l := Label.new()
	l.text = texto
	l.theme_type_variation = variacao
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _uma_linha(l: Label) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS


func _botao(nome: String, texto: String, acao: Callable, variacao: String) -> Button:
	var b := Button.new()
	b.name = nome
	b.text = texto
	b.theme_type_variation = variacao
	b.custom_minimum_size = Vector2(0, 30)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(acao)
	return b


func _botao_rodape(nome: String, texto: String, acao: Callable, principal: bool) -> Button:
	var b := _botao(nome, texto, acao, "EntradaPrincipal" if principal else "EntradaSecundarioBotao")
	b.custom_minimum_size = Vector2(120 if not principal else 160, 30)
	_rodape.add_child(b)
	return b
