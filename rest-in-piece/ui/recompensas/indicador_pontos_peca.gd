
# pequeno círculo no canto superior direito de uma visualização de peça, com os pontos de
# CADA bloco dela. Só entra nas telas de bolsa/recompensa (nunca no HUD da partida).
# Peças cujos blocos nunca pontuam (ex: bomba) não recebem o indicador.
# Uso: IndicadorPontosPeca.anexar_a(controle_pai, peca)

class_name IndicadorPontosPeca
extends PanelContainer

const DIAMETRO: float = 34.0
const MARGEM: float = 4.0
const COR_FUNDO: Color = Color(0.8, 0.14902, 0.286275)
const COR_BORDA: Color = Color(0.98, 0.98, 0.99)
const COR_TEXTO: Color = Color(0.98, 0.98, 0.99)


# o pai precisa ser um Control que NÃO seja Container (ex: TextureRect, Button), pra o
# indicador poder ficar ancorado no canto. Devolve null se a peça não pontua por bloco
static func anexar_a(pai: Control, peca: Peca) -> IndicadorPontosPeca:
	if not peca.pontua_blocos():
		return null
	
	var indicador := IndicadorPontosPeca.new()
	pai.add_child(indicador)
	indicador.configurar(peca)
	return indicador


func configurar(peca: Peca) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(DIAMETRO, DIAMETRO)
	
	# ancorado no canto superior direito; se o número crescer, o círculo cresce pra esquerda
	anchor_left = 1.0
	anchor_right = 1.0
	anchor_top = 0.0
	anchor_bottom = 0.0
	offset_left = -DIAMETRO - MARGEM
	offset_right = -MARGEM
	offset_top = MARGEM
	offset_bottom = DIAMETRO + MARGEM
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COR_FUNDO
	estilo.set_corner_radius_all(int(DIAMETRO / 2.0))
	estilo.set_border_width_all(2)
	estilo.border_color = COR_BORDA
	estilo.set_content_margin_all(2.0)
	add_theme_stylebox_override("panel", estilo)
	
	var rotulo := Label.new()
	rotulo.text = str(peca.obter_pontos_por_bloco())
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.theme_type_variation = &"TextoPixel"
	rotulo.add_theme_font_size_override("font_size", 18)
	rotulo.add_theme_color_override("font_color", COR_TEXTO)
	add_child(rotulo)
