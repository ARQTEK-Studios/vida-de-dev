extends "res://tests/caso_de_teste.gd"

const Atividades = preload("res://core/catalogo_autocuidado.gd")
const Saude = preload("res://core/saude_personagem.gd")
const Bonus = preload("res://core/bonus_saude.gd")
const Consumo = preload("res://core/consumo_autocuidado.gd")
const Inventario = preload("res://core/inventario_pet.gd")

func partida(com_pet := true, raca := "pug", tipo := "cachorro") -> GameState:
	var pet := {"tipo": tipo, "raca": raca, "nome": "Pipoca"} if com_pet else {}
	var s := Simulation.nova_partida({"pet": pet, "origem": "bootcamp", "semente": 42})
	s.progressao["inicial_concluida"] = true
	s.dia = 6
	s.minuto = 9 * 60
	s.energia = 80
	s.humor = 60
	s.estresse = 40
	Consequencias.preparar(s)
	return s

func foto(s: GameState) -> String:
	return JSON.stringify(s.to_dict())

func executar(s: GameState, p: Dictionary) -> String:
	var motivo: String = Consumo.validar(s, p)
	if motivo.is_empty():
		Consequencias.cuidar(s, str(p["id"]))
	return motivo

func test_catalogo_preserva_atividades_existentes() -> void:
	var s := partida()
	for id in Consequencias.CUIDADOS:
		verdadeiro(Atividades.ids().has(str(id)), "catálogo mantém " + str(id))
		var d := Atividades.obter(s, str(id))
		igual(int(d["minutos"]), int(Consequencias.CUIDADOS[id]["minutos"]), "duração " + str(id))
		igual(int(d["custo"]), Consequencias.custo_cuidado(s, str(id)), "custo " + str(id))
	igual(int(Atividades.obter(s, "caminhada")["minutos"]), 30, "caminhada 30 min")
	igual(int(Atividades.obter(s, "caminhada")["custo"]), 0, "caminhada grátis")
	verdadeiro(Atividades.ACOES_PET.has(Atividades.PASSEIO_PET) and Atividades.ids().has(Atividades.PASSEIO_PET), "passeio compartilhado pelo mesmo id")

func test_previa_e_execucao_unica() -> void:
	var s := partida()
	var antes := foto(s)
	var p := Consumo.previa(s, "lanche")
	igual(foto(s), antes, "prévia não altera o estado")
	var saldo := s.saldo
	var custo := int(p["custo"])
	igual(executar(s, p), "", "executa lanche")
	igual(s.saldo, saldo - custo, "cobra uma vez")
	igual(s.energia, 95, "energia")
	igual(s.humor, 68, "humor")
	igual(s.estresse, 34, "estresse")
	igual(s.minuto, 9 * 60 + 20, "tempo")
	antes = foto(s)
	verdadeiro(not executar(s, p).is_empty(), "confirmação repetida é recusada")
	verdadeiro(not executar(s, Consumo.previa(s, "lanche")).is_empty(), "nova confirmação no mesmo dia é recusada")
	igual(foto(s), antes, "repetição não consome")
	igual(str(Atividades.situacao(s, "lanche")["estado"]), "concluido", "estado concluído")

func test_novas_atividades_sem_valores_provisorios() -> void:
	var s := partida()
	var antes := foto(s)
	# Academia saiu desta lista: valores aprovados pelo proprietário em 2026-12-27 (Academia V1).
	for id in ["cinema", "passeio_pet", "alimentar", "agua", "brincar", "petisco"]:
		var p := Consumo.previa(s, id)
		verdadeiro(not bool(p["aprovada"]), id + " pendente")
		verdadeiro(not p.has("custo") and not p.has("minutos"), id + " sem valores provisórios")
		igual(str(p["estado"]), "indisponivel", id + " indisponível")
		verdadeiro(not executar(s, p).is_empty(), id + " recusada")
		verdadeiro(Consequencias.cuidar(s, id).is_empty(), id + " recusada pelo domínio existente")
	igual(foto(s), antes, "pendências não alteram o estado")

func test_bloqueios_nao_consomem() -> void:
	var s := partida()
	s.saldo = 0
	var antes := foto(s)
	verdadeiro(not executar(s, Consumo.previa(s, "terapia")).is_empty(), "sem saldo")
	igual(foto(s), antes, "sem saldo não consome")
	s.energia = 2
	antes = foto(s)
	verdadeiro(not executar(s, Consumo.previa(s, "caminhada")).is_empty(), "sem energia")
	igual(foto(s), antes, "sem energia não consome")
	s.energia = 80
	antes = foto(s)
	var p := Consumo.previa(s, "caminhada", "O jogo está pausado.")
	igual(str(p["estado"]), "indisponivel", "pausa")
	verdadeiro(not Consumo.validar(s, Consumo.previa(s, "caminhada"), "O jogo está pausado.").is_empty(), "pausa na confirmação")
	igual(foto(s), antes, "pausa não consome")
	s.trabalho["jornada"] = {"local": "escritorio", "fase": "trabalho"}
	igual(str(Atividades.situacao(s, "caminhada")["estado"]), "indisponivel", "fora de casa")

func test_confirmacao_desatualizada() -> void:
	var s := partida()
	var p := Consumo.previa(s, "caminhada")
	s.humor = 61
	var antes := foto(s)
	verdadeiro(not executar(s, p).is_empty(), "indicador alterado exige nova confirmação")
	igual(foto(s), antes, "não consome com prévia antiga")
	p = Consumo.previa(s, "caminhada")
	s.dia += 1
	verdadeiro(not executar(s, p).is_empty(), "dia alterado exige nova confirmação")
	p = Consumo.previa(s, "caminhada")
	var outra := partida()
	verdadeiro(not executar(outra, p).is_empty(), "confirmação não vale em outra partida")

func test_limites_e_alertas() -> void:
	var s := partida()
	s.energia = 99
	s.humor = 99
	s.estresse = 2
	igual(executar(s, Consumo.previa(s, "lanche")), "", "lanche")
	igual(s.energia, 100, "energia máxima")
	igual(s.humor, 100, "humor máximo")
	igual(s.estresse, 0, "estresse mínimo")
	s.estresse = 96
	s.humor = 10
	var r := Saude.resumo(s)
	igual((r["alertas"] as Array).size(), 2, "mostra estresse crítico e burnout")
	igual(str(r["nivel"]), "critico", "nível crítico")
	s.energia = 140
	igual(int(Saude.resumo(s)["energia"]), 100, "leitura limitada")

func test_hard_skills_leem_progressao() -> void:
	var s := partida()
	igual(Saude.hard_skills(s).size(), 0, "valores iniciais não contam como adquiridos")
	s.progressao["atributos"]["back"] = 42
	s.progressao["atributos"]["front"] = 24
	var antes := foto(s)
	var lista := Saude.hard_skills(s)
	igual(lista.size(), 2, "duas hard skills")
	igual(int(lista[0]["valor"]), 24, "front")
	igual(int(lista[1]["valor"]), 42, "back")
	igual(foto(s), antes, "leitura não altera progressão")

func test_bonus_somente_ativos() -> void:
	var s := partida(false)
	igual(Bonus.ativos(s).size(), 0, "sem bônus")
	s.origem = "faculdade"
	igual(str(Bonus.ativos(s)[0]["id"]), "faculdade", "faculdade permanente")
	var com := partida(true, "persa", "gato")
	var antes := foto(com)
	var b := Bonus.ativos(com)
	igual(b.size(), 1, "um bônus de pet")
	igual(int(b[0]["humor"]), 5, "humor do persa")
	igual(int(b[0]["energia"]), -5, "energia do persa")
	Bonus.ativos(com)
	igual(foto(com), antes, "consultar bônus não aplica efeitos")

func test_pet_relogio_e_inventario() -> void:
	var s := partida()
	var fome := float(s.pet["necessidades"]["fome"])
	var sede := float(s.pet["necessidades"]["sede"])
	Simulation.avancar_tempo(s, 30)
	verdadeiro(is_equal_approx(float(s.pet["necessidades"]["fome"]), fome + 3.0), "fome segue o relógio do jogo")
	verdadeiro(is_equal_approx(float(s.pet["necessidades"]["sede"]), sede + 3.9), "sede segue o relógio do jogo")
	var antes := foto(s)
	var p := NecessidadesPet.resumo(s)
	igual(str(p["nome"]), "Pipoca", "nome")
	igual(str(p["especie"]), "Cachorro", "espécie")
	igual(str(p["raca"]), "Pug", "raça")
	verdadeiro(not (p["necessidades"] as Dictionary).has("estresse"), "não inventa estresse do pet")
	verdadeiro(not bool(Inventario.consultar(s, "alimentar")["ok"]), "mochila indisponível")
	verdadeiro(Inventario.consumir(s, "alimentar", "racao", "op-1").is_empty(), "não consome inventário")
	igual(foto(s), antes, "leitura do pet não altera save")
	NecessidadesPet.gravar(s, {"fome": 150, "sede": -10})
	igual(float(s.pet["necessidades"]["fome"]), 100.0, "limite superior")
	igual(float(s.pet["necessidades"]["sede"]), 0.0, "limite inferior")
	var peixe := partida(true, "peixe", "peixe")
	verdadeiro(not (NecessidadesPet.resumo(peixe)["necessidades"] as Dictionary).has("sede"), "peixe sem sede")

func test_sem_pet() -> void:
	var s := partida(false)
	var antes := foto(s)
	igual(NecessidadesPet.resumo(s), {}, "sem dados de pet")
	for id in Atividades.ACOES_PET:
		igual(str(Atividades.situacao(s, str(id))["estado"]), "indisponivel", str(id) + " sem pet")
		verdadeiro(not executar(s, Consumo.previa(s, str(id))).is_empty(), str(id) + " recusada sem pet")
	igual(foto(s), antes, "sem pet nada é consumido")

func test_save_existente_preserva_cuidados() -> void:
	var s := partida()
	igual(executar(s, Consumo.previa(s, "caminhada")), "", "caminhada")
	var dados: Dictionary = JSON.parse_string(foto(s))
	var carregado := GameState.from_dict(dados)
	igual(int(carregado.to_dict()["schema_version"]), GameState.SCHEMA_VERSION, "schema atual")
	igual(str(Atividades.situacao(carregado, "caminhada")["estado"]), "concluido", "limite diário persiste")
	igual(str(carregado.pet["nome"]), "Pipoca", "pet persiste")
	Simulation.dormir(carregado)
	igual(str(Atividades.situacao(carregado, "caminhada")["estado"]), "disponivel", "libera no dia seguinte")

func test_avisos_de_eventos_obrigatorios() -> void:
	var s := partida()
	s.dia = 8
	s.emprego = {"candidatura": "a", "empresa": "Empresa Aurora", "contrato": "CLT remoto", "salario": 300000, "inicio_dia": 1, "pagamento": "clt"}
	Trabalho.preparar(s)
	s.minuto = Trabalho.aviso_entrada(s) - 10
	var p := Consumo.previa(s, "caminhada")
	var achou := false
	for aviso in p["avisos"]:
		if str(aviso).contains("evento obrigatório"):
			achou = true
	verdadeiro(achou, "avisa sobre o início do expediente")
	s.minuto = GameClock.FIM_DIA - 10
	p = Consumo.previa(s, "caminhada")
	verdadeiro((p["avisos"] as Array).has("O relógio para às 23:00."), "avisa sobre o fim do dia")
