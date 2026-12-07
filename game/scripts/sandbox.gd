extends "res://scripts/main.gd"
const Arena = preload("res://scripts/arena_simulation.gd")
var spawn_kind := "footman"
var spawn_count := 10
var placing_units := false
var team_picker: OptionButton
var count_picker: OptionButton
var roster: Dictionary = {}
var roster_info: Label
var speed_picker: OptionButton
var playback_speed := 1.0
var saved_setup: Dictionary = {}
var spawn_action: Button
var game_picker: OptionButton
var search: LineEdit
var radar_panel: PanelContainer
var command_panel: PanelContainer
var selection_grid: GridContainer
var selection_slots: Array = []

func _ready() -> void:
	sim = Arena.new()
	paused = true
	super._ready()
	field.camera = Vector2(1056, 720)
	field.zoom = 0.7
	load_preset()

func make_ui() -> void:
	# Terran-inspired steel console, CRT greens and a bottom command deck.
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var bg := Color("20252a") if state == "normal" else Color("323e35")
		theme.set_stylebox(state, "Button", style(bg, Color("62685d") if state == "normal" else Color("62d878"), 0))
	theme.set_stylebox("panel", "PanelContainer", style(Color("15191d"), Color("646960"), 0))
	theme.set_color("font_color", "Label", Color("a6c4a6"))
	theme.set_color("font_color", "Button", Color("aee5a5"))
	theme.set_stylebox("normal", "LineEdit", style(Color("07100d"), Color("566354"), 0))
	theme.set_color("font_color", "LineEdit", Color("79ee90"))
	var chrome = preload("res://scripts/terran_console.gd").new()
	chrome.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(chrome)
	move_child(chrome, 0)
	var top := PanelContainer.new()
	top.name = "Top"
	add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	top.add_child(row)
	label(row, "command_center", 18, Color("83ec91"))
	stats = Label.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_theme_font_size_override("font_size", 13)
	row.add_child(stats)
	pause_button = button(row, "resume", toggle_pause)
	speed_picker = OptionButton.new()
	for text in ["0.5×", "1×", "2×"]: speed_picker.add_item(text)
	speed_picker.selected = 1
	speed_picker.focus_mode = Control.FOCUS_NONE
	speed_picker.item_selected.connect(func(index): playback_speed = [0.5, 1.0, 2.0][index])
	row.add_child(speed_picker)
	language = OptionButton.new()
	language.add_item("English")
	language.add_item("Русский")
	language.focus_mode = Control.FOCUS_NONE
	language.item_selected.connect(func(index): locale.set_language("en" if index == 0 else "ru"); refresh_language())
	row.add_child(language)
	sidebar = PanelContainer.new()
	add_child(sidebar)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	var sidebar_scroll := ScrollContainer.new()
	sidebar_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sidebar.add_child(sidebar_scroll)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar_scroll.add_child(box)
	label(box, "roster_title", 16, Color("83ec91"))
	team_picker = OptionButton.new()
	team_picker.add_item(t("blue_team"))
	team_picker.add_item(t("red_team"))
	team_picker.focus_mode = Control.FOCUS_NONE
	team_picker.item_selected.connect(set_team)
	box.add_child(team_picker)
	game_picker = OptionButton.new()
	for key in ["all_games", "Warcraft II", "StarCraft", "Red Alert"]: game_picker.add_item(t(key))
	game_picker.item_selected.connect(func(_index): filter_roster())
	box.add_child(game_picker)
	search = LineEdit.new()
	search.placeholder_text = t("search_units")
	search.text_changed.connect(func(_text): filter_roster())
	box.add_child(search)
	var roster_scroll := ScrollContainer.new()
	roster_scroll.custom_minimum_size.y = 100
	roster_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(roster_scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_scroll.add_child(grid)
	for kind in sim.catalog:
		var item := button(grid, kind, func(): select_kind(kind))
		item.add_theme_font_size_override("font_size", 11)
		item.custom_minimum_size = Vector2(126, 54)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.clip_text = true
		item.tooltip_text = t(kind)
		var icon := AtlasTexture.new()
		icon.atlas = field.art[kind]
		icon.region = field.frames.icon_region(kind)
		item.icon = icon
		item.add_theme_constant_override("icon_max_width", 34)
		roster[kind] = item
	roster_info = Label.new()
	roster_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	roster_info.add_theme_font_size_override("font_size", 11)
	box.add_child(roster_info)
	var quantities := HBoxContainer.new()
	box.add_child(quantities)
	label(quantities, "quantity", 12)
	count_picker = OptionButton.new()
	for n in [1, 5, 10, 25, 50, 100]: count_picker.add_item(str(n))
	count_picker.selected = 2
	count_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_picker.focus_mode = Control.FOCUS_NONE
	count_picker.item_selected.connect(func(index): spawn_count = [1, 5, 10, 25, 50, 100][index])
	quantities.add_child(count_picker)
	spawn_action = button(box, "place_units", func(): placing_units = not placing_units; field.attack_mode = false)
	button(box, "add_team", add_to_zone)

	radar_panel = PanelContainer.new()
	add_child(radar_panel)
	var radar_box := VBoxContainer.new()
	radar_panel.add_child(radar_box)
	label(radar_box, "tactical_map", 12, Color("83ec91"))
	var radar := Minimap.new()
	radar.app = self
	radar_box.add_child(radar)
	radar.custom_minimum_size = Vector2(200, 150)
	radar.size_flags_vertical = Control.SIZE_EXPAND_FILL

	footer = PanelContainer.new()
	add_child(footer)
	var center := VBoxContainer.new()
	footer.add_child(center)
	var heading := HBoxContainer.new()
	center.add_child(heading)
	selected_title = Label.new()
	selected_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(selected_title)
	label(heading, "unit_display", 11, Color("648b6a"))
	selection_grid = GridContainer.new()
	selection_grid.columns = 6
	selection_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(selection_grid)
	for i in range(12):
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(64, 49)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.focus_mode = Control.FOCUS_NONE
		slot.expand_icon = true
		slot.add_theme_constant_override("icon_max_width", 42)
		slot.pressed.connect(func(): select_slot(i))
		selection_grid.add_child(slot)
		selection_slots.append(slot)
	selected_info = Label.new()
	selected_info.add_theme_font_size_override("font_size", 12)
	selected_info.clip_text = true
	center.add_child(selected_info)
	toast = Label.new()
	toast.add_theme_font_size_override("font_size", 12)
	toast.add_theme_color_override("font_color", Color("e1cf83"))
	toast.clip_text = true
	center.add_child(toast)

	command_panel = PanelContainer.new()
	add_child(command_panel)
	var command_box := VBoxContainer.new()
	command_panel.add_child(command_box)
	label(command_box, "orders", 12, Color("83ec91"))
	var commands := GridContainer.new()
	commands.columns = 3
	commands.size_flags_vertical = Control.SIZE_EXPAND_FILL
	command_box.add_child(commands)
	for entry in [["engage", begin_battle], ["attack_move", func(): placing_units = false; field.attack_mode = true], ["stop", func(): sim.stop_order(field.selected)], ["select_team", select_army], ["remove_selected", func(): sim.remove_units(field.selected); field.selected.clear()], ["arena_restore", restore_setup], ["arena_preset", load_preset], ["arena_clear", clear_arena], ["help_button", show_help]]:
		var item := button(commands, entry[0], entry[1])
		item.custom_minimum_size = Vector2(86, 48)
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.size_flags_vertical = Control.SIZE_EXPAND_FILL
		item.add_theme_font_size_override("font_size", 11)
		item.clip_text = true
		item.tooltip_text = t(entry[0])

func layout_ui() -> void:
	if field == null or footer == null: return
	$Top.position = Vector2(8, 6)
	$Top.size = Vector2(size.x - 16, 52)
	field.position = Vector2(8, 66)
	field.size = Vector2(size.x - 330, size.y - 302)
	sidebar.position = Vector2(size.x - 314, 66)
	sidebar.size = Vector2(306, size.y - 302)
	radar_panel.position = Vector2(8, size.y - 226)
	radar_panel.size = Vector2(246, 218)
	footer.position = Vector2(262, size.y - 226)
	footer.size = Vector2(size.x - 592, 218)
	command_panel.position = Vector2(size.x - 322, size.y - 226)
	command_panel.size = Vector2(314, 218)

func select_slot(index: int) -> void:
	if index >= field.selected.size(): return
	var id: int = field.selected[index]
	if Input.is_key_pressed(KEY_SHIFT): field.selected.erase(id)
	else: field.selected = [id]

func update_selection_slots() -> void:
	for i in range(selection_slots.size()):
		var slot: Button = selection_slots[i]
		slot.disabled = i >= field.selected.size()
		slot.icon = null
		slot.tooltip_text = ""
		if slot.disabled: continue
		var id: int = field.selected[i]
		if not sim.entities.has(id): continue
		var unit: Dictionary = sim.entities[id]
		var icon := AtlasTexture.new()
		icon.atlas = field.art[unit.kind]
		icon.region = field.frames.icon_region(unit.kind)
		slot.icon = icon
		slot.tooltip_text = "%s · %d/%d" % [t(unit.kind), unit.hp, unit.max_hp]
		slot.modulate = Color("79ef86") if unit.hp / unit.max_hp > 0.66 else Color("e3c653") if unit.hp / unit.max_hp > 0.33 else Color("e56352")

func filter_roster() -> void:
	var games := ["", "warcraft2", "starcraft", "red_alert"]
	for kind in roster:
		roster[kind].visible = (game_picker.selected == 0 or sim.catalog[kind].get("game", "warcraft2") == games[game_picker.selected]) and (search.text.is_empty() or t(kind).to_lower().contains(search.text.to_lower()) or kind.contains(search.text.to_lower()))

func refresh_language() -> void:
	super.refresh_language()
	for pair in text_widgets:
		if pair[0] is Button: pair[0].tooltip_text = t(pair[1])
	if team_picker != null:
		team_picker.set_item_text(0, t("blue_team"))
		team_picker.set_item_text(1, t("red_team"))
	for kind in roster: roster[kind].tooltip_text = t(kind)
	if search != null:
		search.placeholder_text = t("search_units")
		game_picker.set_item_text(0, t("all_games"))
		filter_roster()

func update_ui() -> void:
	if field == null or stats == null: return
	stats.text = "%s %d   /   %s %d\n%s %d  ·  %s %d" % [t("blue_short"), sim.team_count(0), t("red_short"), sim.team_count(1), t("shots"), sim.shots_fired, t("hits"), sim.impacts_count]
	pause_button.text = t("resume" if paused else "pause")
	var definition: Dictionary = sim.catalog[spawn_kind]
	roster_info.text = "%s · %s\n%s %d  ·  %s %d  ·  %s %d\n%s %.2fs  ·  %s %d" % [t(spawn_kind), t("flying" if definition.air else "ground"), t("hp"), definition.hp, t("damage"), definition.damage, t("range"), definition.reach, t("attack_rate"), definition.interval, t("armor"), definition.armor]
	for kind in roster:
		roster[kind].modulate = Color("f6d798") if spawn_kind == kind else Color.WHITE
	spawn_action.text = t("cancel_placement" if placing_units else "place_units")
	selected_title.text = "%s: %d" % [t("selected"), field.selected.size()]
	selected_info.text = t("control_team") + ": " + t("blue_team" if sim.command_owner == 0 else "red_team")
	if field.selected.size() == 1 and sim.entities.has(field.selected[0]):
		var unit: Dictionary = sim.entities[field.selected[0]]
		selected_info.text += "\n%s · %d/%d %s · %s" % [t(unit.kind), maxi(0, int(unit.hp)), int(unit.max_hp), t("hp"), t(unit.order)]
	if placing_units: toast.text = t("arena_place_hint")
	elif field.attack_mode: toast.text = t("attack_hint")
	elif toast_timer <= 0:
		toast.text = t("arena_setup" if paused else "arena_running")
		if not paused and sim.entities.size() > 0 and (sim.team_count(0) == 0 or sim.team_count(1) == 0):
			toast.text = t("blue_wins" if sim.team_count(0) else "red_wins")
	update_selection_slots()
	layout_ui()

func _process(dt: float) -> void:
	super._process(dt * playback_speed)

func select_kind(kind: String) -> void:
	spawn_kind = kind
	placing_units = true
	field.attack_mode = false

func set_team(team: int) -> void:
	sim.command_owner = team
	team_picker.selected = team
	field.selected.clear()

func place_at(pos: Vector2) -> void:
	if not Rect2(Vector2.ZERO, Vector2(sim.MAP * sim.CELL)).has_point(pos): return
	var group: Array = sim.add_group(spawn_kind, sim.command_owner, spawn_count, pos)
	field.selected = group
	notify("arena_added" if group.size() == spawn_count else "arena_capacity")

func add_to_zone() -> void:
	var team: int = sim.command_owner
	var existing: int = sim.team_count(team)
	var pos := Vector2(560 if team == 0 else 1536, 450 + (existing / 20 % 4) * 170)
	place_at(pos)
	placing_units = false

func select_army() -> void:
	field.selected.clear()
	for e in sim.entities.values():
		if e.owner == sim.command_owner: field.selected.append(e.id)

func begin_battle() -> void:
	if sim.team_count(0) == 0 or sim.team_count(1) == 0:
		notify("arena_need_teams")
		return
	saved_setup = {"entities": sim.entities.duplicate(true), "next_id": sim.next_id}
	placing_units = false
	paused = false
	sim.engage_armies()

func restore_setup() -> void:
	if saved_setup.is_empty():
		notify("arena_no_setup")
		return
	sim.reset_arena()
	sim.entities = saved_setup.entities.duplicate(true)
	sim.next_id = saved_setup.next_id
	for e in sim.entities.values():
		e.hp = e.max_hp
		e.target = -1
		e.pending_target = -1
		e.order = "idle"
		e.cooldown = 0.0
		e.attack_left = 0.0
		e.windup = 0.0
	field.selected.clear()
	placing_units = false
	paused = true
	accumulator = 0

func clear_arena() -> void:
	sim.reset_arena()
	field.selected.clear()
	placing_units = false
	paused = true
	accumulator = 0

func load_preset() -> void:
	clear_arena()
	for team in [0, 1]:
		var x := 650.0 if team == 0 else 1460.0
		sim.add_group("footman" if team == 0 else "grunt", team, 10, Vector2(x, 730))
		sim.add_group("archer" if team == 0 else "axethrower", team, 6, Vector2(x - 120 if team == 0 else x + 120, 700))
		sim.add_group("gryphon" if team == 0 else "dragon", team, 2, Vector2(x, 500))
	saved_setup = {"entities": sim.entities.duplicate(true), "next_id": sim.next_id}

func restart_game() -> void:
	load_preset()

func show_help() -> void:
	var box := modal_box("arena_title", "arena_help")
	button(box, "close", close_modal)

func save_game() -> void:
	# Mission saves are intentionally separate from the disposable arena.
	notify("arena_session_only")

func load_game() -> void:
	restore_setup()

func _unhandled_key_input(event: InputEvent) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit: return
	if event is InputEventKey and event.pressed and not event.echo and not modal_open:
		match event.physical_keycode:
			KEY_ESCAPE: placing_units = false
			KEY_1: set_team(0); return
			KEY_2: set_team(1); return
			KEY_DELETE: sim.remove_units(field.selected); field.selected.clear(); return
			KEY_HOME: field.camera = Vector2(1056, 720); return
			KEY_B, KEY_F: return
			KEY_A: placing_units = false
	super._unhandled_key_input(event)
