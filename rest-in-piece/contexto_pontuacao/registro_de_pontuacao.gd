
# partitura de UMA jogada: a lista de passos, na ordem em que a matemática aconteceu. Quem
# preenche é o GerenciadorDeReliquias (enquanto calcula) e quem lê é o AnimadorDePontuacao.
# Não decide nada: só guarda.

class_name RegistroDePontuacao
extends RefCounted

var passos: Array[PassoDePontuacao] = []
## células da peça que acabou de travar (origem dos bônus que não vêm de relíquia, como o spin)
var posicoes_peca: Array[Vector2i] = []


func adicionar(passo: PassoDePontuacao) -> void:
	passos.append(passo)


func registrar_ativacao(reliquia: Reliquia, posicoes: Array[Vector2i]) -> void:
	var passo := PassoDePontuacao.new()
	passo.tipo = PassoDePontuacao.Tipo.ATIVAR_RELIQUIA
	passo.reliquia = reliquia
	passo.posicoes.assign(posicoes)
	passos.append(passo)


func registrar_bloco(bloco: BlocoPontuado, fichas_apos_soma: float, fichas_apos: float) -> void:
	var passo := PassoDePontuacao.new()
	passo.tipo = PassoDePontuacao.Tipo.BLOCO
	passo.posicoes.append(bloco.posicao)
	passo.valor = float(bloco.pontos)
	passo.fator = bloco.multiplicador
	passo.fichas_apos_soma = fichas_apos_soma
	passo.fichas_apos = fichas_apos
	passos.append(passo)


func registrar_fim_de_linha() -> void:
	var passo := PassoDePontuacao.new()
	passo.tipo = PassoDePontuacao.Tipo.FIM_DE_LINHA
	passos.append(passo)


# relíquia que mexeu nos pontos de uma LINHA (ex: bônus de linha, linha zerada)
func registrar_ajuste_de_fichas(reliquia: Reliquia, valor: float, fichas_apos: float) -> void:
	var passo := PassoDePontuacao.new()
	passo.tipo = PassoDePontuacao.Tipo.SOMAR_FICHAS
	passo.reliquia = reliquia
	passo.valor = valor
	passo.fichas_apos = fichas_apos
	passos.append(passo)


# false = só existem pulsos de relíquia, sem nenhum número pra mostrar
func tem_matematica() -> bool:
	for passo in passos:
		if passo.tipo != PassoDePontuacao.Tipo.ATIVAR_RELIQUIA:
			return true
	return false
