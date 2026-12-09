extends Node3D

const AUDITION_KEYS := [
	"monster_footsteps", "monster_roar", "branch_break", "car_horn",
	"monster_breathing", "breath_stinger", "demon_laugh", "jumpscare_stinger",
	"whispers_screams", "distant_crying", "female_scream", "radio_static", "emergency_audio",
]

func _ready() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.7, 8.0)
	add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 3.0, 1.0)
	light.light_energy = 0.7
	light.omni_range = 12.0
	light.shadow_enabled = false
	add_child(light)
	_build_controls()

func _build_controls() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(28, 24)
	panel.custom_minimum_size = Vector2(420, 0)
	layer.add_child(panel)
	var layout := VBoxContainer.new()
	panel.add_child(layout)
	var title := Label.new()
	title.text = "PHASE 07 — HORROR AUDIO AUDITION\nEach cue plays 3D from the clearing. Use headphones."
	layout.add_child(title)
	for key in AUDITION_KEYS:
		var button := Button.new()
		button.text = "Play: %s" % key.replace("_", " ")
		button.pressed.connect(_play_key.bind(key))
		layout.add_child(button)
	var note := Label.new()
	note.text = "Developer test scene only; not linked to the release menu."
	layout.add_child(note)

func _play_key(key: String) -> void:
	AudioManager.play_positional_sfx(key, Vector3.ZERO, 38.0, -12.0, "horror")
