
# brilho sutil sobre a peça em jogo, usado pra avisar que algo está prestes a acontecer com
# ela (ex: o Colar da Transformação). É criado por código (instalar) como filho do tabuleiro,
# igual à CamadaDeEfeitosVisuais, e não participa da lógica: o GameManager chama definir() todo
# quadro com o valor que a relíquia pediu pelo ContextoDeTempo.

class_name AvisoDeTransformacao
extends Node2D

var _tabuleiro: TileMapLayer
var _celulas: Array[Vector2i] = []
var _intensidade: float = 0.0
var _cor: Color = Color.WHITE


static func instalar(tabuleiro: TileMapLayer) -> AvisoDeTransformacao:
	var aviso := AvisoDeTransformacao.new()
	aviso.name = "AvisoDeTransformacao"
	aviso.z_index = 6
	aviso._tabuleiro = tabuleiro
	# aditivo: só clareia a peça, sem cobrir o desenho
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	aviso.material = material
	tabuleiro.add_child(aviso)
	return aviso


func _ready() -> void:
	_tabuleiro.peca_em_jogo_desenhada.connect(_on_peca_em_jogo_desenhada)
	_tabuleiro.peca_travada.connect(_on_peca_travada)
	_tabuleiro.jogo_iniciado.connect(_limpar)


# intensidade 0 apaga o brilho
func definir(intensidade: float, cor: Color) -> void:
	var nova: float = clampf(intensidade, 0.0, 1.0)
	if is_equal_approx(nova, _intensidade) and cor == _cor:
		return
	_intensidade = nova
	_cor = cor
	queue_redraw()


func _draw() -> void:
	if _intensidade <= 0.001 or _celulas.is_empty():
		return
	var tamanho := Vector2(_tabuleiro.tile_set.tile_size)
	var cor := Color(_cor.r, _cor.g, _cor.b, _intensidade)
	for celula in _celulas:
		draw_rect(Rect2(_tabuleiro.map_to_local(celula) - tamanho / 2.0, tamanho), cor)


func _on_peca_em_jogo_desenhada(_peca: Peca, posicoes: Array[Vector2i]) -> void:
	_celulas = posicoes.duplicate()
	queue_redraw()


func _on_peca_travada(_peca: Peca, _casas_hard_drop: int) -> void:
	_limpar()


func _limpar() -> void:
	_celulas.clear()
	_intensidade = 0.0
	queue_redraw()
