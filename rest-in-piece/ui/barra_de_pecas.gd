
# peças restantes da fase como uma barra de segmentos no painel da próxima peça. Lê o texto
# "usadas / máximas" que o HUD já mostra, então acompanha limite extra de relíquias sozinha.

class_name BarraDePecas
extends ComponenteDinamico

const PECAS_PARA_ALERTA: int = 5

var _barra: Control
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
	_barra = Control.new()
	_barra.name = "BarraDePecas"
	_barra.custom_minimum_size = Vector2(0.0, 12.0)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	var cor_restante: Color = COR_ARDOSIA
	if restantes <= PECAS_PARA_ALERTA:
		cor_restante = COR_DESTAQUE
		if restantes <= 2:
			cor_restante = cor_restante.lerp(COR_CLARA, 0.3 * (0.5 + 0.5 * sin(_tempo * 6.0)))
	var cor_usada := Color(COR_ARDOSIA, 0.18)
	
	if _maximas > 60:
		# muitos segmentos: vira uma barra contínua
		_barra.draw_rect(Rect2(Vector2.ZERO, tamanho), cor_usada)
		var largura: float = tamanho.x * float(restantes) / float(_maximas)
		_barra.draw_rect(Rect2(tamanho.x - largura, 0.0, largura, tamanho.y), cor_restante)
		return
	
	var intervalo: float = 2.0 if _maximas <= 40 else 1.0
	var largura_segmento: float = (tamanho.x - intervalo * float(_maximas - 1)) / float(_maximas)
	for i in range(_maximas):
		var x: float = float(i) * (largura_segmento + intervalo)
		var cor: Color = cor_usada if i < _usadas else cor_restante
		_barra.draw_rect(Rect2(x, 0.0, largura_segmento, tamanho.y), cor)
