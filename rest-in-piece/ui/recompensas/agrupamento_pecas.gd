# Agrupa apenas a apresentação de modelos com formato fixo. As peças originais são
# preservadas: confirmar uma recompensa recebe todas; remover retira uma instância.
extends RefCounted


static func agrupar(pecas: Array[Peca]) -> Array[Dictionary]:
	var grupos: Array[Dictionary] = []
	for peca in pecas:
		var grupo_existente: Dictionary = {}
		if peca.formato_fixo:
			for grupo in grupos:
				if _equivalentes(peca, grupo["peca"]):
					grupo_existente = grupo
					break
		if grupo_existente.is_empty():
			grupos.append({"peca": peca, "quantidade": 1})
		else:
			grupo_existente["quantidade"] += 1
	return grupos


static func _equivalentes(a: Peca, b: Peca) -> bool:
	if not b.formato_fixo or a.get_script() != b.get_script():
		return false
	# Buffs e efeitos diferentes precisam continuar selecionáveis separadamente.
	if a.pontos_extras != b.pontos_extras or a.multiplicador_extra != b.multiplicador_extra:
		return false
	for propriedade in a.get_property_list():
		var uso: int = propriedade["usage"]
		if (uso & PROPERTY_USAGE_STORAGE) != 0 and (uso & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			var nome: String = propriedade["name"]
			if a.get(nome) != b.get(nome):
				return false
	return true
