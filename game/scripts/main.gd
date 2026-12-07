extends Control
const Locale = preload("res://scripts/locale.gd")
const Battlefield = preload("res://scripts/battlefield.gd")
const Minimap = preload("res://scripts/minimap.gd")
var sim
var locale = Locale.new()
var field: Control
var paused := false
var modal_open := false
var accumulator := 0.0
var ui_clock := 0.0
var toast_timer := 0.0
var modal: Control
var labels: Dictionary = {}
var buttons: Dictionary = {}
var text_widgets: Array = []
var selected_title: Label
var selected_info: Label
var toast: Label
var stats: Label
var status: Label
var pause_button: Button
var language: OptionButton
var sidebar: PanelContainer
var footer: PanelContainer
const GOLD := Color("e2c588")
const INK := Color("101d22")
const TEXT := Color("dce0ce")

func t(key: String) -> String:
	return locale.text(key)

func style(bg: Color, border := Color("34463f"), radius := 4) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box

func _ready() -> void:
	var theme := Theme.new()
	theme.default_font_size = 15
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_stylebox("normal", "Button", style(Color("20312e")))
	theme.set_stylebox("hover", "Button", style(Color("34463b"), GOLD))
	theme.set_stylebox("pressed", "Button", style(Color("4a533b"), GOLD))
	theme.set_stylebox("disabled", "Button", style(Color("172420"), Color("27342e")))
	theme.set_color("font_disabled_color", "Button", Color("64756c"))
	theme.set_stylebox("focus", "Button", style(Color(0, 0, 0, 0), GOLD))
	theme.set_stylebox("panel", "PanelContainer", style(INK))
	self.theme = theme
	field = Battlefield.new()
	field.app = self
	add_child(field)
	make_ui()
	resized.connect(layout_ui)
	layout_ui()
	refresh_language()
	if "--screenshot" in OS.get_cmdline_user_args(): capture_demo()

func label(parent: Node, key: String, font_size := 15, color := TEXT) -> Label:
	var item := Label.new()
	item.text = t(key)
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", color)
	parent.add_child(item)
	text_widgets.append([item, key])
	return item

func button(parent: Node, key: String, callback: Callable) -> Button:
	var item := Button.new()
	item.text = t(key)
	item.custom_minimum_size.y = 36
	item.pressed.connect(callback)
	item.focus_mode = Control.FOCUS_NONE
	parent.add_child(item)
	text_widgets.append([item, key])
	return item

func wrapped(parent: Node, key: String, font_size := 14) -> Label:
	var item := label(parent, key, font_size)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return item

func gap(parent: Node, height := 8) -> void:
	var item := Control.new()
	item.custom_minimum_size.y = height
	parent.add_child(item)

func refresh_language() -> void:
	for pair in text_widgets:
		if is_instance_valid(pair[0]): pair[0].text = t(pair[1])
	language.selected = 0 if locale.code == "en" else 1
	update_ui()

func _process(dt: float) -> void:
	if not paused and not modal_open:
		accumulator += minf(dt, 0.2)
		while accumulator >= sim.STEP:
			sim.tick()
			accumulator -= sim.STEP
	toast_timer = maxf(0, toast_timer - dt)
	ui_clock += dt
	if ui_clock > 0.15:
		ui_clock = 0
		update_ui()

func notify(key: String) -> void:
	toast.text = t(key)
	toast_timer = 4.0

func toggle_pause() -> void:
	if not modal_open and sim.state == "playing": paused = not paused

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.physical_keycode == KEY_ESCAPE:
		if modal_open: close_modal()
		else:
			field.attack_mode = false
		return
	if modal_open: return
	match event.physical_keycode:
		KEY_SPACE: toggle_pause()
		KEY_TAB: select_army()
		KEY_A: field.attack_mode = true
		KEY_S: sim.stop_order(field.selected)
		KEY_F5: save_game()
		KEY_F9: load_game()
		KEY_F1, KEY_SLASH: show_help()

func modal_box(title: String, body: String) -> VBoxContainer:
	close_modal()
	modal_open = true
	modal = ColorRect.new()
	modal.color = Color(0.02, 0.04, 0.04, 0.84)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(modal)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 620
	panel.add_theme_stylebox_override("panel", style(Color("152722"), GOLD, 8))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	label(box, title, 28, GOLD)
	wrapped(box, body, 16)
	return box

func close_modal() -> void:
	if is_instance_valid(modal):
		modal.queue_free()
		modal = null
	modal_open = false

func capture_demo() -> void:
	var args := OS.get_cmdline_user_args()
	var language_index := args.find("--language")
	if language_index >= 0 and language_index + 1 < args.size():
		locale.set_language(args[language_index + 1])
		refresh_language()
	var size_index := args.find("--review-size")
	if size_index >= 0 and size_index + 1 < args.size():
		var dimensions := args[size_index + 1].split("x")
		if dimensions.size() == 2:
			get_window().size = Vector2i(int(dimensions[0]), int(dimensions[1]))
	# Scene setup finishes after the parent _ready call returns.
	await get_tree().create_timer(0.8).timeout
	select_army()
	update_ui()
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var i := args.find("--screenshot")
	var output := args[i + 1] if i + 1 < args.size() else "/tmp/rts-sandbox.png"
	image.save_png(output)
	print("SCREENSHOT: " + output)
	get_tree().quit()

func make_ui() -> void:
	pass

func layout_ui() -> void:
	pass

func update_ui() -> void:
	pass

func select_army() -> void:
	pass

func save_game() -> void:
	pass

func load_game() -> void:
	pass

func show_help() -> void:
	pass
