extends Node3D

const HOUSE_GATE_SCENE := "res://scenes/interactables/HouseGate.tscn"
var _transition_requests := 0

func _ready() -> void:
	GameManager.start_new_game()
	var gate := (load(HOUSE_GATE_SCENE) as PackedScene).instantiate() as HouseGate
	add_child(gate)
	SceneManager.transition_finished.connect(_capture_transition)
	var player := Node3D.new()
	player.name = "HouseGateTestPlayer"
	player.add_to_group("player")
	add_child(player)
	gate._on_interaction_body_entered(player)
	assert(gate._prompt.text == "Requires Castle Key")
	assert(gate.sound_player == null, "House gate must not borrow the castle entrance audio player")
	gate.interact(player)
	assert(not gate.is_unlocked, "House gate must reject interaction without its configured key")
	GameManager.add_item("castle_key")
	gate.interact(player)
	assert(gate.is_unlocked and gate.is_open, "House gate should unlock and open with the key")
	await get_tree().create_timer(gate.opening_duration + 0.1).timeout
	assert(is_equal_approx(gate.left_leaf.rotation.y, deg_to_rad(-gate.opening_angle_degrees)))
	assert(is_equal_approx(gate.right_leaf.rotation.y, deg_to_rad(gate.opening_angle_degrees)))
	gate.interact(player)
	assert(GameManager.current_chapter == "chapter_01", "House gate must not advance the story")
	assert(_transition_requests == 0, "House gate must not request a chapter transition")
	assert(gate.get_node_or_null("ChapterExitArea") == null, "House gate must not contain a chapter exit trigger")
	print("HOUSE_GATE_TEST_PASS: configurable key lock, two-leaf animation; no castle audio or chapter transition")
	if gate.sound_player != null:
		gate.sound_player.stop()
	gate.queue_free()
	player.queue_free()
	await get_tree().process_frame
	get_tree().quit()

func _capture_transition(_scene_path: String) -> void:
	_transition_requests += 1
