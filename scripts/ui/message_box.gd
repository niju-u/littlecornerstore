class_name MessageBox
extends Control
## Simple paged text box with a typewriter effect. Not the dialogue system
## (that arrives in Milestone 7); it only shows lines of text, at twice the UI font size,
## with an optional nameplate for whoever is speaking (user request, 2026-12-07).
## Interact / Accept: finish the current line, then go to the next one.

signal closed

const CHARACTERS_PER_SECOND := 50.0

var _lines: PackedStringArray = []
var _index: int = 0
var _tween: Tween
var _blink_time: float = 0.0

@onready var text_label: Label = %Text
@onready var next_arrow: TextureRect = %NextArrow
@onready var name_plate: PanelContainer = %NamePlate
@onready var name_label: Label = %Name


func _ready() -> void:
	hide()


func _process(delta: float) -> void:
	if visible and not is_typing():
		_blink_time += delta
		next_arrow.visible = fmod(_blink_time, 0.8) < 0.5


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		advance()


func is_open() -> bool:
	return visible


func is_typing() -> bool:
	return text_label.visible_characters != -1 and text_label.visible_characters < text_label.text.length()


func show_lines(lines: PackedStringArray, speaker: String = "") -> void:
	if lines.is_empty():
		return
	name_label.text = speaker
	name_plate.visible = speaker != ""
	name_plate.reset_size()
	_lines = lines
	_index = 0
	show()
	_show_current_line()


## Finishes the typewriter effect, or moves to the next line, or closes.
func advance() -> void:
	if is_typing():
		_finish_line()
		return
	_index += 1
	if _index >= _lines.size():
		close()
	else:
		_show_current_line()


func close() -> void:
	if _tween:
		_tween.kill()
	hide()
	name_plate.hide()
	_lines = []
	closed.emit()


func _show_current_line() -> void:
	text_label.text = _lines[_index]
	text_label.visible_characters = 0
	next_arrow.hide()
	_blink_time = 0.0
	if _tween:
		_tween.kill()
	var length := text_label.text.length()
	_tween = create_tween()
	_tween.tween_property(text_label, "visible_characters", length, length / CHARACTERS_PER_SECOND)
	_tween.tween_callback(_finish_line)


func _finish_line() -> void:
	if _tween:
		_tween.kill()
	text_label.visible_characters = -1
