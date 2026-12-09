extends Resource
class_name ForestHorrorEvent
## Data description for director-authored encounters.

@export var event_id := ""
@export var category := "road"
@export_enum("sound", "whisper", "apparition", "jumpscare", "silence", "flashlight", "lightning", "crossing", "story") var kind := "sound"
@export var audio_key := "leaves"
@export_range(0.0, 1.0) var priority := 0.5
@export var cooldown := 45.0
@export var one_shot := false
@export var trigger_condition := "enter_region"
@export_range(0.0, 1.0) var activation_probability := 0.4
@export_range(0.0, 1.0) var intensity := 0.25
@export var duration_seconds := 3.0
@export var visual_id := ""
@export var spawn_position := Vector3.ZERO
