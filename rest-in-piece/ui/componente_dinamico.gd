
# base de cada módulo da interface dinâmica. O InterfaceDinamica cria os módulos e entrega a
# eles tudo o que precisam; cada módulo sobrescreve só _ao_iniciar e cuida de UMA coisa.
# Os módulos só OUVEM signals e mexem na interface: nunca mexem em regras de jogo.

class_name ComponenteDinamico
extends Node

const TEMA: Theme = preload("res://ui/themes/rest_in_piece.tres")

const COR_DESTAQUE: Color = Color(0.8, 0.14902, 0.286275)
const COR_CLARA: Color = Color(0.98, 0.98, 0.99)
const COR_FUNDO: Color = Color(0.0, 0.243137, 0.309804)
const COR_ARDOSIA: Color = Color(0.2, 0.219608, 0.305882)
const COR_AMEIXA: Color = Color(0.4, 0.196078, 0.298039)
const COR_OURO: Color = Color(1.0, 0.85, 0.35)
const COR_NEUTRA: Color = Color(0.5, 0.5, 0.56)

var config: ConfigInterface
var jogo: Node  # o GameManager
var hud: CanvasLayer
var tabuleiro: TileMapLayer
## Control em tela cheia, dentro do HUD (atrás do véu), pra efeitos soltos
var camada: Control


func iniciar(nova_config: ConfigInterface, novo_jogo: Node, novo_hud: CanvasLayer,
		novo_tabuleiro: TileMapLayer, nova_camada: Control) -> void:
	config = nova_config
	jogo = novo_jogo
	hud = novo_hud
	tabuleiro = novo_tabuleiro
	camada = nova_camada
	_ao_iniciar()


func _ao_iniciar() -> void:
	pass


# formata com separador de milhar: 12345 -> "12.345"
static func formatar_numero(valor: int) -> String:
	var texto: String = str(absi(valor))
	var indice: int = texto.length() - 3
	while indice > 0:
		texto = texto.insert(indice, ".")
		indice -= 3
	return ("-" + texto) if valor < 0 else texto
