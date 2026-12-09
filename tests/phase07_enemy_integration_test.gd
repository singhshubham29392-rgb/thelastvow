extends Node3D

const PLAYER_SCENE := preload("res://scenes/player/Player.tscn")
const STALKER_SCENE := preload("res://scenes/enemies/ForestStalker.tscn")
var _failures := 0

func _ready() -> void:
	_run_test.call_deferred()

func _run_test() -> void:
	GameManager.start_new_game()
	var floor_body := StaticBody3D.new()
	floor_body.name = "TestFloor"
	floor_body.position.y = -0.25
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(24.0, 0.5, 24.0)
	floor_shape.shape = floor_box
	floor_body.add_child(floor_shape)
	add_child(floor_body)
	var player := PLAYER_SCENE.instantiate() as FirstPersonPlayer
	player.position = Vector3.ZERO
	add_child(player)
	var stalker := STALKER_SCENE.instantiate() as ForestStalker
	stalker.position = Vector3(1.48, 0.0, 0.0)
	stalker.configure(player, [Vector3(6, 0, -2), Vector3(-6, 0, -8)])
	add_child(stalker)
	await get_tree().physics_frame
	await get_tree().process_frame
	_check(stalker.has_required_animation_clips(), "all ten extracted clips are available on one AnimationTree rig")
	_check(stalker.ai_state == &"dormant", "stalker begins dormant and hidden")
	stalker.activate_for_test()
	_check(stalker.visible and stalker.collision_layer == 1, "test activation restores visible body collision")
	stalker.set_test_state(&"stunned")
	await get_tree().physics_frame
	_check(stalker.visible and stalker.collision_layer == 0, "flashlight-stunned monster stays visible but stops blocking the escape path")
	stalker.set_test_state(&"stalk")
	await get_tree().physics_frame
	_check(stalker.collision_layer == 1, "monster collision returns after its stun state ends")
	stalker.successful_hit_audio_key = "car_horn" # Distinct test cue verifies the success-only hit-audio hook.
	stalker.begin_test_attack()
	await get_tree().create_timer(1.45).timeout
	_check(is_equal_approx(player.health, 100.0), "attack does not damage before its animation hit frame")
	await get_tree().create_timer(0.75).timeout
	_check(player.health < 100.0 and player.health >= 70.0, "primary attack applies one hit at the animation marker")
	_check(_count_audio_key("monster", "car_horn") == 1, "success-only hit audio plays after a confirmed attack hit")
	GameManager.add_item("medical_kit")
	_check(player.use_medical_kit() and player.health == 100.0, "existing medical kit heals and consumes through the player system")
	stalker.set_test_state(&"stalk")
	stalker.begin_test_attack()
	await get_tree().create_timer(1.2).timeout
	_check(is_equal_approx(player.health, 100.0), "secondary attack also waits for its later animation hit frame")
	await get_tree().create_timer(0.4).timeout
	_check(player.health < 100.0 and player.health <= 80.0, "secondary attack applies its distinct damage at the animation marker")
	GameManager.add_item("medical_kit")
	_check(player.use_medical_kit() and player.health == 100.0, "medical kit remains usable after either attack type")
	AudioManager.stop_positional_group("monster")
	player.global_position = Vector3(10.0, 0.0, 0.0)
	stalker.set_test_state(&"stalk")
	stalker.begin_test_attack()
	await get_tree().create_timer(2.1).timeout
	_check(is_equal_approx(player.health, 100.0), "attack outside range misses without damage")
	_check(_count_audio_key("monster", "car_horn") == 0, "missed attack does not play the configured hit effect")
	player.take_damage(150.0)
	_check(player.is_dead, "lethal damage enters the existing player death path")
	_check(player.get_node_or_null("PlayerDeathOverlay") != null, "death screen provides retry UI")
	_check(stalker.ai_state == &"retreat", "stalker disengages when the player dies")
	if _failures == 0:
		print("PHASE07_ENEMY_INTEGRATION_PASS: animation rig, dormant activation, synced attack, medical kit, death/retry, and enemy retreat")
	else:
		push_error("PHASE07_ENEMY_INTEGRATION_FAIL: %d checks failed" % _failures)
	get_tree().quit(_failures)

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		_failures += 1
		push_error("FAIL: " + description)

func _count_audio_key(group_id: String, key: String) -> int:
	var registered: Variant = AudioManager.AUDIO_REGISTRY[key]
	var paths: Array = registered if registered is Array else [registered]
	var count := 0
	for player_variant in AudioManager._positional_groups.get(group_id, []):
		var player := player_variant as AudioStreamPlayer3D
		if is_instance_valid(player) and player.stream != null and player.stream.resource_path in paths:
			count += 1
	return count
