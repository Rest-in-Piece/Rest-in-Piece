
# liga a INTERFACE DINÂMICA à partida. É criado por código (instalar) como filho do GameManager,
# no mesmo estilo do PersonagemDaPartida e da CamadaDeEfeitosVisuais: tetris.gd, hud.gd e
# hud.tscn não precisam ser editados.
#
# Cada módulo (ComponenteDinamico) cuida de UMA coisa e só OUVE signals. Tudo é configurável em
# ConfigInterface (ui/dinamica/config_interface_padrao.tres); "efeitos_visuais_ativos" desliga tudo.
# O bônus de combo e de linhas NÃO mora aqui: é regra de pontuação, aplicada no GameManager.

class_name InterfaceDinamica
extends Node

const CENA_DA_PARTIDA: String = "res://core/tetris.tscn"

var config: ConfigInterface
var camada: Control


# o tutorial herda do GameManager e tem layout próprio; os testes (--headless) não precisam
# de efeitos visuais. Nos dois casos nada é criado
static func instalar(game_manager: Node) -> InterfaceDinamica:
	if game_manager.scene_file_path != CENA_DA_PARTIDA:
		return null
	if DisplayServer.get_name() == "headless":
		return null
	
	var instancia := InterfaceDinamica.new()
	instancia.name = "InterfaceDinamica"
	game_manager.add_child(instancia)
	instancia._configurar(game_manager)
	return instancia


func _configurar(game_manager: Node) -> void:
	config = game_manager.obter_config_interface()
	if not config.efeitos_visuais_ativos:
		return
	
	var hud: CanvasLayer = game_manager.hud
	var tabuleiro: TileMapLayer = game_manager.tabuleiro
	
	# camada de efeitos soltos, atrás do véu das telas de fim/recompensa
	camada = Control.new()
	camada.name = "CamadaDinamica"
	camada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(camada)
	camada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.move_child(camada, hud.get_node("Veu").get_index())
	
	var modulos: Array[ComponenteDinamico] = [
		AtmosferaDinamica.new(),
		BarraDaMeta.new(),
		FeedbackDePontuacao.new(),
		CalloutsDeJogada.new(),
		JuiceDeLinhas.new(),
		AnimacoesDasPecas.new(),
		BarraDePecas.new(),
		AnimacaoDoPersonagem.new(),
		EntradaDeFase.new(),
		RecordeEDicas.new(),
	]
	for modulo in modulos:
		add_child(modulo)
		modulo.iniciar(config, game_manager, hud, tabuleiro, camada)
