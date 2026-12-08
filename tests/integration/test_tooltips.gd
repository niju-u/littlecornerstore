extends TestCase
## Item tooltips (CLAUDE.md section 4B, stage 7): one tooltip for hotbar slots, menu rows
## (mouse or keyboard), delivery boxes and shelf products; it shows name, category,
## subcategory, description, quantity and prices, and never covers what it describes.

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


func _tip() -> ItemTooltip:
	return game.get_node("UI/ItemTooltip") as ItemTooltip


func _tips() -> TooltipController:
	return game.get_node("Tooltips") as TooltipController


func _box_id_with(product_id: String) -> String:
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.count(box_id, product_id) > 0:
			return box_id
	return ""


func test_describes_a_product_fully() -> void:
	var lines := ItemTooltip.describe("potato_chips", {"qty": 12})
	assert_true(lines.has("Quantity: 12"), "quantity")
	assert_true(lines.has("Purchase price: %s" % Money.format(ProductDatabase.get_cost("potato_chips"))), "purchase price")
	assert_true(lines.has("Selling price: %s" % Money.format(ProductDatabase.get_price("potato_chips"))), "selling price")
	assert_true(lines.has("Storage: %s" % ProductDatabase.get_storage_name("ambient")), "storage")
	assert_true(ItemTooltip.describe("melon_bread").has("Best before: 3 days"), "expiry for perishables")
	_tip().show_item("potato_chips", Rect2(300, 200, 20, 20))
	assert_eq(_tip().get_category_text(), "Snacks > Chips", "category and subcategory")
	assert_true(_tip().visible, "shown")


## The first show used to measure the wrapped description before it had a width, one
## letter per line, so the tooltip ran the screen's full height.
func test_first_show_is_a_sensible_size() -> void:
	_tip().show_item("choco_cookies", Rect2(300, 300, 20, 20))
	await wait_frames(2)
	assert_true(_tip().size.y < 140.0, "short (was %d)" % _tip().size.y)
	assert_true(_tip().size.x <= ItemTooltip.WIDTH + 1, "its set width")
	assert_true(_tip().position.y >= 0.0, "on screen")


func test_hotbar_hover_and_keys_show_the_slot() -> void:
	var box := _box_id_with("green_tea")
	InventoryManager.pick_up_box(box)  # slot 1
	var hotbar: Hotbar = game.get_node("UI/Hotbar")
	hotbar.slot_hovered.emit(0)
	await wait_frames(1)
	assert_eq(_tips().source, "hotbar", "hotbar tooltip")
	assert_eq(_tip().product_id, "green_tea", "tea")
	assert_true(_tip().get_details_text().begins_with("Delivery box (closed)"), "says it's a whole box")
	var slot := hotbar.get_slot_rect(0)
	slot.position += hotbar.get_global_rect().position
	assert_false(_tip().get_global_rect().intersects(slot), "doesn't cover the slot")
	hotbar.slot_hovered.emit(-1)
	await wait_frames(1)
	assert_false(_tip().visible, "gone when the mouse leaves")
	# Keyboard: selecting a slot shows it briefly.
	InventoryManager.select_hand(1)
	InventoryManager.select_hand(0)
	await wait_frames(1)
	assert_eq(_tips().source, "key", "key tooltip")
	assert_eq(_tip().product_id, "green_tea", "for the chosen slot")


func test_menu_rows_show_their_product() -> void:
	var rack := game.map.find_child("StorageRackA", true, false).get_node("Rack") as StorageRack
	assert_true(game.stocking.try_open(rack, game.player), "rack view")
	await wait_frames(1)
	var view: ShelfView = game.get_node("UI/ShelfView")
	view._set_hover(0)
	await wait_frames(1)
	assert_eq(_tips().source, "view", "the hovered slot has a tooltip")
	assert_eq(_tip().product_id, str(view.get_slot_contents()[0]["product"]), "for that product")
	assert_true(_tip().get_details_text().contains("Quantity: 10"), "how many are stored")
	game.stocking.close()
	await wait_frames(1)
	assert_false(_tip().visible, "closed with the menu")


func test_order_menu_rows_have_tooltips() -> void:
	var terminal := game.map.find_child("OrderTerminal", true, false).get_node("Terminal") as OrderTerminal
	game.stocking.try_open(terminal, game.player)
	await wait_frames(1)
	var shop: ShopScreen = game.get_node("UI/ShopScreen")
	var rows := shop.get_rows()
	var index := -1
	for i in rows.size():
		if rows[i].has("product"):
			index = i
			break
	shop.list.row_hovered.emit(index)
	await wait_frames(1)
	assert_eq(_tips().source, "view", "the shop row has a tooltip")
	assert_eq(_tip().product_id, str(rows[index]["product"]), "order rows explain the product")
	game.stocking.close()


func test_world_boxes_and_shelves_under_the_mouse() -> void:
	var box_id := _box_id_with("cup_noodles")
	var box := (game.map.find_child("DeliveryArea", true, false) as DeliveryArea).get_box_node(box_id)
	var shelf := game.map.find_child("SnackShelfA", true, false).get_node("Shelf") as Shelf
	var chips := _box_id_with("potato_chips")
	InventoryManager.open_box(chips)
	InventoryManager.move(chips, "shelf_snacks_a", "potato_chips", 6)
	var hit := shelf.product_at(shelf.get_slot_global_position(0))
	assert_eq(hit.get("product"), "potato_chips", "shelf knows what's drawn where")
	assert_eq(int(hit.get("qty")), 6, "and how many")
	assert_true(shelf.product_at(shelf.global_position + Vector2(0, 40)).is_empty(), "nothing below the shelf")
	assert_true(box != null, "box node")
