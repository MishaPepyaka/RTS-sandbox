extends SceneTree
const Arena = preload("res://scripts/arena_simulation.gd")
var failures := 0
var checks := 0
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1; printerr("FAIL: " + message)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var preferences = preload("res://scripts/locale.gd").new()
	check(preferences.code == "en", "fresh profile defaults to English")
	preferences.set_language("ru")
	var restored = preload("res://scripts/locale.gd").new()
	check(restored.code == "ru", "language persists across instances")
	restored.catalogs.ru.erase("pause")
	check(restored.text("pause") == restored.catalogs.en.pause, "missing translation falls back to English")
	restored.set_language("en")
	check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/sandbox.tscn", "default startup opens sandbox")
	var s = Arena.new()
	check(s.catalog.size() == 149, "complete available roster")
	for kind in s.catalog:
		var id: int = s.add_unit(kind, 0, Vector2(300, 300))
		check(id > 0 and s.entities[id].kind == kind, "spawn " + kind)
	s.reset_arena()
	var a: int = s.add_unit("archer", 0, Vector2(500, 500))
	var b: int = s.add_unit("grunt", 1, Vector2(650, 500))
	var hp: float = s.entities[b].hp
	s.launch_attack(s.entities[a], s.entities[b])
	check(s.projectiles.size() == 1 and s.entities[b].hp == hp, "ranged damage waits for impact")
	s.rebuild_buckets()
	for i in range(10): s.update_projectiles(0.05)
	check(s.entities[b].hp < hp and s.impacts_count == 1, "projectile impact damages enemy")
	s.command_owner = 1
	s.move_order([a, b], Vector2(800, 600))
	check(s.entities[a].order == "idle" and s.entities[b].order == "move", "orders only affect controlled side")
	s.remove_units([a, b])
	check(s.entities.has(a) and not s.entities.has(b), "removal respects controlled side")
	b = s.add_unit("dragon", 1, Vector2(650, 500))
	var foot: int = s.add_unit("footman", 0, Vector2(600, 500))
	check(not s.can_hit(s.entities[foot], s.entities[b]), "melee cannot attack air")
	var medic: int = s.add_unit("sc_medic", 0, Vector2(600, 500))
	check(not s.can_hit(s.entities[medic], s.entities[b]), "support does not attack")
	s.launch_attack(s.entities[a], s.entities[b])
	s.entities.erase(b)
	for i in range(120): s.update_projectiles(0.05)
	check(s.projectiles.is_empty(), "projectiles expire after target removal")
	s.reset_arena()
	a = s.add_unit("dragon", 0, Vector2(500, 500))
	b = s.add_unit("grunt", 1, Vector2(600, 500))
	var ally: int = s.add_unit("grunt", 0, Vector2(605, 500))
	var enemy: int = s.add_unit("grunt", 1, Vector2(610, 500))
	var ally_hp: float = s.entities[ally].hp
	var enemy_hp: float = s.entities[enemy].hp
	s.entities[a].splash = 50
	s.rebuild_buckets()
	s.launch_attack(s.entities[a], s.entities[b])
	for i in range(10): s.update_projectiles(0.05)
	check(s.entities[ally].hp == ally_hp and s.entities[enemy].hp < enemy_hp, "splash damages nearby enemies only")
	s.reset_arena()
	for team in [0, 1]:
		for i in range(2): s.add_group("sc_marine" if team == 0 else "ra_e1", team, 100, Vector2(600 + team * 600, 400 + i * 400))
	check(s.entities.size() == 400 and s.add_unit("footman", 0, Vector2.ZERO) == -1, "400 unit cap")
	s.engage_armies()
	var start := Time.get_ticks_msec()
	for i in range(100): s.tick()
	print("400-unit simulation, 100 ticks: %d ms" % (Time.get_ticks_msec() - start))
	check(s.shots_fired > 0, "large mixed armies engage")
	s.reset_arena()
	a = s.add_unit("footman", 0, Vector2(500, 500))
	b = s.add_unit("grunt", 1, Vector2(530, 500))
	s.entities[b].hp = 1
	s.engage_armies()
	s.tick()
	check(s.entities[b].hp == 1, "melee windup precedes damage")
	for i in range(20): s.tick()
	check(not s.entities.has(b) and s.corpses.size() == 1, "death removes unit and creates corpse")
	for i in range(60): s.tick()
	check(s.corpses.is_empty(), "corpse cleanup")
	s.reset_arena()
	a = s.add_unit("wc_ballista", 0, Vector2(500, 500))
	b = s.add_unit("wc_human_transport", 1, Vector2(650, 500))
	s.engage_armies()
	for i in range(12): s.tick()
	check(s.shots_fired == 0, "ballista waits for its release animation")
	for i in range(8): s.tick()
	check(s.shots_fired == 1, "ballista releases one projectile after windup")
	s.reset_arena()
	s.add_unit("wc_knight", 0, Vector2(500,500))
	s.add_unit("wc_ogre", 1, Vector2(545,500))
	s.engage_armies()
	for i in range(600): s.tick()
	check(s.entities.size() == 1 and s.battle_kills[0]+s.battle_kills[1] == 1, "new Warcraft melee units resolve a duel")
	root.size = Vector2i(1440, 900)
	var ui = load("res://scenes/sandbox.tscn").instantiate()
	root.add_child(ui)
	await process_frame
	check(ui.roster.size() == 149 and ui.paused, "sandbox opens paused with complete catalog")
	ui.game_picker.selected = 1
	ui.filter_roster()
	var wc_count := 0
	for kind in ui.roster:
		if ui.roster[kind].visible: wc_count += 1
	check(wc_count == 38, "Warcraft filter includes all original and expanded units")
	ui.game_picker.selected = 3
	ui.filter_roster()
	var ra_count := 0
	for kind in ui.roster:
		if ui.roster[kind].visible: ra_count += 1
	check(ra_count == 53, "Red Alert filter includes all variants")
	ui.game_picker.selected = 2
	ui.search.text = "marine"
	ui.filter_roster()
	var found := 0
	for kind in ui.roster:
		if ui.roster[kind].visible: found += 1
	check(found == 1 and ui.roster.sc_marine.visible, "game and text filters combine")
	for lang in ["en", "ru"]:
		ui.locale.set_language(lang)
		ui.refresh_language()
		ui.update_ui()
		await process_frame
		check(ui.get_node("Top").size.x <= ui.size.x, "header fits " + lang)
		check(ui.sidebar.size.x <= 312, "sidebar fits " + lang)
		check(ui.t("arena_title") != "arena_title" and ui.t("sc_marine") != "sc_marine", "localized roster " + lang)
	ui.begin_battle()
	check(not ui.paused, "fight starts simulation")
	ui.sim.tick()
	ui.restore_setup()
	check(ui.paused and ui.sim.entities.size() == 36 and ui.sim.projectiles.is_empty(), "restore resets battle")
	ui.clear_arena()
	ui.set_team(1)
	ui.place_at(Vector2(1000, 500))
	check(ui.sim.team_count(1) == 10 and ui.paused, "placement works while paused on red side")
	ui.clear_arena()
	ui.set_team(0)
	var field = ui.field
	var marine1: int = ui.sim.add_unit("sc_marine", 0, Vector2(950, 700))
	var marine2: int = ui.sim.add_unit("sc_marine", 0, Vector2(1000, 700))
	var distant: int = ui.sim.add_unit("sc_marine", 0, Vector2(40, 40))
	var hostile: int = ui.sim.add_unit("sc_marine", 1, Vector2(1050, 700))
	var tank: int = ui.sim.add_unit("sc_tank", 0, Vector2(1100, 700))
	field.select_click(marine1, false, false)
	field.select_click(marine2, true, false)
	check(field.selected.size() == 2, "Shift-click adds friendly unit")
	field.select_click(marine1, true, false)
	check(field.selected == [marine2], "Shift-click toggles selected unit off")
	field.select_click(hostile, true, false)
	check(field.selected == [marine2], "Shift cannot mix enemy into command group")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.double_click = true
	mouse.position = field.screen_at(ui.sim.entities[marine1].pos)
	field._gui_input(mouse)
	mouse.pressed = false
	field._gui_input(mouse)
	check(field.selected.size() == 2 and field.selected.has(marine1) and field.selected.has(marine2), "double-click selects same type on screen only")
	check(not field.selected.has(distant) and not field.selected.has(tank) and not field.selected.has(hostile), "same-type selection excludes offscreen, other types and enemies")
	field.select_click(hostile, false, false)
	check(field.selected == [hostile], "enemy can be inspected")
	field.select_box(Rect2(900,650,250,100),true)
	check(field.selected.size() == 3 and not field.selected.has(hostile), "Shift rectangle selects friendlies and drops inspected enemy")
	ui.select_army()
	ui.update_ui()
	check(ui.selection_slots[0].icon != null and not ui.selection_slots[0].disabled, "selected unit icons populate console")
	ui.select_slot(0)
	check(field.selected.size() == 1, "console icon selects individual unit")
	var frames = field.frames
	check(frames.region_at("sc_marine", Vector2.RIGHT, "move", 0) != frames.region_at("sc_marine", Vector2.RIGHT, "move", 0.2), "runtime advances StarCraft walking frames")
	check(frames.region_at("sc_marine", Vector2.RIGHT, "attack", 0.1) != frames.region_at("sc_marine", Vector2.RIGHT, "move", 0.2), "runtime selects distinct attack sequence")
	check(frames.native_effects.has("sc_plasma") and frames.terrain.source == "badlands", "native projectiles and Badlands terrain load")
	# Filtering matches either language, preserves selection and exposes an empty state.
	ui.game_picker.selected = 0
	ui.locale.set_language("en")
	ui.refresh_language()
	ui.select_kind("sc_marine")
	ui.search.text = ui.locale.catalogs.ru.sc_marine
	ui.filter_roster()
	check(ui.roster.sc_marine.visible, "Russian unit search works in English UI")
	ui.search.text = "no-such-unit-987"
	ui.filter_roster()
	check(ui.spawn_kind == "sc_marine", "empty filtering retains chosen unit")
	var visible_roster := 0
	for kind in ui.roster:
		if ui.roster[kind].visible: visible_roster += 1
	check(visible_roster == 0, "unmatched search hides all catalog entries")
	ui.search.text = ""
	ui.filter_roster()
	ui.search.grab_focus()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	var was_paused: bool = ui.paused
	ui._unhandled_key_input(key)
	check(ui.paused == was_paused, "typing in search does not toggle pause")
	key.physical_keycode = KEY_2
	var owner_before: int = ui.sim.command_owner
	ui._unhandled_key_input(key)
	check(ui.sim.command_owner == owner_before, "typing in search does not switch armies")
	ui.search.release_focus()
	ui.placing_units = false
	ui.clear_arena()
	ui.set_team(0)
	ui.spawn_count = 25
	ui.catalog_ui.zone_requested.emit()
	check(ui.sim.team_count(0) == 25 and ui.paused, "catalog zone signal places requested quantity while paused")
	ui.select_army()
	ui.update_ui()
	check(ui.field.selected.size() == 25 and ui.selection_slots.size() == 12, "HUD keeps selections larger than twelve")
	for slot in ui.selection_slots:
		check(slot.icon != null and not slot.disabled, "all twelve selected slots populated")
	var selected_before: Array = ui.field.selected.duplicate()
	# Use a physical Shift event because the runtime intentionally checks keyboard state.
	var shift := InputEventKey.new()
	shift.keycode = KEY_SHIFT
	shift.pressed = true
	Input.parse_input_event(shift)
	await process_frame
	ui.hud.slot_chosen.emit(0)
	var shift_release: InputEventKey = shift.duplicate()
	shift_release.pressed = false
	Input.parse_input_event(shift_release)
	await process_frame
	check(ui.field.selected.size() == 24 and not ui.field.selected.has(selected_before[0]), "Shift HUD click removes one and retains larger group")
	ui.hud.slot_chosen.emit(0)
	check(ui.field.selected.size() == 1, "HUD click isolates selected unit")
	ui.hud.action_requested.emit("move_order")
	check(ui.field.move_mode and not ui.field.attack_mode, "Move HUD arms destination mode")
	ui.paused = false
	var command_click := InputEventMouseButton.new()
	command_click.button_index = MOUSE_BUTTON_LEFT
	command_click.pressed = true
	command_click.position = ui.field.screen_at(Vector2(1100,800))
	ui.field._gui_input(command_click)
	var ordered_id: int = ui.field.selected[0]
	check(ui.sim.entities[ordered_id].order == "move" and not ui.field.move_mode, "Move HUD dispatches destination click")
	ui.hud.action_requested.emit("attack_move")
	ui.field._gui_input(command_click)
	check(ui.sim.entities[ordered_id].order == "advance", "Attack HUD dispatches attack move")
	ui.hud.action_requested.emit("stop")
	check(ui.sim.entities[ordered_id].order == "hold", "Stop HUD dispatches hold order")
	ui.hud.speed_chosen.emit(2.0)
	check(ui.playback_speed == 2.0, "speed signal changes playback")
	ui.hud.speed_chosen.emit(1.0)
	ui.hud.action_requested.emit("pause")
	check(ui.paused, "pause toolbar signal pauses simulation")
	var radar_click := InputEventMouseButton.new()
	radar_click.button_index = MOUSE_BUTTON_LEFT
	radar_click.pressed = true
	radar_click.position = ui.radar.size * Vector2(0.5, 0.5)
	ui.radar._gui_input(radar_click)
	check(ui.field.camera.is_equal_approx(Vector2(ui.sim.MAP * ui.sim.CELL) * 0.5), "minimap navigates using its resized dimensions")
	for resolution in [Vector2(1280,720), Vector2(1440,900)]:
		root.size = Vector2i(resolution)
		await process_frame
		for lang in ["en", "ru"]:
			ui.locale.set_language(lang)
			ui.refresh_language()
			ui.layout_ui()
			await process_frame
			await process_frame
			for panel in [ui.get_node("Top"), ui.sidebar, ui.radar_panel, ui.footer, ui.command_panel]:
				check(panel.position.x + panel.size.x <= ui.size.x + 1 and panel.position.y + panel.size.y <= ui.size.y + 1, "console panel fits " + lang + " " + str(resolution))
			check(ui.sidebar.position.x < ui.field.position.x, "catalog docks left of battlefield")
			check(ui.sidebar.position.y + ui.sidebar.size.y <= ui.radar_panel.position.y, "catalog ends above minimap")
			check(ui.field.position.y + ui.field.size.y <= ui.footer.position.y, "battlefield ends above HUD")
			for panel in [ui.get_node("Top"), ui.sidebar, ui.radar_panel, ui.footer, ui.command_panel]:
				check(not panel.get_rect().intersects(ui.field.get_rect()), "panel does not overlap battlefield input " + lang)
			check(ui.size.is_equal_approx(resolution), "native UI follows window resize")
			ui.spawn_count = 1
			ui.placing_units = true
			var before_click: int = ui.sim.entities.size()
			for panel in [ui.get_node("Top"), ui.sidebar, ui.radar_panel, ui.footer, ui.command_panel]:
				var blocked_click := InputEventMouseButton.new()
				blocked_click.button_index = MOUSE_BUTTON_LEFT
				blocked_click.pressed = true
				blocked_click.position = panel.position + Vector2.ONE
				root.push_input(blocked_click, true)
				var release: InputEventMouseButton = blocked_click.duplicate()
				release.pressed = false
				root.push_input(release, true)
			check(ui.sim.entities.size() == before_click, "panel clicks cannot place units on battlefield")
			var place_click := InputEventMouseButton.new()
			place_click.button_index = MOUSE_BUTTON_LEFT
			place_click.pressed = true
			place_click.position = ui.field.position + ui.field.size * 0.5
			root.push_input(place_click, true)
			var place_release: InputEventMouseButton = place_click.duplicate()
			place_release.pressed = false
			root.push_input(place_release, true)
			check(ui.sim.entities.size() == before_click + 1 and ui.paused, "battlefield GUI routes paused placement after resize")
			ui.placing_units = false
			var point := Vector2(975, 725)
			check(ui.field.world_at(ui.field.screen_at(point)).is_equal_approx(point), "battlefield coordinate round trip after resize")
			var scroll: ScrollContainer = ui.catalog_ui.find_child("RosterScroll", true, false)
			check(scroll.get_v_scroll_bar().max_value > scroll.size.y, "catalog scrolls at target resolution")
			scroll.scroll_vertical = 100000
			await process_frame
			check(scroll.scroll_vertical > 0, "catalog can scroll to later entries")
			scroll.scroll_vertical = 0
	ui.clear_arena()
	ui.set_team(0)
	for kind in ["sc_marine", "sc_dragoon", "sc_hydra", "sc_tank", "ra_v2rl", "sc_phoenix"]:
		ui.sim.add_unit(kind, 0, Vector2(900, 700))
		ui.sim.add_unit(kind, 1, Vector2(1050, 700))
	ui.begin_battle()
	for i in range(30):
		ui.sim.tick()
		await process_frame
	check(ui.sim.shots_fired > 0, "native projectile battle runs in scene")
	ui.queue_free()
	await process_frame
	print("ARENA TESTS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
