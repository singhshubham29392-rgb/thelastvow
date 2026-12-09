extends Node
## Live measurements only. No cue registrations or elapsed-time estimates count as play.
const Route = preload("res://scripts/chapters/chapter_01/expanded_route.gd")
var chapter: Node3D
var elapsed := 0.0
var finished := false
var events: Array[Dictionary] = []
var health_changes: Array[Dictionary] = []
var _last_health := 100.0
var _sample := 0.0
var _next_beat := 0
var _used := {}
var _frame_samples: Array[float] = []
var _last_z := 99.0
var _backtrack_distance := 0.0

func configure(level: Node3D) -> void:
	chapter = level
	var stalker: ForestStalker = HorrorDirector._active_stalker
	stalker.state_changed.connect(_state_changed)
	stalker.attack_hit.connect(func(clip: StringName, damage: float):
		_record("attack", str(clip), {"damage": damage}))
	HorrorDirector.apparition_visible.connect(func(style: String): _record("visual", style))
	chapter.get_node("CastleEntrance/BlackwoodCastleEntrance").gate_opened.connect(_complete)
	chapter.get_node("CastleEntrance/BlackwoodCastleEntrance").chapter_exit_triggered.connect(func():
		finished = true
		print("EXPANDED_JOURNEY_COMPLETE " + JSON.stringify(report())))
	_last_health = chapter.player.health
	if chapter.player.global_position.z < Route.JOIN_Z:
		_next_beat = clampi(int((Route.JOIN_Z - chapter.player.global_position.z) / ((Route.JOIN_Z - Route.END_Z) / 40.0)), 0, 39)

func _record(kind: String, id: String, extra: Dictionary = {}) -> void:
	var entry := {"seconds": elapsed, "kind": kind, "id": id, "position": str(chapter.player.global_position)}
	entry.merge(extra)
	events.append(entry)

func _state_changed(previous: StringName, next: StringName) -> void:
	if next == &"chase" and previous not in [&"attack", &"search"]:
		_record("chase", "stalker")
	if previous == &"chase" and next == &"search" and chapter.player.is_crouching:
		_record("escape", "crouch_cover")

func _process(delta: float) -> void:
	if not is_instance_valid(chapter) or finished or get_tree().paused:
		return
	var player: FirstPersonPlayer = chapter.player
	if player.is_dead or not player.is_physics_processing() or player.pause_menu.visible:
		return
	elapsed += delta
	_frame_samples.append(delta * 1000.0)
	if player.health != _last_health:
		health_changes.append({"seconds": elapsed, "before": _last_health, "after": player.health})
		_last_health = player.health
	_sample -= delta
	if _sample > 0.0:
		return
	_sample = 0.25
	var z := player.global_position.z
	if z > _last_z:
		_backtrack_distance += z - _last_z
	_last_z = z
	if HorrorDirector.is_story_broadcast_active():
		return
	if _backtrack_distance > 30.0:
		_backtrack_distance = 0.0
		if AudioManager.play_positional_sfx("branch_break", player.global_position + player.global_basis.z * 6.0, 25.0, -15.0, "horror"):
			_record("audio", "backtracking_branch")
	# Spatial encounters are retried until the player can actually see/hear them.
	if z > Route.JOIN_Z or _next_beat >= 40:
		return
	var beat_z := Route.JOIN_Z - 20.0 - _next_beat * ((Route.JOIN_Z - Route.END_Z - 40.0) / 39.0)
	if z > beat_z + 8.0:
		return
	var id := "expanded_%02d" % _next_beat
	var camera: Camera3D = player.get_node("Head/Camera3D")
	var target := player.global_position - camera.global_basis.z * 10.0
	target.y = chapter._terrain_height(target.x, target.z)
	var success := false
	var low_horror := str(SettingsManager.get_all_settings().get("horror_intensity", "standard")) == "low"
	if _next_beat in [5, 13, 22, 30, 38] and not low_horror:
		success = _request_chase()
	elif _next_beat % 2 == 0 and not low_horror:
		success = HorrorDirector._spawn_apparition(target, "jumpscare" if _next_beat % 4 == 0 else "still")
		if success:
			AudioManager.play_positional_sfx("monster_growl", target, 30.0, -17.0, "horror")
	else:
		var keys := ["whispers_screams", "branch_break", "forest_footsteps", "leaves"]
		var key: String = keys[_next_beat % keys.size()]
		success = AudioManager.play_positional_sfx(key, target + camera.global_basis.x * 5.0, 30.0, -17.0, "horror")
		if success:
			_record("audio", id)
	if success:
		_used[id] = true
		_next_beat += 1
		_sample = 16.0 if low_horror else 8.0

func _request_chase() -> bool:
	var stalker: ForestStalker = HorrorDirector._active_stalker
	var player: FirstPersonPlayer = chapter.player
	if stalker.global_position.distance_to(player.global_position) > stalker.active_distance:
		# A chase may only begin from the actor's actual world position. The prior
		# recycling path placed the zombie behind Khushi, which looked like pop-in.
		return false
	return stalker.trigger_horror_encounter("chase", player.global_position)

func _complete() -> void:
	# Opening is a milestone; transition timing must be recorded separately by route tests.
	_record("objective", "gate_opened")

func report() -> Dictionary:
	var counts := {}
	for event in events:
		counts[event.kind] = int(counts.get(event.kind, 0)) + 1
	var frames := _frame_samples.duplicate()
	frames.sort()
	return {
		"elapsed_gameplay_seconds": elapsed,
		"counts": counts,
		"events": events,
		"health_changes": health_changes,
		"memory_bytes": OS.get_static_memory_usage(),
		"frame_p95_ms": frames[int(frames.size() * 0.95)] if not frames.is_empty() else 0.0,
		"completed_transition": finished,
	}
