extends TestCase
## Hotbar tests (CLAUDE.md section 4B, stage 4): keys 1-9 select slots, loose stacks and
## whole boxes live in slots, the hands show the selected slot, switching never creates
## or loses stock, limits hold, and the hotbar survives saving and old v3 saves.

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
	await free_node(game)
	game = null
	restore_save_dir()
	GameState.new_game()
	GameState.end_session()


func _box_with(product_id: String) -> String:
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.count(box_id, product_id) > 0:
			return box_id
	return ""


func _carry() -> Sprite2D:
	return game.player.get_node("Carry") as Sprite2D


func test_number_keys_select_slots() -> void:
	assert_eq(InventoryManager.selected_hand, 0, "slot 1 to start")
	press_action("hotbar_4")
	await wait_frames(1)
	assert_eq(InventoryManager.selected_hand, 3, "4 selects slot 4")
	press_action("hotbar_9")
	await wait_frames(1)
	assert_eq(InventoryManager.selected_hand, 8, "9 selects slot 9")
	assert_false(_carry().visible, "empty slot: empty hands")
	var hotbar: Hotbar = game.get_node("UI/Hotbar")
	assert_eq(hotbar.size.x, 9 * Hotbar.SLOT + 8 * Hotbar.GAP, "nine slots drawn")
	assert_true(hotbar.position.y > 300, "at the bottom of the screen")


func test_loose_stacks_fill_slots_and_show_in_hand() -> void:
	var tea := _box_with("green_tea")
	var chips := _box_with("potato_chips")
	InventoryManager.open_box(tea)
	InventoryManager.open_box(chips)
	assert_true(InventoryManager.move(tea, C, "green_tea", 5), "took tea")
	assert_eq(InventoryManager.get_hand(0)["product"], "green_tea", "tea in slot 1 (selected, empty)")
	assert_true(InventoryManager.move(chips, C, "potato_chips", 4), "took chips")
	assert_eq(InventoryManager.get_hand(1)["product"], "potato_chips", "chips in the next empty slot")
	assert_true(InventoryManager.move(tea, C, "green_tea", 2), "more tea")
	assert_eq(int(InventoryManager.get_hand(0)["qty"]), 7, "joins the tea stack")
	await wait_frames(1)
	assert_eq(_carry().get_held_kind(), "item", "holding the tea")
	var before := InventoryManager.total_in_store("green_tea") + InventoryManager.total_in_store("potato_chips")
	for key in ["hotbar_2", "hotbar_3", "hotbar_1", "hotbar_2"]:
		press_action(key)
		await wait_frames(1)
	assert_eq(InventoryManager.selected_hand, 1, "on the chips")
	assert_eq(_carry().texture, ProductDatabase.get_icon("potato_chips"), "chips in hand")
	var after := InventoryManager.total_in_store("green_tea") + InventoryManager.total_in_store("potato_chips")
	assert_eq(after, before, "switching never creates or loses stock")
	assert_eq(InventoryManager.count(C, "green_tea"), 7, "carried alias still adds up")
	# Taking from "carried" uses the selected slot first.
	assert_true(InventoryManager.move(C, "shelf_snacks_a", "potato_chips", 4), "stocked")
	assert_true(InventoryManager.is_hand_empty(1), "slot 2 emptied")
	await wait_frames(1)
	assert_false(_carry().visible, "hands empty again")


func test_boxes_go_into_slots_with_a_limit() -> void:
	var boxes := InventoryManager.get_location_ids(InventoryManager.KIND_BOX)
	press_action("hotbar_3")
	await wait_frames(1)
	assert_eq(InventoryManager.pick_up_box(boxes[0]), 2, "box into the selected empty slot 3")
	assert_eq(InventoryManager.get_hand(2)["box"], boxes[0], "slot holds the box")
	assert_eq(int(InventoryManager.get_hand(2)["qty"]), InventoryManager.total_units(boxes[0]), "slot shows the box contents")
	await wait_frames(1)
	assert_eq(_carry().get_held_kind(), "box", "holding a box")
	assert_eq(InventoryManager.pick_up_box(boxes[0]), -1, "can't pick it up twice")
	assert_eq(InventoryManager.pick_up_box(boxes[1]), 0, "second box into the first empty slot")
	assert_eq(InventoryManager.pick_up_box(boxes[2]), 1, "third box")
	assert_eq(InventoryManager.can_pick_up_box(boxes[3]), "You can only carry 3 boxes at once.", "limit")
	assert_eq(InventoryManager.pick_up_box(boxes[3]), -1, "fourth refused")
	assert_eq(InventoryManager.carried_total(), 0, "boxes aren't loose stock")
	assert_ne(InventoryManager.can_move(_box_with("tissue_box"), "hand_1", "tissue_box", 1), "", "a box slot takes no loose stock")
	assert_true(InventoryManager.put_down_box(boxes[0], Vector2(320, 120)), "put down")
	assert_eq(InventoryManager.get_box_slot(boxes[0]), -1, "on the floor")
	assert_true(InventoryManager.is_hand_empty(2), "slot free again")


func test_emptied_held_box_stays_until_put_away() -> void:
	var box := _box_with("choco_cookies")
	InventoryManager.pick_up_box(box)
	InventoryManager.open_box(box)
	var slot := InventoryManager.get_box_slot(box)
	assert_true(InventoryManager.move(box, "shelf_snacks_b", "choco_cookies", 12), "all onto the shelf")
	assert_true(InventoryManager.has_location(box), "the empty box stays in your hands")
	assert_eq(InventoryManager.get_hand(slot)["box"], box, "still in its slot")
	assert_true(InventoryManager.discard_empty_box(box), "put away")
	assert_false(InventoryManager.has_location(box), "gone")
	assert_true(InventoryManager.is_hand_empty(slot), "slot freed")


func test_hotbar_survives_save_and_load() -> void:
	var tea := _box_with("green_tea")
	InventoryManager.open_box(tea)
	InventoryManager.move(tea, C, "green_tea", 6)
	InventoryManager.select_hand(4)
	var box := _box_with("fizz_soda")
	InventoryManager.pick_up_box(box)
	assert_eq(InventoryManager.selected_hand, 4, "box went into the selected slot 5")
	assert_eq(game.save_game(), OK, "saved")
	await free_node(game)
	GameState.new_game()
	assert_eq(SaveManager.load_game(), OK, "continue")
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(3)
	assert_eq(InventoryManager.get_hand(0)["product"], "green_tea", "tea still in slot 1")
	assert_eq(int(InventoryManager.get_hand(0)["qty"]), 6, "six of them")
	assert_eq(InventoryManager.get_hand(4)["box"], box, "box still in slot 5")
	assert_eq(InventoryManager.selected_hand, 4, "selection kept")
	assert_eq(_carry().get_held_kind(), "box", "holding the box after loading")


func test_v3_crate_becomes_hotbar_stacks() -> void:
	var inventory := InventoryManager.to_dict()
	inventory.erase("hands")
	inventory.erase("selected_hand")
	inventory["carried"] = [{"product": "green_tea", "qty": 5}, {"product": "potato_chips", "qty": 7}]
	for box: Dictionary in inventory["boxes"]:
		box.erase("held")
	var v3 := {"save_version": 3, "state": {}, "sections": {"inventory": inventory, "store": StoreManager.to_dict()}}
	var v4 := SaveMigrator.migrate(v3, 4)
	assert_eq(v4.get("save_version"), 4, "migrated to v4")
	assert_false(v4["sections"]["inventory"].has("carried"), "no crate any more")
	assert_true(InventoryManager.from_dict(v4["sections"]["inventory"]), "old save loads")
	assert_eq(InventoryManager.get_hand(0)["product"], "green_tea", "tea in slot 1")
	assert_eq(InventoryManager.get_hand(1)["product"], "potato_chips", "chips in slot 2")
	assert_eq(InventoryManager.carried_total(), 12, "nothing lost")
