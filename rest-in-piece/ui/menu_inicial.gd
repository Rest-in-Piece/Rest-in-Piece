extends Control
class_name MenuIncial

const CENA_DO_JOGO: String = "res://core/tetris.tscn"
const CENA_DO_TUTORIAL: String = "res://ui/tutorial/tutorial_jogavel.tscn"
const CENA_DA_SELECAO: String = "res://ui/selecao/selecao_personagem.tscn"  

@onready var tela_controles: Control = $TelaControles
@onready var tela_configuracoes: Control = $TelaConfiguracoes
@onready var tela_tutorial: Control = $TelaTutorial
var _controles_pelas_configuracoes: bool = false
var _controles_pelo_tutorial: bool = false


func _ready() -> void:
	FundoVivo.instalar_no_menu(self)
	tela_controles.fechou.connect(_quando_controles_fechados)
	tela_configuracoes.fechou.connect(_quando_configuracoes_fechadas)
	tela_configuracoes.editar_controles_solicitado.connect(_editar_controles_pelas_configuracoes)
	tela_tutorial.fechou.connect(_quando_tutorial_fechado)
	tela_tutorial.editar_controles_solicitado.connect(_editar_controles_pelo_tutorial)
	for _botao in $Menu/ContainerBotoes.get_children():
		if _botao is Button:
			_botao.pressed.connect(_quando_botao_menu_precionado.bind(_botao))


func _quando_botao_menu_precionado(_botao: Button) -> void:
	match _botao.name:
		"NovoJogo":
			_iniciar_partida(ConfigPartida.Modo.PADRAO)
		"ModoInfinito":
			_iniciar_partida(ConfigPartida.Modo.INFINITO)
		"Tutorial":
			get_tree().change_scene_to_file(CENA_DO_TUTORIAL)
		"Guia":
			$Menu.hide()
			tela_tutorial.abrir()
		"Inventario":
			pass
		"AbrirPacote":
			pass
		"Configuraçoes":
			$Menu.hide()
			tela_configuracoes.abrir()
		"Controles":
			_controles_pelas_configuracoes = false
			$Menu.hide()
			tela_controles.abrir()
		"Creditos":
			$Creditos.show()
			$Menu.hide()
		"Sair":
			get_tree().quit()

	
func _iniciar_partida(modo: ConfigPartida.Modo) -> void:
	ConfigPartida.modo = modo
	get_tree().change_scene_to_file(CENA_DA_SELECAO) 
	


func _quando_botao_fechar_creditos_pressionado() -> void:
	$Creditos.hide()
	$Menu.show()


func _quando_controles_fechados() -> void:
	if _controles_pelo_tutorial:
		_controles_pelo_tutorial = false
		tela_tutorial.abrir(false)
		tela_tutorial.botao_editar_controles.grab_focus()
		return
	if _controles_pelas_configuracoes:
		_controles_pelas_configuracoes = false
		tela_configuracoes.abrir()
		tela_configuracoes.botao_editar_controles.grab_focus()
		return
	$Menu.show()
	$Menu/ContainerBotoes/Controles.grab_focus()


func _quando_configuracoes_fechadas() -> void:
	$Menu.show()
	$"Menu/ContainerBotoes/Configuraçoes".grab_focus()


func _editar_controles_pelas_configuracoes() -> void:
	_controles_pelas_configuracoes = true
	tela_configuracoes.hide()
	tela_controles.abrir()


func _quando_tutorial_fechado() -> void:
	$Menu.show()
	$Menu/ContainerBotoes/Guia.grab_focus()


func _editar_controles_pelo_tutorial() -> void:
	_controles_pelo_tutorial = true
	tela_tutorial.hide()
	tela_controles.abrir()
