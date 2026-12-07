extends RefCounted
## Fixed-step arena combat, independent of presentation.
const CELL := 48
const MAP := Vector2i(44, 30)
const STEP := 0.05
var entities: Dictionary = {}
var command_owner := 0
var next_id := 1
var clock := 0.0
var state := "playing"
const LIMIT := 400
const BUCKET := 128.0
var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/units.json"))
var projectiles: Array = []
var corpses: Array = []
var impacts: Array = []
var buckets: Dictionary = {}
var battle_kills := [0, 0]
var shots_fired := 0
var impacts_count := 0

func _init() -> void:
	var native: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/native_stamp.json"))
	catalog.merge(native.units)
	reset_arena()

func reset_arena() -> void:
	entities.clear()
	next_id = 1
	clock = 0.0
	state = "playing"
	projectiles.clear()
	corpses.clear()
	impacts.clear()
	buckets.clear()
	battle_kills = [0, 0]
	shots_fired = 0
	impacts_count = 0

func add_unit(kind: String, team: int, pos: Vector2) -> int:
	if not catalog.has(kind) or team not in [0, 1] or entities.size() >= LIMIT: return -1
	var stats: Dictionary = catalog[kind]
	var id := next_id
	next_id += 1
	var point := pos.clamp(Vector2(40, 40), Vector2(MAP * CELL) - Vector2(40, 40))
	entities[id] = {"id": id, "owner": team, "pos": point, "dest": point, "order": "idle", "target": -1, "cooldown": 0.0, "flash": 0.0, "moving": false}
	var e: Dictionary = entities[id]
	e.kind = kind
	e.hp = float(stats.hp)
	e.max_hp = float(stats.hp)
	e.speed = float(stats.speed)
	e.damage = float(stats.damage)
	e.reach = float(stats.reach)
	e.armor = float(stats.armor)
	e.air = stats.air
	e.anti_air = stats.anti_air
	e.projectile = stats.projectile
	e.interval = float(stats.interval)
	e.splash = float(stats.splash)
	e.scale = float(stats.scale)
	e.attack_seconds = maxf(0.25, float(stats.get("attack_seconds", 0.65)))
	e.attack_windup = float(stats.get("windup", 0.24))
	e.attack_left = 0.0
	e.windup = 0.0
	e.pending_target = -1
	e.acquire = 0.0
	e.face = Vector2.RIGHT if team == 0 else Vector2.LEFT
	return id

func add_group(kind: String, team: int, count: int, pos: Vector2) -> Array:
	var ids: Array = []
	count = mini(clampi(count, 1, 100), LIMIT - entities.size())
	var columns := maxi(1, ceili(sqrt(count)))
	for i in range(count):
		var offset := Vector2(i % columns - (columns - 1) * 0.5, floori(float(i) / columns) - floorf(float(count - 1) / columns) * 0.5) * 35
		var id := add_unit(kind, team, pos + offset)
		if id != -1: ids.append(id)
	return ids

func team_count(team: int) -> int:
	var count := 0
	for e in entities.values():
		if e.owner == team: count += 1
	return count

func rebuild_buckets() -> void:
	buckets.clear()
	for e in entities.values():
		var cell := Vector2i(Vector2(e.pos) / BUCKET)
		if not buckets.has(cell): buckets[cell] = []
		buckets[cell].append(e)

func neighbors(pos: Vector2, radius: float) -> Array:
	var found: Array = []
	var origin := Vector2i(pos / BUCKET)
	var r := ceili(radius / BUCKET)
	for x in range(-r, r + 1):
		for y in range(-r, r + 1):
			found.append_array(buckets.get(origin + Vector2i(x, y), []))
	return found

func can_hit(e: Dictionary, target: Dictionary) -> bool:
	return e.damage > 0 and target.hp > 0 and e.owner != target.owner and (not target.air or e.anti_air)

func closest_enemy(e: Dictionary, radius := 380.0, all := false) -> int:
	var best := radius * radius
	var id := -1
	var candidates: Array = entities.values() if all else neighbors(e.pos, radius)
	for target in candidates:
		if not can_hit(e, target): continue
		var distance: float = e.pos.distance_squared_to(target.pos)
		if distance < best:
			best = distance
			id = target.id
	return id

func engage_armies() -> void:
	for e in entities.values():
		e.target = closest_enemy(e, 10000, true)
		e.order = "attack"
		e.acquire = 0.0

func target_order(ids: Array, target: int) -> void:
	if not entities.has(target): return
	for id in ids:
		if entities.has(id):
			var e: Dictionary = entities[id]
			if e.owner == command_owner and can_hit(e, entities[target]):
				e.target = target
				e.order = "attack"
				e.pending_target = -1
				e.windup = 0.0

func move_order(ids: Array, pos: Vector2, attack_move := false) -> void:
	var group: Array = ids.filter(func(id): return entities.has(id) and entities[id].owner == command_owner)
	var columns := maxi(1, ceili(sqrt(group.size())))
	for i in range(group.size()):
		var e: Dictionary = entities[group[i]]
		e.dest = (pos + Vector2(i % columns - (columns - 1) * 0.5, floori(float(i) / columns)) * 32).clamp(Vector2(30, 30), Vector2(MAP * CELL) - Vector2(30, 30))
		e.order = "advance" if attack_move else "move"
		e.target = -1
		e.pending_target = -1
		e.windup = 0.0

func remove_units(ids: Array) -> void:
	for id in ids:
		if entities.has(id) and entities[id].owner == command_owner: entities.erase(id)

func walk_arena(e: Dictionary, goal: Vector2, dt: float) -> void:
	var vector: Vector2 = goal - e.pos
	if vector.length() < 5: return
	var velocity: Vector2 = vector.normalized() * e.speed
	var separation := Vector2.ZERO
	for other in neighbors(e.pos, 36):
		if other.id == e.id or other.air != e.air: continue
		var offset: Vector2 = e.pos - other.pos
		var distance := offset.length()
		if distance < 26 and distance > 0.01:
			separation += offset / distance * (26 - distance) * 5
	velocity = (velocity + separation.limit_length(e.speed * 0.65)).limit_length(e.speed)
	e.pos = (e.pos + velocity * dt).clamp(Vector2(24, 24), Vector2(MAP * CELL) - Vector2(24, 24))
	e.face = vector.normalized()
	e.moving = true

func launch_attack(e: Dictionary, target: Dictionary) -> void:
	if not can_hit(e, target): return
	if e.projectile == "":
		if e.pos.distance_to(target.pos) <= e.reach + 28:
			target.hp -= maxf(1, e.damage - target.armor)
			target.flash = 0.13
	else:
		projectiles.append({"kind": e.projectile, "owner": e.owner, "pos": e.pos,
			"origin": e.pos, "target": target.id, "goal": target.pos, "age": 0.0,
			"damage": e.damage, "splash": e.splash, "anti_air": e.anti_air,
			"speed": 1000.0 if e.projectile == "bullet" else 450.0 if e.projectile in ["arrow", "axe", "ra_shell"] else 330.0,
			"face": (target.pos - e.pos).normalized()})
		shots_fired += 1

func update_projectiles(dt: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var shot: Dictionary = projectiles[i]
		shot.age += dt
		# Projectiles track their original target; they never retarget another unit.
		if entities.has(shot.target) and entities[shot.target].hp > 0: shot.goal = entities[shot.target].pos
		shot.face = (shot.goal - shot.pos).normalized()
		shot.pos = shot.pos.move_toward(shot.goal, shot.speed * dt)
		if shot.pos.distance_to(shot.goal) < 5:
			if entities.has(shot.target):
				var target: Dictionary = entities[shot.target]
				if target.owner != shot.owner and target.hp > 0:
					target.hp -= maxf(1, shot.damage - target.armor)
					target.flash = 0.13
					impacts_count += 1
					if shot.splash > 0:
						for other in neighbors(shot.pos, shot.splash):
							if other.id != target.id and other.owner != shot.owner and other.hp > 0 and (not other.air or shot.anti_air) and other.pos.distance_to(shot.pos) < shot.splash:
								other.hp -= maxf(1, shot.damage * 0.5 - other.armor)
			impacts.append({"kind": shot.kind, "pos": shot.pos, "face": shot.face, "age": 0.0})
			projectiles.remove_at(i)
		elif shot.age > 5: projectiles.remove_at(i)

func tick(dt: float = STEP) -> void:
	clock += dt
	rebuild_buckets()
	for effect in impacts: effect.age += dt
	impacts = impacts.filter(func(effect): return effect.age < 0.8)
	for corpse in corpses: corpse.age += dt
	corpses = corpses.filter(func(corpse): return corpse.age < 2.2)
	update_projectiles(dt)
	for e in entities.values():
		if e.hp <= 0: continue
		e.moving = false
		e.cooldown = maxf(0, e.cooldown - dt)
		e.attack_left = maxf(0, e.attack_left - dt)
		e.flash = maxf(0, e.flash - dt)
		if e.windup > 0:
			e.windup = maxf(0, e.windup - dt)
			if e.windup == 0 and entities.has(e.pending_target): launch_attack(e, entities[e.pending_target])
			continue
		if e.target != -1 and (not entities.has(e.target) or not can_hit(e, entities[e.target])):
			e.target = -1
		e.acquire -= dt
		if e.target == -1 and e.order in ["idle", "advance", "hold", "attack"] and e.acquire <= 0:
			e.target = closest_enemy(e, 10000, true) if e.order == "attack" else closest_enemy(e, e.reach + 22 if e.order == "hold" else maxf(350, e.reach + 50))
			e.acquire = 0.3
		if e.target != -1:
			var target: Dictionary = entities[e.target]
			var distance: float = e.pos.distance_to(target.pos)
			if distance > e.reach + 20:
				if e.order != "hold": walk_arena(e, target.pos, dt)
			else:
				e.face = (target.pos - e.pos).normalized()
				if e.cooldown <= 0:
					e.cooldown = e.interval
					e.attack_left = e.attack_seconds
					e.windup = e.attack_windup
					e.pending_target = target.id
		elif e.order in ["move", "advance"]:
			if e.pos.distance_to(e.dest) < 8: e.order = "idle"
			else: walk_arena(e, e.dest, dt)
	for id in entities.keys():
		var e: Dictionary = entities[id]
		if e.hp > 0: continue
		corpses.append({"kind": e.kind, "pos": e.pos, "face": e.face, "age": 0.0, "scale": e.scale})
		battle_kills[1 - e.owner] += 1
		entities.erase(id)

func stop_order(ids: Array) -> void:
	for id in ids:
		if entities.has(id) and entities[id].owner == command_owner:
			var e: Dictionary = entities[id]
			e.order = "hold"
			e.target = -1
			e.pending_target = -1
			e.windup = 0.0
