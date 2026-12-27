class_name CutsceneAcademia
extends RefCounted
## Configuração da cutscene de academia (Academia V1). Monta fundo regional, braços do físico
## do jogador com a pele recolorida pelo algoritmo aprovado do Paper Doll e a animação de
## duas roscas simultâneas (4 s cada), conforme o layout.json do pacote.

const LAYOUT := "res://assets/art/autocuidado/academia_v1/layout.json"
const DURACAO := 8.0
const REPETICOES := 2
const SEGUNDOS_REPETICAO := 4.0
## Tempos de cada repetição: baixo, alto (subida controlada), pausa breve no alto, baixo.
const CHAVES := [0.0, 1.6, 2.15, 4.0]
const BASE_Y := 470.0
const PICO_Y := 406.0
const X := {"esquerdo": 195.0, "direito": 649.0}
const PARA_DENTRO := 12.0
const PIVO := Vector2(90, 176)
const TRANSICAO := 0.4
const ESTATICA := 1.2

## Frases do retorno (sátira curta, sem trocar a informação).
const FRASES: Array[String] = [
	"Bug em produção não se resolve no supino.",
	"Hoje o único peso foi o halter.",
	"Duas repetições. O backlog continua no mesmo peso.",
]


static func montar(s: GameState) -> Dictionary:
	return configuracao(s.personagem, CatalogoAcademia.chave_do_estado(s))


static func configuracao(aparencia: Dictionary, chave_fundo: String) -> Dictionary:
	var corpo := CatalogoAcademia.corpo_valido(str(aparencia.get("corpo", "medio")))
	var cor := PaperDoll.cor_da_camada("corpo", aparencia) # alpha 0 = Pintada (PNG original)
	var atores: Array[Dictionary] = []
	for lado in CatalogoAcademia.LADOS:
		atores.append({"nome": lado, "textura": textura_braco(corpo, lado, cor), "offset": -PIVO,
			"posicao": Vector2(float(X[lado]), BASE_Y)})
	return {
		"fundo": load(CatalogoAcademia.caminho_fundo(chave_fundo)) as Texture2D,
		"chave_fundo": chave_fundo,
		"corpo": corpo,
		"atores": atores,
		"animacao": animacao(),
		"duracao": DURACAO,
		"transicao": TRANSICAO,
		"estatica": ESTATICA,
		"quadro_parado": {"esquerdo": Vector2(float(X["esquerdo"]) + PARA_DENTRO, PICO_Y), "direito": Vector2(float(X["direito"]) - PARA_DENTRO, PICO_Y)},
	}


static func animacao() -> Animation:
	var anim := Animation.new()
	anim.length = DURACAO
	anim.loop_mode = Animation.LOOP_NONE
	for lado in CatalogoAcademia.LADOS:
		var x := float(X[lado])
		var dentro := PARA_DENTRO if lado == "esquerdo" else -PARA_DENTRO
		var trilha := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(trilha, NodePath("%s:position" % lado))
		anim.track_set_interpolation_type(trilha, Animation.INTERPOLATION_CUBIC)
		for rep in REPETICOES:
			var t := float(rep) * SEGUNDOS_REPETICAO
			anim.track_insert_key(trilha, t + CHAVES[0], Vector2(x, BASE_Y))
			anim.track_insert_key(trilha, t + CHAVES[1], Vector2(x + dentro, PICO_Y))
			anim.track_insert_key(trilha, t + CHAVES[2], Vector2(x + dentro, PICO_Y))
			anim.track_insert_key(trilha, t + CHAVES[3], Vector2(x, BASE_Y))
	return anim


## Braço do físico com a pele do jogador. Sem cor (Pintada), devolve o PNG original.
static func textura_braco(corpo: String, lado: String, cor: Color) -> Texture2D:
	var original := load(CatalogoAcademia.caminho_braco(corpo, lado)) as Texture2D
	if original == null or cor.a == 0.0:
		return original
	var mascara_tex := load(CatalogoAcademia.caminho_mascara(corpo, lado)) as Texture2D
	if mascara_tex == null:
		return original
	var sprite := original.get_image()
	var mascara := mascara_tex.get_image()
	if sprite.get_size() != mascara.get_size():
		return original
	if sprite.is_compressed():
		sprite.decompress()
	if mascara.is_compressed():
		mascara.decompress()
	sprite.convert(Image.FORMAT_RGBA8)
	return ImageTexture.create_from_image(PaperDoll.recolorir(sprite, mapa_de_sombra(sprite, mascara), cor))


## Converte a máscara binária no mapa do Paper Doll: G 0 preserva o pixel (halter, manga,
## contorno); na pele, G = luminância relativa ao tom mediano da pele × 128. O tom mediano
## vira a cor escolhida e as sombras e luzes do desenho continuam (sem aparência lavada).
static func mapa_de_sombra(sprite: Image, mascara: Image) -> Image:
	var w := sprite.get_width()
	var h := sprite.get_height()
	var lums: Array[float] = []
	for y in h:
		for x in w:
			if eh_pele(sprite, mascara, x, y):
				lums.append(sprite.get_pixel(x, y).get_luminance())
	var mapa := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	if lums.is_empty():
		return mapa
	lums.sort()
	var referencia := maxf(lums[lums.size() >> 1], 0.01)
	for y in h:
		for x in w:
			if eh_pele(sprite, mascara, x, y):
				mapa.set_pixel(x, y, Color8(0, sombra(sprite.get_pixel(x, y).get_luminance(), referencia), 0, 255))
	return mapa


## Mesma faixa dos mapas aprovados do Paper Doll (sombras ~64, base 128, luz até 144): as
## luzes do desenho (até ~173) são comprimidas para 128–144, senão a pele clara estoura
## em branco. As sombras ficam como estão.
const SOMBRA_MIN := 40
const LUZ_MAX := 144
const LUZ_ORIGINAL_MAX := 173.0


static func sombra(luminancia: float, referencia: float) -> int:
	var v := luminancia / referencia * 128.0
	if v > 128.0:
		v = 128.0 + (v - 128.0) * float(LUZ_MAX - 128) / (LUZ_ORIGINAL_MAX - 128.0)
	return clampi(roundi(v), SOMBRA_MIN, LUZ_MAX)


static func eh_pele(sprite: Image, mascara: Image, x: int, y: int) -> bool:
	return sprite.get_pixel(x, y).a > 0.0 and mascara.get_pixel(x, y).r >= 0.5


static func frase(semente: int) -> String:
	return FRASES[posmod(semente, FRASES.size())]
