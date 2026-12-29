extends "res://tests/caso_de_teste.gd"
## Carreira V1, revisão 2026-12-27 (ADR 0028): candidatura livre, dificuldade pela compatibilidade
## técnica e avaliação final que exige os requisitos. Critérios de aceite 1 a 8 do pedido.
const ApoioCarreira = preload("res://tests/apoio_carreira.gd")


func _partida() -> GameState:
	return Simulation.nova_partida({"origem": "autodidata", "semente": 42, "regiao_grupo": "brasil", "regiao_lugar": "Paraíba"})


func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	return r


func _vaga(s: GameState, id: String, nivel := "senior", stack := "back") -> Dictionary:
	var v: Dictionary = s.vagas[0].duplicate(true)
	v.merge({"id": id, "nivel": nivel, "stack": stack, "empresa": "Empresa " + id, "empresa_id": "",
		"cargo": "Vaga " + id, "ghosting": 0.0, "resposta": [60, 60], "expira_dia": s.dia + 10}, true)
	s.vagas.append(v)
	return v


func _candidatar(s: GameState, v: Dictionary) -> Dictionary:
	verdadeiro(not ProcessoSeletivo.candidatar(s, v, _rng()).is_empty(), "candidatura " + str(v["id"]))
	var c := ProcessoSeletivo.situacao(s, str(v["id"]))
	c["sem_resposta"] = false
	return c


func _ate_teste(s: GameState, c: Dictionary) -> void:
	c["teste_em"] = ProcessoSeletivo.agora(s)
	ProcessoSeletivo.atualizar(s)
	igual(str(c["etapa"]), "teste", "análise concluída, teste liberado")


func _ate_entrevista(s: GameState, c: Dictionary, acertos: int) -> void:
	_ate_teste(s, c)
	ProcessoSeletivo.registrar_resultado(s, str(c["id"]), acertos)
	igual(str(c["etapa"]), "aprovada", "teste aprovado")
	c["convite_em"] = ProcessoSeletivo.agora(s)
	ProcessoSeletivo.atualizar(s)
	igual(str(c["etapa"]), "entrevista", "convite da entrevista")


func _ultima_mensagem(s: GameState) -> Dictionary:
	return s.mensagens[-1] if not s.mensagens.is_empty() else {}


# 1 e 2: habilidades mínimas, vaga sênior, processo completo até a avaliação final.
func test_habilidades_minimas_percorrem_o_processo_completo() -> void:
	var s := _partida()
	var v := _vaga(s, "sr")
	var c := _candidatar(s, v)
	igual(str(c["dificuldade"]), "muito_alta")
	_ate_entrevista(s, c, ProcessoSeletivo.quantidade_perguntas("senior"))
	var eventos := ProcessoSeletivo.registrar_entrevista(s, str(c["id"]), 100, 0)
	# 4: entrevista ótima, mas sem os requisitos: nada de proposta.
	igual(str(c["etapa"]), "reprovada")
	igual(str(c["motivo_reprovacao"]), "habilidades")
	verdadeiro(eventos.has("avaliacao_final_reprovada"))
	verdadeiro(not eventos.has("entrevista_aprovada"))
	verdadeiro(not str(_ultima_mensagem(s).get("texto", "")).is_empty())
	verdadeiro(str(_ultima_mensagem(s)["texto"]).contains("Habilidades abaixo do exigido: Front-end"), "motivo real na mensagem")
	verdadeiro(s.emprego.is_empty(), "sem contrato")


# 3: quanto maior a falta, mais difícil: tempo, ajudas, nota mínima e nervosismo.
func test_falta_de_habilidades_endurece_o_processo() -> void:
	var s := _partida()
	s.stacks["back"] = 10
	var base := {"id": "a", "nivel": "senior", "stack": "back", "dificuldade": "normal", "compatibilidade": 100}
	var dura := {"id": "b", "nivel": "senior", "stack": "back", "dificuldade": "muito_alta", "compatibilidade": 20}
	var t1 := ProcessoSeletivo.montar_teste(s, base, BancoPerguntas.todas(), _rng())
	var t2 := ProcessoSeletivo.montar_teste(s, dura, BancoPerguntas.todas(), _rng())
	verdadeiro(int(t2["segundos"]) < int(t1["segundos"]), "menos tempo por pergunta")
	verdadeiro(int(t2["nota_minima"]) > int(t1["nota_minima"]), "nota mínima maior")
	igual(int(t2["nota_minima"]), 100, "teto de 100%")
	var ajudas := func(t: Dictionary) -> int:
		var n := 0
		for p in t["perguntas"]:
			if int(p["eliminada"]) >= 0:
				n += 1
		return n
	verdadeiro(int(ajudas.call(t1)) > 0, "base tem ajudas")
	igual(int(ajudas.call(t2)), 0, "muito alta sem ajudas")
	verdadeiro(ProcessoSeletivo.nervoso_inicial(s, dura) > ProcessoSeletivo.nervoso_inicial(s, base), "mais nervosismo")
	var moderada := base.duplicate()
	moderada["dificuldade"] = "moderada"
	var t3 := ProcessoSeletivo.montar_teste(s, moderada, BancoPerguntas.todas(), _rng())
	verdadeiro(int(t3["segundos"]) < int(t1["segundos"]) and int(t3["segundos"]) > int(t2["segundos"]), "progressivo")


# 5: com todos os requisitos, ainda pode reprovar no teste ou na entrevista; e pode ser contratado.
func test_requisitos_completos_nao_garantem_aprovacao() -> void:
	var s := _partida()
	var v1 := _vaga(s, "jr1", "junior")
	ApoioCarreira.qualificar(s, v1)
	var c1 := _candidatar(s, v1)
	igual(str(c1["dificuldade"]), "normal")
	_ate_teste(s, c1)
	ProcessoSeletivo.registrar_resultado(s, str(c1["id"]), 0)
	igual(str(c1["etapa"]), "reprovada")
	igual(str(c1["motivo_reprovacao"]), "teste")

	var v2 := _vaga(s, "jr2", "junior")
	var c2 := _candidatar(s, v2)
	_ate_entrevista(s, c2, ProcessoSeletivo.quantidade_perguntas("junior"))
	ProcessoSeletivo.registrar_entrevista(s, str(c2["id"]), 10, 0)
	igual(str(c2["etapa"]), "reprovada")
	igual(str(c2["motivo_reprovacao"]), "entrevista")

	var v3 := _vaga(s, "jr3", "junior")
	var c3 := _candidatar(s, v3)
	_ate_entrevista(s, c3, ProcessoSeletivo.quantidade_perguntas("junior"))
	var eventos := ProcessoSeletivo.registrar_entrevista(s, str(c3["id"]), 100, 0)
	igual(str(c3["etapa"]), "proposta", "requisitos + bom desempenho: proposta")
	verdadeiro(eventos.has("entrevista_aprovada"))


# Entrevista ruim e habilidades insuficientes: o motivo registrado cita os dois.
func test_entrevista_e_habilidades_juntas() -> void:
	var s := _partida()
	var c := _candidatar(s, _vaga(s, "duplo"))
	_ate_entrevista(s, c, ProcessoSeletivo.quantidade_perguntas("senior"))
	ProcessoSeletivo.registrar_entrevista(s, str(c["id"]), 5, 0)
	igual(str(c["motivo_reprovacao"]), "entrevista_habilidades")


# 6: a frase vem do catálogo do motivo real e é estável.
func test_mensagem_de_reprovacao_corresponde_ao_motivo() -> void:
	var ids := {}
	var cargos: Dictionary = CatalogoCargos.dados()["cargos"]
	var esps: Dictionary = CatalogoCargos.dados()["especialidades"]
	for m in CatalogoReprovacoes.dados()["mensagens"]:
		verdadeiro(not ids.has(m["id"]), "id único " + str(m["id"]))
		ids[m["id"]] = true
		verdadeiro(CatalogoReprovacoes.MOTIVOS.has(str(m["motivo"])), str(m["id"]))
		for cg in m.get("cargos", []):
			verdadeiro(cargos.has(str(cg)), "cargo conhecido em " + str(m["id"]))
		for e in m.get("especialidades", []):
			verdadeiro(esps.has(str(e)), "especialidade conhecida em " + str(m["id"]))
	for motivo in CatalogoReprovacoes.MOTIVOS:
		verdadeiro(CatalogoReprovacoes.candidatas(str(motivo), "pleno", "back").size() >= 4, "variedade: " + str(motivo))
		verdadeiro(str(CatalogoReprovacoes.dados()["motivos"].get(motivo, "")) != "", "descrição do motivo " + str(motivo))
	var s := _partida()
	var c := _candidatar(s, _vaga(s, "frase"))
	_ate_teste(s, c)
	ProcessoSeletivo.registrar_resultado(s, str(c["id"]), 0)
	var frase := str(c["frase_reprovacao"])
	var textos: Array[String] = []
	for m in CatalogoReprovacoes.candidatas("teste", "senior", "back"):
		textos.append(str(m["texto"]).replace("{cargo}", CatalogoCargos.nome_cargo("senior")))
	verdadeiro(textos.has(frase), "frase do motivo teste: " + frase)
	verdadeiro(str(_ultima_mensagem(s)["texto"]).begins_with(frase), "mensagem do RH começa pela frase")
	igual(StatusCandidaturaV4.frase(c), frase, "card mostra a mesma frase")
	igual(CatalogoReprovacoes.escolher("teste", "senior", "back", str(c["id"]) + "teste")["texto"], frase, "estável")


# 7: candidaturas e contratos anteriores seguem as regras de quando foram feitos.
func test_candidaturas_anteriores_preservadas() -> void:
	var s := _partida()
	var v := _vaga(s, "antiga")
	var c := _candidatar(s, v)
	c.erase("compatibilidade")
	c.erase("dificuldade")
	var recarregado := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	var r := ProcessoSeletivo.situacao(recarregado, "antiga")
	verdadeiro(not r.has("compatibilidade"), "save antigo sem campo novo")
	_ate_entrevista(recarregado, r, ProcessoSeletivo.acertos_necessarios("senior"))
	ProcessoSeletivo.registrar_entrevista(recarregado, str(r["id"]), 100, 0)
	igual(str(r["etapa"]), "proposta", "sem avaliação final retroativa")
	var nova := _partida()
	var c2 := _candidatar(nova, _vaga(nova, "nova"))
	var ida := GameState.from_dict(JSON.parse_string(JSON.stringify(nova.to_dict())))
	var r2 := ProcessoSeletivo.situacao(ida, "nova")
	igual(int(r2["compatibilidade"]), int(c2["compatibilidade"]), "compatibilidade sobrevive ao save")
	igual(str(r2["dificuldade"]), str(c2["dificuldade"]))


# 8: nenhum atributo ou habilidade nova.
func test_nenhum_atributo_novo() -> void:
	igual(Progressao.HARD, ["front", "back", "devops", "ia", "qa"])
	var s := _partida()
	var antes: Array = (s.progressao["atributos"] as Dictionary).keys()
	antes.sort()
	var c := _candidatar(s, _vaga(s, "attr"))
	_ate_entrevista(s, c, ProcessoSeletivo.quantidade_perguntas("senior"))
	ProcessoSeletivo.registrar_entrevista(s, str(c["id"]), 100, 0)
	var depois: Array = (s.progressao["atributos"] as Dictionary).keys()
	depois.sort()
	igual(depois, antes, "mesmos atributos")
	igual(s.stacks.keys().size(), _partida().stacks.keys().size(), "mesmas stacks")


# Detalhe da vaga: nota mínima ajustada pela compatibilidade e CTA disponível.
func test_detalhe_mostra_compatibilidade_e_nota_ajustada() -> void:
	var s := _partida()
	var v := _vaga(s, "det")
	var o := Linkadao.oportunidade(s, v)
	igual(int(o["nota_minima_base"]), 90)
	igual(int(o["nota_minima"]), 100)
	var car: Dictionary = o["carreira"]
	verdadeiro(str(car["mensagem"]).begins_with("Compatibilidade técnica: "))
	igual(str(car["dificuldade"]), "Muito alta")
	for h in car["habilidades"]:
		verdadeiro(h.has("atual") and h.has("exigido"), "atual e exigido")
	igual(str(Linkadao.estado(s, "det")["acao"]), "candidatar")


func test_compatibilidade_desconta_valor_base() -> void:
	var s := _partida()
	var v := _vaga(s, "base", "junior", "back")
	# Júnior Back-end exige 5: 4 pontos acima da base.
	for atual in range(1, 7):
		s.progressao["atributos"]["back"] = atual
		var esperado := mini(100, (atual - 1) * 25)
		igual(int(Carreira.avaliar(s, v)["compatibilidade"]), esperado, "Back-end %d" % atual)
	v["nivel"] = "estagiario"
	for h in Progressao.HARD:
		s.progressao["atributos"][h] = 1
	var estagio := Carreira.avaliar(s, v)
	igual(int(estagio["compatibilidade"]), 100, "sem pontos exigidos")
	verdadeiro(bool(estagio["atende_requisitos"]))


func test_compatibilidade_nunca_mostra_cem_com_requisito_pendente() -> void:
	var s := _partida()
	var v := _vaga(s, "quase", "senior", "back")
	var c := CatalogoCargos.dados().duplicate(true)
	var req := {"front": 100, "back": 100, "devops": 100, "ia": 100, "qa": 100}
	c["especialidades"]["back"]["requisitos"]["senior"] = req
	for h in Progressao.HARD:
		s.progressao["atributos"][h] = 100
	igual(int(Carreira.avaliar(s, v, c)["compatibilidade"]), 100)
	s.progressao["atributos"]["qa"] = 99
	var r := Carreira.avaliar(s, v, c)
	# 494 de 495 = 99,8%.
	igual(int(r["compatibilidade"]), 99)
	verdadeiro(not bool(r["atende_requisitos"]))
	verdadeiro(str(r["mensagem"]).begins_with("Compatibilidade técnica: 99%."))
	verdadeiro(str(r["faixa"]["id"]) != "normal")
	verdadeiro(not bool(r["bloqueia"]), "candidatura continua livre")


func test_limites_de_tempo_e_dificuldade_em_todos_os_cargos() -> void:
	var s := _partida()
	var cargos: Dictionary = CatalogoCargos.dados()["cargos"]
	for nivel in cargos:
		for stack in ["front", "back", "mobile", "devops", "dados"]:
			for f in Carreira.faixas():
				for energia in [0, 29, 30, 100]:
					s.energia = energia
					s.stacks[stack] = 0
					var c := {"id": "limite", "nivel": str(nivel), "stack": stack, "dificuldade": str(f["id"]), "compatibilidade": int(f["minimo"])}
					var contexto := "%s/%s/%s/energia %d" % [nivel, stack, f["id"], energia]
					var t := ProcessoSeletivo.montar_teste(s, c, BancoPerguntas.todas(), _rng())
					var perguntas: Array = t["perguntas"]
					igual(perguntas.size(), ProcessoSeletivo.quantidade_perguntas(str(nivel)), contexto)
					verdadeiro(int(t["segundos"]) >= 12, contexto + ": tempo mínimo")
					verdadeiro(int(t["nota_minima"]) >= 0 and int(t["nota_minima"]) <= 100, contexto + ": nota")
					verdadeiro(int(t["necessarios"]) <= perguntas.size(), contexto + ": acertos possíveis")
					var nervoso := ProcessoSeletivo.nervoso_inicial(s, c)
					verdadeiro(nervoso >= 0 and nervoso <= 100, contexto + ": nervosismo")
					for p in perguntas:
						var correta := int(p["correta"])
						verdadeiro(correta >= 0 and correta < (p["opcoes"] as Array).size(), contexto)
						verdadeiro(int(p["eliminada"]) != correta, contexto + ": correta preservada")


func test_pior_caso_ainda_permite_aprovar_no_teste() -> void:
	var s := _partida()
	s.energia = 0
	s.stacks["back"] = 0
	var c := _candidatar(s, _vaga(s, "pior", "senior", "back"))
	igual(str(c["dificuldade"]), "muito_alta")
	igual(ProcessoSeletivo.tempo_por_pergunta(s, "back", c), 12)
	_ate_entrevista(s, c, ProcessoSeletivo.quantidade_perguntas("senior"))
	igual(str(c["etapa"]), "entrevista")


func test_preserva_41_frases_e_selecao_por_motivo() -> void:
	var mensagens: Array = CatalogoReprovacoes.dados()["mensagens"]
	igual(mensagens.size(), 41)
	for cargo in CatalogoCargos.dados()["cargos"]:
		for esp in CatalogoCargos.dados()["especialidades"]:
			for motivo in CatalogoReprovacoes.MOTIVOS:
				var m := CatalogoReprovacoes.escolher(str(motivo), str(cargo), str(esp), "semente")
				verdadeiro(not m.is_empty(), "%s/%s/%s" % [cargo, esp, motivo])
				igual(str(m.get("motivo", "")), str(motivo))
