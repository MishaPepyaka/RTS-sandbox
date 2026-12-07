extends RefCounted

const TacticalTheme = preload("res://scripts/tactical_theme.gd")
const SPEEDS := [0.5, 1.0, 2.0]
const SECONDARY := ["select_team", "remove_selected", "arena_restore", "arena_clear", "arena_preset", "help_button"]

signal action_requested(key: String)
signal speed_chosen(value: float)
signal language_chosen(code: String)
signal slot_chosen(index: int)

var top: PanelContainer
var footer: PanelContainer
var command_panel: PanelContainer
var stats: Label
var pause_button: Button
var speed_picker: OptionButton
var language: OptionButton
var selected_title: Label
var selected_info: Label
var toast: Label
var selection_grid: GridContainer
var selection_slots: Array = []
var _translate: Callable
var _labels: Dictionary = {}
var _buttons: Dictionary = {}
var _paused := true

func configure(translate: Callable) -> void:
	_translate = translate
	top = _panel("Top")
	footer = _panel("Selection")
	command_panel = _panel("Commands")
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(row)
	var title := _label(row, "arena_title", 16)
	title.add_theme_color_override("font_color", TacticalTheme.CYAN)
	stats = Label.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.clip_text = true
	row.add_child(stats)
	var fight := _action(row, "engage", "engage")
	fight.custom_minimum_size.x = 84
	fight.add_theme_stylebox_override("normal", TacticalTheme.box(Color("49391d"), TacticalTheme.AMBER))
	fight.add_theme_color_override("font_color", TacticalTheme.AMBER)
	pause_button = _action(row, "pause", "pause")
	speed_picker = OptionButton.new()
	for value in ["0.5×", "1×", "2×"]:
		speed_picker.add_item(value)
	speed_picker.selected = 1
	speed_picker.custom_minimum_size = Vector2(64, 32)
	speed_picker.focus_mode = Control.FOCUS_NONE
	speed_picker.item_selected.connect(func(index): speed_chosen.emit(SPEEDS[index]))
	row.add_child(speed_picker)
	language = OptionButton.new()
	language.add_item("English")
	language.add_item("Русский")
	language.custom_minimum_size.y = 32
	language.focus_mode = Control.FOCUS_NONE
	language.item_selected.connect(func(index): language_chosen.emit("en" if index == 0 else "ru"))
	row.add_child(language)

	var selection := VBoxContainer.new()
	selection.add_theme_constant_override("separation", 0)
	footer.add_child(selection)
	selected_title = Label.new()
	selected_title.clip_text = true
	selected_title.add_theme_font_size_override("font_size", 16)
	selection.add_child(selected_title)
	selection_grid = GridContainer.new()
	selection_grid.columns = 6
	selection_grid.add_theme_constant_override("h_separation", 6)
	selection_grid.add_theme_constant_override("v_separation", 2)
	selection.add_child(selection_grid)
	for i in range(12):
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(40, 40)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.focus_mode = Control.FOCUS_NONE
		slot.expand_icon = true
		slot.add_theme_constant_override("icon_max_width", 30)
		slot.disabled = true
		slot.pressed.connect(func(): slot_chosen.emit(i))
		selection_grid.add_child(slot)
		selection_slots.append(slot)
	selected_info = Label.new()
	selected_info.clip_text = true
	selected_info.add_theme_font_size_override("font_size", 12)
	selection.add_child(selected_info)
	toast = Label.new()
	toast.clip_text = true
	toast.add_theme_font_size_override("font_size", 12)
	toast.add_theme_color_override("font_color", TacticalTheme.MUTED)
	selection.add_child(toast)

	var commands := VBoxContainer.new()
	command_panel.add_child(commands)
	_label(commands, "orders", 13)
	var primary := HBoxContainer.new()
	commands.add_child(primary)
	for entry in [["move_order", "move_order"], ["attack_move", "attack_order"], ["stop", "stop_order"]]:
		var item := _action(primary, entry[0], entry[1])
		item.custom_minimum_size = Vector2(0, 40)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.clip_text = true
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	commands.add_child(spacer)
	var secondary := HBoxContainer.new()
	commands.add_child(secondary)
	var symbols := ["◎", "−", "↶", "×", "▦", "?"]
	for i in range(SECONDARY.size()):
		var item := _action(secondary, SECONDARY[i], "")
		item.text = symbols[i]
		item.custom_minimum_size = Vector2(0, 32)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refresh_language(translate)

func _panel(panel_name: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = panel_name
	panel.theme = TacticalTheme.build()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	return panel

func _label(parent: Node, key: String, font_size: int) -> Label:
	var result := Label.new()
	result.add_theme_font_size_override("font_size", font_size)
	parent.add_child(result)
	_labels[key] = result
	return result

func _action(parent: Node, key: String, label_key: String) -> Button:
	var result := Button.new()
	result.custom_minimum_size.y = 32
	result.focus_mode = Control.FOCUS_NONE
	result.pressed.connect(func(): action_requested.emit(key))
	parent.add_child(result)
	_buttons[key] = {"button": result, "label": label_key}
	return result

func refresh_language(translate: Callable) -> void:
	_translate = translate
	for key in _labels:
		_labels[key].text = _translate.call(key)
	for key in _buttons:
		var entry: Dictionary = _buttons[key]
		if not entry.label.is_empty():
			entry.button.text = _translate.call(entry.label)
		entry.button.tooltip_text = _translate.call(key)
	pause_button.text = _translate.call("resume" if _paused else "pause")
	pause_button.tooltip_text = pause_button.text
	selection_grid.tooltip_text = _translate.call("unit_display")

func refresh(state: Dictionary) -> void:
	stats.text = state.get("counts", "")
	stats.tooltip_text = stats.text
	_paused = state.get("paused", true)
	pause_button.text = _translate.call("resume" if _paused else "pause")
	pause_button.tooltip_text = pause_button.text
	var speed_index := SPEEDS.find(float(state.get("speed", 1.0)))
	speed_picker.selected = maxi(0, speed_index)
	language.selected = 1 if state.get("language", "en") == "ru" else 0
	selected_title.text = state.get("selected_title", "")
	selected_title.tooltip_text = selected_title.text
	var info: String = state.get("selected_info", "")
	selected_info.text = info.replace("\n", " · ")
	selected_info.tooltip_text = info
	toast.text = state.get("toast", "")
	toast.tooltip_text = toast.text
	var slots: Array = state.get("slots", [])
	for i in range(selection_slots.size()):
		var slot: Button = selection_slots[i]
		slot.disabled = i >= slots.size()
		slot.icon = null
		slot.tooltip_text = ""
		slot.modulate = Color.WHITE
		if slot.disabled:
			continue
		var data: Dictionary = slots[i]
		slot.icon = data.get("icon")
		slot.tooltip_text = data.get("tooltip", "")
		var color: Color = data.get("color", TacticalTheme.CYAN)
		slot.add_theme_stylebox_override("normal", TacticalTheme.box(Color("252d32"), color))
	for key in ["move_order", "attack_move", "stop", "remove_selected"]:
		_buttons[key].button.disabled = slots.is_empty()
