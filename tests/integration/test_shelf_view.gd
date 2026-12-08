extends TestCase
## Integration tests for the chest-style shelf view (the user's request, 2026-12-05): a tap
## of E with empty hands shows the shelf's category on top and one slot per space with
## the product's icon, count and name, and nothing else. F still opens the shelf's
## management panel, and holding stock E still stocks one item.

const C := InventoryManager.CARRIED

var game: Node
var view: ShelfView


func before_each() -> void:
	release_all_actions()
	use_test_save_dir()
	GameState.new_game()
	game = add_scene("res://scenes/main/game.tscn")
	await wait_physics(2)
	await game.change_map("corner_stop", "entrance")
	await wait_physics(2)
	view = game.get_node("UI/ShelfView")


func after_each() -> void:
	release_all_actions()
	game.stocking.close()
	await free_node(game)
	game = null
	restore_save_dir()
	GameState.new_game()
	GameState.end_session()


func _stock(product_id: String, shelf_id: String, qty: int) -> void:
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.count(box_id, product_id) >= qty:
			InventoryManager.open_box(box_id)
			InventoryManager.move(box_id, C, product_id, qty)
			InventoryManager.move(C, shelf_id, product_id, qty)
			return
	fail("no box with %d %s" % [qty, product_id])


func _face(node_name: String) -> void:
	var root := game.map.find_child(node_name, true, false) as Node2D
	game.player.global_position = root.global_position + Vector2(0, 22)
	game.player.set_facing("up")
	await wait_physics(3)


func _tap_e() -> void:
	press_action("interact")
	await wait_frames(2)


func test_a_tap_of_e_shows_whats_on_the_shelf() -> void:
	_stock("potato_chips", "shelf_snacks_a", 5)
	_stock("choco_cookies", "shelf_snacks_a", 3)
	await _face("SnackShelfA")
	assert_eq(game.prompt.label.text, "Open", "empty hands: E opens")
	await _tap_e()
	assert_true(view.is_open(), "the shelf view opens")
	assert_false(game.stocking.menu.is_open(), "not the list menu")
	assert_true(game.player.input_locked, "the player stays put")
	assert_eq(view.get_title(), "Snacks", "the category on top")
	var slots := view.get_slot_contents()
	assert_eq(slots.size(), InventoryManager.get_shelf_slots("shelf_snacks_a").size(), "one slot per space")
	assert_eq(slots[0], {"product": "potato_chips", "qty": 5, "name": ProductDatabase.get_product_name("potato_chips")}, "chips")
	assert_eq(slots[1], {"product": "choco_cookies", "qty": 3, "name": ProductDatabase.get_product_name("choco_cookies")}, "cookies")
	assert_eq(str(slots[2]["product"]), "", "an empty space")
	# No other text: just the title (names show when a slot is hovered).
	var texts: Array[String] = []
	for label in view.find_children("*", "Label", true, false):
		if (label as Label).text != "":
			texts.append((label as Label).text)
	assert_eq(texts, [view.get_title()], "only the category")
	await _tap_e()
	assert_false(view.is_open(), "E closes it")
	await wait_frames(1)
	assert_false(game.player.input_locked, "free to move again")


func test_titles() -> void:
	assert_eq(ShelfView.category_title("shelf_snacks_a"), "Mixed", "an empty mixed shelf")
	assert_true(InventoryManager.set_shelf_category("shelf_snacks_a", "household"), "category chosen")
	assert_eq(ShelfView.category_title("shelf_snacks_a"), ProductDatabase.get_category_name("household"), "the chosen category")
	InventoryManager.set_shelf_category("shelf_snacks_a", "")
	_stock("potato_chips", "shelf_snacks_a", 2)
	InventoryManager.move("rack_a", C, "ballpoint_pen", 2)
	if InventoryManager.can_move(C, "shelf_snacks_a", "ballpoint_pen", 2) == "":
		InventoryManager.move(C, "shelf_snacks_a", "ballpoint_pen", 2)
		assert_eq(ShelfView.category_title("shelf_snacks_a"), "Mixed", "two categories: Mixed")


func test_the_view_follows_the_shelf_and_shows_tooltips() -> void:
	_stock("potato_chips", "shelf_snacks_a", 4)
	await _face("SnackShelfA")
	await _tap_e()
	InventoryManager.move("shelf_snacks_a", "rack_a", "potato_chips", 1)
	await wait_frames(2)
	assert_eq(int(view.get_slot_contents()[0]["qty"]), 3, "the count updates")
	press_action("move_right")
	await wait_frames(3)
	assert_eq(game.get_node("Tooltips").source, "view", "the hovered slot shows the tooltip")
	assert_eq(game.player.global_position, game.map.find_child("SnackShelfA", true, false).global_position + Vector2(0, 22),
		"arrow keys don't walk")
	press_action("pause")
	await wait_frames(2)
	assert_false(view.is_open(), "Esc closes")
	assert_false(game.pause_menu.is_open(), "without the pause menu")
	assert_eq(game.get_node("Tooltips").source, "", "the tooltip goes away")


func test_f_still_opens_the_management_panel() -> void:
	_stock("potato_chips", "shelf_snacks_a", 4)
	await _face("SnackShelfA")
	press_action("manage")
	await wait_frames(2)
	assert_false(view.is_open(), "not the view")
	assert_true(game.stocking.menu.is_open(), "the panel")
	var texts: Array = game.stocking.menu.rows.map(func(r: Dictionary) -> String: return str(r.get("text")))
	assert_true(texts.has("Rename"), "rename is there")


func test_holding_stock_e_still_stocks_one() -> void:
	InventoryManager.move("rack_a", C, "ballpoint_pen", 2)
	await _face("HouseholdShelf")
	await _tap_e()
	assert_false(view.is_open(), "no view while holding stock")
	assert_eq(InventoryManager.count("shelf_household", "ballpoint_pen"), 1, "one item stocked")
