extends TestCase
## Integration tests for movable store furniture (CLAUDE.md section 4B, stage 3): the
## default layout is valid, fixtures move on the grid from their panel, invalid spots
## are refused with a reason, gondolas turn, Esc cancels, and moved fixtures keep their
## contents and name through saving and loading.

const C := InventoryManager.CARRIED

var game: Node


func before_each() -> void:
	release_all_actions()
	use_test_save_dir()
	GameState.new_game()
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(2)
	await game.change_map("corner_stop", "entrance")
	await wait_physics(2)


func after_each() -> void:
	release_all_actions()
	if game.placer.is_active():
		game.placer.cancel()
	await free_node(game)
	game = null
	restore_save_dir()
	GameState.new_game()
	GameState.end_session()


func _root(node_name: String) -> Node2D:
	return game.map.find_child(node_name, true, false) as Node2D


func _furniture(node_name: String) -> Furniture:
	return _root(node_name).get_node("Furniture") as Furniture


func _floor() -> StoreFloor:
	return StoreFloor.for_map(game.map)


## Stocks a shelf straight from a starter box (the stocking flow has its own tests).
func _stock(product_id: String, shelf_id: String, qty: int) -> void:
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.count(box_id, product_id) >= qty:
			InventoryManager.open_box(box_id)
			InventoryManager.move(box_id, C, product_id, qty)
			InventoryManager.move(C, shelf_id, product_id, qty)
			return
	fail("no box with %d %s" % [qty, product_id])


func _move_player_away() -> void:
	game.player.global_position = Vector2(232, 232)
	await wait_physics(2)


func test_default_layout_is_valid() -> void:
	var floor := _floor()
	assert_true(floor != null, "the store has floor rules")
	var all := floor.get_furniture()
	assert_eq(all.size(), 12, "twelve movable fixtures")
	for f in all:
		assert_eq(floor.check(f, f.cell, f.facing), "", "%s stands somewhere valid" % f.get_furniture_id())
		assert_eq(f.get_parent().position, f.base_position(), "%s sits on the grid" % f.get_furniture_id())


func test_a_stocked_shelf_cannot_be_lifted() -> void:
	_stock("potato_chips", "shelf_snacks_a", 8)
	var root := _root("SnackShelfA")
	game.player.global_position = root.global_position + Vector2(0, 22)
	game.player.set_facing("up")
	await wait_physics(3)
	assert_eq(game.prompt.label.text, "Open", "stocked shelf: E opens")
	assert_false(game.prompt.alt_label.visible, "no move hint while stocked")
	hold_action("interact")
	await wait_seconds(0.6)
	release_action("interact")
	await wait_frames(2)
	assert_false(game.placer.is_active(), "holding E doesn't lift a stocked shelf")
	assert_eq(game.toast_label.text, "Empty it first to move it.", "says why")
	press_action("interact")  # a tap opens the panel
	await wait_frames(2)
	assert_true(game.stocking.is_open(), "panel open")
	assert_false(game.placer.is_active(), "not lifted")
	var texts: Array = game.stocking.menu.rows.map(func(r: Dictionary) -> String: return str(r.get("text")))
	assert_false(texts.has("Move"), "no Move row in the panel")
	game.stocking.close()
	assert_false(InventoryManager.set_shelf_category("shelf_snacks_a", "household"), "a stocked shelf keeps its category")


func test_lift_an_empty_shelf_and_choose_its_category() -> void:
	_stock("potato_chips", "shelf_snacks_a", 8)
	InventoryManager.set_shelf_name("shelf_snacks_a", "Favorite Snacks")
	InventoryManager.move("shelf_snacks_a", "rack_a", "potato_chips", 8)  # empty it again
	var root := _root("SnackShelfA")
	var f := _furniture("SnackShelfA")
	game.player.global_position = root.global_position + Vector2(0, 22)
	game.player.set_facing("up")
	await wait_physics(3)
	assert_eq(game.prompt.label.text, "Open", "a tap opens")
	assert_eq(game.prompt.alt_label.text, "Hold E Move", "holding E moves")
	hold_action("interact")
	await wait_seconds(0.2)
	assert_false(game.placer.is_active(), "not yet")
	await wait_seconds(0.4)
	assert_true(game.placer.is_active(), "placement mode after holding E")
	release_action("interact")
	await wait_frames(2)
	assert_true(game.placer.is_active(), "letting go keeps placement mode")
	assert_false(game.stocking.is_open(), "no panel")
	assert_false(game.player.input_locked, "the player can walk while carrying it")
	assert_true(game.get_node("UI/PlacementHint").visible, "hint shown")
	game.placer.move_to(Vector2i(3, 8))  # as the mouse would
	await wait_frames(2)
	assert_eq(game.placer.cell, Vector2i(3, 8), "ghost moved one tile")
	assert_eq(game.placer.reason, "", "valid spot")
	press_action("interact")
	await wait_frames(2)
	assert_false(game.placer.is_active(), "placed")
	assert_eq(f.cell, Vector2i(3, 8), "fixture moved")
	assert_eq(root.position, Vector2(72, 144), "on the grid")
	assert_eq(StoreManager.get_furniture_placement("shelf_snacks_a").get("cell"), Vector2i(3, 8), "layout recorded")
	# One dropdown field opens once it is down.
	var picker: CategoryPicker = game.get_node("UI/CategoryPicker")
	assert_true(picker.is_open(), "category field")
	assert_false(game.stocking.menu.is_open(), "no list menu")
	assert_false(picker.is_list_open(), "list closed until clicked")
	assert_eq(picker.get_field_text(), "Mixed", "shows the current category")
	assert_true(game.player.input_locked, "still busy")
	var names := picker.get_option_names()
	assert_eq(names[0], "Mixed", "Mixed first")
	var index := names.find("Instant Food")
	assert_true(index >= 0, "Instant Food option")
	press_action("interact")  # E opens the dropdown
	await wait_frames(2)
	assert_true(picker.is_list_open(), "dropdown open")
	for i in index:
		press_action("move_down")
		await wait_frames(1)
	press_action("interact")  # E chooses
	await wait_frames(2)
	assert_false(picker.is_open(), "picker closed")
	assert_false(game.stocking.is_open(), "nothing open")
	assert_false(game.player.input_locked, "player can move again")
	assert_eq(InventoryManager.get_shelf_category("shelf_snacks_a"), "instant_food", "category chosen")
	assert_eq((root.get_node("Sprite") as Sprite2D).frame, 1, "sign shows instant food")
	assert_eq(InventoryManager.get_shelf_name("shelf_snacks_a"), "Favorite Snacks", "name kept")
	assert_eq(root.modulate.a, 1.0, "no longer see-through")
	assert_true(InventoryManager.can_move("rack_a", "shelf_snacks_a", "potato_chips", 1).begins_with("This shelf cannot hold this product."), "chips refused now")
	var data := InventoryManager.to_dict()
	InventoryManager.reset_to_starter()
	assert_eq(InventoryManager.get_shelf_category("shelf_snacks_a"), "", "reset")
	assert_true(InventoryManager.from_dict(data), "loads")
	assert_eq(InventoryManager.get_shelf_category("shelf_snacks_a"), "instant_food", "category saved")


## The player walks around carrying a lifted shelf; its ghost stays on the tiles in front
## of them (user request, 2026-12-07).
func test_walk_while_carrying_a_shelf() -> void:
	await _move_player_away()
	var root := _root("DisplayRackA")
	var shelf := root.get_node_or_null("Shelf") as Shelf
	game.player.global_position = Vector2(232, 232)
	game.player.set_facing("down")
	await wait_physics(2)
	assert_true(game.lift(shelf), "lifted")
	await wait_physics(2)
	var size: Vector2i = game.placer.furniture.get_size(game.placer.facing)
	var start: Vector2 = game.player.global_position
	Input.action_press("move_left")  # movement polls Input, as a held key would
	await wait_seconds(0.4)
	Input.action_release("move_left")
	await wait_physics(3)
	assert_true(game.player.global_position.x < start.x - 8.0, "the player walked")
	assert_true(game.placer.is_active(), "still carrying it")
	assert_eq(game.player.facing, "left", "facing the way they walked")
	assert_eq(game.placer.cell, FurniturePlacer.cell_in_front(game.player.global_position, "left", size), "the ghost came along, in front")
	assert_false(game.prompt.visible, "no other prompts while carrying")
	game.placer.cancel()
	await wait_frames(2)
	assert_false(game.player.input_locked, "free")


## A shelf without a printed sign shows its chosen category on a small sign above it
## (user request, 2026-12-07); the gondola shelves keep their printed signs.
func test_category_sign_above_a_placed_shelf() -> void:
	var rack := _root("DisplayRackA").get_node("Shelf") as Shelf
	InventoryManager.set_shelf_category(rack.fixture_id, "")
	assert_eq(rack.get_sign_text(), "", "Mixed: no sign")
	InventoryManager.set_shelf_category(rack.fixture_id, "stationery")
	assert_eq(rack.get_sign_text(), ProductDatabase.get_category_sign("stationery"), "its category")
	assert_eq(ProductDatabase.get_category_sign("drinks"), "DRINK", "short words come from the data")
	var gondola := _root("SnackShelfA").get_node("Shelf") as Shelf
	InventoryManager.set_shelf_category(gondola.fixture_id, "instant_food")
	assert_eq(gondola.get_sign_text(), "", "printed sign instead")
	# Bakery has no printed sign: its own sign covers the printed one (it used to say SNACK).
	InventoryManager.set_shelf_category(gondola.fixture_id, "bakery")
	assert_eq(gondola.get_sign_text(), "BAKERY", "bakery sign")
	var printed := Rect2(gondola._sprite_origin() + Vector2(6, 0), Vector2(36, 9))
	assert_eq(gondola.get_sign_rect("BAKERY"), printed, "drawn over the printed sign")


func test_esc_on_the_category_picker_keeps_the_category() -> void:
	await _move_player_away()
	var root := _root("DisplayRackA")
	var shelf := root.get_node_or_null("Shelf") as Shelf
	assert_true(shelf != null and shelf.can_lift(), "the empty display rack can be lifted")
	game.player.global_position = Vector2(232, 232)
	await wait_physics(2)
	assert_true(game.lift(shelf), "lifted")
	assert_true(game.placer.confirm(), "put back where it was")
	await wait_frames(2)
	var picker: CategoryPicker = game.get_node("UI/CategoryPicker")
	assert_true(picker.is_open(), "picker")
	picker.toggle_list()
	press_action("pause")  # Esc closes the dropdown first...
	await wait_frames(2)
	assert_true(picker.is_open() and not picker.is_list_open(), "list closed, field still there")
	press_action("pause")  # ...then the picker
	await wait_frames(2)
	assert_false(game.stocking.is_open(), "closed")
	assert_false(game.pause_menu.is_open(), "no pause menu")
	assert_eq(InventoryManager.get_shelf_category(shelf.fixture_id), "", "still mixed")
	assert_false(game.player.input_locked, "free to move")


func test_invalid_spots_are_refused_with_a_reason() -> void:
	await _move_player_away()
	var f := _furniture("SnackShelfA")
	var floor := _floor()
	assert_eq(floor.check(f, Vector2i(3, 1), "front"), "It doesn't fit there.", "wall")
	assert_eq(floor.check(f, Vector2i(5, 7), "front"), "Something is already there.", "other shelf")
	assert_eq(floor.check(f, Vector2i(12, 11), "front"), "It doesn't fit there.", "the counter")
	assert_eq(floor.check(f, Vector2i(7, 13), "front"), "This spot has to stay clear.", "entrance")
	assert_eq(floor.check(f, Vector2i(17, 8), "right"), "It doesn't fit there.", "doorway wall / computer")
	assert_eq(floor.check(f, Vector2i(1, 4), "front").begins_with("That would block the way to"), true, "blocks the tea fridge")
	assert_eq(floor.check(f, Vector2i(1, 5), "left"), "You couldn't reach its front there.", "front against the wall")
	var avoid: Array[Rect2] = [Rect2(Vector2(82, 210), Vector2(12, 6))]
	assert_eq(floor.check(f, Vector2i(4, 13), "front", avoid), "You're standing there.", "player in the way")
	assert_eq(floor.check(f, Vector2i(4, 13), "front"), "", "fine once they step aside")
	# Pressing E on a red spot plays a refusal and keeps placement mode.
	assert_true(game.placer.start(f, game.map, game.player), "placement")
	game.placer.move_to(Vector2i(5, 7))
	assert_false(game.placer.confirm(), "refused")
	assert_true(game.placer.is_active(), "still placing")
	assert_eq(game.get_node("UI/PlacementHint").text, "Something is already there.", "reason shown")
	game.placer.cancel()
	assert_eq(f.cell, Vector2i(3, 7), "didn't move")


func test_turn_a_gondola_but_not_a_fridge() -> void:
	await _move_player_away()
	_stock("potato_chips", "shelf_snacks_a", 10)
	var f := _furniture("SnackShelfA")
	assert_true(game.placer.start(f, game.map, game.player), "placement")
	press_action("rotate")
	await wait_frames(2)
	assert_eq(game.placer.facing, "right", "turned to face right")
	game.placer.move_to(Vector2i(2, 7))
	assert_eq(game.placer.reason, "", "fits sideways at (2, 7): %s" % game.placer.reason)
	assert_true(game.placer.confirm(), "placed")
	assert_eq(f.facing, "right", "faces right")
	assert_eq(f.footprint(), Rect2i(2, 7, 1, 3), "one tile wide, three deep")
	var sprite := _root("SnackShelfA").get_node("Sprite") as Sprite2D
	assert_eq(sprite.texture.resource_path, "res://assets/store/stock_shelf_side.png", "side art")
	assert_eq((_root("SnackShelfA").get_node("Shelf") as Shelf).get_visible_unit_count(), 10, "all ten drawn sideways")
	assert_eq(InventoryManager.count("shelf_snacks_a", "potato_chips"), 10, "contents kept")
	# Left mirrors the art.
	assert_true(game.placer.start(f, game.map, game.player), "placement again")
	game.placer.turn()
	assert_eq(game.placer.facing, "left", "then left")
	game.placer.cancel()
	assert_eq(f.facing, "right", "cancel keeps right")
	var fridge := _furniture("FridgeTea")
	assert_true(game.placer.start(fridge, game.map, game.player), "fridge placement")
	game.placer.turn()
	assert_eq(game.placer.facing, "front", "fridges only face front")
	assert_eq(game.placer.reason, "This one can only face the front.", "says why")
	game.placer.cancel()


func test_esc_cancels_without_opening_the_pause_menu() -> void:
	await _move_player_away()
	var f := _furniture("DisplayRackA")
	assert_true(game.placer.start(f, game.map, game.player), "placement")
	press_action("move_left")
	await wait_frames(1)
	press_action("pause")
	await wait_frames(2)
	assert_false(game.placer.is_active(), "cancelled")
	assert_false(game.pause_menu.is_open(), "no pause menu")
	assert_eq(f.cell, Vector2i(10, 9), "where it was")
	assert_true(StoreManager.get_furniture_placement("display_rack_a").is_empty(), "nothing recorded")


func test_moved_furniture_survives_save_and_load() -> void:
	await _move_player_away()
	_stock("green_tea", "fridge_tea", 4)
	StoreManager.set_furniture_placement("fridge_tea", Vector2i(8, 4), "front")
	StoreManager.set_furniture_placement("shelf_household", Vector2i(2, 10), "left")
	await wait_frames(1)
	assert_eq(_root("FridgeTea").position, Vector2(144, 80), "fridge moved")
	assert_eq(game.save_game(), OK, "saved")
	await free_node(game)
	GameState.new_game()
	assert_true(StoreManager.get_furniture_placement("fridge_tea").is_empty(), "reset before loading")
	assert_eq(SaveManager.load_game(), OK, "continue")
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(3)
	assert_eq(_furniture("FridgeTea").cell, Vector2i(8, 4), "fridge still moved")
	assert_eq(_root("FridgeTea").position, Vector2(144, 80), "drawn there")
	assert_eq(_furniture("HouseholdShelf").facing, "left", "household shelf still faces left")
	assert_true((_root("HouseholdShelf").get_node("Sprite") as Sprite2D).flip_h, "mirrored art")
	assert_eq(InventoryManager.count("fridge_tea", "green_tea"), 4, "fridge contents kept")


func test_store_section_rejects_bad_layout_data() -> void:
	var good := StoreManager.to_dict()
	assert_true(StoreManager.is_valid_section(good), "own data is valid")
	var bad := good.duplicate(true)
	bad["furniture"] = {"fridge_tea": {"x": 1, "y": 2, "facing": "upside_down"}}
	assert_false(StoreManager.is_valid_section(bad), "unknown facing refused")
	bad["furniture"] = {"fridge_tea": {"x": "a", "y": 2, "facing": "front"}}
	assert_false(StoreManager.is_valid_section(bad), "bad cell refused")
	var old := good.duplicate(true)
	old.erase("furniture")
	assert_true(StoreManager.is_valid_section(old), "older saves without a layout still load")
