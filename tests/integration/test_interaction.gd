extends TestCase
## Integration tests: interaction detection, prompt, message box and flags.

var game: Node
var player: Player


func before_each() -> void:
	release_all_actions()
	GameState.new_game()
	game = add_scene("res://scenes/main/game.tscn")
	player = game.player
	await wait_physics(2)


func after_each() -> void:
	release_all_actions()
	if runner.get_tree().paused:
		runner.get_tree().paused = false
	await free_node(game)
	GameState.end_session()


func _place(pos: Vector2, facing: String) -> void:
	player.global_position = pos
	player.set_facing(facing)
	await wait_physics(3)


func _mailbox() -> Interactable:
	return game.map.get_node("Entities/Mailbox/Interactable") as Interactable


func test_detects_object_in_front_only() -> void:
	await _place(Vector2(652, 300), "up")
	assert_eq(player.detector.current_target, _mailbox(), "facing the mailbox targets it")
	assert_true(game.prompt.visible, "prompt shown")
	assert_eq(game.prompt.label.text, "Check", "prompt verb")
	await _place(Vector2(652, 300), "down")
	assert_eq(player.detector.current_target, null, "facing away: no target")
	assert_false(game.prompt.visible, "prompt hidden")


func test_interact_opens_message_and_sets_flag() -> void:
	await _place(Vector2(652, 300), "up")
	assert_false(GameState.get_flag("read_welcome_letter"), "letter not read yet")
	press_action("interact")
	await wait_frames(2)
	assert_true(game.message_box.is_open(), "message box opened")
	assert_true(player.input_locked, "player locked while reading")
	assert_true(GameState.get_flag("read_welcome_letter"), "flag set")
	assert_false(game.prompt.visible, "prompt hidden while reading")
	# Advance through every line (first press per line finishes typing).
	for i in 12:
		if not game.message_box.is_open():
			break
		press_action("interact")
		await wait_frames(2)
	assert_false(game.message_box.is_open(), "message box closed")
	assert_false(player.input_locked, "player unlocked")
	assert_eq(_mailbox().get_lines(), _mailbox().messages, "second visit shows the repeat text")


## The conversation box (user request, 2026-12-07): text at twice the UI font size, and a
## nameplate only when someone is speaking.
func test_message_box_text_size_and_nameplate() -> void:
	var box: MessageBox = game.message_box
	box.show_lines(PackedStringArray(["Hello there."]))
	await wait_frames(2)
	assert_eq(box.text_label.get_theme_font_size("font_size"), 18, "bigger text")
	assert_false(box.name_plate.visible, "no nameplate without a speaker")
	box.close()
	box.show_lines(PackedStringArray(["Good morning!"]), "Henrik Dahl")
	await wait_frames(2)
	assert_true(box.name_plate.visible, "nameplate shown")
	assert_eq(box.name_label.text, "Henrik Dahl", "speaker's name")
	box.close()
	assert_false(box.name_plate.visible, "nameplate hidden after closing")
	await wait_frames(1)
	player.input_locked = false


func test_interact_with_nothing_does_nothing() -> void:
	await _place(Vector2(620, 360), "down")
	press_action("interact")
	await wait_frames(2)
	assert_false(game.message_box.is_open(), "no message without a target")


func test_store_door_is_interactable() -> void:
	await _place(Vector2(256, 272), "up")
	var target := player.detector.current_target
	assert_true(target != null and target.name == "Door", "store door targeted")


func test_pause_menu_pauses_and_resumes() -> void:
	game.pause_menu.open()
	await wait_frames(1)
	assert_true(runner.get_tree().paused, "tree paused")
	assert_true(game.pause_menu.is_open(), "menu visible")
	game.pause_menu.close()
	await wait_frames(1)
	assert_false(runner.get_tree().paused, "tree resumed")
