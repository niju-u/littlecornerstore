extends TestCase
## Integration tests: saving from the game scene, Continue, and duplicate protection.

var game: Node


func before_each() -> void:
	release_all_actions()
	use_test_save_dir()
	GameState.new_game()


func after_each() -> void:
	await free_node(game)
	game = null
	restore_save_dir()
	GameState.end_session()


func _count_players(root: Node) -> int:
	return root.find_children("*", "CharacterBody2D", true, false).filter(func(n: Node) -> bool: return n is Player).size()


func test_save_then_continue_restores_player() -> void:
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(2)
	game.player.global_position = Vector2(620, 360)
	game.player.set_facing("left")
	GameState.set_flag("read_welcome_letter")
	assert_eq(game.save_game(), OK, "save from game scene")
	await free_node(game)

	GameState.new_game()  # simulate a fresh launch
	assert_eq(SaveManager.load_game(), OK, "continue loads the save")
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(2)
	assert_vec_almost_eq(game.player.global_position, Vector2(620, 360), 0.5, "position restored")
	assert_eq(game.player.facing, "left", "facing restored")
	assert_true(GameState.get_flag("read_welcome_letter"), "flag restored")
	assert_eq(_count_players(game), 1, "exactly one player after loading")


func test_loading_repeatedly_never_duplicates() -> void:
	GameState.set_player_location("central_town", Vector2(300, 300), "down")
	SaveManager.save_game()
	for i in 3:
		assert_eq(SaveManager.load_game(), OK, "load %d" % i)
	assert_eq(GameState.flags.size(), 0, "no duplicated flags")
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(2)
	assert_eq(_count_players(game), 1, "one player")
	assert_eq(game.world.get_children().filter(func(n: Node) -> bool: return n is GameMap).size(), 1, "one map")


func test_stale_position_is_clamped_into_map() -> void:
	GameState.set_player_location("central_town", Vector2(-500, 99999), "down")
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(2)
	var bounds := Rect2(game.map.get_bounds())
	assert_true(bounds.has_point(game.player.global_position), "player placed inside the map")


func test_unknown_map_falls_back_to_default() -> void:
	GameState.set_player_location("nowhere_land", Vector2(10, 10), "down")
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(2)
	assert_eq(game.map.map_id, GameState.DEFAULT_MAP_ID, "default map loaded")
	assert_vec_almost_eq(game.player.global_position, game.map.get_spawn_position("start"), 0.5, "placed at spawn")


func test_continue_button_tracks_save_state() -> void:
	game = add_scene("res://scenes/main/main_menu.tscn")
	await wait_frames(2)
	assert_true(game.continue_button.disabled, "disabled without a save")
	SaveManager.save_game()
	game.refresh_continue()
	assert_false(game.continue_button.disabled, "enabled with a save")
	var file := FileAccess.open(SaveManager.get_save_path(), FileAccess.WRITE)
	file.store_string("corrupt")
	file.close()
	game.refresh_continue()
	assert_true(game.continue_button.disabled, "disabled when the only save is corrupt")


func test_save_from_pause_menu_reports_status() -> void:
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(2)
	game.pause_menu.open()
	game.pause_menu.save_button.pressed.emit()
	await wait_frames(1)
	assert_eq(game.pause_menu.status_label.text, "Game saved.", "status shown")
	assert_true(SaveManager.has_valid_save(), "save written while paused")
	game.pause_menu.close()
