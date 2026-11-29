# godot --headless --path . --script res://tests/test_cofre.gd
extends SceneTree

class DobrarJogada extends Reliquia:
	func ao_pontuar(contexto: ContextoPontuacao) -> void:
		contexto.multiplicar_multiplicador(2.0)

var falhas: Array[String] = []
var verificacoes: int = 0
var jogo: Node
var tabuleiro: TileMapLayer
var jogadas: Array[ContextoPontuacao] = []
var cofre: Peca
var unidade: Peca


func _initialize() -> void:
	_executar.call_deferred()


func _verificar(condicao: bool, mensagem: String) -> void:
	verificacoes += 1
	if not condicao:
		falhas.append(mensagem)
		push_error(mensagem)


func _novo_cenario() -> void:
	if jogo != null:
		jogo.hud.cancelar_animacao_pontuacao()
		jogo.free()
	jogo = load("res://core/tetris.tscn").instantiate()
	jogo.forcar_modo_infinito = false
	jogo.imprimir_previa_ao_iniciar = false
	jogo.reliquias_iniciais.clear()
	jogo.pausar_tempo_ao_pontuar = false
	root.add_child(jogo)
	current_scene = jogo
	jogo.set_process(false)
	tabuleiro = jogo.tabuleiro
	tabuleiro.set_process(false)
	jogo._fase_atual = jogo.fase.duplicate()
	jogo.fase.meta = 1000000
	jogo.fase.pecas_maximas = 10000
	jogo.hud.animador_pontuacao.velocidade_global = 1000.0
	jogadas.clear()
	await process_frame
	await process_frame


func _colocar(peca_alvo: Peca, posicao: Vector2i) -> void:
	tabuleiro.limpar_peca()
	tabuleiro.peca = peca_alvo
	tabuleiro.peca_atlas = peca_alvo.coords_no_atlas
	tabuleiro.indice_rotacao = 0
	tabuleiro.peca_ativa = peca_alvo.angulo_0
	tabuleiro.pos_atual = posicao
	tabuleiro.ultima_acao_foi_rotacao = false
	tabuleiro.casas_descidas_hard_drop = 0
	tabuleiro.desenhar_peca(tabuleiro.peca_ativa, posicao, peca_alvo.coords_no_atlas)
	tabuleiro.travar_peca()


func _preencher_linha(linha: int, ignoradas: Array[int]) -> void:
	for coluna in range(1, 11):
		var posicao := Vector2i(coluna, linha)
		if not ignoradas.has(coluna) and tabuleiro.celula_vazia(posicao):
			tabuleiro.set_cell(posicao, unidade.id_fonte_tiles, unidade.coords_no_atlas)
			tabuleiro.blocos_fixados[posicao] = BlocoFixado.criar_a_partir_da_peca(unidade, TravamentoDePeca.new())


func _obter_reserva(posicao: Vector2i) -> ReservaDePontos:
	return tabuleiro.blocos_fixados[posicao].reserva_de_pontos


func _executar() -> void:
	root.get_node("AutoBus").jogada_resolvida.connect(func(contexto: ContextoPontuacao): jogadas.append(contexto))
	cofre = load("res://entities/pecas/peca_cofre_o.tres")
	unidade = load("res://entities/pecas/peca_o.tres").criar_copia()
	unidade.angulo_0 = [Vector2i.ZERO]
	unidade.angulo_90 = [Vector2i.ZERO]
	unidade.angulo_180 = [Vector2i.ZERO]
	unidade.angulo_270 = [Vector2i.ZERO]
	await _novo_cenario()
	_verificar(jogo.bolsa_de_pecas.any(func(p: Peca): return p.fichas_guardadas_por_peca > 0), "O Cofre deve fazer parte da bolsa inicial.")
	_verificar(jogo.tipos_especiais_de_peca.has(cofre), "O Cofre deve estar disponível nas recompensas.")
	_verificar(cofre.pontos_por_bloco == 0 and cofre.obter_pontos_por_bloco() == 0, "Os blocos do Cofre devem ter zero pontos base.")
	_verificar(jogo._obter_formatos_comuns().all(func(p: Peca): return p.fichas_guardadas_por_peca == 0), "O modelo de Cofre não deve substituir formatos comuns na geração de recompensas.")
	var conjunto: ConjuntoDePecas = jogo._criar_conjunto(cofre, jogo._obter_formatos_comuns())
	_verificar(conjunto.pecas.size() == 3 and conjunto.pecas.all(func(p: Peca): return p.fichas_guardadas_por_peca == 10 and p.id_fonte_tiles == 3 and p.formato_fixo and p.tipo_peca == "O" and p.angulos == cofre.angulos and p.obter_pontos_por_bloco() == 0), "As recompensas devem entregar três Cofres O com zero pontos base.")
	_verificar(conjunto.pecas[0] != conjunto.pecas[1] and conjunto.pecas[0] != cofre, "As recompensas de Cofre devem continuar sendo cópias independentes.")
	for formato in jogo._obter_formatos_comuns():
		var gerada: Peca = jogo._criar_peca_de_recompensa(cofre, formato)
		_verificar(gerada.tipo_peca == "O" and gerada.angulos == cofre.angulos, "Tentar gerar um Cofre no formato %s deve preservar o O." % formato.tipo_peca)
	var areia: Peca = load("res://entities/pecas/peca_areia_o.tres")
	var modelo_t: Peca = load("res://entities/pecas/peca_t.tres")
	var areia_t: Peca = jogo._criar_peca_de_recompensa(areia, modelo_t)
	_verificar(areia_t.tipo_peca == "T" and areia_t.angulos == modelo_t.angulos, "Outras peças especiais devem continuar recebendo formatos diferentes.")
	for mapa: TileMapLayer in [tabuleiro, tabuleiro.camada_projecao, jogo.hud.tile_map_proxima_peca, jogo.hud.tile_map_peca_armazenada]:
		_verificar(mapa.tile_set.has_source(3) and (mapa.tile_set.get_source(3) as TileSetAtlasSource).has_tile(Vector2i.ZERO), "O Cofre deve ter um tile válido no tabuleiro, na projeção, na próxima peça e na reserva.")
	_verificar(TexturaDePeca.criar(cofre, tabuleiro.tile_set) != null, "O Cofre deve gerar imagem para a recompensa e a bolsa.")
	_colocar(cofre, Vector2i(2, 20))
	var reserva: ReservaDePontos = _obter_reserva(Vector2i(1, 20))
	_verificar(reserva != null and reserva.saldo == 0, "A colocação inicial deve criar saldo zero.")
	_verificar(tabuleiro.blocos_fixados.values().all(func(b: BlocoFixado): return b.reserva_de_pontos == reserva), "Os quatro blocos de uma colocação devem compartilhar a mesma reserva.")
	_colocar(unidade, Vector2i(9, 17))
	_colocar(unidade, Vector2i(10, 17))
	_verificar(reserva.saldo == 20 and jogo.pontuacao == 0, "Duas outras peças devem guardar 20 fichas sem antecipar a pontuação.")
	_preencher_linha(20, [10])
	_colocar(unidade, Vector2i(10, 20))
	_verificar(reserva.saldo == 30 and not reserva.resgatada, "Limpar metade do Cofre não deve resgatar seu saldo.")
	_verificar(jogadas[-1].fichas == 80 and _obter_reserva(Vector2i(1, 20)) == reserva, "A primeira linha deve pontuar só seus oito blocos comuns, preservando o saldo do Cofre.")
	_preencher_linha(20, [10])
	_colocar(unidade, Vector2i(10, 20))
	_verificar(reserva.resgatada and reserva.saldo == 0, "Eliminar o último bloco deve consumir o saldo uma única vez.")
	_verificar(jogadas[-1].fichas == 120 and jogo.pontuacao == 200, "O resgate deve somar 80 dos blocos comuns e 40 guardadas, sem pontos base do Cofre.")
	_verificar(jogadas[-1].registro.passos.any(func(p: PassoDePontuacao): return p.tipo == PassoDePontuacao.Tipo.SOMAR_FICHAS and p.valor == 40 and not p.posicoes.is_empty()), "O resgate deve constar na animação com origem nos blocos do Cofre.")
	var contexto_vazio := ContextoPontuacao.new()
	jogo._resgatar_reservas_eliminadas(contexto_vazio)
	_verificar(contexto_vazio.fichas == 0 and reserva.resgatar() == 0, "Reprocessar a jogada não deve pagar o saldo novamente.")

	await _novo_cenario()
	_preencher_linha(19, [1, 2])
	_preencher_linha(20, [1, 2])
	_colocar(cofre, Vector2i(2, 20))
	_verificar(jogadas[-1].fichas == 160 and tabuleiro.blocos_fixados.is_empty(), "Um Cofre eliminado na própria colocação não deve dar pontos base nem rendimento: só 16 blocos comuns pontuam.")

	await _novo_cenario()
	_colocar(cofre, Vector2i(2, 20))
	var primeira: ReservaDePontos = _obter_reserva(Vector2i(1, 20))
	_colocar(cofre, Vector2i(6, 20))
	var segunda: ReservaDePontos = _obter_reserva(Vector2i(5, 20))
	_verificar(primeira != segunda and primeira.saldo == 10 and segunda.saldo == 0, "Reutilizar o mesmo recurso Peca deve criar reservas independentes.")
	_colocar(unidade, Vector2i(10, 20))
	var bomba: Peca = load("res://entities/pecas/peca_bomba.tres")
	_colocar(bomba, Vector2i(2, 18))
	_verificar(not primeira.resgatada and primeira.saldo == 30, "Uma explosão parcial deve preservar o saldo do Cofre.")
	_colocar(bomba, Vector2i(2, 19))
	_verificar(primeira.resgatada and not segunda.resgatada and segunda.saldo == 30, "A explosão deve resgatar somente o Cofre totalmente eliminado.")
	_verificar(jogadas[-1].fichas == 40, "A explosão final deve resgatar somente as 40 fichas guardadas, sem pontos base dos blocos do Cofre.")
	_verificar(cofre.fichas_guardadas_por_peca == 10 and cofre.criar_copia().fichas_guardadas_por_peca == 10, "O saldo não deve contaminar o recurso original nem suas cópias.")

	await _novo_cenario()
	_colocar(cofre, Vector2i(2, 20))
	reserva = _obter_reserva(Vector2i(1, 20))
	for i in range(5):
		tabuleiro.atualizar_projecao()
	tabuleiro.rotacionar_peca(1)
	tabuleiro.armazenar_peca_atual()
	_verificar(reserva.saldo == 0, "Projeção, rotação e hold não devem render fichas.")
	paused = true
	await create_timer(0.03).timeout
	_verificar(reserva.saldo == 0, "O tempo de pausa não deve render fichas.")
	paused = false
	_colocar(unidade, Vector2i(10, 20))
	jogo._iniciar_fase()
	_colocar(unidade, Vector2i(10, 20))
	_verificar(jogo.pontuacao == 0 and not reserva.resgatada, "Limpar o tabuleiro para iniciar outra fase deve descartar o Cofre sem resgate.")

	await _novo_cenario()
	var areia_cofre: Peca = cofre.criar_copia()
	areia_cofre.efeitos.append(load("res://entities/pecas/efeitos/efeito_areia.tres"))
	tabuleiro.limpar_peca()
	tabuleiro.peca = areia_cofre
	tabuleiro.peca_atlas = areia_cofre.coords_no_atlas
	tabuleiro.peca_ativa = areia_cofre.angulo_0
	tabuleiro.pos_atual = Vector2i(2, 10)
	var projecao: Array[Vector2i] = tabuleiro.obter_posicoes_da_projecao()
	_colocar(areia_cofre, Vector2i(2, 10))
	var posicoes: Array = tabuleiro.blocos_fixados.keys()
	posicoes.sort()
	projecao.sort()
	_verificar(posicoes == projecao and posicoes.size() == 4, "A combinação Areia + Cofre deve manter a projeção igual ao assentamento real.")
	reserva = _obter_reserva(Vector2i(1, 20))
	_verificar(tabuleiro.blocos_fixados.values().all(func(b: BlocoFixado): return b.reserva_de_pontos == reserva), "A queda dos grãos deve preservar a reserva compartilhada.")
	_colocar(unidade, Vector2i(10, 20))
	_verificar(reserva.saldo == 10, "A combinação com Areia deve render uma vez por colocação, não por grão ou estabilização.")

	await _novo_cenario()
	var vidro_cofre: Peca = unidade.criar_copia()
	vidro_cofre.pontos_por_bloco = 0
	vidro_cofre.fichas_guardadas_por_peca = 10
	vidro_cofre.efeitos.append(load("res://entities/pecas/efeitos/efeito_vidro.tres"))
	_colocar(vidro_cofre, Vector2i(2, 20))
	reserva = _obter_reserva(Vector2i(2, 20))
	_colocar(unidade, Vector2i(2, 19))
	_verificar(reserva.resgatada and jogadas[-1].fichas == 10 and jogadas[-1].linhas.is_empty(), "Quebrar o último bloco de Vidro + Cofre deve resgatar o saldo mesmo sem uma linha pontuada.")

	await _novo_cenario()
	var dobra := DobrarJogada.new()
	jogo.gerenciador_reliquias.adquirir(dobra)
	var cofre_unico: Peca = unidade.criar_copia()
	cofre_unico.pontos_por_bloco = 0
	cofre_unico.fichas_guardadas_por_peca = 10
	_colocar(cofre_unico, Vector2i(1, 20))
	_preencher_linha(20, [10])
	_colocar(unidade, Vector2i(10, 20))
	_verificar(jogadas[-1].fichas == 100 and jogadas[-1].multiplicador == 2 and jogadas[-1].obter_pontuacao_final() == 200, "O Cofre deve somar só o saldo às 90 fichas dos blocos comuns, preservando os multiplicadores.")
	jogo.hud.cancelar_animacao_pontuacao()
	jogo.free()
	print("test_cofre: %s (%d verificações)" % ["OK" if falhas.is_empty() else str(falhas), verificacoes])
	quit(0 if falhas.is_empty() else 1)
