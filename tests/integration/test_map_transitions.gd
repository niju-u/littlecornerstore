extends TestCase
## Integration tests (Milestone 2): doors, walk-in exits, edge exits, transition
## guards, and saving/continuing inside another map.

const MAX_WAIT_FRAMES := 400

var game: Node


func before_each() -> void:
	release_all_actions()
	use_test_save_dir()
	GameState.new_game()
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(2)


func after_each() -> void:
	release_all_actions()
	await _wait_transition()
	await free_node(game)
	game = null
	restore_save_dir()
	GameState.end_session()


func _place(pos: Vector2, facing: String) -> void:
	game.player.global_position = pos
	game.player.set_facing(facing)
	game.player.snap_camera()
	await wait_physics(3)


## Waits until a (possibly deferred) map transition has started and finished.
func _wait_transition() -> void:
	await wait_frames(2)
	var frames := 0
	while game != null and game.is_transitioning and frames < MAX_WAIT_FRAMES:
		await wait_frames(1)
		frames += 1
	await wait_physics(2)


func _close_messages() -> void:
	for i in 16:
		if not game.message_box.is_open():
			return
		press_action("interact")
		await wait_frames(2)


## Holds a direction until a transition starts (or the frame budget runs out),
## so the player doesn't keep walking after arriving on the new map.
func _walk(action: String, max_physics_frames: int) -> void:
	Input.action_press(action)
	for i in max_physics_frames:
		await wait_physics(1)
		if game.is_transitioning:
			break
	Input.action_release(action)
	await wait_physics(1)


func _count(type_check: Callable) -> int:
	return game.find_children("*", "", true, false).filter(type_check).size()


func _assert_arrived(map_id: String, spawn_id: String, facing: String) -> void:
	assert_eq(game.map.map_id, map_id, "on map " + map_id)
	assert_eq(GameState.map_id, map_id, "GameState map id")
	assert_vec_almost_eq(game.player.global_position, game.map.get_spawn_position(spawn_id), 1.0, "at spawn " + spawn_id)
	assert_eq(game.player.facing, facing, "faces " + facing)
	assert_false(game.player.input_locked, "player can move again")
	assert_eq(_count(func(n: Node) -> bool: return n is Player), 1, "exactly one player")
	assert_eq(_count(func(n: Node) -> bool: return n is GameMap), 1, "exactly one map")


func test_store_door_shows_note_then_enters_store() -> void:
	await _place(Vector2(530, 282), "up")
	assert_true(game.player.detector.current_target is MapDoor, "facing the store door")
	press_action("interact")
	await wait_frames(2)
	assert_true(game.message_box.is_open(), "first visit shows the note")
	await _close_messages()
	await _wait_transition()
	_assert_arrived("corner_stop", "entrance", "up")
	assert_true(GameState.get_flag("entered_corner_stop"), "first-visit flag set")


func test_store_door_enters_directly_after_first_visit() -> void:
	GameState.set_flag("entered_corner_stop")
	await _place(Vector2(530, 282), "up")
	press_action("interact")
	await wait_frames(2)
	assert_false(game.message_box.is_open(), "no note on later visits")
	await _wait_transition()
	_assert_arrived("corner_stop", "entrance", "up")


func test_walking_out_of_the_store_returns_to_the_street() -> void:
	await game.change_map("corner_stop", "entrance")
	await _walk("move_down", 30)
	await _wait_transition()
	_assert_arrived("central_town", "from_store", "down")


func test_cottage_door_and_genkan_exit_round_trip() -> void:
	await _place(Vector2(700, 282), "up")
	press_action("interact")
	await wait_frames(2)
	await _close_messages()
	await _wait_transition()
	_assert_arrived("cottage", "entrance", "up")
	await _walk("move_down", 30)
	await _wait_transition()
	_assert_arrived("central_town", "from_cottage", "down")


## Market Street lies west of Central Town, as in the master reference.
func test_west_edge_leads_to_market_street_and_back() -> void:
	await _place(Vector2(14, 360), "left")
	await _walk("move_left", 30)
	await _wait_transition()
	_assert_arrived("market_street", "from_central_town", "left")
	await _walk("move_right", 40)
	await _wait_transition()
	_assert_arrived("central_town", "from_market_street", "right")


func test_closed_shop_door_only_shows_text() -> void:
	await game.change_map("market_street", "at_cafe")
	await _place(Vector2(286, 494), "up")
	var door := game.player.detector.current_target as MapDoor
	assert_true(door != null and not door.leads_somewhere(), "facing a closed shop door")
	press_action("interact")
	await wait_frames(2)
	assert_true(game.message_box.is_open(), "closed sign shown")
	await _close_messages()
	await wait_frames(5)
	assert_false(game.is_transitioning, "no transition")
	assert_eq(game.map.map_id, "market_street", "still on Market Street")


func test_second_transition_is_refused_while_one_runs() -> void:
	game.change_map("cottage", "entrance")
	assert_true(game.is_transitioning, "transition running")
	var accepted: bool = await game.change_map("central_town", "plaza")
	assert_false(accepted, "second request refused")
	await _wait_transition()
	_assert_arrived("cottage", "entrance", "up")


func test_unknown_map_is_refused() -> void:
	var accepted: bool = await game.change_map("nowhere_land", "start")
	assert_false(accepted, "unknown map refused")
	assert_eq(game.map.map_id, "central_town", "still in Central Town")
	assert_false(game.is_transitioning, "not stuck transitioning")


func test_save_inside_interior_and_continue() -> void:
	await game.change_map("cottage", "entrance")
	await _place(Vector2(120, 150), "left")
	assert_eq(game.save_game(), OK, "save inside the cottage")
	await free_node(game)

	GameState.new_game()
	assert_eq(SaveManager.load_game(), OK, "continue")
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(2)
	assert_eq(game.map.map_id, "cottage", "continues in the cottage")
	assert_vec_almost_eq(game.player.global_position, Vector2(120, 150), 0.5, "same spot")
	assert_eq(game.player.facing, "left", "same facing")
	assert_eq(_count(func(n: Node) -> bool: return n is Player), 1, "one player")


func test_many_round_trips_never_duplicate() -> void:
	for i in 3:
		await game.change_map("corner_stop", "entrance")
		await game.change_map("central_town", "from_store")
	_assert_arrived("central_town", "from_store", "down")


## World map Stage A: the north lane, the workshop door and the locked gate.
func test_north_lane_leads_to_residential_and_back() -> void:
	await game.change_map("central_town", "plaza")
	await _place(Vector2(416, 14), "up")
	await _walk("move_up", 30)
	await _wait_transition()
	_assert_arrived("residential", "from_central_town", "up")
	await _walk("move_down", 40)
	await _wait_transition()
	_assert_arrived("central_town", "from_residential", "down")


func test_workshop_door_leads_inside_and_back() -> void:
	await game.change_map("market_street", "from_woodworks")
	await _place(Vector2(117, 216), "up")
	var door := game.player.detector.current_target as MapDoor
	assert_true(door != null and door.target_map == "dahl_woodworks", "facing the workshop door")
	press_action("interact")
	await _wait_transition()
	_assert_arrived("dahl_woodworks", "entrance", "up")
	await _walk("move_down", 40)
	await _wait_transition()
	_assert_arrived("market_street", "from_woodworks", "down")


func test_locked_path_stays_shut_until_its_flag_is_set() -> void:
	var gate := game.map.find_child("HokoraPath", true, false) as MapExit
	assert_eq(gate.lock_id, "hokora_path", "the builder copied the lock from world.json")
	await _place(Vector2(48, 60), "up")
	await _walk("move_up", 30)
	await wait_frames(5)
	assert_false(game.is_transitioning, "locked: no transition")
	assert_eq(game.map.map_id, "central_town", "still in Central Town")
	assert_true(game.player.global_position.y > 30.0, "not through the gate")
	GameState.set_flag("hokora_path_cleared")
	await _place(Vector2(48, 60), "up")
	await _walk("move_up", 30)
	await _wait_transition()
	_assert_arrived("residential", "from_hokora_path", "left")


## M opens the town map with the player marked inside the current map's area.
func test_m_shows_the_town_map_with_the_player() -> void:
	await game.change_map("market_street", "from_woodworks")
	press_action("town_map")
	await wait_frames(2)
	assert_true(game.town_map.is_open(), "the map is open")
	assert_true(game.player.input_locked, "the player waits")
	var r: Array = WorldMap.get_overview()["maps"]["market_street"]
	var marker: Vector2 = game.town_map.get_marker()
	assert_true(Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])).has_point(marker), "marker on Market Street")
	assert_true(marker.x < 20.0, "near its west end, by the workshop")
	press_action("town_map")
	await wait_frames(2)
	assert_false(game.town_map.is_open(), "M closes it")
	assert_false(game.player.input_locked, "the player can move again")
	# Indoors, the marker sits at the door outside.
	await game.change_map("dahl_woodworks", "entrance")
	assert_true(game.open_town_map(), "opens indoors too")
	assert_true(game.town_map.get_marker().distance_to(WorldMap.to_overview("market_street", WorldMap.get_spawn_point("market_street", "from_woodworks"))) < 0.01, "at the workshop door")
	game.town_map.close()
