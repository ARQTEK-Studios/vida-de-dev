class_name Responsabilidades
extends RefCounted
## Responsabilidades, permissões e atividades por cargo contratado (sublote 6D, ADR 0040).
## O cargo vem só do contrato. O nível geral do jogador nunca substitui o cargo.

const CAMINHO := "res://data/carreira/responsabilidades_v1.json"
const FLAG := "responsabilidades_v1"

static var _dados: Dictionary = {}


static func dados() -> Dictionary:
	if _dados.is_empty():
		var bruto: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMINHO))
		if bruto is Dictionary:
			_dados = MotorD20._inteiros(bruto)
		else:
			push_error("Catálogo de responsabilidades ilegível: %s" % CAMINHO)
	return _dados


static func ativa() -> bool:
	return MotorD20.habilitado(FLAG)


static func texto(chave: String) -> String:
	return str(dados()["textos"].get(chave, chave))


static func cargos() -> Array:
	return (dados()["cargos"] as Dictionary).keys()


static func cargo(id: String) -> Dictionary:
	return dados()["cargos"].get(id, {})


## Cargo de revisão só na sessão: godot ... -- --cargo-revisao=tech_lead
static func cargo_revisao() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--cargo-revisao="):
			var id := arg.get_slice("=", 1)
			if not cargo(id).is_empty():
				return id
	return ""


## Cargo contratado. Sem indicação no vínculo, usa o mesmo critério antigo do quadro.
static func cargo_atual(s: GameState) -> String:
	var revisao := cargo_revisao()
	if not revisao.is_empty():
		return revisao
	var id := Promocoes.cargo_atual(s)
	if not cargo(id).is_empty():
		return id
	return QuadroSprint.nivel_legado(s)


static func especialidade_atual(s: GameState) -> String:
	var titulo := Promocoes.titulo_origem(s.emprego)
	if titulo.is_empty():
		for c: Dictionary in s.candidaturas:
			if str(c.get("id", "")) == str(s.emprego.get("candidatura", "")):
				titulo = str(c.get("cargo", ""))
	var esp := CatalogoCargos.especialidade_da_vaga({"stack": str(s.emprego.get("stack", "")), "cargo": titulo})
	if (dados()["especialidades"] as Dictionary).has(esp):
		return esp
	esp = CatalogoCargos.especialidade_da_vaga({"stack": DesafiosTrabalho.stack(s), "cargo": titulo})
	return esp if (dados()["especialidades"] as Dictionary).has(esp) else "back"


static func senioridade(id: String) -> int:
	return int(cargo(id).get("senioridade", 1))


static func pode(cargo_id: String, permissao: String) -> bool:
	return (cargo(cargo_id).get("permissoes", []) as Array).has(permissao)


static func permitido(s: GameState, permissao: String) -> bool:
	return pode(cargo_atual(s), permissao)


static func nome_permissao(permissao: String) -> String:
	return str(dados()["permissoes"].get(permissao, permissao))


static func motivo(s: GameState, permissao: String) -> String:
	if permitido(s, permissao):
		return ""
	return texto("sem_permissao") % [CatalogoCargos.nome_cargo(cargo_atual(s)), nome_permissao(permissao)]


static func alvos(esp: String) -> Array:
	return dados()["especialidades"].get(esp, dados()["especialidades"]["back"])


static func habilidade(esp: String) -> String:
	var principais: Array = CatalogoCargos.especialidade(esp).get("principais", [])
	return str(principais[0]) if not principais.is_empty() else "back"


static func formatar(modelo: String, alvo: String) -> String:
	return ContinuidadeExpediente._f(modelo, {"alvo": alvo})


static func atividades(cargo_id: String) -> Array:
	return cargo(cargo_id).get("atividades", [])


static func atividade(cargo_id: String, indice: int) -> Dictionary:
	var lista := atividades(cargo_id)
	if lista.is_empty():
		return {}
	return lista[posmod(indice, lista.size())]


static func nome_feature(cargo_id: String, esp: String, indice: int) -> String:
	var lista: Array = cargo(cargo_id).get("features", [])
	var a := alvos(esp)
	return formatar(str(lista[posmod(indice, lista.size())]), str(a[posmod(indice, a.size())]))


## Marca um card novo com o cargo, a especialidade e a atividade correspondente.
static func aplicar(card: Dictionary, cargo_id: String, esp: String, indice: int, alvo_indice: int = -1) -> void:
	var a := atividade(cargo_id, indice)
	if a.is_empty():
		return
	var lista := alvos(esp)
	var alvo := str(lista[posmod(indice if alvo_indice < 0 else alvo_indice, lista.size())])
	card["titulo"] = formatar(str(a["titulo"]), alvo)
	card["cargo"] = cargo_id
	card["especialidade"] = esp
	card["responsabilidade"] = str(a["id"])
	card["habilidade"] = habilidade(esp)
	if bool(a.get("gestao", false)):
		card["gestao"] = true
	else:
		card.erase("gestao")


## Reescreve só os cards e features criados agora. Pendências carregadas ficam como estavam.
static func aplicar_sprint(s: GameState, sprint: Dictionary, primeiro_card: int, primeira_feature: int) -> void:
	var c := cargo_atual(s)
	var esp := especialidade_atual(s)
	var numero := int(sprint.get("numero", 1))
	sprint["cargo"] = c
	var features: Array = sprint["features"]
	var indice_feature := {}
	for i in range(primeira_feature, features.size()):
		var k := s.semente + numero + i - primeira_feature
		features[i]["nome"] = nome_feature(c, esp, k)
		indice_feature[str(features[i]["id"])] = k
	var tarefas: Array = sprint["tarefas"]
	for i in range(primeiro_card, tarefas.size()):
		var card: Dictionary = tarefas[i]
		aplicar(card, c, esp, numero + i - primeiro_card, int(indice_feature.get(str(card.get("feature", "")), i)))


static func categorias(cargo_id: String) -> Array:
	var lista: Array = []
	for a: Dictionary in atividades(cargo_id):
		if not lista.has(str(a["categoria"])):
			lista.append(str(a["categoria"]))
	return lista


## Refinamento: usa a atividade do cargo que combina com a categoria escolhida.
static func aplicar_refinamento(s: GameState, itens: Array, categoria: String, alvo: String, seq: int) -> void:
	if itens.is_empty():
		return
	var c := cargo_atual(s)
	var esp := especialidade_atual(s)
	var lista := atividades(c)
	var inicio := posmod(seq, lista.size())
	for i in lista.size():
		var k := posmod(seq + i, lista.size())
		if str(lista[k]["categoria"]) == categoria:
			inicio = k
			break
	var indice_alvo := maxi(0, alvos(esp).find(alvo))
	var nome := formatar(str(lista[inicio]["titulo"]), alvo)
	for i in itens.size():
		var item: Dictionary = itens[i]
		item["feature"]["nome"] = nome
		aplicar(item["card"], c, esp, inicio + i, indice_alvo)


## Desafios do cargo do card. Cards antigos seguem o cargo atual.
static func desafios(s: GameState, card: Dictionary) -> Array:
	var c := str(card.get("cargo", cargo_atual(s)))
	var lista: Array = (cargo(c).get("desafios", []) as Array).duplicate()
	if CatalogoCargos.eh_novo(c):
		lista.append_array(CatalogoCargos.conteudo(c).get("trabalho", []))
	else:
		var stack := DesafiosTrabalho.stack(s)
		var por_stack: Dictionary = QuadroSprint.dados().get(stack, QuadroSprint.dados().get("back", {}))
		lista.append_array(por_stack.get(c, por_stack.get("junior", [])))
	return lista
