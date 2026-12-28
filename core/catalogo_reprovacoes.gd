class_name CatalogoReprovacoes
extends RefCounted
## Frases satíricas de reprovação por motivo real (ADR 0028, revisão 2026-12-27).
## Só texto: quem decide a reprovação é o ProcessoSeletivo.

const CAMINHO := "res://data/carreira/reprovacoes_v1.json"
const MOTIVOS := ["teste", "entrevista", "habilidades", "entrevista_habilidades"]

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		if bruto is Dictionary:
			_dados = bruto
	return _dados


## Mensagens que servem para o motivo: as gerais e as específicas do cargo ou da especialidade.
static func candidatas(motivo: String, cargo_id: String, especialidade: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var bruto: Array = dados().get("mensagens", [])
	for item: Variant in bruto:
		if not item is Dictionary:
			continue
		var m: Dictionary = item
		if str(m.get("motivo", "")) != motivo:
			continue
		var cargos: Array = m.get("cargos", [])
		var esps: Array = m.get("especialidades", [])
		if (cargos.is_empty() or cargos.has(cargo_id)) and (esps.is_empty() or esps.has(especialidade)):
			lista.append(m)
	return lista


## Uma frase fixa para a mesma semente. {cargo} vira o nome do cargo.
static func escolher(motivo: String, cargo_id: String, especialidade: String, semente: String) -> Dictionary:
	var opcoes := candidatas(motivo, cargo_id, especialidade)
	if opcoes.is_empty():
		return {}
	var m: Dictionary = opcoes[posmod(hash(semente), opcoes.size())].duplicate()
	m["texto"] = str(m.get("texto", "")).replace("{cargo}", CatalogoCargos.nome_cargo(cargo_id))
	return m
