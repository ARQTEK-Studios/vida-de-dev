extends "res://tests/caso_de_teste.gd"
## Lote 5 (ADR 0032): estado, motor, eventos e influência do jogador nas empresas.

const D20 := preload("res://tests/apoio_d20.gd")
const T := preload("res://tests/apoio_eventos.gd")


func _flag(ligada: bool) -> void:
	MotorD20.dados()["feature_flags"]["empresas_v1"] = ligada


## Com "-- --empresas-v1" a flag fica forçada; os testes de flag desligada não se aplicam.
func _forcada() -> bool:
	return OS.get_cmdline_user_args().has("--empresas-v1")


func _fim() -> void:
	_flag(false)
	T.flag(false)


func _desempregado() -> GameState:
	var s := Simulation.nova_partida({"semente": 7, "origem": "autodidata"})
	s.emprego = {}
	return s


## Avança n noites só no motor das empresas.
func _noites(s: GameState, n: int) -> void:
	for i in n:
		s.dia += 1
		Empresas.novo_dia(s)


func _ind(s: GameState, id: String) -> Dictionary:
	return (s.empresas["lista"][id]["ind"] as Dictionary).duplicate()


func test_l5_flag_desligada_nao_cria_estado() -> void:
	if _forcada():
		return
	_flag(false)
	var s := _desempregado()
	_noites(s, 10)
	verdadeiro(s.empresas.is_empty())
	verdadeiro(not s.to_dict().has("empresas") or (s.to_dict()["empresas"] as Dictionary).is_empty())
	_fim()


func test_l5_catalogo_reusa_identidades_existentes() -> void:
	var cat := Empresas.catalogo()
	igual(cat.size(), CatalogoLinkadao.empresas().size() + (Empresas.dados()["legado"] as Dictionary).size())
	var ids := {}
	for e in cat:
		verdadeiro(not ids.has(str(e["id"])), "id repetido %s" % str(e["id"]))
		ids[str(e["id"])] = true
		verdadeiro((Empresas.dados()["perfis"] as Dictionary).has(str(e["perfil"])), str(e))
	for e in CatalogoLinkadao.empresas():
		verdadeiro(ids.has(str(e["id_proposto"])))
		# Todo setor do Linkadão tem perfil corporativo próprio.
		verdadeiro((Empresas.dados()["setores"] as Dictionary).has(str(e["setor"])), str(e["setor"]))
	igual(Empresas.id_de("NuBug"), "nubug")
	igual(Empresas.id_de("TechNorte"), "legado:TechNorte")
	igual(Empresas.id_de("", "nubug"), "nubug")
	_fim()


func test_l5_eventos_do_catalogo_completos() -> void:
	var esperados := ["investimento", "expansao", "novos_clientes", "cancelamento_contrato", "contratacao",
		"reestruturacao", "layoff", "mudanca_gestor", "congelamento_salarial", "investimento_infra",
		"crise_financeira", "crise_tecnologica"]
	var ev: Dictionary = Empresas.dados()["eventos"]
	for tipo in esperados:
		verdadeiro(ev.has(tipo), tipo)
		var cfg: Dictionary = ev.get(tipo, {})
		for chave in ["nome", "ciclo", "probabilidade", "intervalo", "quando", "efeitos", "frases"]:
			verdadeiro(cfg.has(chave), "%s.%s" % [tipo, chave])
		verdadeiro(str(cfg.get("ciclo", "")) in ["semanal", "mensal"], tipo)
		verdadeiro(not (cfg.get("frases", []) as Array).is_empty(), tipo)
	_fim()


func test_l5_empresas_evoluem_sem_emprego() -> void:
	_flag(true)
	var s := _desempregado()
	_noites(s, 1)
	var antes := JSON.stringify(s.empresas["lista"])
	_noites(s, 90)
	verdadeiro(JSON.stringify(s.empresas["lista"]) != antes)
	igual(int(s.empresas["dia"]), s.dia)
	var algum_evento := false
	for id: String in s.empresas["lista"]:
		if not (s.empresas["lista"][id]["historico"] as Array).is_empty():
			algum_evento = true
	verdadeiro(algum_evento, "90 dias sem nenhum evento corporativo")
	_fim()


func test_l5_dormir_atualiza_empresas() -> void:
	_flag(true)
	var s := _desempregado()
	s.minuto = 23 * 60
	var dia := s.dia
	Simulation.dormir(s)
	igual(s.dia, dia + 1)
	igual(int(s.empresas.get("dia", -1)), s.dia)
	_fim()


func test_l5_empresas_independentes() -> void:
	_flag(true)
	var s := _desempregado()
	_noites(s, 1)
	var a: Dictionary = s.empresas["lista"]["nubug"]
	var b_antes := _ind(s, "ifome")
	Empresas.aplicar_evento(s, a, "crise_financeira", s.dia)
	igual(_ind(s, "ifome"), b_antes)
	igual((s.empresas["lista"]["ifome"]["historico"] as Array).size(), 0)
	_noites(s, 60)
	verdadeiro(_ind(s, "nubug") != _ind(s, "ifome"))
	_fim()


func test_l5_indicadores_ficam_entre_0_e_100() -> void:
	_flag(true)
	var s := _desempregado()
	_noites(s, 1)
	var lista: Dictionary = s.empresas["lista"]
	var n := 0
	for id: String in lista:
		var ind: Dictionary = lista[id]["ind"]
		for k in Empresas.INDICADORES:
			ind[k] = 0 if n % 2 == 0 else 100
		n += 1
	_noites(s, 400)
	for id: String in lista:
		var c: Dictionary = lista[id]
		for k in Empresas.INDICADORES:
			var v := int(c["ind"][k])
			verdadeiro(v >= 0 and v <= 100, "%s.%s=%d" % [id, k, v])
		# Efeito pedido além do limite fica no limite.
		Empresas._efeitos(c, {"saude": 500, "divida": -500})
		igual(int(c["ind"]["saude"]), 100)
		igual(int(c["ind"]["divida"]), 0)
	_fim()


func test_l5_persistencia_e_determinismo_apos_carregar() -> void:
	_flag(true)
	var s := _desempregado()
	_noites(s, 30)
	var c: GameState = D20.carregar(s)
	igual(JSON.stringify(c.to_dict()["empresas"]), JSON.stringify(s.to_dict()["empresas"]))
	_noites(s, 45)
	_noites(c, 45)
	igual(JSON.stringify(c.to_dict()["empresas"]), JSON.stringify(s.to_dict()["empresas"]))
	# A mesma semente gera a mesma história em outra partida.
	var outra := _desempregado()
	_noites(outra, 75)
	igual(JSON.stringify(outra.empresas["lista"]), JSON.stringify(s.empresas["lista"]))
	_fim()


func test_l5_uma_atualizacao_por_periodo() -> void:
	_flag(true)
	var s := _desempregado()
	_noites(s, 30)
	var foto := JSON.stringify(s.empresas)
	Empresas.novo_dia(s)
	Empresas.novo_dia(s)
	igual(JSON.stringify(s.empresas), foto)
	var c: GameState = D20.carregar(s)
	Empresas.novo_dia(c)
	igual(JSON.stringify(c.to_dict()["empresas"]), JSON.stringify(s.to_dict()["empresas"]))
	_fim()


func test_l5_evento_nao_duplica() -> void:
	_flag(true)
	var s := _desempregado()
	_noites(s, 1)
	var c: Dictionary = s.empresas["lista"]["nubug"]
	var item := Empresas.aplicar_evento(s, c, "investimento", s.dia)
	verdadeiro(not item.is_empty())
	var ind := _ind(s, "nubug")
	verdadeiro(Empresas.aplicar_evento(s, c, "investimento", s.dia).is_empty())
	igual(_ind(s, "nubug"), ind)
	igual((c["historico"] as Array).size(), 1)
	# O intervalo mínimo bloqueia o mesmo tipo logo depois.
	verdadeiro(not Empresas.disponivel(c, "investimento", s.dia + 1))
	# Em 2 anos, nenhum id de evento se repete e o intervalo é respeitado.
	_noites(s, 720)
	for id: String in s.empresas["lista"]:
		var vistos := {}
		var ultimos := {}
		var hist: Array = s.empresas["lista"][id]["historico"]
		for i in range(hist.size() - 1, -1, -1):
			var h := Empresas.detalhar(s, hist[i])
			verdadeiro(not vistos.has(str(h["id"])), str(h["id"]))
			vistos[str(h["id"])] = true
			var tipo := str(h["tipo"])
			if ultimos.has(tipo):
				verdadeiro(int(h["dia"]) - int(ultimos[tipo]) >= int(Empresas.dados()["eventos"][tipo]["intervalo"]), str(h["id"]))
			ultimos[tipo] = int(h["dia"])
	_fim()


func test_l5_frase_reflete_o_evento() -> void:
	_flag(true)
	var s := _desempregado()
	_noites(s, 1)
	var c: Dictionary = s.empresas["lista"]["nubug"]
	for tipo: String in Empresas.dados()["eventos"]:
		var item := Empresas.aplicar_evento(s, c, tipo, s.dia + 1000)
		verdadeiro((Empresas.dados()["eventos"][tipo]["frases"] as Array).has(str(item["frase"])), tipo)
		igual(str(item["tipo"]), tipo)
	_fim()


func test_l5_incidente_e_entrega_afetam_so_a_empregadora_uma_vez() -> void:
	_flag(true)
	var s := T.incidente()
	_flag(true)
	var emp := Empresas.id_empregador(s)
	igual(emp, "legado:Firma do Café")
	_noites(s, 1)
	var c: Dictionary = s.empresas["lista"][emp]
	var outra := _ind(s, "nubug")
	var ev := T.criar(s, "incidente")
	verdadeiro(not ev.is_empty())
	var sat := int(c["ind"]["satisfacao"])
	c["influencia"] = {}
	Empresas._influencia_jogador(s, c, s.dia)
	var depois := int(c["ind"]["satisfacao"])
	verdadeiro(depois < sat, "incidente reduz satisfação (%d -> %d)" % [sat, depois])
	verdadeiro(sat - depois <= int(Empresas.dados()["jogador"]["limite_por_sprint"]))
	# Os mesmos registros não contam de novo, nem depois de salvar e carregar.
	Empresas._influencia_jogador(s, c, s.dia)
	igual(int(c["ind"]["satisfacao"]), depois)
	var carregado: GameState = D20.carregar(s)
	var c2: Dictionary = carregado.empresas["lista"][emp]
	Empresas._influencia_jogador(carregado, c2, carregado.dia)
	igual(int(c2["ind"]["satisfacao"]), depois)
	# Outras empresas não sentem o incidente do jogador.
	igual(_ind(s, "nubug"), outra)
	_fim()


func test_l5_refatoracao_e_sprint_registram_uma_vez() -> void:
	_flag(true)
	var s := D20.partida()
	_flag(true)
	_noites(s, 1)
	var emp := Empresas.id_empregador(s)
	var c: Dictionary = s.empresas["lista"][emp]
	c["ind"]["divida"] = 50
	c["influencia"] = {}
	Empresas.registrar(s, "refatoracao", "c1:1:R-1")
	Empresas.registrar(s, "refatoracao", "c1:1:R-1")
	igual((s.empresas["fila"] as Array).size(), 1)
	Empresas._influencia_jogador(s, c, s.dia)
	igual(int(c["ind"]["divida"]), 48)
	Empresas.registrar(s, "refatoracao", "c1:1:R-1")
	igual((s.empresas["fila"] as Array).size(), 0)
	# O teto da janela segura a influência do jogador.
	for i in 5:
		Empresas.registrar(s, "refatoracao", "c1:1:R-%d" % (i + 2))
	Empresas._influencia_jogador(s, c, s.dia)
	igual(int(c["ind"]["divida"]), 50 - int(Empresas.dados()["jogador"]["limite_por_sprint"]))
	_fim()


func test_l5_abrir_tela_nao_atualiza() -> void:
	_flag(true)
	var s := _desempregado()
	var v := Empresas.visao(s, "nubug")
	igual(str(v["nome"]), "NuBug")
	igual((v["indicadores"] as Array).size(), 6)
	verdadeiro(s.empresas.is_empty(), "visão sem estado não grava nada")
	_noites(s, 20)
	var foto := JSON.stringify(s.empresas)
	for i in 5:
		Empresas.visao(s, "nubug")
		Empresas.derivados(s)
		Empresas.ajuste_peso(s, "po_urgente", "po")
	igual(JSON.stringify(s.empresas), foto)
	_fim()


func test_l5_contrato_e_save_preservados() -> void:
	_flag(true)
	var s := D20.partida()
	_flag(true)
	var contrato := JSON.stringify(s.emprego)
	var schema := int(s.to_dict()["schema_version"])
	for i in 200:
		s.dia += 1
		Empresas.novo_dia(s)
	# Layoff, reestruturação e troca de gestor são narrativos: o contrato não muda.
	var c: Dictionary = s.empresas["lista"][Empresas.id_empregador(s)]
	for tipo in ["layoff", "reestruturacao", "mudanca_gestor", "congelamento_salarial"]:
		Empresas.aplicar_evento(s, c, tipo, s.dia + 2000)
	igual(JSON.stringify(s.emprego), contrato)
	igual(int(s.to_dict()["schema_version"]), schema)
	# Save sem o campo (anterior ao Lote 5) carrega vazio.
	var antigo := s.to_dict()
	antigo.erase("empresas")
	var carregado := GameState.from_dict(JSON.parse_string(JSON.stringify(antigo)))
	verdadeiro(carregado.empresas.is_empty())
	igual(JSON.stringify(carregado.emprego), contrato)
	_fim()


func test_l5_integracao_com_eventos_do_expediente() -> void:
	_flag(true)
	var s := D20.partida()
	_flag(true)
	_noites(s, 1)
	var c: Dictionary = s.empresas["lista"][Empresas.id_empregador(s)]
	c["ind"]["crescimento"] = 80
	igual(Empresas.ajuste_peso(s, "po_urgente", "po"), 2)
	c["ind"]["crescimento"] = 40
	igual(Empresas.ajuste_peso(s, "po_urgente", "po"), 0)
	c["ind"]["saude"] = 20
	igual(Empresas.ajuste_peso(s, "ambiente", "tecnico"), 2)
	var der := Empresas.derivados(s)
	for chave in ["orcamento", "estabilidade", "pressao_demandas", "abertura_promocao"]:
		verdadeiro(der.has(chave), chave)
		verdadeiro(int(der.get(chave, -1)) >= 0 and int(der.get(chave, 101)) <= 100, chave)
	if not _forcada():
		_flag(false)
		igual(Empresas.ajuste_peso(s, "po_urgente", "po"), 0)
		verdadeiro(Empresas.derivados(s).is_empty())
	_fim()


func test_l5_situacao_reflete_indicadores() -> void:
	igual(Empresas.situacao({"saude": 10, "maturidade": 50, "satisfacao": 50, "divida": 50, "clima": 50, "crescimento": 50}),
		str(Empresas.dados()["situacoes"][0]["texto"]))
	var estavel := Empresas.situacao({"saude": 50, "maturidade": 50, "satisfacao": 50, "divida": 50, "clima": 50, "crescimento": 50})
	igual(estavel, str((Empresas.dados()["situacoes"] as Array).back()["texto"]))
	_fim()
