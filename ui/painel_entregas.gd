extends "res://ui/painel_d20.gd"
## Telas do ciclo de entregas (ADR 0030). Reutiliza os componentes do painel D20.
## Só lê o domínio e envia ações ao Game; não sorteia nem aplica consequências.

const R := preload("res://core/releases.gd")

var _tela := "resumo"
var _escolha := ""
var _ultima := ""
var _contrato := ""


func _ready() -> void:
	_contrato = str(Game.state.trabalho.get("vinculo", ""))
	var e: Dictionary = R.estado_entrega(Game.state)
	var r: Dictionary = R.atual(Game.state)
	if not r.is_empty():
		var tentativas: Array = r.get("tentativas", [])
		if not tentativas.is_empty():
			_ultima = str(tentativas.back()["id"])
	super._ready()
	name = "PainelEntregas"
	Game.tempo_mudou.connect(_ao_mudar_tempo)
	if not e.is_empty() and not (e.get("pendente", {}) as Dictionary).is_empty():
		_tela = "resumo"


func _exit_tree() -> void:
	if Game.tempo_mudou.is_connected(_ao_mudar_tempo):
		Game.tempo_mudou.disconnect(_ao_mudar_tempo)
	super._exit_tree()


func _ao_mudar_tempo(s: GameState) -> void:
	if not _ativo or s == null:
		return
	var j: Dictionary = s.trabalho.get("jornada", {})
	var status := str(j.get("agenda_daily", {}).get("status", ""))
	if str(s.trabalho.get("vinculo", "")) != _contrato or str(j.get("fase", "")) != "quadro" \
			or status in ["convocada", "em_andamento"] or bool(j.get("fechada", false)):
		# A reunião e o fim do expediente têm prioridade; o resultado já está salvo.
		fechar.call_deferred()


func _u(chave: String) -> String:
	return str(R.dados().get("textos", {}).get(chave, chave))


func _sn(valor: bool) -> String:
	return _u("sim" if valor else "nao")


func _input(event: InputEvent) -> void:
	if not _ativo or not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _tela == "resumo":
			fechar()
		else:
			_ir("resumo")


func _ir(tela: String) -> void:
	if _animando and tela != "rolagem":
		_animando = false
	_tela = tela
	_erro = ""
	_montar()


func _executar(operacao: String, parametros: Dictionary = {}) -> void:
	if _confirmando or _animando or Time.get_ticks_msec() < _protegido_ate:
		return
	var s: GameState = Game.state
	var e: Dictionary = R.estado_entrega(s)
	var r: Dictionary = R.atual(s)
	var p := parametros.duplicate(true)
	p["release_id"] = str(r.get("id", ""))
	_confirmando = true
	var resultado: Dictionary = Game.executar_entrega(operacao, p, int(e.get("revisao", 0)))
	_confirmando = false
	_proteger_toque()
	if not _ativo:
		return
	if not bool(resultado.get("ok", false)):
		_erro = str(resultado.get("motivo", ""))
		_montar()
		return
	_erro = ""
	if bool(resultado.get("abrir_desafio", false)):
		fechar()
		return
	if resultado.has("tentativa"):
		_ultima = str(resultado["tentativa"]["id"])
		_animando = not Settings.reduzir_movimento
		_tela = "rolagem" if _animando else "resultado"
	elif operacao in ["preparar", "investigar", "voltar_preparacao", "nova_release"]:
		var estado := str(R.atual(Game.state).get("estado", ""))
		if estado == "em_preparacao":
			_tela = "preparacao"
		elif estado == "em_sustentacao":
			_tela = "rollback"
		else:
			_tela = "resumo"
	elif operacao == "adiar":
		_tela = "resumo"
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
	_apresentador = null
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
		margem.add_theme_constant_override("margin_" + lado, 12)
	margem.add_theme_constant_override("margin_top", 8)
	margem.add_theme_constant_override("margin_bottom", 6)
	add_child(margem)
	var raiz := _vertical(margem, "Raiz", 6)
	raiz.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var s: GameState = Game.state
	var r: Dictionary = R.atual(s)
	var cab := PanelContainer.new()
	cab.name = "Cabecalho"
	cab.add_theme_stylebox_override("panel", _estilo(Paleta.FUNDO_MENU, Paleta.LILAS, 10, 2))
	raiz.add_child(cab)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	cab.add_child(linha)
	var chave_titulo := "titulo_" + _tela
	if _tela == "resumo" and not r.is_empty() and str(r["estado"]) == "em_desenvolvimento" and QuadroSprint.meta_cumprida(s.trabalho["sprint"]):
		chave_titulo = "titulo_resumo_pronta"
	if _tela == "resultado" and str(Motor.tentativa(s, _ultima).get("acao", "")) == "rollback_release":
		chave_titulo = "titulo_resultado_rollback"
	var titulo := _label(_u(chave_titulo), 23, Paleta.AMARELO, "Titulo")
	_uma_linha(titulo)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(titulo)
	if not r.is_empty():
		var estado_visivel := R.nome_estado(str(r["estado"]))
		if _animando:
			estado_visivel = _u("aguardando_curto")
		var local := _label(_u("cabecalho") % [str(r["empresa_nome"]), str(r["versao"]), estado_visivel], 18, Paleta.PAPEL, "Empresa")
		_uma_linha(local)
		local.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		local.custom_minimum_size.x = 430
		local.tooltip_text = local.text
		linha.add_child(local)

	var corpo := HBoxContainer.new()
	corpo.name = "Corpo"
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 10)
	raiz.add_child(corpo)
	_rodape = HBoxContainer.new()
	_rodape.name = "Rodape"
	_rodape.custom_minimum_size.y = 44
	_rodape.add_theme_constant_override("separation", 8)
	raiz.add_child(_rodape)

	if r.is_empty():
		corpo.add_child(_label(_u("sem_release"), 18, Paleta.PAPEL))
		_acao_rodape("Fechar", _u("voltar_quadro"), fechar, true)
	else:
		match _tela:
			"preparacao":
				_tela_preparacao(corpo, s, r)
			"rolagem", "resultado":
				_tela_resultado(corpo, s, r)
			"rollback":
				_tela_rollback(corpo, s, r)
			"sustentacao":
				_tela_sustentacao(corpo, s, r)
			"historico":
				_tela_historico(corpo, s)
			_:
				_tela_resumo(corpo, s, r)

	var alvo: Control = null
	if not nome_foco.is_empty():
		var anterior := find_child(nome_foco, true, false) as Button
		if anterior != null and not anterior.disabled:
			alvo = anterior
	if alvo == null:
		for i in range(_rodape.get_child_count() - 1, -1, -1):
			var b := _rodape.get_child(i) as Button
			if b != null and not b.disabled:
				alvo = b
				break
	_configurar_foco(alvo)
	_restaurar_rolagem.call_deferred(posicoes)


func _coluna(corpo: HBoxContainer, nome: String, proporcao: float = 1.0) -> VBoxContainer:
	var painel := _painel(corpo, nome, proporcao)
	var sc := _scroll(painel, "Rolagem" + nome)
	var lista := _vertical(sc, "Lista", 4)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return lista


func _add(lista: Control, texto_l: String, cor: Color = Paleta.PAPEL, tamanho: int = 18, nome: String = "") -> Label:
	var l := _label(texto_l, tamanho, cor, nome)
	lista.add_child(l)
	return l


func _secao(lista: Control, texto_l: String) -> void:
	_add(lista, texto_l, Paleta.AMARELO, 21)


func _acao_rodape(nome: String, texto_b: String, callback: Callable, primario: bool = false, motivo: String = "") -> Button:
	var tamanho := 19
	if EnergiaAtividade.ativa() and texto_b.contains(" · −"):
		texto_b = texto_b.replace(" · −", "\n−")
		tamanho = 15
	var b := _botao(texto_b, callback, primario, nome)
	var largura := UiTheme.FONTE_TEXTO.get_string_size(texto_b, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	if tamanho != 19:
		largura = 0.0
		for linha in texto_b.split("\n"):
			largura = maxf(largura, UiTheme.FONTE_TEXTO.get_string_size(linha, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x)
	b.custom_minimum_size = Vector2(maxf(100.0, ceilf(largura) + 28.0), 44)
	b.add_theme_font_size_override("font_size", tamanho)
	b.disabled = not motivo.is_empty()
	b.tooltip_text = motivo
	_rodape.add_child(b)
	return b


func _rodape_base(aviso_extra: String = "") -> void:
	if _tela == "resumo":
		_acao_rodape("Fechar", _u("voltar_quadro"), fechar)
	else:
		_acao_rodape("Voltar", _u("voltar_resumo"), _ir.bind("resumo"))
	var e: Dictionary = R.estado_entrega(Game.state)
	var texto_a := _erro
	var cor := Paleta.ROSA
	if texto_a.is_empty():
		texto_a = aviso_extra
	if texto_a.is_empty():
		cor = Paleta.CINZA_CLARO
		texto_a = str(e.get("aviso", ""))
	if not (e.get("pendente", {}) as Dictionary).is_empty():
		texto_a = _u("pendente")
		cor = Paleta.ROSA
	var sc := _scroll(_rodape, "RolagemAviso")
	sc.follow_focus = false
	var aviso := _label(texto_a, 17, cor, "Aviso")
	aviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aviso.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sc.add_child(aviso)


func _opcao(lista: Control, nome: String, texto_b: String, callback: Callable, selecionada: bool = false, motivo: String = "") -> Button:
	var b := Button.new()
	b.name = nome
	b.text = texto_b
	Tema.pintar_opcao(b, selecionada, not motivo.is_empty())
	b.custom_minimum_size = Vector2(0, 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 18)
	b.disabled = not motivo.is_empty()
	b.tooltip_text = motivo
	b.pressed.connect(callback)
	lista.add_child(b)
	return b


func _tela_resumo(corpo: HBoxContainer, s: GameState, r: Dictionary) -> void:
	var esq := _coluna(corpo, "Sprint")
	var dir := _coluna(corpo, "Producao")
	var ind: Dictionary = R.indicadores(s)
	_secao(esq, _u("sprint") % int(s.trabalho["sprint_numero"]))
	_add(esq, _u("sprint_andamento") % int(ind["dias_restantes"]), Paleta.CINZA_CLARO)
	_add(esq, _u("indicadores") % [int(ind["planejados"]), int(ind["concluidos"]), int(ind["restantes"]), int(ind["retrabalho"])], Paleta.PAPEL, 18, "IndicadoresRelease")
	_add(esq, _u("bugs") % [int(ind["bugs_abertos"]), int(ind["bugs_corrigidos"]), int(ind["bugs_producao"])], Paleta.PAPEL, 18, "BugsRelease")
	_add(esq, _u("estado") % R.nome_estado(str(r["estado"])), Paleta.LILAS, 18, "EstadoRelease")
	var estado := str(r["estado"])
	if estado == "em_desenvolvimento":
		_add(esq, _u("pronto_explicacao" if QuadroSprint.meta_cumprida(s.trabalho["sprint"]) else "conclua"), Paleta.CINZA_CLARO, 17)

	_producao(dir, s)
	var e: Dictionary = R.estado_entrega(s)
	var correcao: Dictionary = e.get("correcao", {})
	if not correcao.is_empty():
		_add(dir, _u("correcao_pendente") % str(correcao["versao"]), Paleta.ROSA)
		_opcao(dir, "Corrigir", _custo(_u("corrigir") % int(R.dados()["tempos"]["corrigir"]), R._energia("recuperacao"), int(R.dados()["tempos"]["corrigir"])), _executar.bind("corrigir", {}), false, R.bloqueio(s, int(R.dados()["tempos"]["corrigir"]), R._energia("recuperacao")))
	if estado == "falha_publicacao" or (estado == "em_sustentacao" and not bool(r.get("rollback_liberado", true))):
		var minutos := _minutos_investigacao(s, r)
		_opcao(dir, "Investigar", _custo(_u("investigar") % minutos, R._energia("recuperacao"), minutos), _executar.bind("investigar", {}), true, R.bloqueio(s, minutos, R._energia("recuperacao")))
	if estado in ["publicada", "em_sustentacao"]:
		_opcao(dir, "AbrirRollback", _u("rollback"), _ir.bind("rollback"))
		if int(e["producao"]["exposicao"]) < 100:
			var minutos := int(R.dados()["tempos"]["expandir"])
			_opcao(dir, "Expandir", _u("expandir") % minutos, _executar.bind("expandir", {}), false, R.bloqueio(s, minutos))
	if estado in ["publicada", "em_sustentacao", "rollback_concluido"]:
		var motivo := R.motivo_nova_release(s)
		if motivo.is_empty() or estado == "rollback_concluido":
			_opcao(dir, "NovaRelease", _u("nova_release"), _executar.bind("nova_release", {}), false, motivo if not motivo.is_empty() else R.bloqueio(s))
	if not _ultima.is_empty():
		_opcao(dir, "VerResultado", _u("ver_resultado"), _ir.bind("resultado"))
	_opcao(dir, "AbrirHistorico", _u("historico"), _ir.bind("historico"))

	var aviso_energia := ""
	if EnergiaAtividade.ativa():
		if estado == "em_desenvolvimento":
			aviso_energia = _motivo_energia(R._energia("preparacao"), int(R.dados()["tempos"]["preparar"]))
		elif estado == "falha_publicacao":
			aviso_energia = _motivo_energia(R._energia("recuperacao"), _minutos_investigacao(s, r))
		elif not correcao.is_empty():
			aviso_energia = _motivo_energia(R._energia("recuperacao"), int(R.dados()["tempos"]["corrigir"]))
	_rodape_base(aviso_energia)
	_acao_rodape("AbrirSustentacao", _u("sustentacao"), _abrir_sustentacao)
	match estado:
		"em_desenvolvimento":
			var minutos := int(R.dados()["tempos"]["preparar"])
			var motivo := R.bloqueio(s, minutos, R._energia("preparacao"))
			if not QuadroSprint.meta_cumprida(s.trabalho["sprint"]):
				motivo = _u("conclua")
			_acao_rodape("Preparar", _custo(_u("preparar") % minutos, R._energia("preparacao"), minutos), _executar.bind("preparar", {}), true, motivo)
		"falha_publicacao":
			var minutos := _minutos_investigacao(s, r)
			_acao_rodape("InvestigarRodape", _custo(_u("investigar") % minutos, R._energia("recuperacao"), minutos), _executar.bind("investigar", {}), true, R.bloqueio(s, minutos, R._energia("recuperacao")))
		"em_preparacao":
			_acao_rodape("Escolher", _u("continuar_preparacao"), _ir.bind("preparacao"), true)
		"pronta_para_deploy":
			_acao_rodape("Escolher", _u("ver_preparacao"), _ir.bind("preparacao"), true)


func _custo(rotulo: String, base: int, minutos: int) -> String:
	if not EnergiaAtividade.ativa():
		return rotulo
	return EnergiaAtividade.rotulo(rotulo, EnergiaAtividade.efetivo(Game.state, base, minutos))


func _motivo_energia(base: int, minutos: int) -> String:
	return EnergiaAtividade.motivo(Game.state, EnergiaAtividade.efetivo(Game.state, base, minutos))


func _minutos_investigacao(s: GameState, r: Dictionary) -> int:
	var tempos: Dictionary = R.dados()["tempos"]
	if str(r["estado"]) == "falha_publicacao" and bool(r.get("falha_critica", false)):
		return int(tempos["investigar_critica"])
	if str(r["estado"]) == "em_sustentacao" and str(R.estado_entrega(s)["producao"].get("servico", "")) == "degradado":
		return int(tempos["investigar_critica"])
	return int(tempos["investigar"])


func _producao(lista: Control, s: GameState) -> void:
	var prod: Dictionary = R.estado_entrega(s)["producao"]
	_secao(lista, _u("producao"))
	_add(lista, _u("versao_ativa") % str(prod["versao"]), Paleta.VERDE, 18, "VersaoAtiva")
	var anterior := str(prod.get("versao_anterior", ""))
	_add(lista, _u("versao_anterior") % (anterior if not anterior.is_empty() else _u("nenhuma")))
	_add(lista, _u("exposicao_atual") % int(prod["exposicao"]), Paleta.PAPEL, 18, "ExposicaoAtual")
	if not str(prod.get("estrategia", "")).is_empty():
		_add(lista, _u("estrategia_usada") % str(R.dados()["estrategias"].get(str(prod["estrategia"]), {}).get("nome", prod["estrategia"])))
	var servico := str(prod.get("servico", "estavel"))
	_add(lista, _u("servico") % str(R.dados()["servicos"].get(servico, servico)), Paleta.ROSA if servico != "estavel" else Paleta.PAPEL)
	for b: Dictionary in prod["bugs"]:
		_add(lista, _u("bug_producao") % [str(b["codigo"]), int(b["quantidade"]), int(b["exposicao"])], Paleta.ROSA, 17)


func _selecionar(id: String) -> void:
	_escolha = id
	_erro = ""
	_montar()


func _tela_preparacao(corpo: HBoxContainer, s: GameState, r: Dictionary) -> void:
	var estado := str(r["estado"])
	if estado not in ["em_preparacao", "pronta_para_deploy"]:
		_tela = "resumo"
		_tela_resumo(corpo, s, r)
		return
	if estado == "pronta_para_deploy":
		_escolha = str(r["estrategia"])
	elif _escolha.is_empty() or not bool(R.estrategia_info(s, r, _escolha).get("disponivel", false)):
		_escolha = str(R.montar_deploy(s, r).get("estrategia_padrao", "direto"))

	var esq := _coluna(corpo, "Contexto", 1.0)
	var meio := _coluna(corpo, "Estrategias", 1.0)
	var dir := _coluna(corpo, "Previsao", 1.0)
	var c: Dictionary = r["cenario"]
	_secao(esq, _u("pipeline"))
	for etapa: Dictionary in r["pipeline"]:
		var st := str(etapa["estado"])
		_add(esq, "%s: %s" % [str(etapa["nome"]), Motor.texto("pipeline_" + st)], Paleta.VERDE if st == "concluido" else (Paleta.ROSA if st == "falhou" else Paleta.CINZA_CLARO), 17)
	_secao(esq, _u("contexto"))
	_add(esq, _u("tecnico") % [
		str(c["nome"]), str(c["descricao"]), _sn(bool(c["versoes_compativeis"])), _sn(bool(c["dados_compativeis"])),
		str(R.dados()["migracoes"][str(c["migracao"])]), int(c["cobertura"]),
		_sn(R.monitoramento_ativo(s, r)),
		_sn(bool(c["rollback"])), int(c["divida"]), int(c["complexidade"])], Paleta.PAPEL, 17)
	var bugs: Array = r["bugs_conhecidos"]
	_secao(esq, _u("bugs_conhecidos") % R.soma_bugs(bugs))
	if bugs.is_empty():
		_add(esq, _u("sem_bugs"), Paleta.VERDE, 17)
	for b: Dictionary in bugs:
		_add(esq, _u("bug") % [str(b["codigo"]), int(b["quantidade"]), str(b["titulo"])], Paleta.ROSA, 17)
	var autorizacao: Dictionary = r.get("autorizacao_excepcional", {})
	if not autorizacao.is_empty():
		_add(esq, _u("excepcional") % str(autorizacao["motivo"]), Paleta.AMARELO, 17)
	_secao(esq, _u("atividades_concluidas") % (r["tickets"] as Array).size())
	for t: Dictionary in r["tickets"]:
		_add(esq, _u("ticket") % [str(t["codigo"]), str(t["titulo"]), int(t["pontos"])], Paleta.PAPEL, 17)

	_secao(meio, _u("estrategias"))
	var a: Dictionary = R.montar_deploy(s, r)
	for info: Dictionary in R.estrategias(s, r):
		var id := str(info["id"])
		var selecionada := id == _escolha
		var texto_b := _u("estrategia_linha") % ["> " if selecionada else "", str(info["nome"]), int(info["tempo"])]
		if not bool(info["disponivel"]):
			texto_b += "\n" + str(info["motivo"])
		elif id == "adiar":
			texto_b += "\n" + _u("sem_rolagem")
		else:
			var pv := Motor.previa(s, a, id)
			texto_b += "\n" + _u("estrategia_detalhe") % [int(pv.get("probabilidade", 0)), int(info["exposicao"])]
		var motivo := "" if bool(info["disponivel"]) else str(info["motivo"])
		if estado == "pronta_para_deploy" and not selecionada and motivo.is_empty():
			motivo = _u("mudar")
		_opcao(meio, "Escolha_" + id, texto_b, _selecionar.bind(id), selecionada, motivo)

	var info: Dictionary = R.estrategia_info(s, r, _escolha)
	_secao(dir, str(info["nome"]))
	_add(dir, str(info["descricao"]), Paleta.PAPEL, 17)
	_add(dir, _u("tempo") % int(info["tempo"]), Paleta.PAPEL, 18, "Tempo")
	if EnergiaAtividade.ativa() and _escolha != "adiar":
		_add(dir, EnergiaAtividade.texto("custo", {"custo": EnergiaAtividade.efetivo(s, R._energia("deploy"), int(info["tempo"]))}), Paleta.PAPEL, 18, "CustoEnergia")
	if _escolha == "adiar":
		_add(dir, _u("risco_adiar"), Paleta.VERDE, 18, "RiscoExposicao")
	else:
		if _escolha == "rolling":
			_add(dir, _u("exposicao_rolling") % [int(info["exposicao"]), int(info["exposicao_final"])], Paleta.LILAS, 18, "Exposicao")
		else:
			_add(dir, _u("exposicao") % int(info["exposicao"]), Paleta.LILAS, 18, "Exposicao")
		if not str(info["feature_flag"]).is_empty():
			for f: Dictionary in r["escopo"]:
				if str(f["id"]) == str(info["feature_flag"]):
					_add(dir, _u("flag") % str(f["nome"]), Paleta.PAPEL, 17)
		if int(info["bugs_expostos"]) > 0:
			_add(dir, _u("risco") % [int(info["bugs_expostos"]), int(info["maior_exposicao_bug"])], Paleta.ROSA, 17, "RiscoExposicao")
		else:
			_add(dir, _u("risco_zero"), Paleta.VERDE, 17, "RiscoExposicao")
		_previsao(dir, Motor.previa(s, a, _escolha))

	var aviso := ""
	if estado == "pronta_para_deploy":
		aviso = R.motivo_deploy(s)
	elif _escolha != "adiar":
		aviso = R.motivo_qualidade(r)
	_rodape_base(aviso)
	if estado == "pronta_para_deploy":
		_acao_rodape("Mudar", _u("mudar"), _executar.bind("voltar_preparacao", {}), false, R.bloqueio(s))
		_acao_rodape("Publicar", _custo(_u("publicar"), R._energia("deploy"), int(info["tempo"])), _executar.bind("deploy", {}), true, R.motivo_deploy(s))
	elif _escolha == "adiar":
		var minutos := int(R.dados()["tempos"]["adiar"])
		_acao_rodape("Adiar", _u("adiar") % minutos, _executar.bind("adiar", {}), true, R.bloqueio(s, minutos))
	else:
		var motivo := R.bloqueio(s)
		if motivo.is_empty():
			motivo = R.motivo_qualidade(r)
		_acao_rodape("Confirmar", _u("confirmar"), _executar.bind("confirmar", {"estrategia": _escolha}), true, motivo)


func _previsao(lista: Control, p: Dictionary) -> void:
	if not bool(p.get("ok", true)) and p.has("motivo"):
		_add(lista, Motor.texto(str(p["motivo"])), Paleta.ROSA)
		return
	_par(lista, _u("dificuldade"), str(int(p["dificuldade"])), Paleta.AMARELO, "Dificuldade")
	_add(lista, _u("modificadores"), Paleta.LILAS, 18)
	var mods: Array = p.get("modificadores", [])
	for i in mods.size():
		var m: Dictionary = mods[i]
		var valor := int(m["valor"])
		_par(lista, str(m["nome"]), Apresentador.sinal(valor), Paleta.VERDE if valor > 0 else (Paleta.ROSA if valor < 0 else Paleta.PAPEL), "Modificador%d" % i)
	_par(lista, _u("total"), Apresentador.sinal(int(p["bonus_tecnico"]) + int(p["bonus_contexto"])), Paleta.AMARELO, "Total")
	_add(lista, _u("chance") % int(p["probabilidade"]), Paleta.VERDE, 21, "Probabilidade")
	_add(lista, _u("criticos"), Paleta.CINZA_CLARO, 16)


func _tela_resultado(corpo: HBoxContainer, s: GameState, r: Dictionary) -> void:
	var t := Motor.tentativa(s, _ultima)
	if t.is_empty():
		_tela = "resumo"
		_tela_resumo(corpo, s, r)
		return
	var origem: Dictionary = R.release(s, str(t["vinculos"]["release_id"]))
	var esq := _coluna(corpo, "ModificadoresResultado", 0.9)
	_previsao(esq, t)
	var centro := _painel(corpo, "PainelDado", 1.1)
	_apresentador = Apresentador.new()
	_apresentador.name = "Dado"
	_apresentador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apresentador.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centro.add_child(_apresentador)
	_contexto = _coluna(corpo, "Resultado", 1.2)
	_tentativa = t
	_id = _ultima

	if _animando:
		_add(_contexto, _u("aguardando"), Paleta.CINZA_CLARO)
		_espaco_rodape(_u("salvo"))
		_acao_rodape("Pular", _u("pular"), _ao_pular, true)
	else:
		_preencher_resultado(s, origem, t)
		_espaco_rodape(_u("salvo"))
		_acao_rodape("Continuar", _u("continuar"), _continuar_resultado, true)
	_apresentador.revelado.connect(_ao_revelar)
	# O apresentador precisa estar pronto; ele entra na árvore antes do próximo quadro.
	_apresentador.apresentar.call_deferred(Motor.payload(t), Settings.reduzir_movimento, not _animando)


func _espaco_rodape(texto_a: String) -> void:
	var l := _label(texto_a, 17, Paleta.CINZA_CLARO, "Aviso")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rodape.add_child(l)


func _preencher_resultado(s: GameState, origem: Dictionary, t: Dictionary) -> void:
	var registro: Dictionary = {}
	for x: Dictionary in origem.get("tentativas", []):
		if str(x["id"]) == str(t["id"]):
			registro = x
	var resultado := str(t["resultado"])
	_secao(_contexto, Motor.texto(resultado))
	_add(_contexto, _u("resultado") % [str(t.get("estrategia_nome", "")) if not str(t.get("estrategia_nome", "")).is_empty() else _u("tipo_rollback"), int(t["dado"]), int(t["total"]), int(t["dificuldade"])], Paleta.PAPEL, 17)
	if not bool(registro.get("concluida", false)):
		_add(_contexto, _u("pendente"), Paleta.ROSA)
		return
	_add(_contexto, str(registro.get("mensagem", "")), Paleta.AMARELO, 20, "Mensagem")
	_add(_contexto, str(t.get("consequencia", {}).get("descricao", "")), Paleta.PAPEL, 17)
	if str(registro.get("tipo", "")) == "deploy":
		if bool(registro.get("publicou", false)):
			_add(_contexto, _u("exposicao") % int(registro.get("exposicao_inicial", 0)), Paleta.LILAS, 17)
			_add(_contexto, _u("bugs_publicados") % R.soma_bugs(registro.get("bugs", [])), Paleta.ROSA if not (registro.get("bugs", []) as Array).is_empty() else Paleta.VERDE, 17)
		else:
			_add(_contexto, _u("nao_publicou"), Paleta.PAPEL, 17)
	_producao(_contexto, s)


func _ao_revelar(id: String) -> void:
	if id != _id or not _ativo:
		return
	if _animando:
		_animando = false
		_proteger_toque()
		_tela = "resultado"
		_montar.call_deferred()


func _continuar_resultado() -> void:
	if Time.get_ticks_msec() < _protegido_ate:
		return
	_ir("resumo")


func _tela_rollback(corpo: HBoxContainer, s: GameState, r: Dictionary) -> void:
	var c: Dictionary = R.contexto_rollback(s, r)
	var esq := _coluna(corpo, "ContextoRollback")
	var dir := _coluna(corpo, "PrevisaoRollback")
	_secao(esq, _u("rollback"))
	var anterior := str(c.get("versao_anterior", ""))
	_add(esq, _u("rollback_info") % [
		str(c["versao_atual"]), anterior if not anterior.is_empty() else _u("nenhuma"),
		_sn(bool(c["dados_compativeis"])), str(R.dados()["migracoes"][str(c["migracao"])]),
		str(R.dados()["servicos"].get(str(c["servico"]), str(c["servico"])))], Paleta.PAPEL, 18, "InfoRollback")
	_add(esq, _u("rollback_explica"), Paleta.CINZA_CLARO, 17)
	_add(esq, _u("alternativa"), Paleta.PAPEL, 17)
	if str(r["estado"]) == "em_sustentacao" and not bool(r.get("rollback_liberado", true)):
		var minutos := _minutos_investigacao(s, r)
		_opcao(esq, "Investigar", _custo(_u("investigar") % minutos, R._energia("recuperacao"), minutos), _executar.bind("investigar", {}), true, R.bloqueio(s, minutos, R._energia("recuperacao")))
	var motivo_nova := R.motivo_nova_release(s)
	if motivo_nova.is_empty():
		_opcao(esq, "NovaRelease", _u("nova_release"), _executar.bind("nova_release", {}), false, R.bloqueio(s))
	_secao(dir, _u("previsao"))
	_add(dir, _u("tempo") % int(c["tempo"]), Paleta.PAPEL, 18, "Tempo")
	_previsao(dir, Motor.previa(s, R.montar_rollback(s)))
	var motivo := R.motivo_rollback(s)
	_rodape_base(motivo)
	_acao_rodape("FazerRollback", _custo(_u("fazer_rollback"), R._energia("rollback"), int(c["tempo"])), _executar.bind("rollback", {}), true, motivo)


func _abrir_sustentacao() -> void:
	var s: GameState = Game.state
	if str(R.atual(s).get("estado", "")) == "publicada" and R.bloqueio(s).is_empty():
		_executar("sustentacao_iniciar")
	_ir("sustentacao")


func _tela_sustentacao(corpo: HBoxContainer, s: GameState, r: Dictionary) -> void:
	var esq := _coluna(corpo, "Atividades", 1.4)
	var dir := _coluna(corpo, "ProducaoSustentacao", 1.0)
	var e: Dictionary = R.estado_entrega(s)
	var reg: Dictionary = e["sustentacao"].get(str(int(s.trabalho["sprint_numero"])), {})
	_add(esq, R.mensagem("sustentacao"), Paleta.AMARELO, 20)
	_add(esq, _u("limite_sustentacao") % [(reg.get("usadas", []) as Array).size(), int(R.dados()["limites"]["sustentacao_por_sprint"])], Paleta.LILAS, 18, "LimiteSustentacao")
	for a: Dictionary in R.atividades(s):
		var motivo := str(a["motivo"])
		if motivo.is_empty():
			motivo = R.bloqueio(s, int(a["tempo"]), R.energia_sustentacao(s, str(a["id"])))
		var texto_b := _custo(_u("atividade") % [str(a["nome"]), int(a["tempo"])], R.energia_sustentacao(s, str(a["id"])), int(a["tempo"])) + "\n" + (str(a["descricao"]) if motivo.is_empty() else motivo)
		_opcao(esq, "Atividade_" + str(a["id"]), texto_b, _executar.bind("atividade", {"atividade": str(a["id"])}), false, motivo)
	_producao(dir, s)
	_add(dir, _u("sem_xp"), Paleta.CINZA_CLARO, 17)
	if str(r["estado"]) in ["publicada", "em_sustentacao"]:
		_opcao(dir, "AbrirRollback", _u("rollback"), _ir.bind("rollback"))
	_rodape_base()


func _tela_historico(corpo: HBoxContainer, s: GameState) -> void:
	var esq := _coluna(corpo, "Historico", 1.0)
	var dir := _coluna(corpo, "Tentativas", 1.0)
	var e: Dictionary = R.estado_entrega(s)
	_secao(esq, _u("historico"))
	for i in range((e["ordem"] as Array).size() - 1, -1, -1):
		var r: Dictionary = e["releases"][e["ordem"][i]]
		_add(esq, _u("historico_item") % [str(r["versao"]), R.nome_estado(str(r["estado"])), _u("arquivada") if bool(r.get("arquivada", false)) else ""])
	var cont := ContinuidadeExpediente.estado(s)
	if not cont.is_empty():
		var backlog: Array = cont.get("backlog", [])
		if not backlog.is_empty():
			_secao(esq, ContinuidadeExpediente.texto("backlog"))
			for item: Dictionary in backlog:
				var c: Dictionary = item["card"]
				_add(esq, ContinuidadeExpediente.texto("backlog_item", {"codigo": c["codigo"], "titulo": c["titulo"], "pontos": int(c["pontos"])}), Paleta.PAPEL, 16)
		var hist: Array = cont.get("historico", [])
		if not hist.is_empty():
			_secao(esq, ContinuidadeExpediente.texto("historico"))
			for i in range(hist.size() - 1, maxi(-1, hist.size() - 31), -1):
				var h: Dictionary = hist[i]
				_add(esq, ContinuidadeExpediente.texto("historico_item", {"sprint": int(h["sprint"]), "codigo": h["codigo"], "titulo": h["titulo"], "pontos": int(h["pontos"])}), Paleta.CINZA_CLARO, 16)
	_secao(dir, _u("tentativas") % _total_tentativas(e))
	for i in range((e["ordem"] as Array).size() - 1, -1, -1):
		var r: Dictionary = e["releases"][e["ordem"][i]]
		for t: Dictionary in r["tentativas"]:
			var resultado := Motor.texto(str(t["resultado"])) if bool(t["concluida"]) else _u("em_andamento")
			_add(dir, _u("tentativa") % [str(r["versao"]) + " · " + _u("tipo_" + str(t["tipo"])), int(t["dia"]), str(t["estrategia"]), resultado], Paleta.PAPEL, 17)
	_rodape_base()


func _total_tentativas(e: Dictionary) -> int:
	var n := 0
	for r: Dictionary in (e["releases"] as Dictionary).values():
		n += (r["tentativas"] as Array).size()
	return n
