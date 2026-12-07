extends PanelContainer

const TacticalTheme = preload("res://scripts/tactical_theme.gd")
const QUANTITIES := [1, 5, 10, 25, 50, 100]
const GAMES := ["", "warcraft2", "starcraft", "red_alert"]

signal kind_chosen(kind: String)
signal team_chosen(team: int)
signal quantity_chosen(count: int)
signal placement_toggled()
signal zone_requested()

var team_picker: OptionButton
var count_picker: OptionButton
var game_picker: OptionButton
var search: LineEdit
var roster: Dictionary = {}
var roster_info: Label
var spawn_action: Button
var _catalog: Dictionary
var _translate: Callable
var _search_names: Dictionary
var _names: Dictionary = {}
var _title: Label
var _quantity: Label
var _empty: Label
var _zone: Button
var _kind := ""
var _placing := false

func configure(catalog: Dictionary, icons: Dictionary, translate: Callable, search_names: Dictionary) -> void:
	_catalog = catalog
	_translate = translate
	_search_names = search_names
	theme = TacticalTheme.build()
	var box := VBoxContainer.new()
	add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 16)
	box.add_child(_title)
	game_picker = OptionButton.new()
	for key in ["all_games", "Warcraft II", "StarCraft", "Red Alert"]:
		game_picker.add_item(key)
	game_picker.custom_minimum_size.y = 32
	game_picker.item_selected.connect(func(_index): filter_roster())
	box.add_child(game_picker)
	search = LineEdit.new()
	search.custom_minimum_size.y = 32
	search.text_changed.connect(func(_text): filter_roster())
	box.add_child(search)
	var scroll := ScrollContainer.new()
	scroll.name = "RosterScroll"
	scroll.custom_minimum_size.y = 80
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	_empty = Label.new()
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.add_theme_color_override("font_color", TacticalTheme.MUTED)
	rows.add_child(_empty)
	for kind in catalog:
		var item := Button.new()
		item.custom_minimum_size.y = 48
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.toggle_mode = true
		item.focus_mode = Control.FOCUS_NONE
		item.pressed.connect(func():
			_kind = kind
			_update_selection()
			kind_chosen.emit(kind))
		rows.add_child(item)
		var content := HBoxContainer.new()
		content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		content.offset_left = 8
		content.offset_right = -8
		content.offset_top = 4
		content.offset_bottom = -4
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(content)
		var icon := TextureRect.new()
		icon.texture = icons.get(kind)
		icon.custom_minimum_size = Vector2(40, 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(icon)
		var name_label := Label.new()
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.max_lines_visible = 2
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(name_label)
		_names[kind] = name_label
		roster[kind] = item
	roster_info = Label.new()
	roster_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	roster_info.add_theme_font_size_override("font_size", 12)
	box.add_child(roster_info)
	var choices := HBoxContainer.new()
	box.add_child(choices)
	team_picker = OptionButton.new()
	team_picker.add_item("")
	team_picker.add_item("")
	team_picker.custom_minimum_size = Vector2(108, 32)
	team_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	team_picker.focus_mode = Control.FOCUS_NONE
	team_picker.item_selected.connect(func(index): team_chosen.emit(index))
	choices.add_child(team_picker)
	_quantity = Label.new()
	_quantity.add_theme_font_size_override("font_size", 12)
	choices.add_child(_quantity)
	count_picker = OptionButton.new()
	for count in QUANTITIES: count_picker.add_item(str(count))
	count_picker.selected = 2
	count_picker.custom_minimum_size.y = 32
	count_picker.focus_mode = Control.FOCUS_NONE
	count_picker.item_selected.connect(func(index): quantity_chosen.emit(QUANTITIES[index]))
	choices.add_child(count_picker)
	spawn_action = Button.new()
	spawn_action.custom_minimum_size.y = 32
	spawn_action.focus_mode = Control.FOCUS_NONE
	spawn_action.add_theme_color_override("font_color", TacticalTheme.CYAN)
	spawn_action.pressed.connect(func(): placement_toggled.emit())
	box.add_child(spawn_action)
	_zone = Button.new()
	_zone.custom_minimum_size.y = 32
	_zone.focus_mode = Control.FOCUS_NONE
	_zone.pressed.connect(func(): zone_requested.emit())
	box.add_child(_zone)
	refresh_language(translate)

func refresh_language(translate: Callable) -> void:
	_translate = translate
	_title.text = _translate.call("roster_title")
	game_picker.set_item_text(0, _translate.call("all_games"))
	search.placeholder_text = _translate.call("search_units")
	_empty.text = _translate.call("no_results")
	team_picker.set_item_text(0, _translate.call("blue_short"))
	team_picker.set_item_text(1, _translate.call("red_short"))
	_quantity.text = _translate.call("quantity")
	_zone.text = _translate.call("add_team")
	spawn_action.text = _translate.call("cancel_placement" if _placing else "place_units")
	for kind in roster:
		_names[kind].text = _translate.call(kind)
		roster[kind].tooltip_text = _translate.call(kind)
	filter_roster()

func filter_roster() -> void:
	var query := search.text.strip_edges().to_lower()
	var visible_count := 0
	for kind in roster:
		var names := str(_search_names.get(kind, "")).to_lower()
		var matches_game: bool = game_picker.selected == 0 or _catalog[kind].get("game", "warcraft2") == GAMES[game_picker.selected]
		var matches_name: bool = query.is_empty() or str(kind).to_lower().contains(query) or names.contains(query) or str(_translate.call(kind)).to_lower().contains(query)
		roster[kind].visible = matches_game and matches_name
		if roster[kind].visible: visible_count += 1
	_empty.visible = visible_count == 0
	_update_selection()

func refresh(kind: String, team: int, placing: bool, info: String) -> void:
	_kind = kind
	_placing = placing
	team_picker.select(team)
	team_picker.add_theme_color_override("font_color", TacticalTheme.BLUE if team == 0 else TacticalTheme.RED)
	roster_info.text = info
	spawn_action.text = _translate.call("cancel_placement" if placing else "place_units")
	_update_selection()

func _update_selection() -> void:
	for kind in roster:
		roster[kind].set_pressed_no_signal(kind == _kind)
		_names[kind].add_theme_color_override("font_color", TacticalTheme.CYAN if kind == _kind else TacticalTheme.TEXT)
