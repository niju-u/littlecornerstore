extends Node
## Autoload "StoreManager": Corner Stop's business side for Milestone 3 - business funds,
## supplier orders and their delivery as boxes (CLAUDE.md sections 4 and 4A).
## Stock itself lives only in InventoryManager; this script never stores product counts
## except for orders that have been paid for but not delivered yet.
##
## Until the clock exists (Milestone 5) a pending order is delivered the next time the
## store map loads (see DeliveryArea). Personal funds arrive with the economy in Milestone 4.

signal funds_changed(business_funds: int)
signal order_placed(order: Dictionary)
signal orders_delivered(box_count: int)
## A movable fixture was placed somewhere new (CLAUDE.md section 4B).
signal furniture_moved(furniture_id: String)

const FACINGS := ["front", "right", "left"]

var business_funds: int = 0
## Paid orders waiting for delivery: [{"supplier", "lines": {product: cases}, "total"}]
var pending_orders: Array[Dictionary] = []
## Store layout: where the player has moved each fixture. Fixtures not listed stand
## where the map puts them. {furniture_id: {"cell": Vector2i, "facing": "front"}}
## The furniture id is the fixture's InventoryManager id, so contents never move.
var furniture: Dictionary = {}
## Bought furniture waiting for delivery (furniture kinds), delivered as flat-pack boxes.
var pending_furniture: Array[String] = []


func _ready() -> void:
	reset_to_starter()
	GameState.new_game_started.connect(reset_to_starter)


func reset_to_starter() -> void:
	business_funds = int(InventoryManager.balance.get("starting_business_funds", 5000))
	pending_orders.clear()
	furniture.clear()
	pending_furniture.clear()
	funds_changed.emit(business_funds)


# ================================================================ store layout
## The saved placement of a fixture, or {} when it stands at its map default.
func get_furniture_placement(furniture_id: String) -> Dictionary:
	return furniture.get(furniture_id, {})


## Records a fixture's new tile and facing. Placement rules are checked by StoreFloor
## before this is called; this only stores the result and tells the fixture.
func set_furniture_placement(furniture_id: String, cell: Vector2i, facing: String) -> void:
	if furniture_id == "" or not FACINGS.has(facing):
		return
	furniture[furniture_id] = {"cell": cell, "facing": facing}
	furniture_moved.emit(furniture_id)


## Forgets a fixture's placement (a bought shelf whose placement was cancelled).
func clear_furniture_placement(furniture_id: String) -> void:
	furniture.erase(furniture_id)


# ================================================================ buying furniture
## Price of a furniture kind that can be bought (0 = not for sale).
func get_furniture_price(kind: String) -> int:
	var info: Dictionary = Furniture.get_kinds().get(kind, {})
	return int(info.get("price", 0)) if info.has("shelf") else 0


## Why a piece of furniture can't be bought right now; "" when it can.
func can_buy_furniture(kind: String) -> String:
	var price := get_furniture_price(kind)
	if price <= 0:
		return "That isn't for sale."
	if price > business_funds:
		return "Not enough business funds (%s needed)." % Money.format(price)
	var boxes := InventoryManager.get_location_ids(InventoryManager.KIND_BOX).size() + pending_box_count()
	if boxes + 1 > max_delivery_boxes():
		return "The delivery area can only hold %d boxes." % max_delivery_boxes()
	return ""


## Pays for a piece of furniture from business funds; it arrives as a flat-pack box with
## the next delivery. False (nothing changes) when refused.
func buy_furniture(kind: String) -> bool:
	if can_buy_furniture(kind) != "":
		return false
	business_funds -= get_furniture_price(kind)
	pending_furniture.append(kind)
	funds_changed.emit(business_funds)
	return true


# ================================================================ selling back
# (user request, 2026-12-07) The shop screens buy things back for a share of what they
# cost (sell_back_rate in data/balance/stocking.json), paid into business funds: the
# order terminal buys products the chosen supplier sells, the furniture maker buys back
# unopened flat-packs. Kept below the price so it never pays to buy and sell back.
func sell_back_rate() -> float:
	return clampf(float(InventoryManager.balance.get("sell_back_rate", 0.5)), 0.0, 1.0)


## What a supplier pays for one unit of a product (0 when they don't take it back).
func get_sell_price(supplier_id: String, product_id: String) -> int:
	if not SupplierDatabase.sells(supplier_id, product_id):
		return 0
	return int(floor(ProductDatabase.get_cost(product_id) * sell_back_rate()))


## Why a product can't be sold back; "" when it can.
func can_sell(supplier_id: String, location_id: String, product_id: String, qty: int) -> String:
	if not SupplierDatabase.has_supplier(supplier_id):
		return "Unknown supplier."
	if get_sell_price(supplier_id, product_id) <= 0:
		return "%s doesn't buy %s." % [SupplierDatabase.get_supplier(supplier_id)["name"], ProductDatabase.get_product_name(product_id)]
	if qty <= 0 or InventoryManager.count(location_id, product_id) < qty:
		return "You don't have that many."
	return ""


## Sells units from the bag (a hand slot or a held box) back to a supplier. False (nothing
## changes) when refused; otherwise the units leave the store and funds go up.
func sell(supplier_id: String, location_id: String, product_id: String, qty: int) -> bool:
	if can_sell(supplier_id, location_id, product_id, qty) != "":
		return false
	if not InventoryManager.remove_units(location_id, product_id, qty):
		return false
	business_funds += get_sell_price(supplier_id, product_id) * qty
	funds_changed.emit(business_funds)
	return true


## What the furniture maker pays for an unopened flat-pack.
func get_flatpack_sell_price(box_id: String) -> int:
	var kind := InventoryManager.get_flatpack_kind(box_id)
	return int(floor(get_furniture_price(kind) * sell_back_rate())) if kind != "" else 0


func sell_flatpack(box_id: String) -> bool:
	var price := get_flatpack_sell_price(box_id)
	if price <= 0 or not InventoryManager.remove_flatpack(box_id):
		return false
	business_funds += price
	funds_changed.emit(business_funds)
	return true


# ================================================================ ordering
## Price of an order before any refusal: {"subtotal", "cases", "discount", "total"}.
## lines: {product_id: number_of_cases}
func quote(supplier_id: String, lines: Dictionary) -> Dictionary:
	var subtotal := 0
	var cases := 0
	for product_id: String in lines:
		var n := int(lines[product_id])
		cases += n
		subtotal += n * ProductDatabase.get_case_size(product_id) * ProductDatabase.get_cost(product_id)
	var bulk: Dictionary = SupplierDatabase.get_supplier(supplier_id).get("bulk_discount", {})
	var discount := 0
	if not bulk.is_empty() and cases >= int(bulk.get("min_cases", 1 << 30)):
		discount = subtotal * int(bulk.get("percent", 0)) / 100
	return {"subtotal": subtotal, "cases": cases, "discount": discount, "total": subtotal - discount}


## Why an order cannot be placed, as a player-facing sentence; "" when it can.
func can_order(supplier_id: String, lines: Dictionary) -> String:
	if not SupplierDatabase.has_supplier(supplier_id):
		return "Unknown supplier."
	var supplier := SupplierDatabase.get_supplier(supplier_id)
	var cases := 0
	for product_id: String in lines:
		var n := int(lines[product_id])
		if n < 0:
			return "Bad quantity."
		if n > 0 and not SupplierDatabase.sells(supplier_id, product_id):
			return "%s doesn't sell %s." % [supplier["name"], ProductDatabase.get_product_name(product_id)]
		cases += n
	if cases == 0:
		return "Add something to the order first."
	var q := quote(supplier_id, lines)
	if int(q["total"]) < int(supplier.get("min_order", 0)):
		return "%s's minimum order is %s." % [supplier["name"], Money.format(int(supplier["min_order"]))]
	if int(q["total"]) > business_funds:
		return "Not enough business funds (%s needed)." % Money.format(int(q["total"]))
	var boxes := InventoryManager.get_location_ids(InventoryManager.KIND_BOX).size() + pending_box_count()
	if boxes + cases > max_delivery_boxes():
		return "The delivery area can only hold %d boxes." % max_delivery_boxes()
	return ""


## Pays for an order and queues it for delivery. Returns false (nothing changes) if refused.
func place_order(supplier_id: String, lines: Dictionary) -> bool:
	if can_order(supplier_id, lines) != "":
		return false
	var clean := {}
	for product_id: String in lines:
		if int(lines[product_id]) > 0:
			clean[product_id] = int(lines[product_id])
	var q := quote(supplier_id, clean)
	business_funds -= int(q["total"])
	var order := {"supplier": supplier_id, "lines": clean, "total": int(q["total"])}
	pending_orders.append(order)
	funds_changed.emit(business_funds)
	order_placed.emit(order)
	return true


func pending_box_count() -> int:
	var n := pending_furniture.size()
	for order in pending_orders:
		for product_id: String in order["lines"]:
			n += int(order["lines"][product_id])
	return n


func max_delivery_boxes() -> int:
	return int(InventoryManager.balance.get("max_delivery_boxes", 16))


## Turns every paid order into delivery boxes (one box per case). Returns boxes delivered.
func deliver_pending() -> int:
	var boxes := 0
	for order in pending_orders:
		for product_id: String in order["lines"]:
			for i in int(order["lines"][product_id]):
				if InventoryManager.add_delivery_box(product_id, ProductDatabase.get_case_size(product_id)) != "":
					boxes += 1
	pending_orders.clear()
	for kind in pending_furniture:
		if InventoryManager.add_flatpack_box(kind) != "":
			boxes += 1
	pending_furniture.clear()
	if boxes > 0:
		orders_delivered.emit(boxes)
	return boxes


# ================================================================ save / load
func to_dict() -> Dictionary:
	var layout := {}
	for id: String in furniture:
		var p: Dictionary = furniture[id]
		layout[id] = {"x": p["cell"].x, "y": p["cell"].y, "facing": p["facing"]}
	return {"business_funds": business_funds, "pending_orders": pending_orders.duplicate(true), "furniture": layout,
		"pending_furniture": pending_furniture.duplicate()}


## Validates first; on bad data nothing changes and false is returned.
func from_dict(data: Dictionary) -> bool:
	if not is_valid_section(data):
		return false
	var funds: Variant = data["business_funds"]
	var orders: Array = data["pending_orders"]
	business_funds = int(funds)
	pending_orders.clear()
	for order: Dictionary in orders:
		var lines := {}
		for product_id: String in order["lines"]:
			if ProductDatabase.has_product(product_id):
				lines[product_id] = int(order["lines"][product_id])
		pending_orders.append({"supplier": order["supplier"], "lines": lines, "total": int(order.get("total", 0))})
	furniture.clear()
	var layout: Dictionary = data.get("furniture", {})
	for id: String in layout:
		var p: Dictionary = layout[id]
		furniture[id] = {"cell": Vector2i(int(p["x"]), int(p["y"])), "facing": str(p["facing"])}
	pending_furniture.clear()
	for kind: Variant in data.get("pending_furniture", []):
		if get_furniture_price(str(kind)) > 0:
			pending_furniture.append(str(kind))
	funds_changed.emit(business_funds)
	return true


## True when data has the shape to_dict() produces.
static func is_valid_section(data: Dictionary) -> bool:
	var funds: Variant = data.get("business_funds")
	var orders: Variant = data.get("pending_orders")
	if not (funds is float or funds is int) or not (orders is Array):
		return false
	for order: Variant in orders:
		if not (order is Dictionary) or not (order.get("supplier") is String) or not (order.get("lines") is Dictionary):
			return false
		for qty: Variant in order["lines"].values():
			if not (qty is float or qty is int) or int(qty) < 0:
				return false
	if not (data.get("pending_furniture", []) is Array):
		return false
	var layout: Variant = data.get("furniture", {})  # optional: saves before section 4B
	if not (layout is Dictionary):
		return false
	for p: Variant in layout.values():
		if not (p is Dictionary) or not FACINGS.has(p.get("facing")):
			return false
		if not (p.get("x") is float or p.get("x") is int) or not (p.get("y") is float or p.get("y") is int):
			return false
	return true
