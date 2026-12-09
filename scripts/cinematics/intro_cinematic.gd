extends Node3D

const CHAPTER_1 := "res://scenes/chapters/chapter_01/chapter_01.tscn"
const CASTLE_DESKTOP := "res://assets/Hohenzollern_Castle_(blend)/Hohenzollern_Castle.blend"
const CASTLE_MOBILE := "res://assets/mobile/Hohenzollern_Castle_mobile_lod.glb"
const WEDDING_TABLE := "res://assets/Round_table_and_chair/Round_table_and chairs.fbx"
const WEDDING_STAGE := "res://assets/traditional_wedding_stage_decoration.glb"
const BRIDE := "res://assets/WhiteWeddingDressGirl.fbx"
const CAR := "res://scenes/environment/vehicles/Car_Free_01.tscn"
const KEY_MODEL := "res://assets/Key.fbx"

@onready var stage: Node3D = $Stage
@onready var camera: Camera3D = $Camera3D
@onready var voice: AudioStreamPlayer = $Voice
@onready var ambience: AudioStreamPlayer = $Ambience
@onready var subtitle: Label = $UI/Subtitle
@onready var overlay: ColorRect = $UI/Overlay
@onready var skip_button: Button = $UI/Controls/Skip
@onready var pause_button: Button = $UI/Controls/Pause
@onready var cinematic_animation: AnimationPlayer = $AnimationPlayer

var _index := 0
var _busy := false
var _finished := false
var _paused := false
var _hold_timer: SceneTreeTimer
var _room_lights: Array[Light3D] = []
var _hall_walls: Array[MeshInstance3D] = []
var _castle_light: OmniLight3D
var _story_key_light: OmniLight3D
var _wedding_stage: Node3D
var _cinematic_environment: Environment
var _cues: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	skip_button.pressed.connect(_finish)
	pause_button.pressed.connect(_toggle_pause)
	var subtitle_scale := clampf(get_viewport().get_visible_rect().size.y / 648.0, 0.9, 1.45)
	subtitle.add_theme_font_size_override("font_size", int(float(SettingsManager.get_all_settings().get("subtitle_size", 25)) * subtitle_scale))
	_build_environment()
	_build_stage()
	_load_timeline()
	AudioManager.stop_ambience(0.5)
	AudioManager.play_ambience_layer("heavy_rain", "Ambience", -29.0, 1.5)
	_play_next()
	_fade(0.0, 1.2)

func _exit_tree() -> void:
	get_tree().paused = false
	AudioManager.stop_ambience_layer("heavy_rain", 0.5)
	AudioManager.stop_ambience_layer("suspense", 0.5)
	AudioManager.stop_ambience_layer("wind", 0.5)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()
	elif event.is_action_pressed("ui_cancel"):
		_toggle_pause()
	elif event.is_action_pressed("ui_accept") and _paused:
		_toggle_pause()

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.011, 0.017)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.22, 0.20, 0.17)
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := $WorldEnvironment as WorldEnvironment
	we.environment = env
	_cinematic_environment = env

func _build_stage() -> void:
	var floor := MeshInstance3D.new()
	floor.name = "CinematicFloor"
	var plane := PlaneMesh.new()
	plane.size = Vector2(70, 70)
	floor.mesh = plane
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color(0.12, 0.105, 0.088)
	ground.roughness = 0.66
	floor.material_override = ground
	stage.add_child(floor)
	var wall_material := StandardMaterial3D.new()
	wall_material.albedo_color = Color(0.12, 0.105, 0.09, 1.0)
	wall_material.roughness = 0.88
	wall_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for wall_data in [
		{"position":Vector3(0, 4.0, -10.0), "rotation":Vector3(90, 0, 0), "size":Vector2(24, 8)},
		{"position":Vector3(-9.0, 4.0, -2.0), "rotation":Vector3(90, 90, 0), "size":Vector2(17, 8)},
		{"position":Vector3(9.0, 4.0, -2.0), "rotation":Vector3(90, -90, 0), "size":Vector2(17, 8)},
	]:
		var wall := MeshInstance3D.new()
		wall.name = "WeddingHallWall"
		var wall_mesh := PlaneMesh.new()
		wall_mesh.size = wall_data.size
		wall.mesh = wall_mesh
		wall.material_override = wall_material
		wall.position = wall_data.position
		wall.rotation_degrees = wall_data.rotation
		stage.add_child(wall)
		_hall_walls.append(wall)
	var column_material := StandardMaterial3D.new()
	column_material.albedo_color = Color(0.075, 0.07, 0.065)
	column_material.roughness = 0.9
	for x in [-8.5, 8.5]:
		for z in [-8.8, 0.0]:
			var column := MeshInstance3D.new()
			column.name = "WeddingHallColumn"
			var column_mesh := BoxMesh.new()
			column_mesh.size = Vector3(0.45, 8.0, 0.55)
			column.mesh = column_mesh
			column.material_override = column_material
			column.position = Vector3(x, 4.0, z)
			stage.add_child(column)
			_hall_walls.append(column)
	var key_scene := load(KEY_MODEL) as PackedScene
	if key_scene:
		var key := key_scene.instantiate()
		key.name = "StoryKey"
		key.position = Vector3(0.1, 0.25, -1.3)
		key.scale = Vector3.ONE * 0.08
		stage.add_child(key)
	_story_key_light = OmniLight3D.new()
	_story_key_light.name = "ParcelKeyWarmLight"
	_story_key_light.position = Vector3(0.1, 1.25, -1.0)
	_story_key_light.light_color = Color(1.0, 0.72, 0.38)
	_story_key_light.light_energy = 1.1
	_story_key_light.omni_range = 3.0
	_story_key_light.shadow_enabled = false
	stage.add_child(_story_key_light)
	var tables := load(WEDDING_TABLE) as PackedScene
	if tables:
		var table := tables.instantiate()
		table.name = "WeddingFurniture"
		table.position = Vector3(0, -0.15, -2.0)
		table.scale = Vector3.ONE
		stage.add_child(table)
	var wedding_stage_scene := load(WEDDING_STAGE) as PackedScene
	if wedding_stage_scene:
		var wedding_art := Node3D.new()
		wedding_art.name = "TraditionalWeddingStage"
		wedding_art.scale = Vector3.ONE * 0.9
		wedding_art.position = Vector3(-2.03985, 0.15634, -3.98605)
		var wedding_art_instance := wedding_stage_scene.instantiate()
		wedding_art.add_child(wedding_art_instance)
		stage.add_child(wedding_art)
		_wedding_stage = wedding_art
	var bride := load(BRIDE) as PackedScene
	if bride:
		var khushi := bride.instantiate()
		khushi.name = "KhushiWeddingModel"
		khushi.position = Vector3(-1.25, 0, -3.3)
		khushi.scale = Vector3.ONE * 1.65
		stage.add_child(khushi)
	var castle_path := CASTLE_MOBILE if OS.has_feature("mobile") else CASTLE_DESKTOP
	var castle := load(castle_path) as PackedScene
	if castle:
		var castle_node := castle.instantiate()
		castle_node.name = "BlackwoodEstablishingCastle"
		castle_node.position = Vector3(0, 8.0, -35)
		castle_node.scale = Vector3.ONE * 0.28
		stage.add_child(castle_node)
	var car_scene := load(CAR) as PackedScene
	if car_scene:
		var car := car_scene.instantiate()
		car.name = "JourneyCar"
		car.position = Vector3(0, 0, -4)
		car.visible = false
		for x in [-0.7, 0.7]:
			var headlight := SpotLight3D.new()
			headlight.name = "CinematicHeadlight"
			headlight.position = Vector3(x, 0.76, 2.1)
			headlight.rotation_degrees.y = 180.0
			headlight.light_color = Color(1.0, 0.83, 0.61)
			headlight.light_energy = 2.2
			headlight.spot_range = 27.0
			headlight.spot_angle = 28.0
			headlight.shadow_enabled = false
			car.add_child(headlight)
		stage.add_child(car)
	for position in [Vector3(-4, 2.2, -3), Vector3(4, 2.2, -3), Vector3(-3.5, 2.2, -7), Vector3(3.5, 2.2, -7)]:
		var candle := OmniLight3D.new()
		candle.position = position
		candle.light_color = Color(1.0, 0.57, 0.29)
		candle.light_energy = 0.10
		candle.omni_range = 3.5
		candle.shadow_enabled = false
		stage.add_child(candle)
		_room_lights.append(candle)
	var soft_key := DirectionalLight3D.new()
	soft_key.name = "WeddingHallSoftKey"
	soft_key.rotation_degrees = Vector3(-35, -18, 0)
	soft_key.light_color = Color(1.0, 0.82, 0.63)
	soft_key.light_energy = 0.62
	soft_key.shadow_enabled = false
	stage.add_child(soft_key)
	_room_lights.append(soft_key)
	_castle_light = OmniLight3D.new()
	_castle_light.name = "CastleEstablishingFill"
	_castle_light.position = Vector3(0, 11, -30)
	_castle_light.light_color = Color(0.58, 0.65, 0.82)
	_castle_light.light_energy = 3.5
	_castle_light.omni_range = 38.0
	_castle_light.shadow_enabled = false
	stage.add_child(_castle_light)
	camera.position = Vector3(0, 3.4, 8)
	camera.look_at(Vector3(0, 1.1, -4))

func _play_next() -> void:
	if _busy: return
	if _index >= _cues.size():
		_play_title_and_chapter_cards()
		return
	var cue: Dictionary = _cues[_index]
	_show_stage(str(cue.stage))
	if _index == 0:
		_show_stage("castle_establishing")
		await _title_card("SPECIAL THANKS\n\nHariom & Khushi\nfor contributing their names to this game.", 3.5)
		await _title_card("17 NOVEMBER 1998  ·  BLACKWOOD CASTLE", 2.3)
		await get_tree().create_timer(3.0, false, false, true).timeout
		_show_stage(str(cue.stage))
	elif _index == 3:
		await _title_card("SEVEN YEARS LATER  ·  2005", 2.4)
	if _busy: return
	subtitle.text = str(cue.subtitle) if SettingsManager.get_all_settings().get("subtitles", true) else ""
	var audio_key := str(cue.voice)
	if audio_key.is_empty():
		await get_tree().create_timer(float(cue.hold), false, false, true).timeout
		if _busy or _paused: return
		_index += 1
		_play_next()
		return
	var stream := load(AudioManager.AUDIO_REGISTRY[audio_key]) as AudioStream
	if stream == null:
		push_error("Intro voice stream is unavailable: " + audio_key)
		_index += 1
		_play_next()
		return
	voice.stream = stream
	voice.bus = "Voice"
	voice.volume_db = -1.0
	voice.play()
	if audio_key == "intro_6":
		_show_stage("drive")
		await get_tree().create_timer(maxf(stream.get_length() * 0.46, 1.0), false, false, true).timeout
		if _busy or _paused: return
		_show_stage("crash")
	if audio_key == "intro_5":
		AudioManager.play_ambience_layer("suspense", "Ambience", -36.0, 1.0)
	await get_tree().create_timer(stream.get_length(), false, false, true).timeout
	if _busy or _paused: return
	subtitle.text = ""
	await get_tree().create_timer(float(cue.hold), false, false, true).timeout
	if _busy or _paused: return
	_index += 1
	_play_next()

func _load_timeline() -> void:
	var file := FileAccess.open("res://resources/cinematics/intro_timeline.json", FileAccess.READ)
	if file == null:
		push_error("Intro timeline file is missing")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and parsed.get("cues", []) is Array:
		_cues = parsed.get("cues", [])

func _show_stage(stage_name: String) -> void:
	var camera_target := Vector3(0, 2.7, 6)
	var look_target := Vector3(0, 1.0, -3)
	for child in stage.get_children():
		if child is Node3D and child.name not in ["CinematicFloor", "WeddingFurniture", "KhushiWeddingModel", "BlackwoodEstablishingCastle", "StoryKey", "JourneyCar"]:
			child.visible = false
	var bride := stage.get_node_or_null("KhushiWeddingModel")
	var car := stage.get_node_or_null("JourneyCar")
	var key := stage.get_node_or_null("StoryKey")
	var castle := stage.get_node_or_null("BlackwoodEstablishingCastle")
	var furniture := stage.get_node_or_null("WeddingFurniture")
	if bride: bride.visible = stage_name in ["wedding", "empty_hall"]
	if _wedding_stage:
		_wedding_stage.visible = stage_name in ["wedding", "blackout", "empty_hall"]
	if furniture: furniture.visible = stage_name in ["wedding", "empty_hall", "parcel", "recorder"]
	if car: car.visible = stage_name in ["crash", "drive"]
	if key: key.visible = stage_name in ["parcel", "recorder", "crash"]
	if castle: castle.visible = stage_name in ["wedding", "castle_establishing"]
	for wall in _hall_walls:
		wall.visible = stage_name in ["wedding", "blackout", "empty_hall"]
	for light in _room_lights:
		light.visible = stage_name in ["wedding", "empty_hall", "parcel", "recorder"]
	if _cinematic_environment:
		_cinematic_environment.ambient_light_energy = 0.0 if stage_name == "blackout" else 0.52
	if _castle_light:
		_castle_light.visible = stage_name == "castle_establishing"
	if _story_key_light:
		_story_key_light.visible = stage_name in ["parcel", "recorder"]
	match stage_name:
		"castle_establishing":
			look_target = Vector3(0, 8.0, -35)
			camera_target = Vector3(0, 7.0, 10)
		"wedding":
			look_target = Vector3(-0.7, 1.2, -2.7)
			camera_target = Vector3(1.7, 1.7, 1.8)
			AudioManager.play_ambience_layer("wind", "Ambience", -39.0, 0.8)
		"blackout":
			look_target = Vector3(0, 1, -3)
			camera_target = Vector3(0, 1.6, 2)
			AudioManager.play_sfx("thunderstorm", "SFX")
		"empty_hall":
			look_target = Vector3(0, 1.4, -3.3)
			camera_target = Vector3(0.1, 1.7, 4)
			AudioManager.play_ambience_layer("suspense", "Ambience", -29.0, 1.1)
		"parcel", "recorder":
			look_target = Vector3(0.1, 0.8, -1.0)
			camera_target = Vector3(0, 1.35, 2.0)
			# Frame the existing castle key clearly on the available tabletop. The project
			# has no parcel/recorder model, so avoid implying either is present.
			if key: key.position = Vector3(0.1, 0.84, -1.0)
		"drive", "crash":
			look_target = Vector3(0, 1.0, -5)
			camera_target = Vector3(0, 2.0, 3)
			if car:
				car.position = Vector3(0, 0, -18) if stage_name == "drive" else Vector3(0, 0, -4)
				if stage_name == "drive":
					create_tween().tween_property(car, "position", Vector3(0, 0, -4), 8.0).set_trans(Tween.TRANS_SINE)
			if stage_name == "crash":
				var shake := 0.14 if not bool(SettingsManager.get_all_settings().get("reduced_camera_shake", false)) else 0.0
				camera_target.x += shake
	if cinematic_animation.has_animation_library("Cinematic"):
		cinematic_animation.remove_animation_library("Cinematic")
	var library := AnimationLibrary.new()
	var shot := Animation.new()
	shot.length = 3.3
	var position_track := shot.add_track(Animation.TYPE_VALUE)
	shot.track_set_path(position_track, NodePath("Camera3D:position"))
	shot.track_set_interpolation_type(position_track, Animation.INTERPOLATION_CUBIC)
	shot.track_insert_key(position_track, 0.0, camera.position)
	shot.track_insert_key(position_track, shot.length, camera_target)
	library.add_animation("shot", shot)
	cinematic_animation.root_node = NodePath("..")
	cinematic_animation.add_animation_library("Cinematic", library)
	cinematic_animation.play("Cinematic/shot")
	var look_tween := create_tween()
	look_tween.tween_method(func(point: Vector3): camera.look_at(point), camera.global_position, look_target, 3.3)

func _title_card(text: String, duration: float) -> void:
	var card := Label.new()
	card.text = text
	card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.add_theme_font_size_override("font_size", 23)
	card.add_theme_color_override("font_color", Color(0.8, 0.72, 0.55))
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	$UI.add_child(card)
	await get_tree().create_timer(duration, false, false, true).timeout
	card.queue_free()

func _play_title_and_chapter_cards() -> void:
	if _busy: return
	_busy = true
	voice.stop()
	subtitle.text = ""
	await _title_card("WRITTEN, PRODUCED & DIRECTED BY\n\nSHUBHAM SINGH", 3.2)
	var logo := TextureRect.new()
	logo.texture = load("res://ui/art/the_last_vow_logo.png")
	logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	logo.position = Vector2(-320, -145)
	logo.size = Vector2(640, 230)
	$UI.add_child(logo)
	var tagline := Label.new()
	tagline.text = "Some promises survive even death."
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	tagline.position = Vector2(-300, 90)
	tagline.size = Vector2(600, 48)
	tagline.add_theme_font_size_override("font_size", 21)
	tagline.add_theme_color_override("font_color", Color(0.83, 0.78, 0.68))
	$UI.add_child(tagline)
	await get_tree().create_timer(4.4, false, false, true).timeout
	logo.queue_free(); tagline.queue_free()
	await _title_card("CHAPTER I\n\nTHE FORGOTTEN ROAD", 3.5)
	_busy = false
	GameManager.wake_intro_pending = true
	_finish()

func _fade(target: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(overlay, "color:a", target, duration)

func _toggle_pause() -> void:
	_paused = not _paused
	voice.stream_paused = _paused
	ambience.stream_paused = _paused
	if _paused:
		get_tree().paused = true
		pause_button.text = "RESUME"
		AudioManager.set_ambience_layer_paused("heavy_rain", true)
		AudioManager.set_ambience_layer_paused("suspense", true)
		AudioManager.set_ambience_layer_paused("wind", true)
	else:
		get_tree().paused = false
		pause_button.text = "PAUSE"
		AudioManager.set_ambience_layer_paused("heavy_rain", false)
		AudioManager.set_ambience_layer_paused("suspense", false)
		AudioManager.set_ambience_layer_paused("wind", false)

func _finish() -> void:
	if _finished: return
	_finished = true
	_busy = true
	get_tree().paused = false
	voice.stop()
	ambience.stop()
	subtitle.text = ""
	GameManager.start_new_game()
	GameManager.session_started = true
	GameManager.wake_intro_pending = true
	GameManager.set_chapter("chapter_01")
	AudioManager.stop_ambience_layer("heavy_rain", 0.4)
	AudioManager.stop_ambience_layer("suspense", 0.4)
	_fade(1.0, 1.15)
	await get_tree().create_timer(1.2).timeout
	SceneManager.change_to(CHAPTER_1)
