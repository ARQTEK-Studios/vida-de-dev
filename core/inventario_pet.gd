extends RefCounted
## Adaptador para a futura Mochila. O jogo ainda não tem inventário; este módulo não
## cria estoque nem consome itens. A Mochila deverá fornecer os itens por este contrato.

const CATEGORIAS := {
	"alimentar": "racao",
	"petisco": "petisco",
}


static func disponivel() -> bool:
	return false


static func itens(_s: GameState, _acao: String) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	return lista


static func consultar(s: GameState, acao: String) -> Dictionary:
	if not CATEGORIAS.has(acao):
		return {"ok": false, "motivo": "Ação inválida.", "itens": []}
	if s.pet.is_empty():
		return {"ok": false, "motivo": "Você ainda não tem um pet.", "itens": []}
	return {
		"ok": false,
		"categoria": str(CATEGORIAS[acao]),
		"motivo": "A Mochila ainda não está disponível.",
		"itens": itens(s, acao),
	}


## Nenhuma unidade é consumida enquanto não houver Mochila e balanceamento aprovados.
static func consumir(_s: GameState, _acao: String, _item: String, _operacao: String) -> Array[String]:
	var eventos: Array[String] = []
	return eventos
