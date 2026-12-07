# guarda tudo que aconteceu na jogada (peça travada) e o valor parcial da pontuação.
# as relíquias leem as condições daqui e alteram fichas / multiplicador por aqui.

class_name ContextoPontuacao
extends RefCounted

var peca: Peca
var peca_armazenada: Peca  # a peça do hold no momento em que a peça travou (pode ser nula)
var linhas: Array[LinhaPontuada] = []
var tipo_spin: String = ""  # vazio quando não houve spin
var casas_hard_drop: int = 0  # casas que a peça desceu usando hard drop

var fichas: float = 0.0
var multiplicador: float = 1.0

var posicoes_peca: Array[Vector2i] = []

# peças somadas ao limite da fase por efeitos desta jogada (o GameManager aplica)
var pecas_extras: int = 0

# uma jogada zerada ignora qualquer ganho posterior (como a LinhaPontuada)
var zerado: bool = false

var combo: int = 0
var combo_perdido: int = 0
var bonus_linhas: float = 0.0
var bonus_combo: float = 0.0

# usado pelo gerenciador pra saber se a relíquia atual participou da pontuação
var ativou_reliquia: bool = false

# partitura da jogada, pra animação de pontuação (criada pelo GameManager)
var registro: RegistroDePontuacao

# alterações feitas pelos métodos abaixo que ainda NÃO viraram passos do registro. O
# GerenciadorDeReliquias as consome logo depois de cada hook, atribuindo-as à relíquia
# que acabou de rodar. Cada uma guarda fichas/multiplicador logo após a alteração
var alteracoes: Array[PassoDePontuacao] = []

var linhas_destruidas: int:
	get:
		var quantidade: int = 0
		for linha in linhas:
			if linha.completa:
				quantidade += 1
		return quantidade


func adicionar_fichas(valor: float):
	if zerado:
		return
	fichas += valor
	ativou_reliquia = true
	_registrar_alteracao(PassoDePontuacao.Tipo.SOMAR_FICHAS, valor)

func adicionar_multiplicador(valor: float, rotulo: String = ""):
	if zerado:
		return
	multiplicador += valor
	ativou_reliquia = true
	_registrar_alteracao(PassoDePontuacao.Tipo.SOMAR_MULTIPLICADOR, valor, rotulo)

func multiplicar_multiplicador(fator: float):
	if zerado:
		return
	multiplicador *= fator
	ativou_reliquia = true
	_registrar_alteracao(PassoDePontuacao.Tipo.MULTIPLICAR_MULTIPLICADOR, fator)

func adicionar_pecas_extras(quantidade: int):
	pecas_extras += quantidade
	ativou_reliquia = true

func zerar():
	var fichas_perdidas: float = fichas
	fichas = 0.0
	zerado = true
	ativou_reliquia = true
	_registrar_alteracao(PassoDePontuacao.Tipo.SOMAR_FICHAS, -fichas_perdidas)

# pra relíquias que alteram outra coisa (ex: o buff permanente de uma peça)
func marcar_ativacao():
	ativou_reliquia = true

func teve_spin() -> bool:
	return tipo_spin != ""

# os pontos das linhas (já calculados quadradinho por quadradinho) viram as fichas
func somar_pontos_das_linhas():
	for linha in linhas:
		fichas += linha.pontos

func obter_pontuacao_final() -> int:
	return int(round(fichas * multiplicador))


# alterações sem efeito (somar 0, multiplicar por 1) não valem um passo na animação
func _registrar_alteracao(tipo: PassoDePontuacao.Tipo, valor: float, rotulo: String = "") -> void:
	var sem_efeito: bool
	if tipo == PassoDePontuacao.Tipo.MULTIPLICAR_MULTIPLICADOR:
		sem_efeito = is_equal_approx(valor, 1.0)
	else:
		sem_efeito = is_zero_approx(valor)
	if sem_efeito:
		return
	
	var passo := PassoDePontuacao.new()
	passo.tipo = tipo
	passo.valor = valor
	passo.fichas_apos = fichas
	passo.multiplicador_apos = multiplicador
	passo.rotulo = rotulo
	alteracoes.append(passo)
