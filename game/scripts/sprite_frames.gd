extends RefCounted
## Warcraft XML rectangles and timed StarCraft/Red Alert native sprite metadata.
var timings: Dictionary = {}
var anchors: Dictionary = {}
var icons: Dictionary = {}
var native_effects: Dictionary = {}
var terrain: Dictionary = {}
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/animations.json"))

func _init() -> void:
	var native: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/native_stamp.json"))
	data.units.merge(native.animations)
	timings = native.get("durations", {})
	anchors = native.get("anchors", {})
	icons = native.get("icons", {})
	native_effects = native.get("projectiles", {})
	terrain = native.get("terrain", {})

func direction(face: Vector2) -> String:
	var index := posmod(roundi(face.angle() / (PI / 4.0)), 8)
	return ["right", "downRight", "down", "downLeft", "left", "upLeft", "up", "upRight"][index]

func texture_for(kind: String) -> String:
	return kind

func frames_for(kind: String, face: Vector2, action: String) -> Array:
	var name := texture_for(kind)
	var key := action_key(name, face, action)
	return data.units.get(name, {}).get(key, [[0, 0, 80, 80]])

func action_key(name: String, face: Vector2, action: String) -> String:
	var dir := direction(face)
	var key := dir if action == "move" else action + dir.left(1).to_upper() + dir.substr(1)
	if data.units.get(name, {}).has(key): return key
	if action == "death": return "deathUp" if face.y < 0 else "deathDown"
	return "attack" + dir.left(1).to_upper() + dir.substr(1) if action == "attack" else dir

func duration(kind: String, face: Vector2, action: String) -> float:
	var values: Array = timings.get(kind, {}).get(action_key(kind, face, action), [])
	var total := 0.0
	for value in values: total += float(value)
	return total if total > 0 else 0.65

func region_at(kind: String, face: Vector2, action: String, elapsed: float) -> Rect2:
	var length := duration(kind, face, action)
	var progress := clampf(elapsed / length, 0, 1) if action in ["attack", "death"] else fposmod(elapsed, length) / length
	return region(kind, face, action, progress)

func rectangle(values: Array) -> Rect2:
	return Rect2(values[0], values[1], values[2], values[3])

func region(kind: String, face: Vector2, action: String, progress: float) -> Rect2:
	var frames := frames_for(kind, face, action)
	var values: Array = timings.get(kind, {}).get(action_key(kind, face, action), [])
	if values.size() == frames.size():
		var remaining := progress * duration(kind, face, action)
		for i in range(values.size()):
			remaining -= float(values[i])
			if remaining < 0: return rectangle(frames[i])
		return rectangle(frames.back())
	return rectangle(frames[clampi(int(progress * frames.size()), 0, frames.size() - 1)])

func projectile_region(kind: String, face: Vector2, age: float, impact := false) -> Rect2:
	if native_effects.has(kind):
		var clip: Array = native_effects[kind].clips[("impact" if impact else "flight") + direction(face)]
		if clip.is_empty(): return Rect2()
		return rectangle(clip[mini(int(age * 24), clip.size() - 1) if impact else int(age * 24) % clip.size()])
	if kind == "arrow": return rectangle(data.effects.arrow[direction(face)])
	var frames: Array = data.effects.get(kind, data.effects.fire)
	var frame := int(age * 15) % frames.size() if kind == "axe" else mini(int(age * 20), frames.size() - 1)
	if not impact and kind in ["fire", "frost"]: frame = int(age * 12) % 4
	return rectangle(frames[frame])

func icon_region(kind: String) -> Rect2:
	if icons.has(kind): return rectangle(icons[kind])
	return region(kind, Vector2.DOWN, "idle", 0)
