extends CanvasLayer

const CAMINHO_MENU_PRINCIPAL: String = "res://ui/menu_inicial.tscn"

@onready var tabuleiro: TileMapLayer = $"../TabuleiroTileMap"
@onready var aviso: Label = $AvisoPausa
@onready var tela_pausa: Control = $TelaPausa
@onready var botao_retomar: Button = %RetomarJogo
@onready var botao_build: Button = %VerBuild
@onready var botao_controles: Button = %Controles
@onready var botao_configuracoes: Button = %Configuracoes
@onready var botao_menu: Button = %VoltarAoMenu
@onready var botao_sair: Button = %SairDoJogo
@onready var centro_pausa: Control = $TelaPausa/Centro
@onready var tela_build: Control = %TelaBuild
@onready var conteudo_build: VBoxContainer = %Conteudo
@onready var consulta_partida: PanelContainer = %ConsultaPartida
@onready var botao_fechar_build: Button = %FecharBuild
@onready var tela_controles: Control = $TelaPausa/TelaControles
@onready var tela_configuracoes: Control = $TelaPausa/TelaConfiguracoes
var _controles_pelas_configuracoes: bool = false


func _ready() -> void:
	botao_retomar.pressed.connect(retomar_jogo)
	botao_build.pressed.connect(mostrar_build)
	botao_fechar_build.pressed.connect(fechar_build)
	botao_controles.pressed.connect(mostrar_controles)
	botao_configuracoes.pressed.connect(mostrar_configuracoes)
	botao_menu.pressed.connect(voltar_ao_menu)
	botao_sair.pressed.connect(sair_do_jogo)
	tela_controles.fechou.connect(_quando_controles_fechados)
	tela_configuracoes.fechou.connect(_quando_configuracoes_fechadas)
	tela_configuracoes.editar_controles_solicitado.connect(_editar_controles_pelas_configuracoes)
	tela_pausa.resized.connect(_ajustar_build)
	_ajustar_build()


func _process(_delta: float) -> void:
	aviso.visible = tabuleiro.jogo_rodando and not tela_pausa.visible


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("pausar") and not event.is_action_pressed("ui_cancel"):
		return
	if tela_configuracoes.visible:
		tela_configuracoes.fechar()
	elif tela_controles.visible:
		if tela_controles.esta_editando():
			tela_controles.cancelar_edicao()
		else:
			tela_controles.fechar()
	elif tela_build.visible:
		fechar_build()
	elif tela_pausa.visible:
		retomar_jogo()
	elif tabuleiro.jogo_rodando and not get_tree().paused:
		pausar_jogo()
	else:
		return
	get_viewport().set_input_as_handled()


func pausar_jogo() -> void:
	if tela_pausa.visible or not tabuleiro.jogo_rodando or get_tree().paused:
		return
	# Só esta camada continua ativa; tabuleiro, relíquias, animações e áudio pausam juntos.
	get_tree().paused = true
	aviso.hide()
	tela_pausa.show()
	botao_retomar.grab_focus()


func retomar_jogo() -> void:
	if not tela_pausa.visible:
		return
	_controles_pelas_configuracoes = false
	tela_build.hide()
	tela_configuracoes.hide()
	tela_controles.cancelar_edicao()
	tela_controles.hide()
	centro_pausa.show()
	Configuracoes.salvar()
	tela_pausa.hide()
	get_tree().paused = false


# a build (relíquias + peças especiais) agora é uma tela própria, aberta pelo botão "VER BUILD"
func mostrar_build() -> void:
	if not tela_pausa.visible:
		return
	_atualizar_consulta()
	centro_pausa.hide()
	tela_build.show()
	_ajustar_build()
	botao_fechar_build.grab_focus()


func fechar_build() -> void:
	tela_build.hide()
	centro_pausa.show()
	botao_build.grab_focus()


func mostrar_controles() -> void:
	if not tela_pausa.visible:
		return
	_controles_pelas_configuracoes = false
	centro_pausa.hide()
	tela_controles.abrir()


func _quando_controles_fechados() -> void:
	if _controles_pelas_configuracoes:
		_controles_pelas_configuracoes = false
		tela_configuracoes.abrir()
		tela_configuracoes.botao_editar_controles.grab_focus()
		return
	centro_pausa.show()
	botao_controles.grab_focus()


func mostrar_configuracoes() -> void:
	if not tela_pausa.visible:
		return
	centro_pausa.hide()
	tela_configuracoes.abrir()


func _quando_configuracoes_fechadas() -> void:
	centro_pausa.show()
	botao_configuracoes.grab_focus()


func _atualizar_consulta() -> void:
	var jogo: Node = get_parent()
	consulta_partida.atualizar(jogo.gerenciador_reliquias.reliquias,
			jogo.bolsa_de_pecas, tabuleiro.tile_set)


func _ajustar_build() -> void:
	conteudo_build.custom_minimum_size = Vector2(minf(1400.0, maxf(0.0, tela_pausa.size.x - 64.0)),
			minf(860.0, maxf(0.0, tela_pausa.size.y - 64.0)))


func _editar_controles_pelas_configuracoes() -> void:
	_controles_pelas_configuracoes = true
	tela_configuracoes.hide()
	tela_controles.abrir()


func voltar_ao_menu() -> void:
	if not tela_pausa.visible:
		return
	var arvore: SceneTree = get_tree()
	arvore.paused = false
	var erro: Error = arvore.change_scene_to_file(CAMINHO_MENU_PRINCIPAL)
	if erro != OK:
		arvore.paused = true
		push_error("Não foi possível abrir o menu principal: %s" % error_string(erro))


func sair_do_jogo() -> void:
	if tela_pausa.visible:
		get_tree().paused = false
		get_tree().quit()


func _exit_tree() -> void:
	if tela_pausa.visible:
		get_tree().paused = false
