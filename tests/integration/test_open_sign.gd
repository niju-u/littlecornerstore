extends TestCase
## The Open/Close sign (Milestone 4): E opens the store, E again closes it, shows the
## day's report and autosaves; the report closes with E and gives the player back.

var game: Node


func before_each() -> void:
	release_all_actions()
	use_test_save_dir()
	GameState.new_game()
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(2)
	await game.change_map("corner_stop", "entrance")
	await wait_physics(3)


func after_each() -> void:
	release_all_actions()
	await free_node(game)
	game = null
	restore_save_dir()
	GameState.new_game()
	GameState.end_session()


func _sign() -> OpenSign:
	return game.map.find_child("OpenSign", true, false).get_node("Sign") as OpenSign


func test_sign_opens_and_closes_the_day() -> void:
	var sign := _sign()
	var sprite := sign.get_node(sign.sprite_path) as Sprite2D
	assert_eq(sprite.frame, 0, "shows Closed")
	assert_eq(sign.get_prompt_text(), "Open the store", "prompt")
	game._on_interaction_requested(sign)
	assert_true(EconomyManager.is_open, "open")
	assert_eq(sprite.frame, 1, "shows Open")
	assert_false(game.player.input_locked, "free to work")
	EconomyManager.record_sale([{"product": "green_tea", "qty": 1, "price": 100}], "cash")
	game._on_interaction_requested(sign)
	assert_false(EconomyManager.is_open, "closed")
	assert_eq(EconomyManager.day, 2, "day 2")
	var report: DailyReport = game.get_node("UI/DailyReport")
	assert_true(report.is_open(), "report shown")
	assert_eq(int(report.report["revenue"]), 100, "for the day's sales")
	assert_true(game.player.input_locked, "player waits for the report")
	assert_true(game.is_busy(), "busy")
	assert_true(SaveManager.has_valid_save(), "autosaved")
	var data := SaveManager.read_save_file(SaveManager.get_save_path())
	assert_eq(int(data["sections"]["economy"]["day"]), 2, "the save starts the new day")
	press_action("interact")
	await wait_frames(2)
	assert_false(report.is_open(), "E closes it")
	assert_false(game.player.input_locked, "player free again")


func test_sign_blocks_the_floor() -> void:
	var floor := StoreFloor.for_map(game.map)
	assert_true(floor.is_blocked(Vector2i(5, 14)), "no shelf on the sign")
	assert_true(floor.is_blocked(Vector2i(6, 14)), "it is two tiles wide")
	assert_false(floor.is_blocked(Vector2i(5, 13)), "the tiles in front stay free")
