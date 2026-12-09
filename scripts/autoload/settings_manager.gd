extends Node
## Applies user preferences to Godot audio buses and display settings.

const SETTINGS_PATH := "user://settings.json"
signal graphics_quality_changed(low_quality: bool)
signal graphics_preset_changed(preset: StringName)
signal preference_changed(key: String, value: Variant)
const GRAPHICS_PRESETS := [&"low", &"medium", &"high"]
var _settings := {
	"master": 1.0,
	"music": 1.0,
	"ambience": 1.0,
	"sfx": 1.0,
	"voice": 1.0,
	"ui": 1.0,
	"fullscreen": false,
	"graphics_quality": "medium",
	"low_quality": false,
	"fps_limit": 60,
	"render_scale": 1.0,
	"mouse_sensitivity": 0.0022,
	"touch_sensitivity": 1.0,
	"touch_joystick_size": 1.0,
	"touch_button_size": 1.0,
	"touch_control_opacity": 0.64,
	"touch_deadzone": 0.14,
	"touch_layout_positions": {},
	"touch_layout_edit_mode": false,
	"sprint_toggle": false,
	"crouch_mode": "toggle",
	"mobile_control_preview": false,
	"invert_camera": false,
	"subtitles": true,
	"subtitle_size": 25,
	"reduced_camera_shake": false,
	# New installations default to the developer's requested Extreme test mix.
	# load_settings() retains every value already chosen by the player.
	"horror_intensity": "high",
	"jumpscare_volume": 0.75,
	"reduced_flashing": false,
	"horror_debug_mode": false,
}

func _ready() -> void:
	# First launch on a phone favors consistent frame pacing. Saved settings load
	# afterward, so later user choices are preserved.
	if OS.has_feature("mobile"):
		_settings["graphics_quality"] = "low"
		_settings["low_quality"] = true
		_settings["fps_limit"] = 30
		_settings["render_scale"] = 0.72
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
	save_settings()

func set_preference(key: String, value: Variant) -> void:
	if not _settings.has(key): return
	_settings[key] = value
	if key == "fps_limit": Engine.max_fps = int(value)
	if key == "render_scale": get_tree().root.scaling_3d_scale = clampf(float(value), 0.5, 1.0)
	preference_changed.emit(key, value)
	save_settings()

func set_touch_layout_position(layout_id: String, normalized_position: Vector2, commit: bool = true) -> void:
	var positions: Dictionary = _settings.get("touch_layout_positions", {}).duplicate(true)
	positions[layout_id] = [clampf(normalized_position.x, 0.0, 1.0), clampf(normalized_position.y, 0.0, 1.0)]
	_settings["touch_layout_positions"] = positions
	preference_changed.emit("touch_layout_positions", positions)
	if commit:
		save_settings()

func get_all_settings() -> Dictionary:
	return _settings.duplicate(true)

func is_low_quality() -> bool:
	return get_graphics_preset() == &"low"

func get_graphics_preset() -> StringName:
	var value := StringName(str(_settings.get("graphics_quality", "" )).to_lower())
	if GRAPHICS_PRESETS.has(value):
		return value
	# Older settings files stored only a low_quality boolean.
	return &"low" if bool(_settings.get("low_quality", false)) else &"medium"

func set_graphics_preset(preset: StringName) -> void:
	var normalized := StringName(str(preset).to_lower())
	if not GRAPHICS_PRESETS.has(normalized):
		return
	var previous := get_graphics_preset()
	_settings["graphics_quality"] = str(normalized)
	_settings["low_quality"] = normalized == &"low"
	if OS.has_feature("mobile") and normalized == &"low":
		_settings["fps_limit"] = mini(int(_settings.get("fps_limit", 30)), 30)
		Engine.max_fps = int(_settings["fps_limit"])
	if previous == normalized:
		return
	graphics_quality_changed.emit(normalized == &"low")
	graphics_preset_changed.emit(normalized)
	save_settings()

func cycle_graphics_preset() -> StringName:
	var index := GRAPHICS_PRESETS.find(get_graphics_preset())
	var next: StringName = GRAPHICS_PRESETS[(index + 1) % GRAPHICS_PRESETS.size()]
	set_graphics_preset(next)
	return next

func set_low_quality(enabled: bool) -> void:
	set_graphics_preset(&"low" if enabled else &"high")

func apply_settings(values: Dictionary) -> void:
	for key in ["fps_limit", "render_scale", "mouse_sensitivity", "touch_sensitivity", "touch_joystick_size", "touch_button_size", "touch_control_opacity", "touch_deadzone", "touch_layout_positions", "touch_layout_edit_mode", "invert_camera", "sprint_toggle", "crouch_mode", "mobile_control_preview", "subtitles", "subtitle_size", "reduced_camera_shake", "horror_intensity", "jumpscare_volume", "reduced_flashing", "horror_debug_mode"]:
		if values.has(key): _settings[key] = values[key]
	Engine.max_fps = int(_settings["fps_limit"])
	get_tree().root.scaling_3d_scale = clampf(float(_settings["render_scale"]), 0.5, 1.0)
	if values.has("graphics_quality"):
		var preset := StringName(str(values["graphics_quality"]).to_lower())
		if GRAPHICS_PRESETS.has(preset):
			_settings["graphics_quality"] = str(preset)
			_settings["low_quality"] = preset == &"low"
	elif values.has("low_quality"):
		_settings["low_quality"] = bool(values["low_quality"])
		_settings["graphics_quality"] = "low" if bool(values["low_quality"]) else "medium"
	for bus_name in ["Master", "Music", "Ambience", "SFX", "Voice", "UI"]:
		set_bus_volume(bus_name, float(values.get(bus_name.to_lower(), _settings[bus_name.to_lower()])))
	set_fullscreen(bool(values.get("fullscreen", _settings["fullscreen"])))
	var preset := get_graphics_preset()
	if OS.has_feature("mobile") and preset == &"low":
		_settings["fps_limit"] = mini(int(_settings.get("fps_limit", 30)), 30)
		Engine.max_fps = int(_settings["fps_limit"])
	graphics_quality_changed.emit(preset == &"low")
	graphics_preset_changed.emit(preset)
	for key in values:
		if _settings.has(key):
			preference_changed.emit(str(key), _settings[key])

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
