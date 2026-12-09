extends Node

const CHAPTER_SCENE := preload("res://scenes/chapters/chapter_01/chapter_01.tscn")
const EVENT_FLAG := "crash_radio_quarantine_warning"
const EXPECTED_SUBTITLE := "RADIO: Quarantine breach. Do not enter Blackwood."
var _failures := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _run() -> void:
	var chapter := CHAPTER_SCENE.instantiate() as Node3D
	get_tree().root.add_child(chapter)
	get_tree().current_scene = chapter
	await get_tree().create_timer(4.5).timeout
	var radio := chapter.find_child("CrashRadio", true, false) as CrashRadio
	var player := chapter.get_node_or_null("Player") as FirstPersonPlayer
	_check(radio != null and player != null, "Chapter 1 mounts a usable crash radio beside the player/car")
	if radio == null or player == null:
		_finish()
		return
	var source := AudioManager.get_audio_stream("emergency_audio") as AudioStreamMP3
	_check(source != null and source.resource_path == "res://audio/emergency_audio.mp3", "original emergency recording resolves at its project resource path")
	_check(source != null and absf(source.get_length() - 32.55) < 0.03, "broadcast uses the imported recording's actual 32.55-second duration")
	var radio_bus := AudioServer.get_bus_index("Radio")
	_check(radio_bus >= 0 and AudioServer.get_bus_send(radio_bus) == "SFX", "radio filter bus sends through existing SFX volume settings")
	_check(radio_bus >= 0 and AudioServer.get_bus_effect_count(radio_bus) >= 2, "radio channel has high-pass and low-pass voice shaping")
	radio.arm_automatic_broadcast()
	await get_tree().create_timer(5.15).timeout
	var voice := radio.find_child("RadioPlayback_crash_radio_broadcast", true, false) as AudioStreamPlayer3D
	_check(voice != null and voice.playing, "automatic sequence plays the original broadcast after static")
	_check(voice != null and voice.bus == "Radio" and voice.attenuation_model == AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE and voice.max_distance == 32.0, "voice originates at dashboard using distance attenuation")
	_check(bool(radio.get("_broadcast_active")), "radio event remains active for the full narration")
	_check(bool(GameManager.horror_flags.get(EVENT_FLAG, false)), "one-time story flag is set before playback")
	var subtitle := player.get_node("HUD/Subtitle") as Label
	var subtitles_enabled := bool(SettingsManager.get_all_settings().get("subtitles", true))
	_check((subtitle.visible and subtitle.text == EXPECTED_SUBTITLE) if subtitles_enabled else not subtitle.visible, "requested radio subtitle follows the narration and honors subtitle accessibility setting")
	var saved_file := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.READ)
	var saved_data: Variant = JSON.parse_string(saved_file.get_as_text()) if saved_file != null else null
	var saved_flags: Dictionary = saved_data.get("horror_flags", {}) if saved_data is Dictionary else {}
	if saved_file == null:
		print("CRASH_RADIO_SAVE_DIAGNOSTIC: save_exists=%s open_error=%s last_save_error=%s" % [str(FileAccess.file_exists(SaveManager.SAVE_PATH)), error_string(FileAccess.get_open_error()), error_string(SaveManager.save_game())])
	else:
		print("CRASH_RADIO_SAVE_FLAGS: %s" % JSON.stringify(saved_flags))
	_check(bool(saved_flags.get(EVENT_FLAG, false)), "SaveManager checkpoint data preserves the radio event flag")
	if voice != null:
		get_tree().paused = true
		AudioManager.set_audio_paused(true)
		await get_tree().create_timer(0.25, true).timeout
		_check(voice.stream_paused, "broadcast playback pauses with the game")
		get_tree().paused = false
		AudioManager.set_audio_paused(false)
		_check(not voice.stream_paused, "broadcast resumes with gameplay")
	# Let the source play to completion, then cover its static tail and roar aftermath.
	await get_tree().create_timer(source.get_length() + 3.0).timeout
	_check(not bool(radio.get("_broadcast_active")), "broadcast ends without looping")
	_check(not subtitle.visible, "synchronized radio subtitle clears at the end of the recording")
	var roar_found := false
	for sound in AudioManager._positional_groups.get("horror", []):
		if is_instance_valid(sound) and sound is AudioStreamPlayer3D and sound.stream.resource_path == AudioManager.AUDIO_REGISTRY["monster_roar"]:
			roar_found = true
	_check(roar_found, "distant monster roar follows the radio interference and silence")
	var prior_flag := bool(GameManager.horror_flags.get(EVENT_FLAG, false))
	radio.arm_automatic_broadcast()
	await get_tree().process_frame
	_check(prior_flag and not bool(radio.get("_broadcast_active")), "completed radio event does not arm for replay in the same playthrough")
	_remove_test_chapter(chapter)
	_finish()

func _remove_test_chapter(chapter: Node) -> void:
	get_tree().paused = false
	AudioManager.set_audio_paused(false)
	HorrorDirector.clear_chapter()
	chapter.queue_free()

func _check(condition: bool, detail: String) -> void:
	if condition:
		print("PASS: " + detail)
	else:
		_failures += 1
		push_error("FAIL: " + detail)

func _finish() -> void:
	if _failures == 0:
		print("CRASH_RADIO_INTEGRATION_PASS")
	else:
		push_error("CRASH_RADIO_INTEGRATION_FAIL: %d" % _failures)
	get_tree().quit(_failures)
