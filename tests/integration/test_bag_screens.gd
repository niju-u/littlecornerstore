extends TestCase
## Integration tests for the bag, storage and shop screens (the user's request,
## 2026-12-07): the bag is three rows of nine with the hotbar on top (rows 2-3 locked),
## items move with the mouse cursor, shift-clicks send stacks across, shops show the bag
## at the bottom right and buy things back, and the category field sits by its shelf.

const C := InventoryManager.CARRIED
const L := MOUSE_BUTTON_LEFT
const R := MOUSE_BUTTON_RIGHT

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
	game.stocking.close()
	game.inventory_screen.close()
	await free_node(game)
	game = null
	restore_save_dir()
	GameState.new_game()
	GameState.end_session()


func _box_with(product_id: String) -> String:
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.count(box_id, product_id) > 0:
			InventoryManager.open_box(box_id)
			return box_id
	fail("no box with %s" % product_id)
	return ""


func _carry(product_id: String, qty: int) -> void:
	assert_true(InventoryManager.move(_box_with(product_id), C, product_id, qty), "carrying %d %s" % [qty, product_id])


func _rack() -> StorageRack:
	return game.map.find_child("StorageRackA", true, false).get_node("Rack") as StorageRack


func _shelf(node_name: String) -> Shelf:
	return game.map.find_child(node_name, true, false).get_node("Shelf") as Shelf


# ================================================================ the bag
func test_i_opens_the_bag_with_two_locked_rows() -> void:
	var bag: InventoryScreen = game.inventory_screen
	press_action("inventory")
	await wait_frames(2)
	assert_true(bag.is_open(), "I opens the bag")
	assert_true(game.player.input_locked, "the player stands still")
	assert_eq(bag.bag_grid.slot_count(), 27, "three rows of nine")
	assert_true(bag.bag_grid.numbered, "the top row is numbered like the hotbar")
	assert_eq(bag.bag_grid.locked_from, 9, "rows 2 and 3 are locked")
	assert_true(bag.bag_grid.is_locked(9) and not bag.bag_grid.is_locked(8), "locked from the second row")
	press_action("inventory")
	await wait_frames(2)
	assert_false(bag.is_open(), "I closes it again")
	assert_false(game.player.input_locked, "free to move")


func test_move_a_stack_around_the_bag_with_the_cursor() -> void:
	_carry("potato_chips", 5)
	var bag: InventoryScreen = game.inventory_screen
	game.open_inventory()
	await wait_frames(1)
	var from := -1
	for i in 9:
		if InventoryManager.count(InventoryManager.hand_id(i), "potato_chips") > 0:
			from = i
	bag.bag_grid.slot_pressed.emit(from, L, false)
	assert_eq(int(bag.cursor["qty"]), 5, "the whole stack is on the cursor")
	assert_eq(InventoryManager.count(InventoryManager.hand_id(from), "potato_chips"), 5, "but still in its slot until dropped")
	assert_true(bag.bag_grid.get_item(from).is_empty(), "the slot looks empty meanwhile")
	bag.bag_grid.slot_pressed.emit(7, L, false)
	assert_true(bag.cursor.is_empty(), "dropped")
	assert_eq(InventoryManager.count(InventoryManager.hand_id(7), "potato_chips"), 5, "now in slot 8")
	assert_eq(InventoryManager.carried_total(), 5, "nothing made or lost")
	# Half a stack, then one more with a right click, then drop one.
	bag.bag_grid.slot_pressed.emit(7, R, true)
	assert_eq(int(bag.cursor["qty"]), 3, "shift + right click takes half (rounded up)")
	bag.bag_grid.slot_pressed.emit(7, R, false)
	assert_eq(int(bag.cursor["qty"]), 4, "right click on the same slot takes one more")
	bag.bag_grid.slot_pressed.emit(2, R, false)
	assert_eq(InventoryManager.count(InventoryManager.hand_id(2), "potato_chips"), 1, "right click drops one")
	assert_eq(int(bag.cursor["qty"]), 3, "three still on the cursor")
	bag.bag_grid.slot_pressed.emit(9, L, false)
	assert_eq(int(bag.cursor["qty"]), 3, "a locked slot takes nothing")
	bag.close()
	assert_eq(InventoryManager.count(InventoryManager.hand_id(7), "potato_chips"), 4, "closing puts the cursor's items back")
	assert_eq(InventoryManager.carried_total(), 5, "still five")


func test_different_things_swap_places() -> void:
	_carry("potato_chips", 2)
	InventoryManager.select_hand(3)
	var tea := _box_with("green_tea")
	InventoryManager.pick_up_box(tea)
	var chips_slot := 0
	assert_eq(InventoryManager.get_box_slot(tea), 3, "the tea box is in slot 4")
	var bag: InventoryScreen = game.inventory_screen
	game.open_inventory()
	await wait_frames(1)
	bag.bag_grid.slot_pressed.emit(3, L, false)
	assert_eq(str(bag.cursor["box"]), tea, "a whole box goes on the cursor")
	bag.bag_grid.slot_pressed.emit(chips_slot, L, false)
	assert_eq(InventoryManager.get_box_slot(tea), chips_slot, "the box moved to slot 1")
	assert_eq(InventoryManager.count(InventoryManager.hand_id(3), "potato_chips"), 2, "the chips went to slot 4")


func test_ledger_moves_inside_the_bag_ignore_the_carry_limit() -> void:
	_carry("potato_chips", 6)
	_carry("cup_noodles", 6)
	assert_eq(InventoryManager.carried_total(), 12, "hands full")
	var chips := InventoryManager.hand_id(0)
	assert_eq(InventoryManager.can_move(chips, InventoryManager.hand_id(5), "potato_chips", 6), "", "rearranging is fine when full")
	assert_true(InventoryManager.swap_hands(0, 1), "swap")
	assert_eq(InventoryManager.count(InventoryManager.hand_id(1), "potato_chips"), 6, "swapped")
	assert_true(InventoryManager.remove_units(InventoryManager.hand_id(1), "potato_chips", 2), "units can be taken out of the game")
	assert_eq(InventoryManager.total_in_store("potato_chips"), 10, "two gone")
	assert_false(InventoryManager.remove_units(InventoryManager.hand_id(1), "potato_chips", 9), "not more than there are")


# ================================================================ storage
func test_storage_screen_cursor_and_shortcuts() -> void:
	var view: ShelfView = game.get_node("UI/ShelfView")
	assert_true(game.stocking.try_view(_rack(), game.player), "the rack opens")
	await wait_frames(1)
	assert_true(view.bag_grid != null and view.bag_grid.is_visible_in_tree(), "the bag is shown under it")
	var pens := view.get_slot_contents().map(func(c: Dictionary) -> String: return str(c["product"])).find("ballpoint_pen")
	view.store_grid.slot_pressed.emit(pens, L, false)
	assert_eq(int(view.cursor["qty"]), 10, "all the pens on the cursor")
	view.bag_grid.slot_pressed.emit(4, L, false)
	assert_eq(InventoryManager.count(InventoryManager.hand_id(4), "ballpoint_pen"), 10, "dropped into bag slot 5")
	assert_eq(InventoryManager.count("rack_a", "ballpoint_pen"), 0, "off the rack")
	view.bag_grid.slot_pressed.emit(4, R, false)
	assert_eq(InventoryManager.count("rack_a", "ballpoint_pen"), 1, "a right click in the bag sends one in")
	view.bag_grid.slot_pressed.emit(4, L, true)
	assert_eq(InventoryManager.count("rack_a", "ballpoint_pen"), 10, "shift + left click sends the stack")
	var soap := view.get_slot_contents().map(func(c: Dictionary) -> String: return str(c["product"])).find("hand_soap")
	view.store_grid.slot_pressed.emit(soap, L, true)
	assert_eq(InventoryManager.count(C, "hand_soap"), 6, "shift + left click on the rack takes the stack")
	# Carry limit: 12 at most.
	pens = view.get_slot_contents().map(func(c: Dictionary) -> String: return str(c["product"])).find("ballpoint_pen")
	view.store_grid.slot_pressed.emit(pens, L, false)
	view.bag_grid.slot_pressed.emit(6, L, false)
	assert_eq(InventoryManager.carried_total(), 12, "only up to the carry limit")
	assert_eq(int(view.cursor["qty"]), 4, "the rest stays on the cursor")
	view.close()
	assert_eq(InventoryManager.count("rack_a", "ballpoint_pen"), 4, "and goes back when the screen closes")
	assert_eq(InventoryManager.total_in_store("ballpoint_pen"), 10, "no pen made or lost")


func test_add_to_existing_stacks_and_shelf_rules() -> void:
	_carry("potato_chips", 4)
	InventoryManager.move(C, "shelf_snacks_a", "potato_chips", 1)
	_carry("cup_noodles", 3)
	var view: ShelfView = game.get_node("UI/ShelfView")
	game.stocking.try_view(_shelf("SnackShelfA"), game.player)
	await wait_frames(1)
	assert_eq(view.add_to_existing(), 3, "the chips join the chips on the shelf")
	assert_eq(InventoryManager.count("shelf_snacks_a", "potato_chips"), 4, "all four on the shelf")
	assert_eq(InventoryManager.count(C, "cup_noodles"), 3, "the noodles stay in the bag")
	view.close()
	# A snack shelf refuses pens, with the reason.
	InventoryManager.move("rack_a", C, "ballpoint_pen", 2)
	var refused: Array = []
	game.stocking.view_refused.connect(func(r: String) -> void: refused.append(r))
	game.stocking.try_view(_shelf("SnackShelfA"), game.player)
	await wait_frames(1)
	var pen_slot := -1
	for i in 9:
		if InventoryManager.count(InventoryManager.hand_id(i), "ballpoint_pen") > 0:
			pen_slot = i
	view.bag_grid.slot_pressed.emit(pen_slot, L, false)
	view.store_grid.slot_pressed.emit(5, L, false)
	assert_eq(InventoryManager.count("shelf_snacks_a", "ballpoint_pen"), 0, "no pens on the snack shelf")
	assert_false(refused.is_empty(), "the reason is shown")
	assert_false(view.cursor.is_empty(), "the pens stay on the cursor")


# ================================================================ shops
func test_order_terminal_shop_orders_and_buys_back() -> void:
	var terminal := game.map.find_child("OrderTerminal", true, false).get_node("Terminal") as OrderTerminal
	assert_true(game.stocking.try_open(terminal, game.player), "the terminal opens")
	await wait_frames(2)
	var shop: ShopScreen = game.get_node("UI/ShopScreen")
	assert_true(shop.is_open(), "as a shop screen")
	assert_true(shop.bag_grid.is_visible_in_tree(), "with the bag")
	assert_true(shop.bag_grid.get_global_rect().position.x > shop.list.get_global_rect().get_center().x, "at the bottom right")
	assert_true(shop.bag_grid.get_global_rect().position.y > shop.list.get_global_rect().end.y, "below the list")
	var tea := -1
	for i in shop.get_rows().size():
		if str(shop.get_rows()[i].get("product", "")) == "green_tea":
			tea = i
	for n in 5:
		shop.press_row(tea)
	shop.press_row(tea, R)
	assert_eq(game.stocking.get_cart(), {"green_tea": 4}, "left adds a case, right takes one off")
	var funds := StoreManager.business_funds
	shop._on_footer()
	assert_eq(StoreManager.business_funds, funds - int(StoreManager.quote("hanamori_wholesale", {"green_tea": 4})["total"]), "ordered")
	# Selling back: half the purchase price, into business funds.
	_carry("potato_chips", 5)
	var slot := 0
	var price := int(floor(ProductDatabase.get_cost("potato_chips") * 0.5))
	funds = StoreManager.business_funds
	var before := InventoryManager.total_in_store("potato_chips")
	shop.bag_grid.slot_pressed.emit(slot, R, false)
	assert_eq(StoreManager.business_funds, funds + price, "a right click sells one")
	shop.bag_grid.slot_pressed.emit(slot, L, false)
	assert_eq(StoreManager.business_funds, funds + price * 5, "a left click sells the stack")
	assert_eq(InventoryManager.total_in_store("potato_chips"), before - 5, "the chips are gone")
	# The fresh-food kitchen doesn't buy chips: a click just picks them up.
	_carry("potato_chips", 2)
	shop.set_tab(1)
	funds = StoreManager.business_funds
	shop.bag_grid.slot_pressed.emit(0, L, false)
	assert_eq(StoreManager.business_funds, funds, "not sold")
	assert_false(shop.cursor.is_empty(), "picked up instead")


func test_henrik_buys_back_a_flat_pack() -> void:
	StoreManager.business_funds = 5000
	assert_true(StoreManager.buy_furniture("tier_shelf_small"), "bought")
	StoreManager.deliver_pending()
	var flat := ""
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.is_flatpack(box_id):
			flat = box_id
	InventoryManager.select_hand(2)
	InventoryManager.pick_up_box(flat)
	await game.change_map("dahl_woodworks", "counter")
	await wait_physics(2)
	var counter: Node = game.map.find_child("Counter", true, false)
	assert_true(game.stocking.try_open(counter.get_node("Shop") as FurnitureShop, game.player), "his counter opens")
	var shop: ShopScreen = game.get_node("UI/ShopScreen")
	var funds := StoreManager.business_funds
	shop.bag_grid.slot_pressed.emit(2, L, false)
	assert_eq(StoreManager.business_funds, funds + StoreManager.get_furniture_price("tier_shelf_small") / 2, "half back")
	assert_false(InventoryManager.has_location(flat), "the flat-pack is gone")


# ================================================================ category field by the shelf
func test_category_field_sits_beside_the_placed_shelf() -> void:
	var rack: Node2D = game.map.find_child("DisplayRackA", true, false) as Node2D
	game.player.global_position = rack.global_position + Vector2(0, 22)
	game.player.set_facing("up")
	await wait_physics(3)
	var shelf := rack.get_node("Shelf") as Shelf
	assert_true(game.lift(shelf), "lifted")
	game.placer.move_by(Vector2i.RIGHT)
	game.placer.confirm()
	await wait_frames(3)
	var picker: CategoryPicker = game.get_node("UI/CategoryPicker")
	assert_true(picker.is_open(), "asks for the category")
	var shelf_rect := StockingManager.screen_rect_of(shelf)
	var field := picker.get_field_rect()
	var gap := minf(absf(field.position.x - shelf_rect.end.x), absf(shelf_rect.position.x - field.end.x))
	assert_true(gap <= 8.0, "right beside the shelf (gap %.0f)" % gap)
	assert_true(field.get_center().y > shelf_rect.position.y and field.get_center().y < shelf_rect.end.y, "level with it")
	picker.cancel()
