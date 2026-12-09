extends SceneTree

var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed_paths := [
		"res://scenes/ui/SplashScreen.tscn",
		"res://scenes/ui/MainMenu.tscn",
		"res://scenes/ui/LoadingScreen.tscn",
		"res://scenes/cinematics/IntroCinematic.tscn",
		"res://scenes/chapters/chapter_01/chapter_01.tscn",
		"res://scenes/chapters/chapter_02/chapter_02.tscn",
		"res://scenes/interactables/CastleEntranceGate.tscn",
		"res://scenes/environment/vehicles/Car_Free_01.tscn",
		"res://assets/Hohenzollern_Castle_(blend)/Hohenzollern_Castle.blend",
		"res://assets/Round_table_and_chair/Round_table_and chairs.fbx",
		"res://assets/WhiteWeddingDressGirl.fbx",
		"res://assets/Key.fbx",
	]
	for path in packed_paths:
		var packed := load(path) as PackedScene
		_check(packed != null, "PackedScene loads: " + path)
	for index in range(1, 7):
		var path := "res://audio/voice/intro_%d.mp3" % index
		var stream := load(path) as AudioStreamMP3
		_check(stream != null and stream.get_length() > 0.1, "Voice stream imports: " + path)
	var intro3 := load("res://audio/voice/intro_3.mp3") as AudioStreamMP3
	var intro4 := load(AudioManager.AUDIO_REGISTRY.get("intro_4", "")) as AudioStreamMP3
	_check(intro4 != null and intro3 != null and intro4.get_length() > intro3.get_length(), "New intro_4 recording imports at its distinct duration")
	var logo := load("res://ui/art/the_last_vow_logo.png") as Texture2D
	_check(logo != null, "Original logo loads")
	var timeline_file := FileAccess.open("res://resources/cinematics/intro_timeline.json", FileAccess.READ)
	_check(timeline_file != null, "Data-driven timeline opens")
	if timeline_file:
		var timeline: Variant = JSON.parse_string(timeline_file.get_as_text())
		_check(timeline is Dictionary and timeline.get("cues", []).size() == 6, "Timeline has six story beats")
		if timeline is Dictionary and timeline.get("cues", []).size() > 3:
			var parcel_cue: Dictionary = timeline.cues[3]
			_check(parcel_cue.get("voice", "") == "intro_4", "Parcel narration uses registered intro_4 audio")
			_check(parcel_cue.get("subtitle", "") == "Saat saal baad...\nKhushi ko ek parcel mila.\nEk chaabi...\nAur ek voice recorder.", "Parcel cue has the requested multi-line subtitle")
	print("STARTUP_ASSET_VALIDATION failures=%d" % _failures)
	quit(1 if _failures > 0 else 0)

func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS " + label)
	else:
		_failures += 1
		push_error("FAIL " + label)
