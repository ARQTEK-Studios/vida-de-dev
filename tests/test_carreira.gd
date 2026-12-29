extends "res://tests/caso_de_teste.gd"
## Carreira e Produção V1, lote 1: catálogo, compatibilidade técnica e senioridade por contrato.
## Revisão 2026-12-27 (ADR 0028): habilidades não bloqueiam candidaturas; os testes de bloqueio
## foram substituídos pelos de candidatura livre e compatibilidade.


func _partida(origem := "autodidata") -> GameState:
	return Simulation.nova_partida({"origem": origem, "semente": 42, "regiao_grupo": "brasil", "regiao_lugar": "Paraíba"})


func _vaga(s: GameState, id: String, nivel := "junior", stack := "back") -> Dictionary:
	var v: Dictionary = s.vagas[0].duplicate(true)
	v.merge({"id": id, "nivel": nivel, "stack": stack, "empresa": "Empresa " + id, "empresa_id": "",
		"cargo": "Vaga " + id, "ghosting": 0.0, "expira_dia": s.dia + 10}, true)
	s.vagas.append(v)
	return v


func _dar(s: GameState, req: Dictionary) -> void:
	for h in Progressao.HARD:
		while Progressao.valor(s, str(h)) < int(req.get(h, 1)):
			var pool := Progressao.POOL_TECNICOS
			if Progressao.saldo(s, pool) <= 0:
				pool = Progressao.POOL_LIVRES
			if Progressao.saldo(s, pool) <= 0:
				var nivel := Progressao.level(s)
				if nivel >= Progressao.MAX_LEVEL:
					falhas.append("sem pontos para alcançar o requisito")
					return
				if Progressao.pode_comecar(s):
					Progressao.comecar_carreira(s)
				var xp := Progressao.conceder_xp(s, Progressao.xp_limiar(nivel + 1) - int(s.progressao["xp"]), "teste-%d" % nivel)
				if not bool(xp["ok"]):
					falhas.append("XP recusado: " + str(xp))
					return
				continue
			if not Progressao.atribuir(s, str(h), pool, Progressao.proxima_operacao(s)):
				falhas.append("atribuição recusada: " + str(h))
				return


func _comecar(s: GameState) -> void:
	# Distribui os pontos iniciais em Carisma para não interferir nos requisitos técnicos.
	while Progressao.gate_pendente(s) and Progressao.saldo(s, Progressao.POOL_LIVRES) > 0:
		Progressao.atribuir(s, "carisma", Progressao.POOL_LIVRES, Progressao.proxima_operacao(s))
	Progressao.comecar_carreira(s)


## Cria um vínculo como os registrados antes da compatibilidade técnica (sem avaliação final).
func _contratar(s: GameState, v: Dictionary) -> String:
	ProcessoSeletivo.candidatar(s, v)
	var c := ProcessoSeletivo.situacao(s, str(v["id"]))
	c.erase("compatibilidade")
	c.erase("dificuldade")
	c["etapa"] = "entrevista"
	ProcessoSeletivo.registrar_entrevista(s, str(c["id"]), 100, 0)
	var eventos := Contratacao.aceitar(s, str(c["id"]))
	verdadeiro(eventos.has("contratado"), "contratação " + str(v["id"]))
	return str(c["id"])


func _recarregar(s: GameState) -> GameState:
	return GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))


func test_catalogo_tem_dez_cargos_e_referencia_back_end() -> void:
	var d := CatalogoCargos.dados()
	igual((d["cargos"] as Dictionary).keys(), ["estagiario", "junior", "pleno", "senior", "especialista", "tech_lead", "arquiteto", "principal_engineer", "engineering_manager", "cto"])
	var referencia := {
		"estagiario": [1, 1, 1, 1, 1], "junior": [1, 5, 1, 1, 1], "pleno": [2, 15, 3, 1, 3],
		"senior": [3, 30, 8, 1, 5], "especialista": [3, 65, 10, 1, 5], "tech_lead": [8, 35, 12, 2, 10],
		"arquiteto": [12, 40, 25, 3, 12], "cto": [15, 25, 25, 10, 15],
	}
	for cargo in referencia:
		var r := CatalogoCargos.requisitos(str(cargo), "back")
		var valores: Array = []
		for h in Progressao.HARD:
			valores.append(int(r[h]))
			igual(typeof(r[h]), TYPE_INT)
		igual(valores, referencia[cargo], str(cargo))
	for esp in ["front", "back", "devops", "ia", "qa", "full_stack", "mobile", "ciencia_dados", "engenharia_dados"]:
		verdadeiro(not CatalogoCargos.especialidade(str(esp)).is_empty(), str(esp))
	for esp in ["front", "devops", "ia", "qa"]:
		igual(int(CatalogoCargos.requisitos("senior", str(esp))[esp]), 30, "especialidade principal " + str(esp))


func test_todos_os_cargos_sao_alcancaveis_em_cada_origem() -> void:
	var d := CatalogoCargos.dados()
	for cargo in d["cargos"]:
		for esp in d["especialidades"]:
			var r := CatalogoCargos.requisitos(str(cargo), str(esp))
			igual(r.size(), 5, "%s/%s" % [cargo, esp])
			verdadeiro(not CatalogoCargos.responsabilidades(str(cargo), str(esp)).is_empty())
			for origem in Progressao.ORIGENS:
				var nivel := Carreira.nivel_minimo(str(origem), r)
				verdadeiro(nivel >= 1 and nivel <= 100, "%s/%s/%s" % [cargo, esp, origem])
				verdadeiro(Carreira.custo(r) <= Progressao.orcamento_total(str(origem)))
	igual(Carreira.custo(CatalogoCargos.requisitos("principal_engineer", "back")), 108)
	igual(Carreira.nivel_minimo("autodidata", {"front": 1, "back": 5, "devops": 1, "ia": 1, "qa": 1}), 1)
	igual(Carreira.nivel_minimo("autodidata", {"front": 100, "back": 100, "devops": 100, "ia": 1, "qa": 1}), 0)


func test_cargo_mais_caro_alcancado_pelas_regras_de_progressao() -> void:
	for origem in Progressao.ORIGENS:
		var s := _partida(str(origem))
		var req := CatalogoCargos.requisitos("principal_engineer", "back")
		_dar(s, req)
		Progressao.comecar_carreira(s)
		var v := _vaga(s, "principal", "principal_engineer")
		verdadeiro(bool(Carreira.avaliar(s, v)["atende_requisitos"]), str(origem))
		igual(Progressao.level(s), Carreira.nivel_minimo(str(origem), req), str(origem))


func test_ajustes_por_empresa_e_especialidade() -> void:
	var config := CatalogoCargos.dados().duplicate(true)
	config["empresas"] = {"empresa_a": {"pleno": {"*": {"qa": 6}, "back": {"back": 20, "qa": 7}}}}
	var base := CatalogoCargos.requisitos("pleno", "back", "outra", config)
	igual(int(base["back"]), 15)
	var a := CatalogoCargos.requisitos("pleno", "back", "empresa_a", config)
	igual(int(a["back"]), 20)
	igual(int(a["qa"]), 7)
	var f := CatalogoCargos.requisitos("pleno", "front", "empresa_a", config)
	igual(int(f["front"]), 15)
	igual(int(f["qa"]), 6)
	igual(int(CatalogoCargos.requisitos("junior", "back", "empresa_a", config)["qa"]), 1)
	var s := _partida()
	var v := _vaga(s, "ajuste", "pleno")
	v["empresa_id"] = "empresa_a"
	igual(int(Carreira.avaliar(s, v, config)["habilidades"][1]["exigido"]), 20)
	for invalido in [0, 101, 2.5, "10"]:
		config["empresas"]["empresa_a"]["pleno"]["back"]["back"] = invalido
		verdadeiro(CatalogoCargos.requisitos("pleno", "back", "empresa_a", config).is_empty(), str(invalido))
	config["empresas"]["empresa_a"]["pleno"]["back"] = {"lideranca": 10}
	verdadeiro(CatalogoCargos.requisitos("pleno", "back", "empresa_a", config).is_empty())
	verdadeiro(not bool(Carreira.avaliar(s, {"nivel": "desconhecido", "stack": "back"})["valida"]))


func test_vagas_de_qualquer_cargo_visiveis_desde_o_inicio() -> void:
	var s := _partida()
	s.vagas.clear()
	var primeiro := Catalogo.vaga("technorte_jr").duplicate(true)
	primeiro.merge({"postada_dia": 1, "descricao": []})
	s.vagas.append(primeiro)
	for cargo in CatalogoCargos.dados()["cargos"]:
		_vaga(s, "ver_" + str(cargo), str(cargo))
	igual(Progressao.level(s), 1)
	igual(Linkadao.filtrar(s, {}).size(), 11)
	for cargo in CatalogoCargos.dados()["cargos"]:
		igual(Linkadao.filtrar(s, {"nivel": str(cargo)}).size(), 2 if str(cargo) == "junior" else 1, str(cargo))
	var inicio := _partida()
	verdadeiro(not inicio.vagas.is_empty())
	for v in inicio.vagas:
		verdadeiro(bool(Linkadao.oportunidade(inicio, v)["carreira"]["valida"]))


func test_compatibilidade_le_somente_evolucao() -> void:
	var s := _partida()
	var v := _vaga(s, "pleno", "pleno")
	s.stacks["back"] = 5
	s.progressao["level"] = 100
	var antes := JSON.stringify(s.to_dict())
	var r := Carreira.avaliar(s, v)
	verdadeiro(not bool(r["atende_requisitos"]))
	verdadeiro(not bool(r["bloqueia"]), "habilidades não bloqueiam")
	# Acima da base 1: exigido 1+14+2+0+2 = 19; coberto 0 (tudo em 1): 0%, dificuldade muito alta.
	igual(int(r["compatibilidade"]), 0)
	igual(str(r["faixa"]["id"]), "muito_alta")
	igual(str(r["faltas"]), "Front-end 1 de 2, Back-end 1 de 15, DevOps 1 de 3, QA 1 de 3")
	igual(str(r["mensagem"]), "Compatibilidade técnica: 0%. A empresa busca um Desenvolvedor Pleno. Sua coragem já atingiu esse nível.")
	igual(int(r["atendidas"]), 1)
	igual(str(r["habilidades"][0]["indicador"]), "Falta 1")
	igual(str(r["habilidades"][1]["indicador"]), "Faltam 14")
	igual(str(r["habilidades"][3]["indicador"]), "Atende")
	igual(JSON.stringify(s.to_dict()), antes, "avaliar não altera o estado")
	s.progressao["level"] = 1
	for h in Progressao.HARD:
		s.progressao["atributos"][h] = int(CatalogoCargos.requisitos("senior", "back")[h])
	v["nivel"] = "senior"
	s.stacks["back"] = 0
	var ok := Carreira.avaliar(s, v)
	verdadeiro(bool(ok["atende_requisitos"]), "nível 1 com habilidades suficientes")
	igual(int(ok["compatibilidade"]), 100)
	igual(str(ok["faixa"]["id"]), "normal")


func test_faixas_de_dificuldade_por_percentual() -> void:
	var casos := {100: "normal", 99: "moderada", 75: "moderada", 74: "alta", 50: "alta", 49: "muito_alta", 0: "muito_alta"}
	for pct in casos:
		igual(str(Carreira.faixa_por_percentual(int(pct))["id"]), str(casos[pct]), str(pct))
	var anterior: Dictionary = Carreira.faixa("normal")
	for id in ["moderada", "alta", "muito_alta"]:
		var f := Carreira.faixa(id)
		verdadeiro(int(f["segundos"]) < int(anterior["segundos"]), id + ": menos tempo")
		verdadeiro(float(f["ajudas"]) < float(anterior["ajudas"]), id + ": menos ajudas")
		verdadeiro(int(f["nota_extra"]) > int(anterior["nota_extra"]), id + ": nota maior")
		verdadeiro(int(f["nervoso_extra"]) > int(anterior["nervoso_extra"]), id + ": mais nervosismo")
		anterior = f
	igual(int(Carreira.dificuldade_da_candidatura({})["nota_extra"]), 0, "sem registro, sem efeito")


func test_senior_com_habilidades_minimas_pode_candidatar() -> void:
	var s := _partida()
	_vaga(s, "senior", "senior")
	igual(Progressao.level(s), 1)
	var e := Linkadao.estado(s, "senior")
	igual(str(e["acao"]), "candidatar", "CTA habilitado")
	var r := Linkadao.candidatar(s, "senior")
	verdadeiro(bool(r["ok"]), "candidatura enviada")
	igual(str(r["popup"]), "candidatura_enviada")
	var c := ProcessoSeletivo.situacao(s, "senior")
	igual(str(c["etapa"]), "enviada")
	verdadeiro(int(c["compatibilidade"]) < 50, "compatibilidade registrada no envio")
	igual(str(c["dificuldade"]), "muito_alta")
	var dup := Linkadao.candidatar(s, "senior")
	igual(str(dup["popup"]), "candidatura_duplicada", "duplicada continua barrada")


func test_candidatura_compativel_segue_fluxo_existente() -> void:
	var s := _partida()
	var v := _vaga(s, "junior", "junior")
	_dar(s, CatalogoCargos.requisitos("junior", "back"))
	igual(str(Linkadao.estado(s, "junior")["acao"]), "candidatar")
	var r := Linkadao.candidatar(s, "junior")
	verdadeiro(bool(r["ok"]))
	var c := ProcessoSeletivo.situacao(s, str(v["id"]))
	igual(str(c["etapa"]), "enviada")
	igual(str(c["nivel"]), "junior")
	igual(int(c["compatibilidade"]), 100)
	igual(str(c["dificuldade"]), "normal")
	igual(int(c["condicoes"]["salario"]), Catalogo.salario_da_vaga(v, s.regiao_grupo, s.regiao_lugar))


func test_configuracao_nao_bloqueia_por_habilidades() -> void:
	verdadeiro(not CatalogoCargos.dados().has("exigir_requisitos"), "chave de bloqueio removida")
	var s := _partida()
	_vaga(s, "senior", "senior")
	var c: Dictionary = Linkadao.oportunidade(s, Linkadao.vaga_aberta(s, "senior"))["carreira"]
	verdadeiro(not bool(c["atende_requisitos"]))
	verdadeiro(not bool(c["bloqueia"]))
	igual(str(c["aviso"]), CatalogoCargos.texto("candidatura_livre"))
	verdadeiro(bool(Linkadao.candidatar(s, "senior")["ok"]))


func test_equivalencias_aprovadas_definem_compatibilidade() -> void:
	var esperadas := {
		"mobile": [["front"], ["back", "qa"]],
		"full_stack": [["front", "back"], []],
		"ciencia_dados": [["ia"], ["back", "qa"]],
		"engenharia_dados": [["back"], ["devops", "ia"]],
	}
	igual(Progressao.HARD, ["front", "back", "devops", "ia", "qa"])
	for esp in esperadas:
		var d := CatalogoCargos.especialidade(str(esp))
		igual([d["principais"], d["complementares"]], esperadas[esp], str(esp))
		var s := _partida()
		var v := _vaga(s, "v_" + str(esp), "senior", str(esp))
		var r := Carreira.avaliar(s, v)
		verdadeiro(bool(r["valida"]), str(esp))
		verdadeiro(not bool(r["bloqueia"]), str(esp))
		verdadeiro(not bool(r["atende_requisitos"]), str(esp))
		verdadeiro(bool(Linkadao.candidatar(s, str(v["id"]))["ok"]), str(esp) + ": candidatura livre")
		_dar(s, CatalogoCargos.requisitos("senior", str(esp)))
		var depois := Carreira.avaliar(s, v)
		verdadeiro(bool(depois["atende_requisitos"]), str(esp))
		igual(int(depois["compatibilidade"]), 100, str(esp))


func test_vagas_de_dados_distinguem_especialidade_pelo_titulo() -> void:
	var s := _partida()
	var casos := {
		"Ciência de Dados Sênior": "ciencia_dados",
		"Engenharia de Dados Sênior": "engenharia_dados",
		"Ninja Engenharia de Dados Pleno": "engenharia_dados",
		"Analista de BI Júnior": "ciencia_dados",
		"Pleno Dados": "ciencia_dados",
	}
	for titulo in casos:
		var v := {"nivel": "pleno", "stack": "dados", "cargo": titulo}
		var antes := v.duplicate(true)
		igual(str(Carreira.avaliar(s, v)["especialidade"]), str(casos[titulo]), str(titulo))
		igual(v, antes, "a leitura não altera a vaga")


func test_candidatura_ativa_mantem_dificuldade_do_envio() -> void:
	var s := _partida()
	var v := _vaga(s, "ativa", "senior")
	ProcessoSeletivo.candidatar(s, v)
	var c := ProcessoSeletivo.situacao(s, "ativa")
	c["etapa"] = "teste"
	igual(str(Linkadao.estado(s, "ativa")["acao"]), "teste")
	_dar(s, CatalogoCargos.requisitos("senior", "back"))
	var r: Dictionary = Linkadao.oportunidade(s, v)["carreira"]
	verdadeiro(not bool(r["bloqueia"]))
	igual(str(r["aviso"]), CatalogoCargos.texto("existente"))
	igual(str(r["dificuldade"]), "Muito alta", "dificuldade registrada no envio, não a de agora")


func test_contratos_tem_senioridades_independentes() -> void:
	var s := _partida()
	var a := _contratar(s, _vaga(s, "a", "senior", "back"))
	var b := _contratar(s, _vaga(s, "b", "pleno", "front"))
	igual(str(Carreira.contrato(s, a)["cargo_id"]), "senior")
	igual(str(Carreira.contrato(s, b)["cargo_id"]), "pleno")
	verdadeiro(not bool(Carreira.contrato(s, a)["ativo"]))
	verdadeiro(bool(Carreira.contrato(s, b)["ativo"]))
	s.emprego["nivel"] = "tech_lead"
	igual(str(Carreira.contrato(s, b)["cargo_id"]), "tech_lead")
	igual(str(Carreira.contrato(s, a)["cargo_id"]), "senior")
	igual(str(ContratosV2.contratos(s)[0]["cargo_id"]), "tech_lead")
	igual(Progressao.level(s), 1)
	var carregado := _recarregar(s)
	igual(Carreira.contratos(carregado), Carreira.contratos(s))
	ProcessoSeletivo.candidatura(carregado, a)["etapa"] = "demitido"
	igual(str(Carreira.contrato(carregado, a)["cargo_id"]), "senior")
	carregado.emprego = {}
	igual(Carreira.contratos(carregado).size(), 2)


func test_contrato_antigo_pelo_titulo_e_sem_contrato() -> void:
	var s := _partida()
	igual(Carreira.contratos(s).size(), 0)
	s.emprego = {"empresa": "Antiga", "cargo": "Pleno Mobile", "stack": "mobile"}
	igual(str(Carreira.contrato(s, "emprego_atual")["cargo_id"]), "pleno")
	s.emprego["cargo"] = "Desenvolvedor"
	igual(str(Carreira.contrato(s, "emprego_atual")["cargo_id"]), "")


func test_saves_anteriores_preservam_contratos_e_habilidades() -> void:
	var s := _partida("faculdade")
	var id := _contratar(s, _vaga(s, "salva", "pleno", "dados"))
	s.progressao["atributos"]["back"] = 12
	for versao in [14, 15, 16]:
		var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
		d["schema_version"] = versao
		if versao == 14:
			d.erase("progressao")
		var carregado := GameState.from_dict(d)
		igual(GameState.SCHEMA_VERSION, 17)
		igual(carregado.stacks, s.stacks)
		igual(str(carregado.emprego["cargo"]), str(s.emprego["cargo"]))
		igual(int(carregado.emprego["salario"]), int(s.emprego["salario"]))
		igual(str(Carreira.contrato(carregado, id)["cargo_id"]), "pleno")
		igual(Progressao.valor(carregado, "back"), 1 if versao == 14 else 12)
		var antes := JSON.stringify(carregado.to_dict())
		for v in carregado.vagas:
			Linkadao.oportunidade(carregado, v)
		igual(JSON.stringify(carregado.to_dict()), antes, "ler vagas não altera o save")


func test_limites_e_permanencia_dos_atributos() -> void:
	var s := _partida()
	_comecar(s)
	for h in Progressao.TODOS:
		igual(Progressao.valor(s, str(h)), 5 if str(h) == "carisma" else 1)
	s.progressao["atributos"]["back"] = 99
	s.progressao[Progressao.POOL_TECNICOS] = 2
	verdadeiro(Progressao.atribuir(s, "back", Progressao.POOL_TECNICOS, Progressao.proxima_operacao(s)))
	igual(Progressao.valor(s, "back"), 100)
	verdadeiro(not Progressao.atribuir(s, "back", Progressao.POOL_TECNICOS, Progressao.proxima_operacao(s)))
	igual(Progressao.saldo(s, Progressao.POOL_TECNICOS), 1)
	var carregado := _recarregar(s)
	igual(Progressao.valor(carregado, "back"), 100)
	igual(Progressao.valor(carregado, "carisma"), 5)
	var script: Script = load("res://core/progressao.gd")
	for m in script.get_script_method_list():
		var nome := str(m["name"])
		for proibido in ["remover", "desatribuir", "redistribuir", "reset", "respec"]:
			verdadeiro(not nome.contains(proibido), nome)
