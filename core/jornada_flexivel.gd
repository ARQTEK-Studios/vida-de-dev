class_name JornadaFlexivel
extends RefCounted
## Jornada V2 (ADR 0034): o expediente não fecha sozinho no horário.
## Hora extra é só o tempo efetivamente trabalhado depois do fim da jornada.

const FLAG := "jornada_flexivel_v2"


static func ativa() -> bool:
	return MotorD20.habilitado(FLAG)


static func estado(s: GameState) -> Dictionary:
	if s == null:
		return {}
	if not s.trabalho.has("jornada_flexivel") or not s.trabalho["jornada_flexivel"] is Dictionary:
		s.trabalho["jornada_flexivel"] = {"dias": {}, "minutos_extra_hoje": 0}
	return s.trabalho["jornada_flexivel"]


static func decisao_pendente(s: GameState) -> bool:
	if not ativa() or s == null or s.emprego.is_empty() or not Trabalho.dia_util(s):
		return false
	var j: Dictionary = s.trabalho.get("jornada", {})
	if j.is_empty() or int(j.get("dia", 0)) != s.dia:
		return false
	return bool(j.get("iniciou", false)) and not bool(j.get("fechada", false)) \
		and str(j.get("fase", "")) in ["quadro", "concluido", "justificativa"] \
		and s.minuto >= int(Trabalho.horario(s)["fim"]) and s.minuto < GameClock.FIM_DIA \
		and not bool(j.get("hora_extra", false)) and not bool(j.get("escolheu_fim", false))


static func em_hora_extra(s: GameState) -> bool:
	if not ativa() or s == null:
		return false
	var j: Dictionary = s.trabalho.get("jornada", {})
	return bool(j.get("hora_extra", false)) and not bool(j.get("fechada", false))


static func limite_acoes(s: GameState) -> int:
	if em_hora_extra(s):
		return GameClock.FIM_DIA
	return int(Trabalho.horario(s)["fim"])


static func continuar(s: GameState) -> Array[String]:
	if not decisao_pendente(s):
		return []
	var j: Dictionary = s.trabalho["jornada"]
	j["hora_extra"] = true
	j["escolheu_fim"] = true
	j["extra_consecutiva"] = int(j.get("extra_consecutiva", 0))
	Trabalho._nota(s, "Você continuou depois do horário. O relógio segue até 23:00.")
	return ["trabalho_atualizado"]


static func encerrar(s: GameState) -> Array[String]:
	if s == null or s.emprego.is_empty():
		return []
	var j: Dictionary = s.trabalho.get("jornada", {})
	if j.is_empty() or not bool(j.get("iniciou", false)) or bool(j.get("fechada", false)):
		return []
	if str(j.get("fase", "")) in ["desafio", "daily", "justificativa", "onboarding", "interrupcao"]:
		Trabalho._nota(s, "Termine a ação em andamento antes de encerrar.")
		return []
	j["escolheu_fim"] = true
	Trabalho._fechar_dia(s)
	return ["trabalho_atualizado"]


## Multiplicador em centésimos: 100 = 1,00x. Configurável no JSON.
static func multiplicador_centesimos(minutos_ja_feitos: int) -> int:
	var cfg: Dictionary = RpgSocial.dados().get("desgaste_hora_extra", {})
	if minutos_ja_feitos < 120:
		return int(cfg.get("ate_2h", 100))
	if minutos_ja_feitos < 240:
		return int(cfg.get("ate_4h", 125))
	return int(cfg.get("acima_4h", 150))


static func aplicar_multiplicador(valor: int, minutos_ja_feitos: int) -> int:
	if valor == 0:
		return 0
	var m := multiplicador_centesimos(minutos_ja_feitos)
	var sinal := 1 if valor > 0 else -1
	return sinal * int((absi(valor) * m + 50) / 100.0)


## Desgaste de trabalho em hora extra. Pausa, almoço e recuperação não passam por aqui.
## O multiplicador vale só na faixa dos minutos extras desta ação, sem repetir o custo base.
static func desgastar_trabalho(s: GameState, energia: int, estresse: int, minutos: int = 0) -> Dictionary:
	if not em_hora_extra(s):
		return {"energia": energia, "estresse": estresse}
	var j: Dictionary = s.trabalho["jornada"]
	var ja := int(j.get("extra_consecutiva", 0))
	var extra := minutos_extra_da_acao(s, minutos)
	if extra <= 0:
		return {
			"energia": aplicar_multiplicador(energia, ja),
			"estresse": aplicar_multiplicador(estresse, ja),
		}
	return {
		"energia": aplicar_faixas(energia, ja, extra),
		"estresse": aplicar_faixas(estresse, ja, extra),
	}


static func minutos_extra_da_acao(s: GameState, minutos: int) -> int:
	if minutos <= 0 or s == null:
		return 0
	var fim := int(Trabalho.horario(s)["fim"])
	var inicio_acao := s.minuto
	var fim_acao := mini(s.minuto + minutos, GameClock.FIM_DIA)
	if fim_acao <= fim:
		return 0
	return fim_acao - maxi(inicio_acao, fim)


## Média ponderada dos multiplicadores nas faixas atravessadas pela ação.
static func aplicar_faixas(valor: int, ja: int, extra: int) -> int:
	if valor == 0 or extra <= 0:
		return valor
	var soma := 0
	var cursor := ja
	var resto := extra
	while resto > 0:
		var m := multiplicador_centesimos(cursor)
		var teto := 120 if cursor < 120 else (240 if cursor < 240 else cursor + resto)
		var fatia := mini(resto, maxi(1, teto - cursor))
		soma += fatia * m
		cursor += fatia
		resto -= fatia
	var sinal := 1 if valor > 0 else -1
	@warning_ignore("integer_division")
	return sinal * int((absi(valor) * soma + extra * 50) / (extra * 100))


static func registrar_trabalho(s: GameState, minutos: int, inicio_acao := -1) -> void:
	if minutos <= 0 or s == null:
		return
	var j: Dictionary = s.trabalho.get("jornada", {})
	if not bool(j.get("hora_extra", false)):
		return
	if inicio_acao < 0:
		inicio_acao = s.minuto - minutos
	var fim := int(Trabalho.horario(s)["fim"])
	var fim_acao := inicio_acao + minutos
	var extra := 0
	if fim_acao > fim:
		extra = fim_acao - maxi(inicio_acao, fim)
	if extra <= 0:
		return
	j["extra_consecutiva"] = int(j.get("extra_consecutiva", 0)) + extra
	var d := estado(s)
	d["minutos_extra_hoje"] = int(d.get("minutos_extra_hoje", 0)) + extra
	var chave := str(s.dia)
	var dias: Dictionary = d.get("dias", {})
	var dia: Dictionary = dias.get(chave, {"minutos": 0, "valor_hora": 0, "salario": 0})
	# Cada intervalo guarda o valor-hora da época; um reajuste posterior não o reescreve.
	var faixas := BancoHoras.faixas_de(dia)
	var valor := BancoHoras.valor_hora_de(s)
	var salario := int(s.emprego.get("salario", 0))
	BancoHoras.somar_faixa(faixas, extra, valor, salario)
	dia["faixas"] = faixas
	dia["minutos"] = int(dia.get("minutos", 0)) + extra
	if int(dia.get("valor_hora", 0)) <= 0:
		dia["salario"] = salario
		dia["valor_hora"] = valor
	dias[chave] = dia
	d["dias"] = dias


## Almoço ou pausa interrompe a sequência. As horas já feitas no dia permanecem.
static func quebrar_sequencia(s: GameState) -> void:
	if s == null:
		return
	var j: Dictionary = s.trabalho.get("jornada", {})
	if j.is_empty():
		return
	j["extra_consecutiva"] = 0


static func zerar_dia(s: GameState) -> void:
	if s == null or not s.trabalho.has("jornada_flexivel"):
		return
	s.trabalho["jornada_flexivel"]["minutos_extra_hoje"] = 0
