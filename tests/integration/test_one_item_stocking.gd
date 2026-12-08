extends TestCase
## One item per E press (CLAUDE.md section 4B, stage 6): holding a box or a loose stack
## at a compatible shelf, each E moves exactly one unit; full and incompatible shelves and
## empty boxes say why; E never opens the panel while holding stock, F always does.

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
	if game.stocking.is_open():
		game.stocking.close()
	await free_node(game)
	game = null
	restore_save_dir()
	GameState.new_game()
	GameState.end_session()


func _box_id_with(product_id: String) -> String:
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.count(box_id, product_id) > 0:
			return box_id
	return ""


func _shelf(node_name: String) -> Shelf:
	return game.map.find_child(node_name, true, false).get_node("Shelf") as Shelf


func _face(node_name: String, distance: float = 22.0) -> void:
	var root := game.map.find_child(node_name, true, false) as Node2D
	game.player.global_position = root.global_position + Vector2(0, distance)
	game.player.set_facing("up")
	await wait_physics(3)
	assert_eq(game.player.detector.current_target, root.get_node("Shelf"), "facing %s" % node_name)


func _press_e() -> void:
	press_action("interact")
	await wait_frames(2)


func test_each_press_moves_exactly_one() -> void:
	var box := _box_id_with("potato_chips")
	InventoryManager.pick_up_box(box)
	await _face("SnackShelfA")
	assert_eq(game.prompt.label.text, "Stock", "prompt says Stock")
	assert_eq(game.prompt.alt_label.text, "F Take", "and F Take")
	await _press_e()
	assert_false(game.stocking.is_open(), "no panel")
	assert_true(InventoryManager.is_box_open(box), "box opened on the first press")
	assert_eq(InventoryManager.count(box, "potato_chips"), 11, "box 12 -> 11")
	assert_eq(InventoryManager.count("shelf_snacks_a", "potato_chips"), 1, "shelf +1")
	assert_eq(_shelf("SnackShelfA").get_visible_unit_count(), 1, "one drawn")
	await _press_e()
	await _press_e()
	assert_eq(InventoryManager.count(box, "potato_chips"), 9, "three presses, three items")
	assert_eq(InventoryManager.count("shelf_snacks_a", "potato_chips"), 3, "three on the shelf")
	assert_eq(int(InventoryManager.get_selected_hand()["qty"]), 9, "hotbar shows 9")
	assert_eq(InventoryManager.total_in_store("potato_chips"), 12, "nothing created or lost")


func test_incompatible_shelf_refuses() -> void:
	var box := _box_id_with("green_tea")
	InventoryManager.pick_up_box(box)
	await _face("SnackShelfA")
	await _press_e()
	assert_eq(game.toast_label.text, "This shelf cannot hold this product.", "says why")
	assert_eq(InventoryManager.count(box, "green_tea"), 12, "nothing moved")
	assert_eq(InventoryManager.total_units("shelf_snacks_a"), 0, "shelf untouched")
	assert_false(game.stocking.is_open(), "no panel")


func test_full_shelf_refuses() -> void:
	var cookies := _box_id_with("choco_cookies")
	var chips := _box_id_with("potato_chips")
	InventoryManager.open_box(cookies)
	InventoryManager.open_box(chips)
	InventoryManager.move(cookies, "shelf_snacks_a", "choco_cookies", 12)
	InventoryManager.move(chips, "shelf_snacks_a", "potato_chips", 6)
	var more := InventoryManager.add_delivery_box("potato_chips", 12)
	await wait_frames(1)
	InventoryManager.pick_up_box(more)
	await _face("SnackShelfA")
	await _press_e()
	assert_eq(game.toast_label.text, "This shelf is full.", "full")
	assert_eq(InventoryManager.count(more, "potato_chips"), 12, "nothing moved")


func test_empty_box_says_so_and_e_on_the_floor_flattens_it() -> void:
	var box := InventoryManager.add_delivery_box("fruit_candy", 2)
	await wait_frames(1)
	InventoryManager.pick_up_box(box)
	await _face("CandyDisplay", 12.0)
	await _press_e()
	await _press_e()
	assert_eq(InventoryManager.count("candy_counter", "fruit_candy"), 2, "both on the candy display")
	assert_true(InventoryManager.is_box_held(box), "empty box still in hand")
	await _press_e()
	assert_eq(game.toast_label.text, "The box is empty.", "says so")
	assert_false(game.stocking.is_open(), "no panel")
	game.player.set_facing("down")  # nothing in front
	await wait_physics(3)
	press_action("interact")
	await wait_frames(2)
	assert_false(InventoryManager.has_location(box), "flattened for recycling")
	assert_true(InventoryManager.is_hand_empty(InventoryManager.selected_hand), "hands free")


func test_loose_stack_stocks_one_at_a_time_too() -> void:
	var box := _box_id_with("cup_noodles")
	InventoryManager.open_box(box)
	InventoryManager.move(box, InventoryManager.CARRIED, "cup_noodles", 3)
	await _face("InstantShelf")
	await _press_e()
	assert_eq(InventoryManager.count("shelf_instant", "cup_noodles"), 1, "one placed")
	assert_eq(InventoryManager.carried_total(), 2, "two left in hand")


func test_f_takes_one_back_into_the_held_box() -> void:
	var box := _box_id_with("potato_chips")
	InventoryManager.pick_up_box(box)
	await _face("SnackShelfB")
	for i in 3:
		await _press_e()
	assert_eq(InventoryManager.count("shelf_snacks_b", "potato_chips"), 3, "three stocked")
	press_action("manage")
	await wait_frames(2)
	assert_false(game.stocking.is_open(), "F with a box doesn't open the panel")
	assert_eq(InventoryManager.count("shelf_snacks_b", "potato_chips"), 2, "one taken off")
	assert_eq(InventoryManager.count(box, "potato_chips"), 10, "back in the box")
	assert_eq(_shelf("SnackShelfB").get_visible_unit_count(), 2, "two drawn")
	press_action("manage")
	await wait_frames(2)
	press_action("manage")
	await wait_frames(2)
	assert_eq(InventoryManager.total_units("shelf_snacks_b"), 0, "shelf empty")
	press_action("manage")
	await wait_frames(2)
	assert_eq(game.toast_label.text, "This shelf is empty.", "says why")
	assert_eq(InventoryManager.count(box, "potato_chips"), 12, "box full again")
	assert_eq(InventoryManager.total_in_store("potato_chips"), 12, "nothing created or lost")


func test_an_empty_held_box_takes_from_a_shelf_and_a_full_one_refuses() -> void:
	var box := _box_id_with("potato_chips")
	InventoryManager.pick_up_box(box)
	await _face("SnackShelfB")
	for i in 12:
		await _press_e()
	assert_eq(InventoryManager.total_units(box), 0, "box emptied onto the shelf")
	assert_true(InventoryManager.is_box_held(box), "still holding the empty box")
	assert_eq(game.prompt.label.text, "Stock", "prompt")
	assert_eq(game.prompt.alt_label.text, "F Take", "F Take")
	press_action("manage")
	await wait_frames(2)
	assert_eq(InventoryManager.count(box, "potato_chips"), 1, "the empty box takes a bag back")
	var cookies := _box_id_with("choco_cookies")
	InventoryManager.open_box(cookies)
	assert_true(InventoryManager.move(cookies, "shelf_snacks_b", "choco_cookies", 1), "a cookie on the shelf")
	assert_eq(InventoryManager.can_move("shelf_snacks_b", box, "choco_cookies", 1), "This box holds something else.", "one product per box")
	# A box on the floor can't be refilled.
	InventoryManager.put_down_box(box, Vector2(200, 100))
	assert_eq(InventoryManager.can_move("shelf_snacks_b", box, "potato_chips", 1), "", "a floor box takes its own product too")


func test_a_loose_stack_takes_back_too() -> void:
	var box := _box_id_with("potato_chips")
	InventoryManager.open_box(box)
	InventoryManager.move(box, InventoryManager.hand_id(0), "potato_chips", 2)
	InventoryManager.select_hand(0)
	await _face("SnackShelfB")
	await _press_e()
	assert_eq(InventoryManager.count("shelf_snacks_b", "potato_chips"), 1, "stocked one")
	press_action("manage")
	await wait_frames(2)
	assert_eq(InventoryManager.count(InventoryManager.hand_id(0), "potato_chips"), 2, "back in hand")
	assert_eq(InventoryManager.total_units("shelf_snacks_b"), 0, "shelf empty")


func test_empty_hands_e_manages_a_stocked_shelf() -> void:
	var box := _box_id_with("potato_chips")
	InventoryManager.pick_up_box(box)
	await _face("SnackShelfB")
	await _press_e()
	InventoryManager.select_hand((InventoryManager.selected_hand + 1) % 9)  # an empty slot
	await wait_frames(1)
	assert_eq(game.prompt.label.text, "Open", "empty hands: Open")
	assert_false(game.prompt.alt_label.visible, "no F hint")
	await _press_e()
	assert_true(game.stocking.is_open(), "E opens the panel with empty hands")
	game.stocking.close()
