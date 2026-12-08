extends TestCase
## Stage 1 of CLAUDE.md section 4B: product categories and subcategories are data-driven,
## every product has a valid pair, and products can be filtered by category.


func test_category_data_is_consistent() -> void:
	assert_eq(ProductDatabase.validate(), [] as Array[String], "no data problems")


func test_every_product_has_a_valid_category_and_subcategory() -> void:
	for pid in ProductDatabase.get_ids():
		var cat := ProductDatabase.get_category(pid)
		var sub := ProductDatabase.get_subcategory(pid)
		assert_true(ProductDatabase.has_category(cat), "%s has a real category" % pid)
		assert_true(ProductDatabase.has_subcategory(sub), "%s has a real subcategory" % pid)
		assert_eq(ProductDatabase.get_subcategory_parent(sub), cat, "%s subcategory belongs to its category" % pid)
		assert_ne(ProductDatabase.get_storage_name(ProductDatabase.get_storage(pid)), "", "%s storage" % pid)


func test_requested_categories_exist() -> void:
	var expected := {"snacks": "Snacks", "drinks": "Drinks", "instant_food": "Instant Food", "fresh_food": "Fresh Food",
		"bakery": "Bakery", "household": "Household", "personal_care": "Personal Care", "stationery": "Stationery",
		"seasonal": "Seasonal Products"}
	for cid: String in expected:
		assert_eq(ProductDatabase.get_category_name(cid), expected[cid], "category " + cid)
		assert_true(ProductDatabase.get_subcategory_ids(cid).size() >= 5, cid + " has its subcategories")
	assert_eq(ProductDatabase.get_subcategory_name("candy_chocolate"), "Candy and Chocolate", "subcategory name")


func test_known_assignments() -> void:
	assert_eq([ProductDatabase.get_category("potato_chips"), ProductDatabase.get_subcategory("potato_chips")], ["snacks", "chips"], "chips")
	assert_eq([ProductDatabase.get_category("mineral_water"), ProductDatabase.get_subcategory("mineral_water")], ["drinks", "bottled_water"], "water")
	assert_eq([ProductDatabase.get_category("karaage_bento"), ProductDatabase.get_subcategory("karaage_bento")], ["fresh_food", "bento_meals"], "bento")
	assert_eq(ProductDatabase.get_storage("salmon_onigiri"), "chilled", "onigiri stays chilled")


func test_filter_by_category_and_subcategory() -> void:
	var snacks := ProductDatabase.filter_products("snacks")
	assert_eq(snacks, ["potato_chips", "choco_cookies", "fruit_candy"] as Array[String], "snacks")
	assert_eq(ProductDatabase.filter_products("fresh_food", "onigiri"), ["salmon_onigiri", "tuna_onigiri"] as Array[String], "onigiri")
	assert_eq(ProductDatabase.filter_products("drinks", "", ["potato_chips", "green_tea"]), ["green_tea"] as Array[String], "within a list")
	assert_eq(ProductDatabase.filter_products().size(), ProductDatabase.get_ids().size(), "no filter = everything")
	assert_eq(ProductDatabase.categories_of(["green_tea", "tissue_box", "fizz_soda"]), ["drinks", "household"] as Array[String], "categories of a list")


func test_new_categories_need_only_data() -> void:
	# Simulate adding a category, a subcategory and a product to the JSON data.
	ProductDatabase._ensure_loaded()
	var cats: Dictionary = ProductDatabase._categories
	cats["frozen_food"] = {"id": "frozen_food", "name": "Frozen Food", "subcategories": [{"id": "ice_cream", "name": "Ice Cream"}]}
	ProductDatabase._category_order.append("frozen_food")
	ProductDatabase._subcategories["ice_cream"] = {"id": "ice_cream", "name": "Ice Cream", "category": "frozen_food"}
	ProductDatabase._products["test_pop"] = {"id": "test_pop", "name": "Test Pop", "category": "frozen_food",
		"subcategory": "ice_cream", "storage": "frozen", "case_size": 10, "max_stack": 10, "icon": 0}
	ProductDatabase._order.append("test_pop")
	assert_eq(ProductDatabase.validate(), [] as Array[String], "still valid")
	assert_eq(ProductDatabase.filter_products("frozen_food"), ["test_pop"] as Array[String], "found by its new category")
	assert_eq(InventoryManager.add_delivery_box("test_pop", 10) != "", true, "the ledger accepts it unchanged")
	# Clean up.
	InventoryManager.reset_to_starter()
	cats.erase("frozen_food")
	ProductDatabase._category_order.erase("frozen_food")
	ProductDatabase._subcategories.erase("ice_cream")
	ProductDatabase._products.erase("test_pop")
	ProductDatabase._order.erase("test_pop")


func test_existing_shelf_rules_still_hold() -> void:
	assert_true(ProductDatabase.fits_shelf("salmon_onigiri", "fresh_chiller"), "onigiri in the chiller")
	assert_true(ProductDatabase.fits_shelf("melon_bread", "snack_shelf"), "bread on a snack shelf")
	assert_false(ProductDatabase.fits_shelf("potato_chips", "drink_fridge"), "no chips in the fridge")
