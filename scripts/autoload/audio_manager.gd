extends Node
## Centralized audio playback helpers; positional sounds are created at their world position.

signal positional_sfx_rejected(key: String, group_id: String, reason: String)
const AUDIO_REGISTRY := {
	"night_ambience": "res://audio/tanweraman-night-ambience-with-cricket-sound-271304.mp3",
	"wind": "res://audio/soundreality-wind-blowing-457954.mp3",
	"leaves": "res://audio/soul_serenity_sounds-leaves-rustling-236742.mp3",
	"crickets": "res://audio/schorsch1964-night-atmosphere-with-crickets-374652.mp3",
	"thunderstorm": "res://audio/freesound_community-thunderstorm-14708.mp3",
	"owl": "res://audio/freesound_community-owl-hooting-48028.mp3",
	"forest_footsteps": "res://audio/freesound_community-footsteps-forest-26170.mp3",
	"wolf_howl": "res://audio/dragon-studio-wolf-howl-359873.mp3",
	"monster_growl": "res://audio/dragon-studio-monster-growl-376892.mp3",
	"heavy_rain": "res://audio/dragon-studio-heavy-rain-outside-the-window-515266.mp3",
	"heartbeat": "res://audio/dragon-studio-heartbeat-sound-372448.mp3",
	"suspense": "res://audio/absolutesound-suspense-tension-514626.mp3",
	"radio_static": "res://audio/freesound_community-fm-radio-static-82334.mp3",
	"emergency_audio": "res://audio/emergency_audio.mp3",
	"monster_footsteps": "res://audio/audiopapkin-monster-footsteps-on-gravel-295850.mp3",
	"monster_roar": "res://audio/dffdv-monster-warrior-roar-195877.mp3",
	"branch_break": "res://audio/dragon-studio-breaking-wood-356120.mp3",
	"car_horn": "res://audio/dragon-studio-car-honk-386166.mp3",
	"monster_breathing": "res://audio/freesound_community-044538_female-heavy-breathing-62329.mp3",
	"breath_stinger": "res://audio/freesound_community-breath-stinger1-96164.mp3",
	"demon_laugh": "res://audio/freesound_community-demon-laugh-71145.mp3",
	"jumpscare_stinger": [
		"res://audio/freesound_community-jumpscare_sound-95043.mp3",
		"res://audio/freesound_community-jumpscare-101350.mp3",
	],
	"whispers_screams": "res://audio/freesound_community-whispers-and-screams-87177.mp3",
	"distant_crying": "res://audio/universfield-female-crying-02-291097.mp3",
	"female_scream": "res://audio/universfield-scared-woman-scream-191977.mp3",
	"castle_gate_open": "res://audio/soundreality-large-metal-gate-door-knocking-544742.mp3",
	"intro_1": "res://audio/voice/intro_1.mp3",
	"intro_2": "res://audio/voice/intro_2.mp3",
	"intro_3": "res://audio/voice/intro_3.mp3",
	"intro_4": "res://audio/voice/intro_4.mp3",
	"intro_5": "res://audio/voice/intro_5.mp3",
	"intro_6": "res://audio/voice/intro_6.mp3",
	"ending_theme": "res://audio/music/The-Last-Vow.mp3",
}

var _ambience_player: AudioStreamPlayer
var _ambience_layers: Dictionary = {}
var _looping_sfx: Dictionary = {}
var _music_player: AudioStreamPlayer
var _paused_by_game := false
var _positional_players: Array[AudioStreamPlayer3D] = []
var _positional_groups: Dictionary = {}
var _positional_loops: Dictionary = {}
var _last_variant_index: Dictionary = {}
var _variant_rng := RandomNumberGenerator.new()
var _horror_duck_tween: Tween
var _horror_duck_effect: AudioEffectAmplify
var _last_horror_stinger_msec := -10000
const MAX_POSITIONAL_SFX := 6
const MAX_POSITIONAL_LOOPS := 4

func _ready() -> void:
	_variant_rng.randomize()
	# Keep the project's authored buses available even on headless/audio-device fallback setups.
	if AudioServer.get_bus_index("SFX") < 0:
		var bus_layout := load("res://resources/default_bus_layout.tres") as AudioBusLayout
		if bus_layout != null:
			AudioServer.set_bus_layout(bus_layout)
	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbiencePlayer"
	_ambience_player.bus = "Ambience"
	add_child(_ambience_player)
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = "Music"
	add_child(_music_player)
	var ambience_bus := AudioServer.get_bus_index("Ambience")
	if ambience_bus >= 0:
		_horror_duck_effect = AudioEffectAmplify.new()
		_horror_duck_effect.volume_db = 0.0
		AudioServer.add_bus_effect(ambience_bus, _horror_duck_effect)
	_ensure_radio_bus()

func _ensure_radio_bus() -> void:
	var bus_index := AudioServer.get_bus_index("Radio")
	if bus_index < 0:
		AudioServer.add_bus()
		bus_index = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(bus_index, "Radio")
	AudioServer.set_bus_send(bus_index, "SFX")
	if AudioServer.get_bus_effect_count(bus_index) == 0:
		var high_pass := AudioEffectHighPassFilter.new()
		high_pass.cutoff_hz = 280.0
		high_pass.resonance = 0.65
		AudioServer.add_bus_effect(bus_index, high_pass)
		var low_pass := AudioEffectLowPassFilter.new()
		low_pass.cutoff_hz = 4100.0
		low_pass.resonance = 0.7
		AudioServer.add_bus_effect(bus_index, low_pass)

func set_audio_paused(paused: bool) -> void:
	_paused_by_game = paused
	if is_instance_valid(_ambience_player):
		_ambience_player.stream_paused = paused
	if is_instance_valid(_music_player):
		_music_player.stream_paused = paused
	for layer in _ambience_layers.values():
		if is_instance_valid(layer):
			(layer as AudioStreamPlayer).stream_paused = paused
	for player in _looping_sfx.values():
		if is_instance_valid(player):
			(player as AudioStreamPlayer).stream_paused = paused
	for player in _positional_players:
		if is_instance_valid(player):
			player.stream_paused = paused
	for player in _positional_loops.values():
		if is_instance_valid(player):
			(player as AudioStreamPlayer3D).stream_paused = paused

func play_music(key: String, loop: bool = false, fade_seconds: float = 1.0) -> void:
	var stream := _get_stream(key)
	if stream == null: return
	if stream is AudioStreamMP3:
		var configured := stream.duplicate() as AudioStreamMP3
		configured.loop = loop
		stream = configured
	_music_player.stream = stream
	_music_player.volume_db = -40.0
	_music_player.play()
	create_tween().tween_property(_music_player, "volume_db", 0.0, maxf(fade_seconds, 0.0))

func stop_music(fade_seconds: float = 1.0) -> void:
	if not _music_player.playing: return
	var tween := create_tween()
	tween.tween_property(_music_player, "volume_db", -40.0, maxf(fade_seconds, 0.0))
	tween.tween_callback(_music_player.stop)

func play_ambience(key: String, fade_seconds: float = 1.0) -> void:
	var stream := _get_stream(key)
	if stream == null:
		return
	if stream is AudioStreamMP3:
		stream.loop = true
	var tween := create_tween()
	tween.tween_property(_ambience_player, "volume_db", -40.0, maxf(fade_seconds, 0.0))
	tween.tween_callback(func() -> void:
		_ambience_player.stream = stream
		_ambience_player.volume_db = -40.0
		_ambience_player.play()
		create_tween().tween_property(_ambience_player, "volume_db", 0.0, maxf(fade_seconds, 0.0))
	)

func stop_ambience(fade_seconds: float = 1.0) -> void:
	if not _ambience_player.playing:
		return
	var tween := create_tween()
	tween.tween_property(_ambience_player, "volume_db", -40.0, maxf(fade_seconds, 0.0))
	tween.tween_callback(_ambience_player.stop)

func set_ambience_volume(volume_db: float, fade_seconds: float = 0.5) -> void:
	if not is_instance_valid(_ambience_player) or not _ambience_player.playing:
		return
	var tween := create_tween()
	tween.tween_property(_ambience_player, "volume_db", clampf(volume_db, -50.0, 0.0), maxf(fade_seconds, 0.0))

func play_ambience_layer(key: String, bus: String = "Ambience", volume_db: float = -14.0, fade_seconds: float = 1.0) -> void:
	var stream := _get_stream(key)
	if stream == null:
		return
	if _ambience_layers.has(key):
		var existing := _ambience_layers[key] as AudioStreamPlayer
		if existing.playing:
			return
		_ambience_layers.erase(key)
	var layer := AudioStreamPlayer.new()
	layer.name = "AmbienceLayer_%s" % key
	layer.bus = bus
	layer.volume_db = -40.0
	if stream is AudioStreamMP3:
		var looping_copy := stream.duplicate() as AudioStreamMP3
		looping_copy.loop = true
		layer.stream = looping_copy
	else:
		layer.stream = stream
	add_child(layer)
	_ambience_layers[key] = layer
	layer.play()
	create_tween().tween_property(layer, "volume_db", volume_db, maxf(fade_seconds, 0.0))

func set_ambience_layer_volume(key: String, volume_db: float) -> void:
	if not _ambience_layers.has(key):
		return
	(_ambience_layers[key] as AudioStreamPlayer).volume_db = volume_db

func set_ambience_layer_paused(key: String, paused: bool) -> void:
	if _ambience_layers.has(key):
		(_ambience_layers[key] as AudioStreamPlayer).stream_paused = paused

func set_looping_sfx(key: String, playing: bool, volume_db: float = -10.0, pitch_scale: float = 1.0) -> void:
	var player := _looping_sfx.get(key) as AudioStreamPlayer
	if not playing:
		if player != null:
			player.stop()
		return
	if player != null and player.playing:
		player.volume_db = volume_db
		player.pitch_scale = pitch_scale
		return
	var stream := _get_stream(key)
	if stream == null:
		return
	if player == null:
		player = AudioStreamPlayer.new()
		player.name = "LoopingSfx_%s" % key
		player.bus = "SFX"
		add_child(player)
		_looping_sfx[key] = player
	if stream is AudioStreamMP3:
		var looping_copy := stream.duplicate() as AudioStreamMP3
		looping_copy.loop = true
		player.stream = looping_copy
	else:
		player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch_scale
	player.play()

func stop_ambience_layer(key: String, fade_seconds: float = 1.0) -> void:
	if not _ambience_layers.has(key):
		return
	var layer := _ambience_layers[key] as AudioStreamPlayer
	_ambience_layers.erase(key)
	var tween := create_tween()
	tween.tween_property(layer, "volume_db", -40.0, maxf(fade_seconds, 0.0))
	tween.tween_callback(layer.queue_free)

func play_sfx(key: String, bus: String = "SFX") -> void:
	var stream := _get_stream(key)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func get_audio_stream(key: String) -> AudioStream:
	return _get_stream(key)

func track_positional_player(player: AudioStreamPlayer3D, group_id: String = "gameplay") -> bool:
	if not is_instance_valid(player):
		return false
	_prune_positional_players()
	if group_id == "horror" and _group_player_count(group_id) >= 3:
		return false
	if _positional_players.size() >= MAX_POSITIONAL_SFX:
		var oldest: AudioStreamPlayer3D = _positional_players.pop_front()
		if is_instance_valid(oldest):
			oldest.stop()
			oldest.queue_free()
	_positional_players.append(player)
	if not _positional_groups.has(group_id):
		_positional_groups[group_id] = []
	(_positional_groups[group_id] as Array).append(player)
	player.stream_paused = _paused_by_game
	player.finished.connect(func() -> void:
		_positional_players.erase(player)
		if _positional_groups.has(group_id):
			(_positional_groups[group_id] as Array).erase(player)
		if is_instance_valid(player):
			player.queue_free()
	)
	return true

func play_positional_sfx(key: String, world_position: Vector3, max_distance: float = 24.0, volume_offset_db: float = 0.0, group_id: String = "gameplay") -> bool:
	var stream := _get_stream(key)
	if stream == null:
		positional_sfx_rejected.emit(key, group_id, "stream_missing")
		return false
	_prune_positional_players()
	if group_id == "horror":
		_prune_inaudible_group_players(group_id)
	if group_id == "horror" and _group_player_count(group_id) >= 3:
		positional_sfx_rejected.emit(key, group_id, "horror_voice_limit")
		return false
	var scene := get_tree().current_scene
	if scene == null:
		positional_sfx_rejected.emit(key, group_id, "no_current_scene")
		return false
	for i in range(_positional_players.size() - 1, -1, -1):
		if not is_instance_valid(_positional_players[i]) or not _positional_players[i].playing:
			_positional_players.remove_at(i)
	if _positional_players.size() >= MAX_POSITIONAL_SFX:
		var oldest: AudioStreamPlayer3D = _positional_players.pop_front()
		if is_instance_valid(oldest):
			oldest.stop()
			oldest.queue_free()
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = "SFX"
	player.max_distance = max_distance
	player.unit_size = 2.5
	player.volume_db = clampf(volume_offset_db, -30.0, 0.0)
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	scene.add_child(player)
	player.global_position = world_position
	_positional_players.append(player)
	if not _positional_groups.has(group_id):
		_positional_groups[group_id] = []
	(_positional_groups[group_id] as Array).append(player)
	player.finished.connect(func():
		_positional_players.erase(player)
		if _positional_groups.has(group_id):
			(_positional_groups[group_id] as Array).erase(player)
		player.queue_free()
	)
	player.play()
	if not player.playing:
		positional_sfx_rejected.emit(key, group_id, "playback_did_not_start")
		return false
	return true

func _prune_inaudible_group_players(group_id: String) -> void:
	# Sounds left far behind continue playing silently and used to occupy the
	# horror concurrency limit until their entire recording ended. Retire only
	# players that are beyond their configured audible distance.
	var camera := get_viewport().get_camera_3d()
	if camera == null or not _positional_groups.has(group_id):
		return
	var group_players: Array = _positional_groups[group_id]
	for index in range(group_players.size() - 1, -1, -1):
		var player := group_players[index] as AudioStreamPlayer3D
		if not is_instance_valid(player) or not player.playing:
			group_players.remove_at(index)
			continue
		if camera.global_position.distance_to(player.global_position) > player.max_distance + 2.0:
			player.stop()
			_positional_players.erase(player)
			group_players.remove_at(index)
			player.queue_free()

func set_positional_loop(owner: Node3D, key: String, playing: bool, volume_db: float = -22.0, pitch_scale: float = 1.0, max_distance: float = 24.0) -> void:
	if not is_instance_valid(owner):
		return
	_prune_positional_loops()
	var loop_id := "%s:%s" % [owner.get_instance_id(), key]
	var player := _positional_loops.get(loop_id) as AudioStreamPlayer3D
	if not playing:
		if is_instance_valid(player):
			player.stop()
			player.queue_free()
		_positional_loops.erase(loop_id)
		return
	if player != null and is_instance_valid(player) and str(player.get_meta("audio_key", "")) == key:
		player.volume_db = clampf(volume_db, -45.0, -4.0)
		player.pitch_scale = clampf(pitch_scale, 0.75, 1.3)
		player.max_distance = max_distance
		return
	if _positional_loops.size() >= MAX_POSITIONAL_LOOPS:
		return
	var stream := _get_stream(key)
	if stream == null:
		return
	if player != null and is_instance_valid(player):
		player.queue_free()
	player = AudioStreamPlayer3D.new()
	player.name = "ManagedPositionalLoop_%s" % key
	player.set_meta("audio_key", key)
	player.stream = _looping_copy(stream)
	player.bus = "SFX"
	player.max_distance = max_distance
	player.unit_size = 2.5
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	player.volume_db = clampf(volume_db, -45.0, -4.0)
	player.pitch_scale = clampf(pitch_scale, 0.75, 1.3)
	owner.add_child(player)
	_positional_loops[loop_id] = player
	player.stream_paused = _paused_by_game
	player.play()

func stop_positional_group(group_id: String) -> void:
	var players: Array = _positional_groups.get(group_id, [])
	for player_variant in players:
		var player := player_variant as AudioStreamPlayer3D
		if is_instance_valid(player):
			player.stop()
			player.queue_free()
			_positional_players.erase(player)
	_positional_groups.erase(group_id)

func stop_positional_loops() -> void:
	for loop_id in _positional_loops.keys():
		var player := _positional_loops[loop_id] as AudioStreamPlayer3D
		if is_instance_valid(player):
			player.stop()
			player.queue_free()
	_positional_loops.clear()

func play_horror_stinger(key: String, world_position: Vector3, max_distance: float = 32.0, volume_offset_db: float = -12.0) -> void:
	var now_msec := Time.get_ticks_msec()
	if now_msec - _last_horror_stinger_msec < 1500:
		return
	var settings: Dictionary = SettingsManager.get_all_settings() if is_instance_valid(SettingsManager) else {}
	var volume := clampf(float(settings.get("jumpscare_volume", 0.75)), 0.0, 1.0)
	if volume <= 0.001:
		return
	var adjusted_db := volume_offset_db + linear_to_db(volume)
	play_positional_sfx(key, world_position, max_distance, clampf(adjusted_db, -30.0, -4.0), "horror")
	_last_horror_stinger_msec = now_msec
	duck_ambience_for_horror(2.2, -6.0)

func duck_ambience_for_horror(duration: float = 2.0, amount_db: float = -5.0) -> void:
	if _horror_duck_effect == null:
		return
	if _horror_duck_tween != null and _horror_duck_tween.is_running():
		_horror_duck_tween.kill()
	_horror_duck_tween = create_tween()
	var ducked_db := clampf(amount_db, -12.0, -2.0)
	_horror_duck_tween.tween_property(_horror_duck_effect, "volume_db", ducked_db, 0.18)
	_horror_duck_tween.tween_interval(maxf(duration, 0.2))
	_horror_duck_tween.tween_property(_horror_duck_effect, "volume_db", 0.0, 0.85)

func restore_horror_ambience(fade_seconds: float = 2.5) -> void:
	if _horror_duck_effect == null:
		return
	if _horror_duck_tween != null and _horror_duck_tween.is_running():
		_horror_duck_tween.kill()
	_horror_duck_tween = create_tween()
	_horror_duck_tween.tween_property(_horror_duck_effect, "volume_db", 0.0, maxf(fade_seconds, 0.0))

func _group_player_count(group_id: String) -> int:
	var players: Array = _positional_groups.get(group_id, [])
	var count := 0
	for player_variant in players:
		var player := player_variant as AudioStreamPlayer3D
		if is_instance_valid(player) and player.playing:
			count += 1
	return count

func _prune_positional_players() -> void:
	for i in range(_positional_players.size() - 1, -1, -1):
		if not is_instance_valid(_positional_players[i]) or not _positional_players[i].playing:
			var finished_player: AudioStreamPlayer3D = _positional_players[i]
			_positional_players.remove_at(i)
			for group_id in _positional_groups.keys():
				(_positional_groups[group_id] as Array).erase(finished_player)

func _get_stream(key: String) -> AudioStream:
	if not AUDIO_REGISTRY.has(key):
		push_warning("AudioManager: unknown audio key '%s'" % key)
		return null
	var registered: Variant = AUDIO_REGISTRY[key]
	var path: String
	if registered is Array:
		var variants: Array = registered
		if variants.is_empty(): return null
		var index := _variant_rng.randi_range(0, variants.size() - 1)
		if variants.size() > 1 and index == int(_last_variant_index.get(key, -1)):
			index = (index + _variant_rng.randi_range(1, variants.size() - 1)) % variants.size()
		_last_variant_index[key] = index
		path = str(variants[index])
	else:
		path = str(registered)
	return load(path) as AudioStream

func _looping_copy(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamMP3:
		var copy := stream.duplicate() as AudioStreamMP3
		copy.loop = true
		return copy
	return stream

func _prune_positional_loops() -> void:
	for owner_id in _positional_loops.keys():
		var player := _positional_loops[owner_id] as AudioStreamPlayer3D
		if not is_instance_valid(player):
			_positional_loops.erase(owner_id)
