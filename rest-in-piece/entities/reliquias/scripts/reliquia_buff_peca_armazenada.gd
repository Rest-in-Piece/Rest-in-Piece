

# para as três primeiras peças que segurar, a cada turno que estiverem armazenadas,
# aumenta permanentemente o n° de pontos da peça. A peça buffada também ganha,
# permanentemente, os efeitos visuais desta relíquia (ex: vagalumes)
class_name ReliquiaBuffPecaArmazenada
extends Reliquia

@export var pontos_por_peca_por_nivel: Array[int] = [1, 2, 3]

var armazenamentos_realizados: int = 0

func ao_armazenar_peca(_peca_armazenada: Peca) -> void:
	armazenamentos_realizados += 1

func ao_pontuar(contexto: ContextoPontuacao) -> void:
	if armazenamentos_realizados > 3 or contexto.peca_armazenada == null:
		return
	
	var peca: Peca = contexto.peca_armazenada
	var pontos_por_peca: int = escolher_por_nivel(pontos_por_peca_por_nivel)
	peca.pontos_extras += pontos_por_peca
	# a peça é a cópia da bolsa: o efeito fica nela pelo resto da partida (sem repetir)
	peca.efeitos_visuais = EfeitoVisual.combinar(peca.efeitos_visuais, efeitos_visuais)
	contexto.marcar_ativacao()

# os efeitos visuais NÃO valem pra todas as peças: só pras que receberam o buff (acima)
func obter_efeitos_visuais_para(_peca: Peca) -> Array[EfeitoVisual]:
	var nenhum: Array[EfeitoVisual] = []
	return nenhum
