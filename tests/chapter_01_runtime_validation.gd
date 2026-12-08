extends Node
## Smoke validation for Chapter 1 scene composition and core playable progression.

const CHAPTER_SCENE := "res://scenes/chapters/chapter_01/chapter_01.tscn"
const EXPECTED_MAIN := "res://scenes/chapters/chapter_01/chapter_01.tscn"

func _ready() -> void:
	call_deferred("_run")

func _run() -> void:
	assert(ProjectSettings.get_setting("application/run/main_scene", "") == EXPECTED_MAIN, "F5 launches Chapter 1")
	var packed := load(CHAPTER_SCENE) as PackedScene
	assert(packed != null, "Chapter 1 scene loads")
	if packed == null:
		get_tree().quit(1)
		return
	var chapter := packed.instantiate()
	get_tree().root.add_child(chapter)
	await get_tree().create_timer(4.0).timeout
	var player := chapter.get_node("Player") as FirstPersonPlayer
	var terrain_body := chapter.get_node_or_null("GeneratedEnvironment/TerrainCollision") as StaticBody3D
	assert(player != null and player.is_on_floor(), "player settles onto terrain collision")
	assert(terrain_body != null and terrain_body.get_child(0).shape is HeightMapShape3D, "terrain has HeightMap collision")
	assert(chapter.get_node_or_null("GeneratedEnvironment/UnevenForestSoil") is MeshInstance3D, "terrain mesh is generated")
	assert(chapter.get_node_or_null("GeneratedEnvironment/ElenaCrashSiteCar") != null, "one repaired crash car is present")
	var flashlight := chapter.get_node_or_null("Pickups/FlashlightByWreck") as CollectiblePickup
	var medkit := chapter.get_node_or_null("Pickups/MedicalKitBesideWreck") as CollectiblePickup
	var key := chapter.get_node_or_null("Pickups/CastleKeyOnMossyRock") as CollectiblePickup
	assert(flashlight != null and medkit != null and key != null, "flashlight, medical kit and castle key pickups are present")
	assert(flashlight.global_position.distance_to(chapter._car_position) < 1.0, "flashlight is positioned on the wreck")
	assert(medkit.global_position.distance_to(chapter._car_position) < 9.0 and key.global_position.distance_to(chapter._car_position) < 9.0, "medical kit and key are reachable beside the wreck")
	var gate := chapter.get_node_or_null("CastleEntrance/BlackwoodCastleEntrance") as CastleEntranceGate
	assert(gate != null and not gate.is_unlocked and not gate.is_open, "actual Blackwood gate starts locked and closed")
	assert(_count_multimesh_nodes(chapter) >= 8, "vegetation is instanced in MultiMesh batches")
	assert(chapter.get_node_or_null("GeneratedEnvironment/CastleRoadsideBarrierCollision") is StaticBody3D, "boulder rows have solid side barrier collision")
	assert(player.global_position.distance_to(chapter._car_position) < 20.0, "player starts near the crash site")
	assert(chapter._current_objective == "Search the wreck for a flashlight.", "initial objective matches missing inventory")
	flashlight.interact(player)
	await get_tree().process_frame
	chapter._update_story_objective()
	assert(GameManager.has_item("flashlight") and chapter._current_objective == "Search the wreck for a medical kit.", "flashlight pickup persists and advances only to the next required item")
	medkit.interact(player)
	await get_tree().process_frame
	chapter._update_story_objective()
	assert(GameManager.has_item("medical_kit") and chapter._current_objective == "Find the castle key near the wreck.", "medical kit pickup advances the objective")
	key.interact(player)
	await get_tree().process_frame
	chapter._update_story_objective()
	assert(GameManager.has_item("castle_key") and chapter._current_objective == "Follow the old road to Blackwood Castle.", "key pickup persists and unlock objective remains gated by proximity")
	player.global_position = gate.global_position + Vector3(0, 0, 20)
	await get_tree().process_frame
	chapter._update_story_objective()
	assert(chapter._current_objective == "Unlock the Blackwood entrance and cross the gate.", "entrance objective appears only after all items are collected and gate is near")
	gate.interact(player)
	assert(gate.is_unlocked and gate.is_open, "collected castle key unlocks and opens the main gate")
	print("CHAPTER_01_RUNTIME_PASS: F5 scene, terrain and player grounding, wreck pickups/objective order, key-gated entrance, collision barriers and instanced vegetation")
	get_tree().quit()

func _count_multimesh_nodes(node: Node) -> int:
	var count := 1 if node is MultiMeshInstance3D else 0
	for child in node.get_children():
		count += _count_multimesh_nodes(child)
	return count
