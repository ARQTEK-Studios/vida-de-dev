class_name CatalogoCaminhadaV3C
extends RefCounted
## Caminhada modular V3C.2. Resolve as 72 geometrias pela aparência real.
## Cabelo, barba, óculos e cor não entram na elegibilidade do corpo.

const MANIFESTO := "res://assets/art/personagem/paper/caminhada_v3c/manifesto.json"
const RAIZ := "caminhada_v3c/"
const DIRECOES: Array[String] = ["frente", "costas", "direita", "esquerda"]
const QUADROS := 4
const ATLAS := Vector2i(512, 1024)
const SEXOS: Array[String] = ["m", "f"]
const CORPOS: Array[String] = ["magro", "medio", "musculoso", "gordo"]
const ALTURAS: Array[String] = ["baixo", "medio", "alto"]
const ROUPAS: Array[String] = ["camiseta", "moletom", "social"]
const CABELOS: Array[String] = ["careca", "raspado", "curto", "longo", "cacheado"]
const CAMADAS: Array[String] = ["corpo", "roupa", "calca", "calcado"]
const MAPAS: Array[String] = ["corpo", "roupa", "calca"]
const BOB: Array[int] = [0, -1, 0, -1]

static var _manifesto: Dictionary = {}


static func manifesto() -> Dictionary:
	if _manifesto.is_empty():
		var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFESTO))
		if typeof(lido) == TYPE_DICTIONARY:
			_manifesto = lido
	return _manifesto


static func recarregar() -> void:
	_manifesto = {}
	manifesto()


static func peca_roupa(aparencia: Dictionary) -> String:
	var peca := str(aparencia.get("peca", aparencia.get("roupa", "")))
	if peca == "camisa":
		return "social"
	return peca


static func corpo_id(aparencia: Dictionary) -> String:
	var corpo := str(aparencia.get("corpo", ""))
	if corpo != "":
		return corpo
	return str(aparencia.get("fisico", ""))


static func look_id(aparencia: Dictionary) -> String:
	var sexo := str(aparencia.get("sexo", ""))
	var corpo := corpo_id(aparencia)
	var altura := str(aparencia.get("altura", ""))
	var roupa := peca_roupa(aparencia)
	if sexo not in SEXOS or corpo not in CORPOS or altura not in ALTURAS or roupa not in ROUPAS:
		return ""
	return "%s_%s_%s_%s" % [sexo, corpo, altura, roupa]


static func pasta_look(aparencia: Dictionary) -> String:
	var id := look_id(aparencia)
	if id == "":
		return ""
	var partes := id.split("_")
	return "%slooks/%s/%s/%s/%s/" % [RAIZ, partes[0], partes[1], partes[2], partes[3]]


static func relativo_atlas(aparencia: Dictionary, camada: String) -> String:
	var pasta := pasta_look(aparencia)
	if pasta == "" or camada == "":
		return ""
	return "%s%s.png" % [pasta, camada]


static func relativo_cabeca(sexo: String, direcao: String, peca: String) -> String:
	if sexo not in SEXOS or direcao not in ["costas", "direita", "esquerda"] or peca == "":
		return ""
	return "%scabecas/%s/%s/%s.png" % [RAIZ, sexo, direcao, peca]


static func cabelo_camada(cabelo: String) -> String:
	if cabelo in ["careca", "raspado"]:
		return ""
	if cabelo in ["curto", "longo", "cacheado"]:
		return "cabelo_%s" % cabelo
	return ""


static func arquivos_do_look(aparencia: Dictionary) -> Array[String]:
	var saida: Array[String] = []
	var pasta := pasta_look(aparencia)
	if pasta == "":
		return saida
	for camada in CAMADAS:
		saida.append("%s%s.png" % [pasta, camada])
	for mapa in MAPAS:
		saida.append("%s%s_mapa.png" % [pasta, mapa])
	return saida


static func arquivos_cabecas() -> Array[String]:
	var saida: Array[String] = []
	for sexo in SEXOS:
		for direcao in ["costas", "direita", "esquerda"]:
			var nomes: Array[String] = ["cabeca", "cabelo_curto", "cabelo_longo", "cabelo_cacheado", "oculos"]
			if sexo == "m" and direcao != "costas":
				nomes.append_array(["barba_curta", "barba_longa", "bigode"])
			for nome in nomes:
				saida.append(relativo_cabeca(sexo, direcao, nome))
				if nome != "oculos":
					saida.append(relativo_cabeca(sexo, direcao, nome + "_mapa"))
	return saida


static func ausentes(aparencia: Dictionary = {}) -> Array[String]:
	var faltas: Array[String] = []
	var looks: Array = []
	if aparencia.is_empty():
		looks = manifesto().get("looks", [])
	else:
		looks = [aparencia]
	for item in looks:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var dados: Dictionary = item
		if dados.has("roupa") and not dados.has("peca"):
			dados = dados.duplicate()
			dados["peca"] = "camisa" if str(dados.get("roupa", "")) == "social" else str(dados.get("roupa", ""))
		for relativo in arquivos_do_look(dados):
			if not CatalogoPaper.existe(relativo):
				faltas.append(relativo)
	if aparencia.is_empty():
		for relativo in arquivos_cabecas():
			if not CatalogoPaper.existe(relativo):
				faltas.append(relativo)
	return faltas


static func pronto(aparencia: Dictionary) -> bool:
	if look_id(aparencia) == "":
		return false
	if not CatalogoPaper.combinacao_pronta(aparencia):
		return false
	var cabelo := str(aparencia.get("cabelo", ""))
	if cabelo not in CABELOS:
		return false
	return ausentes(aparencia).is_empty()


static func diagnostico(aparencia: Dictionary) -> String:
	var id := look_id(aparencia)
	if id == "":
		return "geometria sem atlas V3C.2: sexo=%s corpo=%s altura=%s peca=%s" % [
			str(aparencia.get("sexo", "")),
			corpo_id(aparencia),
			str(aparencia.get("altura", "")),
			str(aparencia.get("peca", aparencia.get("roupa", ""))),
		]
	var cabelo := str(aparencia.get("cabelo", ""))
	if cabelo not in CABELOS:
		return "cabelo sem arte de caminhada V3C.2: %s" % cabelo
	if not CatalogoPaper.combinacao_pronta(aparencia):
		return "paper doll incompleto: %s" % ", ".join(CatalogoPaper.faltas_da_combinacao(aparencia))
	var faltas := ausentes(aparencia)
	if not faltas.is_empty():
		return "atlas V3C.2 ausente: %s" % faltas[0]
	return ""


static func deslocamento_cabeca(altura: String, quadro: int) -> int:
	var base := CatalogoPaper.deslocamento_cabeca(altura, "base")
	var bob := BOB[clampi(quadro, 0, QUADROS - 1)]
	return base + bob


static func indice_direcao(direcao: String) -> int:
	return DIRECOES.find(direcao)


static func regiao_quadro(direcao: String, quadro: int) -> Rect2i:
	var linha := indice_direcao(direcao)
	if linha < 0:
		return Rect2i()
	var q := clampi(quadro, 0, QUADROS - 1)
	return Rect2i(q * 128, linha * 256, 128, 256)
