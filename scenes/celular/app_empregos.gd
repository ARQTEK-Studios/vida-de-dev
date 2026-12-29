extends AppCelular
## App Contratos V2 (ADR 0017, revisão 2026-12-27; prancha em referencia/contratos_v2/).
## Painel cheio 584×354: cabeçalho, abas Meus contratos / Propostas, corpo e rodapé fixo
## (Voltar, Abrir expediente, Fechar painel). Os dados vêm de ContratosV2 (só leitura).
## Hoje existe um vínculo por vez; com um contrato o corpo segue a prancha. A lista com
## seleção por id estável já atende dois ou mais vínculos (lote futuro, ainda sem regra).
## Selecionar não grava nada. Aceitar e recusar passam por Game.responder_proposta.

## Interior real de painel.png (chanfros nos cantos): o verificador do Celular V4 exige
## folga de 2 px. Cabeçalho e rodapé ficam recuados dos cantos.
const CABECALHO := Rect2(36, 18, 512, 30)
const ABAS := Rect2(24, 52, 536, 26)
const CORPO := Rect2(24, 82, 536, 192)
const AVISO_RECT := Rect2(28, 277, 528, 16)
const RODAPE := Rect2(40, 296, 504, 32)
const LISTA := Rect2(24, 82, 214, 192)
const DETALHE := Rect2(246, 82, 314, 192)
const ABA_CONTRATOS := "contratos"
const ABA_PROPOSTAS := "propostas"
const ABA_EMPRESA := "empresa"
const ABA_CARREIRA := "carreira"
## Aba Empresa (Lote 5, ADR 0032): só leitura de Empresas.visao, sem atualizar nada.
const EMPRESA_TOPO := Rect2(24, 82, 264, 70)
const EMPRESA_MURAL := Rect2(24, 156, 264, 118)
const EMPRESA_INDICADORES := Rect2(296, 82, 264, 192)

var _aba := ABA_CONTRATOS
var _contratos: Array[Dictionary] = []
var _propostas: Array[Dictionary] = []
var _selecionado := ""
var _proposta_sel := ""
var _forcar_lista := false
var _corpo: Control
var _resumo: Label
var _aviso: Label
var _aba_contratos: Button
var _aba_propostas: Button
var _aba_empresa: Button
var _voltar: Button
var _expediente: Button
var _fechar: Button
var _aceitar: Button
var _recusar: Button
var _cartoes: Dictionary = {}
var _chefe: FiguraPersonagem
var _chefe_y := 0.0
var _tempo := 0.0
var _respondendo := false
var _aviso_disponibilidade := false
var _vendo_salario := false
var _conversar: Button
var _aba_carreira: Button
var _vendo_avaliacao := false
var _foco_carreira: Control
var _vendo_promocao := false
var _cargo_promocao := ""
var _fala_promocao := ""
var _promocao_do_contrato := false


func painel_cheio() -> bool:
	return true


func _ready() -> void:
	size = Vector2(584, 354)
	montar()


func titulo() -> String:
	return "CONTRATOS"


func subtitulo() -> String:
	var e := Game.state.emprego
	if e.is_empty():
		return "Open to boleto"
	return "Início em %s" % GameClock.formatar_data(int(e.get("inicio_dia", 1))) if Game.state.dia < int(e.get("inicio_dia", 1)) else "Contrato ativo"


func montar() -> void:
	_carregar()
	_montar_cabecalho()
	_montar_abas()
	_corpo = Control.new()
	_corpo.name = "Corpo"
	_por(_corpo, Rect2(Vector2.ZERO, size))
	_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso = _rotulo("", 14, TemaCelularV4.CREME)
	_aviso.name = "Aviso"
	_aviso.clip_text = true
	_aviso.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_por(_aviso, AVISO_RECT)
	_montar_rodape()
	_redesenhar()
	if not Game.evento.is_connected(_ao_evento):
		Game.evento.connect(_ao_evento)
	if not Game.tempo_mudou.is_connected(_ao_tempo):
		Game.tempo_mudou.connect(_ao_tempo)
	if not Settings.reduzir_movimento:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func _carregar() -> void:
	_contratos = ContratosV2.contratos(Game.state)
	_propostas = ContratosV2.propostas(Game.state)
	if ContratosV2.contrato(_contratos, _selecionado).is_empty():
		_selecionado = str(_contratos[0]["id"]) if not _contratos.is_empty() else ""
	var achou := false
	for p in _propostas:
		if str(p["id"]) == _proposta_sel:
			achou = true
	if not achou:
		_proposta_sel = str(_propostas[0]["id"]) if not _propostas.is_empty() else ""


# ---------- Moldura ----------

func _montar_cabecalho() -> void:
	var cab := HBoxContainer.new()
	cab.name = "Cabecalho"
	cab.add_theme_constant_override("separation", 8)
	_por(cab, CABECALHO)
	var marca := TextureRect.new()
	marca.texture = load("res://assets/art/ui/celular_v4/glifos/maleta.png")
	marca.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marca.custom_minimum_size = Vector2(24, 24)
	marca.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	marca.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marca.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cab.add_child(marca)
	var t := _rotulo("CONTRATOS", 24, TemaCelularV4.OURO)
	t.name = "Titulo"
	cab.add_child(t)
	_resumo = _rotulo("", 17, TemaCelularV4.VERDE)
	_resumo.name = "Resumo"
	_resumo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_resumo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resumo.clip_text = true
	_resumo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cab.add_child(_resumo)


func _montar_abas() -> void:
	var linha := HBoxContainer.new()
	linha.name = "Abas"
	linha.add_theme_constant_override("separation", 8)
	_por(linha, ABAS)
	_aba_contratos = _botao("", 160, ABAS.size.y)
	_aba_contratos.name = "AbaContratos"
	_aba_contratos.pressed.connect(trocar_aba.bind(ABA_CONTRATOS))
	linha.add_child(_aba_contratos)
	_aba_propostas = _botao("", 160, ABAS.size.y)
	_aba_propostas.name = "AbaPropostas"
	_aba_propostas.pressed.connect(trocar_aba.bind(ABA_PROPOSTAS))
	linha.add_child(_aba_propostas)
	_aba_empresa = _botao("Empresa", 160, ABAS.size.y)
	_aba_empresa.name = "AbaEmpresa"
	_aba_empresa.pressed.connect(trocar_aba.bind(ABA_EMPRESA))
	linha.add_child(_aba_empresa)
	if Desempenho.ativo():
		_aba_carreira = _botao(Desempenho.texto("aba"), 160, ABAS.size.y)
		_aba_carreira.name = "AbaCarreira"
		_aba_carreira.pressed.connect(trocar_aba.bind(ABA_CARREIRA))
		linha.add_child(_aba_carreira)


func _montar_rodape() -> void:
	var linha := HBoxContainer.new()
	linha.name = "Rodape"
	linha.add_theme_constant_override("separation", 12)
	_por(linha, RODAPE)
	_voltar = _botao("Voltar", 120, RODAPE.size.y)
	_voltar.name = "Voltar"
	_voltar.icon = load("res://assets/art/ui/celular_v4/glifos/voltar.png")
	_voltar.add_theme_constant_override("icon_max_width", 16)
	_voltar.pressed.connect(_ao_voltar)
	linha.add_child(_voltar)
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	espaco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(espaco)
	_expediente = _botao("Abrir expediente ›", 196, RODAPE.size.y, true)
	_expediente.name = "AbrirExpediente"
	_expediente.pressed.connect(_abrir_expediente)
	linha.add_child(_expediente)
	_fechar = _botao("Fechar painel", 160, RODAPE.size.y)
	_fechar.name = "FecharPainel"
	_fechar.pressed.connect(_fechar_painel)
	linha.add_child(_fechar)


# ---------- Estado da tela ----------

func trocar_aba(aba: String) -> void:
	if aba == _aba:
		return
	_aba = aba
	_vendo_salario = false
	_vendo_avaliacao = false
	_vendo_promocao = false
	_promocao_do_contrato = false
	_redesenhar()
	var foco := primeiro_foco()
	if foco:
		foco.grab_focus()


func aba() -> String:
	return _aba


## Troca o contrato mostrado pelo id estável. Não consome tempo, energia nem confiança.
func selecionar(id: String) -> void:
	if ContratosV2.contrato(_contratos, id).is_empty() or id == _selecionado:
		return
	_selecionado = id
	_redesenhar()


func selecionar_proposta(id: String) -> void:
	if id == _proposta_sel:
		return
	_proposta_sel = id
	_redesenhar()


func selecionado() -> String:
	return _selecionado


func proposta_selecionada() -> String:
	return _proposta_sel


## Só para o verificador e o lote futuro: mostra uma lista já montada (vários vínculos).
func mostrar_contratos(lista: Array[Dictionary]) -> void:
	_contratos = lista
	_forcar_lista = true
	_selecionado = str(lista[0]["id"]) if not lista.is_empty() else ""
	_aba = ABA_CONTRATOS
	_redesenhar()


func _redesenhar() -> void:
	# A lista tem rolagem própria: selecionar redesenha o corpo, mas não volta ao topo.
	var rolagem_ant := -1
	var antiga := _corpo.find_child("ListaContratos" if _aba == ABA_CONTRATOS else "ListaPropostas", false, false) as ScrollContainer
	if antiga != null:
		rolagem_ant = antiga.scroll_vertical
	for filho in _corpo.get_children():
		_corpo.remove_child(filho)
		filho.queue_free()
	_cartoes.clear()
	_chefe = null
	_aceitar = null
	_recusar = null
	_conversar = null
	_foco_carreira = null
	_aviso.text = ""
	_aviso.tooltip_text = ""
	_aviso_disponibilidade = false
	TemaCelularV4.aplicar(_aba_contratos, _aba == ABA_CONTRATOS)
	TemaCelularV4.aplicar(_aba_propostas, _aba == ABA_PROPOSTAS)
	if _aba == ABA_EMPRESA and not mostra_empresa():
		_aba = ABA_CONTRATOS
	_aba_empresa.visible = mostra_empresa()
	TemaCelularV4.aplicar(_aba_empresa, _aba == ABA_EMPRESA)
	if _aba_carreira != null:
		if _aba == ABA_CARREIRA and not mostra_carreira():
			_aba = ABA_CONTRATOS
			_vendo_avaliacao = false
			_vendo_promocao = false
			TemaCelularV4.aplicar(_aba_contratos, true)
		_aba_carreira.visible = mostra_carreira()
		TemaCelularV4.aplicar(_aba_carreira, _aba == ABA_CARREIRA)
		var quatro := _aba_carreira.visible and _aba_empresa.visible
		for b: Button in [_aba_contratos, _aba_propostas, _aba_empresa, _aba_carreira]:
			b.custom_minimum_size.x = 128 if quatro else 160
			b.add_theme_font_size_override("font_size", 15 if quatro else 17)
	_aba_contratos.text = "Meus contratos" if _contratos.size() <= 1 else "Meus contratos (%d)" % _contratos.size()
	_aba_propostas.text = "Propostas" if _propostas.is_empty() else "Propostas (%d)" % _propostas.size()
	_atualizar_resumo()
	if _aba == ABA_CONTRATOS:
		_montar_contratos()
	elif _aba == ABA_EMPRESA:
		_montar_empresa()
	elif _aba == ABA_CARREIRA:
		_montar_carreira()
	else:
		_montar_propostas()
	_atualizar_expediente()
	if rolagem_ant >= 0:
		var nova := _corpo.find_child("ListaContratos" if _aba == ABA_CONTRATOS else "ListaPropostas", false, false) as ScrollContainer
		if nova != null:
			nova.set_deferred("scroll_vertical", rolagem_ant)


func _atualizar_resumo() -> void:
	var ativos := ContratosV2.ativos(_contratos)
	if _contratos.is_empty():
		_resumo.text = "Sem contrato"
		_resumo.add_theme_color_override("font_color", TemaCelularV4.LILAS)
	elif _contratos.size() == 1:
		var c: Dictionary = _contratos[0]
		var ativo := str(c["status"]) == ContratosV2.STATUS_ATIVO
		_resumo.text = "● Contrato ativo · Total %s/mês" % _moeda(ContratosV2.total_contratado(_contratos)) if ativo else "● Começa em %s · Total %s/mês" % [GameClock.formatar_data_curta(int(c["inicio_dia"])), _moeda(ContratosV2.total_contratado(_contratos))]
		_resumo.add_theme_color_override("font_color", TemaCelularV4.VERDE if ativo else TemaCelularV4.OURO)
	else:
		_resumo.text = "● %d ativo%s · %s/mês" % [ativos, "" if ativos == 1 else "s", _moeda(ContratosV2.total_contratado(_contratos))]
		_resumo.add_theme_color_override("font_color", TemaCelularV4.VERDE)
	_resumo.tooltip_text = "Remuneração mensal contratada: %s (bruto do contrato, não é saldo)" % _moeda(ContratosV2.total_contratado(_contratos))


func _atualizar_expediente() -> void:
	var motivo := ContratosV2.motivo_expediente(Game.state, _contratos, _selecionado)
	var disponibilidade := ""
	var cor := TemaCelularV4.VERDE
	if not _contratos.is_empty() and not _selecionado.is_empty():
		var controlador := Game.get_node_or_null("EntradaTrabalho")
		var contexto_selecionado: GameState = null
		if controlador != null:
			contexto_selecionado = controlador.call("contexto_do_contrato", _selecionado) as GameState
		else:
			contexto_selecionado = EntradaTrabalho.contexto(EntradaTrabalho.contextos(Game.state), _selecionado)
		if contexto_selecionado != null:
			var e := EntradaTrabalho.consultar(contexto_selecionado, _selecionado)
			if str(e["estado"]) in [EntradaTrabalho.DISPONIVEL, EntradaTrabalho.CONTINUAR]:
				motivo = ""
				disponibilidade = "%s · %s" % [str(e["motivo"]), str(e["modalidade"])]
			else:
				if motivo.is_empty() or str(e["estado"]) == EntradaTrabalho.INATIVO:
					motivo = str(e["motivo"])
				var proximo := EntradaTrabalho.texto_proximo(e.get("proximo", {}), Game.state.dia)
				disponibilidade = motivo
				if not proximo.is_empty() and str(e["estado"]) != EntradaTrabalho.INATIVO:
					disponibilidade += " " + proximo
				cor = TemaCelularV4.OURO
		elif _forcar_lista:
			motivo = "Vários vínculos ainda não abrem expediente (lote futuro)."
	_expediente.disabled = not motivo.is_empty()
	_expediente.tooltip_text = motivo if not motivo.is_empty() else "Abre o expediente deste contrato."
	if _aba == ABA_CONTRATOS and not _contratos.is_empty() and not disponibilidade.is_empty():
		if _aviso.text.is_empty() or _aviso_disponibilidade:
			# Com vários contratos, o aviso de sobreposição continua visível quando há entrada disponível.
			if _contratos.size() > 1 and motivo.is_empty():
				return
			_mostrar_aviso(disponibilidade, cor)
			_aviso_disponibilidade = true


func _atualizar_disponibilidade_tempo() -> void:
	if not is_inside_tree() or _aviso == null:
		return
	if _aviso_disponibilidade:
		_aviso.text = ""
		_aviso_disponibilidade = false
	_atualizar_expediente()


func motivo_expediente() -> String:
	return _expediente.tooltip_text if _expediente.disabled else ""


## Gancho do celular (Celular.avisar): no painel cheio, o aviso vai para a linha do app em
## vez de flutuar por cima dela.
func mostrar_aviso(texto: String) -> void:
	_mostrar_aviso(texto, TemaCelularV4.CREME)


func _mostrar_aviso(texto: String, cor: Color) -> void:
	_aviso_disponibilidade = false
	_aviso.text = texto
	_aviso.tooltip_text = texto
	_aviso.add_theme_color_override("font_color", cor)


# ---------- Meus contratos ----------

func _montar_contratos() -> void:
	if _contratos.is_empty():
		_vazio(ContratosV2.frase("sem_contrato", str(Game.state.dia)),
			"Procure vagas no Linkadão. Quando uma proposta chegar, ela aparece em Propostas.")
		return
	if _vendo_salario and NegociacaoSalarial.ativa() and not Game.state.emprego.is_empty():
		_montar_salario()
		return
	_vendo_salario = false
	if _contratos.size() == 1:
		_montar_unico(_contratos[0])
	else:
		_montar_varios()


## Prancha: cartão principal, Jornada | Contrato, gestor.
func _montar_unico(c: Dictionary) -> void:
	_cartao_principal(_corpo, Rect2(CORPO.position, Vector2(CORPO.size.x, 60)), c, true)
	var y := CORPO.position.y + 64.0
	_cartao_jornada(_corpo, Rect2(CORPO.position.x, y, 264, 60), c)
	_cartao_contrato(_corpo, Rect2(CORPO.position.x + 272, y, 264, 60), c)
	_cartao_gestor(_corpo, Rect2(CORPO.position.x, y + 64, CORPO.size.x, 64), c)


## Dois ou mais vínculos: coluna com rolagem própria e detalhe do selecionado.
func _montar_varios() -> void:
	var col := _rolagem("ListaContratos", LISTA)
	for item in _contratos:
		col.add_child(_cartao_lista(item))
	var c := ContratosV2.contrato(_contratos, _selecionado)
	var com_acoes := _tem_acoes_rpg(c)
	var det := _rolagem("DetalheContrato", Rect2(DETALHE.position, Vector2(DETALHE.size.x, DETALHE.size.y - (34 if com_acoes else 0))))
	var w := DETALHE.size.x - 10
	det.add_child(_caixa_fluxo(_cartao_principal, c, Vector2(w, 60)))
	det.add_child(_caixa_fluxo(_cartao_jornada, c, Vector2(w, 62)))
	det.add_child(_caixa_fluxo(_cartao_contrato, c, Vector2(w, 62)))
	det.add_child(_caixa_fluxo(_cartao_gestor, c, Vector2(w, 64)))
	var sobre := ContratosV2.sobreposicoes(_contratos)
	if not sobre.is_empty():
		_mostrar_aviso("%s %s" % [ContratosV2.frase("sobreposicao", ""), sobre[0]], TemaCelularV4.CORAL)
	else:
		_mostrar_aviso(ContratosV2.frase("varios", _selecionado), TemaCelularV4.LILAS)
	if com_acoes:
		_montar_acoes_rpg(_corpo, Rect2(DETALHE.position.x, DETALHE.end.y - 28, DETALHE.size.x, 28))


# ---------- Ações do RPG Social e negociação salarial (ADR 0034 e 0035) ----------

## Só o vínculo ativo real recebe as ações; vínculos de demonstração ficam sem elas.
func _tem_acoes_rpg(c: Dictionary) -> bool:
	if c.is_empty() or Game.state.emprego.is_empty() or str(c.get("status", "")) != ContratosV2.STATUS_ATIVO:
		return false
	if str(c.get("id", "")) != NegociacaoSalarial.contrato_id(Game.state):
		return false
	return BancoHoras.ativa() or NegociacaoSalarial.ativa() or Promocoes.ativa()


func _montar_acoes_rpg(pai: Control, r: Rect2) -> void:
	var acoes := HBoxContainer.new()
	acoes.name = "AcoesRpg"
	acoes.add_theme_constant_override("separation", 6)
	_por_em(pai, acoes, r)
	if BancoHoras.ativa():
		var banco := _botao("Banco de horas", 0, r.size.y)
		banco.name = "BancoHoras"
		banco.add_theme_font_size_override("font_size", 15)
		banco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		banco.pressed.connect(func():
			var ui := Game.get_node_or_null("ControladorJornada")
			if ui:
				ui.abrir_banco())
		acoes.add_child(banco)
	if NegociacaoSalarial.ativa():
		var salario := _botao(NegociacaoSalarial.texto("botao"), 0, r.size.y)
		salario.name = "NegociarSalario"
		salario.add_theme_font_size_override("font_size", 15)
		salario.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		salario.pressed.connect(abrir_salario)
		acoes.add_child(salario)
	if Promocoes.ativa():
		var promo := _botao(Promocoes.texto("botao"), 0, r.size.y)
		promo.name = "Promocao"
		promo.add_theme_font_size_override("font_size", 15)
		promo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		promo.pressed.connect(abrir_promocao.bind(true))
		acoes.add_child(promo)
		if acoes.get_child_count() == 3:
			acoes.add_theme_constant_override("separation", 4)
			for b in acoes.get_children():
				var bt := b as Button
				bt.add_theme_font_size_override("font_size", 14)
				var fonte := bt.get_theme_font("font")
				bt.size_flags_stretch_ratio = fonte.get_string_size(bt.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16


func abrir_salario() -> void:
	_vendo_salario = true
	_redesenhar()
	var foco := primeiro_foco()
	if foco:
		foco.grab_focus()


func _montar_salario() -> void:
	var s: GameState = Game.state
	var r := NegociacaoSalarial.resumo(s)
	var u: Dictionary = r["ultima"]
	var p := _painel(_corpo, Rect2(CORPO.position, Vector2(CORPO.size.x, CORPO.size.y - 34)), "PainelSalario")
	var largura := p.size.x - 24
	_linha(p, NegociacaoSalarial.texto("titulo"), Rect2(12, 4, largura, 22), 19, TemaCelularV4.OURO).name = "TituloSalario"
	_linha(p, "Salário atual · %s/mês" % _moeda(int(r["salario"])), Rect2(12, 28, largura, 18), 16, TemaCelularV4.CREME).name = "SalarioAtual"
	var ultima := "Última negociação · nenhuma" if u.is_empty() else "Última negociação · %s" % GameClock.formatar_data(int(u["dia"]))
	_linha(p, ultima, Rect2(12, 46, largura, 18), 16, TemaCelularV4.CREME).name = "UltimaNegociacao"
	var disponivel := bool(r["disponivel"])
	var disp := "Disponível para solicitar reajuste" if disponivel else str(r["motivo"])
	_linha(p, disp, Rect2(12, 64, largura, 18), 16, TemaCelularV4.VERDE if disponivel else TemaCelularV4.OURO).name = "DisponibilidadeSalario"
	var detalhe := "Você pode pedir reajuste a cada %d dias. O novo salário vale a partir do próximo ciclo de pagamento." % int(NegociacaoSalarial.dados().get("cooldown_dias", 90))
	if not u.is_empty():
		var antes := int(u["salario_antes"])
		var depois := int(u["salario_depois"])
		detalhe = "Resultado · %s" % NegociacaoSalarial.texto(str(u["categoria"]))
		if depois > antes and u.has("substituido_por"):
			detalhe += "\n" + Promocoes.texto("reajuste_substituido")
		elif depois > antes:
			var quando := "em vigor desde" if bool(u.get("aplicado", false)) else "vigência em"
			detalhe += "\nNovo salário · %s/mês (+%s) · %s %s" % [_moeda(depois), NegociacaoSalarial.percentual_texto(antes, depois), quando,
				GameClock.formatar_data(int(u["vigencia_dia"]))]
			detalhe += "\nPrimeiro pagamento com o novo valor · %s" % GameClock.formatar_data(int(u["pagamento_dia"]))
		else:
			detalhe += "\nSalário mantido em %s/mês" % _moeda(antes)
			if int(u.get("confianca", 0)) < 0:
				detalhe += " · confiança do gestor %d" % int(u["confianca"])
	var res := _rotulo(detalhe, 15, TemaCelularV4.LILAS)
	res.name = "ResultadoNegociacao"
	res.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	res.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	res.clip_text = true
	res.custom_minimum_size = Vector2(largura, 0)
	_por_em(p, res, Rect2(12, 86, largura, p.size.y - 90))
	var acoes := HBoxContainer.new()
	acoes.name = "AcoesSalario"
	acoes.add_theme_constant_override("separation", 8)
	_por_em(_corpo, acoes, Rect2(CORPO.position.x, CORPO.end.y - 28, CORPO.size.x, 28))
	var voltar_contrato := _botao("Ver contrato", 0, 28)
	voltar_contrato.name = "VerContrato"
	voltar_contrato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	voltar_contrato.pressed.connect(_fechar_salario)
	acoes.add_child(voltar_contrato)
	_conversar = _botao(NegociacaoSalarial.texto("conversar"), 0, 28, true)
	_conversar.name = "ConversarGestor"
	_conversar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_conversar.disabled = not disponivel
	_conversar.tooltip_text = "" if disponivel else str(r["motivo"])
	_conversar.pressed.connect(_conversar_salario)
	acoes.add_child(_conversar)


func _fechar_salario() -> void:
	_vendo_salario = false
	_redesenhar()
	var b := _corpo.find_child("NegociarSalario", true, false) as Control
	if b:
		b.grab_focus()


func _conversar_salario() -> void:
	var ui := Game.get_node_or_null("ControladorJornada")
	if ui == null:
		return
	if ui.abrir_salario(_depois_da_chamada) == null:
		_redesenhar()


func _depois_da_chamada() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_vendo_salario = true
	if not _forcar_lista:
		_carregar()
	_redesenhar()
	var foco := primeiro_foco()
	if foco:
		foco.grab_focus()


func _caixa_fluxo(montar_cartao: Callable, c: Dictionary, tam: Vector2) -> Control:
	var caixa := Control.new()
	caixa.custom_minimum_size = tam
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	montar_cartao.call(caixa, Rect2(Vector2.ZERO, tam), c)
	return caixa


func _cartao_lista(c: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Contrato_" + str(c["id"])
	b.custom_minimum_size = Vector2(LISTA.size.x - 10, 58)
	b.focus_mode = Control.FOCUS_ALL
	b.clip_contents = true
	var sel := str(c["id"]) == _selecionado
	TemaCelularV4.aplicar(b)
	b.add_theme_stylebox_override("normal", TemaCelularV4.caixa(TemaCelularV4.CARD, TemaCelularV4.OURO if sel else TemaCelularV4.LILAS, 2 if sel else 1))
	b.pressed.connect(selecionar.bind(str(c["id"])))
	var logo := _logo(c)
	logo.position = Vector2(6, 6)
	b.add_child(logo)
	_linha(b, str(c["empresa"]), Rect2(44, 3, 156, 18), 17, TemaCelularV4.CREME)
	_linha(b, str(c["cargo"]), Rect2(44, 20, 156, 16), 14, TemaCelularV4.AZUL)
	_linha(b, "%s · %s %s" % [_moeda(int(c["salario"])), c["regime"], c["modalidade"]], Rect2(44, 37, 156, 16), 14, TemaCelularV4.OURO)
	_cartoes[str(c["id"])] = b
	return b


func _cartao_principal(pai: Control, r: Rect2, c: Dictionary, largo := false) -> void:
	var p := _painel(pai, r, "CartaoPrincipal")
	var caixa_logo := _painel(p, Rect2(8, (r.size.y - 44) / 2.0, 44, 44), "CaixaLogo")
	var logo := _logo(c)
	logo.position = Vector2(6, 6)
	caixa_logo.add_child(logo)
	var salario_w := 150.0 if largo else 0.0
	var texto_w := r.size.x - 62 - salario_w - 8
	var empresa := _linha(p, str(c["empresa"]), Rect2(60, 3, texto_w, 22), 21, TemaCelularV4.CREME)
	empresa.name = "Empresa"
	var cargo := _linha(p, str(c["cargo"]), Rect2(60, 22, texto_w, 18), 16, TemaCelularV4.AZUL)
	cargo.name = "Cargo"
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 6)
	chips.position = Vector2(60, 41)
	chips.size = Vector2(texto_w, 16)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(chips)
	chips.add_child(_chip(str(c["regime"])))
	chips.add_child(_chip(str(c["modalidade"])))
	if largo:
		var div := ColorRect.new()
		div.color = TemaCelularV4.LILAS
		div.position = Vector2(r.size.x - salario_w - 8, 8)
		div.size = Vector2(1, r.size.y - 16)
		div.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(div)
		var valor := _linha(p, _moeda(int(c["salario"])), Rect2(r.size.x - salario_w, 6, salario_w - 10, 26), 24, TemaCelularV4.OURO)
		valor.name = "Salario"
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var mes := _linha(p, "/ mês", Rect2(r.size.x - salario_w, 32, salario_w - 10, 18), 16, TemaCelularV4.CREME)
		mes.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		chips.add_child(_chip(_moeda(int(c["salario"])) + "/mês", TemaCelularV4.OURO))


func _cartao_jornada(pai: Control, r: Rect2, c: Dictionary) -> void:
	var p := _painel(pai, r, "CartaoJornada")
	_glifo(p, "calendario", Vector2(8, 6))
	_linha(p, "Jornada", Rect2(30, 2, r.size.x - 36, 20), 18, TemaCelularV4.CREME)
	var horario := _linha(p, "%s · %s" % [ContratosV2.texto_dias(c.get("dias", [])), ContratosV2.texto_horario(c)], Rect2(30, 21, r.size.x - 36, 18), 16, TemaCelularV4.CREME)
	horario.name = "Horario"
	var f := _linha(p, ContratosV2.frase("jornada", str(c["id"])), Rect2(30, 39, r.size.x - 36, 18), 13, TemaCelularV4.LILAS)
	f.name = "FraseJornada"


func _cartao_contrato(pai: Control, r: Rect2, c: Dictionary) -> void:
	var p := _painel(pai, r, "CartaoContrato")
	_glifo(p, "prancheta", Vector2(8, 6))
	_linha(p, "Contrato", Rect2(30, 2, r.size.x - 36, 20), 18, TemaCelularV4.CREME)
	var inicio := _linha(p, "Início · %s" % GameClock.formatar_data(int(c["inicio_dia"])), Rect2(30, 21, r.size.x - 36, 18), 16, TemaCelularV4.CREME)
	inicio.name = "Inicio"
	var ativo := str(c["status"]) == ContratosV2.STATUS_ATIVO
	var st := _linha(p, "Vínculo · %s · %s" % [c["regime"], "Ativo" if ativo else "Aguardando início"], Rect2(30, 39, r.size.x - 36, 18), 15,
		TemaCelularV4.VERDE if ativo else TemaCelularV4.OURO)
	st.name = "Status"


func _cartao_gestor(pai: Control, r: Rect2, c: Dictionary) -> void:
	var p := _painel(pai, r, "CartaoGestor")
	var pessoa := Catalogo.chefe(str(c.get("chefe", "")))
	var slot := _painel(p, Rect2(8, 4, 52, r.size.y - 8), "Retrato")
	slot.clip_contents = true
	var fig := FiguraPersonagem.new()
	fig.name = "Gestor"
	fig.definir(pessoa["aparencia"].duplicate(true))
	fig.definir_base(Expressoes.do_cargo(str(pessoa.get("cargo", ""))))
	fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(fig)
	fig.position = fig.posicao_do_rosto(slot.size).floor()
	if _chefe == null:
		_chefe = fig
		_chefe_y = fig.position.y
	var x := 70.0
	var texto_w := r.size.x - x - 8
	if pai == _corpo and _tem_acoes_rpg(c):
		var acoes_w := 264.0 if BancoHoras.ativa() and NegociacaoSalarial.ativa() else 140.0
		if Promocoes.ativa():
			var n := 1 + int(BancoHoras.ativa()) + int(NegociacaoSalarial.ativa())
			acoes_w = [0.0, 140.0, 240.0, 300.0][n]
		_montar_acoes_rpg(p, Rect2(r.size.x - acoes_w - 8, (r.size.y - 30) / 2.0, acoes_w, 30))
		texto_w -= acoes_w + 8
	var nome := _linha(p, "%s · %s" % [pessoa["nome"], pessoa["cargo"]], Rect2(x, 4, texto_w, 20), 18, TemaCelularV4.CREME)
	nome.name = "NomeGestor"
	var frase := _rotulo("“%s”" % pessoa["saudacao"], 15, TemaCelularV4.CREME)
	frase.name = "FraseGestor"
	frase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	frase.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	frase.clip_text = true
	frase.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	frase.max_lines_visible = 2
	frase.custom_minimum_size = Vector2(texto_w, 0)
	frase.tooltip_text = frase.text
	frase.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(frase)
	frase.position = Vector2(x, 24)
	frase.size = Vector2(texto_w, r.size.y - 28)


# ---------- Empresa (Lote 5) ----------

## A aba aparece com a flag ligada e um contrato selecionado.
func mostra_empresa() -> bool:
	return Empresas.ativa() and not ContratosV2.contrato(_contratos, _selecionado).is_empty()


func empresa_mostrada() -> Dictionary:
	var c := ContratosV2.contrato(_contratos, _selecionado)
	if c.is_empty():
		return {}
	return Empresas.visao(Game.state, Empresas.id_de(str(c.get("empresa", "")), str(c.get("empresa_id", ""))))


func _montar_empresa() -> void:
	var c := ContratosV2.contrato(_contratos, _selecionado)
	var v := empresa_mostrada()
	if v.is_empty():
		_vazio("Empresa sem ficha", "Esta empresa ainda não tem dados corporativos.")
		return
	var topo := _painel(_corpo, EMPRESA_TOPO, "CartaoEmpresa")
	var caixa_logo := _painel(topo, Rect2(8, 13, 44, 44), "CaixaLogo")
	var logo := _logo(c)
	logo.position = Vector2(6, 6)
	caixa_logo.add_child(logo)
	var nome := _linha(topo, str(v["nome"]), Rect2(60, 0, 196, 21), 21, TemaCelularV4.CREME)
	nome.name = "NomeEmpresa"
	var perfil := _linha(topo, "%s · %s" % [v["perfil"], v["economia"]], Rect2(60, 20, 196, 16), 15, TemaCelularV4.AZUL)
	perfil.name = "PerfilEmpresa"
	perfil.tooltip_text = str(v["descricao"])
	var sit := _rotulo(str(v["situacao"]), 13, TemaCelularV4.OURO)
	sit.name = "Situacao"
	sit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sit.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	sit.clip_text = true
	sit.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sit.max_lines_visible = 2
	sit.tooltip_text = sit.text
	sit.mouse_filter = Control.MOUSE_FILTER_PASS
	_por_em(topo, sit, Rect2(60, 36, 196, 32))
	_montar_mural(v)
	_montar_indicadores(v)
	_mostrar_aviso(str(v["descricao"]), TemaCelularV4.LILAS)


func _montar_mural(v: Dictionary) -> void:
	var p := _painel(_corpo, EMPRESA_MURAL, "MuralEmpresa")
	_glifo(p, "prancheta", Vector2(8, 5))
	_linha(p, "Comunicados internos", Rect2(30, 1, EMPRESA_MURAL.size.x - 36, 22), 17, TemaCelularV4.CREME)
	var rol := ScrollContainer.new()
	rol.name = "ListaComunicados"
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_por_em(p, rol, Rect2(6, 24, EMPRESA_MURAL.size.x - 10, EMPRESA_MURAL.size.y - 28))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rol.add_child(col)
	var hist: Array = v["historico"]
	if hist.is_empty():
		var nada := _rotulo("Nenhum comunicado. O silêncio corporativo também é uma estratégia.", 14, TemaCelularV4.LILAS)
		nada.name = "SemComunicados"
		nada.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nada.custom_minimum_size = Vector2(EMPRESA_MURAL.size.x - 24, 0)
		col.add_child(nada)
		return
	for i in hist.size():
		var h: Dictionary = hist[i]
		var data := _rotulo("%s · %s" % [GameClock.formatar_data(int(h["dia"])), h["nome"]], 13, TemaCelularV4.OURO)
		data.name = "Data_%d" % i
		data.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		data.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		data.custom_minimum_size = Vector2(EMPRESA_MURAL.size.x - 24, 0)
		col.add_child(data)
		var item := _rotulo(str(h["frase"]), 14, TemaCelularV4.CREME)
		item.name = "Comunicado_%d" % i
		item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		item.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		item.custom_minimum_size = Vector2(EMPRESA_MURAL.size.x - 24, 0)
		col.add_child(item)


func _montar_indicadores(v: Dictionary) -> void:
	var p := _painel(_corpo, EMPRESA_INDICADORES, "IndicadoresEmpresa")
	_glifo(p, "calendario", Vector2(8, 5))
	_linha(p, "Indicadores", Rect2(30, 1, 150, 22), 17, TemaCelularV4.CREME)
	var lista: Array = v["indicadores"]
	for i in lista.size():
		var ind: Dictionary = lista[i]
		var y := 26.0 + i * 27.0
		var valor := int(ind["valor"])
		var inverso := bool(ind["inverso"])
		var bom := 100 - valor if inverso else valor
		var cor := TemaCelularV4.VERDE if bom >= 60 else (TemaCelularV4.OURO if bom >= 35 else TemaCelularV4.CORAL)
		var rotulo := str(ind["nome"]) + (" (menor é melhor)" if inverso else "")
		var nome := _linha(p, rotulo, Rect2(10, y, 196, 16), 14, TemaCelularV4.CREME)
		nome.name = "Nome_" + str(ind["id"])
		var num := _linha(p, str(valor), Rect2(206, y, 48, 16), 14, cor)
		num.name = "Valor_" + str(ind["id"])
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var trilho := ColorRect.new()
		trilho.name = "Trilho_" + str(ind["id"])
		trilho.color = TemaCelularV4.CARD
		trilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_por_em(p, trilho, Rect2(10, y + 17, 244, 6))
		var barra := ColorRect.new()
		barra.name = "Barra_" + str(ind["id"])
		barra.color = cor
		barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_por_em(p, barra, Rect2(10, y + 17, roundf(244.0 * valor / 100.0), 6))


# ---------- Carreira e desempenho (sublote 6A, ADR 0036) ----------

## Só o vínculo real tem painel de carreira. A leitura não grava nada.
func mostra_carreira() -> bool:
	if not Desempenho.ativo() or Game.state.emprego.is_empty():
		return false
	var c := ContratosV2.contrato(_contratos, _selecionado)
	return not c.is_empty() and str(c.get("id", "")) == Desempenho.contrato_id(Game.state)


func _cor_desempenho(valor: int) -> Color:
	return TemaCelularV4.VERDE if valor >= 60 else (TemaCelularV4.OURO if valor >= 40 else TemaCelularV4.CORAL)


func _dias_texto(dias: int) -> String:
	return Desempenho.texto("dia") if dias == 1 else Desempenho.texto("dias") % dias


func _barra_desempenho(pai: Control, r: Rect2, valor: int, nome: String) -> void:
	var trilho := ColorRect.new()
	trilho.name = "Trilho_" + nome
	trilho.color = TemaCelularV4.CARD
	trilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por_em(pai, trilho, r)
	var barra := ColorRect.new()
	barra.name = "Barra_" + nome
	barra.color = _cor_desempenho(valor)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por_em(pai, barra, Rect2(r.position, Vector2(roundf(r.size.x * valor / 100.0), r.size.y)))


func _montar_carreira() -> void:
	var a := Desempenho.avaliar(Game.state)
	if _vendo_avaliacao:
		_montar_avaliacao(a)
		return
	if _vendo_promocao and Promocoes.ativa():
		_montar_promocao(a)
		return
	_vendo_promocao = false
	var altura := CORPO.size.y - 34
	var dados := _painel(_corpo, Rect2(CORPO.position, Vector2(300, altura)), "PainelCarreira")
	_linha(dados, Desempenho.texto("titulo"), Rect2(12, 4, 276, 22), 19, TemaCelularV4.OURO).name = "TituloCarreira"
	var campos := [
		["CargoAtual", "cargo", str(a["cargo"])],
		["SalarioCarreira", "salario", Desempenho.texto("mensal") % _moeda(int(a["salario"]))],
		["TempoEmpresa", "tempo_empresa", _dias_texto(int(a["dias"]))],
	]
	for i in campos.size():
		var campo: Array = campos[i]
		var y := 28.0 + i * 36.0
		_linha(dados, Desempenho.texto(str(campo[1])), Rect2(12, y, 276, 16), 14, TemaCelularV4.LILAS)
		_linha(dados, str(campo[2]), Rect2(12, y + 15, 276, 20), 18, TemaCelularV4.CREME).name = str(campo[0])
	var ultima: Dictionary = a["ultima_sprint"]
	var hist := Desempenho.texto("sem_historico")
	if not ultima.is_empty():
		hist = Desempenho.texto("historico") % [int(ultima["numero"]), Desempenho.texto("cumprida" if bool(ultima["cumprida"]) else "perdida")]
	_linha(dados, hist, Rect2(12, altura - 20, 276, 16), 14, TemaCelularV4.AZUL).name = "UltimaSprint"

	var nota := _painel(_corpo, Rect2(CORPO.position.x + 308, CORPO.position.y, CORPO.size.x - 308, altura), "PainelDesempenho")
	var valor := int(a["valor"])
	var w := nota.size.x - 24
	_linha(nota, Desempenho.texto("desempenho"), Rect2(12, 4, w, 22), 19, TemaCelularV4.OURO)
	var num := _linha(nota, Desempenho.texto("nota") % valor, Rect2(12, 36, w, 44), 40, _cor_desempenho(valor))
	num.name = "ValorDesempenho"
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var faixa := _linha(nota, str(a["faixa"]), Rect2(12, 84, w, 20), 18, TemaCelularV4.CREME)
	faixa.name = "FaixaDesempenho"
	faixa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_barra_desempenho(nota, Rect2(12, 116, w, 10), valor, "total")

	var ver := _botao(Desempenho.texto("ver_avaliacao"), 0, 28, true)
	ver.name = "VerAvaliacao"
	ver.pressed.connect(abrir_avaliacao)
	_por_em(_corpo, ver, Rect2(CORPO.position.x, CORPO.end.y - 28, CORPO.size.x, 28))
	_foco_carreira = ver
	_mostrar_aviso(Desempenho.texto("observacao"), TemaCelularV4.LILAS)
	if Promocoes.ativa():
		_complementar_carreira(ver, nota)


func abrir_avaliacao() -> void:
	_vendo_avaliacao = true
	_redesenhar()
	if _foco_carreira:
		_foco_carreira.grab_focus()


func _fechar_avaliacao() -> void:
	_vendo_avaliacao = false
	_redesenhar()
	if _foco_carreira:
		_foco_carreira.grab_focus()


func _montar_avaliacao(a: Dictionary) -> void:
	var valor := int(a["valor"])
	var topo := _painel(_corpo, Rect2(CORPO.position, Vector2(CORPO.size.x, 42)), "TopoAvaliacao")
	_linha(topo, Desempenho.texto("avaliacao"), Rect2(10, 2, 360, 20), 18, TemaCelularV4.OURO).name = "TituloAvaliacao"
	var num := _linha(topo, Desempenho.texto("nota") % valor, Rect2(380, 2, 146, 20), 18, _cor_desempenho(valor))
	num.name = "ValorAvaliacao"
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var resumo := Desempenho.texto("resumo_avaliacao") % [str(a["cargo"]),
		Desempenho.texto("mensal") % _moeda(int(a["salario"])), _dias_texto(int(a["dias"]))]
	_linha(topo, resumo, Rect2(10, 21, CORPO.size.x - 20, 18), 15, TemaCelularV4.CREME).name = "ResumoAvaliacao"

	var area := Rect2(CORPO.position.x, CORPO.position.y + 46, CORPO.size.x, CORPO.size.y - 46 - 34)
	var col := _rolagem("ComposicaoDesempenho", area)
	col.add_theme_constant_override("separation", 3)
	var rol := col.get_parent() as ScrollContainer
	rol.follow_focus = true
	var w := area.size.x - 12
	for c: Dictionary in a["componentes"]:
		var id := str(c["id"])
		var linha := Button.new()
		linha.name = "Componente_" + id
		linha.custom_minimum_size = Vector2(w, 40)
		linha.focus_mode = Control.FOCUS_ALL
		linha.clip_contents = true
		linha.tooltip_text = str(c["detalhe"])
		TemaCelularV4.aplicar(linha)
		linha.add_theme_stylebox_override("normal", TemaCelularV4.caixa(TemaCelularV4.FUNDO, TemaCelularV4.LILAS, 1))
		var detalhe := str(c["detalhe"])
		linha.focus_entered.connect(func(): _mostrar_aviso(detalhe, TemaCelularV4.CREME))
		linha.pressed.connect(func(): _mostrar_aviso(detalhe, TemaCelularV4.CREME))
		col.add_child(linha)
		var v := int(c["valor"])
		_linha(linha, Desempenho.texto("componente") % [str(c["nome"]), int(c["peso"])], Rect2(8, 2, 250, 18), 16, TemaCelularV4.CREME).name = "Nome"
		_barra_desempenho(linha, Rect2(264, 8, 140, 7), v, id)
		var n := _linha(linha, Desempenho.texto("nota") % v, Rect2(410, 2, w - 418, 18), 16, _cor_desempenho(v))
		n.name = "Valor"
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_linha(linha, str(c["detalhe"]), Rect2(8, 20, w - 16, 17), 14, TemaCelularV4.LILAS).name = "Detalhe"
		if _foco_carreira == null:
			_foco_carreira = linha
	var voltar_carreira := _botao(Desempenho.texto("voltar"), 0, 28)
	voltar_carreira.name = "VoltarCarreira"
	voltar_carreira.pressed.connect(_fechar_avaliacao)
	_por_em(_corpo, voltar_carreira, Rect2(CORPO.position.x, CORPO.end.y - 28, CORPO.size.x, 28))
	_mostrar_aviso(Desempenho.texto("composicao"), TemaCelularV4.LILAS)


# ---------- Promoção (ADR 0037 e 0038) ----------

func _complementar_carreira(ver: Button, nota: Panel) -> void:
	var s: GameState = Game.state
	ver.size.x = (CORPO.size.x - 8) / 2.0
	var r := Promocoes.resumo(s)
	var rotulo := Promocoes.texto("botao")
	if not Promocoes.proposta(s).is_empty():
		rotulo = Promocoes.texto("ver_proposta")
	elif not Promocoes.convite(s).is_empty():
		rotulo = Promocoes.texto("convite_curto")
	var promo := _botao(rotulo, 0, 28, true)
	promo.name = "PromocaoCarreira"
	promo.pressed.connect(abrir_promocao.bind(false))
	_por_em(_corpo, promo, Rect2(CORPO.position.x + ver.size.x + 8, CORPO.end.y - 28, ver.size.x, 28))
	var disp := Promocoes.texto("disponivel") if bool(r["disponivel"]) else str(r["motivo"])
	var pend_curto := NegociacaoSalarial.pendente(s)
	if not Promocoes.proposta(s).is_empty():
		disp = Promocoes.texto("proposta_curta")
	elif pend_curto.has("promocao"):
		disp = Promocoes.texto("vigencia_curta", {"data": GameClock.formatar_data_curta(int(pend_curto["vigencia_dia"]))})
	elif s.dia < int(r["proxima"]):
		disp = Promocoes.texto("disp_curta", {"data": GameClock.formatar_data_curta(int(r["proxima"]))})
	var l := _linha(nota, disp, Rect2(12, 132, nota.size.x - 24, 18), 14, TemaCelularV4.VERDE if bool(r["disponivel"]) else TemaCelularV4.OURO)
	l.name = "DisponibilidadePromocao"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var pend := NegociacaoSalarial.pendente(s)
	if pend.has("promocao"):
		_mostrar_aviso(Promocoes.texto("vigencia_pendente", {"valor": _moeda(int(pend["salario"])),
			"data": GameClock.formatar_data(int(pend["vigencia_dia"]))}), TemaCelularV4.VERDE)
	else:
		var hist := _historico_promocoes()
		if not hist.is_empty():
			_mostrar_aviso(hist, TemaCelularV4.AZUL)


func _historico_promocoes() -> String:
	var partes: Array[String] = []
	for c: Dictionary in Promocoes.estado(Game.state).get("carreira", []):
		partes.append(Promocoes.texto("historico_item", {"de": CatalogoCargos.nome_cargo(str(c["de"])), "para": CatalogoCargos.nome_cargo(str(c["para"]))}))
	return "" if partes.is_empty() else Promocoes.texto("historico", {"lista": " · ".join(partes)})


func abrir_promocao(do_contrato := false) -> void:
	if not Promocoes.ativa() or not mostra_carreira():
		return
	_aba = ABA_CARREIRA
	_vendo_salario = false
	_vendo_avaliacao = false
	_vendo_promocao = true
	_promocao_do_contrato = do_contrato
	_fala_promocao = ""
	var conv := Promocoes.convite(Game.state)
	if not conv.is_empty():
		_cargo_promocao = str(conv["cargo"])
	_redesenhar()
	if _foco_carreira:
		_foco_carreira.grab_focus()


func _fechar_promocao() -> void:
	_vendo_promocao = false
	_fala_promocao = ""
	if _promocao_do_contrato:
		_promocao_do_contrato = false
		_aba = ABA_CONTRATOS
		_redesenhar()
		var b := _corpo.find_child("Promocao", true, false) as Control
		if b:
			b.grab_focus()
		return
	_redesenhar()
	var c := _corpo.find_child("PromocaoCarreira", true, false) as Control
	if c:
		c.grab_focus()


func selecionar_cargo(cargo: String) -> void:
	_cargo_promocao = cargo
	_redesenhar()
	var b := _corpo.find_child("Cargo_" + cargo, true, false) as Control
	if b:
		b.grab_focus()


func _texto_fluxo(pai: Control, nome: String, texto: String, largura: float, cor: Color, tamanho := 15) -> Label:
	var l := _rotulo(texto, tamanho, cor)
	l.name = nome
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size = Vector2(largura, 0)
	pai.add_child(l)
	return l


## Texto longo também rola pelo teclado.
func _rolagem_teclado(rol: ScrollContainer) -> void:
	rol.focus_mode = Control.FOCUS_ALL
	rol.gui_input.connect(func(e: InputEvent):
		if e.is_action_pressed("ui_down", true) and rol.scroll_vertical < int(rol.get_v_scroll_bar().max_value - rol.size.y):
			rol.scroll_vertical += 16
			rol.accept_event()
		elif e.is_action_pressed("ui_up", true) and rol.scroll_vertical > 0:
			rol.scroll_vertical -= 16
			rol.accept_event())


func _acoes_promocao(nome: String) -> HBoxContainer:
	var acoes := HBoxContainer.new()
	acoes.name = nome
	acoes.add_theme_constant_override("separation", 8)
	_por_em(_corpo, acoes, Rect2(CORPO.position.x, CORPO.end.y - 28, CORPO.size.x, 28))
	return acoes


func _acao_promocao(acoes: HBoxContainer, nome: String, texto: String, ao_tocar: Callable, primario := false) -> Button:
	var b := _botao(texto, 0, 28, primario)
	b.name = nome
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(ao_tocar)
	acoes.add_child(b)
	return b


func _montar_promocao(a: Dictionary) -> void:
	var s: GameState = Game.state
	if not Promocoes.proposta(s).is_empty():
		_montar_proposta_promocao()
		return
	var r := Promocoes.resumo(s)
	var cargos: Array = r["cargos"]
	var conv: Dictionary = r["convite"]
	var alvo := {}
	for c: Dictionary in cargos:
		if str(c["cargo"]) == _cargo_promocao:
			alvo = c
	if alvo.is_empty() and not cargos.is_empty():
		alvo = cargos[0]
		_cargo_promocao = str(alvo["cargo"])
	var topo := _painel(_corpo, Rect2(CORPO.position, Vector2(CORPO.size.x, 40)), "TopoPromocao")
	_linha(topo, Promocoes.texto("selecao"), Rect2(10, 1, 200, 20), 18, TemaCelularV4.OURO).name = "TituloPromocao"
	var valor := int(a["valor"])
	var num := _linha(topo, Promocoes.texto("desempenho_atual", {"valor": valor}), Rect2(300, 1, CORPO.size.x - 310, 20), 17, _cor_desempenho(valor))
	num.name = "DesempenhoPromocao"
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_linha(topo, Promocoes.texto("contexto", {"cargo": str(a["cargo"]), "salario": _moeda(int(a["salario"])),
		"dias": _dias_texto(int(a["dias"]))}), Rect2(10, 20, CORPO.size.x - 20, 18), 15, TemaCelularV4.CREME).name = "ContextoPromocao"
	var y := CORPO.position.y + 44
	var h := CORPO.size.y - 44 - 34
	_linha(_corpo, Promocoes.texto("proximos"), Rect2(CORPO.position.x + 2, y - 1, 170, 15), 14, TemaCelularV4.LILAS).name = "TituloCargos"
	var lista := _rolagem("ListaCargos", Rect2(CORPO.position.x, y + 15, 176, h - 15))
	lista.add_theme_constant_override("separation", 2)
	(lista.get_parent() as ScrollContainer).follow_focus = true
	for c: Dictionary in cargos:
		var id := str(c["cargo"])
		var b := Button.new()
		b.name = "Cargo_" + id
		b.custom_minimum_size = Vector2(166, 31)
		b.focus_mode = Control.FOCUS_ALL
		b.clip_contents = true
		TemaCelularV4.aplicar(b)
		var sel := id == _cargo_promocao
		b.add_theme_stylebox_override("normal", TemaCelularV4.caixa(TemaCelularV4.CARD, TemaCelularV4.OURO if sel else TemaCelularV4.LILAS, 2 if sel else 1))
		b.pressed.connect(selecionar_cargo.bind(id))
		lista.add_child(b)
		_linha(b, str(c["nome"]), Rect2(6, 0, 154, 16), 15, TemaCelularV4.CREME).name = "Nome"
		_linha(b, Promocoes.texto("trilha", {"trilha": Promocoes.texto("trilha_" + str(c["trilha"])), "chance": int(c["chance"])}),
			Rect2(6, 15, 100, 14), 13, TemaCelularV4.AZUL).name = "Trilha"
		var op: Dictionary = c["oportunidade"]
		var aberta := bool(op["aberta"]) and not bool(op["restricao"])
		var lo := _linha(b, Promocoes.texto("aberta_curta" if aberta else "fechada_curta"), Rect2(108, 15, 52, 14), 13,
			TemaCelularV4.VERDE if aberta else TemaCelularV4.CORAL)
		lo.name = "Oportunidade"
		lo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if sel:
			_foco_carreira = b
	var det := _painel(_corpo, Rect2(CORPO.position.x + 184, y, CORPO.size.x - 184, h), "DetalhePromocao")
	var col := _rolagem("RequisitosPromocao", Rect2(det.position.x + 8, y + 3, det.size.x - 12, h - 6))
	col.add_theme_constant_override("separation", 0)
	_rolagem_teclado(col.get_parent() as ScrollContainer)
	var w := det.size.x - 24
	var disponivel := bool(r["disponivel"])
	if not conv.is_empty():
		_texto_fluxo(col, "ConvitePromocao", Promocoes.texto("convite", {"data": GameClock.formatar_data(int(conv["prazo_dia"]))}), w, TemaCelularV4.OURO)
	_texto_fluxo(col, "DisponibilidadeSolicitacao", Promocoes.texto("disponivel") if disponivel else str(r["motivo"]), w,
		TemaCelularV4.VERDE if disponivel else TemaCelularV4.OURO)
	if not alvo.is_empty():
		_texto_fluxo(col, "ChancePromocao", Promocoes.texto("chance", {"chance": int(alvo["chance"])}), w, TemaCelularV4.CREME)
		_texto_fluxo(col, "DesempenhoAlvo", Promocoes.texto("desempenho_alvo", {"cargo": str(alvo["nome"]), "valor": int(alvo["desempenho"])}), w, TemaCelularV4.AZUL)
		var op: Dictionary = alvo["oportunidade"]
		var data := GameClock.formatar_data(int(op["ate"]))
		var texto_op := Promocoes.texto("oportunidade_aberta" if bool(op["aberta"]) else "oportunidade_fechada", {"data": data})
		if bool(op["restricao"]):
			texto_op = Promocoes.texto("restricao")
		_texto_fluxo(col, "OportunidadePromocao", texto_op, w, TemaCelularV4.VERDE if bool(op["aberta"]) and not bool(op["restricao"]) else TemaCelularV4.CORAL)
		_texto_fluxo(col, "TituloRequisitos", Promocoes.texto("requisitos"), w, TemaCelularV4.LILAS, 14)
		var grade := GridContainer.new()
		grade.name = "Requisitos"
		grade.columns = 2
		grade.add_theme_constant_override("h_separation", 8)
		grade.add_theme_constant_override("v_separation", 0)
		col.add_child(grade)
		for hab: Dictionary in alvo["habilidades"]:
			var req := _rotulo(Promocoes.texto("requisito", {"nome": str(hab["nome"]), "atual": int(hab["atual"]), "exigido": int(hab["exigido"])}), 14,
				TemaCelularV4.VERDE if bool(hab["atende"]) else TemaCelularV4.CORAL)
			req.name = "Requisito_" + str(hab["id"])
			req.custom_minimum_size = Vector2((w - 8) / 2.0, 16)
			req.clip_text = true
			req.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			req.tooltip_text = req.text
			grade.add_child(req)
	var u: Dictionary = r["ultima"]
	if not u.is_empty():
		var res := str(u["resultado"]) if str(u["categoria"]) == str(u["resultado"]) else "inelegivel"
		_texto_fluxo(col, "UltimaAvaliacao", Promocoes.texto("ultima", {"data": GameClock.formatar_data(int(u["dia"])), "resultado": Promocoes.texto(res)}), w, TemaCelularV4.LILAS, 14)
	var hist := _historico_promocoes()
	if not hist.is_empty():
		_texto_fluxo(col, "HistoricoCarreira", hist, w, TemaCelularV4.LILAS, 14)
	var acoes := _acoes_promocao("AcoesPromocao")
	var voltar_b := _acao_promocao(acoes, "VoltarPromocao", Promocoes.texto("voltar_contrato") if _promocao_do_contrato else Desempenho.texto("voltar"), _fechar_promocao)
	if not conv.is_empty():
		_acao_promocao(acoes, "DispensarConvite", Promocoes.texto("dispensar"), _responder_promocao.bind("dispensar", ""))
	var convidado := not conv.is_empty() and str(conv["cargo"]) == _cargo_promocao
	var pedir := _acao_promocao(acoes, "SolicitarPromocao", Promocoes.texto("participar" if convidado else "solicitar"), _conversar_promocao, true)
	pedir.disabled = not disponivel or alvo.is_empty()
	pedir.tooltip_text = "" if disponivel else str(r["motivo"])
	if _foco_carreira == null:
		_foco_carreira = voltar_b
	if not alvo.is_empty() and not bool(alvo["elegivel"]):
		_mostrar_aviso(Promocoes.texto("aviso_requisitos" if str(alvo["bloqueio"]) == "sem_habilidades" else "aviso_inelegivel"), TemaCelularV4.OURO)
	else:
		_mostrar_aviso(Desempenho.texto("observacao"), TemaCelularV4.LILAS)


func _conversar_promocao() -> void:
	var ui := Game.get_node_or_null("ControladorJornada")
	if ui == null:
		return
	if ui.abrir_promocao(_cargo_promocao, _depois_da_promocao) == null:
		_redesenhar()


func _depois_da_promocao() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_aba = ABA_CARREIRA
	_vendo_promocao = true
	if not _forcar_lista:
		_carregar()
	_redesenhar()
	if _foco_carreira:
		_foco_carreira.grab_focus()


func _montar_proposta_promocao() -> void:
	var s: GameState = Game.state
	var p := Promocoes.proposta(s)
	var id := str(p["id"])
	var vig := Promocoes.vigencia(s)
	var painel := _painel(_corpo, Rect2(CORPO.position, Vector2(CORPO.size.x, CORPO.size.y - 34)), "PropostaPromocao")
	var cabecalho := Promocoes.texto("proposta")
	if bool(p.get("critico", false)):
		cabecalho += " · " + Promocoes.texto("critico")
	_linha(painel, cabecalho, Rect2(12, 3, painel.size.x - 24, 22), 19, TemaCelularV4.OURO).name = "TituloPropostaPromocao"
	var col := _rolagem("DetalhesPropostaPromocao", Rect2(painel.position.x + 12, painel.position.y + 26, painel.size.x - 18, painel.size.y - 30))
	col.add_theme_constant_override("separation", 0)
	_rolagem_teclado(col.get_parent() as ScrollContainer)
	var w := painel.size.x - 30
	var antes := int(s.emprego.get("salario", 0))
	var depois := int(p["salario"])
	_texto_fluxo(col, "NovoCargo", Promocoes.texto("novo_cargo", {"cargo": str(p["titulo"])}), w, TemaCelularV4.AZUL, 17)
	_texto_fluxo(col, "RemuneracaoAtual", Promocoes.texto("atual", {"valor": _moeda(antes)}), w, TemaCelularV4.CREME)
	_texto_fluxo(col, "RemuneracaoProposta", Promocoes.texto("proposto", {"valor": _moeda(depois), "pct": NegociacaoSalarial.percentual_texto(antes, depois)}), w, TemaCelularV4.VERDE, 16)
	_texto_fluxo(col, "VigenciaPromocao", Promocoes.texto("vigencia", {"data": GameClock.formatar_data(int(vig["vigencia_dia"])),
		"pagamento": GameClock.formatar_data(int(vig["pagamento_dia"]))}), w, TemaCelularV4.CREME)
	if int(p.get("reajuste_incorporado", 0)) > 0:
		_texto_fluxo(col, "ConflitoReajuste", Promocoes.texto("conflito", {"valor": _moeda(int(p["reajuste_incorporado"]))}), w, TemaCelularV4.OURO, 14)
	_texto_fluxo(col, "PrazoPromocao", Promocoes.texto("prazo", {"data": GameClock.formatar_data(int(p["prazo_dia"]))}), w, TemaCelularV4.OURO, 14)
	_texto_fluxo(col, "ResponsabilidadesPromocao", Promocoes.texto("responsabilidades", {"texto": str(p["responsabilidades"])}), w, TemaCelularV4.LILAS)
	if not _fala_promocao.is_empty():
		var fala := _texto_fluxo(col, "FalaNegociacao", _fala_promocao, w, TemaCelularV4.CREME, 14)
		col.move_child(fala, 0)
	var acoes := _acoes_promocao("AcoesPropostaPromocao")
	_acao_promocao(acoes, "RecusarPromocao", Promocoes.texto("recusar"), _confirmar_promocao.bind("recusar", id))
	var neg := _acao_promocao(acoes, "NegociarPromocao", Promocoes.texto("negociar"), _responder_promocao.bind("negociar", id))
	neg.disabled = bool(p.get("negociada", false))
	neg.tooltip_text = Promocoes.texto("ja_negociada") if neg.disabled else ""
	var aceitar := _acao_promocao(acoes, "AceitarPromocao", Promocoes.texto("aceitar"), _confirmar_promocao.bind("aceitar", id), true)
	_foco_carreira = aceitar if neg.disabled else neg
	_mostrar_aviso(Promocoes.texto("proposta_curta"), TemaCelularV4.OURO)


func _confirmar_promocao(operacao: String, id: String) -> void:
	var s: GameState = Game.state
	var p := Promocoes.proposta(s)
	if _respondendo or p.is_empty() or celular == null:
		return
	if operacao == "aceitar":
		celular.confirmar(Promocoes.texto("confirmar_aceite"), Promocoes.texto("confirmar_aceite_texto", {"cargo": str(p["titulo"]),
			"valor": _moeda(int(p["salario"])), "data": GameClock.formatar_data(int(Promocoes.vigencia(s)["vigencia_dia"]))}),
			_responder_promocao.bind(operacao, id), Promocoes.texto("aceitar"))
	else:
		celular.confirmar(Promocoes.texto("confirmar_recusa"), Promocoes.texto("confirmar_recusa_texto", {"cargo": str(Desempenho.avaliar(s)["cargo"])}),
			_responder_promocao.bind(operacao, id), Promocoes.texto("recusar"))


func _responder_promocao(operacao: String, id: String) -> void:
	if _respondendo:
		return
	_respondendo = true
	var r: Dictionary = Game.promocao(operacao, id)
	_respondendo = false
	if not _forcar_lista:
		_carregar()
	if not bool(r.get("ok", false)):
		_redesenhar()
		_mostrar_aviso(str(r.get("motivo", "")), TemaCelularV4.CORAL)
		return
	var cat := str(r["categoria"])
	var aviso := Promocoes.texto(cat)
	var cor := TemaCelularV4.VERDE
	match cat:
		"aceita":
			_vendo_promocao = false
			_promocao_do_contrato = false
			aviso = Promocoes.texto("aceita", {"data": GameClock.formatar_data(int(r["promocao"]["vigencia_dia"]))})
		"recusada":
			cor = TemaCelularV4.OURO
		"negociada":
			_fala_promocao = str(r["mensagem"])
			aviso = Promocoes.texto("negociada", {"valor": _moeda(int(r["proposta"]["salario"]))})
		"mantida":
			_fala_promocao = str(r["mensagem"])
			cor = TemaCelularV4.OURO
	_redesenhar()
	if _foco_carreira:
		_foco_carreira.grab_focus()
	_mostrar_aviso(aviso, cor)

# ---------- Propostas ----------

func _montar_propostas() -> void:
	var respondidas := ContratosV2.propostas_respondidas(Game.state)
	if _propostas.is_empty():
		_vazio(ContratosV2.frase("propostas_vazias", str(Game.state.dia)), _texto_respondidas(respondidas))
		return
	var col := _rolagem("ListaPropostas", LISTA)
	for prop in _propostas:
		col.add_child(_cartao_proposta(prop))
	if not respondidas.is_empty():
		var t := _rotulo("Respondidas", 15, TemaCelularV4.LILAS)
		col.add_child(t)
		for r in respondidas:
			var l := _rotulo("%s · %s" % [r["empresa"], r["situacao"]], 14, TemaCelularV4.CREME)
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.custom_minimum_size = Vector2(LISTA.size.x - 10, 16)
			l.tooltip_text = "%s · %s" % [r["cargo"], r["situacao"]]
			l.mouse_filter = Control.MOUSE_FILTER_PASS
			col.add_child(l)
	var p := _proposta(_proposta_sel)
	var det := _rolagem("DetalheProposta", Rect2(DETALHE.position, Vector2(DETALHE.size.x, DETALHE.size.y - 34)))
	var w := DETALHE.size.x - 10
	det.add_child(_caixa_fluxo(_cartao_principal, p, Vector2(w, 60)))
	var linhas: Array[String] = [
		"Jornada · %s · %s" % [ContratosV2.texto_dias(p.get("dias", [])), p["escala"]],
		"Início · %s" % GameClock.formatar_data(int(p["inicio_dia"])),
		"Responder até · %s" % GameClock.formatar_data(int(p["prazo_dia"])),
		"Pagamento · %s" % ContratosV2.texto_pagamento(str(p["pagamento"])),
	]
	for texto in linhas:
		var l := _rotulo(texto, 15, TemaCelularV4.CREME)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(w, 0)
		det.add_child(l)
	var f := _rotulo(ContratosV2.frase("proposta", str(p["id"])), 14, TemaCelularV4.LILAS)
	f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f.custom_minimum_size = Vector2(w, 0)
	det.add_child(f)
	var acoes := HBoxContainer.new()
	acoes.name = "AcoesProposta"
	acoes.add_theme_constant_override("separation", 8)
	_por_em(_corpo, acoes, Rect2(DETALHE.position.x, DETALHE.end.y - 28, DETALHE.size.x, 28))
	_recusar = _botao("Recusar", 0, 28)
	_recusar.name = "Recusar"
	_recusar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recusar.pressed.connect(_pedir_resposta.bind(false))
	acoes.add_child(_recusar)
	_aceitar = _botao("Aceitar troca" if not _contratos.is_empty() else "Aceitar", 0, 28, true)
	_aceitar.name = "Aceitar"
	_aceitar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aceitar.pressed.connect(_pedir_resposta.bind(true))
	acoes.add_child(_aceitar)
	if not _contratos.is_empty():
		_mostrar_aviso("Aceitar encerra o contrato com a %s. Hoje é um vínculo por vez." % _contratos[0]["empresa"], TemaCelularV4.OURO)


func _proposta(id: String) -> Dictionary:
	for p in _propostas:
		if str(p["id"]) == id:
			return p
	return _propostas[0]


func _texto_respondidas(respondidas: Array[Dictionary]) -> String:
	if respondidas.is_empty():
		return "Quando uma empresa fizer uma oferta, ela aparece aqui com prazo e condições."
	var partes: Array[String] = []
	for r in respondidas.slice(0, 3):
		partes.append("%s · %s" % [r["empresa"], r["situacao"]])
	return "Últimas respostas: " + "; ".join(partes) + "."


func _cartao_proposta(p: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Proposta_" + str(p["id"])
	b.custom_minimum_size = Vector2(LISTA.size.x - 10, 58)
	b.clip_contents = true
	var sel := str(p["id"]) == _proposta_sel
	TemaCelularV4.aplicar(b)
	b.add_theme_stylebox_override("normal", TemaCelularV4.caixa(TemaCelularV4.CARD, TemaCelularV4.OURO if sel else TemaCelularV4.LILAS, 2 if sel else 1))
	b.pressed.connect(selecionar_proposta.bind(str(p["id"])))
	var logo := _logo(p)
	logo.position = Vector2(6, 6)
	b.add_child(logo)
	_linha(b, str(p["empresa"]), Rect2(44, 3, 156, 18), 17, TemaCelularV4.CREME)
	_linha(b, str(p["cargo"]), Rect2(44, 20, 156, 16), 14, TemaCelularV4.AZUL)
	var prazo := Calendario.data(int(p["prazo_dia"]))
	_linha(b, "%s · até %02d/%02d" % [_moeda(int(p["salario"])), int(prazo["dia"]), int(prazo["mes"])], Rect2(44, 37, 156, 16), 14, TemaCelularV4.OURO)
	_cartoes[str(p["id"])] = b
	return b


## Confirmação existente do celular; o botão fica travado até a resposta (sem duplo toque).
func _pedir_resposta(aceitar: bool) -> void:
	if _respondendo or _proposta_sel.is_empty():
		return
	var p := _proposta(_proposta_sel)
	if aceitar and not Trabalho.pode_dormir(Game.state):
		_mostrar_aviso("Volte para casa antes de trocar de emprego. A proposta vale até o prazo.", TemaCelularV4.OURO)
		return
	var titulo_modal := "Aceitar proposta?" if aceitar else "Recusar proposta?"
	var texto := "%s · %s por %s/mês." % [p["empresa"], p["cargo"], _moeda(int(p["salario"]))]
	if aceitar and not _contratos.is_empty():
		texto += " Você sai da %s." % _contratos[0]["empresa"]
	if not aceitar:
		texto += " Nova tentativa só em 30 dias."
	celular.confirmar(titulo_modal, texto, _responder.bind(str(p["id"]), aceitar), "Aceitar" if aceitar else "Recusar")


func _responder(id: String, aceitar: bool) -> void:
	if _respondendo:
		return
	_respondendo = true
	if _aceitar:
		_aceitar.disabled = true
	if _recusar:
		_recusar.disabled = true
	var ok := Game.responder_proposta(id, aceitar)
	_respondendo = false
	# O retorno fica na linha de aviso do próprio app: o aviso flutuante do celular cairia
	# por cima dela neste painel cheio.
	if not ok:
		_recarregar()
		_mostrar_aviso("Esta proposta não está mais disponível.", TemaCelularV4.CORAL)
		return
	if aceitar:
		_aba = ABA_CONTRATOS
		_selecionado = id
	_recarregar()
	_mostrar_aviso("Contrato fechado! O boleto agradece." if aceitar else "Proposta recusada. A busca continua.", TemaCelularV4.VERDE)


# ---------- Ações ----------

func _abrir_expediente() -> void:
	if _expediente.disabled or not celular:
		return
	Game.entrada_trabalho_controlador().call("abrir_contrato", "contratos", _selecionado)


func _ao_voltar() -> void:
	if not voltar():
		_fechar_painel()


func voltar() -> bool:
	if _vendo_salario:
		_fechar_salario()
		return true
	if _vendo_avaliacao:
		_fechar_avaliacao()
		return true
	if _vendo_promocao:
		_fechar_promocao()
		return true
	if _aba == ABA_PROPOSTAS or _aba == ABA_EMPRESA or _aba == ABA_CARREIRA:
		trocar_aba(ABA_CONTRATOS)
		return true
	return false


func _fechar_painel() -> void:
	if celular:
		celular.fechar_painel()


func _recarregar() -> void:
	if _forcar_lista:
		return
	_carregar()
	_redesenhar()


func _ao_tempo(_s: GameState) -> void:
	if not is_queued_for_deletion():
		_atualizar_disponibilidade_tempo()


func _ao_evento(nome: String) -> void:
	if is_queued_for_deletion() or not is_inside_tree():
		return
	if nome in ["dia_novo", "proposta_expirada", "contratado", "proposta_recusada", "demitido", "mensagem_nova"]:
		if _respondendo and _vendo_promocao:
			return
		_recarregar()
	elif nome in ["trabalho_atualizado", "hora_trabalho"]:
		_atualizar_disponibilidade_tempo()


func primeiro_foco() -> Control:
	if _aba == ABA_EMPRESA:
		return _aba_empresa
	if _aba == ABA_CARREIRA and _foco_carreira != null:
		return _foco_carreira
	if _vendo_salario and _conversar != null:
		return _conversar if not _conversar.disabled else _corpo.find_child("VerContrato", true, false) as Control
	if _aba == ABA_PROPOSTAS and _aceitar != null:
		return _aceitar
	if not _cartoes.is_empty() and _cartoes.has(_selecionado):
		return _cartoes[_selecionado]
	return _expediente if not _expediente.disabled else _aba_propostas


func cartao(id: String) -> Button:
	return _cartoes.get(id, null) as Button


func botao_expediente() -> Button:
	return _expediente


func _process(delta: float) -> void:
	if _chefe == null or not is_instance_valid(_chefe):
		return
	_tempo += delta
	_chefe.position.y = _chefe_y if Settings.reduzir_movimento else _chefe_y + roundf(sin(_tempo * 2.0))


# ---------- Peças ----------

func _vazio(titulo_vazio: String, texto: String) -> void:
	var p := _painel(_corpo, Rect2(CORPO.position, Vector2(CORPO.size.x, 120)), "Vazio")
	var tv := _linha(p, titulo_vazio, Rect2(16, 14, CORPO.size.x - 32, 26), 21, TemaCelularV4.OURO)
	tv.name = "TituloVazio"
	var l := _rotulo(texto, 16, TemaCelularV4.CREME)
	l.name = "TextoVazio"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size = Vector2(CORPO.size.x - 32, 0)
	p.add_child(l)
	l.position = Vector2(16, 46)
	l.size = Vector2(CORPO.size.x - 32, 66)


func _rolagem(nome: String, r: Rect2) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.name = nome
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_por_em(_corpo, s, r)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(v)
	return v


func _painel(pai: Control, r: Rect2, nome: String) -> Panel:
	var p := Panel.new()
	p.name = nome
	p.add_theme_stylebox_override("panel", TemaCelularV4.caixa(TemaCelularV4.FUNDO, TemaCelularV4.LILAS, 1))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por_em(pai, p, r)
	return p


func _linha(pai: Control, texto: String, r: Rect2, tamanho: int, cor: Color) -> Label:
	var l := _rotulo(texto, tamanho, cor)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.tooltip_text = texto
	_por_em(pai, l, r)
	return l


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _chip(texto: String, cor_pedida := Color(0, 0, 0, 0)) -> Label:
	var cor := TemaCelularV4.VERDE if cor_pedida.a == 0.0 else cor_pedida
	var l := _rotulo(texto, 13, cor)
	var estilo := TemaCelularV4.caixa(Color(0, 0, 0, 0), cor, 1, 3)
	estilo.content_margin_left = 6
	estilo.content_margin_right = 6
	estilo.content_margin_top = 0
	estilo.content_margin_bottom = 0
	l.add_theme_stylebox_override("normal", estilo)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _glifo(pai: Control, nome: String, pos: Vector2) -> void:
	var t := TextureRect.new()
	t.texture = load("res://assets/art/ui/celular_v4/glifos/%s.png" % nome)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por_em(pai, t, Rect2(pos, Vector2(16, 16)))


func _logo(c: Dictionary) -> Control:
	var l := EstiloLinkadao.logo(str(c.get("empresa_id", "")), str(c.get("empresa", "")), "", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = Vector2(32, 32)
	return l


func _botao(texto: String, largura: float, altura: float, primario := false) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(largura, altura)
	b.add_theme_font_size_override("font_size", 17)
	b.clip_text = true
	TemaCelularV4.aplicar(b, false, primario)
	return b


func _moeda(centavos: int) -> String:
	return Finance.formatar_moeda(centavos, Game.state.moeda)


func _por(no: Control, r: Rect2) -> void:
	_por_em(self, no, r)


func _por_em(pai: Control, no: Control, r: Rect2) -> void:
	pai.add_child(no)
	no.position = r.position
	no.size = r.size
