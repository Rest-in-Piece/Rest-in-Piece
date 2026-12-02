# Morgana: remove os blocos fixos mais altos do tabuleiro, sem pontuar.
# Usa só a API pública do tetris.gd (limpar_peca, remover_bloco, estabilizar_tabuleiro...),
# então não depende de nenhuma função nova nele
class_name HabilidadeLimparTopo
extends HabilidadeDePersonagem

@export_range(1, 10) var quantidade_de_blocos: int = 3


func ativar(partida: Node) -> bool:
	var tabuleiro: TileMapLayer = partida.tabuleiro
	if not tabuleiro.jogo_rodando or tabuleiro.blocos_fixados.is_empty():
		return false

	# a peça em queda é desenhada na própria grade: sai antes de mexer no tabuleiro, pra
	# não ser tratada como bloco fixo pela areia, pelo vidro ou pelas linhas completas
	tabuleiro.limpar_peca()

	var posicoes: Array = tabuleiro.blocos_fixados.keys()
	# a linha 1 é o topo: quanto menor o y, mais alto. No empate, da esquerda pra direita
	posicoes.sort_custom(func(a: Vector2i, b: Vector2i):
		return a.y < b.y if a.y != b.y else a.x < b.x)

	var caixa := Vector2(tabuleiro.tile_set.tile_size)
	for i in range(mini(quantidade_de_blocos, posicoes.size())):
		var posicao: Vector2i = posicoes[i]
		OverlaysDeEfeito.faiscas(tabuleiro, tabuleiro.map_to_local(posicao), caixa,
				i * 0.08, Color(0.75, 0.8, 0.85))
		tabuleiro.remover_bloco(posicao)

	# blocos de areia podem ter ficado sem apoio e linhas podem ter se completado
	tabuleiro.estabilizar_tabuleiro()
	tabuleiro.blocos_fixados_alterados.emit()
	_recolocar_peca_atual(tabuleiro)
	return true


# redesenha a peça em queda. Se algum bloco caiu no lugar dela, ela sobe até caber
func _recolocar_peca_atual(tabuleiro: TileMapLayer) -> void:
	for subida in range(tabuleiro.LINHAS):
		var destino: Vector2i = tabuleiro.pos_atual + Vector2i.UP * subida
		if _forma_cabe_em(tabuleiro, destino):
			tabuleiro.pos_atual = destino
			tabuleiro.ultima_acao_foi_rotacao = false
			tabuleiro.desenhar_peca(tabuleiro.peca_ativa, destino, tabuleiro.peca_atlas)
			return

	# não há onde pôr a peça: fim de jogo (o GameManager para o tabuleiro)
	tabuleiro.fim_de_jogo.emit()
	tabuleiro.jogo_rodando = false


# diferente de pode_mover: a peça NÃO está desenhada, então nenhuma célula é "dela"
func _forma_cabe_em(tabuleiro: TileMapLayer, posicao: Vector2i) -> bool:
	for bloco in tabuleiro.peca_ativa:
		var celula: Vector2i = posicao + bloco
		if not tabuleiro.posicao_esta_no_tabuleiro(celula):
			return false
		if not tabuleiro.peca.atravessa_blocos() and not tabuleiro.celula_vazia(celula):
			return false
	return true
