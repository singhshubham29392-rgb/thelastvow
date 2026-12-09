extends Node3D
## Chapter 1 outdoor level. Terrain is a low-resolution collidable mesh; foliage uses
## MultiMesh batches and the road follows the same height field.

const WORLD_HALF := 125.0
const ExpandedRoute = preload("res://scripts/chapters/chapter_01/expanded_route.gd")
const ExpandedForest = preload("res://scripts/chapters/chapter_01/expanded_forest.gd")
var expanded_forest: Node3D
var journey: Node
var build_milliseconds := 0
const TERRAIN_CELLS := 100
const PLAYER_SCENE := preload("res://scenes/player/Player.tscn")
const CAR_SCENE := preload("res://scenes/environment/vehicles/Car_Free_01.tscn")
const CRASH_RADIO_SCENE := preload("res://scenes/interactables/CrashRadio.tscn")
const FLASHLIGHT_PICKUP := preload("res://scenes/interactables/FlashlightPickup.tscn")
const KEY_PICKUP := preload("res://scenes/interactables/CastleKeyPickup.tscn")
const MEDICAL_KIT_PICKUP := preload("res://scenes/interactables/MedicalKitPickup.tscn")
const CASTLE_GATE := preload("res://scenes/interactables/CastleEntranceGate.tscn")
const FOREST_STALKER_SCENE := preload("res://scenes/enemies/ForestStalker.tscn")
const TREE_WRAPPER := preload("res://scenes/environment/trees/StylizedTree.tscn")
const BUSH_SCENE := preload("res://scenes/environment/foliage/RealBush.tscn")
const FOREST_GRASS_SCENE := preload("res://scenes/environment/foliage/GrassPatches.tscn")
const LOW_POLY_FOLIAGE_SOURCE := preload("res://assets/low_poly_tree_scene_free.glb")
const SOIL_MATERIAL := preload("res://materials/terrain_barren_soil.tres")
const MUD_MATERIAL := preload("res://materials/terrain_mud.tres")
const ROAD_MUD_MATERIAL := preload("res://materials/road_jungle_mud.tres")
const GRAVEL_TEXTURE: Texture2D = preload("res://assets/gravel_road_0.jpg")
const STYLIZED_TINT := Color(0.50, 0.53, 0.47)
const HERO_TINT := Color(0.23, 0.25, 0.25)
const TREE_SOURCES := [
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree1", "scale": 0.0042, "count": 160, "tint": STYLIZED_TINT},
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree2", "scale": 0.0042, "count": 125, "tint": STYLIZED_TINT},
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree3", "scale": 0.0042, "count": 110, "tint": STYLIZED_TINT},
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree4", "scale": 0.0042, "count": 100, "tint": STYLIZED_TINT},
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree5", "scale": 0.0042, "count": 95, "tint": STYLIZED_TINT},
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree6", "scale": 0.0042, "count": 85, "tint": STYLIZED_TINT},
	{"path": "res://scenes/environment/trees/StylizedTree.tscn", "node": "tree7", "scale": 0.0034, "count": 75, "tint": STYLIZED_TINT},
]
const HERO_TREE_SOURCES := [
	{"path": "res://assets/tree_with_ferns_and_moss.glb", "node": "", "height": 7.6, "count": 1, "tint": HERO_TINT, "range": 42.0, "lateral": 24.0, "z_start": 1},
	{"path": "res://assets/old_tree_with_three_trunks.glb", "node": "", "height": 8.6, "count": 1, "tint": HERO_TINT, "range": 36.0, "lateral": 28.0, "z_start": 3},
]
const HERO_ROAD_Z := [74.0, 38.0, 4.0, -26.0, -54.0, -82.0]
const ROADSIDETREE_COUNT := 84
const ROAD_CLEARANCE_HALF_WIDTH := 4.8
const GREEN_TREE_GROUPS := ["Bark_001_2669", "Bark_2671"]

@onready var generated: Node3D = $GeneratedEnvironment
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var player: FirstPersonPlayer = $Player
@onready var pickup_root: Node3D = $Pickups
@onready var gate_anchor: Node3D = $CastleEntrance

var _height_noise := FastNoiseLite.new()
var _floor_noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _car_position := Vector3.ZERO
var _key_position := Vector3.ZERO
var _gate_position := Vector3.ZERO
var _current_objective := ""
var _detail_multimeshes: Array[MultiMesh] = []
var _forest_grass_geometry: Array[GeometryInstance3D] = []
var _tree_multimeshes: Array[MultiMesh] = []
var _tree_geometry: Array[GeometryInstance3D] = []
var _tree_geometry_ranges: Dictionary = {}
var _detail_geometry: Array[GeometryInstance3D] = []
var _detail_geometry_ranges: Dictionary = {}
var _grass_anchors: Array[Vector3] = []
var _rain: GPUParticles3D
var _moonlight: DirectionalLight3D
var _tree_collision_index := 0
var _tree_collision_bodies: Dictionary = {}
var _startup_cover_layer: CanvasLayer
var _startup_cover: ColorRect
var _startup_cover_label: Label
var _crash_radio: CrashRadio

func _enter_tree() -> void:
	# A fresh boot/F6 test starts cleanly; menu-started and continued sessions
	# retain their inventory and chapter state when this level becomes active.
	if not GameManager.session_started:
		GameManager.start_new_game()

func _ready() -> void:
	var build_started := Time.get_ticks_msec()
	_create_world_build_cover()
	player.set_gameplay_input_enabled(false)
	_rng.seed = 734212
	_height_noise.seed = 134791
	_height_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_height_noise.frequency = 0.013
	_height_noise.fractal_octaves = 4
	_height_noise.fractal_gain = 0.48
	_floor_noise.seed = 902117
	_floor_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_floor_noise.frequency = 0.027
	_floor_noise.fractal_octaves = 3
	_floor_noise.fractal_gain = 0.54
	_build_night_environment()
	_build_terrain()
	_build_world_boundary()
	_build_road()
	_place_story_props()
	_scatter_rocks()
	await _build_forest()
	_add_mud_patches()
	_build_rain()
	_setup_horror_director()
	_setup_forest_stalker()
	expanded_forest = ExpandedForest.new()
	expanded_forest.name = "ExpandedForest"
	add_child(expanded_forest)
	await expanded_forest.build(self)
	# New fields live in the existing versioned horror_flags dictionary. Old saves
	# have no expansion checkpoint and retain their inventory at the original spawn.
	if GameManager.horror_flags.has("expanded_checkpoint_z"):
		var saved_z := clampf(float(GameManager.horror_flags["expanded_checkpoint_z"]), -1030.0, -150.0)
		var saved_x := _road_center_x(saved_z)
		player.position = Vector3(saved_x, _terrain_height(saved_x, saved_z) + 0.08, saved_z)
	journey = preload("res://scripts/chapters/chapter_01/expanded_journey.gd").new()
	journey.name = "JourneyMeasurements"
	add_child(journey)
	journey.configure(self)
	_update_story_objective()
	if not SettingsManager.graphics_preset_changed.is_connected(_apply_graphics_preset):
		SettingsManager.graphics_preset_changed.connect(_apply_graphics_preset)
	if not SettingsManager.preference_changed.is_connected(_on_graphics_preference_changed):
		SettingsManager.preference_changed.connect(_on_graphics_preference_changed)
	_apply_graphics_preset(SettingsManager.get_graphics_preset())
	build_milliseconds = Time.get_ticks_msec() - build_started
	print("EXPANDED_BUILD_MS %d" % build_milliseconds)
	AudioManager.play_ambience("night_ambience", 1.7)
	AudioManager.play_ambience_layer("wind", "Ambience", -18.0, 2.2)
	var rain_volume := -24.0 if SettingsManager.get_graphics_preset() == &"low" else (-20.0 if SettingsManager.get_graphics_preset() == &"medium" else -16.0)
	AudioManager.play_ambience_layer("heavy_rain", "Ambience", rain_volume, 2.4)
	SaveManager.save_game()
	if GameManager.wake_intro_pending:
		GameManager.wake_intro_pending = false
		_play_intro_wake_fade()
	else:
		_reveal_world_after_build()

func _play_intro_wake_fade() -> void:
	player.set_gameplay_input_enabled(false)
	if is_instance_valid(_startup_cover_label):
		_startup_cover_label.text = "KHUSHI WAKES IN BLACKWOOD"
	var tween := create_tween()
	tween.tween_property(_startup_cover, "color:a", 0.0, 3.0)
	tween.tween_callback(func():
		player.set_gameplay_input_enabled(true)
		_arm_crash_radio()
		if is_instance_valid(_startup_cover_layer):
			_startup_cover_layer.queue_free()
		_startup_cover_layer = null
		_startup_cover = null
		_startup_cover_label = null
	)

func _create_world_build_cover() -> void:
	_startup_cover_layer = CanvasLayer.new()
	_startup_cover_layer.name = "ForestBuildLoadingCover"
	_startup_cover_layer.layer = 100
	add_child(_startup_cover_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	_startup_cover_layer.add_child(root)
	_startup_cover = ColorRect.new()
	_startup_cover.color = Color(0.002, 0.003, 0.007, 1.0)
	_startup_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_startup_cover)
	var logo := TextureRect.new()
	logo.texture = load("res://ui/art/the_last_vow_logo.png")
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	logo.position = Vector2(-145.0, -112.0)
	logo.size = Vector2(290.0, 170.0)
	root.add_child(logo)
	_startup_cover_label = Label.new()
	_startup_cover_label.text = "PREPARING BLACKWOOD FOREST"
	_startup_cover_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_startup_cover_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_startup_cover_label.position = Vector2(-260.0, 88.0)
	_startup_cover_label.size = Vector2(520.0, 36.0)
	_startup_cover_label.add_theme_font_size_override("font_size", 17)
	_startup_cover_label.add_theme_color_override("font_color", Color(0.78, 0.74, 0.66))
	root.add_child(_startup_cover_label)

func _reveal_world_after_build() -> void:
	var tween := create_tween()
	tween.tween_property(_startup_cover, "color:a", 0.0, 0.85)
	tween.tween_callback(func():
		player.set_gameplay_input_enabled(true)
		_arm_crash_radio()
		if is_instance_valid(_startup_cover_layer):
			_startup_cover_layer.queue_free()
		_startup_cover_layer = null
		_startup_cover = null
		_startup_cover_label = null
	)

func _process(_delta: float) -> void:
	_update_story_objective()

func _update_story_objective() -> void:
	var objective: String
	if GameManager.has_item("medical_kit") and GameManager.has_item("flashlight"):
		GameManager.horror_flags["expanded_wreck_equipped"] = true
	if not GameManager.has_item("flashlight"):
		objective = "Search the wreck for a flashlight."
	elif not GameManager.has_item("medical_kit") and not GameManager.horror_flags.has("expanded_wreck_equipped") and not GameManager.has_item("castle_key"):
		objective = "Search the wreck for a medical kit."
	elif not GameManager.has_item("castle_key"):
		if not GameManager.horror_flags.has("expanded_cabin_map"):
			objective = "Follow the forest trail and investigate the abandoned survey cabin."
		elif not GameManager.horror_flags.has("expanded_checkpoint_log"):
			objective = "Find the quarantine checkpoint and its forest detour."
		elif not GameManager.horror_flags.has("expanded_crossroads"):
			objective = "Reach the four paths and follow the survey line marker."
		elif not GameManager.horror_flags.has("expanded_key_trail"):
			objective = "Read the keeper's last note beyond the quarantine zone."
		else:
			objective = "Search beyond the survey shelter for the castle key."
	elif player.global_position.distance_to(_gate_position) >= 38.0:
		objective = "Follow the old road to Blackwood Castle."
	else:
		objective = "Unlock the Blackwood entrance and cross the gate."
	_set_objective(objective)

func _build_night_environment() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.006, 0.009, 0.016)
	sky_material.sky_horizon_color = Color(0.025, 0.035, 0.052)
	sky_material.ground_bottom_color = Color(0.002, 0.003, 0.006)
	sky_material.ground_horizon_color = Color(0.018, 0.026, 0.04)
	sky_material.sun_angle_max = 4.0
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.11, 0.13, 0.19)
	environment.ambient_light_energy = 0.18
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.82
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_light_color = Color(0.025, 0.036, 0.055)
	environment.fog_density = 0.019
	environment.fog_aerial_perspective = 0.72
	environment.fog_sky_affect = 0.28
	environment.fog_sun_scatter = 0.08
	world_environment.environment = environment
	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.rotation_degrees = Vector3(-42, -28, 0)
	moon.light_color = Color(0.74, 0.82, 0.98)
	moon.light_energy = 0.42
	moon.shadow_enabled = true
	moon.shadow_opacity = 0.52
	moon.directional_shadow_max_distance = 72.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(moon)
	_moonlight = moon

func _terrain_height(x: float, z: float) -> float:
	var broad := _height_noise.get_noise_2d(x, z) * 3.0
	var ridge := sin(x * 0.035 + z * 0.012) * 0.72 + sin(z * 0.047 - x * 0.018) * 0.43
	var road_distance := absf(x - _road_center_x(z))
	var ditch := exp(-pow((road_distance - 4.5) / 1.1, 2.0)) * 0.48
	var road_cut := (1.0 - smoothstep(2.0, 4.5, road_distance)) * 0.4
	# Visible, collidable ravine banks guide the extension without invisible walls.
	var bank := 0.0
	if z < ExpandedRoute.JOIN_Z:
		var trail_distance := absf(x - ExpandedRoute.trail_x(z, Callable(self, "_road_center_x")))
		bank = smoothstep(14.0, 20.0, minf(road_distance, trail_distance)) * 12.0 * smoothstep(0.0, 35.0, ExpandedRoute.JOIN_Z - z)
	return broad + ridge - ditch - road_cut + bank

func _road_center_x(z: float) -> float:
	if z < ExpandedRoute.JOIN_Z:
		return ExpandedRoute.road_x(z)
	var travel := 112.0 - z
	var winding := 54.0 * sin(travel * 0.046) + 8.5 * sin(travel * 0.118)
	if z < -70.0:
		winding *= smoothstep(-111.0, -70.0, z)
	return winding

func _build_terrain() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := WORLD_HALF * 2.0 / float(TERRAIN_CELLS)
	var height_samples := PackedFloat32Array()
	for iz in TERRAIN_CELLS + 1:
		for ix in TERRAIN_CELLS + 1:
			var sample_x := -WORLD_HALF + float(ix) * step
			var sample_z := -WORLD_HALF + float(iz) * step
			height_samples.append(_terrain_height(sample_x, sample_z))
	for iz in TERRAIN_CELLS:
		for ix in TERRAIN_CELLS:
			var x0 := -WORLD_HALF + float(ix) * step
			var x1 := x0 + step
			var z0 := -WORLD_HALF + float(iz) * step
			var z1 := z0 + step
			var row := iz * (TERRAIN_CELLS + 1)
			var a := Vector3(x0, height_samples[row + ix], z0)
			var b := Vector3(x1, height_samples[row + ix + 1], z0)
			var c := Vector3(x0, height_samples[row + TERRAIN_CELLS + 1 + ix], z1)
			var d := Vector3(x1, height_samples[row + TERRAIN_CELLS + 2 + ix], z1)
			var color_a := _forest_floor_tint(a.x, a.z)
			var color_b := _forest_floor_tint(b.x, b.z)
			var color_c := _forest_floor_tint(c.x, c.z)
			var color_d := _forest_floor_tint(d.x, d.z)
			_add_colored_vertex(surface, a, Vector2(float(ix) / TERRAIN_CELLS, float(iz) / TERRAIN_CELLS), color_a)
			_add_colored_vertex(surface, c, Vector2(float(ix) / TERRAIN_CELLS, float(iz + 1) / TERRAIN_CELLS), color_c)
			_add_colored_vertex(surface, b, Vector2(float(ix + 1) / TERRAIN_CELLS, float(iz) / TERRAIN_CELLS), color_b)
			_add_colored_vertex(surface, b, Vector2(float(ix + 1) / TERRAIN_CELLS, float(iz) / TERRAIN_CELLS), color_b)
			_add_colored_vertex(surface, c, Vector2(float(ix) / TERRAIN_CELLS, float(iz + 1) / TERRAIN_CELLS), color_c)
			_add_colored_vertex(surface, d, Vector2(float(ix + 1) / TERRAIN_CELLS, float(iz + 1) / TERRAIN_CELLS), color_d)
	surface.generate_normals()
	var terrain_mesh := surface.commit()
	var soil := SOIL_MATERIAL.duplicate() as StandardMaterial3D
	soil.albedo_color = Color(0.88, 0.85, 0.78, 1.0)
	soil.uv1_scale = Vector3(56, 56, 1)
	soil.cull_mode = BaseMaterial3D.CULL_DISABLED
	soil.vertex_color_use_as_albedo = true
	soil.vertex_color_is_srgb = false
	var terrain_visual := MeshInstance3D.new()
	terrain_visual.name = "UnevenForestSoil"
	terrain_visual.mesh = terrain_mesh
	terrain_visual.material_override = soil
	terrain_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	generated.add_child(terrain_visual)
	var terrain_body := StaticBody3D.new()
	terrain_body.name = "TerrainCollision"
	var collision := CollisionShape3D.new()
	var height_map := HeightMapShape3D.new()
	height_map.map_width = TERRAIN_CELLS + 1
	height_map.map_depth = TERRAIN_CELLS + 1
	height_map.map_data = height_samples
	collision.shape = height_map
	collision.scale = Vector3(step, 1.0, step)
	terrain_body.add_child(collision)
	generated.add_child(terrain_body)

func _forest_floor_tint(x: float, z: float) -> Color:
	var broad := _floor_noise.get_noise_2d(x, z)
	var mottling := _floor_noise.get_noise_2d(x * 2.4 + 217.0, z * 2.4 - 83.0)
	var moss_amount := clampf((broad + 0.1) * 0.34, 0.0, 0.26)
	var ground := Color(0.73, 0.65, 0.52).lerp(Color(0.58, 0.69, 0.47), moss_amount)
	if mottling < -0.48:
		ground = ground.lerp(Color(0.55, 0.59, 0.58), 0.12)
	var brightness := 0.96 + absf(mottling) * 0.05
	return ground * brightness

func _build_world_boundary() -> void:
	# Invisible, overlapping wall segments close the finite terrain edge while
	# leaving the story road, pickups, forest and castle entrance untouched.
	var boundary := StaticBody3D.new()
	boundary.name = "WorldBoundaryCollision"
	boundary.collision_layer = 1
	boundary.collision_mask = 1
	generated.add_child(boundary)
	var segment_count := 10
	var segment_length := WORLD_HALF * 2.0 / float(segment_count)
	var wall_center := WORLD_HALF - 1.3
	var wall_thickness := 2.6
	var wall_height := 14.0
	for segment in segment_count:
		var along := -WORLD_HALF + (float(segment) + 0.5) * segment_length
		for side in [-1.0, 1.0]:
			var x: float = side * wall_center
			_add_world_boundary_segment(boundary, Vector3(x, 0.0, along), Vector3(wall_thickness, wall_height, segment_length + 0.45), x, along, wall_height)
			var z: float = side * wall_center
			if side > 0.0:
				_add_world_boundary_segment(boundary, Vector3(along, 0.0, z), Vector3(segment_length + 0.45, wall_height, wall_thickness), along, z, wall_height)

func _add_world_boundary_segment(boundary: StaticBody3D, position: Vector3, size: Vector3, sample_x: float, sample_z: float, wall_height: float) -> void:
	var shape_node := CollisionShape3D.new()
	shape_node.name = "BoundaryWall"
	var box := BoxShape3D.new()
	box.size = size
	shape_node.shape = box
	position.y = _terrain_height(sample_x, sample_z) + wall_height * 0.5 - 2.0
	shape_node.position = position
	boundary.add_child(shape_node)

func _build_road() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sample_count := 190
	var centers: Array[Vector3] = []
	for i in sample_count + 1:
		var z := 112.0 - float(i) * 224.0 / sample_count
		var x := _road_center_x(z)
		var y := _terrain_height(x, z) + 0.035
		var center := Vector3(x, y, z)
		centers.append(center)
	var road_sides: Array[Vector3] = []
	var road_distance: Array[float] = [0.0]
	for i in sample_count + 1:
		var previous := centers[maxi(i - 1, 0)]
		var next := centers[mini(i + 1, sample_count)]
		var tangent := (next - previous).normalized()
		road_sides.append(Vector3(tangent.z, 0, -tangent.x).normalized())
		if i < sample_count:
			road_distance.append(road_distance[i] + centers[i].distance_to(centers[i + 1]))
	for i in sample_count:
		var c0 := centers[i]
		var c1 := centers[i + 1]
		var half_width := 2.7
		var l0 := c0 - road_sides[i] * half_width
		var r0 := c0 + road_sides[i] * half_width
		var l1 := c1 - road_sides[i + 1] * half_width
		var r1 := c1 + road_sides[i + 1] * half_width
		l0.y = _terrain_height(l0.x, l0.z) + 0.035
		r0.y = _terrain_height(r0.x, r0.z) + 0.035
		l1.y = _terrain_height(l1.x, l1.z) + 0.035
		r1.y = _terrain_height(r1.x, r1.z) + 0.035
		var u0 := road_distance[i] / 0.9
		var u1 := road_distance[i + 1] / 0.9
		_add_vertex(surface, l0, Vector2(0.0, u0))
		_add_vertex(surface, l1, Vector2(0.0, u1))
		_add_vertex(surface, r0, Vector2(6.0, u0))
		_add_vertex(surface, r0, Vector2(6.0, u0))
		_add_vertex(surface, l1, Vector2(0.0, u1))
		_add_vertex(surface, r1, Vector2(6.0, u1))
	surface.generate_normals()
	var road_material := StandardMaterial3D.new()
	road_material.albedo_texture = GRAVEL_TEXTURE
	road_material.albedo_color = Color(0.43, 0.34, 0.26, 1.0)
	road_material.roughness = 0.84
	road_material.metallic = 0.0
	road_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	road_material.uv1_scale = Vector3.ONE
	road_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var road := MeshInstance3D.new()
	road.name = "WindingGravelRoad"
	road.mesh = surface.commit()
	road.material_override = road_material
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	generated.add_child(road)
	_build_road_shoulder(centers, road_sides, road_distance)
	_build_tire_marks()

func _build_road_shoulder(centers: Array[Vector3], road_sides: Array[Vector3], road_distance: Array[float]) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sample_count := centers.size() - 1
	for side_sign in [-1.0, 1.0]:
		var side := float(side_sign)
		for i in sample_count:
			var inner := 2.55
			var outer := 6.8
			var c0 := centers[i]
			var c1 := centers[i + 1]
			var inner_0: Vector3 = c0 + road_sides[i] * inner * side
			var outer_0: Vector3 = c0 + road_sides[i] * outer * side
			var inner_1: Vector3 = c1 + road_sides[i + 1] * inner * side
			var outer_1: Vector3 = c1 + road_sides[i + 1] * outer * side
			inner_0.y = _terrain_height(inner_0.x, inner_0.z) + 0.026
			inner_1.y = _terrain_height(inner_1.x, inner_1.z) + 0.026
			outer_0.y = _terrain_height(outer_0.x, outer_0.z) + 0.012
			outer_1.y = _terrain_height(outer_1.x, outer_1.z) + 0.012
			var u0 := road_distance[i] / 0.9
			var u1 := road_distance[i + 1] / 0.9
			var solid := Color(0.72, 0.71, 0.68, 0.78)
			var faded := Color(0.72, 0.71, 0.68, 0.0)
			_add_colored_vertex(surface, inner_0, Vector2(0.0, u0), solid)
			_add_colored_vertex(surface, inner_1, Vector2(0.0, u1), solid)
			_add_colored_vertex(surface, outer_0, Vector2(1.4, u0), faded)
			_add_colored_vertex(surface, outer_0, Vector2(1.4, u0), faded)
			_add_colored_vertex(surface, inner_1, Vector2(0.0, u1), solid)
			_add_colored_vertex(surface, outer_1, Vector2(1.4, u1), faded)
	surface.generate_normals()
	var shoulder_material := SOIL_MATERIAL.duplicate() as StandardMaterial3D
	shoulder_material.roughness = 1.0
	shoulder_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shoulder_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	shoulder_material.vertex_color_use_as_albedo = true
	shoulder_material.vertex_color_is_srgb = false
	shoulder_material.uv1_scale = Vector3.ONE
	var shoulder := MeshInstance3D.new()
	shoulder.name = "GravelShoulder"
	shoulder.mesh = surface.commit()
	shoulder.material_override = shoulder_material
	shoulder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	generated.add_child(shoulder)

func _build_tire_marks() -> void:
	var mark_material := MUD_MATERIAL.duplicate() as StandardMaterial3D
	mark_material.albedo_color = Color(0.42, 0.34, 0.27, 1.0)
	mark_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mark_material.roughness = 0.72
	for track_side in [-1.0, 1.0]:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var previous_left := Vector3.ZERO
		var previous_right := Vector3.ZERO
		for i in 211:
			var z := 108.0 - float(i) * 210.0 / 210.0
			var center_x: float = _road_center_x(z) + float(track_side) * 0.88
			var tangent := Vector3(_road_center_x(z - 0.3) - _road_center_x(z + 0.3), 0.0, 1.0).normalized()
			var side := Vector3(tangent.z, 0.0, -tangent.x).normalized() * 0.11
			var left := Vector3(center_x - side.x, _terrain_height(center_x - side.x, z) + 0.05, z - side.z)
			var right := Vector3(center_x + side.x, _terrain_height(center_x + side.x, z) + 0.05, z + side.z)
			if i > 0:
				_add_vertex(surface, previous_left, Vector2(0, float(i - 1) / 6.0))
				_add_vertex(surface, left, Vector2(0, float(i) / 6.0))
				_add_vertex(surface, previous_right, Vector2(1, float(i - 1) / 6.0))
				_add_vertex(surface, previous_right, Vector2(1, float(i - 1) / 6.0))
				_add_vertex(surface, left, Vector2(0, float(i) / 6.0))
				_add_vertex(surface, right, Vector2(1, float(i) / 6.0))
			previous_left = left
			previous_right = right
		surface.generate_normals()
		var mark := MeshInstance3D.new()
		mark.name = "WornTireTrack_%s" % str(track_side)
		mark.mesh = surface.commit()
		mark.material_override = mark_material
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		generated.add_child(mark)

func _add_vertex(surface: SurfaceTool, point: Vector3, uv: Vector2) -> void:
	surface.set_uv(uv)
	surface.add_vertex(point)

func _add_colored_vertex(surface: SurfaceTool, point: Vector3, uv: Vector2, color: Color) -> void:
	surface.set_uv(uv)
	surface.set_color(color)
	surface.add_vertex(point)

func _arm_crash_radio() -> void:
	if is_instance_valid(_crash_radio):
		_crash_radio.arm_automatic_broadcast()

func _place_story_props() -> void:
	var crash_z := 96.0
	# Keep the wreck on the gravel shoulder so it frames the opening without
	# blocking the full-width route from the spawn toward Blackwood.
	var crash_x := _road_center_x(crash_z) + 6.5
	_car_position = Vector3(crash_x, _terrain_height(crash_x, crash_z), crash_z)
	var car := CAR_SCENE.instantiate()
	car.name = "KhushiCrashSiteCar"
	car.position = _car_position
	car.rotation = _fit_car_to_ground(crash_x, crash_z, deg_to_rad(24.0), 4.25, 1.72)
	_crash_radio = CRASH_RADIO_SCENE.instantiate() as CrashRadio
	_crash_radio.configure(player)
	car.add_child(_crash_radio)
	generated.add_child(car)
	var failing_light := OmniLight3D.new()
	failing_light.name = "DamagedTailLightGlow"
	failing_light.position = _car_position + Vector3(0.0, 0.62, 2.45)
	failing_light.light_color = Color(0.78, 0.12, 0.06)
	failing_light.light_energy = 0.24
	failing_light.omni_range = 4.2
	failing_light.shadow_enabled = false
	generated.add_child(failing_light)
	var start_z := 99.0
	var start_x := _road_center_x(start_z) + 1.8
	player.position = Vector3(start_x, _terrain_height(start_x, start_z) + 0.04, start_z)
	player.rotation.y = atan2(-(crash_x - start_x), -(crash_z - start_z))
	if not GameManager.has_item("flashlight"):
		var flashlight := FLASHLIGHT_PICKUP.instantiate()
		flashlight.name = "FlashlightByWreck"
		flashlight.position = _car_position + Vector3(0.0, 0.5, 0.0)
		pickup_root.add_child(flashlight)
	if not GameManager.has_item("medical_kit"):
		var medkit := MEDICAL_KIT_PICKUP.instantiate()
		medkit.name = "MedicalKitBesideWreck"
		var medkit_x := crash_x + 1.6
		var medkit_z := crash_z + 2.4
		medkit.position = Vector3(medkit_x, _terrain_height(medkit_x, medkit_z), medkit_z)
		pickup_root.add_child(medkit)
	var key_z := -1085.0
	var key_x := _road_center_x(key_z) + 7.0
	_key_position = Vector3(key_x, _terrain_height(key_x, key_z) + 0.015, key_z)
	if not GameManager.has_item("castle_key"):
		var key := KEY_PICKUP.instantiate()
		key.name = "CastleKeyOnMossyRock"
		key.position = _key_position
		pickup_root.add_child(key)
	var gate_z: float = ExpandedRoute.END_Z
	_gate_position = Vector3(_road_center_x(gate_z), _terrain_height(_road_center_x(gate_z), gate_z), gate_z)
	gate_anchor.position = _gate_position
	gate_anchor.rotation.y = 0.0
	var gate := CASTLE_GATE.instantiate() as CastleEntranceGate
	gate.name = "BlackwoodCastleEntrance"
	gate_anchor.add_child(gate)
	gate.unlocked.connect(HorrorDirector.on_castle_gate_unlocked)
	gate.gate_opened.connect(HorrorDirector.on_castle_gate_opened)
	_build_gate_side_barriers()
	var castle_path := "res://assets/mobile/Hohenzollern_Castle_mobile_lod.glb" if OS.has_feature("mobile") else "res://assets/Hohenzollern_Castle_(blend)/Hohenzollern_Castle.blend"
	var castle_scene := load(castle_path) as PackedScene
	if castle_scene != null:
		var distant_castle := castle_scene.instantiate() as Node3D
		distant_castle.name = "DistantBlackwoodCastleSilhouette"
		var castle_scale := 0.27
		distant_castle.scale = Vector3.ONE * castle_scale
		distant_castle.position = Vector3(
			_gate_position.x + 10.3 * castle_scale,
			_gate_position.y + 20.73978 * castle_scale,
			_gate_position.z - 64.0 - 6.26 * castle_scale
		)
		generated.add_child(distant_castle)
		var silhouette_material := StandardMaterial3D.new()
		silhouette_material.albedo_color = Color(0.105, 0.125, 0.15, 1)
		silhouette_material.roughness = 1.0
		var silhouette_meshes: Array[MeshInstance3D] = []
		_collect_meshes(distant_castle, silhouette_meshes)
		var castle_inverse := distant_castle.global_transform.affine_inverse()
		var castle_builder := SurfaceTool.new()
		castle_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for silhouette_mesh in silhouette_meshes:
			if silhouette_mesh.mesh == null:
				continue
			var relative_transform := castle_inverse * silhouette_mesh.global_transform
			for surface_index in silhouette_mesh.mesh.get_surface_count():
				if silhouette_mesh.mesh.surface_get_primitive_type(surface_index) == Mesh.PRIMITIVE_TRIANGLES:
					castle_builder.append_from(silhouette_mesh.mesh, surface_index, relative_transform)
		var merged_castle_mesh := MeshInstance3D.new()
		merged_castle_mesh.name = "MergedDistantCastleSilhouette"
		merged_castle_mesh.mesh = castle_builder.commit()
		merged_castle_mesh.material_override = silhouette_material
		merged_castle_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for child in distant_castle.get_children():
			child.queue_free()
		distant_castle.add_child(merged_castle_mesh)
	var roadside_pool := OmniLight3D.new()
	roadside_pool.name = "FaintWreckLightPool"
	roadside_pool.position = Vector3(crash_x, _car_position.y + 0.3, crash_z)
	roadside_pool.light_color = Color(0.42, 0.36, 0.31)
	roadside_pool.light_energy = 0.18
	roadside_pool.omni_range = 5.6
	roadside_pool.shadow_enabled = false
	generated.add_child(roadside_pool)

func _build_gate_side_barriers() -> void:
	# Scene-local collision panels and the original rock variants close the easy
	# shoulder bypasses while leaving the gate's 7.8 m entrance clear.
	var barrier_body := StaticBody3D.new()
	barrier_body.name = "CastleRoadsideBarrierCollision"
	barrier_body.collision_layer = 1
	barrier_body.collision_mask = 1
	generated.add_child(barrier_body)
	_add_castle_boundary_walls(barrier_body)
	var rock_indices := [4, 11, 18, 27, 34, 42, 51, 63]
	for side in [-1.0, 1.0]:
		var barrier_side: float = float(side)
		for index in rock_indices.size():
			var x: float = barrier_side * (5.8 + float(index) * 3.35)
			var z: float = _gate_position.z + 3.0
			var y: float = _terrain_height(x, z)
			var rock_scene := load("res://scenes/environment/rocks/rock_%02d.tscn" % rock_indices[index]) as PackedScene
			if rock_scene != null:
				var rock := rock_scene.instantiate()
				rock.name = "CastleApproachBarrierRock_%s_%02d" % ["L" if barrier_side < 0.0 else "R", index]
				rock.position = Vector3(x, y, z)
				rock.rotation = Vector3(0.22 * sin(float(index) * 1.17), float(index) * 0.61 + barrier_side * 0.27, 0.24 * cos(float(index) * 0.83))
				rock.scale = Vector3.ONE * 1.8
				generated.add_child(rock)
				_disable_embedded_collision(rock)
				_tint_rock_surfaces(rock, index + 2)
				_snap_prop_to_terrain(rock, x, z, 0.04)
				_set_prop_visibility_range(rock, 78.0)
			var collision := CollisionShape3D.new()
			collision.name = "BarrierRockCollision_%s_%02d" % ["L" if barrier_side < 0.0 else "R", index]
			var shape := BoxShape3D.new()
			shape.size = Vector3(3.6, 2.6, 2.1)
			collision.shape = shape
			collision.position = Vector3(x, y + 1.25, z)
			barrier_body.add_child(collision)

func _add_castle_boundary_walls(barrier_body: StaticBody3D) -> void:
	# Two short, textured retaining walls visibly continue from the gate pillars.
	# Mesh sections merge by side for two environment draws; collision stays simple.
	var stone_material := load("res://materials/blackwood_gate_stone.tres").duplicate() as StandardMaterial3D
	stone_material.uv1_scale = Vector3(2.5, 1.7, 1.0)
	for side in [-1.0, 1.0]:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var z := _gate_position.z + 0.25
		for segment in 4:
			var center_x := _gate_position.x + float(side) * (8.45 + float(segment) * 6.0)
			var base_y := _terrain_height(center_x, z)
			_append_gate_wall_box(surface, Vector3(6.3, 2.6, 0.72), Vector3(center_x, base_y + 1.3, z))
			_append_gate_wall_box(surface, Vector3(0.78, 3.5, 0.92), Vector3(center_x - float(side) * 3.0, base_y + 1.75, z))
			var collision := CollisionShape3D.new()
			collision.name = "CastleWallCollision_%s_%02d" % ["L" if float(side) < 0.0 else "R", segment]
			var box := BoxShape3D.new()
			box.size = Vector3(6.35, 2.75, 0.82)
			collision.shape = box
			collision.position = Vector3(center_x, base_y + 1.33, z)
			barrier_body.add_child(collision)
		var wall_mesh := MeshInstance3D.new()
		wall_mesh.name = "BlackwoodBoundaryWall_%s" % ("Left" if float(side) < 0.0 else "Right")
		wall_mesh.mesh = surface.commit()
		wall_mesh.material_override = stone_material
		wall_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		generated.add_child(wall_mesh)

func _append_gate_wall_box(surface: SurfaceTool, size: Vector3, center: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = size
	surface.append_from(box, 0, Transform3D(Basis.IDENTITY, center))

func _build_forest() -> void:
	# Deterministic start-site ring: all seven stylized source variants appear around
	# Khushi and the wreck before the broad forest scatter is generated.
	for source_index in TREE_SOURCES.size():
		var start_source: Dictionary = TREE_SOURCES[source_index]
		var start_trees := _make_start_tree_transforms(2, source_index)
		await _instance_tree_batch(start_source, start_trees, 210.0, start_trees.size(), false)
	var roadside_trees := _make_roadside_tree_transforms(ROADSIDETREE_COUNT)
	var roadside_index := 0
	for source_data in TREE_SOURCES:
		var placements: Array[Transform3D] = []
		var extra_count := int(ROADSIDETREE_COUNT / TREE_SOURCES.size())
		for _i in extra_count:
			placements.append(roadside_trees[roadside_index])
			roadside_index += 1
		var scattered := _make_scatter_transforms(int(source_data["count"]), 7.0, 0.9, 1.48, true)
		for anchor_index in range(0, scattered.size(), 4):
			_grass_anchors.append(scattered[anchor_index].origin)
		placements.append_array(scattered)
		await _instance_tree_batch(source_data, placements, 210.0, placements.size(), false)
	for source_data in HERO_TREE_SOURCES:
		var heroes := _make_hero_transforms(int(source_data["count"]), int(source_data["z_start"]), float(source_data["lateral"]))
		await _instance_tree_batch(source_data, heroes, float(source_data["range"]), heroes.size(), true)
	var bushes := _make_scatter_transforms(430, 5.6, 0.82, 1.42, false)
	bushes.append_array(_make_roadside_cluster_transforms(110, 4, 0.82, 1.35, 5.0, 8.8))
	await _add_multimesh_scene(BUSH_SCENE, bushes, "ForestBushes", 42.0, true)
	# One authored grass type across the forest floor. Scatter is built before play
	# starts, then spatially batched so density does not pop in around the player.
	_add_visible_forest_floor_grass()
	var green_tree_source := LOW_POLY_FOLIAGE_SOURCE.instantiate()
	_add_selected_green_tree_batches(green_tree_source)
	green_tree_source.free()
	await _add_fallen_branches()

func _instance_tree_batch(source_data: Dictionary, placements: Array[Transform3D], range_end: float, collision_count: int, hero: bool) -> void:
	if placements.is_empty():
		return
	var source_path: String = source_data["path"]
	var packed := load(source_path) as PackedScene
	if packed == null:
		push_warning("Chapter 1 tree asset did not load: " + source_path)
		return
	var probe := packed.instantiate() as Node3D
	if probe == null:
		return
	if probe is SingleTreeAsset:
		var tree_probe := probe as SingleTreeAsset
		tree_probe.tree_node_name = str(source_data["node"])
		tree_probe.model_scale = float(source_data["scale"])
		# Build the extraction wrapper off-tree so temporary imported materials never
		# register as renderer instances; only the repaired MultiMesh copies render.
		tree_probe._ready()
	var mesh_nodes: Array[MeshInstance3D] = []
	_collect_meshes(probe, mesh_nodes)
	var local_bounds := _grounding_bounds(mesh_nodes, probe)
	var normalization := 1.0
	if source_data.has("height") and local_bounds.size.y > 0.001:
		normalization = float(source_data["height"]) / local_bounds.size.y
	var normalizing_offset := Vector3(-local_bounds.get_center().x, -local_bounds.position.y, -local_bounds.get_center().z) * normalization
	var normalize_transform := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * normalization), normalizing_offset)
	var normalized_fallback_base := (normalize_transform * Vector3(0.0, local_bounds.position.y, 0.0)).y
	var trunk_base_y := _tree_trunk_base_y(mesh_nodes, probe, normalize_transform, normalized_fallback_base)
	var collision_height := clampf(local_bounds.size.y * normalization * 0.78, 1.8, 6.0)
	for instance_id in placements.size():
		placements[instance_id] = _shift_tree_footprint_clear_of_road(placements[instance_id], mesh_nodes, probe, normalize_transform)
	var tint: Color = source_data.get("tint", STYLIZED_TINT)
	if hero:
		for instance_id in placements.size():
			var placement := placements[instance_id]
			var instance_scale := placement.basis.get_scale().y
			placement.origin.y = _lowest_trunk_ground(placement.origin.x, placement.origin.z, instance_scale) - 0.30 * instance_scale - trunk_base_y * instance_scale
			placements[instance_id] = placement
			var tree_root := Node3D.new()
			tree_root.name = "HeroTree_%s_%02d" % [source_path.get_file().get_basename(), instance_id]
			tree_root.transform = placement
			for mesh_node in mesh_nodes:
				if mesh_node.mesh == null:
					continue
				var visual := MeshInstance3D.new()
				visual.name = mesh_node.name
				visual.mesh = _mesh_with_active_materials(mesh_node, true, tint)
				visual.transform = normalize_transform * _relative_transform_to_root(probe, mesh_node)
				visual.visibility_range_end = range_end
				visual.visibility_range_end_margin = 8.0
				visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tree_root.add_child(visual)
				_tree_geometry.append(visual)
				_tree_geometry_ranges[visual.get_instance_id()] = range_end
			generated.add_child(tree_root)
		probe.free()
		_add_tree_collisions(placements, collision_count, collision_height)
		return
	for mesh_node in mesh_nodes:
		if mesh_node.mesh == null:
			continue
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = _mesh_with_active_materials(mesh_node, true, tint)
		_debug_missing_mesh_materials(multimesh.mesh, "tree:%s:%s" % [source_data.get("path", ""), mesh_node.name])
		multimesh.instance_count = placements.size()
		var relative_mesh := normalize_transform * _relative_transform_to_root(probe, mesh_node)
		for instance_id in placements.size():
			var placement := placements[instance_id]
			var instance_scale := placement.basis.get_scale().y
			placement.origin.y = _lowest_trunk_ground(placement.origin.x, placement.origin.z, instance_scale) - 0.30 * instance_scale - trunk_base_y * instance_scale
			placements[instance_id] = placement
			multimesh.set_instance_transform(instance_id, placement * relative_mesh)
		var batch := MultiMeshInstance3D.new()
		batch.name = "%s_%s" % [source_path.get_file().get_basename(), mesh_node.name]
		batch.multimesh = multimesh
		batch.custom_aabb = AABB(Vector3(-WORLD_HALF, -12, -WORLD_HALF), Vector3(WORLD_HALF * 2, 48, WORLD_HALF * 2))
		batch.visibility_range_end = range_end
		batch.visibility_range_end_margin = 10.0
		var mesh_name := mesh_node.name.to_lower()
		var casts_shadow := (not hero) and (mesh_name.contains("bark") or mesh_name.contains("trunk"))
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		generated.add_child(batch)
		_tree_geometry.append(batch)
		_tree_geometry_ranges[batch.get_instance_id()] = range_end
		if collision_count > 0 and not hero:
			_tree_multimeshes.append(multimesh)
	probe.free()
	_add_tree_collisions(placements, collision_count, collision_height)

func _tree_trunk_base_y(meshes: Array[MeshInstance3D], source_root: Node3D, normalize_transform: Transform3D, fallback_y: float) -> float:
	var trunk_meshes: Array[MeshInstance3D] = []
	for mesh_node in meshes:
		var mesh_name := mesh_node.name.to_lower()
		if mesh_node.mesh != null and (mesh_name.contains("trunk") or mesh_name.contains("bark")):
			trunk_meshes.append(mesh_node)
	var generic_tree := trunk_meshes.is_empty()
	if generic_tree:
		# Scanned tree imports use generic mesh names; inspect the narrow central
		# column of the normalized model rather than anchoring to a root tip.
		trunk_meshes = meshes
	var lowest_trunk := INF
	var combined_bounds := AABB()
	var has_combined_bounds := false
	if generic_tree:
		combined_bounds = _mesh_bounds_with_transform(_grounding_bounds(meshes, source_root), normalize_transform)
		has_combined_bounds = true
	for mesh_node in trunk_meshes:
		if mesh_node.mesh == null:
			continue
		var relative := normalize_transform * _relative_transform_to_root(source_root, mesh_node)
		var transformed_bounds := _mesh_bounds_with_transform(mesh_node.mesh.get_aabb(), relative)
		var trunk_center := Vector3.ZERO if generic_tree else transformed_bounds.get_center()
		# Bark meshes include long surface roots. Anchor on the central trunk column
		# so root tips do not pull the visible trunk base up out of the terrain.
		var width := minf(combined_bounds.size.x, combined_bounds.size.z) if has_combined_bounds else minf(transformed_bounds.size.x, transformed_bounds.size.z)
		var central_radius := maxf(0.12, width * (0.08 if generic_tree else 0.10))
		for surface_index in mesh_node.mesh.get_surface_count():
			var arrays := mesh_node.mesh.surface_get_arrays(surface_index)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for vertex in vertices:
				var point := relative * vertex
				if Vector2(point.x - trunk_center.x, point.z - trunk_center.z).length() <= central_radius:
					lowest_trunk = minf(lowest_trunk, point.y)
	return fallback_y if not is_finite(lowest_trunk) else lowest_trunk

func _mesh_bounds_with_transform(bounds: AABB, transform: Transform3D) -> AABB:
	var result := AABB()
	var first := true
	for corner in _aabb_corners(bounds):
		var point := transform * corner
		if first:
			result = AABB(point, Vector3.ZERO)
			first = false
		else:
			result = result.expand(point)
	return result

func _shift_tree_footprint_clear_of_road(placement: Transform3D, meshes: Array[MeshInstance3D], source_root: Node3D, normalize_transform: Transform3D) -> Transform3D:
	var side := signf(placement.origin.x - _road_center_x(placement.origin.z))
	if is_zero_approx(side):
		side = 1.0
	var required_shift := 0.0
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	const ROAD_CLEARANCE := ROAD_CLEARANCE_HALF_WIDTH
	for mesh_node in meshes:
		if mesh_node.mesh == null:
			continue
		var relative := normalize_transform * _relative_transform_to_root(source_root, mesh_node)
		for corner in _aabb_corners(mesh_node.mesh.get_aabb()):
			var world_point := placement.origin + placement.basis * (relative * corner)
			min_x = minf(min_x, world_point.x)
			max_x = maxf(max_x, world_point.x)
			min_z = minf(min_z, world_point.z)
			max_z = maxf(max_z, world_point.z)
	if is_finite(min_x):
		var sample_z := min_z
		while sample_z <= max_z:
			var road_center := _road_center_x(sample_z)
			if side > 0.0:
				required_shift = maxf(required_shift, road_center + ROAD_CLEARANCE - min_x)
			else:
				required_shift = minf(required_shift, road_center - ROAD_CLEARANCE - max_x)
			sample_z += 0.5
	placement.origin.x += required_shift
	return placement

func _lowest_trunk_ground(x: float, z: float, instance_scale: float) -> float:
	var radius := maxf(0.35, 0.42 * instance_scale)
	var lowest := _terrain_height(x, z)
	for offset in [Vector2(radius, 0), Vector2(-radius, 0), Vector2(0, radius), Vector2(0, -radius)]:
		lowest = minf(lowest, _terrain_height(x + offset.x, z + offset.y))
	return lowest

func _make_start_tree_transforms(count: int, variant_index: int) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var z_offsets := [-12.0, -9.0, -6.0, -3.0, 3.0, 6.0, 9.0]
	for slot in count:
		var site := variant_index * count + slot
		var band := int(site / 2)
		var side := -1.0 if site % 2 == 0 else 1.0
		var z := 99.0 + float(z_offsets[band])
		var x := _road_center_x(z) + side * 12.5
		var scale := _rng.randf_range(0.9, 1.18)
		var yaw := _rng.randf_range(-PI, PI)
		result.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), Vector3(x, _terrain_height(x, z) - 0.04, z)))
		_grass_anchors.append(Vector3(x, _terrain_height(x, z), z))
	return result

func _make_roadside_tree_transforms(count: int) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for index in count:
		var progress := (float(index) + 0.5) / float(count)
		var z := lerpf(84.0, -88.0, progress)
		var side := -1.0 if index % 2 == 0 else 1.0
		var x := _road_center_x(z) + side * _rng.randf_range(12.5, 15.0)
		# Keep near-path trees tall after model normalization without oversized roots.
		var scale := _rng.randf_range(0.82, 1.15)
		var yaw := _rng.randf_range(-PI, PI)
		result.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), Vector3(x, _terrain_height(x, z) - 0.04, z)))
		_grass_anchors.append(Vector3(x, _terrain_height(x, z), z))
	return result

func _make_hero_transforms(count: int, z_start: int, lateral: float) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for index in count:
		var z: float = HERO_ROAD_Z[z_start + index]
		var side := -1.0 if (z_start + index) % 2 == 0 else 1.0
		var x := _road_center_x(z) + side * lateral
		if Vector2(x - _car_position.x, z - _car_position.z).length() < 14.0:
			x = _road_center_x(z) - side * lateral
		var yaw := _rng.randf_range(-PI, PI)
		var scale := _rng.randf_range(0.68, 0.78)
		result.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), Vector3(x, _terrain_height(x, z), z)))
		_grass_anchors.append(Vector3(x, _terrain_height(x, z), z))
	return result

func _add_fallen_branches() -> void:
	var branch_spots := _make_scatter_transforms(36, 10.0, 0.7, 1.15, false)
	var probe := TREE_WRAPPER.instantiate() as SingleTreeAsset
	probe.tree_node_name = "tree7"
	probe.model_scale = 0.0022
	probe._ready()
	var branch_meshes: Array[MeshInstance3D] = []
	_collect_meshes(probe, branch_meshes)
	for mesh_node in branch_meshes:
		if not mesh_node.name.to_lower().contains("deadbranch"):
			continue
		var relative_mesh := _relative_transform_to_root(probe, mesh_node)
		var corners := _aabb_corners(mesh_node.mesh.get_aabb())
		var planted: Array[Transform3D] = []
		for placement_index in branch_spots.size():
			var branch_transform := branch_spots[placement_index]
			var branch_scale := branch_transform.basis.get_scale()
			var yaw := _rng.randf_range(-PI, PI)
			branch_transform.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5).scaled(branch_scale)
			var lowest := 0.0
			var first_corner := true
			var overlaps_road := false
			for corner in corners:
				var world_offset := branch_transform.basis * (relative_mesh * corner)
				var world_point := branch_transform.origin + world_offset
				if absf(world_point.x - _road_center_x(world_point.z)) < ROAD_CLEARANCE_HALF_WIDTH:
					overlaps_road = true
				var offset_y := world_offset.y
				lowest = offset_y if first_corner else minf(lowest, offset_y)
				first_corner = false
			if overlaps_road:
				continue
			branch_transform.origin.y = _terrain_height(branch_transform.origin.x, branch_transform.origin.z) - lowest - 0.03
			planted.append(branch_transform)
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = _mesh_with_active_materials(mesh_node, true, STYLIZED_TINT)
		_debug_missing_mesh_materials(multimesh.mesh, "fallen_branch:%s" % mesh_node.name)
		multimesh.instance_count = planted.size()
		for instance_id in planted.size():
			multimesh.set_instance_transform(instance_id, planted[instance_id] * relative_mesh)
		var batch := MultiMeshInstance3D.new()
		batch.name = "FallenBranches_%s" % mesh_node.name
		batch.multimesh = multimesh
		batch.custom_aabb = AABB(Vector3(-WORLD_HALF, -4, -WORLD_HALF), Vector3(WORLD_HALF * 2, 12, WORLD_HALF * 2))
		batch.visibility_range_end = 42.0
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		generated.add_child(batch)
		_detail_geometry.append(batch)
		_detail_geometry_ranges[batch.get_instance_id()] = 42.0
		print("CHAPTER_01_FALLEN_BRANCHES_PLANTED %d/%d" % [planted.size(), branch_spots.size()])
	probe.free()

func _add_multimesh_scene(packed: PackedScene, placements: Array[Transform3D], label: String, range_end: float, quality_scaled: bool) -> void:
	var source := packed.instantiate() as Node3D
	if source == null:
		return
	# Keep the source detached; only repaired MultiMesh copies register with the renderer.
	if source is NormalizedImportedAsset:
		(source as NormalizedImportedAsset)._ready()
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(source, meshes)
	var grounded_placements := _ground_placements(placements, meshes, source, 0.035)
	for mesh_node in meshes:
		if mesh_node.mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _mesh_with_active_materials(mesh_node, false, Color(0.7, 0.76, 0.57))
		_debug_missing_mesh_materials(mm.mesh, "%s:%s" % [label, mesh_node.name])
		mm.instance_count = placements.size()
		var relative := _relative_transform_to_root(source, mesh_node)
		for i in grounded_placements.size():
			mm.set_instance_transform(i, grounded_placements[i] * relative)
		var batch := MultiMeshInstance3D.new()
		batch.name = "%s_%s" % [label, mesh_node.name]
		batch.multimesh = mm
		batch.custom_aabb = AABB(Vector3(-WORLD_HALF, -5, -WORLD_HALF), Vector3(WORLD_HALF * 2, 20, WORLD_HALF * 2))
		batch.visibility_range_end = range_end
		batch.visibility_range_end_margin = 6.0
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		generated.add_child(batch)
		_detail_geometry.append(batch)
		_detail_geometry_ranges[batch.get_instance_id()] = range_end
		if quality_scaled:
			_detail_multimeshes.append(mm)
	source.free()
	await get_tree().process_frame

func _add_low_poly_grass(placements: Array[Transform3D]) -> void:
	if placements.is_empty():
		return
	# Read individual grass meshes from the downloaded scene; never add the full
	# forest/demo scene to the level or accept its blank placeholder material.
	var source := LOW_POLY_FOLIAGE_SOURCE.instantiate()
	var source_meshes: Array[MeshInstance3D] = []
	_collect_meshes(source, source_meshes)
	var selected_signatures: Dictionary = {}
	var selected := 0
	for mesh_node in source_meshes:
		if mesh_node.mesh == null or mesh_node.mesh.get_surface_count() == 0:
			continue
		var material := mesh_node.get_active_material(0)
		if material is not StandardMaterial3D:
			continue
		var standard := material as StandardMaterial3D
		if not standard.resource_name.to_lower().contains("grass") or standard.albedo_texture == null:
			continue
		var texture_path := standard.albedo_texture.resource_path.to_lower()
		if texture_path.is_empty() or texture_path.contains("blank"):
			continue
		var source_bounds := mesh_node.mesh.get_aabb()
		if maxf(source_bounds.size.x, maxf(source_bounds.size.y, source_bounds.size.z)) > 2.0:
			continue
		var triangles := 0
		for surface_index in mesh_node.mesh.get_surface_count():
			var arrays := mesh_node.mesh.surface_get_arrays(surface_index)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			triangles += (indices.size() if not indices.is_empty() else vertices.size()) / 3
		var signature := "%s:%d:%.2f:%.2f:%.2f" % [standard.resource_name, triangles, source_bounds.size.x, source_bounds.size.y, source_bounds.size.z]
		if selected_signatures.has(signature):
			continue
		selected_signatures[signature] = true
		var copied := mesh_node.mesh.duplicate(true) as ArrayMesh
		if copied == null:
			continue
		for surface_index in copied.get_surface_count():
			var source_material: Material = mesh_node.get_active_material(surface_index)
			if source_material == null:
				source_material = copied.surface_get_material(surface_index)
			if source_material is StandardMaterial3D:
				var repaired := (source_material as StandardMaterial3D).duplicate(true) as StandardMaterial3D
				if repaired.albedo_texture == null or repaired.albedo_texture.resource_path.to_lower().contains("blank"):
					continue
				repaired.albedo_color *= Color(0.68, 0.74, 0.55)
				repaired.roughness = 0.96
				repaired.metallic = 0.0
				repaired.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				repaired.alpha_scissor_threshold = 0.38
				repaired.cull_mode = BaseMaterial3D.CULL_DISABLED
				copied.surface_set_material(surface_index, repaired)
			else:
				# The demo GLB has two usable cutout meshes with an empty secondary
				# surface; give that surface a mobile-safe opaque foliage fallback.
				var fallback := StandardMaterial3D.new()
				fallback.albedo_color = Color(0.22, 0.29, 0.18, 1.0)
				fallback.roughness = 0.98
				fallback.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				fallback.alpha_scissor_threshold = 0.38
				fallback.cull_mode = BaseMaterial3D.CULL_DISABLED
				copied.surface_set_material(surface_index, fallback)
			if copied.surface_get_material(surface_index) == null:
				push_error("Could not repair low-poly grass material for %s surface %d" % [mesh_node.name, surface_index])
		_repair_shadow_mesh_materials(copied)
		var basis := _relative_basis_to_root(source, mesh_node).orthonormalized()
		var transformed_bounds := _bounds_after_basis(copied.get_aabb(), basis)
		var normalization := 0.68 / maxf(transformed_bounds.size.y, 0.18)
		var local_offset := Vector3(-transformed_bounds.get_center().x, -transformed_bounds.position.y, -transformed_bounds.get_center().z) * normalization
		var local_transform := Transform3D(basis.scaled(Vector3.ONE * normalization), local_offset)
		var grounded := _ground_single_mesh_placements(placements, copied, local_transform, 0.025)
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = copied
		_debug_missing_mesh_materials(copied, "low_poly_grass:%s" % mesh_node.name)
		multimesh.instance_count = grounded.size()
		for instance_index in grounded.size():
			multimesh.set_instance_transform(instance_index, grounded[instance_index] * local_transform)
		var batch := MultiMeshInstance3D.new()
		batch.name = "LowPolyGrass_%s" % mesh_node.name
		batch.multimesh = multimesh
		batch.visibility_range_end = 24.0
		batch.visibility_range_end_margin = 4.0
		batch.custom_aabb = AABB(Vector3(-WORLD_HALF, -3, -WORLD_HALF), Vector3(WORLD_HALF * 2, 8, WORLD_HALF * 2))
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		generated.add_child(batch)
		_detail_geometry.append(batch)
		_detail_geometry_ranges[batch.get_instance_id()] = 24.0
		_detail_multimeshes.append(multimesh)
		selected += 1
		if selected >= 3:
			break
	if selected == 0:
		push_warning("No textured, compact grass mesh was found in low_poly_tree_scene_free.glb")
	else:
		print("CHAPTER_01_LOW_POLY_GRASS_VARIANTS %d" % selected)
	_add_selected_green_tree_batches(source)
	source.free()

func _add_visible_forest_floor_grass() -> void:
	# A jittered close-spacing grid covers the whole forest using one authored grass
	# type. The road is mostly open, with occasional small tufts over its mud/gravel.
	var source := FOREST_GRASS_SCENE.instantiate() as Node3D
	if source == null:
		return
	if source is NormalizedImportedAsset:
		(source as NormalizedImportedAsset)._ready()
	var source_meshes: Array[MeshInstance3D] = []
	_collect_meshes(source, source_meshes)
	var selected: MeshInstance3D
	var selected_triangles := 1 << 30
	for mesh_node in source_meshes:
		if mesh_node.mesh == null:
			continue
		var triangles := 0
		for surface_index in mesh_node.mesh.get_surface_count():
			var arrays := mesh_node.mesh.surface_get_arrays(surface_index)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			triangles += (indices.size() if not indices.is_empty() else vertices.size()) / 3
		if triangles > 0 and triangles < selected_triangles:
			selected = mesh_node
			selected_triangles = triangles
	if selected == null:
		source.free()
		push_warning("No usable grass mesh could be selected for the forest floor")
		return
	var placements: Array[Transform3D] = []
	const GRID_SPACING := 0.78
	const ROAD_GRASS_CLEARANCE := 3.05
	var grid_count := ceili((WORLD_HALF * 2.0 - 10.0) / GRID_SPACING)
	var start_position := Vector2(_road_center_x(99.0) + 1.8, 99.0)
	for grid_z in grid_count:
		var z := -WORLD_HALF + 5.0 + float(grid_z) * GRID_SPACING + _rng.randf_range(-0.28, 0.28)
		if z > WORLD_HALF - 5.0:
			continue
		for grid_x in grid_count:
			if _rng.randf() < 0.05:
				continue
			var x := -WORLD_HALF + 5.0 + float(grid_x) * GRID_SPACING + _rng.randf_range(-0.28, 0.28)
			if x > WORLD_HALF - 5.0:
				continue
			var road_distance := absf(x - _road_center_x(z))
			var on_road := road_distance < ROAD_GRASS_CLEARANCE
			# Overgrow both road shoulders/lane edges with the same tall grass. Keep a
			# narrow, broken muddy/gravel guide in the center so the route can still be read.
			if on_road:
				if road_distance < 0.42 and _rng.randf() > 0.18:
					continue
				if road_distance >= 0.72 and _rng.randf() > 0.94:
					continue
			if Vector2(x - _car_position.x, z - _car_position.z).length() < 2.4:
				continue
			if Vector2(x - _key_position.x, z - _key_position.z).length() < 1.8:
				continue
			if _gate_position != Vector3.ZERO and Vector2(x - _gate_position.x, z - _gate_position.z).length() < 4.0:
				continue
			var scale := _rng.randf_range(0.48, 0.78) if on_road else _rng.randf_range(0.56, 0.88)
			var height_factor := _rng.randf_range(1.12, 1.52) if on_road else _rng.randf_range(1.27, 1.77)
			if Vector2(x, z).distance_to(start_position) < 2.2:
				continue
			var yaw := _rng.randf_range(-PI, PI)
			var plant_scale := Vector3(scale, scale * height_factor, scale)
			placements.append(Transform3D(Basis(Vector3.UP, yaw).scaled(plant_scale), Vector3(x, _terrain_height(x, z), z)))
	var relative := _relative_transform_to_root(source, selected)
	var grounded := _ground_single_mesh_placements(placements, selected.mesh, relative, 0.02)
	var batched_mesh := selected.mesh.duplicate(true) as ArrayMesh
	if batched_mesh != null:
		for surface_index in batched_mesh.get_surface_count():
			var active_material := selected.get_active_material(surface_index)
			if active_material != null:
				var grass_surface := active_material.duplicate(true) as StandardMaterial3D
				if grass_surface != null:
					grass_surface.albedo_color = Color(0.56, 0.94, 0.48, 1.0)
					grass_surface.roughness = 0.72
					grass_surface.metallic = 0.0
					grass_surface.normal_scale = 0.5
					grass_surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					grass_surface.alpha_scissor_threshold = 0.22
					grass_surface.cull_mode = BaseMaterial3D.CULL_DISABLED
					batched_mesh.surface_set_material(surface_index, grass_surface)
	else:
		batched_mesh = selected.mesh as ArrayMesh
	var grass_container := Node3D.new()
	grass_container.name = "VisibleForestFloorGrass"
	generated.add_child(grass_container)
	const CELL_SIZE := 24.0
	var cells: Dictionary = {}
	for instance_index in grounded.size():
		var world_transform: Transform3D = grounded[instance_index]
		var cell := Vector2i(floori((world_transform.origin.x + WORLD_HALF) / CELL_SIZE), floori((world_transform.origin.z + WORLD_HALF) / CELL_SIZE))
		if not cells.has(cell):
			cells[cell] = []
		(cells[cell] as Array).append(world_transform)
	for cell_key in cells.keys():
		var cell: Vector2i = cell_key
		var cell_origin := Vector3(-WORLD_HALF + (float(cell.x) + 0.5) * CELL_SIZE, 0.0, -WORLD_HALF + (float(cell.y) + 0.5) * CELL_SIZE)
		var cell_transforms: Array = cells[cell]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = batched_mesh
		multimesh.instance_count = cell_transforms.size()
		for instance_index in cell_transforms.size():
			var local_transform: Transform3D = cell_transforms[instance_index]
			local_transform.origin -= cell_origin
			multimesh.set_instance_transform(instance_index, local_transform * relative)
		var batch := MultiMeshInstance3D.new()
		batch.name = "VisibleForestGrassCell_%02d_%02d" % [cell.x, cell.y]
		batch.position = cell_origin
		batch.multimesh = multimesh
		batch.custom_aabb = AABB(Vector3(-CELL_SIZE * 0.5, -3, -CELL_SIZE * 0.5), Vector3(CELL_SIZE, 8, CELL_SIZE))
		batch.visibility_range_end = 48.0
		batch.visibility_range_end_margin = 6.0
		batch.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		grass_container.add_child(batch)
		_forest_grass_geometry.append(batch)
		_detail_multimeshes.append(multimesh)
	print("CHAPTER_01_VISIBLE_FLOOR_GRASS instances=%d cells=%d cell_size=%.0fm source=%s triangles_per_clump=%d" % [grounded.size(), cells.size(), CELL_SIZE, selected.name, selected_triangles])
	source.free()

func _add_selected_green_tree_batches(source: Node) -> void:
	# Extract only the two authored low-poly leafy tree groups from the demo GLB.
	# Its ground/environment objects and blank surfaces are never instanced.
	var group_index := 0
	for group_name in GREEN_TREE_GROUPS:
		var tree_root := _find_descendant_named(source, group_name) as Node3D
		if tree_root == null:
			push_warning("Low-poly tree group was not found in the imported scene: %s" % group_name)
			continue
		var meshes: Array[MeshInstance3D] = []
		_collect_meshes(tree_root, meshes)
		meshes = meshes.filter(func(mesh_node: MeshInstance3D) -> bool:
			if mesh_node.mesh == null:
				return false
			var material := mesh_node.get_active_material(0)
			return material is StandardMaterial3D and ["bark", "leaves"].has((material as StandardMaterial3D).resource_name.to_lower())
		)
		if meshes.is_empty():
			continue
		var bounds := _meshes_bounds(meshes, tree_root)
		if bounds.size.y <= 0.01:
			continue
		var normalize_scale := 13.0 / bounds.size.y
		var normalize_offset := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z) * normalize_scale
		var normalize_transform := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * normalize_scale), normalize_offset)
		# Use the two textured, leafy tree groups from the imported asset library as
		# tall canopy trees along both road shoulders. MultiMesh keeps the added
		# foliage to two mesh batches per authored variant rather than per-tree nodes.
		var placements := _make_green_tree_transforms(210, group_index)
		for index in placements.size():
			placements[index] = _shift_tree_footprint_clear_of_road(placements[index], meshes, tree_root, normalize_transform)
			placements[index].origin.y = _lowest_trunk_ground(placements[index].origin.x, placements[index].origin.z, placements[index].basis.get_scale().y) - 0.16 * placements[index].basis.get_scale().y
		for mesh_node in meshes:
			var source_material := mesh_node.get_active_material(0) as StandardMaterial3D
			var leaf_mesh := source_material.resource_name.to_lower() == "leaves"
			var material_tint := Color(0.83, 0.91, 0.68) if leaf_mesh else Color(0.71, 0.62, 0.49)
			var multimesh := MultiMesh.new()
			multimesh.transform_format = MultiMesh.TRANSFORM_3D
			multimesh.mesh = _mesh_with_active_materials(mesh_node, true, material_tint)
			multimesh.instance_count = placements.size()
			var relative_mesh := normalize_transform * _relative_transform_to_root(tree_root, mesh_node)
			for instance_index in placements.size():
				multimesh.set_instance_transform(instance_index, placements[instance_index] * relative_mesh)
			var batch := MultiMeshInstance3D.new()
			batch.name = "GreenForestTree_%02d_%s" % [group_index, mesh_node.name]
			batch.multimesh = multimesh
			batch.custom_aabb = AABB(Vector3(-WORLD_HALF, -10, -WORLD_HALF), Vector3(WORLD_HALF * 2, 52, WORLD_HALF * 2))
			batch.visibility_range_end = 145.0
			batch.visibility_range_end_margin = 12.0
			batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not leaf_mesh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			generated.add_child(batch)
			_tree_geometry.append(batch)
			_tree_geometry_ranges[batch.get_instance_id()] = 145.0
			_tree_multimeshes.append(multimesh)
		_add_tree_collisions(placements, placements.size(), minf(bounds.size.y * normalize_scale * 0.68, 8.0))
		print("CHAPTER_01_GREEN_TREE_VARIANT group=%s height=13.0 instances=%d meshes=%d source=low_poly_tree_scene_free.glb" % [group_name, placements.size(), meshes.size()])
		group_index += 1

func _make_green_tree_transforms(count: int, side_phase: int) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var attempts := 0
	while result.size() < count and attempts < count * 50:
		attempts += 1
		var x := _rng.randf_range(-WORLD_HALF + 12.0, WORLD_HALF - 12.0)
		var z := _rng.randf_range(-WORLD_HALF + 12.0, WORLD_HALF - 12.0)
		if absf(x - _road_center_x(z)) < 10.0:
			continue
		if Vector2(x - _car_position.x, z - _car_position.z).length() < 13.0:
			continue
		if Vector2(x - _key_position.x, z - _key_position.z).length() < 5.0:
			continue
		if _gate_position != Vector3.ZERO and Vector2(x - _gate_position.x, z - _gate_position.z).length() < 18.0:
			continue
		var scale := _rng.randf_range(0.82, 1.22)
		var yaw := _rng.randf_range(-PI, PI) + float(side_phase) * 0.17
		result.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), Vector3(x, _terrain_height(x, z), z)))
	return result

func _find_descendant_named(node: Node, target_name: String) -> Node:
	if node.name == target_name:
		return node
	for child in node.get_children():
		var result := _find_descendant_named(child, target_name)
		if result != null:
			return result
	return null

func _relative_basis_to_root(root: Node, mesh_node: Node3D) -> Basis:
	var result := Basis.IDENTITY
	var current: Node = mesh_node
	while current != root and current != null:
		if current is Node3D:
			result = (current as Node3D).basis * result
		current = current.get_parent()
	return result

func _bounds_after_basis(bounds: AABB, basis: Basis) -> AABB:
	var result := AABB()
	var first := true
	for corner in _aabb_corners(bounds):
		var point := basis * corner
		if first:
			result = AABB(point, Vector3.ZERO)
			first = false
		else:
			result = result.expand(point)
	return result

func _ground_single_mesh_placements(placements: Array[Transform3D], mesh: Mesh, local_transform: Transform3D, sink: float) -> Array[Transform3D]:
	var result := placements.duplicate()
	for index in result.size():
		var placement: Transform3D = result[index]
		var lowest := INF
		for corner in _aabb_corners(mesh.get_aabb()):
			lowest = minf(lowest, (placement * local_transform * corner).y)
		if is_finite(lowest):
			placement.origin.y += _terrain_height(placement.origin.x, placement.origin.z) - sink - lowest
			result[index] = placement
	return result

func _ground_placements(placements: Array[Transform3D], meshes: Array[MeshInstance3D], source_root: Node3D, sink: float) -> Array[Transform3D]:
	var result := placements.duplicate()
	if meshes.is_empty():
		return result
	for placement_index in result.size():
		var placement: Transform3D = result[placement_index]
		var lowest := INF
		for mesh_node in meshes:
			if mesh_node.mesh == null:
				continue
			var relative := _relative_transform_to_root(source_root, mesh_node)
			for corner in _aabb_corners(mesh_node.mesh.get_aabb()):
				lowest = minf(lowest, (placement * relative * corner).y)
		if is_finite(lowest):
			placement.origin.y += _terrain_height(placement.origin.x, placement.origin.z) - sink - lowest
			result[placement_index] = placement
	return result

func _build_rain() -> void:
	var rain := GPUParticles3D.new()
	rain.name = "MobileRain"
	rain.amount = 220
	rain.lifetime = 0.8
	rain.visibility_aabb = AABB(Vector3(-9, -2, -9), Vector3(18, 12, 18))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.position = Vector3(0.4, 4.2, -5.5)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.007, 0.16)
	var drop_material := StandardMaterial3D.new()
	drop_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	drop_material.albedo_color = Color(0.34, 0.39, 0.47, 0.22)
	drop_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = drop_material
	rain.draw_pass_1 = quad
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(4.0, 0.3, 4.0)
	process.direction = Vector3(0.14, -1.0, 0.04)
	process.spread = 5.0
	process.initial_velocity_min = 7.0
	process.initial_velocity_max = 10.0
	process.gravity = Vector3(0.3, -3.0, 0.0)
	rain.process_material = process
	player.camera.add_child(rain)
	_rain = rain

func _apply_graphics_preset(preset: StringName) -> void:
	var mobile := OS.has_feature("mobile")
	var tree_distance := (102.0 if mobile else 125.0) if preset == &"low" else ((145.0 if mobile else 175.0) if preset == &"medium" else (185.0 if mobile else 210.0))
	var detail_distance := (16.0 if mobile else 22.0) if preset == &"low" else ((25.0 if mobile else 32.0) if preset == &"medium" else (36.0 if mobile else 42.0))
	var grass_distance := 30.0 if preset == &"low" else ((36.0 if mobile else 42.0) if preset == &"medium" else (48.0 if mobile else 54.0))
	var preset_render_scale := (0.72 if mobile else 0.78) if preset == &"low" else ((0.86 if mobile else 0.9) if preset == &"medium" else 1.0)
	var render_scale := minf(preset_render_scale, float(SettingsManager.get_all_settings().get("render_scale", 1.0)))
	var rain_count := (40 if mobile else 70) if preset == &"low" else ((95 if mobile else 145) if preset == &"medium" else (160 if mobile else 220))
	for geometry in _tree_geometry:
		if not is_instance_valid(geometry):
			continue
		var base_range := float(_tree_geometry_ranges.get(geometry.get_instance_id(), tree_distance))
		geometry.visibility_range_end = minf(base_range, tree_distance)
	for geometry in _detail_geometry:
		if not is_instance_valid(geometry):
			continue
		var base_range := float(_detail_geometry_ranges.get(geometry.get_instance_id(), detail_distance))
		geometry.visibility_range_end = minf(base_range, detail_distance)
	for geometry in _forest_grass_geometry:
		if is_instance_valid(geometry):
			geometry.visibility_range_end = grass_distance
	if _rain != null:
		_rain.amount = rain_count
	if _moonlight != null:
		_moonlight.directional_shadow_max_distance = (0.0 if mobile else 36.0) if preset == &"low" else ((40.0 if mobile else 54.0) if preset == &"medium" else (58.0 if mobile else 72.0))
		_moonlight.shadow_enabled = not (mobile and preset == &"low")
	var environment := world_environment.environment
	if environment != null:
		environment.fog_density = 0.022 if preset == &"low" else (0.02 if preset == &"medium" else 0.019)
	get_viewport().scaling_3d_scale = render_scale
	AudioManager.set_ambience_layer_volume("heavy_rain", -24.0 if preset == &"low" else (-20.0 if preset == &"medium" else -16.0))

func _on_graphics_preference_changed(key: String, value: Variant) -> void:
	if key != "render_scale":
		return
	var preset_scale := 0.72 if OS.has_feature("mobile") else 0.78
	var preset := SettingsManager.get_graphics_preset()
	if preset == &"medium": preset_scale = 0.86 if OS.has_feature("mobile") else 0.9
	elif preset == &"high": preset_scale = 1.0
	get_viewport().scaling_3d_scale = minf(preset_scale, clampf(float(value), 0.5, 1.0))

func _make_scatter_transforms(count: int, path_margin: float, min_scale: float, max_scale: float, forest_only: bool) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var attempts := 0
	while result.size() < count and attempts < count * 45:
		attempts += 1
		var x := _rng.randf_range(-WORLD_HALF + 8.0, WORLD_HALF - 8.0)
		var z := _rng.randf_range(-WORLD_HALF + 8.0, WORLD_HALF - 8.0)
		if absf(x - _road_center_x(z)) < maxf(path_margin, ROAD_CLEARANCE_HALF_WIDTH):
			continue
		if Vector2(x - _car_position.x, z - _car_position.z).length() < 11.0:
			continue
		if Vector2(x - _key_position.x, z - _key_position.z).length() < 3.8:
			continue
		if _gate_position != Vector3.ZERO and Vector2(x - _gate_position.x, z - _gate_position.z).length() < 16.0:
			continue
		if forest_only and absf(x - _road_center_x(z)) < ROAD_CLEARANCE_HALF_WIDTH + 5.5:
			continue
		var rotation := _rng.randf_range(-PI, PI)
		var scale := _rng.randf_range(min_scale, max_scale)
		if forest_only and absf(x - _road_center_x(z)) < 24.0:
			scale = minf(scale, 1.15)
		var transform := Transform3D(Basis(Vector3.UP, rotation).scaled(Vector3.ONE * scale), Vector3(x, _terrain_height(x, z) - 0.04, z))
		result.append(transform)
	return result

func _make_roadside_grass_transforms(count: int, side_phase: int, min_scale: float, max_scale: float) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for index in count:
		var progress := (float(index) + 0.5) / float(count)
		var z := lerpf(82.0, -89.0, progress)
		var side := -1.0 if (index + side_phase) % 2 == 0 else 1.0
		var x := _road_center_x(z) + side * _rng.randf_range(4.2, 5.4)
		if Vector2(x - _car_position.x, z - _car_position.z).length() < 7.0:
			continue
		var scale := _rng.randf_range(min_scale, max_scale)
		var rotation := _rng.randf_range(-PI, PI)
		result.append(Transform3D(Basis(Vector3.UP, rotation).scaled(Vector3.ONE * scale), Vector3(x, _terrain_height(x, z) - 0.04, z)))
	return result

func _make_roadside_cluster_transforms(cluster_count: int, per_cluster: int, min_scale: float, max_scale: float, min_lateral: float, max_lateral: float) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	for cluster_index in cluster_count:
		var progress := (float(cluster_index) + _rng.randf_range(0.2, 0.8)) / float(cluster_count)
		var center_z := lerpf(84.0, -100.0, progress)
		var side := -1.0 if cluster_index % 2 == 0 else 1.0
		var center_x := _road_center_x(center_z) + side * _rng.randf_range(min_lateral, max_lateral)
		for plant_index in per_cluster:
			var angle := _rng.randf_range(-PI, PI)
			var radius := _rng.randf_range(0.25, 2.25)
			var x := center_x + cos(angle) * radius
			var z := center_z + sin(angle) * radius
			if absf(x - _road_center_x(z)) < ROAD_CLEARANCE_HALF_WIDTH:
				continue
			if Vector2(x - _car_position.x, z - _car_position.z).length() < 7.0:
				continue
			if Vector2(x - _key_position.x, z - _key_position.z).length() < 3.2:
				continue
			if _gate_position != Vector3.ZERO and Vector2(x - _gate_position.x, z - _gate_position.z).length() < 14.0:
				continue
			var scale := _rng.randf_range(min_scale, max_scale)
			var yaw := _rng.randf_range(-PI, PI)
			result.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), Vector3(x, _terrain_height(x, z) - 0.035, z)))
	return result

func _make_road_edge_grass_transforms(cluster_count: int) -> Array[Transform3D]:
	# Small tufts encroach on the gravel margins, while the center lane remains clear.
	var result: Array[Transform3D] = []
	for cluster_index in cluster_count:
		var progress := (float(cluster_index) + _rng.randf_range(0.2, 0.8)) / float(cluster_count)
		var z := lerpf(105.0, -108.0, progress)
		var side := -1.0 if cluster_index % 2 == 0 else 1.0
		var x := _road_center_x(z) + side * _rng.randf_range(2.42, 2.66)
		if Vector2(x - _car_position.x, z - _car_position.z).length() < 7.0:
			continue
		if _gate_position != Vector3.ZERO and Vector2(x - _gate_position.x, z - _gate_position.z).length() < 10.0:
			continue
		var yaw := _rng.randf_range(-PI, PI)
		var scale := _rng.randf_range(0.32, 0.55)
		result.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), Vector3(x, _terrain_height(x, z) - 0.012, z)))
	return result

func _fit_car_to_ground(center_x: float, center_z: float, yaw: float, length: float, width: float) -> Vector3:
	# The imported wrapper places its wheel/base bounds at local y=0. Fit the wreck
	# to terrain height at its four wheel-area corners to keep the rear from hovering.
	var yaw_basis := Basis(Vector3.UP, yaw)
	var forward := yaw_basis * Vector3.FORWARD
	var right := yaw_basis * Vector3.RIGHT
	var front_left := Vector2(center_x + forward.x * length * 0.5 - right.x * width * 0.5, center_z + forward.z * length * 0.5 - right.z * width * 0.5)
	var front_right := Vector2(center_x + forward.x * length * 0.5 + right.x * width * 0.5, center_z + forward.z * length * 0.5 + right.z * width * 0.5)
	var rear_left := Vector2(center_x - forward.x * length * 0.5 - right.x * width * 0.5, center_z - forward.z * length * 0.5 - right.z * width * 0.5)
	var rear_right := Vector2(center_x - forward.x * length * 0.5 + right.x * width * 0.5, center_z - forward.z * length * 0.5 + right.z * width * 0.5)
	var front_height := (_terrain_height(front_left.x, front_left.y) + _terrain_height(front_right.x, front_right.y)) * 0.5
	var rear_height := (_terrain_height(rear_left.x, rear_left.y) + _terrain_height(rear_right.x, rear_right.y)) * 0.5
	var left_height := (_terrain_height(front_left.x, front_left.y) + _terrain_height(rear_left.x, rear_left.y)) * 0.5
	var right_height := (_terrain_height(front_right.x, front_right.y) + _terrain_height(rear_right.x, rear_right.y)) * 0.5
	var pitch := clampf(atan2(front_height - rear_height, length), deg_to_rad(-7.0), deg_to_rad(7.0))
	var roll := clampf(atan2(right_height - left_height, width), deg_to_rad(-7.0), deg_to_rad(7.0))
	return Vector3(pitch, yaw, roll)

func _make_start_cover_transforms(count: int, min_scale: float, max_scale: float) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	var attempts := 0
	while result.size() < count and attempts < count * 16:
		attempts += 1
		var angle := _rng.randf_range(-PI, PI)
		var radius := _rng.randf_range(10.5, 17.0)
		var x := _car_position.x + cos(angle) * radius
		var z := _car_position.z + sin(angle) * radius
		if absf(x - _road_center_x(z)) < ROAD_CLEARANCE_HALF_WIDTH:
			continue
		if Vector2(x - _car_position.x, z - _car_position.z).length() < 9.5:
			continue
		var scale := _rng.randf_range(min_scale, max_scale)
		var rotation := _rng.randf_range(-PI, PI)
		result.append(Transform3D(Basis(Vector3.UP, rotation).scaled(Vector3.ONE * scale), Vector3(x, _terrain_height(x, z) - 0.04, z)))
	return result

func _make_grass_cluster_transforms(count: int, min_scale: float, max_scale: float) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	if _grass_anchors.is_empty():
		return result
	for index in count:
		var anchor: Vector3 = _grass_anchors[index % _grass_anchors.size()]
		var angle := _rng.randf_range(-PI, PI)
		var radius := _rng.randf_range(0.8, 2.1)
		var x := anchor.x + cos(angle) * radius
		var z := anchor.z + sin(angle) * radius
		if absf(x - _road_center_x(z)) < ROAD_CLEARANCE_HALF_WIDTH:
			continue
		if Vector2(x - _car_position.x, z - _car_position.z).length() < 7.0:
			continue
		if Vector2(x - _key_position.x, z - _key_position.z).length() < 2.4:
			continue
		if _gate_position != Vector3.ZERO and Vector2(x - _gate_position.x, z - _gate_position.z).length() < 16.0:
			continue
		var scale := _rng.randf_range(min_scale, max_scale)
		var rotation := _rng.randf_range(-PI, PI)
		result.append(Transform3D(Basis(Vector3.UP, rotation).scaled(Vector3.ONE * scale), Vector3(x, _terrain_height(x, z) - 0.04, z)))
	return result

func _add_tree_collisions(placements: Array[Transform3D], max_count: int, collider_height: float) -> void:
	# Tree scatter is rendered through MultiMesh, so keep collision independent in
	# spatially bounded compound StaticBodies (40 m cells), not one body per tree.
	var added := 0
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.42
	cylinder.height = collider_height
	for i in range(mini(placements.size(), max_count)):
		var placement := placements[i]
		var tree_position := placement.origin
		var cell := Vector2i(floori(tree_position.x / 40.0), floori(tree_position.z / 40.0))
		var body := _tree_collision_bodies.get(cell) as StaticBody3D
		if body == null:
			body = StaticBody3D.new()
			body.name = "TreeCollisionCell_%d_%d" % [cell.x, cell.y]
			body.position = Vector3((float(cell.x) + 0.5) * 40.0, 0.0, (float(cell.y) + 0.5) * 40.0)
			body.collision_layer = 1
			body.collision_mask = 1
			generated.add_child(body)
			_tree_collision_bodies[cell] = body
		var instance_scale := placement.basis.get_scale().y
		# Base trunk offsets include imported root-tip geometry and can sit well below
		# the actual terrain surface. Build collision from sampled terrain height so
		# the CharacterBody3D meets the trunk from ground level on slopes.
		var collision_ground := _lowest_trunk_ground(tree_position.x, tree_position.z, instance_scale)
		var collision_base_y := collision_ground - 0.12 * instance_scale
		var collision := CollisionShape3D.new()
		collision.name = "TreeTrunkCollision_%04d" % _tree_collision_index
		_tree_collision_index += 1
		collision.shape = cylinder
		collision.position = Vector3(tree_position.x - body.position.x, collision_base_y - body.position.y + collider_height * instance_scale * 0.5, tree_position.z - body.position.z)
		collision.rotation.y = placement.basis.get_euler().y
		collision.scale = Vector3.ONE * instance_scale
		body.add_child(collision)
		added += 1
	print("CHAPTER_01_TREE_COLLISION_BATCH %d/%d" % [added, placements.size()])

func _scatter_rocks() -> void:
	for i in 58:
		var z := _rng.randf_range(-108.0, 103.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := _road_center_x(z) + side * _rng.randf_range(8.0, 15.0)
		if absf(x) > WORLD_HALF - 5.0:
			continue
		if Vector2(x - _gate_position.x, z - _gate_position.z).length() < 13.0:
			continue
		var rock_index := _rng.randi_range(1, 70)
		var rock_path := "res://scenes/environment/rocks/rock_%02d.tscn" % rock_index
		var packed := load(rock_path) as PackedScene
		if packed == null:
			continue
		var rock := packed.instantiate()
		rock.name = "MossyRoadsideRock_%02d" % i
		rock.position = Vector3(x, _terrain_height(x, z), z)
		rock.rotation = Vector3(_rng.randf_range(-0.30, 0.30), _rng.randf_range(-PI, PI), _rng.randf_range(-0.32, 0.32))
		var size := _rng.randf_range(0.42, 0.9)
		rock.scale = Vector3.ONE * size
		generated.add_child(rock)
		_disable_embedded_collision(rock)
		_tint_rock_surfaces(rock, i)
		_snap_prop_to_terrain(rock, x, z, 0.045)
		_set_prop_visibility_range(rock, 78.0)
		_grass_anchors.append(Vector3(x, _terrain_height(x, z), z))
		if size >= 0.78:
			_add_simple_rock_collision(rock)

func _tint_rock_surfaces(root: Node, variation: int) -> void:
	# Keep each source rock and its texture intact; use per-instance material copies.
	var palette := [Color(0.72, 0.70, 0.65), Color(0.68, 0.62, 0.51), Color(0.60, 0.66, 0.58), Color(0.66, 0.67, 0.64)]
	var tint: Color = palette[variation % palette.size()]
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(root, meshes)
	for mesh_node in meshes:
		for surface_index in mesh_node.mesh.get_surface_count():
			var source_material := mesh_node.get_active_material(surface_index)
			var repaired: StandardMaterial3D
			if source_material is StandardMaterial3D:
				repaired = (source_material as StandardMaterial3D).duplicate(true) as StandardMaterial3D
			else:
				repaired = StandardMaterial3D.new()
				repaired.albedo_color = Color.WHITE
			repaired.albedo_color *= tint
			repaired.roughness = 0.96
			repaired.metallic = 0.0
			mesh_node.set_surface_override_material(surface_index, repaired)

func _snap_prop_to_terrain(root: Node3D, x: float, z: float, sink: float) -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(root, meshes)
	var lowest := INF
	for mesh_node in meshes:
		if mesh_node.mesh == null:
			continue
		for corner in _aabb_corners(mesh_node.mesh.get_aabb()):
			lowest = minf(lowest, (mesh_node.global_transform * corner).y)
	if is_finite(lowest):
		root.global_position.y += _terrain_height(x, z) - sink - lowest

func _set_prop_visibility_range(root: Node, distance: float) -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(root, meshes)
	for mesh_node in meshes:
		mesh_node.visibility_range_end = distance
		mesh_node.visibility_range_end_margin = 8.0

func _disable_embedded_collision(root: Node) -> void:
	if root is StaticBody3D:
		(root as StaticBody3D).collision_layer = 0
		(root as StaticBody3D).collision_mask = 0
	if root is CollisionShape3D:
		(root as CollisionShape3D).disabled = true
	for child in root.get_children():
		_disable_embedded_collision(child)

func _add_simple_rock_collision(root: Node3D) -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(root, meshes)
	if meshes.is_empty():
		return
	var local_bounds := _meshes_bounds(meshes, root)
	var body := StaticBody3D.new()
	body.name = "SimpleRockCollision"
	body.position = local_bounds.get_center()
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(maxf(local_bounds.size.x * 0.62, 0.45), maxf(local_bounds.size.y * 0.7, 0.45), maxf(local_bounds.size.z * 0.62, 0.45))
	collision.shape = box
	body.add_child(collision)
	root.add_child(body)

func _add_mud_patches() -> void:
	_add_continuous_road_mud_wash()
	var mud_material := MUD_MATERIAL.duplicate() as StandardMaterial3D
	mud_material.albedo_color = Color(0.76, 0.73, 0.65, 1.0)
	mud_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mud_material.roughness = 0.62
	mud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mud_material.vertex_color_use_as_albedo = true
	mud_material.vertex_color_is_srgb = false
	mud_material.uv1_scale = Vector3.ONE
	for i in 110:
		var road_patch := i % 2 == 0
		var z := _rng.randf_range(-105.0, 102.0)
		if road_patch:
			var road_mud_index := int(i / 2)
			z = lerpf(102.0, -102.0, float(road_mud_index) / 54.0) + _rng.randf_range(-1.5, 1.5)
		var side := -1.0 if i % 2 == 0 else 1.0
		if road_patch:
			side = -1.0 if int(i / 2) % 2 == 0 else 1.0
		if road_patch and (Vector2(_road_center_x(z) - _car_position.x, z - _car_position.z).length() < 8.0 or (_gate_position != Vector3.ZERO and Vector2(_road_center_x(z) - _gate_position.x, z - _gate_position.z).length() < 14.0)):
			continue
		var center_x := _road_center_x(z) + side * (_rng.randf_range(0.2, 0.85) if road_patch else _rng.randf_range(5.0, 9.0))
		var center_height := _terrain_height(center_x, z) + (0.065 if road_patch else 0.04)
		var center := Vector3(center_x, center_height, z)
		var patch := MeshInstance3D.new()
		patch.name = "RoadWetMudPatch_%02d" % i if road_patch else "WetForestMudPatch_%02d" % i
		var mesh_builder := SurfaceTool.new()
		mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		var radius_x := _rng.randf_range(0.95, 1.42) if road_patch else _rng.randf_range(0.55, 1.15)
		var radius_z := _rng.randf_range(2.6, 4.1) if road_patch else _rng.randf_range(0.9, 1.9)
		var rotation := _rng.randf_range(-PI, PI)
		var sides := 16
		var center_color := Color(0.9, 0.78, 0.65, 0.95) if road_patch else Color(1.0, 1.0, 1.0, 0.38)
		var edge_color := Color(1.0, 1.0, 1.0, 0.0)
		for side_index in sides:
			var angle_a := TAU * float(side_index) / sides + rotation
			var angle_b := TAU * float(side_index + 1) / sides + rotation
			var point_a := Vector3(center_x + cos(angle_a) * radius_x, _terrain_height(center_x + cos(angle_a) * radius_x, z + sin(angle_a) * radius_z) + (0.06 if road_patch else 0.045), z + sin(angle_a) * radius_z)
			var point_b := Vector3(center_x + cos(angle_b) * radius_x, _terrain_height(center_x + cos(angle_b) * radius_x, z + sin(angle_b) * radius_z) + (0.06 if road_patch else 0.045), z + sin(angle_b) * radius_z)
			_add_colored_vertex(mesh_builder, center, Vector2(0.5, 0.5), center_color)
			_add_colored_vertex(mesh_builder, point_b, Vector2(0.5 + cos(angle_b) * 0.5, 0.5 + sin(angle_b) * 0.5), edge_color)
			_add_colored_vertex(mesh_builder, point_a, Vector2(0.5 + cos(angle_a) * 0.5, 0.5 + sin(angle_a) * 0.5), edge_color)
		mesh_builder.generate_normals()
		patch.mesh = mesh_builder.commit()
		patch.material_override = ROAD_MUD_MATERIAL.duplicate() if road_patch else mud_material
		if road_patch:
			var road_material := patch.material_override as StandardMaterial3D
			road_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			road_material.vertex_color_use_as_albedo = true
			road_material.vertex_color_is_srgb = false
			road_material.roughness = 0.52
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		generated.add_child(patch)
	_add_imported_road_mud_patch()

func _add_continuous_road_mud_wash() -> void:
	# A thin, textured muddy film follows the entire road while leaving gravel
	# visible through its variable alpha. This is visual only and adds no collision.
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 180
	var road_distance := 0.0
	for segment in SEGMENTS:
		var z0 := 112.0 - float(segment) * 224.0 / float(SEGMENTS)
		var z1 := 112.0 - float(segment + 1) * 224.0 / float(SEGMENTS)
		var x0 := _road_center_x(z0)
		var x1 := _road_center_x(z1)
		var y0 := _terrain_height(x0, z0)
		var y1 := _terrain_height(x1, z1)
		var tangent := Vector3(x1 - x0, y1 - y0, z1 - z0).normalized()
		var side := Vector3(tangent.z, 0.0, -tangent.x).normalized()
		var center0 := Vector3(x0, y0, z0)
		var center1 := Vector3(x1, y1, z1)
		var left0 := center0 - side * 2.52
		var right0 := center0 + side * 2.52
		var left1 := center1 - side * 2.52
		var right1 := center1 + side * 2.52
		left0.y = _terrain_height(left0.x, left0.z) + 0.058
		right0.y = _terrain_height(right0.x, right0.z) + 0.058
		left1.y = _terrain_height(left1.x, left1.z) + 0.058
		right1.y = _terrain_height(right1.x, right1.z) + 0.058
		var mud_alpha := 0.30 + 0.22 * (0.5 + 0.5 * sin(float(segment) * 0.31))
		var color := Color(1.0, 0.9, 0.76, mud_alpha)
		var next_color := Color(1.0, 0.9, 0.76, clampf(mud_alpha + _rng.randf_range(-0.08, 0.08), 0.18, 0.62))
		var v0 := road_distance / 2.4
		road_distance += center0.distance_to(center1)
		var v1 := road_distance / 2.4
		builder.set_uv(Vector2(0.0, v0))
		builder.set_color(color)
		builder.add_vertex(left0)
		builder.set_uv(Vector2(1.0, v1))
		builder.set_color(next_color)
		builder.add_vertex(left1)
		builder.set_uv(Vector2(1.0, v0))
		builder.set_color(next_color)
		builder.add_vertex(right0)
		builder.set_uv(Vector2(1.0, v0))
		builder.set_color(next_color)
		builder.add_vertex(right0)
		builder.set_uv(Vector2(1.0, v1))
		builder.set_color(next_color)
		builder.add_vertex(right1)
		builder.set_uv(Vector2(0.0, v1))
		builder.set_color(color)
		builder.add_vertex(left1)
	builder.generate_normals()
	var wash := MeshInstance3D.new()
	wash.name = "ContinuousRoadMudWash"
	wash.mesh = builder.commit()
	var material := ROAD_MUD_MATERIAL.duplicate() as StandardMaterial3D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = false
	material.roughness = 0.72
	material.metallic = 0.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	wash.material_override = material
	wash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wash.visibility_range_end = 210.0
	wash.visibility_range_end_margin = 16.0
	generated.add_child(wash)

func _add_imported_road_mud_patch() -> void:
	# Reuse the newly added muddy puddle geometry without instancing its hundreds
	# of separate grass nodes. Its external texture URIs are missing, so assign the
	# project's working road-mud PBR material to a copied mesh surface.
	var packed := load("res://assets/Grass,+Mud,+and+Puddles.gltf") as PackedScene
	if packed == null:
		push_warning("Added road mud asset could not be imported")
		return
	var source := packed.instantiate()
	var mud_source := _find_descendant_named(source, "Group2") as MeshInstance3D
	if mud_source == null or mud_source.mesh == null:
		push_warning("Added road mud asset has no Group2 puddle mesh")
		source.free()
		return
	var root_transform := _relative_transform_to_root(source, mud_source)
	var source_bounds := _bounds_after_transform(mud_source.mesh.get_aabb(), root_transform)
	var tile_size := 4.8
	var horizontal_scale := tile_size / maxf(source_bounds.size.x, source_bounds.size.z)
	var tile_z := -46.0
	var tile_center_x := _road_center_x(tile_z)
	var destination_mesh := ArrayMesh.new()
	for surface_index in mud_source.mesh.get_surface_count():
		if mud_source.mesh.surface_get_primitive_type(surface_index) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays := mud_source.mesh.surface_get_arrays(surface_index)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var builder := SurfaceTool.new()
		builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		var triangle_count := indices.size() if not indices.is_empty() else vertices.size()
		for vertex_index in triangle_count:
			var source_index := indices[vertex_index] if not indices.is_empty() else vertex_index
			var local_point := root_transform * vertices[source_index]
			var x := tile_center_x + (local_point.x - source_bounds.get_center().x) * horizontal_scale
			var z := tile_z + (local_point.z - source_bounds.get_center().z) * horizontal_scale
			var point := Vector3(x, _terrain_height(x, z) + 0.058, z)
			var uv := uvs[source_index] if not uvs.is_empty() else Vector2((local_point.x - source_bounds.position.x) / source_bounds.size.x, (local_point.z - source_bounds.position.z) / source_bounds.size.z)
			var edge_distance := Vector2((x - tile_center_x) / (tile_size * 0.5), (z - tile_z) / (tile_size * 0.5)).length()
			var alpha := 0.88 * (1.0 - smoothstep(0.72, 1.0, edge_distance))
			builder.set_uv(uv * Vector2(3.5, 3.5))
			builder.set_color(Color(0.72, 0.58, 0.43, alpha))
			builder.add_vertex(point)
		builder.generate_normals()
		destination_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, builder.commit_to_arrays())
	if destination_mesh.get_surface_count() == 0:
		push_warning("Added road mud asset contains no triangle surfaces")
		source.free()
		return
	var patch := MeshInstance3D.new()
	patch.name = "AddedMudPuddleRoadPatch"
	patch.mesh = destination_mesh
	var material := ROAD_MUD_MATERIAL.duplicate() as StandardMaterial3D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = false
	material.roughness = 0.54
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = 76.0
	patch.visibility_range_end_margin = 8.0
	generated.add_child(patch)
	source.free()
## Converts an imported AABB by all eight corners; used when repositioning selected source geometry.
func _bounds_after_transform(bounds: AABB, transform: Transform3D) -> AABB:
	var result := AABB()
	var first := true
	for corner in _aabb_corners(bounds):
		var point := transform * corner
		if first:
			result = AABB(point, Vector3.ZERO)
			first = false
		else:
			result = result.expand(point)
	return result

func _setup_horror_director() -> void:
	var coverage: Array[Dictionary] = []
	_add_horror_anchor(coverage, "accident_wreck", "accident", _car_position + Vector3(0.0, 1.0, 1.0), 10.0, 0.9)
	_add_horror_anchor(coverage, "castle_key_discovery", "key_region", _key_position + Vector3(0.0, 0.5, 0.0), 8.0, 0.75)
	_add_horror_anchor(coverage, "castle_approach", "castle_approach", _gate_position + Vector3(0.0, 1.0, 8.0), 12.0, 0.9)
	_add_horror_anchor(coverage, "castle_entrance", "castle_entrance", _gate_position + Vector3(0.0, 1.0, -2.0), 9.0, 0.65)
	# Main road coverage follows the same winding function used by road meshes and collision.
	for index in range(14):
		var z := 82.0 - float(index) * 14.0
		var category := "whisper_woods" if index % 3 == 1 else ("shadow" if index % 3 == 2 else "main_road")
		var x := _road_center_x(z) + (1.6 if index % 2 == 0 else -1.6)
		_add_horror_anchor(coverage, "road_%02d" % index, category, Vector3(x, _terrain_height(x, z) + 0.8, z), 8.0, 0.45)
	# Add lightweight roadside encounter cells between the original anchors so the
	# high-intensity director can find eligible locations without loading more art.
	for index in range(24):
		var z := 78.0 - float(index) * 8.8
		var side := -1.0 if index % 2 == 0 else 1.0
		var x := _road_center_x(z) + side * 5.8
		var category := "main_road" if index % 3 != 1 else "whisper_woods"
		_add_horror_anchor(coverage, "road_detail_%02d" % index, category, Vector3(x, _terrain_height(x, z) + 0.8, z), 6.5, 0.38)
	# Side-path and wrong-turn opportunities alternate sides rather than hugging one shoulder.
	for index in range(8):
		var z := 72.0 - float(index) * 24.0
		var side := -1.0 if index % 2 == 0 else 1.0
		var x := _road_center_x(z) + side * 13.5
		var category := "wrong_turn" if index % 2 == 0 else "dead_end"
		_add_horror_anchor(coverage, "side_path_%02d" % index, category, Vector3(x, _terrain_height(x, z) + 0.8, z), 9.0, 0.65)
	# Deep-forest pockets use in-bounds coordinates, the real road curve and sampled terrain.
	var deep_points := [Vector2(-108.0, 88.0), Vector2(108.0, 62.0), Vector2(-108.0, 25.0), Vector2(108.0, -8.0), Vector2(-108.0, -38.0), Vector2(108.0, -68.0), Vector2(-108.0, -98.0), Vector2(108.0, -108.0)]
	var deep_index := 0
	for point in deep_points:
		var z: float = point.y
		var x: float = point.x
		# Keep the anchor in the deep tree line even where the road bends toward a map edge.
		if absf(x - _road_center_x(z)) < 22.0:
			x = clampf(_road_center_x(z) + (26.0 if x >= 0.0 else -26.0), -WORLD_HALF + 8.0, WORLD_HALF - 8.0)
		var category := "dead_end" if deep_index % 3 == 0 else ("hidden" if deep_index % 3 == 2 else "deep_forest")
		_add_horror_anchor(coverage, "deep_forest_%02d" % deep_index, category, Vector3(x, _terrain_height(x, z) + 0.8, z), 10.0, 0.7)
		deep_index += 1
	HorrorDirector.configure_chapter(self, player, coverage, Callable(self, "_road_center_x"), Callable(self, "_terrain_height"), Callable(self, "_horror_objective_position"))
	print("Chapter 1 horror coverage registered: %d original anchors; extension regions are registered after their geometry builds." % coverage.size())

func _setup_forest_stalker() -> void:
	## One coarse, hand-built navigation surface covers the existing forest terrain.
	## Paths use normal physics collisions for obstacle resolution; no per-tree nav bake.
	var navigation := NavigationRegion3D.new()
	navigation.name = "ForestStalkerNavigation"
	var nav_mesh := NavigationMesh.new()
	nav_mesh.agent_height = 1.85
	nav_mesh.agent_radius = 0.42
	nav_mesh.cell_size = 0.8
	nav_mesh.cell_height = 0.2
	var vertices := PackedVector3Array()
	var polygon_size := 8.0
	for z_cell in range(28):
		var z0 := -112.0 + float(z_cell) * polygon_size
		var z1 := z0 + polygon_size
		for x_cell in range(28):
			var x0 := -112.0 + float(x_cell) * polygon_size
			var x1 := x0 + polygon_size
			var base_index := vertices.size()
			vertices.append(Vector3(x0, _terrain_height(x0, z0) + 0.05, z0))
			vertices.append(Vector3(x0, _terrain_height(x0, z1) + 0.05, z1))
			vertices.append(Vector3(x1, _terrain_height(x1, z1) + 0.05, z1))
			vertices.append(Vector3(x1, _terrain_height(x1, z0) + 0.05, z0))
			nav_mesh.add_polygon(PackedInt32Array([base_index, base_index + 1, base_index + 2, base_index + 3]))
	nav_mesh.vertices = vertices
	navigation.navigation_mesh = nav_mesh
	generated.add_child(navigation)
	var stalker := FOREST_STALKER_SCENE.instantiate() as ForestStalker
	stalker.name = "Chapter01ForestStalker"
	var spawn_z := 54.0
	var spawn_x := _road_center_x(spawn_z) + 13.5
	stalker.position = Vector3(spawn_x, _terrain_height(spawn_x, spawn_z) + 0.04, spawn_z)
	var patrol: Array[Vector3] = []
	for point_z in [64.0, 34.0, 4.0, -26.0, -56.0, -82.0]:
		var side := 10.5 if int(point_z) % 2 == 0 else -10.5
		var point_x := _road_center_x(point_z) + side
		patrol.append(Vector3(point_x, _terrain_height(point_x, point_z) + 0.04, point_z))
	stalker.player_path = NodePath("../../Player")
	stalker.configure(player, patrol)
	generated.add_child(stalker)
	HorrorDirector.register_active_stalker(stalker)
	var gate := gate_anchor.get_node_or_null("BlackwoodCastleEntrance") as CastleEntranceGate
	if gate != null and not gate.gate_opened.is_connected(stalker.escape_for_chapter_transition):
		gate.gate_opened.connect(stalker.escape_for_chapter_transition)
	print("Chapter 1 active stalker initialized on sampled forest terrain; coarse navigation grid: 28 × 28, patrol nodes: %d." % patrol.size())

func _horror_objective_position() -> Vector3:
	if not GameManager.has_item("flashlight") or not GameManager.has_item("medical_kit"):
		return _car_position
	if not GameManager.has_item("castle_key"):
		return _key_position
	return _gate_position

func horror_minimum_z() -> float:
	return ExpandedRoute.END_Z

func _add_horror_anchor(coverage: Array[Dictionary], event_id: String, category: String, position: Vector3, radius: float, priority: float) -> void:
	coverage.append({
		"id": event_id,
		"category": category,
		"position": position,
		"radius": radius,
		"priority": priority,
		"cooldown": 95.0,
	})

func _exit_tree() -> void:
	if SettingsManager.graphics_preset_changed.is_connected(_apply_graphics_preset):
		SettingsManager.graphics_preset_changed.disconnect(_apply_graphics_preset)
	if SettingsManager.preference_changed.is_connected(_on_graphics_preference_changed):
		SettingsManager.preference_changed.disconnect(_on_graphics_preference_changed)
	if is_instance_valid(HorrorDirector):
		HorrorDirector.clear_chapter()

func _set_objective(text: String) -> void:
	if _current_objective == text:
		return
	_current_objective = text
	if player.has_method("set_objective"):
		player.set_objective(text)

func _collect_meshes(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D and node.mesh != null:
		result.append(node)
	for child in node.get_children():
		_collect_meshes(child, result)

func _mesh_with_active_materials(mesh_node: MeshInstance3D, repair_tree: bool, tint: Color) -> Mesh:
	var copied := mesh_node.mesh.duplicate() as ArrayMesh
	if copied == null:
		push_warning("Could not duplicate imported surface as ArrayMesh for %s (%s); its source material cannot be repaired in this wrapper." % [mesh_node.name, mesh_node.mesh.get_class()])
		return mesh_node.mesh
	for surface_index in copied.get_surface_count():
		var material: Material = mesh_node.get_active_material(surface_index)
		if material == null:
			print("CHAPTER_01_MATERIAL_FALLBACK node=%s mesh=%s type=%s surface=%d" % [mesh_node.name, mesh_node.mesh.resource_path, mesh_node.mesh.get_class(), surface_index])
			var fallback := StandardMaterial3D.new()
			fallback.albedo_color = tint if tint != Color.WHITE else Color(0.24, 0.30, 0.23, 1.0)
			fallback.roughness = 0.96
			copied.surface_set_material(surface_index, fallback)
			if copied.surface_get_material(surface_index) == null:
				push_error("Material repair failed for %s surface %d" % [mesh_node.name, surface_index])
			continue
		if material is StandardMaterial3D and (repair_tree or tint != Color.WHITE):
			var repaired := material.duplicate() as StandardMaterial3D
			if repair_tree:
				repaired.roughness = 0.94
				repaired.metallic = 0.0
			repaired.albedo_color = repaired.albedo_color * tint
			if repair_tree:
				var mesh_name := mesh_node.name.to_lower()
				var material_name := material.resource_name.to_lower()
				if mesh_name.contains("deadbranch") or mesh_name.contains("branch"):
					repaired.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					repaired.alpha_scissor_threshold = 0.35
					repaired.cull_mode = BaseMaterial3D.CULL_DISABLED
				elif material_name == "leaves":
					repaired.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					repaired.alpha_scissor_threshold = 0.42
					repaired.cull_mode = BaseMaterial3D.CULL_DISABLED
			copied.surface_set_material(surface_index, repaired)
		else:
			copied.surface_set_material(surface_index, material)
	_repair_shadow_mesh_materials(copied)
	return copied

func _repair_shadow_mesh_materials(mesh: ArrayMesh) -> void:
	# Some imported GLBs carry a shadow LOD with empty material slots. The visible
	# mesh was repaired above, but RenderingServer also queries those slots.
	if mesh.shadow_mesh == null:
		return
	var shadow := mesh.shadow_mesh.duplicate() as ArrayMesh
	if shadow == null:
		mesh.shadow_mesh = null
		return
	for surface_index in shadow.get_surface_count():
		if shadow.surface_get_material(surface_index) != null:
			continue
		var material: Material = null
		if mesh.get_surface_count() > 0:
			material = mesh.surface_get_material(mini(surface_index, mesh.get_surface_count() - 1))
		if material == null:
			var fallback := StandardMaterial3D.new()
			fallback.albedo_color = Color(0.2, 0.24, 0.2, 1.0)
			fallback.roughness = 1.0
			material = fallback
		shadow.surface_set_material(surface_index, material)
	mesh.shadow_mesh = shadow

func _debug_missing_mesh_materials(mesh: Mesh, label: String) -> void:
	if mesh == null:
		push_error("NULL_MESH %s" % label)
		return
	for surface_index in mesh.get_surface_count():
		var material := mesh.surface_get_material(surface_index)
		if material == null:
			print("MISSING_VISIBLE_SURFACE_MATERIAL %s surface=%d class=%s" % [label, surface_index, mesh.get_class()])
		elif not material.get_rid().is_valid():
			print("INVALID_VISIBLE_MATERIAL_RID %s surface=%d class=%s name=%s" % [label, surface_index, material.get_class(), material.resource_name])
	if mesh is ArrayMesh and (mesh as ArrayMesh).shadow_mesh != null:
		var shadow := (mesh as ArrayMesh).shadow_mesh
		for surface_index in shadow.get_surface_count():
			var shadow_material := shadow.surface_get_material(surface_index)
			if shadow_material == null:
				print("MISSING_SHADOW_SURFACE_MATERIAL %s surface=%d class=%s" % [label, surface_index, shadow.get_class()])
			elif not shadow_material.get_rid().is_valid():
				print("INVALID_SHADOW_MATERIAL_RID %s surface=%d class=%s name=%s" % [label, surface_index, shadow_material.get_class(), shadow_material.resource_name])

func _grounding_bounds(meshes: Array[MeshInstance3D], source_root: Node3D) -> AABB:
	var bark_meshes: Array[MeshInstance3D] = []
	for mesh_node in meshes:
		var mesh_name := mesh_node.name.to_lower()
		if mesh_name.contains("bark") or mesh_name.contains("trunk"):
			bark_meshes.append(mesh_node)
	return _meshes_bounds(bark_meshes if not bark_meshes.is_empty() else meshes, source_root)

func _aabb_corners(bounds: AABB) -> Array[Vector3]:
	var corners: Array[Vector3] = []
	for x in [bounds.position.x, bounds.end.x]:
		for y in [bounds.position.y, bounds.end.y]:
			for z in [bounds.position.z, bounds.end.z]:
				corners.append(Vector3(x, y, z))
	return corners

func _meshes_bounds(meshes: Array[MeshInstance3D], source_root: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for mesh_node in meshes:
		var relative := _relative_transform_to_root(source_root, mesh_node)
		var source_bounds := mesh_node.mesh.get_aabb()
		for x in [source_bounds.position.x, source_bounds.end.x]:
			for y in [source_bounds.position.y, source_bounds.end.y]:
				for z in [source_bounds.position.z, source_bounds.end.z]:
					var point := relative * Vector3(x, y, z)
					result = AABB(point, Vector3.ZERO) if first else result.expand(point)
					first = false
	return result

func _relative_transform_to_root(root: Node, node: Node3D) -> Transform3D:
	var chain: Array[Node3D] = []
	var current: Node = node
	while current != root and current != null:
		if current is Node3D:
			chain.push_front(current as Node3D)
		current = current.get_parent()
	var result := Transform3D.IDENTITY
	for item in chain:
		result = result * item.transform
	return result
