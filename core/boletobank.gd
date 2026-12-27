class_name BoletoBank
extends RefCounted
## BoletoBank V2 (ADR 0016, revisão 2026-12-27): modelo de exibição do app Banco. Só lê.
## Pagar continua sendo Banco.pagar_conta (via Game.pagar_conta), o mesmo serviço da aba Contas.

## Conta a até 3 dias do vencimento é "próxima" (CTA amarelo). Antes disso, pagamento antecipado.
## O jogo já avisava "conta vencendo" no dia e no dia seguinte ao vencimento; esta janela
## antecipa o destaque sem mudar a cobrança.
const DIAS_URGENCIA := 3

const URGENCIA_ATRASADA := "atrasada"
const URGENCIA_PROXIMA := "proxima"
const URGENCIA_ANTECIPADA := "antecipada"
const URGENCIA_PAGA := "paga"

## Estado do botão Pagar agora.
const CTA_URGENTE := "urgente"
const CTA_ANTECIPADO := "antecipado"
const CTA_SEM_SALDO := "sem_saldo"
const CTA_NENHUM := "nenhum"

const ICONES := {
	"aluguel": "res://assets/art/ui/celular_v4/icones/casa.png",
	"divida": "res://assets/art/ui/celular_v4/icones/banco.png",
	"conta": "res://assets/art/ui/celular_v4/glifos/prancheta.png",
}

const NOMES_CATEGORIA_EXTRATO := {
	"abertura": "Abertura", "salario": "Salário", "conta": "Pagamento", "saude": "Autocuidado",
	"transporte": "Transporte", "pet": "Pet", "compra": "Compra", "freela": "Freela",
}

const FRASES := {
	"padrao": "Seu dinheiro em reunião.",
	"salario": "O salário caiu. Os boletos já estavam esperando.",
	"sem_saldo": "Seu saldo não passou no teste unitário.",
	"pago": "Parabéns! Você comprou mais um mês de sobrevivência.",
	"sem_pendencia": "Nenhum boleto pendente. Suspeito.",
}


static func categoria(c: Dictionary) -> String:
	if str(c.get("id", "")).begins_with("aluguel:"):
		return "aluguel"
	if int(c.get("divida", -1)) >= 0:
		return "divida"
	return "conta"


static func icone(c: Dictionary) -> String:
	return str(ICONES.get(categoria(c), ICONES["conta"]))


static func urgencia(s: GameState, c: Dictionary) -> String:
	if bool(c.get("paga", false)):
		return URGENCIA_PAGA
	var faltam := int(c.get("vencimento", 0)) - s.dia
	if faltam < 0:
		return URGENCIA_ATRASADA
	if faltam <= DIAS_URGENCIA:
		return URGENCIA_PROXIMA
	return URGENCIA_ANTECIPADA


## Amarelo para vencida ou próxima; contorno lilás para antecipada; cinza sem saldo; nada se paga.
static func cta(s: GameState, c: Dictionary) -> String:
	var u := urgencia(s, c)
	if u == URGENCIA_PAGA:
		return CTA_NENHUM
	if s.saldo < int(c.get("valor", 0)):
		return CTA_SEM_SALDO
	return CTA_ANTECIPADO if u == URGENCIA_ANTECIPADA else CTA_URGENTE


## Próximos vencimentos: contas abertas em ordem cronológica (mesma lista de Banco).
static func proximos_vencimentos(s: GameState) -> Array[Dictionary]:
	return Banco.contas_abertas(s)


static func pendencias(s: GameState) -> int:
	return Banco.contas_abertas(s).size()


## filtro: "abertas" (em dia), "vencidas" ou "pagas". Pagas mais recentes primeiro.
static func contas(s: GameState, filtro: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for c in s.contas:
		var u := urgencia(s, c)
		var entra := (filtro == "pagas" and u == URGENCIA_PAGA) or (filtro == "vencidas" and u == URGENCIA_ATRASADA) \
			or (filtro == "abertas" and u in [URGENCIA_PROXIMA, URGENCIA_ANTECIPADA])
		if entra:
			lista.append(c)
	if filtro == "pagas":
		lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("paga_dia", 0)) > int(b.get("paga_dia", 0)))
	else:
		lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("vencimento", 0)) < int(b.get("vencimento", 0)))
	return lista


## Extrato real, mais recente primeiro, com entrada ou saída e o nome da categoria.
static func extrato(s: GameState) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for i in range(s.extrato.size() - 1, -1, -1):
		var e: Dictionary = s.extrato[i]
		var valor := int(e.get("valor", 0))
		var cat := str(e.get("categoria", ""))
		lista.append({"dia": int(e.get("dia", 1)), "minuto": int(e.get("minuto", 0)), "descricao": str(e.get("descricao", "")),
			"categoria": cat, "nome_categoria": str(NOMES_CATEGORIA_EXTRATO.get(cat, "Outros")),
			"valor": valor, "entrada": valor >= 0, "saldo_apos": int(e.get("saldo_apos", 0))})
	return lista


## Recebimentos previstos (todas as folhas, de qualquer empresa) e o total do período.
## Previsto não é dinheiro disponível.
static func recebimentos(s: GameState) -> Dictionary:
	var itens: Array[Dictionary] = []
	var total := 0
	for p in Banco.recebimentos(s):
		var dia := int(p["dia"])
		itens.append({"empresa": str(p["empresa"]), "tipo": str(p["tipo"]), "dia": dia, "valor": int(p["valor"]),
			"situacao": "Hoje" if dia <= s.dia else "Previsto"})
		total += int(p["valor"])
	var empresas := {}
	for i in itens:
		empresas[i["empresa"]] = true
	return {"itens": itens, "total": total, "empresas": empresas.size()}


static func frase(s: GameState) -> String:
	var abertas := Banco.contas_abertas(s)
	if abertas.is_empty():
		return FRASES["sem_pendencia"]
	if s.saldo < Banco.total_em_aberto(s):
		return FRASES["sem_saldo"]
	for i in range(s.extrato.size() - 1, -1, -1):
		var e: Dictionary = s.extrato[i]
		if int(e.get("dia", 0)) < s.dia:
			break
		if str(e.get("categoria", "")) == "salario":
			return FRASES["salario"]
	return FRASES["padrao"]


## "30/01 · Amanhã", "05/02", "28/01 · Vencida há 2 dias".
static func texto_vencimento(s: GameState, c: Dictionary) -> String:
	var dia := int(c.get("vencimento", 0))
	var d := Calendario.data(dia)
	var data := "%02d/%02d" % [int(d["dia"]), int(d["mes"])]
	var faltam := dia - s.dia
	if bool(c.get("paga", false)):
		var p := Calendario.data(int(c.get("paga_dia", dia)))
		return "%s · Paga em %02d/%02d" % [data, int(p["dia"]), int(p["mes"])]
	if faltam < 0:
		return "%s · Vencida há %d dia%s" % [data, -faltam, "" if faltam == -1 else "s"]
	if faltam == 0:
		return data + " · Hoje"
	if faltam == 1:
		return data + " · Amanhã"
	return data
