# Morgana: remove TODOS os blocos fixos da linha mais alta que tenha blocos e pontua com eles
# (como uma linha parcial, igual à explosão da Bomba), com a animação de pontuação normal.
# Não conta como peça posicionada, não mexe no combo e não gera spin.
# Usa só a API pública do tetris.gd e o GameManager (pontuar_por_habilidade).
class_name HabilidadeLimparTopo
extends HabilidadeDePersonagem


func ativar(partida: Node) -> bool:
	var tabuleiro: TileMapLayer = partida.tabuleiro
	if not tabuleiro.jogo_rodando or tabuleiro.blocos_fixados.is_empty():
		return false

	# a linha 1 é o topo: quanto menor o y, mais alto
	var linha_topo: int = tabuleiro.LINHAS
	for posicao: Vector2i in tabuleiro.blocos_fixados:
		linha_topo = mini(linha_topo, posicao.y)
	
	var colunas: Array[int] = []
	for posicao: Vector2i in tabuleiro.blocos_fixados:
		if posicao.y == linha_topo:
			colunas.append(posicao.x)
	colunas.sort()

	# a peça em queda é desenhada na própria grade: sai antes de mexer no tabuleiro, pra não
	# ser tratada como bloco fixo pela areia, pelo vidro ou pelas linhas completas
	tabuleiro.limpar_peca()

	var linha := LinhaPontuada.new()
	linha.indice_linha = linha_topo
	linha.altura = tabuleiro.LINHAS - linha_topo + 1
	linha.completa = false
	
	var posicoes_removidas: Array[Vector2i] = []
	var reservas: Dictionary = {}  # ReservaDePontos -> posições (pro resgate do Cofre)
	var caixa := Vector2(tabuleiro.tile_set.tile_size)
	for i in range(colunas.size()):
		var posicao := Vector2i(colunas[i], linha_topo)
		var bloco: BlocoFixado = tabuleiro.blocos_fixados[posicao]
		# da esquerda pra direita, na ordem de leitura dos pontos
		linha.blocos.append(BlocoPontuado.criar_a_partir_do_bloco_fixado(posicao, bloco))
		posicoes_removidas.append(posicao)
		if bloco.reserva_de_pontos != null:
			if not reservas.has(bloco.reserva_de_pontos):
				reservas[bloco.reserva_de_pontos] = []
			reservas[bloco.reserva_de_pontos].append(posicao)
		OverlaysDeEfeito.faiscas(tabuleiro, tabuleiro.map_to_local(posicao), caixa,
				i * 0.05, Color(0.75, 0.8, 0.85))
		tabuleiro.remover_bloco(posicao)

	# blocos de areia podem ter ficado sem apoio e linhas podem ter se completado
	tabuleiro.estabilizar_tabuleiro()
	tabuleiro.blocos_fixados_alterados.emit()
	_recolocar_peca_atual(tabuleiro)
	
	# se não havia onde pôr a peça, o fim de jogo já foi decidido: não há o que pontuar
	if tabuleiro.jogo_rodando:
		var linhas: Array[LinhaPontuada] = [linha]
		partida.gerenciador.pontuar_por_habilidade(linhas, posicoes_removidas, reservas)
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
