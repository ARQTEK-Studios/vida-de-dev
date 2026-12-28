extends RefCounted
## Prepara personagens dos testes de recrutamento, contratos e outras áreas para atender
## à vaga. A regra de elegibilidade em si é testada em tests/test_carreira.gd.

static func qualificar(s: GameState, v: Dictionary) -> void:
	if s == null or v.is_empty():
		return
	var r := Carreira.avaliar(s, v)
	if not bool(r["valida"]):
		return
	if s.progressao.is_empty():
		s.progressao = Progressao.migrado(s.origem)
	for h in r["habilidades"]:
		var id := str(h["id"])
		if Progressao.valor(s, id) < int(h["exigido"]):
			s.progressao["atributos"][id] = int(h["exigido"])
