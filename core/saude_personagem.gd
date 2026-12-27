extends RefCounted
## Leitura da saúde do personagem e das hard skills existentes. Não aplica efeitos.

static func indicador(valor: int) -> int:
	return clampi(valor, 0, 100)


static func resumo(s: GameState) -> Dictionary:
	var risco := Consequencias.risco_atual(s)
	var alertas: Array[String] = []
	var dias_avc := int(s.saude.get("dias_avc", 0))
	var dias_burnout := int(s.saude.get("dias_burnout", 0))
	if dias_avc > 0 or s.estresse >= Consequencias.ESTRESSE_AVC:
		alertas.append("Estresse crítico: risco de AVC (%d/%d dias)." % [dias_avc, Consequencias.DIAS_LIMITE_SAUDE])
	elif s.estresse >= Consequencias.ESTRESSE_ALERTA:
		alertas.append("Estresse elevado (%d%%)." % indicador(s.estresse))
	var burnout := (s.estresse >= Consequencias.ESTRESSE_BURNOUT and s.humor <= Consequencias.HUMOR_BURNOUT) or s.humor <= Consequencias.HUMOR_COLAPSO
	if dias_burnout > 0 or burnout:
		alertas.append("Risco de burnout (%d/%d dias)." % [dias_burnout, Consequencias.DIAS_LIMITE_SAUDE])
	var estado := "Sinais estáveis"
	if Consequencias.encerrado(s):
		estado = "Carreira encerrada"
	elif str(risco["nivel"]) == "critico":
		estado = "Risco crítico"
	elif str(risco["nivel"]) == "alerta":
		estado = "Sinal amarelo"
	return {
		"energia": indicador(s.energia),
		"humor": indicador(s.humor),
		"estresse": indicador(s.estresse),
		"estado": estado,
		"nivel": str(risco["nivel"]),
		"risco": str(risco["texto"]),
		"alertas": alertas,
	}


## Hard skills adquiridas: atributos técnicos da Evolução acima do valor inicial.
static func hard_skills(s: GameState) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if not Progressao.ativa(s):
		return lista
	for id in Progressao.HARD:
		var v := Progressao.valor(s, str(id))
		if v > Progressao.MIN_ATRIBUTO:
			lista.append({"id": str(id), "nome": str(Progressao.NOMES[id]), "valor": v, "maximo": Progressao.MAX_ATRIBUTO})
	return lista


## Stacks anteriores continuam existindo em outra escala (0 a 5).
static func stacks(s: GameState) -> Array[Dictionary]:
	var nomes := {"front": "Front-end", "back": "Back-end", "mobile": "Mobile", "devops": "DevOps", "dados": "Dados"}
	var lista: Array[Dictionary] = []
	for id in s.stacks:
		var v := int(s.stacks[id])
		if v > 0:
			lista.append({"id": str(id), "nome": str(nomes.get(id, id)), "valor": v})
	return lista
