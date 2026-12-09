extends Control
class_name MenuIncial

const CENA_DO_JOGO: String = "res://core/tetris.tscn"
const CENA_DO_TUTORIAL: String = "res://ui/tutorial/tutorial_jogavel.tscn"
const CENA_DA_SELECAO: String = "res://ui/selecao/selecao_personagem.tscn"  
const MUSICA_DO_MENU: AudioStream = preload("res://assets/audio/sound_track/menu/picturewall-relax-piano-268564.mp3")
const VOLUME_MUSICA_MENU_DB: float = -8.0
const COR_DESTAQUE: Color = Color("7135f2")

@onready var tela_controles: Control = $TelaControles
@onready var tela_configuracoes: Control = $TelaConfiguracoes
@onready var tela_tutorial: Control = $TelaTutorial
var _controles_pelas_configuracoes: bool = false
var _controles_pelo_tutorial: bool = false


func _ready() -> void:
	FundoVivo.instalar_no_menu(self)
	_tocar_musica_do_menu()
	_decorar_titulo()
	tela_controles.fechou.connect(_quando_controles_fechados)
	tela_configuracoes.fechou.connect(_quando_configuracoes_fechadas)
	tela_configuracoes.editar_controles_solicitado.connect(_editar_controles_pelas_configuracoes)
	tela_tutorial.fechou.connect(_quando_tutorial_fechado)
	tela_tutorial.editar_controles_solicitado.connect(_editar_controles_pelo_tutorial)
	for _botao in $Menu/ContainerBotoes.get_children():
		if _botao is Button:
			_botao.pressed.connect(_quando_botao_menu_precionado.bind(_botao))


# música em loop no bus "Musica" (respeita o slider de volume das configurações).
# O player é filho do menu: ao trocar de cena ele some junto e a música para sozinha.
func _tocar_musica_do_menu() -> void:
	var stream: AudioStream = MUSICA_DO_MENU.duplicate()
	if stream is AudioStreamMP3:
		stream.loop = true
	var player := AudioStreamPlayer.new()
	player.name = "MusicaDoMenu"
	player.stream = stream
	player.bus = &"Musica"
	player.volume_db = -60.0
	add_child(player)
	player.play()
	create_tween().tween_property(player, "volume_db", VOLUME_MUSICA_MENU_DB, 2.0)


# título maior com contorno e sombra, subtítulo, flutuação suave e entrada escalonada dos botões
func _decorar_titulo() -> void:
	var titulo: Label = $Menu/Titulo
	titulo.add_theme_font_size_override("font_size", 120)
	titulo.add_theme_color_override("font_outline_color", COR_DESTAQUE)
	titulo.add_theme_color_override("font_color", Color(0.5, 0.1, 0.4, 0.7))
	titulo.add_theme_constant_override("outline_size", 14)
	titulo.add_theme_color_override("font_shadow_color", Color(0.03, 0.03, 0.55, 0.55))
	titulo.add_theme_constant_override("shadow_offset_x", 0)
	titulo.add_theme_constant_override("shadow_offset_y", 8)

	var subtitulo: Label = $Menu/Subtitulo
	subtitulo.modulate.a = 0.0

	var botoes: Array[Node] = $Menu/ContainerBotoes.get_children()
	for botao in botoes:
		if botao is Button:
			botao.modulate.a = 0.0

	await get_tree().process_frame  # espera o layout para pegar tamanho e posição finais
	titulo.pivot_offset = titulo.size / 2.0
	var y_base: float = titulo.position.y
	titulo.position.y = y_base - 40.0
	titulo.modulate.a = 0.0

	var entrada := create_tween().set_parallel(true)
	entrada.tween_property(titulo, "position:y", y_base, 0.9) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	entrada.tween_property(titulo, "modulate:a", 1.0, 0.7)
	entrada.tween_property(subtitulo, "modulate:a", 1.0, 1.2).set_delay(0.5)
	var atraso: float = 0.35
	for botao in botoes:
		if botao is Button:
			entrada.tween_property(botao, "modulate:a", 1.0, 0.35).set_delay(atraso)
			atraso += 0.07

	await entrada.finished
	# respiração contínua do título (flutua e pulsa levemente)
	var flutuar := create_tween().set_loops()
	flutuar.tween_property(titulo, "position:y", y_base + 8.0, 2.2) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	flutuar.tween_property(titulo, "position:y", y_base - 4.0, 2.2) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var pulsar := create_tween().set_loops()
	pulsar.tween_property(titulo, "scale", Vector2(1.025, 1.025), 1.8) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulsar.tween_property(titulo, "scale", Vector2.ONE, 1.8) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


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
