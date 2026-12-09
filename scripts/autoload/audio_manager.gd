extends Node
## Centralized audio playback helpers; positional sounds are created at their world position.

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
const MAX_POSITIONAL_SFX := 6

func _ready() -> void:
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

func play_positional_sfx(key: String, world_position: Vector3, max_distance: float = 24.0, volume_offset_db: float = 0.0) -> void:
	var stream := _get_stream(key)
	if stream == null:
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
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
	scene.add_child(player)
	player.global_position = world_position
	_positional_players.append(player)
	player.finished.connect(func():
		_positional_players.erase(player)
		player.queue_free()
	)
	player.play()

func _get_stream(key: String) -> AudioStream:
	if not AUDIO_REGISTRY.has(key):
		push_warning("AudioManager: unknown audio key '%s'" % key)
		return null
	return load(AUDIO_REGISTRY[key]) as AudioStream
