extends Node

const EXPECTED_SUBTITLE := "Saat saal baad...\nKhushi ko ek parcel mila.\nEk chaabi...\nAur ek voice recorder."

func _ready() -> void:
	var intro := (load("res://scenes/cinematics/IntroCinematic.tscn") as PackedScene).instantiate()
	intro.set("_index", 3)
	add_child(intro)
	await get_tree().create_timer(3.0).timeout
	var voice := intro.get_node("Voice") as AudioStreamPlayer
	var subtitle := intro.get_node("UI/Subtitle") as Label
	assert(voice.playing, "The intro_4 cue should start its imported voice recording")
	assert(voice.stream is AudioStreamMP3 and absf(voice.stream.get_length() - 8.046) < 0.02, "The new intro_4 MP3 should be the 8.046-second imported recording")
	assert(subtitle.text == EXPECTED_SUBTITLE, "The intro_4 cue should show the user's exact parcel subtitle while narration plays")
	if DisplayServer.get_name() != "headless":
		var image := get_viewport().get_texture().get_image()
		var error := image.save_png("res://tests/intro_4_audio_subtitle.png")
		assert(error == OK, "The intro_4 subtitle frame should save")
	print("INTRO_4_RUNTIME_PASS: new MP3 playback started, exact multi-line subtitle visible, duration=%.3f" % voice.stream.get_length())
	voice.stop()
	get_tree().quit()
