extends Area3D
## Re-readable environmental clues share the existing desktop/touch USE interaction.
signal discovered(flag: String)
var flag := ""
var title := ""
var dialogue := ""

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	add_to_group("interactable")
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.1, 1.0, 0.35)
	collision.shape = shape
	collision.position.y = 1.2
	add_child(collision)

func get_interaction_prompt() -> String:
	return "Read " + title

func interact(actor: Node) -> void:
	if not actor is Node3D or (actor as Node3D).global_position.distance_to(global_position) > 3.5:
		return
	if actor.has_method("show_subtitle"):
		actor.call("show_subtitle", dialogue, 12.0)
	if not GameManager.horror_flags.has(flag):
		GameManager.horror_flags[flag] = true
		GameManager.horror_flags["expanded_checkpoint_z"] = global_position.z + 10.0
		discovered.emit(flag)
		SaveManager.save_game()
