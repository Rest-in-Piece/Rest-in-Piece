
# informações de um quadro de jogo entregues às relíquias que reagem ao TEMPO. A relíquia
# lê o que precisa e, se quiser mudar algo, pede pelos métodos (quem aplica é o GameManager).

class_name ContextoDeTempo
extends RefCounted

# para LER
var delta: float = 0.0  # segundos reais desde o último quadro
var peca_atual: Peca
var pecas_do_saco: Array[Peca] = []
var peca_apoiada: bool = false  # true quando a peça está encostada no chão ou em outra peça

var posicoes_peca: Array[Vector2i] = []

# pedidos (o GameManager aplica depois dos hooks)
var candidatas_substituicao: Array[Peca] = []
var reliquia_proponente: Reliquia

# aviso visual sobre a peça em jogo (ex: Camaleão prestes a transformar). Vale SÓ para este
# quadro: se a relíquia não pedir de novo, o brilho some. Intensidade de 0 a 1
var aviso_intensidade: float = 0.0
var aviso_cor: Color = Color.WHITE

# usado pelo gerenciador pra saber se a relíquia atual participou
var ativou_reliquia: bool = false


# a relíquia propõe candidatas em ordem de preferência. O GameManager tenta uma por uma
# até alguma caber no tabuleiro, e só então registra a ativação da relíquia
func propor_substituicao(candidatas: Array[Peca], proponente: Reliquia):
	candidatas_substituicao = candidatas
	reliquia_proponente = proponente


# pede um brilho sobre a peça em jogo neste quadro. Se várias relíquias pedirem, vale o maior
func definir_aviso(intensidade: float, cor: Color) -> void:
	if intensidade > aviso_intensidade:
		aviso_intensidade = intensidade
		aviso_cor = cor
