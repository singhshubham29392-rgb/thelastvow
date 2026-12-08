extends Node3D
## A compact, human-scaled visual asset yard for validating repaired imports.

const SAMPLE_ASSETS := [
	["res://scenes/environment/vehicles/Car_Free_01.tscn", Vector3(-10, 0, -2), "Single textured car"],
	["res://scenes/environment/trees/StylizedTree.tscn", Vector3(-5, 0, -2), "Normalized tree"],
	["res://scenes/environment/rocks/rock_01.tscn", Vector3(-1.5, 0, -2), "Rock 01"],
	["res://scenes/environment/rocks/rock_12.tscn", Vector3(1.5, 0, -2), "Rock 12"],
	["res://scenes/environment/rocks/rock_28.tscn", Vector3(4.5, 0, -2), "Rock 28"],
	["res://scenes/environment/foliage/GrassClump.tscn", Vector3(8, 0, -2), "Grass clump"],
	["res://scenes/environment/foliage/GrassPatches.tscn", Vector3(11, 0, -2), "Grass patches"],
	["res://scenes/environment/foliage/RealBush.tscn", Vector3(14, 0, -2), "Bush cluster"],
	["res://scenes/environment/terrain/MudTerrain.tscn", Vector3(-1, 0, 5), "Mud tile"],
	["res://scenes/environment/terrain/GravelRoad.tscn", Vector3(7, 0, 5), "Gravel road"],
]

func _ready() -> void:
	_add_ground()
	_add_lighting()
	_add_camera()
	_add_human_scale_reference()
	for asset in SAMPLE_ASSETS:
		_add_asset(asset[0], asset[1], asset[2])
	_add_hud()
	if _manager_count() != 5:
		push_error("Foundation manager initialization check failed (%d/5)" % _manager_count())

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		AudioManager.play_ambience("night_ambience")

func _add_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "ShowcaseGround"
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(42, 24)
	mesh.mesh = plane
	mesh.material_override = preload("res://materials/terrain_barren_soil.tres")
	ground.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(42, 0.25, 24)
	collision.shape = shape
	collision.position.y = -0.125
	ground.add_child(collision)
	add_child(ground)

func _add_lighting() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("515b5b")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c8c6bb")
	environment.ambient_light_energy = 0.65
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

func _add_camera() -> void:
	var camera := Camera3D.new()
	camera.position = Vector3(0, 12, 25)
	camera.fov = 54
	add_child(camera)
	camera.look_at(Vector3(0, 0, 0))
	camera.current = true

func _add_human_scale_reference() -> void:
	var human := MeshInstance3D.new()
	human.name = "HumanScaleReference_1_8m"
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.28
	capsule.height = 1.8
	human.mesh = capsule
	human.position = Vector3(-15, 0.9, -2)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("b72f35")
	material.roughness = 0.8
	human.material_override = material
	add_child(human)

func _add_asset(path: String, at: Vector3, label: String) -> void:
	if not ResourceLoader.exists(path):
		push_warning("Showcase asset missing: %s" % path)
		return
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("Showcase resource is not a scene: %s" % path)
		return
	var instance := packed.instantiate()
	instance.name = label.replace(" ", "")
	instance.position = at
	add_child(instance)

func _add_hud() -> void:
	var layer := CanvasLayer.new()
	var stack := VBoxContainer.new()
	stack.position = Vector2(20, 18)
	var logo := TextureRect.new()
	logo.texture = preload("res://ui/art/the_last_vow_logo.png")
	logo.custom_minimum_size = Vector2(156, 132)
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.modulate = Color(1, 1, 1, 0.88)
	stack.add_child(logo)
	layer.add_child(stack)
	var title := Label.new()
	title.text = "VISUAL ASSET SHOWCASE  |  Godot 4.7 Mobile  |  %d/5 managers ready" % _manager_count()
	title.position = Vector2(20, 154)
	title.add_theme_color_override("font_color", Color("f0ede4"))
	title.add_theme_font_size_override("font_size", 17)
	layer.add_child(title)
	var panel := PanelContainer.new()
	panel.position = Vector2(812, 18)
	panel.custom_minimum_size = Vector2(320, 220)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.05, 0.05, 0.78)
	panel_style.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", panel_style)
	var legend := Label.new()
	legend.text = "DISPLAY\nSingle textured car\nOne normalized tree\n3 separate rock variants\nGrass clump + patches + bush\nSoil ground | mud | gravel road\nRed capsule = 1.8 m scale reference"
	legend.add_theme_color_override("font_color", Color("f0ede4"))
	legend.add_theme_font_size_override("font_size", 16)
	panel.add_child(legend)
	layer.add_child(panel)
	var controls := Label.new()
	controls.text = "WASD move | Shift sprint | Ctrl crouch | Space jump | E interact\nF flashlight | I inventory | Esc pause | F3 plays ambience"
	controls.position = Vector2(20, 592)
	controls.add_theme_color_override("font_color", Color("f0ede4"))
	controls.add_theme_font_size_override("font_size", 15)
	layer.add_child(controls)
	add_child(layer)

func _manager_count() -> int:
	var count := 0
	for manager_name in ["GameManager", "SceneManager", "AudioManager", "SaveManager", "SettingsManager"]:
		if get_node_or_null("/root/" + manager_name) != null:
			count += 1
	return count
