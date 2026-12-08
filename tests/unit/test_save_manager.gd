extends TestCase
## Unit tests for SaveManager: atomic writes, backups, corruption handling, versioning.


func before_each() -> void:
	use_test_save_dir()
	GameState.new_game()


func after_each() -> void:
	restore_save_dir()
	GameState.new_game()
	GameState.end_session()


func _write_raw(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(SaveManager.save_dir)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _saved_position(path: String) -> Vector2:
	var data := SaveManager.read_save_file(path)
	var pos: Dictionary = data["state"]["player"]["position"]
	return Vector2(pos["x"], pos["y"])


func test_no_save_initially() -> void:
	assert_false(SaveManager.has_valid_save(), "no save yet")
	assert_eq(SaveManager.load_game(), ERR_FILE_NOT_FOUND, "load reports not found")


func test_save_writes_versioned_file_without_leftovers() -> void:
	assert_eq(SaveManager.save_game(), OK, "save ok")
	assert_true(FileAccess.file_exists(SaveManager.get_save_path()), "main file exists")
	assert_false(FileAccess.file_exists(SaveManager.get_temp_path()), "temp file cleaned up")
	var data := SaveManager.read_save_file(SaveManager.get_save_path())
	assert_eq(data.get("save_version"), SaveManager.SAVE_VERSION, "version written")
	assert_true(data.has("game_version") and data.has("saved_at_unix"), "metadata written")
	assert_true(SaveManager.has_valid_save(), "valid save detected")


func test_save_load_round_trip() -> void:
	GameState.set_player_location("central_town", Vector2(300, 250), "left")
	GameState.set_flag("read_welcome_letter")
	assert_eq(SaveManager.save_game(), OK, "save ok")
	GameState.new_game()
	assert_eq(SaveManager.load_game(), OK, "load ok")
	assert_eq(GameState.player_position, Vector2(300, 250), "position")
	assert_eq(GameState.player_facing, "left", "facing")
	assert_eq(GameState.get_flag("read_welcome_letter"), true, "flag")
	assert_true(GameState.is_session_active, "session active after load")


func test_second_save_keeps_previous_as_backup() -> void:
	GameState.set_player_location("central_town", Vector2(100, 100), "down")
	SaveManager.save_game()
	GameState.set_player_location("central_town", Vector2(200, 200), "down")
	SaveManager.save_game()
	assert_eq(_saved_position(SaveManager.get_save_path()), Vector2(200, 200), "main is newest")
	assert_eq(_saved_position(SaveManager.get_backup_path()), Vector2(100, 100), "backup is previous")


func test_corrupt_main_falls_back_to_backup() -> void:
	GameState.set_player_location("central_town", Vector2(100, 100), "down")
	SaveManager.save_game()
	GameState.set_player_location("central_town", Vector2(200, 200), "down")
	SaveManager.save_game()
	_write_raw(SaveManager.get_save_path(), "{ this is not json")
	assert_true(SaveManager.has_valid_save(), "backup still counts as a valid save")
	GameState.new_game()
	assert_eq(SaveManager.load_game(), OK, "load from backup")
	assert_eq(GameState.player_position, Vector2(100, 100), "backup data loaded")


func test_corrupt_main_never_overwrites_good_backup() -> void:
	GameState.set_player_location("central_town", Vector2(100, 100), "down")
	SaveManager.save_game()
	SaveManager.save_game()  # backup = (100,100)
	_write_raw(SaveManager.get_save_path(), "garbage")
	GameState.set_player_location("central_town", Vector2(300, 300), "down")
	assert_eq(SaveManager.save_game(), OK, "save over corrupt main")
	assert_eq(_saved_position(SaveManager.get_save_path()), Vector2(300, 300), "new main")
	assert_eq(_saved_position(SaveManager.get_backup_path()), Vector2(100, 100), "good backup kept")


func test_everything_corrupt_is_handled() -> void:
	_write_raw(SaveManager.get_save_path(), "")
	_write_raw(SaveManager.get_backup_path(), "[1, 2, 3]")
	GameState.set_player_location("central_town", Vector2(7, 7), "down")
	assert_false(SaveManager.has_valid_save(), "no valid save")
	assert_eq(SaveManager.load_game(), ERR_FILE_NOT_FOUND, "load fails cleanly")
	assert_eq(GameState.player_position, Vector2(7, 7), "state untouched")


func test_newer_save_version_is_rejected() -> void:
	var payload := SaveManager.build_payload()
	payload["save_version"] = SaveManager.SAVE_VERSION + 1
	_write_raw(SaveManager.get_save_path(), JSON.stringify(payload))
	assert_false(SaveManager.has_valid_save(), "future save not loadable")


func test_save_missing_state_is_rejected() -> void:
	_write_raw(SaveManager.get_save_path(), JSON.stringify({"save_version": 1}))
	assert_false(SaveManager.has_valid_save(), "no state section")


func test_delete_save_removes_all_files() -> void:
	SaveManager.save_game()
	SaveManager.save_game()
	SaveManager.delete_save()
	assert_false(FileAccess.file_exists(SaveManager.get_save_path()), "main gone")
	assert_false(FileAccess.file_exists(SaveManager.get_backup_path()), "backup gone")
	assert_false(SaveManager.has_valid_save(), "no save")


func test_stock_and_funds_are_saved() -> void:
	var box: String = InventoryManager.get_location_ids(InventoryManager.KIND_BOX)[0]
	InventoryManager.open_box(box)
	var product: String = InventoryManager.get_stacks(box)[0]["product"]
	InventoryManager.move(box, InventoryManager.CARRIED, product, 2)
	StoreManager.business_funds = 1234
	assert_eq(SaveManager.save_game(), OK, "saved")
	GameState.new_game()
	assert_eq(SaveManager.load_game(), OK, "loaded")
	assert_eq(InventoryManager.count(InventoryManager.CARRIED, product), 2, "carried stock restored")
	assert_eq(StoreManager.business_funds, 1234, "funds restored")


func test_bad_section_rejects_the_whole_save() -> void:
	assert_eq(SaveManager.save_game(), OK, "saved")
	var data := SaveManager.read_save_file(SaveManager.get_save_path())
	data["sections"]["inventory"]["hands"] = "lots"
	data["state"]["player"]["position"] = {"x": 777, "y": 777}
	_write_raw(SaveManager.get_save_path(), JSON.stringify(data))
	DirAccess.remove_absolute(SaveManager.get_backup_path())
	GameState.player_position = Vector2(1, 1)
	assert_ne(SaveManager.load_game(), OK, "refused")
	assert_ne(GameState.player_position, Vector2(777, 777), "player state not half-loaded")


func test_v2_save_loads_with_starter_stock() -> void:
	assert_eq(SaveManager.save_game(), OK, "saved")
	var data := SaveManager.read_save_file(SaveManager.get_save_path())
	data["save_version"] = 2
	data.erase("sections")
	_write_raw(SaveManager.get_save_path(), JSON.stringify(data))
	StoreManager.business_funds = 1
	assert_eq(SaveManager.load_game(), OK, "old save loads")
	assert_eq(InventoryManager.get_location_ids(InventoryManager.KIND_BOX).size(), 6, "starter boxes")
	assert_eq(StoreManager.business_funds, int(InventoryManager.balance["starting_business_funds"]), "starter funds")
