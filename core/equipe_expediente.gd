class_name EquipeExpediente
extends RefCounted
## Liga o domínio Equipe ao expediente do jogador (sublote 6E, ADR 0041).
## Dados opcionais em s.trabalho["equipe"], criados só com as flags ligadas.

const FLAG := "equipe_v1"
const CHAVE := "equipe"


static func habilitada() -> bool:
	return MotorD20.habilitado(FLAG) and Responsabilidades.ativa() and ContinuidadeExpediente.ativa()


static func ativa(s: GameState) -> bool:
	return s != null and not s.emprego.is_empty() and habilitada() and ContinuidadeExpediente.ciclo_ativo(s) \
		and str(s.trabalho.get("vinculo", "")) == str(s.emprego.get("candidatura", "emprego")) \
		and (Responsabilidades.permitido(s, "delegar") or (s.trabalho.has(CHAVE) and Responsabilidades.permitido(s, "ver_equipe")))


static func estado(s: GameState) -> Dictionary:
	return s.trabalho.get(CHAVE, {}) if s != null else {}


static func cards(s: GameState) -> Array:
	return s.trabalho.get("sprint", {}).get("tarefas", [])


static func agora(s: GameState) -> int:
	return s.dia * 1440 + s.minuto


static func custo(chave: String) -> int:
	return int(Equipe.cfg("custos_energia").get(chave, 0))


static func acao(id: String) -> Dictionary:
	return Equipe.cfg("acoes").get(id, {})


static func custo_acao(s: GameState, id: String) -> int:
	var a := acao(id)
	return EnergiaAtividade.efetivo(s, custo(str(a["custo"])), int(a["minutos"]))


static func motivo_acao(s: GameState, id: String) -> String:
	var a := acao(id)
	var base := custo(str(a["custo"]))
	var m := Releases.bloqueio(s, int(a["minutos"]), base)
	if m.is_empty():
		m = EnergiaAtividade.motivo(s, custo_acao(s, id))
	return m


# ---------- Ciclo de vida ----------

static func sincronizar(s: GameState) -> void:
	if not ativa(s):
		if s != null and s.trabalho.has(CHAVE) and habilitada():
			_desativar(s)
		return
	var e := estado(s)
	var cargo := Responsabilidades.cargo_atual(s)
	if e.is_empty():
		var comp := Equipe.cfg("composicao")
		var h := Trabalho.horario(s)
		var empresa := Empresas.id_empregador(s)
		e = Equipe.criar(empresa if not empresa.is_empty() else str(s.trabalho.get("vinculo", "")), s.semente, "jogo",
			comp.get(cargo, comp["padrao"]), Responsabilidades.especialidade_atual(s), int(h["inicio"]), int(h["fim"]), agora(s))
		s.trabalho[CHAVE] = e
	if not bool(e.get("ativa", true)):
		e["ativa"] = true
		e["relogio"] = agora(s)
	e["lider"] = cargo
	var sprint: Dictionary = s.trabalho["sprint"]
	if not sprint.has("equipe"):
		sprint["equipe"] = true
		_planejar(s, e, int(Equipe.cfg("sprint")["ocupacao_percentual"]), 0)


## Cargo sem delegação: as atividades voltam ao quadro e o histórico da equipe fica guardado.
static func _desativar(s: GameState) -> void:
	var e := estado(s)
	if not bool(e.get("ativa", true)):
		return
	for c: Dictionary in cards(s):
		if c.has("responsavel"):
			_devolver(e, c)
		c.erase("equipe")
	e["ativa"] = false


static func _devolver(e: Dictionary, c: Dictionary) -> void:
	Equipe.liberar(e, c)
	c["etapa"] = "a_fazer" if int(c.get("tentativas", 0)) == 0 else "andamento"


static func disponivel(s: GameState, m: Dictionary, ate_dia: int = -1) -> int:
	var sprint: Dictionary = s.trabalho["sprint"]
	var fim := int(sprint["fim_dia"]) if ate_dia < 0 else mini(ate_dia, int(sprint["fim_dia"]))
	var total := 0
	var inicio := maxi(s.dia, int(sprint["inicio_dia"]))
	for dia in range(inicio, fim + 1):
		if not Trabalho.dia_util_em(s, dia):
			continue
		total += Equipe.minutos_no_dia(m, s.minuto if dia == s.dia else 0, 1440)
	return total


static func _capacidade_time(s: GameState, e: Dictionary) -> int:
	var minutos := 0
	for m: Dictionary in e["membros"]:
		minutos += maxi(0, disponivel(s, m) - int(Equipe.carga(m, cards(s))["minutos"]))
	return int(minutos / float(Equipe.cfg("execucao")["minutos_por_ponto"]))


static func _planejar(s: GameState, e: Dictionary, percentual: int, ciclo: int) -> Array:
	var cfg := Equipe.cfg("sprint")
	var sprint: Dictionary = s.trabalho["sprint"]
	var pendente := 0
	for c: Dictionary in cards(s):
		if bool(c.get("equipe", false)) and not c.has("responsavel") and str(c["etapa"]) != "concluida":
			pendente += int(c.get("pontos", 0))
	var livre := int(_capacidade_time(s, e) * percentual / 100.0) - pendente
	var tamanhos: Array = cfg["pontos_feature"]
	var criados: Array = []
	var membros: Array = e["membros"]
	if membros.is_empty():
		return criados
	var inicio := maxi(s.dia, int(sprint["inicio_dia"]))
	for i in int(cfg["max_features"]):
		var pontos := 0
		for k in tamanhos.size():
			var t := int(tamanhos[posmod(i + k + int(e["sequencia"]), tamanhos.size())])
			if t <= livre:
				pontos = t
				break
		if pontos == 0:
			for p: int in QuadroSprint.FIBONACCI:
				if p <= livre:
					pontos = p
		if pontos == 0:
			break
		livre -= pontos
		e["sequencia"] = int(e["sequencia"]) + 1
		var seq := int(e["sequencia"])
		var dono: Dictionary = membros[posmod(seq - 1, membros.size())]
		var esp := str(dono["especialidade"])
		var cargo := str(dono["cargo"])
		var fid := "F-Q%d" % seq
		var prazo := mini(int(sprint["fim_dia"]), QuadroSprint._dias_uteis_a_partir(s, inicio, int(QuadroSprint.DIAS_ESTIMATIVA[pontos])))
		var f := {"id": fid, "nome": Responsabilidades.nome_feature(cargo, esp, seq), "pontos": pontos,
			"inicio_dia": inicio, "prazo_dia": prazo, "equipe": true}
		var divisao: Array = QuadroSprint.DIVISOES[pontos]
		var anterior := ""
		for k in divisao.size():
			var codigo := "Q-%d.%02d" % [seq, k + 1]
			var c := {"id": 0, "codigo": codigo, "feature": fid, "tipo": "atividade", "titulo": "",
				"pontos": int(divisao[k]), "etapa": "a_fazer", "bugs": 0, "tentativas": 0,
				"variante": posmod(s.semente + seq + k, 3), "bug": false, "equipe": true}
			Responsabilidades.aplicar(c, cargo, esp, seq + k, seq)
			c.erase("gestao")
			if k == 1:
				c["depende"] = anterior
			if ciclo > 0:
				c["ciclo"] = ciclo
			anterior = codigo
			EventosDinamicos._inserir(s, {"card": c, "feature": f})
			criados.append({"codigo": codigo, "pontos": int(c["pontos"])})
	return criados


static func refinar(s: GameState, reg: Dictionary) -> void:
	var e := estado(s)
	if e.is_empty():
		return
	var novos := _planejar(s, e, int(Equipe.cfg("sprint")["refinamento_percentual"]), ContinuidadeExpediente.ciclo(s) + 1)
	(reg["quadro"] as Array).append_array(novos)
	reg["equipe"] = novos.size()


static func encerrar_sprint(s: GameState, sprint: Dictionary) -> void:
	var e := estado(s)
	if e.is_empty() or not bool(sprint.get("equipe", false)):
		return
	var numero := int(s.trabalho.get("sprint_numero", 1))
	for x: Dictionary in e["sprints"]:
		if int(x["sprint"]) == numero:
			return
	var lista: Array = sprint["tarefas"]
	var total := 0
	var feito := 0
	for c: Dictionary in lista:
		if bool(c.get("equipe", false)) and str(c.get("tipo", "")) != "bug":
			total += int(c.get("pontos", 0))
			if str(c["etapa"]) == "concluida":
				feito += int(c.get("pontos", 0))
	(e["sprints"] as Array).append({"sprint": numero, "desempenho": Equipe.desempenho(e, lista), "pontos": feito, "total": total})
	while (e["sprints"] as Array).size() > int(Equipe.dados()["historico_maximo"]):
		(e["sprints"] as Array).pop_front()
	var l := Equipe.cfg("lideranca")
	if bool(l["aplicar"]) and total > 0 and feito >= total:
		Trabalho._confianca(s, int(l["confianca_meta_equipe"]))
	for m: Dictionary in e["membros"]:
		m["sobrecarregado"] = false
	# Rolagens de cards encerrados já estão no histórico.
	var manter := {}
	for c: Dictionary in lista:
		if str(c["etapa"]) != "concluida":
			manter[str(c["codigo"])] = true
	var salvas: Dictionary = e["rolagens"]
	for id in salvas.keys():
		if not manter.has(str(salvas[id]["codigo"])):
			salvas.erase(id)


# ---------- Execução autônoma ----------

static func atualizar(s: GameState, dado_teste := 0) -> Array[String]:
	if not ativa(s):
		return []
	var e := estado(s)
	if e.is_empty():
		return []
	var fim := agora(s)
	var t := int(e["relogio"])
	if fim <= t:
		return []
	var lista := cards(s)
	var passo := maxi(1, int(Equipe.cfg("execucao")["passo"]))
	var sprint: Dictionary = s.trabalho["sprint"]
	var mudou := false
	while t < fim:
		var dia := int(t / 1440.0)
		var minuto := t % 1440
		if dia < int(sprint["inicio_dia"]) or dia > int(sprint["fim_dia"]) or not Trabalho.dia_util_em(s, dia) or minuto >= GameClock.FIM_DIA:
			t = mini(fim, (dia + 1) * 1440)
			continue
		if minuto < GameClock.INICIO_DIA:
			t = mini(fim, dia * 1440 + GameClock.INICIO_DIA)
			continue
		Equipe.novo_dia(e, dia)
		# Passos alinhados ao relógio: avançar de 1 em 1 ou de uma vez dá o mesmo resultado.
		var proximo := t + (passo - minuto % passo)
		if proximo > fim:
			break
		var n := proximo - t
		for m: Dictionary in e["membros"]:
			if not Equipe.em_jornada(m, minuto):
				continue
			if _esperas(s, e, m, n):
				mudou = true
			var c := Equipe.trabalhar(m, lista, n, minuto)
			if not c.is_empty():
				_concluir(s, e, m, c, dia, dado_teste)
				mudou = true
		t = proximo
	e["relogio"] = t
	if mudou:
		e["revisao"] = int(e["revisao"]) + 1
		Releases.sincronizar(s)
		return ["trabalho_atualizado"]
	return []


static func _esperas(s: GameState, e: Dictionary, m: Dictionary, n: int) -> bool:
	var mudou := false
	for codigo in (m["atividades"] as Array).duplicate():
		var c := Equipe.card_por_codigo(cards(s), str(codigo))
		if c.is_empty():
			(m["atividades"] as Array).erase(codigo)
			continue
		if c.has("impedimento"):
			c["impedimento"]["espera"] = int(c["impedimento"]["espera"]) + n
			if int(c["impedimento"]["espera"]) >= int(Equipe.cfg("impedimento")["automatico_minutos"]):
				Equipe.desimpedir(m, c)
				mudou = true
		elif c.has("revisao_pendente"):
			c["revisao_pendente"]["espera"] = int(c["revisao_pendente"]["espera"]) + n
			if int(c["revisao_pendente"]["espera"]) >= int(Equipe.cfg("revisao")["automatica_minutos"]):
				_aprovar(s, e, m, c, false)
				mudou = true
	return mudou


static func _concluir(s: GameState, e: Dictionary, m: Dictionary, c: Dictionary, dia: int, dado_teste: int) -> void:
	var reg := Equipe.rolar(e, m, c, dado_teste)
	var tipo := str(reg["tipo"])
	var r := Equipe.cfg("resultado")
	match tipo:
		"atraso":
			Equipe.recuar(c, int(r["atraso_percentual"]))
			c["atrasada"] = true
			Equipe.registrar(e, m, c, tipo, dia)
		"impedimento":
			Equipe.impedir(e, m, c, agora(s))
			Equipe.registrar(e, m, c, tipo, dia)
		"retrabalho":
			var res := _aplicar(s, m, c, "errada")
			Equipe.recuar(c, int(r["retrabalho_percentual"]))
			c["atrasada"] = true
			Equipe.registrar(e, m, c, tipo, dia, int(res["bugs"]))
		_:
			if Equipe.precisa_revisao(m, c) and Responsabilidades.permitido(s, "revisar_codigo"):
				c["revisao_pendente"] = {"tipo": tipo, "espera": 0, "dia": dia}
				c["etapa"] = "revisao"
				_avisar(s, "resultado_revisao", m, c)
				return
			_entregar(s, e, m, c, tipo, dia)
	_avisar(s, "resultado_" + tipo, m, c)


static func _avisar(s: GameState, chave: String, m: Dictionary, c: Dictionary) -> void:
	Trabalho._nota(s, Equipe.texto(chave, {"membro": str(m["nome"]), "codigo": str(c["codigo"])}))


static func _aplicar(s: GameState, m: Dictionary, c: Dictionary, resposta: String) -> Dictionary:
	c.erase("resultado_aplicado")
	var res := QuadroSprint.aplicar_resultado(s, int(c["id"]), resposta)
	if int(res["bug_card"]) >= 0:
		var b: Dictionary = cards(s)[int(res["bug_card"])]
		b["equipe"] = true
		for k in ["cargo", "especialidade", "habilidade", "responsabilidade", "ciclo"]:
			if c.has(k):
				b[k] = c[k]
		b["executor_origem"] = str(m["id"])
	return res


static func _entregar(s: GameState, e: Dictionary, m: Dictionary, c: Dictionary, tipo: String, dia: int) -> void:
	var res := _aplicar(s, m, c, "correta" if tipo == "correta" else "parcial")
	c["executor"] = str(m["id"])
	c["resultado_equipe"] = tipo
	Equipe.liberar(e, c)
	Equipe.registrar(e, m, c, tipo, dia, int(res["bugs"]))
	EventosDinamicos.concluir_card(s, c)
	ContinuidadeExpediente.concluir_card(s, c)
	if str(c.get("tipo", "")) != "bug":
		var l := Equipe.cfg("lideranca")
		var pts := int(l["pontos_por_entrega"]) + (int(l["bonus_compativel"]) if bool(c.get("compativel", false)) else 0)
		_liderar(s, e, "entrega:" + str(c["codigo"]), pts)


static func _aprovar(s: GameState, e: Dictionary, m: Dictionary, c: Dictionary, pelo_jogador: bool) -> void:
	var rev: Dictionary = c["revisao_pendente"]
	var tipo := str(rev["tipo"])
	# A revisão do jogador corrige defeitos antes da entrega.
	if pelo_jogador and tipo in ["parcial", "bugs"]:
		tipo = "correta"
	c["revisado"] = true
	_entregar(s, e, m, c, tipo, s.dia)


## Pontos de liderança ficam registrados como proposta. Nenhum XP técnico é concedido.
static func _liderar(s: GameState, e: Dictionary, chave: String, pontos: int) -> void:
	var l := Equipe.cfg("lideranca")
	var k := str(int(s.trabalho.get("sprint_numero", 1)))
	var todas: Dictionary = e["lideranca"]
	if not todas.has(k):
		todas[k] = {"pontos": 0, "chaves": {}, "aplicado": false}
	var d: Dictionary = todas[k]
	if (d["chaves"] as Dictionary).has(chave):
		return
	d["chaves"][chave] = true
	d["pontos"] = mini(int(l["limite_por_sprint"]), int(d["pontos"]) + pontos)
	d["aplicado"] = bool(l["aplicar"])


static func lideranca(s: GameState) -> int:
	return int(estado(s).get("lideranca", {}).get(str(int(s.trabalho.get("sprint_numero", 1))), {}).get("pontos", 0))


# ---------- Integração com o quadro ----------

static func motivo_card(s: GameState, c: Dictionary) -> String:
	if not c.has("responsavel") or not ativa(s):
		return ""
	var m := Equipe.membro(estado(s), str(c["responsavel"]))
	return Equipe.texto("com_membro", {"codigo": str(c.get("codigo", "")), "membro": str(m.get("nome", ""))})


## Parte do XP que cabe ao jogador quando a equipe já trabalhou no card.
static func xp_jogador(c: Dictionary, total: int) -> int:
	if c.has("executor"):
		return 0
	var feito := int(c.get("progresso_equipe", 0))
	if feito <= 0:
		return total
	var base := maxi(1, Equipe.esforco(c))
	return maxi(0, total - int(total * mini(feito, base) / float(base)))


static func responsavel(s: GameState, c: Dictionary) -> String:
	var id := str(c.get("responsavel", c.get("executor", "")))
	if not id.is_empty():
		return str(Equipe.membro(estado(s), id).get("nome", id))
	if bool(c.get("equipe", false)) and str(c.get("etapa", "")) == "a_fazer":
		return Equipe.texto("equipe_livre")
	return Equipe.texto("voce")


static func situacao_card(s: GameState, c: Dictionary) -> String:
	if c.has("impedimento"):
		return Equipe.texto("impedido")
	if c.has("revisao_pendente"):
		return Equipe.texto("em_revisao")
	var dep := Equipe.dependencia(cards(s), c)
	if not dep.is_empty() and str(c.get("etapa", "")) != "concluida":
		return Equipe.texto("aguardando", {"codigo": dep})
	return "%d%%" % Equipe.progresso(c)


static func situacao_membro(s: GameState, m: Dictionary) -> String:
	if not Trabalho.dia_util(s) or not Equipe.em_jornada(m, s.minuto):
		return Equipe.ui("fora")
	if int(m["energia"]) <= int(Equipe.cfg("execucao")["energia_minima"]):
		return Equipe.ui("esgotado")
	if not (m["impedimentos"] as Array).is_empty() and Equipe.proxima(m, cards(s)).is_empty():
		return Equipe.texto("impedido")
	return Equipe.ui("ocupado") if not Equipe.proxima(m, cards(s)).is_empty() else Equipe.ui("livre")


static func delegaveis(s: GameState) -> Array:
	var lista: Array = []
	var proprias: Array = []
	for c: Dictionary in cards(s):
		if _delegavel(s, c):
			(lista if bool(c.get("equipe", false)) else proprias).append(c)
	return lista + proprias


static func _delegavel(s: GameState, c: Dictionary) -> bool:
	if QuadroSprint.eh_deploy(c) or c.has("responsavel") or str(c.get("etapa", "")) == "concluida":
		return false
	if bool(c.get("gestao", false)):
		return false
	var d: Dictionary = s.trabalho.get("jornada", {}).get("desafio", {})
	if not d.is_empty() and int(d.get("tarefa", -1)) == int(c.get("id", -2)):
		return false
	return bool(c.get("equipe", false)) or str(c.get("etapa", "")) == "a_fazer"


static func impedimentos(s: GameState) -> Array:
	return cards(s).filter(func(c): return c.has("impedimento"))


static func revisoes(s: GameState) -> Array:
	return cards(s).filter(func(c): return c.has("revisao_pendente"))


static func previa(s: GameState, codigo: String, membro_id: String) -> Dictionary:
	var e := estado(s)
	var c := Equipe.card_por_codigo(cards(s), codigo)
	var m := Equipe.membro(e, membro_id)
	if not c.is_empty() and not c.has("responsavel") and not _delegavel(s, c):
		return {"ok": false, "motivo": Equipe.texto("card_jogador", {"codigo": codigo})}
	if m.is_empty():
		return Equipe.avaliar(e, cards(s), codigo, membro_id, 0)
	var f := QuadroSprint.feature(s.trabalho["sprint"], str(c.get("feature", "")))
	var ate := disponivel(s, m, int(f["prazo_dia"])) if f.has("prazo_dia") else -1
	return Equipe.avaliar(e, cards(s), codigo, membro_id, disponivel(s, m), ate)


# ---------- Ações do jogador ----------

static func _erro(motivo: String) -> Dictionary:
	return {"ok": false, "motivo": motivo, "eventos": []}


static func executar(s: GameState, operacao: String, p: Dictionary = {}, revisao := -1) -> Dictionary:
	if not habilitada():
		return _erro(Equipe.texto("desligada"))
	if not ativa(s) or estado(s).is_empty():
		return _erro(Equipe.texto("sem_equipe"))
	var e := estado(s)
	if revisao >= 0 and revisao != int(e["revisao"]):
		return _erro(Equipe.texto("repetida"))
	var codigo := str(p.get("codigo", ""))
	var c := Equipe.card_por_codigo(cards(s), codigo)
	var m := Equipe.membro(e, str(c.get("responsavel", "")))
	var permissoes := {"delegar": "delegar", "devolver": "delegar", "aprovar": "revisar_codigo", "ajustar": "revisar_codigo",
		"impedimento": "gerir_impedimentos", "mentoria": "mentorar", "reuniao": "conduzir_reuniao"}
	if not permissoes.has(operacao):
		return _erro(Equipe.texto("card_invalido"))
	var sem := Responsabilidades.motivo(s, str(permissoes[operacao]))
	if not sem.is_empty():
		return _erro(sem)
	var tipo_acao := "revisar" if operacao in ["aprovar", "ajustar"] else operacao
	var bloqueio := motivo_acao(s, tipo_acao)
	if not bloqueio.is_empty():
		return _erro(bloqueio)
	var l := Equipe.cfg("lideranca")
	var msg := ""
	var v := {"codigo": codigo, "membro": str(m.get("nome", ""))}
	match operacao:
		"delegar":
			var alvo := str(p.get("membro", ""))
			var pv := previa(s, codigo, alvo)
			if not bool(pv["ok"]):
				return _erro(str(pv["motivo"]))
			var r := Equipe.delegar(e, cards(s), codigo, alvo, disponivel(s, Equipe.membro(e, alvo)), bool(p.get("confirmar_sobrecarga", false)))
			if not bool(r["ok"]):
				return r
			if not bool(c.get("equipe", false)):
				c["proprio"] = true
			c["equipe"] = true
			if not c.has("habilidade"):
				c["habilidade"] = Responsabilidades.habilidade(Responsabilidades.especialidade_atual(s))
			msg = str(r["mensagem"])
		"devolver":
			if m.is_empty():
				return _erro(Equipe.texto("card_invalido"))
			_devolver(e, c)
			msg = Equipe.texto("devolvida", v)
		"aprovar", "ajustar":
			if not c.has("revisao_pendente"):
				return _erro(Equipe.texto("sem_revisao"))
			if operacao == "aprovar":
				_aprovar(s, e, m, c, true)
				msg = Equipe.texto("revisada", v)
			else:
				c.erase("revisao_pendente")
				c["etapa"] = "andamento"
				c["mentoria"] = true
				Equipe.recuar(c, int(Equipe.cfg("revisao")["ajuste_percentual"]))
				msg = Equipe.texto("ajuste", v)
			_liderar(s, e, "revisao:" + codigo, int(l["pontos_revisao"]))
		"impedimento":
			if not c.has("impedimento"):
				return _erro(Equipe.texto("sem_impedimento"))
			Equipe.desimpedir(m, c)
			_liderar(s, e, "impedimento:" + codigo, int(l["pontos_impedimento"]))
			msg = Equipe.texto("resolvido", v)
		"mentoria":
			if m.is_empty():
				return _erro(Equipe.texto("card_invalido"))
			if bool(c.get("mentoria", false)):
				return _erro(Equipe.texto("ja_mentorado", v))
			c["mentoria"] = true
			Equipe.ajustar(m, {"confianca": 3})
			_liderar(s, e, "mentoria:" + codigo, int(l["pontos_mentoria"]))
			msg = Equipe.texto("mentorado", v)
		"reuniao":
			if int(e.get("reuniao_dia", 0)) == s.dia:
				return _erro(Equipe.texto("reuniao_repetida"))
			e["reuniao_dia"] = s.dia
			for x: Dictionary in e["membros"]:
				Equipe.ajustar(x, Equipe.cfg("reuniao"))
			msg = Equipe.texto("reuniao_feita")
	e["revisao"] = int(e["revisao"]) + 1
	var a := acao(tipo_acao)
	var eventos := Trabalho.gastar_tempo_entrega(s, int(a["minutos"]), custo(str(a["custo"])))
	Trabalho._nota(s, msg)
	Releases.sincronizar(s)
	if not eventos.has("trabalho_atualizado"):
		eventos.append("trabalho_atualizado")
	return {"ok": true, "mensagem": msg, "eventos": eventos}
