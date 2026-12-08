extends TestCase
## Unit tests for the GameState autoload.


func before_each() -> void:
	GameState.new_game()


func after_each() -> void:
	GameState.new_game()
	GameState.end_session()


func test_new_game_resets_everything() -> void:
	GameState.set_flag("something", true)
	GameState.set_player_location("central_town", Vector2(10, 20), "left")
	GameState.playtime_seconds = 99.0
	GameState.new_game()
	assert_eq(GameState.map_id, GameState.DEFAULT_MAP_ID, "map reset")
	assert_eq(GameState.spawn_id, GameState.DEFAULT_SPAWN_ID, "spawn reset")
	assert_false(GameState.has_player_position, "no exact position on a new game")
	assert_eq(GameState.player_facing, GameState.DEFAULT_FACING, "facing reset")
	assert_eq(GameState.flags, {}, "flags cleared")
	assert_true(GameState.playtime_seconds < 1.0, "playtime reset")
	assert_true(GameState.is_session_active, "session active")


func test_flags_set_and_get() -> void:
	assert_eq(GameState.get_flag("read_welcome_letter"), false, "default false")
	assert_eq(GameState.get_flag("missing", "fallback"), "fallback", "custom default")
	GameState.set_flag("read_welcome_letter")
	assert_eq(GameState.get_flag("read_welcome_letter"), true, "flag set")


func test_dict_round_trip() -> void:
	GameState.set_player_location("central_town", Vector2(123.5, 456.25), "right")
	GameState.set_flag("read_welcome_letter", true)
	GameState.set_flag("counter", 3)
	GameState.playtime_seconds = 42.0
	var data := GameState.to_dict()
	# Simulate JSON: numbers come back as floats.
	data = JSON.parse_string(JSON.stringify(data))
	GameState.new_game()
	assert_true(GameState.from_dict(data), "valid data accepted")
	assert_eq(GameState.player_position, Vector2(123.5, 456.25), "position restored")
	assert_eq(GameState.player_facing, "right", "facing restored")
	assert_true(GameState.has_player_position, "has position")
	assert_eq(GameState.get_flag("read_welcome_letter"), true, "bool flag restored")
	assert_eq(GameState.get_flag("counter"), 3, "number flag restored")
	assert_almost_eq(GameState.playtime_seconds, 42.0, 0.01, "playtime restored")


func test_from_dict_rejects_invalid_data_without_changes() -> void:
	GameState.set_player_location("central_town", Vector2(5, 6), "down")
	var bad_inputs: Array = [
		{},
		{"player": "nope"},
		{"player": {"map_id": "", "position": {"x": 0, "y": 0}}},
		{"player": {"map_id": "central_town", "position": {"x": "a", "y": 0}}},
		{"player": {"map_id": "central_town", "position": {"x": 1, "y": 2}}, "flags": []},
		{"player": {"map_id": "central_town", "position": {"x": 1, "y": 2}}, "playtime_seconds": "long"},
	]
	for bad: Dictionary in bad_inputs:
		assert_false(GameState.from_dict(bad), "rejects %s" % JSON.stringify(bad))
	assert_eq(GameState.player_position, Vector2(5, 6), "state untouched after rejection")


func test_invalid_facing_falls_back_to_default() -> void:
	var data := {"player": {"map_id": "central_town", "position": {"x": 1, "y": 2}, "facing": "sideways"}}
	assert_true(GameState.from_dict(data), "accepted")
	assert_eq(GameState.player_facing, GameState.DEFAULT_FACING, "fallback facing")


func test_playtime_advances_and_stops_when_paused() -> void:
	var start := GameState.playtime_seconds
	await wait_frames(10)
	assert_true(GameState.playtime_seconds > start, "playtime advances")
	runner.get_tree().paused = true
	await wait_frames(2)
	var paused_value := GameState.playtime_seconds
	await wait_frames(10)
	runner.get_tree().paused = false
	assert_almost_eq(GameState.playtime_seconds, paused_value, 0.0001, "playtime frozen while paused")
