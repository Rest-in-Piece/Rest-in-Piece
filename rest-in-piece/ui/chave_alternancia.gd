extends Button

var _trilho := StyleBoxFlat.new()


func _ready() -> void:
	_trilho.set_corner_radius_all(12)
	toggled.connect(func(_ativada: bool): queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _draw() -> void:
	var trilho := Rect2(Vector2(2, (size.y - 24.0) / 2.0), Vector2(44, 24))
	_trilho.bg_color = Color("4e8f98") if button_pressed else Color("1e2838")
	draw_style_box(_trilho, trilho)
	var centro := Vector2(trilho.position.x + (32.0 if button_pressed else 12.0), trilho.get_center().y)
	draw_circle(centro, 8.0, Color("fafafb"))
	if has_focus():
		draw_rect(trilho.grow(3.0), Color(0.8, 0.85, 0.9, 0.7), false, 1.0)
