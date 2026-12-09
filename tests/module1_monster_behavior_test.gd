extends Node3D
## Module 1 monster regression: verifies the ambient watcher uses the animated
## rig (never a frozen static mesh) and the Chapter 1 stalker navigates, animates
## and lands a real attack.

const PLAYER_SCENE := preload("res://scenes/player/Player.tscn")
const CHAPTER_SCENE := preload("res://scenes/chapters/chapter_01/chapter_01.tscn")
var _failures := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	GameManager.start_new_game()
	await _test_animated_watcher()
	await _test_crouch_hiding()
	await _test_chapter_stalker()
	if _failures == 0:
		print("MODULE1_MONSTER_BEHAVIOR_PASS: animated watcher, registered stalker, navigation, animation and damaging attack")
	else:
		push_error("MODULE1_MONSTER_BEHAVIOR_FAIL: %d checks failed" % _failures)
	get_tree().quit(_failures)

func _test_animated_watcher() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.name = "WatcherTestFloor"
	floor_body.position.y = -0.25
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(40.0, 0.5, 40.0)
	floor_shape.shape = floor_box
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	var player := PLAYER_SCENE.instantiate() as FirstPersonPlayer
	player.position = Vector3.ZERO
	add_child(player)
	await get_tree().physics_frame
	await get_tree().process_frame
	var terrain_y := func(_x: float, _z: float) -> float: return 0.0
	var road_x := func(_z: float) -> float: return 0.0
	HorrorDirector.configure_chapter(self, player, [], road_x, terrain_y)
	var spawned := HorrorDirector._spawn_apparition(Vector3(0.0, 0.0, -8.0), "still")
	await get_tree().process_frame
	var figure: Node3D = HorrorDirector._active_figure
	_check(spawned and is_instance_valid(figure) and figure.visible, "ambient watcher appears in view")
	var animation: AnimationPlayer = HorrorDirector._active_figure_animation
	_check(animation != null and animation.has_animation_library(&"phase07"), "ambient watcher loads the ten-clip Mixamo library")
	_check(animation != null and animation.current_animation.begins_with("phase07/"), "ambient watcher plays an animated clip instead of freezing (%s)" % (animation.current_animation if animation != null else "<none>"))
	var start_position := figure.global_position
	await get_tree().create_timer(1.2).timeout
	_check(start_position.distance_to(figure.global_position) > 0.4, "ambient watcher visibly moves toward the player")
	await get_tree().create_timer(2.2).timeout
	_check(not figure.visible, "ambient watcher leaves after its timed appearance")
	HorrorDirector.clear_chapter()
	player.queue_free()
	floor_body.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

func _test_crouch_hiding() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.name = "HidingTestFloor"
	floor_body.position.y = -0.25
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(40.0, 0.5, 40.0)
	floor_shape.shape = floor_box
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	var wall := StaticBody3D.new()
	wall.name = "HidingTestWall"
	wall.position = Vector3(0.0, 2.0, -5.0)
	var wall_shape := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(6.0, 4.0, 0.6)
	wall_shape.shape = wall_box
	wall.add_child(wall_shape)
	add_child(wall)
	var player := PLAYER_SCENE.instantiate() as FirstPersonPlayer
	player.position = Vector3.ZERO
	add_child(player)
	var stalker := preload("res://scenes/enemies/ForestStalker.tscn").instantiate() as ForestStalker
	stalker.position = Vector3(0.0, 0.0, -10.0)
	add_child(stalker)
	stalker.configure(player, [])
	stalker.set_physics_process(false)
	await get_tree().physics_frame
	player.is_crouching = false
	_check(is_equal_approx(stalker._visual_detection_range(false), 15.0), "standing player is visible to the stalker at 15 m")
	player.is_crouching = true
	_check(is_equal_approx(stalker._visual_detection_range(false), 6.5), "crouching cuts the stalker's visual detection range to 6.5 m")
	_player_faces(player, stalker.global_position)
	stalker.set_test_state(&"chase")
	stalker.set_physics_process(false)
	stalker._process_chase(0.5, 10.0)
	_check(stalker.ai_state == ForestStalker.CHASE_STATE, "chase survives a brief moment out of sight")
	for _i in 3:
		stalker._process_chase(0.5, 10.0)
	_check(stalker.ai_state == ForestStalker.SEARCH_STATE, "crouching out of sight breaks the chase into a search")
	player.is_crouching = false
	_gameplay_health_reset(player)
	stalker.queue_free()
	player.queue_free()
	wall.queue_free()
	floor_body.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

func _player_faces(player: FirstPersonPlayer, target: Vector3) -> void:
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera != null:
		camera.look_at(target + Vector3.UP, Vector3.UP)

func _gameplay_health_reset(player: FirstPersonPlayer) -> void:
	player.health = player.max_health
	if player.health_bar != null:
		player.health_bar.value = player.health

func _test_chapter_stalker() -> void:
	GameManager.start_new_game()
	var chapter := CHAPTER_SCENE.instantiate() as Node3D
	get_tree().root.add_child(chapter)
	get_tree().current_scene = chapter
	await get_tree().create_timer(4.5).timeout
	var stalker := chapter.get_node_or_null("GeneratedEnvironment/Chapter01ForestStalker") as ForestStalker
	var player := chapter.get_node_or_null("Player") as FirstPersonPlayer
	_check(stalker != null and player != null, "Chapter 1 mounts the active stalker and player")
	if stalker == null or player == null:
		chapter.queue_free()
		return
	_check(HorrorDirector._active_stalker == stalker, "horror director is wired to the animated stalker")
	var flashlight := chapter.get_node_or_null("Pickups/FlashlightByWreck") as CollectiblePickup
	_check(flashlight != null, "flashlight pickup is available to awaken the stalker")
	if flashlight != null:
		flashlight.interact(player)
		await get_tree().process_frame
	var spot := stalker.global_position + Vector3(0.0, 0.0, 8.0)
	spot.y = float(chapter._terrain_height(spot.x, spot.z)) + 0.05
	player.global_position = spot
	stalker.activate_for_test()
	await get_tree().physics_frame
	var moved_from := stalker.global_position
	await get_tree().create_timer(2.5).timeout
	_check(stalker.visible, "stalker remains visible after awakening")
	_check(moved_from.distance_to(stalker.global_position) > 0.4, "stalker physically navigates through the forest (moved %.2f m)" % moved_from.distance_to(stalker.global_position))
	_check(stalker.current_animation_name() in [&"walk", &"run", &"crawl"], "stalker animation tree is driving a locomotion clip (%s)" % stalker.current_animation_name())
	var skeleton := stalker.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton != null and skeleton.get_bone_count() > 0:
		var pose_before := skeleton.get_bone_pose_position(0)
		await get_tree().create_timer(0.45).timeout
		var pose_after := skeleton.get_bone_pose_position(0)
		_check(pose_before.distance_to(pose_after) > 0.0001, "stalker skeleton pose advances frame by frame (visible animation)")
	else:
		_check(false, "stalker rig exposes a Skeleton3D")
	stalker.set_test_state(&"chase")
	await get_tree().physics_frame
	var close := stalker.global_position + Vector3(1.0, 0.0, 0.0)
	close.y = float(chapter._terrain_height(close.x, close.z)) + 0.05
	player.global_position = close
	await get_tree().physics_frame
	var health_before := player.health
	stalker.begin_test_attack()
	await get_tree().create_timer(2.8).timeout
	_check(player.health < health_before, "stalker attack deals real damage in the live chapter (%.0f -> %.0f)" % [health_before, player.health])
	var scripted_goal := stalker.global_position + Vector3(-6.0, 0.0, -4.0)
	var scripted_triggered := stalker.trigger_horror_encounter("crossing", scripted_goal)
	_check(scripted_triggered and stalker._scripted_goal_active and stalker.ai_state == ForestStalker.STALK_STATE, "road horror beat hands a moving encounter to the existing stalker without a new actor")
	await get_tree().physics_frame
	await get_tree().create_timer(0.25).timeout
	_check(stalker.collision_layer == 1, "scripted crossing keeps the stalker's existing collision active")
	_check(stalker.current_animation_name() == &"run", "scripted crossing enters its run animation (%s)" % stalker.current_animation_name())
	var actual_position := stalker.global_position
	player.global_position = actual_position + Vector3(0.0, 0.0, 90.0)
	await get_tree().physics_frame
	_check(stalker.visible and stalker.global_position.distance_to(actual_position) < 0.5, "stalker stays at its real location outside the nearby AI radius instead of popping out")
	player.global_position = stalker.global_position + Vector3(0.0, 0.0, 34.0)
	await get_tree().physics_frame
	_check(stalker.visible, "stalker remains continuously visible when the player re-enters its simulation radius")
	chapter.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		_failures += 1
		push_error("FAIL: " + description)
