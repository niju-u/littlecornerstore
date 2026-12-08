class_name PauseMenu
extends Control
## Esc menu. Pauses the SceneTree (which pauses gameplay, playtime and tweens).
## Runs with PROCESS_MODE_ALWAYS so it keeps working while the game is paused.

signal save_requested
signal main_menu_requested

@onready var resume_button: Button = %ResumeButton
@onready var save_button: Button = %SaveButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var status_label: Label = %Status


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	resume_button.pressed.connect(close)
	save_button.pressed.connect(func() -> void: save_requested.emit())
	main_menu_button.pressed.connect(func() -> void: main_menu_requested.emit())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not SceneManager.is_changing and not SceneManager.is_fading:
		get_viewport().set_input_as_handled()
		if visible:
			close()
		else:
			open()


func is_open() -> bool:
	return visible


func open() -> void:
	status_label.text = ""
	show()
	get_tree().paused = true
	resume_button.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false


func show_status(text: String) -> void:
	status_label.text = text
