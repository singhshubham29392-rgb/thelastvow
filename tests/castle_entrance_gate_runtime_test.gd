extends Node3D

const ENTRANCE_SCENE := "res://scenes/interactables/CastleEntranceGate.tscn"
const TEXTURES := [
	"res://assets/gate_textures/textures/gate_diffuse.jpg",
	"res://assets/gate_textures/textures/gate_normal.jpg",
	"res://assets/gate_textures/textures/pillar_diffuse.jpg",
	"res://assets/gate_textures/textures/pillar_normalmap.jpg",
	"res://assets/gate_textures/textures/lightlower_diffuse.jpg",
	"res://assets/gate_textures/textures/lightlower_normal.jpg",
	"res://assets/gate_textures/textures/lightupper_diffuse.jpg",
	"res://assets/gate_textures/textures/lightupper_normal.jpg",
]

var transition_started := false
var exit_signal_seen := false

func _ready() -> void:
	var test_tree := get_tree()
	for path in TEXTURES:
		var texture := load(path) as Texture2D
		assert(texture != null and texture.get_width() > 0 and texture.get_height() > 0, "gate texture loads: " + path)
	var gate_scene := load(ENTRANCE_SCENE) as PackedScene
	assert(gate_scene != null, "CastleEntranceGate.tscn loads actual extracted FBX")
	if gate_scene == null:
		get_tree().quit(1)
		return
	GameManager.start_new_game()
	SceneManager.transition_started.connect(func() -> void: transition_started = true)
	var gate := gate_scene.instantiate() as CastleEntranceGate
	gate.opening_duration = 0.18
	gate.chapter_exit_triggered.connect(func() -> void: exit_signal_seen = true)
	add_child(gate)
	await get_tree().process_frame
	var left_visual := gate.get_node("ArtRoot/LeftLeafPivot/gate_left") as MeshInstance3D
	var right_visual := gate.get_node("ArtRoot/RightLeafPivot/gate_right") as MeshInstance3D
	assert(is_equal_approx(left_visual.position.x, 0.0) and is_equal_approx(right_visual.position.x, 0.0), "FBX leaf offsets are not duplicated under the hinge pivots")
	assert(gate.is_unlocked == false and gate.is_open == false, "gate begins closed and locked")
	assert(gate.gate_open_sound is AudioStreamMP3, "positional gate sound resource imports as MP3")
	var sound := gate.get_node("GateOpenSound") as AudioStreamPlayer3D
	assert(sound != null and sound.bus == "SFX" and sound.stream == gate.gate_open_sound, "gate audio is positional and routed to SFX")
	assert(gate.get_node("ArtRoot/LeftLeafPivot/CollisionShape3D") != null and gate.get_node("ArtRoot/RightLeafPivot/CollisionShape3D") != null, "both moving leaves have collision")
	assert(gate.get_node("ArtRoot/StaticPillarCollision/LeftPillar") != null and gate.get_node("ArtRoot/StaticPillarCollision/RightPillar") != null, "stone pillars have stationary collision")
	assert(gate.get_node_or_null("ArtRoot/LeftLeafPivot/gate_left") != null, "left leaf is moved to its hinge pivot")
	assert(gate.get_node_or_null("ArtRoot/RightLeafPivot/gate_right") != null, "right leaf is moved to its hinge pivot")
	var player := CharacterBody3D.new()
	player.name = "CastleGateTestPlayer"
	player.add_to_group("player")
	var player_collision := CollisionShape3D.new()
	var player_capsule := CapsuleShape3D.new()
	player_capsule.radius = 0.35
	player_capsule.height = 1.8
	player_collision.shape = player_capsule
	player_collision.position.y = 0.9
	player.add_child(player_collision)
	player.position = Vector3(0.0, 0.0, -6.0)
	add_child(player)
	gate._on_exit_body_entered(player)
	assert(not transition_started, "locked gate cannot trigger Chapter 2")
	gate.interact(player)
	assert(not gate.is_unlocked and not gate.is_open and not sound.playing, "missing castle_key does not unlock or play audio")
	GameManager.add_item("castle_key")
	gate.interact(player)
	assert(gate.is_unlocked and gate.is_open, "castle_key unlocks and starts opening")
	assert(sound.playing, "opening sound begins with gate tween")
	var count_before := gate.get_children().filter(func(child: Node) -> bool: return child is AudioStreamPlayer3D).size()
	gate.open_gate()
	assert(gate.get_children().filter(func(child: Node) -> bool: return child is AudioStreamPlayer3D).size() == count_before, "repeat open cannot add overlapping audio players")
	await get_tree().create_timer(0.28).timeout
	assert(absf(gate.left_leaf.rotation.y) > 0.35 and absf(gate.right_leaf.rotation.y) > 0.35, "both leaves animate away from the closed position")
	player.global_position = Vector3(0.0, 0.0, -1.8)
	player.force_update_transform()
	for _frame in 3:
		await get_tree().physics_frame
	print("GATE_PHYSICAL_OVERLAP body=%s area=%s layer=%d mask=%d pos=%s" % [gate.exit_area.overlaps_body(player), gate.exit_area.monitoring, player.collision_layer, gate.exit_area.collision_mask, player.global_position])
	assert(exit_signal_seen, "grounded player capsule physically crossed the low-height entrance trigger")
	await get_tree().process_frame
	assert(transition_started, "physical crossing after opening starts the Chapter 2 scene transition")
	print("CASTLE_ENTRANCE_GATE_TEST_PASS: extracted Driveway Gate Old FBX, maps, key lock, collisions, two-leaf animation, positional SFX, one-shot playback and Chapter 2 crossing")
	sound.stop()
	sound.stream = null
	gate.gate_open_sound = null
	gate.free()
	player.free()
	gate_scene = null
	# The verified crossing queues a real Chapter 2 scene change. Quit now so the test
	# runner does not continue in the newly loaded chapter.
	test_tree.quit()
