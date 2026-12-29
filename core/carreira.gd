class_name Carreira
extends RefCounted
## Compatibilidade técnica de vagas e senioridade por contrato (ADR 0028). Somente leitura.
## A fonte das habilidades é Progressao. Nem o nível geral nem as habilidades impedem a candidatura:
## a compatibilidade define a dificuldade do processo e a avaliação final exige os requisitos.


static func avaliar(s: GameState, v: Dictionary, config: Dictionary = {}) -> Dictionary:
	var c: Dictionary = CatalogoCargos.dados() if config.is_empty() else config
	var cargo_id := str(v.get("nivel", ""))
	var esp_id := CatalogoCargos.especialidade_da_vaga(v)
	var cargos: Dictionary = c.get("cargos", {})
	var especialidades: Dictionary = c.get("especialidades", {})
	var empresa_id := _empresa_id(v)
	var req := CatalogoCargos.requisitos(cargo_id, esp_id, empresa_id, c)
	var r := {
		"valida": false, "atende_requisitos": false, "bloqueia": false,
		"cargo_id": cargo_id, "cargo_nome": "", "especialidade": esp_id, "especialidade_nome": "",
		"responsabilidades": "", "habilidades": [], "atendidas": 0, "compatibilidade": 0,
		"faixa": faixa("normal", c), "dificuldade": "", "comentario": "", "faltas": "",
		"motivo": CatalogoCargos.texto("indisponivel"), "mensagem": CatalogoCargos.texto("indisponivel"), "aviso": "",
	}
	if req.is_empty():
		return r
	var cargo: Dictionary = cargos[cargo_id]
	var esp: Dictionary = especialidades[esp_id]
	var habilidades: Array[Dictionary] = []
	var faltas: Array[String] = []
	var atendidas := 0
	var soma_exigido := 0
	var soma_coberta := 0
	for h in Progressao.HARD:
		var id := str(h)
		var exigido := int(req[id])
		var atual := Progressao.valor(s, id)
		var falta := maxi(0, exigido - atual)
		var atende := falta == 0
		# Todo atributo começa em 1: só contam os pontos acima desse valor base.
		soma_exigido += maxi(0, exigido - Progressao.MIN_ATRIBUTO)
		soma_coberta += maxi(0, mini(atual, exigido) - Progressao.MIN_ATRIBUTO)
		if atende:
			atendidas += 1
		else:
			faltas.append(CatalogoCargos.texto("motivo_item") % [str(Progressao.NOMES[id]), atual, exigido])
		habilidades.append({
			"id": id, "nome": str(Progressao.NOMES[id]), "exigido": exigido, "atual": atual,
			"falta": falta, "atende": atende,
			"indicador": CatalogoCargos.texto("atende") if atende else (
				CatalogoCargos.texto("falta") % falta if falta == 1 else CatalogoCargos.texto("faltam") % falta),
		})
	var pct := 100 if soma_exigido <= 0 else clampi(floori(100.0 * soma_coberta / soma_exigido), 0, 100)
	if not faltas.is_empty():
		pct = mini(pct, 99)
	var f := faixa_por_percentual(pct, c)
	var nome_cargo := str(cargo.get("nome", ""))
	r["valida"] = true
	r["atende_requisitos"] = faltas.is_empty()
	r["cargo_nome"] = nome_cargo
	r["especialidade_nome"] = str(esp.get("nome", ""))
	r["responsabilidades"] = "%s %s" % [str(cargo.get("responsabilidades", "")), str(esp.get("responsabilidade", ""))]
	r["habilidades"] = habilidades
	r["atendidas"] = atendidas
	r["compatibilidade"] = pct
	r["faixa"] = f
	r["dificuldade"] = str(f.get("nome", ""))
	var comentario := str(f.get("comentario", ""))
	r["comentario"] = comentario % nome_cargo if comentario.contains("%s") else comentario
	r["faltas"] = ", ".join(faltas)
	r["motivo"] = ""
	r["mensagem"] = "%s %s" % [CatalogoCargos.texto("compatibilidade") % pct, str(r["comentario"])]
	r["aviso"] = CatalogoCargos.texto("compativel") if faltas.is_empty() else CatalogoCargos.texto("candidatura_livre")
	if not CatalogoCargos.disponivel(cargo_id):
		r["bloqueia"] = true
		r["indisponivel"] = true
		r["motivo"] = CatalogoCargos.texto("cargo_indisponivel")
	return r


## Faixas de dificuldade da compatibilidade técnica, da maior exigência de percentual para a menor.
static func faixas(config: Dictionary = {}) -> Array[Dictionary]:
	var c: Dictionary = CatalogoCargos.dados() if config.is_empty() else config
	var lista: Array[Dictionary] = []
	var bruto: Array = c.get("compatibilidade", {}).get("faixas", [])
	for item: Variant in bruto:
		if item is Dictionary:
			lista.append(item)
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("minimo", 0)) > int(b.get("minimo", 0)))
	return lista


static func faixa_por_percentual(pct: int, config: Dictionary = {}) -> Dictionary:
	for f in faixas(config):
		if pct >= int(f.get("minimo", 0)):
			return f
	return faixa("normal", config)


## Faixa pelo id. Desconhecida ou ausente: sem efeito no processo (candidaturas anteriores).
static func faixa(id: String, config: Dictionary = {}) -> Dictionary:
	for f in faixas(config):
		if str(f.get("id", "")) == id:
			return f
	return {"id": "normal", "minimo": 100, "nome": "Normal", "segundos": 0, "ajudas": 1.0, "nota_extra": 0, "nervoso_extra": 0, "comentario": ""}


## Efeitos registrados no envio da candidatura. Sem registro: nenhum efeito.
static func dificuldade_da_candidatura(c: Dictionary) -> Dictionary:
	if not c.has("dificuldade"):
		return faixa("")
	return faixa(str(c["dificuldade"]))


## Avaliação final das habilidades: lê a Evolução no momento da decisão.
## Candidaturas enviadas antes da compatibilidade técnica não passam por ela.
static func avaliacao_final(s: GameState, c: Dictionary) -> Dictionary:
	if not c.has("compatibilidade"):
		return {"avaliada": false, "atende": true, "faltas": ""}
	var v := {"nivel": c.get("nivel", ""), "stack": c.get("stack", ""), "cargo": c.get("cargo", ""), "empresa": c.get("empresa", "")}
	var r := avaliar(s, v)
	if not bool(r["valida"]):
		return {"avaliada": false, "atende": true, "faltas": ""}
	return {"avaliada": true, "atende": bool(r["atende_requisitos"]), "faltas": str(r["faltas"])}


## Motivo para recusar uma candidatura nova, ou "". Habilidades nunca impedem a candidatura
## (revisão 2026-12-27 do ADR 0028); só cargos ainda não liberados.
static func motivo_bloqueio(_s: GameState, v: Dictionary) -> String:
	if not CatalogoCargos.disponivel(str(v.get("nivel", ""))):
		return CatalogoCargos.texto("cargo_indisponivel")
	return ""


## Custo mínimo, a partir de todos os atributos em 1.
static func custo(req: Dictionary) -> int:
	var total := 0
	for h in Progressao.HARD:
		total += maxi(0, int(req.get(h, Progressao.MIN_ATRIBUTO)) - Progressao.MIN_ATRIBUTO)
	return total


## Menor nível em que uma partida nova da origem consegue pagar o custo. 0 = inalcançável.
static func nivel_minimo(origem: String, req: Dictionary) -> int:
	if req.is_empty() or not Progressao.ORIGENS.has(origem):
		return 0
	var perfil: Array = Progressao.ORIGENS[origem]
	var inicial := int(perfil[0])
	var pontos := int(perfil[1])
	var necessario := custo(req)
	for nivel in range(inicial, Progressao.MAX_LEVEL + 1):
		if pontos >= necessario:
			return nivel
		pontos += Progressao.PONTOS_TECNICOS_POR_LEVEL + Progressao.PONTOS_LIVRES_POR_LEVEL
	return 0


## Contratos atuais e anteriores, do mais recente para o mais antigo. Cada um lê só os próprios
## dados: o vínculo atual e a candidatura que o originou. Nada é gravado.
static func contratos(s: GameState) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if s == null:
		return lista
	var atual_id := str(s.emprego.get("candidatura", ""))
	if not s.emprego.is_empty():
		var origem: Dictionary = {}
		if not atual_id.is_empty():
			for c in s.candidaturas:
				if str(c.get("id", "")) == atual_id:
					origem = c
					break
		lista.append(_contrato(s.emprego, origem, atual_id if not atual_id.is_empty() else "emprego_atual", true))
	for i in range(s.candidaturas.size() - 1, -1, -1):
		var c: Dictionary = s.candidaturas[i]
		var id := str(c.get("id", ""))
		if not s.emprego.is_empty() and not atual_id.is_empty() and id == atual_id:
			continue
		if str(c.get("etapa", "")) in ["contratada", "encerrada", "demitido"]:
			lista.append(_contrato({}, c, id, false))
	return lista


static func contrato(s: GameState, id: String) -> Dictionary:
	for c in contratos(s):
		if str(c["id"]) == id:
			return c
	return {}


static func _contrato(emprego: Dictionary, candidatura: Dictionary, id: String, ativo: bool) -> Dictionary:
	var nivel := str(emprego.get("nivel", ""))
	if CatalogoCargos.cargo(nivel).is_empty():
		nivel = str(candidatura.get("nivel", ""))
	var titulo := str(emprego.get("cargo", candidatura.get("cargo", "")))
	var promovido: Variant = candidatura.get("promocoes", {})
	if not ativo and promovido is Dictionary and not (promovido.get("carreira", []) as Array).is_empty():
		nivel = str(promovido.get("nivel_final", nivel))
		titulo = str(promovido.get("titulo_final", titulo))
	if CatalogoCargos.cargo(nivel).is_empty():
		nivel = _pelo_titulo(titulo)
	var cargo := CatalogoCargos.cargo(nivel)
	var esp := str(emprego.get("stack", candidatura.get("stack", "")))
	return {
		"id": id,
		"empresa": str(emprego.get("empresa", candidatura.get("empresa", ""))),
		"titulo": titulo,
		"cargo_id": nivel,
		"cargo_nome": str(cargo.get("nome", "")),
		"especialidade": esp,
		"ativo": ativo,
	}


## Vínculos muito antigos guardavam só o título. Sem indicação, devolve "".
static func _pelo_titulo(titulo: String) -> String:
	var t := titulo.to_lower()
	var termos := [
		["cto", "cto"], ["engineering manager", "engineering_manager"],
		["principal engineer", "principal_engineer"], ["arquiteto", "arquiteto"],
		["tech lead", "tech_lead"], ["especialista", "especialista"],
		["sênior", "senior"], ["senior", "senior"], ["pleno", "pleno"],
		["júnior", "junior"], ["junior", "junior"], ["estagiário", "estagiario"], ["estagiario", "estagiario"],
	]
	var palavras := t.replace("-", " ").replace(".", " ").split(" ", false)
	for par in termos:
		var termo := str(par[0])
		if termo.contains(" "):
			if t.contains(termo):
				return str(par[1])
		elif palavras.has(termo):
			return str(par[1])
	return ""


static func _empresa_id(v: Dictionary) -> String:
	var id := str(v.get("empresa_id", ""))
	if not id.is_empty():
		return id
	var nome := str(v.get("empresa", ""))
	if nome.is_empty():
		return ""
	for e in CatalogoLinkadao.empresas():
		if str(e.get("nome_ficticio", "")) == nome:
			return str(e.get("id_proposto", ""))
	return ""
