extends SceneTree
## Carreira V1, lote 1: detalhe da vaga com compatibilidade técnica, em quatro proporções.
## Revisão 2026-12-27 (ADR 0028): habilidades não bloqueiam; o CTA fica disponível.
##   godot --headless -s tests/verificar_carreira.gd
##   godot -s tests/verificar_carreira.gd -- --capturas
##   godot --resolution 844x390 -s tests/verificar_carreira.gd -- --capturas --resolucao-atual
## Usa save em memória. Capturas em _arquivo_local/relatorios_validacao/carreira_v1/.

const PASTA := "res://_arquivo_local/relatorios_validacao/carreira_v1/"

var falhas := 0
var total := 0
var game: Node
var celular: Control
var capturas := false
var pasta := ""
var quadro := 0


func _init() -> void:
	rodar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
	total += 1
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func acomodar(n := 4) -> void:
	for i in n:
		await process_frame


func captura(nome: String, gif := false) -> void:
	if not capturas or DisplayServer.get_name() == "headless":
		return
	await create_timer(0.15).timeout
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(pasta + nome + ".png")
	if gif and pasta.ends_with("844x390/"):
		img.save_png(pasta + "gif-%02d.png" % quadro)
		quadro += 1


func centro(c: Control) -> Vector2:
	return c.get_global_transform_with_canvas() * (c.size * 0.5)


func acionar(c: Control, tipo: String) -> void:
	var p := centro(c)
	if tipo == "teclado":
		c.grab_focus()
		await acomodar(2)
		await tecla(KEY_ENTER)
		return
	if tipo == "toque":
		var pt := root.get_final_transform() * p
		for apertado in [true, false]:
			var t := InputEventScreenTouch.new()
			t.index = 0
			t.position = pt
			t.pressed = apertado
			Input.parse_input_event(t)
			await acomodar(2)
		await acomodar()
		return
	var pm := root.get_final_transform() * p
	var mover := InputEventMouseMotion.new()
	mover.position = pm
	mover.global_position = pm
	Input.parse_input_event(mover)
	await acomodar(2)
	for apertado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = apertado
		e.position = pm
		e.global_position = pm
		if apertado:
			e.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(e)
		await acomodar(2)
	await acomodar()
	if DisplayServer.get_name() != "headless":
		await create_timer(0.12).timeout


func tecla(codigo: Key) -> void:
	for apertado in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.physical_keycode = codigo
		e.pressed = apertado
		Input.parse_input_event(e)
		await acomodar(2)
	await acomodar()


func app() -> Control:
	return celular.app()


func abrir(id: String, tipo: String, contexto: String) -> void:
	var a := app()
	if a.modo() != "vagas":
		await acionar(a.get_node("Rodape/Voltar"), tipo)
	var card: Control = a.cartao(id)
	verificar(card != null, contexto + ": card " + id)
	if card == null:
		return
	a.lista_rolagem().ensure_control_visible(card)
	await acomodar()
	if tipo == "teclado":
		await acionar(card, tipo)
	else:
		await acionar(card.find_child("VerVaga", true, false), tipo)
	verificar(a.modo() == "detalhe_vaga" and a.vaga_aberta() == id, "%s: %s abre %s" % [contexto, tipo, id])


func conferir(id: String, contexto: String) -> void:
	var s: GameState = game.state
	var a := app()
	var det: ScrollContainer = a.detalhe_rolagem()
	var bloco := det.find_child("RequisitosCarreira", true, false) as Control
	verificar(bloco != null, contexto + ": bloco de habilidades")
	if bloco == null:
		return
	var v := Linkadao.vaga_aberta(s, id)
	var o := Linkadao.oportunidade(s, v)
	var c: Dictionary = o["carreira"]
	var textos: Array = det.find_children("*", "Label", true, false).map(func(l): return str(l.text))
	for esperado in [str(o["cargo"]), str(o["salario_texto"]), str(c["cargo_nome"]), "Contrato: " + str(o["contratacao"]).to_upper()]:
		verificar(textos.has(esperado), contexto + ": mostra " + str(esperado))
	verificar(textos.any(func(t): return str(t).contains(str(o["empresa"]))), contexto + ": mostra empresa")
	var responsabilidades := det.find_child("Responsabilidades", true, false) as Control
	verificar(responsabilidades != null and (responsabilidades.find_child("Item", true, false) as Label).text == str(c["responsabilidades"]), contexto + ": responsabilidades")
	var esperados: Array[String] = ["Compatibilidade técnica", str(c["mensagem"]),
		CatalogoCargos.texto("dificuldade") % str(c["dificuldade"]).to_lower()]
	for h in c["habilidades"]:
		esperados.append("%s %s" % ["✓" if bool(h["atende"]) else "×",
			CatalogoCargos.texto("habilidade_comparada") % [str(h["nome"]), int(h["atual"]), int(h["exigido"])]])
	esperados.append(str(c["aviso"]))
	var rotulos := bloco.find_children("*", "Label", true, false).map(func(l): return str(l.text))
	verificar(rotulos == esperados, "%s: compatibilidade, dificuldade, atual e exigido (%s)" % [contexto, str(rotulos)])
	verificar(str(c["mensagem"]).begins_with("Compatibilidade técnica: %d%%." % int(c["compatibilidade"])), contexto + ": percentual")
	var corpo := bloco.get_parent()
	var anterior := corpo.get_child(bloco.get_index() - 1)
	var seguinte := corpo.get_child(bloco.get_index() + 1)
	verificar(anterior.name in [&"Resumo", &"MotivoBloqueio"] and seguinte.name == &"Responsabilidades",
		contexto + ": compatibilidade entre o resumo e as responsabilidades (%s / %s)" % [anterior.name, seguinte.name])
	var area := det.get_global_rect().grow(1)
	var rb := bloco.get_global_rect()
	# Ao abrir, sem rolar: título, linha de compatibilidade e início da lista de habilidades.
	verificar(det.scroll_vertical == 0, contexto + ": detalhe abre no topo")
	var visiveis: Array = [bloco.find_children("*", "Label", true, false)[0],
		bloco.find_child("Compatibilidade", true, false)]
	# Cargo indisponível (flag desligada, o gerador não cria a vaga): o aviso de bloqueio empurra a
	# primeira habilidade para baixo da dobra em 844x390 (y 304..325, área visível até 300).
	if not bool(c.get("indisponivel", false)):
		visiveis.append(bloco.find_child("Habilidades", true, false).get_child(0))
	for no in visiveis:
		var r: Rect2 = no.get_global_rect()
		verificar(area.encloses(r), "%s: '%s' visível ao abrir (%s / área %s)" % [contexto, no.text, str(r), str(det.get_global_rect())])
	verificar(rb.position.x >= area.position.x and rb.end.x <= area.end.x, "%s: bloco na largura do detalhe %s / %s" % [contexto, str(rb), str(area)])
	for no in bloco.find_children("*", "Label", true, false):
		var l := no as Label
		var r := l.get_global_rect()
		verificar(rb.grow(1).encloses(r), "%s: %s dentro do bloco (%s / %s)" % [contexto, l.text, str(r), str(rb)])
		if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var fonte := l.get_theme_font("font")
			var largura := fonte.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
			verificar(largura <= l.size.x + 1, "%s: texto inteiro '%s' (%.1f / %.1f)" % [contexto, l.text, largura, l.size.x])
	var rodape: Control = a.get_node("Rodape")
	verificar(not det.get_global_rect().intersects(rodape.get_global_rect()), contexto + ": rodapé separado do detalhe")


func rolar_ate_bloco() -> void:
	var det: ScrollContainer = app().detalhe_rolagem()
	var bloco := det.find_child("RequisitosCarreira", true, false) as Control
	if bloco == null:
		verificar(false, "bloco de habilidades para rolar")
		return
	det.ensure_control_visible(bloco)
	await acomodar()
	verificar(det.get_global_rect().grow(1).encloses(bloco.get_global_rect()), "compatibilidade técnica inteira visível")
	det.scroll_vertical = 10000
	await acomodar()
	var aviso := det.find_child("AvisoFiccao", true, false) as Control
	verificar(aviso != null and det.get_global_rect().grow(1).encloses(aviso.get_global_rect()), "detalhe rola até o aviso de empresa fictícia")


func rodar() -> void:
	create_timer(120.0).timeout.connect(func():
		printerr("Verificação de carreira excedeu 120 segundos.")
		quit(1))
	capturas = OS.get_cmdline_user_args().has("--capturas")
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nfunc escrever(_dados: Dictionary) -> Error:\n\treturn OK\n"
	verificar(memoria.reload() == OK, "save em memória")
	root.get_node("SaveSystem").set_script(memoria)
	game = root.get_node("Game")
	var settings := root.get_node("Settings")
	settings.reduzir_movimento = true

	var tamanhos: Array[Vector2i] = [Vector2i(844, 390), Vector2i(1688, 780), Vector2i(2400, 1080), Vector2i(1024, 768)]
	# Com Xvfb, window_set_size não muda a janela: use --resolution e --resolucao-atual.
	if OS.get_cmdline_user_args().has("--resolucao-atual") and DisplayServer.get_name() != "headless":
		tamanhos = [DisplayServer.window_get_size()]
	for tamanho in tamanhos:
		if DisplayServer.get_name() == "headless":
			root.size = tamanho
		else:
			DisplayServer.window_set_size(tamanho)
		await acomodar(6)
		var contexto := "%dx%d" % [tamanho.x, tamanho.y]
		pasta = ProjectSettings.globalize_path(PASTA + contexto + "/")
		if capturas:
			DirAccess.make_dir_recursive_absolute(pasta)
		var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata", "regiao_grupo": "brasil", "regiao_lugar": "Paraíba"})
		load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
		var modelo: Dictionary = s.vagas[0].duplicate(true)
		s.vagas.clear()
		var definicoes := [
			["senior", "senior", "back", "Back-end Python Sênior"],
			["junior", "junior", "front", "Front-end React Júnior"],
			["mobile", "pleno", "mobile", "Mobile Flutter Pleno"],
			["cto", "cto", "back", "CTO"],
		]
		for d in definicoes:
			var v := modelo.duplicate(true)
			v.merge({"id": d[0], "nivel": d[1], "stack": d[2], "cargo": d[3], "salario_oculto": false, "ghosting": 0.0}, true)
			s.vagas.append(v)
		game.state = s
		game.rodando = false
		celular = load("res://scenes/celular/celular.tscn").instantiate()
		root.add_child(celular)
		await acomodar(6)
		celular.selecionar_app("vagas")
		await acomodar(6)
		if DisplayServer.get_name() != "headless":
			await create_timer(0.6).timeout
		var antes := JSON.stringify(s.to_dict())
		await captura("01-lista", true)

		await abrir("senior", "mouse", contexto)
		conferir("senior", contexto + " sênior")
		await captura("02-detalhe", true)
		await rolar_ate_bloco()
		await captura("03-compatibilidade-baixa", true)
		verificar(not CatalogoCargos.dados().has("exigir_requisitos"), contexto + ": sem chave de bloqueio por habilidades")
		var acao: Button = app().get_node("Rodape/Acao")
		verificar(not bool(app().estado_rodape()["acao_desabilitada"]), contexto + ": sênior sem habilidades com CTA habilitado")
		verificar(acao.text == "Candidatar-se", contexto + ": CTA Candidatar-se (" + acao.text + ")")
		verificar(app().detalhe_rolagem().find_child("MotivoBloqueio", true, false) == null, contexto + ": sem motivo de bloqueio")
		var dif := app().detalhe_rolagem().find_child("Dificuldade", true, false) as Label
		verificar(dif != null and dif.text.contains("muito alta"), contexto + ": dificuldade estimada muito alta")

		await abrir("mobile", "toque", contexto)
		conferir("mobile", contexto + " mobile")
		verificar(not bool(app().estado_rodape()["acao_desabilitada"]), contexto + ": mobile habilitado sem habilidades")
		await abrir("cto", "teclado", contexto)
		conferir("cto", contexto + " cto")
		# Restrição que já existia: cargo ainda não liberado.
		verificar(acao.disabled and acao.text == CatalogoCargos.texto("botao_indisponivel"), contexto + ": CTO segue indisponível pela flag do cargo")
		verificar(JSON.stringify(s.to_dict()) == antes, contexto + ": abrir detalhes não altera o save")

		# Critério 1: personagem com habilidades mínimas se candidata à vaga sênior pela interface.
		await abrir("senior", "mouse", contexto)
		await acionar(acao, "mouse")
		verificar(celular.confirmacao_aberta(), contexto + ": sênior pede confirmação")
		if celular.confirmacao_aberta():
			await acionar(celular.confirmacao().find_child("Confirmar", true, false), "mouse")
		var enviada := ProcessoSeletivo.situacao(s, "senior")
		verificar(str(enviada.get("etapa", "")) == "enviada", contexto + ": candidatura sênior enviada")
		verificar(str(enviada.get("dificuldade", "")) == "muito_alta", contexto + ": dificuldade registrada no envio")
		await captura("04-senior-enviada", true)
		if celular.popup() != null and celular.popup().aberto():
			celular.popup().fechar()
		await acomodar()

		# Compatível: Front-end 5, distribuído pela regra de Progressao.
		s.progressao[Progressao.POOL_LIVRES] = int(s.progressao[Progressao.POOL_LIVRES]) + 5
		while Progressao.valor(s, "front") < 5:
			Progressao.atribuir(s, "front", Progressao.POOL_LIVRES, Progressao.proxima_operacao(s))
		var tipo := "mouse"
		await abrir("junior", tipo, contexto)
		conferir("junior", contexto + " compatível")
		verificar(not acao.disabled, contexto + ": candidatura compatível habilitada")
		await rolar_ate_bloco()
		await captura("05-habilidades-compativeis", true)

		await acionar(acao, "toque")
		verificar(celular.confirmacao_aberta(), contexto + ": toque pede confirmação")
		if celular.confirmacao_aberta():
			await acionar(celular.confirmacao().find_child("Cancelar", true, false), "mouse")
		verificar(s.candidaturas.size() == 1, contexto + ": cancelar não envia")

		await acionar(acao, "teclado")
		verificar(celular.confirmacao_aberta(), contexto + ": teclado pede confirmação")
		await captura("06-confirmacao", true)
		if celular.confirmacao_aberta():
			await acionar(celular.confirmacao().find_child("Confirmar", true, false), "mouse")
		verificar(s.candidaturas.size() == 2, contexto + ": candidatura enviada uma vez")
		await captura("07-enviada", true)
		if celular.popup() != null and celular.popup().aberto():
			celular.popup().fechar()
		await acionar(app().get_node("Rodape/Voltar"), "teclado")
		verificar(app().modo() == "vagas", contexto + ": teclado volta à lista")
		celular.free()
		await acomodar()

	print("Carreira V1: %d verificações, %d falhas" % [total, falhas])
	quit(1 if falhas > 0 else 0)
