extends "res://tests/caso_de_teste.gd"
## ADR 0036: desempenho profissional por contrato (sublote 6A).

const D20 := preload("res://tests/apoio_d20.gd")
const A := preload("res://tests/apoio_entregas.gd")
const T := preload("res://tests/apoio_eventos.gd")

var _originais: Dictionary = {}


func _flags(ligar := true, extra := false) -> void:
	var f: Dictionary = MotorD20.dados()["feature_flags"]
	if _originais.is_empty():
		_originais = f.duplicate()
	f["desempenho_v1"] = ligar
	f["jornada_flexivel_v2"] = extra
	f["eventos_v1"] = false
	f["entregas_v1"] = false
	f["rpg_social_v1"] = false
	f["negociacao_salarial_v1"] = false
	f["empresas_v1"] = false


func _fim() -> void:
	MotorD20.dados()["feature_flags"] = _originais.duplicate()


func _partida(extra := false) -> GameState:
	_flags(true, extra)
	var s := D20.partida()
	s.emprego["salario"] = 500000
	return s


func _comp(s: GameState, id: String, cargo := "") -> int:
	for c: Dictionary in Desempenho.avaliar(s, cargo)["componentes"]:
		if str(c["id"]) == id:
			return int(c["valor"])
	return -1


func _proxima(s: GameState) -> int:
	var tarefas: Array = s.trabalho["sprint"]["tarefas"]
	for i in tarefas.size():
		var c: Dictionary = tarefas[i]
		if str(c["etapa"]) != "concluida" and not QuadroSprint.eh_deploy(c):
			return i
	return -1


func _tarefa(s: GameState, resposta := "correta") -> void:
	s.energia = 100
	s.estresse = 10
	Trabalho.atualizar(s)
	var pendente := EventosDinamicos.decisao_obrigatoria(s)
	if not pendente.is_empty():
		for o: Dictionary in EventosDinamicos.opcoes(s, pendente):
			if bool(o["disponivel"]) and bool(T.fazer(s, pendente, str(o["id"]), 20)["ok"]):
				break
	var id := _proxima(s)
	verdadeiro(not Trabalho.agir(s, "tarefa", id).is_empty(), "abre tarefa")
	var j: Dictionary = s.trabalho["jornada"]
	var guarda := 0
	while j.has("desafio") and guarda < 4:
		guarda += 1
		var d: Dictionary = j["desafio"]
		var v := int(d["correta"])
		if resposta == "parcial":
			v = int(d["parcial"])
		elif resposta == "errada":
			for k in (d["opcoes"] as Array).size():
				if k != int(d["correta"]) and k != int(d.get("parcial", -1)):
					v = k
					break
		Trabalho.agir(s, "responder", v)
	if str(j["fase"]) == "interrupcao":
		Trabalho.agir(s, "interrupcao", 0)


func _fechar_sprint(s: GameState) -> void:
	var fim := int(s.trabalho["sprint"]["fim_dia"])
	while s.dia < fim:
		s.minuto = int(Trabalho.horario(s)["fim"])
		Trabalho.fechar_antes_de_dormir(s)
		s.dia += 1
		s.minuto = 540
		Trabalho.preparar(s)
	s.minuto = int(Trabalho.horario(s)["fim"])
	Trabalho.fechar_antes_de_dormir(s)


func test_flag_desligada_por_padrao() -> void:
	var f: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MotorD20.CAMINHO))["feature_flags"]
	igual(bool(f["desempenho_v1"]), false)
	_flags(false)
	var s := D20.partida()
	_tarefa(s)
	_fechar_sprint(s)
	verdadeiro(not s.emprego.has("desempenho"), "sem flag não grava")
	Banco.encerrar_emprego(s)
	verdadeiro(not s.candidaturas[0].has("desempenho_final"))
	_fim()


func test_pesos_e_formula() -> void:
	var s := _partida()
	var pesos: Dictionary = Desempenho.dados()["pesos"]
	igual(pesos, {"qualidade": 25, "habilidades": 20, "confianca": 20, "sprints": 15, "equipe": 10, "tempo": 10})
	_tarefa(s)
	var a := Desempenho.avaliar(s)
	verdadeiro(bool(a["disponivel"]))
	igual((a["componentes"] as Array).size(), 6)
	var soma := 0
	for c: Dictionary in a["componentes"]:
		verdadeiro(int(c["valor"]) >= 0 and int(c["valor"]) <= 100, str(c["id"]))
		soma += int(c["valor"]) * int(c["peso"])
	igual(int(a["valor"]), roundi(soma / 100.0))
	igual(int(a["salario"]), 500000)
	igual(int(a["dias"]), 7)
	igual(str(a["cargo_id"]), "pleno")
	igual(str(a["cargo_pretendido"]), "pleno")
	_fim()


func test_entregas_bugs_e_retrabalho() -> void:
	var bom := _partida()
	_tarefa(bom, "correta")
	var ruim := _partida()
	_tarefa(ruim, "errada")
	var meio := _partida()
	_tarefa(meio, "parcial")
	verdadeiro(_comp(bom, "qualidade") > _comp(meio, "qualidade"), "parcial rende menos")
	verdadeiro(_comp(meio, "qualidade") > _comp(ruim, "qualidade"), "erro rende menos")
	var sp: Dictionary = Desempenho.estado(ruim)["sprints"]["1"]
	igual(int(sp["bugs"]), QuadroSprint.BUGS_ERRADA)
	igual(int(Desempenho.estado(bom)["sprints"]["1"]["entregas"]), 1)
	_fim()


func test_cargo_pretendido_usa_evolucao() -> void:
	var s := _partida()
	var atual := Desempenho.avaliar(s)
	var alvo := Desempenho.avaliar(s, "senior")
	igual(str(alvo["cargo_pretendido"]), "senior")
	var esperado := Carreira.avaliar(s, {"nivel": "senior", "stack": "back", "empresa_id": "firma", "empresa": "Firma do Café"})
	igual(_comp(s, "habilidades", "senior"), int(esperado["compatibilidade"]))
	verdadeiro(_comp(s, "habilidades", "senior") <= _comp(s, "habilidades"))
	igual(_comp(s, "confianca", "senior"), int(atual["componentes"][2]["valor"]))
	var antes := _comp(s, "habilidades", "senior")
	for h in Progressao.HARD:
		s.progressao["atributos"][h] = 100
	verdadeiro(_comp(s, "habilidades", "senior") > antes)
	igual(_comp(s, "habilidades", "senior"), 100)
	verdadeiro(not bool(Desempenho.avaliar(s, "inexistente")["disponivel"]))
	verdadeiro(not bool(Desempenho.avaliar(GameState.new())["disponivel"]))
	_fim()


func test_confianca_e_tempo_de_empresa() -> void:
	var s := _partida()
	s.trabalho["confianca"] = 80
	igual(_comp(s, "confianca"), 80)
	s.emprego["inicio_dia"] = s.dia - 90
	igual(_comp(s, "tempo"), 50)
	s.emprego["inicio_dia"] = s.dia - 400
	igual(_comp(s, "tempo"), 100)
	_fim()


func test_sprints_e_prazos() -> void:
	var s := _partida()
	igual(_comp(s, "sprints"), 50, "sem histórico é neutro")
	for i in (s.trabalho["sprint"]["tarefas"] as Array).size():
		var c: Dictionary = s.trabalho["sprint"]["tarefas"][i]
		var r := QuadroSprint.aplicar_resultado(s, i, "correta")
		Desempenho.registrar_tentativa(s, c, "correta", r)
		Desempenho.registrar_tentativa(s, c, "correta", r)
	var sp: Dictionary = Desempenho.estado(s)["sprints"]["1"]
	igual(int(sp["entregas"]), (s.trabalho["sprint"]["tarefas"] as Array).size(), "idempotente")
	_fechar_sprint(s)
	verdadeiro(bool(sp["fechada"]) and bool(sp["cumprida"]))
	igual(_comp(s, "sprints"), 100)
	var perdida := _partida()
	_fechar_sprint(perdida)
	igual(_comp(perdida, "sprints"), 0)
	var atrasada := _partida()
	for f: Dictionary in atrasada.trabalho["sprint"]["features"]:
		f["prazo_dia"] = atrasada.dia - 1
	for i in (atrasada.trabalho["sprint"]["tarefas"] as Array).size():
		var c: Dictionary = atrasada.trabalho["sprint"]["tarefas"][i]
		Desempenho.registrar_tentativa(atrasada, c, "correta", QuadroSprint.aplicar_resultado(atrasada, i, "correta"))
	_fechar_sprint(atrasada)
	igual(_comp(atrasada, "sprints"), 60, "meta cumprida fora do prazo")
	_fim()


func test_reunioes_e_colegas() -> void:
	var s := _partida()
	var d := Desempenho.estado(s)
	igual(str(d["dailies"][str(s.dia)]["status"]), "concluida")
	_tarefa(s)
	_tarefa(s)
	igual((d["colegas"] as Array).size(), 1, "ajuda ao colega registrada")
	igual(_comp(s, "equipe"), 100)
	var falta := _partida()
	A.proximo_dia(falta)
	falta.dia += 1
	falta.minuto = 540
	Trabalho.preparar(falta)
	Trabalho.agir(falta, "iniciar")
	Trabalho.agir(falta, "esperar_daily")
	Trabalho.agir(falta, "recusar_daily")
	falta.minuto = int(Trabalho.horario(falta)["fim"])
	Trabalho.fechar_antes_de_dormir(falta)
	igual(str(Desempenho.estado(falta)["dailies"][str(falta.dia)]["status"]), "recusada")
	verdadeiro(_comp(falta, "equipe") < 100)
	_fim()


func test_producao_decisoes_e_colaboracao() -> void:
	_flags(true)
	var s := T.incidente()
	var antes := _comp(s, "qualidade")
	var inc := T.criar(s, "incidente")
	verdadeiro(not inc.is_empty())
	verdadeiro(_comp(s, "qualidade") < antes, "incidente reduz qualidade")
	var q := _partida()
	A.flag(true)
	T.flag(true)
	Trabalho.preparar(q)
	var ev := T.criar(q, "ambiente")
	if ev.is_empty():
		for c: Dictionary in EventosDinamicos.candidatos(q):
			ev = T.criar(q, str(c["tipo"]))
			if not ev.is_empty():
				break
	verdadeiro(not ev.is_empty(), "evento criado")
	var opcoes := EventosDinamicos.opcoes(q, ev)
	var escolhida := ""
	for o: Dictionary in opcoes:
		if bool(o["disponivel"]):
			escolhida = str(o["id"])
			break
	verdadeiro(bool(T.fazer(q, ev, escolhida, 20)["ok"]), "decisão registrada")
	var detalhe := str(Desempenho.avaliar(q)["componentes"][0]["detalhe"])
	verdadeiro(detalhe.contains("1 decisões"), detalhe)
	var colab := _partida()
	A.flag(true)
	T.flag(true)
	Trabalho.preparar(colab)
	A.proximo_dia(colab)
	var equipe := str(Desempenho.avaliar(colab)["componentes"][4]["detalhe"])
	verdadeiro(equipe.contains("1 colaborações"), equipe)
	_fim()


func test_indicador_so_observa() -> void:
	_flags(false)
	var sem := D20.partida()
	_tarefa(sem, "parcial")
	_tarefa(sem)
	_fechar_sprint(sem)
	_flags(true)
	var com := D20.partida()
	_tarefa(com, "parcial")
	_tarefa(com)
	_fechar_sprint(com)
	var foto := JSON.stringify(com.to_dict())
	Desempenho.avaliar(com)
	Desempenho.avaliar(com, "senior")
	igual(JSON.stringify(com.to_dict()), foto, "avaliar não altera o estado")
	com.emprego.erase("desempenho")
	igual(JSON.stringify(com.to_dict()), JSON.stringify(sem.to_dict()), "nenhuma recompensa ou penalidade extra")
	_fim()


func test_hora_extra_nao_aumenta_desempenho() -> void:
	var s := _partida(true)
	_tarefa(s, "parcial")
	s.minuto = int(Trabalho.horario(s)["fim"])
	Trabalho.atualizar(s)
	var controle := D20.carregar(s)
	var antes := Desempenho.avaliar(s)
	Trabalho.agir(s, "continuar_hora_extra")
	verdadeiro(JornadaFlexivel.em_hora_extra(s))
	var confianca := int(s.trabalho["confianca"])
	var xp := int(s.progressao["xp"])
	_tarefa(s)
	_tarefa(s)
	verdadeiro(int(s.trabalho["confianca"]) > confianca, "o jogo continua premiando a hora extra")
	verdadeiro(int(s.progressao["xp"]) > xp, "XP da hora extra continua")
	var depois := Desempenho.avaliar(s)
	igual(int(depois["valor"]), int(antes["valor"]), "hora extra não muda a nota")
	for i in 6:
		igual(int(depois["componentes"][i]["valor"]), int(antes["componentes"][i]["valor"]), str(antes["componentes"][i]["id"]))
	# Pontos gastos com XP de hora extra também ficam fora.
	var nivel := Progressao.level(s)
	var ganho := Progressao.xp_limiar(nivel + 1) - int(s.progressao["xp"])
	Progressao.conceder_xp(s, ganho, "teste:extra")
	Desempenho.observar_xp(s, ganho)
	s.progressao["atributos"]["back"] = int(s.progressao["atributos"]["back"]) + 2
	s.progressao[Progressao.POOL_TECNICOS] = 0
	s.progressao[Progressao.POOL_LIVRES] = 0
	verdadeiro(_comp(s, "habilidades") <= int(antes["componentes"][1]["valor"]), "habilidade de hora extra não conta")
	# Sprint fechada com entregas de hora extra não supera o controle.
	Trabalho.agir(s, "encerrar")
	Trabalho.agir(controle, "encerrar")
	_fechar_sprint(s)
	_fechar_sprint(controle)
	igual(_comp(s, "sprints"), _comp(controle, "sprints"))
	igual(_comp(s, "confianca"), _comp(controle, "confianca"))
	verdadeiro(int(Desempenho.avaliar(s)["valor"]) <= int(Desempenho.avaliar(controle)["valor"]))
	_fim()


func test_sprint_cumprida_so_com_hora_extra() -> void:
	var s := _partida(true)
	var tarefas: Array = s.trabalho["sprint"]["tarefas"]
	for i in tarefas.size() - 1:
		Desempenho.registrar_tentativa(s, tarefas[i], "correta", QuadroSprint.aplicar_resultado(s, i, "correta"))
	s.minuto = int(Trabalho.horario(s)["fim"])
	Trabalho.atualizar(s)
	var controle := D20.carregar(s)
	Trabalho.agir(s, "continuar_hora_extra")
	_tarefa(s)
	verdadeiro(QuadroSprint.meta_cumprida(s.trabalho["sprint"]))
	Trabalho.agir(s, "encerrar")
	Trabalho.agir(controle, "encerrar")
	_fechar_sprint(s)
	_fechar_sprint(controle)
	verdadeiro(not bool(Desempenho.estado(s)["sprints"]["1"]["cumprida"]))
	igual(_comp(s, "sprints"), _comp(controle, "sprints"))
	igual(_comp(s, "confianca"), _comp(controle, "confianca"))
	_fim()


func test_persistencia_e_save_antigo() -> void:
	_flags(false)
	var antigo := A.partida(true, true)
	A.publicar(antigo, 20, "direto", true)
	var carregado := D20.carregar(antigo)
	verdadeiro(not carregado.emprego.has("desempenho"))
	MotorD20.dados()["feature_flags"]["desempenho_v1"] = true
	var previa := int(Desempenho.avaliar(carregado)["valor"])
	verdadeiro(not carregado.emprego.has("desempenho"), "leitura não grava")
	Trabalho.preparar(carregado)
	var d := Desempenho.estado(carregado)
	verdadeiro(int(d["sprints"]["1"]["entregas"]) > 0, "recupera entregas existentes")
	igual(int(d["sprints"]["1"]["bugs"]), QuadroSprint.BUGS_PARCIAL)
	var foto := JSON.stringify(d)
	Trabalho.preparar(carregado)
	igual(JSON.stringify(Desempenho.estado(carregado)), foto, "recuperação idempotente")
	igual(int(Desempenho.avaliar(carregado)["valor"]), previa)
	var salvo := D20.carregar(carregado)
	igual(JSON.stringify(Desempenho.estado(salvo)), foto)
	verdadeiro(salvo.emprego["desempenho"]["desde_dia"] is int)
	Banco.encerrar_emprego(salvo)
	igual(int(salvo.candidaturas[0]["desempenho_final"]["valor"]), previa)
	var fim := D20.carregar(salvo)
	verdadeiro(fim.candidaturas[0]["desempenho_final"]["valor"] is int)
	fim.candidaturas.append({"id": "c2", "vaga": "v2", "empresa": "Outra", "cargo": "Dev", "stack": "back", "nivel": "junior", "etapa": "contratada"})
	fim.emprego = {"candidatura": "c2", "empresa": "Outra", "stack": "back", "contrato": "PJ remoto", "inicio_dia": fim.dia}
	Trabalho.preparar(fim)
	igual(str(Desempenho.estado(fim)["contrato"]), "c2")
	verdadeiro((Desempenho.estado(fim)["sprints"] as Dictionary).is_empty(), "contrato novo começa do zero")
	_fim()


func test_compatibilidade_com_rpg_negociacao_e_jornada() -> void:
	var s := _partida(true)
	var f: Dictionary = MotorD20.dados()["feature_flags"]
	f["rpg_social_v1"] = true
	f["negociacao_salarial_v1"] = true
	f["banco_horas_v1"] = true
	f["empresas_v1"] = true
	A.flag(true)
	T.flag(true)
	s.emprego["vaga"] = "zapfood_pl"
	s.emprego["pagamento"] = "pj"
	s.emprego["nivel"] = "pleno"
	Trabalho.preparar(s)
	Banco.atualizar(s)
	_tarefa(s)
	var ind := NegociacaoSalarial.indicadores(s)
	if ind.has("desempenho"):
		igual(int(ind["desempenho"]), EventosDinamicos.reputacao_atual(s), "negociação mantém o indicador atual")
	var r := RpgSocial.negociar_salario(s, 20, "entregas")
	verdadeiro(bool(r.get("ok", false)), str(r))
	verdadeiro(s.emprego.has("negociacao_salarial") and s.emprego.has("desempenho"))
	s.minuto = int(Trabalho.horario(s)["fim"])
	Trabalho.atualizar(s)
	Trabalho.agir(s, "continuar_hora_extra")
	verdadeiro(JornadaFlexivel.em_hora_extra(s))
	_tarefa(s)
	Trabalho.agir(s, "encerrar")
	var salvo := D20.carregar(s)
	verdadeiro(bool(Desempenho.avaliar(salvo)["disponivel"]))
	verdadeiro(salvo.emprego.has("negociacao_salarial"))
	_fim()
