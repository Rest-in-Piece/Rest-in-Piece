# peças restantes da fase como barra simples (código) no painel da próxima peça.
# Lê o texto "usadas / máximas" que o HUD já mostra, então acompanha limite extra de relíquias.
# A barra esvazia da direita pra esquerda conforme as peças são usadas.

class_name BarraDePecas
extends ComponenteDinamico

const PECAS_PARA_ALERTA: int = 5
## com até este máximo, pequenas divisões mostram cada peça
const MAXIMO_PARA_DIVISORIAS: int = 40

var _barra: Control
var _trilho: StyleBoxFlat
var _preenchimento: StyleBoxFlat
var _texto_anterior: String = ""
var _usadas: int = 0
var _maximas: int = 0
var _tempo: float = 0.0


func _ao_iniciar() -> void:
	var painel: Node = hud.get_node_or_null("Panel")
	var conteudo: Node = painel.find_child("Conteudo", true, false) if painel != null else null
	if not config.barra_de_pecas_ativa or conteudo == null:
		set_process(false)
		return
	_trilho = EstiloBarra.criar(EstiloBarra.COR_TRILHO)
	_preenchimento = EstiloBarra.criar(EstiloBarra.COR_PREENCHIMENTO)
	_barra = Control.new()
	_barra.name = "BarraDePecas"
	_barra.custom_minimum_size = Vector2(0.0, EstiloBarra.ALTURA)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	# a barra ocupa o espaçador do rodapé (MarginContainer com margem de baixo) e desconta a
	# altura dela da margem: o painel da próxima peça não cresce
	var espacador := conteudo.get_node_or_null("MarginContainer") as MarginContainer
	if espacador != null:
		var margem: int = espacador.get_theme_constant("margin_bottom")
		espacador.add_theme_constant_override("margin_bottom", maxi(margem - int(EstiloBarra.ALTURA), 0))
		espacador.add_child(_barra)
	else:
		conteudo.add_child(_barra)
	_barra.draw.connect(_desenhar)


func _process(delta: float) -> void:
	_tempo += delta
	var texto: String = hud.label_pecas.text
	if texto != _texto_anterior:
		_texto_anterior = texto
		var partes: PackedStringArray = texto.split("/")
		if partes.size() == 2:
			_usadas = partes[0].strip_edges().to_int()
			_maximas = partes[1].strip_edges().to_int()
		else:
			_usadas = 0
			_maximas = 0
		_barra.visible = _maximas > 0
		_barra.queue_redraw()
	elif _maximas > 0 and _maximas - _usadas <= 2:
		_barra.queue_redraw()  # as últimas peças pulsam


func _desenhar() -> void:
	if _maximas <= 0:
		return
	var tamanho: Vector2 = _barra.size
	var restantes: int = maxi(_maximas - _usadas, 0)
	_barra.draw_style_box(_trilho, Rect2(Vector2.ZERO, tamanho))
	
	if restantes > 0:
		var cor: Color = EstiloBarra.COR_PREENCHIMENTO
		if restantes <= PECAS_PARA_ALERTA:
			cor = cor.lerp(COR_DESTAQUE, 0.75)
			if restantes <= 2:
				cor = cor.lerp(COR_CLARA, 0.3 * (0.5 + 0.5 * sin(_tempo * 6.0)))
		_preenchimento.bg_color = cor
		var largura: float = clampf(tamanho.x * float(restantes) / float(_maximas), EstiloBarra.RAIO * 2.0, tamanho.x)
		_barra.draw_style_box(_preenchimento, Rect2(Vector2.ZERO, Vector2(largura, tamanho.y)))
	
	if _maximas <= MAXIMO_PARA_DIVISORIAS:
		var passo: float = tamanho.x / float(_maximas)
		for i in range(1, _maximas):
			_barra.draw_rect(Rect2(passo * float(i) - 0.5, 2.0, 1.0, tamanho.y - 4.0), Color(COR_ARDOSIA, 0.35))
