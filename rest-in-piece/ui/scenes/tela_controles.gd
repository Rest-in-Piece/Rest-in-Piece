extends Control

signal fechou

const NOMES_TECLAS: Dictionary = {
	KEY_ESCAPE: "Esc", KEY_SPACE: "Espaço", KEY_LEFT: "←",
	KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓",
}
const AJUDA: String = "Clique numa tecla da lista para trocar. Use uma tecla física ou o teclado desenhado."

@onready var painel: PanelContainer = $Painel
@onready var lista: VBoxContainer = %ListaComandos
@onready var rolagem: ScrollContainer = %Rolagem
@onready var botao_voltar: Button = %Voltar
@onready var botao_restaurar: Button = %RestaurarControles
@onready var teclado: Control = %TecladoInterativo
@onready var mensagem: Label = %Mensagem

var acao_em_edicao: String = ""
var indice_em_edicao: int = -1
var _foco_pendente: String = ""


func _ready() -> void:
	botao_voltar.pressed.connect(fechar)
	botao_restaurar.pressed.connect(_restaurar_controles)
	teclado.tecla_escolhida.connect(_quando_tecla_escolhida)
	Configuracoes.controles_alterados.connect(_quando_controles_alterados)
	resized.connect(_ajustar_painel)
	painel.minimum_size_changed.connect(_ajustar_painel.call_deferred)
	_reconstruir_lista()
	_ajustar_painel()


func abrir() -> void:
	show()
	cancelar_edicao()
	_ajustar_painel.call_deferred()
	rolagem.scroll_vertical = 0
	botao_voltar.grab_focus()


func fechar() -> void:
	if not visible:
		return
	cancelar_edicao()
	Configuracoes.salvar()
	hide()
	fechou.emit()


func esta_editando() -> bool:
	return not acao_em_edicao.is_empty()


func cancelar_edicao() -> void:
	acao_em_edicao = ""
	indice_em_edicao = -1
	mensagem.text = AJUDA
	_atualizar_teclado()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not esta_editando() or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo:
		return
	var codigo: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if codigo == KEY_ESCAPE:
		cancelar_edicao()
	else:
		_atribuir_tecla(codigo)


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and (event.is_action_pressed("pausar") or event.is_action_pressed("ui_cancel")):
		fechar()
		get_viewport().set_input_as_handled()


func _ajustar_painel() -> void:
	var tamanho := Vector2(minf(1440.0, maxf(0.0, size.x - 64.0)), minf(1008.0, maxf(0.0, size.y - 64.0)))
	painel.size = tamanho
	painel.position = (size - tamanho) / 2.0


func _nome_tecla(codigo: int) -> String:
	return NOMES_TECLAS.get(codigo, OS.get_keycode_string(codigo))


func _reconstruir_lista() -> void:
	for filho in lista.get_children():
		lista.remove_child(filho)
		filho.queue_free()
	for acao in Configuracoes.ACOES_CONTROLE:
		_criar_linha(acao)
	var mouse := Label.new()
	mouse.text = "Selecionar recompensas e botões: botão esquerdo do mouse (fixo)"
	mouse.theme_type_variation = &"Secundario"
	mouse.add_theme_font_size_override("font_size", 18)
	lista.add_child(mouse)
	_atualizar_teclado()
	if is_visible_in_tree() and not _foco_pendente.is_empty():
		var botao: Control = lista.find_child(_foco_pendente, true, false)
		if botao != null:
			botao.grab_focus()
	_foco_pendente = ""


func _criar_linha(acao: String) -> void:
	var linha := HBoxContainer.new()
	linha.custom_minimum_size.y = 38.0
	linha.add_theme_constant_override("separation", 24)
	lista.add_child(linha)
	var rotulo := Label.new()
	rotulo.text = Configuracoes.ACOES_CONTROLE[acao]
	rotulo.theme_type_variation = &"Claro"
	rotulo.add_theme_font_size_override("font_size", 20)
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(rotulo)
	var atalhos := HBoxContainer.new()
	atalhos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	atalhos.add_theme_constant_override("separation", 10)
	linha.add_child(atalhos)
	linha.resized.connect(func():
		var largura: float = maxf(0.0, (linha.size.x - 24.0) / 2.0)
		rotulo.custom_minimum_size.x = largura
		atalhos.custom_minimum_size.x = largura
	)
	var teclas: Array[int] = Configuracoes.obter_teclas(acao)
	for i in range(teclas.size()):
		var botao: Button = _botao_tecla(_nome_tecla(teclas[i]))
		botao.name = "Tecla_%s_%d" % [acao, i]
		botao.tooltip_text = "Clique para trocar. Botão direito remove esta alternativa."
		botao.pressed.connect(_iniciar_edicao.bind(acao, i))
		botao.gui_input.connect(_remover_pelo_mouse.bind(acao, i))
		if acao == "pausar" and i == 0:
			botao.text = "Esc (fixo)"
			botao.disabled = true
			botao.tooltip_text = "Esc sempre permite pausar e voltar."
		atalhos.add_child(botao)
	if teclas.size() < Configuracoes.MAX_TECLAS_POR_ACAO:
		var adicionar: Button = _botao_tecla("+")
		adicionar.name = "Adicionar_%s" % acao
		adicionar.tooltip_text = "Adicionar uma tecla alternativa"
		adicionar.pressed.connect(_iniciar_edicao.bind(acao, teclas.size()))
		atalhos.add_child(adicionar)


func _botao_tecla(texto: String) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.custom_minimum_size = Vector2(38, 32)
	botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	botao.add_theme_font_size_override("font_size", 18)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("66324c")
	estilo.content_margin_left = 12.0
	estilo.content_margin_right = 12.0
	estilo.content_margin_top = 2.0
	estilo.content_margin_bottom = 2.0
	estilo.set_corner_radius_all(4)
	botao.add_theme_stylebox_override("normal", estilo)
	botao.add_theme_stylebox_override("disabled", estilo)
	var hover := estilo.duplicate() as StyleBoxFlat
	hover.bg_color = Color("992c4b")
	botao.add_theme_stylebox_override("hover", hover)
	botao.add_theme_stylebox_override("pressed", hover)
	return botao


func _iniciar_edicao(acao: String, indice: int) -> void:
	acao_em_edicao = acao
	indice_em_edicao = indice
	mensagem.text = "%s: escolha a nova tecla. Esc cancela." % Configuracoes.ACOES_CONTROLE[acao]
	_atualizar_teclado()


func _atribuir_tecla(codigo: int) -> void:
	var acao: String = acao_em_edicao
	var indice: int = indice_em_edicao
	var erro: String = Configuracoes.definir_tecla(acao, indice, codigo)
	if not erro.is_empty():
		mensagem.text = erro + " Escolha outra tecla ou pressione Esc."
		return
	_foco_pendente = "Tecla_%s_%d" % [acao, indice]
	cancelar_edicao()
	mensagem.text = "%s: %s. Controle salvo." % [Configuracoes.ACOES_CONTROLE[acao], _nome_tecla(codigo)]


func _quando_tecla_escolhida(codigo: int) -> void:
	if esta_editando():
		if codigo == KEY_ESCAPE:
			cancelar_edicao()
		else:
			_atribuir_tecla(codigo)
		return
	for acao in Configuracoes.ACOES_CONTROLE:
		var teclas: Array[int] = Configuracoes.obter_teclas(acao)
		if teclas.has(codigo):
			if codigo == KEY_ESCAPE:
				mensagem.text = "Esc permanece reservado para pausar e voltar."
			else:
				_iniciar_edicao(acao, teclas.find(codigo))
			return
	mensagem.text = "Selecione uma tecla ou o botão + na lista para usar %s." % _nome_tecla(codigo)


func _remover_pelo_mouse(event: InputEvent, acao: String, indice: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var erro: String = Configuracoes.remover_tecla(acao, indice)
		mensagem.text = erro if not erro.is_empty() else "Tecla alternativa removida."
		get_viewport().set_input_as_handled()


func _quando_controles_alterados() -> void:
	acao_em_edicao = ""
	indice_em_edicao = -1
	_reconstruir_lista.call_deferred()


func _restaurar_controles() -> void:
	Configuracoes.restaurar_controles()
	cancelar_edicao()
	mensagem.text = "Controles padrão restaurados."


func _atualizar_teclado() -> void:
	var atribuidas: Array[int] = []
	for acao in Configuracoes.ACOES_CONTROLE:
		atribuidas.append_array(Configuracoes.obter_teclas(acao))
	var selecionada: int = -1
	if esta_editando():
		var teclas: Array[int] = Configuracoes.obter_teclas(acao_em_edicao)
		if indice_em_edicao < teclas.size():
			selecionada = teclas[indice_em_edicao]
	teclado.atualizar_marcacoes(atribuidas, selecionada)
