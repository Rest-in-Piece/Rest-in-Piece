extends VBoxContainer

const NOMES_ACOES: Dictionary = {
	"mover_esquerda": "ESQUERDA", "mover_direita": "DIREITA",
	"rotacionar_sentido_horario": "GIRO HORÁRIO", "rotacionar_sentido_anti_horario": "GIRO ANTI-HORÁRIO",
	"armazenar_peca": "RESERVA", "cair_imediatamente": "QUEDA IMEDIATA",
	"materializar_fantasma": "MATERIALIZAR",
}
const NOMES_TECLAS: Dictionary = {
	KEY_SPACE: "Espaço", KEY_ESCAPE: "Esc", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓",
}

var acoes_atuais: Array[String] = []
var _teclas: Array[PanelContainer] = []
var _tempo_pulso: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	Configuracoes.controles_alterados.connect(_reconstruir)
	_reconstruir()


func exibir(acoes: Array[String]) -> void:
	if acoes == acoes_atuais:
		return
	acoes_atuais.assign(acoes)
	_reconstruir()


func _reconstruir() -> void:
	_teclas.clear()
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	visible = not acoes_atuais.is_empty()
	set_process(visible)
	_tempo_pulso = 0.0
	if not visible:
		return
	add_child(_rotulo("PRESSIONE NO TECLADO", 18, &"SecundarioPixel"))
	var grupos := HFlowContainer.new()
	grupos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grupos.add_theme_constant_override("h_separation", 24)
	grupos.add_theme_constant_override("v_separation", 12)
	add_child(grupos)
	for acao in acoes_atuais:
		var grupo := VBoxContainer.new()
		grupo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grupo.add_theme_constant_override("separation", 6)
		grupos.add_child(grupo)
		grupo.add_child(_rotulo(NOMES_ACOES.get(acao, acao), 18, &"Secundario"))
		var linha := HBoxContainer.new()
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_theme_constant_override("separation", 8)
		grupo.add_child(linha)
		var codigos: Array[int] = Configuracoes.obter_teclas(acao)
		for indice in range(codigos.size()):
			if indice > 0:
				var separador: Label = _rotulo("ou", 18, &"Secundario")
				separador.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				linha.add_child(separador)
			linha.add_child(_criar_tecla(codigos[indice]))
	_process(0.0)


func _criar_tecla(codigo: int) -> PanelContainer:
	var tecla := PanelContainer.new()
	tecla.custom_minimum_size = Vector2(154 if codigo == KEY_SPACE else 60, 60)
	tecla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tecla.set_meta("codigo", codigo)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("992c4b")
	estilo.border_color = Color("fafafc")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(6)
	estilo.content_margin_left = 10
	estilo.content_margin_right = 10
	estilo.shadow_color = Color(0, 0, 0, 0.35)
	estilo.shadow_size = 3
	estilo.shadow_offset = Vector2(0, 3)
	tecla.add_theme_stylebox_override("panel", estilo)
	var texto: Label = _rotulo(NOMES_TECLAS.get(codigo, OS.get_keycode_string(codigo)), 30, &"SecundarioPixel")
	texto.add_theme_color_override("font_color", Color("fafafc"))
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tecla.add_child(texto)
	_teclas.append(tecla)
	return tecla


func _process(delta: float) -> void:
	_tempo_pulso += delta
	# O pulso mantém as teclas legíveis o tempo todo; ele também pausa com a partida.
	var intensidade: float = (sin(_tempo_pulso * TAU * 0.9) + 1.0) / 2.0
	for tecla in _teclas:
		var codigo: int = tecla.get_meta("codigo")
		var pressionada: bool = Input.is_physical_key_pressed(codigo) or Input.is_key_pressed(codigo)
		var estilo: StyleBoxFlat = tecla.get_theme_stylebox("panel")
		estilo.bg_color = Color("cc2649") if pressionada else Color("66324c").lerp(Color("cc2649"), intensidade)
		estilo.border_color = Color("fafafc") if pressionada else Color("cc2649").lerp(Color("fafafc"), intensidade)
		tecla.pivot_offset = tecla.size / 2.0
		tecla.scale = Vector2.ONE * (0.94 if pressionada else 1.0)


func _rotulo(texto: String, tamanho: int, variacao: StringName) -> Label:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.theme_type_variation = variacao
	rotulo.add_theme_font_size_override("font_size", tamanho)
	return rotulo
