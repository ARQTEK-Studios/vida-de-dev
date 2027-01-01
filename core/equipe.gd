class_name Equipe
extends RefCounted
## Domínio reutilizável de equipes (sublote 6E, ADR 0041).
## Opera sobre um dicionário de equipe e uma lista de cards, sem depender do cargo do jogador
## nem de quem controla a empresa. EquipeExpediente liga este domínio ao expediente.

const CAMINHO := "res://data/expediente_v2/equipe_v1.json"
const INDICADORES := ["energia", "humor", "estresse", "confianca", "satisfacao"]
const RESULTADOS := ["correta", "parcial", "bugs", "retrabalho", "atraso", "impedimento"]

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		if bruto is Dictionary:
			_dados = MotorD20._inteiros(bruto)
		else:
			push_error("Configuração de equipe ilegível: %s" % CAMINHO)
	return _dados


static func cfg(secao: String) -> Dictionary:
	return dados()[secao]


static func texto(chave: String, valores: Dictionary = {}) -> String:
	return EventosDinamicos.formatar(str(dados()["textos"].get(chave, chave)), valores)


static func ui(chave: String, valores: Dictionary = {}) -> String:
	return EventosDinamicos.formatar(str(dados()["ui"].get(chave, chave)), valores)


static func _hash(v: Variant) -> int:
	return JSON.stringify(v).sha256_text().substr(0, 8).hex_to_int()


# ---------- Criação ----------

## controlador: "jogo" para empresas do jogo, "jogador" para empresas futuras do jogador.
static func criar(empresa_id: String, semente: int, controlador: String, cargos: Array, especialidade: String, inicio: int, fim: int, agora: int) -> Dictionary:
	var e := {"versao": 1, "id": "equipe:%s" % empresa_id, "empresa_id": empresa_id, "controlador": controlador,
		"semente": semente, "membros": [], "saidas": [], "relogio": agora, "dia": int(agora / 1440.0),
		"revisao": 0, "sequencia": 0, "historico": [], "rolagens": {}, "sprints": [], "lideranca": {},
		"reuniao_dia": 0}
	for i in cargos.size():
		var cargo := str(cargos[i])
		var esp := especialidade
		if i == 1:
			esp = _outra_especialidade(especialidade, _hash([semente, empresa_id, i]))
		(e["membros"] as Array).append(gerar_membro(e, i, cargo, esp, inicio, fim))
	return e


static func _outra_especialidade(esp: String, h: int) -> String:
	var opcoes: Array = []
	for k in ["front", "back", "qa", "devops"]:
		if Responsabilidades.habilidade(k) != Responsabilidades.habilidade(esp):
			opcoes.append(k)
	return str(opcoes[posmod(h, opcoes.size())])


static func gerar_membro(e: Dictionary, indice: int, cargo: String, esp: String, inicio: int, fim: int) -> Dictionary:
	var g := cfg("geracao")
	var id := "%s:%d" % [str(e["id"]), indice + 1]
	var h := _hash([int(e["semente"]), id])
	var papel := cargo if cargo in Aparencia.PAPEIS else "senior"
	var ap := Aparencia.normalizar(Aparencia.gerar_npc(posmod(h, 100000) + 1, papel))
	if not CatalogoPaper.combinacao_pronta(ap):
		ap["barba_estilo"] = "nenhuma"
		ap["barba"] = false
		ap["oculos"] = false
		ap["cabelo"] = "curto"
	var nomes: Array = dados()["nomes"][str(ap["sexo"])]
	var nome := str(nomes[posmod(h >> 3, nomes.size())])
	for k in nomes.size():
		var candidato := str(nomes[posmod((h >> 3) + k, nomes.size())])
		var usado := false
		for m: Dictionary in e["membros"]:
			usado = usado or str(m["nome"]) == candidato
		if not usado:
			nome = candidato
			break
	ap["nome"] = nome
	var hab := CatalogoCargos.requisitos(cargo, esp)
	var variacao := int(g["variacao_habilidade"])
	for k: String in hab.keys():
		var d := posmod(_hash([h, k]), variacao * 2 + 1) - variacao
		hab[k] = clampi(int(hab[k]) + d, Progressao.MIN_ATRIBUTO, Progressao.MAX_ATRIBUTO)
	var faixa: Array = g["produtividade"]
	var desloc: Array = g["deslocamentos_jornada"]
	var d_j := int(desloc[posmod(indice, desloc.size())])
	var a := clampi(inicio + d_j, GameClock.INICIO_DIA, GameClock.FIM_DIA - (fim - inicio))
	var b := a + (fim - inicio)
	var jornada := {"inicio": a, "fim": b, "almoco": a + int(g["almoco_apos"]), "almoco_minutos": int(g["almoco_minutos"])}
	var m := {"id": id, "nome": nome, "aparencia": ap, "cargo": cargo, "especialidade": esp, "habilidades": hab,
		"produtividade": int(faixa[0]) + posmod(h >> 7, int(faixa[1]) - int(faixa[0]) + 1),
		"capacidade": b - a - int(g["almoco_minutos"]), "jornada": jornada,
		"atividades": [], "impedimentos": [], "historico": [],
		"totais": {"entregas": 0, "pontos": 0, "bugs": 0, "retrabalho": 0, "atrasos": 0, "falhas": 0},
		"acumulado": 0, "ocioso": 0, "sobrecarregado": false, "recomendacoes": []}
	for k: String in INDICADORES:
		m[k] = int(g[k])
	return m


static func membro(e: Dictionary, id: String) -> Dictionary:
	for m: Dictionary in e.get("membros", []):
		if str(m["id"]) == id:
			return m
	return {}


static func card_por_codigo(cards: Array, codigo: String) -> Dictionary:
	for c: Dictionary in cards:
		if str(c.get("codigo", "")) == codigo:
			return c
	return {}


static func ajustar(m: Dictionary, efeitos: Dictionary) -> void:
	for k in efeitos:
		if str(k) in INDICADORES:
			m[k] = clampi(int(m[k]) + int(efeitos[k]), 0, 100)


# ---------- Jornada e capacidade ----------

static func fim_jornada(m: Dictionary) -> int:
	var fim := int(m["jornada"]["fim"])
	var extra: Dictionary = cfg("execucao")["hora_extra"]
	if bool(extra["ativa"]):
		fim = mini(GameClock.FIM_DIA, fim + int(extra["minutos"]))
	return fim


static func em_jornada(m: Dictionary, minuto: int) -> bool:
	var j: Dictionary = m["jornada"]
	if minuto < int(j["inicio"]) or minuto >= fim_jornada(m):
		return false
	var almoco := int(j["almoco"])
	return minuto < almoco or minuto >= almoco + int(j["almoco_minutos"])


## Minutos de jornada entre dois minutos do mesmo dia.
static func minutos_no_dia(m: Dictionary, de: int, ate: int) -> int:
	var j: Dictionary = m["jornada"]
	var a := maxi(de, int(j["inicio"]))
	var b := mini(ate, fim_jornada(m))
	if b <= a:
		return 0
	var almoco := int(j["almoco"])
	var pausa := maxi(0, mini(b, almoco + int(j["almoco_minutos"])) - maxi(a, almoco))
	return b - a - pausa


static func habilidade_card(card: Dictionary) -> String:
	return str(card.get("habilidade", Responsabilidades.habilidade(str(card.get("especialidade", "back")))))


static func compativel(m: Dictionary, card: Dictionary) -> bool:
	var h := habilidade_card(card)
	var esp := CatalogoCargos.especialidade(str(m["especialidade"]))
	if (esp.get("principais", []) as Array).has(h) or (esp.get("complementares", []) as Array).has(h):
		return true
	var propria := int(m["habilidades"].get(Responsabilidades.habilidade(str(m["especialidade"])), 1))
	return int(m["habilidades"].get(h, 1)) >= propria


static func senioridade_card(card: Dictionary) -> int:
	if str(card.get("tipo", "atividade")) == "bug":
		return 0
	var mapa := cfg("senioridade_por_pontos")
	var r := 0
	for p: int in QuadroSprint.FIBONACCI:
		if p <= int(card.get("pontos", 1)):
			r = int(mapa.get(str(p), r))
	return r


static func falta_senioridade(m: Dictionary, card: Dictionary) -> int:
	return maxi(0, senioridade_card(card) - Responsabilidades.senioridade(str(m["cargo"])))


## Esforço base do card em minutos de um profissional pleno.
static func esforco(card: Dictionary) -> int:
	var x := cfg("execucao")
	var por := int(x["minutos_por_bug"]) if str(card.get("tipo", "")) == "bug" else int(x["minutos_por_ponto"])
	return maxi(1, int(card.get("pontos", 1))) * por


## Rendimento em porcentagem.
static func rendimento(m: Dictionary, card: Dictionary) -> int:
	var x := cfg("execucao")
	var r := int(m["produtividade"]) * int(x["fator_senioridade"].get(str(m["cargo"]), 100))
	r = int(r / 100.0)
	if not compativel(m, card):
		r -= int(x["penalidade_incompatibilidade"])
	r -= falta_senioridade(m, card) * int(x["penalidade_senioridade"])
	if int(m["energia"]) < int(x["energia_baixa"]):
		r -= int(x["penalidade_energia"])
	if int(m["estresse"]) >= int(x["estresse_alto"]):
		r -= int(x["penalidade_estresse"])
	return maxi(20, r)


static func duracao(m: Dictionary, card: Dictionary) -> int:
	var total := int(card.get("esforco", esforco(card)))
	var feito := int(card.get("progresso", 0))
	return ceili(maxi(0, total - feito) * 100.0 / rendimento(m, card))


static func progresso(card: Dictionary) -> int:
	if str(card.get("etapa", "")) == "concluida":
		return 100
	var total := int(card.get("esforco", esforco(card)))
	return clampi(int(int(card.get("progresso", 0)) * 100 / float(maxi(1, total))), 0, 100)


static func carga(m: Dictionary, cards: Array) -> Dictionary:
	var minutos := 0
	var pontos := 0
	for codigo in m["atividades"]:
		var c := card_por_codigo(cards, str(codigo))
		if c.is_empty() or str(c.get("etapa", "")) == "concluida":
			continue
		pontos += int(c.get("pontos", 1))
		if not c.has("revisao_pendente"):
			minutos += duracao(m, c)
	return {"minutos": minutos, "pontos": pontos}


# ---------- Delegação ----------

## Prévia da delegação. disponivel = minutos de jornada até o fim da sprint.
static func avaliar(e: Dictionary, cards: Array, codigo: String, membro_id: String, disponivel: int, ate_prazo: int = -1) -> Dictionary:
	var c := card_por_codigo(cards, codigo)
	var m := membro(e, membro_id)
	if c.is_empty() or QuadroSprint.eh_deploy(c) or str(c.get("etapa", "")) == "concluida":
		return {"ok": false, "motivo": texto("card_invalido")}
	if m.is_empty():
		return {"ok": false, "motivo": texto("membro_invalido")}
	var atual := str(c.get("responsavel", ""))
	if not atual.is_empty():
		return {"ok": false, "motivo": texto("ja_atribuida", {"codigo": codigo, "membro": str(membro(e, atual).get("nome", atual))})}
	var x := cfg("execucao")
	var avisos: Array[String] = []
	if not compativel(m, c):
		avisos.append(texto("aviso_incompativel"))
	if falta_senioridade(m, c) > 0:
		avisos.append(texto("aviso_senioridade"))
	var dep := dependencia(cards, c)
	if not dep.is_empty():
		avisos.append(texto("aviso_dependencia", {"codigo": dep}))
	if int(m["energia"]) < int(x["energia_baixa"]):
		avisos.append(texto("aviso_energia"))
	if int(m["estresse"]) >= int(x["estresse_alto"]):
		avisos.append(texto("aviso_estresse"))
	var usado := int(carga(m, cards)["minutos"])
	var precisa := duracao(m, c)
	var restante := maxi(0, disponivel - usado)
	var sobrecarga := precisa > restante
	if ate_prazo >= 0 and usado + precisa > ate_prazo:
		avisos.append(texto("aviso_prazo"))
	if sobrecarga:
		avisos.append(texto("aviso_sobrecarga"))
	var pv := previa(m, c, sobrecarga)
	return {"ok": true, "motivo": "", "avisos": avisos, "sobrecarga": sobrecarga, "duracao": precisa,
		"restante": restante, "probabilidade": int(pv["probabilidade"]), "previa": pv,
		"compativel": compativel(m, c), "falta_senioridade": falta_senioridade(m, c)}


static func dependencia(cards: Array, c: Dictionary) -> String:
	var dep := str(c.get("depende", ""))
	if dep.is_empty():
		return ""
	var outro := card_por_codigo(cards, dep)
	if outro.is_empty() or str(outro.get("etapa", "")) == "concluida":
		return ""
	return dep


static func delegar(e: Dictionary, cards: Array, codigo: String, membro_id: String, disponivel: int, confirmar_sobrecarga := false) -> Dictionary:
	var a := avaliar(e, cards, codigo, membro_id, disponivel)
	if not bool(a["ok"]):
		return a
	var m := membro(e, membro_id)
	var c := card_por_codigo(cards, codigo)
	if bool(a["sobrecarga"]):
		if not confirmar_sobrecarga:
			return {"ok": false, "confirmar": true, "motivo": texto("sobrecarga", {"membro": str(m["nome"])})}
		m["sobrecarregado"] = true
		ajustar(m, cfg("sobrecarga"))
	c["responsavel"] = membro_id
	c["esforco"] = int(c.get("esforco", esforco(c)))
	c["progresso"] = int(c.get("progresso", 0))
	c["compativel"] = bool(a["compativel"])
	(m["atividades"] as Array).append(codigo)
	return {"ok": true, "sobrecarga": bool(a["sobrecarga"]), "mensagem": texto("delegada", {"codigo": codigo, "membro": str(m["nome"])})}


static func liberar(e: Dictionary, c: Dictionary) -> void:
	var m := membro(e, str(c.get("responsavel", "")))
	var codigo := str(c.get("codigo", ""))
	if not m.is_empty():
		(m["atividades"] as Array).erase(codigo)
		var restantes: Array = []
		for i: Dictionary in m["impedimentos"]:
			if str(i["codigo"]) != codigo:
				restantes.append(i)
		m["impedimentos"] = restantes
		if (m["atividades"] as Array).is_empty():
			m["sobrecarregado"] = false
	c.erase("responsavel")
	c.erase("impedimento")
	c.erase("revisao_pendente")
	# Card do jogador que volta ao quadro sem entrega da equipe volta a ser do jogador.
	# progresso_equipe fica para o XP continuar proporcional.
	if not c.has("executor") and proprio(c):
		c.erase("equipe")
		c.erase("proprio")


## Card que nasceu do jogador e foi delegado.
static func proprio(c: Dictionary) -> bool:
	return bool(c.get("proprio", false))


## Card fora da meta e do desempenho individual. Um card do jogador delegado e ainda pendente continua contando.
static func fora_da_meta(c: Dictionary) -> bool:
	if not bool(c.get("equipe", false)):
		return false
	return c.has("executor") or str(c.get("etapa", "")) == "concluida" or not proprio(c)


# ---------- Resultado ----------

static func previa(m: Dictionary, c: Dictionary, sobrecarga := false) -> Dictionary:
	var r := cfg("resultado")
	var h := habilidade_card(c)
	var pontos := int(c.get("pontos", 1))
	var dif := int(r["dificuldade_bug"])
	if str(c.get("tipo", "")) != "bug":
		dif = int(r["dificuldade"].get(str(pontos), 10))
	var extras: Array = []
	if not compativel(m, c):
		extras.append({"nome": texto("mod_incompativel"), "valor": int(r["mod_incompativel"])})
	var falta := falta_senioridade(m, c)
	if falta > 0:
		extras.append({"nome": texto("mod_senioridade"), "valor": int(r["mod_senioridade"]) * falta})
	if sobrecarga or bool(m.get("sobrecarregado", false)):
		extras.append({"nome": texto("mod_sobrecarga"), "valor": int(r["mod_sobrecarga"])})
	if bool(c.get("mentoria", false)):
		extras.append({"nome": texto("mod_mentoria"), "valor": int(r["mod_mentoria"])})
	if int(m["humor"]) < int(r["humor_baixo"]):
		extras.append({"nome": texto("mod_humor"), "valor": int(r["mod_humor_baixo"])})
	return MotorD20.previa_ator(h, int(m["habilidades"].get(h, 1)), int(m["energia"]), int(m["estresse"]), dif, extras)


static func classificar(rolagem: Dictionary) -> String:
	var r := cfg("resultado")
	match str(rolagem["resultado"]):
		"sucesso", "sucesso_critico":
			return "correta"
		"falha_critica":
			return str(r["falha_critica"])
	for faixa: Array in r["faixas_falha"]:
		if int(rolagem["margem"]) >= int(faixa[0]):
			return str(faixa[1])
	return "impedimento"


## Uma rolagem por tentativa. Repetir o id devolve o registro salvo.
static func rolar(e: Dictionary, m: Dictionary, c: Dictionary, dado_teste := 0) -> Dictionary:
	var n := int(c.get("tentativas_equipe", 0))
	var id := "equipe:%s:%s:%d" % [str(e["id"]), str(c["codigo"]), n]
	var salvas: Dictionary = e["rolagens"]
	if salvas.has(id):
		return salvas[id]
	var pv := previa(m, c)
	var dado := dado_teste if dado_teste > 0 else MotorD20.sortear(int(e["semente"]), id)
	var reg := MotorD20.calcular(pv, dado)
	var tipo := classificar(reg)
	# Depois de várias falhas a atividade é entregue com bugs, para não travar a sprint.
	if tipo in ["retrabalho", "atraso", "impedimento"] and n >= int(cfg("resultado")["max_falhas"]):
		tipo = "bugs"
	reg.merge({"id": id, "tipo": tipo, "membro": str(m["id"]), "codigo": str(c["codigo"]),
		"dificuldade": int(pv["dificuldade"]), "probabilidade": int(pv["probabilidade"])})
	salvas[id] = reg
	c["tentativas_equipe"] = n + 1
	return reg


static func registrar(e: Dictionary, m: Dictionary, c: Dictionary, tipo: String, dia: int, bugs := 0) -> void:
	var t: Dictionary = m["totais"]
	match tipo:
		"correta", "parcial", "bugs":
			t["entregas"] = int(t["entregas"]) + 1
			if str(c.get("tipo", "")) != "bug":
				t["pontos"] = int(t["pontos"]) + int(c.get("pontos", 0))
		"retrabalho":
			t["retrabalho"] = int(t["retrabalho"]) + 1
		"atraso":
			t["atrasos"] = int(t["atrasos"]) + 1
	if tipo != "correta":
		t["falhas"] = int(t["falhas"]) + 1
	t["bugs"] = int(t["bugs"]) + bugs
	ajustar(m, cfg("efeitos").get(tipo, {}))
	var item := {"dia": dia, "codigo": str(c["codigo"]), "titulo": str(c.get("titulo", "")), "tipo": tipo,
		"pontos": int(c.get("pontos", 0)), "bugs": bugs, "membro": str(m["id"])}
	for lista: Array in [m["historico"], e["historico"]]:
		lista.append(item.duplicate())
		while lista.size() > int(dados()["historico_maximo"]):
			lista.pop_front()


# ---------- Execução ----------

static func proxima(m: Dictionary, cards: Array) -> Dictionary:
	for codigo in m["atividades"]:
		var c := card_por_codigo(cards, str(codigo))
		if c.is_empty() or str(c.get("etapa", "")) == "concluida":
			continue
		if c.has("impedimento") or c.has("revisao_pendente") or not dependencia(cards, c).is_empty():
			continue
		return c
	return {}


static func novo_dia(e: Dictionary, dia: int) -> void:
	if int(e["dia"]) >= dia:
		return
	e["dia"] = dia
	var d := cfg("descanso")
	for m: Dictionary in e["membros"]:
		m["energia"] = int(d["energia"])
		ajustar(m, {"estresse": int(d["estresse"]), "humor": int(d["humor"])})
		m["acumulado"] = 0
		m["ocioso"] = 0


## Avança um integrante por `minutos` dentro da jornada. Devolve o card que terminou o esforço.
static func trabalhar(m: Dictionary, cards: Array, minutos: int, minuto_dia: int) -> Dictionary:
	var x := cfg("execucao")
	var c := proxima(m, cards)
	if c.is_empty() or int(m["energia"]) <= int(x["energia_minima"]):
		m["ocioso"] = int(m["ocioso"]) + minutos
		while int(m["ocioso"]) >= 60:
			m["ocioso"] = int(m["ocioso"]) - 60
			ajustar(m, {"energia": int(x["recuperacao_ociosa_por_hora"])})
		return {}
	if str(c["etapa"]) == "a_fazer":
		c["etapa"] = "andamento"
	c["esforco"] = int(c.get("esforco", esforco(c)))
	var ganho := maxi(1, roundi(minutos * rendimento(m, c) / 100.0))
	c["progresso"] = mini(int(c["esforco"]), int(c.get("progresso", 0)) + ganho)
	c["progresso_equipe"] = int(c.get("progresso_equipe", 0)) + ganho
	m["acumulado"] = int(m["acumulado"]) + minutos
	while int(m["acumulado"]) >= 60:
		m["acumulado"] = int(m["acumulado"]) - 60
		var gasto := int(x["energia_por_hora"])
		if bool(m.get("sobrecarregado", false)):
			gasto += int(cfg("sobrecarga")["energia_extra_por_hora"])
		var estresse := int(x["estresse_por_hora"])
		if minuto_dia >= int(m["jornada"]["fim"]):
			estresse = int(x["hora_extra"]["estresse_por_hora"])
		ajustar(m, {"energia": -gasto, "estresse": estresse})
	if int(c["progresso"]) >= int(c["esforco"]):
		return c
	return {}


static func recuar(c: Dictionary, percentual: int) -> void:
	var total := int(c.get("esforco", esforco(c)))
	c["progresso"] = maxi(0, total - int(total * percentual / 100.0))


static func impedir(e: Dictionary, m: Dictionary, c: Dictionary, agora: int) -> void:
	var motivos: Array = cfg("impedimento")["motivos"]
	var motivo := str(motivos[posmod(_hash([str(e["id"]), str(c["codigo"]), int(c.get("tentativas_equipe", 0))]), motivos.size())])
	c["impedimento"] = {"motivo": motivo, "desde": agora, "espera": 0}
	(m["impedimentos"] as Array).append({"codigo": str(c["codigo"]), "motivo": motivo, "desde": agora})


static func desimpedir(m: Dictionary, c: Dictionary) -> void:
	c.erase("impedimento")
	var restantes: Array = []
	for i: Dictionary in m.get("impedimentos", []):
		if str(i["codigo"]) != str(c["codigo"]):
			restantes.append(i)
	if not m.is_empty():
		m["impedimentos"] = restantes
	recuar(c, int(cfg("resultado")["atraso_percentual"]))


static func precisa_revisao(m: Dictionary, c: Dictionary) -> bool:
	return str(c.get("tipo", "")) != "bug" and not bool(c.get("revisado", false)) \
		and Responsabilidades.senioridade(str(m["cargo"])) <= int(cfg("revisao")["ate_senioridade"])


## Desempenho da equipe, separado do desempenho individual do jogador.
static func desempenho(e: Dictionary, cards: Array) -> int:
	var d := cfg("desempenho")
	var total := 0
	var feito := 0
	var bugs := 0
	for c: Dictionary in cards:
		if not bool(c.get("equipe", false)) and not c.has("executor"):
			continue
		if str(c.get("tipo", "")) == "bug":
			bugs += int(c.get("pontos", 0))
			continue
		total += int(c.get("pontos", 0))
		if str(c.get("etapa", "")) == "concluida":
			feito += int(c.get("pontos", 0))
	var entrega := int(feito * 100 / float(total)) if total > 0 else 100
	var qualidade := maxi(0, 100 - bugs * int(d["penalidade_bug"]))
	var sat := 0
	var membros: Array = e.get("membros", [])
	for m: Dictionary in membros:
		sat += int(m["satisfacao"])
	sat = int(sat / float(maxi(1, membros.size())))
	var soma := entrega * int(d["peso_entrega"]) + qualidade * int(d["peso_qualidade"]) + sat * int(d["peso_satisfacao"])
	var pesos := int(d["peso_entrega"]) + int(d["peso_qualidade"]) + int(d["peso_satisfacao"])
	return clampi(int(soma / float(maxi(1, pesos))), 0, 100)


static func remover(e: Dictionary, cards: Array, membro_id: String, motivo: String, dia: int) -> void:
	var m := membro(e, membro_id)
	if m.is_empty():
		return
	for codigo in (m["atividades"] as Array).duplicate():
		var c := card_por_codigo(cards, str(codigo))
		if not c.is_empty():
			liberar(e, c)
			c["etapa"] = "a_fazer" if int(c.get("progresso", 0)) == 0 else "andamento"
	(e["membros"] as Array).erase(m)
	(e["saidas"] as Array).append({"id": membro_id, "nome": str(m["nome"]), "motivo": motivo, "dia": dia})
