extends Area3D
class_name ForestHorrorZone
## Optional scene-authored zone. The central director owns cooldown and event choice.

@export var event_id := ""
@export var category := "road"

func _ready() -> void:
	monitoring = true
	monitorable = false
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		HorrorDirector.request_zone_event(event_id, category, global_position)
