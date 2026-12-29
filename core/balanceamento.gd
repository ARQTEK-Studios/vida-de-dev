class_name Balanceamento
extends RefCounted
## Desgaste e recuperação (decisão do proprietário em 2026-12-27, ADR 0018 revisão).
## Todos os números de energia e estresse das atividades e do sono ficam aqui. A interface
## só lê. Indicadores sempre entre 0 e 100.

const ENERGIA_MAXIMA := 100
const INDICADOR_MAXIMO := 100

## Tabela aprovada (proposta inicial do proprietário). Energia é o quanto sai; estresse o quanto entra.
## "hora_extra" fica na tabela. Com a jornada flexível desligada, nenhuma ação a usa.
## Com a flag ligada, o desgaste do trabalho em hora extra usa os custos da atividade
## e o multiplicador de JornadaFlexivel, sem somar esta linha de novo.
const DESGASTE := {
	"estudo_simples": {"estresse": 1, "energia": 3},
	"estudo_intermediario": {"estresse": 2, "energia": 5},
	"estudo_avancado": {"estresse": 3, "energia": 8},
	"trabalho_simples": {"estresse": 2, "energia": 4},
	"trabalho_intermediario": {"estresse": 3, "energia": 6},
	"trabalho_complexo": {"estresse": 5, "energia": 9},
	"daily": {"estresse": 1, "energia": 1},
	"retrabalho": {"estresse": 4, "energia": 5},
	"hora_extra": {"estresse": 5, "energia": 8},
}

## Daily com resposta de conflito (opção 2): o adicional que já existia continua, somado à base.
const DAILY_CONFLITO_ESTRESSE := 2

## Sono: recupera 45% da energia máxima e mantém 70% do estresse (reduz 30%).
const SONO_ENERGIA_PERCENTUAL := 45
const SONO_ESTRESSE_MANTIDO_PERCENTUAL := 70
## Dormir depois das 23h ("apagou"): a mesma recuperação e, depois, esta penalidade de estresse.
const APAGOU_ESTRESSE := 6


static func desgaste(chave: String) -> Dictionary:
	var d: Dictionary = DESGASTE.get(chave, {"estresse": 0, "energia": 0})
	return {"estresse": int(d["estresse"]), "energia": int(d["energia"])}


## DevLab: faixas 1 e 2 são estudo simples, 3 intermediário, 4 e 5 avançado.
static func chave_estudo(faixa: int) -> String:
	if faixa <= 2:
		return "estudo_simples"
	if faixa == 3:
		return "estudo_intermediario"
	return "estudo_avancado"


## Expediente: card de bug é retrabalho; atividade de 1 ou 2 pontos é simples, 3 é
## intermediária, 5 ou mais é complexa. Sprint antiga sem pontos conta como simples.
static func chave_trabalho(pontos: int, bug: bool) -> String:
	if bug:
		return "retrabalho"
	if pontos >= 5:
		return "trabalho_complexo"
	if pontos >= 3:
		return "trabalho_intermediario"
	return "trabalho_simples"


## Energia de uma atividade com as reduções que já existiam (modo manual -4 e ajuda do
## colega), proporcionais à base antiga de 14. Nunca abaixo de 1.
static func energia_trabalho(chave: String, reducao_antiga: int) -> int:
	var base := int(desgaste(chave)["energia"])
	var fator := clampi(14 - reducao_antiga, 0, 14)
	return maxi(1, int((base * fator + 7) / 14.0))


## Resultado de um ciclo de sono. Arredondamento: energia em inteiros exatos (45 de 100);
## estresse mantido arredondado para cima (ceil de 70%), em aritmética inteira, para o sono
## nunca reduzir mais que 30%. 80 → 56, 50 → 35, 33 → 24.
static func sono(energia: int, estresse: int, apagou: bool) -> Dictionary:
	var e0 := clampi(energia, 0, ENERGIA_MAXIMA)
	var s0 := clampi(estresse, 0, INDICADOR_MAXIMO)
	var ganho := int(ENERGIA_MAXIMA * SONO_ENERGIA_PERCENTUAL / 100.0)
	var e1 := clampi(e0 + ganho, 0, ENERGIA_MAXIMA)
	var s1 := int((s0 * SONO_ESTRESSE_MANTIDO_PERCENTUAL + 99) / 100.0)
	if apagou:
		s1 += APAGOU_ESTRESSE
	s1 = clampi(s1, 0, INDICADOR_MAXIMO)
	return {"energia": e1, "estresse": s1, "delta_energia": e1 - e0, "delta_estresse": s1 - s0, "apagou": apagou}
