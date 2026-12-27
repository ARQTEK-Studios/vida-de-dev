extends RefCounted
## Prévia e execução confirmada das atividades. O consumo em si continua em
## Consequencias.cuidar: Banco registra o custo e Simulation avança o relógio.
## A confirmação é transitória e só pode ser usada uma vez.

const CatalogoAtividades = preload("res://core/catalogo_autocuidado.gd")


static func interrupcao(s: GameState) -> String:
	if Consequencias.encerrado(s):
		return "Partida encerrada."
	if Progressao.gate_pendente(s):
		return "A distribuição inicial de habilidades está pendente."
	if not s.emprego.is_empty() and Trabalho.dia_util(s):
		var j: Dictionary = s.trabalho.get("jornada", {})
		var a: Dictionary = j.get("agenda_daily", {})
		if not bool(j.get("fechada", false)):
			var status := str(a.get("status", ""))
			if (status == "em_andamento" and str(j.get("fase", "")) == "daily") or (bool(a.get("alerta", false)) and status == "convocada"):
				return "Há uma daily pendente."
	if Trabalho.decisao_entrada_pendente(s):
		return "Há uma decisão pendente sobre o expediente."
	return ""


static func previa(s: GameState, id: String, bloqueio_externo := "") -> Dictionary:
	var d := CatalogoAtividades.obter(s, id)
	if d.is_empty():
		return {}
	var situacao := CatalogoAtividades.situacao(s, id, bloqueio_externo)
	d["estado"] = situacao["estado"]
	d["motivo"] = situacao["motivo"]
	d["dia"] = s.dia
	d["partida"] = s.get_instance_id()
	d["usada"] = false
	d["indicadores"] = []
	d["avisos"] = []
	if bool(d["aprovada"]):
		var regra: Dictionary = Consequencias.CUIDADOS[id]
		var valores := {"energia": s.energia, "humor": s.humor, "estresse": s.estresse}
		var nomes := {"energia": "Energia", "humor": "Humor", "estresse": "Estresse"}
		var indicadores: Array = []
		for chave in ["energia", "humor", "estresse"]:
			var antes := int(valores[chave])
			var delta := int(regra[chave])
			indicadores.append({"chave": chave, "nome": nomes[chave], "antes": antes, "delta": delta, "depois": clampi(antes + delta, 0, 100)})
		d["indicadores"] = indicadores
		var minutos := int(d["minutos"])
		var avisos: Array[String] = []
		if s.minuto + minutos > GameClock.FIM_DIA:
			avisos.append("O relógio para às 23:00.")
		var ate := Estudos.minutos_ate_evento(s, minutos)
		if ate < minutos:
			avisos.append("Há um evento obrigatório às %s. A atividade mantém a duração vigente." % GameClock.formatar_hora(s.minuto + ate))
		var pendente := interrupcao(s)
		if not pendente.is_empty():
			avisos.append(pendente)
		if id == "terapia":
			avisos.append("Reduz em até 1 dia os contadores de burnout e de AVC.")
		if id == "pet":
			avisos.append("Na casa, o cuidado com cães e gatos também reduz a falta de atenção do pet.")
		d["avisos"] = avisos
	return d


## Valida e consome a confirmação. Devolve "" quando a execução pode seguir.
## A interface chama Game, que executa pelo caminho único de gravação.
static func validar(s: GameState, confirmacao: Dictionary, bloqueio_externo := "") -> String:
	if confirmacao.is_empty() or bool(confirmacao.get("usada", true)):
		return "Esta confirmação já foi encerrada."
	confirmacao["usada"] = true
	if int(confirmacao.get("partida", 0)) != s.get_instance_id():
		return "A partida mudou. Selecione a atividade novamente."
	var id := str(confirmacao.get("id", ""))
	var atual := previa(s, id, bloqueio_externo)
	if atual.is_empty():
		return "Ação inválida."
	if str(atual["estado"]) != "disponivel":
		return str(atual["motivo"])
	if int(confirmacao.get("dia", -1)) != s.dia:
		return "O dia mudou. Confirme a atividade novamente."
	for chave in ["custo", "minutos"]:
		if int(confirmacao.get(chave, -1)) != int(atual.get(chave, -2)):
			return "Os valores mudaram. Confirme a atividade novamente."
	var antes: Array = confirmacao.get("indicadores", [])
	var agora: Array = atual.get("indicadores", [])
	if antes != agora:
		return "Os indicadores mudaram. Confira os novos valores e confirme novamente."
	return ""
