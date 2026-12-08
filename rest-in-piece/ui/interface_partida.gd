@tool
extends Control

const LARGURA_PAINEL: float = 272.0
const LARGURA_PAINEL_PONTUACAO: float = 420.0
const ESPACO: float = 32.0
const Y_PAINEL_INFERIOR_ESQUERDO: float = 492.0
const TAMANHO_TABULEIRO_PADRAO := Vector2(491.52, 901.12)
const ESPACO_ENTRE_PAINEIS: float = 28.0

var _hud: CanvasLayer
var _origem_direita: Vector2
var _origem_esquerda: Vector2


func _ready() -> void:
	_hud = get_parent() as CanvasLayer
	get_viewport().size_changed.connect(_organizar)
	_organizar.call_deferred()
	sincronizar_modal.call_deferred()
	var painel_proxima := _hud.get_node_or_null("Panel") as Control
	if painel_proxima != null:
		painel_proxima.minimum_size_changed.connect(_posicionar_reserva)
	# a meta pode crescer (ex: barra da meta): a pontuação acompanha, sem sobrepor
	var painel_meta := _hud.get_node_or_null("PainelMeta") as Control
	if painel_meta != null:
		painel_meta.minimum_size_changed.connect(_posicionar_pontuacao)


func _organizar() -> void:
	if _hud == null:
		return
	var tela: Vector2 = get_viewport_rect().size
	var tabuleiro: TileMapLayer = _hud.get_parent().get_node_or_null("TabuleiroTileMap") as TileMapLayer
	var tamanho: Vector2 = TAMANHO_TABULEIRO_PADRAO
	if tabuleiro != null:
		tamanho = Vector2(12, 22) * Vector2(tabuleiro.tile_set.tile_size) * tabuleiro.scale
	var origem := Vector2((tela.x - tamanho.x) / 2.0, maxf(136.0, (tela.y - tamanho.y) / 2.0))
	# Apenas a posicao visual muda; escala, tiles e coordenadas logicas permanecem intactos.
	if tabuleiro != null and not Engine.is_editor_hint():
		tabuleiro.position = origem
	var esquerdo := Vector2(origem.x - ESPACO - LARGURA_PAINEL, origem.y)
	var direito := Vector2(origem.x + tamanho.x + ESPACO, origem.y)
	_definir_rect("FundoInterface/Fundo", Vector2.ZERO, tela)
	_definir_rect("FundoInterface/MolduraTabuleiro", origem - Vector2(6, 6), tamanho + Vector2(12, 12))
	_definir_rect("LabelFaseAtual", direito - Vector2(0, 74), Vector2(LARGURA_PAINEL, 36))
	_definir_rect("LabelReliquias", origem - Vector2(0, 126), Vector2(tamanho.x, 24))
	_definir_rect("PanelContainer", origem - Vector2(0, 96), Vector2(tamanho.x, 80))
	
	_definir_rect("PainelMeta", esquerdo, Vector2(LARGURA_PAINEL, 176))
	_origem_esquerda = esquerdo
	_posicionar_pontuacao()
	
	_definir_rect("Panel", direito, Vector2(LARGURA_PAINEL, 280))
	_origem_direita = direito
	_posicionar_reserva()
	var tooltip: Control = _hud.get_node("PainelInfoReliquia")
	tooltip.position = esquerdo + Vector2(0, Y_PAINEL_INFERIOR_ESQUERDO)
	tooltip.custom_minimum_size.x = LARGURA_PAINEL
	tooltip.size.x = LARGURA_PAINEL
	_definir_rect("Veu", Vector2.ZERO, tela)
	var centro := origem + tamanho / 2.0
	_definir_rect("PainelResultado", centro - Vector2(230, 150), Vector2(460, 300))
	_definir_rect("Botão novo jogo", centro + Vector2(-140, 48), Vector2(280, 64))
	for nome in ["Perdeu", "Venceu", "LabelVocePassouDeFase"]:
		_definir_rect(nome, centro - Vector2(206, 112), Vector2(412, 124))
	var recompensas: Control = _hud.get_node("PainelRecompensas")
	recompensas.size = Vector2(1250, 640)
	recompensas.position = tela / 2.0 - recompensas.size / 2.0
	
	if not Engine.is_editor_hint():
		_hud.get_node("AvisosPartida").organizar(Rect2(origem, tamanho), esquerdo + Vector2(-LARGURA_PAINEL - ESPACO, 412))
		_hud.centralizar_previas()
		_hud.ajustar_valores_numericos()


func _definir_rect(caminho: String, posicao: Vector2, dimensoes: Vector2) -> void:
	var controle: Control = _hud.get_node(caminho) as Control
	controle.position = posicao
	controle.size = dimensoes


func sincronizar_modal() -> void:
	if _hud == null:
		return
	var resultado: bool = _hud.get_node("Perdeu").visible or _hud.get_node("Venceu").visible
	var transicao: bool = _hud.get_node("LabelVocePassouDeFase").visible
	var recompensa: bool = _hud.get_node("PainelRecompensas").visible \
		or _hud.get_node("EscolhaTipoRecompensa").visible \
		or _hud.get_node("PainelRecompensasPecas").visible
	_hud.get_node("Veu").visible = resultado or transicao or recompensa
	_hud.get_node("PainelResultado").visible = resultado or transicao


# a pontuação fica ESPACO_ENTRE_PAINEIS abaixo da altura real da meta
func _posicionar_pontuacao() -> void:
	if _hud == null or _origem_esquerda == Vector2.ZERO:
		return
	var meta := _hud.get_node("PainelMeta") as Control
	var pontuacao := _hud.get_node("PainelPontuacao") as Control
	var altura: float = maxf(meta.size.y, meta.get_combined_minimum_size().y)
	pontuacao.position = _origem_esquerda + Vector2(LARGURA_PAINEL - LARGURA_PAINEL_PONTUACAO, altura + ESPACO_ENTRE_PAINEIS)
	pontuacao.size = Vector2(LARGURA_PAINEL_PONTUACAO, 196)


func _posicionar_reserva() -> void:
	if _hud == null or _origem_direita == Vector2.ZERO:
		return
	var proxima := _hud.get_node("Panel") as Control
	var reserva := _hud.get_node("PainelReserva") as Control
	var altura: float = maxf(proxima.size.y, proxima.get_combined_minimum_size().y)
	reserva.position = Vector2(_origem_direita.x, _origem_direita.y + altura + ESPACO_ENTRE_PAINEIS)
	reserva.size = Vector2(LARGURA_PAINEL, 176)
