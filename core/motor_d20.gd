class_name MotorD20
extends RefCounted
## Motor central de probabilidades D20 (ADR 0029). Não conhece interface nem o contrato atual:
## quem chama informa os vínculos e o dicionário de trabalho do contrato que recebe a confiança.
## Só ações operacionais. Respostas técnicas e bugs conhecidos seguem as próprias regras.

const CAMINHO := "res://data/carreira/d20_v1.json"
const RESULTADOS := ["falha_critica", "falha", "sucesso", "sucesso_critico"]
const EFEITOS := ["xp", "energia", "estresse", "humor", "confianca"]
const VINCULOS := ["empresa_id", "contrato_id", "sprint_id", "release_id"]
const ENERGIA_BAIXA := 30
const ESTRESSE_ALTO := 80
const PENALIDADE := -2

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		if bruto is Dictionary:
			_dados = _inteiros(bruto)
		else:
			push_error("Configuração do D20 ilegível: %s" % CAMINHO)
	return _dados


static func texto(chave: String) -> String:
	return str(dados().get("textos", {}).get(chave, chave))


static func habilitado(flag: String) -> bool:
	if flag.is_empty():
		return true
	if bool(dados().get("feature_flags", {}).get(flag, false)):
		return true
	# Permite ligar o piloto só na sessão de revisão: godot ... -- --piloto-d20
	if flag in ["equipe_v1", "responsabilidades_v1", "continuidade_v1", "entregas_v1"] \
			and OS.get_cmdline_user_args().has("--equipe-v1"):
		return true
	if flag == "responsabilidades_v1":
		return OS.get_cmdline_user_args().has("--responsabilidades-v1")
	if flag == "entregas_v1":
		return OS.get_cmdline_user_args().has("--entregas-v1") or OS.get_cmdline_user_args().has("--eventos-v1")
	if flag == "eventos_v1":
		return OS.get_cmdline_user_args().has("--eventos-v1")
	if flag == "empresas_v1":
		return OS.get_cmdline_user_args().has("--empresas-v1")
	if flag == "rpg_social_v1":
		return OS.get_cmdline_user_args().has("--rpg-social-v1")
	if flag == "jornada_flexivel_v2":
		return OS.get_cmdline_user_args().has("--jornada-flexivel-v2")
	if flag == "negociacao_salarial_v1":
		return OS.get_cmdline_user_args().has("--negociacao-salarial-v1")
	if flag == "continuidade_v1":
		return OS.get_cmdline_user_args().has("--continuidade-v1")
	if flag == "promocoes_v1":
		return OS.get_cmdline_user_args().has("--promocoes-v1")
	if flag == "desempenho_v1":
		if OS.get_cmdline_user_args().has("--promocoes-v1"):
			return true
		return OS.get_cmdline_user_args().has("--desempenho-v1")
	if flag == "banco_horas_v1":
		return OS.get_cmdline_user_args().has("--banco-horas-v1")
	return flag == "piloto_d20" and OS.get_cmdline_user_args().has("--piloto-d20")


static func acao(id: String) -> Dictionary:
	var a: Dictionary = dados().get("acoes", {}).get(id, {})
	var copia := a.duplicate(true)
	if not copia.is_empty():
		copia["id"] = id
	return copia


static func inicial() -> Dictionary:
	return {"sequencia": 0, "tentativas": {}}


static func normalizar(valor: Variant) -> Dictionary:
	if not valor is Dictionary:
		return inicial()
	var d: Dictionary = _inteiros(valor)
	var tentativas: Variant = d.get("tentativas", {})
	if not tentativas is Dictionary:
		tentativas = {}
	return {"sequencia": int(d.get("sequencia", 0)), "tentativas": tentativas}


static func modificador_tecnico(habilidade: int) -> int:
	return floori(float(clampi(habilidade, Progressao.MIN_ATRIBUTO, Progressao.MAX_ATRIBUTO)) / 10.0)


static func validar(a: Dictionary, estrategia := "") -> String:
	if str(a.get("tipo", "")) != "operacional" or bool(a.get("resposta_incorreta", false)) or bool(a.get("bug_conhecido", false)):
		return "invalida"
	if not Progressao.HARD.has(str(a.get("habilidade", ""))):
		return "invalida"
	if not _inteiro(a.get("dificuldade")) or not _inteiro(a.get("tempo", 0)) or int(a.get("tempo", 0)) < 0:
		return "invalida"
	var estrategias: Variant = a.get("estrategias", {})
	if not estrategias is Dictionary:
		return "invalida"
	var escolhida := estrategia if not estrategia.is_empty() else str(a.get("estrategia_padrao", ""))
	if not estrategias.is_empty():
		if not estrategias.has(escolhida) or not estrategias[escolhida] is Dictionary:
			return "invalida"
		var e: Dictionary = estrategias[escolhida]
		if not _inteiro(e.get("modificador", 0)):
			return "invalida"
		if e.has("tempo") and (not _inteiro(e["tempo"]) or int(e["tempo"]) < 0):
			return "invalida"
		if e.has("dificuldade") and not _inteiro(e["dificuldade"]):
			return "invalida"
		if e.has("modificadores"):
			if not e["modificadores"] is Array:
				return "invalida"
			for m: Variant in e["modificadores"]:
				if not m is Dictionary or not _inteiro(m.get("valor")):
					return "invalida"
	elif not escolhida.is_empty():
		return "invalida"
	for campo in ["modificadores", "condicoes"]:
		var lista: Variant = a.get(campo, [])
		if not lista is Array:
			return "invalida"
		for m: Variant in lista:
			if not m is Dictionary or not _inteiro(m.get("valor")):
				return "invalida"
	var vinculos: Variant = a.get("vinculos", {})
	if not vinculos is Dictionary:
		return "invalida"
	for k: Variant in vinculos:
		if not VINCULOS.has(str(k)):
			return "invalida"
	var consequencias: Variant = a.get("consequencias", {})
	if not consequencias is Dictionary:
		return "invalida"
	for r: Variant in consequencias:
		if not RESULTADOS.has(str(r)) or not consequencias[r] is Dictionary:
			return "invalida"
		var c: Dictionary = consequencias[r]
		if not _consequencia_valida(c, false):
			return "invalida"
		var faixas: Variant = c.get("por_margem", [])
		if not faixas is Array:
			return "invalida"
		for f: Variant in faixas:
			if not f is Dictionary or not _consequencia_valida(f, true):
				return "invalida"
	return ""


static func _consequencia_valida(c: Dictionary, faixa: bool) -> bool:
	for k: Variant in c:
		var chave := str(k)
		if EFEITOS.has(chave):
			if not _inteiro(c[k]):
				return false
			if chave == "xp" and int(c[k]) < 0:
				return false
		elif chave == "descricao":
			continue
		elif faixa and chave in ["de", "ate"]:
			if not _inteiro(c[k]):
				return false
		elif not faixa and chave == "por_margem":
			continue
		else:
			# Nenhum efeito sobre respostas, tickets ou bugs.
			return false
	return true


## Prévia sem alterar o estado. Enumera as 20 faces para dar a probabilidade exata.
static func previa(s: GameState, a: Dictionary, estrategia := "") -> Dictionary:
	if s == null:
		return {"ok": false, "motivo": "invalida"}
	var erro := validar(a, estrategia)
	if not erro.is_empty():
		return {"ok": false, "motivo": erro}
	var habilidade := str(a["habilidade"])
	var valor := clampi(Progressao.valor(s, habilidade), Progressao.MIN_ATRIBUTO, Progressao.MAX_ATRIBUTO)
	var tecnico := modificador_tecnico(valor)
	var mods: Array = [{"nome": texto("tecnico") % [str(Progressao.NOMES[habilidade]), valor], "valor": tecnico, "tipo": "tecnico"}]
	if s.energia < ENERGIA_BAIXA:
		mods.append({"nome": texto("energia"), "valor": PENALIDADE, "tipo": "contexto"})
	if s.estresse >= ESTRESSE_ALTO:
		mods.append({"nome": texto("estresse"), "valor": PENALIDADE, "tipo": "contexto"})
	for m: Dictionary in a.get("modificadores", []):
		mods.append({"nome": str(m.get("nome", "")), "valor": int(m["valor"]), "tipo": "contexto"})
	for c: Dictionary in a.get("condicoes", []):
		if bool(c.get("ativa", false)):
			mods.append({"nome": str(c.get("nome", c.get("id", ""))), "valor": int(c["valor"]), "tipo": "condicao"})
	var escolhida := estrategia if not estrategia.is_empty() else str(a.get("estrategia_padrao", ""))
	var e: Dictionary = a.get("estrategias", {}).get(escolhida, {})
	if not e.is_empty() and int(e.get("modificador", 0)) != 0:
		mods.append({"nome": texto("estrategia") % str(e.get("nome", escolhida)), "valor": int(e["modificador"]), "tipo": "estrategia"})
	for m: Dictionary in e.get("modificadores", []):
		mods.append({"nome": str(m.get("nome", "")), "valor": int(m["valor"]), "tipo": "estrategia"})
	var contexto := 0
	for i in range(1, mods.size()):
		contexto += int(mods[i]["valor"])
	var p := {
		"ok": true,
		"acao": str(a.get("id", "")),
		"titulo": str(a.get("titulo", "")),
		"descricao": str(a.get("descricao", "")),
		"habilidade": habilidade,
		"valor_habilidade": valor,
		"dificuldade": int(e.get("dificuldade", a["dificuldade"])),
		"tempo": int(e.get("tempo", a.get("tempo", 0))),
		"estrategia": escolhida,
		"estrategia_nome": str(e.get("nome", escolhida)),
		"bonus_tecnico": tecnico,
		"bonus_contexto": contexto,
		"modificadores": mods,
	}
	var sucessos := 0
	for face in range(1, 21):
		if str(calcular(p, face)["resultado"]) in ["sucesso", "sucesso_critico"]:
			sucessos += 1
	p["faces_sucesso"] = sucessos
	p["probabilidade"] = sucessos * 5
	return p


## Prévia operacional de outro ator, como um integrante da equipe (ADR 0041).
## Usa o mesmo modificador técnico e as mesmas penalidades de energia e estresse.
static func previa_ator(habilidade: String, valor: int, energia: int, estresse: int, dificuldade: int, extras: Array = []) -> Dictionary:
	var v := clampi(valor, Progressao.MIN_ATRIBUTO, Progressao.MAX_ATRIBUTO)
	var tecnico := modificador_tecnico(v)
	var mods: Array = [{"nome": texto("tecnico") % [str(Progressao.NOMES.get(habilidade, habilidade)), v], "valor": tecnico, "tipo": "tecnico"}]
	if energia < ENERGIA_BAIXA:
		mods.append({"nome": texto("energia"), "valor": PENALIDADE, "tipo": "contexto"})
	if estresse >= ESTRESSE_ALTO:
		mods.append({"nome": texto("estresse"), "valor": PENALIDADE, "tipo": "contexto"})
	for m: Dictionary in extras:
		if int(m.get("valor", 0)) != 0:
			mods.append({"nome": str(m.get("nome", "")), "valor": int(m["valor"]), "tipo": "contexto"})
	var contexto := 0
	for i in range(1, mods.size()):
		contexto += int(mods[i]["valor"])
	var p := {"ok": true, "acao": "equipe", "habilidade": habilidade, "valor_habilidade": v,
		"dificuldade": dificuldade, "bonus_tecnico": tecnico, "bonus_contexto": contexto, "modificadores": mods}
	var sucessos := 0
	for face in range(1, 21):
		if str(calcular(p, face)["resultado"]) in ["sucesso", "sucesso_critico"]:
			sucessos += 1
	p["faces_sucesso"] = sucessos
	p["probabilidade"] = sucessos * 5
	return p


## Resultado de uma face. Não grava nada.
## Política operacional (deploy, incidente, piloto): 1 natural é falha crítica.
static func calcular(p: Dictionary, dado: int) -> Dictionary:
	return _calcular_com_politica(p, dado, 1)


## Política social (ADR 0034): faces 1 a 4 são falha crítica; 20 natural é sucesso crítico.
## Não altera calcular(), usado por deploy, incidentes e pelo piloto.
static func calcular_social(p: Dictionary, dado: int) -> Dictionary:
	return _calcular_com_politica(p, dado, 4)


## Política de promoção (ADR 0037): faces 1 a 8 são falha crítica; 20 natural é sucesso crítico.
## Não altera calcular() nem calcular_social().
static func bonus_promocao(desempenho: int) -> int:
	return floori(clampi(desempenho, 0, 100) * 11 / 100.0)


static func previa_promocao(desempenho: int) -> Dictionary:
	var p := {"politica": "promocao", "desempenho": clampi(desempenho, 0, 100), "dificuldade": 20,
		"bonus_tecnico": bonus_promocao(desempenho), "bonus_contexto": 0}
	var faces := {"falha_critica": 0, "falha": 0, "sucesso": 0, "sucesso_critico": 0}
	for face in range(1, 21):
		var r := str(calcular_promocao(p, face)["resultado"])
		faces[r] = int(faces[r]) + 1
	p["faces"] = faces
	p["faces_sucesso"] = int(faces["sucesso"]) + int(faces["sucesso_critico"])
	p["probabilidade"] = int(p["faces_sucesso"]) * 5
	return p


static func calcular_promocao(p: Dictionary, dado: int) -> Dictionary:
	return _calcular_com_politica(p, dado, 8)


## Registra a rolagem de promoção. Repetir o id devolve o registro original.
static func registrar_promocao(s: GameState, id: String, desempenho: int, contrato: String, dado_teste := 0) -> Dictionary:
	if s == null or id.strip_edges().is_empty() or dado_teste < 0 or dado_teste > 20:
		return {"ok": false, "motivo": "invalida"}
	var existente := tentativa(s, id)
	if not existente.is_empty():
		return {"ok": true, "repetida": true, "tentativa": existente}
	var p := previa_promocao(desempenho)
	var dado := dado_teste if dado_teste > 0 else sortear(s.semente, id)
	var registro := p.duplicate(true)
	registro.merge(calcular_promocao(p, dado), true)
	registro.merge({"id": id, "dia": s.dia, "minuto": s.minuto, "vinculos": {"contrato_id": contrato},
		"consequencia": {}, "aplicada": true, "efeitos": {}, "mensagem": ""}, true)
	if s.d20.is_empty():
		s.d20 = inicial()
	(s.d20["tentativas"] as Dictionary)[id] = registro
	return {"ok": true, "repetida": false, "tentativa": registro.duplicate(true)}


static func _calcular_com_politica(p: Dictionary, dado: int, falha_critica_ate: int) -> Dictionary:
	if dado < 1 or dado > 20:
		return {}
	var total := dado + int(p["bonus_tecnico"]) + int(p["bonus_contexto"])
	var dificuldade := int(p["dificuldade"])
	var resultado := "sucesso" if total >= dificuldade else "falha"
	if dado <= falha_critica_ate:
		resultado = "falha_critica"
	elif dado == 20:
		resultado = "sucesso_critico"
	return {"dado": dado, "total": total, "margem": total - dificuldade, "resultado": resultado}


## Mesma semente e mesmo identificador dão a mesma face. Não usa nem altera outros sorteios.
static func sortear(semente: int, id: String) -> int:
	var contador := 0
	while true:
		var bytes := JSON.stringify(["d20", semente, id, contador]).sha256_buffer()
		for b in bytes:
			# 240 = 12 × 20. Descartar o restante mantém as 20 faces com a mesma chance.
			if int(b) < 240:
				return int(b) % 20 + 1
		contador += 1
	return 1


static func tentativa(s: GameState, id: String) -> Dictionary:
	if s == null:
		return {}
	var t: Dictionary = s.d20.get("tentativas", {})
	return (t.get(id, {}) as Dictionary).duplicate(true)


## Identificador único para chamadores que não têm um identificador próprio.
static func novo_id(s: GameState, prefixo := "d20") -> String:
	if s.d20.is_empty():
		s.d20 = inicial()
	var id := ""
	while true:
		s.d20["sequencia"] = int(s.d20.get("sequencia", 0)) + 1
		id = JSON.stringify([prefixo, int(s.d20["sequencia"])])
		if not (s.d20["tentativas"] as Dictionary).has(id):
			break
	return id


## Registra a rolagem. Repetir o mesmo id devolve o registro original, sem novo sorteio.
## dado_teste existe para testes e validação; a interface nunca o informa.
static func registrar(s: GameState, id: String, a: Dictionary, estrategia := "", dado_teste := 0) -> Dictionary:
	if s == null or id.strip_edges().is_empty():
		return {"ok": false, "motivo": "invalida"}
	var existente := tentativa(s, id)
	if not existente.is_empty():
		return {"ok": true, "repetida": true, "tentativa": existente}
	var p := previa(s, a, estrategia)
	if not p["ok"]:
		return p
	if not habilitado(str(a.get("flag", ""))):
		return {"ok": false, "motivo": "desligado"}
	if not s.fim_de_jogo.is_empty():
		return {"ok": false, "motivo": "invalida"}
	if dado_teste < 0 or dado_teste > 20:
		return {"ok": false, "motivo": "invalida"}
	var tempo := int(p["tempo"])
	if tempo > 0 and s.minuto + tempo > GameClock.FIM_DIA:
		return {"ok": false, "motivo": "sem_tempo"}
	var dado := dado_teste if dado_teste > 0 else sortear(s.semente, id)
	var r := calcular(p, dado)
	var resultado := str(r["resultado"])
	var vinculos := {}
	for k in VINCULOS:
		vinculos[k] = str(a.get("vinculos", {}).get(k, ""))
	if s.d20.is_empty():
		s.d20 = inicial()
	var registro := p.duplicate(true)
	registro.erase("ok")
	registro.merge(r, true)
	registro.merge({
		"id": id,
		"versao": int(dados().get("versao", 1)),
		"dia": s.dia,
		"minuto": s.minuto,
		"vinculos": vinculos,
		"consequencia": consequencia(a, resultado, int(r["margem"])),
		"mensagem": _mensagem(s, a, resultado, id),
		"aplicada": false,
		"efeitos": {},
	}, true)
	if bool(a.get("respeitar_daily", false)):
		registro["respeitar_daily"] = true
	(s.d20["tentativas"] as Dictionary)[id] = registro
	return {"ok": true, "repetida": false, "tentativa": registro.duplicate(true)}


## Primeira faixa de margem que servir substitui os campos informados na consequência base.
static func consequencia(a: Dictionary, resultado: String, margem: int) -> Dictionary:
	var base: Dictionary = a.get("consequencias", {}).get(resultado, {})
	var c := {"descricao": str(base.get("descricao", ""))}
	for k in EFEITOS:
		c[k] = int(base.get(k, 0))
	for f: Dictionary in base.get("por_margem", []):
		if (not f.has("de") or margem >= int(f["de"])) and (not f.has("ate") or margem <= int(f["ate"])):
			for k in EFEITOS:
				if f.has(k):
					c[k] = int(f[k])
			if f.has("descricao"):
				c["descricao"] = str(f["descricao"])
			break
	return c


## Aplica uma vez. destino é o trabalho do contrato vinculado; precisa ter o mesmo "vinculo".
static func aplicar(s: GameState, id: String, destino: Dictionary = {}) -> Dictionary:
	if s == null or not (s.d20.get("tentativas", {}) as Dictionary).has(id):
		return {"ok": false, "motivo": "invalida", "eventos": []}
	var t: Dictionary = s.d20["tentativas"][id]
	if bool(t.get("aplicada", false)):
		return {"ok": true, "repetida": true, "eventos": []}
	var c: Dictionary = t["consequencia"]
	var contrato := str(t["vinculos"].get("contrato_id", ""))
	if int(c.get("confianca", 0)) != 0:
		if contrato.is_empty() or destino.is_empty() or str(destino.get("vinculo", "")) != contrato:
			return {"ok": false, "motivo": "contrato_ausente", "eventos": []}
	t["aplicada"] = true
	var eventos: Array[String] = []
	var efeitos := {"xp": 0, "energia": 0, "estresse": 0, "humor": 0, "confianca": 0, "tempo": 0}

	var xp := int(c.get("xp", 0))
	if xp > 0:
		var antes_xp := int(s.progressao.get("xp", 0))
		var r := Progressao.conceder_xp(s, xp, "d20:" + id)
		if bool(r["ok"]):
			efeitos["xp"] = int(s.progressao.get("xp", 0)) - antes_xp
			eventos.append_array(["progressao", "xp_ganho"])
			if int(r["niveis"]) > 0:
				eventos.append("level_up")

	var energia := s.energia
	var estresse := s.estresse
	var humor := s.humor
	s.energia = clampi(s.energia + int(c.get("energia", 0)), 0, 100)
	s.estresse = clampi(s.estresse + int(c.get("estresse", 0)), 0, 100)
	s.humor = clampi(s.humor + int(c.get("humor", 0)), 0, 100)
	efeitos["energia"] = s.energia - energia
	efeitos["estresse"] = s.estresse - estresse
	efeitos["humor"] = s.humor - humor
	if int(c.get("confianca", 0)) != 0:
		var antes := int(destino.get("confianca", 60))
		destino["confianca"] = clampi(antes + int(c["confianca"]), 0, 100)
		efeitos["confianca"] = int(destino["confianca"]) - antes
	var minuto := s.minuto
	var tempo := int(t.get("tempo", 0))
	if tempo > 0:
		if bool(t.get("respeitar_daily", false)):
			eventos.append_array(Trabalho.gastar_tempo_entrega(s, tempo))
		else:
			eventos.append_array(Simulation.avancar_tempo(s, tempo))
	efeitos["tempo"] = s.minuto - minuto
	t["efeitos"] = efeitos
	eventos.append("d20_aplicado")
	return {"ok": true, "repetida": false, "eventos": eventos}


## Rolagem e consequências na mesma chamada. O chamador grava o save antes de mostrar.
static func executar(s: GameState, id: String, a: Dictionary, estrategia := "", destino: Dictionary = {}, dado_teste := 0) -> Dictionary:
	var r := registrar(s, id, a, estrategia, dado_teste)
	if not r["ok"]:
		return r
	var ap := aplicar(s, id, destino)
	if not ap["ok"]:
		return {"ok": false, "motivo": ap["motivo"]}
	return {"ok": true, "repetida": bool(r["repetida"]) and bool(ap["repetida"]), "tentativa": tentativa(s, id), "eventos": ap["eventos"]}


## Dados que a apresentação recebe de uma tentativa registrada.
static func payload(t: Dictionary) -> Dictionary:
	if t.is_empty():
		return {}
	return {
		"id": str(t.get("id", "")),
		"face": t.get("dado"),
		"modificador": int(t.get("bonus_tecnico", 0)) + int(t.get("bonus_contexto", 0)),
		"cd": t.get("dificuldade"),
		"outcome": str(t.get("resultado", "")),
	}


## Confere se o payload corresponde ao cálculo do motor. Não altera nada.
static func validar_payload(p: Dictionary) -> bool:
	for k in ["id", "face", "modificador", "cd", "outcome"]:
		if not p.has(k):
			return false
	if not p["id"] is String or str(p["id"]).strip_edges().is_empty():
		return false
	for k in ["face", "modificador", "cd"]:
		if not _inteiro(p[k]):
			return false
	if not p["outcome"] is String or not RESULTADOS.has(p["outcome"]):
		return false
	var r := calcular({"bonus_tecnico": 0, "bonus_contexto": int(p["modificador"]), "dificuldade": int(p["cd"])}, int(p["face"]))
	return not r.is_empty() and str(r["resultado"]) == str(p["outcome"])


static func motivo_resultado(p: Dictionary) -> String:
	if not validar_payload(p):
		return ""
	var face := int(p["face"])
	if face == 1:
		return texto("motivo_natural_1")
	if face == 20:
		return texto("motivo_natural_20")
	if str(p["outcome"]) == "sucesso":
		return texto("motivo_sucesso")
	return texto("motivo_falha")


## Nome da empresa vinculada à ação, sem depender do contrato ativo.
static func nome_empresa(s: GameState, vinculos: Dictionary) -> String:
	var contrato := str(vinculos.get("contrato_id", ""))
	var empresa := str(vinculos.get("empresa_id", ""))
	if s != null and not contrato.is_empty():
		for c: Dictionary in s.candidaturas:
			if str(c.get("id", "")) == contrato and not str(c.get("empresa", "")).is_empty():
				return str(c["empresa"])
	return empresa


## Leitura da qualidade. O contexto é transitório e vem de quem monta a ação.
## Só considera dados do mesmo contrato, da mesma sprint ou da mesma release.
static func qualidade(vinculos: Dictionary, contexto: Dictionary, t: Dictionary = {}) -> Dictionary:
	var r := {"tipo": "", "texto": "", "mensagem": str(t.get("mensagem", "")), "alerta": false, "pipeline": []}
	if contexto.is_empty():
		return r
	var origem: Variant = contexto.get("vinculos", {})
	if not origem is Dictionary:
		return r
	for k in ["empresa_id", "contrato_id", "release_id"]:
		if str(origem.get(k, "")) != str(vinculos.get(k, "")):
			return r
	var sprint_igual := str(origem.get("sprint_id", "")) == str(vinculos.get("sprint_id", ""))
	if sprint_igual and contexto.get("cards_bug_abertos") is int:
		var n := int(contexto["cards_bug_abertos"])
		if n > 0:
			r["tipo"] = "bugs_sprint"
			r["texto"] = texto("bugs_sprint_um") if n == 1 else texto("bugs_sprint") % n
			r["alerta"] = true
			if not t.is_empty() and str(t.get("resultado", "")) in ["sucesso", "sucesso_critico"]:
				r["mensagem"] = texto("mensagem_bugs_sprint")

	var release := str(vinculos.get("release_id", ""))
	if release.is_empty():
		return r
	var dados_release: Variant = contexto.get("release", {})
	if not dados_release is Dictionary or str(dados_release.get("id", "")) != release:
		return r
	var pipeline: Variant = dados_release.get("pipeline", [])
	if pipeline is Array:
		r["pipeline"] = pipeline.duplicate(true)
	var bugs: Variant = dados_release.get("bugs", [])
	var conhecidos := 0
	var producao := 0
	if bugs is Array:
		for b: Variant in bugs:
			if b is Dictionary and str(b.get("release_id", "")) == release and bool(b.get("aberto", false)):
				conhecidos += 1
				if bool(b.get("producao", false)):
					producao += 1
	var status := str(dados_release.get("status", ""))
	match status:
		"falha_publicacao":
			r.merge({"tipo": status, "texto": texto("falha_publicacao"), "mensagem": texto("mensagem_falha_publicacao"), "alerta": true}, true)
		"rollback":
			r.merge({"tipo": status, "texto": texto("rollback"), "mensagem": texto("mensagem_rollback"), "alerta": true}, true)
		"publicada":
			if producao > 0:
				var verde := not (r["pipeline"] as Array).is_empty()
				for etapa: Variant in r["pipeline"]:
					if not etapa is Dictionary or str(etapa.get("estado", "")) != "concluido":
						verde = false
				r.merge({"tipo": "publicada_com_bugs", "texto": texto("bugs_producao_um") if producao == 1 else texto("bugs_producao") % producao, "mensagem": texto("mensagem_publicada_com_bugs") if verde else texto("mensagem_producao_com_bugs"), "alerta": true}, true)
			else:
				r.merge({"tipo": status, "texto": texto("publicada"), "alerta": false}, true)
		_:
			if conhecidos > 0:
				r.merge({"tipo": "bugs_release", "texto": texto("bugs_release_um") if conhecidos == 1 else texto("bugs_release") % conhecidos, "alerta": true}, true)
	if t.is_empty():
		r["mensagem"] = ""
	return r


static func _mensagem(s: GameState, a: Dictionary, resultado: String, id: String) -> String:
	var opcoes: Array[String] = []
	var habilidade := str(a.get("habilidade", ""))
	for m: Variant in a.get("mensagens", {}).get(resultado, []):
		if m is String:
			opcoes.append(m)
		elif m is Dictionary:
			var hs: Array = m.get("habilidades", [])
			if hs.is_empty() or hs.has(habilidade):
				opcoes.append(str(m.get("texto", "")))
	if opcoes.is_empty():
		return ""
	var h := JSON.stringify(["d20_mensagem", s.semente, id]).sha256_buffer()
	return opcoes[int(h[0]) % opcoes.size()]


static func _inteiro(v: Variant) -> bool:
	if typeof(v) == TYPE_INT:
		return true
	if typeof(v) == TYPE_FLOAT:
		return is_finite(float(v)) and float(v) == floorf(float(v))
	return false


static func _inteiros(valor: Variant) -> Variant:
	if valor is Dictionary:
		var copia: Dictionary = {}
		for chave in valor:
			copia[chave] = _inteiros(valor[chave])
		return copia
	if valor is Array:
		var copia: Array = []
		for item in valor:
			copia.append(_inteiros(item))
		return copia
	return int(valor) if valor is float else valor
