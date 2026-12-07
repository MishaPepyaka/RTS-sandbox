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
	for resolution in [Vector2(1280,720), Vector2(1440,900)]:
		ui.size = resolution
		for lang in ["en", "ru"]:
			ui.locale.set_language(lang)
			ui.refresh_language()
			ui.layout_ui()
			await process_frame
			await process_frame
			for panel in [ui.get_node("Top"), ui.sidebar, ui.radar_panel, ui.footer, ui.command_panel]:
				check(panel.position.x + panel.size.x <= ui.size.x + 1 and panel.position.y + panel.size.y <= ui.size.y + 1, "console panel fits " + lang + " " + str(resolution))
			check(ui.sidebar.position.y + ui.sidebar.size.y <= ui.footer.position.y, "catalog does not overlap command deck")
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
