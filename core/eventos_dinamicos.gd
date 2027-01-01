class_name EventosDinamicos
extends RefCounted
## Carreira e Produção V1, lote 4 (ADR 0031). Dados opcionais em trabalho.eventos_dinamicos.

const CAMINHO := "res://data/expediente_v2/eventos_v1.json"
const FLAG := "eventos_v1"
const REPUTACAO_INICIAL := 50
static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		if bruto is Dictionary:
			_dados = Releases._inteiros(bruto)
		else:
			push_error("Catálogo de eventos ilegível: %s" % CAMINHO)
	return _dados


static func definicao(tipo: String) -> Dictionary:
	if EventosEquipe.eh(tipo):
		return EventosEquipe.catalogo()[tipo]
	return dados()["eventos"].get(tipo, {})


static func canal(id: String) -> String:
	if id == "equipe":
		return str(Equipe.dados()["canal"])
	return str(dados()["canais"].get(id, id))


static func ativa(s: GameState) -> bool:
	return s != null and MotorD20.habilitado(FLAG) and Releases.ativa(s)


static func estado(s: GameState) -> Dictionary:
	if s == null:
		return {}
	return s.trabalho.get("eventos_dinamicos", {})


static func evento(s: GameState, id: String) -> Dictionary:
	return estado(s).get("eventos", {}).get(id, {})


static func texto(chave: String) -> String:
	return str(dados()["textos"].get(chave, chave))


static func _v(s: GameState, d: Dictionary) -> Dictionary:
	var e := Releases.estado_entrega(s)
	d["contrato_id"] = str(e.get("contrato_id", s.trabalho.get("vinculo", "")))
	d["empresa_id"] = str(e.get("empresa_id", s.emprego.get("empresa_id", "")))
	return d


static func _init_estado(s: GameState) -> Dictionary:
	if s.trabalho.has("eventos_dinamicos"):
		return s.trabalho["eventos_dinamicos"]
	var d := _v(s, {
		"revisao": 0, "sequencia": 0, "eventos": {}, "ordem": [], "pendente": {},
		"backlog": [], "ultimo": -1, "por_dia": {}, "aviso": "",
		"indicadores": {
			"eventos": 0, "decisoes": 0, "po_aceitas": 0, "po_negociadas": 0,
			"po_recusadas": 0, "po_alternativas": 0, "incidentes": 0,
			"incidentes_resolvidos": 0, "incidentes_p0": 0, "incidentes_p1": 0,
			"transparencia": 0, "colaboracao": 0, "riscos_assumidos": 0,
		},
		"balanceamento_pendente": [],
		"reputacao": REPUTACAO_INICIAL,
	})
	s.trabalho["eventos_dinamicos"] = d
	return d


## Reputação técnica no contrato atual (0–100). Estados antigos sem o campo começam em 50.
static func reputacao_atual(s: GameState) -> int:
	return clampi(int(estado(s).get("reputacao", REPUTACAO_INICIAL)), 0, 100)


static func _agora(s: GameState) -> int:
	return s.dia * 1440 + s.minuto


static func _hash(valor: Variant) -> int:
	return JSON.stringify(valor).sha256_text().substr(0, 8).hex_to_int()


static func aberto(ev: Dictionary) -> bool:
	return str(ev.get("estado", "")) in ["aberto", "mitigado"]


static func decisao_obrigatoria(s: GameState) -> Dictionary:
	if not ativa(s):
		return {}
	var j: Dictionary = s.trabalho.get("jornada", {})
	if bool(j.get("fechada", false)) or not s.fim_de_jogo.is_empty():
		return {}
	var d := estado(s)
	for id in d.get("ordem", []):
		var ev: Dictionary = d["eventos"][id]
		if str(ev["estado"]) == "aberto" and bool(ev.get("obrigatorio", false)) and not bool(ev.get("reconhecido", false)) \
				and str(ev["canal"]) != "daily":
			return ev
	return {}


## Decisão obrigatória sem nenhuma resposta possível até o fim do expediente expira,
## para o relógio e o encerramento do dia não ficarem presos.
static func expirar_sem_saida(s: GameState) -> void:
	var ev := decisao_obrigatoria(s)
	if ev.is_empty() or str(ev["tipo"]) == "incidente":
		return
	var j: Dictionary = s.trabalho.get("jornada", {})
	if str(j.get("fase", "")) != "quadro" or j.has("saldo_acao") or j.has("desafio"):
		return
	if str(j.get("agenda_daily", {}).get("status", "")) in ["convocada", "em_andamento"]:
		return
	if not (estado(s).get("pendente", {}) as Dictionary).is_empty() \
			or not (Releases.estado_entrega(s).get("pendente", {}) as Dictionary).is_empty():
		return
	if Progressao.gate_pendente(s):
		return
	for op: Dictionary in opcoes(s, ev):
		if bool(op["disponivel"]) and bloqueio(s, int(op["tempo"])).is_empty():
			return
	_encerrar(s, ev, "expirado", "O expediente terminou sem uma decisão.")
	var d := estado(s)
	d["revisao"] = int(d["revisao"]) + 1


static func daily(s: GameState) -> Dictionary:
	if not ativa(s):
		return {}
	var d := estado(s)
	for id in d.get("ordem", []):
		var ev: Dictionary = d["eventos"][id]
		if str(ev["canal"]) == "daily" and int(ev["dia"]) == s.dia and str(ev["estado"]) == "aberto":
			return ev
	return {}


static func _card(s: GameState, codigo: String) -> Dictionary:
	for c: Dictionary in s.trabalho.get("sprint", {}).get("tarefas", []):
		if str(c.get("codigo", "")) == codigo:
			return c
	return {}


static func _nao_iniciado(s: GameState) -> Dictionary:
	var sprint: Dictionary = s.trabalho.get("sprint", {})
	var tarefas: Array = sprint.get("tarefas", [])
	var escolhido: Dictionary = {}
	for c: Dictionary in tarefas:
		if str(c.get("tipo", "atividade")) != "atividade" or str(c.get("etapa", "")) != "a_fazer" or int(c.get("tentativas", 0)) != 0:
			continue
		if bool(c.get("equipe", false)):
			continue
		var referenciado := false
		for b: Dictionary in tarefas:
			if str(b.get("tipo", "")) == "bug" and str(b.get("origem_codigo", "")) == str(c.get("codigo", "")):
				referenciado = true
		if referenciado:
			continue
		if escolhido.is_empty() or int(c["pontos"]) >= int(escolhido["pontos"]):
			escolhido = c
	return escolhido


static func _perfil(s: GameState) -> Dictionary:
	var perfis: Array = dados()["perfis_empresa"]
	var nome := str(s.emprego.get("empresa", ""))
	var escolhido := str((dados().get("empresas", {}) as Dictionary).get(nome, ""))
	for p: Dictionary in perfis:
		if str(p["id"]) == escolhido:
			return p
	var id := str(s.emprego.get("empresa_id", nome))
	return perfis[posmod(_hash(["empresa", id]), perfis.size())]


static func contexto(s: GameState) -> Dictionary:
	var e := Releases.estado_entrega(s)
	var r := Releases.atual(s)
	var prod: Dictionary = e.get("producao", {})
	var sprint: Dictionary = s.trabalho.get("sprint", {})
	var ind := Releases.indicadores(s)
	var c: Dictionary = r.get("cenario", {})
	var nivel := QuadroSprint.nivel_do_emprego(s)
	var cargo := str(s.emprego.get("cargo", ""))
	if cargo.is_empty():
		cargo = CatalogoCargos.nome_cargo(nivel)
	var perfil := _perfil(s)
	var alvo := _nao_iniciado(s)
	return _v(s, {
		"empresa": str(s.emprego.get("empresa", "")), "cargo": cargo, "nivel": nivel,
		"sprint": int(s.trabalho.get("sprint_numero", 1)),
		"dias": int(ind.get("dias_restantes", 0)), "restantes": int(ind.get("restantes", 0)),
		"concluidos": int(ind.get("concluidos", 0)),
		"release_id": str(r.get("id", "")), "release": str(r.get("versao", "")),
		"producao": str(prod.get("versao", "")), "exposicao": "%d%%" % int(prod.get("exposicao", 0)),
		"bugs_abertos": int(ind.get("bugs_abertos", 0)),
		"bugs_conhecidos": Releases.soma_bugs(r.get("bugs_conhecidos", [])),
		"bugs_producao": Releases.soma_bugs(prod.get("bugs", [])),
		"infra": str(c.get("nome", "")), "infraestrutura": str(c.get("infraestrutura", "")),
		"divida": int(c.get("divida", 0)), "perfil": str(perfil["id"]),
		"usuarios": int(perfil["usuarios"]),
		"alvo": "%s (%s)" % [str(alvo.get("titulo", "")), str(alvo.get("codigo", ""))] if not alvo.is_empty() else "",
		"alvo_codigo": str(alvo.get("codigo", "")),
		"sprint_numero_quadro": int(sprint.get("numero", 1)),
	})


static func formatar(modelo: String, c: Dictionary) -> String:
	var r := modelo
	for k in c:
		if r.contains("{" + str(k) + "}"):
			r = r.replace("{" + str(k) + "}", str(c[k]))
	return r


# ---------- Incidentes: origem e severidade ----------

static func _bug_producao(s: GameState, codigo: String) -> Dictionary:
	for b: Dictionary in Releases.estado_entrega(s).get("producao", {}).get("bugs", []):
		if str(b["codigo"]) == codigo:
			return b
	return {}


static func duracao(s: GameState, ev: Dictionary) -> int:
	var dias := s.dia - int(ev.get("dia", s.dia))
	if dias <= 0:
		return maxi(0, s.minuto - int(ev.get("minuto", s.minuto)))
	var h := Trabalho.horario(s)
	var inicio := int(h["inicio"])
	var fim := int(h["fim"])
	var primeiro := maxi(0, fim - int(ev.get("minuto", s.minuto)))
	var atual := clampi(s.minuto, inicio, fim) - inicio
	return primeiro + (dias - 1) * (fim - inicio) + atual


static func criticidade(s: GameState, feature_id: String) -> String:
	var prod: Dictionary = Releases.estado_entrega(s).get("producao", {})
	var r := Releases.release(s, str(prod.get("release_id", "")))
	var escopo: Array = r.get("escopo", [])
	var principal := not escopo.is_empty() and str(escopo[0]["id"]) == feature_id
	if principal:
		return "alta"
	if str(_perfil(s)["id"]) == "critica":
		return "alta"
	return "média"


static func calcular_severidade(quantidade: int, exposicao: int, critica: String, minutos: int) -> String:
	var pontos := 1
	if quantidade >= 10:
		pontos = 3
	elif quantidade >= 2:
		pontos = 2
	if exposicao >= 75:
		pontos += 3
	elif exposicao >= 40:
		pontos += 2
	elif exposicao >= 20:
		pontos += 1
	if critica == "alta":
		pontos += 2
	elif critica == "média":
		pontos += 1
	if minutos >= 360:
		pontos += 2
	elif minutos >= 120:
		pontos += 1
	var nivel := 3
	if pontos >= 8:
		nivel = 0
	elif pontos >= 6:
		nivel = 1
	elif pontos >= 4:
		nivel = 2
	# Indisponibilidade crítica exige impacto amplo e muitos defeitos.
	if nivel == 0 and (quantidade < 10 or exposicao < 50):
		nivel = 1
	return "P%d" % nivel


## Há bug em produção que, se virar incidente agora, nasce P0 ou P1.
static func incidente_critico_pendente(s: GameState) -> bool:
	for b: Dictionary in incidentes_possiveis(s):
		var sev := calcular_severidade(int(b["quantidade"]), int(b["exposicao"]), criticidade(s, str(b["feature"])), 0)
		if sev in ["P0", "P1"]:
			return true
	return false


static func incidentes_possiveis(s: GameState) -> Array:
	var lista: Array = []
	var e := Releases.estado_entrega(s)
	if e.is_empty():
		return lista
	var d := estado(s)
	var hist: Array = e.get("historico_producao", [])
	for b: Dictionary in e["producao"].get("bugs", []):
		var codigo := str(b["codigo"])
		if int(b.get("exposicao", 0)) <= 0:
			continue
		var registro: Dictionary = e["bugs"].get(codigo, {})
		if registro.is_empty() or bool(registro.get("corrigido", false)):
			continue
		var repetido := false
		for id in d.get("ordem", []):
			var ev: Dictionary = d["eventos"][id]
			if str(ev["tipo"]) != "incidente" or str(ev.get("bug", "")) != codigo:
				continue
			if aberto(ev):
				repetido = true
				continue
			# Um incidente encerrado só volta se o defeito for reintroduzido em produção.
			var reintroduzido := false
			for i in range(int(ev.get("historico_fim", hist.size())), hist.size()):
				if str((hist[i] as Dictionary).get("tipo", "")) == "rollback":
					reintroduzido = true
			if not reintroduzido:
				repetido = true
		if not repetido:
			lista.append(b)
	return lista


static func _tem_incidente(s: GameState) -> bool:
	var d := estado(s)
	for id in d.get("ordem", []):
		var ev: Dictionary = d["eventos"][id]
		if str(ev["tipo"]) == "incidente" and aberto(ev):
			return true
	return false


static func _atualizar_incidentes(s: GameState, d: Dictionary) -> void:
	for id in d["ordem"]:
		var ev: Dictionary = d["eventos"][id]
		if str(ev["tipo"]) != "incidente" or not aberto(ev):
			continue
		var b := _bug_producao(s, str(ev["bug"]))
		if b.is_empty():
			var prod: Dictionary = Releases.estado_entrega(s).get("producao", {})
			var origem := Releases.release(s, str(ev.get("producao_release", "")))
			var revertido := str(origem.get("estado", "")) == "rollback_concluido"
			_encerrar(s, ev, "resolvido", texto("rollback") if revertido else texto("externo"))
			ev["resolucao"] = "rollback" if revertido else str(ev.get("resolucao", "publicacao"))
			ev["producao_final"] = str(prod.get("versao", ""))
			continue
		if int(b.get("exposicao", 0)) <= 0:
			ev["estado"] = "mitigado"
			ev["reconhecido"] = true
			continue
		ev["estado"] = "aberto"
		var nova := calcular_severidade(int(b["quantidade"]), int(b["exposicao"]), str(ev["criticidade"]), duracao(s, ev))
		if nova != str(ev["severidade"]):
			(ev["historico"] as Array).append(_v(s, {"dia": s.dia, "minuto": s.minuto, "texto": "Severidade: %s para %s." % [str(ev["severidade"]), nova]}))
			ev["severidade"] = nova
			_registrar_pico(d, ev)
			_penalizar_incidente(s, d, ev)


static func _registrar_pico(d: Dictionary, ev: Dictionary) -> void:
	var sev := str(ev["severidade"])
	var picos: Array = ev.get("picos", [])
	if not picos.has(sev):
		picos.append(sev)
		if sev == "P0":
			d["indicadores"]["incidentes_p0"] = int(d["indicadores"]["incidentes_p0"]) + 1
		elif sev == "P1":
			d["indicadores"]["incidentes_p1"] = int(d["indicadores"]["incidentes_p1"]) + 1
	ev["picos"] = picos


# ---------- Geração ----------

static func _condicao(s: GameState, condicao: String, c: Dictionary) -> bool:
	var r := Releases.atual(s)
	match condicao:
		"sempre":
			return true
		"nao_iniciada":
			return not str(c["alvo_codigo"]).is_empty()
		"bugs_nao_publicados":
			return not r.is_empty() and str(r["estado"]) in ["em_preparacao", "pronta_para_deploy"] \
				and not (r["bugs_conhecidos"] as Array).is_empty() and (r["autorizacao_excepcional"] as Dictionary).is_empty()
		"prazo":
			var limite := 2 if QuadroSprint.corrida(s.trabalho.get("sprint", {})) else 4
			return int(c["dias"]) <= limite and int(c["restantes"]) > 0
		"qualidade":
			return int(c["divida"]) > 0 or int(c["bugs_abertos"]) > 0
		"distribuido":
			return str(c["infraestrutura"]) in ["balanceador", "conteineres", "duas_instancias"]
		"incidente":
			return _tem_incidente(s)
		"bugs_abertos":
			return int(c["bugs_abertos"]) > 0
		"publicada":
			return not str(Releases.estado_entrega(s).get("producao", {}).get("release_id", "")).is_empty()
		"incidente_novo":
			return not incidentes_possiveis(s).is_empty()
	return false


static func _usado(s: GameState, tipo: String) -> bool:
	var d := estado(s)
	for id in d.get("ordem", []):
		var ev: Dictionary = d["eventos"][id]
		if str(ev["tipo"]) != tipo:
			continue
		if str(ev["canal"]) == "daily":
			# A daily pode repetir o assunto, mas não no dia seguinte imediato.
			if s.dia - int(ev["dia"]) < 2:
				return true
		elif int(ev["sprint"]) == int(s.trabalho.get("sprint_numero", 1)):
			return true
	return false


static func candidatos(s: GameState, canal_daily: bool = false) -> Array:
	var lista: Array = []
	var c := contexto(s)
	var perfil := _perfil(s)
	for tipo: String in dados()["eventos"]:
		var cfg: Dictionary = dados()["eventos"][tipo]
		if (str(cfg["canal"]) == "daily") != canal_daily:
			continue
		if not _condicao(s, str(cfg["condicao"]), c):
			continue
		if tipo != "incidente" and tipo != "daily_normal" and _usado(s, tipo):
			continue
		var peso := int(cfg["peso"])
		if str(cfg["canal"]) == "po":
			peso += int(perfil["peso_po"])
		peso += Empresas.ajuste_peso(s, tipo, str(cfg["canal"]))
		if str(cfg["canal"]) == "gestor" and str(c["nivel"]) in ["senior", "tech_lead", "especialista"]:
			peso += 2
		if tipo == "ambiente" and DesafiosTrabalho.stack(s) == "devops":
			peso += 2
		if tipo in ["ambiente", "integracao"] and int(c["divida"]) >= 2:
			peso += 2
		lista.append({"tipo": tipo, "peso": peso})
	if not canal_daily and EquipeExpediente.ativa(s):
		for tipo: String in EventosEquipe.catalogo():
			if EventosEquipe.disponivel(s, tipo) and not _usado(s, tipo):
				lista.append({"tipo": tipo, "peso": int(EventosEquipe.catalogo()[tipo]["peso"])})
	return lista


static func atualizar(s: GameState) -> Array[String]:
	if not ativa(s):
		return []
	if Releases.estado_entrega(s).is_empty():
		return []
	var d := _init_estado(s)
	retomar(s)
	_atualizar_incidentes(s, d)
	var j: Dictionary = s.trabalho.get("jornada", {})
	if not Trabalho.dia_util(s) or not bool(j.get("iniciou", false)) or bool(j.get("fechada", false)) \
			or str(j.get("fase", "")) != "quadro" or not s.fim_de_jogo.is_empty():
		return []
	if j.has("saldo_acao") or j.has("desafio") or not (d["pendente"] as Dictionary).is_empty() \
			or not (Releases.estado_entrega(s).get("pendente", {}) as Dictionary).is_empty():
		return []
	var status := str(j.get("agenda_daily", {}).get("status", ""))
	if status in ["agendada", "adiada", "convocada", "em_andamento"]:
		return []
	var lim: Dictionary = dados()["limites"]
	var h := Trabalho.horario(s)
	if s.minuto < int(h["inicio"]) + int(lim["inicio_apos"]) or s.minuto > int(h["fim"]) - int(lim["fim_antes"]):
		return []
	var dia := str(s.dia)
	# Incidente P0/P1 em produção não é descartado pelo limite diário de eventos narrativos.
	var critico := incidente_critico_pendente(s)
	if not critico and int(d["por_dia"].get(dia, 0)) >= int(lim["por_dia"]):
		return []
	if not critico and int(d["ultimo"]) >= 0 and _agora(s) - int(d["ultimo"]) < int(lim["intervalo"]):
		return []
	var incidentes := 0
	var outro_aberto := false
	for id in d["ordem"]:
		var ev: Dictionary = d["eventos"][id]
		if str(ev["tipo"]) == "incidente":
			if aberto(ev):
				incidentes += 1
		elif str(ev["estado"]) == "aberto":
			outro_aberto = true
	var lista := candidatos(s)
	var filtrada: Array = []
	var tem_incidente_novo := false
	for item: Dictionary in lista:
		if str(item["tipo"]) == "incidente":
			if incidentes >= int(lim["incidentes_abertos"]):
				continue
			tem_incidente_novo = true
		elif outro_aberto or critico:
			continue
		filtrada.append(item)
	if filtrada.is_empty():
		return []
	# Incidentes de produção têm prioridade sobre os demais eventos.
	var escolhido := ""
	if tem_incidente_novo:
		escolhido = "incidente"
	else:
		var total := 0
		for item: Dictionary in filtrada:
			total += int(item["peso"])
		var sorteio := posmod(_hash([s.semente, str(d["contrato_id"]), s.dia, int(d["sequencia"]), "evento"]), total)
		for item: Dictionary in filtrada:
			sorteio -= int(item["peso"])
			if sorteio < 0:
				escolhido = str(item["tipo"])
				break
	var novo := criar(s, escolhido)
	if novo.is_empty():
		return []
	d["por_dia"][dia] = int(d["por_dia"].get(dia, 0)) + 1
	d["ultimo"] = _agora(s)
	return ["evento_dinamico", "trabalho_atualizado"]


static func criar_daily(s: GameState) -> void:
	if not ativa(s) or Releases.estado_entrega(s).is_empty():
		return
	var d := _init_estado(s)
	for id in d["ordem"]:
		var ev: Dictionary = d["eventos"][id]
		if str(ev["canal"]) == "daily" and int(ev["dia"]) == s.dia:
			return
	_atualizar_incidentes(s, d)
	var lista := candidatos(s, true)
	var melhor := "daily_normal"
	var peso := -1
	for item: Dictionary in lista:
		if int(item["peso"]) > peso:
			peso = int(item["peso"])
			melhor = str(item["tipo"])
	criar(s, melhor)


## Criação pelo domínio. Os testes também usam esta função para montar um cenário.
static func criar(s: GameState, tipo: String) -> Dictionary:
	if not ativa(s) or definicao(tipo).is_empty():
		return {}
	var d := _init_estado(s)
	var cfg: Dictionary = definicao(tipo)
	var c := contexto(s)
	if EventosEquipe.eh(tipo):
		if not EventosEquipe.disponivel(s, tipo):
			return {}
		EventosEquipe.contexto(s, tipo, c)
	elif not _condicao(s, str(cfg["condicao"]), c):
		return {}
	var seq := int(d["sequencia"]) + 1
	var id := "evento:%s:%d" % [str(d["contrato_id"]), seq]
	var ev := _v(s, {
		"id": id, "tipo": tipo, "canal": str(cfg["canal"]), "estado": "aberto",
		"sprint": int(c["sprint"]), "release_id": str(c["release_id"]),
		"dia": s.dia, "minuto": s.minuto, "contexto": c,
		"obrigatorio": bool(cfg["obrigatorio"]), "reconhecido": false,
		"investigacoes": [], "tentativas": [], "historico": [], "decisao": "",
		"resultado": "", "requer_investigacao": false,
	})
	if tipo == "incidente":
		var possiveis := incidentes_possiveis(s)
		var b: Dictionary = possiveis[0]
		for outro: Dictionary in possiveis:
			if int(outro["quantidade"]) * int(outro["exposicao"]) > int(b["quantidade"]) * int(b["exposicao"]):
				b = outro
		var prod: Dictionary = Releases.estado_entrega(s)["producao"]
		ev["bug"] = str(b["codigo"])
		ev["feature"] = str(b["feature"])
		ev["producao_release"] = str(prod["release_id"])
		ev["release_id"] = str(prod["release_id"])
		ev["criticidade"] = criticidade(s, str(b["feature"]))
		ev["severidade"] = calcular_severidade(int(b["quantidade"]), int(b["exposicao"]), str(ev["criticidade"]), 0)
		ev["obrigatorio"] = str(ev["severidade"]) in ["P0", "P1"]
		d["indicadores"]["incidentes"] = int(d["indicadores"]["incidentes"]) + 1
		_registrar_pico(d, ev)
		ev["penalidade_sev"] = ""
	d["sequencia"] = seq
	d["eventos"][id] = ev
	(d["ordem"] as Array).append(id)
	d["indicadores"]["eventos"] = int(d["indicadores"]["eventos"]) + 1
	d["revisao"] = int(d["revisao"]) + 1
	(ev["historico"] as Array).append(_v(s, {"dia": s.dia, "minuto": s.minuto, "texto": "Evento iniciado."}))
	if tipo == "incidente":
		_penalizar_incidente(s, d, ev)
	return ev


# ---------- Ações ----------

static func _erro(motivo: String) -> Dictionary:
	return {"ok": false, "motivo": motivo, "eventos": []}


static func _ok(eventos: Array[String] = []) -> Dictionary:
	if not eventos.has("trabalho_atualizado"):
		eventos.append("trabalho_atualizado")
	return {"ok": true, "eventos": eventos}


static func _inc(d: Dictionary, chave: String, n: int = 1) -> void:
	var ind: Dictionary = d["indicadores"]
	ind[chave] = int(ind.get(chave, 0)) + n


static func _historico(s: GameState, ev: Dictionary, msg: String) -> void:
	(ev["historico"] as Array).append(_v(s, {"dia": s.dia, "minuto": s.minuto, "texto": msg}))


static func _encerrar(s: GameState, ev: Dictionary, situacao: String, msg: String) -> void:
	ev["estado"] = situacao
	ev["reconhecido"] = true
	ev["resultado"] = msg
	ev["fim_dia"] = s.dia
	ev["fim_minuto"] = s.minuto
	ev["historico_fim"] = (Releases.estado_entrega(s).get("historico_producao", []) as Array).size()
	_historico(s, ev, msg)
	var d := estado(s)
	if str(ev["tipo"]) == "incidente" and situacao == "resolvido":
		_inc(d, "incidentes_resolvidos")
		_inc(d, "minutos_incidentes", duracao(s, ev))


static func nome_feature(s: GameState, fid: String) -> String:
	var f := QuadroSprint.feature(s.trabalho.get("sprint", {}), fid)
	if not f.is_empty():
		return str(f.get("nome", fid))
	for r: Dictionary in (Releases.estado_entrega(s).get("releases", {}) as Dictionary).values():
		for item: Dictionary in r.get("escopo", []):
			if str(item["id"]) == fid:
				return str(item["nome"])
	return fid


static func descricao(s: GameState, ev: Dictionary) -> String:
	var cfg: Dictionary = definicao(str(ev["tipo"]))
	var c: Dictionary = (ev["contexto"] as Dictionary).duplicate(true)
	if str(ev["tipo"]) == "incidente":
		var b := _bug_producao(s, str(ev["bug"]))
		var prod: Dictionary = Releases.estado_entrega(s).get("producao", {})
		c["producao"] = str(prod.get("versao", ""))
		c["feature"] = nome_feature(s, str(ev["feature"]))
		var base := formatar(str(cfg["texto"]), ev["contexto"])
		if str(ev["estado"]) == "mitigado":
			return base + "\n" + texto("mitigado")
		if not b.is_empty():
			base += "\n" + formatar(texto("incidente_sintoma"), c)
		return base
	return formatar(str(cfg["texto"]), c)


static func titulo(ev: Dictionary) -> String:
	var t := str(definicao(str(ev["tipo"]))["titulo"])
	if str(ev["tipo"]) == "incidente":
		return "%s · %s" % [str(ev["severidade"]), t]
	return t


static func evidencias(s: GameState, ev: Dictionary) -> Array[String]:
	var lista: Array[String] = []
	if str(ev.get("tipo", "")) != "incidente":
		return lista
	var e := Releases.estado_entrega(s)
	var prod: Dictionary = e.get("producao", {})
	var b := _bug_producao(s, str(ev["bug"]))
	if b.is_empty():
		b = (e["bugs"].get(str(ev["bug"]), {}) as Dictionary).duplicate(true)
		b["exposicao"] = 0
	var r := Releases.release(s, str(prod.get("release_id", "")))
	if r.is_empty():
		r = Releases.release(s, str(ev.get("producao_release", "")))
	var cenario: Dictionary = r.get("cenario", {})
	var exposicao := int(b.get("exposicao", 0))
	var usuarios := int(ev["contexto"].get("usuarios", 0))
	var c := {
		"bug": str(ev["bug"]), "feature": nome_feature(s, str(ev["feature"])),
		"producao": str(prod.get("versao", "")), "quantidade": int(b.get("quantidade", 0)),
		"migracao": str(cenario.get("migracao", "nenhuma")), "exposicao": exposicao,
		"afetados": int(usuarios * exposicao / 100.0), "usuarios": usuarios,
		"criticidade": str(ev["criticidade"]), "duracao": duracao(s, ev),
	}
	for tipo: String in ev["investigacoes"]:
		var linha := formatar(texto(tipo), c)
		if tipo == "logs":
			linha += " Infraestrutura: %s. Dados compatíveis com a versão anterior: %s." % [
				str(cenario.get("nome", "")), "sim" if bool(cenario.get("dados_compativeis", false)) else "não"]
			var anterior: Dictionary = prod.get("anterior", {})
			if not anterior.is_empty():
				linha += " Versão anterior: %s." % str(anterior.get("versao", ""))
		lista.append(linha)
	return lista


static func _alvo(s: GameState, ev: Dictionary) -> Dictionary:
	var codigo := str(ev["contexto"].get("alvo_codigo", ""))
	var c := _card(s, codigo)
	if c.is_empty() or str(c.get("tipo", "atividade")) != "atividade" or str(c.get("etapa", "")) != "a_fazer" \
			or int(c.get("tentativas", 0)) != 0:
		return {}
	for b: Dictionary in s.trabalho["sprint"]["tarefas"]:
		if str(b.get("tipo", "")) == "bug" and str(b.get("origem_codigo", "")) == codigo:
			return {}
	return c


static func _proximo_ponto(pontos: int) -> int:
	for p: int in QuadroSprint.FIBONACCI:
		if p > pontos:
			return p
	return pontos


static func _habilidade(s: GameState, h: String) -> String:
	if h == "stack":
		return str(DesafiosTrabalho.ATRIBUTO_DA_STACK.get(DesafiosTrabalho.stack(s), "back"))
	return h


static func _tentativas_hoje(s: GameState, ev: Dictionary) -> int:
	var n := 0
	for t: Dictionary in ev.get("tentativas", []):
		if int(t["dia"]) == s.dia:
			n += 1
	return n


static func _motivo_opcao(s: GameState, ev: Dictionary, op: Dictionary) -> String:
	if EventosEquipe.eh(str(ev["tipo"])):
		return EventosEquipe.motivo(s, ev, op)
	var efeito := str(op["efeito"])
	var r := Releases.atual(s)
	match efeito:
		"po_negociar", "gestor_replanejar":
			if _alvo(s, ev).is_empty():
				return "A atividade escolhida já foi iniciada ou não existe."
		"escopo_aceitar":
			var c := _alvo(s, ev)
			if c.is_empty():
				return "A atividade já foi iniciada ou não existe."
			if int(c["pontos"]) >= 21:
				return "A atividade já está na estimativa máxima."
		"escopo_negociar", "escopo_alternativa":
			if int(ev["sprint"]) != int(s.trabalho.get("sprint_numero", 1)):
				return "A sprint mudou."
		"bugs_aceitar", "bugs_negociar":
			if r.is_empty() or str(r["id"]) != str(ev["release_id"]) \
					or str(r["estado"]) not in ["em_preparacao", "pronta_para_deploy"] \
					or (r["bugs_conhecidos"] as Array).is_empty():
				return "A release não está mais aguardando essa publicação."
			if efeito == "bugs_negociar" and estrategias_limitadas(s, r).is_empty():
				return "A infraestrutura não permite limitar a exposição destes bugs."
	if efeito in ["po_aceitar", "po_negociar", "po_alternativa"] and int(ev["sprint"]) != int(s.trabalho.get("sprint_numero", 1)):
		return "A sprint mudou."
	return ""


## Estratégias que publicam todos os bugs conhecidos para menos da metade dos usuários.
static func estrategias_limitadas(s: GameState, r: Dictionary) -> Array:
	var lista: Array = []
	for id: String in ["canary", "feature_flags"]:
		var info := Releases.estrategia_info(s, r, id)
		if bool(info["disponivel"]) and int(info["maior_exposicao_bug"]) <= 50:
			lista.append(id)
	return lista


static func opcoes(s: GameState, ev: Dictionary) -> Array:
	var lista: Array = []
	if ev.is_empty() or not aberto(ev):
		return lista
	if str(ev["tipo"]) == "incidente":
		return estrategias_incidente(s, ev)
	for op: Dictionary in definicao(str(ev["tipo"]))["opcoes"]:
		var motivo := _motivo_opcao(s, ev, op)
		var nome := str(op["nome"])
		if str(op["efeito"]) in ["po_negociar", "gestor_replanejar", "escopo_aceitar"] and motivo.is_empty():
			nome += " · " + str(_alvo(s, ev).get("codigo", ""))
		lista.append({"id": str(op["id"]), "nome": nome, "tempo": int(op["tempo"]),
			"disponivel": motivo.is_empty(), "motivo": motivo, "d20": op.has("d20")})
	return lista


static func _opcao(tipo: String, id: String) -> Dictionary:
	for op: Dictionary in definicao(tipo).get("opcoes", []):
		if str(op["id"]) == id:
			return op
	return {}


static func estrategias_incidente(s: GameState, ev: Dictionary) -> Array:
	var lista: Array = []
	var e := Releases.estado_entrega(s)
	var prod: Dictionary = e["producao"]
	var r := Releases.release(s, str(prod.get("release_id", "")))
	if r.is_empty():
		return lista
	var c: Dictionary = r["cenario"]
	var cfg: Dictionary = dados()["incidente"]
	var b := _bug_producao(s, str(ev["bug"]))
	var registro: Dictionary = e["bugs"].get(str(ev["bug"]), {})
	var investigado := (ev["investigacoes"] as Array).has("logs")
	var rb := Releases.contexto_rollback(s, r)
	var anterior: Dictionary = prod.get("anterior", {})
	var anterior_tem_bug := false
	for outro: Dictionary in anterior.get("bugs", []):
		if str(outro["codigo"]) == str(ev["bug"]):
			anterior_tem_bug = true

	var hotfix := {"id": "hotfix", "nome": str(cfg["hotfix"]["nome"]), "tempo": int(cfg["hotfix"]["tempo"]),
		"disponivel": true, "motivo": "", "d20": true}
	lista.append(hotfix)

	if str(ev["estado"]) != "mitigado" and int(b.get("exposicao", 0)) > 0 \
			and (c["estrategias"] as Array).has("feature_flags"):
		lista.append({"id": "mitigacao", "nome": str(cfg["mitigacao"]["nome"]), "tempo": int(cfg["mitigacao"]["tempo"]),
			"disponivel": true, "motivo": "", "d20": true})

	if bool(rb.get("possivel", false)) and not anterior_tem_bug:
		lista.append({"id": "rollback", "nome": "Rollback", "tempo": int(rb["tempo"]),
			"disponivel": true, "motivo": "", "d20": true})

	var corrigido := bool(registro.get("corrigido", false))
	var falhou := false
	for t: Dictionary in ev["tentativas"]:
		if str(t["estrategia"]) in ["hotfix", "rollback"] and str(t["resultado"]) not in ["sucesso", "sucesso_critico"]:
			falhou = true
	if corrigido or falhou or str(c["migracao"]) == "irreversivel" or not bool(c["dados_compativeis"]) or not bool(c["rollback"]):
		lista.append({"id": "roll_forward", "nome": str(cfg["roll_forward"]["nome"]),
			"tempo": int(cfg["roll_forward"]["tempo_corrigido"] if corrigido else cfg["roll_forward"]["tempo"]),
			"disponivel": true, "motivo": "", "d20": true})

	lista.append({"id": "incorreta", "nome": str(cfg["incorreta"]["nome"]), "tempo": int(cfg["incorreta"]["tempo"]),
		"disponivel": true, "motivo": "", "d20": false})

	for op: Dictionary in lista:
		if str(op["id"]) == "incorreta":
			continue
		if not investigado:
			op["disponivel"] = false
			op["motivo"] = "Consulte os logs antes de escolher uma resolução."
		elif bool(ev.get("requer_investigacao", false)):
			op["disponivel"] = false
			op["motivo"] = "Investigue novamente antes de tentar outra resolução."
		elif str(op["id"]) == "mitigacao" and not (ev["investigacoes"] as Array).has("metricas"):
			op["disponivel"] = false
			op["motivo"] = "Consulte as métricas para delimitar a mitigação."
		elif _tentativas_hoje(s, ev) >= int(dados()["limites"]["tentativas_por_dia"]):
			op["disponivel"] = false
			op["motivo"] = "Limite de tentativas deste incidente atingido hoje."
	return lista


static func montar_d20(s: GameState, ev: Dictionary, escolha: String) -> Dictionary:
	var e := Releases.estado_entrega(s)
	var r := Releases.atual(s)
	var habilidade := ""
	var dificuldade := 0
	var tempo := 0
	var nome := ""
	var mods: Array = []
	if str(ev["tipo"]) == "incidente":
		r = Releases.release(s, str(e["producao"].get("release_id", "")))
		if r.is_empty():
			return {}
		var c: Dictionary = r["cenario"]
		if escolha == "rollback":
			var rb := Releases.contexto_rollback(s, r)
			habilidade = "devops"
			dificuldade = int(rb["dificuldade"])
			tempo = int(rb["tempo"])
			nome = "Rollback"
			mods = (rb["modificadores"] as Array).duplicate(true)
		elif escolha in ["hotfix", "mitigacao", "roll_forward"]:
			var cfg: Dictionary = dados()["incidente"][escolha]
			habilidade = _habilidade(s, str(cfg["habilidade"]))
			dificuldade = int(cfg["dificuldade"])
			tempo = int(cfg["tempo"])
			nome = str(cfg["nome"])
			var corrigido := bool(e["bugs"].get(str(ev["bug"]), {}).get("corrigido", false))
			if escolha == "roll_forward" and corrigido:
				tempo = int(cfg["tempo_corrigido"])
			if escolha == "hotfix" and corrigido:
				mods.append({"nome": "Correção já concluída no quadro", "valor": 2})
			if int(c["divida"]) >= 3:
				mods.append({"nome": "Dívida técnica acumulada", "valor": -1})
			if int(c["cobertura"]) >= 80:
				mods.append({"nome": "Cobertura de testes alta", "valor": 1})
			if Releases.monitoramento_ativo(s, r):
				mods.append({"nome": "Monitoramento ativo", "valor": 1})
		else:
			return {}
		if (ev["investigacoes"] as Array).has("metricas") and escolha in ["mitigacao", "hotfix"]:
			mods.append({"nome": "Métricas analisadas", "valor": 1})
		if bool(ev.get("apoio", false)):
			mods.append({"nome": "Apoio combinado na daily", "valor": 1})
	else:
		var op := _opcao(str(ev["tipo"]), escolha)
		if op.is_empty() or not op.has("d20"):
			return {}
		habilidade = _habilidade(s, str(op["d20"]["habilidade"]))
		dificuldade = int(op["d20"]["dificuldade"])
		tempo = int(op["tempo"])
		nome = str(op["nome"])
		var c: Dictionary = r.get("cenario", {})
		if int(c.get("divida", 0)) >= 3:
			mods.append({"nome": "Dívida técnica acumulada", "valor": -1})
		if int(c.get("cobertura", 0)) >= 80:
			mods.append({"nome": "Cobertura de testes alta", "valor": 1})
		if bool(s.trabalho.get("manual", false)):
			mods.append({"nome": "Manual do time lido", "valor": 1})
	var consequencias: Dictionary = {}
	for resultado: String in MotorD20.RESULTADOS:
		var sucesso := resultado in ["sucesso", "sucesso_critico"]
		consequencias[resultado] = {"descricao": "Operação concluída." if sucesso else "A operação não foi concluída."}
	return {
		"id": "evento_dinamico", "tipo": "operacional", "flag": FLAG,
		"titulo": nome, "descricao": titulo(ev), "habilidade": habilidade,
		"dificuldade": dificuldade, "tempo": tempo, "modificadores": mods,
		"estrategias": {}, "estrategia_padrao": "",
		"vinculos": Releases._vinculos(e, r) if not r.is_empty() else {},
		"respeitar_daily": true, "consequencias": consequencias,
	}


static func bloqueio(s: GameState, minutos: int = 0) -> String:
	if not ativa(s):
		return "Os eventos dinâmicos estão desligados."
	var d := estado(s)
	if not (d.get("pendente", {}) as Dictionary).is_empty():
		return "Há uma ação interrompida pela daily. Conclua a reunião."
	return Releases.bloqueio(s, minutos, 0, true)


static func custo_energia(s: GameState, ev: Dictionary, tipo: String, escolha: String, minutos: int) -> int:
	if not EnergiaAtividade.ativa():
		return 0
	return EnergiaAtividade.efetivo(s, EnergiaAtividade.base_evento(ev, tipo, escolha), minutos)


static func motivo_energia(s: GameState, ev: Dictionary, tipo: String, escolha: String, minutos: int) -> String:
	var custo := custo_energia(s, ev, tipo, escolha, minutos)
	return EnergiaAtividade.motivo(s, custo) if custo > 0 else ""


static func _cobrar_no_d20(s: GameState, a: Dictionary, base: int) -> void:
	var custo := EnergiaAtividade.efetivo(s, base, int(a["tempo"]))
	for resultado in a["consequencias"]:
		a["consequencias"][resultado]["energia"] = -custo


## Ponto único de entrada da interface. A revisão impede ações repetidas.
static func executar(s: GameState, operacao: String, parametros: Dictionary = {}, revisao: int = -1, dado_teste: int = 0) -> Dictionary:
	if not ativa(s):
		return _erro("Os eventos dinâmicos estão desligados.")
	Releases.sincronizar(s)
	var d := estado(s)
	if d.is_empty():
		return _erro("Nenhum evento disponível.")
	if revisao >= 0 and revisao != int(d["revisao"]):
		return _erro("Esta ação já foi processada ou a tela mudou.")
	var ev := evento(s, str(parametros.get("evento", "")))
	if ev.is_empty() or not aberto(ev):
		return _erro("Este evento já foi encerrado.")
	if str(ev["canal"]) == "daily":
		return _erro("Esta decisão acontece durante a daily.")
	var obrigatorio := decisao_obrigatoria(s)
	if not obrigatorio.is_empty() and str(obrigatorio["id"]) != str(ev["id"]):
		return _erro("Há outra decisão obrigatória pendente.")
	_atualizar_incidentes(s, d)
	if not aberto(ev):
		return _erro("Este incidente já foi resolvido.")

	match operacao:
		"reconhecer":
			if str(ev["tipo"]) != "incidente":
				return _erro("Escolha uma resposta para continuar.")
			ev["reconhecido"] = true
			d["revisao"] = int(d["revisao"]) + 1
			return _ok()
		"dispensar":
			if bool(ev["obrigatorio"]) or str(ev["tipo"]) == "incidente":
				return _erro("Este evento exige uma decisão.")
			_encerrar(s, ev, "dispensado", "O evento ficou sem atendimento.")
			d["revisao"] = int(d["revisao"]) + 1
			return _ok()
		"investigar":
			return _investigar(s, d, ev, str(parametros.get("fonte", "")))
		"decidir":
			if str(ev["tipo"]) == "incidente":
				return _resolver(s, d, ev, str(parametros.get("opcao", "")), dado_teste)
			return _decidir(s, d, ev, str(parametros.get("opcao", "")), dado_teste)
	return _erro("Operação desconhecida.")


static func _iniciar_acao(s: GameState, d: Dictionary, ev: Dictionary, p: Dictionary, tempo: int, dado_teste: int) -> Dictionary:
	var motivo := bloqueio(s, tempo)
	var energia := 0
	if motivo.is_empty() and EnergiaAtividade.ativa():
		energia = EnergiaAtividade.base_evento(ev, str(p["tipo"]), str(p.get("opcao", "")))
		motivo = motivo_energia(s, ev, str(p["tipo"]), str(p.get("opcao", "")), tempo)
	if not motivo.is_empty():
		return _erro(motivo)
	p["evento"] = str(ev["id"])
	var a: Dictionary = {}
	if str(p["tipo"]) in ["decidir", "resolver"]:
		a = montar_d20(s, ev, str(p.get("opcao", "")))
	var id := ""
	if energia > 0 and not a.is_empty():
		_cobrar_no_d20(s, a, energia)
	if not a.is_empty():
		d["rolagens"] = int(d.get("rolagens", 0)) + 1
		id = JSON.stringify(["evento", str(ev["id"]), int(d["rolagens"])])
		var reg := MotorD20.registrar(s, id, a, "", dado_teste)
		if not bool(reg.get("ok", false)):
			return _erro(MotorD20.texto(str(reg.get("motivo", "invalida"))))
	p["tentativa_id"] = id
	if EventosEquipe.eh(str(ev["tipo"])):
		EventosEquipe.rolar(s, ev, _opcao(str(ev["tipo"]), str(p.get("opcao", ""))), dado_teste)
	d["pendente"] = _v(s, p)
	d["revisao"] = int(d["revisao"]) + 1
	ev["reconhecido"] = true
	d["executando"] = true
	var eventos: Array[String] = []
	if not id.is_empty():
		var ap := MotorD20.aplicar(s, id, s.trabalho)
		eventos.assign(ap.get("eventos", []))
	elif tempo > 0:
		eventos.append_array(Trabalho.gastar_tempo_entrega(s, tempo, energia))
	d.erase("executando")
	retomar(s)
	var resultado := _ok(eventos)
	if not id.is_empty():
		resultado["tentativa"] = MotorD20.tentativa(s, id)
	resultado["pendente"] = not (d["pendente"] as Dictionary).is_empty()
	return resultado


static func retomar(s: GameState) -> void:
	var d := estado(s)
	if d.is_empty() or (d.get("pendente", {}) as Dictionary).is_empty() or bool(d.get("executando", false)):
		return
	if (s.trabalho.get("jornada", {}) as Dictionary).has("saldo_acao"):
		return
	concluir_pendente(s)


static func _decidir(s: GameState, d: Dictionary, ev: Dictionary, escolha: String, dado_teste: int) -> Dictionary:
	var op := _opcao(str(ev["tipo"]), escolha)
	if op.is_empty():
		return _erro("Opção desconhecida.")
	var motivo := _motivo_opcao(s, ev, op)
	if not motivo.is_empty():
		return _erro(motivo)
	return _iniciar_acao(s, d, ev, {"tipo": "decidir", "opcao": escolha}, int(op["tempo"]), dado_teste)


static func _investigar(s: GameState, d: Dictionary, ev: Dictionary, fonte: String) -> Dictionary:
	if str(ev["tipo"]) != "incidente" or not (dados()["investigacao"] as Dictionary).has(fonte):
		return _erro("Investigação desconhecida.")
	if (ev["investigacoes"] as Array).has(fonte) and not bool(ev.get("requer_investigacao", false)):
		return _erro("Esta fonte já foi consultada.")
	return _iniciar_acao(s, d, ev, {"tipo": "investigar", "fonte": fonte}, int(dados()["investigacao"][fonte]), 0)


static func _resolver(s: GameState, d: Dictionary, ev: Dictionary, escolha: String, dado_teste: int) -> Dictionary:
	for op: Dictionary in estrategias_incidente(s, ev):
		if str(op["id"]) != escolha:
			continue
		if not bool(op["disponivel"]):
			return _erro(str(op["motivo"]))
		if escolha == "rollback":
			return _rollback(s, d, ev, dado_teste)
		return _iniciar_acao(s, d, ev, {"tipo": "resolver", "opcao": escolha}, int(op["tempo"]), dado_teste)
	return _erro("Esta estratégia não se aplica à infraestrutura atual.")


static func _rollback(s: GameState, d: Dictionary, ev: Dictionary, dado_teste: int) -> Dictionary:
	var e := Releases.estado_entrega(s)
	var r := Releases.release(s, str(e["producao"]["release_id"]))
	var a := montar_d20(s, ev, "rollback")
	var motivo := bloqueio(s, int(a["tempo"]))
	if motivo.is_empty() and EnergiaAtividade.ativa():
		motivo = motivo_energia(s, ev, "resolver", "rollback", int(a["tempo"]))
		_cobrar_no_d20(s, a, EnergiaAtividade.base_evento(ev, "resolver", "rollback"))
	if not motivo.is_empty():
		return _erro(motivo)
	var id := Releases.id_tentativa(r, "rollback")
	if not MotorD20.tentativa(s, id).is_empty():
		return _erro("Esta tentativa já foi registrada.")
	var reg := MotorD20.registrar(s, id, a, "", dado_teste)
	if not bool(reg.get("ok", false)):
		return _erro(MotorD20.texto(str(reg.get("motivo", "invalida"))))
	var t: Dictionary = reg["tentativa"]
	Releases.transicionar(s, r, "rollback_em_andamento", "rollback de incidente")
	(r["tentativas"] as Array).append(Releases._com_vinculo(e, {
		"id": id, "tipo": "rollback", "estrategia": "rollback", "dia": s.dia, "minuto": s.minuto,
		"resultado": str(t["resultado"]), "dado": int(t["dado"]), "total": int(t["total"]),
		"dificuldade": int(t["dificuldade"]), "concluida": false,
	}))
	r["bonus_recuperacao"] = 0
	e["pendente"] = Releases._com_vinculo(e, {"tipo": "rollback", "release_id": str(r["id"]), "tentativa_id": id})
	d["pendente"] = _v(s, {"tipo": "resolver", "opcao": "rollback", "evento": str(ev["id"]), "tentativa_id": id})
	d["revisao"] = int(d["revisao"]) + 1
	ev["reconhecido"] = true
	d["executando"] = true
	var ap := Releases._aplicar_d20(s, e, id)
	d.erase("executando")
	retomar(s)
	var eventos: Array[String] = []
	eventos.assign(ap.get("eventos", []))
	var resultado := _ok(eventos)
	resultado["tentativa"] = MotorD20.tentativa(s, id)
	resultado["pendente"] = not (d["pendente"] as Dictionary).is_empty()
	return resultado


static func concluir_pendente(s: GameState) -> void:
	var d := estado(s)
	if d.is_empty():
		return
	var p: Dictionary = d.get("pendente", {})
	if p.is_empty():
		return
	d["pendente"] = {}
	var ev := evento(s, str(p["evento"]))
	if ev.is_empty():
		return
	var id := str(p.get("tentativa_id", ""))
	var resultado := "sucesso"
	if not id.is_empty():
		resultado = str(MotorD20.tentativa(s, id).get("resultado", "falha"))
	var sucesso := resultado in ["sucesso", "sucesso_critico"]
	match str(p["tipo"]):
		"investigar":
			var fonte := str(p["fonte"])
			if not (ev["investigacoes"] as Array).has(fonte):
				(ev["investigacoes"] as Array).append(fonte)
			ev["requer_investigacao"] = false
			ev["resultado"] = ""
			_historico(s, ev, "Logs consultados." if fonte == "logs" else "Métricas consultadas.")
			d["aviso"] = ""
		"decidir":
			var op := _opcao(str(ev["tipo"]), str(p["opcao"]))
			var msg := ""
			if EventosEquipe.eh(str(ev["tipo"])):
				var re := EventosEquipe.concluir(s, ev, op)
				ev["decisao"] = str(op["id"])
				_registrar_decisao(s, d, ev, op, bool(re["sucesso"]))
				_encerrar(s, ev, "concluido", str(re["mensagem"]))
				d["aviso"] = str(re["mensagem"])
			elif sucesso:
				msg = _aplicar_efeito(s, d, ev, op)
			else:
				msg = str(op["falha"])
				if resultado == "falha_critica":
					_divida(s, 1)
					msg += " A dívida técnica aumentou."
			if not EventosEquipe.eh(str(ev["tipo"])):
				ev["decisao"] = str(op["id"])
				_registrar_decisao(s, d, ev, op, sucesso)
				var canal_ev := str(ev.get("canal", ""))
				var interacao := "gestor" if canal_ev == "gestor" else ("po" if canal_ev == "po" else "conversa")
				if str(op.get("efeito", "")) in ["po_negociar", "escopo_negociar", "gestor_replanejar"]:
					interacao = "prazo" if str(op.get("efeito", "")) != "gestor_replanejar" else "gestor"
				var social := RpgSocial.reagir(s, "evento:%s:%s" % [str(ev["id"]), str(op["id"])], interacao)
				if not social.is_empty():
					msg = "%s %s" % [msg, social]
				_encerrar(s, ev, "concluido", msg)
				d["aviso"] = msg
		"resolver":
			_concluir_resolucao(s, d, ev, str(p["opcao"]), id, resultado)
	d["revisao"] = int(d["revisao"]) + 1
	d["ultimo"] = _agora(s)
	if Releases.ativa(s):
		Releases.sincronizar(s)
	_atualizar_incidentes(s, d)


# ---------- Efeitos no quadro e nas releases ----------

static func _divida(s: GameState, delta: int) -> void:
	var e := Releases.estado_entrega(s)
	var r := Releases.atual(s)
	if r.is_empty():
		return
	var c: Dictionary = r["cenario"]
	var antes := int(c["divida"])
	var depois := maxi(0, antes + delta)
	c["divida"] = depois
	e["divida_reduzida"] = int(e.get("divida_reduzida", 0)) - (depois - antes)


static func _cobertura(s: GameState, ganho: int) -> void:
	var e := Releases.estado_entrega(s)
	var r := Releases.atual(s)
	if r.is_empty():
		return
	var c: Dictionary = r["cenario"]
	var real := mini(ganho, 100 - int(c["cobertura"]))
	c["cobertura"] = int(c["cobertura"]) + real
	e["cobertura_ganha"] = int(e.get("cobertura_ganha", 0)) + real


static func _novo_card(s: GameState, ev: Dictionary, nome: String, pontos: int, categoria: String = "") -> Dictionary:
	var d := estado(s)
	d["cards"] = int(d.get("cards", 0)) + 1
	var seq := int(d["cards"])
	var numero := int(s.trabalho.get("sprint_numero", 1))
	var fid := "F-E%d" % seq
	var card := _v(s, {
		"id": 0, "codigo": "E-%d.%02d" % [numero, seq], "feature": fid, "tipo": "atividade",
		"titulo": nome, "pontos": pontos, "etapa": "a_fazer", "bugs": 0, "tentativas": 0,
		"variante": posmod(s.semente + seq, 3), "bug": false, "evento_origem": str(ev["id"]),
	})
	if not categoria.is_empty():
		card["categoria"] = categoria
	var f := {"id": fid, "nome": nome, "pontos": pontos, "inicio_dia": s.dia,
		"prazo_dia": s.dia + int(Releases.indicadores(s).get("dias_restantes", 0))}
	return {"card": card, "feature": f}


static func _inserir(s: GameState, item: Dictionary) -> void:
	var sprint: Dictionary = s.trabalho["sprint"]
	var card: Dictionary = (item["card"] as Dictionary).duplicate(true)
	card["id"] = (sprint["tarefas"] as Array).size()
	(sprint["tarefas"] as Array).append(card)
	var f: Dictionary = item.get("feature", {})
	if not f.is_empty() and QuadroSprint.feature(sprint, str(f["id"])).is_empty():
		(sprint["features"] as Array).append(f.duplicate(true))


static func _adicionar(s: GameState, ev: Dictionary, nome: String, pontos: int, categoria: String = "") -> void:
	_inserir(s, _novo_card(s, ev, nome, pontos, categoria))


static func _guardar(s: GameState, d: Dictionary, item: Dictionary) -> void:
	(d["backlog"] as Array).append(item)


static func _mover_para_backlog(s: GameState, d: Dictionary, ev: Dictionary) -> bool:
	var c := _alvo(s, ev)
	if c.is_empty():
		return false
	var sprint: Dictionary = s.trabalho["sprint"]
	var tarefas: Array = sprint["tarefas"]
	var indice := tarefas.find(c)
	_guardar(s, d, {"card": c.duplicate(true), "feature": QuadroSprint.feature(sprint, str(c["feature"])).duplicate(true)})
	tarefas.remove_at(indice)
	for i in tarefas.size():
		var outro: Dictionary = tarefas[i]
		outro["id"] = i
		if str(outro.get("tipo", "")) == "bug" and int(outro.get("origem", -1)) > indice:
			outro["origem"] = int(outro["origem"]) - 1
	var j: Dictionary = s.trabalho.get("jornada", {})
	if j.has("desafio"):
		var aberta := int(j["desafio"].get("tarefa", -1))
		if aberta > indice:
			j["desafio"]["tarefa"] = aberta - 1
	return true


static func _aplicar_efeito(s: GameState, d: Dictionary, ev: Dictionary, op: Dictionary) -> String:
	var efeito := str(op["efeito"])
	var msg := str(op["resultado"])
	var e := Releases.estado_entrega(s)
	var r := Releases.atual(s)
	var j: Dictionary = s.trabalho.get("jornada", {})
	# A daily pode interromper uma decisão; revalida o alvo antes de mudar o quadro.
	var motivo := _motivo_opcao(s, ev, op)
	if not motivo.is_empty():
		return "A decisão não foi aplicada: " + motivo
	match efeito:
		"nenhum":
			pass
		"po_aceitar":
			_adicionar(s, ev, "Solicitação urgente do PO", 3)
		"po_negociar":
			_mover_para_backlog(s, d, ev)
			_adicionar(s, ev, "Solicitação urgente do PO", 3)
		"po_recusar":
			_guardar(s, d, _novo_card(s, ev, "Solicitação do PO", 3))
		"po_alternativa":
			_adicionar(s, ev, "Versão reduzida da solicitação do PO", 1)
		"escopo_aceitar":
			var c := _alvo(s, ev)
			c["pontos"] = _proximo_ponto(int(c["pontos"]))
			c["titulo"] = str(c["titulo"]) + " (escopo alterado)"
			c["evento_escopo"] = str(ev["id"])
		"escopo_negociar":
			_guardar(s, d, _novo_card(s, ev, "Mudança de escopo negociada", 2))
		"escopo_recusar":
			pass
		"escopo_alternativa":
			_adicionar(s, ev, "Ajuste de escopo", 1)
		"bugs_aceitar", "bugs_negociar":
			var aut := Releases.autorizar_publicacao_excepcional(s, str(ev["release_id"]), str(ev["id"]), str(op["nome"]))
			if not bool(aut["ok"]):
				return str(aut["motivo"])
			if efeito == "bugs_negociar":
				r["autorizacao_excepcional"]["limitada"] = true
				if str(r["estado"]) == "pronta_para_deploy" and not estrategias_limitadas(s, r).has(str(r["estrategia"])):
					Releases.transicionar(s, r, "em_preparacao", "exposição limitada negociada com o PO")
		"bugs_recusar":
			pass
		"bugs_alternativa", "dependencia_testes":
			_cobertura(s, 10)
		"gestor_replanejar":
			_mover_para_backlog(s, d, ev)
		"ajuda":
			j["ajuda"] = true
			for id in d["ordem"]:
				var outro: Dictionary = d["eventos"][id]
				if str(outro["tipo"]) == "incidente" and aberto(outro):
					outro["apoio"] = true
		"card_refatoracao":
			_adicionar(s, ev, "Refatoração do código", 2, "refatoracao")
		"card_code_review":
			_adicionar(s, ev, "Code review do time", 1, "code_review")
		"ambiente_corrigir", "integracao_corrigir", "daily_revisao":
			if not r.is_empty() and str(r["estado"]) in ["em_desenvolvimento", "em_preparacao", "pronta_para_deploy", "falha_publicacao"]:
				r["bonus_eventos"] = 1
			else:
				e["bonus_eventos_proximo"] = 1
		"ambiente_reiniciar", "dependencia_ignorar", "divida":
			_divida(s, 1)
		"dependencia_atualizar":
			_divida(s, -1)
		"documentar":
			var reg := Releases._garantir_registro(e, int(s.trabalho.get("sprint_numero", 1)))
			reg["efeitos"]["documentacao"] = true
		"monitoramento":
			var reg := Releases._garantir_registro(e, int(s.trabalho.get("sprint_numero", 1)))
			reg["efeitos"]["monitoramento"] = true
		"daily_priorizar":
			for id in d["ordem"]:
				var outro: Dictionary = d["eventos"][id]
				if str(outro["tipo"]) == "incidente" and aberto(outro):
					outro["prioritario"] = true
	return msg


static func _propor(s: GameState, d: Dictionary, ev: Dictionary, acao: String, proposta: Dictionary) -> void:
	var confianca := int(proposta.get("confianca", 0))
	var estresse := int(proposta.get("estresse", 0))
	var reputacao := int(proposta.get("reputacao", 0))
	if confianca == 0 and estresse == 0 and reputacao == 0:
		return
	var lista: Array = d["balanceamento_pendente"]
	var item := _v(s, {
		"id": "bal:%s:%d" % [str(d.get("contrato_id", "")), lista.size() + 1],
		"evento": str(ev["id"]), "acao": acao, "dia": s.dia,
		"confianca": confianca, "estresse": estresse, "reputacao": reputacao, "aplicado": false,
	})
	lista.append(item)
	# Aplicado uma única vez, no momento em que a decisão é registrada (Lote 4 final).
	if bool(dados().get("aplicar_balanceamento", false)):
		var antes_c := int(s.trabalho.get("confianca", 60))
		var antes_e := s.estresse
		var antes_r := int(d.get("reputacao", REPUTACAO_INICIAL))
		s.trabalho["confianca"] = clampi(antes_c + confianca, 0, 100)
		s.estresse = clampi(antes_e + estresse, 0, 100)
		d["reputacao"] = clampi(antes_r + reputacao, 0, 100)
		item["aplicado"] = true
		item["efetivo"] = {
			"confianca": int(s.trabalho["confianca"]) - antes_c,
			"estresse": s.estresse - antes_e,
			"reputacao": int(d["reputacao"]) - antes_r,
		}


## Abrir um incidente custa o mesmo que resolvê-lo rende, para que criar bug de propósito
## nunca dê saldo positivo. Se a severidade piora para P0/P1, cobra só a diferença.
static func _penalizar_incidente(s: GameState, d: Dictionary, ev: Dictionary) -> void:
	var cfg: Dictionary = dados().get("abertura_incidente", {})
	if cfg.is_empty():
		return
	var grave := str(ev["severidade"]) in ["P0", "P1"]
	var anterior := str(ev.get("penalidade_sev", ""))
	var proposta: Dictionary = {}
	if anterior.is_empty():
		proposta = (cfg["grave" if grave else "leve"] as Dictionary).duplicate()
	elif grave and not anterior in ["P0", "P1"]:
		var g: Dictionary = cfg["grave"]
		var l: Dictionary = cfg["leve"]
		for k in ["confianca", "estresse", "reputacao"]:
			proposta[k] = int(g.get(k, 0)) - int(l.get(k, 0))
	else:
		return
	ev["penalidade_sev"] = str(ev["severidade"])
	_propor(s, d, ev, "abertura_incidente", proposta)


static func _registrar_decisao(s: GameState, d: Dictionary, ev: Dictionary, op: Dictionary, sucesso: bool) -> void:
	_inc(d, "decisoes")
	var escolha := str(op["id"])
	if str(ev["canal"]) == "po":
		match escolha:
			"aceitar":
				_inc(d, "po_aceitas")
			"negociar":
				_inc(d, "po_negociadas")
			"recusar":
				_inc(d, "po_recusadas")
			"alternativa":
				_inc(d, "po_alternativas")
	if escolha in ["ajuda", "colega", "documentar", "manter"]:
		_inc(d, "colaboracao")
	if escolha in ["priorizar", "informar", "replanejar", "negociar"] or str(op["efeito"]) == "bugs_recusar":
		_inc(d, "transparencia")
	if str(op["efeito"]) in ["bugs_aceitar", "bugs_negociar", "divida", "ambiente_reiniciar", "dependencia_ignorar"] \
			or escolha in ["minimizar", "prometer"]:
		_inc(d, "riscos_assumidos")
	var proposta: Dictionary = (op["proposta"] as Dictionary).duplicate(true)
	if not sucesso:
		proposta = {"confianca": 0, "estresse": 1, "reputacao": 0}
	else:
		# Promessas perto do prazo pesam mais; decisões de quem tem mais senioridade também.
		var c: Dictionary = ev["contexto"]
		if escolha == "prometer" and int(c.get("dias", 10)) <= 2:
			proposta["reputacao"] = -2
		if str(ev["canal"]) == "po" and escolha == "aceitar" and int(c.get("restantes", 0)) >= 13:
			proposta["estresse"] = int(proposta["estresse"]) + 1
	_propor(s, d, ev, escolha, proposta)


# ---------- Daily ----------

static func opcoes_daily(s: GameState) -> Array:
	return opcoes(s, daily(s))


## Escolhe a opção contextual correspondente à resposta existente da daily.
## Chamada antes de Trabalho concluir a daily.
static func responder_daily(s: GameState, valor: int) -> String:
	var ev := daily(s)
	if ev.is_empty():
		return ""
	var d := estado(s)
	var escolhida: Dictionary = {}
	for op: Dictionary in definicao(str(ev["tipo"]))["opcoes"]:
		if int(op.get("daily", -1)) == valor:
			escolhida = op
	if escolhida.is_empty():
		return ""
	var motivo := _motivo_opcao(s, ev, escolhida)
	if not motivo.is_empty():
		return ""
	var msg := _aplicar_efeito(s, d, ev, escolhida)
	ev["decisao"] = str(escolhida["id"])
	_registrar_decisao(s, d, ev, escolhida, true)
	_encerrar(s, ev, "concluido", msg)
	d["revisao"] = int(d["revisao"]) + 1
	return msg


static func daily_permitida(s: GameState, valor: int) -> bool:
	var ev := daily(s)
	if ev.is_empty():
		return true
	for op: Dictionary in definicao(str(ev["tipo"]))["opcoes"]:
		if int(op.get("daily", -1)) == valor:
			return _motivo_opcao(s, ev, op).is_empty()
	return false


# ---------- Resolução de incidentes ----------

static func _concluir_resolucao(s: GameState, d: Dictionary, ev: Dictionary, escolha: String, id: String, resultado: String) -> void:
	var e := Releases.estado_entrega(s)
	var sucesso := resultado in ["sucesso", "sucesso_critico"]
	var msg := ""
	if escolha == "incorreta":
		msg = texto("incorreta")
		_divida(s, 1)
		_inc(d, "riscos_assumidos")
		_propor(s, d, ev, escolha, {"confianca": -1, "estresse": 1, "reputacao": 0})
	else:
		(ev["tentativas"] as Array).append(_v(s, {
			"id": id, "estrategia": escolha, "resultado": resultado, "dia": s.dia, "minuto": s.minuto,
		}))
		if sucesso:
			match escolha:
				"mitigacao":
					var b := _bug_producao(s, str(ev["bug"]))
					if not b.is_empty():
						b["exposicao_antes_mitigacao"] = int(b["exposicao"])
						b["exposicao"] = 0
					ev["estado"] = "mitigado"
					msg = texto("mitigado")
					(e["historico_producao"] as Array).append(_v(s, {
						"tipo": "mitigacao", "release_id": str(e["producao"]["release_id"]),
						"versao": str(e["producao"]["versao"]), "bug": str(ev["bug"]),
						"dia": s.dia, "tentativa_id": id,
					}))
				"hotfix", "roll_forward":
					var patch := Releases.publicar_correcao_incidente(s, str(ev["bug"]), escolha, id)
					msg = formatar(texto(escolha), {"versao": str(patch.get("versao", ""))})
					ev["resolucao"] = escolha
				"rollback":
					msg = texto("rollback")
					ev["resolucao"] = "rollback"
			if escolha != "mitigacao":
				var grave := str(ev["severidade"]) in ["P0", "P1"]
				_propor(s, d, ev, escolha, {"confianca": 2 if grave else 1, "estresse": -1, "reputacao": 1 if grave else 0})
				_encerrar(s, ev, "resolvido", msg)
		else:
			msg = texto("falha")
			if escolha == "rollback":
				msg = str(e.get("aviso", msg))
			ev["requer_investigacao"] = true
			if resultado == "falha_critica":
				_divida(s, 1)
				msg += " A dívida técnica aumentou."
			_propor(s, d, ev, escolha, {"confianca": 0, "estresse": 2 if resultado == "falha_critica" else 1, "reputacao": 0})
	ev["resultado"] = msg
	_historico(s, ev, msg)
	d["aviso"] = msg


# ---------- Fim do dia e da sprint ----------

static func fechar_dia(s: GameState) -> void:
	var d := estado(s)
	if d.is_empty():
		return
	concluir_pendente(s)
	for id in d["ordem"]:
		var ev: Dictionary = d["eventos"][id]
		if str(ev["tipo"]) == "incidente":
			continue
		if str(ev["estado"]) == "aberto":
			_encerrar(s, ev, "expirado", "O expediente terminou sem uma decisão.")
	d["revisao"] = int(d["revisao"]) + 1


static func carregar_backlog(s: GameState, pend: Dictionary) -> Dictionary:
	var d := estado(s)
	if d.is_empty():
		return pend
	var cards: Array = pend.get("cards", [])
	var features: Array = pend.get("features", [])
	for item: Dictionary in d["backlog"]:
		var c: Dictionary = (item["card"] as Dictionary).duplicate(true)
		var existe := false
		for outro: Dictionary in cards:
			if str(outro.get("codigo", "")) == str(c["codigo"]):
				existe = true
		if not existe:
			cards.append(c)
		var f: Dictionary = item.get("feature", {})
		if not f.is_empty():
			var tem := false
			for outra: Dictionary in features:
				if str(outra["id"]) == str(f["id"]):
					tem = true
			if not tem:
				features.append(f.duplicate(true))
	d["backlog"] = []
	pend["cards"] = cards
	pend["features"] = features
	return pend


static func concluir_card(s: GameState, card: Dictionary) -> void:
	if not ativa(s):
		return
	var categoria := str(card.get("categoria", ""))
	if categoria == "refatoracao":
		_divida(s, -1)
		Empresas.registrar(s, "refatoracao", "%s:%d:%s" % [str(s.trabalho.get("vinculo", "")), int(s.trabalho.get("sprint_numero", 0)), str(card.get("codigo", card.get("id", "")))])
	elif categoria == "code_review":
		var r := Releases.atual(s)
		if not r.is_empty():
			r["bonus_revisao"] = 1


## Próximo minuto em que um evento pode surgir, para "Cumprir restante" não pular todos.
static func proximo_minuto(s: GameState) -> int:
	if not ativa(s):
		return -1
	var d := estado(s)
	var lim: Dictionary = dados()["limites"]
	var h := Trabalho.horario(s)
	var critico := incidente_critico_pendente(s)
	if not critico and int(d.get("por_dia", {}).get(str(s.dia), 0)) >= int(lim["por_dia"]):
		return -1
	var proximo := maxi(s.minuto + 1, int(h["inicio"]) + int(lim["inicio_apos"]))
	var ultimo := int(d.get("ultimo", -1))
	if ultimo >= 0 and not critico:
		proximo = maxi(proximo, ultimo + int(lim["intervalo"]) - s.dia * 1440)
	if proximo > int(h["fim"]) - int(lim["fim_antes"]):
		return -1
	return proximo
