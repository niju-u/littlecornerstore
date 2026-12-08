class_name ItemTransfer
extends RefCounted
## Mouse transfers between the bag and a shelf, box or rack (user request, 2026-12-07,
## modelled on chest screens): a stack can be picked up onto the cursor and dropped into
## another slot, shift-clicks send a whole stack across, right clicks move one.
##
## The cursor is only a *pending* move: {"side", "index", "loc", "slot", "hand",
## "product", "qty", "box"}. Nothing leaves its slot until it is dropped, and the drop is
## one InventoryManager.move() (or swap_hands for the bag), so every rule (shelf
## category, capacity, carry limit) still applies and closing a screen with something on
## the cursor simply leaves it where it was. The screens show the source slot minus what
## the cursor holds.
##
## side "bag": index is the bag slot (hotbar slot; later rows are locked).
## side "store": index is a shelf space, or a box's / rack's stack.

const BAG := "bag"
const STORE := "store"


# ================================================================ what the grids show
## One entry per bag slot (bag_rows x hotbar_size): the hand's contents, minus the cursor.
static func bag_items(cursor: Dictionary) -> Array:
	var out: Array = []
	for i in InventoryManager.hotbar_size * InventoryManager.bag_rows:
		if i >= InventoryManager.hotbar_size:
			out.append({})
			continue
		var hand := InventoryManager.get_hand(i)
		var item := {"product": str(hand["product"]), "qty": int(hand["qty"]), "box": str(hand["box"]),
			"flatpack": str(hand.get("flatpack", "")),
			"open": hand["box"] != "" and InventoryManager.is_box_open(hand["box"])}
		if not cursor.is_empty() and cursor["side"] == BAG and int(cursor["index"]) == i:
			if str(cursor["box"]) != "":
				item = {}
			else:
				item["qty"] = int(item["qty"]) - int(cursor["qty"])
				if int(item["qty"]) <= 0 and item["box"] == "":
					item = {}
		out.append(item)
	return out


## The slots of a shelf, box or rack: [{"product", "qty"}], minus the cursor.
static func store_items(location_id: String, cursor: Dictionary) -> Array:
	var source: Array = []
	match InventoryManager.get_kind(location_id):
		InventoryManager.KIND_SHELF:
			source = InventoryManager.get_shelf_slots(location_id)
		InventoryManager.KIND_BOX:
			source = InventoryManager.get_stacks(location_id)
			if source.is_empty():
				source = [{"product": "", "qty": 0}]
		_:
			source = InventoryManager.get_stacks(location_id)
	var out: Array = []
	for i in source.size():
		var qty := int(source[i]["qty"])
		var product := str(source[i]["product"]) if qty > 0 else ""
		if not cursor.is_empty() and cursor["side"] == STORE and int(cursor["index"]) == i and cursor["loc"] == location_id:
			qty -= int(cursor["qty"])
		out.append({"product": product, "qty": qty} if qty > 0 else {})
	return out


## Grid shape for a location: [columns, rows]. A box shows its one product, a shelf one
## slot per space, a rack nine to a row with room for one more product.
static func store_shape(location_id: String) -> Vector2i:
	match InventoryManager.get_kind(location_id):
		InventoryManager.KIND_SHELF:
			var n := InventoryManager.get_shelf_slots(location_id).size()
			return Vector2i(mini(n, 9), ceili(n / 9.0))
		InventoryManager.KIND_BOX:
			return Vector2i(1, 1)
	var stacks := InventoryManager.get_stacks(location_id).size()
	return Vector2i(9, maxi(2, ceili((stacks + 1) / 9.0)))


# ================================================================ picking up
## What a click picks up onto the cursor: amount "all", "one" or "half". A right click on
## the slot the cursor came from adds one more. Returns the new cursor (unchanged when
## there is nothing to pick up).
static func pick(cursor: Dictionary, side: String, index: int, location_id: String, amount: String) -> Dictionary:
	var source := _source(side, index, location_id)
	if source.is_empty():
		return cursor
	if not cursor.is_empty():
		var same: bool = cursor["side"] == side and int(cursor["index"]) == index and cursor["product"] == source["product"] \
			and str(cursor["box"]) == ""
		if amount == "one" and same and int(cursor["qty"]) < int(source["qty"]):
			cursor["qty"] = int(cursor["qty"]) + 1
		return cursor
	if str(source.get("box", "")) != "" and amount == "all":
		return {"side": side, "index": index, "loc": "", "slot": -1, "hand": index, "product": str(source["product"]),
			"qty": int(source["qty"]), "box": str(source["box"])}
	if str(source["product"]) == "":
		return cursor
	var available := int(source["qty"])
	var n := available
	if amount == "one":
		n = 1
	elif amount == "half":
		n = ceili(available / 2.0)
	return {"side": side, "index": index, "loc": str(source["loc"]), "slot": int(source["slot"]),
		"hand": index if side == BAG else -1, "product": str(source["product"]), "qty": n, "box": ""}


## Where a slot's items are in the ledger: {"loc", "slot", "product", "qty", "box"}, or {}
## for a locked or missing slot. A bag slot holding a whole box names the box.
static func _source(side: String, index: int, location_id: String) -> Dictionary:
	if side == BAG:
		if index < 0 or index >= InventoryManager.hotbar_size:
			return {}
		var hand := InventoryManager.get_hand(index)
		if hand["box"] != "":
			if InventoryManager.is_flatpack(hand["box"]):
				return {"loc": "", "slot": -1, "product": "", "qty": 0, "box": hand["box"]}
			return {"loc": str(hand["box"]), "slot": -1, "product": str(hand["product"]), "qty": int(hand["qty"]), "box": hand["box"]}
		return {"loc": InventoryManager.hand_id(index), "slot": -1, "product": str(hand["product"]), "qty": int(hand["qty"]), "box": ""}
	if InventoryManager.get_kind(location_id) == InventoryManager.KIND_SHELF:
		var slots := InventoryManager.get_shelf_slots(location_id)
		if index < 0 or index >= slots.size():
			return {}
		return {"loc": location_id, "slot": index, "product": str(slots[index]["product"]), "qty": int(slots[index]["qty"]), "box": ""}
	var stacks := InventoryManager.get_stacks(location_id)
	if index < 0 or index >= stacks.size():
		return {"loc": location_id, "slot": -1, "product": "", "qty": 0, "box": ""}
	return {"loc": location_id, "slot": -1, "product": str(stacks[index]["product"]), "qty": int(stacks[index]["qty"]), "box": ""}


# ================================================================ dropping
## Drops the cursor (all of it, or one) onto a slot. Returns {"cursor": what is left on
## the cursor, "reason": why nothing moved ("" when something did or it was put back),
## "moved": units moved}.
static func drop(cursor: Dictionary, side: String, index: int, location_id: String, just_one: bool = false) -> Dictionary:
	var result := {"cursor": cursor, "reason": "", "moved": 0}
	if cursor.is_empty():
		return result
	if side == BAG and (index < 0 or index >= InventoryManager.hotbar_size):
		result["reason"] = "That part of your bag is locked."
		return result
	# A whole box (or flat-pack) only moves between bag slots.
	if str(cursor["box"]) != "":
		if side != BAG:
			result["reason"] = "Boxes don't fit in there. Put it down first."
			return result
		if index != int(cursor["hand"]):
			InventoryManager.swap_hands(int(cursor["hand"]), index)
		result["cursor"] = {}
		return result
	var target := _target(side, index, location_id)
	if target["loc"] == cursor["loc"]:
		# Back where it came from (or within the same box, rack or shelf): nothing moves.
		result["cursor"] = {}
		return result
	_open_box_for(cursor["loc"])
	_open_box_for(target["loc"])
	var product := str(cursor["product"])
	var wanted := 1 if just_one else int(cursor["qty"])
	var qty := mini(wanted, InventoryManager.max_movable(cursor["loc"], target["loc"], product, int(target["slot"])))
	if qty <= 0:
		# Two different things in the bag swap places.
		if side == BAG and cursor["side"] == BAG and not just_one \
				and int(cursor["qty"]) >= InventoryManager.count(cursor["loc"], product):
			InventoryManager.swap_hands(int(cursor["hand"]), index)
			result["cursor"] = {}
			return result
		result["reason"] = InventoryManager.can_move(cursor["loc"], target["loc"], product, 1, int(target["slot"]))
		if result["reason"] == "":
			result["reason"] = "There's no room for that."
		return result
	if not InventoryManager.move(cursor["loc"], target["loc"], product, qty, int(target["slot"]), int(cursor["slot"])):
		result["reason"] = "That can't go there."
		return result
	var left := int(cursor["qty"]) - qty
	if left > 0:
		cursor["qty"] = left
		result["cursor"] = cursor
	else:
		result["cursor"] = {}
	result["moved"] = qty
	return result


static func _target(side: String, index: int, location_id: String) -> Dictionary:
	if side == BAG:
		var hand := InventoryManager.get_hand(index)
		return {"loc": str(hand["box"]) if hand["box"] != "" else InventoryManager.hand_id(index), "slot": -1}
	var slot := index if InventoryManager.get_kind(location_id) == InventoryManager.KIND_SHELF else -1
	return {"loc": location_id, "slot": slot}


## A closed delivery box opens when stock goes in or out of it through a screen.
static func _open_box_for(location_id: String) -> bool:
	if InventoryManager.get_kind(location_id) == InventoryManager.KIND_BOX and not InventoryManager.is_box_open(location_id) \
			and not InventoryManager.is_flatpack(location_id):
		InventoryManager.open_box(location_id)
		return true
	return false


# ================================================================ shortcuts
## Shift + left click: sends the whole stack to the other side, as much as fits (bag to
## the shelf, box or rack; or into the bag). Returns {"reason", "moved"}.
static func quick_move(side: String, index: int, location_id: String) -> Dictionary:
	var source := _source(side, index, location_id)
	if source.is_empty() or str(source["product"]) == "" or location_id == "":
		return {"reason": "", "moved": 0}
	if side == BAG and str(source["box"]) != "" and InventoryManager.is_flatpack(source["box"]):
		return {"reason": "Boxes don't fit in there. Put it down first.", "moved": 0}
	var from := str(source["loc"])
	var to := location_id if side == BAG else InventoryManager.CARRIED
	var product := str(source["product"])
	_open_box_for(from)
	_open_box_for(to)
	var qty := mini(int(source["qty"]), InventoryManager.max_movable(from, to, product))
	if qty <= 0:
		var why := InventoryManager.can_move(from, to, product, 1)
		return {"reason": why if why != "" else "There's no room for that.", "moved": 0}
	if not InventoryManager.move(from, to, product, qty, -1, int(source["slot"])):
		return {"reason": "That can't go there.", "moved": 0}
	return {"reason": "", "moved": qty}


## Right click on a bag slot while a shelf, box or rack is open: sends one item in.
static func send_one(index: int, location_id: String) -> Dictionary:
	var source := _source(BAG, index, location_id)
	if source.is_empty() or str(source["product"]) == "":
		return {"reason": "", "moved": 0}
	_open_box_for(str(source["loc"]))
	_open_box_for(location_id)
	var reason := InventoryManager.can_move(str(source["loc"]), location_id, str(source["product"]), 1)
	if reason != "":
		return {"reason": reason, "moved": 0}
	InventoryManager.move(str(source["loc"]), location_id, str(source["product"]), 1)
	return {"reason": "", "moved": 1}


## "Add to existing stacks": everything loose in the bag that the shelf, box or rack
## already holds goes in, as much as fits. Returns the units moved.
static func add_to_existing(location_id: String) -> int:
	var moved := 0
	for i in InventoryManager.hotbar_size:
		var hand := InventoryManager.get_hand(i)
		var product := str(hand["product"])
		if hand["box"] != "" or product == "" or InventoryManager.count(location_id, product) <= 0:
			continue
		var from := InventoryManager.hand_id(i)
		var qty := InventoryManager.max_movable(from, location_id, product)
		if qty > 0 and InventoryManager.move(from, location_id, product, qty):
			moved += qty
	return moved
