extends RefCounted
var code := "en"
var catalogs: Dictionary = {}
const SETTINGS := "user://preferences.cfg"

func _init() -> void:
	for language in ["en", "ru"]:
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://locales/" + language + ".json"))
		catalogs[language] = data if data is Dictionary else {}
	var native: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/native_stamp.json"))
	for kind in native.units:
		for language in ["en", "ru"]: catalogs[language][kind] = native.units[kind]["name_" + language]
	var config := ConfigFile.new()
	if config.load(SETTINGS) == OK:
		var saved: String = config.get_value("ui", "language", "en")
		if catalogs.has(saved): code = saved

func text(key: String) -> String:
	return catalogs.get(code, {}).get(key, catalogs.get("en", {}).get(key, key))

func set_language(language: String) -> void:
	if not catalogs.has(language): return
	code = language
	var config := ConfigFile.new()
	config.set_value("ui", "language", code)
	config.save(SETTINGS)
