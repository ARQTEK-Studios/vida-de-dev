extends SceneTree
## BoletoBank V2 e aviso de descanso (2026-12-27) com o celular e a casa reais.
##   godot --headless -s tests/verificar_banco_v2.gd
##   godot -s tests/verificar_banco_v2.gd -- --capturas [--tam=1688x780]
## Capturas em _arquivo_local/relatorios_validacao/boletobank_v2/<LxA>/. Não escreve no save.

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
	var pasta := ProjectSettings.globalize_path("res://_arquivo_local/relatorios_validacao/boletobank_v2/%dx%d/" % [tam.x, tam.y])
	DirAccess.make_dir_recursive_absolute(pasta)
	root.get_texture().get_image().save_png(pasta + nome + ".png")


func app() -> Control:
	return cel.call("app") as Control


func no(nome: String) -> Node:
	return app().find_child(nome, true, false)


func texto(nome: String) -> String:
	var l := no(nome) as Label
	return l.text if l != null else ""


func visivel(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var pai := c.get_parent()
	while pai:
		if pai is ScrollContainer:
			r = r.intersection((pai as Control).get_global_rect())
		pai = pai.get_parent()
	return r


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


func modal() -> Node:
	return cel.find_child("Confirmacao", true, false)


## Nada visível sai do painel; rótulos ficam dentro do cartão; corpo não cobre o rodapé.
func limites(etapa: String) -> void:
	var area := app().get_global_rect().grow(0.5)
	for item in app().find_children("*", "Control", true, false):
		var c := item as Control
		if not c.is_visible_in_tree() or c.get_global_rect().size == Vector2.ZERO or _dentro_de_rolagem(c):
			continue
		verificar(area.encloses(c.get_global_rect()), "%s: %s dentro do painel" % [etapa, c.name])
		if c is Label and c.get_parent() is Panel:
			var pai := c.get_parent() as Control
			verificar(pai.get_global_rect().grow(0.5).encloses(c.get_global_rect()), "%s: texto %s dentro de %s" % [etapa, c.name, pai.name])
	var fim := 0.0
	for item in (no("Corpo") as Control).get_children():
		var n := item as Control
		if n != null and n.is_visible_in_tree():
			fim = maxf(fim, n.get_global_rect().end.y)
	verificar(fim <= (no("Rodape") as Control).get_global_rect().position.y + 0.5, "%s: corpo não cobre o rodapé" % etapa)
	# Dentro das rolagens: nada vaza na horizontal.
	for nome in ["ListaVencimentos", "ListaContas", "ListaExtrato", "ListaRecebimentos"]:
		var r := no(nome) as ScrollContainer
		if r == null or not r.is_visible_in_tree():
			continue
		for item in r.find_children("*", "Control", true, false):
			var c := item as Control
			if c.is_visible_in_tree() and c.get_global_rect().size.x > 0:
				verificar(c.get_global_rect().end.x <= r.get_global_rect().end.x + 0.5, "%s: %s não vaza da rolagem" % [etapa, c.name])


func _dentro_de_rolagem(c: Control) -> bool:
	var pai := c.get_parent()
	while pai != null and pai != app():
		if pai is ScrollContainer:
			return true
		pai = pai.get_parent()
	return false


func rodar() -> void:
	capturas = OS.get_cmdline_user_args().has("--capturas")
	var limite := 300.0 if capturas else 90.0
	create_timer(limite).timeout.connect(func() -> void:
		printerr("BoletoBank V2: excedeu %d s." % int(limite))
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
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(-20, -20), Vector2(-10, -20), Vector2(-10, -10)]))
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		await create_timer(0.5).timeout
	game = root.get_node("Game")
	game.state = Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(game.state)
	game.rodando = false
	var s: GameState = game.state
	# Duas contas abertas: aluguel vencendo amanhã (urgente) e uma parcela a vencer depois (antecipada).
	s.dia = 29
	Banco.atualizar(s)
	s.contas.append({"id": "divida:9:40", "nome": "Parcela do notebook", "valor": 20000, "vencimento": 40, "divida": 9, "paga": false, "paga_dia": 0})
	s.saldo = 85000
	# Recebimentos de dois contratos (folhas de empresas diferentes).
	s.folhas.append({"empresa": "VendeEx", "candidatura": "c-a", "mes": Calendario.indice_mes(s.dia), "inicio": 1, "fim": 30, "dias_base": 30,
		"salario": 670000, "bruto": 670000, "inss": 0, "ir": 0, "liquido": 670000, "pagamento": "dia_10", "dia_saldo": 40,
		"adiantamento": 0, "pago_adiantamento": 0, "pago_saldo": 0})
	s.folhas.append({"empresa": "NuBug", "candidatura": "c-b", "mes": Calendario.indice_mes(s.dia), "inicio": 1, "fim": 30, "dias_base": 30,
		"salario": 750000, "bruto": 750000, "inss": 0, "ir": 0, "liquido": 750000, "pagamento": "quinto_util", "dia_saldo": 36,
		"adiantamento": 0, "pago_adiantamento": 0, "pago_saldo": 0})
	cel = load("res://scenes/celular/celular.tscn").instantiate()
	root.add_child(cel)
	await acomodar()
	cel.abrir_app("banco")
	await acomodar()

	# 1. Resumo.
	verificar(app().has_method("painel_cheio") and app().call("aba") == 0, "Banco abre no Resumo, painel cheio")
	verificar(texto("Saldo") == Finance.formatar_moeda(85000, s.moeda), "saldo disponível")
	verificar(texto("TotalAberto") == Finance.formatar_moeda(Banco.total_em_aberto(s), s.moeda), "total das contas abertas")
	verificar(texto("Pendencias").begins_with("2 pend"), "quantidade de pendências")
	var aluguel_id := ""
	for c in Banco.contas_abertas(s):
		if str(c["id"]).begins_with("aluguel:"):
			aluguel_id = str(c["id"])
	var b_aluguel := app().call("botao_pagar", aluguel_id) as Button
	var b_parcela := app().call("botao_pagar", "divida:9:40") as Button
	verificar(b_aluguel != null and b_parcela != null, "cada conta elegível tem Pagar agora")
	if b_aluguel == null or b_parcela == null:
		quit(1)
		return
	verificar(str(b_aluguel.get_meta("estado")) == BoletoBank.CTA_URGENTE, "aluguel vencendo: CTA amarelo")
	verificar(str(b_parcela.get_meta("estado")) == BoletoBank.CTA_ANTECIPADO, "parcela distante: CTA de contorno lilás")
	var linha := b_aluguel.get_parent() as Control
	verificar(absf(b_aluguel.get_global_rect().end.x - linha.get_global_rect().end.x) <= 8.0, "Pagar agora alinhado à direita da conta")
	limites("resumo")
	await captura("01-resumo")

	# 2. Modal: Cancelar não muda nada; Confirmar debita exatamente uma vez.
	var antes := JSON.stringify(s.to_dict())
	await clicar(b_aluguel)
	var m := modal()
	verificar(m != null, "Pagar agora abre a confirmação")
	var textos := ""
	if m != null:
		for l in m.find_children("*", "Label", true, false):
			textos += (l as Label).text + "\n"
	var valor_aluguel := int(Banco.conta(s, aluguel_id)["valor"])
	verificar(textos.contains("Aluguel") and textos.contains(Finance.formatar_moeda(valor_aluguel, s.moeda)), "confirmação com conta e valor")
	verificar(textos.contains(Finance.formatar_moeda(85000, s.moeda)) and textos.contains(Finance.formatar_moeda(85000 - valor_aluguel, s.moeda)), "saldo atual e restante")
	await captura("05-modal-pagamento")
	await clicar(m.find_child("Cancelar", true, false) as Control)
	verificar(modal() == null and JSON.stringify(s.to_dict()) == antes, "Cancelar não muda nada")
	var extrato_antes := s.extrato.size()
	await tocar(app().call("botao_pagar", aluguel_id) as Control)
	var ok := modal().find_child("Confirmar", true, false) as Button
	ok.pressed.emit()
	ok.pressed.emit() # duplo toque
	await acomodar()
	verificar(s.saldo == 85000 - valor_aluguel, "um único débito")
	verificar(s.extrato.size() == extrato_antes + 1, "uma linha no extrato")
	verificar(bool(Banco.conta(s, aluguel_id)["paga"]), "conta quitada")
	verificar(app().call("botao_pagar", aluguel_id) == null, "conta paga sai dos próximos vencimentos")
	verificar(texto("Pendencias").begins_with("1 pend"), "pendências atualizadas")
	verificar(not game.pagar_conta(aluguel_id) and s.saldo == 85000 - valor_aluguel, "pagar de novo é recusado")
	verificar((no("Aviso") as Label).text == BoletoBank.FRASES["pago"], "aviso de pagamento feito")

	# 3. Saldo insuficiente: botão cinza e nada abre.
	s.saldo = 5000
	app().call("trocar_aba", 1)
	await acomodar()
	app().call("trocar_aba", 0)
	await acomodar()
	var cinza := app().call("botao_pagar", "divida:9:40") as Button
	verificar(cinza.disabled and str(cinza.get_meta("estado")) == BoletoBank.CTA_SEM_SALDO, "sem saldo: Pagar agora cinza")
	app().call("pedir_pagamento", "divida:9:40")
	await acomodar()
	verificar(modal() == null and s.saldo == 5000, "sem saldo não abre a confirmação nem paga")
	# Saldo some entre abrir e confirmar: a confirmação revalida.
	s.saldo = 85000
	app().call("trocar_aba", 1)
	await acomodar()
	app().call("trocar_aba", 0)
	await acomodar()
	app().call("pedir_pagamento", "divida:9:40")
	await acomodar()
	s.saldo = 100
	(modal().find_child("Confirmar", true, false) as Button).pressed.emit()
	await acomodar()
	verificar(s.saldo == 100 and not bool(Banco.conta(s, "divida:9:40")["paga"]), "confirmação revalida o saldo")
	s.saldo = 85000 - valor_aluguel

	# 4. Contas, Extrato e Recebimentos (clique, toque e teclado).
	await clicar(no("AbaContas") as Control)
	verificar(app().call("aba") == 1 and no("ListaContas") != null, "aba Contas por clique")
	await tocar(no("Filtro_pagas") as Control)
	verificar(no("Conta_" + aluguel_id.replace(":", "_")) != null, "filtro Pagas mostra o aluguel pago")
	await clicar(no("Filtro_abertas") as Control)
	limites("contas")
	await captura("02-contas")
	await tocar(no("AbaExtrato") as Control)
	verificar(app().call("aba") == 2, "aba Extrato por toque")
	var primeira := (no("ListaExtrato") as ScrollContainer).get_child(0).get_child(0) as Control
	verificar(primeira != null and str((primeira.find_child("Descricao", true, false) as Label).text).begins_with("Aluguel"), "extrato mostra o pagamento primeiro")
	verificar(str((primeira.find_child("Valor", true, false) as Label).text).begins_with("-"), "saída com sinal negativo")
	limites("extrato")
	await captura("03-extrato")
	(no("AbaRecebimentos") as Button).grab_focus()
	await tecla(KEY_ENTER)
	verificar(app().call("aba") == 3, "aba Recebimentos por teclado")
	var empresas := {}
	for l in (no("ListaRecebimentos") as Control).find_children("Empresa", "Label", true, false):
		empresas[(l as Label).text] = true
	verificar(empresas.has("VendeEx") and empresas.has("NuBug"), "recebimentos de dois contratos")
	verificar(texto("Total") == Finance.formatar_moeda(670000 + 750000, s.moeda), "total previsto do período")
	verificar(texto("Saldo") == "", "recebimentos não aparecem como saldo")
	limites("recebimentos")
	await captura("04-recebimentos")
	await tecla(KEY_ESCAPE)
	verificar(cel.painel_aberto() and app().call("aba") == 0, "Esc volta ao Resumo")
	cel.queue_free()
	await acomodar()

	# 5. Descanso na casa: aviso discreto com as variações aplicadas.
	s.dia = 8
	s.minuto = 1300
	s.energia = 30
	s.estresse = 80
	s.contas.clear()
	game.chegada_pendente = false
	var casa: Node = load("res://scenes/casa/casa.tscn").instantiate()
	root.add_child(casa)
	current_scene = casa
	await acomodar(20)
	game.rodando = false
	game.dormir()
	await acomodar(10)
	var aviso := casa.call("aviso_descanso") as Control
	if aviso != null:
		var minimo := aviso.get_combined_minimum_size()
		verificar(aviso.size.x >= minimo.x - 0.5 and aviso.size.y >= minimo.y - 0.5, "aviso de descanso sem texto cortado")
	verificar(aviso != null and aviso.visible, "aviso de descanso ao acordar")
	var linhas := ""
	if aviso != null:
		for l in aviso.find_children("*", "Label", true, false):
			linhas += (l as Label).text + "\n"
		verificar(aviso.mouse_filter == Control.MOUSE_FILTER_IGNORE, "aviso não bloqueia toque")
		var chip := casa.find_child("AvisoChip", true, false) as Control
		if chip != null and chip.visible:
			verificar(not aviso.get_global_rect().intersects(chip.get_global_rect()), "aviso de descanso não cruza o aviso central")
		for b in casa.find_children("*", "Button", true, false):
			var bt := b as Button
			if bt.is_visible_in_tree() and bt.get_global_rect().size.x > 0:
				verificar(not aviso.get_global_rect().intersects(bt.get_global_rect()), "aviso não cobre o botão %s" % bt.name)
	verificar(linhas.contains("Energia: +45") and linhas.contains("Estresse: -24"), "variações do sono: %s" % linhas.replace("\n", " | "))
	verificar(s.energia == 75 or s.energia == 70, "energia 30 → 75 (pet pode descontar à noite)")
	await captura("06-descanso")
	casa.queue_free()
	await acomodar()

	settings.reduzir_movimento = reduzir
	print("BoletoBank V2: %d falhas" % falhas)
	quit(0 if falhas == 0 else 1)
