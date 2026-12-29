class_name ContratosV2
extends RefCounted
## Contratos V2 (ADR 0017, revisão 2026-12-27): modelo de exibição do app Contratos.
## Só lê o estado. Não muda regras, economia nem save. Hoje o jogo tem um vínculo por vez
## (Contratacao.aceitar substitui o atual); a lista já devolve Array para o lote futuro de
## múltiplos vínculos, que exige decisão aprovada e schema novo.

const STATUS_ATIVO := "ativo"
const STATUS_AGUARDANDO := "aguardando"

## Frases satíricas por contexto. Escolha estável pelo id: não sorteia a cada abertura.
const FRASES := {
	# Cabem na terceira linha do cartão Jornada (até ~36 caracteres).
	"jornada": [
		"Horário flexível (sempre online).",
		"Início fixo, fim aspiracional.",
		"Almoço com o notebook aberto.",
	],
	"sem_contrato": [
		"Seu crachá ainda está no forno.",
		"Open to work. Open to boleto também.",
	],
	"propostas_vazias": [
		"Nenhuma proposta. O RH está alinhando internamente.",
		"Caixa vazia. Os recrutadores estão em offsite.",
	],
	"proposta": [
		"O salário subiu. A disponibilidade também.",
		"Benefícios: café ilimitado e reuniões idem.",
		"Cultura de dono, salário de inquilino.",
	],
	"varios": [
		"Dois empregos, uma cadeira e nenhuma paz.",
		"O salário dobrou. A disponibilidade também.",
		"Horário flexível: você escolhe quando trabalhar fora do horário.",
	],
	"sobreposicao": [
		"Parabéns! Duas dailies no mesmo horário.",
	],
}


## Vínculos do jogador, na ordem de exibição. Cada item tem um id estável (a candidatura
## que virou contrato), que é o que a interface usa para selecionar.
static func contratos(s: GameState) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if s == null or s.emprego.is_empty():
		return lista
	var e: Dictionary = s.emprego
	var h := Trabalho.horario(s)
	var dias: Array[int] = []
	for d in e.get("dias_de_trabalho", [1, 2, 3, 4, 5]):
		dias.append(int(d))
	var inicio := int(e.get("inicio_dia", 1))
	var id := str(e.get("candidatura", ""))
	lista.append({
		"id": id if not id.is_empty() else "emprego_atual",
		"empresa": str(e.get("empresa", "")),
		"empresa_id": _empresa_id(str(e.get("empresa", ""))),
		"cargo": _cargo(s, e),
		"cargo_id": str(Carreira.contrato(s, id if not id.is_empty() else "emprego_atual").get("cargo_id", "")),
		"salario": int(e.get("salario", 0)),
		"regime": regime(str(e.get("contrato", ""))),
		"modalidade": modalidade(str(e.get("contrato", ""))),
		"escala": str(e.get("escala", "")),
		"dias": dias,
		"inicio_dia": inicio,
		"status": STATUS_ATIVO if s.dia >= inicio else STATUS_AGUARDANDO,
		"chefe": str(e.get("chefe", "")),
		"inicio_min": int(h["inicio"]),
		"fim_min": int(h["fim"]),
		"pagamento": str(e.get("pagamento", "")),
	})
	return lista


static func contrato(lista: Array[Dictionary], id: String) -> Dictionary:
	for c in lista:
		if str(c.get("id", "")) == id:
			return c
	return {}


## Remuneração mensal contratada (bruta, do contrato). Não é saldo nem líquido recebido.
static func total_contratado(lista: Array[Dictionary]) -> int:
	var total := 0
	for c in lista:
		if str(c.get("status", "")) == STATUS_ATIVO:
			total += int(c.get("salario", 0))
	return total


static func ativos(lista: Array[Dictionary]) -> int:
	var n := 0
	for c in lista:
		if str(c.get("status", "")) == STATUS_ATIVO:
			n += 1
	return n


## Propostas que ainda podem ser respondidas (mesma regra de Contratacao.pode_responder).
static func propostas(s: GameState) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if s == null:
		return lista
	for c in s.candidaturas:
		if not Contratacao.pode_responder(s, c):
			continue
		var p: Dictionary = c.get("proposta", {})
		var dias: Array[int] = []
		for d in p.get("dias_de_trabalho", [1, 2, 3, 4, 5]):
			dias.append(int(d))
		var prazo := int(p.get("prazo", 0))
		lista.append({
			"id": str(c.get("id", "")),
			"empresa": str(c.get("empresa", "")),
			"empresa_id": _empresa_id(str(c.get("empresa", ""))),
			"cargo": _cargo(s, c),
			"salario": int(p.get("salario", 0)),
			"regime": regime(str(p.get("contrato", ""))),
			"modalidade": modalidade(str(p.get("contrato", ""))),
			"escala": str(p.get("escala", "")),
			"dias": dias,
			"inicio_dia": int(p.get("inicio_dia", 1)),
			"prazo_dia": int(prazo / float(ProcessoSeletivo.MINUTOS_POR_DIA)),
			"pagamento": str(p.get("pagamento", "")),
		})
	return lista


## Propostas já resolvidas, mais recentes primeiro (só leitura).
static func propostas_respondidas(s: GameState, limite := 6) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if s == null:
		return lista
	var nomes := {"contratada": "Aceita", "encerrada": "Aceita (encerrada)", "proposta_recusada": "Recusada", "proposta_expirada": "Expirou"}
	for i in range(s.candidaturas.size() - 1, -1, -1):
		var c: Dictionary = s.candidaturas[i]
		var etapa := str(c.get("etapa", ""))
		if not nomes.has(etapa) or c.get("proposta", {}).is_empty():
			continue
		lista.append({"id": str(c.get("id", "")), "empresa": str(c.get("empresa", "")), "cargo": str(c.get("cargo", "")),
			"situacao": str(nomes[etapa]), "dia": int(c.get("dia_resultado", 0)), "ordem": i})
	# Mais recente primeiro: dia do resultado; no mesmo dia, a candidatura mais nova.
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["dia"]) > int(b["dia"]) or (int(a["dia"]) == int(b["dia"]) and int(a["ordem"]) > int(b["ordem"])))
	return lista.slice(0, limite)


## Motivo para o atalho "Abrir expediente" ficar bloqueado, ou "" quando leva ao Expediente.
## O Expediente continua decidindo horário, modalidade e deslocamento como hoje.
static func motivo_expediente(s: GameState, lista: Array[Dictionary], id: String) -> String:
	var c := contrato(lista, id)
	if c.is_empty():
		return "Sem contrato ativo. Aceite uma proposta para ter expediente."
	if str(c.get("status", "")) == STATUS_AGUARDANDO:
		return "Este contrato começa em %s." % GameClock.formatar_data(int(c.get("inicio_dia", 1)))
	if not Trabalho.dia_util(s):
		return "Hoje não há expediente neste contrato."
	return ""


## Pares de contratos com dia e horário em comum. Só informa: não aplica penalidade.
static func sobreposicoes(lista: Array[Dictionary]) -> Array[String]:
	var avisos: Array[String] = []
	for i in lista.size():
		for j in range(i + 1, lista.size()):
			var a: Dictionary = lista[i]
			var b: Dictionary = lista[j]
			var dia_comum := false
			for d in a.get("dias", []):
				if b.get("dias", []).has(d):
					dia_comum = true
					break
			if dia_comum and int(a.get("inicio_min", 0)) < int(b.get("fim_min", 0)) and int(b.get("inicio_min", 0)) < int(a.get("fim_min", 0)):
				avisos.append("%s e %s têm jornada no mesmo horário." % [a.get("empresa", ""), b.get("empresa", "")])
	return avisos


static func regime(contrato_texto: String) -> String:
	return "CLT" if contrato_texto.strip_edges().to_upper().begins_with("CLT") else "PJ"


static func modalidade(contrato_texto: String) -> String:
	var t := contrato_texto.to_lower()
	if t.contains("híbrido") or t.contains("hibrido"):
		return "Híbrido"
	if t.contains("presencial"):
		return "Presencial"
	return "Remoto"


## Dias do contrato por extenso curto: "Seg a Sex" quando contínuos, senão "Seg, Qua, Sex".
static func texto_dias(dias: Array) -> String:
	if dias.is_empty():
		return ""
	var ordenados: Array[int] = []
	for d in dias:
		ordenados.append(int(d))
	ordenados.sort()
	var continuo := ordenados[-1] - ordenados[0] == ordenados.size() - 1
	if continuo and ordenados.size() >= 3:
		return "%s a %s" % [_dia(ordenados[0]), _dia(ordenados[-1])]
	var nomes: Array[String] = []
	for d in ordenados:
		nomes.append(_dia(d))
	return ", ".join(nomes)


static func texto_horario(c: Dictionary) -> String:
	return "%s às %s" % [GameClock.formatar_hora(int(c.get("inicio_min", 540))), GameClock.formatar_hora(int(c.get("fim_min", 1080)))]


static func texto_pagamento(pagamento: String) -> String:
	match pagamento:
		"clt":
			return "CLT: adiantamento (40%) no dia 15 e saldo no dia 30"
		"dia_10":
			return "Pagamento no dia 10 do mês seguinte"
		"quinto_util":
			return "Pagamento no 5º dia útil do mês seguinte"
	return "Conforme contrato"


static func frase(chave: String, semente: String) -> String:
	var lista: Array = FRASES.get(chave, [])
	if lista.is_empty():
		return ""
	return str(lista[absi(semente.hash()) % lista.size()])


static func _dia(d: int) -> String:
	return str(GameClock.NOMES_DIAS[clampi(d, 1, 7) - 1]).left(3).capitalize()


static func _cargo(s: GameState, origem: Dictionary) -> String:
	var cargo := str(origem.get("cargo", ""))
	var nivel := str(origem.get("nivel", ""))
	if nivel.is_empty():
		var c := ProcessoSeletivo.candidatura(s, str(origem.get("candidatura", "")))
		nivel = str(c.get("nivel", ""))
	var nome_nivel := str(GeradorVagas.NOME_NIVEL.get(nivel, ""))
	if not nome_nivel.is_empty() and not cargo.contains(nome_nivel):
		cargo += " " + nome_nivel
	return cargo


static func _empresa_id(nome: String) -> String:
	return str(Linkadao.empresa_da_vaga({"empresa": nome}).get("id_proposto", ""))
