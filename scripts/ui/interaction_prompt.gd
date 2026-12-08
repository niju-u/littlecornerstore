class_name InteractionPrompt
extends Node2D
## Floating "[E] Check" hint above the interactable the player is facing.

const BOB_SPEED := 4.0

var target: Interactable = null
var _time: float = 0.0

@onready var key_icon: Sprite2D = $Key
@onready var label: Label = $Label
var title_label: Label
## "F Open" beside the main prompt for objects with a second action (section 4B).
var alt_label: Label
var _hold_bar: ColorRect


func _ready() -> void:
	# Keeps running while paused only to hide itself under the pause menu.
	process_mode = Node.PROCESS_MODE_ALWAYS
	title_label = Label.new()
	title_label.add_theme_color_override("font_color", UiStyle.ACCENT_DK)
	title_label.add_theme_stylebox_override("normal", label.get_theme_stylebox("normal"))
	add_child(title_label)
	alt_label = Label.new()
	alt_label.add_theme_color_override("font_color", UiStyle.MUTED)
	alt_label.add_theme_stylebox_override("normal", label.get_theme_stylebox("normal"))
	add_child(alt_label)
	hide()


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		hide_prompt()
		return
	visible = not get_tree().paused
	_time += delta
	var bob := 0.0 if fmod(_time * BOB_SPEED, TAU) < PI else -1.0
	global_position = (target.get_prompt_position() + Vector2(0, bob)).round()


func show_for(new_target: Interactable) -> void:
	target = new_target
	label.text = new_target.get_prompt_text()
	label.reset_size()
	var alt := new_target.get_secondary_prompt()
	alt_label.text = "%s %s" % [new_target.get_secondary_key(), alt]
	alt_label.visible = alt != ""
	alt_label.reset_size()
	title_label.text = new_target.get_prompt_title()
	title_label.visible = title_label.text != ""
	title_label.reset_size()
	title_label.position = Vector2(roundf(-title_label.size.x / 2.0), roundf(-label.size.y / 2.0) - title_label.size.y - 1.0)
	var width := 11.0 + 2.0 + label.size.x + (2.0 + alt_label.size.x if alt_label.visible else 0.0)
	key_icon.position = Vector2(roundf(-width / 2.0), -6)
	label.position = Vector2(key_icon.position.x + 13.0, roundf(-label.size.y / 2.0))
	alt_label.position = Vector2(label.position.x + label.size.x + 2.0, label.position.y)
	global_position = new_target.get_prompt_position().round()
	set_hold_progress(-1.0)
	show()


## A thin bar under the prompt filling while E is held (hold E to move, section 4B).
## Negative hides it.
func set_hold_progress(progress: float) -> void:
	if _hold_bar == null:
		_hold_bar = ColorRect.new()
		_hold_bar.color = UiStyle.ACCENT
		add_child(_hold_bar)
	_hold_bar.visible = progress >= 0.0
	if progress >= 0.0:
		var full := label.position.x + label.size.x - key_icon.position.x
		_hold_bar.position = Vector2(key_icon.position.x, label.position.y + label.size.y + 1.0)
		_hold_bar.size = Vector2(roundf(full * clampf(progress, 0.0, 1.0)), 2)


func hide_prompt() -> void:
	target = null
	hide()
