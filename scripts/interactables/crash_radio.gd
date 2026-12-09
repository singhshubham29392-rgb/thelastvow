extends Area3D
class_name CrashRadio
## Optional radio interaction and one-shot Chapter 1 crash-site warning.

const EVENT_ID := "crash_radio_quarantine_warning"
const RADIO_SUBTITLE := "RADIO: Quarantine breach. Do not enter Blackwood."
const AUTOMATIC_DELAY := 4.0
const APPROACH_DISTANCE := 5.0
const STATIC_LEAD_SECONDS := 0.95
const END_STATIC_SECONDS := 1.05
const AFTER_STATIC_SILENCE := 1.35

var _player: Node3D
var _armed := false
var _armed_elapsed := 0.0
var _broadcast_started := false
var _broadcast_active := false

func configure(player: Node3D) -> void:
	_player = player

func _ready() -> void:
	add_to_group("interactable")

func arm_automatic_broadcast() -> void:
	if GameManager.horror_flags.has(EVENT_ID) or _broadcast_started:
		return
	_armed = true
	_armed_elapsed = 0.0

func _process(delta: float) -> void:
	if not _armed or _broadcast_started or not is_instance_valid(_player) or get_tree().paused:
		return
	_armed_elapsed += delta
	if _armed_elapsed >= AUTOMATIC_DELAY or global_position.distance_to(_player.global_position) <= APPROACH_DISTANCE:
		_start_automatic_broadcast()

func get_interaction_prompt() -> String:
	return "Radio — Signal Lost"

func interact(actor: Node) -> void:
	if _broadcast_active:
		return
	if not GameManager.horror_flags.has(EVENT_ID):
		_start_automatic_broadcast()
		return
	if actor.has_method("show_subtitle"):
		actor.call("show_subtitle", "Radio — Signal Lost", 2.5)
	_play_static("crash_radio_static_interaction", -13.0, 18.0)

func _start_automatic_broadcast() -> void:
	if _broadcast_started or GameManager.horror_flags.has(EVENT_ID):
		return
	_broadcast_started = true
	_armed = false
	# Save before playback so a checkpoint or scene reload cannot replay this beat.
	GameManager.horror_flags[EVENT_ID] = true
	SaveManager.save_game()
	var broadcast := AudioManager.get_audio_stream("emergency_audio") as AudioStreamMP3
	if broadcast == null:
		# Public builds intentionally exclude the unverified development recording.
		# The quarantine warning still plays through static and subtitles.
		push_warning("CrashRadio: original emergency recording unavailable; using the static-only warning fallback")
		_start_static_only_broadcast()
		return
	var duration := broadcast.get_length()
	HorrorDirector.begin_story_broadcast(duration + STATIC_LEAD_SECONDS + END_STATIC_SECONDS + AFTER_STATIC_SILENCE)
	_flicker_existing_headlights()
	_play_static("crash_radio_static_lead", -10.0, 26.0)
	await get_tree().create_timer(STATIC_LEAD_SECONDS, false).timeout
	AudioManager.stop_positional_group("crash_radio_static_lead")
	if not is_inside_tree():
		return
	var voice := _make_player(broadcast, "Radio", "crash_radio_broadcast", -3.0, 32.0, 2.25)
	if voice == null:
		HorrorDirector.finish_story_broadcast()
		return
	_broadcast_active = true
	if is_instance_valid(_player) and _player.has_method("show_subtitle"):
		_player.call("show_subtitle", RADIO_SUBTITLE, duration)
	voice.play()
	await get_tree().create_timer(duration, false).timeout
	if not is_inside_tree():
		return
	if is_instance_valid(_player) and _player.has_method("clear_subtitle"):
		_player.call("clear_subtitle", RADIO_SUBTITLE)
	_broadcast_active = false
	_play_static("crash_radio_static_end", -11.0, 24.0)
	await get_tree().create_timer(END_STATIC_SECONDS, false).timeout
	AudioManager.stop_positional_group("crash_radio_static_end")
	if not is_inside_tree():
		return
	HorrorDirector.finish_story_broadcast()
	await get_tree().create_timer(AFTER_STATIC_SILENCE, false).timeout
	if not is_inside_tree():
		return
	HorrorDirector.play_radio_aftermath(global_position)

func _start_static_only_broadcast() -> void:
	## Distribution-safe version of the crash-radio beat: no unverified voice
	## recording is required, but the broadcast still blocks the stalker, warns
	## the player, and hands off to the radio aftermath.
	var duration := 7.5
	HorrorDirector.begin_story_broadcast(duration + STATIC_LEAD_SECONDS + END_STATIC_SECONDS + AFTER_STATIC_SILENCE)
	_flicker_existing_headlights()
	_play_static("crash_radio_static_lead", -10.0, 26.0)
	await get_tree().create_timer(STATIC_LEAD_SECONDS, false).timeout
	AudioManager.stop_positional_group("crash_radio_static_lead")
	if not is_inside_tree():
		return
	_broadcast_active = true
	_play_static("crash_radio_broadcast_fallback", -12.0, 24.0)
	if is_instance_valid(_player) and _player.has_method("show_subtitle"):
		_player.call("show_subtitle", RADIO_SUBTITLE, duration)
	await get_tree().create_timer(duration, false).timeout
	if not is_inside_tree():
		return
	AudioManager.stop_positional_group("crash_radio_broadcast_fallback")
	if is_instance_valid(_player) and _player.has_method("clear_subtitle"):
		_player.call("clear_subtitle", RADIO_SUBTITLE)
	_broadcast_active = false
	_play_static("crash_radio_static_end", -11.0, 24.0)
	await get_tree().create_timer(END_STATIC_SECONDS, false).timeout
	AudioManager.stop_positional_group("crash_radio_static_end")
	if not is_inside_tree():
		return
	HorrorDirector.finish_story_broadcast()
	await get_tree().create_timer(AFTER_STATIC_SILENCE, false).timeout
	if not is_inside_tree():
		return
	HorrorDirector.play_radio_aftermath(global_position)

func _play_static(group_id: String, volume_db: float, distance: float) -> void:
	var stream := AudioManager.get_audio_stream("radio_static")
	if stream == null:
		return
	var player := _make_player(stream, "SFX", group_id, volume_db, distance, 2.4)
	if player != null:
		player.play()

func _make_player(stream: AudioStream, bus_name: String, group_id: String, volume_db: float, distance: float, unit_size: float) -> AudioStreamPlayer3D:
	var sound := AudioStreamPlayer3D.new()
	sound.name = "RadioPlayback_%s" % group_id
	sound.stream = stream
	sound.bus = bus_name
	sound.max_distance = distance
	sound.unit_size = unit_size
	sound.volume_db = volume_db
	sound.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	sound.panning_strength = 1.0
	add_child(sound)
	if not AudioManager.track_positional_player(sound, group_id):
		sound.queue_free()
		return null
	return sound

func _flicker_existing_headlights() -> void:
	# The current car scene imports one baked vehicle mesh, not separate headlamp
	# lights. This remains an opportunistic hook for a future car with real lamps.
	var lights: Array[Light3D] = []
	_collect_headlights(get_parent(), lights)
	for light in lights:
		var original_energy := light.light_energy
		var tween := light.create_tween()
		tween.tween_property(light, "light_energy", original_energy * 0.22, 0.09)
		tween.tween_property(light, "light_energy", original_energy, 0.12)
		tween.tween_property(light, "light_energy", original_energy * 0.38, 0.07)
		tween.tween_property(light, "light_energy", original_energy, 0.18)

func _collect_headlights(node: Node, result: Array[Light3D]) -> void:
	if node is Light3D and str(node.name).to_lower().contains("head"):
		result.append(node as Light3D)
	for child in node.get_children():
		_collect_headlights(child, result)
