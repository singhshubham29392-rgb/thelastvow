extends CharacterBody3D
class_name ForestStalker
## A single low-frequency stalker. The supplied Mixamo FBX clips are compiled by
## tools/build_zombie_animation_library.gd; only the idle FBX rig is instanced here.

signal state_changed(previous_state: StringName, next_state: StringName)
signal attack_hit(attack_id: StringName, damage: float)
signal attack_resolved(attack_id: StringName, hit: bool, damage: float)
signal first_chase_started

const ANIMATIONS: AnimationLibrary = preload("res://resources/enemies/zombie_animation_library.tres")
const STALK_STATE := &"stalk"
const ALERT_STATE := &"alert"
const CHASE_STATE := &"chase"
const SEARCH_STATE := &"search"
const ATTACK_STATE := &"attack"
const STUN_STATE := &"stunned"
const RETREAT_STATE := &"retreat"
const DORMANT_STATE := &"dormant"
const DEAD_STATE := &"dead"

@export var player_path: NodePath
@export var patrol_points: Array[Vector3] = []
@export var patrol_speed := 1.55
@export var stalk_speed := 2.15
@export var chase_speed := 4.55
@export var attack_range := 1.72
@export var active_distance := 145.0
@export var attack_damage_primary := 18.0
@export var attack_damage_secondary := 26.0
@export var successful_hit_audio_key := ""
@export_range(0.1, 0.9) var primary_hit_fraction := 0.43
@export_range(0.1, 0.9) var secondary_hit_fraction := 0.57

@onready var agent: NavigationAgent3D = $NavigationAgent3D
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var visual: Node3D = $Visual
@onready var capsule: CollisionShape3D = $CollisionShape3D

var player: FirstPersonPlayer
var ai_state: StringName = DORMANT_STATE
var _playback: AnimationNodeStateMachinePlayback
var _animation_player: AnimationPlayer
var _brain_timer := 0.0
var _path_timer := 0.0
var _wake_timer := 0.0
var _attack_cooldown := 0.0
var _attack_sequence := 0
var _patrol_index := 0
var _current_goal := Vector3.ZERO
var _last_known_player_position := Vector3.ZERO
var _state_started_at := 0.0
var _state_time := 0.0
var _visibility_time := 0.0
var _light_exposure_time := 0.0
var _flashlight_stun_cooldown := 0.0
var _first_chase_reported := false
var _registered_fatal_hit := false
var _heard_noise_position := Vector3.ZERO
var _heard_noise_intensity := 0.0
var _last_growl_time := -100.0
var _scripted_goal_active := false
var _hunt_timer := 0.0
var _hidden_chase_timer := 0.0
var _terminal_retreat := false
var _scripted_chase_lock := 0.0
var _far_simulation_disabled := false

func _ready() -> void:
	add_to_group("chapter_01_active_enemy")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	player = get_node_or_null(player_path) as FirstPersonPlayer
	if player == null:
		player = get_tree().get_first_node_in_group("player") as FirstPersonPlayer
	_bind_player_signals()
	_animation_player = _find_animation_player(visual)
	if _animation_player == null:
		push_error("ForestStalker: imported zombie model has no AnimationPlayer")
		set_physics_process(false)
		return
	_animation_player.add_animation_library(&"phase07", ANIMATIONS)
	# The imported Mixamo character faces +Z while Godot's look_at uses -Z.
	visual.rotation.y = PI
	_configure_animation_tree()
	agent.path_desired_distance = 0.8
	agent.target_desired_distance = 1.25
	agent.radius = 0.42
	agent.height = 1.85
	agent.avoidance_enabled = false
	if patrol_points.is_empty():
		patrol_points = [global_position + Vector3(7, 0, -10), global_position + Vector3(-8, 0, -24), global_position + Vector3(6, 0, -40)]
	_set_animation(&"idle")
	_hunt_timer = randf_range(42.0, 68.0)
	visible = false
	collision_layer = 0
	collision_mask = 0
	set_physics_process(true)

func configure(target_player: FirstPersonPlayer, route_points: Array[Vector3]) -> void:
	player = target_player
	patrol_points = route_points.duplicate()
	_bind_player_signals()
	if not patrol_points.is_empty():
		_patrol_index = 0

func configure_encounter_number(encounter_number: int) -> void:
	# Staged encounters alternate the opening attack so both imported clips are
	# exercised during ordinary route play, rather than every pursuer opening
	# with the same move.
	_attack_sequence = 1 if encounter_number % 2 == 1 else 0

func set_far_simulation_enabled(enabled: bool) -> void:
	# Never suspend a chase or attack because of the vegetation LOD radius. The
	# actor stays at its current world position; only calm stalk/search states
	# may use the low-cost far simulation path.
	if not enabled and ai_state in [ALERT_STATE, CHASE_STATE, ATTACK_STATE]:
		enabled = true
	if _far_simulation_disabled == not enabled:
		return
	_far_simulation_disabled = not enabled
	if enabled:
		set_physics_process(true)
		if ai_state not in [DORMANT_STATE, DEAD_STATE]:
			set_deferred("collision_layer", 1)
			set_deferred("collision_mask", 1)
		return
	velocity = Vector3.ZERO
	if ai_state in [CHASE_STATE, ATTACK_STATE]:
		_set_state(SEARCH_STATE)
	_set_animation(&"idle")
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	set_physics_process(false)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or player.is_dead:
		velocity = Vector3.ZERO
		_update_positional_audio(false, 0.0)
		return
	if player.pause_menu.visible or get_tree().paused:
		return
	if HorrorDirector.is_story_broadcast_active():
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		_update_positional_audio(false, global_position.distance_to(player.global_position))
		return
	_state_time += delta
	_brain_timer -= delta
	_path_timer -= delta
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_flashlight_stun_cooldown = maxf(0.0, _flashlight_stun_cooldown - delta)
	_hunt_timer -= delta
	_scripted_chase_lock = maxf(0.0, _scripted_chase_lock - delta)
	_wake_timer += delta
	var distance := global_position.distance_to(player.global_position)
	if distance > active_distance:
		velocity = Vector3.ZERO
		_update_positional_audio(false, distance)
		if ai_state not in [DORMANT_STATE, DEAD_STATE]:
			# Suspend distant navigation without changing position or visibility.
			# End a chase fairly outside the extended range, so it cannot resume as
			# a run-pose pop-in when the player returns later.
			set_deferred("collision_layer", 0)
			set_deferred("collision_mask", 0)
			if ai_state in [CHASE_STATE, ATTACK_STATE]:
				_set_state(SEARCH_STATE)
				_set_animation(&"walk")
		return
	if ai_state not in [DORMANT_STATE, DEAD_STATE]:
		var can_block_player := ai_state != STUN_STATE
		collision_layer = 1 if can_block_player else 0
		collision_mask = 1 if can_block_player else 0
	if ai_state == DORMANT_STATE:
		if GameManager.has_item("flashlight") and _wake_timer >= 10.0:
			visible = true
			collision_layer = 1
			collision_mask = 1
			if _heard_noise_intensity > 0.0:
				_last_known_player_position = _heard_noise_position
			_set_state(STALK_STATE)
		else:
			_update_positional_audio(false, distance)
			return
	_update_awareness(delta, distance)
	match ai_state:
		STALK_STATE:
			_process_stalk(delta, distance)
		ALERT_STATE:
			_process_alert(distance)
		CHASE_STATE:
			_process_chase(delta, distance)
		SEARCH_STATE:
			_process_search(delta, distance)
		ATTACK_STATE, STUN_STATE:
			velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		RETREAT_STATE:
			_process_retreat(delta)
		DEAD_STATE:
			velocity = Vector3.ZERO
	_apply_gravity(delta)
	move_and_slide()
	_update_positional_audio(true, distance)

func _update_awareness(delta: float, distance: float) -> void:
	if distance > 32.0:
		_visibility_time = maxf(0.0, _visibility_time - delta * 2.0)
		return
	var los := _has_line_of_sight()
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	var player_forward := -player.global_basis.z
	var to_monster := (global_position + Vector3.UP * 1.0 - camera.global_position).normalized() if camera != null else Vector3.ZERO
	var in_front := camera != null and player_forward.dot(to_monster) > 0.12
	var sprinting: bool = player.is_sprinting
	var intensity := str(SettingsManager.get_all_settings().get("horror_intensity", "standard"))
	var aggression_scale := 0.72 if intensity == "low" else (1.16 if intensity == "high" else 1.0)
	var hearing_radius := (24.0 if sprinting else (15.0 if not player.is_crouching else 8.0)) * aggression_scale
	var visual_range := _visual_detection_range(sprinting) * aggression_scale
	var flashlight_visible := _flashlight_points_at_monster(distance)
	if los and in_front:
		_visibility_time += delta
		_last_known_player_position = player.global_position
	else:
		_visibility_time = maxf(0.0, _visibility_time - delta * 1.4)
	_light_exposure_time = _light_exposure_time + delta if flashlight_visible else maxf(0.0, _light_exposure_time - delta * 1.5)
	if flashlight_visible and _light_exposure_time >= 0.8 and _flashlight_stun_cooldown <= 0.0 and ai_state in [STALK_STATE, ALERT_STATE, SEARCH_STATE]:
		_flashlight_stun_cooldown = 8.0
		_light_exposure_time = 0.0
		_set_state(STUN_STATE)
		_set_animation(&"hit_reaction")
		await get_tree().create_timer(1.25).timeout
		if is_inside_tree() and ai_state == STUN_STATE:
			_set_state(STALK_STATE)
			_set_animation(&"crawl" if player.is_crouching else "walk")
		return
	if ai_state == CHASE_STATE or ai_state == ATTACK_STATE or ai_state == STUN_STATE:
		return
	var detected := (los and distance < visual_range and (in_front or distance < 3.0)) or distance < hearing_radius and (sprinting or distance < 6.5)
	if detected:
		_last_known_player_position = player.global_position
		if _scripted_chase_lock > 0.0 and ai_state in [STALK_STATE, ALERT_STATE, SEARCH_STATE]:
			return
		if ai_state == STALK_STATE and _visibility_time < 0.3:
			_set_state(ALERT_STATE)
		elif ai_state in [ALERT_STATE, SEARCH_STATE] and (in_front or sprinting or distance < 8.0):
			_set_state(CHASE_STATE)
		if flashlight_visible and _visibility_time > 2.0:
			_set_state(STUN_STATE)

func _process_stalk(delta: float, distance: float) -> void:
	if _scripted_goal_active:
		if _path_timer <= 0.0:
			_path_timer = 0.35
			agent.target_position = _current_goal
		_move_on_navigation(chase_speed * _speed_scale(), delta)
		_set_animation(&"run" if velocity.length() > 0.25 else &"idle")
		_look_at_flat(global_position + velocity)
		if global_position.distance_to(_current_goal) < 1.4 or _state_time > 5.0:
			_scripted_goal_active = false
			_set_state(STALK_STATE)
		return
	if _hunt_timer <= 0.0:
		_consider_hunt(distance)
		if ai_state != STALK_STATE:
			return
	if distance < 10.0:
		_move_toward_position(_last_known_player_position - (player.global_position - global_position).normalized() * 15.0, stalk_speed * _speed_scale(), delta)
	else:
		if _path_timer <= 0.0 or agent.is_navigation_finished():
			_path_timer = 1.8
			if patrol_points.is_empty():
				_set_patrol_goal()
			else:
				_current_goal = patrol_points[_patrol_index % patrol_points.size()]
				_patrol_index = (_patrol_index + 1) % patrol_points.size()
			agent.target_position = _current_goal
		_move_on_navigation((stalk_speed if distance < 25.0 else patrol_speed) * _speed_scale(), delta)
	if Vector2(velocity.x, velocity.z).length() > 0.25:
		_set_animation(&"walk")
	else:
		_set_animation(&"idle")

func _consider_hunt(distance: float) -> void:
	## Periodic escalation: the stalker does not merely trail the player forever.
	## When it is close enough it commits to a real chase, throttled by intensity.
	var level := str(SettingsManager.get_all_settings().get("horror_intensity", "standard"))
	var engage_radius := 34.0
	var cooldown_min := 85.0
	var cooldown_max := 135.0
	if level == "low":
		engage_radius = 22.0
		cooldown_min = 140.0
		cooldown_max = 210.0
	elif level == "high":
		engage_radius = 50.0
		cooldown_min = 55.0
		cooldown_max = 90.0
	if distance > engage_radius:
		_hunt_timer = 12.0
		return
	_hunt_timer = randf_range(cooldown_min, cooldown_max)
	_last_known_player_position = player.global_position
	_set_state(ALERT_STATE)
	AudioManager.play_positional_sfx("monster_growl", global_position + Vector3.UP, 40.0, -12.0, "monster")

func _visual_detection_range(sprinting: bool) -> float:
	## Crouching in cover is the Chapter 1 hiding mechanic: it cuts the stalker's
	## visual range from 15 m to under 7 m, on top of the quieter footsteps.
	if sprinting:
		return 23.0
	if is_instance_valid(player) and player.is_crouching:
		return 6.5
	return 15.0

func _speed_scale() -> float:
	var level := str(SettingsManager.get_all_settings().get("horror_intensity", "standard"))
	if level == "low":
		return 0.88
	if level == "high":
		return 1.12
	return 1.0

func trigger_horror_encounter(action: String, encounter_position: Vector3) -> bool:
	## Keeps scripted moving encounters on the one animated, collidable AI actor.
	## This never teleports the actor; it routes from its actual current position.
	if not is_instance_valid(player) or player.is_dead or ai_state == DEAD_STATE:
		return false
	# Journey beats can revisit the same region every few seconds. Do not let a
	# second scripted cue reset the pursuit timer and restart the same chase.
	if _scripted_chase_lock > 0.0 and action in ["ambush", "chase", "lunge"]:
		return false
	if global_position.distance_to(player.global_position) > active_distance:
		return false
	visible = true
	set_deferred("collision_layer", 1)
	set_deferred("collision_mask", 1)
	_wake_timer = maxf(_wake_timer, 10.0)
	_last_known_player_position = player.global_position
	_path_timer = 0.0
	if action == "crossing":
		_current_goal = encounter_position
		_set_state(STALK_STATE)
		_scripted_goal_active = true
		_path_timer = 0.0
		_set_animation(&"run")
	elif action in ["ambush", "chase", "lunge"]:
		_scripted_chase_lock = 72.0
		_hunt_timer = maxf(_hunt_timer, 72.0)
		_set_state(CHASE_STATE)
		_set_animation(&"run")
	else:
		_set_state(ALERT_STATE)
		_set_animation(&"turn_left" if _signed_player_angle() < 0.0 else &"turn_right")
	return true

func _process_alert(distance: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 8.0 * get_physics_process_delta_time())
	velocity.z = move_toward(velocity.z, 0.0, 8.0 * get_physics_process_delta_time())
	_look_at_flat(player.global_position)
	_set_animation(&"turn_left" if _signed_player_angle() < 0.0 else &"turn_right")
	if _state_time >= 1.25 or distance < 8.0:
		_set_state(CHASE_STATE)

func _process_chase(delta: float, distance: float) -> void:
	var visible_now := _has_line_of_sight()
	if visible_now:
		_hidden_chase_timer = 0.0
		_last_known_player_position = player.global_position
	elif player.is_crouching and distance > 5.0:
		# Hiding: crouching out of sight for a moment breaks the lock-on. The
		# stalker commits to the last seen position and searches, giving the
		# player a real escape route instead of an unavoidable chase.
		_hidden_chase_timer += delta
		if _hidden_chase_timer >= 1.35:
			_hidden_chase_timer = 0.0
			_set_state(SEARCH_STATE)
			return
	else:
		_hidden_chase_timer = 0.0
	if distance <= attack_range and _attack_cooldown <= 0.0:
		_begin_attack()
		return
	if _state_time >= 12.0:
		_set_state(SEARCH_STATE)
		return
	if _path_timer <= 0.0:
		_path_timer = 0.35
		agent.target_position = player.global_position if visible_now else _last_known_player_position
	_move_on_navigation(chase_speed * _speed_scale(), delta)
	_set_animation(&"run" if velocity.length() > 0.25 else &"idle")
	_look_at_flat(global_position + velocity)

func _process_search(delta: float, distance: float) -> void:
	if distance < _visual_detection_range(player.is_sprinting) and _has_line_of_sight():
		_set_state(CHASE_STATE)
		return
	if _path_timer <= 0.0:
		_path_timer = 1.2
		agent.target_position = _last_known_player_position
	_move_on_navigation(stalk_speed * _speed_scale(), delta)
	_set_animation(&"walk" if velocity.length() > 0.2 else &"idle")
	if distance < 12.0 and not _has_line_of_sight():
		_set_animation(&"crawl")
	elif _state_time >= 7.0 or global_position.distance_to(_last_known_player_position) < 1.8:
		_set_state(STALK_STATE)

func _process_retreat(delta: float) -> void:
	if _path_timer <= 0.0:
		_path_timer = 0.8
		var away := (global_position - player.global_position).normalized()
		_current_goal = global_position + away * 12.0 + Vector3(0.0, 0.0, -5.0)
		agent.target_position = _current_goal
	_move_on_navigation(stalk_speed * _speed_scale(), delta)
	_set_animation(&"crawl" if velocity.length() < 1.0 else &"run")
	if _state_time > 5.0 or global_position.distance_to(player.global_position) > 36.0:
		if _terminal_retreat:
			visible = false
			set_deferred("collision_layer", 0)
			set_deferred("collision_mask", 0)
			_set_state(DORMANT_STATE)
			_wake_timer = 0.0
		else:
			_set_state(STALK_STATE)

func _begin_attack() -> void:
	if ai_state == ATTACK_STATE or _attack_cooldown > 0.0:
		return
	_attack_sequence += 1
	var attack_name: StringName = &"attack_primary" if _attack_sequence % 2 == 1 else &"attack_secondary"
	var damage := attack_damage_primary if attack_name == &"attack_primary" else attack_damage_secondary
	if str(SettingsManager.get_all_settings().get("horror_intensity", "standard")) == "low":
		damage *= 0.8
	var hit_fraction := primary_hit_fraction if attack_name == &"attack_primary" else secondary_hit_fraction
	_set_state(ATTACK_STATE)
	_set_animation(attack_name)
	_look_at_flat(player.global_position)
	_attack_cooldown = 2.7
	_perform_synced_attack(attack_name, damage, hit_fraction)

func _perform_synced_attack(attack_name: StringName, damage: float, hit_fraction: float) -> void:
	var animation := ANIMATIONS.get_animation(attack_name)
	var duration := animation.length if animation != null else 1.1
	await get_tree().create_timer(maxf(0.1, duration * hit_fraction)).timeout
	if not is_inside_tree() or ai_state != ATTACK_STATE or not is_instance_valid(player):
		return
	# Imported clips do not contain sound markers; cue at the validated strike frame.
	var attack_audio := "monster_growl" if attack_name == &"attack_primary" else "monster_roar"
	AudioManager.play_positional_sfx(attack_audio, global_position + Vector3.UP, 22.0, -17.0, "monster")
	var distance := global_position.distance_to(player.global_position)
	var in_strike_volume := distance <= attack_range + 0.2 and _has_line_of_sight()
	var health_before := player.health
	if in_strike_volume:
		player.take_damage(damage)
	var damage_applied := maxf(0.0, health_before - player.health)
	var hit := damage_applied > 0.001
	if hit:
		attack_hit.emit(attack_name, damage_applied)
		if not successful_hit_audio_key.is_empty():
			AudioManager.play_positional_sfx(successful_hit_audio_key, player.global_position + Vector3.UP * 0.8, 10.0, -18.0, "monster")
	attack_resolved.emit(attack_name, hit, damage_applied)
	await get_tree().create_timer(maxf(0.08, duration * (1.0 - hit_fraction))).timeout
	if not is_inside_tree() or ai_state != ATTACK_STATE:
		return
	if player.is_dead:
		_set_state(STALK_STATE)
	else:
		_set_state(RETREAT_STATE)

func receive_hit(amount: float) -> void:
	## Hook for a future player weapon; the current Chapter 1 inventory has no weapon.
	if ai_state == DEAD_STATE or amount <= 0.0:
		return
	set_meta("health", maxf(0.0, float(get_meta("health", 100.0)) - amount))
	_set_animation(&"hit_reaction")
	if float(get_meta("health")) <= 0.0:
		_set_state(DEAD_STATE)
		_set_animation(&"death")
		velocity = Vector3.ZERO
		set_deferred("collision_layer", 0)
		set_deferred("collision_mask", 0)
	else:
		_set_state(STUN_STATE)

func activate_for_test() -> void:
	visible = true
	collision_layer = 1
	collision_mask = 1
	_wake_timer = 25.0
	_set_state(STALK_STATE)

func set_test_state(state: StringName) -> void:
	if state in [STALK_STATE, ALERT_STATE, CHASE_STATE, SEARCH_STATE, ATTACK_STATE, STUN_STATE, RETREAT_STATE, DEAD_STATE]:
		_set_state(state)

func begin_test_attack() -> void:
	_attack_cooldown = 0.0
	_begin_attack()

func play_animation_for_test(animation_name: StringName) -> void:
	_set_animation(animation_name)

func escape_for_chapter_transition() -> void:
	if ai_state != DEAD_STATE:
		_terminal_retreat = true
		_set_state(RETREAT_STATE)

func has_required_animation_clips() -> bool:
	for animation_name in [&"idle", &"walk", &"run", &"crawl", &"attack_primary", &"attack_secondary", &"hit_reaction", &"death", &"turn_left", &"turn_right"]:
		if not ANIMATIONS.has_animation(animation_name):
			return false
	return _animation_player != null and _playback != null

func current_animation_name() -> StringName:
	return _playback.get_current_node() if _playback != null else &""

func is_in_active_pursuit() -> bool:
	return ai_state in [ALERT_STATE, CHASE_STATE, ATTACK_STATE]

func _move_on_navigation(speed: float, delta: float) -> void:
	if _path_timer <= 0.0:
		return
	var next_position := agent.get_next_path_position()
	var direction := next_position - global_position
	direction.y = 0.0
	if agent.is_navigation_finished() or direction.length_squared() < 0.04:
		direction = _current_goal - global_position
		direction.y = 0.0
	if direction.length_squared() < 0.01:
		velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
		return
	direction = _avoid_obstacle(direction.normalized())
	velocity.x = move_toward(velocity.x, direction.x * speed, 10.0 * delta)
	velocity.z = move_toward(velocity.z, direction.z * speed, 10.0 * delta)
	agent.set_velocity(Vector3(velocity.x, 0.0, velocity.z))

func _move_toward_position(destination: Vector3, speed: float, delta: float) -> void:
	_current_goal = destination
	if _path_timer <= 0.0:
		_path_timer = 0.5
		agent.target_position = destination
	_move_on_navigation(speed, delta)

func _avoid_obstacle(direction: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	for angle_degrees in [0.0, -28.0, 28.0, -58.0, 58.0]:
		var candidate := direction.rotated(Vector3.UP, deg_to_rad(angle_degrees))
		var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.8, global_position + Vector3.UP * 0.8 + candidate * 1.3, 1)
		query.exclude = [get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return candidate
	return direction

func _has_line_of_sight() -> bool:
	if not is_instance_valid(player):
		return false
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	var from := global_position + Vector3.UP * 1.35
	var to := camera.global_position if camera != null else player.global_position + Vector3.UP
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	query.exclude = [get_rid(), player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _flashlight_points_at_monster(distance: float) -> bool:
	if not player.has_flashlight or not player.flashlight_on or distance > 18.0:
		return false
	var camera := player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null:
		return false
	var direction := (global_position + Vector3.UP * 1.0 - camera.global_position).normalized()
	return (-camera.global_basis.z).dot(direction) > 0.91 and _has_line_of_sight()

func _set_state(next_state: StringName) -> void:
	if ai_state == next_state:
		return
	if next_state != STALK_STATE:
		_scripted_goal_active = false
	var previous := ai_state
	ai_state = next_state
	_state_time = 0.0
	_hidden_chase_timer = 0.0
	if next_state == STUN_STATE:
		# A successful flashlight stun is the player's escape opportunity. Keep
		# the animated monster in the scene but let Khushi pass its immobile body.
		set_deferred("collision_layer", 0)
		set_deferred("collision_mask", 0)
	elif next_state not in [DORMANT_STATE, DEAD_STATE] and not _far_simulation_disabled:
		set_deferred("collision_layer", 1)
		set_deferred("collision_mask", 1)
	state_changed.emit(previous, next_state)
	if next_state == CHASE_STATE:
		# Native awareness-triggered chases also reserve the encounter. Without
		# this, a scripted route beat can restart an already active pursuit.
		_scripted_chase_lock = maxf(_scripted_chase_lock, 72.0)
		_last_known_player_position = player.global_position if is_instance_valid(player) else global_position
		HorrorDirector.report_monster_pressure(0.2)
		var now := Time.get_ticks_msec() / 1000.0
		if now - _last_growl_time >= 8.0:
			_last_growl_time = now
			AudioManager.play_positional_sfx("monster_growl", global_position + Vector3.UP * 1.0, 32.0, -13.0, "monster")
		if not _first_chase_reported:
			_first_chase_reported = true
			GameManager.horror_flags["chapter_01_active_stalker_seen"] = true
			SaveManager.save_game()
			first_chase_started.emit()
	if next_state == DEAD_STATE:
		_registered_fatal_hit = true

func _set_animation(animation_name: StringName) -> void:
	if _playback == null:
		return
	var animation := animation_name
	if animation == &"idle" or animation == &"walk" or animation == &"run" or animation == &"crawl" or animation == &"attack_primary" or animation == &"attack_secondary" or animation == &"hit_reaction" or animation == &"death" or animation == &"turn_left" or animation == &"turn_right":
		_playback.travel(String(animation))

func _configure_animation_tree() -> void:
	var machine := AnimationNodeStateMachine.new()
	var states := ["idle", "walk", "run", "crawl", "attack_primary", "attack_secondary", "hit_reaction", "death", "turn_left", "turn_right"]
	for state in states:
		var animation_node := AnimationNodeAnimation.new()
		animation_node.animation = "phase07/" + state
		machine.add_node(state, animation_node)
	for source in states:
		for destination in states:
			if source == destination:
				continue
			var transition := AnimationNodeStateMachineTransition.new()
			transition.xfade_time = 0.12 if destination not in ["death"] else 0.04
			transition.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
			machine.add_transition(source, destination, transition)
	animation_tree.tree_root = machine
	animation_tree.anim_player = animation_tree.get_path_to(_animation_player)
	animation_tree.active = true
	_playback = animation_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	if _playback != null:
		_playback.start("idle")

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _set_patrol_goal() -> void:
	if not patrol_points.is_empty():
		_current_goal = patrol_points[_patrol_index % patrol_points.size()]
		_patrol_index += 1
	else:
		_current_goal = global_position + Vector3(6.0, 0.0, -16.0)

func _look_at_flat(target: Vector3) -> void:
	target.y = global_position.y
	if global_position.distance_squared_to(target) > 0.01:
		look_at(target, Vector3.UP)

func _signed_player_angle() -> float:
	var direction := (player.global_position - global_position).normalized()
	return global_basis.x.dot(direction)

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= get_gravity().length() * delta
	else:
		velocity.y = 0.0

func _bind_player_signals() -> void:
	if is_instance_valid(player) and not player.noise_emitted.is_connected(_on_player_noise):
		player.noise_emitted.connect(_on_player_noise)
	if is_instance_valid(player) and not player.player_died.is_connected(_on_player_died):
		player.player_died.connect(_on_player_died)

func _on_player_noise(noise_position: Vector3, intensity: float) -> void:
	if not is_instance_valid(player) or ai_state in [DORMANT_STATE, DEAD_STATE]:
		return
	var hearing_distance := 8.0 + clampf(intensity, 0.0, 1.0) * 18.0
	if global_position.distance_to(noise_position) <= hearing_distance:
		_heard_noise_position = noise_position
		_heard_noise_intensity = intensity
		_last_known_player_position = noise_position
		if ai_state == STALK_STATE and intensity >= 0.55:
			_set_state(ALERT_STATE)

func _on_player_died() -> void:
	if ai_state != DEAD_STATE:
		_terminal_retreat = true
		_set_state(RETREAT_STATE)

func _update_positional_audio(active: bool, distance: float) -> void:
	if not is_inside_tree():
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var moving := active and ai_state in [STALK_STATE, CHASE_STATE, SEARCH_STATE, RETREAT_STATE] and horizontal_speed > 0.55
	var foot_volume := -24.0 if ai_state != CHASE_STATE else -18.5
	var foot_pitch := clampf(0.82 + horizontal_speed * 0.065, 0.85, 1.16)
	AudioManager.set_positional_loop(self, "monster_footsteps", moving, foot_volume, foot_pitch, 36.0)
	var can_breathe := active and distance < 18.0 and ai_state in [STALK_STATE, ALERT_STATE, CHASE_STATE, SEARCH_STATE, ATTACK_STATE, STUN_STATE]
	var proximity := clampf(1.0 - distance / 18.0, 0.0, 1.0)
	var breath_volume := lerpf(-33.0, -21.0, proximity)
	AudioManager.set_positional_loop(self, "monster_breathing", can_breathe, breath_volume, 0.93, 20.0)
