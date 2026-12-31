class_name NegociacaoSalarial
extends RefCounted
## Negociação Salarial V1 (ADR 0035). Usa o motor social do D20 e guarda o histórico no
## próprio contrato. O novo salário só entra na folha do próximo ciclo mensal.

const CAMINHO := "res://data/carreira/negociacao_salarial_v1.json"
const CHAVE := "negociacao_salarial"

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		_dados = MotorD20._inteiros(lido) if lido is Dictionary else {}
	return _dados


static func ativa() -> bool:
	return RpgSocial.ativa() and MotorD20.habilitado("negociacao_salarial_v1")


static func texto(chave: String) -> String:
	return str(dados().get("textos", {}).get(chave, chave))


static func estado(s: GameState) -> Dictionary:
	if s == null or s.emprego.is_empty():
		return {}
	var e: Variant = s.emprego.get(CHAVE, {})
	return e if e is Dictionary else {}


static func historico(s: GameState) -> Array:
	return estado(s).get("historico", [])


static func ultima(s: GameState) -> Dictionary:
	var h := historico(s)
	return h[-1] if not h.is_empty() else {}


static func pendente(s: GameState) -> Dictionary:
	var p: Variant = estado(s).get("reajuste_pendente", {})
	return p if p is Dictionary else {}


static func contrato_id(s: GameState) -> String:
	var id := str(s.emprego.get("candidatura", ""))
	return id if not id.is_empty() else "emprego_atual"


static func proxima_disponivel(s: GameState) -> int:
	var u := ultima(s)
	if u.is_empty():
		return s.dia
	return int(u["dia"]) + int(dados().get("cooldown_dias", 90))


## Leitura para a interface. Não grava nada.
static func resumo(s: GameState) -> Dictionary:
	if s == null or s.emprego.is_empty():
		return {"disponivel": false, "motivo": "Sem contrato ativo."}
	var u := ultima(s)
	var proxima := proxima_disponivel(s)
	var motivo := ""
	if not ativa():
		motivo = "Negociação salarial desligada."
	elif Consequencias.encerrado(s):
		motivo = "A partida terminou."
	elif s.dia < int(s.emprego.get("inicio_dia", 1)):
		motivo = "O contrato ainda não começou."
	elif int(s.emprego.get("salario", 0)) <= 0:
		motivo = "Contrato sem salário registrado."
	elif s.dia < proxima:
		motivo = "Nova solicitação em %s." % Calendario.formatar(proxima)
	elif not pendente(s).is_empty():
		motivo = "Já existe um reajuste aguardando vigência."
	elif Promocoes.ativa() and not Promocoes.proposta(s).is_empty():
		motivo = Promocoes.texto("bloqueio_salario")
	return {
		"disponivel": motivo.is_empty(),
		"motivo": motivo,
		"salario": int(s.emprego.get("salario", 0)),
		"ultima": u,
		"proxima": proxima,
		"pendente": pendente(s),
	}


# ---------- Vigência ----------

## Primeiro mês de folha depois do ciclo corrente e de qualquer folha já criada para o contrato.
static func mes_de_vigencia(s: GameState) -> int:
	var ultimo := maxi(Banco.mes_de(s.dia), Banco.mes_de(int(s.emprego.get("inicio_dia", s.dia))))
	var id := str(s.emprego.get("candidatura", ""))
	for folha: Dictionary in s.folhas:
		if str(folha.get("candidatura", "")) == id:
			ultimo = maxi(ultimo, int(folha.get("mes", ultimo)))
	if s.emprego.has("folha_ate_mes"):
		ultimo = maxi(ultimo, int(s.emprego["folha_ate_mes"]))
	return ultimo + 1


static func primeiro_pagamento(s: GameState, mes: int) -> int:
	var regra := str(s.emprego.get("pagamento", "dia_10"))
	if regra == "clt":
		return Calendario.dia_no_mes(mes, 15)
	return Banco._dia_pj(mes + 1, regra, Feriados.pais(s))


## Chamado pela folha antes de criar cada mês. Vale mesmo se a flag for desligada depois.
static func aplicar_vigencia(s: GameState, mes: int) -> bool:
	var p := pendente(s)
	if p.is_empty() or mes < int(p["mes"]):
		return false
	var novo := int(p["salario"])
	if novo > int(s.emprego.get("salario", 0)):
		s.emprego["salario"] = novo
	for item: Dictionary in historico(s):
		if str(item.get("id", "")) == str(p["id"]):
			item["aplicado"] = true
	if p.has("promocao"):
		Promocoes.aplicar_vigencia(s, p)
	estado(s).erase("reajuste_pendente")
	return true


# ---------- Teto e orçamento ----------

static func tipo_empresa(s: GameState) -> String:
	var vaga := GeradorVagas.vaga(s, str(s.emprego.get("vaga", "")))
	var tipo := str(vaga.get("tipo", ""))
	if GeradorVagas.TIPOS.has(tipo):
		return tipo
	var e := Linkadao.empresa_da_vaga({"empresa": str(s.emprego.get("empresa", "")), "empresa_id": str(s.emprego.get("empresa_id", ""))})
	return CatalogoLinkadao.tipo_da_empresa(e) if not e.is_empty() else ""


## Teto do cargo em centavos, pela faixa existente e pelo multiplicador do tipo de empresa.
## Devolve 0 quando o cargo não tem faixa conhecida.
static func teto(s: GameState) -> int:
	var cargo_id := str(Carreira.contrato(s, contrato_id(s)).get("cargo_id", ""))
	var faixa: Array = CatalogoCargos.cargo(cargo_id).get("salario", [])
	if faixa.size() < 2:
		return 0
	var tipo := tipo_empresa(s)
	var mult := 1.0
	if not tipo.is_empty():
		mult = float(GeradorVagas.TIPOS[tipo]["salario"])
	elif Catalogo.vaga(str(s.emprego.get("vaga", ""))).is_empty():
		# Origem desconhecida: usa o maior multiplicador existente para não cortar abaixo da faixa possível.
		for t: Dictionary in GeradorVagas.TIPOS.values():
			mult = maxf(mult, float(t["salario"]))
	var fator := snappedf(float(faixa[1]) * mult, 0.01)
	return Catalogo.salario_da_vaga({"salario": fator}, s.regiao_grupo, s.regiao_lugar)


static func orcamento(s: GameState) -> int:
	var d := Empresas.derivados(s)
	return int(d["orcamento"]) if d.has("orcamento") else -1


static func _limite_orcamento(s: GameState) -> int:
	var indice := orcamento(s)
	if indice < 0:
		return -1
	for f: Dictionary in dados().get("limite_orcamento", []):
		if indice <= int(f["ate"]):
			return int(f["percentual_maximo"])
	return -1


# ---------- Modificadores ----------

static func indicadores(s: GameState) -> Dictionary:
	var r := {}
	var trabalho_do_contrato := _trabalho_do_contrato(s)
	r["confianca"] = int(s.trabalho.get("confianca", 60)) if trabalho_do_contrato else 60
	if trabalho_do_contrato and s.trabalho.has("eventos_dinamicos"):
		r["desempenho"] = EventosDinamicos.reputacao_atual(s)
	if trabalho_do_contrato and s.trabalho.get("sprint") is Dictionary:
		var ind := QuadroSprint.indicadores(s.trabalho["sprint"])
		if bool(s.trabalho["sprint"].get("equipe", false)):
			ind = QuadroSprint.indicadores({"tarefas": (s.trabalho["sprint"]["tarefas"] as Array).filter(func(c): return not bool(c.get("equipe", false)))})
		if int(ind["esforco"]) > 0:
			r["retrabalho"] = int(float(ind["retrabalho"]) * 100.0 / float(ind["esforco"]))
	var orc := orcamento(s)
	if orc >= 0:
		r["financeiro"] = orc
	return r


static func _trabalho_do_contrato(s: GameState) -> bool:
	return str(s.trabalho.get("vinculo", "")) == str(s.emprego.get("candidatura", "emprego"))


static func modificadores(s: GameState, argumento: String) -> Array:
	var ind := indicadores(s)
	var lista: Array = []
	var cfg: Dictionary = dados().get("modificadores", {})
	for chave: String in cfg:
		if not ind.has(chave):
			continue
		for f: Dictionary in cfg[chave].get("faixas", []):
			if int(ind[chave]) <= int(f["ate"]):
				if int(f["valor"]) != 0:
					lista.append({"nome": chave, "valor": int(f["valor"])})
				break
	var peso: Dictionary = dados().get("peso_argumento", {})
	for a: Dictionary in dados().get("argumentos", []):
		if str(a["id"]) != argumento or not ind.has(str(a["indicador"])):
			continue
		var v := int(ind[str(a["indicador"])])
		if v >= int(a["bom_desde"]):
			lista.append({"nome": "argumento", "valor": int(peso.get("bom", 0))})
		elif v <= int(a["ruim_ate"]):
			lista.append({"nome": "argumento", "valor": int(peso.get("ruim", 0))})
	return lista


# ---------- Conversa ----------

static func _id_proximo(s: GameState) -> String:
	return "negociacao_salarial:%s:%d" % [contrato_id(s), int(estado(s).get("total", 0)) + 1]


static func _escolha(s: GameState, chave: String, lista: Array) -> String:
	if lista.is_empty():
		return ""
	return str(lista[posmod(hash("%d|%s" % [s.semente, chave]), lista.size())])


static func abertura(s: GameState) -> String:
	var a: Dictionary = dados().get("abertura", {})
	return str(a.get(str(s.emprego.get("chefe", "")), a.get("padrao", "")))


## Opções em ordem determinística, sem indicar qual pesa mais.
static func opcoes(s: GameState) -> Array:
	var pj := str(s.emprego.get("contrato", "")).begins_with("PJ")
	var lista: Array = []
	for a: Dictionary in dados().get("argumentos", []):
		lista.append({"id": str(a["id"]), "texto": str(a.get("texto_pj" if pj else "texto", a["texto"]))})
	var chave := _id_proximo(s)
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return hash("%d|%s|%s" % [s.semente, chave, x["id"]]) < hash("%d|%s|%s" % [s.semente, chave, y["id"]]))
	return lista


static func percentual_texto(antes: int, depois: int) -> String:
	if antes <= 0 or depois <= antes:
		return "0%"
	var decimos := roundi(float(depois - antes) * 1000.0 / float(antes))
	if decimos == 0:
		return "menos de 0,1%"
	var inteiro := int(decimos / 10.0)
	var resto := decimos % 10
	return "%d%%" % inteiro if resto == 0 else "%d,%d%%" % [inteiro, resto]


static func _resposta(s: GameState, id: String, categoria: String, antes: int, depois: int) -> String:
	var grupo: Dictionary = dados().get("respostas", {}).get(categoria, {})
	var lista: Array = (grupo.get("geral", []) as Array).duplicate()
	var chefe := str(s.emprego.get("chefe", ""))
	for f in grupo.get(chefe, []):
		lista.append(f)
		lista.append(f)
	var fala := _escolha(s, id + "|fala", lista).replace("{percentual}", percentual_texto(antes, depois))
	var ctx: Dictionary = dados().get("contexto_empresa", {})
	var tipo := tipo_empresa(s)
	var empresa: Dictionary = ctx.get(tipo, ctx.get("padrao", {}))
	var extra := str(empresa.get("aprovado" if depois > antes else "negado", ""))
	if categoria in ["falha_critica", "no_teto"]:
		extra = ""
	var orc := orcamento(s)
	var fin: Dictionary = dados().get("contexto_financeiro", {})
	if orc >= 0 and orc <= 44:
		extra = str(fin.get("baixo", extra))
	elif orc >= 65 and depois > antes:
		extra = str(fin.get("alto", extra))
	return fala if extra.is_empty() else "%s %s" % [fala, extra]


# ---------- Execução ----------

static func negociar(s: GameState, argumento: String = "", dado_teste := 0) -> Dictionary:
	var r := resumo(s)
	if not bool(r["disponivel"]):
		var u := ultima(s)
		return {"ok": false, "motivo": str(r["motivo"]), "repetida": not u.is_empty(), "resultado": u}
	var ids: Array[String] = []
	for o: Dictionary in opcoes(s):
		ids.append(str(o["id"]))
	if argumento.is_empty() and not ids.is_empty():
		argumento = ids[0]
	if argumento not in ids:
		return {"ok": false, "motivo": "Resposta inválida."}
	# Garante a folha do ciclo corrente com o salário antigo antes de agendar o novo.
	Banco._garantir_folhas(s)
	if not _trabalho_do_contrato(s):
		Trabalho.preparar(s)
	var id := _id_proximo(s)
	var extras := modificadores(s, argumento)
	var rolagem := RpgSocial.rolar(s, id, "salario", extras, dado_teste)
	if not bool(rolagem.get("ok", false)):
		return rolagem
	var t: Dictionary = rolagem["tentativa"]
	var resultado := str(t["resultado"])
	var antes := int(s.emprego["salario"])
	var pct := int(dados().get("reajuste_percentual", {}).get(resultado, 0))
	var limite := _limite_orcamento(s)
	var pct_efetivo := mini(pct, limite) if limite >= 0 else pct
	var depois := roundi(antes * (100 + pct_efetivo) / 100.0) if pct_efetivo > 0 else antes
	var limite_cargo := teto(s)
	if limite_cargo > 0 and depois > limite_cargo:
		depois = maxi(antes, limite_cargo)
	depois = maxi(antes, depois)
	var categoria := resultado
	var desejado := roundi(antes * (100 + pct) / 100.0)
	if pct > 0 and depois == antes:
		categoria = "no_teto"
	elif pct > 0 and depois < desejado:
		categoria = "limitado"
	var delta_confianca := 0
	if resultado == "falha_critica" and not bool(rolagem.get("repetida", false)):
		delta_confianca = int(dados().get("confianca_falha_critica", -3))
		Trabalho._confianca(s, delta_confianca)
	var registro := {
		"id": id, "dia": s.dia, "argumento": argumento, "resultado": resultado, "categoria": categoria,
		"salario_antes": antes, "salario_depois": depois, "percentual_pedido": pct,
		"teto": limite_cargo, "confianca": delta_confianca, "modificadores": extras,
		"fala": _resposta(s, id, categoria, antes, depois), "aplicado": false,
	}
	if not s.emprego.has(CHAVE):
		s.emprego[CHAVE] = {"total": 0, "historico": []}
	var e: Dictionary = s.emprego[CHAVE]
	if depois > antes:
		var mes := mes_de_vigencia(s)
		registro["mes"] = mes
		registro["vigencia_dia"] = Calendario.inicio_mes(mes)
		registro["pagamento_dia"] = primeiro_pagamento(s, mes)
		e["reajuste_pendente"] = {"id": id, "salario": depois, "mes": mes, "vigencia_dia": registro["vigencia_dia"]}
	t["mensagem"] = registro["fala"]
	s.d20["tentativas"][id]["mensagem"] = registro["fala"]
	RpgSocial.estado(s)["rolagens"][id]["mensagem"] = registro["fala"]
	e["total"] = int(e.get("total", 0)) + 1
	var h: Array = e["historico"]
	h.append(registro)
	while h.size() > int(dados().get("historico_maximo", 12)):
		h.pop_front()
	return {"ok": true, "repetida": false, "tentativa": t, "resultado": registro, "mensagem": registro["fala"],
		"eventos": ["salario_negociado"]}
