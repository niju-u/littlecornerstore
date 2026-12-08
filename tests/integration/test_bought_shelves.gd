extends TestCase
## Integration tests for bought shelves (CLAUDE.md section 4B, user request 2026-12-04):
## Henrik's stall sells three shelf sizes (8 / 16 / 24 items) for business funds; each
## arrives at Corner Stop as a flat-pack box that the player carries, sets up with E
## inside the store, and then gives a category. The built-in shelves stay movable.

const C := InventoryManager.CARRIED
const SIZES := {"tier_shelf_small": 8, "tier_shelf_medium": 16, "tier_shelf_large": 24}

var game: Node


func before_each() -> void:
	release_all_actions()
	use_test_save_dir()
	GameState.new_game()
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(2)


func after_each() -> void:
	release_all_actions()
	if game.placer.is_active():
		game.placer.cancel()
	if game.stocking.is_open():
		game.stocking.close()
	var picker: CategoryPicker = game.get_node("UI/CategoryPicker")
	if picker.is_open():
		picker.cancel()
	await free_node(game)
	game = null
	restore_save_dir()
	GameState.new_game()
	GameState.end_session()


## Moves the ghost to the first valid spot it can find. Returns false if there is none.
func _find_valid_spot() -> bool:
	for y in range(2, 14):
		for x in range(1, 24):
			game.placer.move_to(Vector2i(x, y))
			if game.placer.reason == "":
				return true
	return false


## Buys a shelf, walks into the store (which delivers it) and selects it in the hotbar.
func _buy_and_hold(kind: String) -> String:
	assert_true(StoreManager.buy_furniture(kind), "bought %s" % kind)
	await game.change_map("corner_stop", "entrance")
	await wait_physics(2)
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.get_flatpack_kind(box_id) == kind:
			InventoryManager.select_hand(4)
			assert_true(InventoryManager.pick_up_box(box_id) >= 0, "picked up the flat-pack")
			return box_id
	fail("no flat-pack for %s was delivered" % kind)
	return ""


func _stand_in_open_floor() -> void:
	game.player.global_position = Vector2(232, 232)
	game.player.set_facing("down")
	await wait_physics(3)


func test_the_three_sizes_hold_8_16_and_24() -> void:
	for kind: String in SIZES:
		var id := InventoryManager.add_bought_shelf(kind)
		assert_ne(id, "", "%s made" % kind)
		assert_eq(int(InventoryManager.get_shelf_info(id)["capacity"]), int(SIZES[kind]), "%s holds %d" % [kind, SIZES[kind]])
		assert_eq(InventoryManager.get_shelf_furniture_kind(id), kind, "remembers its kind")
	assert_true(StoreManager.get_furniture_price("tier_shelf_small") < StoreManager.get_furniture_price("tier_shelf_medium"), "small costs least")
	assert_true(StoreManager.get_furniture_price("tier_shelf_medium") < StoreManager.get_furniture_price("tier_shelf_large"), "large costs most")
	assert_eq(StoreManager.get_furniture_price("stock_shelf"), 0, "built-in shelves aren't sold")


func test_a_full_small_shelf_refuses_the_ninth_item() -> void:
	var id := InventoryManager.add_bought_shelf("tier_shelf_small")
	InventoryManager.move("rack_a", C, "ballpoint_pen", 9)
	assert_true(InventoryManager.move(C, id, "ballpoint_pen", 8), "eight fit")
	assert_false(InventoryManager.move(C, id, "ballpoint_pen", 1), "the ninth doesn't")
	assert_eq(InventoryManager.total_units(id), 8, "8 on the shelf")


func test_buying_charges_business_funds_and_delivers_a_flat_pack() -> void:
	var funds := StoreManager.business_funds
	var price := StoreManager.get_furniture_price("tier_shelf_medium")
	assert_true(StoreManager.buy_furniture("tier_shelf_medium"), "bought")
	assert_eq(StoreManager.business_funds, funds - price, "paid from business funds")
	assert_eq(StoreManager.pending_box_count(), 1, "one box on the way")
	await game.change_map("corner_stop", "entrance")
	await wait_physics(2)
	assert_eq(StoreManager.pending_box_count(), 0, "delivered")
	var flatpacks: Array = InventoryManager.get_location_ids(InventoryManager.KIND_BOX).filter(
		func(b: String) -> bool: return InventoryManager.is_flatpack(b))
	assert_eq(flatpacks.size(), 1, "one flat-pack in the store")
	assert_eq(InventoryManager.get_flatpack_kind(flatpacks[0]), "tier_shelf_medium", "the medium shelf")
	var node := game.map.find_child(flatpacks[0], true, false) as DeliveryBox
	assert_true(node != null, "the flat-pack stands on the floor")
	assert_false(game.stocking.try_open(node, game.player), "a flat-pack has no contents menu")


func test_too_poor_to_buy() -> void:
	StoreManager.business_funds = 10
	assert_ne(StoreManager.can_buy_furniture("tier_shelf_small"), "", "refused")
	assert_false(StoreManager.buy_furniture("tier_shelf_small"), "not bought")
	assert_eq(StoreManager.business_funds, 10, "nothing charged")


func test_set_up_a_flat_pack_with_e_then_choose_a_category() -> void:
	var box_id := await _buy_and_hold("tier_shelf_large")
	await _stand_in_open_floor()
	assert_eq(game.carrying._marker.label, "E Set up shelf", "the floor marker says set up")
	press_action("interact")
	await wait_frames(2)
	assert_true(game.placer.is_active(), "placing the new shelf")
	var shelves := InventoryManager.get_bought_shelves()
	assert_eq(shelves.size(), 1, "a new shelf exists while placing")
	assert_true(_find_valid_spot(), "found a free spot")
	press_action("interact")
	await wait_frames(2)
	assert_false(game.placer.is_active(), "placed")
	assert_false(InventoryManager.has_location(box_id), "the flat-pack is used up")
	assert_eq(InventoryManager.held_location(), "", "hands are empty")
	var root := game.map.find_child(shelves[0], true, false) as Node2D
	assert_true(root != null, "the shelf stands in the store")
	var picker: CategoryPicker = game.get_node("UI/CategoryPicker")
	assert_true(picker.is_open(), "the category field opens")
	var index := picker.get_option_names().find("Stationery")
	assert_true(index >= 0, "Stationery is an option")
	picker.toggle_list()
	picker.choose(index)
	await wait_frames(2)
	assert_eq(InventoryManager.get_shelf_category(shelves[0]), "stationery", "category set")
	assert_false(game.player.input_locked, "free to move again")
	# It stocks like any shelf, one item per E.
	InventoryManager.move("rack_a", C, "ballpoint_pen", 3)
	game.player.global_position = root.global_position + Vector2(0, 22)
	game.player.set_facing("up")
	await wait_physics(3)
	assert_eq(game.player.detector.current_target, root.get_node("Shelf"), "facing the new shelf")
	press_action("interact")
	await wait_frames(2)
	assert_eq(InventoryManager.total_units(shelves[0]), 1, "one item stocked")


func test_cancelling_keeps_the_flat_pack() -> void:
	var box_id := await _buy_and_hold("tier_shelf_small")
	await _stand_in_open_floor()
	press_action("interact")
	await wait_frames(2)
	assert_true(game.placer.is_active(), "placing")
	press_action("pause")
	await wait_frames(3)
	assert_false(game.placer.is_active(), "cancelled")
	assert_eq(InventoryManager.get_bought_shelves().size(), 0, "no shelf left behind")
	assert_eq(game.map.find_child("BoughtShelves", true, false).get_child_count(), 0, "no node left behind")
	assert_eq(InventoryManager.get_hand(InventoryManager.selected_hand)["box"], box_id, "still holding the flat-pack")
	assert_false(game.player.input_locked, "free to move")


func test_a_flat_pack_outside_the_store_is_put_down_like_a_box() -> void:
	var box_id := await _buy_and_hold("tier_shelf_small")
	await game.change_map("central_town", "from_store")
	await wait_physics(3)
	assert_eq(game.carrying._marker.label, "E Put down", "outside it is just put down")
	game.carrying.drop_selected()
	await wait_frames(2)
	assert_true(InventoryManager.has_location(box_id), "the flat-pack still exists")
	assert_eq(InventoryManager.get_box_map(box_id), "central_town", "on the street")
	assert_eq(InventoryManager.get_bought_shelves().size(), 0, "no shelf was made")


func test_bought_shelves_survive_save_and_load() -> void:
	await _buy_and_hold("tier_shelf_medium")
	await _stand_in_open_floor()
	press_action("interact")
	await wait_frames(2)
	assert_true(_find_valid_spot(), "found a free spot")
	var cell: Vector2i = game.placer.cell
	press_action("interact")
	await wait_frames(2)
	var picker: CategoryPicker = game.get_node("UI/CategoryPicker")
	picker.cancel()
	await wait_frames(2)
	var id := InventoryManager.get_bought_shelves()[0]
	InventoryManager.set_shelf_name(id, "Little Shelf")
	InventoryManager.move("rack_a", C, "ballpoint_pen", 5)
	InventoryManager.move(C, id, "ballpoint_pen", 5)
	assert_eq(SaveManager.save_game(), OK, "saved")
	InventoryManager.reset_to_starter()
	StoreManager.reset_to_starter()
	assert_eq(InventoryManager.get_bought_shelves().size(), 0, "reset clears it")
	assert_eq(SaveManager.load_game(), OK, "loaded")
	assert_eq(InventoryManager.get_bought_shelves(), [id] as Array[String], "the shelf is back")
	assert_eq(InventoryManager.get_shelf_furniture_kind(id), "tier_shelf_medium", "same kind")
	assert_eq(int(InventoryManager.get_shelf_info(id)["capacity"]), 16, "same size")
	assert_eq(InventoryManager.count(id, "ballpoint_pen"), 5, "same stock")
	assert_eq(InventoryManager.get_shelf_name(id), "Little Shelf", "same name")
	assert_eq(StoreManager.get_furniture_placement(id).get("cell"), cell, "same spot")
	await game.change_map("central_town", "from_store")
	await game.change_map("corner_stop", "entrance")
	await wait_physics(2)
	var root := game.map.find_child(id, true, false) as Node2D
	assert_true(root != null, "spawned again in the store")
	assert_eq((root.get_node("Furniture") as Furniture).cell, cell, "where it was left")
	assert_eq(InventoryManager.add_bought_shelf("tier_shelf_small"), "shelf_bought_%d" % (int(id.trim_prefix("shelf_bought_")) + 1),
		"new ids don't reuse saved ones")


func test_built_in_shelves_stay_movable() -> void:
	await game.change_map("corner_stop", "entrance")
	await wait_physics(2)
	for name in ["SnackShelfA", "FridgeTea", "DisplayRackA"]:
		var root: Node = game.map.find_child(name, true, false)
		if root == null:
			continue
		assert_true(root.get_node_or_null("Furniture") != null, "%s is movable" % name)


func test_henrik_sells_the_three_shelves() -> void:
	# Henrik sells from the counter of his workshop on Market Street (world map Stage A).
	await game.change_map("dahl_woodworks", "counter")
	await wait_physics(3)
	assert_true(game.map.find_child("HenrikDahl", true, false) != null, "Henrik is in his workshop")
	var counter := game.map.find_child("Counter", true, false) as Node2D
	var shop := counter.get_node("Shop") as FurnitureShop
	assert_eq(game.player.detector.current_target, shop, "facing his counter")
	assert_eq(game.prompt.label.text, "Shop", "prompt says Shop")
	press_action("interact")
	await wait_frames(2)
	assert_true(game.stocking.is_open(), "shop open")
	var shop_screen: ShopScreen = game.get_node("UI/ShopScreen")
	assert_true(shop_screen.is_open(), "as the shop screen")
	var rows: Array = shop_screen.get_rows()
	var kinds: Array = []
	var buy_index := -1
	for i in rows.size():
		if rows[i].has("kind"):
			kinds.append(str(rows[i]["kind"]))
			if str(rows[i]["kind"]) == "tier_shelf_small":
				buy_index = i
	assert_eq(kinds, ["tier_shelf_small", "tier_shelf_medium", "tier_shelf_large"], "three sizes for sale")
	assert_eq(str(rows[buy_index]["text"]), "Small shelf  (8 items)", "named with how much it holds")
	var funds := StoreManager.business_funds
	shop_screen.press_row(buy_index)
	await wait_frames(2)
	assert_eq(StoreManager.business_funds, funds - StoreManager.get_furniture_price("tier_shelf_small"), "paid")
	assert_eq(StoreManager.pending_furniture, ["tier_shelf_small"], "on the way")
	game.stocking.close()
	await wait_frames(2)
	assert_false(game.player.input_locked, "free to move after closing")


func test_the_customer_side_of_the_counter_stays_clear() -> void:
	await game.change_map("corner_stop", "entrance")
	await wait_physics(2)
	var floor := StoreFloor.for_map(game.map)
	var f := game.map.find_child("SnackShelfA", true, false).get_node("Furniture") as Furniture
	for x in range(11, 17):
		assert_eq(floor.check(f, Vector2i(x, 13), "front"), "This spot has to stay clear.", "no shelf in front of the counter at %d" % x)
