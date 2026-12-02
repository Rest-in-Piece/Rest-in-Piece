# Aurelius: a peça em jogo vira uma peça especial aleatória, mantendo o formato.
# Os tipos possíveis são os de "tipos_especiais_de_peca" no GameManager
class_name HabilidadeTransmutacao
extends HabilidadeDePersonagem


func ativar(partida: Node) -> bool:
	for candidata in partida.criar_candidatas_de_transmutacao():
		if partida.substituir_por_habilidade(candidata):
			return true
	return false
