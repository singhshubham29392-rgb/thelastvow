extends Node

func _ready() -> void:
	var intro: Node3D = (load("res://scenes/cinematics/IntroCinematic.tscn") as PackedScene).instantiate() as Node3D
	add_child(intro)
	await get_tree().create_timer(6.0).timeout
	var image := get_viewport().get_texture().get_image()
	var error := image.save_png("res://tests/intro_wedding.png")
	print("INTRO_WEDDING_SCREENSHOT result=%s size=%dx%d" % [error_string(error), image.get_width(), image.get_height()])
	get_tree().quit(1 if error != OK else 0)
