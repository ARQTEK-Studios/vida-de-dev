extends SceneTree
## Apresentação D20 V1: todas as faces, efeitos, entradas e textos longos.
##   godot --headless -s tests/verificar_d20_apresentacao.gd
##   godot --resolution 844x390 -s tests/verificar_d20_apresentacao.gd -- --capturas --gif

const Apoio := preload("res://tests/apoio_d20.gd")
var Painel: GDScript
var Apresentador: GDScript

var falhas := 0
var checagens := 0
var game: Node
var settings: Node
var palco: Control
var painel: Control
var capturas := false
var pasta := "/tmp/d20-apresentacao"
var chamadas := 0
var face_teste := 12


func _init() -> void:
	rodar.call_deferred()
	create_timer(40.0).timeout.connect(func() -> void:
		printerr("FALHA: tempo esgotado em verificar_d20_apresentacao")
		quit(1))


func verificar(ok: bool, mensagem: String) -> void:
	checagens += 1
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func _f(n := 3) -> void:
	for i in n:
		await process_frame


func _rolar(id: String, estrategia: String) -> Dictionary:
	chamadas += 1
	var s: GameState = game.state
	var existente := MotorD20.tentativa(s, id)
	if not existente.is_empty():
		return {"ok": true, "repetida": true, "tentativa": existente}
	var r := PilotoD20.executar(s, s.emprego, s.trabalho, id, estrategia, face_teste)
	if bool(r.get("ok", false)):
		game.salvar()
	return r


func abrir(longa := false) -> void:
	if is_instance_valid(painel):
		painel.fechar()
		await _f(2)
	var s: GameState = game.state
	var a := PilotoD20.montar(s, s.emprego, s.trabalho)
	if longa:
		a["titulo"] = "Protótipo de melhoria com um título muito longo para verificar a leitura completa do cabeçalho"
		a["descricao"] = "Descrição extensa do contexto. ".repeat(12)
		a["contexto_visual"]["empresa_nome"] = "Empresa fictícia com um nome extremamente longo para testar o cabeçalho"
		a["estrategias"]["direta"]["nome"] = "Estratégia direta com um nome bastante longo que precisa ocupar mais de uma linha"
		a["estrategias"]["direta"]["exposicao"] = "somente a equipe interna"
		for i in 6:
			a["modificadores"].append({"nome": "Modificador adicional de contexto %d" % i, "valor": 1})
	painel = Painel.new()
	painel.configurar(PilotoD20.id_tentativa(s.trabalho, s.dia), a, _rolar, func(e: String) -> String:
		return PilotoD20.bloqueio(game.state, game.state.emprego, game.state.trabalho, a, e))
	palco.add_child(painel)
	await _f(4)


func nova(bugs := false) -> GameState:
	if is_instance_valid(painel):
		painel.fechar()
		await _f(2)
	game.limpar_pausas()
	var s := Apoio.partida()
	s.progressao["atributos"]["back"] = 30
	if bugs:
		for i in 2:
			(s.trabalho["sprint"]["tarefas"] as Array).append({"id": 900 + i, "tipo": "bug", "titulo": "Bug de teste", "etapa": "a_fazer", "pontos": 1, "bugs": 0})
	game.state = s
	chamadas = 0
	return s


func no(nome: String) -> Control:
	if not is_instance_valid(painel):
		return null
	return painel.find_child(nome, true, false) as Control


func texto(nome: String) -> String:
	var n := no(nome)
	return (n as Label).text if n is Label else ""


func estado() -> String:
	return JSON.stringify(game.state.to_dict())


func captura(nome: String) -> void:
	if not capturas or DisplayServer.get_name() == "headless":
		return
	await _f(2)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/%dx%d-%s.png" % [pasta, img.get_width(), img.get_height(), nome])


func mouse(nome: String) -> void:
	if DisplayServer.get_name() != "headless":
		await _f(2)
	var b := no(nome)
	verificar(b != null, "mouse: " + nome)
	if b == null:
		return
	var p := b.get_global_rect().get_center()
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	root.push_input(m, true)
	await _f(1)
	for pressionado in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressionado
		e.position = p
		e.global_position = p
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressionado else 0
		if pressionado:
			var movimento := InputEventMouseMotion.new()
			movimento.position = p
			movimento.global_position = p
			root.push_input(movimento, true)
		root.push_input(e, true)
		await _f(1)


func toque(nome: String) -> void:
	var b := no(nome)
	verificar(b != null, "toque: " + nome)
	if b == null:
		return
	var p := b.get_global_rect().get_center()
	for pressionado in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.pressed = pressionado
		e.position = p
		root.push_input(e, true)
		await _f(1)
	await _f(2)


func tecla(codigo: Key) -> void:
	for pressionado in [true, false]:
		var e := InputEventKey.new()
		e.keycode = codigo
		e.physical_keycode = codigo
		e.pressed = pressionado
		Input.parse_input_event(e)
		await _f(2)


func esperar_protecao() -> void:
	await create_timer(0.34).timeout


func conferir(contexto: String) -> void:
	verificar(is_instance_valid(painel), contexto + ": painel aberto")
	if not is_instance_valid(painel):
		return
	var area := painel.get_global_rect().grow(0.5)
	var rodape := no("Rodape")
	verificar(rodape != null and area.encloses(rodape.get_global_rect()), contexto + ": rodapé fixo visível")
	var botoes: Array[Button] = []
	for c: Control in painel.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c is ScrollBar or c.get_parent() is ScrollBar:
			continue
		var sc := _scroll(c)
		if sc == null:
			verificar(area.encloses(c.get_global_rect()), "%s: %s dentro do painel %s" % [contexto, c.name, str(c.get_global_rect())])
		else:
			verificar(c.get_global_rect().position.x >= sc.get_global_rect().position.x - 1 and c.get_global_rect().end.x <= sc.get_global_rect().end.x + 1, "%s: %s na largura da rolagem" % [contexto, c.name])
		if c is Label:
			var l := c as Label
			var fonte := l.get_theme_font("font")
			var tamanho := l.get_theme_font_size("font_size")
			if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
				if not l.clip_text:
					verificar(fonte.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x <= l.size.x + 1.0, "%s: texto cabe em %s: %s" % [contexto, l.name, l.text])
			else:
				var linhas := l.get_line_count()
				var altura := float(linhas) * fonte.get_height(tamanho) + float(maxi(0, linhas - 1)) * float(l.get_theme_constant("line_spacing"))
				verificar(altura <= l.size.y + 4.0, "%s: altura do texto em %s: %s" % [contexto, l.name, l.text])
		if c is Button:
			botoes.append(c)
			verificar(c.size.x >= 44 and c.size.y >= 44, "%s: alvo %s %s" % [contexto, c.name, str(c.size)])
			verificar((c as Button).pressed.get_connections().size() > 0, contexto + ": botão com função " + str(c.name))
	for i in botoes.size():
		for j in range(i + 1, botoes.size()):
			verificar(not _visivel(botoes[i]).intersects(_visivel(botoes[j])), "%s: sobreposição %s/%s" % [contexto, botoes[i].name, botoes[j].name])


func _visivel(c: Control) -> Rect2:
	var r := c.get_global_rect()
	var sc := _scroll(c)
	return r.intersection(sc.get_global_rect()) if sc != null else r


func _scroll(c: Control) -> ScrollContainer:
	var n := c.get_parent()
	while n != null and n != painel:
		if n is ScrollContainer:
			return n as ScrollContainer
		n = n.get_parent()
	return null


func _pixels(t: Texture2D) -> PackedByteArray:
	if t == null:
		return PackedByteArray()
	var img: Image
	if t is AtlasTexture:
		var atlas := t as AtlasTexture
		img = atlas.atlas.get_image().get_region(Rect2i(atlas.region))
	else:
		img = t.get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img.get_data()


func rodar() -> void:
	capturas = OS.get_cmdline_user_args().has("--capturas")
	DirAccess.make_dir_recursive_absolute(pasta)
	Painel = load("res://ui/painel_d20.gd")
	Apresentador = load("res://ui/d20_apresentador.gd")
	game = root.get_node("Game")
	settings = root.get_node("Settings")
	settings.reduzir_movimento = false
	Apoio.flag(true)

	palco = Control.new()
	palco.set_anchors_preset(Control.PRESET_CENTER)
	palco.offset_left = -422
	palco.offset_right = 422
	palco.offset_top = -195
	palco.offset_bottom = 195
	root.add_child(palco)
	await _f()

	# Todas as faces, com os quatro resultados e os efeitos correspondentes.
	var s := await nova()
	var efeitos_vistos := {}
	for face in range(1, 21):
		var a := Apoio.acao()
		a["dificuldade"] = 11
		var r := MotorD20.executar(s, "face-%d" % face, a, "direta", s.trabalho, face)
		if not bool(r.get("ok", false)):
			# O tempo do dia pode acabar; registra sem consumir tempo.
			a["tempo"] = 0
			a["estrategias"]["direta"]["tempo"] = 0
			r = MotorD20.executar(s, "face-%d" % face, a, "direta", s.trabalho, face)
		verificar(bool(r.get("ok", false)), "registrar face %d" % face)
		if not r.get("ok", false):
			continue
		var t: Dictionary = r["tentativa"]
		var ap: Control = Apresentador.new()
		ap.size = Vector2(410, 290)
		palco.add_child(ap)
		var sinais: Array[String] = []
		ap.revelado.connect(func(id: String): sinais.append(id))
		var antes := estado()
		var payload := MotorD20.payload(t)
		verificar(ap.apresentar(payload, false), "apresentar face %d" % face)
		ap.set_process(false)
		verificar(ap.fase == "rolagem" and ap.quadro == 0, "início da rolagem %d" % face)
		verificar(not ap.apresentar(payload, false), "não reinicia apresentação %d" % face)
		ap.avancar(1.59)
		verificar(ap.fase == "rolagem" and ap.quadro == 31, "fim da rolagem %d" % face)
		ap.avancar(0.02)
		verificar(ap.fase == "assentamento" and ap.quadro == 0, "início do assentamento %d" % face)
		var sprite := ap.find_child("SpriteDado", true, false) as TextureRect
		var atlas := sprite.texture as AtlasTexture
		verificar(atlas != null and atlas.atlas.resource_path.ends_with("dado_assentar_%02d.png" % face), "assentamento da face %d" % face)
		ap.avancar(0.58)
		verificar(ap.fase == "assentamento" and ap.quadro == 11, "último quadro do assentamento %d" % face)
		verificar(_pixels(sprite.texture) == _pixels(Apresentador.textura_face(face)), "assentamento termina na face %d" % face)
		ap.avancar(0.02)
		verificar(ap.fase == "revelacao" and ap.face_exibida == face, "revelação %d" % face)
		ap.avancar(0.35)
		verificar(ap.fase == "efeito", "efeito %d" % face)
		var fx := ap.find_child("Efeito", true, false) as TextureRect
		var outcome := str(t["resultado"])
		var nome_fx: String = {"sucesso": "sucesso", "sucesso_critico": "critico_sucesso", "falha": "falha", "falha_critica": "critico_falha"}[outcome]
		verificar(fx.texture is AtlasTexture and (fx.texture as AtlasTexture).atlas.resource_path.ends_with("fx_%s.png" % nome_fx), "efeito corresponde a %d" % face)
		efeitos_vistos[outcome] = true
		verificar(sinais.is_empty(), "sinal só no fim %d" % face)
		ap.avancar(0.81)
		verificar(ap.finalizado and not ap.rodando and not ap.is_processing(), "estado final estático %d" % face)
		verificar(fx.texture == null, "efeito termina %d" % face)
		verificar(sprite.texture == Apresentador.textura_face(face), "face final %d" % face)
		verificar((ap.find_child("Resultado", true, false) as Label).text == MotorD20.texto(outcome), "título do resultado %d" % face)
		ap.pular()
		ap.avancar(10.0)
		verificar(sinais == [str(t["id"])], "revelado uma única vez %d" % face)
		verificar(estado() == antes, "animação não altera estado %d" % face)
		ap.free()
	verificar(efeitos_vistos.size() == 4, "quatro efeitos percorridos")

	# Voltar antes de confirmar, por toque.
	s = await nova(true)
	await abrir()
	var inicial := estado()
	conferir("preparação com bugs")
	verificar(texto("Qualidade") == "2 cards de bug abertos no sprint", "bugs reais na preparação")
	verificar(no("Pipeline") == null, "piloto sem pipeline fictício")
	await captura("01-preparacao")
	await toque("Escolha_planejada")
	verificar(texto("Tempo") == "Tempo: 45 min", "toque escolhe estratégia")
	await toque("Fechar")
	verificar(not is_instance_valid(painel), "toque em Voltar fecha")
	verificar(estado() == inicial and chamadas == 0, "Voltar não consome ação")

	# Teclado: foco, navegação e confirmação.
	await abrir()
	var foco := root.gui_get_focus_owner()
	verificar(foco != null and foco.name == "Rolar", "foco inicial em Rolar")
	await tecla(KEY_TAB)
	foco = root.gui_get_focus_owner()
	verificar(foco != null and painel.is_ancestor_of(foco) and foco.name != "Rolar", "Tab navega dentro do painel")
	(no("Escolha_rapida") as Button).grab_focus()
	await tecla(KEY_ENTER)
	verificar(texto("Tempo") == "Tempo: 15 min", "Enter escolhe estratégia")

	# Duplo clique: uma única tentativa.
	face_teste = 14
	var minuto := s.minuto
	await mouse("Rolar")
	await mouse("Pular")
	verificar(chamadas == 1, "duplo clique chama uma vez")
	verificar(s.minuto == minuto + 15, "duplo clique consome tempo uma vez")
	var ap2 := no("Dado")
	verificar(ap2 != null and ap2.rodando, "segundo clique imediato não pula a animação")
	verificar(no("Fechar") == null, "Continuar só aparece depois da revelação")
	var gravado := estado()
	await captura("02-rolagem")

	# Pausa manual, evento obrigatório e perda de foco congelam só a apresentação.
	if ap2 != null:
		for motivo in ["manual", "reuniao", "gate", "entrada_modal"]:
			game.pausar(motivo, game.TIPO_MANUAL if motivo == "manual" else game.TIPO_AUTOMATICA)
			var tempo_antes: float = ap2.tempo
			await _f(4)
			verificar(is_equal_approx(float(ap2.tempo), tempo_antes), "animação pausa com " + motivo)
			game.retomar(motivo)
		ap2.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		var sem_foco: float = ap2.tempo
		await _f(4)
		verificar(is_equal_approx(float(ap2.tempo), sem_foco), "perda de foco pausa a animação")
		ap2.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
		await _f(3)
		verificar(float(ap2.tempo) > sem_foco, "animação continua ao voltar o foco")
	verificar(estado() == gravado, "pausas não alteram a tentativa")

	settings.reduzir_movimento = true
	await _f(3)
	verificar(texto("Resultado") == "Sucesso", "ativar redução de movimento conclui a apresentação")
	verificar(estado() == gravado, "reduzir movimento não altera estado")
	settings.reduzir_movimento = false

	await esperar_protecao()
	await tecla(KEY_ESCAPE)
	verificar(not is_instance_valid(painel), "Esc fecha depois de confirmar")
	verificar(estado() == gravado, "Esc preserva tentativa consolidada")

	# Recriar o controle e carregar mostram o resultado estático.
	game.state = Apoio.carregar(s)
	await abrir()
	verificar(texto("Resultado") == "Sucesso" and no("Rolar") == null, "controle recriado mostra resultado salvo")
	verificar(no("Dado") != null and no("Dado").finalizado, "resultado carregado é estático")
	verificar(JSON.parse_string(estado()) == JSON.parse_string(gravado), "carregar e reabrir preservam estado")
	await toque("Fechar")
	verificar(not is_instance_valid(painel), "toque em Continuar fecha")
	verificar(not game.tem_motivo("d20"), "Continuar libera a pausa")

	# Compara animação completa, pulo e movimento reduzido.
	var comparacao: Array[String] = []
	for modo in ["completa", "pular", "reduzida"]:
		s = await nova(true)
		settings.reduzir_movimento = modo == "reduzida"
		face_teste = 20
		await abrir()
		(no("Rolar") as Button).grab_focus()
		await tecla(KEY_ENTER)
		verificar(chamadas == 1, modo + ": teclado confirma")
		var antes_anim := estado()
		if modo == "completa":
			var ap3 := no("Dado")
			if ap3 != null:
				ap3.avancar(3.36)
		elif modo == "pular":
			await esperar_protecao()
			await mouse("Pular")
		await _f(2)
		verificar(texto("Resultado") == "Sucesso crítico", modo + ": resultado")
		verificar(texto("Motivo") == MotorD20.texto("motivo_natural_20"), modo + ": motivo crítico")
		verificar(estado() == antes_anim, modo + ": apresentação sem efeitos")
		comparacao.append(estado())
	verificar(comparacao[0] == comparacao[1] and comparacao[1] == comparacao[2], "três modos com o mesmo estado")
	await captura("07-reduzir-movimento")

	# Capturas dos quatro resultados durante o efeito.
	settings.reduzir_movimento = false
	var indice := 3
	for face in [1, 2, 14, 20]:
		s = await nova(face == 14)
		face_teste = face
		await abrir()
		await mouse("Rolar")
		var ap4 := no("Dado")
		verificar(ap4 != null, "apresentação para captura")
		if ap4 != null:
			if not ap4.has_method("avancar"):
				verificar(false, "rolagem não iniciou para captura da face %d" % face)
				continue
			ap4.set_process(false)
			ap4.avancar(2.66 - float(ap4.tempo))
			await captura("%02d-efeito-%s" % [indice, str(MotorD20.tentativa(s, PilotoD20.id_tentativa(s.trabalho, s.dia)).get("resultado", ""))])
			ap4.pular()
		await _f(3)
		conferir("resultado %d" % face)
		indice += 1

	# Textos longos.
	s = await nova(true)
	await abrir(true)
	conferir("preparação longa")
	verificar(no("CabecalhoCompleto") != null, "cabeçalho longo disponível por inteiro")
	await captura("08-texto-longo")
	face_teste = 1
	await mouse("Rolar")
	if no("Dado") != null and no("Dado").has_method("pular"):
		no("Dado").pular()
	else:
		verificar(false, "rolagem com textos longos")
	await _f(3)
	conferir("resultado longo")
	await captura("09-texto-longo-resultado")

	# Pipeline opcional, somente com dados fornecidos pelo domínio.
	if is_instance_valid(painel):
		painel.fechar()
		await _f(2)
	s = await nova()
	var acao := Apoio.acao()
	acao["contexto_visual"] = {"vinculos": acao["vinculos"].duplicate(true), "release": {
		"id": "r1", "status": "pendente", "pipeline": [
			{"nome": "Build", "estado": "concluido"}, {"nome": "Testes", "estado": "concluido"},
			{"nome": "Staging", "estado": "pendente"}, {"nome": "Produção", "estado": "pendente"}],
		"bugs": []}}
	painel = Painel.new()
	painel.configurar("pipeline-teste", acao, func(_id: String, _e: String) -> Dictionary: return {"ok": false, "motivo": "invalida"})
	palco.add_child(painel)
	await _f(4)
	verificar(no("Pipeline") != null, "pipeline aparece quando o domínio informa")
	conferir("pipeline de teste")
	await captura("10-pipeline-teste")

	if OS.get_cmdline_user_args().has("--gif") and capturas and DisplayServer.get_name() != "headless":
		await gravar_gif()

	if is_instance_valid(painel):
		painel.fechar()
	await _f(2)
	Apoio.flag(false)
	settings.reduzir_movimento = false
	print("verificar_d20_apresentacao: %d verificações, %d falhas" % [checagens, falhas])
	quit(1 if falhas > 0 else 0)


func gravar_gif() -> void:
	var dir := pasta + "/gif"
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + "/" + f)
	await nova(true)
	face_teste = 14
	await abrir()
	var n := 0
	var quadros: Array = []
	for i in 8:
		quadros.append("prep")
	await mouse("Escolha_planejada")
	for i in 8:
		quadros.append("escolha")
	for q in quadros:
		await _quadro_gif(dir, n)
		n += 1
	await mouse("Rolar")
	var ap := no("Dado")
	if ap == null:
		return
	ap.set_process(false)
	var inicio: float = ap.tempo
	ap.avancar(0.0)
	# Reinicia apenas a linha do tempo visual para gravar desde o primeiro quadro.
	ap.tempo = 0.0
	ap.avancar(0.0)
	for i in 35:
		await _quadro_gif(dir, n)
		n += 1
		ap.avancar(0.1)
	for i in 15:
		await _quadro_gif(dir, n)
		n += 1
	await esperar_protecao()
	await mouse("Fechar")
	print("GIF: %d quadros em %s (início %.2f)" % [n, dir, inicio])


func _quadro_gif(dir: String, n: int) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%03d.png" % [dir, n])
