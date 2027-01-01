class_name EnergiaAtividade
extends RefCounted
## Consumo de energia das atividades profissionais e dos estudos (ADR 0039).
## Usa s.energia, o indicador atual. Substitui os custos antigos quando a flag está ligada.

const CAMINHO := "res://data/expediente_v2/continuidade_v1.json"
const FLAG := "continuidade_v1"

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		if bruto is Dictionary:
			_dados = MotorD20._inteiros(bruto)
		else:
			push_error("Configuração de continuidade ilegível: %s" % CAMINHO)
	return _dados


static func ativa() -> bool:
	return MotorD20.habilitado(FLAG)


static func cfg() -> Dictionary:
	return dados()["energia"]


static func texto(chave: String, valores: Dictionary = {}) -> String:
	var r := str(dados().get("textos", {}).get(chave, chave))
	for k in valores:
		r = r.replace("{%s}" % str(k), str(valores[k]))
	return r


static func custo(chave: String) -> int:
	return clampi(int(cfg()["custos"].get(chave, 0)), 0, 100)


static func mantido(chave: String) -> int:
	return int(cfg()["mantidos"].get(chave, 0))


## Custo efetivo, já com o multiplicador de hora extra. É o número mostrado ao jogador.
static func efetivo(s: GameState, base: int, minutos: int = 0) -> int:
	if base <= 0 or s == null:
		return maxi(0, base)
	return clampi(int(JornadaFlexivel.desgastar_trabalho(s, base, 0, minutos)["energia"]), 0, 100)


static func motivo_valor(energia: int, custo_efetivo: int) -> String:
	var limite := int(cfg()["bloqueio_ate"])
	if energia <= limite:
		return texto("esgotado", {"energia": energia, "limite": limite})
	if energia < custo_efetivo:
		return texto("insuficiente", {"custo": custo_efetivo, "energia": energia})
	return ""


static func motivo(s: GameState, custo_efetivo: int) -> String:
	return motivo_valor(s.energia, custo_efetivo)


static func rotulo(base: String, custo_efetivo: int) -> String:
	if custo_efetivo <= 0:
		return base
	return texto("com_custo", {"rotulo": base, "custo": custo_efetivo})


# ---------- Cards do quadro ----------

static func chave_card(card: Dictionary) -> String:
	if QuadroSprint.eh_deploy(card):
		return "deploy"
	if str(card.get("tipo", "atividade")) == "bug":
		return "correcao_simples"
	var categoria := str(card.get("categoria", ""))
	var mapa: Dictionary = cfg()["categorias"]
	if mapa.has(categoria):
		return str(mapa[categoria])
	var pontos := int(card.get("pontos", 1))
	if pontos >= int(cfg()["pontos_complexo"]):
		return "desenvolvimento_complexo"
	if pontos <= int(cfg()["pontos_simples"]):
		return "desenvolvimento_simples"
	return "desenvolvimento_intermediario"


## Custo base do ticket inteiro, com a redução proporcional que já existia.
static func base_card(s: GameState, card: Dictionary) -> int:
	var base := custo(chave_card(card))
	if bool(card.get("gestao", false)) and Responsabilidades.ativa():
		base = EquipeExpediente.custo("gestao")
	if not bool(cfg().get("preservar_reducao", false)):
		return base
	var j: Dictionary = s.trabalho.get("jornada", {})
	var reducao := (4 if s.trabalho.get("manual", false) else 0) + (int(Trabalho.colega(s)["ajuda"]) if j.get("ajuda", false) else 0)
	if reducao <= 0:
		return base
	var fator := clampi(14 - reducao, 0, 14)
	return maxi(1, int((base * fator + 7) / 14.0))


static func etapas(d: Dictionary) -> int:
	return 3 if str(d.get("tipo", "")) == "pipeline" else 1


## Fatia base de uma etapa. A soma das fatias é exatamente o total.
static func fatia(total: int, etapa: int, quantidade: int) -> int:
	if quantidade <= 1:
		return total
	var antes := int(float(total * etapa) / float(quantidade))
	var depois := int(float(total * (etapa + 1)) / float(quantidade))
	return depois - antes


static func _minutos_etapa(s: GameState, d: Dictionary) -> int:
	var restante := maxi(0, 90 - (s.minuto - int(d.get("inicio", s.minuto))))
	return maxi(0, mini(restante, JornadaFlexivel.limite_acoes(s) - s.minuto))


static func base_etapa(s: GameState, card: Dictionary, d: Dictionary) -> int:
	var total := int(d.get("energia_total", base_card(s, card)))
	var n := etapas(d)
	return fatia(total, clampi(int(d.get("passo", 0)), 0, n - 1), n)


static func custo_etapa(s: GameState, card: Dictionary, d: Dictionary) -> int:
	return efetivo(s, base_etapa(s, card, d), _minutos_etapa(s, d))


## O que o card mostra antes de abrir: a próxima etapa se já houver desafio aberto.
static func custo_card(s: GameState, card: Dictionary) -> int:
	var j: Dictionary = s.trabalho.get("jornada", {})
	var d: Dictionary = j.get("desafio", {})
	if not d.is_empty() and int(d.get("tarefa", -1)) == int(card.get("id", -2)):
		return custo_etapa(s, card, d)
	var previa := Trabalho.desafio(s, int(card.get("id", 0)))
	previa["energia_total"] = base_card(s, card)
	return custo_etapa(s, card, previa)


static func executou(d: Dictionary) -> bool:
	return int(d.get("etapas_pagas", 0)) > 0


## Cobra uma etapa intermediária uma única vez.
static func cobrar_etapa(s: GameState, card: Dictionary, d: Dictionary) -> void:
	var passo := int(d.get("passo", 0))
	if int(d.get("etapas_pagas", 0)) > passo:
		return
	var valor := custo_etapa(s, card, d)
	s.energia = clampi(s.energia - valor, 0, 100)
	d["etapas_pagas"] = passo + 1
	d["energia_paga"] = int(d.get("energia_paga", 0)) + valor


# ---------- Entregas ----------

static func base_release(chave: String) -> int:
	var etapas_d: Dictionary = cfg()["etapas_deploy"]
	match chave:
		"preparacao":
			return int(etapas_d["preparacao"])
		"deploy":
			return int(etapas_d["publicacao"])
	return custo(str(cfg()["releases"].get(chave, "code_review")))


static func base_sustentacao(id: String) -> int:
	return custo(str(cfg()["sustentacao"].get(id, "code_review")))


# ---------- Eventos ----------

static func base_evento(ev: Dictionary, tipo: String, escolha: String) -> int:
	var canal := str(ev.get("canal", ""))
	if canal == "equipe":
		return EventosEquipe.custo(ev, escolha)
	if canal in ["po", "gestor", "daily"]:
		return 0
	var inc: Dictionary = cfg()["incidente"]
	if str(ev.get("tipo", "")) == "incidente":
		if tipo == "investigar":
			return custo(str(inc["investigar"]))
		if inc.has(escolha) and escolha in ["mitigacao", "incorreta", "rollback"]:
			return custo(str(inc[escolha]))
		var critico := str(ev.get("severidade", "")) in ["P0", "P1"]
		return custo(str(inc["critico" if critico else "comum"]))
	var mapa: Dictionary = cfg()["eventos"]
	if not mapa.has(escolha):
		return 0
	return custo(str(mapa[escolha]))


# ---------- Estudos ----------

## Faixa do DevLab (1 a 5) para o nível de estudo.
static func chave_estudo(faixa: int) -> String:
	return str(cfg()["estudos"].get(str(clampi(faixa, 1, 5)), "estudo_intermediario"))


static func custo_estudo(faixa: int) -> int:
	return custo(chave_estudo(faixa))
