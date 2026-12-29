extends "res://tests/caso_de_teste.gd"
## ADR 0039: ciclo contínuo do expediente, refinamento e energia.

const C := preload("res://tests/apoio_continuidade.gd")
const A := preload("res://tests/apoio_entregas.gd")
const E := preload("res://tests/apoio_eventos.gd")


func test_flag_desligada_por_padrao() -> void:
	var bruto: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/carreira/d20_v1.json"))
	igual(bool(bruto["feature_flags"]["continuidade_v1"]), false)
	var antes := C.ligar()
	C.flag("continuidade_v1", false)
	var s := C.partida()
	igual(C.tipo(s), "")
	verdadeiro(not s.trabalho.has("continuidade"))
	igual(Releases._energia("deploy"), int(Releases.dados()["energia"]["deploy"]))
	igual(int(DevLabRegras.custo(1)["energia"]), 3)
	C.restaurar(antes)


func test_flag_desligada_mantem_custo_antigo() -> void:
	var antes := C.ligar()
	C.flag("continuidade_v1", false)
	var s := C.partida(false)
	var card := C.tarefa(s, 1)
	var esperado := Balanceamento.energia_trabalho(Balanceamento.chave_trabalho(int(card["pontos"]), false), 0)
	C.executar(s, 1)
	igual(s.energia, 100 - esperado)
	s.energia = 9
	Trabalho.agir(s, "tarefa", 0)
	igual(C.fase(s), "quadro", "bloqueio antigo abaixo de 10")
	C.restaurar(antes)


func test_quadro_com_trabalho_nao_mostra_acao() -> void:
	var antes := C.ligar()
	var s := C.partida(false)
	igual(C.tipo(s), "")
	C.restaurar(antes)


func test_quadro_zerado_antes_do_deploy() -> void:
	var antes := C.ligar()
	var s := C.partida()
	var a := ContinuidadeExpediente.acao_contextual(s)
	igual(str(a["tipo"]), "preparar_deploy")
	igual(str(a["rotulo"]), "Preparar deploy")
	verdadeiro(ContinuidadeExpediente.refinamento_disponivel(s).is_empty())
	C.restaurar(antes)


func test_quadro_zerado_depois_do_deploy() -> void:
	var antes := C.ligar()
	var s := C.partida()
	verdadeiro(bool(C.publicar(s)["ok"]))
	igual(str(Releases.atual(s)["estado"]), "publicada")
	var a := ContinuidadeExpediente.acao_contextual(s)
	igual(str(a["tipo"]), "iniciar_refinamento")
	igual(int(a["custo"]), 6)
	igual(str(a["motivo"]), "")
	C.restaurar(antes)


func test_deploy_malsucedido_leva_a_recuperacao() -> void:
	var antes := C.ligar()
	var s := C.partida()
	verdadeiro(bool(C.publicar(s, 1)["ok"]))
	igual(str(Releases.atual(s)["estado"]), "falha_publicacao")
	igual(s.energia, 100 - 10, "preparação e publicação")
	igual(C.tipo(s), "continuar_recuperacao")
	verdadeiro(bool(A.fazer(s, "investigar")["ok"]))
	igual(C.tipo(s), "preparar_deploy")
	C.restaurar(antes)


func test_rollback_leva_a_recuperacao() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	s.energia = 100
	verdadeiro(bool(A.fazer(s, "rollback", {}, 20)["ok"]))
	igual(str(Releases.atual(s)["estado"]), "rollback_concluido")
	igual(C.tipo(s), "continuar_recuperacao")
	C.restaurar(antes)


func test_refinamento_gera_atividades() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	var fim := int(s.trabalho["sprint"]["fim_dia"])
	var numero := int(s.trabalho["sprint_numero"])
	var xp := int(s.progressao["xp"])
	var p := ContinuidadeExpediente.proposta(s)
	verdadeiro(QuadroSprint.FIBONACCI.has(int(p["pontos"])))
	verdadeiro(ContinuidadeExpediente.abertura(s, p).begins_with("Parabéns pelo deploy!"))
	var minuto := s.minuto
	var r := C.refinar(s)
	verdadeiro(bool(r["ok"]), str(r))
	var reg: Dictionary = r["resultado"]
	igual(s.energia, 94)
	igual(s.minuto, minuto + 30)
	igual(int(s.progressao["xp"]), xp, "refinar não dá XP")
	verdadeiro(not (reg["quadro"] as Array).is_empty())
	var soma := 0
	for x: Dictionary in reg["quadro"]:
		soma += int(x["pontos"])
		var card := EventosDinamicos._card(s, str(x["codigo"]))
		verdadeiro(not card.is_empty())
		verdadeiro(QuadroSprint.FIBONACCI.has(int(card["pontos"])))
		verdadeiro(not str(card["categoria"]).is_empty())
	verdadeiro(soma <= int(p["capacidade"]["pontos"]))
	verdadeiro((reg["quadro"] as Array).size() <= int(p["capacidade"]["blocos"]))
	igual(int(s.trabalho["sprint_numero"]), numero)
	igual(int(s.trabalho["sprint"]["fim_dia"]), fim)
	igual(str(Releases.atual(s)["estado"]), "em_desenvolvimento")
	igual(C.tipo(s), "")
	C.restaurar(antes)


func test_alternativas_mudam_escopo_e_estimativa() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	var p := ContinuidadeExpediente.proposta(s)
	var pv := ContinuidadeExpediente.previa_social(s, "negociar", p)
	var sucesso := 0
	var falha := 0
	for f in range(2, 20):
		var res := str(MotorD20.calcular_social(pv, f)["resultado"])
		if res == "sucesso" and sucesso == 0:
			sucesso = f
		if res == "falha" and falha == 0:
			falha = f
	verdadeiro(sucesso > 0 and falha > 0)
	var t := C.carregar(s)
	var bom: Dictionary = C.refinar(s, "negociar", sucesso)["resultado"]
	igual(str(bom["resultado"]), "sucesso")
	verdadeiro(int(bom["pontos"]) < int(bom["pontos_propostos"]))
	igual(str(bom["secundaria"]), "")
	var ruim: Dictionary = C.refinar(t, "negociar", falha)["resultado"]
	igual(str(ruim["resultado"]), "falha")
	igual(int(ruim["pontos"]), int(ruim["pontos_propostos"]))
	verdadeiro(not str(ruim["secundaria"]).is_empty())
	igual(t.energia, 94, "falha também consome")
	C.restaurar(antes)


func test_contexto_favorece_a_abordagem() -> void:
	var antes := C.ligar()
	var s := C.partida()
	var p := ContinuidadeExpediente.proposta(s)
	p["categoria"] = "seguranca"
	var bom := ContinuidadeExpediente.previa_social(s, "estimativa", p)
	var neutro := ContinuidadeExpediente.previa_social(s, "questionar", p)
	igual(int(bom["bonus_contexto"]), int(neutro["bonus_contexto"]) + 2)
	C.restaurar(antes)


func test_refinamento_com_rpg_social_ligado_e_desligado() -> void:
	var antes := C.ligar()
	for ligado in [false, true]:
		C.flag("rpg_social_v1", ligado)
		var s := C.partida()
		C.publicar(s)
		var r := C.refinar(s, "questionar", 15)
		verdadeiro(bool(r["ok"]), str(r))
		verdadeiro(not (r["resultado"]["rolagem"] as Dictionary).is_empty())
	C.restaurar(antes)


func test_contexto_de_stack_e_senioridade() -> void:
	var antes := C.ligar()
	for area in ["front", "back", "mobile", "devops", "dados"]:
		var s := C.partida(true, area)
		var p := ContinuidadeExpediente.proposta(s)
		verdadeiro((EnergiaAtividade.dados()["alvos"][area] as Array).has(str(p["alvo"])), area)
	var j := C.partida()
	j.emprego["nivel"] = "junior"
	var pj := ContinuidadeExpediente.proposta(j)
	verdadeiro(int(pj["pontos"]) <= 8)
	verdadeiro(not ContinuidadeExpediente._categorias(j).has("arquitetura"))
	j.emprego["nivel"] = "senior"
	verdadeiro(ContinuidadeExpediente._categorias(j).has("arquitetura"))
	j.emprego["nivel"] = "arquiteto"
	verdadeiro((EnergiaAtividade.dados()["alvos_cargo"]["arquiteto"] as Array).has(str(ContinuidadeExpediente.proposta(j)["alvo"])))
	C.restaurar(antes)


func test_dependencia_entre_tickets() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	C.refinar(s)
	var dependente: Dictionary = {}
	for c: Dictionary in s.trabalho["sprint"]["tarefas"]:
		if c.has("depende"):
			dependente = c
			break
	verdadeiro(not dependente.is_empty())
	if not dependente.is_empty():
		verdadeiro(ContinuidadeExpediente.motivo_card(s, dependente).begins_with("Depende de"))
		Trabalho.agir(s, "tarefa", int(dependente["id"]))
		igual(C.fase(s), "quadro")
		EventosDinamicos._card(s, str(dependente["depende"]))["etapa"] = "concluida"
		igual(ContinuidadeExpediente.motivo_card(s, dependente), "")
	C.restaurar(antes)


func test_ciclos_sem_limite_fixo() -> void:
	var antes := C.ligar()
	var s := C.partida()
	var numero := int(s.trabalho["sprint_numero"])
	var versoes: Array = []
	for n in 5:
		s.minuto = 660
		verdadeiro(bool(C.publicar(s)["ok"]), "deploy %d" % n)
		var v := str(Releases.atual(s)["versao"])
		verdadeiro(not versoes.has(v), "versão única " + v)
		versoes.append(v)
		igual(C.tipo(s), "iniciar_refinamento")
		var r := C.refinar(s)
		verdadeiro(bool(r["ok"]), str(r))
		igual(ContinuidadeExpediente.ciclo(s), n + 2)
		var nova := Releases.atual(s)
		verdadeiro((nova["tickets"] as Array).is_empty(), "release nova sem tickets antigos")
		A.concluir_atividades(s)
		igual(C.tipo(s), "preparar_deploy")
	s.minuto = 660
	C.publicar(s)
	igual(C.tipo(s), "iniciar_refinamento", "sem limite fixo de refinamentos")
	igual(int(s.trabalho["sprint_numero"]), numero)
	igual((Releases.estado_entrega(s)["ordem"] as Array).size(), 6)
	C.restaurar(antes)


func test_sprint_concluida_cedo_nao_encerra() -> void:
	var antes := C.ligar()
	var s := C.partida()
	var numero := int(s.trabalho["sprint_numero"])
	var fim := int(s.trabalho["sprint"]["fim_dia"])
	igual(int(s.trabalho["sprint"]["dias"]), 5)
	C.publicar(s)
	C.refinar(s)
	Trabalho.agir(s, "cumprir")
	igual(int(s.trabalho["sprint_numero"]), numero)
	igual(int(s.trabalho["sprint"]["fim_dia"]), fim)
	C.restaurar(antes)


func test_sem_capacidade_vai_para_o_backlog() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	A.posicionar_sprint(s, 4)
	s.minuto = int(Trabalho.horario(s)["fim"]) - 40
	igual(int(ContinuidadeExpediente.capacidade_restante(s)["pontos"]), 0)
	var p := ContinuidadeExpediente.proposta(s)
	verdadeiro(ContinuidadeExpediente.aparte(s, p).contains("backlog"))
	var reg: Dictionary = C.refinar(s)["resultado"]
	verdadeiro((reg["quadro"] as Array).is_empty())
	verdadeiro(not (reg["backlog"] as Array).is_empty())
	igual(ContinuidadeExpediente.backlog(s).size(), (reg["backlog"] as Array).size(), "nenhum ticket descartado")
	var a := ContinuidadeExpediente.acao_contextual(s)
	igual(str(a["tipo"]), "aguardar")
	verdadeiro(str(a["descricao"]).contains("Próximo objetivo"))
	verdadeiro(str(a["descricao"]).contains(str(reg["backlog"][0]["codigo"])))
	C.restaurar(antes)


func test_backlog_acima_de_13_pontos_e_preservado() -> void:
	var antes := C.ligar()
	var s := C.partida()
	s.candidaturas[0]["nivel"] = "senior"
	C.publicar(s)
	A.posicionar_sprint(s, 4)
	s.minuto = int(Trabalho.horario(s)["fim"]) - 40
	var p := ContinuidadeExpediente.proposta(s)
	var esperado := (QuadroSprint.DIVISOES[int(p["pontos"])] as Array).size() + (QuadroSprint.DIVISOES[int(p["pontos2"])] as Array).size()
	var reg: Dictionary = C.refinar(s)["resultado"]
	igual((reg["backlog"] as Array).size(), esperado)
	verdadeiro(ContinuidadeExpediente.pontos_backlog(s) > 13, "backlog passa de 13 pontos")
	var codigos: Array = []
	for item: Dictionary in ContinuidadeExpediente.backlog(s):
		codigos.append(str(item["card"]["codigo"]))
	Trabalho._encerrar_sprint_v2(s, int(s.trabalho["sprint"]["fim_dia"]) + 1)
	var guardados: Array = []
	for item: Dictionary in ContinuidadeExpediente.backlog(s):
		guardados.append(str(item["card"]["codigo"]))
	for codigo in codigos:
		verdadeiro(guardados.has(codigo) or not EventosDinamicos._card(s, codigo).is_empty(), "preservado " + str(codigo))
	C.restaurar(antes)


func test_ciclo_valido_exige_trabalho_concluido() -> void:
	var antes := C.ligar()
	var s := C.partida(false)
	var tarefas: Array = s.trabalho["sprint"]["tarefas"]
	tarefas.clear()
	Releases.sincronizar(s)
	verdadeiro(not ContinuidadeExpediente.ciclo_valido(s))
	igual(C.tipo(s), "aguardar")
	verdadeiro(not bool(C.refinar(s)["ok"]))
	var t := C.partida()
	C.publicar(t)
	verdadeiro(bool(C.refinar(t)["ok"]))
	verdadeiro(not ContinuidadeExpediente.ciclo_valido(t), "novo ciclo sem entrega")
	var lista: Array = t.trabalho["sprint"]["tarefas"]
	for i in range(lista.size() - 1, -1, -1):
		if (lista[i] as Dictionary).has("ciclo"):
			lista.remove_at(i)
	igual(C.tipo(t), "aguardar", "sem entrega nova não há refinamento")
	C.restaurar(antes)


func test_backlog_existente_entra_antes_de_trabalho_novo() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	var d := ContinuidadeExpediente.garantir(s)
	(d["backlog"] as Array).append_array(ContinuidadeExpediente._gerar(s, d, "testes", "a API", 1))
	var codigo := str(d["backlog"][0]["card"]["codigo"])
	var reg: Dictionary = C.refinar(s)["resultado"]
	igual(int(reg["retomados"]), 1)
	igual(str(reg["quadro"][0]["codigo"]), codigo)
	verdadeiro(not EventosDinamicos._card(s, codigo).is_empty())
	C.restaurar(antes)


func test_backlog_transportado_para_a_proxima_sprint() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	var reg: Dictionary = C.refinar(s)["resultado"]
	var d := ContinuidadeExpediente.estado(s)
	if (d["backlog"] as Array).is_empty():
		(d["backlog"] as Array).append_array(ContinuidadeExpediente._gerar(s, d, "testes", "a API", 2))
	var codigo := str(d["backlog"][0]["card"]["codigo"])
	var confianca := int(s.trabalho["confianca"])
	var numero := int(s.trabalho["sprint_numero"])
	var concluidos := 0
	for c: Dictionary in s.trabalho["sprint"]["tarefas"]:
		if str(c["etapa"]) == "concluida":
			concluidos += 1
	# Conclui o ciclo para liberar espaço ao backlog na próxima sprint.
	A.concluir_atividades(s)
	concluidos += (reg["quadro"] as Array).size()
	Trabalho._encerrar_sprint_v2(s, int(s.trabalho["sprint"]["fim_dia"]) + 1)
	igual(int(s.trabalho["sprint_numero"]), numero + 1)
	igual(int(s.trabalho["confianca"]), mini(100, confianca + 8))
	verdadeiro(not EventosDinamicos._card(s, codigo).is_empty(), "backlog entrou na sprint seguinte")
	igual((d["historico"] as Array).size(), concluidos)
	igual(ContinuidadeExpediente.ciclo(s), 1)
	C.restaurar(antes)


func test_tickets_refinados_nao_derrubam_a_meta() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	C.refinar(s)
	verdadeiro(not QuadroSprint.meta_cumprida(s.trabalho["sprint"]))
	verdadeiro(ContinuidadeExpediente.meta_original(s.trabalho["sprint"]))
	var confianca := int(s.trabalho["confianca"])
	Trabalho._encerrar_sprint_v2(s, int(s.trabalho["sprint"]["fim_dia"]) + 1)
	igual(int(s.trabalho["confianca"]), mini(100, confianca + 8))
	for c: Dictionary in s.trabalho["sprint"]["tarefas"]:
		verdadeiro(not c.has("ciclo"))
	C.restaurar(antes)


func test_impedimento_oferece_refinar_para_o_backlog() -> void:
	var antes := C.ligar()
	var s := C.partida()
	A.fazer(s, "preparar")
	verdadeiro(bool(A.fazer(s, "adiar")["ok"]))
	var a := ContinuidadeExpediente.acao_contextual(s)
	igual(str(a["tipo"]), "preparar_deploy")
	verdadeiro(a.has("alternativa"))
	var reg: Dictionary = C.refinar(s)["resultado"]
	verdadeiro((reg["quadro"] as Array).is_empty())
	verdadeiro(not (reg["backlog"] as Array).is_empty())
	verdadeiro(not ContinuidadeExpediente.acao_contextual(s).has("alternativa"))
	C.restaurar(antes)


func test_sem_release_elegivel() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	Releases.abrir_ciclo(s, 2)
	var a := ContinuidadeExpediente.acao_contextual(s)
	igual(str(a["tipo"]), "iniciar_refinamento")
	igual(str(a["descricao"]), ContinuidadeExpediente.texto("desc_sem_release"))
	var id := str(Releases.atual(s)["id"])
	verdadeiro(bool(C.refinar(s)["ok"]))
	igual(str(Releases.atual(s)["id"]), id, "reaproveita a release vazia")
	C.restaurar(antes)


func test_bug_orfao_volta_ao_quadro() -> void:
	var antes := C.ligar()
	var s := C.partida()
	var e := Releases.estado_entrega(s)
	e["bugs"]["B-9.01"] = {"codigo": "B-9.01", "quantidade": 2, "feature": "F-x", "titulo": "Bug", "corrigido": false, "publicado": false, "correcao_publicada": false}
	Trabalho.preparar(s)
	var card := EventosDinamicos._card(s, "B-9.01")
	verdadeiro(not card.is_empty())
	igual(str(card.get("etapa", "")), "a_fazer")
	C.restaurar(antes)


func test_ticket_solto_abre_nova_release() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	var d := ContinuidadeExpediente.garantir(s)
	EventosDinamicos._inserir(s, ContinuidadeExpediente._gerar(s, d, "melhoria", "a API", 1)[0])
	A.concluir_atividades(s)
	var a := ContinuidadeExpediente.acao_contextual(s)
	verdadeiro(bool(a.get("abrir_ciclo", false)))
	verdadeiro(bool(A.fazer(s, "ciclo")["ok"]))
	igual((Releases.atual(s)["tickets"] as Array).size(), 1)
	C.restaurar(antes)


func test_incidente_ativo() -> void:
	var antes := C.ligar()
	var s := E.incidente()
	var ev := E.criar(s, "incidente")
	A.corrigir_bugs(s)
	verdadeiro(not ev.is_empty())
	if not ev.is_empty():
		var a := ContinuidadeExpediente.acao_contextual(s)
		igual(str(a.get("tipo", "")), "investigar_incidente")
		igual(str(a.get("evento", "")), str(ev["id"]))
	C.restaurar(antes)


func test_fim_de_expediente_explica_e_nao_trava() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	s.minuto = int(Trabalho.horario(s)["fim"]) - 10
	var a := ContinuidadeExpediente.acao_contextual(s)
	verdadeiro(not str(a["motivo"]).is_empty())
	verdadeiro(not Trabalho.agir(s, "cumprir").is_empty())
	C.restaurar(antes)


func test_agenda_registra_refinamento() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	var id := ContinuidadeExpediente.id_refinamento(s)
	var achou := ""
	for ev in AgendaCalendario.eventos(s, s.dia):
		if str(ev["id"]) == id:
			achou = str(ev["status"])
	igual(achou, "disponivel")
	C.refinar(s)
	achou = ""
	for ev in AgendaCalendario.eventos(s, s.dia):
		if str(ev["id"]) == id:
			achou = str(ev["status"])
	igual(achou, "concluido")
	C.restaurar(antes)


func test_persistencia_sem_duplicar() -> void:
	var antes := C.ligar()
	var s := C.partida()
	C.publicar(s)
	var id := ContinuidadeExpediente.id_refinamento(s)
	C.refinar(s, "questionar", 12)
	var t := C.carregar(s)
	Trabalho.preparar(t)
	igual(t.energia, s.energia)
	igual((t.trabalho["sprint"]["tarefas"] as Array).size(), (s.trabalho["sprint"]["tarefas"] as Array).size())
	igual(str(Releases.atual(t)["versao"]), str(Releases.atual(s)["versao"]))
	igual(ContinuidadeExpediente.ciclo(t), 2)
	var r := ContinuidadeExpediente.refinar(t, id, "aceitar")
	verdadeiro(bool(r["repetida"]))
	igual(t.energia, s.energia)
	igual((t.trabalho["sprint"]["tarefas"] as Array).size(), (s.trabalho["sprint"]["tarefas"] as Array).size())
	igual(ContinuidadeExpediente.refinamentos_da_sprint(t).size(), 1)
	C.restaurar(antes)
