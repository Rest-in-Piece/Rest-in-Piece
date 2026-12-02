# painel do HUD: retrato do personagem e, embaixo, a ultimate (nome e recarga).
# Só exibe: quem manda os valores é o ControleDeHabilidade (via GameManager)
class_name PainelPersonagem
extends PanelContainer

var _label_nome: Label
var _retrato: TextureRect
var _label_habilidade: Label
var _label_recarga: Label
var _barra: ProgressBar
var _texto_tecla: String = ""
var _tween_aviso: Tween
var _restante: float = 0.0
var _total: float = 1.0


func _init() -> void:
	theme = preload("res://ui/themes/rest_in_piece.tres")
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var conteudo := VBoxContainer.new()
	conteudo.add_theme_constant_override("separation", 6)
	add_child(conteudo)

	_label_nome = _criar_label(&"TituloPixel", 24)
	conteudo.add_child(_label_nome)

	var moldura := PanelContainer.new()
	moldura.theme_type_variation = &"SlotReliquia"
	moldura.size_flags_vertical = Control.SIZE_EXPAND_FILL
	conteudo.add_child(moldura)

	_retrato = TextureRect.new()
	_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_retrato.custom_minimum_size = Vector2(0, 180)
	moldura.add_child(_retrato)

	_label_habilidade = _criar_label(&"TituloPixel", 20)
	conteudo.add_child(_label_habilidade)

	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.max_value = 1.0
	_barra.step = 0.0
	_barra.custom_minimum_size = Vector2(0, 14)
	_barra.add_theme_stylebox_override("background", _criar_estilo(Color(0.2, 0.22, 0.306)))
	_barra.add_theme_stylebox_override("fill", _criar_estilo(Color(0.8, 0.149, 0.286)))
	conteudo.add_child(_barra)

	_label_recarga = _criar_label(&"TextoPixel", 20)
	conteudo.add_child(_label_recarga)


func _ready() -> void:
	# a tecla pode ser trocada em Controles/Configurações, inclusive na pausa
	Configuracoes.controles_alterados.connect(_quando_controles_alterados)


func exibir_personagem(personagem: Personagem) -> void:
	visible = personagem != null
	if personagem == null:
		return
	_label_nome.text = personagem.nome.to_upper()
	_retrato.texture = personagem.retrato
	var habilidade: HabilidadeDePersonagem = personagem.habilidade
	_label_habilidade.text = habilidade.nome if habilidade != null else "-"
	_texto_tecla = _obter_nome_da_tecla()


func atualizar_recarga(restante: float, total: float) -> void:
	_restante = restante
	_total = total
	_barra.value = 1.0 - restante / total if total > 0.0 else 1.0
	if _tween_aviso != null and _tween_aviso.is_running():
		return
	if restante > 0.0:
		_label_recarga.text = "RECARGA: %d s" % ceili(restante)
	else:
		_label_recarga.text = "PRONTA! %s\nRecarga: %d s" % [_texto_tecla, roundi(total)]


# a ultimate estava pronta, mas não tinha o que fazer (a recarga não é gasta)
func avisar_falha(habilidade: HabilidadeDePersonagem) -> void:
	if _tween_aviso != null:
		_tween_aviso.kill()
	_label_recarga.text = "Não pode usar agora"
	_tween_aviso = create_tween()
	_tween_aviso.tween_interval(1.0)
	_tween_aviso.tween_callback(func():
		_tween_aviso = null
		atualizar_recarga(0.0, habilidade.tempo_de_recarga))


func _quando_controles_alterados() -> void:
	_texto_tecla = _obter_nome_da_tecla()
	atualizar_recarga(_restante, _total)


# lê a tecla do InputMap, como a tela de controles faz
func _obter_nome_da_tecla() -> String:
	for evento in InputMap.action_get_events(ControleDeHabilidade.ACAO):
		if evento is InputEventKey:
			var codigo: int = evento.physical_keycode if evento.physical_keycode != 0 else evento.keycode
			return "[%s]" % OS.get_keycode_string(codigo)
	return ""


func _criar_label(variacao: StringName, tamanho: int) -> Label:
	var label := Label.new()
	label.theme_type_variation = variacao
	label.add_theme_font_size_override("font_size", tamanho)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# sem largura mínima, o texto com quebra calcula uma altura enorme antes do 1º layout
	label.custom_minimum_size.x = 220
	return label


func _criar_estilo(cor: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.set_corner_radius_all(4)
	return estilo
