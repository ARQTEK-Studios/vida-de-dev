extends "res://tests/caso_de_teste.gd"
## Carreira e Produção V1, lote 3: releases, deploy, rollback e sustentação.

const A := preload("res://tests/apoio_entregas.gd")
const D20 := preload("res://tests/apoio_d20.gd")


func _fim() -> void:
	A.flag(false)


func _estado(s: GameState) -> String:
	return str(Releases.atual(s).get("estado", ""))


func test_3a_conclusao_antecipada_disponibiliza_release_sem_encerrar_sprint() -> void:
	var s := A.partida(false)
	igual(_estado(s), "em_desenvolvimento")
	verdadeiro(not A.fazer(s, "preparar")["ok"])
	A.concluir_atividades(s)
	var sprint: Dictionary = s.trabalho["sprint"]
	for c: Dictionary in sprint["tarefas"]:
		verdadeiro(not QuadroSprint.eh_deploy(c), "o card antigo não aparece")
	verdadeiro(A.fazer(s, "preparar")["ok"])
	igual(_estado(s), "em_preparacao")
	igual(str(Releases.estado_entrega(s)["producao"]["versao"]), "v1.0.0")
	verdadeiro(A.fazer(s, "confirmar", {"estrategia": "direto"})["ok"])
	igual(_estado(s), "pronta_para_deploy")
	igual(str(Releases.estado_entrega(s)["producao"]["versao"]), "v1.0.0")
	var r := Releases.atual(s)
	igual(str(r["contrato_id"]), "c1")
	igual(str(r["empresa_id"]), "firma")
	verdadeiro(not (r["tickets"] as Array).is_empty())
	verdadeiro(not (r["escopo"] as Array).is_empty())
	igual(int(s.trabalho["sprint_numero"]), 1)
	igual(QuadroSprint.ESTIMATIVA, {1: "4 h", 2: "1 dia", 3: "2 dias", 5: "3 dias", 8: "4 dias", 13: "5 dias", 21: "1 sprint"})
	_fim()


func test_3a_transicoes_invalidas_sao_recusadas() -> void:
	var s := A.partida()
	for op in ["deploy", "rollback", "confirmar", "investigar", "expandir", "nova_release", "adiar", "sustentacao_iniciar"]:
		verdadeiro(not A.fazer(s, op)["ok"], op)
	var r := Releases.atual(s)
	verdadeiro(not Releases.transicionar(s, r, "publicada"))
	igual(_estado(s), "em_desenvolvimento")
	_fim()


func test_3a_sprint_mantem_calendario_apos_deploy() -> void:
	var s := A.partida()
	verdadeiro(A.publicar(s)["ok"])
	igual(_estado(s), "publicada")
	A.proximo_dia(s)
	igual(int(s.trabalho["sprint_numero"]), 1)
	igual(int(s.trabalho["sprint"]["decorridos"]), 1)
	for i in 3:
		A.proximo_dia(s)
	igual(int(s.trabalho["sprint_numero"]), 1)
	A.proximo_dia(s)
	igual(int(s.trabalho["sprint_numero"]), 2)
	igual(str(Releases.estado_entrega(s)["producao"]["versao"]), "v1.1.0")
	igual(_estado(s), "em_desenvolvimento")
	igual(str(Releases.atual(s)["versao"]), "v1.2.0")
	_fim()


func test_3a_release_nao_publicada_passa_para_proxima_sprint() -> void:
	var s := A.partida()
	var antiga := Releases.atual(s)
	var id := str(antiga["id"])
	var quantidade := (antiga["tickets"] as Array).size()
	for i in 5:
		A.proximo_dia(s)
	igual(int(s.trabalho["sprint_numero"]), 2)
	verdadeiro(bool(Releases.release(s, id)["arquivada"]))
	A.concluir_atividades(s)
	verdadeiro((Releases.atual(s)["tickets"] as Array).size() > quantidade)
	_fim()


func test_3b_estrategias_alteram_riscos_tempo_e_exposicao() -> void:
	var s := A.partida()
	var r := Releases.atual(s)
	var a := Releases.montar_deploy(s)
	var direto := MotorD20.previa(s, a, "direto")
	var canary := MotorD20.previa(s, a, "canary")
	var rolling := MotorD20.previa(s, a, "rolling")
	verdadeiro(int(direto["tempo"]) < int(canary["tempo"]))
	verdadeiro(int(direto["probabilidade"]) != int(canary["probabilidade"]))
	verdadeiro(int(rolling["probabilidade"]) > 0)
	igual(int(Releases.estrategia_info(s, r, "direto")["exposicao"]), 100)
	igual(int(Releases.estrategia_info(s, r, "canary")["exposicao"]), 10)
	igual(int(Releases.estrategia_info(s, r, "adiar")["exposicao"]), 0)
	verdadeiro(not Releases.estrategia_info(s, r, "blue_green")["disponivel"])
	verdadeiro(A.fazer(s, "preparar")["ok"])
	verdadeiro(not A.fazer(s, "confirmar", {"estrategia": "blue_green"})["ok"])
	verdadeiro(A.fazer(s, "adiar")["ok"])
	igual(str(Releases.estado_entrega(s)["producao"]["versao"]), "v1.0.0")
	verdadeiro(not A.fazer(s, "confirmar", {"estrategia": "direto"})["ok"])
	A.proximo_dia(s)
	verdadeiro(A.fazer(s, "confirmar", {"estrategia": "canary"})["ok"])
	verdadeiro(A.fazer(s, "deploy", {}, 15)["ok"])
	igual(int(Releases.estado_entrega(s)["producao"]["exposicao"]), 10)
	_fim()


func test_3b_quatro_resultados_d20() -> void:
	for par in [[1, "falha_critica", "falha_publicacao"], [2, "falha", "falha_publicacao"], [15, "sucesso", "publicada"], [20, "sucesso_critico", "publicada"]]:
		var s := A.partida()
		var r := A.publicar(s, int(par[0]))
		verdadeiro(bool(r["ok"]), str(r))
		igual(str(r.get("tentativa", {}).get("resultado", "")), str(par[1]))
		igual(_estado(s), str(par[2]))
		var prod: Dictionary = Releases.estado_entrega(s)["producao"]
		if str(par[2]) == "falha_publicacao":
			igual(str(prod["versao"]), "v1.0.0")
			igual(str(prod["servico"]), "estavel")
			igual((prod["bugs"] as Array).size(), 0)
		else:
			igual(str(prod["versao"]), "v1.1.0")
			igual(str(prod["versao_anterior"]), "v1.0.0")
			igual(str(prod["estrategia"]), "direto")
	_fim()


func test_3b_sucesso_e_critico_publicam_bugs_conhecidos() -> void:
	for dado in [15, 20]:
		var s := A.partida(true, true)
		verdadeiro(A.fazer(s, "preparar")["ok"])
		verdadeiro(not A.fazer(s, "confirmar", {"estrategia": "direto"})["ok"], "bugs exigem correção ou autorização")
		verdadeiro(A.publicar(s, dado, "direto", true)["ok"])
		var prod: Dictionary = Releases.estado_entrega(s)["producao"]
		igual(Releases.soma_bugs(prod["bugs"]), 2)
		igual(int(Releases.indicadores(s)["bugs_abertos"]), 2)
		igual(int(Releases.indicadores(s)["bugs_corrigidos"]), 0)
	var f := A.partida(true, true)
	verdadeiro(A.publicar(f, 2, "direto", true)["ok"])
	igual(int(Releases.indicadores(f)["bugs_producao"]), 0)
	_fim()


func test_3b_feature_flags_limitam_somente_a_funcionalidade() -> void:
	var s := A.partida(true, true)
	var r := Releases.atual(s)
	var info := Releases.estrategia_info(s, r, "feature_flags")
	var feature := str(info["feature_flag"])
	verdadeiro(A.publicar(s, 15, "feature_flags", true)["ok"])
	for b: Dictionary in Releases.estado_entrega(s)["producao"]["bugs"]:
		igual(int(b["exposicao"]), 25 if str(b["feature"]) == feature else 100)
	_fim()


func test_3b_d20_persiste_e_nao_duplica() -> void:
	var s := A.partida()
	var xp := int(s.progressao.get("xp", 0))
	verdadeiro(A.preparar(s)["ok"])
	var revisao := int(Releases.estado_entrega(s)["revisao"])
	var r := Releases.executar(s, "deploy", {}, revisao, 20)
	verdadeiro(bool(r["ok"]))
	var id := str(r["tentativa"]["id"])
	var carregado := D20.carregar(s)
	igual(MotorD20.tentativa(carregado, id), MotorD20.tentativa(s, id))
	igual(Releases.estado_entrega(carregado), Releases.estado_entrega(s))
	var minuto := carregado.minuto
	verdadeiro(not Releases.executar(carregado, "deploy", {}, revisao, 1)["ok"])
	verdadeiro(not A.fazer(carregado, "deploy", {}, 1)["ok"])
	igual(carregado.minuto, minuto)
	igual(int(carregado.progressao.get("xp", 0)), xp)
	_fim()


func test_3b_nova_tentativa_exige_recuperacao_e_tem_limite() -> void:
	var s := A.partida()
	var xp := int(s.progressao.get("xp", 0))
	verdadeiro(A.publicar(s, 2)["ok"])
	verdadeiro(not A.fazer(s, "deploy", {}, 20)["ok"])
	verdadeiro(not A.fazer(s, "confirmar", {"estrategia": "direto"})["ok"])
	for i in 2:
		verdadeiro(A.fazer(s, "investigar")["ok"])
		verdadeiro(A.publicar(s, 2)["ok"])
	verdadeiro(A.fazer(s, "investigar")["ok"])
	verdadeiro(not A.fazer(s, "confirmar", {"estrategia": "direto"})["ok"], "limite diário")
	var tentativas: Array = Releases.atual(s)["tentativas"]
	igual(tentativas.size(), 3)
	var ids := {}
	for t: Dictionary in tentativas:
		ids[str(t["id"])] = true
	igual(ids.size(), 3)
	igual(int(s.progressao.get("xp", 0)), xp)
	A.proximo_dia(s)
	verdadeiro(A.publicar(s, 15)["ok"])
	igual(int(s.progressao.get("xp", 0)), xp)
	_fim()


func test_3b_rollback_restaura_producao_e_preserva_historico() -> void:
	var s := A.partida(true, true)
	verdadeiro(A.publicar(s, 15, "canary", true)["ok"])
	var e := Releases.estado_entrega(s)
	var primeira := Releases.atual(s)
	var id1 := str(primeira["id"])
	A.corrigir_bugs(s)
	verdadeiro(A.fazer(s, "nova_release")["ok"])
	verdadeiro(A.publicar(s, 15)["ok"])
	igual(Releases.soma_bugs(e["producao"]["bugs"]), 0)
	var segunda := Releases.atual(s)
	var xp := int(s.progressao.get("xp", 0))
	var tarefas := JSON.stringify(s.trabalho["sprint"]["tarefas"])
	verdadeiro(A.fazer(s, "rollback", {}, 15)["ok"])
	igual(str(segunda["estado"]), "rollback_concluido")
	igual(str(e["producao"]["release_id"]), id1)
	igual(Releases.soma_bugs(e["producao"]["bugs"]), 2)
	igual(int(e["producao"]["bugs"][0]["exposicao"]), 10)
	igual(JSON.stringify(s.trabalho["sprint"]["tarefas"]), tarefas)
	igual(int(s.progressao.get("xp", 0)), xp)
	igual((e["historico_producao"] as Array).size(), 3)
	igual((segunda["tentativas"] as Array).size(), 2)
	verdadeiro(not (e["correcao"] as Dictionary).is_empty())
	verdadeiro(not A.fazer(s, "nova_release")["ok"])
	verdadeiro(A.fazer(s, "corrigir")["ok"])
	verdadeiro(A.fazer(s, "nova_release")["ok"])
	verdadeiro(A.publicar(s, 15)["ok"])
	igual(int(s.progressao.get("xp", 0)), xp)
	_fim()


func test_3b_rollback_bloqueado_ou_malsucedido() -> void:
	var s := A.partida(true, true, "legado_irreversivel")
	verdadeiro(A.publicar(s, 20, "direto", true)["ok"])
	verdadeiro(not Releases.contexto_rollback(s)["possivel"])
	verdadeiro(not A.fazer(s, "rollback", {}, 20)["ok"])
	igual(str(Releases.estado_entrega(s)["producao"]["versao"]), "v1.1.0")
	# Roll-forward: corrigir o bug e publicar uma versão corretiva.
	A.corrigir_bugs(s)
	verdadeiro(A.fazer(s, "nova_release")["ok"])
	verdadeiro(A.publicar(s, 20)["ok"])
	igual(int(Releases.indicadores(s)["bugs_producao"]), 0)

	var f := A.partida(true, true)
	verdadeiro(A.publicar(f, 15, "direto", true)["ok"])
	verdadeiro(A.fazer(f, "rollback", {}, 1)["ok"])
	var e := Releases.estado_entrega(f)
	igual(str(e["producao"]["versao"]), "v1.1.0")
	igual(str(e["producao"]["servico"]), "degradado")
	verdadeiro(not A.fazer(f, "rollback", {}, 20)["ok"])
	verdadeiro(A.fazer(f, "investigar")["ok"])
	verdadeiro(A.fazer(f, "rollback", {}, 20)["ok"])
	igual(str(e["producao"]["versao"]), "v1.0.0")
	igual(int(Releases.indicadores(f)["bugs_abertos"]), 2, "rollback não corrige bugs")
	_fim()


func test_3c_sustentacao_respeita_limites_e_nao_da_xp() -> void:
	var s := A.partida(false)
	verdadeiro(not A.fazer(s, "atividade", {"atividade": "documentacao"})["ok"])
	A.concluir_atividades(s)
	var xp := int(s.progressao.get("xp", 0))
	verdadeiro(not A.fazer(s, "atividade", {"atividade": "monitoramento"})["ok"])
	verdadeiro(not A.fazer(s, "atividade", {"atividade": "correcao_bugs"})["ok"])
	verdadeiro(A.fazer(s, "atividade", {"atividade": "documentacao"})["ok"])
	verdadeiro(not A.fazer(s, "atividade", {"atividade": "documentacao"})["ok"])
	verdadeiro(A.fazer(s, "atividade", {"atividade": "refatoracao"})["ok"])
	verdadeiro(A.fazer(s, "atividade", {"atividade": "revisao_testes"})["ok"])
	verdadeiro(A.fazer(s, "atividade", {"atividade": "ajuda_colegas"})["ok"])
	verdadeiro(not A.fazer(s, "atividade", {"atividade": "refinamento_backlog"})["ok"])
	var c := D20.carregar(s)
	verdadeiro(not A.fazer(c, "atividade", {"atividade": "refinamento_backlog"})["ok"])
	igual(int(s.progressao.get("xp", 0)), xp)
	_fim()


func test_3c_correcao_de_bugs_usa_desafio_existente() -> void:
	var s := A.partida(true, true)
	var r := A.fazer(s, "atividade", {"atividade": "correcao_bugs"})
	verdadeiro(bool(r["ok"]), str(r))
	igual(str(s.trabalho["jornada"]["fase"]), "desafio")
	var indice := int(s.trabalho["jornada"]["desafio"]["tarefa"])
	igual(str(s.trabalho["sprint"]["tarefas"][indice]["tipo"]), "bug")
	_fim()


func test_daily_interrompe_deploy_e_retoma_sem_nova_rolagem() -> void:
	var s := A.partida()
	A.proximo_dia(s)
	# Prepara a release no dia seguinte, antes da daily.
	s.trabalho["jornada"]["agenda_daily"] = {"hora": 585, "limite": 615, "proxima": 585, "status": "agendada", "alerta": false, "chamadas": 0, "adiamentos": 0}
	s.trabalho["jornada"]["daily"] = false
	s.minuto = 565
	verdadeiro(A.preparar(s)["ok"])
	igual(s.minuto, 575)
	var r := A.fazer(s, "deploy", {}, 15)
	verdadeiro(bool(r["ok"]), str(r))
	igual(s.minuto, 585)
	igual(_estado(s), "deploy_em_andamento")
	igual(str(s.trabalho["jornada"]["agenda_daily"]["status"]), "convocada")
	var id := str(r["tentativa"]["id"])
	var c := D20.carregar(s)
	igual(_estado(c), "deploy_em_andamento")
	verdadeiro(not A.fazer(c, "deploy", {}, 1)["ok"])
	Trabalho.agir(c, "entrar_daily")
	Trabalho.agir(c, "daily", 0)
	Trabalho.atualizar(c)
	igual(_estado(c), "publicada")
	igual(c.minuto, 575 + 15 + 15)
	igual((Releases.atual(c)["tentativas"] as Array).size(), 1)
	igual(int(MotorD20.tentativa(c, id)["dado"]), 15)
	_fim()


func test_tempo_respeita_fim_do_expediente() -> void:
	var s := A.partida()
	verdadeiro(A.preparar(s)["ok"])
	s.minuto = int(Trabalho.horario(s)["fim"]) - 10
	verdadeiro(not A.fazer(s, "deploy", {}, 15)["ok"])
	igual(_estado(s), "pronta_para_deploy")
	_fim()


func test_save_existente_e_flag_desligada() -> void:
	A.flag(false)
	var s := D20.partida()
	var tarefas: Array = s.trabalho["sprint"]["tarefas"]
	for i in tarefas.size():
		QuadroSprint.aplicar_resultado(s, i, "correta")
	Trabalho.preparar(s)
	verdadeiro(not s.trabalho.has("entregas"))
	var ultimo: Dictionary = s.trabalho["sprint"]["tarefas"].back()
	verdadeiro(QuadroSprint.eh_deploy(ultimo))
	verdadeiro(not Releases.executar(s, "preparar")["ok"])
	var antigo := D20.carregar(s)
	var xp := int(antigo.progressao.get("xp", 0))
	A.flag(true)
	Trabalho.preparar(antigo)
	igual(_estado(antigo), "em_desenvolvimento")
	igual(int(antigo.progressao.get("xp", 0)), xp)
	igual(int(antigo.to_dict()["schema_version"]), 17)
	verdadeiro(A.fazer(antigo, "preparar")["ok"])
	var guardado := JSON.stringify(Releases.estado_entrega(antigo))
	A.flag(false)
	Trabalho.preparar(antigo)
	igual(JSON.stringify(Releases.estado_entrega(antigo)), guardado)
	verdadeiro(not Releases.executar(antigo, "confirmar", {"estrategia": "direto"})["ok"])
	_fim()


func test_troca_de_contrato_preserva_historico_anterior() -> void:
	var s := A.partida()
	verdadeiro(A.publicar(s)["ok"])
	s.emprego = s.emprego.duplicate(true)
	s.emprego["candidatura"] = "c2"
	s.emprego["empresa_id"] = "outra"
	Trabalho.preparar(s)
	igual(str(Releases.atual(s)["contrato_id"]), "c2")
	igual(str(Releases.estado_entrega(s)["producao"]["versao"]), "v1.0.0")
	var anteriores: Array = s.trabalho.get("entregas_anteriores", [])
	igual(anteriores.size(), 1)
	igual(str(anteriores[0]["producao"]["versao"]), "v1.1.0")
	_fim()
