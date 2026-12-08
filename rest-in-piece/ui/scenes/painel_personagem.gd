# painel do HUD: retrato do personagem e, embaixo, a ultimate (nome e recarga).
# Só exibe: quem manda os valores é o ControleDeHabilidade (via GameManager)
class_name PainelPersonagem
extends PanelContainer

const ESTILO_PAPEL: StyleBox = preload("res://ui/themes/estilos/painel_papel.tres")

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
	add_theme_stylebox_override("panel", ESTILO_PAPEL)

	# AQUI: margem interna para o conteúdo não invadir as bordas desenhadas do asset
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 10)
	margem.add_theme_constant_override("margin_right", 10)
	margem.add_theme_constant_override("margin_top", 12)
	margem.add_theme_constant_override("margin_bottom", 14)
	add_child(margem)

	var conteudo := VBoxContainer.new()
	# AQUI: espaçamento menor para compensar a espessura das bordas do papel
	conteudo.add_theme_constant_override("separation", 4)
	margem.add_child(conteudo) # AQUI

	# AQUI: fontes levemente reduzidas para equilibrar a altura total do painel
	_label_nome = _criar_label(&"TituloPixel", 20)
	conteudo.add_child(_label_nome)

	var moldura := PanelContainer.new()
	moldura.theme_type_variation = &"SlotReliquia"
	moldura.size_flags_vertical = Control.SIZE_EXPAND_FILL
	conteudo.add_child(moldura)

	_retrato = TextureRect.new()
	_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# AQUI: altura reduzida para o painel não estourar a base da tela
	_retrato.custom_minimum_size = Vector2(0, 132)  # mínimo; com espaço sobrando o retrato cresce
	moldura.add_child(_retrato)

	# AQUI
	_label_habilidade = _criar_label(&"TituloPixel", 18)
	conteudo.add_child(_label_habilidade)

	_barra = ProgressBar.new()
	_barra.show_percentage = false
	_barra.max_value = 1.0
	_barra.step = 0.0
	# barra simples por código (fina, pra sobrar altura pro retrato)
	_barra.custom_minimum_size = Vector2(0, EstiloBarra.ALTURA)
	_barra.add_theme_stylebox_override("background", EstiloBarra.criar(EstiloBarra.COR_TRILHO))
	_barra.add_theme_stylebox_override("fill", EstiloBarra.criar(EstiloBarra.COR_PREENCHIMENTO))
	conteudo.add_child(_barra)

	# AQUI
	_label_recarga = _criar_label(&"TextoPixel", 16)
	conteudo.add_child(_label_recarga)


func _ready() -> void:
	# a tecla pode ser trocada em Controles/Configurações, inclusive na pausa
	Configuracoes.controles_alterados.connect(_quando_controles_alterados)
	# o texto da recarga alterna entre 1 e 2 linhas: reserva sempre 2 pro retrato não mudar de tamanho
	var fonte: Font = _label_recarga.get_theme_font("font")
	var tamanho: int = _label_recarga.get_theme_font_size("font_size")
	var linha: float = fonte.get_height(tamanho) + _label_recarga.get_theme_constant("line_spacing")
	_label_recarga.custom_minimum_size.y = ceilf(linha * 2.0)


func exibir_personagem(personagem: Personagem) -> void:
	visible = personagem != null
	if personagem == null:
		return
	_label_nome.text = personagem.nome.to_upper()
	_retrato.texture = personagem.obter_retrato()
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
	# AQUI: largura reduzida em 20 px para compensar as margens laterais (10 + 10) e manter a largura total do painel
	label.custom_minimum_size.x = 170
	return label
