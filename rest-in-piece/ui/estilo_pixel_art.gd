@tool
# StyleBox 9-slice para pixel art, com ESCALA. O StyleBoxTexture comum desenha as bordas em 1:1 e
# estica o miolo, então um painel de 48x32 px esticado pra 272x300 distorce os pixels (foi o que
# aconteceu no painel da Próxima Peça). Aqui o desenho inteiro é ampliado por "escala": as bordas
# mantêm a proporção original e só o miolo se estica.
#
# Margens = largura da borda NA TEXTURA ORIGINAL, em pixels da textura (não da tela).
# Borda na tela = margem x escala.  Use escala inteira (3, 4, 5...) pra não "borrar" os pixels.
class_name EstiloPixelArt
extends StyleBox

@export var textura: Texture2D:
	set(valor):
		textura = valor
		emit_changed()
## recorte da textura a usar. Tamanho 0 = textura inteira
@export var regiao: Rect2 = Rect2():
	set(valor):
		regiao = valor
		emit_changed()

@export_group("Margens na textura original (px)")
@export var margem_esquerda: int = 4:
	set(valor):
		margem_esquerda = valor
		emit_changed()
@export var margem_superior: int = 4:
	set(valor):
		margem_superior = valor
		emit_changed()
@export var margem_direita: int = 4:
	set(valor):
		margem_direita = valor
		emit_changed()
@export var margem_inferior: int = 4:
	set(valor):
		margem_inferior = valor
		emit_changed()

@export_group("Desenho")
@export_range(0.5, 12.0, 0.5) var escala: float = 5.0:
	set(valor):
		escala = valor
		emit_changed()
## multiplica a cor da textura (branco = original). Serve pra testar cores
@export var modulacao: Color = Color.WHITE:
	set(valor):
		modulacao = valor
		emit_changed()
@export var desenhar_centro: bool = true:
	set(valor):
		desenhar_centro = valor
		emit_changed()
@export_enum("Esticar", "Repetir", "Repetir ajustado") var estico_horizontal: int = 0:
	set(valor):
		estico_horizontal = valor
		emit_changed()
@export_enum("Esticar", "Repetir", "Repetir ajustado") var estico_vertical: int = 0:
	set(valor):
		estico_vertical = valor
		emit_changed()


# tamanho que o desenho original teria na tela (útil pra definir a altura de barras)
func tamanho_natural() -> Vector2:
	return _obter_fonte().size * escala


func _obter_fonte() -> Rect2:
	if textura == null:
		return Rect2()
	if regiao.has_area():
		return regiao
	return Rect2(Vector2.ZERO, textura.get_size())


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	if textura == null or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var passo: float = maxf(escala, 0.01)
	# amplia tudo por "passo" e desenha o 9-slice num retângulo já dividido por ele
	RenderingServer.canvas_item_add_set_transform(to_canvas_item,
			Transform2D(0.0, Vector2(passo, passo), 0.0, rect.position))
	RenderingServer.canvas_item_add_nine_patch(to_canvas_item,
			Rect2(Vector2.ZERO, rect.size / passo), _obter_fonte(), textura.get_rid(),
			Vector2(margem_esquerda, margem_superior), Vector2(margem_direita, margem_inferior),
			estico_horizontal as RenderingServer.NinePatchAxisMode,
			estico_vertical as RenderingServer.NinePatchAxisMode,
			desenhar_centro, modulacao)
	RenderingServer.canvas_item_add_set_transform(to_canvas_item, Transform2D.IDENTITY)
