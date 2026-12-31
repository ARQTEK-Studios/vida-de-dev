extends "res://tests/verificar_integracao_expediente.gd"
## Responsabilidades e gestão de equipe (ADRs 0040 e 0041) na cena real.
##   godot --headless -s tests/verificar_equipe.gd
##   godot --resolution 844x390 -s tests/verificar_equipe.gd -- --capturas

const Q := preload("res://tests/apoio_equipe.gd")


func equipe() -> Control:
	return cena.find_child("PainelEquipe", true, false) as Control


func nome_card(c: Dictionary) -> String:
	return str(c["codigo"]).replace(".", "_")


func conferir_equipe(contexto: String) -> void:
	verificar(is_instance_valid(painel), contexto + ": painel aberto")
	if not is_instance_valid(painel):
		return
	var area := painel.get_global_rect().grow(0.5)
	var rodape := no("Rodape")
	verificar(rodape != null and area.encloses(rodape.get_global_rect()), contexto + ": rodapé visível")
	var botoes: Array[Button] = []
	for c: Control in painel.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c is ScrollBar or c.get_parent() is ScrollBar:
			continue
		if c is FiguraPersonagem or _na_figura(c):
			continue
		var sc := _scroll(c)
		if sc == null:
			verificar(area.encloses(c.get_global_rect()), "%s: %s dentro do painel %s" % [contexto, c.name, str(c.get_global_rect())])
		else:
			verificar(c.get_global_rect().position.x >= sc.get_global_rect().position.x - 1 and c.get_global_rect().end.x <= sc.get_global_rect().end.x + 1, "%s: %s na largura da rolagem" % [contexto, c.name])
		if c is Button:
			botoes.append(c)
			verificar(c.size.x >= 44 and c.size.y >= 28, "%s: alvo %s %s" % [contexto, c.name, str(c.size)])
			verificar((c as Button).pressed.get_connections().size() > 0, contexto + ": botão com função " + str(c.name))
	for i in botoes.size():
		for j in range(i + 1, botoes.size()):
			verificar(not _visivel(botoes[i]).intersects(_visivel(botoes[j])), "%s: sobreposição %s/%s" % [contexto, botoes[i].name, botoes[j].name])


func _na_figura(c: Node) -> bool:
	var n := c.get_parent()
	while n != null and n != painel:
		if n is FiguraPersonagem:
			return true
		n = n.get_parent()
	return false


func ver(esperada: String, captura_nome: String) -> void:
	await _f(3)
	igual_tela(esperada)
	conferir_equipe(captura_nome)
	await foto(captura_nome)


func abrir_equipe(modo := "mouse") -> void:
	painel = quadro()
	await acionar("AbrirEquipe", modo)
	painel = equipe()
	verificar(painel != null, "quadro abre a equipe")


func fechar_equipe() -> void:
	await acionar("Fechar", "mouse")
	verificar(equipe() == null, "painel da equipe fechado")
	await atualizar()


func arrastar(origem: String, destino: String) -> void:
	await mostrar(origem)
	var a := no(origem)
	var b := no(destino)
	verificar(a != null and b != null, "arraste: origem e destino")
	if a == null or b == null:
		return
	var p0 := a.get_global_rect().get_center()
	var p1 := b.get_global_rect().get_center()
	var m := InputEventMouseMotion.new()
	m.position = p0
	m.global_position = p0
	root.push_input(m, true)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = p0
	e.global_position = p0
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e, true)
	await _f(1)
	var anterior := p0
	for i in range(1, 9):
		var p := p0.lerp(p1, i / 8.0)
		var mv := InputEventMouseMotion.new()
		mv.position = p
		mv.global_position = p
		mv.relative = p - anterior
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(mv, true)
		anterior = p
		await _f(1)
		if i == 5:
			verificar(root.gui_is_dragging(), "arraste iniciado")
			await foto("05-arrastando")
	var solta := InputEventMouseButton.new()
	solta.button_index = MOUSE_BUTTON_LEFT
	solta.pressed = false
	solta.position = p1
	solta.global_position = p1
	root.push_input(solta, true)
	await _f(3)


func indice(s: GameState, m: Dictionary) -> int:
	return Q.membros(s).find(m)


func rodar() -> void:
	pasta = "/tmp/equipe-v1/capturas"
	capturas = OS.get_cmdline_user_args().has("--capturas")
	DirAccess.make_dir_recursive_absolute(pasta)
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nvar dados := {}\nfunc escrever(d: Dictionary) -> Error:\n\tdados = JSON.parse_string(JSON.stringify(d))\n\treturn OK\nfunc ler() -> Dictionary:\n\treturn dados\nfunc tem_save() -> bool:\n\treturn not dados.is_empty()\n"
	memoria.reload()
	root.get_node("SaveSystem").set_script(memoria)
	game = root.get_node("Game")
	settings = root.get_node("Settings")
	settings.reduzir_movimento = true
	await _f(2)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(-20, -20), Vector2(-10, -20), Vector2(-10, -10)]))
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		await create_timer(0.5).timeout

	# 6D isolado.
	var antes := Q.ligar(false)
	var j := Q.partida("junior", "front")
	await abrir_cena(j)
	dentro(no("AbrirEquipe"), "botão Cargo")
	await foto("01-quadro-junior")
	await abrir_equipe("teclado")
	await ver("cargo", "02-cargo-junior")
	await fechar_equipe()
	Q.restaurar(antes)

	antes = Q.ligar()
	for f: String in FLAGS:
		C.flag(f, true)
	var s := Q.partida()
	segurar(s)
	await abrir_cena(s)
	for nome: String in ["AbrirEquipe", "AbrirD20", "AbrirEventos", "AbrirEntregas", "Zlack"]:
		dentro(no(nome), nome)
	var c1 := Q.livre(s)
	verificar(botao(nome_card(c1)).text.contains(Equipe.texto("equipe_livre")), "quadro mostra responsável")
	await foto("03-quadro-tech-lead")

	iniciar_fluxo("delegacao")
	await abrir_equipe("mouse")
	verificar(game.tem_motivo("d20"), "relógio parado no painel")
	verificar(painel.find_children("*", "FiguraPersonagem", true, false).size() == 3, "retratos Paper Doll")
	await ver("equipe", "04-minha-equipe")
	await acionar("Aba_distribuicao", "mouse")
	await ver("distribuicao", "04b-distribuicao")
	var sr := Q.do_cargo(s, "senior")
	await arrastar("Card_" + nome_card(c1), "Destino%d" % indice(s, sr))
	verificar(str(painel.get("_card")) == str(c1["codigo"]) and str(painel.get("_alvo")) == str(sr["id"]), "arraste seleciona o par")
	verificar(not c1.has("responsavel"), "soltar não delega sem confirmar")
	await ver("distribuicao", "06-previa")
	await acionar("Confirmar", "mouse")
	verificar(str(c1.get("responsavel", "")) == str(sr["id"]), "delegação confirmada")
	await ver("distribuicao", "07-delegado")

	# Teclado.
	var c2 := Q.livre(s)
	var jr := Q.do_cargo(s, "junior")
	await acionar("Card_" + nome_card(c2), "teclado")
	await acionar("Destino%d" % indice(s, jr), "teclado")
	await acionar("Confirmar", "teclado")
	if no("ConfirmarSobrecarga") != null:
		await acionar("ConfirmarSobrecarga", "teclado")
	verificar(str(c2.get("responsavel", "")) == str(jr["id"]), "delegação por teclado")

	# Toque e sobrecarga.
	var c3 := Q.livre(s)
	var pl := Q.do_cargo(s, "pleno")
	c3["esforco"] = 2600
	await acionar("Card_" + nome_card(c3), "toque")
	await acionar("Destino%d" % indice(s, pl), "toque")
	await acionar("Confirmar", "toque")
	verificar(no("ConfirmarSobrecarga") != null and not c3.has("responsavel"), "sobrecarga pede confirmação")
	await ver("distribuicao", "08-sobrecarga")
	await acionar("CancelarSobrecarga", "toque")
	verificar(not c3.has("responsavel"), "cancelar não delega")
	c3["esforco"] = 600
	await acionar("Confirmar", "toque")
	if no("ConfirmarSobrecarga") != null:
		await acionar("ConfirmarSobrecarga", "toque")
	verificar(str(c3.get("responsavel", "")) == str(pl["id"]), "delegação por toque")
	fluxo = ""

	await acionar("Aba_capacidade", "toque")
	await ver("capacidade", "09-capacidade")
	await acionar("Aba_equipe", "teclado")
	await acionar("Perfil%d" % indice(s, jr), "toque")
	await ver("perfil", "10-perfil")
	await acionar("Mentorar_" + nome_card(c2), "mouse")
	verificar(bool(c2.get("mentoria", false)), "mentoria aplicada")
	await tecla(KEY_ESCAPE)
	await _f(2)
	igual_tela("equipe")
	s.energia = 100
	await acionar("Reuniao", "mouse")
	verificar(int(EquipeExpediente.estado(s)["reuniao_dia"]) == s.dia, "reunião realizada")
	await fechar_equipe()

	# Execução autônoma.
	iniciar_fluxo("execucao")
	for i in 4:
		Q.avancar(s, 30)
		game.tempo_mudou.emit(s)
		await atualizar()
		await foto("11-execucao-%d" % i)
	verificar(int(c1["progresso"]) > 0, "NPC avança com o relógio")
	verificar(botao(nome_card(c1)).text.contains(str(sr["nome"])), "card mostra o integrante")
	Q.concluir(s, c1, 20)
	await atualizar()
	verificar(str(c1["etapa"]) == "concluida", "entrega autônoma")
	await foto("12-entregue")
	Q.concluir(s, c2, 20)
	var f_imp := Q.face(pl, c3, "impedimento")
	if f_imp == 0:
		pl["humor"] = 10
		pl["sobrecarregado"] = true
		for k in pl["habilidades"]:
			pl["habilidades"][k] = 1
		f_imp = Q.face(pl, c3, "impedimento")
	Q.concluir(s, c3, f_imp)
	await atualizar()
	verificar(c2.has("revisao_pendente") and c3.has("impedimento"), "revisão e impedimento gerados")
	verificar(botao("AbrirEquipe").text.contains("(2)"), "pendências no botão")
	await foto("13-pendencias")
	fluxo = ""

	s.energia = 100
	await acionar(nome_card(c3), "mouse")
	painel = equipe()
	await ver("impedimentos", "14-impedimentos")
	await acionar("Resolver_" + nome_card(c3), "toque")
	verificar(not c3.has("impedimento"), "impedimento resolvido")
	await acionar("Aba_revisoes", "mouse")
	await ver("revisoes", "15-revisoes")
	await acionar("Aprovar_" + nome_card(c2), "teclado")
	verificar(str(c2["etapa"]) == "concluida", "revisão aprovada")
	await acionar("Aba_cargo", "mouse")
	await ver("cargo", "16-cargo-tech-lead")
	await fechar_equipe()

	# Evento de equipe.
	iniciar_fluxo("evento")
	jr["totais"]["entregas"] = 5
	s.energia = 100
	var ev := E.criar(s, "equipe_aumento")
	verificar(not ev.is_empty(), "evento de equipe criado")
	game.tempo_mudou.emit(s)
	await _f(6)
	painel = eventos()
	verificar(painel != null, "evento de equipe aparece")
	if painel != null:
		verificar(no("MembroEvento") != null, "retrato no evento")
		verificar(botao("Opcao_eq_aprovar_aumento").disabled, "Tech Lead não aprova aumento")
		await foto("17-evento")
		await acionar("Opcao_eq_recomendar_aumento", "mouse")
		verificar(no("Probabilidade") != null, "prévia social visível")
		await foto("18-evento-escolha")
		await acionar("Confirmar", "mouse")
		verificar(not EventosDinamicos.aberto(ev), "evento decidido")
		await foto("19-evento-resultado")
		await acionar("Continuar", "mouse")
	fluxo = ""
	await atualizar()

	# Save e load.
	game.salvar()
	var t := GameState.from_dict(root.get_node("SaveSystem").ler())
	Trabalho.preparar(t)
	verificar(Q.membros(t).size() == Q.membros(s).size(), "equipe carregada")
	verificar(EquipeExpediente.cards(t).size() == EquipeExpediente.cards(s).size(), "quadro carregado sem duplicar")

	# Ciclo da sprint.
	for c: Dictionary in EquipeExpediente.cards(s):
		if c.has("responsavel"):
			EquipeExpediente._devolver(EquipeExpediente.estado(s), c)
	A.concluir_atividades(s)
	A.corrigir_bugs(s)
	verificar(C.tipo(s) == "preparar_deploy", "deploy após o quadro da equipe")
	await atualizar()
	await foto("20-deploy")
	verificar(bool(C.publicar(s)["ok"]), "publicação")
	segurar(s)
	verificar(bool(C.refinar(s)["ok"]), "refinamento")
	segurar(s)
	await atualizar()
	await foto("21-refinado")

	await fechar_cena()
	Q.restaurar(antes)
	print("verificar_equipe: %d verificações, %d falhas" % [checagens, falhas])
	quit(1 if falhas > 0 else 0)
