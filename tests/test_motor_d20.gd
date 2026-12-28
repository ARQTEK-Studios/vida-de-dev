extends "res://tests/caso_de_teste.gd"
## Motor D20 (ADR 0029): as 20 faces, limites, persistência e isolamento.

const Apoio := preload("res://tests/apoio_d20.gd")


func _habilidade(s: GameState, valor: int) -> void:
	for h in Progressao.HARD:
		s.progressao["atributos"][h] = valor


func test_vinte_faces_e_probabilidade_exata() -> void:
	var s := Apoio.partida()
	for habilidade in [1, 9, 10, 30, 55, 99, 100]:
		_habilidade(s, habilidade)
		for dificuldade in [-100, 0, 1, 2, 8, 11, 12, 16, 20, 21, 30, 1000]:
			var a := Apoio.acao()
			a["dificuldade"] = dificuldade
			var p := MotorD20.previa(s, a)
			verdadeiro(p["ok"])
			var sucessos := 0
			for face in range(1, 21):
				var r := MotorD20.calcular(p, face)
				var total := face + floori(float(habilidade) / 10.0)
				var esperado := "sucesso" if total >= dificuldade else "falha"
				if face == 1:
					esperado = "falha_critica"
				elif face == 20:
					esperado = "sucesso_critico"
				igual(int(r["dado"]), face)
				igual(int(r["total"]), total)
				igual(int(r["margem"]), total - dificuldade)
				igual(str(r["resultado"]), esperado, "habilidade %d, dificuldade %d, face %d" % [habilidade, dificuldade, face])
				if esperado in ["sucesso", "sucesso_critico"]:
					sucessos += 1
			igual(int(p["faces_sucesso"]), sucessos)
			igual(int(p["probabilidade"]), sucessos * 5)


func test_criticos_e_dificuldades_extremas() -> void:
	var s := Apoio.partida()
	_habilidade(s, 100)
	var a := Apoio.acao()
	a["dificuldade"] = -1000
	igual(int(MotorD20.previa(s, a)["probabilidade"]), 95)
	igual(str(MotorD20.registrar(s, "baixo", a, "", 1)["tentativa"]["resultado"]), "falha_critica")
	a["dificuldade"] = 1000
	igual(int(MotorD20.previa(s, a)["probabilidade"]), 5)
	igual(str(MotorD20.registrar(s, "alto", a, "", 20)["tentativa"]["resultado"]), "sucesso_critico")
	igual(str(MotorD20.registrar(s, "alto2", a, "", 19)["tentativa"]["resultado"]), "falha")
	_habilidade(s, 20)
	a["dificuldade"] = 12
	# 10 + 2 = 12: igual à dificuldade é sucesso.
	igual(str(MotorD20.registrar(s, "igual", a, "", 10)["tentativa"]["resultado"]), "sucesso")
	igual(str(MotorD20.registrar(s, "abaixo", a, "", 9)["tentativa"]["resultado"]), "falha")
	igual(MotorD20.calcular(MotorD20.previa(s, a), 0), {})
	igual(MotorD20.calcular(MotorD20.previa(s, a), 21), {})
	verdadeiro(not MotorD20.registrar(s, "invalido", a, "", 21)["ok"])


func test_limites_das_habilidades_e_dos_medidores() -> void:
	var s := Apoio.partida()
	var a := Apoio.acao()
	for h in Progressao.HARD:
		a["habilidade"] = h
		for par in [[0, 0], [1, 0], [9, 0], [10, 1], [19, 1], [20, 2], [99, 9], [100, 10], [101, 10]]:
			_habilidade(s, 1)
			s.progressao["atributos"][h] = int(par[0])
			igual(int(MotorD20.previa(s, a)["bonus_tecnico"]), int(par[1]), "%s = %d" % [h, int(par[0])])
	for energia in [0, 1, 29, 30, 31, 100]:
		for estresse in [0, 79, 80, 81, 100]:
			s.energia = energia
			s.estresse = estresse
			var esperado := (-2 if energia < 30 else 0) + (-2 if estresse >= 80 else 0)
			igual(int(MotorD20.previa(s, a)["bonus_contexto"]), esperado, "energia %d, estresse %d" % [energia, estresse])


func test_somente_habilidades_tecnicas_da_evolucao() -> void:
	var s := Apoio.partida()
	var a := Apoio.acao()
	for h in ["carisma", "humor", "energia", "mobile", "dados", "level", "senioridade", ""]:
		a["habilidade"] = h
		verdadeiro(not MotorD20.previa(s, a)["ok"], h)
	a["habilidade"] = "back"
	_habilidade(s, 15)
	var antes := MotorD20.previa(s, a)
	s.progressao["level"] = 90
	s.emprego["nivel"] = "senior"
	for k in s.stacks:
		s.stacks[k] = 5
	igual(MotorD20.previa(s, a), antes)


func test_modificadores_acumulados_e_estrategias() -> void:
	var s := Apoio.partida()
	_habilidade(s, 30)
	s.energia = 29
	s.estresse = 80
	var a := Apoio.acao()
	a["modificadores"] = [{"nome": "Ajuda", "valor": 3}, {"nome": "Pressa", "valor": -1}]
	a["condicoes"] = [
		{"id": "a", "nome": "Ativa", "valor": 1, "ativa": true},
		{"id": "b", "nome": "Inativa", "valor": 10, "ativa": false},
		{"id": "c", "nome": "Ruim", "valor": -3, "ativa": true},
	]
	var p := MotorD20.previa(s, a, "planejada")
	igual(int(p["bonus_tecnico"]), 3)
	igual(int(p["bonus_contexto"]), -2 - 2 + 3 - 1 + 1 - 3 + 2)
	igual(int(p["tempo"]), 45)
	igual(int(MotorD20.previa(s, a, "rapida")["bonus_contexto"]), int(p["bonus_contexto"]) - 4)
	igual(int(MotorD20.previa(s, a, "rapida")["tempo"]), 15)
	igual(int(MotorD20.previa(s, a, "direta")["tempo"]), 30)
	verdadeiro(not MotorD20.previa(s, a, "inexistente")["ok"])
	a["estrategias"]["direta"]["dificuldade"] = 18
	igual(int(MotorD20.previa(s, a, "direta")["dificuldade"]), 18)
	for face in range(1, 21):
		igual(int(MotorD20.calcular(p, face)["total"]), face + 1)


func test_consequencias_variam_pela_margem() -> void:
	var s := Apoio.partida()
	_habilidade(s, 1)
	var a := Apoio.acao()
	a["dificuldade"] = 11
	var esperado := [0, 5, 5, 5, 5, 5, 5, 5, 5, 5, 20, 20, 20, 20, 20, 30, 30, 30, 30, 40]
	for face in range(1, 21):
		var t: Dictionary = MotorD20.registrar(s, "f%d" % face, a, "", face)["tentativa"]
		igual(int(t["consequencia"]["xp"]), int(esperado[face - 1]), "face %d" % face)
		verdadeiro(not str(t["mensagem"]).is_empty())
	igual(int(MotorD20.tentativa(s, "f5")["consequencia"]["confianca"]), -1)
	igual(int(MotorD20.tentativa(s, "f6")["consequencia"]["confianca"]), 0)


func test_determinismo_e_distribuicao() -> void:
	var contagem := {}
	for face in range(1, 21):
		contagem[face] = 0
	for i in 2000:
		var id := "tentativa-%d" % i
		var d := MotorD20.sortear(42, id)
		igual(MotorD20.sortear(42, id), d)
		verdadeiro(d >= 1 and d <= 20)
		contagem[d] = int(contagem[d]) + 1
	for face in contagem:
		verdadeiro(int(contagem[face]) > 40, "face %d apareceu %d vezes" % [face, int(contagem[face])])
	var a := Apoio.partida()
	var b := Apoio.partida()
	var ra := MotorD20.executar(a, "x", Apoio.acao(), "direta", a.trabalho)
	var rb := MotorD20.executar(b, "x", Apoio.acao(), "direta", b.trabalho)
	igual(ra["tentativa"], rb["tentativa"])
	igual(int(ra["tentativa"]["dado"]), MotorD20.sortear(42, "x"))
	igual(a.semente, 42)


func test_persistencia_e_idempotencia() -> void:
	var s := Apoio.partida()
	var a := Apoio.acao()
	var xp := int(s.progressao["xp"])
	var minuto := s.minuto
	var r := MotorD20.executar(s, "unica", a, "direta", s.trabalho, 20)
	verdadeiro(r["ok"])
	igual(int(s.progressao["xp"]), xp + 40)
	igual(s.minuto, minuto + 30)
	var salvo := Apoio.carregar(s)
	igual(salvo.d20, s.d20)
	igual(salvo.d20["tentativas"]["unica"]["vinculos"], a["vinculos"])
	var antes := JSON.stringify(salvo.to_dict())
	for estrategia in ["direta", "planejada", "rapida"]:
		var repetida := MotorD20.executar(salvo, "unica", a, estrategia, salvo.trabalho, 1)
		verdadeiro(repetida["ok"])
		verdadeiro(repetida["repetida"])
		igual(int(repetida["tentativa"]["dado"]), 20)
		igual(str(repetida["tentativa"]["estrategia"]), "direta")
	verdadeiro(MotorD20.aplicar(salvo, "unica", salvo.trabalho)["repetida"])
	igual(JSON.stringify(salvo.to_dict()), antes)


func test_tentativa_registrada_aplica_uma_vez_apos_carregar() -> void:
	var s := Apoio.partida()
	var a := Apoio.acao()
	MotorD20.registrar(s, "pendente", a, "", 12)
	var salvo := Apoio.carregar(s)
	var xp := int(salvo.progressao["xp"])
	verdadeiro(not bool(MotorD20.tentativa(salvo, "pendente")["aplicada"]))
	# Mudar a configuração depois não altera a tentativa já registrada.
	a["consequencias"]["sucesso"]["xp"] = 999
	var r := MotorD20.executar(salvo, "pendente", a, "rapida", salvo.trabalho, 1)
	igual(int(r["tentativa"]["dado"]), 12)
	igual(int(salvo.progressao["xp"]), xp + int(MotorD20.tentativa(s, "pendente")["consequencia"]["xp"]))
	var depois := int(salvo.progressao["xp"])
	MotorD20.aplicar(salvo, "pendente", salvo.trabalho)
	igual(int(salvo.progressao["xp"]), depois)


func test_migracao_do_schema_16() -> void:
	var s := Apoio.partida()
	var d := s.to_dict()
	d["schema_version"] = 16
	d.erase("d20")
	var m := GameState.migrar(d)
	igual(int(m["schema_version"]), 17)
	igual(m["d20"], {})
	var salvo := GameState.from_dict(d)
	igual(salvo.d20, {})
	igual(salvo.saldo, s.saldo)
	igual(salvo.progressao, s.progressao)
	igual(salvo.trabalho, s.trabalho)


func test_isolamento_entre_operacoes_e_contratos() -> void:
	var s := Apoio.partida()
	var a := Apoio.acao()
	var b := Apoio.acao()
	b["vinculos"] = {"empresa_id": "outra", "contrato_id": "c2", "sprint_id": "3", "release_id": ""}
	var trabalho_b := {"vinculo": "c2", "confianca": 50}
	var id_a := MotorD20.novo_id(s)
	var id_b := MotorD20.novo_id(s)
	verdadeiro(id_a != id_b)
	var confianca_a := int(s.trabalho["confianca"])
	MotorD20.executar(s, id_a, a, "", s.trabalho, 20)
	var registro_a := MotorD20.tentativa(s, id_a)
	igual(int(s.trabalho["confianca"]), confianca_a + 3)
	igual(int(trabalho_b["confianca"]), 50)

	MotorD20.registrar(s, id_b, b, "", 1)
	var antes := JSON.stringify(s.to_dict())
	var errado := MotorD20.aplicar(s, id_b, s.trabalho)
	verdadeiro(not errado["ok"])
	igual(str(errado["motivo"]), "contrato_ausente")
	igual(JSON.stringify(s.to_dict()), antes)
	verdadeiro(MotorD20.aplicar(s, id_b, trabalho_b)["ok"])
	igual(int(trabalho_b["confianca"]), 48)
	igual(int(s.trabalho["confianca"]), confianca_a + 3)
	igual(MotorD20.tentativa(s, id_a), registro_a)

	# O motor também funciona sem nenhum emprego.
	var livre := Apoio.partida()
	livre.emprego = {}
	livre.trabalho = {}
	var c := Apoio.acao()
	c.erase("vinculos")
	for r in c["consequencias"]:
		c["consequencias"][r]["confianca"] = 0
		for f: Dictionary in c["consequencias"][r].get("por_margem", []):
			f.erase("confianca")
	verdadeiro(MotorD20.executar(livre, "livre", c, "", {}, 20)["ok"])


func test_d20_nao_corrige_respostas_nem_bugs() -> void:
	var s := Apoio.partida()
	for tipo in ["teste", "entrevista", "desafio", "bug", ""]:
		var a := Apoio.acao()
		a["tipo"] = tipo
		verdadeiro(not MotorD20.executar(s, "x", a, "", s.trabalho, 20)["ok"], tipo)
	for campo in ["resposta_incorreta", "bug_conhecido"]:
		var a := Apoio.acao()
		a[campo] = true
		verdadeiro(not MotorD20.executar(s, "x", a, "", s.trabalho, 20)["ok"], campo)
	var b := Apoio.acao()
	b["consequencias"]["sucesso_critico"]["remover_bug"] = 1
	verdadeiro(not MotorD20.executar(s, "x", b, "", s.trabalho, 20)["ok"])
	igual(s.d20, {})
	var sprint: Dictionary = s.trabalho["sprint"].duplicate(true)
	var candidaturas := s.candidaturas.duplicate(true)
	MotorD20.executar(s, "ok", Apoio.acao(), "", s.trabalho, 20)
	igual(s.trabalho["sprint"], sprint)
	igual(s.candidaturas, candidaturas)


func test_efeitos_respeitam_limites_dos_medidores() -> void:
	var s := Apoio.partida()
	s.energia = 1
	s.estresse = 99
	s.humor = 1
	s.trabalho["confianca"] = 1
	var a := Apoio.acao()
	a["tempo"] = 0
	var r := MotorD20.executar(s, "limite", a, "", s.trabalho, 1)
	var e: Dictionary = r["tentativa"]["efeitos"]
	igual(s.energia, 0)
	igual(s.estresse, 100)
	igual(s.humor, 0)
	igual(int(s.trabalho["confianca"]), 0)
	igual(int(e["energia"]), -1)
	igual(int(e["estresse"]), 1)


func test_piloto_desligado_por_padrao() -> void:
	var s := Apoio.partida()
	var bruto: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MotorD20.CAMINHO))
	igual(bruto["feature_flags"]["piloto_d20"], false)
	igual((bruto["acoes"] as Dictionary).keys(), ["prototipo_melhoria"])
	verdadeiro(not PilotoD20.habilitado())
	var antes := JSON.stringify(s.to_dict())
	var r := PilotoD20.executar(s, s.emprego, s.trabalho, PilotoD20.id_tentativa(s.trabalho, s.dia))
	igual(str(r["motivo"]), "desligado")
	verdadeiro(not MotorD20.registrar(s, "direto", MotorD20.acao("prototipo_melhoria"))["ok"])
	igual(JSON.stringify(s.to_dict()), antes)


func test_piloto_uma_vez_por_contrato_e_dia() -> void:
	Apoio.flag(true)
	var s := Apoio.partida()
	igual(str(s.trabalho["jornada"]["fase"]), "quadro")
	var id := PilotoD20.id_tentativa(s.trabalho, s.dia)
	var r := PilotoD20.executar(s, s.emprego, s.trabalho, id, "planejada", 15)
	verdadeiro(r["ok"], str(r))
	if r["ok"]:
		igual(r["tentativa"]["vinculos"], {"empresa_id": "firma", "contrato_id": "c1", "sprint_id": str(int(s.trabalho["sprint_numero"])), "release_id": ""})
	var salvo := Apoio.carregar(s)
	var antes := JSON.stringify(salvo.to_dict())
	verdadeiro(PilotoD20.executar(salvo, salvo.emprego, salvo.trabalho, id, "rapida")["repetida"])
	igual(JSON.stringify(salvo.to_dict()), antes)
	salvo.dia += 1
	verdadeiro(PilotoD20.id_tentativa(salvo.trabalho, salvo.dia) != id)
	verdadeiro(PilotoD20.id_tentativa({"vinculo": "c2"}, s.dia) != id)
	igual(str(PilotoD20.executar(salvo, salvo.emprego, salvo.trabalho, id)["repetida"]), "true")
	igual(str(PilotoD20.executar(s, s.emprego, s.trabalho, "outro")["motivo"]), "contrato_mudou")
	Apoio.flag(false)


func test_piloto_habilidades_e_bloqueios() -> void:
	Apoio.flag(true)
	var mapa := {"front": "front", "back": "back", "devops": "devops", "ia": "ia", "qa": "qa", "mobile": "front", "dados": "ia"}
	for area in mapa:
		var p := Apoio.partida(str(area))
		igual(str(PilotoD20.montar(p, p.emprego, p.trabalho)["habilidade"]), str(mapa[area]), str(area))
	var s := Apoio.partida()
	var a := PilotoD20.montar(s, s.emprego, s.trabalho)
	igual(PilotoD20.bloqueio(s, s.emprego, s.trabalho, a, "direta"), "")
	s.trabalho["manual"] = true
	s.trabalho["jornada"]["interrupcao"] = true
	igual(int(MotorD20.previa(s, PilotoD20.montar(s, s.emprego, s.trabalho))["bonus_contexto"]), 0)
	s.minuto = int(Trabalho.horario(s)["fim"]) - 20
	igual(PilotoD20.bloqueio(s, s.emprego, s.trabalho, a, "direta"), "sem_tempo")
	igual(PilotoD20.bloqueio(s, s.emprego, s.trabalho, a, "rapida"), "")
	s.minuto = 660
	s.energia = 9
	igual(PilotoD20.bloqueio(s, s.emprego, s.trabalho, a, "direta"), "sem_energia")
	s.energia = 100
	s.trabalho["jornada"]["agenda_daily"] = {"hora": 670, "proxima": 670, "limite": 700, "status": "agendada", "alerta": false}
	igual(PilotoD20.bloqueio(s, s.emprego, s.trabalho, a, "direta"), "sem_tempo")
	igual(PilotoD20.bloqueio(s, s.emprego, s.trabalho, a, "rapida"), "sem_tempo")
	s.trabalho["jornada"]["agenda_daily"]["status"] = "concluida"
	s.trabalho["jornada"]["fase"] = "desafio"
	igual(PilotoD20.bloqueio(s, s.emprego, s.trabalho, a, "direta"), "sem_expediente")
	Apoio.flag(false)
