extends CanvasLayer
## Scene changes with a fade to black. Maps, battles and menus all go through here.

signal scene_changed(path: String)

var _fade: ColorRect
var _busy := false


## True while fading to another scene; the world ignores input meanwhile.
func is_busy() -> bool:
	return _busy


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.modulate.a = 0.0
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)


func go_to(path: String, duration := 0.25) -> void:
	# A change requested mid-fade waits for the current one to finish.
	while _busy:
		await get_tree().process_frame
	_busy = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	await _tween_fade(1.0, duration)
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	scene_changed.emit(path)
	await _tween_fade(0.0, duration)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false


func _tween_fade(alpha: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", alpha, duration)
	await tween.finished
