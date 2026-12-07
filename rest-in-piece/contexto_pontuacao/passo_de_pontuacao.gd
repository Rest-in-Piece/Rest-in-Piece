
# um passo da "partitura" de uma jogada: o que a animação de pontuação precisa mostrar, na
# ordem em que a matemática aconteceu. É criado durante o cálculo (GerenciadorDeReliquias) e
# só é LIDO pela interface. Cada passo já traz os valores resultantes, então a animação
# nunca precisa refazer contas.

class_name PassoDePontuacao
extends RefCounted

enum Tipo {
	ATIVAR_RELIQUIA,            # a relíquia entrou em ação: o ícone pulsa
	BLOCO,                      # um quadradinho pontuou: pontos (e multiplicador do bloco) vão pro acumulador
	FIM_DE_LINHA,               # terminou uma linha: a intensidade da animação sobe
	SOMAR_FICHAS,               # + ou - fichas (relíquia, bônus de spin, ajuste de linha)
	SOMAR_MULTIPLICADOR,        # + multiplicador
	MULTIPLICAR_MULTIPLICADOR,  # x multiplicador
}

var tipo: Tipo = Tipo.BLOCO
## null = bônus do próprio jogo (ex: bônus base de spin)
var reliquia: Reliquia
## BLOCO: a célula do quadradinho. ATIVAR_RELIQUIA: células afetadas (efeito visual na peça)
var posicoes: Array[Vector2i] = []
## BLOCO: pontos do quadradinho. SOMAR_*: quanto foi somado (negativo = perda). MULTIPLICAR_*: o fator
var valor: float = 0.0
## só BLOCO: multiplicador do próprio quadradinho (ex: vidro = 1.5)
var fator: float = 1.0
## só BLOCO: acumulador depois de somar os pontos e ANTES de aplicar o fator do bloco
var fichas_apos_soma: float = 0.0
## acumulador (fichas) depois deste passo
var fichas_apos: float = 0.0
## multiplicador da jogada depois deste passo
var multiplicador_apos: float = 1.0

var rotulo: String = ""
