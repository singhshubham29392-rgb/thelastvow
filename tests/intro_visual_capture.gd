extends Node

var _intro: Node3D

func _ready() -> void:
	_intro = (load("res://scenes/cinematics/IntroCinematic.tscn") as PackedScene).instantiate() as Node3D
	_intro.set("_busy", true)
	add_child(_intro)
	await get_tree().create_timer(1.5).timeout
	var stages := [
		["castle_establishing", "intro_castle_establishing.png", "17 November 1998 · Blackwood Castle"],
		["wedding", "intro_wedding.png", "17 November 1998. Blackwood Castle. Hariom aur Khushi ki shaadi ka din."],
		["blackout", "intro_blackout.png", "Achanak saari lights band ho gayin. Andhere mein ek cheekh sunai di."],
		["empty_hall", "intro_disappearance.png", "Jab roshni lauti, Hariom gayab tha."],
		["parcel", "intro_parcel.png", "Saat saal baad...\nKhushi ko ek parcel mila.\nEk chaabi...\nAur ek voice recorder."],
		["recorder", "intro_recorded_warning.png", "Khushi, main zinda hoon. Blackwood wapas aao."],
		["drive", "intro_forest_drive.png", "Khushi returns to Blackwood."],
		["crash", "intro_accident.png", "Raaste mein, achanak kuch car ke saamne aa gaya..."],
	]
	for stage_data in stages:
		_intro.call("_show_stage", stage_data[0])
		_intro.get_node("UI/Subtitle").text = stage_data[2]
		await get_tree().create_timer(3.5).timeout
		_capture(stage_data[1])
	_intro.get_node("UI/Subtitle").text = "WRITTEN, PRODUCED & DIRECTED BY\nSHUBHAM SINGH"
	await get_tree().create_timer(1.0).timeout
	_capture("intro_title_reveal.png")
	_intro.get_node("UI/Subtitle").text = "CHAPTER I — THE FORGOTTEN ROAD"
	await get_tree().create_timer(1.0).timeout
	_capture("intro_chapter_title.png")
	print("INTRO_SCREENSHOTS_CAPTURED")
	get_tree().quit()

func _capture(filename: String) -> void:
	var image := get_viewport().get_texture().get_image()
	var path := "res://tests/" + filename
	var error := image.save_png(path)
	if error != OK:
		push_error("Screenshot save failed %s: %s" % [path, error_string(error)])
	else:
		print("SCREENSHOT %s %dx%d" % [path, image.get_width(), image.get_height()])
