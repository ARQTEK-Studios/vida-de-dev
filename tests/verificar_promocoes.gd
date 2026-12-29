extends "res://tests/verificar_desempenho.gd"
## Promoções (ADR 0037 e 0038): seleção, reunião, proposta e notificação com entrada real.
##   godot --headless -s tests/verificar_promocoes.gd
##   godot -s tests/verificar_promocoes.gd --resolution 844x390 -- --capturas

var lote := "6c"


func captura(nome: String) -> void:
	if not (capturas and janela()):
		return
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	var tam := DisplayServer.window_get_size()
	var pasta: String = "/tmp/promocoes-v1/%s/capturas/%dx%d/" % [lote, tam.x, tam.y]
	DirAccess.make_dir_recursive_absolute(pasta)
	root.get_texture().get_image().save_png(pasta + nome + ".png")


func chamada() -> Control:
	return game.get_node("ControladorJornada").call("chamada_salario") as Control


func respostas() -> Array[Button]:
	return chamada().call("respostas")


func limites_chamada(etapa: String) -> void:
	var c := chamada()
	verificar(c != null and c.is_visible_in_tree(), "%s: chamada visível" % etapa)
	if c == null:
		return
	var area := c.get_global_rect().grow(0.5)
	verificar(c.size == Vector2(844, 390), "%s: chamada em 844×390" % etapa)
	for b in respostas():
		verificar(area.encloses(b.get_global_rect()), "%s: resposta dentro da chamada" % etapa)
	var r := c.find_child("ResultadoPromocao", true, false) as Control
	if r != null:
		verificar(area.encloses(r.get_global_rect()), "%s: resultado dentro da chamada" % etapa)
	for id in ["principal", "voce"]:
		verificar(c.call("figura", id) != null, "%s: figura %s" % [etapa, id])


func painel(etapa: String) -> void:
	limites(etapa)
	var filhos: Array[Control] = []
	for item in (no("Corpo") as Control).get_children():
		if item is Control and (item as Control).is_visible_in_tree():
			filhos.append(item)
	for i in filhos.size():
		for k in range(i + 1, filhos.size()):
			var a := filhos[i]
			var b := filhos[k]
			if a.get_global_rect().encloses(b.get_global_rect()) or b.get_global_rect().encloses(a.get_global_rect()):
				continue
			verificar(not a.get_global_rect().intersects(b.get_global_rect()), "%s: %s e %s separados" % [etapa, a.name, b.name])
	for b in app().find_children("*", "Button", true, false):
		var bt := b as Button
		if bt.is_visible_in_tree() and not bt.text.is_empty() and bt.get_parent() is HBoxContainer:
			var fonte := bt.get_theme_font("font")
			var largura := fonte.get_string_size(bt.text, HORIZONTAL_ALIGNMENT_LEFT, -1, bt.get_theme_font_size("font_size")).x
			var margem := bt.get_theme_stylebox("normal").get_minimum_size().x
			verificar(largura + margem <= bt.size.x + 0.5, "%s: texto do botão %s cabe (%d/%d)" % [etapa, bt.name, int(largura), int(bt.size.x)])


func preparar(qualificar := true) -> void:
	await nova_partida()
	var s: GameState = game.state
	if qualificar:
		for h in Progressao.HARD:
			s.progressao["atributos"][h] = 100
	trabalhar(s)
	s.trabalho["jornada"]["fechada"] = true
	cel.abrir_app("empregos")
	await acomodar()


func face(cargo: String, resultado: String) -> int:
	var p := MotorD20.previa_promocao(int(Promocoes.avaliar_cargo(game.state, cargo)["desempenho"]))
	for f in range(1, 21):
		if str(MotorD20.calcular_promocao(p, f)["resultado"]) == resultado:
			return f
	return 0


func reuniao(etapa: String, resultado: String, entrada: String, cargo := "senior") -> Dictionary:
	var q := "gif-%s-" % etapa
	await captura(q + "1")
	await acionar(no("Promocao") as Control, entrada)
	verificar(no("TopoPromocao") != null, "%s: seleção abre pelos detalhes do contrato" % etapa)
	verificar(no("Cargo_" + cargo) != null, "%s: próximo cargo listado" % etapa)
	verificar(no("Requisitos") != null and no("Requisitos").get_child_count() > 0, "%s: requisitos técnicos" % etapa)
	var alvo := Promocoes.avaliar_cargo(game.state, cargo)
	verificar(texto("ChancePromocao").contains("%d%%" % int(alvo["chance"])), "%s: chance estimada" % etapa)
	verificar(not texto("OportunidadePromocao").is_empty(), "%s: oportunidade" % etapa)
	verificar(texto("DisponibilidadeSolicitacao") == Promocoes.texto("disponivel"), "%s: disponibilidade" % etapa)
	verificar(texto("ContextoPromocao").contains(Finance.formatar_moeda(int(game.state.emprego["salario"]), game.state.moeda)), "%s: salário atual" % etapa)
	verificar(texto("DesempenhoPromocao").contains(str(Desempenho.avaliar(game.state)["valor"])), "%s: desempenho" % etapa)
	painel(etapa + " seleção")
	await captura(q + "2")
	await acionar(no("SolicitarPromocao") as Control, entrada)
	limites_chamada(etapa)
	if chamada() == null:
		return {}
	verificar(game.tem_motivo("promocao"), "%s: relógio parado" % etapa)
	var botoes := respostas()
	verificar(botoes.size() == 3, "%s: três argumentos" % etapa)
	var esperado := Promocoes.opcoes(game.state, cargo)
	for i in mini(botoes.size(), esperado.size()):
		verificar(str(botoes[i].get_meta("opcao")) == str(esperado[i]["id"]), "%s: argumento do histórico" % etapa)
	await captura(q + "3")
	var b := botoes[1]
	if entrada == "teclado":
		await tecla(KEY_DOWN)
		verificar(root.gui_get_focus_owner() == b, "%s: seta move o foco" % etapa)
	chamada().set("dado_teste", face(cargo, resultado))
	await acionar(b, entrada)
	var reg: Dictionary = chamada().call("resultado_salario")
	verificar(str(reg.get("resultado", "")) == resultado, "%s: resultado" % etapa)
	var salvo: Dictionary = root.get_node("SaveSystem").ler()
	var gravado: Array = salvo.get("emprego", {}).get("promocoes", {}).get("historico", [])
	verificar(gravado.size() == 1 and str(gravado[0]["resultado"]) == resultado, "%s: gravado antes da reação" % etapa)
	verificar((salvo.get("d20", {}).get("tentativas", {}) as Dictionary).has(str(reg.get("id", ""))), "%s: D20 gravado" % etapa)
	limites_chamada(etapa + " resultado")
	await captura("resultado-" + etapa)
	await captura(q + "4")
	await acionar(respostas()[0], entrada)
	verificar(chamada() == null and not game.tem_motivo("promocao"), "%s: chamada encerrada" % etapa)
	return reg


func confirmar(entrada: String) -> void:
	var modal: Node = cel.find_child("Confirmacao", true, false)
	verificar(modal != null, "confirmação explícita")
	if modal != null:
		await acionar(modal.find_child("Confirmar", true, false) as Control, entrada)


func notificacao(etapa: String, entrada: String) -> void:
	cel.abrir_app("mensagens")
	await acomodar()
	var lista: Array = app().get("_botoes")
	verificar(not lista.is_empty(), "%s: notificação na caixa" % etapa)
	if lista.is_empty():
		return
	await acionar(lista[0] as Control, entrada)
	var acao := app().get("_acao") as Button
	verificar(acao.is_visible_in_tree() and acao.text == Promocoes.texto("abrir_carreira"), "%s: atalho da notificação" % etapa)
	await captura("notificacao-" + etapa)
	await acionar(acao, entrada)
	verificar(cel.app_atual() == "empregos" and str(app().call("aba")) == "carreira", "%s: atalho abre Carreira" % etapa)


func rodar() -> void:
	capturas = OS.get_cmdline_user_args().has("--capturas")
	create_timer(600.0 if capturas else 150.0).timeout.connect(func() -> void:
		printerr("Promoções: tempo excedido.")
		quit(1))
	var memoria := GDScript.new()
	memoria.source_code = "extends Node\nvar dados := {}\nfunc escrever(d: Dictionary) -> Error:\n\tdados = JSON.parse_string(JSON.stringify(d))\n\treturn OK\nfunc ler() -> Dictionary:\n\treturn dados\nfunc tem_save() -> bool:\n\treturn not dados.is_empty()\n"
	memoria.reload()
	root.get_node("SaveSystem").set_script(memoria)
	var settings := root.get_node("Settings")
	var reduzir: bool = settings.reduzir_movimento
	settings.reduzir_movimento = true
	if janela():
		DisplayServer.window_set_mouse_passthrough(PackedVector2Array([Vector2(-20, -20), Vector2(-10, -20), Vector2(-10, -10)]))
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		await create_timer(0.5).timeout
	game = root.get_node("Game")
	game.state = Simulation.nova_partida({"semente": 42})
	game.rodando = false
	cel = load("res://scenes/celular/celular.tscn").instantiate() as Control
	root.add_child(cel)
	await acomodar()
	var apoio: GDScript = load("res://tests/apoio_promocoes.gd")

	await nova_partida()
	verificar(no("Promocao") == null, "flag desligada: sem promoção")
	var antes: Dictionary = apoio.ligar()
	apoio.abrir_oportunidades()

	# 6B: requisitos, oportunidades e transições.
	lote = "6b"
	await preparar(false)
	await captura("gif-requisitos-1")
	await clicar(no("Promocao") as Control)
	verificar(not bool(Promocoes.avaliar_cargo(game.state, "senior")["atende"]), "sem requisitos")
	verificar(not (no("SolicitarPromocao") as Button).disabled, "pode solicitar sem requisitos")
	painel("sem requisitos")
	await captura("01-sem-requisitos")
	await captura("gif-requisitos-2")
	game.get_node("ControladorJornada").set("dado_teste", 20)
	await clicar(no("SolicitarPromocao") as Control)
	game.get_node("ControladorJornada").set("dado_teste", 0)
	await captura("gif-requisitos-3")
	await clicar(respostas()[0])
	var reg: Dictionary = chamada().call("resultado_salario")
	verificar(str(reg.get("categoria", "")) == "sem_habilidades" and Promocoes.proposta(game.state).is_empty(), "crítico sem requisitos não promove")
	limites_chamada("sem requisitos")
	await captura("02-critico-sem-requisitos")
	await captura("gif-requisitos-4")
	await clicar(respostas()[0])
	verificar((no("SolicitarPromocao") as Button).disabled, "cooldown bloqueia")
	await captura("gif-requisitos-5")

	await preparar()
	game.state.emprego["nivel"] = "senior"
	game.state.emprego["cargo"] = "Sênior"
	Promocoes.dados()["oportunidades"]["chance"]["arquiteto"] = 0
	cel.abrir_app("empregos")
	await acomodar()
	await clicar(no("AbaCarreira") as Control)
	painel("carreira com promoção")
	await captura("gif-transicoes-1")
	await clicar(no("PromocaoCarreira") as Control)
	for c in ["especialista", "tech_lead", "arquiteto"]:
		verificar(no("Cargo_" + c) != null, "transição para %s" % c)
	painel("transições")
	await captura("03-transicoes")
	await captura("gif-transicoes-2")
	await tocar(no("Cargo_tech_lead") as Control)
	verificar(texto("DesempenhoAlvo").contains(CatalogoCargos.nome_cargo("tech_lead")), "toque seleciona liderança")
	await captura("gif-transicoes-3")
	(no("ListaCargos") as ScrollContainer).ensure_control_visible(no("Cargo_arquiteto") as Control)
	await acomodar()
	await clicar(no("Cargo_arquiteto") as Control)
	verificar(texto("OportunidadePromocao").begins_with("Sem oportunidade"), "sem oportunidade")
	await captura("04-sem-oportunidade")
	await captura("gif-transicoes-4")
	await tecla(KEY_ESCAPE)
	verificar(no("PainelCarreira") != null, "Esc volta à carreira")
	apoio.abrir_oportunidades()

	# 6C: resultados e proposta.
	lote = "6c"
	await preparar()
	await clicar(no("Promocao") as Control)
	await clicar(no("SolicitarPromocao") as Control)
	await tecla(KEY_ESCAPE)
	var v3: VideochamadaV3 = chamada().call("chamada") if chamada() != null else null
	verificar(v3 != null and v3.confirmacao_aberta(), "Esc pede confirmação na chamada")
	if v3 != null:
		await clicar(v3._confirmacao_sair)
	verificar(chamada() == null and Promocoes.historico(game.state).is_empty(), "sair antes não consome")
	await clicar(no("Voltar") as Control)
	verificar(str(app().call("aba")) == "contratos", "Voltar retorna ao contrato")

	for par in [["falha", "teclado"], ["falha_critica", "toque"]]:
		await preparar()
		var confianca := int(game.state.trabalho["confianca"])
		await reuniao(str(par[0]), str(par[0]), str(par[1]))
		verificar(Promocoes.cargo_atual(game.state) == "pleno", "%s: cargo mantido" % par[0])
		verificar(int(game.state.trabalho["confianca"]) == confianca, "%s: confiança mantida" % par[0])
		verificar((no("SolicitarPromocao") as Button).disabled, "%s: cooldown" % par[0])
		painel(str(par[0]) + " depois")
		await captura("gif-%s-5" % par[0])

	# Negociada e aceita.
	await preparar()
	Promocoes.dados()["negociacao"]["desempenho_minimo_critico"] = 0
	var salario := int(game.state.emprego["salario"])
	await reuniao("aceite", "sucesso_critico", "mouse")
	verificar(no("PropostaPromocao") != null, "proposta aberta após a reunião")
	verificar(Promocoes.cargo_atual(game.state) == "pleno", "contrato intacto antes do aceite")
	for campo in ["NovoCargo", "RemuneracaoAtual", "RemuneracaoProposta", "VigenciaPromocao", "ResponsabilidadesPromocao"]:
		verificar(not texto(campo).is_empty(), "proposta mostra %s" % campo)
	verificar(texto("RemuneracaoProposta").contains("%"), "percentual de aumento")
	painel("proposta")
	await captura("01-proposta")
	await captura("gif-aceite-5")
	var id := str(Promocoes.proposta(game.state)["id"])
	verificar(game.continuar(), "recarrega com proposta aberta")
	game.rodando = false
	verificar(str(Promocoes.proposta(game.state).get("id", "")) == id, "proposta persiste")
	verificar(not bool(game.promocao("avaliar", "senior", "", 20)["ok"]), "sem reroll")
	await notificacao("proposta", "mouse")
	verificar(no("PropostaPromocao") != null, "notificação abre a proposta")
	var proposto := int(Promocoes.proposta(game.state)["salario"])
	await clicar(no("NegociarPromocao") as Control)
	var novo := int(Promocoes.proposta(game.state)["salario"])
	verificar(novo > proposto, "negociação melhora a proposta")
	verificar((no("NegociarPromocao") as Button).disabled, "uma negociação")
	painel("negociada")
	await captura("02-proposta-negociada")
	await captura("gif-aceite-6")
	await clicar(no("AceitarPromocao") as Control)
	verificar(Promocoes.cargo_atual(game.state) == "pleno", "aceite aguarda confirmação")
	await captura("gif-aceite-7")
	await confirmar("mouse")
	verificar(Promocoes.cargo_atual(game.state) == "senior", "cargo atualizado")
	verificar(texto("CargoAtual") == str(game.state.emprego["cargo"]), "painel mostra o novo cargo")
	verificar(int(game.state.emprego["salario"]) == salario, "salário aguarda vigência")
	painel("aceita")
	await captura("03-aceita")
	await captura("gif-aceite-8")
	verificar(game.continuar(), "recarrega após aceite")
	game.rodando = false
	verificar(not bool(game.promocao("aceitar", id)["ok"]), "sem aceite duplicado")
	verificar((Promocoes.estado(game.state)["carreira"] as Array).size() == 1, "um registro de carreira")
	await notificacao("aceita", "toque")
	game.state.dia = int(NegociacaoSalarial.pendente(game.state)["vigencia_dia"])
	Banco.atualizar(game.state)
	cel.abrir_app("empregos")
	await acomodar()
	verificar(texto("Salario") == Finance.formatar_moeda(novo, game.state.moeda), "contrato mostra o novo salário")
	verificar(texto("Cargo") == str(game.state.emprego["cargo"]), "contrato mostra o novo cargo")
	await captura("04-contrato-promovido")
	await captura("gif-aceite-9")

	# Recusada.
	await preparar()
	await reuniao("recusa", "sucesso", "teclado")
	await captura("gif-recusa-5")
	await acionar(no("RecusarPromocao") as Control, "teclado")
	await confirmar("teclado")
	verificar(str(Promocoes.ultima(game.state)["situacao"]) == "recusada" and Promocoes.cargo_atual(game.state) == "pleno", "proposta recusada")
	painel("recusada")
	await captura("05-recusada")
	await captura("gif-recusa-6")

	# Avaliação espontânea.
	await preparar()
	var cfg: Dictionary = Promocoes.dados()["espontanea"]
	cfg["chance"] = 100
	cfg["desempenho_minimo"] = 0
	cfg["intervalo_dias"] = 1
	Simulation.dormir(game.state)
	verificar(not Promocoes.convite(game.state).is_empty(), "empresa inicia avaliação espontânea")
	await notificacao("convite", "toque")
	verificar(no("ConvitePromocao") != null, "convite exibido")
	verificar((no("SolicitarPromocao") as Button).text == Promocoes.texto("participar"), "botão de participar")
	painel("convite")
	await captura("06-convite")
	await captura("gif-espontanea-1")
	game.get_node("ControladorJornada").set("dado_teste", face("senior", "sucesso"))
	await tocar(no("SolicitarPromocao") as Control)
	game.get_node("ControladorJornada").set("dado_teste", 0)
	limites_chamada("espontânea")
	await captura("07-reuniao-espontanea")
	await captura("gif-espontanea-2")
	await tocar(respostas()[0])
	reg = chamada().call("resultado_salario")
	verificar(str(reg.get("origem", "")) == "espontanea", "origem espontânea")
	await captura("gif-espontanea-3")
	await tocar(respostas()[0])
	await captura("gif-espontanea-4")

	# Compatibilidade e conflito com reajuste pendente.
	var flags: Dictionary = MotorD20.dados()["feature_flags"]
	for f in ["rpg_social_v1", "negociacao_salarial_v1", "banco_horas_v1", "jornada_flexivel_v2", "empresas_v1"]:
		flags[f] = true
	Promocoes.dados()["oportunidades"]["abertura_minima"] = 0
	Promocoes.dados()["oportunidades"]["orcamento_minimo"] = 0
	await preparar()
	verificar(no("NegociarSalario") != null and no("BancoHoras") != null and no("Promocao") != null, "ações convivem")
	painel("compatibilidade")
	await captura("08-compatibilidade")
	verificar(bool(game.negociar_salario(20, "entregas")["ok"]), "reajuste pendente")
	cel.abrir_app("empregos")
	await acomodar()
	await clicar(no("Promocao") as Control)
	game.get_node("ControladorJornada").set("dado_teste", 20)
	await clicar(no("SolicitarPromocao") as Control)
	game.get_node("ControladorJornada").set("dado_teste", 0)
	await clicar(respostas()[0])
	await clicar(respostas()[0])
	verificar(no("ConflitoReajuste") != null, "conflito com reajuste exibido")
	painel("conflito")
	await captura("09-conflito-reajuste")
	await clicar(no("AceitarPromocao") as Control)
	await confirmar("mouse")
	await clicar(no("AbaContratos") as Control)
	await clicar(no("NegociarSalario") as Control)
	verificar(texto("ResultadoNegociacao").contains(Promocoes.texto("reajuste_substituido")), "reajuste incorporado")
	await captura("10-reajuste-incorporado")

	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--save="):
			continue
		var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--save=")))
		verificar(bruto is Dictionary, "cópia do save legível")
		if not bruto is Dictionary:
			continue
		root.get_node("SaveSystem").escrever(bruto)
		verificar(game.continuar(), "cópia do save carrega")
		game.rodando = false
		Trabalho.preparar(game.state)
		cel.abrir_app("empregos")
		await acomodar()
		await clicar(no("Promocao") as Control)
		verificar(no("TopoPromocao") != null, "cópia abre a seleção")
		painel("save copiado")
		await captura("11-save-copiado")
		var r := Promocoes.resumo(game.state)
		for c: Dictionary in r["cargos"]:
			print("Save copiado: %s desempenho %d chance %d%% bloqueio %s" % [c["cargo"], int(c["desempenho"]), int(c["chance"]), c["bloqueio"]])
		if bool(r["disponivel"]):
			game.get_node("ControladorJornada").set("dado_teste", 20)
			await clicar(no("SolicitarPromocao") as Control)
			game.get_node("ControladorJornada").set("dado_teste", 0)
			await clicar(respostas()[0])
			await captura("12-save-copiado-resultado")
			await clicar(respostas()[0])
			verificar(game.continuar(), "cópia recarrega com promoção")
			game.rodando = false
			verificar(Promocoes.historico(game.state).size() == 1, "cópia mantém a avaliação")

	apoio.restaurar(antes)
	settings.reduzir_movimento = reduzir
	print("Promoções: %d verificações, %d falhas" % [verificacoes, falhas])
	quit(0 if falhas == 0 else 1)
