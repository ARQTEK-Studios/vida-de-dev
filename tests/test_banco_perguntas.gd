extends "res://tests/caso_de_teste.gd"


func test_banco_carrega() -> void:
	verdadeiro(BancoPerguntas.todas().size() >= 60, "pelo menos 60 perguntas")


func test_perguntas_bem_formadas() -> void:
	var ids := {}
	for p in BancoPerguntas.todas():
		verdadeiro(not ids.has(p["id"]), "id repetido " + str(p["id"]))
		ids[p["id"]] = true
		igual(p["opcoes"].size(), 4, p["id"])
		verdadeiro(BancoPerguntas.STACKS.has(p["stack"]), p["id"])
		verdadeiro(BancoPerguntas.NIVEIS.has(p["nivel"]), p["id"])
		verdadeiro(["conceito", "fluxo"].has(p["tipo"]), p["id"])
		verdadeiro(str(p["explicacao"]).length() > 0, p["id"])


func test_distratores_sem_gabarito_obvio() -> void:
	# Marcadores do banco antigo: piada, vida pessoal ou assunto fora do tema.
	# A sátira fica na explicação, não nas alternativas.
	var marcadores: Array[String] = [
		"café", "cafe", "restaurante", "salário", "salario",
		"almoço", "almoco", "whatsapp", "yeet", "pão de queijo",
		"férias", "ferias", "happy hour", "clique-aqui", "deep web",
		"só funciona", "so funciona", "propina", "sexta-feira",
		"na minha máquina", "vai almoçar", "pede demissão",
	]
	for p in BancoPerguntas.todas():
		var opcoes: Array = p["opcoes"]
		igual(opcoes.size(), 4, p["id"])
		var certas := {}
		for o in opcoes:
			var texto := str(o)
			verdadeiro(not certas.has(texto), "%s alternativa repetida: %s" % [p["id"], texto])
			certas[texto] = true
			var baixo := texto.to_lower()
			for m in marcadores:
				verdadeiro(not baixo.contains(m), "%s marcador de piada '%s' em '%s'" % [p["id"], m, texto])
		var certa := str(opcoes[0])
		var soma := 0
		for i in range(1, 4):
			soma += str(opcoes[i]).length()
		var media := float(soma) / 3.0
		verdadeiro(float(certa.length()) <= media * 2.0,
			"%s certa longa demais (%d) frente à média das outras (%.1f)" % [p["id"], certa.length(), media])


func test_todas_as_vagas_tem_perguntas_suficientes() -> void:
	var r := RandomNumberGenerator.new()
	for v in Catalogo.VAGAS:
		var n: int = ProcessoSeletivo.PERGUNTAS[v["nivel"]]
		igual(BancoPerguntas.sortear(BancoPerguntas.todas(), v["stack"], v["nivel"], n, r).size(), n, v["id"])
	for stack in ["front", "back", "mobile", "devops", "dados"]:
		for nivel in BancoPerguntas.NIVEIS:
			var n: int = ProcessoSeletivo.PERGUNTAS[nivel]
			igual(BancoPerguntas.sortear(BancoPerguntas.todas(), stack, nivel, n, r).size(), n, "%s %s" % [stack, nivel])
