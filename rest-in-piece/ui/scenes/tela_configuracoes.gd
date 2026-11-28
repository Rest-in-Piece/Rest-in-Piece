extends Control

signal fechou
signal editar_controles_solicitado

@onready var painel: PanelContainer = $Painel
@onready var volume_geral: HSlider = %VolumeGeral
@onready var volume_musica: HSlider = %VolumeMusica
@onready var volume_efeitos: HSlider = %VolumeEfeitos
@onready var porcentagem_geral: Label = %PorcentagemGeral
@onready var porcentagem_musica: Label = %PorcentagemMusica
@onready var porcentagem_efeitos: Label = %PorcentagemEfeitos
@onready var tela_cheia: Button = %TelaCheia
@onready var botao_editar_controles: Button = %EditarControles
@onready var botao_voltar: Button = %Voltar
@onready var botao_restaurar: Button = %RestaurarPadrao


func _ready() -> void:
	volume_geral.value_changed.connect(_quando_volume_alterado.bind("Master"))
	volume_musica.value_changed.connect(_quando_volume_alterado.bind("Musica"))
	volume_efeitos.value_changed.connect(_quando_volume_alterado.bind("Efeitos"))
	tela_cheia.toggled.connect(Configuracoes.definir_tela_cheia)
	botao_editar_controles.pressed.connect(func(): editar_controles_solicitado.emit())
	botao_restaurar.pressed.connect(Configuracoes.restaurar_padrao)
	botao_voltar.pressed.connect(fechar)
	Configuracoes.alteradas.connect(_sincronizar)
	resized.connect(_ajustar_painel)
	painel.minimum_size_changed.connect(_ajustar_painel.call_deferred)
	_sincronizar()
	_ajustar_painel()


func abrir() -> void:
	_sincronizar()
	show()
	_ajustar_painel()
	_ajustar_painel.call_deferred()
	volume_geral.grab_focus()


func fechar() -> void:
	if not visible:
		return
	Configuracoes.salvar()
	hide()
	fechou.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and (event.is_action_pressed("pausar") or event.is_action_pressed("ui_cancel")):
		fechar()
		get_viewport().set_input_as_handled()


func _quando_volume_alterado(valor: float, canal: String) -> void:
	Configuracoes.definir_volume(canal, valor / 100.0)


func _sincronizar() -> void:
	volume_geral.set_value_no_signal(Configuracoes.volumes["Master"] * 100.0)
	volume_musica.set_value_no_signal(Configuracoes.volumes["Musica"] * 100.0)
	volume_efeitos.set_value_no_signal(Configuracoes.volumes["Efeitos"] * 100.0)
	porcentagem_geral.text = "%d%%" % roundi(volume_geral.value)
	porcentagem_musica.text = "%d%%" % roundi(volume_musica.value)
	porcentagem_efeitos.text = "%d%%" % roundi(volume_efeitos.value)
	tela_cheia.set_pressed_no_signal(Configuracoes.tela_cheia)
	tela_cheia.queue_redraw()


func _ajustar_painel() -> void:
	var tamanho := Vector2(minf(960.0, maxf(0.0, size.x - 64.0)), minf(860.0, maxf(0.0, size.y - 64.0)))
	painel.size = tamanho
	painel.position = (size - tamanho) / 2.0
