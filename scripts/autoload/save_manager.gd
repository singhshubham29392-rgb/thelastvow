extends Node
## Versioned JSON save data. Save paths stay in Godot's user data directory.

const SAVE_PATH := "user://savegame.json"
const SAVE_VERSION := 1

func save_game() -> Error:
	var data := {
		"version": SAVE_VERSION,
		"chapter": GameManager.current_chapter,
		"ending": GameManager.current_ending,
		"inventory": GameManager.inventory,
		"settings": SettingsManager.get_all_settings(),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t"))
	return OK

func load_game() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or int(parsed.get("version", 0)) != SAVE_VERSION:
		push_warning("SaveManager: save is invalid or from an unsupported version")
		return {}
	GameManager.set_chapter(str(parsed.get("chapter", "chapter_01")))
	GameManager.current_ending = str(parsed.get("ending", ""))
	GameManager.inventory = parsed.get("inventory", {})
	SettingsManager.apply_settings(parsed.get("settings", {}))
	return parsed
