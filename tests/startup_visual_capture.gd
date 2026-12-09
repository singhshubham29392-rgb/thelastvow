extends Node

func _ready() -> void:
	var splash: Control = (load("res://scenes/ui/SplashScreen.tscn") as PackedScene).instantiate() as Control
	add_child(splash)
	await get_tree().create_timer(1.2).timeout
	_capture("startup_splash.png")
	splash.queue_free()
	await get_tree().process_frame
	var menu: Control = (load("res://scenes/ui/MainMenu.tscn") as PackedScene).instantiate() as Control
	add_child(menu)
	await get_tree().create_timer(2.0).timeout
	_capture("startup_main_menu.png")
	var menu_world := menu.find_child("MenuWorld", true, false) as SubViewport
	if menu_world:
		var world_image := menu_world.get_texture().get_image()
		world_image.save_png("res://tests/startup_menu_background.png")
		print("SCREENSHOT res://tests/startup_menu_background.png %dx%d" % [world_image.get_width(), world_image.get_height()])
	menu.call("_show_settings")
	await get_tree().process_frame
	_capture("startup_settings.png")
	menu.call("_show_chapters")
	await get_tree().process_frame
	_capture("startup_chapter_select.png")
	menu.call("_show_credits")
	await get_tree().process_frame
	_capture("startup_credits.png")
	print("STARTUP_SCREENSHOTS_CAPTURED")
	get_tree().quit()

func _capture(filename: String) -> void:
	var image := get_viewport().get_texture().get_image()
	var path := "res://tests/" + filename
	var error := image.save_png(path)
	if error != OK:
		push_error("Screenshot save failed %s: %s" % [path, error_string(error)])
	else:
		print("SCREENSHOT %s %dx%d" % [path, image.get_width(), image.get_height()])
