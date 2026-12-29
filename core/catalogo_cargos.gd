class_name CatalogoCargos
extends RefCounted
## Catálogo de cargos e requisitos técnicos (ADR 0028). Só lê data/carreira/cargos_v1.json.
## Requisitos são mínimos da vaga; as habilidades do jogador continuam só em GameState.progressao.

const CAMINHO := "res://data/carreira/cargos_v1.json"

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		if lido is Dictionary:
			_dados = lido
		else:
			push_error("Catálogo de cargos ilegível: %s" % CAMINHO)
	return _dados


static func cargo(id: String) -> Dictionary:
	var cargos: Dictionary = dados().get("cargos", {})
	return cargos.get(id, {})


static func especialidade(id: String) -> Dictionary:
	var especialidades: Dictionary = dados().get("especialidades", {})
	return especialidades.get(id, {})


static func texto(chave: String) -> String:
	var textos: Dictionary = dados().get("textos", {})
	return str(textos.get(chave, chave))


## Ordem: especialidade → empresa para todas as especialidades → empresa para a especialidade.
## Cada ajuste de empresa substitui só as habilidades informadas. Vazio = configuração inválida.
static func requisitos(cargo_id: String, especialidade_id: String, empresa_id := "", config: Dictionary = {}) -> Dictionary:
	var c: Dictionary = dados() if config.is_empty() else config
	var cargos: Dictionary = c.get("cargos", {})
	var especialidades: Dictionary = c.get("especialidades", {})
	if not cargos.has(cargo_id) or not especialidades.has(especialidade_id):
		return {}
	var esp: Dictionary = especialidades[especialidade_id]
	var por_cargo: Dictionary = esp.get("requisitos", {})
	if not por_cargo.get(cargo_id) is Dictionary:
		return {}
	var base: Dictionary = por_cargo[cargo_id]
	for h in Progressao.HARD:
		if not base.has(h):
			return {}
	var r := base.duplicate()
	var empresas: Dictionary = c.get("empresas", {})
	if not empresa_id.is_empty() and empresas.has(empresa_id):
		var empresa: Dictionary = empresas[empresa_id]
		var ajuste: Dictionary = empresa.get(cargo_id, {})
		for chave in ["*", especialidade_id]:
			var valores: Dictionary = ajuste.get(chave, {})
			r.merge(valores, true)
	var resultado := {}
	for h in r:
		if not Progressao.HARD.has(str(h)):
			return {}
		var v: Variant = r[h]
		if typeof(v) not in [TYPE_INT, TYPE_FLOAT]:
			return {}
		var n := float(v)
		if n != floorf(n) or n < Progressao.MIN_ATRIBUTO or n > Progressao.MAX_ATRIBUTO:
			return {}
	for h in Progressao.HARD:
		resultado[h] = int(r[h])
	return resultado


static func responsabilidades(cargo_id: String, especialidade_id: String) -> String:
	var c := cargo(cargo_id)
	if c.is_empty():
		return ""
	var texto_cargo := str(c.get("responsabilidades", ""))
	var esp := especialidade(especialidade_id)
	if esp.is_empty():
		return texto_cargo
	return "%s %s" % [texto_cargo, str(esp.get("responsabilidade", ""))]


const CAMINHO_CONTEUDO := "res://data/carreira/conteudo_cargos_v1.json"
static var _conteudo: Dictionary = {}


static func conteudo(cargo_id: String) -> Dictionary:
	if _conteudo.is_empty():
		var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO_CONTEUDO))
		if lido is Dictionary:
			_conteudo = lido
		else:
			push_error("Conteúdo dos cargos ilegível: %s" % CAMINHO_CONTEUDO)
	var cargos: Dictionary = _conteudo.get("cargos", {})
	return cargos.get(cargo_id, {})


static func eh_novo(cargo_id: String) -> bool:
	return bool(cargo(cargo_id).get("novo", false))


## Conteúdo mínimo para percorrer candidatura, entrevista e expediente.
static func tem_experiencia(cargo_id: String) -> bool:
	var c := cargo(cargo_id)
	if c.is_empty():
		return false
	if not eh_novo(cargo_id):
		return bool(c.get("no_feed", false))
	var n := conteudo(cargo_id)
	var processo: Dictionary = c.get("processo_seletivo", {})
	var faixa: Array = c.get("salario", [])
	if faixa.size() != 2 or processo.is_empty():
		return false
	var perguntas := int(processo.get("perguntas", 0))
	if perguntas <= 0 or (n.get("testes", []) as Array).size() < perguntas:
		return false
	for chave in ["trabalho", "features", "atividades"]:
		if (n.get(chave, []) as Array).is_empty():
			return false
	var categorias := {"comportamental": 0, "tecnica": 0, "fechamento": 0}
	for e in n.get("entrevistas", []):
		var cat := str(e.get("categoria", ""))
		categorias[cat] = int(categorias.get(cat, 0)) + 1
	return int(categorias["comportamental"]) >= 1 and int(categorias["tecnica"]) >= 2 and int(categorias["fechamento"]) >= 1


## A flag libera a geração e novas candidaturas. Processos e contratos existentes continuam.
static func disponivel(cargo_id: String) -> bool:
	if not eh_novo(cargo_id):
		return true
	var flags: Dictionary = dados().get("feature_flags", {})
	return bool(flags.get(str(cargo(cargo_id).get("feature_flag", "")), false)) and tem_experiencia(cargo_id)


static func novos_disponiveis() -> Array:
	var lista: Array = []
	for id in dados().get("cargos", {}):
		if eh_novo(str(id)) and disponivel(str(id)):
			lista.append([str(id), int(cargo(str(id)).get("peso_feed", 1))])
	return lista


static func parametro(cargo_id: String, chave: String, padrao: int = 0) -> int:
	var processo: Dictionary = cargo(cargo_id).get("processo_seletivo", {})
	return int(processo.get(chave, padrao))


## A stack salva continua sendo "dados". O título distingue as duas especialidades,
## inclusive nas vagas de saves anteriores. Vagas genéricas de Dados e BI usam Ciência de Dados.
static func especialidade_da_vaga(v: Dictionary) -> String:
	var stack := str(v.get("stack", ""))
	if stack != "dados":
		return stack
	var titulo := str(v.get("cargo", "")).to_lower()
	if titulo.contains("engenharia de dados") or titulo.contains("engenheiro de dados") or titulo.contains("engenheira de dados"):
		return "engenharia_dados"
	return "ciencia_dados"


static func nome_cargo(cargo_id: String) -> String:
	return str(cargo(cargo_id).get("nome", cargo_id))
