

# esse script SÓ deve tratar questões relacionadas à atualização da interface.
# O jogador pontuou? O hud.gd atualiza o label com os pontos atuais. Questões
# de lógica, como acionar vitória / derrota, devem ser tratadas em outro lugar.

extends CanvasLayer

signal solicitou_novo_jogo
# o jogador escolheu uma relíquia na tela de recompensas. O GameManager decide o que fazer
signal recompensa_reliquia_escolhida(reliquia: Reliquia)
# as animações de vitória e de recompensa terminaram: o GameManager pode iniciar a próxima fase
signal transicao_de_fase_concluida
# o jogador confirmou um conjunto de peças (lista vazia = pulou)
signal recompensa_conjunto_escolhido(pecas: Array[Peca])
# o jogador confirmou a remoção de uma peça da bolsa
signal recompensa_peca_removida(peca: Peca)

const NOME_EFEITOS_DA_PREVIA: String = "EfeitosDaPrevia"
const FORMATO_TEXTO_FASE_VENCIDA: String = "%s concluída!"
const DURACAO_ENTRADA_LABEL: float = 0.45
const DURACAO_PERMANENCIA_LABEL: float = 1.2
const DURACAO_SAIDA_LABEL: float = 0.35
const DURACAO_VOO_RELIQUIA: float = 0.55
const PAUSA_APOS_VOO_RELIQUIA: float = 0.35

@export var avisos_de_risco_habilitados: bool = true

@onready var label_perdeu: Label = $Perdeu
@onready var label_venceu: Label = $Venceu
@onready var label_fase_vencida: Label = %LabelVocePassouDeFase
@onready var painel_recompensas: PainelRecompensas = %PainelRecompensas
@onready var label_pontuacao: Label = %LabelPontuação
@onready var label_meta: Label = %LabelMeta
@onready var label_pecas: Label = %LabelPecas
@onready var botao_novo_jogo: Button = $"Botão novo jogo"
@onready var tile_map_proxima_peca: TileMapLayer = $ProximaPecaTileMap
@onready var tile_map_peca_armazenada: TileMapLayer = $PecaArmazenadaTileMap
@onready var lista_reliquias: ListaReliquias = %ListaReliquias
@onready var painel_info_reliquia: Control = %PainelInfoReliquia
@onready var label_nome_reliquia: Label = %LabelNomeReliquia
@onready var label_descricao_reliquia: Label = %LabelDescricaoReliquia
@onready var area_proxima_peca: Control = %AreaProximaPeca
@onready var area_peca_armazenada: Control = %AreaPecaArmazenada
@onready var reserva_vazia: Label = %ReservaVazia
@onready var label_fase_atual: Label = %LabelFaseAtual
@onready var escolha_tipo_recompensa: EscolhaTipoRecompensa = %EscolhaTipoRecompensa
@onready var painel_recompensas_pecas: PainelRecompensasPecas = %PainelRecompensasPecas
@onready var composicao: Control = $Composicao
@onready var avisos_partida: Control = $AvisosPartida
@onready var resumo_partida: Control = $ResumoPartida

# o que a fase oferece, guardado até o jogador escolher o tipo de recompensa
var _reliquias_oferecidas: Array[Reliquia] = []
var _conjuntos_oferecidos: Array[ConjuntoDePecas] = []
var _bolsa_atual: Array[Peca] = []
var _tile_set_pecas: TileSet

var animador_pontuacao: AnimadorDePontuacao


func _ready() -> void:
	avisos_partida.configurar_contador(label_pecas)
	avisos_partida.configurar_painel_proxima($Panel)
	botao_novo_jogo.pressed.connect(_on_botao_novo_jogo_pressed)
	resumo_partida.jogar_novamente.connect(_on_botao_novo_jogo_pressed)
	lista_reliquias.reliquia_hover_iniciado.connect(mostrar_info_reliquia)
	lista_reliquias.reliquia_hover_encerrado.connect(esconder_info_reliquia)
	painel_recompensas.reliquia_escolhida.connect(_on_reliquia_escolhida_no_painel)
	esconder_info_reliquia()
	label_fase_vencida.hide()
	area_proxima_peca.resized.connect(centralizar_previas)
	area_peca_armazenada.resized.connect(centralizar_previas)
	label_pontuacao.resized.connect(ajustar_valores_numericos)
	label_meta.resized.connect(ajustar_valores_numericos)
	escolha_tipo_recompensa.tipo_escolhido.connect(_on_tipo_recompensa_escolhido)
	painel_recompensas_pecas.conjunto_confirmado.connect(_on_conjunto_confirmado)
	painel_recompensas_pecas.remocao_confirmada.connect(_on_remocao_confirmada)
	_criar_animador_de_pontuacao()
	
	# o buff da relíquia pode chegar com a peça já na reserva: atualiza o efeito dela
	AutoBus.jogada_resolvida.connect(func(contexto: ContextoPontuacao):
		_atualizar_efeitos_da_previa(tile_map_peca_armazenada, contexto.peca_armazenada))


func _criar_animador_de_pontuacao() -> void:
	animador_pontuacao = AnimadorDePontuacao.new()
	add_child(animador_pontuacao)
	animador_pontuacao.configurar($PainelPontuacao, label_pontuacao)
	animador_pontuacao.mostrar_pontuacao = _mostrar_pontuacao
	animador_pontuacao.localizar_reliquia = _obter_centro_da_reliquia

func _on_botao_novo_jogo_pressed():
	solicitou_novo_jogo.emit()

func atualizar_pontuacao(valor: int):
	_mostrar_pontuacao(valor)
	animador_pontuacao.sincronizar_pontuacao(valor)

func atualizar_meta(valor: int):
	label_meta.text = str(valor)
	ajustar_valores_numericos.call_deferred()

func atualizar_rotulo_da_fase(texto: String):
	label_fase_atual.text = texto

func atualizar_pecas(posicionadas: int, maximas: int):
	label_pecas.text = "%d / %d" % [posicionadas, maximas]
	avisos_partida.atualizar_pecas(posicionadas, maximas)


func atualizar_altura_pilha(linhas_livres: int) -> void:
	avisos_partida.atualizar_altura_pilha(linhas_livres)


func iniciar_avisos_partida() -> void:
	avisos_partida.definir_em_partida(avisos_de_risco_habilitados)


func _mostrar_pontuacao(valor: int) -> void:
	label_pontuacao.text = str(valor)
	ajustar_valores_numericos.call_deferred()

func animar_pontuacao(contexto: ContextoPontuacao) -> bool:
	return await animador_pontuacao.tocar(contexto)

func cancelar_animacao_pontuacao() -> void:
	animador_pontuacao.cancelar()


func _obter_centro_da_reliquia(reliquia: Reliquia) -> Vector2:
	var slot: ReliquiaSlot = lista_reliquias.obter_slot(reliquia)
	if slot != null:
		return slot.get_global_rect().get_center()
	return Vector2.INF


func esconder_telas_de_fim():
	resumo_partida.hide()
	avisos_partida.reiniciar()
	label_perdeu.hide()
	label_venceu.hide()
	label_fase_vencida.hide()
	painel_recompensas.esconder()
	botao_novo_jogo.hide()
	escolha_tipo_recompensa.esconder()
	painel_recompensas_pecas.esconder()
	_sincronizar_modal()

func mostrar_tela_derrota(dados: Dictionary) -> void:
	_mostrar_resumo_partida(dados)


# fase vencida, com próxima fase: label animado e, em seguida, a tela de recompensas.
# O fluxo continua quando o jogador escolhe (ver _on_reliquia_escolhida_no_painel)
func mostrar_vitoria_da_fase(nome_da_fase: String, reliquias_oferecidas: Array[Reliquia],
		conjuntos: Array[ConjuntoDePecas], bolsa: Array[Peca], tile_set_pecas: TileSet) -> void:
	await _animar_label_fase_vencida(nome_da_fase)
	
	_reliquias_oferecidas = reliquias_oferecidas
	_conjuntos_oferecidos = conjuntos
	_bolsa_atual = bolsa
	_tile_set_pecas = tile_set_pecas
	
	var tem_reliquias: bool = not reliquias_oferecidas.is_empty()
	var tem_pecas: bool = not conjuntos.is_empty()
	
	if not tem_reliquias and not tem_pecas:
		transicao_de_fase_concluida.emit()
	elif tem_reliquias and tem_pecas:
		escolha_tipo_recompensa.exibir()
	elif tem_reliquias:
		painel_recompensas.exibir_reliquias(reliquias_oferecidas)
	else:
		painel_recompensas_pecas.exibir(conjuntos, bolsa, tile_set_pecas)
	_sincronizar_modal()


# última fase: a celebração termina no resumo da partida inteira.
func mostrar_vitoria_final(nome_da_fase: String, dados: Dictionary) -> void:
	await _animar_label_fase_vencida(nome_da_fase)
	_mostrar_resumo_partida(dados)


func _mostrar_resumo_partida(dados: Dictionary) -> void:
	avisos_partida.definir_em_partida(false)
	esconder_info_reliquia()
	label_perdeu.hide()
	label_venceu.hide()
	botao_novo_jogo.hide()
	resumo_partida.exibir(dados, tile_map_proxima_peca.tile_set)
	_sincronizar_modal()


func _animar_label_fase_vencida(nome_da_fase: String) -> void:
	avisos_partida.definir_em_partida(false)
	label_fase_vencida.text = FORMATO_TEXTO_FASE_VENCIDA % nome_da_fase
	label_fase_vencida.modulate.a = 0.0
	label_fase_vencida.scale = Vector2(0.6, 0.6)
	label_fase_vencida.show()
	_sincronizar_modal()
	label_fase_vencida.pivot_offset = label_fase_vencida.size / 2.0
	
	var tween := create_tween()
	tween.tween_property(label_fase_vencida, "modulate:a", 1.0, DURACAO_ENTRADA_LABEL)
	tween.parallel().tween_property(label_fase_vencida, "scale", Vector2.ONE, DURACAO_ENTRADA_LABEL) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(DURACAO_PERMANENCIA_LABEL)
	tween.tween_property(label_fase_vencida, "modulate:a", 0.0, DURACAO_SAIDA_LABEL)
	await tween.finished
	
	label_fase_vencida.hide()
	_sincronizar_modal()


func _on_reliquia_escolhida_no_painel(reliquia: Reliquia, textura_origem: TextureRect) -> void:
	var quantidade_antes: int = lista_reliquias.obter_quantidade_total()
	
	# o GameManager adquire a relíquia dentro deste emit (signals são síncronos), e a lista
	# de relíquias já se reconstrói com ela antes da próxima linha
	recompensa_reliquia_escolhida.emit(reliquia)
	
	# Uma cópia aceita aumenta a quantidade mesmo quando seu tipo já tem um slot.
	var reliquia_entrou: bool = lista_reliquias.obter_quantidade_total() > quantidade_antes
	if reliquia_entrou:
		await _animar_reliquia_ate_a_lista(textura_origem, reliquia)
	
	await get_tree().create_timer(PAUSA_APOS_VOO_RELIQUIA).timeout
	await painel_recompensas.ocultar_com_animacao()
	_sincronizar_modal()
	transicao_de_fase_concluida.emit()


# A textura voa para o grupo correspondente, inclusive ao receber uma cópia repetida.
func _animar_reliquia_ate_a_lista(textura_origem: TextureRect, reliquia: Reliquia) -> void:
	var slot: ReliquiaSlot = lista_reliquias.obter_slot_do_tipo(reliquia)
	if slot == null:
		return
	var textura_destino: TextureRect = slot.textura_rect
	
	# o slot já existe, mas a textura dele só aparece quando a cópia chegar
	textura_destino.modulate.a = 0.0
	
	# o container só calcula a posição dos filhos no fim do quadro
	await get_tree().process_frame
	
	var transformacao_origem: Transform2D = textura_origem.get_global_transform()
	var transformacao_destino: Transform2D = textura_destino.get_global_transform()
	
	var textura_voando := TextureRect.new()
	textura_voando.texture = textura_origem.texture
	textura_voando.texture_filter = textura_origem.texture_filter
	textura_voando.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	textura_voando.stretch_mode = textura_origem.stretch_mode
	textura_voando.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(textura_voando)
	textura_voando.global_position = transformacao_origem.origin
	textura_voando.size = textura_origem.size * transformacao_origem.get_scale()
	
	# a cópia assume o lugar da textura do card
	textura_origem.modulate.a = 0.0
	
	var tamanho_final: Vector2 = textura_destino.size * transformacao_destino.get_scale()
	var tween := create_tween().set_parallel(true)
	tween.tween_property(textura_voando, "global_position", transformacao_destino.origin, DURACAO_VOO_RELIQUIA) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(textura_voando, "size", tamanho_final, DURACAO_VOO_RELIQUIA) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	
	if is_instance_valid(textura_destino):
		textura_destino.modulate.a = 1.0
	textura_voando.queue_free()


func atualizar_proxima_peca(peca: Peca, atlas_coords: Vector2i):
	tile_map_proxima_peca.clear()
	tile_map_proxima_peca.modulate = peca.obter_cor_visual()
	var pos_central = Vector2i(0, 0)
	for bloco in peca.angulos["0"]:
		tile_map_proxima_peca.set_cell(pos_central + bloco, peca.id_fonte_tiles, atlas_coords)
	_atualizar_efeitos_da_previa(tile_map_proxima_peca, peca)
	centralizar_previas.call_deferred()


func atualizar_peca_armazenada(peca: Peca, atlas_coords: Vector2i):
	tile_map_peca_armazenada.clear()
	tile_map_peca_armazenada.modulate = peca.obter_cor_visual() if peca != null else Color.WHITE
	_atualizar_efeitos_da_previa(tile_map_peca_armazenada, peca)
	if peca == null:
		centralizar_previas.call_deferred()
		return
	var pos_central = Vector2i(0, 0)
	for bloco in peca.angulos["0"]:
		tile_map_peca_armazenada.set_cell(pos_central + bloco, peca.id_fonte_tiles, atlas_coords)
	centralizar_previas.call_deferred()


func atualizar_reliquias(reliquias: Array[Reliquia]):
	lista_reliquias.exibir(reliquias)

func mostrar_info_reliquia(reliquia: Reliquia):
	label_nome_reliquia.text = reliquia.nome
	var slot: ReliquiaSlot = lista_reliquias.obter_slot(reliquia)
	if slot != null and slot.reliquias.size() > 1:
		label_nome_reliquia.text += " %dx" % slot.reliquias.size()
	label_descricao_reliquia.text = reliquia.descricao
	painel_info_reliquia.show()
	painel_info_reliquia.reset_size()

func esconder_info_reliquia():
	painel_info_reliquia.hide()


func limpar_peca_armazenada():
	tile_map_peca_armazenada.clear()
	_atualizar_efeitos_da_previa(tile_map_peca_armazenada, null)
	centralizar_previas.call_deferred()


func centralizar_previas() -> void:
	_centralizar_previa(tile_map_proxima_peca, area_proxima_peca)
	_centralizar_previa(tile_map_peca_armazenada, area_peca_armazenada)
	reserva_vazia.visible = tile_map_peca_armazenada.get_used_cells().is_empty()


func _centralizar_previa(mapa: TileMapLayer, area: Control) -> void:
	var limites: Rect2i = mapa.get_used_rect()
	if limites.size == Vector2i.ZERO:
		return
	var centro: Vector2 = mapa.map_to_local(limites.position) + Vector2(limites.size - Vector2i.ONE) * Vector2(mapa.tile_set.tile_size) / 2.0
	mapa.position = area.get_global_rect().get_center() - centro * mapa.scale


func ajustar_valores_numericos() -> void:
	for label in [label_pontuacao, label_meta]:
		var fonte: Font = label.get_theme_font("font")
		var tamanho: int = 72
		while tamanho > 24 and fonte.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x > label.size.x:
			tamanho -= 2
		label.add_theme_font_size_override("font_size", tamanho)


func _on_tipo_recompensa_escolhido(tipo: EscolhaTipoRecompensa.Tipo) -> void:
	await escolha_tipo_recompensa.ocultar_com_animacao()
	match tipo:
		EscolhaTipoRecompensa.Tipo.RELIQUIA:
			painel_recompensas.exibir_reliquias(_reliquias_oferecidas)
		EscolhaTipoRecompensa.Tipo.PECAS:
			painel_recompensas_pecas.exibir(_conjuntos_oferecidos, _bolsa_atual, _tile_set_pecas)
	_sincronizar_modal()


func _on_conjunto_confirmado(pecas: Array[Peca]) -> void:
	recompensa_conjunto_escolhido.emit(pecas)
	await _encerrar_recompensa_de_pecas()


func _on_remocao_confirmada(peca: Peca) -> void:
	recompensa_peca_removida.emit(peca)
	await _encerrar_recompensa_de_pecas()


func _encerrar_recompensa_de_pecas() -> void:
	await painel_recompensas_pecas.ocultar_com_animacao()
	_sincronizar_modal()
	transicao_de_fase_concluida.emit()


# liga/desliga o véu e o painel de resultado. Chamado sempre que uma tela muda de visibilidade
func _sincronizar_modal() -> void:
	composicao.sincronizar_modal()

# efeitos visuais da PRÓPRIA peça (ex: vagalumes do buff) também nas prévias. Só refaz se a
# peça ou a lista de efeitos mudou, pra o efeito não "reiniciar" a cada jogada
func _atualizar_efeitos_da_previa(mapa: TileMapLayer, peca: Peca) -> void:
	var assinatura: Array = [peca, peca.efeitos_visuais.duplicate() if peca != null else []]
	if mapa.get_meta(&"assinatura_efeitos", []) == assinatura:
		return
	mapa.set_meta(&"assinatura_efeitos", assinatura)
	
	var antigo: Node = mapa.get_node_or_null(NOME_EFEITOS_DA_PREVIA)
	if antigo != null:
		mapa.remove_child(antigo)
		antigo.queue_free()
	if peca == null:
		return
	
	var efeitos: Array[EfeitoVisual] = []
	for efeito in peca.efeitos_visuais:
		if efeito != null and efeito.ativo_na_queda():
			efeitos.append(efeito)
	if efeitos.is_empty():
		return
	
	# filho do mapa: acompanha a centralização, a escala e o balanço da prévia
	var raiz := Node2D.new()
	raiz.name = NOME_EFEITOS_DA_PREVIA
	mapa.add_child(raiz)
	var formato: Array = peca.angulos["0"]
	for bloco: Vector2i in formato:
		var celula := Node2D.new()
		celula.position = mapa.map_to_local(bloco)
		raiz.add_child(celula)
		var contexto := ContextoVisual.new()
		contexto.camada = raiz
		contexto.tamanho = Vector2(mapa.tile_set.tile_size)
		contexto.posicao = celula.position
		contexto.fase = randf()
		contexto.bordas_expostas = _bordas_na_forma(bloco, formato)
		for efeito in efeitos:
			efeito.ao_criar_celula(celula, contexto)


func _bordas_na_forma(bloco: Vector2i, formato: Array) -> int:
	var bordas: int = 0
	if not formato.has(bloco + Vector2i.UP):
		bordas |= ContextoVisual.TOPO
	if not formato.has(bloco + Vector2i.RIGHT):
		bordas |= ContextoVisual.DIREITA
	if not formato.has(bloco + Vector2i.DOWN):
		bordas |= ContextoVisual.BAIXO
	if not formato.has(bloco + Vector2i.LEFT):
		bordas |= ContextoVisual.ESQUERDA
	return bordas
