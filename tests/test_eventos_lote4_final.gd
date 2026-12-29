extends "res://tests/caso_de_teste.gd"
## Lote 4 final (ADR 0031, revisão 2026-12-28): tabela aplicada uma vez, reputação,
## limites 0–100, abertura de incidente sem saldo positivo e P0/P1 fora do limite diário.

const T := preload("res://tests/apoio_eventos.gd")
const A := preload("res://tests/apoio_entregas.gd")
const D20 := preload("res://tests/apoio_d20.gd")


func _fim() -> void:
	T.flag(false)


func _lista(s: GameState) -> Array:
	return EventosDinamicos.estado(s)["balanceamento_pendente"]


func _primeira_disponivel(s: GameState, ev: Dictionary) -> String:
	for op: Dictionary in EventosDinamicos.opcoes(s, ev):
		if bool(op["disponivel"]):
			return str(op["id"])
	return ""


func _agravar(s: GameState) -> void:
	for b: Dictionary in Releases.estado_entrega(s)["producao"]["bugs"]:
		b["quantidade"] = 12
		b["exposicao"] = 90


func _suavizar(s: GameState) -> void:
	for b: Dictionary in Releases.estado_entrega(s)["producao"]["bugs"]:
		b["quantidade"] = 1
		b["exposicao"] = 10


func _somar(s: GameState, de: int, chave: String) -> int:
	var total := 0
	var lista := _lista(s)
	for i in range(de, lista.size()):
		total += int((lista[i] as Dictionary)["efetivo"][chave])
	return total


func test_l4_tabela_aplicada_uma_vez_por_decisao() -> void:
	var s := T.partida(false)
	var ev := T.criar(s, "po_urgente")
	var d := EventosDinamicos.estado(s)
	var revisao := int(d["revisao"])
	var antes := _lista(s).size()
	var conf := int(s.trabalho["confianca"])
	var r := EventosDinamicos.executar(s, "decidir", {"evento": str(ev["id"]), "opcao": "aceitar"}, revisao, 15)
	verdadeiro(bool(r["ok"]), str(r))
	igual(_lista(s).size(), antes + 1)
	var item: Dictionary = _lista(s).back()
	verdadeiro(bool(item["aplicado"]))
	igual(int(s.trabalho["confianca"]), conf + int(item["efetivo"]["confianca"]))
	# Clique repetido com a mesma revisão não registra nem aplica de novo.
	var conf_depois := int(s.trabalho["confianca"])
	verdadeiro(not EventosDinamicos.executar(s, "decidir", {"evento": str(ev["id"]), "opcao": "aceitar"}, revisao, 15)["ok"])
	igual(_lista(s).size(), antes + 1)
	igual(int(s.trabalho["confianca"]), conf_depois)
	# Salvar e carregar não reaplica.
	var c: GameState = D20.carregar(s)
	igual(int(c.trabalho["confianca"]), conf_depois)
	igual((EventosDinamicos.estado(c)["balanceamento_pendente"] as Array).size(), antes + 1)
	_fim()


func test_l4_reputacao_existe_e_comeca_em_50() -> void:
	var s := T.partida(false)
	T.criar(s, "po_urgente")
	igual(EventosDinamicos.reputacao_atual(s), 50)
	# Estado antigo, gravado antes do campo existir.
	EventosDinamicos.estado(s).erase("reputacao")
	igual(EventosDinamicos.reputacao_atual(s), 50)
	_fim()


func test_l4_limites_0_a_100() -> void:
	var s := T.partida(false)
	var ev := T.criar(s, "po_urgente")
	var d := EventosDinamicos.estado(s)
	s.trabalho["confianca"] = 99
	s.estresse = 99
	d["reputacao"] = 100
	EventosDinamicos._propor(s, d, ev, "teste", {"confianca": 5, "estresse": 5, "reputacao": 5})
	igual(int(s.trabalho["confianca"]), 100)
	igual(s.estresse, 100)
	igual(EventosDinamicos.reputacao_atual(s), 100)
	s.trabalho["confianca"] = 1
	s.estresse = 1
	d["reputacao"] = 0
	EventosDinamicos._propor(s, d, ev, "teste", {"confianca": -5, "estresse": -5, "reputacao": -5})
	igual(int(s.trabalho["confianca"]), 0)
	igual(s.estresse, 0)
	igual(EventosDinamicos.reputacao_atual(s), 0)
	var ultimo: Dictionary = _lista(s).back()
	igual(int(ultimo["efetivo"]["confianca"]), -1)
	igual(int(ultimo["efetivo"]["reputacao"]), 0)
	_fim()


func test_l4_criar_bug_e_resolver_nunca_compensa() -> void:
	for grave in [false, true]:
		var s := T.incidente()
		if grave:
			_agravar(s)
		else:
			_suavizar(s)
		s.trabalho["confianca"] = 50
		s.estresse = 40
		var antes := _lista(s).size() if s.trabalho.has("eventos_dinamicos") else 0
		var ev := T.criar(s, "incidente")
		verdadeiro(not ev.is_empty())
		igual(str(ev["severidade"]) in ["P0", "P1"], grave, str(ev["severidade"]))
		T.investigar(s, ev)
		var r := T.fazer(s, ev, "hotfix", 20)
		verdadeiro(bool(r["ok"]), str(r))
		igual(str(ev["estado"]), "resolvido")
		verdadeiro(_somar(s, antes, "confianca") <= 0, "confiança líquida")
		verdadeiro(_somar(s, antes, "reputacao") <= 0, "reputação líquida")
		verdadeiro(_somar(s, antes, "estresse") >= 0, "estresse líquido")
	_fim()


func test_l4_piorar_para_p1_cobra_so_a_diferenca() -> void:
	var s := T.incidente()
	_suavizar(s)
	var ev := T.criar(s, "incidente")
	verdadeiro(not str(ev["severidade"]) in ["P0", "P1"], str(ev["severidade"]))
	var antes := _lista(s).size()
	_agravar(s)
	Trabalho.atualizar(s)
	verdadeiro(str(ev["severidade"]) in ["P0", "P1"], str(ev["severidade"]))
	igual(_lista(s).size(), antes + 1)
	var item: Dictionary = _lista(s).back()
	igual(str(item["acao"]), "abertura_incidente")
	igual(int(item["confianca"]), -1)
	igual(int(item["reputacao"]), -1)
	igual(int(item["estresse"]), 0)
	# Atualizar de novo não cobra outra vez.
	Trabalho.atualizar(s)
	igual(_lista(s).size(), antes + 1)
	_fim()


func test_l4_falha_usa_consequencia_de_falha() -> void:
	var s := T.incidente()
	var ev := T.criar(s, "incidente")
	T.investigar(s, ev)
	var antes := _lista(s).size()
	var r := T.fazer(s, ev, "hotfix", 1)
	verdadeiro(bool(r["ok"]), str(r))
	var item: Dictionary = _lista(s).back()
	igual(_lista(s).size(), antes + 1)
	igual(int(item["confianca"]), 0)
	verdadeiro(int(item["estresse"]) >= 1)
	_fim()


func test_l4_p0_p1_nao_e_descartado_pelo_limite_diario() -> void:
	var s := T.incidente()
	_agravar(s)
	verdadeiro(EventosDinamicos.incidente_critico_pendente(s))
	Trabalho.atualizar(s)
	var d := EventosDinamicos.estado(s)
	var h := Trabalho.horario(s)
	s.minuto = int(h["inicio"]) + 100
	d["por_dia"][str(s.dia)] = int(EventosDinamicos.dados()["limites"]["por_dia"])
	d["ultimo"] = s.dia * 1440 + s.minuto - 5
	var j: Dictionary = s.trabalho.get("jornada", {})
	j["iniciou"] = true
	j["fase"] = "quadro"
	j.erase("fechada")
	var antes := (d["ordem"] as Array).size()
	Trabalho.atualizar(s)
	var criado := false
	for id in d["ordem"]:
		var ev: Dictionary = d["eventos"][id]
		if str(ev["tipo"]) == "incidente":
			criado = true
	verdadeiro(criado, "incidente crítico criado mesmo com o limite do dia cheio (%d eventos antes)" % antes)
	verdadeiro(EventosDinamicos.proximo_minuto(s) != -1 or not EventosDinamicos.incidente_critico_pendente(s))
	_fim()


func test_l4_evento_comum_continua_limitado() -> void:
	var s := T.partida(false)
	Trabalho.atualizar(s)
	var d := EventosDinamicos.estado(s)
	var h := Trabalho.horario(s)
	s.minuto = int(h["inicio"]) + 100
	d["por_dia"][str(s.dia)] = int(EventosDinamicos.dados()["limites"]["por_dia"])
	var antes := (d["ordem"] as Array).size()
	Trabalho.atualizar(s)
	igual((d["ordem"] as Array).size(), antes)
	igual(EventosDinamicos.proximo_minuto(s), -1)
	_fim()


func test_l4_energia_e_xp_nao_mudam_com_a_tabela() -> void:
	var s := T.partida(false)
	var ev := T.criar(s, "po_urgente")
	var energia := s.energia
	var xp := JSON.stringify(s.progressao)
	EventosDinamicos._propor(s, EventosDinamicos.estado(s), ev, "teste", {"confianca": 1, "estresse": 1, "reputacao": 1})
	igual(s.energia, energia)
	igual(JSON.stringify(s.progressao), xp)
	verdadeiro(_primeira_disponivel(s, ev) != "")
	_fim()
