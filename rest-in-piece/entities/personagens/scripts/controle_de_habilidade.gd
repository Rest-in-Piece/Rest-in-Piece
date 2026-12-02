# guarda o estado da ultimate durante a partida (recarga) e lê o input. É criado pelo
# PersonagemDaPartida. Não desenha nada: avisa o HUD por signals.
#
# Usa o process_mode padrão, então a recarga congela junto com o jogo pausado
class_name ControleDeHabilidade
extends Node

const ACAO: StringName = &"ativar_habilidade"

signal recarga_alterada(restante: float, total: float)
signal habilidade_ativada(habilidade: HabilidadeDePersonagem)
# a tecla foi apertada com a ultimate pronta, mas ela não tinha o que fazer
signal habilidade_falhou(habilidade: HabilidadeDePersonagem)

var habilidade: HabilidadeDePersonagem
var recarga_restante: float = 0.0
var _partida: Node


func configurar(partida: Node, nova_habilidade: HabilidadeDePersonagem) -> void:
	_partida = partida
	habilidade = nova_habilidade
	reiniciar()


# cada fase começa com a ultimate pronta
func reiniciar() -> void:
	recarga_restante = 0.0
	_avisar_recarga()


func _process(delta: float) -> void:
	if not _pode_agir():
		return

	if recarga_restante > 0.0:
		recarga_restante = maxf(recarga_restante - delta, 0.0)
		_avisar_recarga()

	if Input.is_action_just_pressed(ACAO):
		tentar_ativar()


# fora da partida (derrota, recompensas) e durante a animação de pontuação (tabuleiro
# congelado) o tempo não corre e a ultimate não dispara
func _pode_agir() -> bool:
	return habilidade != null and _partida.tabuleiro.jogo_rodando and not _partida.tabuleiro.congelado


func tentar_ativar() -> bool:
	if recarga_restante > 0.0 or not _pode_agir():
		return false

	if not habilidade.ativar(_partida):
		habilidade_falhou.emit(habilidade)
		return false

	recarga_restante = habilidade.tempo_de_recarga
	habilidade_ativada.emit(habilidade)
	_avisar_recarga()
	return true


func _avisar_recarga() -> void:
	if habilidade != null:
		recarga_alterada.emit(recarga_restante, habilidade.tempo_de_recarga)
