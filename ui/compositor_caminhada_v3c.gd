class_name CompositorCaminhadaV3C
extends RefCounted
## Compõe o quadro modular da caminhada V3C.2. Não move o personagem e não grava save.
## Cache limitado à geometria ativa. A cabeça frontal reusa o catálogo atual.

const LIMITE_CACHE := 96

static var _atlas: Dictionary = {}
static var _quadros: Dictionary = {}
static var _look_ativo := ""
static var cargas_atlas := 0
static var recomposicoes := 0


static func invalidar() -> void:
	_atlas.clear()
	_quadros.clear()
	_look_ativo = ""


static func tamanho_cache() -> int:
	return _quadros.size()


static func atlas_carregados() -> int:
	return _atlas.size()


static func compor(aparencia: Dictionary, direcao: String, quadro: int) -> Image:
	if not CatalogoCaminhadaV3C.pronto(aparencia):
		return Image.new()
	if direcao not in CatalogoCaminhadaV3C.DIRECOES:
		return Image.new()
	var q := clampi(quadro, 0, CatalogoCaminhadaV3C.QUADROS - 1)
	var look := CatalogoCaminhadaV3C.look_id(aparencia)
	if look != _look_ativo:
		_atlas.clear()
		_quadros.clear()
		_look_ativo = look
	var chave := _chave(aparencia, direcao, q)
	if _quadros.has(chave):
		return _quadros[chave]
	var img := _montar(aparencia, direcao, q)
	if img.get_width() != ContratoPersonagem.largura() or img.get_height() != ContratoPersonagem.altura():
		return Image.new()
	if _quadros.size() >= LIMITE_CACHE:
		_quadros.clear()
	_quadros[chave] = img
	recomposicoes += 1
	return img


static func _chave(aparencia: Dictionary, direcao: String, quadro: int) -> String:
	var partes: PackedStringArray = PackedStringArray([
		CatalogoCaminhadaV3C.look_id(aparencia),
		direcao,
		str(quadro),
		str(aparencia.get("cabelo", "")),
		str(aparencia.get("barba_estilo", "")),
		"1" if bool(aparencia.get("oculos", false)) else "0",
		str(aparencia.get("expressao", "neutro")),
		str(aparencia.get("quadro_rosto", "base")),
		str(aparencia.get("pele", "")),
		str(aparencia.get("cor_cabelo", "")),
		str(aparencia.get("cor_roupa", "")),
		str(aparencia.get("cor_calca", "")),
		str(aparencia.get("cores_personalizadas", [])),
	])
	return "|".join(partes)


static func _montar(aparencia: Dictionary, direcao: String, quadro: int) -> Image:
	var w := ContratoPersonagem.largura()
	var h := ContratoPersonagem.altura()
	var saida := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var camadas := {}
	for nome in CatalogoCaminhadaV3C.CAMADAS:
		var parte := _quadro_atlas(aparencia, str(nome), direcao, quadro, nome in CatalogoCaminhadaV3C.MAPAS)
		if parte.get_width() != w or parte.get_height() != h:
			push_error("Caminhada V3C.2: atlas inválido %s %s" % [CatalogoCaminhadaV3C.look_id(aparencia), nome])
			return Image.new()
		camadas[nome] = parte
	var dy := CatalogoCaminhadaV3C.deslocamento_cabeca(str(aparencia.get("altura", "medio")), quadro)
	if direcao == "frente":
		_frente(saida, aparencia, camadas, dy)
	else:
		_lado(saida, aparencia, camadas, direcao, dy)
	return saida


static func _frente(saida: Image, aparencia: Dictionary, camadas: Dictionary, dy: int) -> void:
	var visual := aparencia.duplicate()
	var pedido := CatalogoPaper.camadas_de(visual)
	_colar_relativo(saida, str(pedido.get("cabelo_tras", "")), aparencia, "cabelo_tras", dy)
	_colar(saida, camadas["corpo"], 0)
	_colar_relativo(saida, str(pedido.get("cabeca", "")), aparencia, "cabeca", dy)
	_colar(saida, camadas["calca"], 0)
	_colar(saida, camadas["calcado"], 0)
	_colar(saida, camadas["roupa"], 0)
	_colar_relativo(saida, str(pedido.get("barba", "")), aparencia, "barba", dy)
	_colar_relativo(saida, str(pedido.get("bigode", "")), aparencia, "bigode", dy)
	_colar_relativo(saida, str(pedido.get("cabelo_frente", "")), aparencia, "cabelo_frente", dy)
	_colar_relativo(saida, str(pedido.get("oculos", "")), aparencia, "oculos", dy)


static func _lado(saida: Image, aparencia: Dictionary, camadas: Dictionary, direcao: String, dy: int) -> void:
	_colar(saida, camadas["corpo"], 0)
	_colar(saida, camadas["calca"], 0)
	_colar(saida, camadas["calcado"], 0)
	_colar(saida, camadas["roupa"], 0)
	var sexo := str(aparencia.get("sexo", "m"))
	_colar_relativo(saida, CatalogoCaminhadaV3C.relativo_cabeca(sexo, direcao, "cabeca"), aparencia, "cabeca", dy)
	var cabelo := CatalogoCaminhadaV3C.cabelo_camada(str(aparencia.get("cabelo", "")))
	if cabelo != "":
		_colar_relativo(saida, CatalogoCaminhadaV3C.relativo_cabeca(sexo, direcao, cabelo), aparencia, "cabelo_frente", dy)
	if sexo == "m" and direcao != "costas":
		var estilo := str(aparencia.get("barba_estilo", "nenhuma"))
		if estilo in ["", "nenhuma"] and bool(aparencia.get("barba", false)):
			estilo = "curta"
		if estilo == "barba":
			estilo = "curta"
		if estilo in ["curta", "longa"]:
			_colar_relativo(saida, CatalogoCaminhadaV3C.relativo_cabeca(sexo, direcao, "barba_%s" % estilo), aparencia, "barba", dy)
		if estilo == "bigode":
			_colar_relativo(saida, CatalogoCaminhadaV3C.relativo_cabeca(sexo, direcao, "bigode"), aparencia, "bigode", dy)
	if bool(aparencia.get("oculos", false)):
		_colar_relativo(saida, CatalogoCaminhadaV3C.relativo_cabeca(sexo, direcao, "oculos"), aparencia, "oculos", dy)


static func _quadro_atlas(aparencia: Dictionary, camada: String, direcao: String, quadro: int, com_mapa: bool) -> Image:
	var relativo := CatalogoCaminhadaV3C.relativo_atlas(aparencia, camada)
	var atlas := _carregar_atlas(relativo)
	var recorte := CatalogoCaminhadaV3C.regiao_quadro(direcao, quadro)
	if atlas.get_width() != CatalogoCaminhadaV3C.ATLAS.x or atlas.get_height() != CatalogoCaminhadaV3C.ATLAS.y:
		return Image.new()
	var parte := atlas.get_region(recorte)
	if parte.get_format() != Image.FORMAT_RGBA8:
		parte.convert(Image.FORMAT_RGBA8)
	if not com_mapa:
		return parte
	var mapa_atlas := _carregar_atlas(CatalogoCaminhadaV3C.relativo_atlas(aparencia, camada + "_mapa"))
	if mapa_atlas.get_width() != CatalogoCaminhadaV3C.ATLAS.x:
		return parte
	var mapa := mapa_atlas.get_region(recorte)
	return PaperDoll.recolorir(parte, mapa, PaperDoll.cor_da_camada(camada, aparencia))


static func _carregar_atlas(relativo: String) -> Image:
	if relativo == "":
		return Image.new()
	if _atlas.has(relativo):
		return _atlas[relativo]
	var img := Image.new()
	var caminho := CatalogoPaper.caminho(relativo)
	if not FileAccess.file_exists(caminho):
		return img
	var recurso = load(caminho)
	if recurso is Texture2D:
		var lida := (recurso as Texture2D).get_image()
		if lida != null and lida.get_width() > 0:
			if lida.get_format() != Image.FORMAT_RGBA8:
				lida.convert(Image.FORMAT_RGBA8)
			_atlas[relativo] = lida
			cargas_atlas += 1
			return lida
	if img.load(caminho) != OK:
		return Image.new()
	if img.get_width() > 0:
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
		_atlas[relativo] = img
		cargas_atlas += 1
	return img


static func _colar_relativo(saida: Image, relativo: String, aparencia: Dictionary, nome: String, dy: int) -> void:
	if relativo == "":
		return
	var parte := PaperDoll.carregar(relativo)
	if parte.get_width() != ContratoPersonagem.largura() or parte.get_height() != ContratoPersonagem.altura():
		return
	var mapa := PaperDoll.carregar(PaperDoll.caminho_mapa(relativo))
	if mapa.get_width() == parte.get_width() and mapa.get_height() == parte.get_height():
		parte = PaperDoll.recolorir(parte, mapa, PaperDoll.cor_da_camada(nome, aparencia))
	_colar(saida, parte, dy)


static func _colar(saida: Image, parte: Image, dy: int) -> void:
	if parte.get_width() <= 0:
		return
	var pronta := parte
	if dy != 0:
		pronta = PaperDoll.deslocar(parte, dy)
	saida.blend_rect(pronta, Rect2i(0, 0, pronta.get_width(), pronta.get_height()), Vector2i.ZERO)
