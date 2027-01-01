extends SceneTree
## Casa jogável com caminhada modular V3C.2.
## godot --headless -s tests/verificar_caminhada_v3c.gd
## Com janela: godot -s tests/verificar_caminhada_v3c.gd -- --capturas

var falhas := 0


func _init() -> void:
	rodar.call_deferred()


func verificar(ok: bool, mensagem: String) -> void:
	if not ok:
		falhas += 1
		printerr("FALHA: " + mensagem)


func acomodar(n := 8) -> void:
	for i in n:
		await process_frame


func captura(nome: String) -> void:
	await acomodar()
	if OS.get_cmdline_user_args().has("--capturas") and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var pasta := "res://_arquivo_local/relatorios_validacao/caminhada_v3c"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(pasta))
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(pasta + "/%s.png" % nome))


func _aparencia() -> Dictionary:
	return {
		"nome": "Italo", "sexo": "m", "corpo": "gordo", "altura": "medio",
		"pele": "f2b48a", "cabelo": "curto", "cor_cabelo": "3b2418",
		"oculos": false, "barba": true, "barba_estilo": "longa",
		"peca": "camiseta", "cor_roupa": "e0475a", "cor_calca": "34508a",
		"cores_personalizadas": [],
	}


func _partida() -> void:
	var game: Node = root.get_node("Game")
	game.state = Simulation.nova_partida({
		"personagem": _aparencia(),
		"origem": "bootcamp",
		"regiao_grupo": "brasil",
		"regiao_lugar": "Paraíba",
		"pet": {"tipo": "cachorro", "raca": "pug", "nome": "Nunu"},
	})
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(game.state)
	game.chegada_pendente = false
	game.rodando = false
	root.get_node("Settings").reduzir_movimento = false
	root.get_node("Settings").caminhada_casa = true


func _casa() -> Control:
	var casa: Control = load("res://scenes/casa/casa.tscn").instantiate()
	root.add_child(casa)
	return casa


func esperar_ocioso(moradores, limite_ms := 8000) -> void:
	await process_frame
	await process_frame
	var inicio := Time.get_ticks_msec()
	while Time.get_ticks_msec() - inicio < limite_ms:
		await process_frame
		var em_rota: bool = moradores._rota_dev != null and moradores._rota_dev.em_rota()
		if not moradores.andando() and not em_rota and not moradores._aguardando_passagem:
			return


func rodar() -> void:
	create_timer(120).timeout.connect(func(): quit(1))
	root.size = Vector2i(844, 390)
	_partida()
	var casa := _casa()
	await acomodar()
	var moradores = casa.get_node("%Moradores")
	verificar(moradores.circulacao_casa, "circulação ligada")
	verificar(CatalogoCaminhada.preset_de(root.get_node("Game").state.personagem) == "m_gordo_medio_camiseta", "look do save")
	verificar(moradores.pode_andar(), "gordo sem óculos anda")
	verificar(str(moradores._figura.aparencia.get("corpo", "")) == "gordo", "aparência preservada")
	verificar(not bool(moradores._figura.aparencia.get("oculos", true)), "óculos do save")
	verificar(moradores.estado_locomocao() == "idle", "idle inicial")
	verificar(moradores._pet != null, "cachorro presente")

	var origem: Vector2 = moradores.pe_do_personagem()
	verificar(moradores.ir_para(origem + Vector2(-48, 0)), "rota esquerda")
	var andou := false
	var quadro_mudou := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2500:
		await process_frame
		if moradores.pe_do_personagem().distance_to(origem) > 6.0:
			andou = true
		if moradores._figura.em_caminhada():
			quadro_mudou = true
		if andou and quadro_mudou:
			break
	verificar(andou, "coordenada muda")
	verificar(quadro_mudou, "quadro de caminhada muda")
	verificar(moradores.estado_locomocao() == "walk" or andou, "estado walk")
	await captura("andar-esquerda")

	paused = true
	var pe_pausa: Vector2 = moradores.pe_do_personagem()
	var quadro_pausa: int = moradores.quadro_caminhada()
	await acomodar(10)
	verificar(moradores.pe_do_personagem().distance_to(pe_pausa) < 0.05, "pausa congela o pé")
	verificar(moradores.quadro_caminhada() == quadro_pausa, "pausa congela o quadro")
	paused = false
	await esperar_ocioso(moradores)
	verificar(not moradores.andando(), "chega e para")
	verificar(moradores.estado_locomocao() == "idle", "volta a idle")
	await captura("idle")

	var origem_hud: Vector2 = moradores.pe_do_personagem()
	verificar(moradores.ir_para(origem_hud + Vector2(-56, 0)), "rota antes da pausa da HUD")
	var t_hud := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_hud < 2500:
		await process_frame
		if moradores.pe_do_personagem().distance_to(origem_hud) > 8.0 and moradores.andando():
			break
	verificar(moradores.andando(), "andando antes da pausa da HUD")
	casa._pausar()
	var pe_hud: Vector2 = moradores.pe_do_personagem()
	var quadro_hud: int = moradores.quadro_caminhada()
	verificar(moradores._rota_dev != null and moradores._rota_dev.em_rota(), "pausa da HUD preserva a rota")
	await acomodar(10)
	verificar(moradores.pe_do_personagem().distance_to(pe_hud) < 0.05, "pausa da HUD congela o pé")
	verificar(moradores.quadro_caminhada() == quadro_hud, "pausa da HUD congela o quadro")
	casa._retomar_jogo()
	await esperar_ocioso(moradores)
	verificar(moradores.pe_do_personagem().distance_to(pe_hud) > 4.0, "retomar continua o percurso")
	verificar(moradores.estado_locomocao() == "idle", "chega depois de retomar")

	var pe: Vector2 = moradores.pe_do_personagem()
	verificar(moradores.ir_para(pe + Vector2(40, 0)), "nova rota")
	await acomodar(4)
	moradores.cancelar_rotas()
	verificar(not moradores.andando(), "cancelar interrompe")
	verificar(moradores.estado_locomocao() == "idle", "cancelar volta a idle")

	var cama: Vector2 = moradores.ponto_acao("dormir")
	var meio := Vector2((moradores.pe_do_personagem().x + cama.x) * 0.5, moradores.pe_do_personagem().y)
	moradores._colocar_pet(meio)
	verificar(moradores.ir_para_acao(cama, "dormir"), "rota da cama")
	await acomodar(6)
	verificar(moradores._acao_chegada == "dormir" or moradores.pe_do_personagem().distance_to(cama) <= 12.0, "ação da cama espera a chegada")
	verificar(moradores.pe_do_personagem().distance_to(meio) > 8.0 or moradores.andando() or moradores._aguardando_passagem, "não atravessa o pet parado no corredor")
	await esperar_ocioso(moradores, 16000)
	verificar(moradores.pe_do_personagem().distance_to(cama) <= 12.0, "chegou na cama")
	verificar(moradores._acao_chegada == "", "dormir só depois de chegar")
	await captura("cama")

	casa._dormir()
	var inicio := Time.get_ticks_msec()
	while not root.get_node("Game").sono_em_andamento() and Time.get_ticks_msec() - inicio < 12000:
		await process_frame
	verificar(root.get_node("Game").sono_em_andamento(), "sono só depois de chegar")
	if root.get_node("Game").sono_em_andamento():
		root.get_node("Game").interromper_sono()
	await acomodar()

	verificar(moradores.ir_para_acao(moradores.ponto_acao("mesa"), "mesa"), "rota da mesa")
	await esperar_ocioso(moradores, 12000)
	await captura("mesa")
	verificar(moradores.ir_para_acao(moradores.ponto_acao("porta"), "porta"), "rota da porta")
	await esperar_ocioso(moradores, 12000)
	await captura("porta")
	verificar(moradores.interagir_pet(), "rota do pet")
	await esperar_ocioso(moradores, 12000)
	await captura("pet")
	verificar(moradores.ir_para_acao(moradores.ponto_acao("geladeira"), "geladeira"), "rota da geladeira")
	await esperar_ocioso(moradores, 12000)
	await captura("geladeira")

	var salvo: Dictionary = root.get_node("Game").state.to_dict()
	var recarregado := GameState.from_dict(salvo)
	verificar(str(recarregado.personagem.get("corpo", "")) == "gordo", "save preserva corpo")
	verificar(CatalogoCaminhada.preset_de(recarregado.personagem) == "m_gordo_medio_camiseta", "save continua andando")

	casa.queue_free()
	await acomodar()
	if falhas == 0:
		print("verificar_caminhada_v3c: 0 falhas")
	else:
		printerr("verificar_caminhada_v3c: %d falhas" % falhas)
	quit(1 if falhas > 0 else 0)
