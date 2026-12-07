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
var catalog_ui
var hud
var radar: Control

func _ready() -> void:
	sim = Arena.new()
	paused = true
	get_window().content_scale_size = Vector2i.ZERO
	super._ready()
	field.camera = Vector2(1056, 720)
	field.zoom = 0.7
	load_preset()

func make_ui() -> void:
	theme = preload("res://scripts/tactical_theme.gd").build()
	catalog_ui = preload("res://scripts/tactical_catalog.gd").new()
	var icons := {}
	var search_names := {}
	for kind in sim.catalog:
		var icon := AtlasTexture.new()
		icon.atlas = field.art[kind]
		icon.region = field.frames.icon_region(kind)
		icons[kind] = icon
		search_names[kind] = [locale.catalogs.en.get(kind, kind), locale.catalogs.ru.get(kind, kind)]
	catalog_ui.configure(sim.catalog, icons, t, search_names)
	add_child(catalog_ui)
	sidebar = catalog_ui
	team_picker = catalog_ui.team_picker
	count_picker = catalog_ui.count_picker
	game_picker = catalog_ui.game_picker
	search = catalog_ui.search
	roster = catalog_ui.roster
	roster_info = catalog_ui.roster_info
	spawn_action = catalog_ui.spawn_action
	catalog_ui.kind_chosen.connect(select_kind)
	catalog_ui.team_chosen.connect(set_team)
	catalog_ui.quantity_chosen.connect(func(count): spawn_count = count)
	catalog_ui.placement_toggled.connect(func():
		placing_units = not placing_units
		field.attack_mode = false
		field.move_mode = false)
	catalog_ui.zone_requested.connect(add_to_zone)

	hud = preload("res://scripts/tactical_hud.gd").new()
	hud.configure(t)
	for panel in [hud.top, hud.footer, hud.command_panel]: add_child(panel)
	footer = hud.footer
	command_panel = hud.command_panel
	stats = hud.stats
	pause_button = hud.pause_button
	speed_picker = hud.speed_picker
	language = hud.language
	selected_title = hud.selected_title
	selected_info = hud.selected_info
	toast = hud.toast
	selection_grid = hud.selection_grid
	selection_slots = hud.selection_slots
	hud.action_requested.connect(dispatch_action)
	hud.speed_chosen.connect(func(value): playback_speed = value)
	hud.language_chosen.connect(func(code): locale.set_language(code); refresh_language())
	hud.slot_chosen.connect(select_slot)

	radar_panel = PanelContainer.new()
	add_child(radar_panel)
	var radar_box := VBoxContainer.new()
	radar_panel.add_child(radar_box)
	label(radar_box, "tactical_map", 13, preload("res://scripts/tactical_theme.gd").MUTED)
	radar = Minimap.new()
	radar.app = self
	radar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	radar_box.add_child(radar)

func dispatch_action(key: String) -> void:
	match key:
		"engage": begin_battle()
		"pause": toggle_pause()
		"move_order":
			placing_units = false
			field.attack_mode = false
			field.move_mode = true
		"attack_move":
			placing_units = false
			field.move_mode = false
			field.attack_mode = true
		"stop":
			field.move_mode = false
			field.attack_mode = false
			sim.stop_order(field.selected)
		"select_team": select_army()
		"remove_selected": sim.remove_units(field.selected); field.selected.clear()
		"arena_restore": restore_setup()
		"arena_preset": load_preset()
		"arena_clear": clear_arena()
		"help_button": show_help()
	update_ui()

func layout_ui() -> void:
	if field == null or footer == null: return
	$Top.position = Vector2(8, 8)
	$Top.size = Vector2(size.x - 16, 56)
	sidebar.position = Vector2(8, 72)
	sidebar.size = Vector2(300, size.y - 246)
	radar_panel.position = Vector2(8, size.y - 166)
	radar_panel.size = Vector2(300, 158)
	field.position = Vector2(316, 72)
	field.size = Vector2(size.x - 324, size.y - 244)
	footer.position = Vector2(316, size.y - 164)
	footer.size = Vector2(size.x - 640, 156)
	command_panel.position = Vector2(size.x - 316, size.y - 164)
	command_panel.size = Vector2(308, 156)

func select_slot(index: int) -> void:
	if index >= field.selected.size(): return
	var id: int = field.selected[index]
	if Input.is_key_pressed(KEY_SHIFT): field.selected.erase(id)
	else: field.selected = [id]

func selection_data() -> Array:
	var slots := []
	for id in field.selected.slice(0, 12):
		if not sim.entities.has(id): continue
		var unit: Dictionary = sim.entities[id]
		var icon := AtlasTexture.new()
		icon.atlas = field.art[unit.kind]
		icon.region = field.frames.icon_region(unit.kind)
		slots.append({"icon": icon,
			"tooltip": "%s · %d/%d" % [t(unit.kind), unit.hp, unit.max_hp],
			"color": preload("res://scripts/tactical_theme.gd").BLUE if unit.owner == 0 else preload("res://scripts/tactical_theme.gd").RED})
	return slots

func filter_roster() -> void:
	catalog_ui.filter_roster()

func refresh_language() -> void:
	if catalog_ui != null: catalog_ui.refresh_language(t)
	if hud != null: hud.refresh_language(t)
	super.refresh_language()

func update_ui() -> void:
	if field == null or stats == null: return
	stats.text = "%s %d   /   %s %d\n%s %d  ·  %s %d" % [t("blue_short"), sim.team_count(0), t("red_short"), sim.team_count(1), t("shots"), sim.shots_fired, t("hits"), sim.impacts_count]
	pause_button.text = t("resume" if paused else "pause")
	var definition: Dictionary = sim.catalog[spawn_kind]
	roster_info.text = "%s · %s\n%s %d  ·  %s %d  ·  %s %d\n%s %.2fs  ·  %s %d" % [t(spawn_kind), t("flying" if definition.air else "ground"), t("hp"), definition.hp, t("damage"), definition.damage, t("range"), definition.reach, t("attack_rate"), definition.interval, t("armor"), definition.armor]
	catalog_ui.refresh(spawn_kind, sim.command_owner, placing_units, roster_info.text)
	selected_title.text = "%s: %d" % [t("selected"), field.selected.size()]
	selected_info.text = t("control_team") + ": " + t("blue_team" if sim.command_owner == 0 else "red_team")
	if field.selected.size() == 1 and sim.entities.has(field.selected[0]):
		var unit: Dictionary = sim.entities[field.selected[0]]
		selected_info.text += "\n%s · %d/%d %s · %s" % [t(unit.kind), maxi(0, int(unit.hp)), int(unit.max_hp), t("hp"), t(unit.order)]
	if placing_units: toast.text = t("arena_place_hint")
	elif field.attack_mode: toast.text = t("attack_hint")
	elif field.move_mode: toast.text = t("move_hint")
	elif toast_timer <= 0:
		toast.text = t("arena_setup" if paused else "arena_running")
		if not paused and sim.entities.size() > 0 and (sim.team_count(0) == 0 or sim.team_count(1) == 0):
			toast.text = t("blue_wins" if sim.team_count(0) else "red_wins")
	hud.refresh({"counts": stats.text, "paused": paused, "speed": playback_speed,
		"language": locale.code, "selected_title": selected_title.text,
		"selected_info": selected_info.text, "toast": toast.text, "slots": selection_data()})
	layout_ui()

func _process(dt: float) -> void:
	super._process(dt * playback_speed)

func select_kind(kind: String) -> void:
	spawn_kind = kind
	placing_units = true
	field.attack_mode = false
	field.move_mode = false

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
	field.attack_mode = false
	field.move_mode = false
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
	field.attack_mode = false
	field.move_mode = false
	paused = true
	accumulator = 0

func clear_arena() -> void:
	sim.reset_arena()
	field.selected.clear()
	placing_units = false
	field.attack_mode = false
	field.move_mode = false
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
			KEY_ESCAPE: placing_units = false; field.move_mode = false
			KEY_1: set_team(0); return
			KEY_2: set_team(1); return
			KEY_DELETE: sim.remove_units(field.selected); field.selected.clear(); return
			KEY_HOME: field.camera = Vector2(1056, 720); return
			KEY_B, KEY_F: return
			KEY_A: placing_units = false; field.move_mode = false
			KEY_S: field.move_mode = false; field.attack_mode = false
	super._unhandled_key_input(event)
