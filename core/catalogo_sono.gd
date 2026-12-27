class_name CatalogoSono
extends RefCounted
## Sono V1: resolve o imóvel, a residência e o período do relógio para a arte da cutscene.
## As chaves de arte não são IDs do save. Nada aqui altera o estado ou a mobília.

const PASTA := "res://assets/art/autocuidado/sono_v1"
const MORADIA_JOGAVEL := "quitinete"
const QUARTOS := {
	"quitinete": "quitinete",
	"kitnet": "quitinete",
	"apartamento": "apartamento",
	"casa": "casa",
}
## Só países cadastrados em Catalogo.REGIOES. jp, ca e fr ficam reservados.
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
const RESERVADAS: Array[String] = ["jp", "ca", "fr"]


static func periodo(minuto: int) -> String:
	return "noite" if CatalogoMoradiasV1.periodo_de(minuto) == "noite" else "dia"


static func layout() -> Dictionary:
	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "/layout.json"))
	return lido as Dictionary if lido is Dictionary else {}


## `existe` permite testar a ausência de arquivos sem alterar os assets.
static func resolver(s: GameState, moradia: String = MORADIA_JOGAVEL, existe: Callable = Callable()) -> Dictionary:
	var tem := func(caminho: String) -> bool:
		if caminho.is_empty():
			return false
		if existe.is_valid():
			return bool(existe.call(caminho))
		return ResourceLoader.exists(caminho)
	var quarto := str(QUARTOS.get(moradia, "neutro"))
	var fallback_quarto := quarto == "neutro"
	if not _par_existe(quarto, tem):
		quarto = "neutro"
		fallback_quarto = true
	var disponivel := _par_existe(quarto, tem)
	var periodo_jogo := CatalogoMoradiasV1.periodo_de(s.minuto) if s != null else "dia"
	var fase := periodo(s.minuto) if s != null else "dia"
	var residencial := str(QUARTOS.get(moradia, "")) == "casa"
	var paisagem := ""
	var chave := ""
	var fallback := false

	var grupo := s.regiao_grupo if s != null else ""
	var lugar := s.regiao_lugar if s != null else ""
	var cadastrado := _cadastrado(grupo, lugar)
	# A casa mostra jardim/bairro; as demais vistas urbanas poderiam mostrar um marco errado.
	if cadastrado and not residencial:
		var regiao := CatalogoMoradiasV1.id_regiao(grupo, lugar)
		var oficial := CatalogoMoradiasV1.caminho_paisagem(regiao, periodo_jogo)
		if not oficial.is_empty() and not oficial.begins_with("res://"):
			oficial = "res://" + oficial
		if bool(tem.call(oficial)):
			paisagem = oficial
			chave = "oficial_" + regiao
		else:
			var pais := Feriados.pais_da_regiao(grupo, lugar)
			var arte := str(ARTE_POR_PAIS.get(pais, ""))
			# A arte br representa apenas o litoral de João Pessoa, na Paraíba.
			if pais == "Brasil" and lugar != "Paraíba":
				arte = ""
			if not arte.is_empty():
				var caminho := _caminho(fase, arte)
				if bool(tem.call(caminho)):
					paisagem = caminho
					chave = arte
	if paisagem.is_empty():
		fallback = true
		var opcoes: Array[String] = ["neutro_urbano", "neutro_bairro"]
		if residencial:
			opcoes = ["neutro_jardim", "neutro_bairro", "neutro_rural"]
		for opcao in opcoes:
			var caminho := _caminho(fase, opcao)
			if bool(tem.call(caminho)):
				paisagem = caminho
				chave = opcao
				break
	return {
		"moradia": moradia,
		"quarto": quarto,
		"caminho_quarto": "%s/quartos/%s.png" % [PASTA, quarto] if disponivel else "",
		"caminho_coberta": "%s/cobertas/%s.png" % [PASTA, quarto] if disponivel else "",
		"paisagem": chave,
		"caminho_paisagem": paisagem,
		"periodo": fase,
		"periodo_jogo": periodo_jogo,
		"fallback_quarto": fallback_quarto,
		"fallback_paisagem": fallback,
	}


static func _par_existe(quarto: String, tem: Callable) -> bool:
	return bool(tem.call("%s/quartos/%s.png" % [PASTA, quarto])) and bool(tem.call("%s/cobertas/%s.png" % [PASTA, quarto]))


static func _caminho(fase: String, chave: String) -> String:
	return "%s/paisagens/%s/%s.png" % [PASTA, fase, chave]


static func _cadastrado(grupo: String, lugar: String) -> bool:
	if not Catalogo.REGIOES.has(grupo):
		return false
	for l in Catalogo.REGIOES[grupo].get("lugares", []):
		if str(l.get("nome", "")) == lugar:
			return true
	return false
