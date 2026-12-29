extends "res://tests/caso_de_teste.gd"
## Expediente V2, lote 2 (ADR 0025): sprint de 5 dias corridos, Fibonacci, bugs 0/2/10.

func partida(area: String = "back", nivel: String = "pleno") -> GameState:
	var s := Simulation.nova_partida({"semente": 42, "origem": "autodidata"})
	s.dia = 8 # Segunda-feira sem feriado.
	s.candidaturas = [{"id": "c1", "vaga": "v-teste", "empresa": "Firma do Café", "cargo": "Dev", "stack": area, "nivel": nivel, "etapa": "contratada", "dia_resultado": 1}]
	s.emprego = {"candidatura": "c1", "empresa": "Firma do Café", "stack": area, "contrato": "PJ remoto", "inicio_dia": 1}
	load("res://tests/apoio_progressao.gd").concluir_distribuicao(s)
	Trabalho.preparar(s)
	return s

func iniciar(s: GameState) -> void:
	s.minuto = 540
	Trabalho.agir(s, "iniciar")
	Trabalho.agir(s, "onboarding", 0)
	Trabalho.agir(s, "esperar_daily")
	Trabalho.agir(s, "entrar_daily")
	Trabalho.agir(s, "daily", 0)

func errada(d: Dictionary) -> int:
	for i in d["opcoes"].size():
		if i != int(d["correta"]) and i != int(d["parcial"]):
			return i
	return -1

func responder(s: GameState, id: int, tipo: String) -> void:
	s.trabalho["jornada"]["fase"] = "quadro"
	s.minuto = 600
	s.energia = 100
	Trabalho.agir(s, "tarefa", id)
	var d: Dictionary = s.trabalho["jornada"]["desafio"]
	var valor := int(d["correta"]) if tipo == "correta" else (int(d["parcial"]) if tipo == "parcial" else errada(d))
	if d.get("tipo", "") == "pipeline":
		for passo in 2:
			Trabalho.agir(s, "responder", int(d["correta"]))
	Trabalho.agir(s, "responder", valor)

func test_sprint_nova_tem_5_dias_e_pontos_que_fecham() -> void:
	var s := partida()
	var sprint: Dictionary = s.trabalho["sprint"]
	igual(sprint["versao"], 2)
	igual(sprint["dias"], 5)
	var total := 0
	for f in sprint["features"]:
		verdadeiro(QuadroSprint.FIBONACCI.has(int(f["pontos"])), "feature em Fibonacci")
		total += int(f["pontos"])
		var soma := 0
		for c in sprint["tarefas"]:
			if c["feature"] == f["id"]:
				soma += int(c["pontos"])
				verdadeiro(QuadroSprint.FIBONACCI.has(int(c["pontos"])), "atividade em Fibonacci")
		igual(soma, int(f["pontos"]), "atividades somam a feature " + str(f["id"]))
		verdadeiro(int(f["prazo_dia"]) >= int(f["inicio_dia"]))
	igual(total, int(sprint["capacidade"]))

func test_tabela_fibonacci_aprovada() -> void:
	igual(QuadroSprint.ESTIMATIVA, {1: "4 h", 2: "1 dia", 3: "2 dias", 5: "3 dias", 8: "4 dias", 13: "5 dias", 21: "1 sprint"})
	for pontos in QuadroSprint.DIVISOES:
		var soma := 0
		for p in QuadroSprint.DIVISOES[pontos]:
			soma += int(p)
		igual(soma, int(pontos))

func test_correta_conclui_sem_bug() -> void:
	var s := partida()
	iniciar(s)
	var antes := int(s.trabalho["sprint"]["tarefas"].size())
	responder(s, 1, "correta")
	var c: Dictionary = s.trabalho["sprint"]["tarefas"][1]
	igual(c["etapa"], "concluida")
	igual(c["bugs"], 0)
	igual(s.trabalho["sprint"]["tarefas"].size(), antes)
	igual(s.trabalho["sprint"]["entregas"], 1)

func test_errada_nao_conclui_e_abre_dez_bugs_sem_mudar_estimativa() -> void:
	var s := partida()
	iniciar(s)
	var antes := QuadroSprint.indicadores(s.trabalho["sprint"])
	var pontos := int(s.trabalho["sprint"]["tarefas"][1]["pontos"])
	responder(s, 1, "errada")
	var c: Dictionary = s.trabalho["sprint"]["tarefas"][1]
	igual(c["etapa"], "andamento")
	igual(c["bugs"], 10)
	igual(c["pontos"], pontos, "estimativa original não muda")
	var bug: Dictionary = s.trabalho["sprint"]["tarefas"][-1]
	igual(bug["tipo"], "bug")
	igual(bug["pontos"], 10)
	igual(bug["origem"], 1)
	var depois := QuadroSprint.indicadores(s.trabalho["sprint"])
	igual(depois["planejados"], antes["planejados"])
	igual(depois["retrabalho"], 10)
	igual(depois["esforco"], int(antes["planejados"]) + 10)
	igual(s.trabalho["sprint"]["entregas"], 0)

func test_card_de_bug_segue_a_mesma_regra() -> void:
	var s := partida()
	iniciar(s)
	responder(s, 1, "parcial")
	var id_bug := int(s.trabalho["sprint"]["tarefas"].size()) - 1
	igual(s.trabalho["sprint"]["tarefas"][id_bug]["pontos"], 2)
	responder(s, id_bug, "parcial")
	igual(s.trabalho["sprint"]["tarefas"][id_bug]["etapa"], "concluida")
	var novo: Dictionary = s.trabalho["sprint"]["tarefas"][-1]
	igual(novo["tipo"], "bug")
	igual(novo["pontos"], 2)
	igual(novo["origem"], id_bug)
	responder(s, int(novo["id"]), "errada")
	igual(s.trabalho["sprint"]["tarefas"][-1]["pontos"], 10)

func test_indicadores_somam_colunas() -> void:
	var s := partida()
	iniciar(s)
	responder(s, 0, "correta")
	responder(s, 1, "errada")
	var sprint: Dictionary = s.trabalho["sprint"]
	var ind := QuadroSprint.indicadores(sprint)
	igual(QuadroSprint.soma_coluna(sprint, 0) + QuadroSprint.soma_coluna(sprint, 1) + QuadroSprint.soma_coluna(sprint, 2), int(ind["esforco"]))
	igual(QuadroSprint.soma_coluna(sprint, 2), int(ind["concluidos"]))
	igual(int(ind["restantes"]), int(ind["esforco"]) - int(ind["concluidos"]))

func test_sprint_antiga_termina_como_esta_sem_bug_retroativo() -> void:
	var s := partida()
	s.trabalho["sprint"] = {"dias": 12, "decorridos": 3, "entregas": 2, "tarefas": [
		{"id": 0, "desafio": 0, "variante": 0, "bug": true, "titulo": "A", "etapa": "revisao", "tentativas": 1},
		{"id": 1, "desafio": 1, "variante": 1, "bug": false, "titulo": "B", "etapa": "concluida", "tentativas": 2},
		{"id": 2, "desafio": 2, "variante": 2, "bug": false, "titulo": "C", "etapa": "a_fazer", "tentativas": 0}]}
	Trabalho.atualizar(s)
	var sprint: Dictionary = s.trabalho["sprint"]
	igual(sprint["versao"], 2)
	igual(sprint["dias"], 12)
	igual(sprint["decorridos"], 3)
	igual(sprint["tarefas"].size(), 3)
	igual(sprint["tarefas"][0]["etapa"], "andamento")
	igual(sprint["tarefas"][1]["etapa"], "concluida")
	for c in sprint["tarefas"]:
		igual(c["pontos"], 1)
		igual(c["tipo"], "atividade")
		igual(c["bugs"], 0)

func test_save_preserva_quadro_v2() -> void:
	var s := partida()
	iniciar(s)
	responder(s, 1, "errada")
	var copia := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	igual(copia.trabalho["sprint"], s.trabalho["sprint"])
	igual(QuadroSprint.indicadores(copia.trabalho["sprint"]), QuadroSprint.indicadores(s.trabalho["sprint"]))

func test_desafio_novo_vem_da_stack_e_senioridade() -> void:
	for area in ["front", "back", "mobile", "devops", "dados"]:
		for nivel in QuadroSprint.NIVEIS:
			var s := partida(area, nivel)
			igual(QuadroSprint.nivel_do_emprego(s), nivel)
			var d := QuadroSprint.criar_desafio(s, 1)
			igual(d["nivel"], nivel)
			igual(d["stack"], area)
			igual(d["opcoes"].size(), 4)
			verdadeiro(d["correta"] != d["parcial"])
			var ids: Array = []
			for item in QuadroSprint.dados()[area][nivel]:
				ids.append(item["id"])
			verdadeiro(ids.has(d["item"]), "desafio do pool %s/%s" % [area, nivel])

func test_catalogo_tem_tres_por_stack_e_nivel() -> void:
	var dados := QuadroSprint.dados()
	for area in ["front", "back", "mobile", "devops", "dados"]:
		for nivel in QuadroSprint.NIVEIS:
			verdadeiro(dados[area][nivel].size() >= 3, "%s/%s" % [area, nivel])
			for item in dados[area][nivel]:
				igual(item["opcoes"].size(), 4)
				var unicas := {}
				for o in item["opcoes"]:
					unicas[o] = true
				igual(unicas.size(), 4, "alternativas distintas: " + str(item["id"]))

func test_fim_da_sprint_leva_pendencias_e_revisa_por_pontos() -> void:
	var s := partida()
	var tarefas := int(s.trabalho["sprint"]["tarefas"].size())
	var codigos: Array = []
	for c: Dictionary in s.trabalho["sprint"]["tarefas"]:
		codigos.append(str(c["codigo"]))
	for i in 23:
		if int(s.trabalho["sprint_numero"]) > 1:
			break
		Simulation.dormir(s)
	igual(s.trabalho["sprint_numero"], 2)
	verdadeiro(str(s.trabalho["resumo"]).contains("pontos"))
	igual(s.trabalho["sprint"]["versao"], 2)
	verdadeiro(int(s.trabalho["sprint"]["tarefas"].size()) >= tarefas)
	for i in tarefas:
		igual(str(s.trabalho["sprint"]["tarefas"][i]["codigo"]), str(codigos[i]), "nada concluído: todas as pendências voltam")
	var planejados := 0
	for c: Dictionary in s.trabalho["sprint"]["tarefas"]:
		if str(c["codigo"]) in codigos:
			planejados += int(c["pontos"])
	igual(QuadroSprint.indicadores(s.trabalho["sprint"])["planejados"], maxi(planejados, int(s.trabalho["sprint"]["capacidade"])))

## Balanceamento (2026-12-27): trabalhar desgasta pela complexidade do card, uma vez por bloco.
func test_desgaste_do_trabalho_pela_complexidade() -> void:
	var vistos := {}
	var pontos_teste := [1, 3, 5]
	for pontos in pontos_teste:
		var t := partida()
		iniciar(t)
		t.trabalho["jornada"].erase("ajuda")
		t.trabalho.erase("manual") # sem as reduções de modo manual e ajuda do colega
		t.estresse = 10
		t.trabalho["sprint"]["tarefas"][0]["pontos"] = pontos
		var chave := Balanceamento.chave_trabalho(pontos, false)
		responder(t, 0, "correta")
		var esperado := Balanceamento.desgaste(chave)
		igual(100 - t.energia, int(esperado["energia"]), "energia de %s" % chave)
		igual(t.estresse - 10, int(esperado["estresse"]), "estresse de %s, mesmo correta" % chave)
		var energia := t.energia
		Trabalho.agir(t, "responder", 0)
		igual(t.energia, energia, "resposta repetida não desgasta de novo")
		vistos[chave] = true
	verdadeiro(vistos.size() >= 2, "pelo menos duas complexidades conferidas: %s" % str(vistos.keys()))

# ---------- Deploy antecipado (2026-12-27) ----------

func _concluir_tudo_menos(s: GameState, ultimo: int) -> void:
	for c in s.trabalho["sprint"]["tarefas"]:
		if int(c["id"]) != ultimo:
			c["etapa"] = "concluida"

func _deploy_id(s: GameState) -> int:
	for c in s.trabalho["sprint"]["tarefas"]:
		if QuadroSprint.eh_deploy(c):
			return int(c["id"])
	return -1

func test_backlog_zerado_cria_card_de_deploy() -> void:
	var s := partida()
	iniciar(s)
	var ultimo := int(s.trabalho["sprint"]["tarefas"].size()) - 1
	_concluir_tudo_menos(s, ultimo)
	igual(_deploy_id(s), -1, "sem deploy enquanto há atividade")
	var antes: Dictionary = QuadroSprint.indicadores(s.trabalho["sprint"])
	responder(s, ultimo, "correta")
	var id := _deploy_id(s)
	verdadeiro(id >= 0, "deploy criado ao zerar o backlog")
	var card: Dictionary = s.trabalho["sprint"]["tarefas"][id]
	igual(str(card["etapa"]), "a_fazer")
	igual(int(card["pontos"]), 0)
	igual(str(card["codigo"]), "D-1")
	verdadeiro(str(s.trabalho["aviso"]).contains("deploy"), "aviso do deploy")
	var depois: Dictionary = QuadroSprint.indicadores(s.trabalho["sprint"])
	igual(int(depois["esforco"]), int(antes["esforco"]), "deploy não muda o esforço")
	verdadeiro(QuadroSprint.meta_cumprida(s.trabalho["sprint"]), "meta cumprida sem o deploy")
	verdadeiro(not QuadroSprint.garantir_deploy(s.trabalho["sprint"]), "um deploy só")

func test_deploy_errado_faz_rollback_sem_bug() -> void:
	var s := partida()
	iniciar(s)
	_concluir_tudo_menos(s, -1)
	Trabalho.preparar(s)
	var id := _deploy_id(s)
	verdadeiro(id >= 0)
	var cards := int(s.trabalho["sprint"]["tarefas"].size())
	responder(s, id, "errada")
	igual(str(s.trabalho["sprint"]["tarefas"][id]["etapa"]), "a_fazer", "rollback devolve o card")
	igual(int(s.trabalho["sprint"]["tarefas"].size()), cards, "sem card de bug")
	verdadeiro(str(s.trabalho["aviso"]).contains("rollback"))
	responder(s, id, "parcial")
	igual(str(s.trabalho["sprint"]["tarefas"][id]["etapa"]), "a_fazer", "parcial também faz rollback")

func _como_sprint_anterior(s: GameState) -> void:
	var sprint: Dictionary = s.trabalho["sprint"]
	for chave in ["calendario", "fim_dia", "capacidade", "planejamento"]:
		sprint.erase(chave)
	sprint["dias"] = 10
	sprint["decorridos"] = 0


func test_deploy_correto_nao_fecha_sprint_nova_e_nao_da_xp() -> void:
	var s := partida()
	iniciar(s)
	_concluir_tudo_menos(s, -1)
	Trabalho.preparar(s)
	var id := _deploy_id(s)
	var xp := int(s.progressao["xp"])
	responder(s, id, "correta")
	igual(str(s.trabalho["sprint"]["tarefas"][id]["etapa"]), "concluida")
	igual(int(s.progressao["xp"]), xp, "deploy não paga XP")
	verdadeiro(QuadroSprint.deploy_concluido(s.trabalho["sprint"]))
	for i in 4:
		Simulation.dormir(s)
		igual(int(s.trabalho["sprint_numero"]), 1, "deploy não encerra a sprint antes do prazo")
	Simulation.dormir(s)
	igual(int(s.trabalho["sprint_numero"]), 2, "próxima sprint depois do quinto dia")
	igual(_deploy_id(s), -1, "sprint nova sem deploy")
	igual(QuadroSprint.indicadores(s.trabalho["sprint"])["planejados"], int(s.trabalho["sprint"]["capacidade"]), "sem pendências")


func test_deploy_correto_fecha_sprint_anterior_no_fim_do_dia_sem_xp() -> void:
	var s := partida()
	iniciar(s)
	_como_sprint_anterior(s)
	_concluir_tudo_menos(s, -1)
	Trabalho.preparar(s)
	var id := _deploy_id(s)
	var xp := int(s.progressao["xp"])
	var confianca := int(s.trabalho["confianca"])
	responder(s, id, "correta")
	igual(str(s.trabalho["sprint"]["tarefas"][id]["etapa"]), "concluida")
	igual(int(s.progressao["xp"]), xp, "deploy não paga XP")
	igual(int(s.trabalho["sprint_numero"]), 1, "review só no fim do expediente")
	verdadeiro(QuadroSprint.deploy_concluido(s.trabalho["sprint"]))
	var antes_review := int(s.trabalho["confianca"])
	verdadeiro(antes_review >= confianca, "acerto do desafio não tira confiança")
	Simulation.dormir(s)
	igual(int(s.trabalho["sprint_numero"]), 2, "próxima sprint no dia seguinte")
	verdadeiro(str(s.trabalho["resumo"]).contains("Deploy feito no dia"), str(s.trabalho["resumo"]))
	igual(_deploy_id(s), -1, "sprint nova sem deploy")
	igual(QuadroSprint.indicadores(s.trabalho["sprint"])["planejados"], int(s.trabalho["sprint"]["capacidade"]), "sem pendências")

func test_deploy_nao_feito_nao_passa_para_a_proxima_sprint() -> void:
	var s := partida()
	_concluir_tudo_menos(s, -1)
	Trabalho.preparar(s)
	verdadeiro(_deploy_id(s) >= 0)
	var pend: Dictionary = QuadroSprint.pendencias(s.trabalho["sprint"])
	igual((pend["cards"] as Array).size(), 0, "deploy fora das pendências")
	for i in 23:
		if int(s.trabalho["sprint_numero"]) > 1:
			break
		Simulation.dormir(s)
	igual(int(s.trabalho["sprint_numero"]), 2)
	verdadeiro(str(s.trabalho["resumo"]).contains("As features planejadas foram entregues."))
	igual(_deploy_id(s), -1)

func test_save_com_backlog_vazio_ganha_deploy_e_preserva() -> void:
	var s := partida()
	_concluir_tudo_menos(s, -1)
	var r := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	Trabalho.preparar(r)
	var id := -1
	for c in r.trabalho["sprint"]["tarefas"]:
		if QuadroSprint.eh_deploy(c):
			id = int(c["id"])
	verdadeiro(id >= 0, "save antigo com quadro vazio recebe o deploy")
	var ida := GameState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	verdadeiro(QuadroSprint.eh_deploy(ida.trabalho["sprint"]["tarefas"][id]), "deploy sobrevive ao save")
	var d := QuadroSprint.criar_desafio(ida, id)
	verdadeiro(bool(d.get("deploy", false)) and (d["opcoes"] as Array).size() == 4, "desafio de deploy")
