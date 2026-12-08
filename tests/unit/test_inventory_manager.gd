extends TestCase
## Unit tests for InventoryManager, the stock ledger (CLAUDE.md section 4A, acceptance tests).

const C := InventoryManager.CARRIED


func before_each() -> void:
	InventoryManager.reset_to_starter()


func after_each() -> void:
	InventoryManager.reset_to_starter()


func _box_with(product_id: String) -> String:
	for id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.count(id, product_id) > 0:
			return id
	return ""


func _everything() -> Dictionary:
	var totals := {}
	for pid in ProductDatabase.get_ids():
		totals[pid] = InventoryManager.total_in_store(pid)
	return totals


func test_new_game_starter_stock() -> void:
	assert_eq(InventoryManager.get_location_ids(InventoryManager.KIND_BOX).size(), 6, "six starter boxes")
	for id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		assert_false(InventoryManager.is_box_open(id), "boxes arrive closed")
	assert_eq(InventoryManager.count("rack_a", "ballpoint_pen"), 10, "pens in storage")
	assert_eq(InventoryManager.count("rack_b", "mineral_water"), 8, "water in storage")
	assert_eq(InventoryManager.carried_total(), 0, "empty hands")
	assert_eq(InventoryManager.total_units("shelf_snacks_a"), 0, "shelves start empty")


func test_closed_box_must_be_opened_first() -> void:
	var box := _box_with("green_tea")
	assert_eq(InventoryManager.can_move(box, C, "green_tea", 1), "Open the box first.", "closed refuses")
	assert_false(InventoryManager.move(box, C, "green_tea", 1), "move refused")
	assert_true(InventoryManager.open_box(box), "opened")
	assert_true(InventoryManager.move(box, C, "green_tea", 3), "now it works")
	assert_eq(InventoryManager.count(C, "green_tea"), 3, "carrying three")
	assert_eq(InventoryManager.count(box, "green_tea"), 9, "nine left in the box")


func test_carry_limit_and_max_stack() -> void:
	var tea := _box_with("green_tea")
	var chips := _box_with("potato_chips")
	InventoryManager.open_box(tea)
	InventoryManager.open_box(chips)
	assert_eq(InventoryManager.max_movable(tea, C, "green_tea"), 12, "can carry a full case")
	assert_true(InventoryManager.move(tea, C, "green_tea", 8), "carry 8")
	assert_eq(InventoryManager.max_movable(chips, C, "potato_chips"), InventoryManager.carry_limit - 8, "limited by total")
	assert_false(InventoryManager.move(chips, C, "potato_chips", 5), "over the carry limit refused")
	assert_eq(InventoryManager.count(C, "potato_chips"), 0, "nothing changed on refusal")
	assert_true(InventoryManager.move(chips, C, "potato_chips", 4), "fill to the limit")
	assert_eq(InventoryManager.carried_total(), InventoryManager.carry_limit, "hands full")
	assert_ne(InventoryManager.can_move(chips, C, "potato_chips", 1), "", "full hands refuse more")


func test_compatible_products_only() -> void:
	var chips := _box_with("potato_chips")
	InventoryManager.open_box(chips)
	InventoryManager.move(chips, C, "potato_chips", 6)
	assert_ne(InventoryManager.can_move(C, "fridge_tea", "potato_chips", 1), "", "chips don't go in a drink fridge")
	assert_false(InventoryManager.move(C, "fridge_tea", "potato_chips", 1), "refused")
	assert_true(InventoryManager.move(C, "shelf_snacks_a", "potato_chips", 6), "chips on a snack shelf")
	assert_eq(InventoryManager.total_units("fridge_tea"), 0, "fridge untouched")


func test_broken_fridge_refuses_stock() -> void:
	var tea := _box_with("green_tea")
	InventoryManager.open_box(tea)
	InventoryManager.move(tea, C, "green_tea", 4)
	assert_eq(InventoryManager.can_move(C, "fridge_broken", "green_tea", 1), "This one is out of order.", "broken")
	assert_false(InventoryManager.move(C, "fridge_broken", "green_tea", 1), "refused")


func test_shelf_capacity_is_respected() -> void:
	var tea := _box_with("green_tea")
	InventoryManager.open_box(tea)
	InventoryManager.move(tea, C, "green_tea", 12)
	var info := InventoryManager.get_shelf_info("fridge_tea")
	assert_eq(int(info["capacity"]), 12, "3 spaces x 4")
	assert_false(InventoryManager.move(C, "fridge_tea", "green_tea", 5, 0), "a space holds only 4")
	assert_true(InventoryManager.move(C, "fridge_tea", "green_tea", 4, 0), "fill space 1")
	assert_true(InventoryManager.move(C, "fridge_tea", "green_tea", 6), "spreads over spaces 2 and 3")
	assert_eq(InventoryManager.max_movable(C, "fridge_tea", "green_tea"), 2, "two more fit")
	assert_false(InventoryManager.move(C, "fridge_tea", "green_tea", 3), "three don't: nothing moves")
	assert_eq(InventoryManager.total_units("fridge_tea"), 10, "unchanged after refusal")
	assert_true(InventoryManager.move(C, "fridge_tea", "green_tea", 2), "fill the rest")
	assert_eq(InventoryManager.total_units("fridge_tea"), 12, "fridge full")
	var soda := _box_with("fizz_soda")
	InventoryManager.open_box(soda)
	InventoryManager.move(soda, C, "fizz_soda", 1)
	assert_ne(InventoryManager.can_move(C, "fridge_tea", "fizz_soda", 1), "", "a full shelf takes nothing more")


func test_one_product_per_space() -> void:
	var tea := _box_with("green_tea")
	var soda := _box_with("fizz_soda")
	InventoryManager.open_box(tea)
	InventoryManager.open_box(soda)
	InventoryManager.move(tea, C, "green_tea", 2)
	InventoryManager.move(soda, C, "fizz_soda", 2)
	assert_true(InventoryManager.move(C, "fridge_tea", "green_tea", 2, 0), "tea in space 1")
	assert_false(InventoryManager.move(C, "fridge_tea", "fizz_soda", 1, 0), "no soda in the tea space")
	assert_true(InventoryManager.move(C, "fridge_tea", "fizz_soda", 2), "soda goes to an empty space")
	var slots := InventoryManager.get_shelf_slots("fridge_tea")
	assert_eq(slots[0]["product"], "green_tea", "space 1 tea")
	assert_eq(slots[1]["product"], "fizz_soda", "space 2 soda")


func test_emptied_box_stays_and_can_be_refilled() -> void:
	var tissues := _box_with("tissue_box")
	InventoryManager.open_box(tissues)
	assert_true(InventoryManager.move(tissues, C, "tissue_box", 6), "take everything")
	assert_true(InventoryManager.has_location(tissues), "the empty box stays")
	assert_eq(InventoryManager.get_location_ids(InventoryManager.KIND_BOX).size(), 6, "still six boxes")
	assert_true(InventoryManager.move(C, tissues, "tissue_box", 2), "a floor box takes stock back")
	assert_eq(InventoryManager.count(tissues, "tissue_box"), 2, "two back in")
	var saved := InventoryManager.to_dict()
	InventoryManager.reset_to_starter()
	assert_true(InventoryManager.from_dict(saved), "loads")
	InventoryManager.move(tissues, C, "tissue_box", 2)
	var again := InventoryManager.to_dict()
	assert_true(InventoryManager.from_dict(again), "an empty floor box loads too")
	assert_true(InventoryManager.has_location(tissues), "and is kept")


func test_stock_is_never_created_or_lost() -> void:
	var before := _everything()
	var tea := _box_with("green_tea")
	InventoryManager.open_box(tea)
	InventoryManager.move(tea, C, "green_tea", 10)
	InventoryManager.move(C, "fridge_tea", "green_tea", 4)
	InventoryManager.move(C, "rack_a", "green_tea", 3)
	InventoryManager.move(C, "fridge_tea", "green_tea", 99)  # refused
	InventoryManager.move("fridge_tea", C, "green_tea", 2)
	InventoryManager.move("rack_a", C, "ballpoint_pen", 5)
	InventoryManager.move(C, "shelf_household", "ballpoint_pen", 5)
	assert_eq(_everything(), before, "every unit is still somewhere")


func test_customers_take_from_shelves_only_when_stocked() -> void:
	assert_eq(InventoryManager.take_for_customer("shelf_snacks_a", "potato_chips", 2, "basket_test"), 0, "empty shelf gives nothing")
	var chips := _box_with("potato_chips")
	InventoryManager.open_box(chips)
	InventoryManager.move(chips, C, "potato_chips", 5)
	InventoryManager.move(C, "shelf_snacks_a", "potato_chips", 5)
	assert_eq(InventoryManager.take_for_customer("shelf_snacks_a", "potato_chips", 2, "basket_test"), 2, "took two")
	assert_eq(InventoryManager.count("shelf_snacks_a", "potato_chips"), 3, "shelf reduced")
	assert_eq(InventoryManager.take_for_customer("shelf_snacks_a", "potato_chips", 9, "basket_test"), 3, "only what's left")
	assert_eq(InventoryManager.total_units("shelf_snacks_a"), 0, "shelf empty")
	assert_eq(InventoryManager.clear_basket("basket_test")[0]["qty"], 5, "basket held five")
	# Restocking after customers bought everything.
	InventoryManager.move(chips, C, "potato_chips", 4)
	assert_true(InventoryManager.move(C, "shelf_snacks_a", "potato_chips", 4), "restocked")
	assert_eq(InventoryManager.count("shelf_snacks_a", "potato_chips"), 4, "back on the shelf")


func test_save_round_trip() -> void:
	var tea := _box_with("green_tea")
	InventoryManager.open_box(tea)
	InventoryManager.move(tea, C, "green_tea", 9)
	InventoryManager.move(C, "fridge_tea", "green_tea", 6)
	InventoryManager.move("rack_b", C, "mineral_water", 2)
	var saved := JSON.parse_string(JSON.stringify(InventoryManager.to_dict())) as Dictionary
	InventoryManager.reset_to_starter()
	assert_true(InventoryManager.from_dict(saved), "loads")
	assert_eq(InventoryManager.count(tea, "green_tea"), 3, "box contents")
	assert_true(InventoryManager.is_box_open(tea), "box still open")
	assert_eq(InventoryManager.count("fridge_tea", "green_tea"), 6, "shelf contents")
	assert_eq(InventoryManager.count(C, "green_tea"), 3, "carried tea")
	assert_eq(InventoryManager.count(C, "mineral_water"), 2, "carried water")
	assert_eq(InventoryManager.count("rack_b", "mineral_water"), 6, "storage contents")
	assert_eq(InventoryManager.get_location_ids(InventoryManager.KIND_BOX).size(), 6, "no boxes duplicated")
	var new_box := InventoryManager.add_delivery_box("milk_tea", 12)
	assert_false(new_box in [tea], "new box ids never clash with loaded ones")


func test_bad_save_data_changes_nothing() -> void:
	var tea := _box_with("green_tea")
	InventoryManager.open_box(tea)
	InventoryManager.move(tea, C, "green_tea", 2)
	var before := InventoryManager.to_dict()
	for bad: Dictionary in [{}, {"shelves": [], "storage": {}, "boxes": [], "carried": [], "next_box": 1},
			{"shelves": {}, "storage": {}, "boxes": [{"id": 3}], "carried": [], "next_box": 1},
			{"shelves": {}, "storage": {}, "boxes": [], "carried": [{"product": "green_tea", "qty": -4}], "next_box": 1}]:
		assert_false(InventoryManager.from_dict(bad), "rejected: %s" % bad)
	assert_eq(InventoryManager.to_dict(), before, "state unchanged")


func test_unknown_saved_products_are_skipped() -> void:
	var data := InventoryManager.to_dict()
	data["hands"][0] = [{"product": "discontinued_thing", "qty": 3}]
	data["hands"][1] = [{"product": "green_tea", "qty": 2}]
	assert_true(InventoryManager.from_dict(data), "still loads")
	assert_eq(InventoryManager.carried_total(), 2, "only known products kept")
