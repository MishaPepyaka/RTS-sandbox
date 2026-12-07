extends Control
var app: Control

func _ready() -> void:
	custom_minimum_size = Vector2(260, 166)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _process(_dt: float) -> void:
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		app.field.camera = event.position / size * Vector2(app.sim.MAP) * app.sim.CELL

func _draw() -> void:
	if app == null: return
	var scale := size / Vector2(app.sim.MAP)
	draw_rect(Rect2(Vector2.ZERO, size), Color("101e22"))
	for x in range(app.sim.MAP.x):
		for y in range(app.sim.MAP.y):
			var c := Vector2i(x, y)
			var variant := posmod(x * 73 + y * 151 + x * y * 7, 8) + (x % 2) * 8
			if app.field.art.has("sc_badlands"):
				draw_texture_rect_region(app.field.art.sc_badlands, Rect2(Vector2(c) * scale, scale + Vector2.ONE), app.field.frames.rectangle(app.field.frames.terrain.frames[variant]))
	for e in app.sim.entities.values():
		var p: Vector2 = e.pos / (Vector2(app.sim.MAP) * app.sim.CELL) * size
		draw_circle(p, 2, Color("eac87e") if e.owner == 0 else Color("dc785c"))
	var top_left: Vector2 = app.field.world_at(Vector2.ZERO) / (Vector2(app.sim.MAP) * app.sim.CELL) * size
	var extent: Vector2 = app.field.size / app.field.zoom / (Vector2(app.sim.MAP) * app.sim.CELL) * size
	draw_rect(Rect2(top_left, extent).intersection(Rect2(Vector2.ZERO, size)), Color(0.8, 0.85, 0.75, 0.7), false, 1)
	draw_rect(Rect2(Vector2.ZERO, size), Color("526054"), false, 1)
