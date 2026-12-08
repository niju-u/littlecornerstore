extends TestCase
## Integration tests (Milestone 3, CLAUDE.md section 4A acceptance tests): opening boxes,
## picking up and carrying stock, physically stocking shelves, visible shelf counts,
## storage, ordering and deliveries, and saving/continuing with stock everywhere.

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


func _fixture(node_name: String) -> Node2D:
	return game.map.find_child(node_name, true, false) as Node2D


func _shelf(node_name: String) -> Shelf:
	return _fixture(node_name).get_node("Shelf") as Shelf


func _boxes() -> Array[Node]:
	return _fixture("DeliveryArea").get_children()


func _box_node_with(product_id: String) -> DeliveryBox:
	for node in _boxes():
		var box := node as DeliveryBox
		if box != null and not box.is_queued_for_deletion() and box.get_product_id() == product_id:
			return box
	return null


## Stands the player just below a fixture, facing it.
func _stand_below(node: Node2D, distance: float = 22.0) -> void:
	game.player.global_position = node.global_position + Vector2(0, distance)
	game.player.set_facing("up")
	await wait_physics(3)


## Chooses the first enabled-or-not menu row whose text matches.
func _select_row(text: String) -> Dictionary:
	var rows: Array = game.stocking.menu.rows
	for i in rows.size():
		if rows[i].get("text") == text:
			game.stocking.menu.select_row(i)
			return rows[i]
	fail("no menu row '%s'" % text)
	return {}


func _take_from_box(product_id: String, qty: int) -> void:
	var box := _box_node_with(product_id)
	InventoryManager.open_box(box.fixture_id)
	InventoryManager.move(box.fixture_id, C, product_id, qty)
	await wait_frames(1)


func test_starter_boxes_are_in_the_delivery_area() -> void:
	assert_eq(_boxes().size(), 6, "six box nodes")
	for node in _boxes():
		var box := node as DeliveryBox
		assert_true(InventoryManager.has_location(box.fixture_id), "box node shows a real box")
		assert_eq(box.get_prompt_text(), "Take", "a tap of E takes the product")
		assert_eq(box.get_secondary_prompt(), "Carry", "holding E carries the box")


func test_tap_e_takes_from_a_box_and_leaves_it() -> void:
	var box := _box_node_with("cup_noodles")
	await _stand_below(box, 18.0)
	assert_eq(game.player.detector.current_target, box, "facing the noodle box")
	press_action("interact")
	await wait_seconds(0.1)
	release_action("interact")
	await wait_frames(2)
	assert_true(InventoryManager.is_box_open(box.fixture_id), "box opened")
	assert_eq(InventoryManager.count(C, "cup_noodles"), 12, "picked up as many as can be carried")
	assert_eq(InventoryManager.count(box.fixture_id, "cup_noodles"), 0, "the box is empty")
	assert_true(InventoryManager.has_location(box.fixture_id), "and still there")
	assert_true(game.player.get_node("Carry").visible, "player holds the noodles")
	assert_false(game.stocking.is_open(), "no menu")
	assert_false(game.player.input_locked, "player can move straight away")


func test_stock_a_shelf_physically_and_see_it() -> void:
	var box_id := ""
	for id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.count(id, "potato_chips") > 0:
			box_id = id
	InventoryManager.pick_up_box(box_id)
	var shelf := _shelf("SnackShelfA")
	await _stand_below(_fixture("SnackShelfA"))
	assert_eq(game.player.detector.current_target, shelf, "facing the snack shelf")
	for i in 12:  # one per E: two spaces of six
		press_action("interact")
		await wait_frames(2)
	assert_false(game.stocking.is_open(), "no menu needed")
	assert_eq(InventoryManager.count("shelf_snacks_a", "potato_chips"), 12, "twelve on the shelf")
	assert_eq(InventoryManager.total_units(box_id), 0, "box empty")
	assert_eq(shelf.get_visible_unit_count(), 12, "twelve drawn")
	var slots := InventoryManager.get_shelf_slots("shelf_snacks_a")
	assert_eq([slots[0]["qty"], slots[1]["qty"], slots[2]["qty"]], [6, 6, 0], "two spaces full, one empty")
	# Customers (Milestone 4) take from it; the picture follows.
	InventoryManager.take_for_customer("shelf_snacks_a", "potato_chips", 5, "basket_t")
	InventoryManager.clear_basket("basket_t")
	assert_eq(shelf.get_visible_unit_count(), 7, "seven drawn after a purchase")


func test_shelf_panel_is_simple() -> void:
	await _take_from_box("potato_chips", 3)
	InventoryManager.move(C, "shelf_snacks_a", "potato_chips", 3)
	assert_true(game.stocking.try_open(_shelf("SnackShelfA"), game.player), "panel")
	var texts: Array = game.stocking.menu.rows.map(func(r: Dictionary) -> String: return str(r.get("text")))
	assert_true(texts.has("Rename"), "rename")
	assert_true(texts.has("Use suggested name"), "suggested name")
	assert_true(texts.has("Category: Mixed (Snacks, Bakery)"), "one category line")
	assert_false(texts.has("Stock from your crate"), "no stocking section: E stocks")
	assert_false(texts.has("Move"), "no Move: E lifts empty shelves")
	assert_true(texts.has("Salted Chips (take back)"), "take back rows")
	game.stocking.close()


func test_broken_fridge_only_shows_its_message() -> void:
	await _stand_below(_fixture("BrokenFridge"))
	press_action("interact")
	await wait_frames(2)
	assert_false(game.stocking.is_open(), "no stocking menu")
	assert_true(game.message_box.is_open(), "OUT OF ORDER message")


func test_storage_rack_take_and_put_away() -> void:
	var rack := _fixture("StorageRackA").get_node("Rack") as StorageRack
	assert_eq(rack.get_prompt_text(), "Take", "empty hands: E takes")
	assert_eq(game.stocking.take_out(rack, game.player), "", "a tap takes the first product")
	assert_eq(InventoryManager.count(C, "ballpoint_pen"), 10, "took the pens")
	assert_eq(rack.get_prompt_text(), "Put in", "holding stock: E puts in")
	assert_eq(game.stocking.stock_one(rack, game.player), "", "one back")
	assert_eq(InventoryManager.count("rack_a", "ballpoint_pen"), 1, "one pen on the rack")
	assert_eq(game.stocking.take_one(rack, game.player), "", "F takes one")
	InventoryManager.move(C, "rack_a", "ballpoint_pen", 10)
	await _take_from_box("tissue_box", 2)
	for i in 2:
		assert_eq(game.stocking.stock_one(rack, game.player), "", "tissues put away one by one")
	assert_eq(InventoryManager.count("rack_a", "tissue_box"), 2, "tissues stored")
	assert_true(game.stocking.try_open(rack, game.player), "F shows the rack")
	var view: ShelfView = game.get_node("UI/ShelfView")
	assert_true(view.is_open(), "as a chest view")
	var products: Array = view.get_slot_contents().map(func(c: Dictionary) -> String: return str(c["product"]))
	var sorted := products.duplicate()
	sorted.sort()
	assert_eq(sorted, ["ballpoint_pen", "hand_soap", "tissue_box"], "every product on it")
	view.take_slot(products.find("hand_soap"))
	assert_eq(InventoryManager.count(C, "hand_soap"), 6, "clicking a slot takes that product")
	game.stocking.close()


func test_order_arrives_as_boxes_next_visit() -> void:
	var terminal := _fixture("OrderTerminal").get_node("Terminal") as OrderTerminal
	assert_true(game.stocking.try_open(terminal, game.player), "terminal menu")
	game.stocking.close()
	var funds := StoreManager.business_funds
	assert_true(StoreManager.place_order("seaside_kitchen", {"salmon_onigiri": 1, "egg_sandwich": 1}), "ordered")
	assert_eq(_boxes().size(), 6, "not delivered while you watch")
	await game.change_map("central_town", "from_store")
	await game.change_map("corner_stop", "entrance")
	await wait_frames(2)
	assert_eq(_boxes().size(), 8, "two new boxes")
	assert_true(_box_node_with("salmon_onigiri") != null, "onigiri box")
	assert_eq(StoreManager.business_funds, funds - int(StoreManager.quote("seaside_kitchen", {"salmon_onigiri": 1, "egg_sandwich": 1})["total"]), "paid once")


func test_save_while_carrying_and_continue() -> void:
	await _take_from_box("green_tea", 12)
	InventoryManager.move(C, "fridge_tea", "green_tea", 5)
	var box_count := _boxes().size()
	assert_eq(game.save_game(), OK, "saved mid-stocking")
	await free_node(game)

	GameState.new_game()  # resets stock to the starter state
	assert_eq(InventoryManager.count("fridge_tea", "green_tea"), 0, "reset before loading")
	assert_eq(SaveManager.load_game(), OK, "continue")
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(3)
	assert_eq(game.map.map_id, "corner_stop", "back in the store")
	assert_eq(InventoryManager.count(C, "green_tea"), 7, "still carrying 7")
	assert_eq(InventoryManager.count("fridge_tea", "green_tea"), 5, "5 in the fridge")
	assert_eq(_shelf("FridgeTea").get_visible_unit_count(), 5, "5 drawn")
	assert_eq(_boxes().size(), box_count, "boxes not duplicated")
	assert_true(game.player.get_node("Carry").visible, "crate in hand after loading")


func test_rename_a_shelf_from_its_panel() -> void:
	var shelf := _shelf("SnackShelfB")
	await _stand_below(_fixture("SnackShelfB"))
	assert_eq(game.prompt.title_label.text, "Snacks and Bakery", "shelf name above the prompt")
	press_action("manage")  # F: the panel (E would lift this empty shelf)
	await wait_frames(2)
	assert_true(game.stocking.is_open(), "panel open")
	assert_eq(game.stocking.menu.get_selected_row().get("text"), "Rename", "Rename is first")
	game.stocking.menu.confirm_selected()
	await wait_frames(1)
	var prompt: TextPrompt = game.get_node("UI/TextPrompt")
	assert_true(prompt.is_open(), "name box open")
	press_action("pause")  # Esc cancels
	await wait_frames(2)
	assert_false(prompt.is_open(), "cancelled")
	assert_true(game.stocking.is_open(), "panel still open")
	assert_eq(InventoryManager.get_custom_shelf_name(shelf.fixture_id), "", "nothing renamed")
	game.stocking.menu.confirm_selected()
	prompt.set_text("Favorite Snacks")
	prompt.confirm()
	await wait_frames(1)
	assert_eq(InventoryManager.get_shelf_name(shelf.fixture_id), "Favorite Snacks", "renamed")
	assert_eq(game.stocking.menu._title.text, "Favorite Snacks", "panel title updated")
	game.stocking.close()
	await wait_frames(2)
	assert_eq(game.prompt.title_label.text, "Favorite Snacks", "new name above the prompt")
