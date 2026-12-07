# Dados acumulados de uma partida inteira. As fases não reiniciam estes valores.
class_name EstatisticasPartida
extends RefCounted

var encerrada: bool = false
var tempo_ativo: float = 0.0
var pontos_totais: int = 0
var pecas_posicionadas: int = 0
var linhas_completas: int = 0
var blocos_explodidos: int = 0
var spins: int = 0
var tetris: int = 0
var melhor_jogada: int = 0
var fases_concluidas: int = 0
var habilidades_usadas: int = 0


func registrar_jogada(contexto: ContextoPontuacao) -> void:
	if encerrada:
		return
	var pontos: int = contexto.obter_pontuacao_final()
	pontos_totais += pontos
	melhor_jogada = maxi(melhor_jogada, pontos)
	# Conta todas as colocações, inclusive Bombas, que não consomem o limite da fase.
	pecas_posicionadas += 1
	linhas_completas += contexto.linhas_destruidas
	if contexto.teve_spin():
		spins += 1
	for linha in contexto.linhas:
		if not linha.completa:
			blocos_explodidos += linha.blocos.size()


func obter_dados() -> Dictionary:
	return {
		"tempo_ativo": tempo_ativo,
		"pontos_totais": pontos_totais,
		"pecas_posicionadas": pecas_posicionadas,
		"linhas_completas": linhas_completas,
		"blocos_explodidos": blocos_explodidos,
		"spins": spins,
		"tetris": tetris,
		"melhor_jogada": melhor_jogada,
		"fases_concluidas": fases_concluidas,
		"habilidades_usadas": habilidades_usadas,
	}
