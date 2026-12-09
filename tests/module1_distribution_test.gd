extends Node
## Module 1 distribution/content guard: exclude the unverified radio voice
## from test exports, keep its source/rights warning documented, and keep the
## Chapter 1 ending song out of gameplay.

var _failures := 0

func _ready() -> void:
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	_check(not cfg.is_empty(), "export preset is readable")
	var presets := ConfigFile.new()
	_check(presets.load("res://export_presets.cfg") == OK, "export configuration parses")
	_check(presets.get_value("preset.0", "exclude_filter", "") == "audio/emergency_audio.mp3" and presets.get_value("preset.1", "exclude_filter", "") == "audio/emergency_audio.mp3", "both build presets exclude the unverified voice")
	var emergency_path := "res://audio/emergency_audio.mp3"
	var android_files: PackedStringArray = presets.get_value("preset.0", "export_files", PackedStringArray())
	var windows_files: PackedStringArray = presets.get_value("preset.1", "export_files", PackedStringArray())
	_check(not android_files.has(emergency_path) and not windows_files.has(emergency_path), "unverified voice is not explicitly selected for either distributable")
	var stream := AudioManager.get_audio_stream("emergency_audio")
	_check(stream != null, "development project still resolves the requested radio recording")

	var gameplay_scripts := [
		"res://scripts/horror/horror_director.gd",
		"res://scripts/interactables/crash_radio.gd",
		"res://scripts/enemies/forest_stalker.gd",
		"res://scripts/chapters/chapter_01/chapter_01_level.gd",
		"res://scripts/player/player_controller.gd",
	]
	var song_leak := false
	for path in gameplay_scripts:
		var source := FileAccess.get_file_as_string(path)
		if source.contains("ending_theme") or source.contains("The-Last-Vow"):
			song_leak = true
	_check(not song_leak, "Chapter 1 gameplay never references the ending song")
	_check(FileAccess.file_exists("res://scenes/chapters/chapter_02/chapter_02.tscn"), "Chapter 2 destination scene exists")

	# Content budget, printed for the final report rather than hard-coded.
	var ids := {}
	var kinds := {}
	var strong := 0
	for pool in HorrorDirector.CUE_POOLS.values():
		for cue in pool:
			ids[str(cue.id)] = true
			var kind := str(cue.get("kind", "sound"))
			kinds[kind] = int(kinds.get(kind, 0)) + 1
			if bool(cue.get("strong", false)):
				strong += 1
	var director_source := FileAccess.get_file_as_string("res://scripts/horror/horror_director.gd")
	var scripted_route_beats := 0
	for route_id in ["road_02", "road_04", "road_07", "road_10", "road_12"]:
		if director_source.contains('"%s"' % route_id):
			scripted_route_beats += 1
	var key_visual_beat := 1 if director_source.contains("castle_gate_figure") else 0
	var visual_cues := int(kinds.get("apparition", 0)) + int(kinds.get("crossing", 0)) + int(kinds.get("lightning", 0)) + int(kinds.get("jumpscare", 0))
	var visual_total := visual_cues + scripted_route_beats + key_visual_beat
	print("MODULE1_CUE_BUDGET: unique=%d kinds=%s strong=%d visual_cues=%d scripted_visual=%d key_visual=%d visual_total=%d" % [ids.size(), JSON.stringify(kinds), strong, visual_cues, scripted_route_beats, key_visual_beat, visual_total])
	_check(ids.size() >= 38, "horror cue pool meets the authored-event floor (%d)" % ids.size())
	_check(visual_total >= 18 and visual_total <= 24, "visual scare budget lands in the 18-24 authored-beat band (%d)" % visual_total)
	_check(int(kinds.get("sound", 0)) >= 10, "at least 10 audio/environment scare cues are authored")

	if _failures == 0:
		print("MODULE1_DISTRIBUTION_PASS: export boundary, radio fallback contract, Chapter 2 destination and content budget")
	else:
		push_error("MODULE1_DISTRIBUTION_FAIL: %d checks failed" % _failures)
	get_tree().quit(_failures)

func _check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: " + description)
	else:
		_failures += 1
		push_error("FAIL: " + description)
