extends "res://ui/painel_entregas.gd"
## Eventos dinâmicos e incidentes (ADR 0031). Reutiliza os componentes das entregas e do D20.

const EV := preload("res://core/eventos_dinamicos.gd")
const Chamada := preload("res://ui/videochamada_trabalho.gd")

var _ev_id := ""
var _resultado_acao := ""


func _ready() -> void:
	_contrato = str(Game.state.trabalho.get("vinculo", ""))
	var obrigatorio: Dictionary = EV.decisao_obrigatoria(Game.state)
	if not obrigatorio.is_empty():
		_ev_id = str(obrigatorio["id"])
	_tela = "evento" if not _ev_id.is_empty() else "lista"
	# Inicialização do painel base, sem a preparação específica das entregas.
	position = Vector2.ZERO
	size = Vector2(844, 390)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100
	theme = UiTheme.tema
	_foco_anterior = get_viewport().gui_get_focus_owner()
	_ativo = true
	Game.pausar(PAUSA, Game.TIPO_AUTOMATICA)
	_isolar_fundo()
	name = "PainelEventos"
	Game.tempo_mudou.connect(_ao_mudar_tempo)
	_montar()


func _e(chave: String) -> String:
	return EV.texto(chave)


func _obrigatorio() -> bool:
	return not EV.decisao_obrigatoria(Game.state).is_empty()


func fechar() -> void:
	if _ativo and _obrigatorio():
		var j: Dictionary = Game.state.trabalho.get("jornada", {})
		var status := str(j.get("agenda_daily", {}).get("status", ""))
		if str(j.get("fase", "")) == "quadro" and status not in ["convocada", "em_andamento"] \
				and not bool(j.get("fechada", false)) and str(Game.state.trabalho.get("vinculo", "")) == _contrato \
				and EV.ativa(Game.state):
			return
	super.fechar()


func _input(event: InputEvent) -> void:
	if not _ativo or not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _obrigatorio():
			return
		if _tela == "lista":
			fechar()
		else:
			_ir("lista")


func _ir(tela: String) -> void:
	_escolha = ""
	super._ir(tela)


func _abrir_evento(id: String) -> void:
	_ev_id = id
	_resultado_acao = ""
	_ir("evento")


func _selecionar(id: String) -> void:
	_escolha = id
	_erro = ""
	_montar()


func _agir_evento(operacao: String, extra: Dictionary = {}) -> void:
	if _confirmando or _animando or Time.get_ticks_msec() < _protegido_ate:
		return
	var s: GameState = Game.state
	var p := extra.duplicate(true)
	p["evento"] = _ev_id
	_confirmando = true
	var r: Dictionary = Game.executar_evento_dinamico(operacao, p, int(EV.estado(s).get("revisao", 0)))
	_confirmando = false
	_proteger_toque()
	if not _ativo:
		return
	if not bool(r.get("ok", false)):
		_erro = str(r.get("motivo", ""))
		_montar()
		return
	_erro = ""
	_escolha = ""
	if operacao == "reconhecer":
		fechar()
		return
	if operacao == "dispensar":
		_ir("lista")
		return
	var ev: Dictionary = EV.evento(Game.state, _ev_id)
	_resultado_acao = str(ev.get("resultado", ""))
	if r.has("tentativa"):
		_ultima = str(r["tentativa"]["id"])
		_animando = not Settings.reduzir_movimento
		_tela = "rolagem" if _animando else "resultado"
	elif operacao == "decidir":
		_tela = "resultado"
		_ultima = ""
	else:
		_tela = "evento"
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

	var s: GameState = Game.state
	var ev: Dictionary = EV.evento(s, _ev_id)
	if _tela == "evento" and not ev.is_empty() and EV.aberto(ev) and str(ev["canal"]) in ["po", "gestor"]:
		_reuniao(s, ev)
		return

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

	var cab := PanelContainer.new()
	cab.name = "Cabecalho"
	cab.add_theme_stylebox_override("panel", _estilo(Paleta.FUNDO_MENU, Paleta.LILAS, 10, 2))
	raiz.add_child(cab)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	cab.add_child(linha)
	var nome := _e("titulo")
	if _tela == "historico":
		nome = _e("historico")
	elif _tela in ["evento", "rolagem", "resultado"] and not ev.is_empty():
		nome = EV.titulo(ev)
	var t := _label(nome, 23, Paleta.AMARELO, "Titulo")
	_uma_linha(t)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(t)
	var local := _label("%s · Sprint %d · %s" % [str(s.emprego.get("empresa", "")), int(s.trabalho.get("sprint_numero", 1)), GameClock.formatar_hora(s.minuto)], 18, Paleta.PAPEL, "Empresa")
	_uma_linha(local)
	local.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	local.custom_minimum_size.x = 330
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

	match _tela:
		"evento":
			if ev.is_empty():
				_tela_lista(corpo, s)
			else:
				_tela_evento(corpo, s, ev)
		"rolagem", "resultado":
			_tela_resultado_evento(corpo, s, ev)
		"historico":
			_tela_historico_eventos(corpo, s)
		_:
			_tela_lista(corpo, s)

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


func _rodape_evento(ev: Dictionary = {}) -> void:
	var obrigatorio := _obrigatorio()
	if not obrigatorio:
		if _tela == "lista":
			_acao_rodape("Fechar", _e("voltar"), fechar)
		elif _tela == "resultado":
			pass
		else:
			_acao_rodape("Voltar", _e("lista"), _ir.bind("lista"))
	var aviso := _erro
	var cor := Paleta.ROSA
	if aviso.is_empty():
		cor = Paleta.CINZA_CLARO
		if obrigatorio:
			aviso = "Relógio parado até você decidir."
		elif not (EV.estado(Game.state).get("pendente", {}) as Dictionary).is_empty():
			aviso = "Ação interrompida pela daily. O restante continua depois da reunião."
	var l := _label(aviso, 17, cor, "Aviso")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rodape.add_child(l)
	if not ev.is_empty() and EV.aberto(ev):
		if str(ev["tipo"]) == "incidente" and obrigatorio:
			_acao_rodape("Depois", _e("depois"), _agir_evento.bind("reconhecer", {}))
		elif not bool(ev["obrigatorio"]) and str(ev["tipo"]) != "incidente":
			_acao_rodape("Dispensar", "Deixar sem atender", _agir_evento.bind("dispensar", {}))


func _situacao(ev: Dictionary) -> String:
	return str({"aberto": "Aberto", "mitigado": "Mitigado", "resolvido": "Resolvido",
		"concluido": "Concluído", "expirado": "Expirado", "dispensado": "Sem atendimento"}.get(str(ev["estado"]), ev["estado"]))


func _tela_lista(corpo: HBoxContainer, s: GameState) -> void:
	var esq := _coluna(corpo, "Abertos", 1.5)
	var dir := _coluna(corpo, "Contexto", 1.0)
	var d: Dictionary = EV.estado(s)
	_secao(esq, "Eventos abertos")
	var n := 0
	var ordem: Array = d.get("ordem", [])
	for i in range(ordem.size() - 1, -1, -1):
		var ev: Dictionary = d["eventos"][ordem[i]]
		if not EV.aberto(ev) or str(ev["canal"]) == "daily":
			continue
		n += 1
		var b := _opcao(esq, "Evento%d" % i, "%s\n%s · %s" % [EV.titulo(ev), EV.canal(str(ev["canal"])), _situacao(ev)], _abrir_evento.bind(str(ev["id"])))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if n == 0:
		_add(esq, _e("vazio"), Paleta.CINZA_CLARO, 18, "Vazio")
	var c: Dictionary = EV.contexto(s)
	_secao(dir, "Expediente")
	_add(dir, "%s · %s" % [str(c["empresa"]), str(c["cargo"])])
	_add(dir, "Restam %d dia(s) na sprint e %d pontos no quadro." % [int(c["dias"]), int(c["restantes"])])
	_add(dir, "Produção: %s · exposição %s" % [str(c["producao"]), str(c["exposicao"])])
	_add(dir, "Bugs em produção: %d" % int(c["bugs_producao"]))
	_add(dir, "Infraestrutura: %s" % str(c["infra"]))
	_add(dir, "Eventos hoje: %d de %d" % [int(d.get("por_dia", {}).get(str(s.dia), 0)), int(EV.dados()["limites"]["por_dia"])], Paleta.CINZA_CLARO, 17)
	_rodape_evento()
	_acao_rodape("AbrirHistorico", _e("historico"), _ir.bind("historico"))


func _reuniao(s: GameState, ev: Dictionary) -> void:
	var canal := str(ev["canal"])
	var chefe := Catalogo.chefe(str(s.emprego.get("chefe", "")))
	var principal: Dictionary
	if canal == "gestor":
		principal = {"id": "principal", "nome": str(chefe["nome"]), "cargo": str(chefe["cargo"]), "cenario": "escritorio",
			"aparencia": Aparencia.normalizar(chefe.get("aparencia", {})), "expressao": Expressoes.do_cargo(str(chefe["cargo"]))}
	else:
		var semente := posmod(hash([s.semente, str(s.emprego.get("empresa", "")), "po"]), 100000) + 1
		principal = {"id": "principal", "nome": "Product Owner", "cargo": "", "cenario": "escritorio",
			"aparencia": Aparencia.gerar_npc(semente, "pleno"), "expressao": ""}
	var voce := {"id": "voce", "nome": "Você", "cenario": "escritorio" if str(s.trabalho["jornada"].get("local", "")) == "escritorio" else "quitinete",
		"aparencia": Aparencia.normalizar(s.personagem), "expressao": Expressoes.do_jogador(s)}
	var v: VideochamadaV3 = load(Chamada.CENA_V3).instantiate()
	v.name = "ReuniaoEvento"
	v.fonte_ui = load(UiTheme.CAMINHO_FONTE_TEXTO)
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.configurar("Reunião com o PO" if canal == "po" else "Reunião com o gestor", str(s.emprego.get("empresa", "")), GameClock.formatar_hora(s.minuto), 10, [principal, voce])
	var respostas: Array = []
	var lista: Array = EV.opcoes(s, ev)
	for op: Dictionary in lista:
		var rotulo := "%s · %d min" % [str(op["nome"]), int(op["tempo"])]
		if not bool(op["disponivel"]):
			rotulo += " (indisponível)"
		respostas.append({"id": str(op["id"]), "texto": rotulo})
	v.mostrar_turno(str(principal["nome"]), EV.descricao(s, ev), respostas, _erro)
	if lista.size() > 3:
		# Quatro respostas do PO ficam visíveis ao mesmo tempo.
		var fala := v.find_child("Fala", true, false) as Control
		var rolagem_fala := v.find_child("FalaScroll", true, false) as Control
		var rolagem := v.find_child("Respostas", true, false) as Control
		if fala != null and rolagem_fala != null and rolagem != null:
			fala.position.y = 80
			fala.size.y = 66
			rolagem_fala.position.y = 83
			rolagem_fala.size.y = 60
			rolagem.position.y = 151
			rolagem.size.y = 186
			var alternativas := rolagem.get_node_or_null("Alternativas") as VBoxContainer
			if alternativas != null:
				alternativas.add_theme_constant_override("separation", 3)
	var botoes := v.respostas()
	for i in botoes.size():
		var op: Dictionary = lista[i]
		var motivo := str(op["motivo"])
		if motivo.is_empty():
			motivo = EV.bloqueio(s, int(op["tempo"]))
		botoes[i].name = "Opcao_" + str(op["id"])
		botoes[i].disabled = not motivo.is_empty()
		if not motivo.is_empty():
			botoes[i].tooltip_text = motivo
	v._encadear_foco()
	v.definir_encerrar(false, "Escolha uma resposta para encerrar a reunião.")
	v.resposta_escolhida.connect(func(id: String):
		_agir_evento("decidir", {"opcao": id})
		if is_instance_valid(v) and v.is_inside_tree():
			v.liberar_respostas())
	for p: Dictionary in [principal, voce]:
		var slot := v.slot_camera(str(p["id"]))
		if slot == null:
			continue
		var area := v.area_retrato(str(p["id"]))
		var k := Chamada.escala_do_quadro(str(p["id"]), slot.size.y)
		var busto := Control.new()
		busto.name = "Busto"
		busto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		busto.scale = Vector2(k, k)
		slot.add_child(busto)
		var figura := FiguraPersonagem.new()
		figura.definir(p["aparencia"])
		figura.definir_base(str(p.get("expressao", "")))
		figura.position = figura.posicao_do_rosto(area / float(k)).floor()
		busto.add_child(figura)
	v.destacar("principal")
	v.focar_primeira.call_deferred()


func _tela_evento(corpo: HBoxContainer, s: GameState, ev: Dictionary) -> void:
	var esq := _coluna(corpo, "Detalhes", 1.0)
	var dir := _coluna(corpo, "Escolhas", 1.15)
	var incidente := str(ev["tipo"]) == "incidente"
	var c: Dictionary = ev["contexto"]
	if incidente:
		var sev := str(ev["severidade"])
		_add(esq, "%s · %s · %s" % [sev, str(EV.dados()["severidades"][sev]), _situacao(ev)], Paleta.ROSA if EV.aberto(ev) else Paleta.VERDE, 21, "Severidade")
	else:
		_secao(esq, EV.canal(str(ev["canal"])))
	_add(esq, EV.descricao(s, ev), Paleta.PAPEL, 18, "Descricao")
	if incidente:
		for linha: String in EV.evidencias(s, ev):
			_add(esq, linha, Paleta.LILAS, 17)
		if EV.aberto(ev):
			for fonte: String in ["logs", "metricas"]:
				var repetir := bool(ev.get("requer_investigacao", false))
				if (ev["investigacoes"] as Array).has(fonte) and not repetir:
					continue
				var minutos := int(EV.dados()["investigacao"][fonte])
				var rotulo := ("Consultar logs" if fonte == "logs" else "Consultar métricas") + " · %d min" % minutos
				var motivo_inv := EV.bloqueio(s, minutos)
				if EnergiaAtividade.ativa():
					rotulo = EnergiaAtividade.rotulo(rotulo, EV.custo_energia(s, ev, "investigar", "", minutos))
					if motivo_inv.is_empty():
						motivo_inv = EV.motivo_energia(s, ev, "investigar", "", minutos)
						if not motivo_inv.is_empty():
							rotulo += "\n" + motivo_inv
				var bi := _opcao(esq, "Investigar_" + fonte, rotulo, _agir_evento.bind("investigar", {"fonte": fonte}), false, motivo_inv)
				if EnergiaAtividade.ativa():
					bi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif EventosEquipe.eh(str(ev["tipo"])):
		var m := EventosEquipe.membro(s, ev)
		if not m.is_empty():
			var h := HBoxContainer.new()
			h.name = "MembroEvento"
			h.add_theme_constant_override("separation", 8)
			esq.add_child(h)
			var janela := Control.new()
			janela.name = "Retrato"
			janela.custom_minimum_size = Vector2(56, 64)
			janela.clip_contents = true
			janela.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(janela)
			var figura := FiguraPersonagem.new()
			figura.definir(Aparencia.normalizar(m["aparencia"]))
			figura.definir_base(Expressoes.do_estado(int(m["energia"]), int(m["estresse"]), int(m["humor"])))
			figura.position = figura.posicao_do_rosto(janela.custom_minimum_size).floor()
			figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
			janela.add_child(figura)
			var info := _label("%s\n%s\n%s %d · %s %d" % [str(m["nome"]), CatalogoCargos.nome_cargo(str(m["cargo"])),
				Equipe.ui("confianca"), int(m["confianca"]), Equipe.ui("satisfacao"), int(m["satisfacao"])], 16, Paleta.CINZA_CLARO)
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(info)
			if EV.aberto(ev) and not _escolha.is_empty() and bool(EV._opcao(str(ev["tipo"]), _escolha).get("social", false)):
				_secao(esq, Equipe.ui("conversa"))
				var pv := EventosEquipe.previa(s, ev)
				var mods: Array[String] = []
				for mod: Dictionary in pv["modificadores"]:
					mods.append("%s %s" % [str(mod["nome"]), Apresentador.sinal(int(mod["valor"]))])
				_add(esq, Equipe.ui("chance_social", {"n": int(pv["probabilidade"])}), Paleta.VERDE, 19, "Probabilidade")
				_add(esq, "%s %d · %s" % [_u("dificuldade"), int(pv["dificuldade"]), " · ".join(mods)], Paleta.CINZA_CLARO, 16, "ModificadoresSociais")
	else:
		_add(esq, "%s · %s\nSprint %d · release %s\nInfraestrutura: %s" % [str(c["empresa"]), str(c["cargo"]), int(c["sprint"]), str(c["release"]), str(c["infra"])], Paleta.CINZA_CLARO, 17)

	if EV.aberto(ev) and str(ev["canal"]) != "daily":
		_secao(dir, "Resolução" if incidente else "O que você faz?")
		var lista: Array = EV.opcoes(s, ev)
		var motivos: Array[String] = []
		for op: Dictionary in lista:
			var rotulo := "%s · %d min" % [str(op["nome"]), int(op["tempo"])]
			if bool(op["d20"]):
				rotulo += " · D20"
			var motivo := str(op["motivo"])
			if motivo.is_empty():
				motivo = EV.bloqueio(s, int(op["tempo"]))
			if EnergiaAtividade.ativa():
				var tipo_acao := "resolver" if incidente else "decidir"
				rotulo = EnergiaAtividade.rotulo(rotulo, EV.custo_energia(s, ev, tipo_acao, str(op["id"]), int(op["tempo"])))
				if motivo.is_empty():
					motivo = EV.motivo_energia(s, ev, tipo_acao, str(op["id"]), int(op["tempo"]))
			if not motivo.is_empty() and not motivos.has(motivo):
				motivos.append(motivo)
			var b := _opcao(dir, "Opcao_" + str(op["id"]), rotulo, _selecionar.bind(str(op["id"])), _escolha == str(op["id"]), motivo)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		for m in motivos:
			_add(dir, m, Paleta.CINZA_CLARO, 16)
		if not _escolha.is_empty():
			var a: Dictionary = EV.montar_d20(s, ev, _escolha)
			if not a.is_empty():
				var previsao := _coluna(corpo, "Previsao", 0.8)
				(corpo.get_node("Detalhes") as Control).size_flags_stretch_ratio = 1.35
				_secao(previsao, str(a["titulo"]))
				_previsao(previsao, Motor.previa(s, a))
	else:
		_secao(dir, _situacao(ev))
		if not str(ev.get("resultado", "")).is_empty():
			_add(dir, str(ev["resultado"]), Paleta.AMARELO, 19, "Mensagem")
	if not str(ev.get("resultado", "")).is_empty() and EV.aberto(ev):
		_add(esq, str(ev["resultado"]), Paleta.AMARELO, 17, "UltimoResultado")

	_rodape_evento(ev)
	if EV.aberto(ev) and str(ev["canal"]) != "daily":
		var motivo := "Escolha uma opção." if _escolha.is_empty() else ""
		var rotulo := "Confirmar"
		if not _escolha.is_empty():
			var a: Dictionary = EV.montar_d20(s, ev, _escolha)
			if not a.is_empty():
				rotulo = "Rolar D20"
			if EnergiaAtividade.ativa():
				for op: Dictionary in EV.opcoes(s, ev):
					if str(op["id"]) == _escolha:
						var tipo_acao := "resolver" if incidente else "decidir"
						rotulo = EnergiaAtividade.rotulo(rotulo, EV.custo_energia(s, ev, tipo_acao, _escolha, int(op["tempo"])))
						motivo = EV.motivo_energia(s, ev, tipo_acao, _escolha, int(op["tempo"]))
		var b := _acao_rodape("Confirmar", rotulo, _agir_evento.bind("decidir", {"opcao": _escolha}), true, motivo)
		b.disabled = not motivo.is_empty()


func _tela_resultado_evento(corpo: HBoxContainer, s: GameState, ev: Dictionary) -> void:
	var t := Motor.tentativa(s, _ultima)
	if t.is_empty():
		var col := _coluna(corpo, "Resultado")
		_secao(col, EV.titulo(ev) if not ev.is_empty() else _e("titulo"))
		_add(col, _resultado_acao, Paleta.AMARELO, 21, "Mensagem")
		_add(col, "Registrado no histórico do expediente.", Paleta.CINZA_CLARO, 17)
	else:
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
			_add(_contexto, "Aguardando o resultado…", Paleta.CINZA_CLARO)
		else:
			_secao(_contexto, Motor.texto(str(t["resultado"])))
			_add(_contexto, "D20: %d · Total: %d · Dificuldade: %d" % [int(t["dado"]), int(t["total"]), int(t["dificuldade"])], Paleta.PAPEL, 17)
			var pendente: Dictionary = EV.estado(s).get("pendente", {})
			if not pendente.is_empty():
				_add(_contexto, "A daily interrompeu a ação. O resultado será aplicado depois da reunião.", Paleta.ROSA, 18, "Mensagem")
			else:
				_add(_contexto, _resultado_acao, Paleta.AMARELO, 20, "Mensagem")
			_add(_contexto, "Produção: %s" % str(R.estado_entrega(s)["producao"]["versao"]), Paleta.LILAS, 17, "VersaoAtiva")
		_apresentador.revelado.connect(_ao_revelar)
		_apresentador.apresentar.call_deferred(Motor.payload(t), Settings.reduzir_movimento, not _animando)
	_espaco_rodape("Resultado salvo.")
	if _animando:
		_acao_rodape("Pular", _e("pular"), _ao_pular, true)
	else:
		_acao_rodape("Continuar", _e("continuar"), _continuar_evento, true)


func _continuar_evento() -> void:
	if Time.get_ticks_msec() < _protegido_ate:
		return
	var ev: Dictionary = EV.evento(Game.state, _ev_id)
	var obrigatorio: Dictionary = EV.decisao_obrigatoria(Game.state)
	if not obrigatorio.is_empty():
		_abrir_evento(str(obrigatorio["id"]))
	elif not ev.is_empty() and str(ev["tipo"]) == "incidente" and EV.aberto(ev) \
			and not (Game.state.trabalho.get("jornada", {}) as Dictionary).has("saldo_acao"):
		_ir("evento")
	else:
		fechar()


func _tela_historico_eventos(corpo: HBoxContainer, s: GameState) -> void:
	var esq := _coluna(corpo, "HistoricoEventos", 1.3)
	var dir := _coluna(corpo, "IndicadoresEventos", 1.0)
	var d: Dictionary = EV.estado(s)
	_secao(esq, "Histórico")
	var ordem: Array = d.get("ordem", [])
	for i in range(ordem.size() - 1, -1, -1):
		var ev: Dictionary = d["eventos"][ordem[i]]
		_add(esq, "Dia %d · %s · %s" % [int(ev["dia"]), EV.titulo(ev), _situacao(ev)], Paleta.LILAS, 18)
		if not str(ev.get("resultado", "")).is_empty():
			_add(esq, str(ev["resultado"]), Paleta.PAPEL, 17)
	if ordem.is_empty():
		_add(esq, "Nenhum evento registrado.", Paleta.CINZA_CLARO)
	_secao(dir, "Indicadores")
	var nomes := {
		"eventos": "Eventos", "decisoes": "Decisões", "po_aceitas": "Pedidos do PO aceitos",
		"po_negociadas": "Pedidos do PO negociados", "po_recusadas": "Pedidos do PO recusados",
		"po_alternativas": "Alternativas propostas ao PO", "incidentes": "Incidentes",
		"incidentes_resolvidos": "Incidentes resolvidos", "incidentes_p0": "Incidentes P0",
		"incidentes_p1": "Incidentes P1", "transparencia": "Comunicação transparente",
		"colaboracao": "Colaboração", "riscos_assumidos": "Riscos assumidos",
	}
	var ind: Dictionary = d.get("indicadores", {})
	for k: String in nomes:
		_add(dir, "%s: %d" % [str(nomes[k]), int(ind.get(k, 0))], Paleta.PAPEL, 17)
	var backlog: Array = d.get("backlog", [])
	if not backlog.is_empty():
		_secao(dir, "Próxima sprint")
		for item: Dictionary in backlog:
			_add(dir, "%s · %d pts" % [str(item["card"]["titulo"]), int(item["card"]["pontos"])], Paleta.PAPEL, 17)
	_rodape_evento()
