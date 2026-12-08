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
}

var _ambience_player: AudioStreamPlayer
var _ambience_layers: Dictionary = {}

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

func play_positional_sfx(key: String, world_position: Vector3, max_distance: float = 24.0) -> void:
	var stream := _get_stream(key)
	if stream == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.bus = "SFX"
	player.max_distance = max_distance
	player.global_position = world_position
	var scene := get_tree().current_scene
	if scene == null:
		player.queue_free()
		return
	scene.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func _get_stream(key: String) -> AudioStream:
	if not AUDIO_REGISTRY.has(key):
		push_warning("AudioManager: unknown audio key '%s'" % key)
		return null
	return load(AUDIO_REGISTRY[key]) as AudioStream
