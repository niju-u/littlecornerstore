extends CanvasLayer
## Autoload "SceneManager": changes top-level scenes behind a short fade.

signal scene_changed(path: String)

const FADE_COLOR := Color(0.18, 0.14, 0.19)

var is_changing: bool = false
## True while an in-game fade (map transition) covers the screen.
var is_fading: bool = false
var _fade: ColorRect


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.color = Color(FADE_COLOR, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)


## Fades out, swaps the current scene, then fades back in.
func change_scene(path: String, fade_time: float = 0.25) -> void:
	if is_changing:
		return
	is_changing = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	await _tween_alpha(1.0, fade_time)
	get_tree().paused = false
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("SceneManager: could not open %s (%s)" % [path, error_string(err)])
	# The swap happens at the end of the frame; wait until the new scene is ready.
	await get_tree().process_frame
	await get_tree().process_frame
	scene_changed.emit(path)
	await _tween_alpha(0.0, fade_time)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_changing = false


## Fades the screen to the fade color (used for map transitions inside the game).
func fade_out(duration: float = 0.2) -> void:
	is_fading = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	await _tween_alpha(1.0, duration)


func fade_in(duration: float = 0.2) -> void:
	await _tween_alpha(0.0, duration)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_fading = false


func _tween_alpha(target: float, duration: float) -> void:
	if duration <= 0.0:
		_fade.color.a = target
		return
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", target, duration)
	await tween.finished
