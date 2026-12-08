extends Node
## Autoload "EconomyManager" (Milestone 4): the business day, reputation and the day's
## ledger. Business funds stay in StoreManager; a completed sale is paid in there through
## record_sale(), the one place revenue is recorded (CLAUDE.md section 5, transaction
## integrity).
##
## Until Milestone 5's clock exists, the player starts and ends a business day with the
## Open/Close sign by the door (user decision, 2026-12-07). Closing returns the day's
## report and starts the next day's ledger.

signal store_opened(day: int)
signal store_closed(report: Dictionary)
signal sale_recorded(sale: Dictionary)
signal reputation_changed(reputation: int)

const BALANCE_PATH := "res://data/balance/economy.json"

var balance: Dictionary = {}
var is_open: bool = false
## The business day, counting from 1. A day ends when the store is closed.
var day: int = 1
var reputation: int = 20
## Today's ledger: see _empty_ledger().
var today: Dictionary = {}
## The latest reports, newest last.
var history: Array = []


func _ready() -> void:
	var text := FileAccess.get_file_as_string(BALANCE_PATH)
	var data: Variant = JSON.parse_string(text) if text != "" else null
	balance = data if data is Dictionary else {}
	reset_to_starter()
	GameState.new_game_started.connect(reset_to_starter)


func reset_to_starter() -> void:
	is_open = false
	day = 1
	reputation = int(balance.get("starting_reputation", 20))
	today = _empty_ledger()
	history = []
	reputation_changed.emit(reputation)


func max_reputation() -> int:
	return int(balance.get("max_reputation", 100))


## Opens the store for the day. Returns false if it's already open.
func open_store() -> bool:
	if is_open:
		return false
	is_open = true
	store_opened.emit(day)
	return true


## Closes the store: the day's report is returned, kept in history, and a new day starts.
## Returns {} if the store wasn't open.
func close_store() -> Dictionary:
	if not is_open:
		return {}
	is_open = false
	var report := today.duplicate(true)
	report["day"] = day
	report["reputation"] = reputation
	report["business_funds"] = StoreManager.business_funds
	history.append(report)
	var keep := int(balance.get("report_history", 7))
	while history.size() > keep:
		history.pop_front()
	day += 1
	today = _empty_ledger()
	store_closed.emit(report)
	return report


## Records one completed sale: lines = [{"product", "qty", "price"}] (price per unit as
## charged), method = "cash", "card" or "phone". Pays the total into business funds and
## counts it once. Returns the sale, or {} for an empty or invalid one.
func record_sale(lines: Array, method: String) -> Dictionary:
	var total := 0
	var items := 0
	for line: Variant in lines:
		if not (line is Dictionary):
			return {}
		var qty := int(line.get("qty", 0))
		var price := int(line.get("price", 0))
		if qty <= 0 or price < 0 or not ProductDatabase.has_product(str(line.get("product", ""))):
			return {}
		total += qty * price
		items += qty
	if items == 0:
		return {}
	var cost := 0
	for line: Dictionary in lines:
		var pid := str(line["product"])
		cost += ProductDatabase.get_cost(pid) * int(line["qty"])
		var sold: Dictionary = today["items_sold"]
		sold[pid] = int(sold.get(pid, 0)) + int(line["qty"])
	StoreManager.business_funds += total
	StoreManager.funds_changed.emit(StoreManager.business_funds)
	today["revenue"] = int(today["revenue"]) + total
	today["cost_of_goods"] = int(today["cost_of_goods"]) + cost
	today["sales"] = int(today["sales"]) + 1
	today["items"] = int(today["items"]) + items
	var by_method: Dictionary = today["by_method"]
	by_method[method] = int(by_method.get(method, 0)) + total
	change_reputation(int(balance.get("reputation_per_sale", 1)))
	var sale := {"lines": lines.duplicate(true), "method": method, "total": total}
	sale_recorded.emit(sale)
	return sale


## A customer left without being served, or found nothing they wanted.
func record_walkout() -> void:
	today["walkouts"] = int(today["walkouts"]) + 1
	change_reputation(-int(balance.get("reputation_per_walkout", 1)))


func change_reputation(amount: int) -> void:
	var before := reputation
	reputation = clampi(reputation + amount, 0, max_reputation())
	if reputation != before:
		reputation_changed.emit(reputation)


## Profit = revenue minus what the sold goods cost to buy.
static func profit(report: Dictionary) -> int:
	return int(report.get("revenue", 0)) - int(report.get("cost_of_goods", 0))


## The best seller in a report ("" if nothing sold).
static func best_seller(report: Dictionary) -> String:
	var best := ""
	var most := 0
	var sold: Dictionary = report.get("items_sold", {})
	for pid: String in sold:
		if int(sold[pid]) > most or (int(sold[pid]) == most and pid < best):
			best = pid
			most = int(sold[pid])
	return best


func _empty_ledger() -> Dictionary:
	return {"revenue": 0, "cost_of_goods": 0, "sales": 0, "items": 0, "walkouts": 0,
		"items_sold": {}, "by_method": {}}


func to_dict() -> Dictionary:
	return {"is_open": is_open, "day": day, "reputation": reputation,
		"today": today.duplicate(true), "history": history.duplicate(true)}


static func is_valid_section(data: Dictionary) -> bool:
	if not (data.get("day") is int or data.get("day") is float) or int(data["day"]) < 1:
		return false
	if not (data.get("reputation") is int or data.get("reputation") is float):
		return false
	if not (data.get("is_open") is bool):
		return false
	var ledger: Variant = data.get("today")
	if not (ledger is Dictionary):
		return false
	for key: String in ["revenue", "cost_of_goods", "sales", "items", "walkouts"]:
		if not (ledger.get(key) is int or ledger.get(key) is float):
			return false
	if not (ledger.get("items_sold") is Dictionary and ledger.get("by_method") is Dictionary):
		return false
	return data.get("history") is Array


func from_dict(data: Dictionary) -> bool:
	if not is_valid_section(data):
		return false
	is_open = bool(data["is_open"])
	day = int(data["day"])
	reputation = clampi(int(data["reputation"]), 0, max_reputation())
	today = _empty_ledger()
	var ledger: Dictionary = data["today"]
	for key: String in ["revenue", "cost_of_goods", "sales", "items", "walkouts"]:
		today[key] = int(ledger[key])
	for pid: String in ledger["items_sold"]:
		today["items_sold"][pid] = int(ledger["items_sold"][pid])
	for m: String in ledger["by_method"]:
		today["by_method"][m] = int(ledger["by_method"][m])
	history = (data["history"] as Array).duplicate(true)
	reputation_changed.emit(reputation)
	return true
