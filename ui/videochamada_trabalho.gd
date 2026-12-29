extends Control
## Expediente V2 (ADR 0025): adaptador das reuniões do expediente para a Videochamada V3.
## Cobre onboarding, daily, conversa sobre ausência/atraso (1:1 com o gestor) e a "call
## rapidinha" do colega. Lê o estado, monta participantes e Paper Doll, e emite as mesmas
## ações de antes (agir → Game.acao_trabalho → Trabalho). Regras, penalidades, relógio e
## transições continuam em Trabalho, AgendaTrabalho e Game.
signal agir(acao: String, valor: int)
signal salario_encerrado

const FASES := ["onboarding", "daily", "justificativa", "interrupcao"]
const CENA_V3 := "res://ui/videochamada_v3/videochamada_v3.tscn"
## Mesma rotina de enquadramento da Entrevista V2 (escala inteira do busto).
const ENTREVISTA := "res://scenes/entrevista/entrevista.gd"
const TAMANHO := Vector2(844, 390)

var _v3: VideochamadaV3
var _figuras: Dictionary = {} # id do quadro -> FiguraPersonagem
var _conteudo: Dictionary = {}
var _fase := ""
var _chave := ""
## Negociação salarial (ADR 0035): mesma chamada, sem passar pelas fases do expediente.
var _salario := false
var _resultado_salario: Dictionary = {}
## Promoção (ADR 0038): reaproveita o modo de chamada fora do expediente.
var _promocao := ""
## Refinamento (ADR 0039): id do refinamento aberto.
var _refinamento := ""
## Só para verificadores: face fixa do D20 oculto. Zero usa o sorteio da partida.
var dado_teste := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_v3 = load(CENA_V3).instantiate()
	_v3.name = "VideochamadaV3"
	_v3.fonte_ui = load(UiTheme.CAMINHO_FONTE_TEXTO) # antes de entrar na árvore
	add_child(_v3)
	_v3.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_v3.resposta_escolhida.connect(_ao_escolher)
	_v3.microfone_alterado.connect(func(ligado: bool): _v3.definir_microfone("voce", ligado))
	_v3.camera_alterada.connect(func(ligada: bool): _v3.definir_camera("voce", ligada))
	_v3.encerrar_solicitado.connect(_pedir_encerrar)
	_v3.encerramento_confirmado.connect(_encerrar_confirmado)
	# Autoload pelo caminho: o teste de núcleo carrega este script sem a árvore do jogo.
	var jogo := get_node_or_null("/root/Game")
	if jogo != null:
		jogo.tempo_mudou.connect(_tick)


static func trata(fase: String) -> bool:
	return fase in FASES


func _jogo() -> Node:
	return get_node_or_null("/root/Game")


func chamada() -> VideochamadaV3:
	return _v3


## O cabeçalho acompanha o relógio da partida (parado durante a reunião).
func _tick(s: GameState) -> void:
	if _salario:
		return
	if s != null and is_visible_in_tree() and not _conteudo.is_empty():
		_v3.definir_horario(GameClock.formatar_hora(s.minuto), int(_conteudo["minutos"]))


## Monta a reunião da fase atual. Só reconstrói quando a reunião muda: o foco, a rolagem e
## a fala em curso sobrevivem a eventos que não mudam a conversa.
func atualizar() -> void:
	var jogo := _jogo()
	var s: GameState = jogo.state if jogo != null else null
	if s == null:
		return
	var j: Dictionary = s.trabalho.get("jornada", {})
	_fase = str(j.get("fase", ""))
	if not trata(_fase):
		_chave = ""
		return
	var participantes := participantes_da_fase(s)
	var c := conteudo(s)
	var chave := str([_fase, s.dia, c, participantes, s.personagem])
	if EnergiaAtividade.ativa():
		chave += str(s.energia)
	if chave == _chave:
		return
	_chave = chave
	_conteudo = c
	_v3.configurar(str(c["tipo"]), str(s.emprego.get("empresa", "Empresa")), GameClock.formatar_hora(s.minuto), int(c["minutos"]), participantes)
	_figuras.clear()
	for p in participantes:
		_montar_figura(str(p["id"]), p["aparencia"], str(p.get("expressao", "")))
	_v3.definir_microfone("voce", _v3.microfone_ligado())
	_v3.definir_camera("voce", _v3.camera_ligada())
	var opcoes: Array = []
	for i in c["respostas"].size():
		opcoes.append({"id": str(i), "texto": str(c["respostas"][i])})
	if EnergiaAtividade.ativa():
		_opcoes_com_energia(s, opcoes)
	_v3.mostrar_turno(str(c["falante"]), str(c["texto"]), opcoes, str(c["aparte"]))
	if _fase == "daily" and not EventosDinamicos.daily(s).is_empty():
		var botoes_daily := _v3.respostas()
		for i in botoes_daily.size():
			var id_daily := str(botoes_daily[i].get_meta("opcao", ""))
			if id_daily == "sem_energia":
				continue
			botoes_daily[i].disabled = not EventosDinamicos.daily_permitida(s, int(id_daily))
	if int(c["saida"]) < 0 and Trabalho.motivo_energia_reuniao(s).is_empty():
		_v3.definir_encerrar(false, motivo_reuniao_obrigatoria(str(c["tipo"])))
	else:
		_v3.definir_encerrar(true)
	if EnergiaAtividade.ativa():
		_bloquear_por_energia(s)
	var quem := str(c["quem_fala"])
	_v3.destacar(quem)
	if _figuras.has(quem):
		(_figuras[quem] as FiguraPersonagem).comecar_fala(1.2)
	if is_visible_in_tree():
		_v3.focar_primeira.call_deferred()


## Quadros da reunião, na ordem da Videochamada V3: principal, você, terceiro opcional.
static func participantes_da_fase(s: GameState) -> Array:
	var j: Dictionary = s.trabalho.get("jornada", {})
	var fase := str(j.get("fase", ""))
	var chefe := Catalogo.chefe(str(s.emprego.get("chefe", "")))
	var colega := Trabalho.colega(s)
	var cenario_voce := "escritorio" if j.get("local", "casa") == "escritorio" else "quitinete"
	var voce := {"id": "voce", "nome": "Você", "cenario": cenario_voce,
		"aparencia": Aparencia.normalizar(s.personagem), "expressao": Expressoes.do_jogador(s)}
	var gestor := {"id": "principal", "nome": str(chefe["nome"]), "cargo": str(chefe["cargo"]), "cenario": "escritorio",
		"aparencia": Aparencia.normalizar(chefe.get("aparencia", {})), "expressao": Expressoes.do_cargo(str(chefe["cargo"]))}
	var dev := {"nome": str(colega["nome"]), "cargo": "Dev", "cenario": "escritorio",
		"aparencia": Aparencia.normalizar(colega.get("aparencia", {})), "expressao": ""}
	match fase:
		"interrupcao":
			var p := dev.duplicate()
			p["id"] = "principal"
			var t := gestor.duplicate()
			t["id"] = "terceiro"
			t["camera"] = false # o gestor só escuta, com a câmera desligada
			return [p, voce, t]
		"daily":
			var t := dev.duplicate()
			t["id"] = "terceiro"
			return [gestor, voce, t]
	return [gestor, voce]


## Texto de cada reunião. As respostas seguem a ordem dos valores das ações em Trabalho.
## saida: índice da resposta que já significa sair da chamada (−1 se não existe saída).
static func conteudo(s: GameState) -> Dictionary:
	var fase := str(s.trabalho.get("jornada", {}).get("fase", ""))
	var chefe := Catalogo.chefe(str(s.emprego.get("chefe", "")))
	var colega := Trabalho.colega(s)
	match fase:
		"onboarding":
			var texto := "%s Manual do time: reproduzir, corrigir, testar, abrir PR, revisar. Qual evidência libera um PR?" % chefe["saudacao"]
			return _pacote("Onboarding", "Onboarding · 30 min", 30, "onboarding", str(chefe["nome"]), "principal", texto, "",
				["Teste do caso corrigido e dos casos afetados", "Um 'confia' do autor", "Não prestar atenção · pular em 5 min"], 2)
		"daily":
			var contextual := EventosDinamicos.daily(s)
			if not contextual.is_empty():
				var respostas_contextuais: Array = []
				for op: Dictionary in EventosDinamicos.opcoes(s, contextual):
					var rotulo := str(op["nome"])
					if not bool(op["disponivel"]):
						rotulo += " (indisponível)"
					respostas_contextuais.append(rotulo)
				return _pacote("Daily", "Daily · 15 min", Trabalho.DURACAO_DAILY, "daily", str(chefe["nome"]), "principal",
					EventosDinamicos.descricao(s, contextual), "%s: %s" % [colega["nome"], colega["fala"]],
					respostas_contextuais, -1)
			return _pacote("Daily", "Daily · 15 min", Trabalho.DURACAO_DAILY, "daily", str(chefe["nome"]), "principal",
				"Bom dia, time. Rodada rápida: o que fez, o que vai fazer e o que te trava?", "%s: %s" % [colega["nome"], colega["fala"]],
				["Informar progresso e plano do dia", "Pedir ajuda com os impedimentos", "Dizer que está quase pronto sem olhar o ticket"], -1)
		"justificativa":
			return _pacote("Conversa", "Conversa com %s" % chefe["nome"], 5, "justificar", str(chefe["nome"]), "principal",
				motivo_da_conversa(s), "",
				["Assumir o atraso e combinar um plano", "Explicar que o motorista cancelou a corrida", "Culpar o colega: ele não me chamou"], -1)
		"interrupcao":
			return _pacote("Call rapidinha", "Call rapidinha", 5, "interrupcao", str(colega["nome"]), "principal",
				"Uma call rapidinha? Coisa de cinco minutinhos, juro.", "",
				["Ajudar agora · 30 min", "Combinar outro horário · 5 min", "Fingir que caiu a conexão"], 2)
	return {"titulo": "", "tipo": "", "minutos": 0, "acao": "", "falante": "", "quem_fala": "", "texto": "", "aparte": "", "fala": "", "respostas": [], "saida": -1}


static func _pacote(tipo: String, titulo: String, minutos: int, acao: String, falante: String, quem: String, texto: String, aparte: String, respostas: Array, saida: int) -> Dictionary:
	var fala := "%s: %s" % [falante, texto]
	if not aparte.is_empty():
		fala += "\n" + aparte
	return {"titulo": titulo, "tipo": tipo, "minutos": minutos, "acao": acao, "falante": falante, "quem_fala": quem,
		"texto": texto, "aparte": aparte, "fala": fala, "respostas": respostas, "saida": saida}


## A conversa existe por três motivos (Trabalho._entrar e AgendaTrabalho): atraso na entrada
## de hoje, daily perdida hoje ou daily perdida num dia anterior. A fala diz qual foi.
static func motivo_da_conversa(s: GameState) -> String:
	var t := s.trabalho
	var j: Dictionary = t.get("jornada", {})
	var atraso := int(j.get("atraso", 0))
	var partes: Array[String] = []
	if t.get("daily_pendente", false):
		var dia := int(t.get("daily_falta_dia", s.dia))
		if dia < s.dia:
			partes.append("No dia %s você não apareceu na daily." % GameClock.formatar_data_compacta(dia))
		else:
			partes.append("Você não apareceu na daily de hoje.")
	if atraso > 0:
		partes.append("Hoje você entrou %d min depois do horário." % atraso)
	if partes.is_empty():
		partes.append("Precisamos alinhar uma ausência.")
	return " ".join(partes) + " O que aconteceu?"


func respostas() -> Array[Button]:
	return _v3.respostas() if _v3 != null else ([] as Array[Button])


## Escala inteira do quadro. O principal aproxima rosto, ombros e busto (2×).
## As câmeras secundárias mantêm a escala da Entrevista V2.
static func escala_do_quadro(id: String, altura: float) -> int:
	if id == "principal":
		return 2
	# Mesma regra inteira da Entrevista V2, sem carregar a cena (o teste de núcleo não tem Game).
	return maxi(1, int(altura / 80.0))


static func motivo_reuniao_obrigatoria(tipo: String) -> String:
	return "A %s é obrigatória e só termina com uma resposta." % tipo.to_lower()


## Figura real (FiguraPersonagem + Paper Doll) no slot: escala inteira uniforme e âncora
## dos olhos. O principal usa 2×; o slot recorta, a interface não é cortada.
func _montar_figura(id: String, aparencia: Dictionary, expressao: String) -> void:
	var slot := _v3.slot_camera(id)
	if slot == null:
		return
	var area := _v3.area_retrato(id)
	var k: int = escala_do_quadro(id, slot.size.y)
	var busto := Control.new()
	busto.name = "Busto"
	busto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busto.scale = Vector2(k, k)
	slot.add_child(busto)
	var figura := FiguraPersonagem.new()
	figura.name = "Figura"
	figura.definir(aparencia)
	if not expressao.is_empty():
		figura.definir_base(expressao)
	figura.position = figura.posicao_do_rosto(area / float(k)).floor()
	# No principal em 2×, sobe 2 px lógicos para os ombros ficarem acima da legenda.
	if id == "principal":
		figura.position.y -= 2.0
	busto.add_child(figura)
	_figuras[id] = figura


func figura(id: String) -> FiguraPersonagem:
	var f = _figuras.get(id, null)
	return f as FiguraPersonagem if is_instance_valid(f) else null


func _ao_escolher(id: String) -> void:
	if not _refinamento.is_empty():
		_escolher_refinamento(id)
		return
	if id == "sem_energia":
		agir.emit("daily_sem_energia" if _fase == "daily" else "reuniao_sem_energia", 0)
		_chave = ""
		atualizar()
		return
	if not _promocao.is_empty():
		_escolher_promocao(id)
		return
	if _salario:
		_escolher_salario(id)
		return
	if _conteudo.is_empty() or not id.is_valid_int():
		return
	var fase := _fase
	agir.emit(str(_conteudo["acao"]), int(id))
	# A ação é síncrona. Se o controlador recusou (ex.: pausa manual), a mesma reunião volta a
	# aceitar uma escolha; se aceitou, a fase mudou e a tela some.
	var jogo := _jogo()
	if jogo != null and jogo.state != null and str(jogo.state.trabalho.get("jornada", {}).get("fase", "")) == fase:
		_v3.liberar_respostas()
		if EnergiaAtividade.ativa():
			_bloquear_por_energia(jogo.state)


func _custo_opcao(s: GameState, i: int) -> int:
	match _fase:
		"daily":
			return Trabalho.custo_daily(s)
		"onboarding", "interrupcao":
			return Trabalho.custo_reuniao(s, _fase, i)
	return 0


func _opcoes_com_energia(s: GameState, opcoes: Array) -> void:
	for i in opcoes.size():
		opcoes[i]["texto"] = EnergiaAtividade.rotulo(str(opcoes[i]["texto"]), _custo_opcao(s, i))
	if Trabalho.motivo_energia_reuniao(s).is_empty():
		return
	if _fase == "daily":
		opcoes.push_front({"id": "sem_energia", "texto": EnergiaAtividade.texto("daily_sair")})
		return
	# A saída com penalidade dá lugar ao aviso por falta de energia.
	var saida := str(int(_conteudo.get("saida", -1)))
	for i in opcoes.size():
		if str(opcoes[i]["id"]) == saida:
			opcoes.remove_at(i)
			break
	opcoes.push_front({"id": "sem_energia", "texto": EnergiaAtividade.texto("reuniao_sair")})


func _bloquear_por_energia(s: GameState) -> void:
	var motivo_geral := ""
	for b in _v3.respostas():
		var id := str(b.get_meta("opcao", ""))
		if not id.is_valid_int():
			continue
		var custo := _custo_opcao(s, int(id))
		if custo <= 0:
			continue
		var motivo := EnergiaAtividade.motivo(s, custo)
		if not motivo.is_empty():
			b.disabled = true
			b.tooltip_text = motivo
			motivo_geral = motivo
	var saida := Trabalho.motivo_energia_reuniao(s)
	if not saida.is_empty():
		_v3._instrucao.text = EnergiaAtividade.texto("reuniao_rodape", {"energia": s.energia})
		_v3._instrucao.tooltip_text = EnergiaAtividade.texto("daily_aviso" if _fase == "daily" else "reuniao_aviso", {"motivo": saida})
	elif not motivo_geral.is_empty():
		_v3._instrucao.text = motivo_geral
		_v3._instrucao.tooltip_text = motivo_geral


## Encerrar usa a regra que já existe: onboarding e call do colega têm uma resposta que é sair
## (pular / fingir que caiu) e pedem confirmação. Daily e conversa são obrigatórias: o botão
## fica desligado e o motivo aparece no rodapé.
func _pedir_encerrar() -> void:
	if not _refinamento.is_empty():
		_v3.pedir_confirmacao(ContinuidadeExpediente.texto("sair_antes" if _resultado_salario.is_empty() else "sair_depois"),
			ContinuidadeExpediente.texto("sair"), ContinuidadeExpediente.texto("ficar"))
		return
	if not _promocao.is_empty():
		_v3.pedir_confirmacao(Promocoes.texto("sair_antes" if _resultado_salario.is_empty() else "sair_depois"),
			Promocoes.texto("sair"), Promocoes.texto("ficar"))
		return
	if _salario:
		var motivo := NegociacaoSalarial.texto("sair_antes" if _resultado_salario.is_empty() else "sair_depois")
		_v3.pedir_confirmacao(motivo, "Sair da chamada", "Continuar na chamada")
		return
	if _conteudo.is_empty() or _v3.bloqueado():
		return
	var jogo_saida := _jogo()
	if jogo_saida != null and jogo_saida.state != null and not Trabalho.motivo_energia_reuniao(jogo_saida.state).is_empty():
		_v3.pedir_confirmacao(EnergiaAtividade.texto("reuniao_aviso", {"motivo": Trabalho.motivo_energia_reuniao(jogo_saida.state)}),
			EnergiaAtividade.texto("reuniao_sair"), ContinuidadeExpediente.texto("ficar"))
		return
	var saida := int(_conteudo["saida"])
	if saida >= 0:
		_v3.pedir_confirmacao("Sair da chamada agora conta como \"%s\"." % str(_conteudo["respostas"][saida]), "Sair da chamada", "Continuar na chamada")
	else:
		_v3.definir_encerrar(false, motivo_reuniao_obrigatoria(str(_conteudo["tipo"])))


func _encerrar_confirmado() -> void:
	if _salario:
		salario_encerrado.emit()
		return
	var b: Array[Button] = _v3.respostas()
	for botao in b:
		if str(botao.get_meta("opcao", "")) == "sem_energia":
			botao.pressed.emit()
			return
	var saida := int(_conteudo.get("saida", -1))
	if saida < 0:
		return
	for botao in b:
		if str(botao.get_meta("opcao", "")) == str(saida):
			botao.pressed.emit() # mesmo caminho da alternativa: bloqueio de clique duplo incluído
			return


# ---------- Negociação salarial (ADR 0035) ----------

func abrir_salario() -> void:
	var jogo := _jogo()
	var s: GameState = jogo.state if jogo != null else null
	if s == null:
		return
	_salario = true
	_resultado_salario = {}
	var chefe := Catalogo.chefe(str(s.emprego.get("chefe", "")))
	var local := str(s.trabalho.get("jornada", {}).get("local", "casa"))
	var participantes := [
		{"id": "principal", "nome": str(chefe["nome"]), "cargo": str(chefe["cargo"]), "cenario": "escritorio",
			"aparencia": Aparencia.normalizar(chefe.get("aparencia", {})), "expressao": Expressoes.do_cargo(str(chefe["cargo"]))},
		{"id": "voce", "nome": "Você", "cenario": "escritorio" if local == "escritorio" else "quitinete",
			"aparencia": Aparencia.normalizar(s.personagem), "expressao": Expressoes.do_jogador(s)},
	]
	_v3.configurar(NegociacaoSalarial.texto("chamada"), str(s.emprego.get("empresa", "Empresa")), GameClock.formatar_hora(s.minuto), 0, participantes)
	_v3._horario.text = GameClock.formatar_hora(s.minuto)
	_figuras.clear()
	for p: Dictionary in participantes:
		_montar_figura(str(p["id"]), p["aparencia"], str(p["expressao"]))
	_v3.definir_encerrar(true)
	var atual := Finance.formatar_moeda(int(s.emprego.get("salario", 0)), s.moeda)
	_v3.mostrar_turno(str(chefe["nome"]), NegociacaoSalarial.abertura(s), NegociacaoSalarial.opcoes(s), "Salário atual: %s/mês" % atual)
	_v3.destacar("principal")
	figura("principal").comecar_fala(1.2)
	_prender_foco()
	_v3.focar_primeira.call_deferred()


func resultado_salario() -> Dictionary:
	return _resultado_salario


func _escolher_salario(id: String) -> void:
	if id == "encerrar":
		salario_encerrado.emit()
		return
	var jogo := _jogo()
	# Game grava o resultado antes de devolver: a reação só aparece depois do save.
	var r: Dictionary = jogo.negociar_salario(dado_teste, id)
	if not bool(r.get("ok", false)):
		_v3.liberar_respostas()
		_v3._instrucao.text = str(r.get("motivo", ""))
		return
	_resultado_salario = r["resultado"]
	var s: GameState = jogo.state
	var chefe := Catalogo.chefe(str(s.emprego.get("chefe", "")))
	var categoria := str(_resultado_salario["categoria"])
	var antes := int(_resultado_salario["salario_antes"])
	var depois := int(_resultado_salario["salario_depois"])
	var titulo := NegociacaoSalarial.texto(categoria)
	var linhas: Array[String] = [titulo]
	if depois > antes:
		linhas.append("Novo salário: %s/mês (+%s)" % [Finance.formatar_moeda(depois, s.moeda), NegociacaoSalarial.percentual_texto(antes, depois)])
		linhas.append("Vigência: %s · 1º pagamento: %s" % [GameClock.formatar_data_curta(int(_resultado_salario["vigencia_dia"])),
			GameClock.formatar_data_curta(int(_resultado_salario["pagamento_dia"]))])
	else:
		linhas.append("Salário mantido: %s/mês" % Finance.formatar_moeda(antes, s.moeda))
		if int(_resultado_salario.get("confianca", 0)) < 0:
			linhas.append("Confiança do gestor: %d" % int(_resultado_salario["confianca"]))
	_v3.mostrar_turno(str(chefe["nome"]), str(_resultado_salario["fala"]),
		[{"id": "encerrar", "texto": NegociacaoSalarial.texto("encerrar")}])
	_v3._falante.text = "%s • Resposta" % chefe["nome"]
	var resumo := Label.new()
	resumo.name = "ResultadoSalario"
	resumo.text = "\n".join(linhas)
	resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resumo.add_theme_font_size_override("font_size", 17)
	resumo.add_theme_color_override("font_color", Paleta.VERDE if depois > antes else Paleta.AMARELO)
	resumo.custom_minimum_size = Vector2(0, 60)
	_v3._respostas.add_child(resumo)
	_v3._respostas.move_child(resumo, 0)
	_v3._instrucao.text = "Próxima solicitação em %s" % GameClock.formatar_data(NegociacaoSalarial.proxima_disponivel(s))
	var rosto := {"sucesso_critico": "confuso", "sucesso": "feliz", "falha": "entediado", "falha_critica": "irritado"}
	var gestor := figura("principal")
	gestor.definir_base(str(rosto.get(str(_resultado_salario["resultado"]), "neutro")))
	gestor.comecar_fala(1.2)
	figura("voce").definir_base("feliz" if depois > antes else "cansado")
	_prender_foco()
	_v3.focar_primeira.call_deferred()


# ---------- Promoção (ADR 0038) ----------

func abrir_promocao(cargo: String) -> void:
	var jogo := _jogo()
	var s: GameState = jogo.state if jogo != null else null
	if s == null:
		return
	_salario = true
	_promocao = cargo
	_resultado_salario = {}
	var chefe := Catalogo.chefe(str(s.emprego.get("chefe", "")))
	var local := str(s.trabalho.get("jornada", {}).get("local", "casa"))
	var participantes := [
		{"id": "principal", "nome": str(chefe["nome"]), "cargo": str(chefe["cargo"]), "cenario": "escritorio",
			"aparencia": Aparencia.normalizar(chefe.get("aparencia", {})), "expressao": Expressoes.do_cargo(str(chefe["cargo"]))},
		{"id": "voce", "nome": Promocoes.texto("voce"), "cenario": "escritorio" if local == "escritorio" else "quitinete",
			"aparencia": Aparencia.normalizar(s.personagem), "expressao": Expressoes.do_jogador(s)},
	]
	_v3.configurar(Promocoes.texto("chamada"), str(s.emprego.get("empresa", "")), GameClock.formatar_hora(s.minuto), 0, participantes)
	_v3._horario.text = GameClock.formatar_hora(s.minuto)
	_figuras.clear()
	for p: Dictionary in participantes:
		_montar_figura(str(p["id"]), p["aparencia"], str(p["expressao"]))
	_v3.definir_encerrar(true)
	var alvo := Promocoes.avaliar_cargo(s, cargo)
	var aparte := Promocoes.texto("aparte", {"atual": CatalogoCargos.nome_cargo(Promocoes.cargo_atual(s)),
		"cargo": str(alvo["nome"]), "valor": int(alvo["desempenho"])})
	_v3.mostrar_turno(str(chefe["nome"]), Promocoes.abertura(s, cargo), Promocoes.opcoes(s, cargo), aparte)
	_v3.destacar("principal")
	figura("principal").comecar_fala(1.2)
	_prender_foco()
	_v3.focar_primeira.call_deferred()


func _escolher_promocao(id: String) -> void:
	if not _resultado_salario.is_empty():
		if id in ["encerrar", "proposta"]:
			salario_encerrado.emit()
		return
	var jogo := _jogo()
	# Game grava o D20 e o resultado antes de devolver: a reação só aparece depois do save.
	var r: Dictionary = jogo.promocao("avaliar", _promocao, id, dado_teste)
	if not bool(r.get("ok", false)):
		_v3.liberar_respostas()
		_v3._instrucao.text = str(r.get("motivo", ""))
		return
	_resultado_salario = r["resultado"]
	var s: GameState = jogo.state
	var chefe := Catalogo.chefe(str(s.emprego.get("chefe", "")))
	var resultado := str(_resultado_salario["resultado"])
	var categoria := str(_resultado_salario["categoria"])
	var tem_proposta := str(_resultado_salario["situacao"]) == "proposta"
	var linhas: Array[String] = [Promocoes.texto(resultado if categoria == resultado else "inelegivel")]
	if tem_proposta:
		var p := Promocoes.proposta(s)
		linhas.append(Promocoes.texto("novo_cargo", {"cargo": str(p["titulo"])}))
	else:
		linhas.append(Promocoes.texto("mantido"))
	if int(_resultado_salario.get("confianca", 0)) != 0:
		linhas.append(Promocoes.texto("confianca", {"valor": int(_resultado_salario["confianca"])}))
	var opcao := {"id": "proposta", "texto": Promocoes.texto("ver_proposta")} if tem_proposta else {"id": "encerrar", "texto": Promocoes.texto("encerrar")}
	_v3.mostrar_turno(str(chefe["nome"]), str(_resultado_salario["fala"]), [opcao])
	_v3._falante.text = Promocoes.texto("resposta_de", {"nome": str(chefe["nome"])})
	var resumo := Label.new()
	resumo.name = "ResultadoPromocao"
	resumo.text = "\n".join(linhas)
	resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resumo.add_theme_font_size_override("font_size", 17)
	resumo.add_theme_color_override("font_color", Paleta.VERDE if tem_proposta else Paleta.AMARELO)
	resumo.custom_minimum_size = Vector2(0, 60)
	_v3._respostas.add_child(resumo)
	_v3._respostas.move_child(resumo, 0)
	_v3._instrucao.text = Promocoes.texto("cooldown", {"data": GameClock.formatar_data(Promocoes.proxima_disponivel(s))})
	var rosto := {"sucesso_critico": "feliz", "sucesso": "feliz", "falha": "entediado", "falha_critica": "irritado"}
	var gestor := figura("principal")
	gestor.definir_base(str(rosto.get(resultado, "neutro")))
	gestor.comecar_fala(1.2)
	figura("voce").definir_base("feliz" if tem_proposta else "cansado")
	_prender_foco()
	_v3.focar_primeira.call_deferred()


# ---------- Refinamento (ADR 0039) ----------

func abrir_refinamento() -> void:
	var jogo := _jogo()
	var s: GameState = jogo.state if jogo != null else null
	if s == null:
		return
	_salario = true
	_refinamento = ContinuidadeExpediente.id_refinamento(s)
	_resultado_salario = {}
	var local := str(s.trabalho.get("jornada", {}).get("local", "casa"))
	# O mesmo PO gerado das reuniões de eventos.
	var semente := posmod(hash([s.semente, str(s.emprego.get("empresa", "")), "po"]), 100000) + 1
	var colega := Trabalho.colega(s)
	var participantes := [
		{"id": "principal", "nome": ContinuidadeExpediente.texto("po"), "cargo": "", "cenario": "escritorio",
			"aparencia": Aparencia.gerar_npc(semente, "pleno"), "expressao": ""},
		{"id": "voce", "nome": ContinuidadeExpediente.texto("voce"), "cenario": "escritorio" if local == "escritorio" else "quitinete",
			"aparencia": Aparencia.normalizar(s.personagem), "expressao": Expressoes.do_jogador(s)},
		{"id": "terceiro", "nome": str(colega["nome"]), "cargo": ContinuidadeExpediente.texto("cargo_colega"), "cenario": "escritorio",
			"aparencia": Aparencia.normalizar(colega.get("aparencia", {})), "expressao": ""},
	]
	var minutos := int(ContinuidadeExpediente.cfg()["minutos_refinamento"])
	_v3.configurar(ContinuidadeExpediente.texto("chamada"), str(s.emprego.get("empresa", "")), GameClock.formatar_hora(s.minuto), minutos, participantes)
	_figuras.clear()
	for p: Dictionary in participantes:
		_montar_figura(str(p["id"]), p["aparencia"], str(p["expressao"]))
	_v3.definir_encerrar(true)
	var proposta := ContinuidadeExpediente.proposta(s)
	_v3.mostrar_turno(ContinuidadeExpediente.texto("po"), ContinuidadeExpediente.abertura(s, proposta),
		ContinuidadeExpediente.opcoes(), str(proposta["perfil"]["nome"]))
	_v3._instrucao.text = ContinuidadeExpediente.texto("instrucao", {"contexto": ContinuidadeExpediente.aparte(s, proposta), "custo": ContinuidadeExpediente.custo_refinamento(s)})
	_v3._instrucao.tooltip_text = _v3._instrucao.text
	# Mesmo ajuste das reuniões do PO: quatro respostas visíveis ao mesmo tempo.
	var fala := _v3.find_child("Fala", true, false) as Control
	var rolagem_fala := _v3.find_child("FalaScroll", true, false) as Control
	var rolagem := _v3.find_child("Respostas", true, false) as Control
	if fala != null and rolagem_fala != null and rolagem != null:
		fala.position.y = 80
		fala.size.y = 66
		rolagem_fala.position.y = 83
		rolagem_fala.size.y = 60
		rolagem.position.y = 151
		rolagem.size.y = 186
		_v3._respostas.add_theme_constant_override("separation", 3)
	_v3.destacar("principal")
	figura("principal").comecar_fala(1.2)
	_prender_foco()
	_v3.focar_primeira.call_deferred()


func _escolher_refinamento(id: String) -> void:
	if not _resultado_salario.is_empty():
		if id == "encerrar":
			salario_encerrado.emit()
		return
	var jogo := _jogo()
	if id == "sem_energia":
		salario_encerrado.emit()
		return
	var r: Dictionary = jogo.refinar(_refinamento, id, dado_teste)
	if not bool(r.get("ok", false)):
		var estado_r: GameState = jogo.state
		var sem_energia := EnergiaAtividade.motivo(estado_r, ContinuidadeExpediente.custo_refinamento(estado_r))
		if not sem_energia.is_empty():
			_v3.mostrar_turno(ContinuidadeExpediente.texto("po"), EnergiaAtividade.texto("reuniao_aviso", {"motivo": sem_energia}),
				[{"id": "sem_energia", "texto": EnergiaAtividade.texto("reuniao_sair")}])
			_v3._instrucao.text = sem_energia
			_prender_foco()
			_v3.focar_primeira.call_deferred()
			return
		_v3.liberar_respostas()
		_v3._instrucao.text = str(r.get("motivo", ""))
		return
	_resultado_salario = r["resultado"]
	var s: GameState = jogo.state
	var po := ContinuidadeExpediente.texto("po")
	_v3.definir_horario(GameClock.formatar_hora(s.minuto), int(_resultado_salario["duracao"]))
	_v3.mostrar_turno(po, str(_resultado_salario["fala"]), [{"id": "encerrar", "texto": ContinuidadeExpediente.texto("encerrar")}])
	_v3._falante.text = ContinuidadeExpediente.texto("resposta_de", {"nome": po})
	var resumo := Label.new()
	resumo.name = "ResultadoRefinamento"
	resumo.text = "\n".join(ContinuidadeExpediente.resumo(_resultado_salario))
	resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resumo.add_theme_font_size_override("font_size", 17)
	resumo.add_theme_color_override("font_color", Paleta.AMARELO)
	resumo.custom_minimum_size = Vector2(0, 60)
	_v3._respostas.add_child(resumo)
	_v3._respostas.move_child(resumo, 0)
	_v3._instrucao.text = EnergiaAtividade.texto("custo", {"custo": int(_resultado_salario.get("energia", 0))})
	var rosto := {"sucesso_critico": "feliz", "sucesso": "feliz", "falha": "entediado", "falha_critica": "irritado"}
	var principal := figura("principal")
	principal.definir_base(str(rosto.get(str(_resultado_salario["resultado"]), "neutro")))
	principal.comecar_fala(1.2)
	_prender_foco()
	_v3.focar_primeira.call_deferred()


## O teclado fica dentro da chamada, sem escapar para o celular por trás.
func _prender_foco() -> void:
	var botoes := _v3.respostas()
	if botoes.is_empty():
		return
	for i in botoes.size():
		var b := botoes[i]
		b.focus_neighbor_left = b.get_path_to(b)
		b.focus_neighbor_right = b.get_path_to(b)
		b.focus_neighbor_top = b.get_path_to(botoes[i - 1] if i > 0 else b)
		if i < botoes.size() - 1:
			b.focus_neighbor_bottom = b.get_path_to(botoes[i + 1])
			b.focus_next = b.get_path_to(botoes[i + 1])
		b.focus_previous = b.get_path_to(botoes[i - 1] if i > 0 else _v3._encerrar)
	var rodape: Array[Button] = [_v3._microfone, _v3._camera, _v3._encerrar]
	botoes[-1].focus_next = botoes[-1].get_path_to(rodape[0])
	for i in rodape.size():
		var c := rodape[i]
		var anterior := rodape[i - 1] if i > 0 else botoes[-1]
		var proximo := rodape[i + 1] if i < rodape.size() - 1 else botoes[0]
		c.focus_neighbor_left = c.get_path_to(rodape[maxi(0, i - 1)])
		c.focus_neighbor_right = c.get_path_to(rodape[mini(rodape.size() - 1, i + 1)])
		c.focus_neighbor_bottom = c.get_path_to(c)
		c.focus_next = c.get_path_to(proximo)
		c.focus_previous = c.get_path_to(anterior)


## Esc chega antes do celular, que também usa ui_cancel.
func _input(event: InputEvent) -> void:
	if not _salario or not is_visible_in_tree() or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _v3.confirmacao_aberta():
		_v3.fechar_confirmacao()
	else:
		_pedir_encerrar()
