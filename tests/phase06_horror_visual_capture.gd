extends Node
## D3D12 desktop capture runner for Phase 06 horror scenes. Not an Android capture.

const OUTPUT := "res://tests/phase06_screenshots/"

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	SettingsManager.apply_settings({"mobile_control_preview": false})
	var packed := load("res://scenes/chapters/chapter_01/chapter_01.tscn") as PackedScene
	var chapter := packed.instantiate()
	add_child(chapter)
	await get_tree().create_timer(5.5).timeout
	var player := chapter.get_node("Player") as FirstPersonPlayer
	var director := HorrorDirector
	var start := Vector3(chapter._road_center_x(91.0), chapter._terrain_height(chapter._road_center_x(91.0), 91.0) + 0.08, 91.0)
	_aim_at(player, start, Vector3(chapter._road_center_x(80.0), chapter._terrain_height(chapter._road_center_x(80.0), 80.0) + 1.2, 80.0))
	await _settle()
	var failed := not _capture("01_accident_area")
	var flashlight := chapter.get_node_or_null("Pickups/FlashlightByWreck") as CollectiblePickup
	if flashlight != null:
		flashlight.interact(player)
		player.toggle_flashlight()
	await _settle()
	failed = not _capture("02_flashlight_on_road") or failed
	var mid_z := -28.0
	var mid_x: float = chapter._road_center_x(mid_z)
	var mid_ground: float = chapter._terrain_height(mid_x, mid_z)
	_aim_at(player, Vector3(mid_x, mid_ground + 0.08, mid_z), Vector3(chapter._road_center_x(mid_z - 15.0), chapter._terrain_height(chapter._road_center_x(mid_z - 15.0), mid_z - 15.0) + 1.3, mid_z - 15.0))
	await _settle()
	failed = not _capture("03_main_road") or failed
	# Deterministically request a real imported 3D figure encounter for screenshot review.
	var figure_z := -48.0
	var figure_x: float = chapter._road_center_x(figure_z)
	var figure_ground: float = chapter._terrain_height(figure_x, figure_z)
	var figure_target := Vector3(figure_x, figure_ground + 1.0, figure_z)
	var look_z := -30.0
	var look_x: float = chapter._road_center_x(look_z)
	_aim_at(player, Vector3(look_x, chapter._terrain_height(look_x, look_z) + 0.08, look_z), figure_target)
	if director._active_figure != null: director._active_figure.visible = false
	var figure_spawned := director._spawn_apparition(figure_target, "still")
	var capture_camera := player.camera as Camera3D
	print("PHASE06_FIGURE_CAPTURE_SPAWNED:%s world=%s screen=%s behind=%s" % [figure_spawned, str(director._active_figure.global_position) if figure_spawned else "none", str(capture_camera.unproject_position(director._active_figure.global_position + Vector3.UP * 1.6)) if figure_spawned else "none", str(capture_camera.is_position_behind(director._active_figure.global_position + Vector3.UP * 1.6)) if figure_spawned else "none"])
	if figure_spawned: _print_figure_meshes(director._active_figure)
	await get_tree().create_timer(0.35).timeout
	failed = not _capture("04_main_road_figure") or failed
	var wrong_anchor: Dictionary = {}
	for item in director._anchors:
		if str(item.get("category", "")) == "wrong_turn":
			wrong_anchor = item
			break
	if not wrong_anchor.is_empty():
		var wp: Vector3 = wrong_anchor.position
		_aim_at(player, wp + Vector3(0, 0.08, 4), wp + Vector3(0, 1.4, -8))
		director._global_event_ready_at = 0.0
		director._region_cooldowns.clear()
		director._anchor_cooldowns.clear()
		director._forced_cue_id = "wrong_turn_silhouette"
		director._play_context_event("wrong_turn", wrong_anchor)
		director._forced_cue_id = ""
		await get_tree().create_timer(0.35).timeout
		failed = not _capture("05_wrong_turn_silhouette") or failed
	var deep_anchor: Dictionary = {}
	for item in director._anchors:
		if str(item.get("category", "")) == "deep_forest":
			deep_anchor = item
			break
	if not deep_anchor.is_empty():
		var dp: Vector3 = deep_anchor.position
		_aim_at(player, dp + Vector3(0, 0.08, 5), dp + Vector3(0, 1.4, -5))
		director._global_event_ready_at = 0.0
		director._region_cooldowns.clear()
		director._anchor_cooldowns.clear()
		director._forced_cue_id = "hidden_watcher_rock"
		director._play_context_event("deep_forest", deep_anchor)
		director._forced_cue_id = ""
		await get_tree().create_timer(0.35).timeout
		failed = not _capture("06_deep_forest_watcher") or failed
	var side_anchor: Dictionary = {}
	for item in director._anchors:
		if str(item.get("category", "")) == "dead_end":
			side_anchor = item
			break
	if not side_anchor.is_empty():
		var sp: Vector3 = side_anchor.position
		_aim_at(player, sp + Vector3(0, 0.08, 4), sp + Vector3(0, 1.3, -7))
		director._global_event_ready_at = 0.0
		director._region_cooldowns.clear()
		director._anchor_cooldowns.clear()
		director._forced_cue_id = "dead_end_return_watcher"
		director._play_context_event("dead_end", side_anchor)
		director._forced_cue_id = ""
		await get_tree().create_timer(0.35).timeout
		failed = not _capture("07_dead_end_encounter") or failed
	# Backtracking and key event visual states use the existing scripted game hooks.
	var back_anchor := director._nearest_anchor(player.global_position)
	_aim_at(player, player.global_position, player.global_position + Vector3(0, 1.4, -8))
	director._global_event_ready_at = 0.0
	director._region_cooldowns.clear()
	director._anchor_cooldowns.clear()
	director._forced_cue_id = "backtrack_shadow_return"
	director._play_context_event("backtrack", back_anchor)
	director._forced_cue_id = ""
	await get_tree().create_timer(0.35).timeout
	failed = not _capture("08_backtracking_shadow") or failed
	player.toggle_flashlight()
	director._disturb_flashlight()
	await get_tree().create_timer(0.35).timeout
	failed = not _capture("09_flashlight_disturbance") or failed
	var castle_position: Vector3 = chapter.get_node("CastleEntrance").global_position
	var castle_z := castle_position.z + 13.0
	var castle_x: float = chapter._road_center_x(castle_z)
	_aim_at(player, Vector3(castle_x, chapter._terrain_height(castle_x, castle_z) + 0.08, castle_z), Vector3(castle_position.x, castle_position.y + 2.2, castle_position.z))
	var lightning_anchor := director._nearest_anchor(player.global_position)
	director._reveal_with_lightning(lightning_anchor.position, {"duration": 0.35})
	await get_tree().create_timer(0.3).timeout
	failed = not _capture("10_lightning_reveal") or failed
	var key := chapter.get_node_or_null("Pickups/CastleKeyOnMossyRock") as CollectiblePickup
	if key != null:
		key.interact(player)
	await get_tree().create_timer(0.5).timeout
	failed = not _capture("11_castle_key_event") or failed
	var entrance := chapter.get_node_or_null("CastleEntrance/BlackwoodCastleEntrance") as CastleEntranceGate
	if entrance != null:
		GameManager.add_item("castle_key")
		entrance.interact(player)
		await get_tree().create_timer(0.8).timeout
		failed = not _capture("12_castle_gate_event") or failed
	# Reframe a road view with the Android HUD enabled to document its actual desktop preview.
	SettingsManager.apply_settings({"mobile_control_preview": true})
	_aim_at(player, start, Vector3(chapter._road_center_x(80.0), chapter._terrain_height(chapter._road_center_x(80.0), 80.0) + 1.2, 80.0))
	await _settle()
	failed = not _capture("13_touch_hud_desktop_preview") or failed
	SettingsManager.apply_settings({"mobile_control_preview": false})
	print("PHASE06_GRAPHICAL_CAPTURE:%s output=%s" % ["FAIL" if failed else "PASS", OUTPUT])
	get_tree().quit(1 if failed else 0)

func _aim_at(player: FirstPersonPlayer, position: Vector3, target: Vector3) -> void:
	player.global_position = position
	var direction := target - position
	player.rotation.y = atan2(-direction.x, -direction.z)
	direction = target - player.camera.global_position
	player.head.rotation.x = atan2(direction.y, Vector2(direction.x, direction.z).length())

func _settle() -> void:
	await get_tree().create_timer(0.25).timeout
	await get_tree().process_frame

func _capture(name: String) -> bool:
	var path := OUTPUT + name + ".png"
	var error := get_viewport().get_texture().get_image().save_png(path)
	print("PHASE06_FRAME %s %s" % [path, "PASS" if error == OK else error_string(error)])
	return error == OK

func _print_figure_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		print("PHASE06_FIGURE_MESH name=%s visible=%s local=%s global=%s aabb=%s mat=%s" % [mesh_node.name, mesh_node.is_visible_in_tree(), str(mesh_node.position), str(mesh_node.global_position), str(mesh_node.get_aabb().size), str(mesh_node.material_override)] )
	for child in node.get_children(): _print_figure_meshes(child)
