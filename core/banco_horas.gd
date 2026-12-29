class_name BancoHoras
extends RefCounted
## Banco de horas e fechamento mensal (ADR 0034). Dados opcionais em trabalho.banco_horas.

const FLAG := "banco_horas_v1"
const TIPOS := ["entrar_tarde", "sair_cedo", "folga_parcial", "folga_dia"]


static func ativa() -> bool:
	return MotorD20.habilitado(FLAG)


static func estado(s: GameState) -> Dictionary:
	if s == null:
		return {}
	if not s.trabalho.has("banco_horas") or not s.trabalho["banco_horas"] is Dictionary:
		s.trabalho["banco_horas"] = {
			"saldo_minutos": 0,
			"reservado_minutos": 0,
			"conjuntos": {},
			"solicitacoes": {},
			"sequencia": 0,
			"fechamentos": {},
		}
	return s.trabalho["banco_horas"]


static func horas_regulares(s: GameState, mes: int = -1) -> int:
	if s != null:
		var banco: Variant = s.trabalho.get("banco_horas", {})
		if banco is Dictionary:
			var forcado := int((banco as Dictionary).get("horas_regulares", 0))
			if forcado > 0:
				return forcado
	if s == null or s.emprego.is_empty():
		return 160
	var indice := mes if mes >= 0 else Calendario.indice_mes(s.dia)
	var inicio := Calendario.inicio_mes(indice)
	var fim := Calendario.fim_mes(indice)
	var minutos := 0
	var h := Trabalho.horario(s)
	var jornada := maxi(0, int(h["fim"]) - int(h["inicio"]))
	for dia in range(inicio, fim + 1):
		if Trabalho.dia_util_em(s, dia):
			minutos += jornada
	return maxi(1, int(minutos / 60.0))


static func valor_hora_de(s: GameState) -> int:
	if s == null or s.emprego.is_empty():
		return 0
	var salario := int(s.emprego.get("salario", 0))
	var horas := horas_regulares(s)
	if horas <= 0:
		return 0
	return int(salario / float(horas))


## Intervalos de hora extra com o valor-hora registrado na época. Registros antigos viram uma faixa.
static func faixas_de(registro: Dictionary) -> Array:
	if registro.get("faixas") is Array and not (registro["faixas"] as Array).is_empty():
		return (registro["faixas"] as Array).duplicate(true)
	var minutos := int(registro.get("minutos", 0))
	if minutos <= 0:
		return []
	return [{"minutos": minutos, "valor_hora": int(registro.get("valor_hora", 0)), "salario": int(registro.get("salario", 0))}]


static func somar_faixa(faixas: Array, minutos: int, valor_hora: int, salario: int) -> void:
	if minutos <= 0:
		return
	for f: Dictionary in faixas:
		if int(f["valor_hora"]) == valor_hora and int(f.get("salario", 0)) == salario:
			f["minutos"] = int(f["minutos"]) + minutos
			return
	faixas.append({"minutos": minutos, "valor_hora": valor_hora, "salario": salario})


static func pagamento_conjunto(c: Dictionary, critico: bool) -> int:
	var faixas := faixas_de(c)
	var base := 0
	for f: Dictionary in faixas:
		base += int(f["minutos"]) * int(f["valor_hora"])
	return pagamento_centavos(base, 1, critico)


static func minutos_pendentes(s: GameState) -> int:
	var total := 0
	var conjuntos: Dictionary = estado(s).get("conjuntos", {})
	for id: Variant in conjuntos:
		var c: Dictionary = conjuntos[id]
		if str(c.get("status", "")) in ["pendente", "pendente_proximo"]:
			total += int(c.get("minutos", 0))
	return total


static func consolidar_mes(s: GameState, mes: int) -> Dictionary:
	if s == null or not ativa() or not JornadaFlexivel.ativa():
		return {}
	var d := estado(s)
	var chave_mes := str(mes)
	var fechamentos: Dictionary = d.get("fechamentos", {})
	if fechamentos.has(chave_mes):
		var existente := str(fechamentos[chave_mes])
		return (d["conjuntos"] as Dictionary).get(existente, {})
	var dias: Dictionary = JornadaFlexivel.estado(s).get("dias", {})
	var minutos := 0
	var valor := 0
	var salario := int(s.emprego.get("salario", 0)) if not s.emprego.is_empty() else 0
	var inicio := Calendario.inicio_mes(mes)
	var fim := Calendario.fim_mes(mes)
	var faixas: Array = []
	var chaves: Array = dias.keys()
	chaves.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a) < int(b))
	for chave: Variant in chaves:
		var dia := int(chave)
		if dia < inicio or dia > fim:
			continue
		var info: Dictionary = dias[chave]
		minutos += int(info.get("minutos", 0))
		for f: Dictionary in faixas_de(info):
			somar_faixa(faixas, int(f["minutos"]), int(f["valor_hora"]), int(f.get("salario", 0)))
	# Horas que falharam no ciclo anterior voltam como pendentes legítimas.
	for id: Variant in (d["conjuntos"] as Dictionary):
		var antigo: Dictionary = d["conjuntos"][id]
		if str(antigo.get("status", "")) in ["pendente", "pendente_proximo"] and int(antigo.get("mes", -1)) < mes \
				and not bool(antigo.get("reagendado", false)):
			minutos += int(antigo.get("minutos", 0))
			for f: Dictionary in faixas_de(antigo):
				somar_faixa(faixas, int(f["minutos"]), int(f["valor_hora"]), int(f.get("salario", 0)))
			antigo["reagendado"] = true
			antigo["status"] = "reavaliado"
	if minutos <= 0:
		return {}
	for f: Dictionary in faixas:
		if int(f["valor_hora"]) <= 0:
			f["valor_hora"] = valor_hora_de(s)
			f["salario"] = salario
	valor = int(faixas[0]["valor_hora"])
	salario = int(faixas[0].get("salario", salario))
	d["sequencia"] = int(d.get("sequencia", 0)) + 1
	var id_novo := "he:%d:%d" % [mes, int(d["sequencia"])]
	var conjunto := {
		"id": id_novo,
		"mes": mes,
		"minutos": minutos,
		"valor_hora": valor,
		"salario": salario,
		"faixas": faixas,
		"status": "pendente",
		"pago": false,
		"historico": [{"dia": s.dia, "evento": "agendado", "minutos": minutos}],
		"reuniao_dia": s.dia,
	}
	(d["conjuntos"] as Dictionary)[id_novo] = conjunto
	fechamentos[chave_mes] = id_novo
	d["fechamentos"] = fechamentos
	return conjunto


static func conjunto_aberto(s: GameState) -> Dictionary:
	var conjuntos: Dictionary = estado(s).get("conjuntos", {})
	for id: Variant in conjuntos:
		var c: Dictionary = conjuntos[id]
		if str(c.get("status", "")) == "pendente":
			return c
	return {}


static func reuniao_pendente(s: GameState) -> bool:
	if not ativa() or not RpgSocial.ativa() or s == null:
		return false
	return not conjunto_aberto(s).is_empty()


static func pagamento_centavos(minutos: int, valor_hora: int, critico: bool) -> int:
	var cfg: Dictionary = RpgSocial.dados().get("pagamento", {})
	if critico:
		@warning_ignore("integer_division")
		return int((minutos * valor_hora * int(cfg.get("critico", 2))) / 60)
	var num := int(cfg.get("sucesso_num", 3))
	var den := maxi(1, int(cfg.get("sucesso_den", 2)))
	@warning_ignore("integer_division")
	return int((minutos * valor_hora * num) / (60 * den))


static func negociar_fechamento(s: GameState, dado_teste := 0) -> Dictionary:
	if not ativa() or not RpgSocial.ativa():
		return {"ok": false, "motivo": "desligado"}
	var c := conjunto_aberto(s)
	if c.is_empty():
		return {"ok": false, "motivo": "sem_conjunto"}
	var id_roll := "hora_extra:%s" % str(c["id"])
	if str(c.get("status", "")) != "pendente":
		return {"ok": false, "motivo": "ja_avaliado"}
	var r := RpgSocial.rolar(s, id_roll, "hora_extra", [], dado_teste)
	if not bool(r.get("ok", false)):
		return r
	if bool(c.get("avaliado", false)):
		return {"ok": true, "repetida": true, "conjunto": c.duplicate(true), "tentativa": r["tentativa"], "mensagem": str(c.get("mensagem", ""))}
	var t: Dictionary = r["tentativa"]
	var resultado := str(t["resultado"])
	c["avaliado"] = true
	c["resultado"] = resultado
	c["tentativa_id"] = str(t["id"])
	var hist: Array = c.get("historico", [])
	hist.append({"dia": s.dia, "evento": resultado, "dado": int(t["dado"]), "dificuldade": int(t["dificuldade"])})
	c["historico"] = hist
	var mensagem := RpgSocial.mensagem(s, resultado, str(t["id"]))
	match resultado:
		"falha_critica":
			c["status"] = "pendente_proximo"
			c["avaliado"] = true
			mensagem = "Parabéns pelo seu comprometimento! O financeiro avaliará essas horas no próximo ciclo."
		"falha":
			c["status"] = "banco"
			var d := estado(s)
			d["saldo_minutos"] = int(d.get("saldo_minutos", 0)) + int(c["minutos"])
		"sucesso", "sucesso_critico":
			if bool(c.get("pago", false)):
				return {"ok": true, "repetida": true, "conjunto": c.duplicate(true), "mensagem": mensagem}
			var valor := pagamento_conjunto(c, resultado == "sucesso_critico")
			Banco.registrar(s, valor, "Horas extras · %s" % str(s.emprego.get("empresa", "")), "hora_extra")
			c["pago"] = true
			c["pago_centavos"] = valor
			c["status"] = "pago"
		_:
			pass
	c["mensagem"] = mensagem
	(estado(s)["conjuntos"] as Dictionary)[str(c["id"])] = c
	return {"ok": true, "repetida": bool(r.get("repetida", false)), "conjunto": c.duplicate(true), "tentativa": t, "mensagem": mensagem, "eventos": ["banco_atualizado", "trabalho_atualizado"]}


static func solicitar(s: GameState, tipo: String, dia: int, minutos: int, dado_teste := 0) -> Dictionary:
	if not ativa() or not RpgSocial.ativa():
		return {"ok": false, "motivo": "desligado"}
	if not TIPOS.has(tipo) or dia < s.dia or minutos <= 0:
		return {"ok": false, "motivo": "invalida"}
	var d := estado(s)
	var id := "bh:%s:%d:%d" % [tipo, dia, minutos]
	var sols: Dictionary = d.get("solicitacoes", {})
	if sols.has(id):
		var antiga: Dictionary = sols[id]
		return {"ok": true, "repetida": true, "solicitacao": antiga.duplicate(true),
			"tentativa": RpgSocial.tentativa(s, str(antiga.get("tentativa_id", id))),
			"mensagem": str(antiga.get("mensagem", ""))}
	var disponivel := int(d.get("saldo_minutos", 0)) - int(d.get("reservado_minutos", 0))
	if disponivel < minutos:
		return {"ok": false, "motivo": "saldo", "mensagem": "Saldo insuficiente no banco de horas."}
	var r := RpgSocial.rolar(s, id, "banco_horas", [], dado_teste)
	if not bool(r.get("ok", false)):
		return r
	var t: Dictionary = r["tentativa"]
	var resultado := str(t["resultado"])
	var aprovado := resultado in ["sucesso", "sucesso_critico"]
	var pedido := {
		"id": id, "tipo": tipo, "dia": dia, "minutos": minutos,
		"resultado": resultado, "aprovado": aprovado, "debitado": false,
		"tentativa_id": str(t["id"]), "mensagem": RpgSocial.mensagem_banco(resultado),
	}
	if aprovado:
		# Um débito só. A reserva acompanha o pedido até o dia passar, sem tirar o saldo de novo.
		d["saldo_minutos"] = int(d["saldo_minutos"]) - minutos
		pedido["debitado"] = true
	sols[id] = pedido
	d["solicitacoes"] = sols
	return {"ok": true, "repetida": false, "solicitacao": pedido.duplicate(true), "tentativa": t, "mensagem": pedido["mensagem"]}


static func cobre(s: GameState, dia: int, minuto: int = -1) -> bool:
	if not ativa() or s == null:
		return false
	var sols: Dictionary = estado(s).get("solicitacoes", {})
	for id: Variant in sols:
		var p: Dictionary = sols[id]
		if not bool(p.get("aprovado", false)) or int(p.get("dia", 0)) != dia:
			continue
		var tipo := str(p.get("tipo", ""))
		if tipo == "folga_dia":
			return true
		if minuto < 0:
			return true
		var h := Trabalho.horario(s)
		if tipo == "entrar_tarde" and minuto < int(h["inicio"]) + int(p["minutos"]):
			return true
		if tipo == "sair_cedo" and minuto >= int(h["fim"]) - int(p["minutos"]):
			return true
		if tipo == "folga_parcial":
			return true
	return false


static func ao_novo_dia(s: GameState) -> Array[String]:
	var eventos: Array[String] = []
	if s == null or s.emprego.is_empty():
		return eventos
	if JornadaFlexivel.ativa():
		JornadaFlexivel.zerar_dia(s)
	if not ativa():
		return eventos
	var mes_ontem := Calendario.indice_mes(s.dia - 1)
	var mes_hoje := Calendario.indice_mes(s.dia)
	if mes_hoje != mes_ontem:
		var c := consolidar_mes(s, mes_ontem)
		if not c.is_empty():
			eventos.append("trabalho_atualizado")
	# Consome reserva do dia anterior já cumprido.
	var d := estado(s)
	var sols: Dictionary = d.get("solicitacoes", {})
	for id: Variant in sols:
		var p: Dictionary = sols[id]
		if bool(p.get("aprovado", false)) and bool(p.get("debitado", false)) and not bool(p.get("consumido", false)) \
				and int(p.get("dia", 0)) < s.dia:
			d["reservado_minutos"] = maxi(0, int(d.get("reservado_minutos", 0)) - int(p["minutos"]))
			p["consumido"] = true
	return eventos
