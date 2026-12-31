extends "res://tests/caso_de_teste.gd"
## ADR 0041: gestão de equipe (6E).

const Q := preload("res://tests/apoio_equipe.gd")
const C := preload("res://tests/apoio_continuidade.gd")
const A := preload("res://tests/apoio_entregas.gd")
const E := preload("res://tests/apoio_eventos.gd")


func test_flag_desligada_e_dependencias() -> void:
	var bruto: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MotorD20.CAMINHO))
	igual(bool(bruto["feature_flags"]["equipe_v1"]), false)
	var antes := Q.ligar()
	C.flag("responsabilidades_v1", false)
	verdadeiro(not EquipeExpediente.habilitada())
	C.flag("responsabilidades_v1", true)
	C.flag("continuidade_v1", false)
	verdadeiro(not EquipeExpediente.habilitada())
	var s := Q.partida()
	verdadeiro(not s.trabalho.has("equipe"))
	C.flag("continuidade_v1", true)
	var j := Q.partida("junior")
	verdadeiro(not j.trabalho.has("equipe"), "júnior não gerencia equipe")
	Q.restaurar(antes)


func test_estado_persistente_dos_integrantes() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var e := EquipeExpediente.estado(s)
	igual(str(e["controlador"]), "jogo")
	igual(Q.membros(s).size(), 3)
	var ids := {}
	for m: Dictionary in Q.membros(s):
		for k in ["id", "aparencia", "cargo", "especialidade", "habilidades", "produtividade", "capacidade", "energia", "humor",
				"estresse", "confianca", "satisfacao", "jornada", "atividades", "impedimentos", "historico", "totais"]:
			verdadeiro(m.has(k), k)
		verdadeiro(CatalogoPaper.combinacao_pronta(m["aparencia"]), str(m["nome"]))
		verdadeiro(not ids.has(m["id"]))
		ids[m["id"]] = true
	var t := C.carregar(s)
	igual(str(Q.membros(t)[0]["id"]), str(Q.membros(s)[0]["id"]))
	igual(str(Q.membros(t)[1]["nome"]), str(Q.membros(s)[1]["nome"]))
	Q.restaurar(antes)


func test_dominio_reutilizavel() -> void:
	var e := Equipe.criar("minha_empresa", 7, "jogador", ["junior", "senior"], "front", 540, 1080, 0)
	igual(str(e["controlador"]), "jogador")
	var cards := [{"id": 0, "codigo": "X-1", "tipo": "atividade", "pontos": 2, "etapa": "a_fazer", "habilidade": "front"}]
	var m: Dictionary = e["membros"][0]
	verdadeiro(bool(Equipe.delegar(e, cards, "X-1", str(m["id"]), 1000)["ok"]))
	Equipe.trabalhar(m, cards, 30, 600)
	verdadeiro(int(cards[0]["progresso"]) > 0)


func test_delegacao_considera_habilidades() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var c := Q.livre(s, 5)
	c["habilidade"] = "back"
	var jr := Q.do_cargo(s, "junior")
	var sr := Q.do_cargo(s, "senior")
	var pl := Q.do_cargo(s, "pleno")
	var a := EquipeExpediente.previa(s, str(c["codigo"]), str(jr["id"]))
	var b := EquipeExpediente.previa(s, str(c["codigo"]), str(sr["id"]))
	var d := EquipeExpediente.previa(s, str(c["codigo"]), str(pl["id"]))
	verdadeiro(int(b["probabilidade"]) > int(a["probabilidade"]))
	verdadeiro(int(b["duracao"]) < int(a["duracao"]))
	verdadeiro(int(a["falta_senioridade"]) > 0)
	verdadeiro(not bool(d["compativel"]), "especialidade diferente")
	verdadeiro(bool(Q.delegar(s, c, jr)["ok"]), "delegar para menos experiente é permitido")
	verdadeiro(str(c["etapa"]) != "concluida", "delegar não conclui")
	verdadeiro(not bool(Q.delegar(s, c, sr)["ok"]), "sem atribuição duplicada")
	igual((jr["atividades"] as Array).size(), 1)
	verdadeiro(Trabalho.agir(s, "tarefa", int(c["id"])).is_empty(), "jogador não executa card delegado")
	Q.restaurar(antes)


func test_sobrecarga_exige_confirmacao() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var m := Q.do_cargo(s, "senior")
	var c := Q.livre(s, 21)
	c["esforco"] = 100000
	var r := Q.delegar(s, c, m)
	verdadeiro(not bool(r["ok"]))
	verdadeiro(bool(r.get("confirmar", false)))
	verdadeiro(not c.has("responsavel"))
	var estresse := int(m["estresse"])
	verdadeiro(bool(Q.delegar(s, c, m, true)["ok"]))
	verdadeiro(bool(m["sobrecarregado"]))
	verdadeiro(int(m["estresse"]) > estresse)
	Q.restaurar(antes)


func test_revisao_impede_acao_repetida() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var rev := int(EquipeExpediente.estado(s)["revisao"])
	verdadeiro(bool(EquipeExpediente.executar(s, "reuniao", {}, rev)["ok"]))
	verdadeiro(not bool(EquipeExpediente.executar(s, "reuniao", {}, rev)["ok"]))
	verdadeiro(not bool(Q.agir(s, "reuniao")["ok"]), "uma reunião por dia")
	Q.restaurar(antes)


func test_execucao_autonoma_e_resultados() -> void:
	var antes := Q.ligar()
	for tipo: String in Equipe.RESULTADOS:
		var s := Q.partida()
		var m := Q.do_cargo(s, "senior")
		var c := Q.livre(s, 5)
		c["habilidade"] = "back"
		m["habilidades"]["back"] = 1
		m["humor"] = 10
		verdadeiro(bool(Q.delegar(s, c, m, true)["ok"]))
		m["sobrecarregado"] = true
		var f := Q.face(m, c, tipo)
		verdadeiro(f > 0, tipo)
		if f == 0:
			continue
		Q.concluir(s, c, f)
		var h: Array = m["historico"]
		verdadeiro(not h.is_empty(), tipo)
		if h.is_empty():
			continue
		igual(str(h[-1]["tipo"]), tipo)
		match tipo:
			"correta", "parcial", "bugs":
				igual(str(c["etapa"]), "concluida")
				igual(str(c["executor"]), str(m["id"]))
			"retrabalho":
				igual(int(c["bugs"]), QuadroSprint.BUGS_ERRADA)
				igual(int(m["totais"]["retrabalho"]), 1)
			"atraso":
				verdadeiro(bool(c.get("atrasada", false)))
			"impedimento":
				verdadeiro(c.has("impedimento"))
				igual((m["impedimentos"] as Array).size(), 1)
				verdadeiro(bool(Q.agir(s, "impedimento", c)["ok"]))
				verdadeiro(not c.has("impedimento"))
	Q.restaurar(antes)


func test_jornada_e_energia_do_npc() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var m := Q.do_cargo(s, "senior")
	var c := Q.livre(s, 8)
	Q.delegar(s, c, m, true)
	m["jornada"] = {"inicio": 600, "fim": 900, "almoco": 720, "almoco_minutos": 60}
	s.minuto = 600
	EquipeExpediente.estado(s)["relogio"] = EquipeExpediente.agora(s)
	c["progresso"] = 0
	Q.avancar(s, 120)
	var p := int(c["progresso"])
	verdadeiro(p > 0)
	igual(int(m["energia"]), 100 - 2 * int(Equipe.cfg("execucao")["energia_por_hora"]))
	Q.avancar(s, 60)
	igual(int(c["progresso"]), p, "almoço")
	s.minuto = 900
	EquipeExpediente.estado(s)["relogio"] = EquipeExpediente.agora(s)
	c["progresso"] = int(c["esforco"]) - 1
	Q.avancar(s, 120, 20)
	verdadeiro(str(c["etapa"]) != "concluida", "não conclui fora da jornada")
	s.dia += 1
	s.minuto = 660
	EquipeExpediente.atualizar(s, 20)
	igual(str(c["etapa"]), "concluida", "conclui na jornada seguinte")
	Q.restaurar(antes)


func test_npc_sem_energia_para() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var m := Q.do_cargo(s, "senior")
	var c := Q.livre(s, 3)
	Q.delegar(s, c, m, true)
	m["energia"] = 5
	var p := int(c["progresso"])
	Equipe.trabalhar(m, EquipeExpediente.cards(s), 30, 600)
	igual(int(c["progresso"]), p)
	Q.restaurar(antes)


func test_dependencias_entre_tarefas() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var dep: Dictionary = {}
	for c: Dictionary in Q.da_equipe(s):
		if c.has("depende"):
			dep = c
			break
	verdadeiro(not dep.is_empty())
	var base := Equipe.card_por_codigo(EquipeExpediente.cards(s), str(dep["depende"]))
	var sr := Q.do_cargo(s, "senior")
	var pl := Q.do_cargo(s, "pleno")
	Q.delegar(s, dep, sr, true)
	Q.delegar(s, base, pl, true)
	verdadeiro(Equipe.proxima(sr, EquipeExpediente.cards(s)).is_empty())
	Q.concluir(s, base, 20)
	igual(str(base["etapa"]), "concluida")
	igual(str(Equipe.proxima(sr, EquipeExpediente.cards(s)).get("codigo", "")), str(dep["codigo"]))
	Q.restaurar(antes)


func test_revisao_de_codigo() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var jr := Q.do_cargo(s, "junior")
	var c := Q.livre(s, 2)
	Q.delegar(s, c, jr, true)
	Q.concluir(s, c, 20)
	verdadeiro(c.has("revisao_pendente"))
	igual(EquipeExpediente.revisoes(s).size(), 1)
	verdadeiro(bool(Q.agir(s, "aprovar", c)["ok"]))
	igual(str(c["etapa"]), "concluida")
	Q.restaurar(antes)


func test_sem_farm_de_xp() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var xp := int(s.progressao.get("xp", 0))
	var sr := Q.do_cargo(s, "senior")
	var c := Q.livre(s, 3)
	Q.delegar(s, c, sr, true)
	Q.concluir(s, c, 20)
	igual(str(c["etapa"]), "concluida")
	igual(int(s.progressao.get("xp", 0)), xp, "trabalho do NPC não dá XP técnico")
	verdadeiro(Trabalho._pagar_xp(s, c).is_empty())
	verdadeiro(EquipeExpediente.lideranca(s) > 0)
	var l := EquipeExpediente.lideranca(s)
	EquipeExpediente._liderar(s, EquipeExpediente.estado(s), "entrega:" + str(c["codigo"]), 5)
	igual(EquipeExpediente.lideranca(s), l, "liderança idempotente")
	var outro := Q.livre(s, 2)
	Q.delegar(s, outro, sr, true)
	outro["progresso_equipe"] = Equipe.esforco(outro) >> 1
	Q.agir(s, "devolver", outro)
	igual(EquipeExpediente.xp_jogador(outro, 100), 50)
	Q.restaurar(antes)


func test_desempenho_individual_separado() -> void:
	var antes := Q.ligar()
	C.flag("desempenho_v1", true)
	var s := Q.partida()
	var sr := Q.do_cargo(s, "senior")
	var c := Q.livre(s, 3)
	Q.delegar(s, c, sr, true)
	var conf := int(s.trabalho["confianca"])
	Q.concluir(s, c, 1)
	igual(int(s.trabalho["confianca"]), conf)
	var sp := Desempenho._sprint(Desempenho.estado(s), int(s.trabalho["sprint_numero"]))
	igual(int(sp["tentativas"]), 0)
	igual(int(sp["bugs"]), 0)
	for x: Dictionary in EquipeExpediente.cards(s):
		if not bool(x.get("equipe", false)):
			x["etapa"] = "concluida"
	verdadeiro(ContinuidadeExpediente.meta_original(s.trabalho["sprint"]), "meta individual ignora a equipe")
	verdadeiro(Equipe.desempenho(EquipeExpediente.estado(s), EquipeExpediente.cards(s)) < 100)
	Q.restaurar(antes)


func test_energia_das_acoes_de_gestao() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	s.energia = 5
	verdadeiro(not bool(EquipeExpediente.executar(s, "reuniao")["ok"]))
	s.energia = 80
	verdadeiro(bool(EquipeExpediente.executar(s, "reuniao")["ok"]))
	igual(s.energia, 80 - EquipeExpediente.custo("reuniao"))
	var gestao: Dictionary = {}
	for c: Dictionary in EquipeExpediente.cards(s):
		if bool(c.get("gestao", false)):
			gestao = c
			break
	verdadeiro(not gestao.is_empty())
	igual(EnergiaAtividade.base_card(s, gestao), EquipeExpediente.custo("gestao"))
	Q.restaurar(antes)


func test_save_load_sem_duplicidade() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var sr := Q.do_cargo(s, "senior")
	var c := Q.livre(s, 3)
	Q.delegar(s, c, sr, true)
	var t := C.carregar(s)
	s.minuto += 400
	t.minuto += 400
	EquipeExpediente.atualizar(s)
	EquipeExpediente.atualizar(t)
	igual(JSON.stringify(EquipeExpediente.estado(s)["rolagens"]), JSON.stringify(EquipeExpediente.estado(t)["rolagens"]))
	var u := C.carregar(t)
	var antes_r := JSON.stringify(EquipeExpediente.estado(u))
	var n := EquipeExpediente.cards(u).size()
	Trabalho.preparar(u)
	EquipeExpediente.atualizar(u)
	igual(JSON.stringify(EquipeExpediente.estado(u)), antes_r)
	igual(EquipeExpediente.cards(u).size(), n)
	Q.restaurar(antes)


func test_passos_equivalentes() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var sr := Q.do_cargo(s, "senior")
	var c := Q.livre(s, 8)
	Q.delegar(s, c, sr, true)
	var t := C.carregar(s)
	Q.avancar(s, 90)
	for i in 90:
		Q.avancar(t, 1)
	igual(int(c["progresso"]), int(Equipe.card_por_codigo(EquipeExpediente.cards(t), str(c["codigo"]))["progresso"]))
	Q.restaurar(antes)


func test_sprint_deploy_e_refinamento() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	igual(int(s.trabalho["sprint"]["dias"]), 5)
	var sr := Q.do_cargo(s, "senior")
	var c := Q.livre(s, 2)
	Q.delegar(s, c, sr, true)
	Q.concluir(s, c, 20)
	A.concluir_atividades(s)
	igual(C.tipo(s), "preparar_deploy")
	var codigos: Array = []
	for tk: Dictionary in Releases.atual(s)["tickets"]:
		codigos.append(str(tk["codigo"]))
	verdadeiro(codigos.has(str(c["codigo"])), "entrega da equipe entra na release")
	verdadeiro(bool(C.publicar(s)["ok"]))
	igual(C.tipo(s), "iniciar_refinamento")
	var r := C.refinar(s)
	verdadeiro(bool(r["ok"]), str(r))
	verdadeiro(int(r["resultado"].get("equipe", 0)) > 0, "refinamento gera trabalho da equipe")
	verdadeiro(not ContinuidadeExpediente.quadro_vazio(s))
	Q.restaurar(antes)


func test_fim_de_sprint_preserva_equipe() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var sr := Q.do_cargo(s, "senior")
	var c := Q.livre(s, 3)
	Q.delegar(s, c, sr, true)
	var codigo := str(c["codigo"])
	Trabalho._encerrar_sprint_v2(s, s.dia + 1)
	var e := EquipeExpediente.estado(s)
	igual((e["sprints"] as Array).size(), 1)
	var carregado := Equipe.card_por_codigo(EquipeExpediente.cards(s), codigo)
	igual(str(carregado.get("responsavel", "")), str(sr["id"]))
	var proprios := 0
	for x: Dictionary in EquipeExpediente.cards(s):
		if not bool(x.get("equipe", false)):
			proprios += 1
	verdadeiro(proprios > 0)
	Q.restaurar(antes)


func test_promocao_preserva_equipe() -> void:
	var antes := Q.ligar()
	var s := Q.partida("senior")
	verdadeiro(not s.trabalho.has("equipe"))
	s.emprego["nivel"] = "tech_lead"
	Trabalho.preparar(s)
	verdadeiro(s.trabalho.has("equipe"))
	var sr := Q.do_cargo(s, "senior")
	var c := Q.livre(s, 3)
	Q.delegar(s, c, sr, true)
	var rel := str(Releases.atual(s)["id"])
	s.emprego["nivel"] = "arquiteto"
	Trabalho.preparar(s)
	verdadeiro(EquipeExpediente.ativa(s))
	igual(str(c["responsavel"]), str(sr["id"]))
	igual(str(Releases.atual(s)["id"]), rel)
	verdadeiro(not bool(Q.delegar(s, Q.livre(s), sr, true)["ok"]), "arquiteto não delega")
	Q.restaurar(antes)


func _preparar_evento(s: GameState, tipo: String) -> void:
	var jr := Q.do_cargo(s, "junior")
	var c := Q.livre(s, 5)
	Q.delegar(s, c, jr, true)
	match tipo:
		"equipe_sobrecarga":
			jr["sobrecarregado"] = true
		"equipe_conflito":
			jr["humor"] = 20
		"equipe_revisao":
			Q.concluir(s, c, 20)
		"equipe_aumento", "equipe_promocao":
			jr["totais"]["entregas"] = 6
		"equipe_atraso":
			c["atrasada"] = true
		"equipe_retencao":
			jr["satisfacao"] = 20


func test_oito_eventos_de_equipe() -> void:
	var antes := Q.ligar()
	C.flag("eventos_v1", true)
	C.flag("rpg_social_v1", true)
	igual(EventosEquipe.catalogo().size(), 8)
	for tipo: String in EventosEquipe.catalogo():
		var s := Q.partida()
		_preparar_evento(s, tipo)
		var ev := E.criar(s, tipo)
		verdadeiro(not ev.is_empty(), tipo)
		if ev.is_empty():
			continue
		verdadeiro(not EventosDinamicos.descricao(s, ev).contains("{"), tipo)
		var escolha := ""
		for op: Dictionary in EventosDinamicos.opcoes(s, ev):
			if bool(op["disponivel"]) and escolha.is_empty():
				escolha = str(op["id"])
		verdadeiro(not escolha.is_empty(), tipo)
		s.energia = 100
		var r := E.fazer(s, ev, escolha, 20)
		verdadeiro(bool(r["ok"]), tipo + str(r))
		igual(str(ev["estado"]), "concluido", tipo)
		verdadeiro(s.energia < 100, tipo)
	Q.restaurar(antes)


func test_eventos_respeitam_permissoes() -> void:
	var antes := Q.ligar()
	C.flag("eventos_v1", true)
	var s := Q.partida()
	_preparar_evento(s, "equipe_aumento")
	var ev := E.criar(s, "equipe_aumento")
	verdadeiro(not bool(E.fazer(s, ev, "eq_aprovar_aumento", 20)["ok"]))
	verdadeiro(bool(E.fazer(s, ev, "eq_recomendar_aumento", 20)["ok"]))
	verdadeiro(ev.has("social"), "motor social mesmo sem rpg_social_v1")
	var g := Q.partida("engineering_manager")
	_preparar_evento(g, "equipe_aumento")
	var eg := E.criar(g, "equipe_aumento")
	verdadeiro(bool(E.fazer(g, eg, "eq_aprovar_aumento", 20)["ok"]))
	Q.restaurar(antes)


func test_saida_voluntaria_devolve_atividades() -> void:
	var antes := Q.ligar()
	C.flag("eventos_v1", true)
	var s := Q.partida()
	_preparar_evento(s, "equipe_retencao")
	var jr := Q.do_cargo(s, "junior")
	var codigo := str(jr["atividades"][0])
	var ev := E.criar(s, "equipe_retencao")
	verdadeiro(bool(E.fazer(s, ev, "eq_reter", 1)["ok"]))
	igual(Q.membros(s).size(), 2)
	verdadeiro(not Equipe.card_por_codigo(EquipeExpediente.cards(s), codigo).has("responsavel"))
	Q.restaurar(antes)


func test_todas_as_flags_juntas() -> void:
	var antes := Q.ligar()
	var f: Dictionary = MotorD20.dados()["feature_flags"]
	for k in f:
		f[k] = true
	var s := Q.partida()
	verdadeiro(EquipeExpediente.ativa(s))
	var sr := Q.do_cargo(s, "senior")
	var c := Q.livre(s, 2)
	verdadeiro(bool(Q.delegar(s, c, sr, true)["ok"]))
	Simulation.avancar_tempo(s, 60)
	verdadeiro(int(c["progresso"]) > 0)
	A.proximo_dia(s)
	var t := C.carregar(s)
	Trabalho.preparar(t)
	igual(Q.membros(t).size(), Q.membros(s).size())
	Q.restaurar(antes)


func _proprio(s: GameState) -> Dictionary:
	var c := C.tarefa(s, 0)
	c.erase("gestao")
	return c


func _so_este_pendente(s: GameState, c: Dictionary) -> void:
	for x: Dictionary in EquipeExpediente.cards(s):
		if not bool(x.get("equipe", false)) and str(x["codigo"]) != str(c["codigo"]):
			x["etapa"] = "concluida"


func test_card_proprio_devolvido_volta_ao_jogador() -> void:
	var antes := Q.ligar()
	C.flag("desempenho_v1", true)
	var s := Q.partida()
	var sr := Q.do_cargo(s, "senior")
	var c := _proprio(s)
	verdadeiro(bool(Q.delegar(s, c, sr, true)["ok"]))
	verdadeiro(bool(c.get("equipe", false)))
	c["progresso_equipe"] = Equipe.esforco(c) >> 1
	verdadeiro(bool(Q.agir(s, "devolver", c)["ok"]))
	verdadeiro(not c.has("equipe") and not c.has("proprio"), "volta a ser do jogador")
	igual(EquipeExpediente.xp_jogador(c, 100), 50, "progresso da equipe preservado")
	_so_este_pendente(s, c)
	verdadeiro(not ContinuidadeExpediente.meta_original(s.trabalho["sprint"]), "continua na meta")
	var numero := int(s.trabalho["sprint_numero"])
	Desempenho.registrar_sprint(s, s.trabalho["sprint"], false)
	igual(int(Desempenho._sprint(Desempenho.estado(s), numero)["com_prazo"]), 1, "conta no desempenho individual")
	var pend := QuadroSprint.pendencias(s.trabalho["sprint"])
	var com_card := QuadroSprint.criar_sprint(s, numero + 1, pend["cards"], pend["features"], s.dia + 1)
	var sem_card := QuadroSprint.criar_sprint(s, numero + 1, (pend["cards"] as Array).filter(func(x): return str(x["codigo"]) != str(c["codigo"])), pend["features"], s.dia + 1)
	var novos := func(sp: Dictionary) -> int:
		var total := 0
		for x: Dictionary in sp["tarefas"]:
			if str(x["codigo"]).begins_with("T-%d." % (numero + 1)):
				total += int(x["pontos"])
		return total
	verdadeiro(int(novos.call(com_card)) < int(novos.call(sem_card)), "ocupa capacidade do próximo planejamento")
	var q := Q.livre(s)
	Q.delegar(s, q, sr, true)
	Q.agir(s, "devolver", q)
	verdadeiro(bool(q.get("equipe", false)), "card Q- continua da equipe")
	Q.restaurar(antes)


func test_card_proprio_volta_por_eventos_e_flag_desligada() -> void:
	var antes := Q.ligar()
	C.flag("eventos_v1", true)
	for caso: Array in [["equipe_sobrecarga", "eq_redistribuir", 20], ["equipe_atraso", "eq_replanejar", 20], ["equipe_retencao", "eq_reter", 1]]:
		var s := Q.partida()
		var jr := Q.do_cargo(s, "junior")
		var c := _proprio(s)
		verdadeiro(bool(Q.delegar(s, c, jr, true)["ok"]))
		c["progresso_equipe"] = 10
		jr["sobrecarregado"] = true
		c["atrasada"] = true
		jr["satisfacao"] = 20
		var ev := E.criar(s, str(caso[0]))
		s.energia = 100
		verdadeiro(bool(E.fazer(s, ev, str(caso[1]), int(caso[2]))["ok"]), str(caso[0]))
		verdadeiro(not c.has("responsavel") and not c.has("equipe"), str(caso[0]))
		verdadeiro(int(c.get("progresso_equipe", 0)) >= 10, str(caso[0]))
	var g := Q.partida("engineering_manager")
	var m := Q.do_cargo(g, "junior")
	var cg := _proprio(g)
	Q.delegar(g, cg, m, true)
	m["satisfacao"] = 20
	var eg := E.criar(g, "equipe_retencao")
	g.energia = 100
	verdadeiro(bool(E.fazer(g, eg, "eq_desligar", 20)["ok"]))
	verdadeiro(not cg.has("responsavel") and not cg.has("equipe"), "desligamento devolve ao jogador")
	C.flag("eventos_v1", false)
	var t := Q.partida()
	var ct := _proprio(t)
	Q.delegar(t, ct, Q.do_cargo(t, "senior"), true)
	ct["progresso_equipe"] = 10
	C.flag("equipe_v1", false)
	t.energia = 100
	Trabalho.agir(t, "tarefa", int(ct["id"]))
	verdadeiro(not ct.has("responsavel") and not ct.has("equipe"), "flag desligada devolve ao jogador")
	igual(int(ct["progresso_equipe"]), 10)
	Q.restaurar(antes)


func test_card_proprio_delegado_pendente_conta_na_meta() -> void:
	var antes := Q.ligar()
	var s := Q.partida()
	var sr := Q.do_cargo(s, "senior")
	var c := _proprio(s)
	Q.delegar(s, c, sr, true)
	_so_este_pendente(s, c)
	verdadeiro(not ContinuidadeExpediente.meta_original(s.trabalho["sprint"]), "pendente conta na meta")
	Q.concluir(s, c, 20)
	igual(str(c["etapa"]), "concluida")
	verdadeiro(bool(c.get("equipe", false)), "entrega do NPC fica com a equipe")
	verdadeiro(ContinuidadeExpediente.meta_original(s.trabalho["sprint"]))
	Q.restaurar(antes)
