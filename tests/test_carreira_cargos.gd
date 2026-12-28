extends "res://tests/caso_de_teste.gd"
## Novos cargos atrás de feature flags e demonstração de alcance pela progressão real.

const NOVOS := ["estagiario", "especialista", "tech_lead", "arquiteto", "principal_engineer", "engineering_manager", "cto"]


func _partida(origem := "autodidata") -> GameState:
	return Simulation.nova_partida({"origem": origem, "semente": 42, "regiao_grupo": "brasil", "regiao_lugar": "Paraíba"})


func _flag(id: String, ativo: bool) -> void:
	CatalogoCargos.dados()["feature_flags"]["cargo_" + id] = ativo


func _ponto(s: GameState, id: String) -> bool:
	for pool in [Progressao.POOL_TECNICOS, Progressao.POOL_LIVRES]:
		if Progressao.pode_atribuir(s, id, str(pool)):
			return Progressao.atribuir(s, id, str(pool), Progressao.proxima_operacao(s))
	return false


## Gasta pontos na ordem real: livres iniciais, depois técnicos e livres de cada nível.
func _alcancar(s: GameState, req: Dictionary) -> bool:
	for h in Progressao.HARD:
		while Progressao.valor(s, str(h)) < int(req[h]):
			if _ponto(s, str(h)):
				continue
			if Progressao.gate_pendente(s) and not Progressao.comecar_carreira(s):
				return false
			var n := Progressao.level(s)
			if n >= Progressao.MAX_LEVEL:
				return false
			var r := Progressao.conceder_xp(s, Progressao.xp_limiar(n + 1) - int(s.progressao["xp"]), "alcance-%d" % n)
			if not bool(r["ok"]):
				return false
	while Progressao.gate_pendente(s) and Progressao.saldo(s, Progressao.POOL_LIVRES) > 0:
		if not Progressao.atribuir(s, "carisma", Progressao.POOL_LIVRES, Progressao.proxima_operacao(s)):
			return false
	Progressao.comecar_carreira(s)
	return true


func test_toda_matriz_e_alcancada_com_pontos_reais() -> void:
	var d := CatalogoCargos.dados()
	var combinacoes := 0
	for origem in Progressao.ORIGENS:
		for cargo in d["cargos"]:
			for esp in d["especialidades"]:
				var s := _partida(str(origem))
				var req := CatalogoCargos.requisitos(str(cargo), str(esp))
				var contexto := "%s/%s/%s" % [origem, cargo, esp]
				verdadeiro(_alcancar(s, req), contexto)
				var v := {"id": "matriz", "nivel": str(cargo), "stack": str(esp), "cargo": ""}
				verdadeiro(bool(Carreira.avaliar(s, v)["atende_requisitos"]), contexto)
				igual(Progressao.level(s), Carreira.nivel_minimo(str(origem), req), contexto)
				combinacoes += 1
	igual(combinacoes, 3 * 10 * 9)


func test_flags_desligadas_mantem_novos_cargos_fora_do_feed() -> void:
	var s := _partida()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for id in NOVOS:
		verdadeiro(CatalogoCargos.tem_experiencia(str(id)), str(id))
		verdadeiro(not CatalogoCargos.disponivel(str(id)), str(id))
		var v := GeradorVagas.gerar(s, rng, str(id))
		verdadeiro(not CatalogoCargos.eh_novo(str(v["nivel"])), "geração recusada " + str(id))
		v["nivel"] = str(id)
		v["id"] = "bloqueada_" + str(id)
		s.vagas.append(v)
		for h in Progressao.HARD:
			s.progressao["atributos"][h] = 100
		verdadeiro(ProcessoSeletivo.candidatar(s, v).is_empty(), str(id))
		igual(str(Linkadao.estado(s, str(v["id"]))["acao"]), "", str(id))
	var inicio := _partida()
	for v in inicio.vagas:
		verdadeiro(not CatalogoCargos.eh_novo(str(v["nivel"])))


func test_flag_libera_somente_o_cargo_escolhido() -> void:
	_flag("arquiteto", true)
	var s := _partida()
	var encontrados := 0
	for v in s.vagas:
		if CatalogoCargos.eh_novo(str(v["nivel"])):
			igual(str(v["nivel"]), "arquiteto")
			encontrados += 1
	igual(encontrados, 1)
	for dia in 12:
		s.dia += 1
		GeradorVagas.novo_dia(s)
	for v in s.vagas:
		if CatalogoCargos.eh_novo(str(v["nivel"])):
			igual(str(v["nivel"]), "arquiteto")
	verdadeiro(s.vagas.size() <= GeradorVagas.MAXIMO_ABERTAS)
	_flag("arquiteto", false)


func test_flag_nao_libera_cargo_sem_conteudo() -> void:
	var n := CatalogoCargos.conteudo("cto")
	var trabalho: Array = n["trabalho"]
	n["trabalho"] = []
	_flag("cto", true)
	verdadeiro(not CatalogoCargos.disponivel("cto"))
	var s := _partida()
	for v in s.vagas:
		verdadeiro(str(v["nivel"]) != "cto")
	n["trabalho"] = trabalho
	_flag("cto", false)


func test_novos_cargos_percorrem_candidatura_contrato_e_trabalho() -> void:
	var perguntas_vistas := {}
	var trabalho_visto := {}
	for id in NOVOS:
		var cargo := str(id)
		_flag(cargo, true)
		var s := _partida()
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var v := GeradorVagas.gerar(s, rng, cargo)
		igual(str(v["nivel"]), cargo)
		v["contrato"] = "CLT remoto"
		v["pagamento"] = "clt"
		v["ghosting"] = 0.0
		s.vagas.append(v)
		var definicao := CatalogoCargos.cargo(cargo)
		var esp := CatalogoCargos.especialidade_da_vaga(v)
		verdadeiro(_alcancar(s, CatalogoCargos.requisitos(cargo, esp)), cargo)
		var faixa: Array = definicao["salario"]
		var fator := float(GeradorVagas.TIPOS[str(v["tipo"])]["salario"])
		verdadeiro(float(v["salario"]) >= float(faixa[0]) * fator - 0.011, cargo)
		verdadeiro(float(v["salario"]) <= float(faixa[1]) * fator + 0.011, cargo)
		verdadeiro(not (definicao["evolucao"] as Array).is_empty(), cargo)

		verdadeiro(ProcessoSeletivo.candidatar(s, v, rng).has("candidatura_enviada"), cargo)
		var c := ProcessoSeletivo.situacao(s, str(v["id"]))
		if c.is_empty():
			_flag(cargo, false)
			continue
		# Desligar a flag não interrompe uma candidatura já enviada.
		_flag(cargo, false)
		c["etapa"] = "teste"
		var teste := ProcessoSeletivo.montar_teste(s, c, BancoPerguntas.todas(), rng)
		var total := ProcessoSeletivo.quantidade_perguntas(cargo)
		igual((teste["perguntas"] as Array).size(), total, cargo)
		for p in teste["perguntas"]:
			verdadeiro(str(p["id"]).begins_with("carreira_" + cargo + "_teste_"), str(p["id"]))
			verdadeiro(not perguntas_vistas.has(str(p["enunciado"])), str(p["enunciado"]))
			perguntas_vistas[str(p["enunciado"])] = true
		ProcessoSeletivo.registrar_resultado(s, str(c["id"]), total)
		igual(str(c["etapa"]), "aprovada", cargo)
		c["etapa"] = "entrevista"
		c["recrutador"] = "lia"
		var sessao := DialogoEntrevista.nova_sessao(s, c)
		igual(int(sessao["total"]), 7, cargo)
		igual(DialogoEntrevista.meta(sessao), ProcessoSeletivo.impressao_minima(cargo), cargo)
		var passos := 0
		while not bool(sessao["finalizada"]) and passos < 10:
			var arvore := DialogoEntrevista.arvore_atual(sessao)
			verdadeiro(str(arvore.get("id", "")).begins_with("carreira_" + cargo + "_"), cargo)
			var pergunta := DialogoEntrevista.pergunta_atual(sessao)
			var melhor: Dictionary = {}
			for o in pergunta["opcoes"]:
				if melhor.is_empty() or int(o["impressao"]) > int(melhor["impressao"]):
					melhor = o
			DialogoEntrevista.escolher(sessao, str(melhor["id"]))
			passos += 1
		DialogoEntrevista.registrar(s, sessao)
		igual(str(c["etapa"]), "proposta", cargo)
		verdadeiro(Contratacao.aceitar(s, str(c["id"])).has("contratado"), cargo)
		igual(str(Carreira.contratos(s)[0]["cargo_id"]), cargo)
		igual(QuadroSprint.nivel_do_emprego(s), cargo)

		s.dia = int(s.emprego["inicio_dia"])
		s.minuto = 540
		Trabalho.preparar(s)
		s.minuto = int(Trabalho.horario(s)["inicio"])
		Trabalho.agir(s, "iniciar")
		Trabalho.agir(s, "onboarding", 0)
		var conteudo := CatalogoCargos.conteudo(cargo)
		for f in s.trabalho["sprint"]["features"]:
			verdadeiro((conteudo["features"] as Array).has(str(f["nome"])), cargo)
		for tarefa in s.trabalho["sprint"]["tarefas"]:
			verdadeiro((conteudo["atividades"] as Array).has(str(tarefa["titulo"])), cargo)
		for i in 2:
			var d := Trabalho.desafio(s, i)
			verdadeiro(str(d.get("item", "")).begins_with("carreira_" + cargo + "_trabalho_"), cargo)
		s.minuto = int(s.trabalho["jornada"]["agenda_daily"]["hora"])
		Trabalho.atualizar(s)
		Trabalho.agir(s, "entrar_daily")
		Trabalho.agir(s, "daily", 0)
		Trabalho.agir(s, "tarefa", 0)
		var aberto: Dictionary = s.trabalho["jornada"].get("desafio", {})
		verdadeiro(not aberto.is_empty(), cargo + " abre desafio")
		if not aberto.is_empty():
			Trabalho.agir(s, "responder", int(aberto["correta"]))
			igual(str(s.trabalho["sprint"]["tarefas"][0]["etapa"]), "concluida", cargo)
		for d in conteudo["trabalho"]:
			verdadeiro(not trabalho_visto.has(str(d["pergunta"])), str(d["pergunta"]))
			trabalho_visto[str(d["pergunta"])] = true
		var carregado := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
		igual(QuadroSprint.nivel_do_emprego(carregado), cargo)
		igual(int(carregado.emprego["salario"]), int(s.emprego["salario"]), cargo)
	_restaurar()


func _restaurar() -> void:
	for id in NOVOS:
		_flag(str(id), false)


func test_entrevistas_dos_novos_cargos_sao_validas() -> void:
	var dados := DialogoEntrevista.carregar().duplicate(true)
	for id in NOVOS:
		(dados["entrevistas"] as Array).append_array(CatalogoCargos.conteudo(str(id))["entrevistas"])
	igual(DialogoEntrevista.validar(dados), [] as Array[String])
