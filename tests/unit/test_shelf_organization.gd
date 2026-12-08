extends TestCase
## Stage 2 of CLAUDE.md section 4B: shelf compatibility by category, subcategory and
## storage; suggested names; custom names that never change what a shelf accepts.

const C := InventoryManager.CARRIED


func before_each() -> void:
	InventoryManager.reset_to_starter()


func after_each() -> void:
	InventoryManager.reset_to_starter()


## Puts units straight on a shelf through the ledger (from a test delivery box).
func _stock(shelf_id: String, product_id: String, qty: int) -> bool:
	var box := InventoryManager.add_delivery_box(product_id, qty)
	InventoryManager.open_box(box)
	InventoryManager.move(box, C, product_id, qty)
	return InventoryManager.move(C, shelf_id, product_id, qty)


func test_suggested_names_follow_the_contents() -> void:
	assert_eq(InventoryManager.get_suggested_shelf_name("shelf_snacks_a"), "Snacks and Bakery", "empty: what it accepts")
	assert_eq(InventoryManager.get_suggested_shelf_name("candy_counter"), "Candy and Chocolate", "empty candy display")
	assert_true(_stock("shelf_snacks_a", "potato_chips", 3), "chips")
	assert_eq(InventoryManager.get_shelf_name("shelf_snacks_a"), "Chips", "one subcategory")
	assert_true(_stock("shelf_snacks_a", "choco_cookies", 3), "cookies")
	assert_eq(InventoryManager.get_shelf_name("shelf_snacks_a"), "Snacks", "two subcategories of one category")
	assert_true(_stock("shelf_snacks_a", "melon_bread", 2), "bread")
	assert_eq(InventoryManager.get_shelf_name("shelf_snacks_a"), "Snacks and Bakery", "two categories")
	assert_eq(InventoryManager.get_shelf_contents_categories("shelf_snacks_a"),
		{"snacks": ["chips", "biscuits_cookies"], "bakery": ["pastries"]}, "recognized categories")


func test_rename_and_restore() -> void:
	_stock("shelf_snacks_a", "potato_chips", 4)
	var accepts_before := ProductDatabase.get_shelf_type_accepts(InventoryManager.get_shelf_info("shelf_snacks_a")["type"])
	assert_true(InventoryManager.set_shelf_name("shelf_snacks_a", "Favorite Snacks"), "renamed")
	assert_eq(InventoryManager.get_shelf_name("shelf_snacks_a"), "Favorite Snacks", "custom name shown")
	assert_eq(InventoryManager.get_suggested_shelf_name("shelf_snacks_a"), "Chips", "suggestion still known")
	assert_eq(InventoryManager.count("shelf_snacks_a", "potato_chips"), 4, "contents untouched")
	assert_eq(ProductDatabase.get_shelf_type_accepts(InventoryManager.get_shelf_info("shelf_snacks_a")["type"]), accepts_before, "rules untouched")
	assert_true(_stock("shelf_snacks_a", "choco_cookies", 2), "still accepts other snacks")
	assert_false(_stock("shelf_snacks_a", "green_tea", 1), "a name can't make it accept drinks")
	InventoryManager.set_shelf_name("shelf_snacks_a", "Cold Drinks")
	assert_false(_stock("shelf_snacks_a", "green_tea", 1), "not even a drink-sounding name")
	assert_true(InventoryManager.reset_shelf_name("shelf_snacks_a"), "restored")
	assert_eq(InventoryManager.get_shelf_name("shelf_snacks_a"), "Snacks", "back to the suggestion")


func test_names_are_cleaned() -> void:
	InventoryManager.set_shelf_name("shelf_instant", "   Noodle   Heaven   ")
	assert_eq(InventoryManager.get_shelf_name("shelf_instant"), "Noodle Heaven", "trimmed and single-spaced")
	InventoryManager.set_shelf_name("shelf_instant", "Café ✨ Ramen")
	assert_eq(InventoryManager.get_custom_shelf_name("shelf_instant"), "Caf Ramen", "only characters the font has")
	InventoryManager.set_shelf_name("shelf_instant", "A very very long shelf name indeed")
	assert_true(InventoryManager.get_custom_shelf_name("shelf_instant").length() <= InventoryManager.MAX_SHELF_NAME, "length limit")
	InventoryManager.set_shelf_name("shelf_instant", "    ")
	assert_eq(InventoryManager.get_custom_shelf_name("shelf_instant"), "", "blank = suggested name")


func test_mixed_category_and_subcategory_shelves() -> void:
	assert_true(_stock("display_rack_a", "potato_chips", 2), "display rack takes snacks")
	assert_true(_stock("display_rack_a", "ballpoint_pen", 2), "and stationery")
	assert_false(_stock("display_rack_a", "tissue_box", 1), "but not household goods")
	assert_eq(InventoryManager.get_shelf_name("display_rack_a"), "Snacks and Stationery", "mixed suggestion")
	assert_true(_stock("candy_counter", "fruit_candy", 3), "candy display takes candy")
	assert_false(_stock("candy_counter", "potato_chips", 1), "but not other snacks")
	assert_eq(ProductDatabase.shelf_refusal("potato_chips", "candy_display"), "This shelf cannot hold this product.", "message")
	assert_true(_stock("fridge_tea", "salmon_onigiri", 2), "the fridge also takes fresh food")
	assert_true(_stock("fridge_tea", "milk_tea", 2), "and chilled drinks")
	assert_false(_stock("shelf_snacks_a", "salmon_onigiri", 1), "no onigiri on a snack shelf")


func test_storage_requirements_are_checked() -> void:
	var types := ProductDatabase.get_shelf_types()
	types["test_ambient_drinks"] = {"name": "Test", "categories": ["drinks"], "storage": ["ambient"]}
	assert_eq(ProductDatabase.shelf_refusal("green_tea", "test_ambient_drinks"), "", "room-temperature tea is fine")
	assert_true(ProductDatabase.shelf_refusal("milk_tea", "test_ambient_drinks").contains("chilled"), "milk tea needs cold")
	types.erase("test_ambient_drinks")


func test_full_shelf_message() -> void:
	assert_true(_stock("candy_counter", "fruit_candy", 12), "fill it")
	var box := InventoryManager.add_delivery_box("fruit_candy", 1)
	InventoryManager.open_box(box)
	InventoryManager.move(box, C, "fruit_candy", 1)
	assert_eq(InventoryManager.can_move(C, "candy_counter", "fruit_candy", 1), "This shelf is full.", "full message")


func test_names_are_saved() -> void:
	_stock("shelf_snacks_b", "choco_cookies", 5)
	InventoryManager.set_shelf_name("shelf_snacks_b", "Candy Corner")
	var saved := JSON.parse_string(JSON.stringify(InventoryManager.to_dict())) as Dictionary
	InventoryManager.reset_to_starter()
	assert_eq(InventoryManager.get_custom_shelf_name("shelf_snacks_b"), "", "reset clears it")
	assert_true(InventoryManager.from_dict(saved), "loaded")
	assert_eq(InventoryManager.get_shelf_name("shelf_snacks_b"), "Candy Corner", "name restored")
	assert_eq(InventoryManager.count("shelf_snacks_b", "choco_cookies"), 5, "contents restored")
	saved.erase("shelf_names")
	assert_true(InventoryManager.from_dict(saved), "older saves without names still load")
