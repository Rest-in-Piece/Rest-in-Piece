extends Control

signal tecla_escolhida(codigo: int)

const TAMANHO_BASE := Vector2(950, 224)
const PASSO: float = 40.0

var _botoes: Array[Button] = []
var _normal: StyleBoxFlat
var _atribuida: StyleBoxFlat
var _selecionada: StyleBoxFlat
var _hover: StyleBoxFlat


func _ready() -> void:
	_normal = _estilo(Color("283242"), Color("647080"))
	_atribuida = _estilo(Color("66324c"), Color("c7b5d8"))
	_selecionada = _estilo(Color("cc2649"), Color("fafafb"))
	_hover = _estilo(Color("4b536b"), Color("fafafb"))
	_criar_teclado()
	resized.connect(_organizar)
	_organizar()


func _estilo(fundo: Color, borda: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fundo
	estilo.border_color = borda
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	return estilo


func _tecla(codigo: int, texto: String, retangulo: Rect2) -> void:
	var botao := Button.new()
	botao.text = texto
	botao.focus_mode = Control.FOCUS_NONE
	botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	botao.tooltip_text = OS.get_keycode_string(codigo)
	botao.set_meta("codigo", codigo)
	botao.set_meta("retangulo", retangulo)
	botao.add_theme_stylebox_override("normal", _normal)
	botao.add_theme_stylebox_override("hover", _hover)
	botao.add_theme_stylebox_override("pressed", _selecionada)
	botao.add_theme_font_size_override("font_size", 14)
	botao.pressed.connect(func(): tecla_escolhida.emit(codigo))
	add_child(botao)
	_botoes.append(botao)


func _fila(y: float, entradas: Array) -> void:
	var x: float = 0.0
	for entrada in entradas:
		_tecla(entrada[1], entrada[0], Rect2(x, y, entrada[2] * PASSO - 3.0, 29))
		x += entrada[2] * PASSO


func _letras(texto: String) -> Array:
	var entradas: Array = []
	for letra in texto:
		entradas.append([letra, letra.unicode_at(0), 1.0])
	return entradas


func _criar_teclado() -> void:
	_tecla(KEY_ESCAPE, "Esc", Rect2(0, 2, 37, 25))
	for i in range(12):
		var x: float = 80.0 + i * PASSO + floori(i / 4.0) * 20.0
		_tecla(KEY_F1 + i, "F%d" % (i + 1), Rect2(x, 2, 37, 25))
	var numeros: Array = [["`", KEY_QUOTELEFT, 1.0]]
	numeros.append_array(_letras("1234567890-="))
	numeros.append(["Back", KEY_BACKSPACE, 2.0])
	_fila(42, numeros)
	var superior: Array = [["Tab", KEY_TAB, 1.5]]
	superior.append_array(_letras("QWERTYUIOP[]"))
	superior.append(["\\", KEY_BACKSLASH, 1.5])
	_fila(76, superior)
	var central: Array = [["Caps", KEY_CAPSLOCK, 1.75]]
	central.append_array(_letras("ASDFGHJKL;'"))
	central.append(["Enter", KEY_ENTER, 2.25])
	_fila(110, central)
	var inferior: Array = [["Shift", KEY_SHIFT, 2.25]]
	inferior.append_array(_letras("ZXCVBNM,./"))
	inferior.append(["Shift", KEY_SHIFT, 2.75])
	_fila(144, inferior)
	_fila(178, [["Ctrl", KEY_CTRL, 1.25], ["Win", KEY_META, 1.25], ["Alt", KEY_ALT, 1.25],
		["Espaço", KEY_SPACE, 6.25], ["Alt", KEY_ALT, 1.25], ["Win", KEY_META, 1.25],
		["Menu", KEY_MENU, 1.25], ["Ctrl", KEY_CTRL, 1.25]])
	var navegacao: Array = [
		[KEY_PRINT, "Print", 632, 2], [KEY_SCROLLLOCK, "Scroll", 672, 2], [KEY_PAUSE, "Pause", 712, 2],
		[KEY_INSERT, "Ins", 632, 42], [KEY_HOME, "Home", 672, 42], [KEY_PAGEUP, "PgUp", 712, 42],
		[KEY_DELETE, "Del", 632, 76], [KEY_END, "End", 672, 76], [KEY_PAGEDOWN, "PgDn", 712, 76],
		[KEY_UP, "↑", 672, 144], [KEY_LEFT, "←", 632, 178], [KEY_DOWN, "↓", 672, 178], [KEY_RIGHT, "→", 712, 178],
	]
	for entrada in navegacao:
		_tecla(entrada[0], entrada[1], Rect2(entrada[2], entrada[3], 37, 29))
	var numerico: Array = [
		[KEY_NUMLOCK, "Num", 0, 0], [KEY_KP_DIVIDE, "/", 1, 0], [KEY_KP_MULTIPLY, "*", 2, 0], [KEY_KP_SUBTRACT, "-", 3, 0],
		[KEY_KP_7, "7", 0, 1], [KEY_KP_8, "8", 1, 1], [KEY_KP_9, "9", 2, 1],
		[KEY_KP_4, "4", 0, 2], [KEY_KP_5, "5", 1, 2], [KEY_KP_6, "6", 2, 2],
		[KEY_KP_1, "1", 0, 3], [KEY_KP_2, "2", 1, 3], [KEY_KP_3, "3", 2, 3],
		[KEY_KP_PERIOD, ".", 2, 4],
	]
	for entrada in numerico:
		_tecla(entrada[0], entrada[1], Rect2(778 + entrada[2] * PASSO, 42 + entrada[3] * 34, 37, 29))
	_tecla(KEY_KP_ADD, "+", Rect2(898, 76, 37, 63))
	_tecla(KEY_KP_ENTER, "Enter", Rect2(898, 144, 37, 63))
	_tecla(KEY_KP_0, "0", Rect2(778, 178, 77, 29))


func _organizar() -> void:
	var escala: float = maxf(0.1, minf(size.x / TAMANHO_BASE.x, size.y / TAMANHO_BASE.y))
	var origem: Vector2 = (size - TAMANHO_BASE * escala) / 2.0
	for botao in _botoes:
		var retangulo: Rect2 = botao.get_meta("retangulo")
		botao.position = origem + retangulo.position * escala
		botao.size = retangulo.size * escala
		botao.add_theme_font_size_override("font_size", maxi(10, roundi(14.0 * escala)))


func atualizar_marcacoes(atribuidas: Array[int], selecionada: int = -1) -> void:
	for botao in _botoes:
		var codigo: int = botao.get_meta("codigo")
		var estilo: StyleBoxFlat = _normal
		if atribuidas.has(codigo):
			estilo = _atribuida
		if codigo == selecionada:
			estilo = _selecionada
		botao.add_theme_stylebox_override("normal", estilo)
