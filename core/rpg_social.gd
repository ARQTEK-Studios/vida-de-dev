class_name RpgSocial
extends RefCounted
## RPG Social V1 (ADR 0034). Reutiliza o sorteio do MotorD20 e a política social
## (faces 1–4 falha crítica, 20 sucesso crítico). A rolagem é invisível: não usa
## a animação do D20. Não altera fatos técnicos nem a política operacional.

const CAMINHO := "res://data/carreira/rpg_social_v1.json"
const FLAG := "rpg_social_v1"
const RESULTADOS := ["falha_critica", "falha", "sucesso", "sucesso_critico"]

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		if bruto is Dictionary:
			_dados = MotorD20._inteiros(bruto)
		else:
			push_error("Configuração do RPG Social ilegível: %s" % CAMINHO)
	return _dados


static func ativa() -> bool:
	return MotorD20.habilitado(FLAG)


static func texto(chave: String) -> String:
	return str(dados().get("textos", {}).get(chave, chave))


static func dificuldade(interacao: String) -> int:
	return int(dados().get("dificuldades", {}).get(interacao, 8))


static func estado(s: GameState) -> Dictionary:
	if s == null:
		return {}
	if not s.trabalho.has("rpg_social") or not s.trabalho["rpg_social"] is Dictionary:
		s.trabalho["rpg_social"] = {"sequencia": 0, "rolagens": {}}
	return s.trabalho["rpg_social"]


static func bonus_carisma(s: GameState) -> int:
	if s == null:
		return 0
	return floori(float(clampi(Progressao.valor(s, "carisma"), Progressao.MIN_ATRIBUTO, Progressao.MAX_ATRIBUTO)) / 10.0)


static func modificador_entrevista(resultado: String) -> int:
	return int(dados().get("modificador_entrevista", {}).get(resultado, 0))


static func impressao_final(delta_tecnico: int, resultado: String) -> int:
	return clampi(delta_tecnico + modificador_entrevista(resultado), DialogoEntrevista.DELTA_MIN, DialogoEntrevista.DELTA_MAX)


static func previa(s: GameState, interacao: String, extras: Array = []) -> Dictionary:
	if s == null:
		return {"ok": false, "motivo": "invalida"}
	var carisma := clampi(Progressao.valor(s, "carisma"), Progressao.MIN_ATRIBUTO, Progressao.MAX_ATRIBUTO)
	var tecnico := bonus_carisma(s)
	var mods: Array = [{"nome": "Carisma %d" % carisma, "valor": tecnico, "tipo": "carisma"}]
	if s.energia < MotorD20.ENERGIA_BAIXA:
		mods.append({"nome": MotorD20.texto("energia"), "valor": MotorD20.PENALIDADE, "tipo": "contexto"})
	if s.estresse >= MotorD20.ESTRESSE_ALTO:
		mods.append({"nome": MotorD20.texto("estresse"), "valor": MotorD20.PENALIDADE, "tipo": "contexto"})
	for m: Variant in extras:
		if m is Dictionary and m.has("valor"):
			mods.append({"nome": str(m.get("nome", "")), "valor": int(m["valor"]), "tipo": "contexto"})
	var contexto := 0
	for i in range(1, mods.size()):
		contexto += int(mods[i]["valor"])
	var p := {
		"ok": true,
		"interacao": interacao,
		"dificuldade": dificuldade(interacao),
		"bonus_tecnico": tecnico,
		"bonus_contexto": contexto,
		"modificadores": mods,
		"valor_habilidade": carisma,
	}
	var sucessos := 0
	for face in range(1, 21):
		if str(MotorD20.calcular_social(p, face)["resultado"]) in ["sucesso", "sucesso_critico"]:
			sucessos += 1
	p["faces_sucesso"] = sucessos
	p["probabilidade"] = sucessos * 5
	return p


static func tentativa(s: GameState, id: String) -> Dictionary:
	if s == null or id.is_empty():
		return {}
	var local: Dictionary = estado(s).get("rolagens", {})
	if local.has(id) and local[id] is Dictionary:
		return (local[id] as Dictionary).duplicate(true)
	return MotorD20.tentativa(s, id)


## Uma rolagem por decisão confirmada. Repetir o mesmo id devolve o registro, sem novo sorteio.
static func rolar(s: GameState, id: String, interacao: String, extras: Array = [], dado_teste := 0) -> Dictionary:
	if s == null or id.strip_edges().is_empty():
		return {"ok": false, "motivo": "invalida"}
	if not ativa():
		return {"ok": false, "motivo": "desligado"}
	var existente := tentativa(s, id)
	if not existente.is_empty():
		return {"ok": true, "repetida": true, "tentativa": existente}
	if dado_teste < 0 or dado_teste > 20:
		return {"ok": false, "motivo": "invalida"}
	var p := previa(s, interacao, extras)
	if not bool(p.get("ok", false)):
		return p
	var dado := dado_teste if dado_teste > 0 else MotorD20.sortear(s.semente, id)
	var r := MotorD20.calcular_social(p, dado)
	var registro := p.duplicate(true)
	registro.erase("ok")
	registro.merge(r, true)
	registro.merge({
		"id": id,
		"dia": s.dia,
		"minuto": s.minuto,
		"aplicada": true,
		"mensagem": mensagem(s, str(r["resultado"]), id),
		"reacao": reacao(str(r["resultado"])),
	}, true)
	if s.d20.is_empty():
		s.d20 = MotorD20.inicial()
	(s.d20["tentativas"] as Dictionary)[id] = registro.duplicate(true)
	var d := estado(s)
	d["sequencia"] = int(d.get("sequencia", 0)) + 1
	(d["rolagens"] as Dictionary)[id] = registro.duplicate(true)
	return {"ok": true, "repetida": false, "tentativa": registro.duplicate(true)}


static func mensagem(s: GameState, resultado: String, id: String) -> String:
	var opcoes: Array = dados().get("mensagens", {}).get(resultado, [])
	if opcoes.is_empty():
		return reacao(resultado)
	var h := JSON.stringify(["rpg_social", s.semente, id]).sha256_buffer()
	return str(opcoes[int(h[0]) % opcoes.size()])


static func reacao(resultado: String) -> String:
	return str(dados().get("reacoes", {}).get(resultado, ""))


static func mensagem_banco(resultado: String) -> String:
	return str(dados().get("banco", {}).get(resultado, reacao(resultado)))


## Daily, PO, gestor e conversas: o fato técnico já foi decidido por quem chama.
## Aqui só entra a reação social, uma vez por id.
static func reagir(s: GameState, id: String, interacao: String, dado_teste := 0) -> String:
	if not ativa() or s == null:
		return ""
	var r := rolar(s, id, interacao, [], dado_teste)
	if not bool(r.get("ok", false)):
		return ""
	var t: Dictionary = r["tentativa"]
	return str(t.get("reacao", ""))


## Negociação Salarial V1 (ADR 0035).
static func negociar_salario(s: GameState, dado_teste := 0, argumento := "") -> Dictionary:
	return NegociacaoSalarial.negociar(s, argumento, dado_teste)
