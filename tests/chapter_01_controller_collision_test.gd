extends Node
## Drives the real CharacterBody3D controller into each generated tree variant.

const CHAPTER_SCENE := "res://scenes/chapters/chapter_01/chapter_01.tscn"
const MODES := ["walk", "sprint", "crouch", "jump", "diagonal"]
const ACTIONS := ["move_forward", "move_backward", "move_left", "move_right", "sprint", "crouch", "jump"]

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	GameManager.start_new_game()
	var packed := load(CHAPTER_SCENE) as PackedScene
	assert(packed != null, "Chapter 1 scene is loadable for controller collision test")
	if packed == null:
		get_tree().quit(1)
		return
	var chapter := packed.instantiate() as Node3D
	get_tree().root.add_child(chapter)
	await get_tree().create_timer(4.0).timeout
	var player := chapter.get_node("Player") as FirstPersonPlayer
	var passed := 0
	var failures: Array[String] = []
	for variant in 7:
		for mode_index in MODES.size():
			var mode: String = MODES[mode_index]
			var collision := chapter.get_node_or_null("GeneratedEnvironment/TreeCollisionCell_0_2/TreeTrunkCollision_%04d" % (variant * 2 + mode_index % 2)) as CollisionShape3D
			if collision == null:
				# Tree cells are terrain-position dependent; locate the indexed shape globally.
				collision = _find_named(chapter, "TreeTrunkCollision_%04d" % (variant * 2 + mode_index % 2)) as CollisionShape3D
			if collision == null:
				failures.append("tree variant %d has no start-area collider" % (variant + 1))
				continue
			if await _drive_into_tree(chapter, player, collision, mode):
				passed += 1
			else:
				failures.append("%s movement passed through or failed to reach tree variant %d" % [mode, variant + 1])
		_release_actions()
	if not failures.is_empty():
		push_error("real-controller tree collision failures: %s" % "; ".join(failures))
	print("CHAPTER_01_CONTROLLER_COLLISION_%s: %d/%d real CharacterBody3D movement cases across seven tree variants" % ["PASS" if failures.is_empty() else "FAIL", passed, 35])
	_release_actions()
	chapter.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	for audio_node in AudioManager.get_children():
		if audio_node is AudioStreamPlayer or audio_node is AudioStreamPlayer3D:
			audio_node.stop()
			audio_node.stream = null
			audio_node.free()
	AudioManager._ambience_layers.clear()
	AudioManager._looping_sfx.clear()
	get_tree().quit(1 if not failures.is_empty() else 0)

func _drive_into_tree(chapter: Node3D, player: FirstPersonPlayer, collision: CollisionShape3D, mode: String) -> bool:
	_release_actions()
	player._set_crouching(false)
	player.velocity = Vector3.ZERO
	var scale := collision.scale.x
	var radius := 0.42 * scale
	var center := collision.global_position
	var start: Vector3
	if mode == "diagonal":
		start = Vector3(center.x - radius - 1.55, chapter._terrain_height(center.x - radius - 1.55, center.z + 1.55) + 0.06, center.z + 1.55)
		player.rotation.y = 0.0
	else:
		start = Vector3(center.x + radius + 1.55, chapter._terrain_height(center.x + radius + 1.55, center.z) + 0.06, center.z)
		player.rotation.y = PI * 0.5
	player.head.rotation.x = 0.0
	player.global_position = start
	player.force_update_transform()
	for _frame in 4:
		await get_tree().physics_frame
	Input.action_press("move_forward")
	if mode == "sprint":
		Input.action_press("sprint")
	elif mode == "jump":
		Input.action_press("jump")
	elif mode == "crouch":
		Input.action_press("crouch")
	elif mode == "diagonal":
		Input.action_press("move_right")
	var frames := 32 if mode in ["walk", "jump"] else (24 if mode == "sprint" else (78 if mode == "crouch" else 40))
	for _frame in frames:
		await get_tree().physics_frame
	var player_delta := Vector2(player.global_position.x - center.x, player.global_position.z - center.z)
	var min_separation := radius + 0.24
	var max_separation := radius + 1.25
	var valid := player_delta.length() >= min_separation and player_delta.length() <= max_separation
	# The player's horizontal position must remain on its approach side of this trunk.
	if mode == "diagonal":
		valid = valid and player.global_position.x < center.x
	else:
		valid = valid and player.global_position.x > center.x
	if not valid:
		var shape_height := (collision.shape as CylinderShape3D).height * collision.scale.y
		print("TREE_MOVE_DEBUG variant_case=%s mode=%s start=%s end=%s center=%s delta=%s radius=%.3f col_y=%.2f..%.2f terrain=%.2f player_y=%.2f..%.2f vel=%s grounded=%s crouch=%s" % [collision.name, mode, str(start), str(player.global_position), str(center), str(player_delta), radius, center.y - shape_height * 0.5, center.y + shape_height * 0.5, chapter._terrain_height(center.x, center.z), player.global_position.y, player.global_position.y + (1.12 if player.is_crouching else 1.8), str(player.velocity), str(player.is_on_floor()), str(player.is_crouching)])
	return valid

func _release_actions() -> void:
	for action in ACTIONS:
		Input.action_release(action)

func _find_named(node: Node, target_name: String) -> Node:
	if node.name == target_name:
		return node
	for child in node.get_children():
		var found := _find_named(child, target_name)
		if found != null:
			return found
	return null
