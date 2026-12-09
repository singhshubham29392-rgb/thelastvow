extends Node
## Small scene transition service. Call change_to(path) from UI or gameplay.

signal transition_started
signal transition_finished(scene_path: String)

var _changing_scene := false
var pending_threaded_path := ""

func change_to_threaded(scene_path: String) -> void:
	if _changing_scene or not ResourceLoader.exists(scene_path):
		push_warning("SceneManager: scene is unavailable: %s" % scene_path)
		return
	var request := ResourceLoader.load_threaded_request(scene_path)
	if request != OK:
		change_to(scene_path)
		return
	pending_threaded_path = scene_path
	change_to("res://scenes/ui/LoadingScreen.tscn")

func change_to(scene_path: String) -> void:
	if _changing_scene or not ResourceLoader.exists(scene_path):
		push_warning("SceneManager: scene is unavailable: %s" % scene_path)
		return
	_changing_scene = true
	transition_started.emit()
	var result := get_tree().change_scene_to_file(scene_path)
	if result != OK:
		push_error("SceneManager: failed to change scene (%s): %s" % [scene_path, error_string(result)])
		_changing_scene = false
		return
	_changing_scene = false
	transition_finished.emit(scene_path)
