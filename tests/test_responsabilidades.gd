extends "res://tests/caso_de_teste.gd"
## ADR 0040: responsabilidades e atividades por cargo (6D).

const Q := preload("res://tests/apoio_equipe.gd")
const C := preload("res://tests/apoio_continuidade.gd")
const P := preload("res://tests/apoio_promocoes.gd")


func test_flag_desligada_por_padrao() -> void:
	var bruto: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MotorD20.CAMINHO))
	igual(bool(bruto["feature_flags"]["responsabilidades_v1"]), false)
	var antes := C.ligar()
	var s := Q.partida("pleno")
	verdadeiro(not C.tarefa(s, 0).has("cargo"))
	verdadeiro(not s.trabalho["sprint"].has("cargo"))
	C.restaurar(antes)


func test_dez_cargos_com_atividades_distintas() -> void:
	var antes := Q.ligar(false)
	igual(Responsabilidades.cargos().size(), 10)
	var vistos := {}
	for cargo: String in CatalogoCargos.dados()["cargos"]:
		var cfg := Responsabilidades.cargo(cargo)
		verdadeiro(not cfg.is_empty(), cargo)
		verdadeiro((cfg["responsabilidades"] as Array).size() >= 3, cargo)
		verdadeiro((cfg["desafios"] as Array).size() >= 2, cargo)
		for p in cfg["permissoes"]:
			verdadeiro((Responsabilidades.dados()["permissoes"] as Dictionary).has(p), str(p))
		var s := Q.partida(cargo)
		igual(QuadroSprint.nivel_do_emprego(s), cargo)
		var titulos: Array = []
		for c: Dictionary in s.trabalho["sprint"]["tarefas"]:
			igual(str(c["cargo"]), cargo)
			verdadeiro(not str(c["titulo"]).contains("{"), str(c["titulo"]))
			titulos.append(str(c["titulo"]))
		verdadeiro(not titulos.is_empty(), cargo)
		var chave := "|".join(titulos)
		verdadeiro(not vistos.has(chave), "atividades repetidas em " + cargo)
		vistos[chave] = true
		var d := Trabalho.desafio(s, 0)
		igual(str(d["nivel"]), cargo)
		igual((d["opcoes"] as Array).size(), 4)
	Q.restaurar(antes)


func test_especialidade_muda_as_atividades() -> void:
	var antes := Q.ligar(false)
	var a := Q.partida("junior", "front")
	var b := Q.partida("junior", "devops")
	igual(str(C.tarefa(a, 0)["especialidade"]), "front")
	igual(str(C.tarefa(b, 0)["especialidade"]), "devops")
	verdadeiro(str(C.tarefa(a, 0)["titulo"]) != str(C.tarefa(b, 0)["titulo"]))
	for esp: String in CatalogoCargos.dados()["especialidades"]:
		verdadeiro((Responsabilidades.dados()["especialidades"] as Dictionary).has(esp), esp)
	Q.restaurar(antes)


func test_nivel_geral_nao_substitui_cargo() -> void:
	var antes := Q.ligar(false)
	var s := Q.partida("junior")
	Progressao.conceder_xp(s, 200000, "teste_nivel")
	for h in Progressao.HARD:
		s.progressao["atributos"][h] = 100
	igual(Responsabilidades.cargo_atual(s), "junior")
	verdadeiro(not Responsabilidades.permitido(s, "delegar"))
	Q.restaurar(antes)


func test_permissoes_por_cargo() -> void:
	verdadeiro(Responsabilidades.pode("tech_lead", "delegar"))
	verdadeiro(Responsabilidades.pode("tech_lead", "recomendar"))
	verdadeiro(not Responsabilidades.pode("tech_lead", "aprovar_aumento"))
	verdadeiro(not Responsabilidades.pode("tech_lead", "desligar"))
	verdadeiro(Responsabilidades.pode("engineering_manager", "aprovar_aumento"))
	verdadeiro(Responsabilidades.pode("cto", "aprovar_investimento"))
	verdadeiro(not Responsabilidades.pode("estagiario", "revisar_codigo"))
	verdadeiro(Responsabilidades.pode("senior", "mentorar"))


func test_cargos_avancados_fora_do_feed() -> void:
	var antes := Q.ligar()
	for cargo in ["especialista", "tech_lead", "arquiteto", "principal_engineer", "engineering_manager", "cto"]:
		verdadeiro(not CatalogoCargos.disponivel(cargo), cargo)
	Q.restaurar(antes)


func test_promocao_muda_responsabilidades() -> void:
	var antes := P.ligar()
	P.abrir_oportunidades()
	C.flag("responsabilidades_v1", true)
	var s := P.partida()
	igual(QuadroSprint.nivel_do_emprego(s), "pleno")
	var card := C.tarefa(s, 0)
	card["etapa"] = "andamento"
	var titulo := str(card["titulo"])
	var r := Promocoes.avaliar(s, "senior", "", 20)
	verdadeiro(bool(r["ok"]), str(r))
	verdadeiro(bool(Promocoes.aceitar(s, str(Promocoes.proposta(s)["id"]))["ok"]))
	igual(QuadroSprint.nivel_do_emprego(s), "senior")
	verdadeiro(Responsabilidades.permitido(s, "revisar_codigo"))
	igual(str(card["titulo"]), titulo, "atividade em andamento preservada")
	for c: Dictionary in s.trabalho["sprint"]["tarefas"]:
		if int(c["id"]) != 0:
			c["etapa"] = "concluida"
	Trabalho._encerrar_sprint_v2(s, s.dia + 1)
	var novos := 0
	for c: Dictionary in s.trabalho["sprint"]["tarefas"]:
		if str(c.get("cargo", "")) == "senior":
			novos += 1
	verdadeiro(novos > 0, "nova sprint usa o novo cargo")
	igual(str(C.tarefa(s, 0)["titulo"]), titulo)
	P.restaurar(antes)


func test_refinamento_usa_o_cargo() -> void:
	var antes := Q.ligar(false)
	var s := Q.partida("arquiteto")
	C.A.concluir_atividades(s)
	verdadeiro(bool(C.publicar(s)["ok"]))
	var r := C.refinar(s)
	verdadeiro(bool(r["ok"]), str(r))
	var achou := false
	for c: Dictionary in s.trabalho["sprint"]["tarefas"]:
		if c.has("origem_refinamento"):
			achou = true
			igual(str(c["cargo"]), "arquiteto")
	for item: Dictionary in ContinuidadeExpediente.backlog(s):
		achou = true
		igual(str(item["card"]["cargo"]), "arquiteto")
	verdadeiro(achou)
	Q.restaurar(antes)
