extends TestCase
## Integration tests: player movement, collision, camera and input locking in the real map.

const OPEN_AREA := Vector2(410, 350)  # open paving of the square, nothing nearby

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
	await free_node(game)
	GameState.end_session()


func _place(pos: Vector2, facing: String = "down") -> void:
	player.global_position = pos
	player.set_facing(facing)
	player.snap_camera()
	await wait_physics(2)


func _hold(action: String, physics_frames: int) -> void:
	Input.action_press(action)
	await wait_physics(physics_frames)
	Input.action_release(action)
	await wait_physics(1)


func test_exactly_one_player_spawns_at_start() -> void:
	var players := game.find_children("*", "CharacterBody2D", true, false).filter(func(n: Node) -> bool: return n is Player)
	assert_eq(players.size(), 1, "one player")
	assert_vec_almost_eq(player.global_position, game.map.get_spawn_position("start"), 0.5, "at start spawn")
	assert_eq(player.facing, "up", "new game faces the store")


func test_moves_in_all_four_directions() -> void:
	var expectations := {
		"move_up": [Vector2.UP, "up"],
		"move_down": [Vector2.DOWN, "down"],
		"move_left": [Vector2.LEFT, "left"],
		"move_right": [Vector2.RIGHT, "right"],
	}
	for action: String in expectations:
		await _place(OPEN_AREA)
		var start := player.global_position
		await _hold(action, 20)
		var moved := player.global_position - start
		var expected_dir: Vector2 = expectations[action][0]
		assert_true(moved.dot(expected_dir) > 10.0, "%s moves the player (moved %s)" % [action, moved])
		assert_almost_eq(moved.dot(expected_dir.orthogonal()), 0.0, 0.01, "%s has no sideways drift" % action)
		assert_eq(player.facing, expectations[action][1], "%s sets facing" % action)


func test_speed_is_frame_rate_independent() -> void:
	await _place(OPEN_AREA)
	var start := player.global_position
	var start_time := Time.get_ticks_usec()
	Input.action_press("move_right")
	await wait_physics(30)
	Input.action_release("move_right")
	var elapsed := (Time.get_ticks_usec() - start_time) / 1_000_000.0
	var distance := player.global_position.x - start.x
	var physics_time := 30.0 / Engine.physics_ticks_per_second
	assert_almost_eq(distance, player.move_speed * physics_time, player.move_speed / 30.0, "distance = speed x time")
	assert_true(elapsed > 0.0, "time passed")


func test_no_diagonal_movement_last_key_wins() -> void:
	await _place(OPEN_AREA)
	Input.action_press("move_right")
	await wait_physics(5)
	Input.action_press("move_up")
	await wait_physics(2)
	var x_at_up := player.global_position.x
	var y_at_up := player.global_position.y
	await wait_physics(15)
	assert_almost_eq(player.global_position.x, x_at_up, 0.01, "no horizontal motion while up is newest")
	assert_true(player.global_position.y < y_at_up - 5.0, "moving up")
	assert_eq(player.facing, "up", "faces newest direction")
	Input.action_release("move_up")
	await wait_physics(10)
	assert_true(player.global_position.x > x_at_up + 3.0, "resumes right when up is released")
	assert_eq(player.facing, "right", "facing back to right")
	Input.action_release("move_right")


func test_store_wall_blocks_player() -> void:
	await _place(Vector2(480, 292), "up")
	await _hold("move_up", 60)
	assert_true(player.global_position.y >= 261.0, "stopped by the store front (y=%s)" % player.global_position.y)
	assert_almost_eq(player.global_position.x, 480.0, 0.01, "no sliding sideways")


func test_fence_tiles_block_player() -> void:
	# The cherry garden's fence (row 21) south of Corner Stop.
	await _place(Vector2(520, 320), "down")
	await _hold("move_down", 40)
	assert_true(player.global_position.y <= 350.0, "stopped by the garden fence (y=%s)" % player.global_position.y)


func test_map_boundary_blocks_player() -> void:
	# Grass row: the plaza at y 256-544 is the way west to Market Street.
	await _place(Vector2(30, 200), "left")
	await _hold("move_left", 50)
	assert_true(player.global_position.x >= 5.9, "stays inside the left edge (x=%s)" % player.global_position.x)
	await _place(Vector2(400, 528), "down")
	await _hold("move_down", 50)
	assert_true(player.global_position.y <= 544.0, "stays inside the bottom edge (y=%s)" % player.global_position.y)


func test_camera_follows_and_respects_limits() -> void:
	await _place(Vector2(20, 360))
	await wait_frames(3)
	var center := player.camera.get_screen_center_position()
	assert_true(center.x >= 319.0, "camera clamped at left edge (center x=%s)" % center.x)
	await _place(Vector2(750, 360))
	await wait_frames(3)
	center = player.camera.get_screen_center_position()
	assert_true(center.x <= 449.0, "camera clamped at right edge (center x=%s)" % center.x)
	await _place(Vector2(384, 360))
	await wait_frames(3)
	center = player.camera.get_screen_center_position()
	assert_almost_eq(center.x, 384.0, 1.0, "camera centered on player away from edges")


func test_input_lock_stops_movement() -> void:
	await _place(OPEN_AREA)
	player.input_locked = true
	var start := player.global_position
	await _hold("move_left", 15)
	assert_vec_almost_eq(player.global_position, start, 0.01, "locked player does not move")
	player.input_locked = false
	await _hold("move_left", 15)
	assert_true(player.global_position.x < start.x - 5.0, "unlocked player moves again")


func test_walk_animation_uses_direction_row() -> void:
	await _place(OPEN_AREA)
	Input.action_press("move_left")
	await wait_physics(10)
	assert_true(player.is_walking, "walking flag set")
	var row := player.sprite.frame / Player.SHEET_COLUMNS
	var col := player.sprite.frame % Player.SHEET_COLUMNS
	assert_eq(row, 2, "left row")
	assert_true(col >= 2, "walk frames")
	Input.action_release("move_left")
	await wait_physics(2)
	assert_false(player.is_walking, "idle after release")
	assert_true(player.sprite.frame % Player.SHEET_COLUMNS < 2, "idle frames")
