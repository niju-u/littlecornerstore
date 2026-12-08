extends Control
## Title screen: New Game, Continue (only with a valid save) and Quit.

const GAME_SCENE := "res://scenes/main/game.tscn"

var _busy: bool = false

@onready var new_game_button: Button = %NewGameButton
@onready var continue_button: Button = %ContinueButton
@onready var quit_button: Button = %QuitButton
@onready var status_label: Label = %Status
@onready var version_label: Label = %Version
@onready var confirm_panel: Control = %ConfirmPanel
@onready var confirm_yes: Button = %ConfirmYes
@onready var confirm_no: Button = %ConfirmNo


func _ready() -> void:
	get_tree().paused = false
	GameState.end_session()
	new_game_button.pressed.connect(_on_new_game_pressed)
	continue_button.pressed.connect(_on_continue_pressed)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	confirm_yes.pressed.connect(_start_new_game)
	confirm_no.pressed.connect(_hide_confirm)
	version_label.text = "v%s  -  Milestone 3" % ProjectSettings.get_setting("application/config/version", "0.0.0")
	confirm_panel.hide()
	status_label.text = ""
	refresh_continue()


## Enables Continue only when a readable save exists.
func refresh_continue() -> void:
	continue_button.disabled = not SaveManager.has_valid_save()
	(new_game_button if continue_button.disabled else continue_button).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if confirm_panel.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_hide_confirm()


func _on_new_game_pressed() -> void:
	if _busy:
		return
	if SaveManager.has_valid_save():
		confirm_panel.show()
		confirm_no.grab_focus()
	else:
		_start_new_game()


func _hide_confirm() -> void:
	confirm_panel.hide()
	new_game_button.grab_focus()


func _start_new_game() -> void:
	if _busy:
		return
	_busy = true
	GameState.new_game()
	SceneManager.change_scene(GAME_SCENE)


func _on_continue_pressed() -> void:
	if _busy:
		return
	if SaveManager.load_game() == OK:
		_busy = true
		SceneManager.change_scene(GAME_SCENE)
	else:
		status_label.text = "That save couldn't be read."
		refresh_continue()
