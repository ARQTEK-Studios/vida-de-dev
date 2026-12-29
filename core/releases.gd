class_name Releases
extends RefCounted
## Carreira e Produção V1, lote 3 (ADR 0030): releases, deploy, rollback e sustentação.
## Dados opcionais em s.trabalho["entregas"], criados só com a flag ligada.

const CAMINHO := "res://data/expediente_v2/entregas_v1.json"
const FLAG := "entregas_v1"
const TRANSICOES := {
	"em_desenvolvimento": ["em_preparacao"],
	"em_preparacao": ["pronta_para_deploy", "em_desenvolvimento"],
	"pronta_para_deploy": ["em_preparacao", "deploy_em_andamento", "em_desenvolvimento"],
	"deploy_em_andamento": ["publicada", "falha_publicacao"],
	"falha_publicacao": ["em_preparacao"],
	"publicada": ["rollback_em_andamento", "em_sustentacao"],
	"em_sustentacao": ["rollback_em_andamento"],
	"rollback_em_andamento": ["rollback_concluido", "em_sustentacao"],
	"rollback_concluido": [],
}

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		if bruto is Dictionary:
			_dados = _inteiros(bruto)
		else:
			push_error("Catálogo de entregas ilegível: %s" % CAMINHO)
	return _dados


static func _inteiros(v: Variant) -> Variant:
	if v is Dictionary:
		var d: Dictionary = {}
		for k in v:
			d[k] = _inteiros(v[k])
		return d
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_inteiros(x))
		return a
	return int(v) if v is float else v


static func habilitado() -> bool:
	return MotorD20.habilitado(FLAG)


## A sprint que já concluiu o card de deploy antigo termina pela regra antiga.
static func ativa(s: GameState) -> bool:
	if s == null or not habilitado() or s.emprego.is_empty():
		return false
	var sprint: Dictionary = s.trabalho.get("sprint", {})
	return QuadroSprint.eh_v2(sprint) and not QuadroSprint.deploy_concluido(sprint)


static func estado_entrega(s: GameState) -> Dictionary:
	if s == null:
		return {}
	return s.trabalho.get("entregas", {})


static func release(s: GameState, id: String) -> Dictionary:
	return estado_entrega(s).get("releases", {}).get(id, {})


static func atual(s: GameState) -> Dictionary:
	var e := estado_entrega(s)
	return release(s, str(e.get("atual", "")))


static func nome_estado(estado: String) -> String:
	return str(dados().get("estados", {}).get(estado, estado))


static func mensagem(chave: String) -> String:
	return str(dados().get("mensagens", {}).get(chave, ""))


static func _vinculo(e: Dictionary) -> Dictionary:
	return {"contrato_id": str(e.get("contrato_id", "")), "empresa_id": str(e.get("empresa_id", ""))}


static func _com_vinculo(e: Dictionary, d: Dictionary) -> Dictionary:
	d.merge(_vinculo(e), true)
	return d


static func _erro(texto: String) -> Dictionary:
	return {"ok": false, "motivo": texto, "eventos": []}


static func _ok(eventos: Array[String] = []) -> Dictionary:
	if not eventos.has("trabalho_atualizado"):
		eventos.append("trabalho_atualizado")
	return {"ok": true, "eventos": eventos}


static func transicionar(s: GameState, r: Dictionary, para: String, motivo := "") -> bool:
	var de := str(r.get("estado", ""))
	if not TRANSICOES.has(de) or not (TRANSICOES[de] as Array).has(para):
		return false
	r["estado"] = para
	(r["historico"] as Array).append(_com_vinculo(r, {"de": de, "para": para, "dia": s.dia, "minuto": s.minuto, "motivo": motivo}))
	_pipeline(r)
	return true


static func _pipeline(r: Dictionary) -> void:
	var estado := str(r["estado"])
	var build := "pendente"
	var testes := "pendente"
	var publicacao := "pendente"
	match estado:
		"em_preparacao":
			build = "concluido"
		"pronta_para_deploy", "deploy_em_andamento":
			build = "concluido"
			testes = "concluido"
		"falha_publicacao":
			build = "concluido"
			testes = "concluido"
			publicacao = "falhou"
			if bool(r.get("falha_critica", false)):
				testes = "falhou"
				publicacao = "pendente"
		"publicada", "em_sustentacao", "rollback_em_andamento", "rollback_concluido":
			build = "concluido"
			testes = "concluido"
			publicacao = "concluido"
	r["pipeline"] = [
		{"nome": "Build", "estado": build},
		{"nome": "Testes", "estado": testes},
		{"nome": "Produção", "estado": publicacao},
	]


# ---------- 3A: criação e sincronização ----------

static func _inicializar(s: GameState) -> Dictionary:
	if s.trabalho.has("entregas"):
		return s.trabalho["entregas"]
	var contrato := str(s.trabalho.get("vinculo", s.emprego.get("candidatura", "emprego")))
	var empresa := str(s.emprego.get("empresa_id", ""))
	if empresa.is_empty():
		for c: Dictionary in s.candidaturas:
			if str(c.get("id", "")) == contrato:
				empresa = str(c.get("empresa_id", ""))
				break
	if empresa.is_empty():
		empresa = str(s.emprego.get("empresa", ""))
	var e := {
		"contrato_id": contrato, "empresa_id": empresa,
		"revisao": 0, "sequencia": 0, "atual": "", "releases": {}, "ordem": [],
		"bugs": {}, "carregados": [], "pendente": {}, "correcao": {},
		"sustentacao": {}, "historico_producao": [],
		"divida": -1, "cobertura": -1, "refinamento": false,
		"aviso": "",
	}
	# A empresa já tinha um sistema no ar antes deste contrato.
	e["producao"] = _com_vinculo(e, {
		"release_id": "", "versao": "v1.0.0", "versao_anterior": "", "release_anterior_id": "",
		"estrategia": "", "resultado": "inicial", "bugs": [], "exposicao_inicial": 100,
		"exposicao": 100, "servico": "estavel", "anterior": {},
	})
	s.trabalho["entregas"] = e
	return e


static func sincronizar(s: GameState) -> void:
	if not ativa(s):
		return
	if str(s.trabalho.get("vinculo", "")) != str(s.emprego.get("candidatura", "emprego")):
		return
	var e := _inicializar(s)
	_atualizar_bugs(s, e)
	if not (e["pendente"] as Dictionary).is_empty():
		return
	var r := atual(s)
	var numero := int(s.trabalho.get("sprint_numero", 1))
	if r.is_empty():
		_criar(s, e, false)
	elif int(r["sprint"]) != numero:
		_arquivar(s, e)
		_criar(s, e, false)
	r = atual(s)
	if str(r["estado"]) in ["em_desenvolvimento", "em_preparacao", "pronta_para_deploy", "falha_publicacao"]:
		_atualizar_escopo(s, e, r)
	_verificar_correcao(s, e)


static func _atualizar_bugs(s: GameState, e: Dictionary) -> void:
	var bugs: Dictionary = e["bugs"]
	for c: Dictionary in s.trabalho.get("sprint", {}).get("tarefas", []):
		if str(c.get("tipo", "")) != "bug":
			continue
		var codigo := str(c.get("codigo", ""))
		if codigo.is_empty():
			continue
		var corrigido := str(c.get("etapa", "")) == "concluida"
		if not bugs.has(codigo):
			bugs[codigo] = _com_vinculo(e, {
				"codigo": codigo, "quantidade": int(c.get("pontos", 1)),
				"feature": str(c.get("feature", "")), "titulo": str(c.get("titulo", "")),
				"corrigido": corrigido, "publicado": false, "correcao_publicada": false,
			})
		else:
			bugs[codigo]["corrigido"] = corrigido


static func _criar(s: GameState, e: Dictionary, corretiva: bool, origem: Dictionary = {}) -> Dictionary:
	e["sequencia"] = int(e["sequencia"]) + 1
	var seq := int(e["sequencia"])
	var numero := int(s.trabalho.get("sprint_numero", 1))
	var cfg := dados()
	var ordem: Array = cfg["ordem_cenarios"]
	var cenario_id := str(ordem[posmod(numero - 1, ordem.size())])
	if corretiva and not origem.is_empty():
		cenario_id = str(origem["cenario_id"])
	var cenario: Dictionary = (cfg["cenarios"][cenario_id] as Dictionary).duplicate(true)

	# Dívida e cobertura acompanham o contrato; cada cenário novo traz sua base,
	# preservando as melhorias acumuladas pelas atividades complementares.
	var divida := maxi(0, int(cenario["divida"]) - int(e.get("divida_reduzida", 0)))
	var cobertura := mini(100, int(cenario["cobertura"]) + int(e.get("cobertura_ganha", 0)))
	cenario["divida"] = divida
	cenario["cobertura"] = cobertura
	if bool(e.get("refinamento", false)):
		cenario["complexidade"] = maxi(0, int(cenario["complexidade"]) - 1)
		e["refinamento"] = false

	var versao := "v1.%d.0" % numero
	if corretiva:
		var patches := 1
		for id in e["ordem"]:
			if int(e["releases"][id]["sprint"]) == numero and bool(e["releases"][id].get("corretiva", false)):
				patches += 1
		versao = "v1.%d.%d" % [numero, patches]
	if corretiva and ContinuidadeExpediente.ativa():
		versao = _versao_livre(e, numero)
	var id_release := "release:%s:%d" % [str(e["contrato_id"]), seq]
	var prod: Dictionary = e["producao"]
	var r := _com_vinculo(e, {
		"id": id_release, "versao": versao, "empresa_nome": str(s.emprego.get("empresa", "")),
		"sprint": numero, "estado": "em_desenvolvimento", "cenario_id": cenario_id, "cenario": cenario,
		"escopo": [], "tickets": [], "bugs_conhecidos": [], "correcoes": [],
		"tentativas": [], "historico": [], "estrategia": "",
		"versao_anterior": str(prod["versao"]), "release_anterior_id": str(prod["release_id"]),
		"autorizacao_excepcional": {}, "adiada_ate": 0, "corretiva": corretiva,
		"arquivada": false, "publicada": false, "falha_critica": false,
		"bonus_recuperacao": 0, "bonus_revisao": 0, "pipeline": [],
		"tickets_base": [],
	})
	if corretiva and not origem.is_empty():
		r["tickets_base"] = (origem["tickets"] as Array).duplicate(true)
		r["origem_release"] = str(origem["id"])
	if int(e.get("bonus_eventos_proximo", 0)) != 0:
		r["bonus_eventos"] = int(e["bonus_eventos_proximo"])
		e.erase("bonus_eventos_proximo")
	e["releases"][id_release] = r
	(e["ordem"] as Array).append(id_release)
	e["atual"] = id_release
	_pipeline(r)
	_atualizar_escopo(s, e, r)
	if corretiva and _atividades_concluidas(s):
		transicionar(s, r, "em_preparacao", "release corretiva")
	return r


static func _versao_livre(e: Dictionary, numero: int) -> String:
	var usadas: Array = []
	for id in e["ordem"]:
		usadas.append(str(e["releases"][id]["versao"]))
	var patch := 1
	while usadas.has("v1.%d.%d" % [numero, patch]):
		patch += 1
	return "v1.%d.%d" % [numero, patch]


static func tickets_sem_release(s: GameState) -> int:
	var e := estado_entrega(s)
	if e.is_empty():
		return 0
	var n := 0
	for c: Dictionary in s.trabalho.get("sprint", {}).get("tarefas", []):
		if str(c.get("tipo", "atividade")) in ["bug", QuadroSprint.TIPO_DEPLOY] or str(c.get("etapa", "")) != "concluida":
			continue
		if not _ticket_publicado(e, str(c.get("codigo", c.get("id", "")))):
			n += 1
	return n


## Continuidade (ADR 0039): nova release na mesma sprint, preservando as anteriores.
static func abrir_ciclo(s: GameState, ciclo: int) -> Dictionary:
	var e := estado_entrega(s)
	var r := atual(s)
	if e.is_empty() or r.is_empty():
		return {}
	if str(r["estado"]) in ["em_desenvolvimento", "em_preparacao", "pronta_para_deploy"]:
		r["ciclo"] = ciclo
		_atualizar_escopo(s, e, r)
		return r
	if str(r["estado"]) == "publicada":
		transicionar(s, r, "em_sustentacao", "novo ciclo de trabalho")
	var versao := _versao_livre(e, int(s.trabalho.get("sprint_numero", 1)))
	e["carregados"] = []
	var nova := _criar(s, e, false)
	nova["versao"] = versao
	nova["ciclo"] = ciclo
	e["revisao"] = int(e["revisao"]) + 1
	return nova


static func _atividades_concluidas(s: GameState) -> bool:
	var sprint: Dictionary = s.trabalho.get("sprint", {})
	return QuadroSprint.eh_v2(sprint) and QuadroSprint.meta_cumprida(sprint)


static func _atualizar_escopo(s: GameState, e: Dictionary, r: Dictionary) -> void:
	var sprint: Dictionary = s.trabalho["sprint"]
	var tickets: Dictionary = {}
	for lista: Array in [r.get("tickets_base", []), e.get("carregados", [])]:
		for t: Dictionary in lista:
			tickets[str(t["codigo"])] = t.duplicate(true)
	var escopo: Dictionary = {}
	for t: Dictionary in tickets.values():
		var fid := str(t.get("feature", ""))
		if not fid.is_empty() and not escopo.has(fid):
			escopo[fid] = _com_vinculo(e, {"id": fid, "nome": str(t.get("feature_nome", fid))})
	for c: Dictionary in sprint.get("tarefas", []):
		var tipo := str(c.get("tipo", "atividade"))
		if tipo in ["bug", QuadroSprint.TIPO_DEPLOY] or str(c.get("etapa", "")) != "concluida":
			continue
		var codigo := str(c.get("codigo", c.get("id", "")))
		if _ticket_publicado(e, codigo) and not tickets.has(codigo):
			continue
		var fid := str(c.get("feature", ""))
		var f := QuadroSprint.feature(sprint, fid)
		var nome := str(f.get("nome", fid))
		tickets[codigo] = _com_vinculo(e, {
			"codigo": codigo, "titulo": str(c.get("titulo", "")), "pontos": int(c.get("pontos", 0)),
			"feature": fid, "feature_nome": nome,
		})
		if not fid.is_empty():
			escopo[fid] = _com_vinculo(e, {"id": fid, "nome": nome})

	var conhecidos: Array = []
	var correcoes: Array = []
	for codigo: String in e["bugs"]:
		var b: Dictionary = e["bugs"][codigo]
		if not bool(b["corrigido"]):
			conhecidos.append(_com_vinculo(e, {
				"codigo": codigo, "quantidade": int(b["quantidade"]),
				"feature": str(b["feature"]), "titulo": str(b["titulo"]),
			}))
		elif not bool(b["correcao_publicada"]):
			correcoes.append(codigo)

	var novos_tickets: Array = tickets.values()
	var mudou := JSON.stringify(r["tickets"]) != JSON.stringify(novos_tickets) \
		or JSON.stringify(r["bugs_conhecidos"]) != JSON.stringify(conhecidos) \
		or JSON.stringify(r["correcoes"]) != JSON.stringify(correcoes)
	r["tickets"] = novos_tickets
	r["escopo"] = escopo.values()
	r["bugs_conhecidos"] = conhecidos
	r["correcoes"] = correcoes
	if mudou:
		var autorizacao: Dictionary = r.get("autorizacao_excepcional", {})
		if not autorizacao.is_empty() and autorizacao.get("bugs", []) != _codigos(conhecidos):
			r["autorizacao_excepcional"] = {}
		if str(r["estado"]) == "pronta_para_deploy":
			transicionar(s, r, "em_preparacao", "escopo alterado")
	if not _atividades_concluidas(s) and str(r["estado"]) in ["em_preparacao", "pronta_para_deploy"]:
		transicionar(s, r, "em_desenvolvimento", "atividades pendentes")


static func _ticket_publicado(e: Dictionary, codigo: String) -> bool:
	# Um ticket revertido volta a fazer parte da próxima release.
	var ultimo := ""
	for id in e["ordem"]:
		var r: Dictionary = e["releases"][id]
		if not bool(r.get("publicada", false)):
			continue
		for t: Dictionary in r["tickets"]:
			if str(t["codigo"]) == codigo:
				ultimo = "revertido" if str(r["estado"]) == "rollback_concluido" else "publicado"
	return ultimo == "publicado"


static func _codigos(lista: Array) -> Array:
	var r: Array = []
	for x: Dictionary in lista:
		r.append(str(x["codigo"]))
	return r


static func soma_bugs(lista: Array) -> int:
	var n := 0
	for b: Dictionary in lista:
		n += int(b.get("quantidade", 0))
	return n


static func _arquivar(s: GameState, e: Dictionary) -> void:
	var r := atual(s)
	if r.is_empty():
		return
	var estado := str(r["estado"])
	if estado == "rollback_concluido":
		e["carregados"] = (r["tickets"] as Array).duplicate(true)
	elif not bool(r.get("publicada", false)):
		e["carregados"] = (r["tickets"] as Array).duplicate(true)
		r["arquivada"] = true
	else:
		e["carregados"] = []
		var carrega := s.trabalho.has("eventos_dinamicos") or s.trabalho.has("continuidade")
		if carrega and int(r["sprint"]) != int(s.trabalho.get("sprint_numero", 1)):
			e["carregados"] = (r.get("carregados_apos_publicacao", []) as Array).duplicate(true)
		elif carrega:
			var sprint: Dictionary = s.trabalho.get("sprint", {})
			for c: Dictionary in sprint.get("tarefas", []):
				if str(c.get("tipo", "atividade")) in ["bug", QuadroSprint.TIPO_DEPLOY] or str(c.get("etapa", "")) != "concluida":
					continue
				var codigo := str(c.get("codigo", ""))
				if codigo.is_empty() or _ticket_publicado(e, codigo):
					continue
				var fid := str(c.get("feature", ""))
				(e["carregados"] as Array).append(_com_vinculo(e, {
					"codigo": codigo, "titulo": str(c.get("titulo", "")), "pontos": int(c.get("pontos", 0)),
					"feature": fid, "feature_nome": str(QuadroSprint.feature(sprint, fid).get("nome", fid)),
				}))
			r["carregados_apos_publicacao"] = (e["carregados"] as Array).duplicate(true)


## Chamada antes de a sprint seguinte substituir a atual.
static func encerrar_sprint(s: GameState) -> void:
	var e := estado_entrega(s)
	if e.is_empty():
		return
	_atualizar_bugs(s, e)
	if not (e["pendente"] as Dictionary).is_empty():
		concluir_pendente(s)
	var r := atual(s)
	if not r.is_empty() and str(r["estado"]) in ["em_desenvolvimento", "em_preparacao", "pronta_para_deploy", "falha_publicacao"]:
		_atualizar_escopo(s, e, r)
	_arquivar(s, e)


static func indicadores(s: GameState) -> Dictionary:
	var sprint: Dictionary = s.trabalho.get("sprint", {})
	var ind := QuadroSprint.indicadores(sprint)
	var e := estado_entrega(s)
	var abertos := 0
	var corrigidos := 0
	if e.is_empty():
		for c: Dictionary in sprint.get("tarefas", []):
			if str(c.get("tipo", "")) == "bug":
				if str(c.get("etapa", "")) == "concluida":
					corrigidos += int(c.get("pontos", 0))
				else:
					abertos += int(c.get("pontos", 0))
	else:
		for b: Dictionary in e["bugs"].values():
			if bool(b["corrigido"]):
				corrigidos += int(b["quantidade"])
			else:
				abertos += int(b["quantidade"])
	var r := atual(s)
	ind["bugs_abertos"] = abertos
	ind["bugs_corrigidos"] = corrigidos
	ind["bugs_producao"] = soma_bugs(e.get("producao", {}).get("bugs", []))
	ind["dias_restantes"] = maxi(0, int(sprint.get("dias", 10)) - int(sprint.get("decorridos", 0)))
	if QuadroSprint.corrida(sprint):
		var decorridos := clampi(s.dia - int(sprint["inicio_dia"]), 0, int(sprint["dias"]))
		var jornada: Dictionary = s.trabalho.get("jornada", {})
		if s.dia >= int(sprint["inicio_dia"]) and int(jornada.get("dia", 0)) == s.dia and bool(jornada.get("fechada", false)) and Trabalho.dia_util(s):
			decorridos = clampi(decorridos + 1, 0, int(sprint["dias"]))
		ind["dias_restantes"] = maxi(0, int(sprint["dias"]) - decorridos)
	ind["estado_release"] = str(r.get("estado", ""))
	return ind


# ---------- Tempo ----------

static func bloqueio(s: GameState, minutos: int = 0, energia: int = 0, do_evento: bool = false) -> String:
	if not do_evento and s != null and s.trabalho.has("eventos_dinamicos"):
		if not EventosDinamicos.decisao_obrigatoria(s).is_empty():
			return "Há uma decisão pendente em Eventos e incidentes."
		if not (EventosDinamicos.estado(s).get("pendente", {}) as Dictionary).is_empty():
			return "Há uma ação interrompida pela daily. Conclua a reunião."
	if not ativa(s):
		return "O ciclo de entregas está desligado."
	if not s.fim_de_jogo.is_empty():
		return "A partida terminou."
	if str(s.trabalho.get("vinculo", "")) != str(s.emprego.get("candidatura", "emprego")):
		return "O contrato mudou."
	if not Progressao.ativa(s) or Progressao.gate_pendente(s):
		return "Conclua a distribuição inicial da Evolução."
	var j: Dictionary = s.trabalho.get("jornada", {})
	if not Trabalho.dia_util(s) or int(j.get("dia", 0)) != s.dia or not bool(j.get("iniciou", false)) \
			or bool(j.get("fechada", false)) or str(j.get("fase", "")) != "quadro":
		return "É preciso estar no quadro durante o expediente."
	var agenda: Dictionary = j.get("agenda_daily", {})
	if str(agenda.get("status", "")) in ["convocada", "em_andamento"]:
		return "A daily vem primeiro."
	if j.has("saldo_acao") or not (estado_entrega(s).get("pendente", {}) as Dictionary).is_empty():
		return "Há uma ação interrompida pela daily. Conclua a reunião."
	if not (j.get("desafio", {}) as Dictionary).is_empty():
		return "Conclua ou encerre o desafio aberto antes de continuar."
	if EnergiaAtividade.ativa():
		if energia > 0:
			var sem_energia := EnergiaAtividade.motivo(s, EnergiaAtividade.efetivo(s, energia, minutos))
			if not sem_energia.is_empty():
				return sem_energia
	elif energia > 0 and (s.energia < 10 or s.energia < energia):
		return "Energia insuficiente. Faça uma pausa ou almoce."
	var necessario := minutos
	var chamada := Trabalho.minuto_da_chamada(s)
	if minutos > 0 and chamada >= 0 and s.minuto < chamada and s.minuto + minutos > chamada:
		necessario += Trabalho.DURACAO_DAILY
	var limite := int(Trabalho.horario(s)["fim"])
	if EnergiaAtividade.ativa() and JornadaFlexivel.em_hora_extra(s):
		limite = GameClock.FIM_DIA
	if s.minuto >= limite or s.minuto + necessario > mini(limite, GameClock.FIM_DIA):
		return "Não há tempo suficiente até o fim do expediente."
	return ""


static func _tempo(chave: String) -> int:
	return int(dados()["tempos"][chave])


static func _energia(chave: String) -> int:
	if EnergiaAtividade.ativa():
		return EnergiaAtividade.base_release(chave)
	return int(dados()["energia"][chave])


static func energia_sustentacao(s: GameState, id: String) -> int:
	if not EnergiaAtividade.ativa():
		return _energia("sustentacao")
	if id == "correcao_bugs":
		var i := _primeiro_bug(s)
		if i >= 0:
			var card: Dictionary = s.trabalho["sprint"]["tarefas"][i]
			return EnergiaAtividade.base_etapa(s, card, Trabalho.desafio(s, i))
	return EnergiaAtividade.base_sustentacao(id)


## O D20 desconta a energia direto; com a continuidade, o valor já leva a hora extra.
static func _energia_d20(s: GameState, chave: String, minutos: int) -> int:
	if EnergiaAtividade.ativa():
		return EnergiaAtividade.efetivo(s, _energia(chave), minutos)
	return _energia(chave)


## Ação sem D20. Se a daily interromper, o efeito espera o restante do tempo.
static func _acao_com_tempo(s: GameState, tipo: String, minutos: int, energia: int, parametros: Dictionary = {}) -> Dictionary:
	var motivo := bloqueio(s, minutos, energia)
	if not motivo.is_empty():
		return _erro(motivo)
	var e := estado_entrega(s)
	var r := atual(s)
	e["pendente"] = _com_vinculo(e, {"tipo": tipo, "release_id": str(r["id"]), "parametros": parametros.duplicate(true)})
	e["revisao"] = int(e["revisao"]) + 1
	var eventos: Array[String] = []
	e["executando"] = true
	if minutos > 0:
		eventos.append_array(Trabalho.gastar_tempo_entrega(s, minutos, energia, 0))
	e.erase("executando")
	_finalizar_se_possivel(s)
	return _ok(eventos)


static func _finalizar_se_possivel(s: GameState) -> void:
	var e := estado_entrega(s)
	if e.is_empty() or (e["pendente"] as Dictionary).is_empty() or bool(e.get("executando", false)):
		return
	var j: Dictionary = s.trabalho.get("jornada", {})
	if j.has("saldo_acao"):
		return
	concluir_pendente(s)


## Chamada por Trabalho.atualizar depois de retomar o saldo da daily.
static func retomar(s: GameState) -> void:
	var e := estado_entrega(s)
	if e.is_empty() or (e.get("pendente", {}) as Dictionary).is_empty():
		return
	_finalizar_se_possivel(s)


static func concluir_pendente(s: GameState) -> void:
	var e := estado_entrega(s)
	if e.is_empty():
		return
	var p: Dictionary = e.get("pendente", {})
	if p.is_empty():
		return
	e["pendente"] = {}
	var r := release(s, str(p["release_id"]))
	if r.is_empty():
		return
	var tipo := str(p["tipo"])
	var par: Dictionary = p.get("parametros", {})
	match tipo:
		"preparar":
			transicionar(s, r, "em_preparacao", "preparação")
			e["aviso"] = "Release em preparação. Escolha uma estratégia."
		"deploy":
			_concluir_deploy(s, e, r, p)
		"rollback":
			_concluir_rollback(s, e, r, p)
		"investigar":
			r["bonus_recuperacao"] = int(dados()["modificadores"]["recuperacao"])
			if str(r["estado"]) == "falha_publicacao":
				transicionar(s, r, "em_preparacao", "investigação")
			elif str(r["estado"]) == "em_sustentacao":
				r["rollback_liberado"] = true
				e["producao"]["servico"] = "estavel"
			e["aviso"] = mensagem("investigar")
		"corrigir":
			e["correcao"] = {}
			r["bonus_recuperacao"] = int(dados()["modificadores"]["recuperacao"])
			e["aviso"] = "Causa da reversão corrigida. Os bugs conhecidos continuam nos próprios cards."
		"adiar":
			r["adiada_ate"] = s.dia + 1
			if str(r["estado"]) == "pronta_para_deploy":
				transicionar(s, r, "em_preparacao", "publicação adiada")
			(r["historico"] as Array).append(_com_vinculo(e, {"de": str(r["estado"]), "para": str(r["estado"]), "dia": s.dia, "minuto": s.minuto, "motivo": "adiamento", "exposicao_nova": 0}))
			e["aviso"] = mensagem("adiar")
		"expandir":
			var prod: Dictionary = e["producao"]
			prod["exposicao"] = 100
			for b: Dictionary in prod["bugs"]:
				b["exposicao"] = 100
			r["exposicao_ampliada"] = true
			(e["historico_producao"] as Array).append(_com_vinculo(e, {"tipo": "expansao", "release_id": str(r["id"]), "versao": str(r["versao"]), "dia": s.dia, "exposicao": 100}))
			e["aviso"] = mensagem("expandir")
		"sustentacao":
			_concluir_sustentacao(s, e, r, str(par.get("atividade", "")))
	e["revisao"] = int(e["revisao"]) + 1
	if ativa(s):
		sincronizar(s)


# ---------- Operações ----------

## Ponto único de entrada. A revisão impede que um clique repetido execute outra ação.
static func executar(s: GameState, operacao: String, parametros: Dictionary = {}, revisao: int = -1, dado_teste: int = 0) -> Dictionary:
	if not ativa(s):
		return _erro("O ciclo de entregas está desligado.")
	sincronizar(s)
	var e := estado_entrega(s)
	if e.is_empty():
		return _erro("Nenhuma release disponível.")
	if revisao >= 0 and revisao != int(e["revisao"]):
		return _erro("Esta ação já foi processada ou a tela mudou.")
	var r := atual(s)
	if parametros.has("release_id") and str(parametros["release_id"]) != str(r["id"]):
		return _erro("A release mudou. Abra a tela novamente.")
	match operacao:
		"preparar":
			if str(r["estado"]) != "em_desenvolvimento":
				return _erro("Esta release não está em desenvolvimento.")
			if not _atividades_concluidas(s):
				return _erro("Conclua todas as atividades planejadas antes de preparar a release.")
			return _acao_com_tempo(s, "preparar", _tempo("preparar"), _energia("preparacao"))
		"confirmar":
			return _confirmar(s, e, r, str(parametros.get("estrategia", "")))
		"voltar_preparacao":
			var motivo := bloqueio(s)
			if not motivo.is_empty():
				return _erro(motivo)
			if str(r["estado"]) != "pronta_para_deploy":
				return _erro("A release não está pronta para deploy.")
			transicionar(s, r, "em_preparacao", "mudança de estratégia")
			e["revisao"] = int(e["revisao"]) + 1
			return _ok()
		"adiar":
			if str(r["estado"]) not in ["em_preparacao", "pronta_para_deploy"]:
				return _erro("Só é possível adiar uma release em preparação.")
			if int(r.get("adiada_ate", 0)) > s.dia:
				return _erro("A publicação já foi adiada.")
			return _acao_com_tempo(s, "adiar", _tempo("adiar"), 0)
		"deploy":
			return _iniciar_deploy(s, e, r, dado_teste)
		"investigar":
			return _investigar(s, e, r)
		"corrigir":
			if (e["correcao"] as Dictionary).is_empty():
				return _erro("Não há correção pendente.")
			if str(r["estado"]) not in ["em_desenvolvimento", "em_preparacao", "pronta_para_deploy", "falha_publicacao", "rollback_concluido"]:
				return _erro("A correção não está disponível neste estado.")
			return _acao_com_tempo(s, "corrigir", _tempo("corrigir"), _energia("recuperacao"))
		"rollback":
			return _iniciar_rollback(s, e, r, dado_teste)
		"sustentacao_iniciar":
			var motivo := bloqueio(s)
			if not motivo.is_empty():
				return _erro(motivo)
			if str(r["estado"]) != "publicada":
				return _erro("Só uma release publicada entra em sustentação.")
			transicionar(s, r, "em_sustentacao", "acompanhamento")
			e["revisao"] = int(e["revisao"]) + 1
			return _ok()
		"nova_release":
			return _nova_corretiva(s, e, r)
		"ciclo":
			if not ContinuidadeExpediente.ciclo_ativo(s) or str(r["estado"]) not in ["publicada", "em_sustentacao"] or tickets_sem_release(s) == 0:
				return _erro("Nenhuma release disponível.")
			var motivo_ciclo := bloqueio(s)
			if not motivo_ciclo.is_empty():
				return _erro(motivo_ciclo)
			abrir_ciclo(s, ContinuidadeExpediente.ciclo(s))
			return _ok()
		"expandir":
			if bool(r.get("autorizacao_excepcional", {}).get("limitada", false)) and not (e["producao"]["bugs"] as Array).is_empty():
				return _erro("A exposição continua limitada enquanto os bugs autorizados estiverem em produção.")
			if str(r["estado"]) not in ["publicada", "em_sustentacao"] or str(e["producao"]["release_id"]) != str(r["id"]):
				return _erro("Esta release não está ativa em produção.")
			if int(e["producao"]["exposicao"]) >= 100:
				return _erro("A release já está exposta a todos os usuários.")
			return _acao_com_tempo(s, "expandir", _tempo("expandir"), 0)
		"atividade":
			return _iniciar_sustentacao(s, e, r, str(parametros.get("atividade", "")))
	return _erro("Operação desconhecida.")


## Estrutura para o lote 4. Não há evento do PO neste lote.
static func autorizar_publicacao_excepcional(s: GameState, release_id: String, origem: String, motivo: String) -> Dictionary:
	if not ativa(s):
		return _erro("O ciclo de entregas está desligado.")
	sincronizar(s)
	var r := atual(s)
	if r.is_empty() or str(r["id"]) != release_id:
		return _erro("Release indisponível.")
	if str(r["estado"]) not in ["em_preparacao", "pronta_para_deploy"]:
		return _erro("A autorização excepcional exige uma release em preparação.")
	if origem.strip_edges().is_empty() or motivo.strip_edges().is_empty():
		return _erro("Informe a origem e o motivo da publicação excepcional.")
	if (r["bugs_conhecidos"] as Array).is_empty():
		return _erro("A release não tem bugs conhecidos.")
	var e := estado_entrega(s)
	r["autorizacao_excepcional"] = _com_vinculo(e, {
		"release_id": release_id, "origem": origem, "motivo": motivo,
		"bugs": _codigos(r["bugs_conhecidos"]), "dia": s.dia,
	})
	e["revisao"] = int(e["revisao"]) + 1
	return _ok()


static func motivo_qualidade(r: Dictionary) -> String:
	var bugs: Array = r.get("bugs_conhecidos", [])
	if bugs.is_empty():
		return ""
	var a: Dictionary = r.get("autorizacao_excepcional", {})
	if not a.is_empty() and str(a.get("release_id", "")) == str(r.get("id", "")) and a.get("bugs", []) == _codigos(bugs):
		return ""
	return "Corrija os bugs conhecidos antes de publicar. A publicação excepcional exige autorização."


static func _motivo_publicacao(s: GameState, e: Dictionary, r: Dictionary) -> String:
	var q := motivo_qualidade(r)
	if not q.is_empty():
		return q
	if int(r.get("adiada_ate", 0)) > s.dia:
		return "Publicação adiada até o próximo dia."
	if not (e["correcao"] as Dictionary).is_empty():
		return "Corrija a causa da reversão antes da próxima publicação."
	if _tentativas_hoje(r, "deploy", s.dia) >= int(dados()["limites"]["tentativas_deploy_por_dia"]):
		return "Limite de tentativas de deploy de hoje atingido."
	return ""


static func _tentativas_hoje(r: Dictionary, tipo: String, dia: int) -> int:
	var n := 0
	for t: Dictionary in r.get("tentativas", []):
		if str(t.get("tipo", "")) == tipo and int(t.get("dia", 0)) == dia:
			n += 1
	return n


static func _confirmar(s: GameState, e: Dictionary, r: Dictionary, estrategia: String) -> Dictionary:
	if str(r["estado"]) != "em_preparacao":
		return _erro("Prepare a release antes de confirmar a estratégia.")
	if estrategia == "adiar":
		return executar(s, "adiar")
	var motivo := bloqueio(s)
	if motivo.is_empty():
		motivo = _motivo_publicacao(s, e, r)
	if not motivo.is_empty():
		return _erro(motivo)
	var op := estrategia_info(s, r, estrategia)
	if bool(r.get("autorizacao_excepcional", {}).get("limitada", false)) \
			and not EventosDinamicos.estrategias_limitadas(s, r).has(estrategia):
		return _erro("A autorização negociada com o PO exige canary ou feature flags com exposição limitada.")
	if not bool(op.get("disponivel", false)):
		return _erro(str(op.get("motivo", "Estratégia indisponível.")))
	r["estrategia"] = estrategia
	transicionar(s, r, "pronta_para_deploy", "estratégia confirmada")
	e["revisao"] = int(e["revisao"]) + 1
	e["aviso"] = "Release pronta para deploy. A produção ainda não mudou."
	return _ok()


# ---------- 3B: estratégias e D20 ----------

static func _registro_sprint(e: Dictionary, numero: int) -> Dictionary:
	return e.get("sustentacao", {}).get(str(numero), {"usadas": [], "efeitos": {}})


static func _condicao(s: GameState, r: Dictionary, c: Dictionary, condicao: String) -> bool:
	match condicao:
		"sempre":
			return true
		"servidor_unico":
			return int(c["instancias"]) == 1
		"cobertura_alta":
			return int(c["cobertura"]) >= 80
		"cobertura_baixa":
			return int(c["cobertura"]) < 70
		"migracao":
			return str(c["migracao"]) != "nenhuma"
		"compativel":
			return bool(c["versoes_compativeis"])
		"incompativel":
			return not bool(c["versoes_compativeis"])
		"divida_alta":
			return int(c["divida"]) >= 2
		"monitoramento":
			return bool(c["monitoramento"]) or bool(_registro_sprint(estado_entrega(s), int(s.trabalho.get("sprint_numero", 1))).get("efeitos", {}).get("monitoramento", false))
		"complexo":
			return int(c["complexidade"]) >= 2
		"bugs":
			return not (r["bugs_conhecidos"] as Array).is_empty()
		"rollback":
			return bool(c["rollback"])
	return false


static func monitoramento_ativo(s: GameState, r: Dictionary) -> bool:
	return _condicao(s, r, r["cenario"], "monitoramento")


static func estrategia_info(s: GameState, r: Dictionary, id: String) -> Dictionary:
	var catalogo: Dictionary = dados()["estrategias"]
	if r.is_empty() or not catalogo.has(id):
		return {"disponivel": false, "motivo": "Estratégia desconhecida."}
	var base: Dictionary = catalogo[id]
	var c: Dictionary = r["cenario"]
	var disponivel: bool = (c["estrategias"] as Array).has(id)
	var exposicao := int(c.get("exposicoes", {}).get(id, base["exposicao"]))
	var final := int(base["exposicao_final"])
	if id in ["canary", "feature_flags"]:
		final = exposicao
	var mods: Array = []
	for regra: Dictionary in base["regras"]:
		if _condicao(s, r, c, str(regra["quando"])):
			mods.append({"nome": str(regra["nome"]), "valor": int(regra["valor"])})
	var feature_flag := ""
	if id == "feature_flags" and not (r["escopo"] as Array).is_empty():
		feature_flag = str(r["escopo"][0]["id"])
	var expostos := 0
	var maior := 0
	for b: Dictionary in r["bugs_conhecidos"]:
		var ex := exposicao
		if id == "rolling":
			ex = final
		elif id == "feature_flags" and str(b["feature"]) != feature_flag:
			ex = 100
		expostos += int(b["quantidade"])
		maior = maxi(maior, ex)
	return {
		"id": id, "nome": str(base["nome"]), "icone": str(base.get("icone", "dado")),
		"descricao": str(base["descricao"]), "tempo": int(base["tempo"]),
		"disponivel": disponivel,
		"motivo": "" if disponivel else "Indisponível na infraestrutura deste cenário.",
		"exposicao": exposicao, "exposicao_final": final, "modificadores": mods,
		"feature_flag": feature_flag, "bugs_expostos": expostos, "maior_exposicao_bug": maior,
	}


static func estrategias(s: GameState, r: Dictionary) -> Array:
	var lista: Array = []
	for id: String in dados()["estrategias"]:
		lista.append(estrategia_info(s, r, id))
	return lista


static func _vinculos(e: Dictionary, r: Dictionary) -> Dictionary:
	return {
		"empresa_id": str(e["empresa_id"]), "contrato_id": str(e["contrato_id"]),
		"sprint_id": str(int(r["sprint"])), "release_id": str(r["id"]),
	}


static func montar_deploy(s: GameState, r: Dictionary = {}) -> Dictionary:
	if r.is_empty():
		r = atual(s)
	if r.is_empty():
		return {}
	var e := estado_entrega(s)
	var c: Dictionary = r["cenario"]
	var cfg := dados()
	var mods: Array = []
	if int(c["divida"]) >= 3:
		mods.append({"nome": "Dívida técnica acumulada", "valor": int(cfg["modificadores"]["divida_alta"])})
	if not (r["bugs_conhecidos"] as Array).is_empty():
		mods.append({"nome": "Bugs conhecidos", "valor": int(cfg["modificadores"]["bugs"])})
	if bool(s.trabalho.get("manual", false)):
		mods.append({"nome": "Manual do time lido", "valor": int(cfg["modificadores"]["manual"])})
	if int(r.get("bonus_recuperacao", 0)) != 0:
		mods.append({"nome": "Recuperação após a falha", "valor": int(r["bonus_recuperacao"])})
	if int(r.get("bonus_revisao", 0)) != 0:
		mods.append({"nome": "Code review", "valor": int(r["bonus_revisao"])})
	if int(r.get("bonus_eventos", 0)) != 0:
		mods.append({"nome": "Preparação durante o expediente", "valor": int(r["bonus_eventos"])})
	var opcoes: Dictionary = {}
	for info: Dictionary in estrategias(s, r):
		if bool(info["disponivel"]) and str(info["id"]) != "adiar":
			opcoes[str(info["id"])] = {
				"nome": str(info["nome"]), "icone": str(info["icone"]), "modificador": 0,
				"modificadores": (info["modificadores"] as Array).duplicate(true),
				"tempo": int(info["tempo"]), "exposicao": "%d%%" % int(info["exposicao"]),
			}
	var padrao := str(r.get("estrategia", ""))
	if not opcoes.has(padrao):
		padrao = str(opcoes.keys()[0]) if not opcoes.is_empty() else ""
	var dificuldade := int(cfg["dificuldade"]["deploy"])
	if str(c["migracao"]) != "nenhuma":
		dificuldade += int(cfg["dificuldade"]["migracao"])
	var energia := _energia_d20(s, "deploy", int(opcoes.get(padrao, {}).get("tempo", 15)))
	return {
		"id": "deploy_release", "tipo": "operacional", "flag": FLAG,
		"titulo": "Deploy %s" % str(r["versao"]), "descricao": str(c["descricao"]),
		"habilidade": "devops", "dificuldade": dificuldade, "tempo": 15,
		"modificadores": mods, "estrategias": opcoes, "estrategia_padrao": padrao,
		"vinculos": _vinculos(e, r), "respeitar_daily": true,
		"consequencias": {
			"falha_critica": {"energia": -energia, "estresse": 2, "descricao": "A publicação parou nos testes finais. A produção não mudou."},
			"falha": {"energia": -energia, "descricao": "A publicação parou antes de chegar à produção. A versão ativa não mudou."},
			"sucesso": {"energia": -energia, "descricao": "A versão foi publicada com o conteúdo que tinha."},
			"sucesso_critico": {"energia": -energia, "descricao": "A publicação ocorreu sem intercorrências. Os defeitos existentes continuam no código."},
		},
	}


static func id_tentativa(r: Dictionary, tipo: String) -> String:
	return JSON.stringify([tipo, str(r.get("contrato_id", "")), str(r.get("id", "")), (r.get("tentativas", []) as Array).size() + 1])


static func motivo_deploy(s: GameState) -> String:
	var e := estado_entrega(s)
	var r := atual(s)
	if r.is_empty() or str(r["estado"]) != "pronta_para_deploy":
		return "A release precisa estar pronta para deploy."
	var motivo := _motivo_publicacao(s, e, r)
	if not motivo.is_empty():
		return motivo
	if bool(r.get("autorizacao_excepcional", {}).get("limitada", false)) \
			and not EventosDinamicos.estrategias_limitadas(s, r).has(str(r["estrategia"])):
		return "A autorização negociada com o PO exige canary ou feature flags com exposição limitada."
	var info := estrategia_info(s, r, str(r["estrategia"]))
	if not bool(info["disponivel"]):
		return str(info["motivo"])
	return bloqueio(s, int(info["tempo"]), _energia("deploy"))


static func _iniciar_deploy(s: GameState, e: Dictionary, r: Dictionary, dado_teste: int) -> Dictionary:
	var motivo := motivo_deploy(s)
	if not motivo.is_empty():
		return _erro(motivo)
	var estrategia := str(r["estrategia"])
	var info := estrategia_info(s, r, estrategia)
	var a := montar_deploy(s, r)
	var id := id_tentativa(r, "deploy")
	if not MotorD20.tentativa(s, id).is_empty():
		return _erro("Esta tentativa já foi registrada.")
	var reg := MotorD20.registrar(s, id, a, estrategia, dado_teste)
	if not bool(reg.get("ok", false)):
		return _erro(MotorD20.texto(str(reg.get("motivo", "invalida"))))
	transicionar(s, r, "deploy_em_andamento", estrategia)
	var t: Dictionary = reg["tentativa"]
	(r["tentativas"] as Array).append(_com_vinculo(e, {
		"id": id, "tipo": "deploy", "estrategia": estrategia, "dia": s.dia, "minuto": s.minuto,
		"resultado": str(t["resultado"]), "dado": int(t["dado"]), "total": int(t["total"]),
		"dificuldade": int(t["dificuldade"]), "concluida": false,
	}))
	r["bonus_recuperacao"] = 0
	r["bonus_revisao"] = 0
	r.erase("bonus_eventos")
	e["pendente"] = _com_vinculo(e, {
		"tipo": "deploy", "release_id": str(r["id"]), "tentativa_id": id,
		"estrategia": estrategia, "exposicao": int(info["exposicao"]),
		"exposicao_final": int(info["exposicao_final"]), "feature_flag": str(info["feature_flag"]),
	})
	return _aplicar_d20(s, e, id)


static func _aplicar_d20(s: GameState, e: Dictionary, id: String) -> Dictionary:
	e["revisao"] = int(e["revisao"]) + 1
	e["executando"] = true
	var ap := MotorD20.aplicar(s, id, s.trabalho)
	e.erase("executando")
	_finalizar_se_possivel(s)
	var eventos: Array[String] = []
	eventos.assign(ap.get("eventos", []))
	var resultado := _ok(eventos)
	resultado["tentativa"] = MotorD20.tentativa(s, id)
	return resultado


static func _registro_tentativa(r: Dictionary, id: String) -> Dictionary:
	for t: Dictionary in r["tentativas"]:
		if str(t["id"]) == id:
			return t
	return {}


static func _concluir_deploy(s: GameState, e: Dictionary, r: Dictionary, p: Dictionary) -> void:
	var id := str(p["tentativa_id"])
	var t := MotorD20.tentativa(s, id)
	var resultado := str(t["resultado"])
	var registro := _registro_tentativa(r, id)
	registro["concluida"] = true
	var prod: Dictionary = e["producao"]
	if resultado not in ["sucesso", "sucesso_critico"]:
		r["falha_critica"] = resultado == "falha_critica"
		transicionar(s, r, "falha_publicacao", resultado)
		registro["publicou"] = false
		registro["mensagem"] = mensagem("falha_critica" if resultado == "falha_critica" else "falha")
		e["aviso"] = registro["mensagem"]
		return

	var estrategia := str(p["estrategia"])
	var inicial := int(p["exposicao"])
	var final := int(p["exposicao_final"])
	var flag_feature := str(p.get("feature_flag", ""))
	var anteriores: Dictionary = {}
	for b: Dictionary in prod["bugs"]:
		anteriores[str(b["codigo"])] = b
	var publicados: Array = []
	for b: Dictionary in r["bugs_conhecidos"]:
		var ex := final
		if estrategia == "feature_flags":
			ex = inicial if str(b["feature"]) == flag_feature else 100
		# Um defeito que já estava em produção continua atingindo quem ficou na versão anterior.
		if anteriores.has(str(b["codigo"])):
			var antigo := int(anteriores[str(b["codigo"])].get("exposicao", 100))
			if estrategia in ["canary", "feature_flags"]:
				ex = maxi(ex, antigo)
		publicados.append(_com_vinculo(e, {
			"codigo": str(b["codigo"]), "quantidade": int(b["quantidade"]),
			"feature": str(b["feature"]), "titulo": str(b["titulo"]), "exposicao": ex,
		}))
		e["bugs"][str(b["codigo"])]["publicado"] = true
	for codigo: Variant in r["correcoes"]:
		if (e["bugs"] as Dictionary).has(str(codigo)):
			e["bugs"][str(codigo)]["correcao_publicada"] = true

	var anterior := prod.duplicate(true)
	anterior.erase("anterior")
	r["versao_anterior"] = str(prod["versao"])
	r["release_anterior_id"] = str(prod["release_id"])
	r["publicada"] = true
	r["falha_critica"] = false
	r["rollback_liberado"] = true
	r["exposicao_inicial"] = inicial
	r["feature_flag"] = flag_feature
	r["bugs_publicados"] = publicados.duplicate(true)
	e["producao"] = _com_vinculo(e, {
		"release_id": str(r["id"]), "versao": str(r["versao"]),
		"versao_anterior": str(prod["versao"]), "release_anterior_id": str(prod["release_id"]),
		"estrategia": estrategia, "resultado": resultado, "bugs": publicados,
		"exposicao_inicial": inicial, "exposicao": final, "servico": "estavel",
		"anterior": anterior,
	})
	e["carregados"] = []
	transicionar(s, r, "publicada", resultado)
	var msg := mensagem(estrategia)
	if not publicados.is_empty():
		msg = mensagem("publicada_bugs")
	elif GameClock.dia_da_semana(s.dia) == 5:
		msg = mensagem("sexta")
	elif resultado == "sucesso_critico":
		msg = mensagem("critico")
	elif not (r["correcoes"] as Array).is_empty():
		msg = mensagem("corrigido")
	registro["publicou"] = true
	registro["mensagem"] = msg
	registro["exposicao_inicial"] = inicial
	registro["bugs"] = publicados.duplicate(true)
	e["aviso"] = msg
	(e["historico_producao"] as Array).append(_com_vinculo(e, {
		"tipo": "deploy", "release_id": str(r["id"]), "versao": str(r["versao"]),
		"versao_anterior": str(r["versao_anterior"]), "estrategia": estrategia,
		"resultado": resultado, "tentativa_id": id, "dia": s.dia,
		"exposicao_inicial": inicial, "bugs": publicados.duplicate(true),
	}))


static func _investigar(s: GameState, e: Dictionary, r: Dictionary) -> Dictionary:
	var minutos := _tempo("investigar")
	if str(r["estado"]) == "falha_publicacao":
		if bool(r.get("falha_critica", false)):
			minutos = _tempo("investigar_critica")
	elif str(r["estado"]) == "em_sustentacao" and not bool(r.get("rollback_liberado", true)):
		if str(e["producao"].get("servico", "")) == "degradado":
			minutos = _tempo("investigar_critica")
	else:
		return _erro("Não há falha para investigar.")
	return _acao_com_tempo(s, "investigar", minutos, _energia("recuperacao"))


# ---------- Rollback ----------

static func contexto_rollback(s: GameState, r: Dictionary = {}) -> Dictionary:
	if r.is_empty():
		r = atual(s)
	var e := estado_entrega(s)
	if r.is_empty() or e.is_empty():
		return {"possivel": false, "motivo": "Nenhuma release disponível."}
	var c: Dictionary = r["cenario"]
	var prod: Dictionary = e["producao"]
	var anterior: Dictionary = prod.get("anterior", {})
	var motivo := ""
	if str(r["estado"]) not in ["publicada", "em_sustentacao"]:
		motivo = "Só a release ativa em produção pode ser revertida."
	elif str(prod.get("release_id", "")) != str(r["id"]):
		motivo = "Esta release não é a versão ativa."
	elif anterior.is_empty() or str(anterior.get("versao", "")).is_empty():
		motivo = "Não há versão anterior para restaurar."
	elif str(c["migracao"]) == "irreversivel":
		motivo = "A migração de banco é irreversível. Use hotfix ou publique uma correção à frente."
	elif not bool(c["dados_compativeis"]):
		motivo = "Os dados atuais são incompatíveis com a versão anterior. Publique uma correção à frente."
	elif not bool(c["rollback"]):
		motivo = "A infraestrutura não permite rollback. Publique uma correção à frente."
	elif not bool(r.get("rollback_liberado", true)):
		motivo = "Investigue a falha do rollback antes de tentar novamente."
	elif _tentativas_hoje(r, "rollback", s.dia) >= int(dados()["limites"]["tentativas_rollback_por_dia"]):
		motivo = "Limite de tentativas de rollback de hoje atingido."
	var tempo := 30
	var mods: Array = []
	match str(prod.get("estrategia", "")):
		"blue_green":
			tempo = 15
			mods.append({"nome": "Ambiente anterior preservado", "valor": 2})
		"canary":
			tempo = 20
			mods.append({"nome": "Tráfego dividido facilita a reversão", "valor": 1})
		"feature_flags":
			tempo = 20
			mods.append({"nome": "Flags facilitam desativar a funcionalidade", "valor": 1})
		"rolling":
			tempo = 35
		"direto":
			tempo = 30
	if _condicao(s, r, c, "monitoramento"):
		mods.append({"nome": "Monitoramento ativo", "valor": 1})
	if str(c["migracao"]) == "reversivel":
		mods.append({"nome": "Reversão da migração de banco", "valor": -2})
	if int(c["divida"]) >= 2:
		mods.append({"nome": "Dívida técnica", "valor": -1})
	var efeitos: Dictionary = _registro_sprint(e, int(s.trabalho.get("sprint_numero", 1))).get("efeitos", {})
	if bool(efeitos.get("documentacao", false)):
		mods.append({"nome": "Reversão documentada", "valor": 1})
	if int(r.get("bonus_recuperacao", 0)) != 0:
		mods.append({"nome": "Investigação da falha", "valor": int(r["bonus_recuperacao"])})
	var dificuldade := int(dados()["dificuldade"]["rollback"])
	if str(prod.get("servico", "estavel")) == "degradado":
		dificuldade += int(dados()["dificuldade"]["servico_degradado"])
	return {
		"possivel": motivo.is_empty(), "motivo": motivo,
		"versao_atual": str(prod.get("versao", "")), "versao_anterior": str(anterior.get("versao", "")),
		"dados_compativeis": bool(c["dados_compativeis"]), "migracao": str(c["migracao"]),
		"servico": str(prod.get("servico", "estavel")), "tempo": tempo,
		"modificadores": mods, "dificuldade": dificuldade,
	}


static func montar_rollback(s: GameState) -> Dictionary:
	var r := atual(s)
	var e := estado_entrega(s)
	if r.is_empty():
		return {}
	var c := contexto_rollback(s, r)
	var energia := _energia_d20(s, "rollback", int(c["tempo"]))
	return {
		"id": "rollback_release", "tipo": "operacional", "flag": FLAG,
		"titulo": "Rollback %s" % str(r["versao"]),
		"descricao": "Restaurar %s." % str(c.get("versao_anterior", "")),
		"habilidade": "devops", "dificuldade": int(c["dificuldade"]), "tempo": int(c["tempo"]),
		"modificadores": (c["modificadores"] as Array).duplicate(true),
		"estrategias": {}, "estrategia_padrao": "",
		"vinculos": _vinculos(e, r), "respeitar_daily": true,
		"consequencias": {
			"falha_critica": {"energia": -energia, "estresse": 2, "descricao": "O rollback falhou e o serviço ficou degradado."},
			"falha": {"energia": -energia, "descricao": "O rollback falhou. A versão atual continua em produção."},
			"sucesso": {"energia": -energia, "descricao": "A versão anterior foi restaurada."},
			"sucesso_critico": {"energia": -energia, "descricao": "A versão anterior foi restaurada sem intercorrências."},
		},
	}


static func motivo_rollback(s: GameState) -> String:
	var c := contexto_rollback(s)
	if not bool(c["possivel"]):
		return str(c["motivo"])
	return bloqueio(s, int(c["tempo"]), _energia("rollback"))


static func _iniciar_rollback(s: GameState, e: Dictionary, r: Dictionary, dado_teste: int) -> Dictionary:
	var motivo := motivo_rollback(s)
	if not motivo.is_empty():
		return _erro(motivo)
	var a := montar_rollback(s)
	var id := id_tentativa(r, "rollback")
	if not MotorD20.tentativa(s, id).is_empty():
		return _erro("Esta tentativa já foi registrada.")
	var reg := MotorD20.registrar(s, id, a, "", dado_teste)
	if not bool(reg.get("ok", false)):
		return _erro(MotorD20.texto(str(reg.get("motivo", "invalida"))))
	transicionar(s, r, "rollback_em_andamento", "rollback")
	var t: Dictionary = reg["tentativa"]
	(r["tentativas"] as Array).append(_com_vinculo(e, {
		"id": id, "tipo": "rollback", "estrategia": "rollback", "dia": s.dia, "minuto": s.minuto,
		"resultado": str(t["resultado"]), "dado": int(t["dado"]), "total": int(t["total"]),
		"dificuldade": int(t["dificuldade"]), "concluida": false,
	}))
	r["bonus_recuperacao"] = 0
	e["pendente"] = _com_vinculo(e, {"tipo": "rollback", "release_id": str(r["id"]), "tentativa_id": id})
	return _aplicar_d20(s, e, id)


static func _concluir_rollback(s: GameState, e: Dictionary, r: Dictionary, p: Dictionary) -> void:
	var id := str(p["tentativa_id"])
	var resultado := str(MotorD20.tentativa(s, id)["resultado"])
	var registro := _registro_tentativa(r, id)
	registro["concluida"] = true
	var prod: Dictionary = e["producao"]
	if resultado in ["sucesso", "sucesso_critico"]:
		var restaurada: Dictionary = (prod["anterior"] as Dictionary).duplicate(true)
		# O histórico não é apagado. Só a produção volta ao estado anterior.
		restaurada["anterior"] = {}
		e["producao"] = restaurada
		transicionar(s, r, "rollback_concluido", resultado)
		e["correcao"] = _com_vinculo(e, {
			"release_id": str(r["id"]), "versao": str(r["versao"]),
			"bugs": _codigos(r.get("bugs_publicados", [])), "dia": s.dia,
		})
		if s.trabalho.has("eventos_dinamicos") and str(e.get("atual", "")) != str(r["id"]):
			var juntos: Dictionary = {}
			for lista: Array in [e.get("carregados", []), r["tickets"], r.get("tickets_base", [])]:
				for item: Dictionary in lista:
					juntos[str(item["codigo"])] = item.duplicate(true)
			e["carregados"] = juntos.values()
		else:
			e["carregados"] = (r["tickets"] as Array).duplicate(true)
			if r.has("correcao_incidente"):
				e["carregados"] = (r.get("tickets_base", []) as Array).duplicate(true)
		if r.has("correcao_incidente"):
			# Reverter a correção devolve o defeito à produção e ao quadro.
			for codigo: Variant in r["correcoes"]:
				var voltou := false
				for b: Dictionary in e["producao"]["bugs"]:
					if str(b["codigo"]) == str(codigo):
						voltou = true
				if voltou:
					e["bugs"][str(codigo)]["corrigido"] = false
					var encontrado := false
					for c: Dictionary in s.trabalho["sprint"]["tarefas"]:
						if str(c.get("codigo", "")) == str(codigo):
							encontrado = true
							c["etapa"] = "a_fazer"
							c.erase("resultado_aplicado")
							c.erase("corrigido_por")
					if not encontrado:
						var b: Dictionary = e["bugs"][str(codigo)]
						var tarefas: Array = s.trabalho["sprint"]["tarefas"]
						tarefas.append({
							"id": tarefas.size(), "codigo": str(codigo), "feature": str(b["feature"]), "tipo": "bug",
							"titulo": str(b["titulo"]), "origem": -1, "origem_codigo": "",
							"origem_tentativa": -1, "pontos": int(b["quantidade"]), "etapa": "a_fazer",
							"bugs": 0, "tentativas": 0, "variante": 0, "bug": false,
						})
		# As correções que esta versão levou à produção deixam de estar publicadas.
		for codigo: Variant in r["correcoes"]:
			if (e["bugs"] as Dictionary).has(str(codigo)):
				e["bugs"][str(codigo)]["correcao_publicada"] = false
		registro["mensagem"] = mensagem("rollback")
		(e["historico_producao"] as Array).append(_com_vinculo(e, {
			"tipo": "rollback", "release_id": str(r["id"]), "versao": str(restaurada["versao"]),
			"versao_revertida": str(r["versao"]), "resultado": resultado,
			"tentativa_id": id, "dia": s.dia,
		}))
	else:
		transicionar(s, r, "em_sustentacao", resultado)
		r["rollback_liberado"] = false
		if resultado == "falha_critica":
			prod["servico"] = "degradado"
		registro["mensagem"] = mensagem("rollback_critica" if resultado == "falha_critica" else "rollback_falha")
	e["aviso"] = registro["mensagem"]


static func _verificar_correcao(_s: GameState, e: Dictionary) -> void:
	var correcao: Dictionary = e.get("correcao", {})
	if correcao.is_empty():
		return
	var bugs: Array = correcao.get("bugs", [])
	if bugs.is_empty():
		return
	for codigo: Variant in bugs:
		var b: Dictionary = e["bugs"].get(str(codigo), {})
		if not b.is_empty() and not bool(b["corrigido"]):
			return
	e["correcao"] = {}


static func motivo_nova_release(s: GameState) -> String:
	var e := estado_entrega(s)
	var r := atual(s)
	if r.is_empty():
		return "Nenhuma release disponível."
	var estado := str(r["estado"])
	if estado == "rollback_concluido":
		if not (e["correcao"] as Dictionary).is_empty():
			return "Corrija a causa da reversão antes de preparar outra release."
		return ""
	if estado in ["publicada", "em_sustentacao"]:
		for codigo: String in e["bugs"]:
			var b: Dictionary = e["bugs"][codigo]
			if bool(b["corrigido"]) and not bool(b["correcao_publicada"]):
				for p: Dictionary in e["producao"]["bugs"]:
					if str(p["codigo"]) == codigo:
						return ""
		return "Não há correção de produção aguardando publicação."
	return "A release atual ainda não foi publicada."


static func _nova_corretiva(s: GameState, e: Dictionary, r: Dictionary) -> Dictionary:
	var motivo := motivo_nova_release(s)
	if motivo.is_empty():
		motivo = bloqueio(s)
	if not motivo.is_empty():
		return _erro(motivo)
	if str(r["estado"]) == "publicada":
		transicionar(s, r, "em_sustentacao", "substituída por release corretiva")
	_criar(s, e, true, r)
	e["revisao"] = int(e["revisao"]) + 1
	e["aviso"] = "Release corretiva em preparação."
	return _ok()


# ---------- 3C: sustentação ----------

static func atividades(s: GameState) -> Array:
	var lista: Array = []
	var e := estado_entrega(s)
	var r := atual(s)
	if e.is_empty() or r.is_empty():
		return lista
	var numero := int(s.trabalho.get("sprint_numero", 1))
	var reg := _registro_sprint(e, numero)
	var usadas: Array = reg.get("usadas", [])
	var limite := int(dados()["limites"]["sustentacao_por_sprint"])
	var c: Dictionary = r["cenario"]
	var estado := str(r["estado"])
	for id: String in dados()["sustentacao"]:
		var a: Dictionary = (dados()["sustentacao"][id] as Dictionary).duplicate(true)
		a["id"] = id
		var motivo := ""
		var antes := estado in ["em_desenvolvimento", "em_preparacao", "pronta_para_deploy", "falha_publicacao", "rollback_concluido"]
		if not _atividades_concluidas(s):
			motivo = "Disponível depois de concluir as atividades planejadas."
		elif usadas.has(id):
			motivo = "Já realizada nesta sprint."
		elif usadas.size() >= limite:
			motivo = "Limite de atividades complementares desta sprint atingido."
		elif estado in ["deploy_em_andamento", "rollback_em_andamento"]:
			motivo = "Aguarde a operação em andamento."
		else:
			match str(a["quando"]):
				"antes":
					if not antes:
						motivo = "Disponível antes da publicação."
				"divida":
					if int(c["divida"]) <= 0:
						motivo = "Não há dívida técnica para reduzir."
				"bugs":
					if _primeiro_bug(s) < 0:
						motivo = "Não há bug aberto no quadro."
				"producao":
					if str(e["producao"].get("release_id", "")).is_empty():
						motivo = "Disponível depois de publicar uma release."
				"testes":
					if int(c["cobertura"]) >= 100:
						motivo = "A cobertura de testes já está completa."
		a["disponivel"] = motivo.is_empty()
		a["motivo"] = motivo
		lista.append(a)
	return lista


static func _primeiro_bug(s: GameState) -> int:
	var tarefas: Array = s.trabalho.get("sprint", {}).get("tarefas", [])
	for i in tarefas.size():
		var c: Dictionary = tarefas[i]
		if str(c.get("tipo", "")) == "bug" and str(c.get("etapa", "")) != "concluida":
			return i
	return -1


static func _garantir_registro(e: Dictionary, numero: int) -> Dictionary:
	var chave := str(numero)
	if not (e["sustentacao"] as Dictionary).has(chave):
		e["sustentacao"][chave] = _com_vinculo(e, {"usadas": [], "efeitos": {}})
	return e["sustentacao"][chave]


static func _iniciar_sustentacao(s: GameState, e: Dictionary, _r: Dictionary, id: String) -> Dictionary:
	for a: Dictionary in atividades(s):
		if str(a["id"]) != id:
			continue
		if not bool(a["disponivel"]):
			return _erro(str(a["motivo"]))
		var energia := energia_sustentacao(s, id)
		var motivo := bloqueio(s, int(a["tempo"]), energia)
		if not motivo.is_empty():
			return _erro(motivo)
		if id == "correcao_bugs":
			var indice := _primeiro_bug(s)
			var eventos := Trabalho.agir(s, "tarefa", indice)
			if str(s.trabalho["jornada"].get("fase", "")) != "desafio":
				return _erro("Não foi possível abrir o bug. Verifique a daily e o tempo restante.")
			var reg := _garantir_registro(e, int(s.trabalho.get("sprint_numero", 1)))
			(reg["usadas"] as Array).append(id)
			e["revisao"] = int(e["revisao"]) + 1
			var resultado := _ok(eventos)
			resultado["abrir_desafio"] = true
			return resultado
		return _acao_com_tempo(s, "sustentacao", int(a["tempo"]), energia, {"atividade": id})
	return _erro("Atividade desconhecida.")


static func _concluir_sustentacao(s: GameState, e: Dictionary, r: Dictionary, id: String) -> void:
	var a: Dictionary = dados()["sustentacao"].get(id, {})
	if a.is_empty():
		return
	var reg := _garantir_registro(e, int(r["sprint"]))
	if (reg["usadas"] as Array).has(id):
		return
	(reg["usadas"] as Array).append(id)
	var c: Dictionary = r["cenario"]
	match str(a["efeito"]):
		"revisao":
			r["bonus_revisao"] = 1
		"divida":
			c["divida"] = maxi(0, int(c["divida"]) - 1)
			e["divida_reduzida"] = int(e.get("divida_reduzida", 0)) + 1
		"documentacao":
			reg["efeitos"]["documentacao"] = true
		"monitoramento":
			reg["efeitos"]["monitoramento"] = true
		"testes":
			var ganho := mini(20, 100 - int(c["cobertura"]))
			c["cobertura"] = int(c["cobertura"]) + ganho
			e["cobertura_ganha"] = int(e.get("cobertura_ganha", 0)) + ganho
		"ajuda":
			s.trabalho["jornada"]["ajuda"] = true
		"refinamento":
			e["refinamento"] = true
	if str(r["estado"]) == "publicada":
		transicionar(s, r, "em_sustentacao", id)
	e["aviso"] = "%s: %s" % [str(a["nome"]), mensagem("atividade")]


# ---------- Lote 4: correções de incidentes ----------

## Publica uma correção sobre a produção atual, sem descartar a release em andamento.
static func publicar_correcao_incidente(s: GameState, codigo: String, tipo: String, tentativa_id: String) -> Dictionary:
	var e := estado_entrega(s)
	var prod: Dictionary = e.get("producao", {})
	var origem := release(s, str(prod.get("release_id", "")))
	if origem.is_empty():
		return {}
	var numero := int(s.trabalho.get("sprint_numero", 1))
	var partes := str(prod["versao"]).trim_prefix("v").split(".")
	var base := "v%s.%s." % [partes[0], partes[1]]
	var patch := int(partes[2]) + 1
	var usadas: Array = []
	for id in e["ordem"]:
		usadas.append(str(e["releases"][id]["versao"]))
	while usadas.has(base + str(patch)):
		patch += 1
	e["sequencia"] = int(e["sequencia"]) + 1
	var id_release := "release:%s:%d" % [str(e["contrato_id"]), int(e["sequencia"])]
	var r := origem.duplicate(true)
	var restantes: Array = []
	for b: Dictionary in prod["bugs"]:
		if str(b["codigo"]) != codigo:
			restantes.append(b.duplicate(true))
	var t := MotorD20.tentativa(s, tentativa_id)
	var resultado := str(t.get("resultado", "sucesso"))
	r.merge({
		"id": id_release, "versao": base + str(patch), "sprint": numero,
		"estado": "em_desenvolvimento", "tickets": [], "tickets_base": (origem["tickets"] as Array).duplicate(true),
		"bugs_conhecidos": [], "correcoes": [codigo], "tentativas": [], "historico": [],
		"estrategia": str(prod.get("estrategia", "")), "versao_anterior": str(prod["versao"]),
		"release_anterior_id": str(prod["release_id"]), "autorizacao_excepcional": {},
		"adiada_ate": 0, "corretiva": true, "arquivada": false, "publicada": true,
		"falha_critica": false, "bonus_recuperacao": 0, "bonus_revisao": 0,
		"origem_release": str(origem["id"]), "correcao_incidente": tipo,
		"rollback_liberado": true, "bugs_publicados": restantes.duplicate(true),
	}, true)
	r.erase("bonus_eventos")
	r.erase("exposicao_ampliada")
	for b: Dictionary in restantes:
		(r["bugs_conhecidos"] as Array).append(_com_vinculo(e, {
			"codigo": str(b["codigo"]), "quantidade": int(b["quantidade"]),
			"feature": str(b["feature"]), "titulo": str(b["titulo"]),
		}))
	e["releases"][id_release] = r
	(e["ordem"] as Array).append(id_release)
	for para: String in ["em_preparacao", "pronta_para_deploy", "deploy_em_andamento", "publicada"]:
		transicionar(s, r, para, tipo)
	if str(origem["estado"]) == "publicada":
		transicionar(s, origem, "em_sustentacao", "substituída por correção de incidente")
	(r["tentativas"] as Array).append(_com_vinculo(e, {
		"id": tentativa_id, "tipo": tipo, "estrategia": tipo, "dia": s.dia, "minuto": s.minuto,
		"resultado": resultado, "dado": int(t.get("dado", 0)), "total": int(t.get("total", 0)),
		"dificuldade": int(t.get("dificuldade", 0)), "concluida": true, "publicou": true,
	}))
	var anterior := prod.duplicate(true)
	anterior.erase("anterior")
	e["producao"] = _com_vinculo(e, {
		"release_id": id_release, "versao": str(r["versao"]),
		"versao_anterior": str(prod["versao"]), "release_anterior_id": str(prod["release_id"]),
		"estrategia": str(prod.get("estrategia", "")), "resultado": resultado, "bugs": restantes,
		"exposicao_inicial": int(prod.get("exposicao_inicial", 100)),
		"exposicao": int(prod.get("exposicao", 100)), "servico": "estavel", "anterior": anterior,
	})
	var bug: Dictionary = e["bugs"][codigo]
	bug["corrigido"] = true
	bug["correcao_publicada"] = true
	for c: Dictionary in s.trabalho.get("sprint", {}).get("tarefas", []):
		if str(c.get("tipo", "")) == "bug" and str(c.get("codigo", "")) == codigo and str(c.get("etapa", "")) != "concluida":
			c["etapa"] = "concluida"
			c["resultado_aplicado"] = true
			c["corrigido_por"] = id_release

	var corrente := atual(s)
	if not corrente.is_empty() and str(corrente["id"]) == str(origem["id"]):
		e["atual"] = id_release
	elif not corrente.is_empty() and not bool(corrente.get("publicada", false)):
		corrente["versao_anterior"] = str(r["versao"])
		corrente["release_anterior_id"] = id_release
	elif not corrente.is_empty() and str(corrente["id"]) != id_release:
		# A release atual pode ser uma versão anterior da mesma produção, já substituída.
		if str(corrente["estado"]) in ["publicada", "em_sustentacao"]:
			e["atual"] = id_release
	(e["historico_producao"] as Array).append(_com_vinculo(e, {
		"tipo": "deploy", "correcao": tipo, "release_id": id_release, "versao": str(r["versao"]),
		"versao_anterior": str(prod["versao"]), "estrategia": str(r["estrategia"]),
		"resultado": resultado, "tentativa_id": tentativa_id, "dia": s.dia,
		"exposicao_inicial": int(prod.get("exposicao_inicial", 100)), "bugs": restantes.duplicate(true),
	}))
	e["revisao"] = int(e["revisao"]) + 1
	e["aviso"] = "Correção publicada em %s." % str(r["versao"])
	return r
