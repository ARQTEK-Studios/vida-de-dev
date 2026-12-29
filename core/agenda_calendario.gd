class_name AgendaCalendario
extends RefCounted
## Consulta somente leitura para a Agenda V2. Os eventos são derivados dos sistemas
## existentes a cada consulta; nada aqui é gravado no save.

static func grade(mes: int) -> Array[int]:
	var inicio := Calendario.inicio_mes(maxi(0, mes))
	var fim := Calendario.fim_mes(maxi(0, mes))
	var deslocamento := GameClock.dia_da_semana(inicio) - 1
	var total := deslocamento + fim - inicio + 1
	var semanas := ceili(float(total) / 7.0)
	var celulas: Array[int] = []
	for i in semanas * 7:
		var dia := inicio + i - deslocamento
		celulas.append(dia if dia >= inicio and dia <= fim else 0)
	return celulas

static func mover_mes(dia: int, passos: int) -> int:
	var mes := Calendario.indice_mes(dia) + passos
	if mes < 0:
		return dia
	return Calendario.dia_no_mes(mes, int(Calendario.data(dia)["dia"]))

static func ordem(e: Dictionary) -> int:
	return int(e["minuto"])

static func eventos(s: GameState, dia: int) -> Array[Dictionary]:
	var r := intervalo(s, dia, dia)
	var lista: Array[Dictionary] = []
	if r.has(dia):
		lista.assign(r[dia])
	return lista

static func intervalo(s: GameState, inicio: int, fim: int) -> Dictionary:
	var r: Dictionary = {}
	for dia in range(maxi(1, inicio), fim + 1):
		var vazia: Array[Dictionary] = []
		r[dia] = vazia
	if r.is_empty():
		return r
	var ids: Dictionary = {}
	var ctx := {"dias": r, "ids": ids, "inicio": inicio, "fim": fim}
	var pais := Feriados.pais(s)
	for dia in r:
		var feriado := Feriados.nome(int(dia), pais)
		if not feriado.is_empty():
			_add(ctx, "feriado:%d" % dia, int(dia), -1, feriado, "feriado", "feriado")
	_trabalho(s, ctx)
	_banco_horas(s, ctx)
	_recrutamento(s, ctx)
	_financas(s, ctx)
	var encerrado := Consequencias.encerrado(s)
	for dia in r:
		var lista: Array = r[dia]
		for i in lista.size():
			lista[i]["_ordem"] = i
			if encerrado:
				lista[i]["acao"] = ""
		lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if int(a["minuto"]) == int(b["minuto"]):
				return int(a["_ordem"]) < int(b["_ordem"])
			return int(a["minuto"]) < int(b["minuto"]))
		for e in lista:
			e.erase("_ordem")
	return r

static func _add(ctx: Dictionary, id: String, dia: int, minuto: int, nome: String, categoria: String, status: String, duracao: int = 0, acao: String = "", ref: String = "", detalhe: String = "", valor: Variant = null) -> void:
	var dias: Dictionary = ctx["dias"]
	var ids: Dictionary = ctx["ids"]
	if not dias.has(dia) or ids.has(id):
		return
	ids[id] = true
	var e := {"id": id, "dia": dia, "minuto": minuto, "nome": nome, "categoria": categoria,
		"status": status, "duracao": duracao, "acao": acao, "ref": ref, "detalhe": detalhe}
	if valor != null:
		e["valor"] = int(valor)
	(dias[dia] as Array).append(e)

static func fim_sprint(s: GameState) -> int:
	var sprint: Dictionary = s.trabalho.get("sprint", {})
	if s.emprego.is_empty() or sprint.is_empty():
		return 0
	if QuadroSprint.corrida(sprint):
		return int(sprint["fim_dia"])
	var restantes := int(sprint.get("dias", 0)) - int(sprint.get("decorridos", 0))
	if restantes <= 0:
		return 0
	var j: Dictionary = s.trabalho.get("jornada", {})
	var dia := s.dia
	if int(j.get("dia", 0)) == s.dia and bool(j.get("fechada", false)):
		dia += 1
	var limite := dia + 3700
	while dia < limite:
		if Trabalho.dia_util_em(s, dia):
			restantes -= 1
			if restantes == 0:
				return dia
		dia += 1
	return 0

static func _trabalho(s: GameState, ctx: Dictionary) -> void:
	if s.emprego.is_empty():
		return
	var vinculo := str(s.emprego.get("candidatura", "emprego"))
	var t: Dictionary = s.trabalho
	if str(t.get("vinculo", vinculo)) != vinculo:
		t = {}
	var j: Dictionary = t.get("jornada", {})
	if int(j.get("dia", 0)) != s.dia:
		j = {}
	var h := Trabalho.horario(s)
	var inicio := int(h["inicio"])
	var fim := int(h["fim"])
	var gate := Progressao.gate_pendente(s)
	var dias: Dictionary = ctx["dias"]
	var historico: Dictionary = {}
	for item in t.get("historico", []):
		historico[int(item.get("dia", 0))] = str(item.get("texto", ""))

	for chave in dias:
		var dia := int(chave)
		if dia < s.dia:
			if historico.has(dia):
				var texto := str(historico[dia])
				if texto.begins_with("Dia de descanso.\nReview da sprint"):
					_add(ctx, "sprint_encerrada:%d" % dia, dia, fim, "Fim da sprint", "sprint", "concluido", 0, "", "", texto)
					continue
				var faltou := texto.begins_with("Falta registrada")
				_add(ctx, "expediente:%d" % dia, dia, inicio, "Expediente", "expediente",
					"perdido" if faltou else "concluido", fim - inicio, "", "", texto)
				if int(s.trabalho.get("daily_falta_dia", 0)) == dia:
					_add(ctx, "daily:%d" % dia, dia, inicio + 45, "Daily", "daily", "perdido", Trabalho.DURACAO_DAILY)
			continue
		if not Trabalho.dia_util_em(s, dia):
			continue
		var status := "agendado"
		var acao := ""
		if dia == s.dia:
			if bool(j.get("fechada", false)):
				status = "concluido" if bool(j.get("iniciou", false)) else "perdido"
				if str(j.get("fase", "")) == "retorno":
					acao = "expediente"
			elif bool(j.get("iniciou", false)):
				status = "em_andamento"
				acao = "expediente"
			elif str(j.get("fase", "")) in ["trajeto", "aguardando"]:
				status = "em_andamento"
				acao = "expediente"
			elif Trabalho.pode_iniciar(s):
				status = "disponivel"
				acao = "iniciar"
			elif not Trabalho.remoto(s) and str(j.get("fase", "pronto")) == "pronto" and s.minuto >= Trabalho.aviso_entrada(s) and s.minuto < fim:
				status = "disponivel"
				acao = "transporte"
		if gate:
			acao = ""
		var empresa := str(s.emprego.get("empresa", ""))
		_add(ctx, "expediente:%d" % dia, dia, inicio, "Expediente", "expediente", status, fim - inicio, acao, "", empresa)

		var a: Dictionary = {}
		if dia == s.dia:
			a = j.get("agenda_daily", {})
		if a.is_empty() and dia < int(s.emprego.get("daily_inicio_dia", 1)):
			continue
		var hora := int(a.get("hora", inicio + 45))
		var st := str(a.get("status", "agendada"))
		var mapa := {"agendada": "agendado", "convocada": "disponivel", "adiada": "adiado",
			"em_andamento": "em_andamento", "concluida": "concluido", "faltou": "perdido",
			"recusada": "recusado", "dispensada": "dispensado"}
		var status_daily := str(mapa.get(st, "agendado"))
		var acao_daily := ""
		var detalhe := ""
		if dia == s.dia:
			if st in ["agendada", "convocada", "adiada"] and s.minuto >= int(a.get("limite", hora + AgendaTrabalho.JANELA)):
				status_daily = "perdido"
			if not gate and AgendaTrabalho.pode_entrar(s):
				acao_daily = "daily"
				var sem_energia := Trabalho.motivo_energia_daily(s)
				if not sem_energia.is_empty():
					acao_daily = "expediente"
					detalhe = sem_energia
			elif not gate and st == "em_andamento":
				acao_daily = "expediente"
			if st == "adiada":
				detalhe = "nova_chamada:%d" % int(a.get("proxima", hora))
		_add(ctx, "daily:%d" % dia, dia, hora, "Daily", "daily", status_daily, Trabalho.DURACAO_DAILY, acao_daily, "", detalhe)

	if dias.has(s.dia):
		var fase := str(j.get("fase", ""))
		var acao_reuniao := "" if gate else "expediente"
		match fase:
			"onboarding":
				_add(ctx, "reuniao:onboarding:%d" % s.dia, s.dia, int(j.get("entrada_minuto", inicio)), "Onboarding", "reuniao", "em_andamento", 0, acao_reuniao)
			"justificativa":
				_add(ctx, "reuniao:justificativa:%d" % s.dia, s.dia, 1440, "Conversa com o gestor", "reuniao", "em_andamento", 5, acao_reuniao)
			"interrupcao":
				_add(ctx, "reuniao:interrupcao:%d" % s.dia, s.dia, 1440, "Call com colega", "reuniao", "disponivel", 0, acao_reuniao)

	var continuidade: Dictionary = t.get("continuidade", {})
	for ref: Dictionary in continuidade.get("refinamentos", []):
		var detalhe_ref := ContinuidadeExpediente.texto("agenda_detalhe", {
			"categoria": str(ContinuidadeExpediente.categoria(str(ref.get("categoria", ""))).get("nome", "")),
			"nome": str(ref.get("nome", "")), "pontos": int(ref.get("pontos", 0))})
		_add(ctx, str(ref["id"]), int(ref["dia"]), int(ref["minuto"]), ContinuidadeExpediente.texto("agenda"), "reuniao",
			"concluido", int(ref.get("duracao", 0)), "", "", detalhe_ref)
	if dias.has(s.dia) and not t.is_empty() and ContinuidadeExpediente.ciclo_ativo(s) and str(j.get("fase", "")) == "quadro":
		var disponivel := ContinuidadeExpediente.refinamento_disponivel(s)
		if not disponivel.is_empty() and str(disponivel["motivo"]).is_empty():
			_add(ctx, ContinuidadeExpediente.id_refinamento(s), s.dia, s.minuto, ContinuidadeExpediente.texto("agenda"), "reuniao",
				"disponivel", int(ContinuidadeExpediente.cfg()["minutos_refinamento"]), "" if gate else "expediente")

	var sprint: Dictionary = t.get("sprint", {})
	if sprint.is_empty():
		return
	var abrir := ""
	if not gate and Trabalho.dia_util(s) and bool(j.get("iniciou", false)) and not bool(j.get("fechada", false)):
		abrir = "expediente"
	var features: Array = sprint.get("features", [])
	for f in features:
		var prazo := int(f.get("prazo_dia", 0))
		if not dias.has(prazo):
			continue
		var fid := str(f.get("id", ""))
		var tem_card := false
		for c in sprint.get("tarefas", []):
			if str(c.get("feature", "")) != fid:
				continue
			tem_card = true
			var concluida := str(c.get("etapa", "")) == "concluida"
			var st := "concluido" if concluida else ("atrasado" if prazo < s.dia else "agendado")
			var codigo := str(c.get("codigo", ""))
			var nome := str(c.get("titulo", ""))
			if not codigo.is_empty():
				nome = "%s · %s" % [codigo, nome]
			_add(ctx, "atividade:%s" % (codigo if not codigo.is_empty() else str(c.get("id", 0))), prazo, fim, nome,
				"atividade", st, 90, "" if concluida else abrir, "", str(f.get("nome", "")))
		if not tem_card:
			_add(ctx, "feature:%s" % fid, prazo, fim, str(f.get("nome", "")), "atividade",
				"atrasado" if prazo < s.dia else "agendado", 0, abrir)
	var fim_s := fim_sprint(s)
	if dias.has(fim_s):
		var numero := int(t.get("sprint_numero", sprint.get("numero", 1)))
		_add(ctx, "sprint:%d" % numero, fim_s, fim, "Fim da sprint %d" % numero, "sprint", "agendado", 0, abrir)

static func _recrutamento(s: GameState, ctx: Dictionary) -> void:
	var agora := ProcessoSeletivo.agora(s)
	for i in s.candidaturas.size():
		var c: Dictionary = s.candidaturas[i]
		var id := str(c.get("id", i))
		var empresa := str(c.get("empresa", ""))
		var etapa := str(c.get("etapa", ""))
		var prazo := int(c.get("prazo", 0))
		if prazo > 0:
			var st := "encerrado"
			var acao := ""
			if etapa == "teste":
				st = "perdido" if agora > prazo else "agendado"
				if agora <= prazo:
					acao = "teste"
			elif etapa == "expirada":
				st = "perdido"
			elif c.has("acertos"):
				st = "concluido"
			_add(ctx, "teste:%s" % id, ProcessoSeletivo.dia_de(prazo), prazo % 1440, "Prazo do teste · " + empresa,
				"prazo", st, 0, acao, id, str(c.get("cargo", "")))
		var entrevista := int(c.get("entrevista_em", 0))
		if entrevista > 0:
			var st := "encerrado"
			var acao := ""
			if etapa == "entrevista":
				match ProcessoSeletivo.janela_entrevista(s, c):
					"aberta":
						st = "disponivel"
						acao = "entrevista"
					"fechada":
						st = "perdido"
					_:
						st = "agendado"
			elif etapa == "faltou":
				st = "perdido"
			elif c.has("nota_entrevista"):
				st = "concluido"
			_add(ctx, "entrevista:%s" % id, ProcessoSeletivo.dia_de(entrevista), entrevista % 1440,
				"Entrevista · " + empresa, "entrevista", st, 60, acao, id, str(c.get("cargo", "")))
		var proposta: Dictionary = c.get("proposta", {})
		var vence := int(proposta.get("prazo", 0))
		if vence > 0:
			var st := "encerrado"
			var acao := ""
			if etapa == "proposta":
				st = "agendado" if Contratacao.pode_responder(s, c) else "perdido"
				if Contratacao.pode_responder(s, c):
					acao = "proposta"
			elif etapa == "proposta_expirada":
				st = "perdido"
			elif etapa == "proposta_recusada":
				st = "recusado"
			elif etapa in ["contratada", "encerrada"]:
				st = "concluido"
			_add(ctx, "proposta:%s" % id, ProcessoSeletivo.dia_de(vence), vence % 1440,
				"Prazo da proposta · " + empresa, "prazo", st, 0, acao, id, str(c.get("cargo", "")))

static func _financas(s: GameState, ctx: Dictionary) -> void:
	var dias: Dictionary = ctx["dias"]
	for i in s.contas.size():
		var c: Dictionary = s.contas[i]
		var id := str(c.get("id", i))
		var dia := int(c.get("vencimento", 0))
		var st := "agendado"
		if bool(c.get("paga", false)):
			st = "concluido"
		elif dia < s.dia:
			st = "atrasado"
		var acao := "pagar" if Banco.pode_pagar(s, id) else ""
		_add(ctx, "conta:%s" % id, dia, -1, str(c.get("nome", "Conta")), "conta", st, 0, acao, id, "", int(c.get("valor", 0)))

	# Ciclos ainda não emitidos pelo Banco: apenas previsão, sem pagamento.
	var ciclo := s.proximo_aluguel
	var fim := int(ctx["fim"])
	var restantes: Array[int] = []
	for i in s.dividas.size():
		var emitidas := 0
		for c in s.contas:
			if int(c.get("divida", -1)) == i and not c.get("paga", false):
				emitidas += 1
		restantes.append(maxi(0, int(s.dividas[i].get("restantes", 0)) - emitidas))
	while ciclo > 0 and ciclo <= fim:
		var id_aluguel := "aluguel:%d" % ciclo
		if dias.has(ciclo) and Banco.conta(s, id_aluguel).is_empty():
			_add(ctx, "conta:%s" % id_aluguel, ciclo, -1, "Aluguel da quitinete", "conta", "previsto", 0, "", id_aluguel, "", s.aluguel)
		for i in s.dividas.size():
			var id_divida := "divida:%d:%d" % [i, ciclo]
			if not Banco.conta(s, id_divida).is_empty():
				continue
			if restantes[i] > 0:
				restantes[i] -= 1
				if dias.has(ciclo):
					_add(ctx, "conta:%s" % id_divida, ciclo, -1, str(s.dividas[i].get("nome", "Parcela")), "conta",
						"previsto", 0, "", id_divida, "", int(s.dividas[i].get("parcela", 0)))
		ciclo += Banco.DIAS_DO_MES

	# Créditos realizados vêm do extrato; os pendentes, das folhas.
	for i in s.extrato.size():
		var m: Dictionary = s.extrato[i]
		if str(m.get("categoria", "")) == "salario":
			_add(ctx, "credito:%d" % i, int(m.get("dia", 0)), int(m.get("minuto", -1)),
				str(m.get("descricao", "Salário")), "pagamento", "concluido", 0, "", "", "", int(m.get("valor", 0)))

	for p in Banco.recebimentos(s):
		var f: Dictionary = p["folha"]
		var indice := -1
		for i in s.folhas.size():
			if is_same(s.folhas[i], f):
				indice = i
				break
		var dia := int(p["dia"])
		_add(ctx, "pagamento:%d:%s" % [indice, str(p["parcela"])], dia, -1, str(p["tipo"]), "pagamento",
			"agendado", 0, "", "", str(p.get("empresa", "")), int(p["valor"]))

	if s.emprego.is_empty() or fim < s.dia:
		return
	var existentes: Dictionary = {}
	var candidatura := str(s.emprego.get("candidatura", ""))
	for f in s.folhas:
		if str(f.get("candidatura", "")) == candidatura:
			existentes[int(f.get("mes", -1))] = true
	var regra := str(s.emprego.get("pagamento", "dia_10"))
	var cursor := maxi(s.dia, int(ctx["inicio"]))
	var guarda := 0
	while cursor <= fim and guarda < 200:
		guarda += 1
		var proximos := Contratacao.proximos_pagamentos(s.emprego, cursor)
		if proximos.is_empty():
			break
		var ultimo := cursor
		for p in proximos:
			var dia := int(p["dia"])
			ultimo = maxi(ultimo, dia)
			if dia > fim:
				break
			var mes := Calendario.indice_mes(dia)
			if regra != "clt":
				mes -= 1
			if existentes.has(mes):
				continue
			var tipo := str(p["tipo"])
			_add(ctx, "pagamento_previsto:%d:%s" % [dia, tipo], dia, -1, tipo, "pagamento", "previsto",
				0, "", "", str(s.emprego.get("empresa", "")))
		if ultimo < cursor:
			break
		cursor = ultimo + 1


static func _banco_horas(s: GameState, ctx: Dictionary) -> void:
	if s == null or not BancoHoras.ativa():
		return
	var d: Dictionary = s.trabalho.get("banco_horas", {})
	if d.is_empty():
		return
	var sols: Dictionary = d.get("solicitacoes", {})
	for id: Variant in sols:
		var p: Dictionary = sols[id]
		if not bool(p.get("aprovado", false)):
			continue
		var dia := int(p.get("dia", 0))
		var nomes := {
			"entrar_tarde": "Entrada mais tarde",
			"sair_cedo": "Saída mais cedo",
			"folga_parcial": "Folga parcial",
			"folga_dia": "Folga do banco de horas",
		}
		_add(ctx, "banco:%s" % str(id), dia, int(Trabalho.horario(s)["inicio"]) if not s.emprego.is_empty() else 540,
			str(nomes.get(str(p.get("tipo", "")), "Banco de horas")), "banco_horas", "aprovado",
			int(p.get("minutos", 0)), "", "", "Compensação aprovada")
	var c := BancoHoras.conjunto_aberto(s)
	if not c.is_empty():
		_add(ctx, "reuniao_horas:%s" % str(c.get("id", "")), int(c.get("reuniao_dia", s.dia)), 600,
			"Reunião de horas extras", "reuniao", "disponivel", 15, "banco_horas", str(c.get("id", "")),
			"%d min pendentes" % int(c.get("minutos", 0)))
