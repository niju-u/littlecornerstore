extends TestCase
## Unit tests for StoreManager: supplier orders, minimums, discounts, funds and deliveries.


func before_each() -> void:
	InventoryManager.reset_to_starter()
	StoreManager.reset_to_starter()


func after_each() -> void:
	InventoryManager.reset_to_starter()
	StoreManager.reset_to_starter()


func test_quote_and_bulk_discount() -> void:
	var one := StoreManager.quote("hanamori_wholesale", {"green_tea": 1})
	assert_eq(int(one["subtotal"]), 12 * ProductDatabase.get_cost("green_tea"), "one case of 12")
	assert_eq(int(one["discount"]), 0, "no discount for one case")
	var five := StoreManager.quote("hanamori_wholesale", {"green_tea": 3, "potato_chips": 2})
	assert_eq(int(five["cases"]), 5, "five cases")
	assert_eq(int(five["discount"]), int(five["subtotal"]) * 10 / 100, "10% bulk discount")


func test_refusals() -> void:
	assert_ne(StoreManager.can_order("nobody", {"green_tea": 1}), "", "unknown supplier")
	assert_ne(StoreManager.can_order("seaside_kitchen", {"green_tea": 2}), "", "supplier doesn't sell it")
	assert_ne(StoreManager.can_order("hanamori_wholesale", {}), "", "empty order")
	assert_ne(StoreManager.can_order("hanamori_wholesale", {"ballpoint_pen": 1}), "", "below the minimum order")
	StoreManager.business_funds = 100
	assert_ne(StoreManager.can_order("hanamori_wholesale", {"green_tea": 2}), "", "not enough funds")


func test_order_charges_once_and_delivers_boxes() -> void:
	var funds := StoreManager.business_funds
	var lines := {"green_tea": 1, "milk_tea": 1}
	var total := int(StoreManager.quote("hanamori_wholesale", lines)["total"])
	assert_true(StoreManager.place_order("hanamori_wholesale", lines), "placed")
	assert_eq(StoreManager.business_funds, funds - total, "charged")
	assert_eq(StoreManager.pending_box_count(), 2, "two boxes on the way")
	var boxes_before := InventoryManager.get_location_ids(InventoryManager.KIND_BOX).size()
	assert_eq(StoreManager.deliver_pending(), 2, "two delivered")
	assert_eq(StoreManager.deliver_pending(), 0, "never delivered twice")
	assert_eq(InventoryManager.get_location_ids(InventoryManager.KIND_BOX).size(), boxes_before + 2, "boxes in the store")
	assert_eq(StoreManager.business_funds, funds - total, "charged exactly once")
	var milk := 0
	for id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		milk += InventoryManager.count(id, "milk_tea")
	assert_eq(milk, ProductDatabase.get_case_size("milk_tea"), "one full case of milk tea")


func test_delivery_area_limit() -> void:
	StoreManager.business_funds = 1_000_000
	var room := StoreManager.max_delivery_boxes() - InventoryManager.get_location_ids(InventoryManager.KIND_BOX).size()
	assert_ne(StoreManager.can_order("hanamori_wholesale", {"green_tea": room + 1}), "", "too many boxes")
	assert_eq(StoreManager.can_order("hanamori_wholesale", {"green_tea": room}), "", "exactly fits")


func test_save_round_trip_and_bad_data() -> void:
	StoreManager.place_order("hanamori_wholesale", {"green_tea": 2})
	var saved := JSON.parse_string(JSON.stringify(StoreManager.to_dict())) as Dictionary
	StoreManager.reset_to_starter()
	assert_true(StoreManager.from_dict(saved), "loads")
	assert_eq(StoreManager.pending_box_count(), 2, "pending order kept")
	var funds := StoreManager.business_funds
	assert_false(StoreManager.from_dict({"business_funds": "lots", "pending_orders": []}), "bad funds rejected")
	assert_eq(StoreManager.business_funds, funds, "unchanged")
