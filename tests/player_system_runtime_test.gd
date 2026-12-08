extends Node3D

func _ready() -> void:
	var level_scene := load("res://scenes/player/PlayerTest.tscn") as PackedScene
	assert(level_scene != null, "PlayerTest scene should load")
	var level := level_scene.instantiate()
	add_child(level)
	await get_tree().process_frame
	await get_tree().process_frame
	var player := level.get_node("Player") as FirstPersonPlayer
	assert(player != null and player.is_on_floor(), "First-person player should start standing on the colliding ground")
	assert(not player.has_flashlight and not GameManager.has_item("castle_key"), "A new test session should start without progression items")
	var flashlight_pickup := level.get_node("FlashlightPickup") as CollectiblePickup
	player.global_position = Vector3(0, 0, 15)
	player.interaction_ray.force_raycast_update()
	assert(player.interaction_ray.is_colliding() and player.interaction_ray.get_collider() == flashlight_pickup, "Center-screen ray should acquire the flashlight pickup")
	player._try_interact()
	assert(player.has_flashlight and player.flashlight_on and player.flashlight.visible, "Collecting the flashlight should grant and turn it on")
	Input.action_press("flashlight")
	await get_tree().process_frame
	assert(not player.flashlight.visible, "Owned flashlight should be controllable")
	Input.action_release("flashlight")
	Input.action_press("flashlight")
	await get_tree().process_frame
	assert(player.flashlight.visible, "Flashlight should switch back on")
	Input.action_release("flashlight")
	var key_pickup := level.get_node("CastleKeyPickup") as CollectiblePickup
	player.global_position = Vector3(0, 0, 8.5)
	player.interaction_ray.force_raycast_update()
	assert(player.interaction_ray.is_colliding() and player.interaction_ray.get_collider() == key_pickup, "Center-screen ray should acquire the castle key pickup")
	Input.action_press("interact")
	await get_tree().process_frame
	Input.action_release("interact")
	assert(GameManager.has_item("castle_key"), "Castle key pickup should update the shared inventory")
	player.global_position = Vector3(0, 0, 17)
	var start_z := player.global_position.z
	Input.action_press("move_forward")
	for _frame in range(24):
		await get_tree().process_frame
	Input.action_release("move_forward")
	assert(player.global_position.z < start_z - 0.1, "WASD forward input should move the player")
	var gate_anchor := level.get_node("CastleEntranceGateAnchor")
	assert(gate_anchor.get_child_count() == 1, "PlayerTest should instantiate the supplied Blackwood castle entrance")
	assert(gate_anchor.get_child(0) is CastleEntranceGate, "PlayerTest must use the castle entrance, not HouseGate")
	print("PLAYER_SYSTEM_TEST_PASS: PlayerTest load, movement, flashlight pickup/toggle, castle key inventory and correct castle gate")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	level.queue_free()
	await get_tree().process_frame
	get_tree().quit()
