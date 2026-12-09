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
var _longest_horror_gap := 0.0
var _last_horror_event_time := 0.0
var _attack_results: Array[Dictionary] = []
var _beat_stats: Dictionary = {"attempted": 0, "succeeded": 0, "visual_failed": 0, "audio_failed": 0, "chase_started": 0, "chase_unavailable": 0}
var _event_skips: Dictionary = {}
var _pending_visual_event_id := ""
var _audio_rejections: Dictionary = {}

func configure(level: Node3D) -> void:
	chapter = level
	for enemy in get_tree().get_nodes_in_group("chapter_01_active_enemy"):
		if enemy is ForestStalker:
			(enemy as ForestStalker).state_changed.connect(_state_changed.bind(enemy.name))
			(enemy as ForestStalker).attack_resolved.connect(_attack_resolved.bind(enemy.name))
	HorrorDirector.apparition_visible.connect(func(style: String): _record("visual", _pending_visual_event_id if not _pending_visual_event_id.is_empty() else style, {"style": style}))
	HorrorDirector.event_experienced.connect(func(event_id: String, category: String, kind: String, presentation: String):
		if presentation not in ["visual", "visual_audio", "visual_environment"]:
			_record("horror", event_id, {"category": category, "cue_kind": kind, "presentation": presentation}))
	HorrorDirector.event_diagnostic.connect(func(reason: String, event_id: String):
		var key := reason + ":" + event_id
		_event_skips[key] = int(_event_skips.get(key, 0)) + 1)
	AudioManager.positional_sfx_rejected.connect(func(key: String, group_id: String, reason: String):
		var rejection := reason + ":" + group_id + ":" + key
		_audio_rejections[rejection] = int(_audio_rejections.get(rejection, 0)) + 1)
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
	if kind in ["visual", "audio", "horror", "attack", "attack_hit", "attack_missed", "chase"]:
		if _last_horror_event_time > 0.0:
			_longest_horror_gap = maxf(_longest_horror_gap, elapsed - _last_horror_event_time)
		_last_horror_event_time = elapsed

func _state_changed(previous: StringName, next: StringName, actor_name := "stalker") -> void:
	if next == &"chase" and previous not in [&"attack", &"search"]:
		_beat_stats.chase_started += 1
		_record("chase", actor_name)
	if previous == &"chase" and next == &"search" and chapter.player.is_crouching:
		_record("escape", "crouch_cover")

func _attack_resolved(clip: StringName, hit: bool, damage: float, actor_name: StringName) -> void:
	var result := {"actor": str(actor_name), "clip": str(clip), "hit": hit, "damage": damage, "seconds": elapsed}
	_attack_results.append(result)
	_record("attack_hit" if hit else "attack_missed", str(actor_name) + ":" + str(clip), {"damage": damage})

func _process(delta: float) -> void:
	if not is_instance_valid(chapter) or finished or get_tree().paused:
		return
	var player: FirstPersonPlayer = chapter.player
	if player.is_dead or not player.is_physics_processing() or player.pause_menu.visible:
		return
	elapsed += delta
	_frame_samples.append(delta * 1000.0 / maxf(Engine.time_scale, 0.001))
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
	_beat_stats.attempted += 1
	var camera: Camera3D = player.get_node("Head/Camera3D")
	var target := player.global_position - camera.global_basis.z * 10.0
	target.y = chapter._terrain_height(target.x, target.z)
	var success := false
	var low_horror := str(SettingsManager.get_all_settings().get("horror_intensity", "standard")) == "low"
	if _next_beat in [5, 13, 22, 30, 38] and not low_horror:
		success = _request_chase()
	elif _next_beat % 2 == 0 and not low_horror:
		_pending_visual_event_id = id
		success = HorrorDirector._spawn_apparition(target, "jumpscare" if _next_beat % 4 == 0 else "still")
		_pending_visual_event_id = ""
		if success:
			AudioManager.play_positional_sfx("monster_growl", target, 30.0, -17.0, "horror")
	elif _next_beat % 4 == 1:
		var keys := ["whispers_screams", "branch_break", "forest_footsteps", "leaves"]
		var key: String = keys[_next_beat % keys.size()]
		success = AudioManager.play_positional_sfx(key, target + camera.global_basis.x * 5.0, 30.0, -17.0, "horror")
		if success:
			_record("audio", id)
	else:
		# Authored quiet beats keep each forest reveal from feeling like a
		# metronome. These are pacing gaps, not delayed or forced events.
		success = true
	if success:
		_beat_stats.succeeded += 1
		_used[id] = true
		_next_beat += 1
		_sample = 16.0 if low_horror else 8.0
	else:
		if _next_beat in [5, 13, 22, 30, 38]:
			_beat_stats.chase_unavailable += 1
		elif _next_beat % 2 == 0:
			_beat_stats.visual_failed += 1
		else:
			_beat_stats.audio_failed += 1

func _request_chase() -> bool:
	var player: FirstPersonPlayer = chapter.player
	var closest: ForestStalker
	var closest_distance := INF
	for enemy in get_tree().get_nodes_in_group("chapter_01_active_enemy"):
		if not enemy is ForestStalker:
			continue
		var candidate := enemy as ForestStalker
		if candidate.ai_state == &"dead":
			continue
		var distance := candidate.global_position.distance_to(player.global_position)
		if distance <= candidate.active_distance and distance < closest_distance:
			closest = candidate
			closest_distance = distance
	if closest == null:
		# Never move a live actor to manufacture a scare. The staged pursuer at
		# this region can wake naturally as Khushi enters its activation radius.
		return false
	return closest.trigger_horror_encounter("chase", player.global_position)

func _complete() -> void:
	# Opening is a milestone; transition timing must be recorded separately by route tests.
	_record("objective", "gate_opened")

func report() -> Dictionary:
	var counts := {}
	for event in events:
		counts[event.kind] = int(counts.get(event.kind, 0)) + 1
	var frames := _frame_samples.duplicate()
	frames.sort()
	var final_gap := elapsed - _last_horror_event_time if _last_horror_event_time > 0.0 else elapsed
	return {
		"elapsed_gameplay_seconds": elapsed,
		"counts": counts,
		"events": events,
		"health_changes": health_changes,
		"memory_bytes": OS.get_static_memory_usage(),
		"frame_p95_ms": frames[int(frames.size() * 0.95)] if not frames.is_empty() else 0.0,
		"engine_time_scale": Engine.time_scale,
		"longest_uneventful_interval_seconds": maxf(_longest_horror_gap, final_gap),
		"attack_results": _attack_results,
		"expanded_beat_diagnostics": _beat_stats.merged({"next_beat": _next_beat, "remaining": 40 - _next_beat}, true),
		"event_skip_reasons": _event_skips,
		"audio_rejections": _audio_rejections,
		"stalker_snapshot": _stalker_snapshot(),
		"horror_director_diagnostics": HorrorDirector.get_event_diagnostics(),
		"completed_transition": finished,
	}

func _stalker_snapshot() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not is_instance_valid(chapter):
		return result
	for enemy in get_tree().get_nodes_in_group("chapter_01_active_enemy"):
		if enemy is ForestStalker:
			var actor := enemy as ForestStalker
			result.append({"name": actor.name, "state": str(actor.ai_state), "visible": actor.visible, "position": str(actor.global_position), "distance": actor.global_position.distance_to(chapter.player.global_position)})
	return result
