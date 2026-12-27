class_name CatalogoAcademia
extends RefCounted
## Academia V1 (ADR 0026, revisão 2026-12-27): fundo regional e peças da cutscene.
## Fonte de verdade da residência: GameState.regiao_grupo/regiao_lugar, resolvidos para o
## país por Feriados.pais_da_regiao (o mesmo usado por calendário e feriados). Não muda o
## catálogo de regiões. As chaves de arte (br, us...) são do pacote, não IDs do jogo.

const PASTA := "res://assets/art/autocuidado/academia_v1"
const NEUTRO := "neutro"
const CORPOS: Array[String] = ["magro", "medio", "musculoso", "gordo"]
const LADOS: Array[String] = ["esquerdo", "direito"]

## País resolvido do jogo → chave de arte. Só países que existem no catálogo atual.
## Uruguai, Holanda, Irlanda e Polônia ainda não têm arte: caem no neutro.
## jp, ca e fr ficam reservados (o jogo não tem Japão, Canadá nem França).
const ARTE_POR_PAIS := {
	"Brasil": "br",
	"EUA": "us",
	"Portugal": "pt",
	"Alemanha": "de",
	"Argentina": "ar",
	"Colômbia": "co",
	"México": "mx",
	"Chile": "cl",
	"Espanha": "es",
}

## A arte do Brasil é litorânea (inspirada em João Pessoa). Estados sem litoral usam o neutro
## até haver arte própria, para não mostrar praia em Brasília, Minas ou Manaus.
const BRASIL_SEM_LITORAL: Array[String] = ["Minas Gerais", "Distrito Federal", "Amazonas"]

const CHAVES_RESERVADAS: Array[String] = ["jp", "ca", "fr"]


## Chave de arte para a residência atual. Desconhecido, sem país ou sem arte: neutro.
static func resolver_fundo_academia(grupo: String, lugar: String) -> String:
	var pais := Feriados.pais_da_regiao(grupo, lugar)
	if pais.is_empty():
		return NEUTRO
	if pais == "Brasil" and BRASIL_SEM_LITORAL.has(lugar):
		return NEUTRO
	# O lugar precisa existir no catálogo do grupo (save corrompido ou lugar removido: neutro).
	if not _lugar_existe(grupo, lugar):
		return NEUTRO
	return str(ARTE_POR_PAIS.get(pais, NEUTRO))


static func chave_do_estado(s: GameState) -> String:
	if s == null:
		return NEUTRO
	return resolver_fundo_academia(s.regiao_grupo, s.regiao_lugar)


## Caminho do fundo; recurso ausente cai no neutro, sem erro fatal.
static func caminho_fundo(chave: String) -> String:
	var caminho := "%s/cenarios/%s.png" % [PASTA, chave]
	if ResourceLoader.exists(caminho):
		return caminho
	return "%s/cenarios/%s.png" % [PASTA, NEUTRO]


static func corpo_valido(corpo: String) -> String:
	return corpo if CORPOS.has(corpo) else "medio"


static func caminho_braco(corpo: String, lado: String) -> String:
	return "%s/bracos/%s_%s.png" % [PASTA, corpo_valido(corpo), lado]


static func caminho_mascara(corpo: String, lado: String) -> String:
	return "%s/mascaras/%s_%s.png" % [PASTA, corpo_valido(corpo), lado]


## Matriz completa do catálogo atual: grupo, lugar, país resolvido e arte escolhida.
static func matriz() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for grupo in Catalogo.REGIOES:
		for l in Catalogo.REGIOES[grupo].get("lugares", []):
			var lugar := str(l.get("nome", ""))
			lista.append({"grupo": str(grupo), "lugar": lugar, "pais": Feriados.pais_da_regiao(str(grupo), lugar),
				"arte": resolver_fundo_academia(str(grupo), lugar)})
	return lista


static func _lugar_existe(grupo: String, lugar: String) -> bool:
	if not Catalogo.REGIOES.has(grupo):
		return false
	for l in Catalogo.REGIOES[grupo].get("lugares", []):
		if str(l.get("nome", "")) == lugar:
			return true
	return false
