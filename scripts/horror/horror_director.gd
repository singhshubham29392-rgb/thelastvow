extends Node
## One low-frequency director for Chapter 1. Coverage data is supplied by the level,
## using its terrain and road functions so authored events stay grounded and in bounds.

const FearControllerScript = preload("res://scripts/horror/fear_controller.gd")
const RouteMonitorScript = preload("res://scripts/horror/forest_route_monitor.gd")
const JumpscareControllerScript = preload("res://scripts/horror/jumpscare_controller.gd")
const HorrorEventScript = preload("res://scripts/horror/horror_event.gd")
const HorrorZoneScene = preload("res://scenes/horror/HorrorZone.tscn")
# The imported skeleton used by the active stalker. Ambient watchers reuse the
# same rig so every appearance is a living, animated body instead of a statue.
const APPARITION_RIG: PackedScene = preload("res://assets/animations/Zombie Idle.fbx")
const APPARITION_ANIMATIONS: AnimationLibrary = preload("res://resources/enemies/zombie_animation_library.tres")

signal event_started(event_id: String, category: String, kind: String)
signal event_experienced(event_id: String, category: String, kind: String, presentation: String)
signal event_diagnostic(reason: String, event_id: String)
signal apparition_visible(style: String)

var _world: Node3D
var _player: Node3D
var _road_x: Callable
var _terrain_y: Callable
var _objective_position: Callable
var _anchors: Array[Dictionary] = []
var _zones: Array[Area3D] = []
var _anchor_cooldowns: Dictionary = {}
var _region_cooldowns: Dictionary = {}
var _used_this_visit: Dictionary = {}
var _region_visits: Dictionary = {}
var _previous_region := ""
var _fear: ForestFearController = FearControllerScript.new()
var _route: ForestRouteMonitor = RouteMonitorScript.new()
var _jumpscare: ForestJumpscareController = JumpscareControllerScript.new()
var _sample_timer := 0.0
var _event_timer := 35.0
var _global_event_ready_at := 0.0
var _backtrack_cooldown := 0.0
var _offroad_cooldown := 0.0
var _rng := RandomNumberGenerator.new()
var _silence_until := 0.0
var _restore_audio_at := 0.0
var _was_paused := false
var _last_event_time := -100.0
var _last_event_id := ""
var _strong_event_ready_at := 0.0
var _active_figure: Node3D
var _active_figure_model: Node
var _active_figure_animation: AnimationPlayer
var _active_figure_uses_rig := false
var _figure_ground_offset := 0.0
var _monster_scene: PackedScene
var _pending_look: Dictionary = {}
var _player_ready_at := 0.0
var _app_paused_tree := false
var _tree_was_paused_before_app := false
var _story_broadcast_until := 0.0
var _pending_key_event := false
var _debug_layer: CanvasLayer
var _debug_label: Label
var _debug_markers: Array[MeshInstance3D] = []
var _key_reveal_timer: Timer
var _forced_cue_id := ""
var _active_stalker: Node3D
var _pending_route_encounters: Array[Dictionary] = []
var _event_stats: Dictionary = {"roaming_attempts": 0, "no_anchor": 0, "cooldown_blocked": 0, "no_eligible_cue": 0, "probability_rejected": 0, "presentation_failed": 0, "scheduled": 0, "budget_rejected": 0, "experienced": 0}
var _last_diagnostic_emit := 0.0

const CUE_POOLS := {
	"accident": [
		{"id":"accident_steps_behind", "kind":"sound", "audio":"forest_footsteps", "direction":"behind", "probability":0.42, "fear":0.08},
		{"id":"accident_leaves_left", "kind":"sound", "audio":"leaves", "direction":"left", "probability":0.54, "fear":0.04},
		{"id":"accident_horn", "kind":"car_horn", "audio":"car_horn", "direction":"near", "probability":0.1, "fear":0.12, "cooldown":220.0},
		{"id":"accident_watcher", "kind":"apparition", "audio":"monster_growl", "direction":"ahead", "probability":0.18, "fear":0.16, "style":"still"},
		{"id":"accident_owl_far", "kind":"sound", "audio":"owl", "direction":"far", "probability":0.42, "fear":0.03},
	],
	"main_road": [
		{"id":"steps_ahead_stop", "kind":"sound", "audio":"forest_footsteps", "direction":"ahead", "probability":0.36, "fear":0.07},
		{"id":"leaves_behind_turn", "kind":"sound", "audio":"leaves", "direction":"behind", "probability":0.45, "fear":0.04},
		{"id":"growl_opposite_roadside", "kind":"sound", "audio":"monster_growl", "direction":"opposite", "probability":0.19, "fear":0.14},
		{"id":"roadside_branch_break", "kind":"sound", "audio":"branch_break", "direction":"opposite", "probability":0.16, "fear":0.1},
		{"id":"owl_between_trees", "kind":"sound", "audio":"owl", "direction":"side", "probability":0.43, "fear":0.03},
		{"id":"wolf_far_ahead", "kind":"sound", "audio":"wolf_howl", "direction":"far", "probability":0.3, "fear":0.06},
		{"id":"road_figure_crossing", "kind":"crossing", "audio":"monster_growl", "direction":"ahead", "probability":0.13, "fear":0.18, "strong":true, "style":"crossing"},
		{"id":"rain_sudden_hush", "kind":"silence", "audio":"", "direction":"side", "probability":0.17, "fear":0.11},
		{"id":"road_lightning_silhouette", "kind":"lightning", "audio":"thunderstorm", "direction":"ahead", "probability":0.08, "fear":0.16, "strong":true, "style":"still"},
	],
	"woods": [
		{"id":"footsteps_between_trees", "kind":"sound", "audio":"forest_footsteps", "direction":"side", "probability":0.45, "fear":0.08},
		{"id":"leaves_right_rustle", "kind":"sound", "audio":"leaves", "direction":"right", "probability":0.52, "fear":0.04},
		{"id":"dark_figure_watching", "kind":"apparition", "audio":"monster_growl", "direction":"ahead", "probability":0.19, "fear":0.16, "style":"still"},
		{"id":"woods_distant_cry", "kind":"sound", "audio":"distant_crying", "direction":"far", "probability":0.12, "fear":0.15, "range":52.0},
		{"id":"woods_branch_snap", "kind":"sound", "audio":"branch_break", "direction":"behind", "probability":0.21, "fear":0.1},
		{"id":"figure_vanishes_tree_line", "kind":"crossing", "audio":"forest_footsteps", "direction":"ahead", "probability":0.13, "fear":0.18, "style":"crossing"},
		{"id":"flashlight_stutter", "kind":"flashlight", "audio":"leaves", "direction":"behind", "probability":0.14, "fear":0.13},
		{"id":"deep_forest_growl", "kind":"sound", "audio":"monster_growl", "direction":"opposite", "probability":0.34, "fear":0.16},
		{"id":"deep_wolf_call", "kind":"sound", "audio":"wolf_howl", "direction":"far", "probability":0.36, "fear":0.08},
	],
	"wrong_turn": [
		{"id":"wrong_turn_steps_follow", "kind":"sound", "audio":"forest_footsteps", "direction":"behind", "probability":0.43, "fear":0.13},
		{"id":"wrong_turn_whispers", "kind":"sound", "audio":"whispers_screams", "direction":"side", "probability":0.16, "fear":0.16, "range":36.0},
		{"id":"wrong_turn_silhouette", "kind":"apparition", "audio":"monster_growl", "direction":"ahead", "probability":0.16, "fear":0.19, "style":"still", "strong":true},
		{"id":"wrong_turn_flashlight_fade", "kind":"flashlight", "audio":"leaves", "direction":"side", "probability":0.18, "fear":0.15},
		{"id":"wrong_turn_silence", "kind":"silence", "audio":"", "direction":"behind", "probability":0.28, "fear":0.09},
		{"id":"wrong_turn_wolf_far", "kind":"sound", "audio":"wolf_howl", "direction":"far", "probability":0.35, "fear":0.09},
	],
	"dead_end": [
		{"id":"dead_end_return_watcher", "kind":"apparition", "audio":"forest_footsteps", "direction":"ahead", "probability":0.24, "fear":0.2, "style":"still", "strong":true},
		{"id":"dead_end_face_lunge", "kind":"jumpscare", "audio":"jumpscare_stinger", "direction":"ahead", "probability":0.08, "fear":0.25, "intensity":0.92, "style":"close", "strong":true},
		{"id":"dead_end_scream", "kind":"sound", "audio":"female_scream", "direction":"behind", "probability":0.08, "fear":0.21, "range":30.0},
		{"id":"dead_end_steps_approach", "kind":"sound", "audio":"forest_footsteps", "direction":"behind", "probability":0.42, "fear":0.13},
		{"id":"dead_end_growl_near", "kind":"sound", "audio":"monster_growl", "direction":"left", "probability":0.25, "fear":0.17},
		{"id":"dead_end_quiet", "kind":"silence", "audio":"", "direction":"side", "probability":0.35, "fear":0.08},
	],
	"backtrack": [
		{"id":"backtrack_steps_old_direction", "kind":"sound", "audio":"forest_footsteps", "direction":"behind", "probability":0.44, "fear":0.12},
		{"id":"backtrack_car_growl", "kind":"sound", "audio":"monster_growl", "direction":"far", "probability":0.22, "fear":0.18},
		{"id":"backtrack_shadow_return", "kind":"apparition", "audio":"leaves", "direction":"ahead", "probability":0.16, "fear":0.17, "style":"still"},
		{"id":"backtrack_breathing", "kind":"sound", "audio":"breath_stinger", "direction":"behind", "probability":0.14, "fear":0.13},
		{"id":"backtrack_owl", "kind":"sound", "audio":"owl", "direction":"side", "probability":0.4, "fear":0.04},
	],
	"castle_approach": [
		{"id":"castle_heavy_following_steps", "kind":"sound", "audio":"forest_footsteps", "direction":"behind", "probability":0.55, "fear":0.18},
		{"id":"castle_growl_side", "kind":"sound", "audio":"monster_growl", "direction":"opposite", "probability":0.4, "fear":0.22},
		{"id":"castle_lightning_figure", "kind":"lightning", "audio":"thunderstorm", "direction":"ahead", "probability":0.14, "fear":0.2, "strong":true, "style":"still"},
		{"id":"castle_shadow_road", "kind":"crossing", "audio":"forest_footsteps", "direction":"ahead", "probability":0.14, "fear":0.2, "style":"crossing", "strong":true},
		{"id":"castle_tension_hush", "kind":"silence", "audio":"", "direction":"behind", "probability":0.16, "fear":0.14},
	],
	"hidden": [
		{"id":"hidden_watcher_rock", "kind":"apparition", "audio":"monster_growl", "direction":"ahead", "probability":0.18, "fear":0.2, "style":"still", "strong":true},
		{"id":"hidden_footsteps", "kind":"sound", "audio":"forest_footsteps", "direction":"behind", "probability":0.4, "fear":0.12},
		{"id":"hidden_brush_rustle", "kind":"sound", "audio":"leaves", "direction":"right", "probability":0.5, "fear":0.04},
		{"id":"hidden_radio_interference", "kind":"sound", "audio":"radio_static", "direction":"far", "probability":0.17, "fear":0.1, "range":34.0},
		{"id":"hidden_demon_laugh", "kind":"sound", "audio":"demon_laugh", "direction":"far", "probability":0.08, "fear":0.18, "range":50.0},
		{"id":"hidden_lightning_reveal", "kind":"lightning", "audio":"thunderstorm", "direction":"ahead", "probability":0.1, "fear":0.2, "strong":true, "style":"still"},
	],
}

func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not GameManager.item_added.is_connected(_on_item_added):
		GameManager.item_added.connect(_on_item_added)

func configure_chapter(world: Node3D, player: Node3D, anchors: Array[Dictionary], road_x: Callable, terrain_y: Callable, objective_position: Callable = Callable()) -> void:
	clear_chapter()
	_world = world
	_player = player
	_road_x = road_x
	_terrain_y = terrain_y
	_objective_position = objective_position
	_anchors = anchors.duplicate(true)
	_route = RouteMonitorScript.new()
	_event_timer = _rng.randf_range(7.0, 11.0)
	_global_event_ready_at = Time.get_ticks_msec() / 1000.0 + _rng.randf_range(7.0, 12.0)
	_player_ready_at = Time.get_ticks_msec() / 1000.0 + 8.0
	_monster_scene = ResourceLoader.load("res://assets/monster+insects.fbx") as PackedScene
	_create_spatial_zones()
	if GameManager.has_item("castle_key") and not GameManager.horror_flags.has("chapter_01_castle_key_event"):
		GameManager.horror_flags["chapter_01_castle_key_event"] = true
	if is_instance_valid(player):
		_route.sample(player.global_position, _road_x, 0.0, _get_objective_position())
	if _debug_enabled(): _create_debug_overlay()

func register_active_stalker(stalker: Node3D) -> void:
	_active_stalker = stalker

func register_additional_anchors(additional: Array[Dictionary]) -> void:
	# Chapter extensions register only their nearby anchors after geometry is
	# ready. Keep the same cooldown and spatial-zone system for every region.
	var known_ids: Dictionary = {}
	for anchor in _anchors:
		known_ids[str(anchor.get("id", ""))] = true
	for anchor in additional:
		var event_id := str(anchor.get("id", ""))
		if event_id.is_empty() or known_ids.has(event_id):
			continue
		var copy: Dictionary = anchor.duplicate(true)
		_anchors.append(copy)
		known_ids[event_id] = true
		_create_spatial_zone(copy)

func is_story_broadcast_active() -> bool:
	return Time.get_ticks_msec() / 1000.0 < _story_broadcast_until

func clear_chapter() -> void:
	if _restore_audio_at > 0.0:
		_restore_forest_audio()
	_world = null
	_player = null
	_active_stalker = null
	if is_instance_valid(_active_figure):
		_active_figure.queue_free()
	_active_figure = null
	for zone in _zones:
		if is_instance_valid(zone):
			zone.queue_free()
	_zones.clear()
	_anchors.clear()
	_anchor_cooldowns.clear()
	_region_cooldowns.clear()
	_used_this_visit.clear()
	_region_visits.clear()
	_previous_region = ""
	_pending_look.clear()
	_pending_route_encounters.clear()
	_event_stats = {"roaming_attempts": 0, "no_anchor": 0, "cooldown_blocked": 0, "no_eligible_cue": 0, "probability_rejected": 0, "presentation_failed": 0, "scheduled": 0, "budget_rejected": 0, "experienced": 0}
	if is_instance_valid(_key_reveal_timer):
		_key_reveal_timer.stop()
		_key_reveal_timer.queue_free()
	_key_reveal_timer = null
	_sample_timer = 0.0
	_story_broadcast_until = 0.0
	_pending_key_event = false
	_silence_until = 0.0
	_restore_audio_at = 0.0
	_fear = FearControllerScript.new()
	_route = RouteMonitorScript.new()
	_jumpscare.clear()
	AudioManager.set_looping_sfx("heartbeat", false)
	AudioManager.stop_positional_group("horror")
	AudioManager.stop_positional_group("monster")
	AudioManager.stop_positional_loops()
	AudioManager.stop_ambience(0.5)
	AudioManager.stop_ambience_layer("wind", 0.5)
	AudioManager.stop_ambience_layer("heavy_rain", 0.5)
	if is_instance_valid(_debug_layer):
		_debug_layer.queue_free()
	_debug_layer = null
	_debug_label = null
	_debug_markers.clear()

func _process(delta: float) -> void:
	if not is_instance_valid(_world) or not is_instance_valid(_player) or _anchors.is_empty():
		return
	if get_tree().paused:
		_was_paused = true
		return
	if _was_paused:
		_route.sample(_player.global_position, _road_x, 0.0, _get_objective_position())
		_was_paused = false
	_sample_timer += delta
	if _sample_timer < 0.65:
		if _restore_audio_at > 0.0 and Time.get_ticks_msec() / 1000.0 >= _restore_audio_at:
			_restore_forest_audio()
		return
	var step := _sample_timer
	_sample_timer = 0.0
	_tick(step)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and not _app_paused_tree:
		_tree_was_paused_before_app = get_tree().paused
		_app_paused_tree = true
		get_tree().paused = true
		AudioManager.set_audio_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED and _app_paused_tree:
		_app_paused_tree = false
		get_tree().paused = _tree_was_paused_before_app
		AudioManager.set_audio_paused(_tree_was_paused_before_app)

func _get_objective_position() -> Vector3:
	if _objective_position.is_valid():
		return _objective_position.call()
	return Vector3.ZERO

func _create_spatial_zones() -> void:
	for anchor in _anchors:
		_create_spatial_zone(anchor)

func _create_spatial_zone(anchor: Dictionary) -> void:
	if not is_instance_valid(_world):
		return
	var zone := HorrorZoneScene.instantiate() as Area3D
	if zone == null:
		return
	zone.name = "HorrorZone_%s" % str(anchor.get("id", "unknown"))
	zone.set("event_id", str(anchor.get("id", "")))
	zone.set("category", str(anchor.get("category", "woods")))
	zone.position = anchor.get("position", Vector3.ZERO)
	var shape := zone.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape != null and shape.shape is SphereShape3D:
		shape.shape = (shape.shape as SphereShape3D).duplicate()
		(shape.shape as SphereShape3D).radius = float(anchor.get("radius", 8.5))
	zone.body_entered.connect(_on_zone_entered.bind(anchor))
	_world.add_child(zone)
	_zones.append(zone)

func _on_zone_entered(body: Node3D, anchor: Dictionary) -> void:
	if body != _player or Time.get_ticks_msec() / 1000.0 < _player_ready_at:
		return
	var event_id := str(anchor.get("id", ""))
	var position: Vector3 = anchor.get("position", body.global_position)
	if event_id in ["road_02", "road_04", "road_07", "road_10", "road_12"]:
		_queue_scripted_route_encounter(event_id, position)
	request_zone_event(event_id, str(anchor.get("category", "woods")), position)

func _queue_scripted_route_encounter(event_id: String, position: Vector3) -> void:
	var flag := "chapter_01_scripted_%s" % event_id
	if GameManager.horror_flags.has(flag):
		return
	if is_story_broadcast_active():
		_pending_route_encounters.append({"id": event_id, "position": position})
		return
	_play_scripted_route_encounter(event_id, position)

func _process_pending_route_encounters() -> void:
	if is_story_broadcast_active() or _pending_route_encounters.is_empty():
		return
	var pending := _pending_route_encounters.duplicate()
	_pending_route_encounters.clear()
	for encounter in pending:
		if is_instance_valid(_player) and _player.global_position.distance_to(encounter.position) <= 52.0:
			_play_scripted_route_encounter(str(encounter.id), encounter.position)

func _play_scripted_route_encounter(event_id: String, encounter_position: Vector3) -> void:
	if not GameManager.has_item("flashlight"):
		return
	var flag := "chapter_01_scripted_%s" % event_id
	if GameManager.horror_flags.has(flag):
		return
	var stalker := _nearest_usable_stalker(68.0)
	if stalker == null:
		return
	var action := "ambush" if event_id == "road_02" else ("crossing" if event_id in ["road_04", "road_10"] else "chase")
	if not bool(stalker.call("trigger_horror_encounter", action, encounter_position)):
		return
	GameManager.horror_flags[flag] = true
	SaveManager.save_game()
	_fear.add_fear(0.22 if action == "ambush" else 0.18)
	_update_heartbeat()

func _tick(delta: float) -> void:
	var context: Dictionary = _route.sample(_player.global_position, _road_x, delta, _get_objective_position())
	_fear.update(delta, bool(context.offroad), bool(context.backtracking), bool(context.moving))
	_update_heartbeat()
	var now_seconds := Time.get_ticks_msec() / 1000.0
	if now_seconds < _story_broadcast_until:
		return
	if _pending_key_event:
		_pending_key_event = false
		_trigger_castle_key_event()
	_process_pending_route_encounters()
	_backtrack_cooldown = maxf(0.0, _backtrack_cooldown - delta)
	_offroad_cooldown = maxf(0.0, _offroad_cooldown - delta)
	if bool(context.get("dead_end_return", false)) and _offroad_cooldown <= 0.0:
		_offroad_cooldown = 70.0
		_play_context_event("dead_end", _nearest_anchor(_player.global_position))
	elif bool(context.backtracking) and _backtrack_cooldown <= 0.0:
		_backtrack_cooldown = 48.0
		_play_context_event("backtrack", _nearest_anchor(_player.global_position))
	elif (bool(context.offroad) or bool(context.moving_away)) and _offroad_cooldown <= 0.0:
		_offroad_cooldown = 58.0
		var context_anchor := _nearest_anchor(_player.global_position)
		_play_context_event("wrong_turn", context_anchor)
	_process_pending_look()
	_event_timer -= delta
	if _event_timer <= 0.0:
		if _try_roaming_event():
			var high_intensity := str(SettingsManager.get_all_settings().get("horror_intensity", "standard")) == "high"
			_event_timer = _rng.randf_range(8.0, 14.0) if high_intensity else _rng.randf_range(12.0, 22.0)
		else:
			# A failed search is not an encounter and must not impose another full
			# pacing interval. Retry soon while the player remains in active space.
			_event_timer = _rng.randf_range(2.5, 4.5)
	_emit_diagnostic_summary()
	if _restore_audio_at > 0.0 and Time.get_ticks_msec() / 1000.0 >= _restore_audio_at:
		_restore_forest_audio()
	_update_debug_overlay(context)

func _try_roaming_event() -> bool:
	_event_stats.roaming_attempts += 1
	if Time.get_ticks_msec() / 1000.0 < _global_event_ready_at:
		_event_stats.cooldown_blocked += 1
		event_diagnostic.emit("global_cooldown", "roaming")
		return false
	var candidates: Array[Dictionary] = []
	for anchor in _anchors:
		var p: Vector3 = anchor.get("position", Vector3.ZERO)
		var region := str(anchor.get("category", "woods"))
		if _player.global_position.distance_to(p) <= 38.0 and Time.get_ticks_msec() / 1000.0 >= float(_region_cooldowns.get(region, 0.0)):
			candidates.append(anchor)
	if candidates.is_empty():
		_event_stats.no_anchor += 1
		event_diagnostic.emit("no_anchor_within_38m", "roaming")
		return false
	var total_weight := 0.0
	var weights: Array[float] = []
	for candidate in candidates:
		var category := str(candidate.get("category", "woods"))
		var weight := _fear.event_weight(category) * (0.55 + float(candidate.get("priority", 0.0)))
		weights.append(weight)
		total_weight += weight
	var pick := _rng.randf() * total_weight
	var selected := 0
	for index in range(weights.size()):
		pick -= weights[index]
		if pick <= 0.0:
			selected = index
			break
	var anchor: Dictionary = candidates[selected]
	return _play_context_event(str(anchor.get("category", "woods")), anchor)

func _nearest_anchor(position: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := INF
	for anchor in _anchors:
		var d := position.distance_to(anchor.get("position", Vector3.ZERO))
		if d < best_distance:
			best_distance = d
			best = anchor
	return best

func _play_context_event(category: String, anchor: Dictionary) -> bool:
	if anchor.is_empty() or not is_instance_valid(_player) or Time.get_ticks_msec() / 1000.0 < _story_broadcast_until:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	var horror_level := str(SettingsManager.get_all_settings().get("horror_intensity", "standard"))
	if horror_level == "high" and int(_event_stats.get("scheduled", 0)) >= 10:
		_event_stats.budget_rejected += 1
		event_diagnostic.emit("extreme_optional_event_budget_reached", str(anchor.get("id", category)))
		return false
	var region := _region_name(category)
	if now < float(_region_cooldowns.get(region, 0.0)) or now < _global_event_ready_at:
		_event_stats.cooldown_blocked += 1
		event_diagnostic.emit("region_or_global_cooldown", str(anchor.get("id", category)))
		return false
	var point: Vector3 = anchor.get("position", _player.global_position)
	var cue := _choose_cue(category)
	if cue.is_empty():
		_event_stats.no_eligible_cue += 1
		event_diagnostic.emit("no_eligible_cue_after_cooldowns", str(anchor.get("id", category)))
		return false
	var cue_id := str(cue.id)
	if cue_id == _last_event_id or now < float(_anchor_cooldowns.get(cue_id, 0.0)):
		_event_stats.cooldown_blocked += 1
		event_diagnostic.emit("cue_cooldown_or_immediate_repeat", cue_id)
		return false
	var accessibility_scale := 0.48 if horror_level == "low" else (1.25 if horror_level == "high" else 1.0)
	var authored_probability := float(cue.get("probability", 0.4))
	if horror_level == "high":
		authored_probability = maxf(authored_probability, 0.72 if bool(cue.get("strong", false)) else 0.82)
	var activation := 1.0 if not _forced_cue_id.is_empty() else authored_probability * accessibility_scale
	if _rng.randf() > clampf(activation, 0.05, 0.98):
		_event_stats.probability_rejected += 1
		event_diagnostic.emit("activation_probability_rejected", cue_id)
		return false
	var kind := str(cue.get("kind", "sound"))
	var key := str(cue.get("audio", ""))
	var volume_offset := -13.0
	if bool(cue.get("strong", false)):
		volume_offset = clampf(-13.0 + linear_to_db(maxf(0.05, float(SettingsManager.get_all_settings().get("jumpscare_volume", 0.75)))), -28.0, -8.0)
	var visible_to_player := _is_target_visible(point)
	var visual_kind := kind in ["apparition", "crossing", "lightning", "jumpscare"]
	var presented := false
	var presentation := ""
	if kind == "car_horn":
		presented = AudioManager.play_positional_sfx(key, point + Vector3.UP * 0.5, 34.0, -13.0, "horror")
		presentation = "audio"
		_pulse_wreck_light(point)
	elif kind == "silence":
		_begin_silence()
		presented = true
		presentation = "environment"
		if not key.is_empty():
			presented = AudioManager.play_positional_sfx(key, _position_for_direction(str(cue.get("direction", "side")), point), 40.0, volume_offset, "horror") or presented
			presentation = "audio_environment"
	elif kind == "flashlight":
		presented = _disturb_flashlight()
		presentation = "environment"
		if not key.is_empty():
			var audio_played := AudioManager.play_positional_sfx(key, _position_for_direction(str(cue.get("direction", "behind")), point), 38.0, volume_offset, "horror")
			presented = audio_played or presented
			presentation = "audio_environment"
	elif kind == "lightning":
		if visible_to_player and _is_facing(point):
			presented = _reveal_with_lightning(point, cue)
			presentation = "visual_audio"
		elif not key.is_empty():
			presented = AudioManager.play_positional_sfx(key, _position_for_direction("far", point), 64.0, volume_offset, "horror")
			presentation = "audio"
	elif kind in ["apparition", "crossing", "jumpscare"]:
		if visible_to_player and _is_facing(point):
			var spawned := _spawn_apparition(point, str(cue.get("style", "still")))
			presented = spawned
			presentation = "visual"
			if not key.is_empty():
				if kind == "jumpscare":
					AudioManager.play_horror_stinger(key, point, 36.0, -14.0)
				else:
					presented = AudioManager.play_positional_sfx(key, point, 36.0, volume_offset, "horror") or presented
					if not spawned: presentation = "audio"
			if spawned and kind == "jumpscare" and _fear.intensity >= 0.4:
				_jumpscare.play(get_tree(), point, "", float(cue.get("intensity", 0.75)))
		elif visual_kind:
			_pending_look = {"expires": now + 10.0, "point": point, "cue": cue.duplicate(true)}
			if not key.is_empty() and kind != "jumpscare":
				presented = AudioManager.play_positional_sfx(key, _position_for_direction(str(cue.get("direction", "behind")), point), 38.0, volume_offset, "horror")
				presentation = "audio"
			else:
				presented = true # Deferred visual is counted only after it is actually spawned.
	else:
		if not key.is_empty():
			presented = AudioManager.play_positional_sfx(key, _position_for_direction(str(cue.get("direction", "side")), point), float(cue.get("range", 44.0)), volume_offset, "horror")
			presentation = "audio"
	if not presented:
		_event_stats.presentation_failed += 1
		event_diagnostic.emit("presentation_failed", cue_id)
		return false
	if bool(cue.get("strong", false)):
		_strong_event_ready_at = now + _rng.randf_range(40.0, 75.0)
	var region_gap := _rng.randf_range(6.0, 12.0) if horror_level == "high" else _rng.randf_range(11.0, 24.0)
	_region_cooldowns[region] = now + region_gap
	var anchor_id := str(anchor.get("id", category))
	_anchor_cooldowns[anchor_id] = now + float(anchor.get("cooldown", 95.0))
	_anchor_cooldowns[cue_id] = now + float(cue.get("cooldown", 100.0))
	_last_event_id = cue_id
	_last_event_time = now
	_event_stats.scheduled += 1
	if horror_level == "high":
		_global_event_ready_at = now + (_rng.randf_range(22.0, 34.0) if bool(cue.get("strong", false)) else _rng.randf_range(15.0, 25.0))
	else:
		_global_event_ready_at = now + (_rng.randf_range(28.0, 48.0) if bool(cue.get("strong", false)) else _rng.randf_range(10.0, 20.0))
	_fear.add_fear(float(cue.get("fear", 0.08)))
	_update_heartbeat()
	var event_resource: ForestHorrorEvent = HorrorEventScript.new()
	event_resource.event_id = cue_id
	event_resource.category = category
	event_resource.kind = kind
	event_resource.audio_key = key
	event_resource.priority = float(anchor.get("priority", 0.0))
	event_resource.cooldown = float(cue.get("cooldown", anchor.get("cooldown", 95.0)))
	event_resource.one_shot = bool(cue.get("story", false))
	event_resource.trigger_condition = "in_view" if visual_kind else str(cue.get("direction", "region_entry"))
	event_resource.activation_probability = activation
	event_resource.intensity = float(cue.get("intensity", cue.get("fear", 0.1)))
	event_resource.duration_seconds = float(cue.get("duration", 3.0))
	event_resource.visual_id = str(cue.get("style", ""))
	event_resource.spawn_position = point
	event_started.emit(event_resource.event_id, event_resource.category, event_resource.kind)
	if not visual_kind or (visible_to_player and _is_facing(point) and presented):
		_event_stats.experienced += 1
		event_experienced.emit(cue_id, category, kind, presentation)
	if bool(SettingsManager.get_all_settings().get("horror_debug_mode", false)) and OS.has_feature("editor"):
		_last_event_id = cue.event_id
	return true

func _region_name(category: String) -> String:
	if category in ["accident", "key_region"]: return "start"
	if category in ["castle_approach", "castle_entrance"]: return "castle"
	if category in ["wrong_turn", "dead_end"]: return "side_paths"
	if category in ["deep_forest", "hidden"]: return "deep_forest"
	return "forest_road"

func _choose_cue(category: String) -> Dictionary:
	var pool_key := "woods"
	if category == "accident": pool_key = "accident"
	elif category == "castle_approach" or category == "castle_entrance": pool_key = "castle_approach"
	elif category == "wrong_turn": pool_key = "wrong_turn"
	elif category == "dead_end": pool_key = "dead_end"
	elif category == "backtrack": pool_key = "backtrack"
	elif category in ["deep_forest", "hidden"]: pool_key = "hidden"
	var pool: Array = CUE_POOLS.get(pool_key, CUE_POOLS.woods)
	if not _forced_cue_id.is_empty():
		for forced_pool in CUE_POOLS.values():
			for forced_entry in forced_pool:
				if str(forced_entry.get("id", "")) == _forced_cue_id:
					return forced_entry.duplicate(true)
	var choices: Array[Dictionary] = []
	var total_weight := 0.0
	for entry in pool:
		if bool(entry.get("strong", false)) and Time.get_ticks_msec() / 1000.0 < _strong_event_ready_at:
			continue
		if entry.get("kind", "") == "jumpscare" and _fear.intensity < 0.5:
			continue
		var cue_id := str(entry.get("id", ""))
		if cue_id == _last_event_id or Time.get_ticks_msec() / 1000.0 < float(_anchor_cooldowns.get(cue_id, 0.0)):
			continue
		var weight := _fear.event_weight(category) * (1.0 + float(entry.get("fear", 0.0)))
		choices.append(entry)
		total_weight += weight
	if choices.is_empty(): return {}
	var roll := _rng.randf() * total_weight
	for entry in choices:
		roll -= _fear.event_weight(category) * (1.0 + float(entry.get("fear", 0.0)))
		if roll <= 0.0: return entry.duplicate(true)
	return choices.back().duplicate(true)

func _is_facing(target: Vector3) -> bool:
	var camera := _player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null: return false
	var direction := (target - camera.global_position).normalized()
	return camera.global_transform.basis.z.dot(-direction) > 0.35

func _is_target_visible(target: Vector3) -> bool:
	if not _is_facing(target): return false
	return _has_line_of_sight(target)

func _position_for_direction(direction: String, region_position: Vector3) -> Vector3:
	var camera := _player.get_node_or_null("Head/Camera3D") as Camera3D
	var basis := _player.global_transform.basis if camera == null else camera.global_transform.basis
	var local_dir := Vector3.ZERO
	var distance := _rng.randf_range(10.0, 19.0)
	match direction:
		"behind": local_dir = Vector3.BACK
		"ahead": local_dir = Vector3.FORWARD
		"left": local_dir = Vector3.LEFT
		"right": local_dir = Vector3.RIGHT
		"opposite":
			local_dir = Vector3.LEFT if _rng.randf() < 0.5 else Vector3.RIGHT
		"far":
			local_dir = Vector3.FORWARD
			distance = _rng.randf_range(25.0, 39.0)
		_:
			local_dir = Vector3.LEFT if _rng.randf() < 0.5 else Vector3.RIGHT
	var position := _player.global_position + basis * local_dir * distance
	if direction == "far" and region_position.distance_to(position) > 42.0:
		position = region_position
	position.x = clampf(position.x, -117.0, 117.0)
	position.z = clampf(position.z, -117.0, 117.0)
	position.y = float(_terrain_y.call(position.x, position.z)) + 1.0
	return position

func _has_line_of_sight(target: Vector3) -> bool:
	var camera := _player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null:
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, target)
	if _player is CollisionObject3D:
		query.exclude = [(_player as CollisionObject3D).get_rid()]
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return get_viewport().world_3d.direct_space_state.intersect_ray(query).is_empty()

func _sound_position_around_player(anchor_position: Vector3) -> Vector3:
	var away := (anchor_position - _player.global_position).normalized()
	if away.length_squared() < 0.01:
		away = _player.global_transform.basis * Vector3.RIGHT
	var side := _player.global_transform.basis.x * (-1.0 if _rng.randf() < 0.5 else 1.0)
	var pos := _player.global_position + (away * 0.65 + side * 0.76).normalized() * _rng.randf_range(9.0, 18.0)
	pos.y = float(_terrain_y.call(pos.x, pos.z)) + 1.0
	return pos

func _process_pending_look() -> void:
	if _pending_look.is_empty(): return
	var now := Time.get_ticks_msec() / 1000.0
	if now > float(_pending_look.get("expires", 0.0)):
		_pending_look.clear()
		return
	var point: Vector3 = _pending_look.get("point", Vector3.ZERO)
	if not _is_target_visible(point): return
	var cue: Dictionary = _pending_look.get("cue", {})
	var spawned := _spawn_apparition(point, str(cue.get("style", "still")))
	if spawned:
		var event_id := str(cue.get("id", "deferred_visual"))
		_event_stats.experienced += 1
		event_experienced.emit(event_id, str(cue.get("category", "woods")), str(cue.get("kind", "apparition")), "visual")
	if spawned and str(cue.get("kind", "")) == "jumpscare" and _fear.intensity > 0.42:
		AudioManager.play_horror_stinger(str(cue.get("audio", "jumpscare_stinger")), point, 36.0, -14.0)
		_jumpscare.play(get_tree(), point, "", float(cue.get("intensity", 0.8)))
	_pending_look.clear()

func _spawn_apparition(anchor_position: Vector3, style: String = "still") -> bool:
	if not is_instance_valid(_world) or not is_instance_valid(_player) or _monster_scene == null:
		return false
	if is_instance_valid(_active_figure) and _active_figure.visible:
		return false
	var camera := _player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null: return false
	var direction := anchor_position - _player.global_position
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		direction = -camera.global_transform.basis.z
	direction = direction.normalized()
	var right := Vector3.UP.cross(direction).normalized()
	var anchor_distance := _player.global_position.distance_to(anchor_position)
	var preferred_distance := clampf(anchor_distance * 0.64, 6.0, 14.0)
	if style == "close": preferred_distance = 5.2
	var spawn_point := Vector3.ZERO
	var found_point := false
	for side_offset in [0.0, -2.2, 2.2, -4.0, 4.0]:
		var candidate := _player.global_position + direction * preferred_distance + right * float(side_offset)
		candidate.x = clampf(candidate.x, -116.0, 116.0)
		var minimum_z := -116.0
		if _world.has_method("horror_minimum_z"):
			minimum_z = float(_world.call("horror_minimum_z"))
		candidate.z = clampf(candidate.z, minimum_z, 116.0)
		candidate.y = float(_terrain_y.call(candidate.x, candidate.z))
		if not _is_facing(candidate + Vector3.UP * 1.0) or not _has_line_of_sight(candidate + Vector3.UP * 1.0):
			continue
		if not _is_spawn_volume_clear(candidate):
			continue
		spawn_point = candidate
		found_point = true
		break
	if not found_point:
		return false
	if style in ["crossing", "close", "ambush"]:
		var stalker := _nearest_usable_stalker(68.0)
		if stalker != null and stalker.has_method("trigger_horror_encounter"):
			var action := "crossing" if style == "crossing" else "ambush"
			return bool(stalker.call("trigger_horror_encounter", action, spawn_point))
		return false
	if not is_instance_valid(_active_figure):
		_active_figure = Node3D.new()
		_active_figure.name = "UnidentifiedForestFigure"
		_world.add_child(_active_figure)
		_active_figure_model = _create_figure_model(_active_figure)
		if _active_figure_model == null:
			_active_figure.queue_free()
			_active_figure = null
			return false
		_apply_shadow_material(_active_figure_model)
		_set_figure_mobile_rendering(_active_figure_model)
		_active_figure_animation = _find_animation_player(_active_figure_model)
		_active_figure_uses_rig = _active_figure_animation != null
		if _active_figure_uses_rig and not _active_figure_animation.has_animation_library(&"phase07"):
			_active_figure_animation.add_animation_library(&"phase07", APPARITION_ANIMATIONS)
	_active_figure.global_position = spawn_point + Vector3.UP * _figure_ground_offset
	_active_figure.visible = true
	# The Mixamo body faces +Z while look_at aims -Z; the model root is pre-flipped.
	_active_figure.look_at(Vector3(camera.global_position.x, spawn_point.y + 1.0, camera.global_position.z), Vector3.UP)
	var clip := &"walk"
	if style in ["close", "jumpscare", "crossing"]:
		clip = &"run"
	elif _rng.randf() < 0.2:
		clip = &"crawl"
	_play_figure_animation(clip)
	# Even a "watching" figure now visibly closes distance instead of standing frozen.
	var toward_player := -direction
	var move_target := spawn_point + toward_player * 2.6
	var move_seconds := 2.6
	if style in ["close", "jumpscare"]:
		move_target = spawn_point + toward_player * 1.9
		move_seconds = 0.5
	elif style == "crossing":
		var road_side := Vector3(_road_x.call(spawn_point.z - 1.0) - _road_x.call(spawn_point.z + 1.0), 0.0, 2.0).normalized()
		move_target = spawn_point + road_side * 5.5
		move_seconds = 0.9
	if move_target.distance_squared_to(spawn_point) > 0.01:
		var figure_tween := _active_figure.create_tween()
		figure_tween.tween_property(_active_figure, "global_position", move_target, move_seconds).set_trans(Tween.TRANS_SINE)
	var active_figure := _active_figure
	var active_anim := _active_figure_animation
	var visible_seconds := 3.0
	if style == "crossing":
		visible_seconds = 2.3
	elif style in ["close", "jumpscare"]:
		visible_seconds = 1.0
	get_tree().create_timer(visible_seconds, false).timeout.connect(func():
		if is_instance_valid(active_figure): active_figure.visible = false
		if is_instance_valid(active_anim): active_anim.pause()
	)
	apparition_visible.emit(style)
	return true

func _nearest_usable_stalker(max_distance: float) -> Node3D:
	if not is_instance_valid(_player):
		return null
	var closest: Node3D
	var closest_distance := max_distance
	for candidate in get_tree().get_nodes_in_group("chapter_01_active_enemy"):
		if not candidate is ForestStalker:
			continue
		var stalker := candidate as ForestStalker
		if stalker.ai_state == &"dead":
			continue
		var distance := stalker.global_position.distance_to(_player.global_position)
		if distance <= minf(max_distance, stalker.active_distance) and distance < closest_distance:
			closest = stalker
			closest_distance = distance
	return closest

func _create_figure_model(parent: Node3D) -> Node:
	# Prefer the animated Mixamo rig; the static FBX is only a last-resort shape.
	if APPARITION_RIG != null:
		var rig := APPARITION_RIG.instantiate()
		parent.add_child(rig)
		rig.rotation.y = PI
		_figure_ground_offset = 0.0
		_active_figure_uses_rig = true
		return rig
	if _monster_scene != null:
		var fallback := _monster_scene.instantiate()
		parent.add_child(fallback)
		var bounds := _measure_mesh_bounds(fallback, parent)
		if bounds.size.y > 0.01 and is_finite(bounds.size.y):
			var scale_factor := 2.55 / bounds.size.y
			parent.scale = Vector3.ONE * scale_factor
			_figure_ground_offset = -bounds.position.y * scale_factor
		_active_figure_uses_rig = false
		return fallback
	return null

func _play_figure_animation(clip: StringName) -> void:
	if not is_instance_valid(_active_figure_animation):
		return
	var clip_name := "phase07/" + String(clip)
	if _active_figure_uses_rig and _active_figure_animation.has_animation(clip_name):
		_active_figure_animation.play(clip_name)
		_active_figure_animation.seek(0.0, true)
		return
	for animation_name in _active_figure_animation.get_animation_list():
		if animation_name != "RESET":
			_active_figure_animation.play(animation_name)
			_active_figure_animation.seek(0.0, true)
			return

func _is_spawn_volume_clear(position: Vector3) -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.36
	shape.height = 2.65
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, position + Vector3.UP * 1.38)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	if _player is CollisionObject3D: query.exclude = [(_player as CollisionObject3D).get_rid()]
	return get_viewport().world_3d.direct_space_state.intersect_shape(query, 1).is_empty()

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer: return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null: return found
	return null

func _set_figure_mobile_rendering(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh_instance.visibility_range_end = 30.0
		mesh_instance.visibility_range_end_margin = 5.0
	for child in node.get_children(): _set_figure_mobile_rendering(child)

func _measure_mesh_bounds(node: Node, root: Node3D) -> AABB:
	var result := AABB()
	var found := false
	for child in node.get_children():
		if child is MeshInstance3D and child.mesh != null:
			var mesh_node := child as MeshInstance3D
			var relative := root.global_transform.affine_inverse() * mesh_node.global_transform
			for corner in _aabb_corners(mesh_node.get_aabb()):
				var transformed := relative * corner
				if not found:
					result = AABB(transformed, Vector3.ZERO)
					found = true
				else:
					result = result.expand(transformed)
		var nested := _measure_mesh_bounds(child, root)
		if nested.size != Vector3.ZERO:
			if not found:
				result = nested
				found = true
			else:
				result = result.merge(nested)
	return result

func _aabb_corners(bounds: AABB) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for x in [bounds.position.x, bounds.end.x]:
		for y in [bounds.position.y, bounds.end.y]:
			for z in [bounds.position.z, bounds.end.z]:
				result.append(Vector3(x, y, z))
	return result

func _apply_shadow_material(node: Node) -> void:
	if node is MeshInstance3D:
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		# Near-black rather than fully black so the watcher still silhouettes against
		# dark forest backgrounds on Mobile renderer displays with limited contrast.
		material.albedo_color = Color(0.085, 0.092, 0.105, 1.0)
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		(node as MeshInstance3D).material_override = material
	for child in node.get_children():
		_apply_shadow_material(child)

func _play_first_animation(node: Node) -> void:
	if node is AnimationPlayer:
		var animation_player := node as AnimationPlayer
		for animation_name in animation_player.get_animation_list():
			if animation_name != "RESET":
				animation_player.play(animation_name)
				return
	for child in node.get_children():
		_play_first_animation(child)

func _begin_silence() -> void:
	if _restore_audio_at > 0.0:
		return
	# Rain remains audible as a thin bed while crickets, wind and night ambience recede.
	AudioManager.set_ambience_volume(-27.0, 1.0)
	AudioManager.set_ambience_layer_volume("wind", -36.0)
	AudioManager.set_ambience_layer_volume("heavy_rain", -31.0)
	_restore_audio_at = Time.get_ticks_msec() / 1000.0 + _rng.randf_range(3.5, 5.5)
	_silence_until = _restore_audio_at

func _restore_forest_audio() -> void:
	_restore_audio_at = 0.0
	_silence_until = 0.0
	if is_instance_valid(_world) and is_instance_valid(_player):
		AudioManager.set_ambience_volume(0.0, 2.0)
		AudioManager.set_ambience_layer_volume("wind", -18.0)
		var preset := SettingsManager.get_graphics_preset()
		var rain_db := -24.0 if preset == &"low" else (-20.0 if preset == &"medium" else -16.0)
		AudioManager.set_ambience_layer_volume("heavy_rain", rain_db)

func _update_heartbeat() -> void:
	if not is_instance_valid(_player): return
	var level := str(SettingsManager.get_all_settings().get("horror_intensity", "standard"))
	var scaled_fear := _fear.intensity * (0.68 if level == "low" else (1.15 if level == "high" else 1.0))
	if scaled_fear < 0.25:
		AudioManager.set_looping_sfx("heartbeat", false)
		return
	var volume_db := lerpf(-22.0, -7.0, inverse_lerp(0.25, 0.9, scaled_fear))
	var pitch := lerpf(0.82, 1.18, inverse_lerp(0.25, 0.95, scaled_fear))
	AudioManager.set_looping_sfx("heartbeat", true, volume_db, pitch)

func report_monster_pressure(amount: float) -> void:
	## Active Chapter 1 enemies contribute to the existing fear and heartbeat system.
	_fear.add_fear(clampf(amount, 0.0, 0.35))
	_update_heartbeat()

func _disturb_flashlight() -> bool:
	if not is_instance_valid(_player) or not bool(_player.get("flashlight_on")):
		return false
	var light := _player.get_node_or_null("Head/Camera3D/Flashlight") as SpotLight3D
	if light == null: return false
	var saved_energy := light.light_energy
	var reduce_flash := bool(SettingsManager.get_all_settings().get("reduced_flashing", false))
	var dip := 0.68 if reduce_flash else 0.22
	var tween := create_tween()
	tween.tween_property(light, "light_energy", saved_energy * dip, 0.32)
	tween.tween_property(light, "light_energy", saved_energy * 0.52, 0.18)
	tween.tween_property(light, "light_energy", saved_energy, 0.62)
	return true

func _reveal_with_lightning(position: Vector3, cue: Dictionary) -> bool:
	if bool(SettingsManager.get_all_settings().get("reduced_flashing", false)):
		var audio_key := str(cue.get("audio", "thunderstorm"))
		return not audio_key.is_empty() and AudioManager.play_positional_sfx(audio_key, position, 64.0, -10.0, "horror")
	if not _spawn_apparition(position, str(cue.get("style", "still"))):
		return AudioManager.play_positional_sfx("thunderstorm", position, 64.0, -9.0, "horror")
	var reveal_light := OmniLight3D.new()
	reveal_light.name = "BriefStormReveal"
	reveal_light.light_color = Color(0.52, 0.64, 0.84)
	reveal_light.light_energy = 1.15
	reveal_light.omni_range = 34.0
	reveal_light.shadow_enabled = false
	_world.add_child(reveal_light)
	reveal_light.global_position = position + Vector3.UP * 8.0
	AudioManager.play_positional_sfx("thunderstorm", position, 64.0, -12.0, "horror")
	var light_tween := reveal_light.create_tween()
	light_tween.tween_interval(0.22)
	light_tween.tween_property(reveal_light, "light_energy", 0.0, 0.4)
	light_tween.tween_callback(reveal_light.queue_free)
	return true

func request_zone_event(event_id: String, category: String, position: Vector3) -> void:
	if Time.get_ticks_msec() / 1000.0 < _story_broadcast_until:
		return
	call_deferred("_handle_zone_event", event_id, category, position)

func _handle_zone_event(event_id: String, category: String, position: Vector3) -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_world) or Time.get_ticks_msec() / 1000.0 < _player_ready_at or Time.get_ticks_msec() / 1000.0 < _story_broadcast_until:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var visits := int(_region_visits.get(event_id, 0))
	_region_visits[event_id] = visits + 1
	var anchor := {"id": event_id, "category": category, "position": position, "cooldown": 110.0, "priority": 0.6}
	if visits > 0 or (not _previous_region.is_empty() and _previous_region != event_id and _used_this_visit.has(event_id)):
		if category == "dead_end":
			_play_context_event("dead_end", anchor)
		elif _rng.randf() < 0.4 and now >= float(_region_cooldowns.get(_region_name("backtrack"), 0.0)):
			_play_context_event("backtrack", anchor)
	else:
		var visit_chance := 0.3 + _fear.intensity * 0.18 + float(anchor.priority) * 0.12
		if category in ["castle_approach", "castle_entrance"]: visit_chance += 0.08
		if category != "dead_end" and _rng.randf() < clampf(visit_chance, 0.0, 0.68):
			_play_context_event(category, anchor)
	_previous_region = event_id
	_used_this_visit[event_id] = true

func _on_item_added(item_id: String, _amount: int) -> void:
	if item_id == "castle_key" and is_instance_valid(_world) and GameManager.current_chapter == "chapter_01":
		if Time.get_ticks_msec() / 1000.0 < _story_broadcast_until:
			_pending_key_event = true
			return
		_trigger_castle_key_event()

func begin_story_broadcast(duration_seconds: float) -> void:
	_story_broadcast_until = Time.get_ticks_msec() / 1000.0 + maxf(duration_seconds, 0.0) + 5.5
	_pending_look.clear()
	AudioManager.stop_positional_group("horror")
	AudioManager.duck_ambience_for_horror(duration_seconds + 4.0, -8.0)

func finish_story_broadcast() -> void:
	_story_broadcast_until = Time.get_ticks_msec() / 1000.0 + 3.8
	AudioManager.restore_horror_ambience(3.0)

func play_radio_aftermath(reference_position: Vector3) -> void:
	if not is_instance_valid(_world) or not is_instance_valid(_player):
		return
	var roar_position := _position_for_direction("far", reference_position)
	AudioManager.play_positional_sfx("monster_roar", roar_position, 58.0, -15.0, "horror")
	_fear.add_fear(0.13)
	_update_heartbeat()

func _trigger_castle_key_event() -> void:
	const FLAG := "chapter_01_castle_key_event"
	if GameManager.horror_flags.has(FLAG) or not is_instance_valid(_player): return
	GameManager.horror_flags[FLAG] = true
	SaveManager.save_game()
	_fear.add_fear(0.56)
	_update_heartbeat()
	_begin_silence()
	_disturb_flashlight()
	_record_story_event("castle_key_horror", "key_region", "story_event", "environment")
	_key_reveal_timer = Timer.new()
	_key_reveal_timer.name = "KeyHorrorRevealDelay"
	_key_reveal_timer.one_shot = true
	_key_reveal_timer.wait_time = 1.6
	_key_reveal_timer.process_mode = Node.PROCESS_MODE_PAUSABLE
	_key_reveal_timer.timeout.connect(_on_key_reveal_timeout)
	add_child(_key_reveal_timer)
	_key_reveal_timer.start()

func _on_key_reveal_timeout() -> void:
	if is_instance_valid(_key_reveal_timer): _key_reveal_timer.queue_free()
	_key_reveal_timer = null
	if not is_instance_valid(_world) or not is_instance_valid(_player) or get_tree().paused: return
	var growl_position := _position_for_direction("far", _player.global_position)
	AudioManager.play_positional_sfx("monster_growl", growl_position, 42.0, -13.0, "horror")
	var target := _player.global_position + (-_player.global_transform.basis.z * 12.0)
	target.y = float(_terrain_y.call(target.x, target.z))
	var horror_level := str(SettingsManager.get_all_settings().get("horror_intensity", "standard"))
	if _is_target_visible(target) and horror_level != "low":
		var shown := _spawn_apparition(target, "still")
		if shown:
			AudioManager.play_horror_stinger("jumpscare_stinger", target, 34.0, -16.0)
			if horror_level == "high" and not bool(SettingsManager.get_all_settings().get("reduced_flashing", false)):
				_jumpscare.play(get_tree(), target, "", 0.72)

func on_castle_gate_unlocked() -> void:
	if not is_instance_valid(_world) or not is_instance_valid(_player): return
	_fear.add_fear(0.42)
	_update_heartbeat()
	var played := _play_positional_sfx("forest_footsteps", "behind", _player.global_position, -11.0, 25.0)
	if played:
		_record_story_event("castle_gate_unlocked_following_steps", "castle_approach", "story_audio", "audio")

func on_castle_gate_opened() -> void:
	const FLAG := "chapter_01_castle_gate_event"
	if not is_instance_valid(_world) or not is_instance_valid(_player) or GameManager.horror_flags.has(FLAG): return
	GameManager.horror_flags[FLAG] = true
	SaveManager.save_game()
	_fear.add_fear(0.48)
	_update_heartbeat()
	var played := _play_positional_sfx("forest_footsteps", "behind", _player.global_position, -9.0, 26.0)
	if played:
		_record_story_event("castle_gate_opened_following_steps", "castle_approach", "story_audio", "audio")
	var gate_anchor := _nearest_anchor(_player.global_position)
	var horror_level := str(SettingsManager.get_all_settings().get("horror_intensity", "standard"))
	if not gate_anchor.is_empty() and horror_level != "low":
		var target: Vector3 = gate_anchor.get("position", _player.global_position) + Vector3.UP * 0.5
		if _is_target_visible(target):
			_spawn_apparition(target, "crossing")
		else:
			_pending_look = {"expires": Time.get_ticks_msec() / 1000.0 + 5.0, "point": target, "cue": {"id":"castle_gate_figure", "kind":"apparition", "style":"still", "intensity":0.45}}

func _play_positional_sfx(key: String, direction: String, anchor: Vector3, volume_db: float, max_distance: float) -> bool:
	var position := _position_for_direction(direction, anchor)
	return AudioManager.play_positional_sfx(key, position, max_distance, volume_db, "horror")

func _record_story_event(event_id: String, category: String, kind: String, presentation: String) -> void:
	_event_stats.experienced += 1
	event_experienced.emit(event_id, category, kind, presentation)

func _pulse_wreck_light(position: Vector3) -> void:
	if not is_instance_valid(_world) or bool(SettingsManager.get_all_settings().get("reduced_flashing", false)):
		return
	var wreck := _world.find_child("KhushiCrashSiteCar", true, false) as Node3D
	if wreck == null:
		return
	var existing_tail_light := _world.find_child("DamagedTailLightGlow", true, false) as OmniLight3D
	if existing_tail_light != null:
		var saved_energy := existing_tail_light.light_energy
		var tail_tween := existing_tail_light.create_tween()
		tail_tween.tween_property(existing_tail_light, "light_energy", maxf(saved_energy, 0.5), 0.15)
		tail_tween.tween_interval(0.3)
		tail_tween.tween_property(existing_tail_light, "light_energy", saved_energy, 0.55)
	var light := OmniLight3D.new()
	light.name = "WreckHornGlow"
	light.light_color = Color(0.78, 0.31, 0.1)
	light.light_energy = 0.0
	light.omni_range = 6.0
	light.shadow_enabled = false
	_world.add_child(light)
	light.global_position = position + Vector3.UP * 0.9
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.62, 0.18)
	tween.tween_interval(0.35)
	tween.tween_property(light, "light_energy", 0.0, 0.7)
	tween.tween_callback(light.queue_free)

func _debug_enabled() -> bool:
	return OS.has_feature("editor") and bool(SettingsManager.get_all_settings().get("horror_debug_mode", false))

func get_event_diagnostics() -> Dictionary:
	return _event_stats.duplicate(true)

func _emit_diagnostic_summary() -> void:
	if not _debug_enabled():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_diagnostic_emit < 20.0:
		return
	_last_diagnostic_emit = now
	print("HORROR_DIRECTOR_DIAGNOSTICS %s position=%s pending_look=%s stalker_state=%s" % [
		JSON.stringify(_event_stats),
		str(_player.global_position if is_instance_valid(_player) else Vector3.ZERO),
		str(not _pending_look.is_empty()),
		str(_active_stalker.get("ai_state") if is_instance_valid(_active_stalker) else "none")
	])

func set_debug_seed(seed_value: int) -> void:
	if _debug_enabled(): _rng.seed = seed_value

func debug_trigger_event(cue_id: String) -> void:
	if not _debug_enabled() or not is_instance_valid(_player): return
	var anchor := _nearest_anchor(_player.global_position)
	if anchor.is_empty(): return
	_global_event_ready_at = 0.0
	_region_cooldowns.clear()
	_forced_cue_id = cue_id
	_play_context_event(str(anchor.get("category", "woods")), anchor)
	_forced_cue_id = ""

func debug_test_wrong_turn() -> void:
	if not _debug_enabled() or not is_instance_valid(_player): return
	_global_event_ready_at = 0.0
	_region_cooldowns.clear()
	_play_context_event("wrong_turn", _nearest_anchor(_player.global_position))

func _unhandled_input(event: InputEvent) -> void:
	if not _debug_enabled() or get_tree().paused or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F7:
		if is_instance_valid(_debug_layer):
			_debug_layer.queue_free()
			_debug_layer = null
			_debug_label = null
			_clear_debug_markers()
		else:
			_create_debug_overlay()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F8 and is_instance_valid(_player):
		var anchor := _nearest_anchor(_player.global_position)
		if not anchor.is_empty():
			_global_event_ready_at = 0.0
			_region_cooldowns.clear()
			_play_context_event(str(anchor.get("category", "woods")), anchor)
		get_viewport().set_input_as_handled()

func _create_debug_overlay() -> void:
	if not _debug_enabled() or not is_instance_valid(_world): return
	if not is_instance_valid(_debug_layer):
		_debug_layer = CanvasLayer.new()
		_debug_layer.name = "ForestHorrorDeveloperOverlay"
		_debug_layer.layer = 29
		var panel := ColorRect.new()
		panel.color = Color(0.0, 0.0, 0.0, 0.62)
		panel.position = Vector2(12.0, 12.0)
		panel.size = Vector2(360.0, 124.0)
		_debug_layer.add_child(panel)
		_debug_label = Label.new()
		_debug_label.position = Vector2(20.0, 18.0)
		_debug_label.size = Vector2(344.0, 114.0)
		_debug_label.add_theme_font_size_override("font_size", 13)
		_debug_layer.add_child(_debug_label)
		get_tree().current_scene.add_child(_debug_layer)
	for anchor in _anchors:
		var marker := MeshInstance3D.new()
		marker.name = "Debug_%s" % str(anchor.get("id", "anchor"))
		var sphere := SphereMesh.new()
		sphere.radius = 0.3
		sphere.height = 0.6
		marker.mesh = sphere
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marker.position = anchor.get("position", Vector3.ZERO)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.9, 0.12, 0.12, 0.11)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.no_depth_test = true
		marker.material_override = material
		var radius := float(anchor.get("radius", 8.5))
		sphere.radius = radius
		sphere.height = radius * 2.0
		_world.add_child(marker)
		_debug_markers.append(marker)

func _update_debug_overlay(context: Dictionary) -> void:
	if not _debug_enabled(): return
	if not is_instance_valid(_debug_label): _create_debug_overlay()
	if not is_instance_valid(_debug_label): return
	var nearest := _nearest_anchor(_player.global_position)
	var nearest_name := str(nearest.get("id", "none"))
	var nearest_distance := _player.global_position.distance_to(nearest.get("position", Vector3.ZERO)) if not nearest.is_empty() else 0.0
	var anchor_cooldown := maxf(0.0, float(_anchor_cooldowns.get(nearest_name, 0.0)) - Time.get_ticks_msec() / 1000.0)
	_debug_label.text = "HORROR DEBUG  (F7 hide / F8 event)\nanchors: %d   nearest: %s (%.1fm)\nfear: %.2f   offroad: %s   backtrack: %s\nlast cue: %s   figure: %s\nanchor cooldown: %.0fs   next event: %.0fs" % [
		_anchors.size(), nearest_name, nearest_distance, _fear.intensity,
		str(context.get("offroad", false)), str(context.get("backtracking", false)),
		_last_event_id, str(is_instance_valid(_active_figure) and _active_figure.visible),
		anchor_cooldown, maxf(0.0, _global_event_ready_at - Time.get_ticks_msec() / 1000.0),
	]

func _clear_debug_markers() -> void:
	for marker in _debug_markers:
		if is_instance_valid(marker): marker.queue_free()
	_debug_markers.clear()
