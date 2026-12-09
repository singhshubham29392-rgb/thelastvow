extends SceneTree

func _initialize() -> void:
	call_deferred("_inspect")

func _inspect() -> void:
	var total := 0.0
	for index in range(1, 7):
		var path := "res://audio/voice/intro_%d.mp3" % index
		var stream := load(path) as AudioStreamMP3
		if stream == null:
			push_error("Missing/invalid intro recording: " + path)
			continue
		var duration := stream.get_length()
		total += duration
		print("INTRO_AUDIO %s length_seconds=%.3f loop=%s" % [path, duration, str(stream.loop)])
	var song := load("res://audio/music/The-Last-Vow.mp3") as AudioStreamMP3
	if song:
		print("ENDING_THEME res://audio/music/The-Last-Vow.mp3 length_seconds=%.3f loop=%s" % [song.get_length(), str(song.loop)])
	print("VOICE_TOTAL_SECONDS %.3f" % total)
	quit()
