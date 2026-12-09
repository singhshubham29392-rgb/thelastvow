extends Node

func _ready() -> void:
	var chapter := (load("res://scenes/chapters/chapter_01/chapter_01.tscn") as PackedScene).instantiate()
	add_child(chapter)
	await get_tree().create_timer(3.8).timeout
	var player := chapter.get_node("Player") as FirstPersonPlayer
	player.head.rotation.x = deg_to_rad(-7.0)
	await get_tree().process_frame
	var failed := not _save_frame("res://tests/phase03_2_accident_start.png")
	var key_node := chapter.get_node("Pickups/CastleKeyOnMossyRock") as Node3D
	var key_view_position := key_node.global_position + Vector3(2.0, 0.0, 2.5)
	_aim_at(player, key_view_position, key_node.global_position + Vector3(0.0, 0.12, 0.0))
	await get_tree().create_timer(0.2).timeout
	failed = not _save_frame("res://tests/phase03_2_wreck_key_car.png") or failed
	var mid_z := -8.0
	var mid_x: float = chapter._road_center_x(mid_z)
	var mid_position := Vector3(mid_x, chapter._terrain_height(mid_x, mid_z) + 0.04, mid_z)
	_aim_at(player, mid_position, Vector3(chapter._road_center_x(-28.0), chapter._terrain_height(chapter._road_center_x(-28.0), -28.0) + 1.3, -28.0))
	player.acquire_flashlight()
	player.toggle_flashlight()
	await get_tree().create_timer(1.2).timeout
	failed = not _save_frame("res://tests/phase03_2_flashlight_off_forest.png") or failed
	player.toggle_flashlight()
	await get_tree().create_timer(1.2).timeout
	failed = not _save_frame("res://tests/phase03_2_flashlight_on_forest.png") or failed
	var dense_position := Vector3(chapter._road_center_x(-28.0) + 6.4, chapter._terrain_height(chapter._road_center_x(-28.0) + 6.4, -28.0) + 0.04, -28.0)
	_aim_at(player, dense_position, dense_position + Vector3(12.0, 1.0, -2.0))
	await get_tree().create_timer(0.25).timeout
	failed = not _save_frame("res://tests/phase03_2_dense_vegetation.png") or failed
	_aim_at(player, Vector3(chapter._road_center_x(-48.0), chapter._terrain_height(chapter._road_center_x(-48.0), -48.0) + 0.04, -48.0), Vector3(chapter._road_center_x(-72.0), chapter._terrain_height(chapter._road_center_x(-72.0), -72.0) + 1.3, -72.0))
	await get_tree().create_timer(0.25).timeout
	failed = not _save_frame("res://tests/phase03_2_midroad.png") or failed
	var mud_view_position := Vector3(chapter._road_center_x(-48.0), chapter._terrain_height(chapter._road_center_x(-48.0), -48.0) + 1.4, -42.0)
	_aim_at(player, mud_view_position, Vector3(chapter._road_center_x(-46.0), chapter._terrain_height(chapter._road_center_x(-46.0), -46.0) + 0.02, -46.0))
	await get_tree().create_timer(0.2).timeout
	failed = not _save_frame("res://tests/phase03_2_road_mud_closeup.png") or failed
	player.flashlight.visible = true
	await get_tree().create_timer(0.25).timeout
	failed = not _save_frame("res://tests/phase03_2_rainy_forest.png") or failed
	(chapter.get_node("Pickups/MedicalKitBesideWreck") as CollectiblePickup).interact(player)
	(chapter.get_node("Pickups/CastleKeyOnMossyRock") as CollectiblePickup).interact(player)
	chapter._update_story_objective()
	var gate_position: Vector3 = chapter.get_node("CastleEntrance").global_position
	var entrance := chapter.get_node("CastleEntrance/BlackwoodCastleEntrance") as CastleEntranceGate
	print("CHAPTER_CAPTURE_GATE: open=%s unlocked=%s left_rotation=%s right_rotation=%s" % [entrance.is_open, entrance.is_unlocked, entrance.left_leaf.rotation.y, entrance.right_leaf.rotation.y])
	var approach_z := gate_position.z + 10.0
	var approach := Vector3(chapter._road_center_x(approach_z), chapter._terrain_height(chapter._road_center_x(approach_z), approach_z) + 0.04, approach_z)
	_aim_at(player, approach, Vector3(gate_position.x, gate_position.y + 2.3, gate_position.z))
	await get_tree().create_timer(0.25).timeout
	failed = not _save_frame("res://tests/phase03_2_castle_approach.png") or failed
	var entrance_z := gate_position.z + 3.2
	var entrance_position := Vector3(chapter._road_center_x(entrance_z), chapter._terrain_height(chapter._road_center_x(entrance_z), entrance_z) + 0.04, entrance_z)
	_aim_at(player, entrance_position, Vector3(gate_position.x, gate_position.y + 1.7, gate_position.z))
	await get_tree().create_timer(0.25).timeout
	failed = not _save_frame("res://tests/phase03_2_castle_entrance.png") or failed
	print("CHAPTER_01_GRAPHICAL_CAPTURE: %s" % ("FAIL" if failed else "PASS"))
	get_tree().quit(1 if failed else 0)

func _aim_at(player: FirstPersonPlayer, position: Vector3, target: Vector3) -> void:
	player.global_position = position
	var direction := target - position
	player.rotation.y = atan2(-direction.x, -direction.z)
	# Pitch from the first-person camera origin, not the character's feet.
	direction = target - player.camera.global_position
	player.head.rotation.x = atan2(direction.y, Vector2(direction.x, direction.z).length())

func _save_frame(path: String) -> bool:
	var error := get_viewport().get_texture().get_image().save_png(path)
	print("CHAPTER_FRAME %s: %s" % [path, "PASS" if error == OK else error_string(error)])
	return error == OK
