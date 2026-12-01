
# "ao travar, destrói os blocos ao redor (e pontua como linhas parciais). A própria peça
# é consumida sem pontuar e não conta no limite de peças da fase"
class_name EfeitoExplosao
extends EfeitoDePeca

## alcance da explosão, em casas, a partir de cada bloco da peça (1 = área 3x3)
@export_range(1, 5) var raio: int = 1


func ao_travar(tabuleiro: TileMapLayer, posicoes: Array[Vector2i]) -> void:
	tabuleiro.explodir_area(posicoes, raio)

# o bloco da bomba some ao travar, então nunca chega a pontuar
func pontua_proprios_blocos() -> bool:
	return false

# a bomba não completa linhas: ela não gasta uma das peças do limite da fase
func consome_limite_de_pecas() -> bool:
	return false
