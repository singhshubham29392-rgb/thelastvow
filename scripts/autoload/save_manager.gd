extends Node
## Versioned JSON save data. Save paths stay in Godot's user data directory.

const SAVE_PATH := "user://savegame.json"
const SAVE_VERSION := 3

func save_game() -> Error:
	var data := {
		"version": SAVE_VERSION,
		"chapter": GameManager.current_chapter,
		"ending": GameManager.current_ending,
		"inventory": GameManager.inventory,
		"horror_flags": GameManager.horror_flags.duplicate(true),
		"unlocked_chapters": GameManager.unlocked_chapters,
		"checkpoint": {"scene": _scene_for_chapter(GameManager.current_chapter)},
		"player": _capture_player_state(),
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
	if not parsed is Dictionary or not [1, 2, SAVE_VERSION].has(int(parsed.get("version", 0))):
		push_warning("SaveManager: save is invalid or from an unsupported version")
		return {}
	GameManager.set_chapter(str(parsed.get("chapter", "chapter_01")))
	GameManager.current_ending = str(parsed.get("ending", ""))
	GameManager.inventory = parsed.get("inventory", {})
	var stored_horror_flags: Variant = parsed.get("horror_flags", {})
	GameManager.horror_flags = stored_horror_flags.duplicate(true) if stored_horror_flags is Dictionary else {}
	GameManager.unlocked_chapters.clear()
	for chapter in parsed.get("unlocked_chapters", ["chapter_01"]):
		GameManager.unlocked_chapters.append(str(chapter))
	GameManager.session_started = true
	SettingsManager.apply_settings(parsed.get("settings", {}))
	return parsed

func _capture_player_state() -> Dictionary:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return {"health": 100.0, "stamina": 100.0}
	var health_value: Variant = player.get("health")
	var stamina_value: Variant = player.get("stamina")
	return {
		"health": float(health_value) if health_value is float or health_value is int else 100.0,
		"stamina": float(stamina_value) if stamina_value is float or stamina_value is int else 100.0,
	}

func restore_player_state(player: Node) -> void:
	if not FileAccess.file_exists(SAVE_PATH): return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null: return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary: return
	var state: Dictionary = parsed.get("player", {})
	if state.is_empty(): return
	player.set("health", clampf(float(state.get("health", 100.0)), 0.0, 100.0))
	player.set("stamina", clampf(float(state.get("stamina", 100.0)), 0.0, 100.0))
	if player.has_method("_update_hud"): player.call("_update_hud")

func has_valid_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or not [1, 2, SAVE_VERSION].has(int(parsed.get("version", 0))):
		return false
	var chapter := str(parsed.get("chapter", "chapter_01"))
	return ResourceLoader.exists(_scene_for_chapter(chapter)) and parsed.get("inventory", {}) is Dictionary

func get_saved_unlocked_chapters() -> Array[String]:
	var result: Array[String] = ["chapter_01"]
	if not has_valid_save(): return result
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null: return result
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		for chapter in parsed.get("unlocked_chapters", ["chapter_01"]):
			var id := str(chapter)
			if ResourceLoader.exists(_scene_for_chapter(id)) and not result.has(id): result.append(id)
	return result

func _scene_for_chapter(chapter_id: String) -> String:
	return "res://scenes/chapters/%s/%s.tscn" % [chapter_id, chapter_id]
