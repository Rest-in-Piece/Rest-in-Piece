
# peças restantes da fase como barra (assets BarTrack + BarFill_sage) no painel da próxima peça.
# Lê o texto "usadas / máximas" que o HUD já mostra, então acompanha limite extra de relíquias.
# A barra esvazia da direita pra esquerda conforme as peças são usadas.

class_name BarraDePecas
extends ComponenteDinamico

const PECAS_PARA_ALERTA: int = 5
## com até este máximo, pequenas divisões mostram cada peça
const MAXIMO_PARA_DIVISORIAS: int = 40
const ESTILO_TRILHO: EstiloPixelArt = preload("res://ui/themes/estilos/barra_trilho.tres")
const ESTILO_PREENCHIMENTO: EstiloPixelArt = preload("res://ui/themes/estilos/barra_preenchimento.tres")

var _barra: Control
var _trilho: EstiloPixelArt
var _preenchimento: EstiloPixelArt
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
	_trilho = ESTILO_TRILHO.duplicate() as EstiloPixelArt
	_preenchimento = ESTILO_PREENCHIMENTO.duplicate() as EstiloPixelArt
	_barra = Control.new()
	_barra.name = "BarraDePecas"
	_barra.custom_minimum_size = Vector2(0.0, _trilho.tamanho_natural().y)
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
	_barra.draw_style_box(_trilho, Rect2(Vector2.ZERO, tamanho))
	
	if restantes > 0:
		var minimo: float = float(_preenchimento.margem_esquerda + _preenchimento.margem_direita) * _preenchimento.escala
		var largura: float = minf(maxf(tamanho.x * float(restantes) / float(_maximas), minimo), tamanho.x)
		
		var tom: Color = Color.WHITE
		if restantes <= PECAS_PARA_ALERTA:
			tom = Color.WHITE.lerp(COR_DESTAQUE, 0.55)
			if restantes <= 2:
				tom = tom.lerp(COR_CLARA, 0.3 * (0.5 + 0.5 * sin(_tempo * 6.0)))
		_preenchimento.modulacao = tom
		_barra.draw_style_box(_preenchimento, Rect2(Vector2.ZERO, Vector2(largura, tamanho.y)))
	
	if _maximas <= MAXIMO_PARA_DIVISORIAS:
		var passo: float = tamanho.x / float(_maximas)
		for i in range(1, _maximas):
			_barra.draw_rect(Rect2(passo * float(i) - 1.0, 2.0, 2.0, tamanho.y - 4.0), Color(COR_ARDOSIA, 0.35))
