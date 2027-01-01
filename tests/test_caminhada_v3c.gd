extends "res://tests/caso_de_teste.gd"
## Caminhada modular V3C.2: 72 geometrias, 1152 quadros de corpo e o caso do save.


func _base() -> Dictionary:
	return {
		"sexo": "m", "corpo": "gordo", "altura": "medio", "peca": "camiseta",
		"cabelo": "curto", "barba": true, "barba_estilo": "longa", "oculos": false,
		"pele": "f2b48a", "cor_cabelo": "3b2418", "cor_roupa": "e0475a", "cor_calca": "34508a",
		"cores_personalizadas": [],
	}


func test_caso_do_save_gordo_sem_oculos_anda() -> void:
	CatalogoCaminhadaV3C.recarregar()
	var aparencia := _base()
	igual(CatalogoCaminhada.preset_de(aparencia), "m_gordo_medio_camiseta", "look do save")
	igual(CatalogoCaminhada.familia(CatalogoCaminhada.preset_de(aparencia)), "v3c", "família v3c")
	igual(CatalogoCaminhada.limitacao(aparencia), "", "sem limitação de preset")
	verdadeiro(not CatalogoCaminhada.limitacao(aparencia).contains("precisa medio"), "não exige corpo médio")
	verdadeiro(not CatalogoCaminhada.limitacao(aparencia).contains("precisa true"), "não exige óculos")
	var com_oculos := aparencia.duplicate(true)
	com_oculos["oculos"] = true
	igual(CatalogoCaminhada.preset_de(com_oculos), CatalogoCaminhada.preset_de(aparencia), "óculos não muda o look")
	igual(str(aparencia.get("corpo", "")), "gordo", "corpo permanece gordo")


func test_setenta_e_duas_geometrias_e_1152_quadros() -> void:
	CatalogoCaminhadaV3C.recarregar()
	CompositorCaminhadaV3C.invalidar()
	igual(CatalogoCaminhadaV3C.ausentes().size(), 0, "arquivos de produção presentes")
	var looks := 0
	var quadros := 0
	for sexo in CatalogoCaminhadaV3C.SEXOS:
		for corpo in CatalogoCaminhadaV3C.CORPOS:
			for altura in CatalogoCaminhadaV3C.ALTURAS:
				for roupa in CatalogoCaminhadaV3C.ROUPAS:
					var aparencia := _base()
					aparencia["sexo"] = sexo
					aparencia["corpo"] = corpo
					aparencia["altura"] = altura
					aparencia["peca"] = "camisa" if roupa == "social" else roupa
					aparencia["cabelo"] = "curto"
					aparencia["barba"] = sexo == "m"
					aparencia["barba_estilo"] = "longa" if sexo == "m" else "nenhuma"
					aparencia["oculos"] = false
					igual(CatalogoCaminhada.preset_de(aparencia), "%s_%s_%s_%s" % [sexo, corpo, altura, roupa], "geometria")
					looks += 1
					for direcao in CatalogoCaminhadaV3C.DIRECOES:
						var vistos := {}
						for quadro in CatalogoCaminhadaV3C.QUADROS:
							var img := CompositorCaminhadaV3C.compor(aparencia, direcao, quadro)
							igual(img.get_width(), 128, "largura")
							igual(img.get_height(), 256, "altura")
							verdadeiro(img.get_used_rect().has_area(), "quadro com pixels")
							vistos[hash(img.get_data())] = true
							quadros += 1
						igual(vistos.size(), 4, "%s %s quatro poses" % [CatalogoCaminhadaV3C.look_id(aparencia), direcao])
	igual(looks, 72, "72 geometrias")
	igual(quadros, 1152, "1152 quadros de corpo")


func test_cabelo_barba_oculos_e_cor_nao_bloqueiam() -> void:
	var aparencia := _base()
	for cabelo in ["curto", "longo", "cacheado", "careca", "raspado"]:
		var visual := aparencia.duplicate(true)
		visual["cabelo"] = cabelo
		verdadeiro(CatalogoCaminhada.preset_de(visual) != "", "cabelo " + cabelo)
		for direcao in CatalogoCaminhadaV3C.DIRECOES:
			var img := CompositorCaminhadaV3C.compor(visual, direcao, 1)
			igual(img.get_width(), 128, cabelo + " " + direcao)
	var oculos := aparencia.duplicate(true)
	oculos["oculos"] = true
	verdadeiro(CatalogoCaminhada.preset_de(oculos) != "", "óculos")
	for estilo in ["curta", "longa", "bigode"]:
		var visual := aparencia.duplicate(true)
		visual["barba_estilo"] = estilo
		visual["barba"] = estilo != "bigode"
		verdadeiro(CatalogoCaminhada.preset_de(visual) != "", "estilo " + estilo)
	var pintada := aparencia.duplicate(true)
	pintada["cores_personalizadas"] = []
	var custom := aparencia.duplicate(true)
	custom["cores_personalizadas"] = ["pele", "cor_roupa", "cor_cabelo", "cor_calca"]
	var a := CompositorCaminhadaV3C.compor(pintada, "frente", 0)
	var b := CompositorCaminhadaV3C.compor(custom, "frente", 0)
	verdadeiro(a.get_data() != b.get_data(), "recoloração altera o quadro")
	var feminino := aparencia.duplicate(true)
	feminino["sexo"] = "f"
	feminino["barba"] = false
	feminino["barba_estilo"] = "nenhuma"
	feminino["cabelo"] = "longo"
	igual(CatalogoCaminhada.preset_de(feminino), "f_gordo_medio_camiseta", "feminino")


func test_combinacao_desconhecida_nao_passa_em_silencio() -> void:
	var ruim := _base()
	ruim["corpo"] = "gigante"
	igual(CatalogoCaminhadaV3C.look_id(ruim), "", "corpo inválido")
	igual(CatalogoCaminhada.preset_de(ruim), "", "resolvedor recusa")
	verdadeiro(CatalogoCaminhada.limitacao(ruim) != "", "diagnóstico explícito")
	var cabelo := _base()
	cabelo["cabelo"] = "baguncado"
	igual(CatalogoCaminhada.preset_de(cabelo), "", "baguncado sem arte")
	verdadeiro(CatalogoCaminhada.limitacao(cabelo).contains("baguncado"), "diagnóstico do cabelo")
	var camisa := _base()
	camisa["peca"] = "camisa"
	igual(CatalogoCaminhadaV3C.peca_roupa(camisa), "social", "alias camisa")
	igual(CatalogoCaminhada.preset_de(camisa), "m_gordo_medio_social", "camisa vira social")


func test_corredor_com_pet_nao_tem_desvio() -> void:
	var piso := CatalogoMoradiasV1.piso_retangulo("quitinete")
	var obst := CatalogoMoradiasV1.obstaculos_palco("quitinete", CatalogoMoradiasV1.layout_inicial(), true)
	var nav := NavegacaoPisoMoradia.new(piso, obst, Vector2(17, 5))
	var origem := Vector2(412, 342)
	var dest := Vector2(150, 329)
	if not nav.livre(origem):
		origem = nav.ponto_livre_proximo(origem)
	if not nav.livre(dest):
		dest = nav.ponto_livre_proximo(dest)
	verdadeiro(nav.rota(origem, dest).size() > 0, "corredor livre chega na cama")
	var pet := Rect2(Vector2(281, 342) - Vector2(13, 5), Vector2(26, 10))
	var dyn: Array[Rect2] = [pet]
	igual(nav.rota(origem, dest, dyn).size(), 0, "pet no corredor fecha o único caminho")
	verdadeiro(nav.rota(origem, dest).size() > 0, "sem o pet o corredor volta a existir")


func test_cache_fica_na_geometria_ativa() -> void:
	CompositorCaminhadaV3C.invalidar()
	var a := _base()
	CompositorCaminhadaV3C.compor(a, "frente", 0)
	CompositorCaminhadaV3C.compor(a, "frente", 0)
	verdadeiro(CompositorCaminhadaV3C.tamanho_cache() <= CompositorCaminhadaV3C.LIMITE_CACHE, "cache limitado")
	verdadeiro(CompositorCaminhadaV3C.atlas_carregados() <= 7, "só os atlases do look ativo")
	var b := a.duplicate(true)
	b["corpo"] = "magro"
	CompositorCaminhadaV3C.compor(b, "costas", 2)
	verdadeiro(CompositorCaminhadaV3C.atlas_carregados() <= 7, "troca de look descarta atlases anteriores")
