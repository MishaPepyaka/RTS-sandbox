extends Control
var app: Control
var camera := Vector2(620, 780)
var zoom := 1.0
var selected: Array = []
var drag_start := Vector2.ZERO
var dragging := false
var select_same_type := false
var panning := false
var pointer := Vector2.ZERO
var attack_mode := false
var move_mode := false
var marker := Vector2.ZERO
var marker_time := 0.0
var art: Dictionary = {}
var frames = preload("res://scripts/sprite_frames.gd").new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var names: Array = frames.data.units.keys()
	for extra in ["projectiles"]: names.append(extra)
	names.append("sc_badlands")
	for effect in frames.native_effects: names.append(effect)
	for name in names:
		var native_path: String = "res://assets/" + name + ".png"
		if ResourceLoader.exists(native_path): art[name] = load(native_path)

func world_at(screen: Vector2) -> Vector2:
	return (screen - size * 0.5) / zoom + camera

func screen_at(world: Vector2) -> Vector2:
	return (world - camera) * zoom + size * 0.5

func _process(dt: float) -> void:
	if app == null: return
	marker_time = maxf(0, marker_time - dt)
	if not app.modal_open and not get_viewport().gui_get_focus_owner() is LineEdit:
		var direction := Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_LEFT): direction.x -= 1
		if Input.is_physical_key_pressed(KEY_RIGHT): direction.x += 1
		if Input.is_physical_key_pressed(KEY_UP): direction.y -= 1
		if Input.is_physical_key_pressed(KEY_DOWN): direction.y += 1
		camera += direction.normalized() * dt * 520 / zoom
	camera = camera.clamp(Vector2(100, 100), Vector2(2012, 1340))
	selected = selected.filter(func(id): return app.sim.entities.has(id))
	queue_redraw()

func pick(pos: Vector2) -> int:
	var best := -1
	var distance := 10000.0
	for e in app.sim.entities.values():
		var radius: float = 30
		var d: float = pos.distance_to(e.pos)
		if d < radius and d < distance:
			best = e.id
			distance = d
	return best

func _gui_input(event: InputEvent) -> void:
	if app == null or app.modal_open: return
	if event is InputEventMouseMotion:
		pointer = event.position
		if panning: camera -= event.relative / zoom
	if event is InputEventMouseButton:
		pointer = event.position
		var pos := world_at(pointer)
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			zoom = minf(1.65, zoom + 0.1)
			camera += pos - world_at(pointer)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			zoom = maxf(0.6, zoom - 0.1)
			camera += pos - world_at(pointer)
		if event.button_index == MOUSE_BUTTON_MIDDLE: panning = event.pressed
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if app.placing_units:
					app.place_at(pos)
					return
				if attack_mode or move_mode:
					if not app.paused: app.sim.move_order(selected, pos, attack_mode)
					attack_mode = false
					move_mode = false
					marker = pos
					marker_time = 0.7
					return
				select_same_type = event.double_click or event.ctrl_pressed
				drag_start = pointer
				dragging = true
			elif dragging:
				dragging = false
				if drag_start.distance_to(pointer) > 8:
					select_box(Rect2(world_at(drag_start), Vector2.ZERO).expand(pos).abs(), event.shift_pressed)
				else:
					select_click(pick(pos), event.shift_pressed, select_same_type)

		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if app.placing_units:
				app.placing_units = false
				return
			if attack_mode or move_mode:
				attack_mode = false
				move_mode = false
				return
			if app.paused or app.sim.state != "playing": return
			var id := pick(pos)
			if id != -1 and app.sim.entities[id].owner != app.sim.command_owner: app.sim.target_order(selected, id)
			else: app.sim.move_order(selected, pos)
			marker = pos
			marker_time = 0.7

func select_box(rect: Rect2, additive: bool) -> void:
	if not additive: selected.clear()
	# A friendly group must never inherit an inspected enemy selection.
	selected = selected.filter(func(id): return app.sim.entities.has(id) and app.sim.entities[id].owner == app.sim.command_owner)
	for e in app.sim.entities.values():
		if e.owner == app.sim.command_owner and rect.has_point(e.pos) and e.id not in selected:
			selected.append(e.id)

func select_click(id: int, additive: bool, same_type: bool) -> void:
	if not app.sim.entities.has(id):
		if not additive: selected.clear()
		return
	var unit: Dictionary = app.sim.entities[id]
	if unit.owner != app.sim.command_owner:
		if not additive: selected = [id]
		return
	if not additive: selected.clear()
	selected = selected.filter(func(other): return app.sim.entities.has(other) and app.sim.entities[other].owner == app.sim.command_owner)
	if same_type:
		var visible_area := Rect2(world_at(Vector2.ZERO), size / zoom)
		for other in app.sim.entities.values():
			if other.owner == unit.owner and other.kind == unit.kind and visible_area.has_point(other.pos) and other.id not in selected:
				selected.append(other.id)
	elif additive and id in selected: selected.erase(id)
	elif id not in selected: selected.append(id)

func selection_ellipse(pos: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(49):
		var angle := TAU * i / 48
		points.append(pos + Vector2(cos(angle) * radius, sin(angle) * radius * 0.45))
	draw_polyline(points, color, 1.5)

func sprite(texture: String, rect: Rect2, pos: Vector2, scale_factor: float = 1.0, tint := Color.WHITE) -> void:
	if not art.has(texture): return
	var extent := rect.size * scale_factor
	var anchor := extent * Vector2(0.5, 0.78)
	if frames.anchors.has(texture):
		var offset: Array = frames.anchors[texture]
		anchor = Vector2(offset[0], offset[1]) * scale_factor
	draw_texture_rect_region(art[texture], Rect2(pos - anchor, extent), rect, tint)

func _draw() -> void:
	if app == null: return
	var sim = app.sim
	draw_rect(Rect2(Vector2.ZERO, size), Color("111b1e"))
	draw_set_transform(size * 0.5 - camera * zoom, 0, Vector2.ONE * zoom)
	var viewport := Rect2(world_at(Vector2.ZERO), size / zoom).grow(130)
	for x in range(sim.MAP.x):
		for y in range(sim.MAP.y):
			var p: Vector2 = Vector2(x, y) * sim.CELL
			if not viewport.has_point(p): continue
			var rect := Rect2(p, Vector2.ONE * sim.CELL)
			if art.has("sc_badlands"):
				var variant := posmod(x * 73 + y * 151 + x * y * 7, 8) + (x % 2) * 8
				draw_texture_rect_region(art.sc_badlands, rect, frames.rectangle(frames.terrain.frames[variant]))
			else: draw_rect(rect, Color("514736"))
	# Selected movement destinations.
	for id in selected:
		if not sim.entities.has(id): continue
		var e: Dictionary = sim.entities[id]
		if e.owner == sim.command_owner and e.order in ["move", "advance"]:
			draw_line(e.pos, e.dest, Color(0.55, 0.8, 0.64, 0.22), 1)
			draw_arc(e.dest, 7, 0, TAU, 16, Color(0.5, 0.8, 0.6, 0.65), 1)
	for corpse in sim.corpses:
		var region: Rect2 = frames.region_at(corpse.kind, corpse.face, "death", corpse.age)
		sprite(frames.texture_for(corpse.kind), region, corpse.pos + Vector2(0, 9), corpse.scale, Color(1, 1, 1, clampf(2.2 - corpse.age, 0, 1)))
	var sorted: Array = sim.entities.values()
	sorted.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for e in sorted:
		if not viewport.has_point(e.pos): continue
		var pos: Vector2 = e.pos
		draw_unit(e)
		if e.id in selected or (e.hp < e.max_hp and e.owner >= 0):
			var width := 38.0
			var height := 47.0
			draw_rect(Rect2(pos + Vector2(-width / 2, -height), Vector2(width, 5)), Color("101b1b"))
			var health: float = clampf(e.hp / e.max_hp, 0, 1)
			var health_color := Color("00e838") if health > 0.66 else Color("e8d830") if health > 0.33 else Color("f02820")
			draw_rect(Rect2(pos + Vector2(-width / 2, -height), Vector2(width * health, 5)), health_color)
			for segment in range(1, 8):
				var x: float = pos.x - width / 2 + width * segment / 8
				draw_line(Vector2(x, pos.y - height), Vector2(x, pos.y - height + 5), Color("061009"), 1)
	draw_projectiles()
	if app.placing_units:
		var pos := world_at(pointer)
		var color := Color("75b9e7") if sim.command_owner == 0 else Color("ed8973")
		var columns := ceili(sqrt(app.spawn_count))
		for i in range(app.spawn_count):
			var p: Vector2 = pos + Vector2(i % columns - (columns - 1) * 0.5, floori(float(i) / columns) - floorf(float(app.spawn_count - 1) / columns) * 0.5) * 35
			draw_arc(p, 12, 0, TAU, 16, Color(color, 0.6), 1)
	if marker_time > 0:
		draw_arc(marker, 14 + (0.7 - marker_time) * 18, 0, TAU, 24, Color(0.85, 0.85, 0.55, marker_time), 2)
	draw_set_transform(Vector2.ZERO)
	if dragging:
		var rect := Rect2(drag_start, Vector2.ZERO).expand(pointer).abs()
		draw_rect(rect, Color(0, 1, 0.2, 0.025))
		draw_rect(rect, Color("00ff38"), false, 1)
	if art.size() < 5:
		draw_string(ThemeDB.fallback_font, Vector2(24, 50), app.t("missing_assets"), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)

func draw_unit(e: Dictionary) -> void:
	var pos: Vector2 = e.pos
	var air: bool = e.get("air", false)
	var color := Color("75b9e7") if e.owner == 0 else Color("ed8973")
	var radius := 20.0 if air else 15.0
	draw_circle(pos + Vector2(0, 4), radius, Color(0, 0, 0, 0.22))
	draw_arc(pos, radius, 0, TAU, 24, Color(color, 0.55), 1.5)
	if e.id in selected:
		selection_ellipse(pos, radius + 5, Color("00ff38") if e.owner == app.sim.command_owner else Color("ff3333"))
	var action := "move" if e.moving else "idle"
	var progress: float = fmod(app.sim.clock * 1.7 + e.id * 0.11, 1) if e.moving or air else 0.0
	var attack: float = e.get("attack_left", e.flash)
	if attack > 0:
		action = "attack"
		progress = 1 - attack / (0.65 if e.has("attack_left") else 0.22)
	var region: Rect2 = frames.region(e.kind, e.face, action, progress)
	if frames.timings.has(e.kind):
		var elapsed: float = e.attack_seconds - attack if action == "attack" else app.sim.clock + e.id * 0.11
		region = frames.region_at(e.kind, e.face, action, elapsed)
	var scale_factor: float = e.scale
	var tint := Color.WHITE
	if e.flash > 0: tint = Color(1.4, 0.8, 0.7)
	var elevation := -22.0 + sin(app.sim.clock * 4 + e.id) * 2 if air else 9.0
	sprite(frames.texture_for(e.kind), region, pos + Vector2(0, elevation), scale_factor, tint)

func effect_sprite(texture: String, rect: Rect2, pos: Vector2, scale_factor: float) -> void:
	if not art.has(texture) or rect.size == Vector2.ZERO: return
	var extent := rect.size * scale_factor
	draw_texture_rect_region(art[texture], Rect2(pos - extent * 0.5, extent), rect)

func draw_projectiles() -> void:
	for shot in app.sim.projectiles:
		var pos: Vector2 = shot.pos + Vector2(0, -16)
		if shot.kind in ["bullet", "needle"]:
			draw_line(pos - shot.face * 9, pos + shot.face * 3, Color("b7cb73") if shot.kind == "needle" else Color("f3d991"), 1.5)
			continue
		var region: Rect2 = frames.projectile_region(shot.kind, shot.face, shot.age)
		if frames.native_effects.has(shot.kind):
			var visual: Dictionary = frames.native_effects[shot.kind]
			if visual.get("ground", false): pos = shot.pos
			effect_sprite(visual.texture, region, pos, visual.scale)
		else:
			if shot.kind in ["arrow", "axe"]:
				var length: float = maxf(1, shot.origin.distance_to(shot.goal))
				pos.y -= sin(clampf(shot.origin.distance_to(shot.pos) / length, 0, 1) * PI) * 20
			effect_sprite("projectiles", region, pos, 0.35 if shot.kind in ["fire", "frost"] else 1.0)
	for effect in app.sim.impacts:
		if frames.native_effects.has(effect.kind):
			var visual: Dictionary = frames.native_effects[effect.kind]
			var region: Rect2 = frames.projectile_region(effect.kind, effect.face, effect.age, true)
			if region.size != Vector2.ZERO: effect_sprite(visual.texture, region, effect.pos + Vector2(0, -12), visual.scale)
			else: draw_impact(effect.pos, effect.age)
		elif effect.kind in ["fire", "frost"]:
			effect_sprite("projectiles", frames.projectile_region(effect.kind, Vector2.RIGHT, effect.age, true), effect.pos + Vector2(0, -12), 0.7)
		else: draw_impact(effect.pos, effect.age)

func draw_impact(pos: Vector2, age: float) -> void:
	if age < 0.2:
		for i in range(5):
			var direction := Vector2.RIGHT.rotated(i * TAU / 5)
			draw_line(pos + Vector2(0, -12) + direction * age * 20, pos + Vector2(0, -12) + direction * (3 + age * 40), Color(1, 0.8, 0.35, 1 - age * 5), 1.5)
