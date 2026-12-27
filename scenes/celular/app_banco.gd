extends AppCelular
## BoletoBank V2 (ADR 0016, revisão 2026-12-27; prancha em referencia/boletobank_v2/).
## Painel cheio 584×354: cabeçalho e rodapé fixos, abas Resumo, Contas, Extrato e
## Recebimentos, e rolagem só no conteúdo. Dados de BoletoBank (só leitura). Pagar agora
## abre a confirmação do celular e paga por Game.pagar_conta, o mesmo serviço da aba Contas.

const CABECALHO := Rect2(36, 18, 512, 30)
const ABAS_RECT := Rect2(24, 52, 536, 26)
const CORPO := Rect2(24, 82, 536, 192)
const AVISO_RECT := Rect2(28, 277, 528, 16)
const RODAPE := Rect2(40, 296, 504, 32)
const ABAS := ["Resumo", "Contas", "Extrato", "Recebimentos"]
const FILTROS := ["abertas", "vencidas", "pagas"]
const NOMES_FILTRO := {"abertas": "A vencer", "vencidas": "Vencidas", "pagas": "Pagas"}

var _aba := 0
var _filtro := "abertas"
var _abas: Array[Button] = []
var _corpo: Control
var _frase: Label
var _aviso: Label
var _voltar: Button
var _fechar: Button
var _pagando := false
var _ultimo_pago := ""
var _botoes_pagar: Dictionary = {}


func painel_cheio() -> bool:
	return true


func _ready() -> void:
	size = Vector2(584, 354)
	montar()


func titulo() -> String:
	return "BOLETOBANK"


func subtitulo() -> String:
	return BoletoBank.frase(Game.state)


func montar() -> void:
	_montar_cabecalho()
	_montar_abas()
	_corpo = Control.new()
	_corpo.name = "Corpo"
	_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por(_corpo, Rect2(Vector2.ZERO, size))
	_aviso = _rotulo("", 14, TemaCelularV4.CREME)
	_aviso.name = "Aviso"
	_aviso.clip_text = true
	_aviso.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_por(_aviso, AVISO_RECT)
	_montar_rodape()
	_mostrar()
	if not Game.evento.is_connected(_ao_evento):
		Game.evento.connect(_ao_evento)
	if not Settings.reduzir_movimento:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func _montar_cabecalho() -> void:
	var cab := HBoxContainer.new()
	cab.name = "Cabecalho"
	cab.add_theme_constant_override("separation", 8)
	_por(cab, CABECALHO)
	var marca := _textura("res://assets/art/ui/celular_v4/icones/banco.png", Vector2(26, 26))
	marca.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cab.add_child(marca)
	cab.add_child(_rotulo("BOLETOBANK", 24, TemaCelularV4.OURO))
	_frase = _rotulo("", 15, TemaCelularV4.CREME)
	_frase.name = "Frase"
	_frase.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_frase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_frase.clip_text = true
	_frase.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cab.add_child(_frase)


func _montar_abas() -> void:
	var linha := HBoxContainer.new()
	linha.name = "Abas"
	linha.add_theme_constant_override("separation", 6)
	_por(linha, ABAS_RECT)
	var larguras := [110, 120, 110, 150]
	for i in ABAS.size():
		var b := _botao(ABAS[i], larguras[i], ABAS_RECT.size.y)
		b.name = "Aba" + ABAS[i]
		b.pressed.connect(trocar_aba.bind(i))
		linha.add_child(b)
		_abas.append(b)


func _montar_rodape() -> void:
	var linha := HBoxContainer.new()
	linha.name = "Rodape"
	linha.add_theme_constant_override("separation", 12)
	_por(linha, RODAPE)
	_voltar = _botao("Voltar", 120, RODAPE.size.y)
	_voltar.name = "Voltar"
	_voltar.icon = load("res://assets/art/ui/celular_v4/glifos/voltar.png")
	_voltar.add_theme_constant_override("icon_max_width", 16)
	_voltar.pressed.connect(_ao_voltar)
	linha.add_child(_voltar)
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	espaco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(espaco)
	_fechar = _botao("Fechar painel", 160, RODAPE.size.y)
	_fechar.name = "FecharPainel"
	_fechar.pressed.connect(_fechar_painel)
	linha.add_child(_fechar)


# ---------- Estado ----------

func trocar_aba(indice: int) -> void:
	if indice == _aba:
		return
	_aba = clampi(indice, 0, ABAS.size() - 1)
	_mostrar()
	var foco := primeiro_foco()
	if foco:
		foco.grab_focus()


func aba() -> int:
	return _aba


func trocar_filtro(filtro: String) -> void:
	if filtro == _filtro or not FILTROS.has(filtro):
		return
	_filtro = filtro
	_mostrar()


func _mostrar() -> void:
	for filho in _corpo.get_children():
		_corpo.remove_child(filho)
		filho.queue_free()
	_botoes_pagar.clear()
	_aviso.text = ""
	_aviso.tooltip_text = ""
	var s := Game.state
	_frase.text = BoletoBank.frase(s)
	_frase.tooltip_text = _frase.text
	for i in _abas.size():
		TemaCelularV4.aplicar(_abas[i], i == _aba)
	var n := BoletoBank.pendencias(s)
	_abas[1].text = "Contas" if n == 0 else "Contas (%d)" % n
	match _aba:
		0: _montar_resumo()
		1: _montar_contas()
		2: _montar_extrato()
		3: _montar_recebimentos()


# ---------- Resumo ----------

func _montar_resumo() -> void:
	var s := Game.state
	var saldo := _painel(_corpo, Rect2(CORPO.position, Vector2(264, 62)), "CartaoSaldo")
	# Ícone de 12 px em escala inteira (2×), sem borrar o pixel.
	var ic1 := _textura("res://assets/art/linkadao/ui/icone_dinheiro.png", Vector2(24, 24))
	_por_em(saldo, ic1, Rect2(14, 19, 24, 24))
	_linha(saldo, "Saldo disponível", Rect2(54, 4, 200, 20), 16, TemaCelularV4.CREME)
	var v := _linha(saldo, _moeda(s.saldo), Rect2(54, 24, 204, 32), 26, TemaCelularV4.VERDE if s.saldo >= 0 else TemaCelularV4.CORAL)
	v.name = "Saldo"
	var contas := _painel(_corpo, Rect2(CORPO.position.x + 272, CORPO.position.y, 264, 62), "CartaoContas")
	var ic2 := _textura("res://assets/art/ui/celular_v4/glifos/prancheta.png", Vector2(28, 28))
	_por_em(contas, ic2, Rect2(12, 17, 28, 28))
	_linha(contas, "Contas abertas", Rect2(54, 4, 200, 20), 16, TemaCelularV4.CREME)
	var total := _linha(contas, _moeda(Banco.total_em_aberto(s)), Rect2(54, 22, 204, 22), 21, TemaCelularV4.OURO)
	total.name = "TotalAberto"
	var n := BoletoBank.pendencias(s)
	var pend := _linha(contas, "%d pendência%s" % [n, "" if n == 1 else "s"], Rect2(54, 42, 204, 16), 14, TemaCelularV4.CREME)
	pend.name = "Pendencias"
	var caixa := _painel(_corpo, Rect2(CORPO.position.x, CORPO.position.y + 68, CORPO.size.x, CORPO.size.y - 68), "ProximosVencimentos")
	_linha(caixa, "Próximos vencimentos", Rect2(10, 2, 300, 20), 17, TemaCelularV4.CREME)
	var proximos := BoletoBank.proximos_vencimentos(s)
	if proximos.is_empty():
		var vazio := _linha(caixa, BoletoBank.FRASES["sem_pendencia"], Rect2(10, 40, CORPO.size.x - 20, 22), 18, TemaCelularV4.VERDE)
		vazio.name = "SemPendencia"
		return
	var lista := _rolagem(caixa, "ListaVencimentos", Rect2(6, 24, CORPO.size.x - 12, caixa.size.y - 28))
	for c in proximos:
		lista.add_child(_linha_conta(c, true))


## Linha de conta: barra de urgência, ícone, nome e data, valor e Pagar agora à direita.
func _linha_conta(c: Dictionary, _no_resumo: bool) -> Control:
	var s := Game.state
	var w := CORPO.size.x - 24.0
	var p := Panel.new()
	p.name = "Conta_" + str(c["id"]).replace(":", "_")
	p.custom_minimum_size = Vector2(w, 36)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", TemaCelularV4.caixa(TemaCelularV4.CARD, TemaCelularV4.LILAS, 1))
	var u := BoletoBank.urgencia(s, c)
	var barra := ColorRect.new()
	barra.name = "Urgencia"
	barra.color = {BoletoBank.URGENCIA_ATRASADA: TemaCelularV4.CORAL, BoletoBank.URGENCIA_PROXIMA: TemaCelularV4.OURO,
		BoletoBank.URGENCIA_ANTECIPADA: TemaCelularV4.LILAS, BoletoBank.URGENCIA_PAGA: TemaCelularV4.VERDE}[u]
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por_em(p, barra, Rect2(6, 6, 3, 24))
	_por_em(p, _textura(BoletoBank.icone(c), Vector2(22, 22)), Rect2(16, 7, 22, 22))
	var nome := _linha(p, str(c.get("nome", "Conta")), Rect2(46, 1, 208, 18), 16, TemaCelularV4.CREME)
	nome.name = "Nome"
	var data := _linha(p, BoletoBank.texto_vencimento(s, c), Rect2(46, 18, 208, 16), 13,
		TemaCelularV4.CORAL if u == BoletoBank.URGENCIA_ATRASADA else TemaCelularV4.CREME)
	data.name = "Vencimento"
	var valor := _linha(p, _moeda(int(c.get("valor", 0))), Rect2(256, 7, 124, 22), 17, TemaCelularV4.CREME)
	valor.name = "Valor"
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_direita(valor, 132, 124, 7, 22)
	var estado := BoletoBank.cta(s, c)
	if estado != BoletoBank.CTA_NENHUM:
		var b := Button.new()
		b.name = "PagarAgora"
		b.text = "Pagar agora ›"
		b.add_theme_font_size_override("font_size", 15)
		b.focus_mode = Control.FOCUS_ALL
		TemaCelularV4.aplicar(b, false, estado == BoletoBank.CTA_URGENTE)
		if estado == BoletoBank.CTA_ANTECIPADO:
			b.add_theme_stylebox_override("normal", TemaCelularV4.caixa(TemaCelularV4.FUNDO, TemaCelularV4.LILAS, 1))
		b.disabled = estado == BoletoBank.CTA_SEM_SALDO
		b.tooltip_text = BoletoBank.FRASES["sem_saldo"] if b.disabled else "Pagar %s" % str(c.get("nome", "Conta"))
		b.set_meta("estado", estado)
		b.pressed.connect(pedir_pagamento.bind(str(c["id"])))
		_por_em(p, b, Rect2(w - 124, 5, 118, 26))
		_direita(b, 6, 118, 5, 26)
		_botoes_pagar[str(c["id"])] = b
	else:
		var paga := _linha(p, "Paga", Rect2(w - 124, 7, 118, 22), 15, TemaCelularV4.VERDE)
		paga.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_direita(paga, 6, 118, 7, 22)
	return p


# ---------- Pagamento ----------

## Abre a confirmação. Não paga nada até Confirmar pagamento.
func pedir_pagamento(id: String) -> void:
	var s := Game.state
	var c := Banco.conta(s, id)
	if _pagando or c.is_empty() or bool(c.get("paga", false)) or not celular:
		return
	var valor := int(c.get("valor", 0))
	if s.saldo < valor:
		_mostrar_aviso(BoletoBank.FRASES["sem_saldo"], TemaCelularV4.CORAL)
		return
	var texto := "%s\nValor: %s\nSaldo atual: %s\nSaldo após o pagamento: %s" % [str(c.get("nome", "Conta")), _moeda(valor), _moeda(s.saldo), _moeda(s.saldo - valor)]
	celular.confirmar("Confirmar pagamento", texto, _confirmar_pagamento.bind(id), "Confirmar pagamento")


## Revalida o saldo na hora da confirmação e trava o duplo toque.
func _confirmar_pagamento(id: String) -> void:
	# Segundo toque no mesmo Confirmar (ou confirmação repetida): já pago, nada a fazer.
	if _pagando or (id == _ultimo_pago and bool(Banco.conta(Game.state, id).get("paga", false))):
		return
	_pagando = true
	var b := _botoes_pagar.get(id, null) as Button
	if b != null:
		b.disabled = true
	var ok := Banco.pode_pagar(Game.state, id) and Game.pagar_conta(id)
	_pagando = false
	_mostrar()
	if ok:
		_ultimo_pago = id
		_mostrar_aviso(BoletoBank.FRASES["pago"], TemaCelularV4.VERDE)
	else:
		var c := Banco.conta(Game.state, id)
		_mostrar_aviso("Essa conta já foi paga." if bool(c.get("paga", false)) else BoletoBank.FRASES["sem_saldo"], TemaCelularV4.CORAL)


func botao_pagar(id: String) -> Button:
	return _botoes_pagar.get(id, null) as Button


# ---------- Contas ----------

func _montar_contas() -> void:
	var filtros := HBoxContainer.new()
	filtros.name = "Filtros"
	filtros.add_theme_constant_override("separation", 6)
	_por_em(_corpo, filtros, Rect2(CORPO.position, Vector2(CORPO.size.x, 24)))
	for f in FILTROS:
		var n := BoletoBank.contas(Game.state, f).size()
		var b := _botao("%s (%d)" % [NOMES_FILTRO[f], n], 130, 24)
		b.name = "Filtro_" + f
		b.add_theme_font_size_override("font_size", 15)
		TemaCelularV4.aplicar(b, f == _filtro)
		b.pressed.connect(trocar_filtro.bind(f))
		filtros.add_child(b)
	var itens := BoletoBank.contas(Game.state, _filtro)
	var area := Rect2(CORPO.position.x, CORPO.position.y + 30, CORPO.size.x, CORPO.size.y - 30)
	if itens.is_empty():
		var vazio := _linha(_corpo, {"abertas": "Nada a vencer. O boleto está só esperando o próximo ciclo.", "vencidas": "Nenhuma conta vencida. O BoletoBank está decepcionado.", "pagas": "Nenhuma conta paga ainda."}[_filtro],
			Rect2(area.position + Vector2(8, 8), Vector2(area.size.x - 16, 22)), 17, TemaCelularV4.CREME)
		vazio.name = "ContasVazio"
		return
	var lista := _rolagem(_corpo, "ListaContas", area)
	for c in itens:
		lista.add_child(_linha_conta(c, false))


# ---------- Extrato ----------

func _montar_extrato() -> void:
	var itens := BoletoBank.extrato(Game.state)
	if itens.is_empty():
		var vazio := _linha(_corpo, "Nenhuma movimentação. Até o dinheiro ficou em silêncio.", Rect2(CORPO.position + Vector2(8, 8), Vector2(CORPO.size.x - 16, 22)), 17, TemaCelularV4.CREME)
		vazio.name = "ExtratoVazio"
		return
	var lista := _rolagem(_corpo, "ListaExtrato", CORPO)
	var w := CORPO.size.x - 24.0
	for e in itens:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(w, 36)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", TemaCelularV4.caixa(TemaCelularV4.CARD, TemaCelularV4.LILAS, 1))
		var entrada := bool(e["entrada"])
		var seta := _linha(p, "▲" if entrada else "▼", Rect2(8, 8, 16, 20), 15, TemaCelularV4.VERDE if entrada else TemaCelularV4.CORAL)
		seta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var desc := _linha(p, str(e["descricao"]), Rect2(30, 1, 280, 18), 16, TemaCelularV4.CREME)
		desc.name = "Descricao"
		var d := Calendario.data(int(e["dia"]))
		_linha(p, "%02d/%02d %s · %s" % [int(d["dia"]), int(d["mes"]), GameClock.formatar_hora(int(e["minuto"])), e["nome_categoria"]], Rect2(30, 18, 280, 16), 13, TemaCelularV4.AZUL)
		var valor := _linha(p, ("+" if entrada else "") + _moeda(int(e["valor"])), Rect2(w - 190, 1, 182, 18), 17, TemaCelularV4.VERDE if entrada else TemaCelularV4.CORAL)
		valor.name = "Valor"
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_direita(valor, 8, 182, 1, 18)
		var saldo := _linha(p, "saldo " + _moeda(int(e["saldo_apos"])), Rect2(w - 190, 18, 182, 16), 13, TemaCelularV4.CREME)
		saldo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_direita(saldo, 8, 182, 18, 16)
		lista.add_child(p)


# ---------- Recebimentos ----------

func _montar_recebimentos() -> void:
	var s := Game.state
	var r := BoletoBank.recebimentos(s)
	var topo := _painel(_corpo, Rect2(CORPO.position, Vector2(CORPO.size.x, 42)), "TotalPrevisto")
	_linha(topo, "Previsto no período", Rect2(10, 2, 260, 20), 16, TemaCelularV4.CREME)
	var total := _linha(topo, _moeda(int(r["total"])), Rect2(10, 20, 260, 20), 19, TemaCelularV4.VERDE)
	total.name = "Total"
	var nota := _linha(topo, "Previsto não é saldo. O dinheiro só existe depois do depósito.", Rect2(270, 4, 258, 34), 13, TemaCelularV4.LILAS)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nota.clip_text = false
	nota.custom_minimum_size = Vector2(258, 0)
	var area := Rect2(CORPO.position.x, CORPO.position.y + 48, CORPO.size.x, CORPO.size.y - 48)
	var lista := _rolagem(_corpo, "ListaRecebimentos", area)
	var w := CORPO.size.x - 24.0
	if (r["itens"] as Array).is_empty():
		var vazio := _rotulo("Sem depósitos agendados. O RH está alinhando internamente.", 16, TemaCelularV4.CREME)
		vazio.name = "RecebimentosVazio"
		vazio.custom_minimum_size = Vector2(w, 22)
		lista.add_child(vazio)
	for item in r["itens"]:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(w, 36)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", TemaCelularV4.caixa(TemaCelularV4.CARD, TemaCelularV4.LILAS, 1))
		var emp := _linha(p, str(item["empresa"]), Rect2(10, 1, 300, 18), 16, TemaCelularV4.CREME)
		emp.name = "Empresa"
		var d := Calendario.data(int(item["dia"]))
		_linha(p, "%s · %02d/%02d · %s" % [item["tipo"], int(d["dia"]), int(d["mes"]), item["situacao"]], Rect2(10, 18, 300, 16), 13, TemaCelularV4.AZUL)
		var valor := _linha(p, _moeda(int(item["valor"])), Rect2(w - 170, 7, 162, 22), 17, TemaCelularV4.VERDE)
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_direita(valor, 8, 162, 7, 22)
		lista.add_child(p)
	if not s.folhas.is_empty():
		var t := _rotulo("Demonstrativos", 15, TemaCelularV4.OURO)
		t.custom_minimum_size = Vector2(w, 20)
		lista.add_child(t)
		# Mesmas informações do demonstrativo anterior: contratado, período, proporcional e líquido.
		for i in range(s.folhas.size() - 1, -1, -1):
			var f: Dictionary = s.folhas[i]
			var dias := maxi(0, int(f.get("fim", 0)) - int(f.get("inicio", 1)) + 1)
			var base := int(f.get("dias_base", 30))
			var linhas: Array[String] = [
				"%s · %s%s" % [f.get("empresa", ""), Calendario.mes_ano(int(f.get("mes", 0))), " · encerrado" if f.get("encerrada", false) else ""],
				"Contratado: %s/mês · %d/%d dias no período" % [_moeda(int(f.get("salario", 0))), dias, base],
			]
			if dias < base:
				linhas.append("Proporcional: %s × %d/%d = %s" % [_moeda(int(f.get("salario", 0))), dias, base, _moeda(int(f.get("bruto", 0)))])
			linhas.append("Bruto %s · INSS %s · IR %s · Líquido %s · recebido %s" % [_moeda(int(f.get("bruto", 0))), _moeda(int(f.get("inss", 0))),
				_moeda(int(f.get("ir", 0))), _moeda(int(f.get("liquido", 0))), _moeda(int(f.get("pago_adiantamento", 0)) + int(f.get("pago_saldo", 0)))])
			for k in linhas.size():
				var l := _rotulo(linhas[k], 13, TemaCelularV4.AZUL if k == 0 else TemaCelularV4.CREME)
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.custom_minimum_size = Vector2(w, 0)
				lista.add_child(l)


# ---------- Navegação ----------

func _ao_voltar() -> void:
	if not voltar():
		_fechar_painel()


func voltar() -> bool:
	if _aba != 0:
		trocar_aba(0)
		return true
	return false


func _fechar_painel() -> void:
	if celular:
		celular.fechar_painel()


func _ao_evento(nome: String) -> void:
	if is_queued_for_deletion() or not is_inside_tree() or _pagando:
		return
	if nome in ["banco_atualizado", "dia_novo", "conta_paga", "salario_recebido", "contas_novas", "saude_atualizada"]:
		var aviso := _aviso.text
		var cor := _aviso.get_theme_color("font_color")
		_mostrar()
		if not aviso.is_empty():
			_mostrar_aviso(aviso, cor)


## Gancho do celular (Celular.avisar): o aviso vai para a linha do app.
func mostrar_aviso(texto: String) -> void:
	_mostrar_aviso(texto, TemaCelularV4.CREME)


func _mostrar_aviso(texto: String, cor: Color) -> void:
	_aviso.text = texto
	_aviso.tooltip_text = texto
	_aviso.add_theme_color_override("font_color", cor)


func primeiro_foco() -> Control:
	if _aba == 0 and not _botoes_pagar.is_empty():
		for id in _botoes_pagar:
			var b := _botoes_pagar[id] as Button
			if not b.disabled:
				return b
	return _abas[_aba]


# ---------- Peças ----------

func _rolagem(pai: Control, nome: String, r: Rect2) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.name = nome
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_por_em(pai, s, r)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(v)
	return v


func _painel(pai: Control, r: Rect2, nome: String) -> Panel:
	var p := Panel.new()
	p.name = nome
	p.add_theme_stylebox_override("panel", TemaCelularV4.caixa(TemaCelularV4.FUNDO, TemaCelularV4.LILAS, 1))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_por_em(pai, p, r)
	return p


func _linha(pai: Control, texto: String, r: Rect2, tamanho: int, cor: Color) -> Label:
	var l := _rotulo(texto, tamanho, cor)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.tooltip_text = texto
	_por_em(pai, l, r)
	return l


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _textura(caminho: String, tam: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(caminho)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = tam
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _botao(texto: String, largura: float, altura: float, primario := false) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(largura, altura)
	b.add_theme_font_size_override("font_size", 17)
	b.clip_text = true
	TemaCelularV4.aplicar(b, false, primario)
	return b


func _moeda(centavos: int) -> String:
	return Finance.formatar_moeda(centavos, Game.state.moeda)


## Prende à borda direita da linha: a linha estica com a rolagem e o botão acompanha.
func _direita(c: Control, margem: float, largura: float, y: float, altura: float) -> void:
	c.anchor_left = 1.0
	c.anchor_right = 1.0
	c.anchor_top = 0.0
	c.anchor_bottom = 0.0
	c.offset_left = -margem - largura
	c.offset_right = -margem
	c.offset_top = y
	c.offset_bottom = y + altura


func _por(no: Control, r: Rect2) -> void:
	_por_em(self, no, r)


func _por_em(pai: Control, no: Control, r: Rect2) -> void:
	pai.add_child(no)
	no.position = r.position
	no.size = r.size
