extends TestCase
## Unit tests for SaveMigrator.


func test_current_version_passes_through() -> void:
	var data := {"save_version": SaveManager.SAVE_VERSION, "state": {"a": 1}}
	var result := SaveMigrator.migrate(data, SaveManager.SAVE_VERSION)
	assert_eq(result.get("state"), {"a": 1}, "state preserved")
	assert_eq(result.get("save_version"), SaveManager.SAVE_VERSION, "version kept")


func test_json_float_version_is_accepted() -> void:
	var result := SaveMigrator.migrate({"save_version": 1.0, "state": {}}, 1)
	assert_false(result.is_empty(), "1.0 treated as version 1")


func test_rejects_missing_invalid_or_newer_versions() -> void:
	assert_true(SaveMigrator.migrate({"state": {}}, 1).is_empty(), "missing version")
	assert_true(SaveMigrator.migrate({"save_version": "1", "state": {}}, 1).is_empty(), "string version")
	assert_true(SaveMigrator.migrate({"save_version": 0, "state": {}}, 1).is_empty(), "version 0")
	assert_true(SaveMigrator.migrate({"save_version": 2, "state": {}}, 1).is_empty(), "newer than game")


func test_does_not_modify_input() -> void:
	var data := {"save_version": 1, "state": {"nested": {"x": 1}}}
	var result := SaveMigrator.migrate(data, 1)
	result["state"]["nested"]["x"] = 99
	assert_eq(data["state"]["nested"]["x"], 1, "input untouched (deep copy)")


func test_v1_test_town_saves_move_to_corner_street() -> void:
	var data := {"save_version": 1, "state": {"player": {"map_id": "test_town", "position": {"x": 3, "y": 4}}}}
	var result := SaveMigrator.migrate(data, 2)
	assert_eq(result.get("save_version"), 2, "upgraded to v2")
	assert_eq(result["state"]["player"]["map_id"], "corner_street", "map renamed")
	assert_eq(result["state"]["player"]["position"], {"x": 3, "y": 4}, "position kept")


func test_v1_saves_on_other_maps_are_unchanged() -> void:
	var data := {"save_version": 1, "state": {"player": {"map_id": "somewhere_else"}}}
	assert_eq(SaveMigrator.migrate(data, 2)["state"]["player"]["map_id"], "somewhere_else", "untouched")


func test_v2_saves_gain_empty_sections() -> void:
	var v2 := {"save_version": 2, "state": {"player": {"map_id": "corner_stop"}}}
	var migrated := SaveMigrator.migrate(v2, 3)
	assert_eq(migrated.get("save_version"), 3, "now v3")
	assert_eq(migrated.get("sections"), {}, "empty sections")


func test_v5_town_maps_merge_into_central_town() -> void:
	var data := {"save_version": 5,
		"state": {"player": {"map_id": "town_square", "position": {"x": 600, "y": 300}}},
		"sections": {"inventory": {"boxes": [
			{"id": "box_1", "map": "corner_street", "x": 900.0, "y": 120.0},
			{"id": "box_2", "map": "town_square", "x": 10.0, "y": 10.0},
			{"id": "box_3", "x": 40.0, "y": 50.0},
		]}}}
	var result := SaveMigrator.migrate(data, 6)
	assert_eq(result.get("save_version"), 6, "upgraded to v6")
	var player: Dictionary = result["state"]["player"]
	assert_eq(player["map_id"], "central_town", "player moved to Central Town")
	assert_eq(player["position"], {"x": 248.0, "y": 410.0}, "by the fountain")
	var boxes: Array = result["sections"]["inventory"]["boxes"]
	assert_eq(boxes[0]["map"], "central_town", "street box moved")
	assert_eq(boxes[1]["map"], "central_town", "square box moved")
	assert_true(Vector2(boxes[0]["x"], boxes[0]["y"]) != Vector2(boxes[1]["x"], boxes[1]["y"]), "boxes don't overlap")
	assert_false(boxes[2].has("map"), "boxes in the store stay put")
	assert_eq(boxes[2]["x"], 40.0, "store box position kept")
