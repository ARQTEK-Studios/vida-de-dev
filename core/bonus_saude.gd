extends RefCounted
## Bônus ativos, derivados das regras existentes. A aplicação diária continua em
## Consequencias.ao_dormir; consultar esta lista nunca concede nem repete bônus.

static func do_pet(s: GameState) -> Dictionary:
	var e := Consequencias.efeito_pet(s)
	if e.is_empty():
		return {}
	return {
		"id": "pet",
		"nome": "Companheiro",
		"tipo": "diario",
		"humor": int(e["humor"]),
		"estresse": int(e["estresse"]),
		"energia": int(e["energia"]),
	}


static func ativos(s: GameState) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if Consequencias.encerrado(s):
		return lista
	var pet := do_pet(s)
	if not pet.is_empty():
		lista.append(pet)
	if s.origem == "faculdade":
		lista.append({
			"id": "faculdade",
			"nome": "Faculdade",
			"tipo": "permanente",
			"descricao": "+%d de impressão inicial em entrevistas" % ProcessoSeletivo.BONUS_FACULDADE,
		})
	return lista
