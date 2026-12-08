extends TestCase
## Physical delivery boxes (CLAUDE.md section 4B, stage 5): E picks a box up into the
## hotbar, Q puts it down on a free tile in front of the player, refused spots say why,
## boxes keep their contents and positions through saving, and furniture can't be put
## on top of them.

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


func _area() -> DeliveryArea:
	return game.map.find_child("DeliveryArea", true, false) as DeliveryArea


func _box_id_with(product_id: String) -> String:
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.count(box_id, product_id) > 0:
			return box_id
	return ""


## Stands the player at a spot facing a direction.
func _stand(pos: Vector2, facing: String) -> void:
	game.player.global_position = pos
	game.player.set_facing(facing)
	await wait_physics(3)


func test_starter_boxes_stand_by_the_delivery_door() -> void:
	var cells := {}
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		var pos: Variant = InventoryManager.get_box_position(box_id)
		assert_true(pos is Vector2, "%s has a floor spot" % box_id)
		var c := StoreFloor.box_cell(pos)
		assert_false(cells.has(c), "one box per tile")
		cells[c] = true
		assert_true(c.x >= 19 and c.y >= 4 and c.y <= 7, "in the storage room by the door")
		assert_eq(_area().get_box_node(box_id).global_position, pos, "node drawn there")


func test_pick_up_carry_and_put_down_a_box() -> void:
	var box_id := _box_id_with("potato_chips")
	var box := _area().get_box_node(box_id)
	var start: Vector2 = InventoryManager.get_box_position(box_id)
	await _stand(box.global_position + Vector2(0, 18), "up")
	assert_eq(game.player.detector.current_target, box, "facing the box")
	assert_eq(game.prompt.label.text, "Take", "a tap of E takes")
	assert_eq(game.prompt.alt_label.text, "Hold E Carry", "holding E carries")
	await _hold_e()
	assert_true(InventoryManager.is_box_held(box_id), "box in the hotbar")
	assert_eq(_area().get_box_node(box_id), null, "no longer on the floor")
	assert_eq(InventoryManager.count(box_id, "potato_chips"), 12, "contents kept")
	assert_eq((game.player.get_node("Carry") as Sprite2D).get_held_kind(), "box", "holding it")
	# Walk it into the sales floor and put it down in front of the player.
	await _stand(Vector2(232, 120), "down")
	var spot: Dictionary = game.carrying.get_drop_spot()
	assert_eq(spot["reason"], "", "free spot in front")
	assert_true(game.player.detector.current_target == null, "nothing in front")
	press_action("interact")  # E at an empty spot puts the box down
	await wait_frames(2)
	assert_false(InventoryManager.is_box_held(box_id), "put down")
	var pos: Vector2 = InventoryManager.get_box_position(box_id)
	assert_ne(pos, start, "somewhere new")
	assert_eq(StoreFloor.box_cell(pos), spot["cell"], "on the tile in front")
	assert_eq(_area().get_box_node(box_id).global_position, pos, "drawn there")
	# Pick it up again from its new spot.
	await _stand(pos + Vector2(0, 18), "up")
	await _hold_e()
	assert_true(InventoryManager.is_box_held(box_id), "picked up again")


func _hold_e() -> void:
	hold_action("interact")
	await wait_seconds(0.6)
	release_action("interact")
	await wait_frames(2)


func test_boxes_are_solid() -> void:
	var box_id := _box_id_with("potato_chips")
	var box := _area().get_box_node(box_id)
	await _stand(box.global_position + Vector2(0, 18), "up")
	var before: Vector2 = game.player.global_position
	hold_action("move_up")
	await wait_seconds(0.5)
	release_action("move_up")
	await wait_physics(2)
	assert_true(game.player.global_position.y > box.global_position.y, "the player can't walk through a box")
	assert_true(game.player.global_position.distance_to(before) < 12.0, "stopped at the box")


func test_tap_e_takes_the_product_and_leaves_the_box() -> void:
	var box_id := _box_id_with("potato_chips")
	var box := _area().get_box_node(box_id)
	await _stand(box.global_position + Vector2(0, 18), "up")
	InventoryManager.select_hand(4)
	press_action("interact")
	await wait_seconds(0.1)
	release_action("interact")
	await wait_frames(2)
	assert_false(InventoryManager.is_box_held(box_id), "the box stays on the floor")
	assert_true(InventoryManager.is_box_open(box_id), "and is opened")
	assert_eq(InventoryManager.carried_total(), 12, "the chips are in hand")
	assert_eq(InventoryManager.count(box_id, "potato_chips"), 0, "the box is empty")
	assert_true(_area().get_box_node(box_id) != null, "the empty box is still there")
	assert_eq(game.prompt.label.text, "Put in", "holding stock: E puts in")
	assert_eq(game.prompt.alt_label.text, "F Take", "F takes one out")
	# Putting back works like stocking a shelf: one per E.
	press_action("interact")
	await wait_frames(2)
	assert_eq(InventoryManager.count(box_id, "potato_chips"), 1, "one back in")
	press_action("manage")
	await wait_frames(2)
	assert_eq(InventoryManager.count(box_id, "potato_chips"), 0, "F takes it out again")
	# An empty box takes any one product, like a shelf.
	InventoryManager.move(InventoryManager.CARRIED, "rack_a", "potato_chips", 12)
	InventoryManager.move("rack_a", InventoryManager.CARRIED, "ballpoint_pen", 2)
	press_action("interact")
	await wait_frames(2)
	assert_eq(InventoryManager.count(box_id, "ballpoint_pen"), 1, "an empty box takes pens")
	assert_ne(InventoryManager.can_move(InventoryManager.CARRIED, box_id, "hand_soap", 1), "", "but then only pens")


func test_f_looks_inside_a_box_visually() -> void:
	var box_id := _box_id_with("potato_chips")
	var box := _area().get_box_node(box_id)
	await _stand(box.global_position + Vector2(0, 18), "up")
	InventoryManager.select_hand(4)
	press_action("manage")
	await wait_frames(2)
	var view: ShelfView = game.get_node("UI/ShelfView")
	assert_true(view.is_open(), "the chest view, not a list")
	assert_false(game.stocking.menu.is_open(), "no list menu")
	assert_true(InventoryManager.is_box_open(box_id), "the box opens")
	assert_eq(box.sprite.frame, 1, "drawn open")
	assert_eq(view.get_title(), "Snacks", "its category on top")
	assert_eq(view.get_slot_contents()[0]["product"], "potato_chips", "the chips inside")
	view.take_slot(0, true)  # one into the bag
	await wait_frames(2)
	assert_eq(InventoryManager.carried_total(), 1, "one taken")
	view.take_slot(0)  # shift + left click: as many as can be carried
	await wait_frames(2)
	assert_eq(InventoryManager.carried_total(), 12, "the rest taken")
	assert_eq(view.get_title(), "Empty", "an empty box")
	game.stocking.close()


func test_blocked_front_falls_back_to_a_free_tile() -> void:
	var box_id := _box_id_with("green_tea")
	InventoryManager.pick_up_box(box_id)
	await _stand(Vector2(40, 72), "up")  # facing the tea fridge
	var floor := StoreFloor.boxes_for_map(game.map)
	var front := StoreFloor.cell_at(game.player.global_position + Vector2(0, -18))
	assert_eq(floor.box_refusal(front, box_id), "There's no room to put it down here.", "the fridge is in front")
	var spot: Dictionary = game.carrying.get_drop_spot()
	assert_eq(spot["reason"], "", "another tile is used instead")
	assert_ne(spot["cell"], front, "not the fridge's tile")
	assert_true(game.carrying.drop_selected(), "put down")
	assert_false(InventoryManager.is_box_held(box_id), "on the floor")
	assert_eq(floor.box_refusal(spot["cell"]), "There's already a box there.", "that tile is taken now")
	# The entrance mat is never used.
	var other := _box_id_with("fizz_soda")
	InventoryManager.pick_up_box(other)
	await _stand(Vector2(144, 226), "down")
	var at_door: Dictionary = game.carrying.get_drop_spot()
	assert_eq(at_door["reason"], "", "a spot beside the door")
	assert_false([Vector2i(8, 15), Vector2i(9, 15), Vector2i(8, 14), Vector2i(9, 14)].has(at_door["cell"]), "not on the doorway")
	# A loose stack can't be dropped.
	InventoryManager.select_hand((InventoryManager.get_box_slot(other) + 1) % 9)
	var chips := _box_id_with("potato_chips")
	InventoryManager.open_box(chips)
	InventoryManager.move(chips, InventoryManager.hand_id(InventoryManager.selected_hand), "potato_chips", 2)
	assert_false(game.carrying.drop_selected(), "loose items aren't dropped")


func test_furniture_cannot_land_on_a_box() -> void:
	var box_id := _box_id_with("cup_noodles")
	InventoryManager.pick_up_box(box_id)
	InventoryManager.put_down_box(box_id, StoreFloor.box_position(Vector2i(13, 5)))
	var f := game.map.find_child("SnackShelfA", true, false).get_node("Furniture") as Furniture
	var floor := StoreFloor.for_map(game.map)
	assert_eq(floor.check(f, Vector2i(12, 5), "front"), "Move the boxes out of the way first.", "box in the way")


func test_f_looks_inside_a_box() -> void:
	var box_id := _box_id_with("tissue_box")
	var box := _area().get_box_node(box_id)
	await _stand(box.global_position + Vector2(0, 18), "up")
	press_action("manage")
	await wait_frames(2)
	assert_true(game.stocking.is_open(), "box menu")
	assert_true(InventoryManager.is_box_open(box_id), "opened")
	assert_false(InventoryManager.is_box_held(box_id), "not picked up")
	game.stocking.close()


func test_boxes_keep_their_spots_through_save_and_load() -> void:
	var moved := _box_id_with("choco_cookies")
	var held := _box_id_with("green_tea")
	InventoryManager.pick_up_box(moved)
	var spot := StoreFloor.box_position(Vector2i(14, 6))
	InventoryManager.put_down_box(moved, spot)
	InventoryManager.pick_up_box(held)
	var box_count := InventoryManager.get_location_ids(InventoryManager.KIND_BOX).size()
	assert_eq(game.save_game(), OK, "saved")
	await free_node(game)
	GameState.new_game()
	assert_eq(SaveManager.load_game(), OK, "continue")
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(3)
	assert_eq(InventoryManager.get_box_position(moved), spot, "box where it was put down")
	assert_eq(_area().get_box_node(moved).global_position, spot, "drawn there")
	assert_true(InventoryManager.is_box_held(held), "held box still in the hotbar")
	assert_eq(_area().get_box_node(held), null, "and not on the floor")
	assert_eq(InventoryManager.get_location_ids(InventoryManager.KIND_BOX).size(), box_count, "no boxes duplicated")
	assert_eq(_area().get_child_count(), box_count - 1, "one node per floor box")


func test_boxes_can_be_put_down_on_other_maps() -> void:
	var box_id := _box_id_with("fizz_soda")
	var units := InventoryManager.total_units(box_id)
	InventoryManager.pick_up_box(box_id)
	await game.change_map("central_town", "from_store")
	await wait_physics(2)
	var spot: Dictionary = game.carrying.get_drop_spot()
	assert_eq(spot["reason"], "", "the street has room")
	assert_true(game.carrying.drop_selected(), "put down on the street")
	assert_eq(InventoryManager.get_box_map(box_id), "central_town", "remembers the map")
	await wait_frames(2)
	assert_true(game.get_box_layer().get_box_node(box_id) != null, "drawn on the street")
	# Back in the store it isn't drawn; on the street again it is, and can be picked up.
	await game.change_map("corner_stop", "entrance")
	await wait_frames(2)
	assert_true(_area().get_box_node(box_id) == null, "not in the store")
	await game.change_map("central_town", "from_store")
	await wait_frames(2)
	var node: DeliveryBox = game.get_box_layer().get_box_node(box_id)
	assert_true(node != null, "still on the street")
	assert_true(game.carrying.pick_up(node), "picked up again")
	assert_eq(InventoryManager.total_units(box_id), units, "contents kept")
	# Saved with its map.
	InventoryManager.put_down_box(box_id, Vector2(200, 200), "central_town")
	var data := InventoryManager.to_dict()
	InventoryManager.reset_to_starter()
	assert_true(InventoryManager.from_dict(data), "loads")
	assert_eq(InventoryManager.get_box_map(box_id), "central_town", "map restored")
