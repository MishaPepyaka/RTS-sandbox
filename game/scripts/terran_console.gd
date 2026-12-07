extends Control
## Procedural Terran-style metal trim; all controls remain native accessible UI.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("080b0e"))
	for rect in [Rect2(0, 0, size.x, 64), Rect2(0, size.y - 234, size.x, 234)]:
		draw_rect(rect, Color("303438"))
		for y in range(int(rect.position.y), int(rect.end.y), 4):
			draw_line(Vector2(0, y), Vector2(size.x, y), Color("282c30"))
		draw_line(rect.position, Vector2(rect.end.x, rect.position.y), Color("777c77"), 2)
		for x in range(4, int(size.x), 154):
			var p := Vector2(x, rect.position.y + 4)
			draw_circle(p, 2.5, Color("101315"))
			draw_line(p + Vector2(-1, 0), p + Vector2(1, 0), Color("7b8074"))
