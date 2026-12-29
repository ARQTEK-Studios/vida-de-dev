extends "res://tests/caso_de_teste.gd"
## Contrato entre o motor D20 e a apresentação D20 V1.

const Apoio := preload("res://tests/apoio_d20.gd")


func test_payload_vinte_faces_modificadores_extremos() -> void:
	for modificador in [-1000, -20, -4, 0, 4, 20, 1000]:
		for face in range(1, 21):
			var s := Apoio.partida()
			s.progressao["atributos"]["back"] = 1
			var a := Apoio.acao()
			a["dificuldade"] = 16
			a["modificadores"] = [{"nome": "Teste", "valor": modificador}]
			var p := MotorD20.previa(s, a, "direta")
			var r := MotorD20.executar(s, "extremo", a, "direta", s.trabalho, face)
			verdadeiro(bool(r["ok"]), str(r))
			if not r["ok"]:
				continue
			var payload := MotorD20.payload(r["tentativa"])
			var total: int = face + int(modificador)
			var esperado := "sucesso" if total >= 16 else "falha"
			if face == 1:
				esperado = "falha_critica"
			elif face == 20:
				esperado = "sucesso_critico"
			igual(str(payload["id"]), "extremo")
			igual(int(payload["face"]), face)
			igual(int(payload["modificador"]), modificador)
			igual(int(payload["cd"]), 16)
			igual(str(payload["outcome"]), esperado)
			verdadeiro(MotorD20.validar_payload(payload))
			var chance := int(p["probabilidade"])
			verdadeiro(chance >= 5 and chance <= 95)
			var alterado := payload.duplicate(true)
			alterado["outcome"] = "falha" if esperado != "falha" else "sucesso"
			verdadeiro(not MotorD20.validar_payload(alterado))


func test_exemplo_cd16_e_habilidade_100() -> void:
	var s := Apoio.partida()
	s.progressao["atributos"]["devops"] = 30
	var a := Apoio.acao()
	a["habilidade"] = "devops"
	a["dificuldade"] = 16
	a["modificadores"] = [{"nome": "Validação", "valor": 3}, {"nome": "Pressão", "valor": -2}]
	var p := MotorD20.previa(s, a, "direta")
	igual(int(p["bonus_tecnico"]) + int(p["bonus_contexto"]), 4)
	igual(int(p["probabilidade"]), 45)
	s.progressao["atributos"]["devops"] = 100
	igual(int(MotorD20.previa(s, a, "direta")["bonus_tecnico"]), 10)


func test_payload_invalido_e_motivos() -> void:
	verdadeiro(not MotorD20.validar_payload({}))
	var base := {"id": "x", "face": 14, "modificador": 4, "cd": 16, "outcome": "sucesso"}
	verdadeiro(MotorD20.validar_payload(base))
	for par in [["face", 0], ["face", 21], ["face", 2.5], ["face", "14"], ["id", ""], ["outcome", "critico_sucesso"], ["cd", null]]:
		var p := base.duplicate(true)
		p[par[0]] = par[1]
		verdadeiro(not MotorD20.validar_payload(p), str(par))
	igual(MotorD20.motivo_resultado({"id": "x", "face": 1, "modificador": 100, "cd": 11, "outcome": "falha_critica"}), MotorD20.texto("motivo_natural_1"))
	igual(MotorD20.motivo_resultado({"id": "x", "face": 20, "modificador": -100, "cd": 11, "outcome": "sucesso_critico"}), MotorD20.texto("motivo_natural_20"))


func test_bugs_do_sprint_continuam_apos_sucesso() -> void:
	Apoio.flag(true)
	var s := Apoio.partida()
	var sprint: Dictionary = s.trabalho["sprint"]
	var inicial := PilotoD20.montar(s, s.emprego, s.trabalho)
	igual(str(MotorD20.qualidade(inicial["vinculos"], inicial["contexto_visual"])["texto"]), "")
	for i in 2:
		(sprint["tarefas"] as Array).append({"id": 900 + i, "tipo": "bug", "titulo": "Bug de teste", "etapa": "a_fazer", "pontos": 1, "bugs": 0})
	(sprint["tarefas"] as Array).append({"id": 902, "tipo": "bug", "titulo": "Bug corrigido", "etapa": "concluida", "pontos": 1, "bugs": 0})
	var antes := sprint.duplicate(true)
	var id := PilotoD20.id_tentativa(s.trabalho, s.dia)
	var r := PilotoD20.executar(s, s.emprego, s.trabalho, id, "direta", 20)
	verdadeiro(bool(r["ok"]), str(r))
	igual(s.trabalho["sprint"], antes)
	var a := PilotoD20.montar(s, s.emprego, s.trabalho)
	var t := MotorD20.tentativa(s, id)
	verdadeiro(not t.has("contexto_visual"))
	var estado := JSON.stringify(s.to_dict())
	var q := MotorD20.qualidade(t["vinculos"], a["contexto_visual"], t)
	igual(str(q["tipo"]), "bugs_sprint")
	igual(str(q["texto"]), "2 cards de bug abertos no sprint")
	igual(str(q["mensagem"]), MotorD20.texto("mensagem_bugs_sprint"))
	igual(q["pipeline"], [])
	igual(JSON.stringify(s.to_dict()), estado)

	var outro: Dictionary = (t["vinculos"] as Dictionary).duplicate(true)
	outro["contrato_id"] = "outro-contrato"
	igual(str(MotorD20.qualidade(outro, a["contexto_visual"], t)["texto"]), "")
	outro = (t["vinculos"] as Dictionary).duplicate(true)
	outro["sprint_id"] = "999"
	igual(str(MotorD20.qualidade(outro, a["contexto_visual"], t)["texto"]), "")
	igual(MotorD20.nome_empresa(s, t["vinculos"]), "Firma do Café")
	igual(GameState.SCHEMA_VERSION, 17)
	Apoio.flag(false)


func test_qualidade_de_release_somente_com_dados_do_dominio() -> void:
	# Dados fictícios apenas neste teste; o jogo não tem fluxo de release no lote 2.
	var s := Apoio.partida()
	var a := Apoio.acao()
	var t: Dictionary = MotorD20.executar(s, "release", a, "direta", s.trabalho, 20)["tentativa"]
	var v: Dictionary = t["vinculos"]
	var bugs := [
		{"release_id": "r1", "aberto": true, "producao": true},
		{"release_id": "r1", "aberto": true, "producao": true},
		{"release_id": "r1", "aberto": false, "producao": true},
		{"release_id": "r2", "aberto": true, "producao": true},
	]
	var release := {"id": "r1", "status": "publicada", "bugs": bugs, "pipeline": [{"nome": "Build", "estado": "concluido"}]}
	var contexto := {"vinculos": v.duplicate(true), "release": release}
	var antes := JSON.stringify([s.to_dict(), contexto])
	var q := MotorD20.qualidade(v, contexto, t)
	igual(str(q["tipo"]), "publicada_com_bugs")
	igual(str(q["texto"]), "2 bugs em produção")
	igual(str(q["mensagem"]), "Pipeline verde. Clientes... veremos.")
	igual(JSON.stringify([s.to_dict(), contexto]), antes)

	release["status"] = "rollback"
	igual(str(MotorD20.qualidade(v, contexto, t)["mensagem"]), "Rollback iniciado. A retrospectiva ganhou pauta.")
	release["status"] = "falha_publicacao"
	igual(str(MotorD20.qualidade(v, contexto, t)["tipo"]), "falha_publicacao")
	release["status"] = "pendente"
	igual(str(MotorD20.qualidade(v, contexto, t)["tipo"]), "bugs_release")
	release["id"] = "outra"
	igual(str(MotorD20.qualidade(v, contexto, t)["texto"]), "")


func test_assets_e_importacao() -> void:
	var dir := "res://assets/art/ui/d20_v1/"
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "manifest.json"))
	var arquivos: Array[String] = [str(m["roll"]["file"]), "plataforma.png"]
	for face in range(1, 21):
		arquivos.append(str(m["settle"]["pattern"]) % face)
		arquivos.append(str(m["face"]["pattern"]) % face)
	for k: String in m["fx"]["keys"]:
		arquivos.append(str(m["fx"]["pattern"]) % k)
	for k in ["alerta", "canary", "check", "dado", "urgente", "validar"]:
		arquivos.append("icone_%s.png" % k)
	igual(arquivos.size(), 52)
	for arquivo in arquivos:
		var caminho := dir + arquivo
		verdadeiro(ResourceLoader.exists(caminho), caminho)
		var cfg := ConfigFile.new()
		igual(cfg.load(caminho + ".import"), OK, caminho)
		igual(int(cfg.get_value("params", "compress/mode", -1)), 0, caminho)
		igual(cfg.get_value("params", "mipmaps/generate", true), false, caminho)
		igual(cfg.get_value("params", "process/fix_alpha_border", true), false, caminho)
