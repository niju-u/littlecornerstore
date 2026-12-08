extends TestCase
## Unit tests for EconomyManager (Milestone 4): the business day, sales recorded once into
## business funds, reputation, the daily report and its save section.


func before_each() -> void:
	StoreManager.reset_to_starter()
	EconomyManager.reset_to_starter()


func after_each() -> void:
	StoreManager.reset_to_starter()
	EconomyManager.reset_to_starter()


func test_open_and_close_make_a_day() -> void:
	assert_false(EconomyManager.is_open, "a new game starts closed")
	assert_eq(EconomyManager.day, 1, "on day 1")
	assert_true(EconomyManager.close_store().is_empty(), "can't close a closed store")
	assert_true(EconomyManager.open_store(), "opens")
	assert_false(EconomyManager.open_store(), "already open")
	var report := EconomyManager.close_store()
	assert_eq(int(report["day"]), 1, "the report is for day 1")
	assert_eq(EconomyManager.day, 2, "the next day starts")
	assert_false(EconomyManager.is_open, "closed")
	assert_eq(EconomyManager.history.size(), 1, "kept in history")


func test_a_sale_is_paid_once() -> void:
	var funds := StoreManager.business_funds
	var tea := ProductDatabase.get_price("green_tea")
	var chips := ProductDatabase.get_price("potato_chips")
	var sale := EconomyManager.record_sale([
		{"product": "green_tea", "qty": 2, "price": tea},
		{"product": "potato_chips", "qty": 1, "price": chips}], "cash")
	assert_eq(int(sale["total"]), tea * 2 + chips, "total")
	assert_eq(StoreManager.business_funds, funds + tea * 2 + chips, "paid into business funds")
	assert_eq(int(EconomyManager.today["sales"]), 1, "one sale")
	assert_eq(int(EconomyManager.today["items"]), 3, "three items")
	assert_eq(int(EconomyManager.today["by_method"]["cash"]), tea * 2 + chips, "by cash")
	assert_eq(EconomyManager.best_seller(EconomyManager.today), "green_tea", "best seller")
	var cost := ProductDatabase.get_cost("green_tea") * 2 + ProductDatabase.get_cost("potato_chips")
	assert_eq(EconomyManager.profit(EconomyManager.today), tea * 2 + chips - cost, "profit")


func test_bad_sales_change_nothing() -> void:
	var funds := StoreManager.business_funds
	assert_true(EconomyManager.record_sale([], "cash").is_empty(), "empty")
	assert_true(EconomyManager.record_sale([{"product": "nope", "qty": 1, "price": 10}], "card").is_empty(), "unknown product")
	assert_true(EconomyManager.record_sale([{"product": "green_tea", "qty": 0, "price": 10}], "card").is_empty(), "no units")
	assert_eq(StoreManager.business_funds, funds, "funds untouched")
	assert_eq(int(EconomyManager.today["sales"]), 0, "nothing counted")


func test_reputation_is_gentle_and_bounded() -> void:
	var start := EconomyManager.reputation
	EconomyManager.record_sale([{"product": "green_tea", "qty": 1, "price": 100}], "phone")
	assert_eq(EconomyManager.reputation, start + 1, "a sale helps a little")
	EconomyManager.record_walkout()
	assert_eq(EconomyManager.reputation, start, "a walkout costs a little")
	EconomyManager.change_reputation(-1000)
	assert_eq(EconomyManager.reputation, 0, "never below zero")
	EconomyManager.change_reputation(1000)
	assert_eq(EconomyManager.reputation, EconomyManager.max_reputation(), "never above the top")


func test_report_rows() -> void:
	EconomyManager.open_store()
	EconomyManager.record_sale([{"product": "fizz_soda", "qty": 2, "price": 100}], "card")
	var rows := DailyReport.get_rows(EconomyManager.close_store())
	var by_label := {}
	for row: Array in rows:
		by_label[row[0]] = row[1]
	assert_eq(by_label["Customers served"], "1", "served")
	assert_eq(by_label["Takings"], Money.format(200), "takings in Hana")
	assert_eq(by_label["Paid by card"], Money.format(200), "card")
	assert_false(by_label.has("Paid by cash"), "no cash row without cash")
	assert_eq(by_label["Best seller"], ProductDatabase.get_product_name("fizz_soda"), "best seller")


func test_save_round_trip_and_bad_data() -> void:
	EconomyManager.open_store()
	EconomyManager.record_sale([{"product": "green_tea", "qty": 1, "price": 100}], "cash")
	var saved := JSON.parse_string(JSON.stringify(EconomyManager.to_dict())) as Dictionary
	EconomyManager.reset_to_starter()
	assert_true(EconomyManager.from_dict(saved), "loads")
	assert_true(EconomyManager.is_open, "still open")
	assert_eq(int(EconomyManager.today["revenue"]), 100, "ledger kept")
	assert_eq(int(EconomyManager.today["items_sold"]["green_tea"]), 1, "items kept")
	assert_false(EconomyManager.from_dict({"day": 0, "reputation": 5, "is_open": false}), "bad day rejected")
	assert_eq(int(EconomyManager.today["revenue"]), 100, "unchanged")


func test_old_saves_start_a_fresh_ledger() -> void:
	var old := {"save_version": 4, "state": GameState.to_dict(), "sections": {}}
	var migrated := SaveMigrator.migrate(old, SaveManager.SAVE_VERSION)
	assert_eq(int(migrated["save_version"]), SaveManager.SAVE_VERSION, "migrated")
	EconomyManager.day = 9
	assert_true(SaveManager._apply(migrated), "applies")
	assert_eq(EconomyManager.day, 1, "no economy section: day 1")
	assert_false(EconomyManager.is_open, "closed")
