extends Node
## Applies user preferences to Godot audio buses and display settings.

const SETTINGS_PATH := "user://settings.json"
var _settings := {"master": 1.0, "music": 1.0, "ambience": 1.0, "sfx": 1.0, "voice": 1.0, "ui": 1.0, "fullscreen": false}

func _ready() -> void:
	load_settings()

func set_bus_volume(bus_name: String, linear_value: float) -> void:
	var key := bus_name.to_lower()
	if not _settings.has(key):
		return
	var value := clampf(linear_value, 0.0, 1.0)
	_settings[key] = value
	var index := AudioServer.get_bus_index(bus_name)
	if index >= 0:
		AudioServer.set_bus_volume_linear(index, value)

func set_fullscreen(enabled: bool) -> void:
	_settings["fullscreen"] = enabled
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if enabled else DisplayServer.WINDOW_MODE_WINDOWED)

func get_all_settings() -> Dictionary:
	return _settings.duplicate(true)

func apply_settings(values: Dictionary) -> void:
	for bus_name in ["Master", "Music", "Ambience", "SFX", "Voice", "UI"]:
		set_bus_volume(bus_name, float(values.get(bus_name.to_lower(), _settings[bus_name.to_lower()])))
	set_fullscreen(bool(values.get("fullscreen", _settings["fullscreen"])))

func save_settings() -> Error:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(_settings, "\t"))
	return OK

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		apply_settings(_settings)
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		apply_settings(parsed)
