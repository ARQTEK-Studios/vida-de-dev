extends RefCounted
## Catálogo extensível da Saúde V2. As atividades existentes leem Consequencias.CUIDADOS,
## que continua sendo a única fonte de duração, custo e efeitos.
## Atividades novas não têm números até o proprietário aprovar o balanceamento.

const ORDEM := ["caminhada", "cinema", "academia", "passeio_pet", "lanche", "terapia", "pet"]
const PASSEIO_PET := "passeio_pet"

const VISUAL := {
	"caminhada": {"nome": "Caminhada", "icone": "res://assets/art/personagem/paper/calcados/m_medio_medio.png", "regiao": [44, 221, 41, 24], "animacao": "caminhada"},
	"cinema": {"nome": "Cinema", "icone": "res://assets/art/ui/novo_jogo_v2/icones/interrompe_trabalho.png", "animacao": "cinema"},
	"academia": {"nome": "Academia", "icone": "res://assets/art/ui/evolucao_v1/icones/energia.png", "animacao": "academia"},
	"passeio_pet": {"nome": "Passear com pet", "icone": "res://assets/art/ui/novo_jogo_v2/icones/passeio.png", "animacao": "passeio_pet"},
	"lanche": {"nome": "Café e lanche", "icone": "res://assets/art/moradias/v1/objetos/decoracao/caneca.png", "animacao": "lanche"},
	"terapia": {"nome": "Terapia online", "icone": "res://assets/art/ui/novo_jogo_v2/icones/comunicacao.png", "animacao": "terapia"},
	"pet": {"nome": "Cuidar do pet", "icone": "res://assets/art/ui/novo_jogo_v2/icones/carinho.png", "animacao": "carinho"},
	"alimentar": {"nome": "Alimentar", "icone": "res://assets/art/ui/novo_jogo_v2/icones/fome.png", "animacao": "comer"},
	"agua": {"nome": "Dar água", "icone": "res://assets/art/ui/novo_jogo_v2/icones/sede.png", "animacao": "beber"},
	"brincar": {"nome": "Brincar com pet", "icone": "res://assets/art/ui/novo_jogo_v2/icones/brincadeira.png", "animacao": "carinho"},
	"petisco": {"nome": "Dar petisco", "icone": "res://assets/art/ui/novo_jogo_v2/icones/osso.png", "animacao": "comer"},
}

## Efeitos apenas qualitativos das atividades que aguardam aprovação.
## Cada item: [texto, tipo]. tipo: beneficio, informacao ou negativo.
const PENDENTES := {
	"cinema": {"pet": false, "efeitos": [["Humor ↑", "beneficio"], ["Estresse ↓", "informacao"]],
		"descricao": "Consome tempo e tem custo financeiro. Melhora o humor e reduz o estresse."},
	"academia": {"pet": false, "efeitos": [["Humor ↑", "beneficio"], ["Estresse ↓", "informacao"], ["Energia ↓", "negativo"]],
		"descricao": "Consome tempo, energia e dinheiro. Melhora o humor e reduz o estresse."},
	"passeio_pet": {"pet": true, "efeitos": [["Humor ↑", "beneficio"], ["Estresse do pet ↓", "informacao"]],
		"descricao": "Consome tempo. Melhora o humor do personagem e reduz o estresse do pet."},
	"alimentar": {"pet": true, "efeitos": [["Fome do pet ↓", "beneficio"]],
		"descricao": "Reduz a fome. Usará alimentos da Mochila quando ela estiver disponível."},
	"agua": {"pet": true, "efeitos": [["Sede do pet ↓", "informacao"]],
		"descricao": "Reduz a sede do companheiro."},
	"brincar": {"pet": true, "efeitos": [["Estresse do pet ↓", "informacao"], ["Humor ↑", "beneficio"]],
		"descricao": "Reduz o estresse do companheiro e melhora o humor do personagem."},
	"petisco": {"pet": true, "efeitos": [["Bem-estar do pet ↑", "beneficio"]],
		"descricao": "Melhora o bem-estar do companheiro. Usará itens da Mochila quando ela estiver disponível."},
}
const ACOES_PET := ["alimentar", "agua", "brincar", "petisco", "passeio_pet", "pet"]


static func ids() -> Array[String]:
	var lista: Array[String] = []
	for id in ORDEM:
		if Consequencias.CUIDADOS.has(id) or PENDENTES.has(id):
			lista.append(str(id))
	# Qualquer cuidado existente acrescentado a Consequencias entra automaticamente.
	for id in Consequencias.CUIDADOS:
		if not lista.has(str(id)):
			lista.append(str(id))
	return lista


static func existe(id: String) -> bool:
	return Consequencias.CUIDADOS.has(id) or PENDENTES.has(id)


static func aprovada(id: String) -> bool:
	return Consequencias.CUIDADOS.has(id)


static func exige_pet(id: String) -> bool:
	return id == "pet" or bool(PENDENTES.get(id, {}).get("pet", false))


static func obter(s: GameState, id: String) -> Dictionary:
	if not existe(id):
		return {}
	var visual: Dictionary = VISUAL.get(id, {})
	var d := {
		"id": id,
		"nome": str(visual.get("nome", Consequencias.nome_cuidado(s, id))),
		"icone": str(visual.get("icone", "")),
		"regiao": visual.get("regiao", []),
		"animacao": str(visual.get("animacao", "")),
		"aprovada": aprovada(id),
		"exige_pet": exige_pet(id),
		"efeitos": [],
	}
	if aprovada(id):
		var regra: Dictionary = Consequencias.CUIDADOS[id]
		if id == "pet":
			d["nome"] = Consequencias.nome_cuidado(s, id)
		d["minutos"] = int(regra["minutos"])
		d["custo"] = Consequencias.custo_cuidado(s, id)
		var efeitos: Array = []
		for chave in ["humor", "estresse", "energia"]:
			var v := int(regra[chave])
			if v == 0:
				continue
			var bom := v < 0 if chave == "estresse" else v > 0
			var tipo := "negativo"
			if bom:
				tipo = "informacao" if chave == "estresse" else "beneficio"
			efeitos.append(["%s%d %s" % ["+" if v > 0 else "−", absi(v), chave], tipo])
		d["efeitos"] = efeitos
	else:
		d["efeitos"] = (PENDENTES[id]["efeitos"] as Array).duplicate(true)
		d["descricao"] = str(PENDENTES[id]["descricao"])
	return d


static func concluida(s: GameState, id: String) -> bool:
	if not aprovada(id):
		return false
	if int(s.saude.get("dia_acoes", 0)) != s.dia:
		return false
	var feitas: Array = s.saude.get("acoes_dia", [])
	return feitas.has(id)


## Estado do cartão: disponivel, indisponivel ou concluido. A seleção é visual.
static func situacao(s: GameState, id: String, bloqueio_externo := "") -> Dictionary:
	if not existe(id):
		return {"estado": "indisponivel", "motivo": "Ação inválida."}
	if exige_pet(id) and s.pet.is_empty():
		return {"estado": "indisponivel", "motivo": "Você ainda não tem um pet."}
	if not aprovada(id):
		if id == "agua" and str(s.pet.get("tipo", "")) == "peixe":
			return {"estado": "indisponivel", "motivo": "O peixe não tem indicador de sede."}
		if id in ["alimentar", "petisco"]:
			return {"estado": "indisponivel", "motivo": "Aguardando Mochila e aprovação do balanceamento."}
		return {"estado": "indisponivel", "motivo": "Aguardando aprovação do balanceamento."}
	if concluida(s, id):
		return {"estado": "concluido", "motivo": "Já feito hoje."}
	var motivo := Consequencias.motivo_bloqueio(s, id)
	if motivo.is_empty():
		motivo = bloqueio_externo
	if not motivo.is_empty():
		return {"estado": "indisponivel", "motivo": motivo}
	return {"estado": "disponivel", "motivo": ""}
