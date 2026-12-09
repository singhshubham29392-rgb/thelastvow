extends Area3D
class_name CollectiblePickup
## Simple ray-interacted pickup for key and flashlight progression items.

@export var item_id := "castle_key"
@export var display_name := "Castle Key"

func _ready() -> void:
	add_to_group("interactable")

func get_interaction_prompt() -> String:
	return "Pick up %s" % display_name

func interact(actor: Node) -> void:
	if item_id == "flashlight":
		if actor.has_method("acquire_flashlight"):
			actor.acquire_flashlight()
	else:
		GameManager.add_item(item_id)
		if actor.has_method("_update_hud"):
			actor._update_hud()
	SaveManager.save_game()
	queue_free()
