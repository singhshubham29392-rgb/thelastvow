extends Node3D

const REQUIRED_KEYS := [
	"monster_footsteps", "monster_roar", "branch_break", "car_horn",
	"monster_breathing", "breath_stinger", "demon_laugh", "jumpscare_stinger",
	"whispers_screams", "distant_crying", "female_scream", "radio_static", "emergency_audio",
]
var _failures := 0

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	await get_tree().process_frame
	var durations: Dictionary = {}
	for key in REQUIRED_KEYS:
		var stream := AudioManager.call("_get_stream", key) as AudioStream
		_check(stream != null, "%s imports and resolves from AudioManager" % key)
		if stream != null:
			durations[key] = snappedf(stream.get_length(), 0.01)
			_check(stream.get_length() > 0.0, "%s reports a valid MP3 duration" % key)
	var first_variant := AudioManager.call("_get_stream", "jumpscare_stinger") as AudioStream
	var second_variant := AudioManager.call("_get_stream", "jumpscare_stinger") as AudioStream
	_check(first_variant != null and second_variant != null, "jumpscare variants both resolve")
	_check(first_variant == null or second_variant == null or first_variant.resource_path != second_variant.resource_path, "variant selection avoids immediate repetition")
	AudioManager.play_positional_sfx("car_horn", Vector3.ZERO, 34.0, -13.0, "horror")
	_check(not AudioManager._positional_players.is_empty(), "positional cue creates a 3D player")
	if not AudioManager._positional_players.is_empty():
		var positional := AudioManager._positional_players.back() as AudioStreamPlayer3D
		_check(positional.bus == "SFX", "positional cue routes through SFX")
		_check(positional.attenuation_model == AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE, "positional cue uses inverse-distance attenuation")
		_check(is_equal_approx(positional.max_distance, 34.0), "positional cue uses its configured range")
	AudioManager.stop_positional_group("horror")
	var ambience_bus_index := AudioServer.get_bus_index("Ambience")
	var saved_ambience_bus_db := AudioServer.get_bus_volume_db(ambience_bus_index)
	AudioManager.play_horror_stinger("jumpscare_stinger", Vector3.ZERO, 32.0, -14.0)
	var stinger_count := AudioManager._group_player_count("horror")
	AudioManager.play_horror_stinger("jumpscare_stinger", Vector3.ZERO, 32.0, -14.0)
	_check(stinger_count == 1 and AudioManager._group_player_count("horror") == 1, "stinger cooldown prevents duplicate overlapping playback")
	await get_tree().create_timer(0.28).timeout
	_check(AudioManager._horror_duck_effect != null and AudioManager._horror_duck_effect.volume_db <= -5.9, "ambience duck reaches its transient attenuation target")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(ambience_bus_index), saved_ambience_bus_db), "horror duck does not change the user's saved ambience bus level")
	await get_tree().create_timer(3.0).timeout
	_check(AudioManager._horror_duck_effect != null and is_zero_approx(AudioManager._horror_duck_effect.volume_db), "ambience duck fades back to neutral after the event")
	AudioManager.stop_positional_group("horror")
	var owner := Node3D.new()
	owner.name = "AudioLoopTestOwner"
	add_child(owner)
	AudioManager.set_positional_loop(owner, "monster_footsteps", true, -20.0, 1.0, 30.0)
	AudioManager.set_positional_loop(owner, "monster_breathing", true, -26.0, 0.93, 18.0)
	_check(owner.get_child_count() == 2, "one owner can manage independent positional loops")
	await get_tree().process_frame
	AudioManager.set_audio_paused(true)
	await get_tree().process_frame
	var paused_count := 0
	for child in owner.get_children():
		if child is AudioStreamPlayer3D and child.stream_paused:
			paused_count += 1
	_check(paused_count == 2 and AudioManager._paused_by_game, "managed positional loops pause with game audio")
	AudioManager.set_audio_paused(false)
	AudioManager.set_positional_loop(owner, "monster_footsteps", false)
	AudioManager.set_positional_loop(owner, "monster_breathing", false)
	await get_tree().process_frame
	_check(owner.get_child_count() == 0, "managed positional loops stop and clean up")
	print("PHASE07_AUDIO_AUDIT_DURATIONS_SEC: %s" % JSON.stringify(durations))
	print("PHASE07_AUDIO_CONTENT_LISTENING: not assessed by automated import/runtime checks")
	if _failures == 0:
		print("PHASE07_AUDIO_INTEGRATION_PASS")
	else:
		push_error("PHASE07_AUDIO_INTEGRATION_FAIL: %d failures" % _failures)
	get_tree().quit(_failures)

func _check(condition: bool, detail: String) -> void:
	if condition:
		print("PASS: " + detail)
	else:
		_failures += 1
		push_error("FAIL: " + detail)
