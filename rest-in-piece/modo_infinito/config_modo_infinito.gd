
# parâmetros de escala do modo Infinito. Em vez de um .tres por fase, este resource GERA a
# Fase N sob demanda (gerar_fase). Tudo é @export, então dá pra balancear no inspetor.
#
# Toda curva é calculada a partir de "passos" = número da fase - 1 (a fase 1 usa os valores
# iniciais, sem escala). Parâmetros com "minimo"/"maxima" impedem que a dificuldade passe de
# um ponto jogável; já a meta não tem teto de design, só um limite técnico (LIMITE_META).
# Use gerar_previa() pra imprimir uma tabela das primeiras fases e ajustar os números.

class_name ConfigModoInfinito
extends Resource

## trava técnica pra meta nunca estourar o int (não é um limite de design)
const LIMITE_META: float = 1.0e15


@export_category("Meta de pontuação")
## meta da fase 1
@export var meta_inicial: int = 300
## a parte exponencial: a meta é multiplicada por este fator a cada fase (1.25 = +25% por fase)
@export_range(1.0, 3.0, 0.01) var crescimento_exponencial_da_meta: float = 1.25
## pontos somados à meta a cada fase, por cima da curva exponencial (garante um piso de
## crescimento nas primeiras fases, onde o exponencial ainda é pequeno)
@export var crescimento_linear_da_meta: int = 50
## a meta é arredondada para múltiplos deste valor (deixa os números "bonitos")
@export var arredondar_meta_para: int = 50

@export_category("Limite de peças")
## peças que a fase 1 permite posicionar
@export var pecas_iniciais: int = 30
## o limite nunca fica abaixo disto
@export var pecas_minimas: int = 20
## a cada quantas fases o limite diminui
@export var fases_por_reducao_de_pecas: int = 3
## quantas peças saem do limite em cada redução
@export var pecas_removidas_por_reducao: int = 1

@export_category("Velocidade")
## velocidade de queda no início da fase 1 (a unidade é a mesma de Fase.velocidade_inicial)
@export var velocidade_inicial: float = 1.0
@export var aumento_de_velocidade_por_fase: float = 0.2
## teto da velocidade INICIAL da fase (durante a fase, a aceleração por linha ainda soma)
@export var velocidade_maxima: float = 4.0
## quanto a velocidade sobe a cada linha destruída na fase 1 (Fase.aceleracao)
@export var aceleracao_inicial: float = 0.1
@export var aumento_de_aceleracao_por_fase: float = 0.01
@export var aceleracao_maxima: float = 0.2

@export_category("Fixação da peça")
## etapas que a peça espera no chão antes de travar (50 etapas = o tempo de uma queda)
@export var total_etapas_fixacao_inicial: float = 100.0
@export var reducao_de_etapas_fixacao_por_fase: float = 2.0
@export var total_etapas_fixacao_minimo: float = 60.0
## quantas vezes mover/rotacionar no chão reinicia a fixação
@export var max_resets_fixacao_inicial: int = 15
## a cada quantas fases o máximo de resets diminui em 1
@export var fases_por_reducao_de_resets: int = 2
@export var max_resets_fixacao_minimo: int = 8


# monta a Fase de número "numero_da_fase" (1 = primeira). O nome fica vazio: o GameManager
# mostra "Fase N" sozinho. Recompensas ficam no sorteio normal do pool de relíquias.
func gerar_fase(numero_da_fase: int) -> Fase:
	var passos: int = maxi(numero_da_fase, 1) - 1
	
	var fase := Fase.new()
	fase.meta = calcular_meta(passos)
	fase.pecas_maximas = _calcular_pecas_maximas(passos)
	fase.velocidade_inicial = minf(velocidade_inicial + aumento_de_velocidade_por_fase * passos, velocidade_maxima)
	fase.aceleracao = minf(aceleracao_inicial + aumento_de_aceleracao_por_fase * passos, aceleracao_maxima)
	fase.total_etapas_fixacao = maxf(total_etapas_fixacao_inicial - reducao_de_etapas_fixacao_por_fase * passos, total_etapas_fixacao_minimo)
	fase.max_resets_fixacao = maxi(max_resets_fixacao_inicial - _contar_degraus(passos, fases_por_reducao_de_resets), max_resets_fixacao_minimo)
	return fase


func calcular_meta(passos: int) -> int:
	var bruto: float = meta_inicial * pow(crescimento_exponencial_da_meta, passos) + crescimento_linear_da_meta * passos
	bruto = minf(bruto, LIMITE_META)
	return maxi(snappedi(bruto, maxi(arredondar_meta_para, 1)), 1)


func _calcular_pecas_maximas(passos: int) -> int:
	var removidas: int = _contar_degraus(passos, fases_por_reducao_de_pecas) * pecas_removidas_por_reducao
	return maxi(pecas_iniciais - removidas, pecas_minimas)


# quantos "degraus" completos de tamanho "fases_por_degrau" cabem em "passos"
func _contar_degraus(passos: int, fases_por_degrau: int) -> int:
	return floori(float(passos) / float(maxi(fases_por_degrau, 1)))


# tabela de texto das primeiras fases, pra balancear sem precisar jogar
func gerar_previa(quantidade_de_fases: int = 15) -> String:
	var linhas := PackedStringArray(["fase |     meta | peças | veloc. | acel. | fixação | resets"])
	for numero in range(1, quantidade_de_fases + 1):
		var fase: Fase = gerar_fase(numero)
		linhas.append("%4d | %8d | %5d | %6.2f | %5.2f | %7.0f | %6d" % [
				numero, fase.meta, fase.pecas_maximas, fase.velocidade_inicial,
				fase.aceleracao, fase.total_etapas_fixacao, fase.max_resets_fixacao])
	return "\n".join(linhas)
