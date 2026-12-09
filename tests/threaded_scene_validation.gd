extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var path := "res://scenes/chapters/chapter_01/chapter_01.tscn"
	var error := ResourceLoader.load_threaded_request(path)
	if error != OK:
		push_error("Threaded request failed: " + error_string(error))
		quit(1)
		return
	var progress: Array = [0.0]
	var status := ResourceLoader.load_threaded_get_status(path, progress)
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await process_frame
		status = ResourceLoader.load_threaded_get_status(path, progress)
	if status != ResourceLoader.THREAD_LOAD_LOADED:
		push_error("Threaded Chapter 1 load did not complete")
		quit(1)
		return
	var scene := ResourceLoader.load_threaded_get(path) as PackedScene
	if scene == null:
		push_error("Threaded Chapter 1 resource was not PackedScene")
		quit(1)
		return
	print("THREADED_SCENE_VALIDATION_PASS path=%s final_progress=%.2f" % [path, progress[0]])
	quit()
