extends RefCounted
class_name ForestJumpscareController
## Brief, mobile-friendly presentation layer for rare close encounters.

var _layer: CanvasLayer
var _veil: ColorRect
var _busy := false

func play(tree: SceneTree, world_position: Vector3, audio_key: String = "monster_growl", intensity: float = 0.6) -> void:
	if _busy or tree == null or tree.current_scene == null:
		return
	_busy = true
	if _layer == null or not is_instance_valid(_layer):
		_layer = CanvasLayer.new()
		_layer.name = "TransientHorrorOverlay"
		_layer.layer = 35
		_veil = ColorRect.new()
		_veil.name = "FearFlash"
		_veil.color = Color(0.08, 0.0, 0.012, 0.0)
		_veil.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_veil.position = Vector2(-190.0, -135.0)
		_veil.size = Vector2(380.0, 270.0)
		_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(_veil)
		tree.current_scene.add_child(_layer)
	if not audio_key.is_empty():
		var settings := SettingsManager.get_all_settings()
		var volume := clampf(float(settings.get("jumpscare_volume", 0.75)), 0.0, 1.0)
		if volume > 0.001: AudioManager.play_positional_sfx(audio_key, world_position, 36.0, linear_to_db(volume))
	if bool(SettingsManager.get_all_settings().get("reduced_flashing", false)):
		_busy = false
		return
	var tween := _veil.create_tween()
	var alpha := lerpf(0.18, 0.46, clampf(intensity, 0.0, 1.0))
	tween.tween_property(_veil, "color:a", alpha, 0.11)
	tween.tween_property(_veil, "color:a", 0.0, 0.42)
	tween.tween_callback(func(): _busy = false)

func clear() -> void:
	_busy = false
	if is_instance_valid(_layer):
		_layer.queue_free()
	_layer = null
	_veil = null
