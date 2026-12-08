extends Node3D
## Small first-person systems test: controls, flashlight pickup, key pickup, and entrance load point.

const CASTLE_ENTRANCE_SCENE := "res://scenes/interactables/CastleEntranceGate.tscn"
const EXPECTED_MODEL_ARCHIVE := "res://assets/gate_fbx.zip"

@onready var asset_status: Label = $CanvasLayer/EntranceAssetStatus
@onready var gate_anchor: Node3D = $CastleEntranceGateAnchor

func _enter_tree() -> void:
	GameManager.start_new_game()

func _ready() -> void:
	AudioManager.play_ambience("night_ambience", 1.25)
	if ResourceLoader.exists(CASTLE_ENTRANCE_SCENE):
		var entrance := (load(CASTLE_ENTRANCE_SCENE) as PackedScene).instantiate()
		entrance.name = "BlackwoodCastleEntrance"
		gate_anchor.add_child(entrance)
		asset_status.visible = false
	else:
		asset_status.text = "BLACKWOOD CASTLE ENTRANCE MODEL MISSING\nExpected source archive: assets/gate_fbx.zip\nThe house gate is intentionally not used as a substitute."
		asset_status.visible = true
