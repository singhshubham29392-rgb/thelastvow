extends Node

func _ready() -> void:
	var chapter := (load("res://scenes/chapters/chapter_01/chapter_01.tscn") as PackedScene).instantiate()
	add_child(chapter)
	await get_tree().create_timer(3.8).timeout
	var player := chapter.get_node("Player") as FirstPersonPlayer
	player.head.rotation.x = deg_to_rad(-7.0)
	await get_tree().process_frame
	var failed := not _save_frame("res://tests/chapter_01_car_view.png")
	player.acquire_flashlight()
	player.head.rotation.x = deg_to_rad(-3.0)
	await get_tree().process_frame
	failed = not _save_frame("res://tests/chapter_01_flashlight_view.png") or failed
	var gate_position: Vector3 = chapter.get_node("CastleEntrance").global_position
	var entrance := chapter.get_node("CastleEntrance/BlackwoodCastleEntrance") as CastleEntranceGate
	print("CHAPTER_CAPTURE_GATE: open=%s unlocked=%s left_rotation=%s right_rotation=%s" % [entrance.is_open, entrance.is_unlocked, entrance.left_leaf.rotation.y, entrance.right_leaf.rotation.y])
	var approach := Vector3(gate_position.x, chapter._terrain_height(gate_position.x, gate_position.z + 8.0) + 0.04, gate_position.z + 8.0)
	player.global_position = approach
	player.rotation.y = 0.0
	player.head.rotation.x = 0.0
	await get_tree().create_timer(0.25).timeout
	failed = not _save_frame("res://tests/chapter_01_castle_approach.png") or failed
	print("CHAPTER_01_GRAPHICAL_CAPTURE: %s" % ("FAIL" if failed else "PASS"))
	get_tree().quit(1 if failed else 0)

func _save_frame(path: String) -> bool:
	var error := get_viewport().get_texture().get_image().save_png(path)
	print("CHAPTER_FRAME %s: %s" % [path, "PASS" if error == OK else error_string(error)])
	return error == OK
