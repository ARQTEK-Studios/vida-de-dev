class_name NecessidadesPet
extends RefCounted
## Fonte única dos déficits do pet no save. O motor de cena só espelha estes valores.
## Comida e água da quitinete ficam indisponíveis até existir regra de estoque.

const Motor := preload("res://core/pets_v2/comportamento_pet_v2.gd")
## Decisão pendente: sem inventário, a casa não autoriza consumo autônomo.
const RECURSOS_CASA_DISPONIVEIS := false


static func normalizar(pet: Dictionary) -> Dictionary:
	if pet.is_empty():
		return {}
	var saida := {
		"tipo": str(pet.get("tipo", "")),
		"raca": str(pet.get("raca", "")),
		"nome": str(pet.get("nome", "")),
	}
	var motor = Motor.new()
	if not motor.configurar(saida["raca"], pet):
		return saida
	saida["necessidades"] = motor.necessidades.duplicate()
	return saida


static func avancar(s: GameState, minutos: float, dormindo := false) -> void:
	if s.pet.is_empty() or minutos <= 0.0:
		return
	s.pet = normalizar(s.pet)
	var motor = Motor.new()
	if not motor.configurar(str(s.pet.get("raca", "")), s.pet):
		return
	if dormindo:
		motor.estado = "dormir"
	motor.avancar_tempo_jogo(minutos)
	s.pet["necessidades"] = motor.necessidades.duplicate()


static func gravar(s: GameState, necessidades: Dictionary) -> void:
	if s.pet.is_empty():
		return
	s.pet = normalizar(s.pet)
	var atuais: Dictionary = s.pet.get("necessidades", {})
	for chave in atuais:
		if necessidades.has(chave):
			atuais[chave] = clampf(float(necessidades[chave]), 0.0, 100.0)
	s.pet["necessidades"] = atuais


static func minutos_ate_acordar(minuto_atual: int, minuto_acordar: int) -> int:
	var resto_dia := maxi(0, GameClock.FIM_DIA - minuto_atual)
	var noite := (24 * 60 - GameClock.FIM_DIA) + minuto_acordar
	return resto_dia + noite


static func contexto_casa(reduzir: bool, recursos := RECURSOS_CASA_DISPONIVEIS) -> Dictionary:
	return {
		"comida_disponivel": recursos,
		"agua_disponivel": recursos,
		"pode_andar": not reduzir,
		"pote_embutido": true,
		"rota_comida": false,
		"rota_agua": false,
		"rota_sono": false,
		"pode_dormir": true,
	}


## Leitura para a interface, sem gravar nem normalizar o save.
## O estresse do pet ainda não existe no save; atenção e cansaço são outros déficits.
static func resumo(s: GameState) -> Dictionary:
	if s.pet.is_empty():
		return {}
	var raca := str(s.pet.get("raca", ""))
	var tipo := str(s.pet.get("tipo", ""))
	if tipo.is_empty():
		tipo = CatalogoPets.tipo_de(raca)
	var especie := ""
	for par in Catalogo.TIPOS_PET:
		if str(par[0]) == tipo:
			especie = str(par[1])
	var dados_raca := Catalogo.raca(tipo, raca)
	var necessidades: Dictionary = {}
	var salvas: Variant = s.pet.get("necessidades", {})
	if salvas is Dictionary:
		for chave in salvas:
			var v: Variant = salvas[chave]
			if (v is int or v is float) and is_finite(float(v)):
				necessidades[str(chave)] = clampf(float(v), 0.0, 100.0)
	return {
		"nome": str(s.pet.get("nome", "")),
		"tipo": tipo,
		"especie": especie,
		"raca_id": raca,
		"raca": str(dados_raca.get("nome", "")),
		"necessidades": necessidades,
	}
