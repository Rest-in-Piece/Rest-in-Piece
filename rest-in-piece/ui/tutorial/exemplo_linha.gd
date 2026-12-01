extends Control

var encaixada: bool = false


func _ready() -> void:
	resized.connect(queue_redraw)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func alternar() -> void:
	encaixada = not encaixada
	queue_redraw()


func _draw() -> void:
	var lado: float = minf(size.x / 10.0, size.y / 6.0)
	var origem: Vector2 = (size - Vector2(lado * 10, lado * 6)) / 2.0
	for linha in range(6):
		for coluna in range(10):
			var retangulo := Rect2(origem + Vector2(coluna, linha) * lado, Vector2.ONE * lado)
			draw_rect(retangulo.grow(-1), Color("002632"))
			draw_rect(retangulo.grow(-1), Color("33515e"), false, 1)
	for coluna in range(6):
		_bloco(origem + Vector2(coluna, 5) * lado, lado, Color("992c4b"))
	for coluna in range(6, 10):
		if encaixada:
			_bloco(origem + Vector2(coluna, 5) * lado, lado, Color("284bff"))
		else:
			_bloco(origem + Vector2(coluna, 1) * lado, lado, Color("284bff"))
			draw_rect(Rect2(origem + Vector2(coluna, 5) * lado, Vector2.ONE * lado).grow(-2),
					Color(0.4, 0.6, 1, 0.6), false, 2)
	if encaixada:
		draw_rect(Rect2(origem + Vector2(0, 5) * lado, Vector2(10, 1) * lado).grow(-1),
				Color("fafafc"), false, 2)


func _bloco(posicao: Vector2, lado: float, cor: Color) -> void:
	var retangulo := Rect2(posicao, Vector2.ONE * lado).grow(-1)
	draw_rect(retangulo, cor)
	draw_line(retangulo.position, Vector2(retangulo.end.x, retangulo.position.y), cor.lightened(0.3), 2)
	draw_line(Vector2(retangulo.position.x, retangulo.end.y), retangulo.end, cor.darkened(0.35), 2)
