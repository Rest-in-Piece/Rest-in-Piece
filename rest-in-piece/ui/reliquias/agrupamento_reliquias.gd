@tool
extends RefCounted


# Agrupa somente a apresentação. Cada cópia continua no gerenciador com seu estado.
static func agrupar(reliquias: Array[Reliquia]) -> Array[Dictionary]:
	var grupos: Array[Dictionary] = []
	for reliquia in reliquias:
		if reliquia == null:
			continue
		var existente: Dictionary = {}
		for grupo in grupos:
			if mesmo_tipo(reliquia, grupo["reliquia"]):
				existente = grupo
				break
		if existente.is_empty():
			var copias: Array[Reliquia] = [reliquia]
			grupos.append({"reliquia": reliquia, "reliquias": copias, "quantidade": 1})
		else:
			existente["reliquias"].append(reliquia)
			existente["quantidade"] += 1
	return grupos


static func mesmo_tipo(a: Reliquia, b: Reliquia) -> bool:
	return a != null and b != null and a.get_script() == b.get_script() \
			and a.nome == b.nome and a.descricao == b.descricao


static func descrever_niveis(reliquias: Array[Reliquia]) -> String:
	var contagens: Dictionary = {}
	for reliquia in reliquias:
		contagens[reliquia.nivel] = contagens.get(reliquia.nivel, 0) + 1
	var niveis: Array = contagens.keys()
	niveis.sort()
	if niveis.size() == 1:
		return "Nível %d" % niveis[0]
	var detalhes: PackedStringArray = []
	for nivel in niveis:
		detalhes.append("%d (%dx)" % [nivel, contagens[nivel]])
	return "Níveis: " + ", ".join(detalhes)
