class_name ContinuidadeExpediente
extends RefCounted
## Ciclo contínuo do expediente (ADR 0039): atividades, release, deploy e refinamento.
## Dados opcionais em s.trabalho["continuidade"], criados só com a flag ligada.


static func ativa() -> bool:
	return EnergiaAtividade.ativa()


static func ciclo_ativo(s: GameState) -> bool:
	return s != null and ativa() and Releases.ativa(s) and QuadroSprint.corrida(s.trabalho.get("sprint", {}))


static func cfg() -> Dictionary:
	return EnergiaAtividade.dados()["ciclo"]


static func texto(chave: String, valores: Dictionary = {}) -> String:
	return EnergiaAtividade.texto(chave, valores)


static func estado(s: GameState) -> Dictionary:
	if s == null:
		return {}
	return s.trabalho.get("continuidade", {})


static func garantir(s: GameState) -> Dictionary:
	if not s.trabalho.has("continuidade"):
		s.trabalho["continuidade"] = {"refinamentos": [], "backlog": [], "historico": [], "sequencia": 0}
	return s.trabalho["continuidade"]


static func _numero(s: GameState) -> int:
	return int(s.trabalho.get("sprint_numero", 1))


static func refinamentos_da_sprint(s: GameState) -> Array:
	var lista: Array = []
	for r: Dictionary in estado(s).get("refinamentos", []):
		if int(r.get("sprint", 0)) == _numero(s):
			lista.append(r)
	return lista


static func ciclo(s: GameState) -> int:
	return int(s.trabalho.get("sprint", {}).get("ciclo", 1))


static func id_refinamento(s: GameState) -> String:
	return "refinamento:%s:%d:%d" % [str(s.trabalho.get("vinculo", "")), _numero(s), ciclo(s)]


static func registro(s: GameState, id: String) -> Dictionary:
	for r: Dictionary in estado(s).get("refinamentos", []):
		if str(r.get("id", "")) == id:
			return r
	return {}


static func pendentes(s: GameState) -> int:
	var n := 0
	for c: Dictionary in s.trabalho.get("sprint", {}).get("tarefas", []):
		if QuadroSprint.eh_deploy(c):
			continue
		if str(c.get("etapa", "")) != "concluida":
			n += 1
	return n


static func quadro_vazio(s: GameState) -> bool:
	return pendentes(s) == 0


static func incidente(s: GameState) -> Dictionary:
	if not EventosDinamicos.ativa(s):
		return {}
	var d := EventosDinamicos.estado(s)
	for id in d.get("ordem", []):
		var ev: Dictionary = d["eventos"][id]
		if str(ev["tipo"]) == "incidente" and str(ev["estado"]) == "aberto":
			return ev
	return {}


## Bug conhecido sem card no quadro travaria a release. Devolve o card ao quadro.
static func sincronizar(s: GameState) -> void:
	if not ciclo_ativo(s):
		return
	var e := Releases.estado_entrega(s)
	if e.is_empty() or not (e.get("pendente", {}) as Dictionary).is_empty():
		return
	var r := Releases.atual(s)
	if r.is_empty() or str(r["estado"]) not in ["em_desenvolvimento", "em_preparacao", "pronta_para_deploy", "falha_publicacao"]:
		return
	if not quadro_vazio(s) or Releases.motivo_qualidade(r).is_empty():
		return
	var sprint: Dictionary = s.trabalho["sprint"]
	var tarefas: Array = sprint["tarefas"]
	for b: Dictionary in r["bugs_conhecidos"]:
		var codigo := str(b["codigo"])
		var card := EventosDinamicos._card(s, codigo)
		if card.is_empty():
			var fid := str(b["feature"])
			if QuadroSprint.feature(sprint, fid).is_empty():
				(sprint["features"] as Array).append({"id": fid, "nome": EventosDinamicos.nome_feature(s, fid),
					"pontos": int(b["quantidade"]), "inicio_dia": s.dia, "prazo_dia": int(sprint["fim_dia"])})
			tarefas.append({"id": tarefas.size(), "codigo": codigo, "feature": fid, "tipo": "bug",
				"titulo": str(b["titulo"]), "origem": -1, "origem_codigo": "", "origem_tentativa": -1,
				"pontos": int(b["quantidade"]), "etapa": "a_fazer", "bugs": 0, "tentativas": 0, "variante": 0, "bug": false})
		else:
			card["etapa"] = "a_fazer"
			card.erase("resultado_aplicado")
		Trabalho._nota(s, texto("bug_orfao", {"codigo": codigo}))
	Releases.sincronizar(s)


static func dependencia_pendente(s: GameState, card: Dictionary) -> String:
	var dep := str(card.get("depende", ""))
	if dep.is_empty():
		return ""
	var outro := EventosDinamicos._card(s, dep)
	if outro.is_empty() or str(outro.get("etapa", "")) == "concluida":
		return ""
	return dep


static func motivo_card(s: GameState, card: Dictionary) -> String:
	var delegado := EquipeExpediente.motivo_card(s, card)
	if not delegado.is_empty():
		return delegado
	var dep := dependencia_pendente(s, card)
	if not dep.is_empty():
		return texto("dependencia", {"codigo": dep})
	return EnergiaAtividade.motivo(s, EnergiaAtividade.custo_card(s, card))


# ---------- Capacidade ----------

## Capacidade que ainda cabe até o fim da sprint, depois do refinamento e da próxima release.
static func capacidade_restante(s: GameState, descontar_refinamento := true) -> Dictionary:
	var sprint: Dictionary = s.trabalho["sprint"]
	var h := Trabalho.horario(s)
	var inicio := int(h["inicio"])
	var fim := int(h["fim"])
	var j: Dictionary = s.trabalho.get("jornada", {})
	var agora := s.minuto + (int(cfg()["minutos_refinamento"]) if descontar_refinamento else 0)
	var hoje := maxi(0, fim - maxi(agora, inicio))
	if not bool(j.get("almoco", false)):
		hoje = maxi(0, hoje - QuadroSprint.MINUTOS_ALMOCO)
	var livres: Array[int] = [hoje]
	for dia in range(s.dia + 1, int(sprint["fim_dia"]) + 1):
		if Trabalho.dia_util_em(s, dia):
			livres.append(maxi(0, fim - inicio - Trabalho.DURACAO_DAILY - QuadroSprint.MINUTOS_ALMOCO))
	var rcfg := Releases.dados()
	var reserva := int(rcfg["tempos"]["preparar"]) + int(rcfg["estrategias"]["direto"]["tempo"])
	for i in range(livres.size() - 1, -1, -1):
		var tirar := mini(livres[i], reserva)
		livres[i] -= tirar
		reserva -= tirar
	var minutos := 0
	var blocos := 0
	for m in livres:
		minutos += m
		blocos += int(m / float(QuadroSprint.MINUTOS_BLOCO))
	var referencia := QuadroSprint.DIAS_SPRINT * (540 - Trabalho.DURACAO_DAILY - QuadroSprint.MINUTOS_ALMOCO)
	var pontos := clampi(roundi(float(QuadroSprint.CAPACIDADE * minutos) / float(referencia)), 0, QuadroSprint.CAPACIDADE)
	if blocos == 0:
		pontos = 0
	elif pontos == 0:
		pontos = 1
	return {"pontos": pontos, "blocos": blocos, "minutos": minutos}


static func pontos_backlog(s: GameState) -> int:
	var n := 0
	for item: Dictionary in estado(s).get("backlog", []):
		n += int(item["card"].get("pontos", 0))
	return n


# ---------- Ação contextual ----------

static func custo_refinamento(s: GameState) -> int:
	return EnergiaAtividade.efetivo(s, EnergiaAtividade.custo("refinamento"), int(cfg()["minutos_refinamento"]))


static func _acao(tipo: String, descricao: String, motivo := "", custo := 0) -> Dictionary:
	return {"tipo": tipo, "rotulo": texto(tipo), "descricao": descricao, "motivo": motivo, "custo": custo}


static func _impedimento_release(s: GameState, r: Dictionary) -> String:
	var e := Releases.estado_entrega(s)
	if int(r.get("adiada_ate", 0)) > s.dia:
		return texto("impedimento_adiada")
	if Releases._tentativas_hoje(r, "deploy", s.dia) >= int(Releases.dados()["limites"]["tentativas_deploy_por_dia"]):
		return texto("impedimento_limite")
	if not (e["correcao"] as Dictionary).is_empty():
		return texto("impedimento_correcao")
	return ""


## Próximo passo quando o quadro está vazio. Vazio se ainda há trabalho.
static func acao_contextual(s: GameState) -> Dictionary:
	if not ciclo_ativo(s) or not quadro_vazio(s):
		return {}
	var e := Releases.estado_entrega(s)
	var r := Releases.atual(s)
	if e.is_empty() or r.is_empty():
		return {}
	var ev := incidente(s)
	if not ev.is_empty():
		var a := _acao("investigar_incidente", texto("desc_incidente", {"severidade": str(ev["severidade"])}))
		a["evento"] = str(ev["id"])
		return a
	var st := str(r["estado"])
	if st in ["falha_publicacao", "rollback_concluido"] or not (e["correcao"] as Dictionary).is_empty() \
			or (st == "em_sustentacao" and not bool(r.get("rollback_liberado", true))):
		return _acao("continuar_recuperacao", texto("desc_recuperacao"))
	if st in ["em_desenvolvimento", "em_preparacao", "pronta_para_deploy"]:
		var n := (r["tickets"] as Array).size() + (r["correcoes"] as Array).size()
		if n > 0:
			var a := _acao("preparar_deploy", texto("desc_deploy", {"n": n, "versao": str(r["versao"])}))
			var impedido := _impedimento_release(s, r)
			if not impedido.is_empty() and _limite_refinamento(s).is_empty():
				a["descricao"] = texto("desc_impedido", {"motivo": impedido})
				var alt := _acao_refinamento(s, "")
				alt["rotulo"] = texto("refinar_backlog")
				a["alternativa"] = alt
			elif not impedido.is_empty() and not backlog(s).is_empty():
				var proximo: Dictionary = backlog(s)[0]["card"]
				a["descricao"] = impedido + " " + texto("desc_release", {"versao": str(r["versao"]),
					"codigo": str(proximo["codigo"]), "titulo": str(proximo["titulo"])})
			return a
		return _acao_refinamento(s, texto("desc_sem_release"))
	if st in ["publicada", "em_sustentacao"]:
		if Releases.motivo_nova_release(s).is_empty():
			return _acao("continuar_recuperacao", texto("desc_recuperacao"))
		var soltos := Releases.tickets_sem_release(s)
		if soltos > 0:
			var a := _acao("preparar_deploy", texto("desc_deploy", {"n": soltos, "versao": str(r["versao"])}))
			a["abrir_ciclo"] = true
			return a
		return _acao_refinamento(s, texto("desc_refinamento"))
	return {}


static func backlog(s: GameState) -> Array:
	return estado(s).get("backlog", [])


static func concluidas(s: GameState) -> int:
	var n := 0
	for c: Dictionary in s.trabalho.get("sprint", {}).get("tarefas", []):
		if str(c.get("tipo", "atividade")) == "atividade" and str(c.get("etapa", "")) == "concluida":
			n += 1
	return n


## Um ciclo só vale se houve atividade concluída desde o refinamento anterior.
static func ciclo_valido(s: GameState) -> bool:
	var feitos := refinamentos_da_sprint(s)
	var base := 0
	if not feitos.is_empty():
		var ultimo: Dictionary = feitos[-1]
		base = int(ultimo.get("concluidas", 0))
	return concluidas(s) > base


static func proximo_objetivo(s: GameState) -> String:
	var data := GameClock.formatar_data_compacta(int(s.trabalho["sprint"]["fim_dia"]) + 1)
	if backlog(s).is_empty():
		return texto("desc_proxima", {"data": data})
	var c: Dictionary = backlog(s)[0]["card"]
	return texto("desc_backlog", {"codigo": str(c["codigo"]), "titulo": str(c["titulo"]), "data": data})


static func _limite_refinamento(s: GameState) -> String:
	if not registro(s, id_refinamento(s)).is_empty():
		return proximo_objetivo(s)
	if not ciclo_valido(s):
		return texto("desc_ciclo") + " " + proximo_objetivo(s)
	var cap := capacidade_restante(s)
	if (int(cap["pontos"]) == 0 or _so_backlog(s)) and not backlog(s).is_empty():
		return proximo_objetivo(s)
	return ""


static func _so_backlog(s: GameState) -> bool:
	var r := Releases.atual(s)
	return str(r.get("estado", "")) in ["em_desenvolvimento", "em_preparacao", "pronta_para_deploy"] \
		and not ((r.get("tickets", []) as Array).is_empty() and (r.get("correcoes", []) as Array).is_empty())


static func _acao_refinamento(s: GameState, descricao: String) -> Dictionary:
	var limite := _limite_refinamento(s)
	if not limite.is_empty():
		return {"tipo": "aguardar", "rotulo": "", "descricao": limite, "motivo": limite, "custo": 0}
	var custo := custo_refinamento(s)
	var motivo := Releases.bloqueio(s, int(cfg()["minutos_refinamento"]), EnergiaAtividade.custo("refinamento"))
	return _acao("iniciar_refinamento", descricao, motivo, custo)


static func refinamento_disponivel(s: GameState) -> Dictionary:
	var a := acao_contextual(s)
	if str(a.get("tipo", "")) == "iniciar_refinamento":
		return a
	if a.has("alternativa"):
		return a["alternativa"]
	return {}


# ---------- Proposta ----------

static func _faixa(s: GameState) -> String:
	var nivel := QuadroSprint.nivel_do_emprego(s)
	if (cfg()["estimativas"] as Dictionary).has(nivel):
		return nivel
	return "acima"


static func _hash(v: Variant) -> int:
	return JSON.stringify(v).sha256_text().substr(0, 8).hex_to_int()


static func _categorias(s: GameState) -> Array:
	var r := Releases.atual(s)
	var c: Dictionary = r.get("cenario", {})
	var e := Releases.estado_entrega(s)
	var perfil := str(EventosDinamicos._perfil(s)["id"])
	var lista: Array = []
	if int(c.get("divida", 0)) >= 2:
		lista.append_array(["divida", "refatoracao"])
	if int(c.get("cobertura", 100)) < 70:
		lista.append("testes")
	if not (r.get("correcoes", []) as Array).is_empty() or not (e.get("producao", {}).get("bugs", []) as Array).is_empty():
		lista.append("correcao")
	var faixa := _faixa(s)
	if faixa in ["senior", "acima"]:
		lista.append("arquitetura")
	for k in EnergiaAtividade.dados()["perfis"].get(perfil, []):
		lista.append(k)
	for k in ["funcionalidade", "melhoria", "divida", "refatoracao", "seguranca", "performance", "testes", "correcao", "manutencao"]:
		lista.append(k)
	if Responsabilidades.ativa():
		lista = Responsabilidades.categorias(Responsabilidades.cargo_atual(s)) + lista
	var unicas: Array = []
	for k in lista:
		if faixa in ["estagiario", "junior"] and str(k) in ["arquitetura", "refatoracao"]:
			continue
		if not unicas.has(k):
			unicas.append(k)
	return unicas


static func proposta(s: GameState) -> Dictionary:
	var id := id_refinamento(s)
	var h := _hash([s.semente, id])
	var cats := _categorias(s)
	var usadas: Array = []
	for r: Dictionary in refinamentos_da_sprint(s):
		usadas.append(str(r["categoria"]))
	var livres: Array = []
	for k in cats:
		if not usadas.has(k):
			livres.append(k)
	if livres.is_empty():
		livres = cats
	# As primeiras categorias refletem o contexto; o sorteio fica entre elas.
	var topo := mini(4, livres.size())
	var principal := str(livres[posmod(h, topo)])
	var secundaria := ""
	for i in livres.size():
		var k := str(livres[posmod(h + 1 + i, livres.size())])
		if k != principal and k != "arquitetura":
			secundaria = k
			break
	if secundaria.is_empty():
		secundaria = "manutencao" if principal != "manutencao" else "testes"
	var faixa := _faixa(s)
	var est: Array = cfg()["estimativas"][faixa]
	var pontos := int(est[posmod(h >> 4, est.size())])
	var cenario: Dictionary = Releases.atual(s).get("cenario", {})
	if int(cenario.get("complexidade", 0)) >= 3 and pontos < 13 and faixa != "estagiario":
		pontos = _passo(pontos, 1)
	var stack := DesafiosTrabalho.stack(s)
	var alvos: Array = EnergiaAtividade.dados()["alvos"].get(stack, EnergiaAtividade.dados()["alvos"]["back"])
	var nivel := QuadroSprint.nivel_do_emprego(s)
	if CatalogoCargos.eh_novo(nivel):
		alvos = EnergiaAtividade.dados()["alvos_cargo"].get(nivel, alvos)
	if Responsabilidades.ativa():
		alvos = Responsabilidades.alvos(Responsabilidades.especialidade_atual(s))
	var alvo := str(alvos[posmod(h >> 8, alvos.size())])
	var alvo2 := str(alvos[posmod((h >> 8) + 1, alvos.size())])
	var cap := capacidade_restante(s)
	if _so_backlog(s):
		cap = {"pontos": 0, "blocos": 0, "minutos": 0}
	return {"id": id, "categoria": principal, "alvo": alvo, "pontos": pontos,
		"secundaria": secundaria, "alvo2": alvo2, "pontos2": int(cfg()["secundaria"][faixa]),
		"capacidade": cap, "perfil": EventosDinamicos._perfil(s), "stack": stack, "nivel": nivel}


static func _passo(pontos: int, delta: int) -> int:
	var i := QuadroSprint.FIBONACCI.find(pontos)
	if i < 0:
		return pontos
	return int(QuadroSprint.FIBONACCI[clampi(i + delta, 0, QuadroSprint.FIBONACCI.size() - 2)])


static func categoria(id: String) -> Dictionary:
	return EnergiaAtividade.dados()["categorias"].get(id, {})


static func _f(modelo: String, valores: Dictionary) -> String:
	if valores.has("alvo"):
		var alvo := str(valores["alvo"])
		var artigo := alvo.get_slice(" ", 0)
		var contracoes: Dictionary = EnergiaAtividade.dados()["contracoes"]
		for prep: String in contracoes:
			var formas: Dictionary = contracoes[prep]
			if formas.has(artigo):
				modelo = modelo.replace("%s {alvo}" % prep, "%s %s" % [str(formas[artigo]), alvo.substr(artigo.length() + 1)])
	for k in valores:
		modelo = modelo.replace("{%s}" % str(k), str(valores[k]))
	return modelo


static func abertura(s: GameState, p: Dictionary) -> String:
	var cat := categoria(str(p["categoria"]))
	var r := Releases.atual(s)
	var chave := "abertura" if bool(r.get("publicada", false)) else "abertura_sem_deploy"
	return texto(chave, {"pedido": _f(str(cat["pedido"]), {"alvo": p["alvo"]}), "pontos": int(p["pontos"])})


static func aparte(s: GameState, p: Dictionary) -> String:
	var cap := int(p["capacidade"]["pontos"])
	var v := {"categoria": str(categoria(str(p["categoria"]))["nome"]), "empresa": str(s.emprego.get("empresa", "")),
		"perfil": str(p["perfil"]["nome"]), "extra": str(categoria(str(p["secundaria"]))["nome"]),
		"pontos_extra": int(p["pontos2"]), "capacidade": cap}
	return texto("aparte" if cap > 0 else "aparte_zero", v)


static func opcoes() -> Array:
	var lista: Array = []
	for o: Dictionary in EnergiaAtividade.dados()["opcoes"]:
		lista.append({"id": str(o["id"]), "texto": str(o["texto"])})
	return lista


static func _opcao(id: String) -> Dictionary:
	for o: Dictionary in EnergiaAtividade.dados()["opcoes"]:
		if str(o["id"]) == id:
			return o
	return {}


## Motor social do RPG Social, sem depender da flag rpg_social_v1.
static func previa_social(s: GameState, opcao_id: String, p: Dictionary) -> Dictionary:
	var o := _opcao(opcao_id)
	var extras: Array = []
	if (o.get("favoravel", []) as Array).has(str(p["categoria"])):
		extras.append({"nome": str(categoria(str(p["categoria"]))["nome"]), "valor": int(cfg()["modificador_contexto"])})
	var pv := RpgSocial.previa(s, "po", extras)
	pv["interacao"] = "refinamento"
	pv["dificuldade"] = int(cfg()["dificuldade_social"])
	var sucessos := 0
	for face in range(1, 21):
		if str(MotorD20.calcular_social(pv, face)["resultado"]) in ["sucesso", "sucesso_critico"]:
			sucessos += 1
	pv["faces_sucesso"] = sucessos
	pv["probabilidade"] = sucessos * 5
	return pv


# ---------- Execução ----------

static func refinar(s: GameState, id: String, opcao_id: String, dado_teste := 0) -> Dictionary:
	if not ciclo_ativo(s):
		return {"ok": false, "motivo": texto("indisponivel")}
	var existente := registro(s, id)
	if not existente.is_empty():
		return {"ok": true, "repetida": true, "resultado": existente.duplicate(true), "eventos": []}
	Releases.sincronizar(s)
	var a := refinamento_disponivel(s)
	if a.is_empty() or id != id_refinamento(s):
		return {"ok": false, "motivo": texto("indisponivel")}
	if not str(a["motivo"]).is_empty():
		return {"ok": false, "motivo": str(a["motivo"])}
	var o := _opcao(opcao_id)
	if o.is_empty() or dado_teste < 0 or dado_teste > 20:
		return {"ok": false, "motivo": texto("opcao_invalida")}
	var p := proposta(s)
	var so_backlog := _so_backlog(s)
	var rolagem: Dictionary = {}
	var resultado := "sucesso"
	if not bool(o.get("sem_rolagem", false)):
		var pv := previa_social(s, opcao_id, p)
		var dado := dado_teste if dado_teste > 0 else MotorD20.sortear(s.semente, id)
		rolagem = pv.duplicate(true)
		rolagem.erase("ok")
		rolagem.merge(MotorD20.calcular_social(pv, dado), true)
		resultado = str(rolagem["resultado"])
	var sucesso := resultado in ["sucesso", "sucesso_critico"]
	var efeito: Dictionary = o["sucesso" if sucesso else "falha"]
	var delta := int(efeito.get("estimativa", 0))
	if resultado == "sucesso_critico":
		delta -= 1
	elif resultado == "falha_critica":
		delta += 1
	var pontos := _passo(int(p["pontos"]), delta)
	var pontos2 := _passo(int(p["pontos2"]), int(efeito.get("extra", 0)))
	var com_secundaria := bool(efeito.get("secundaria", true))

	var d := garantir(s)
	var sprint: Dictionary = s.trabalho["sprint"]
	var minutos := int(cfg()["minutos_refinamento"])
	var reg := {"id": id, "sprint": _numero(s), "ciclo": ciclo(s), "dia": s.dia, "minuto": s.minuto,
		"duracao": minutos, "opcao": opcao_id, "resultado": resultado, "rolagem": rolagem,
		"categoria": str(p["categoria"]), "nome": _f(str(categoria(str(p["categoria"]))["ticket"]), {"alvo": p["alvo"]}),
		"pontos_propostos": int(p["pontos"]), "pontos": pontos, "secundaria": str(p["secundaria"]) if com_secundaria else "",
		"pontos2": pontos2 if com_secundaria else 0, "capacidade": (p["capacidade"] as Dictionary).duplicate(),
		"quadro": [], "backlog": [], "retomados": 0, "concluidas": concluidas(s), "release": "",
		"fala": _f(str(efeito["fala"]), {"pontos": pontos})}
	(d["refinamentos"] as Array).append(reg)

	var livre := int(p["capacidade"]["pontos"])
	var blocos := int(p["capacidade"]["blocos"])
	var fora: Dictionary = {}
	# O backlog existente entra antes de trabalho novo.
	var restante: Array = []
	for item: Dictionary in d["backlog"]:
		var c: Dictionary = item["card"]
		var pts := int(c["pontos"])
		if not so_backlog and pts <= livre and blocos > 0 and not fora.has(str(c.get("depende", ""))):
			c["ciclo"] = ciclo(s) + 1
			var f: Dictionary = item["feature"]
			f["inicio_dia"] = s.dia
			f["prazo_dia"] = QuadroSprint._dias_uteis_a_partir(s, s.dia, int(QuadroSprint.DIAS_ESTIMATIVA.get(int(f["pontos"]), 1)))
			EventosDinamicos._inserir(s, item)
			livre -= pts
			blocos -= 1
			reg["retomados"] = int(reg["retomados"]) + 1
			(reg["quadro"] as Array).append({"codigo": str(c["codigo"]), "pontos": pts})
		else:
			fora[str(c["codigo"])] = true
			restante.append(item)
	d["backlog"] = restante

	var itens: Array = []
	if int(reg["retomados"]) == 0 or (livre > 0 and blocos > 0):
		itens = _gerar(s, d, str(p["categoria"]), str(p["alvo"]), pontos)
		if com_secundaria:
			itens.append_array(_gerar(s, d, str(p["secundaria"]), str(p["alvo2"]), pontos2))
	for item: Dictionary in itens:
		var c: Dictionary = item["card"]
		var pts := int(c["pontos"])
		var dep := str(c.get("depende", ""))
		if not so_backlog and pts <= livre and blocos > 0 and not fora.has(dep):
			c["ciclo"] = ciclo(s) + 1
			EventosDinamicos._inserir(s, item)
			livre -= pts
			blocos -= 1
			(reg["quadro"] as Array).append({"codigo": str(c["codigo"]), "pontos": pts})
		else:
			fora[str(c["codigo"])] = true
			(d["backlog"] as Array).append(item)
			(reg["backlog"] as Array).append({"codigo": str(c["codigo"]), "pontos": pts})

	if not so_backlog and EquipeExpediente.ativa(s):
		EquipeExpediente.refinar(s, reg)
	if not (reg["quadro"] as Array).is_empty():
		sprint["ciclo"] = ciclo(s) + 1
		var nova := Releases.abrir_ciclo(s, int(sprint["ciclo"]))
		reg["release"] = str(nova.get("versao", ""))
	var energia_antes := s.energia
	var eventos := Trabalho.gastar_tempo_entrega(s, minutos, EnergiaAtividade.custo("refinamento"), int(cfg()["estresse_refinamento"]))
	reg["energia"] = energia_antes - s.energia
	Trabalho._nota(s, " ".join(resumo(reg)))
	Releases.sincronizar(s)
	eventos.append("trabalho_atualizado")
	return {"ok": true, "repetida": false, "resultado": reg.duplicate(true), "eventos": eventos}


static func _gerar(s: GameState, d: Dictionary, cat_id: String, alvo: String, pontos: int) -> Array:
	var cat := categoria(cat_id)
	d["sequencia"] = int(d["sequencia"]) + 1
	var seq := int(d["sequencia"])
	var numero := _numero(s)
	var fid := "F-R%d" % seq
	var prazo := QuadroSprint._dias_uteis_a_partir(s, s.dia, int(QuadroSprint.DIAS_ESTIMATIVA[pontos]))
	var f := {"id": fid, "nome": _f(str(cat["ticket"]), {"alvo": alvo}), "pontos": pontos, "inicio_dia": s.dia, "prazo_dia": prazo}
	var divisao: Array = QuadroSprint.DIVISOES[pontos]
	var etapas: Array = cat["etapas"]
	var itens: Array = []
	var anterior := ""
	for k in divisao.size():
		var codigo := "R-%d.%02d" % [seq, k + 1]
		var c := {"id": 0, "codigo": codigo, "feature": fid, "tipo": "atividade",
			"titulo": _f(str(etapas[k % etapas.size()]), {"alvo": alvo}), "pontos": int(divisao[k]),
			"etapa": "a_fazer", "bugs": 0, "tentativas": 0, "variante": posmod(s.semente + seq + k, 3),
			"bug": false, "categoria": cat_id, "origem_refinamento": numero}
		# O segundo ticket depende do primeiro; os demais seguem em paralelo.
		if k == 1:
			c["depende"] = anterior
		anterior = codigo
		itens.append({"card": c, "feature": f.duplicate(true)})
	if Responsabilidades.ativa():
		Responsabilidades.aplicar_refinamento(s, itens, cat_id, alvo, seq)
	return itens


static func resumo(reg: Dictionary) -> Array[String]:
	var linhas: Array[String] = []
	for chave in ["quadro", "backlog"]:
		var lista: Array = reg.get(chave, [])
		if lista.is_empty():
			continue
		var pts := 0
		for x: Dictionary in lista:
			pts += int(x["pontos"])
		linhas.append(texto("resumo_" + chave, {"n": lista.size(), "pontos": pts}))
	if int(reg.get("retomados", 0)) > 0:
		linhas.append(texto("resumo_retomado", {"n": int(reg["retomados"])}))
	if not str(reg.get("release", "")).is_empty():
		linhas.append(texto("resumo_release", {"versao": str(reg["release"])}))
	return linhas


## Efeito técnico ao concluir um ticket refinado.
static func concluir_card(s: GameState, card: Dictionary) -> void:
	if not ativa() or not card.has("origem_refinamento"):
		return
	var sprint: Dictionary = s.trabalho["sprint"]
	var fid := str(card.get("feature", ""))
	for c: Dictionary in sprint["tarefas"]:
		if str(c.get("feature", "")) == fid and str(c.get("tipo", "")) == "atividade" and str(c.get("etapa", "")) != "concluida":
			return
	match str(card.get("categoria", "")):
		"divida":
			EventosDinamicos._divida(s, -1)
		"refatoracao":
			if not EventosDinamicos.ativa(s):
				EventosDinamicos._divida(s, -1)
		"testes":
			EventosDinamicos._cobertura(s, 5)


## Meta original da sprint: tickets refinados durante a sprint não derrubam a meta.
static func meta_original(sprint: Dictionary) -> bool:
	for c: Dictionary in sprint.get("tarefas", []):
		if c.has("ciclo") or Equipe.fora_da_meta(c):
			continue
		if str(c.get("tipo", "atividade")) not in ["bug", QuadroSprint.TIPO_DEPLOY] and str(c.get("etapa", "")) != "concluida":
			return false
	return true


static func encerrar_sprint(s: GameState, sprint: Dictionary, pend: Dictionary, proximo_inicio: int) -> Dictionary:
	if not s.trabalho.has("continuidade"):
		if not ativa():
			return pend
		garantir(s)
	var d := estado(s)
	var numero := _numero(s)
	for c: Dictionary in sprint.get("tarefas", []):
		if str(c.get("etapa", "")) == "concluida" and not QuadroSprint.eh_deploy(c):
			(d["historico"] as Array).append({"sprint": numero, "codigo": str(c.get("codigo", "")),
				"titulo": str(c.get("titulo", "")), "pontos": int(c.get("pontos", 0)), "tipo": str(c.get("tipo", "atividade"))})
	while (d["historico"] as Array).size() > 200:
		(d["historico"] as Array).pop_front()
	var cards: Array = pend.get("cards", [])
	var features: Array = pend.get("features", [])
	for c: Dictionary in cards:
		c.erase("ciclo")
	var plano := QuadroSprint.calcular_capacidade(s, proximo_inicio)
	var livre := int(plano["capacidade"])
	var blocos := int(plano["blocos"])
	for c: Dictionary in cards:
		if bool(c.get("equipe", false)):
			continue
		livre -= int(c.get("pontos", 1))
		blocos -= 1
	var restante: Array = []
	var fora: Dictionary = {}
	for item: Dictionary in d["backlog"]:
		var c: Dictionary = (item["card"] as Dictionary).duplicate(true)
		var pts := int(c.get("pontos", 1))
		if pts > livre or blocos <= 0 or fora.has(str(c.get("depende", ""))):
			fora[str(c["codigo"])] = true
			restante.append(item)
			continue
		livre -= pts
		blocos -= 1
		cards.append(c)
		var f: Dictionary = (item["feature"] as Dictionary).duplicate(true)
		f["inicio_dia"] = proximo_inicio
		f["prazo_dia"] = QuadroSprint._dias_uteis_a_partir(s, proximo_inicio, int(QuadroSprint.DIAS_ESTIMATIVA.get(int(f["pontos"]), 1)))
		var tem := false
		for outra: Dictionary in features:
			if str(outra["id"]) == str(f["id"]):
				tem = true
		if not tem:
			features.append(f)
	d["backlog"] = restante
	pend["cards"] = cards
	pend["features"] = features
	return pend
