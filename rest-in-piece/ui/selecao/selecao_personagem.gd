# tela mostrada entre o menu e a partida. Os cards são montados por código a partir da
# lista "personagens", então um personagem novo é só mais um .tres no inspetor
extends Control

const CENA_PARTIDA: String = "res://core/tetris.tscn"
const CENA_MENU: String = "res://ui/menu_inicial.tscn"
const TAMANHO_CARD := Vector2(420, 600)

@export var personagens: Array[Personagem]

var _escolhido: Personagem
var _botao_iniciar: Button


func _ready() -> void:
	# nada vem pré-selecionado: o jogador PRECISA escolher
	Personagem.selecionado = null
	_montar_tela()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_voltar()


func _montar_tela() -> void:
	var fundo := Panel.new()
	fundo.theme_type_variation = &"FundoInterface"
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var centro := CenterContainer.new()
	add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 32)
	centro.add_child(coluna)

	var titulo := _criar_label("Escolha seu personagem", &"TituloMenu")
	titulo.add_theme_font_size_override("font_size", 56)
	coluna.add_child(titulo)

	var fileira := HBoxContainer.new()
	fileira.alignment = BoxContainer.ALIGNMENT_CENTER
	fileira.add_theme_constant_override("separation", 32)
	coluna.add_child(fileira)

	var grupo := ButtonGroup.new()
	var primeiro: Button = null
	for personagem in personagens:
		if personagem == null:
			continue
		var card: Button = _criar_card(personagem, grupo)
		fileira.add_child(card)
		if primeiro == null:
			primeiro = card

	var rodape := HBoxContainer.new()
	rodape.alignment = BoxContainer.ALIGNMENT_CENTER
	rodape.add_theme_constant_override("separation", 24)
	coluna.add_child(rodape)

	var voltar := Button.new()
	voltar.text = "Voltar"
	voltar.custom_minimum_size = Vector2(240, 64)
	voltar.pressed.connect(_voltar)
	rodape.add_child(voltar)

	_botao_iniciar = Button.new()
	_botao_iniciar.text = "Iniciar partida"
	_botao_iniciar.theme_type_variation = &"Primario"
	_botao_iniciar.custom_minimum_size = Vector2(320, 64)
	_botao_iniciar.disabled = true
	_botao_iniciar.pressed.connect(_iniciar_partida)
	rodape.add_child(_botao_iniciar)

	if primeiro != null:
		primeiro.grab_focus.call_deferred()


# o card inteiro é um botão de alternância; o conteúdo ignora o mouse
func _criar_card(personagem: Personagem, grupo: ButtonGroup) -> Button:
	var card := Button.new()
	card.toggle_mode = true
	card.button_group = grupo
	card.custom_minimum_size = TAMANHO_CARD
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	card.toggled.connect(func(ativo: bool):
		if ativo:
			_selecionar(personagem))

	var margem := MarginContainer.new()
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margem.add_theme_constant_override(lado, 20)
	card.add_child(margem)
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var conteudo := VBoxContainer.new()
	conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_child(conteudo)

	# nome e imagem do personagem
	conteudo.add_child(_criar_label(personagem.nome, &"TituloClaro"))
	conteudo.add_child(_criar_label(personagem.titulo, &"Secundario"))

	var imagem := TextureRect.new()
	imagem.texture = personagem.obter_retrato()
	imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagem.custom_minimum_size = Vector2(0, 280)
	imagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conteudo.add_child(imagem)

	if personagem.habilidade != null:
		var texto: String = "%s (%d s)\n%s" % [personagem.habilidade.nome,
				roundi(personagem.habilidade.tempo_de_recarga), personagem.habilidade.descricao]
		var ultimate := _criar_label(texto, &"Claro")
		ultimate.add_theme_font_size_override("font_size", 20)
		ultimate.custom_minimum_size.y = 130
		conteudo.add_child(ultimate)
	
	return card


func _criar_label(texto: String, variacao: StringName) -> Label:
	var label := Label.new()
	label.text = texto
	label.theme_type_variation = variacao
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _selecionar(personagem: Personagem) -> void:
	_escolhido = personagem
	_botao_iniciar.disabled = false


func _iniciar_partida() -> void:
	if _escolhido == null:
		return
	Personagem.selecionado = _escolhido
	get_tree().change_scene_to_file(CENA_PARTIDA)


func _voltar() -> void:
	get_tree().change_scene_to_file(CENA_MENU)
