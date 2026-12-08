extends Node
## Autoload "InventoryManager": the single record of where every unit of store stock is
## (CLAUDE.md section 4A). An autoload because stock must outlive the store map scene and
## be saved; the shelves, boxes and racks on the map are only views of this data.
##
## Every unit is in exactly one location:
##   box      - a delivery box (opened to take from; takes one product up to a case; stays when emptied)
##   storage  - a backroom storage rack (total capacity)
##   hand     - the hotbar's slots "hand_1".."hand_9" (section 4B). Each slot holds one
##              loose stack (up to the product's max_stack) or one whole delivery box.
##   carried  - not a real location: an alias for every loose stack in the hand slots,
##              so menus can say "take 5 into my hands" and the ledger picks the slots.
##   shelf    - a store shelf: fixed slots, one product per slot, slot capacity,
##              accepted categories from its shelf type, may be out of order;
##              without a chosen slot, a move fills matching spaces, then empty ones
##   basket   - a customer's basket (Milestone 4; not saved)
## Stock only changes through move() (and the customer helper built on it), which
## checks every rule first and then applies the whole move or nothing.

signal location_changed(location_id: String)
signal box_added(box_id: String)
signal box_removed(box_id: String)
signal stock_moved(from_id: String, to_id: String, product_id: String, qty: int)
signal shelf_renamed(shelf_id: String)
## A shelf's chosen category changed (only when it is put down empty, section 4B).
signal shelf_category_changed(shelf_id: String)
## Any hotbar slot changed (contents, a box picked up or put down) or the selection moved.
signal hotbar_changed
signal hand_selected(index: int)
## A bought shelf became a ledger location (placed from its flat-pack), or was removed.
signal shelf_added(shelf_id: String)
signal shelf_removed(shelf_id: String)

const FIXTURES_PATH := "res://data/store/corner_stop_fixtures.json"
const BALANCE_PATH := "res://data/balance/stocking.json"
const CARRIED := "carried"
const KIND_BOX := "box"
const KIND_STORAGE := "storage"
const KIND_CARRIED := "carried"
const KIND_SHELF := "shelf"
const KIND_BASKET := "basket"
const KIND_HAND := "hand"
const MAX_SHELF_NAME := 24
## The map new delivery boxes arrive on.
const BOX_HOME_MAP := "corner_stop"

## Total loose units the player can carry across the hotbar (data/balance/stocking.json).
## Boxes don't count: their limit is max_carried_boxes.
var carry_limit: int = 12
var hotbar_size: int = 9
var max_carried_boxes: int = 3
## The bag screen (user request, 2026-12-07): bag_rows rows of hotbar_size slots, the top
## row being the hotbar. Only the first bag_unlocked_rows rows can hold anything; the rest
## are drawn locked until a bigger bag is added later.
var bag_rows: int = 3
var bag_unlocked_rows: int = 1
## The hotbar slot in the player's hands (0-based; keys 1-9 pick it).
var selected_hand: int = 0
var balance: Dictionary = {}
## location id -> {"kind", "stacks" or "slots", plus config}
var _locations: Dictionary = {}
var _box_order: Array[String] = []
var _next_box: int = 1
## Number for the next bought shelf's id ("shelf_bought_1"...).
var _next_shelf: int = 1


func _ready() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(BALANCE_PATH))
	balance = data if data is Dictionary else {}
	carry_limit = int(balance.get("carry_limit", 12))
	hotbar_size = clampi(int(balance.get("hotbar_slots", 9)), 1, 9)
	max_carried_boxes = int(balance.get("max_carried_boxes", 3))
	bag_rows = maxi(int(balance.get("bag_rows", 3)), 1)
	bag_unlocked_rows = clampi(int(balance.get("bag_unlocked_rows", 1)), 1, bag_rows)
	reset_to_starter()
	GameState.new_game_started.connect(reset_to_starter)


# ================================================================ setup
## Empties everything, then adds the fixtures and the new-game starter stock.
func reset_to_starter() -> void:
	_reset_empty()
	for entry: Dictionary in balance.get("starter_boxes", []):
		add_delivery_box(str(entry["product"]), int(entry["qty"]))
	for entry: Dictionary in balance.get("starter_storage", []):
		_add_to_stacks(_locations[str(entry["location"])], str(entry["product"]), int(entry["qty"]))
	_emit_all()


func _reset_empty() -> void:
	_locations.clear()
	_box_order.clear()
	_next_box = 1
	_next_shelf = 1
	var fixtures: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES_PATH))
	if not (fixtures is Dictionary):
		push_error("InventoryManager: could not read %s" % FIXTURES_PATH)
		return
	for shelf: Dictionary in fixtures.get("shelves", []):
		var slots: Array = []
		for i in int(shelf["slots"]):
			slots.append({"product": "", "qty": 0})
		_locations[str(shelf["id"])] = {
			"kind": KIND_SHELF, "type": str(shelf["type"]), "slot_capacity": int(shelf["slot_capacity"]),
			"working": bool(shelf.get("working", true)), "slots": slots, "custom_name": "",
			"category": "",
		}
	for rack: Dictionary in fixtures.get("storage", []):
		_locations[str(rack["id"])] = {
			"kind": KIND_STORAGE, "name": str(rack.get("name", rack["id"])),
			"capacity": int(rack["capacity"]), "stacks": [],
		}
	for i in hotbar_size:
		_locations[hand_id(i)] = {"kind": KIND_HAND, "stacks": [], "box": ""}
	selected_hand = 0


# ================================================================ queries
func has_location(location_id: String) -> bool:
	return location_id == CARRIED or _locations.has(location_id)


func get_kind(location_id: String) -> String:
	if location_id == CARRIED:
		return KIND_CARRIED
	return str(_locations.get(location_id, {}).get("kind", ""))


## Ids of every location of one kind (shelves and racks in fixture order, boxes by arrival).
func get_location_ids(kind: String) -> Array[String]:
	if kind == KIND_BOX:
		return _box_order.duplicate()
	var ids: Array[String] = []
	for id: String in _locations:
		if _locations[id]["kind"] == kind:
			ids.append(id)
	return ids


## Units of a product in a location.
func count(location_id: String, product_id: String) -> int:
	if location_id == CARRIED:
		var carried := 0
		for i in hotbar_size:
			carried += count(hand_id(i), product_id)
		return carried
	var loc: Dictionary = _locations.get(location_id, {})
	var total := 0
	for entry: Dictionary in _entries(loc):
		if entry["product"] == product_id:
			total += int(entry["qty"])
	return total


## All units in a location.
func total_units(location_id: String) -> int:
	if location_id == CARRIED:
		var carried := 0
		for i in hotbar_size:
			carried += total_units(hand_id(i))
		return carried
	var total := 0
	for entry: Dictionary in _entries(_locations.get(location_id, {})):
		total += int(entry["qty"])
	return total


## Units of a product everywhere (boxes, storage, hands, shelves, baskets).
func total_in_store(product_id: String) -> int:
	var total := 0
	for id: String in _locations:
		total += count(id, product_id)
	return total


## Non-empty stacks of a box, rack, hands or basket: [{"product", "qty"}] (copies).
func get_stacks(location_id: String) -> Array[Dictionary]:
	if location_id == CARRIED:
		var merged: Array[Dictionary] = []
		for i in hotbar_size:
			for stack in get_stacks(hand_id(i)):
				var found := false
				for m in merged:
					if m["product"] == stack["product"]:
						m["qty"] = int(m["qty"]) + int(stack["qty"])
						found = true
				if not found:
					merged.append(stack)
		return merged
	var result: Array[Dictionary] = []
	for entry: Dictionary in _entries(_locations.get(location_id, {})):
		if int(entry["qty"]) > 0:
			result.append({"product": entry["product"], "qty": int(entry["qty"])})
	return result


## A shelf's slots: [{"product", "qty", "capacity"}] (copies, includes empty slots).
func get_shelf_slots(shelf_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var loc: Dictionary = _locations.get(shelf_id, {})
	if loc.get("kind") != KIND_SHELF:
		return result
	for slot: Dictionary in loc["slots"]:
		result.append({"product": slot["product"], "qty": int(slot["qty"]), "capacity": int(loc["slot_capacity"])})
	return result


## Shelf config: {"type", "slot_capacity", "working", "slots", "capacity"}; {} if not a shelf.
func get_shelf_info(shelf_id: String) -> Dictionary:
	var loc: Dictionary = _locations.get(shelf_id, {})
	if loc.get("kind") != KIND_SHELF:
		return {}
	return {"type": loc["type"], "slot_capacity": loc["slot_capacity"], "working": loc["working"],
		"slots": loc["slots"].size(), "capacity": loc["slots"].size() * int(loc["slot_capacity"])}


# ---------------------------------------------------------------- shelf names (section 4B)
## A shelf's name and its accepted categories are separate: names are labels only.
## The name shown for a shelf: the player's custom name, else the suggested one.
func get_shelf_name(shelf_id: String) -> String:
	var custom := get_custom_shelf_name(shelf_id)
	return custom if custom != "" else get_suggested_shelf_name(shelf_id)


func get_custom_shelf_name(shelf_id: String) -> String:
	return str(_locations.get(shelf_id, {}).get("custom_name", ""))


## A name from the shelf's contents: one subcategory -> its name ("Chips"); one category
## -> its name ("Snacks"); two categories -> "Snacks and Bakery". Empty or very mixed
## shelves use what the shelf type accepts, or the type name.
func get_suggested_shelf_name(shelf_id: String) -> String:
	var info := get_shelf_info(shelf_id)
	if info.is_empty():
		return ""
	var subs: Array[String] = []
	var cats: Array[String] = []
	for slot in get_shelf_slots(shelf_id):
		if int(slot["qty"]) <= 0:
			continue
		var sub := ProductDatabase.get_subcategory(slot["product"])
		var cat := ProductDatabase.get_category(slot["product"])
		if not sub in subs:
			subs.append(sub)
		if not cat in cats:
			cats.append(cat)
	if subs.size() == 1:
		return ProductDatabase.get_subcategory_name(subs[0])
	if cats.size() == 1:
		return ProductDatabase.get_category_name(cats[0])
	if cats.size() == 2:
		return "%s and %s" % [ProductDatabase.get_category_name(cats[0]), ProductDatabase.get_category_name(cats[1])]
	if cats.is_empty():
		if get_shelf_category(shelf_id) != "":
			return ProductDatabase.get_category_name(get_shelf_category(shelf_id))
		var accepts := ProductDatabase.get_shelf_type_accepts(info["type"])
		if accepts.size() == 1:
			return accepts[0]
		if accepts.size() == 2:
			return "%s and %s" % accepts
	return ProductDatabase.get_shelf_type_name(info["type"])


## Sets a custom name (printable ASCII, trimmed, at most MAX_SHELF_NAME characters).
## An empty name goes back to the suggested name. Never touches contents or rules.
func set_shelf_name(shelf_id: String, new_name: String) -> bool:
	if get_kind(shelf_id) != KIND_SHELF:
		return false
	_locations[shelf_id]["custom_name"] = sanitize_name(new_name)
	shelf_renamed.emit(shelf_id)
	location_changed.emit(shelf_id)
	return true


func reset_shelf_name(shelf_id: String) -> bool:
	return set_shelf_name(shelf_id, "")


## The product category the player chose for a shelf when placing it ("" = mixed: the
## shelf type's own rules).
func get_shelf_category(shelf_id: String) -> String:
	return str(_locations.get(shelf_id, {}).get("category", ""))


## Sets a shelf's category (section 4B). Only an empty shelf can change it: the player
## picks it when they put the shelf down. "" = mixed. False when refused.
func set_shelf_category(shelf_id: String, category: String) -> bool:
	if get_kind(shelf_id) != KIND_SHELF or total_units(shelf_id) > 0:
		return false
	if category != "" and not ProductDatabase.has_category(category):
		return false
	_locations[shelf_id]["category"] = category
	shelf_category_changed.emit(shelf_id)
	location_changed.emit(shelf_id)
	return true


static func sanitize_name(text: String) -> String:
	var out := ""
	for i in text.length():
		var code := text.unicode_at(i)
		if code >= 32 and code <= 126:
			out += text[i]
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.strip_edges().left(MAX_SHELF_NAME).strip_edges()


## Categories and subcategories of the products on a shelf right now:
## {category_id: [subcategory ids]} in data order.
func get_shelf_contents_categories(shelf_id: String) -> Dictionary:
	var result := {}
	var products: Array = []
	for slot in get_shelf_slots(shelf_id):
		if int(slot["qty"]) > 0:
			products.append(slot["product"])
	for cid in ProductDatabase.categories_of(products):
		var subs: Array[String] = []
		for pid in products:
			var sub := ProductDatabase.get_subcategory(pid)
			if ProductDatabase.get_category(pid) == cid and not sub in subs:
				subs.append(sub)
		result[cid] = subs
	return result


func get_storage_name(rack_id: String) -> String:
	return str(_locations.get(rack_id, {}).get("name", "Storage"))


func get_storage_capacity(rack_id: String) -> int:
	return int(_locations.get(rack_id, {}).get("capacity", 0))


func is_box_open(box_id: String) -> bool:
	return bool(_locations.get(box_id, {}).get("opened", false))


func carried_total() -> int:
	return total_units(CARRIED)


# ================================================================ hotbar (section 4B)
static func hand_id(index: int) -> String:
	return "hand_%d" % (index + 1)


## Slot index of a hand id, or -1.
func hand_index(location_id: String) -> int:
	if not location_id.begins_with("hand_"):
		return -1
	var i := location_id.trim_prefix("hand_").to_int() - 1
	return i if i >= 0 and i < hotbar_size else -1


## What a hotbar slot holds: {"box": box id or "", "product": id or "", "qty": units}.
## For a box, product and qty describe the box's contents.
func get_hand(index: int) -> Dictionary:
	var loc: Dictionary = _locations.get(hand_id(index), {})
	if loc.is_empty():
		return {"box": "", "product": "", "qty": 0}
	var box_id := str(loc["box"])
	var stacks := get_stacks(box_id if box_id != "" else hand_id(index))
	var flatpack := get_flatpack_kind(box_id) if box_id != "" else ""
	if stacks.is_empty():
		return {"box": box_id, "product": "", "qty": 0, "flatpack": flatpack}
	return {"box": box_id, "product": stacks[0]["product"], "qty": total_units(box_id if box_id != "" else hand_id(index)),
		"flatpack": flatpack}


func is_hand_empty(index: int) -> bool:
	var h := get_hand(index)
	return h["box"] == "" and int(h["qty"]) == 0


func select_hand(index: int) -> void:
	if index < 0 or index >= hotbar_size or index == selected_hand:
		return
	selected_hand = index
	hand_selected.emit(index)
	hotbar_changed.emit()


func get_selected_hand() -> Dictionary:
	return get_hand(selected_hand)


## The location the player's hands take from right now: the held box's id, the selected
## slot's id when it holds a loose stack, or "" when the hands are empty.
func held_location() -> String:
	var h := get_selected_hand()
	if h["box"] != "" and is_flatpack(h["box"]):
		return ""  # a flat-pack holds no stock: shelves treat the hands as free
	if h["box"] != "":
		return h["box"]
	return hand_id(selected_hand) if int(h["qty"]) > 0 else ""


func held_box_count() -> int:
	var n := 0
	for i in hotbar_size:
		if _locations[hand_id(i)]["box"] != "":
			n += 1
	return n


## Hotbar slot holding a box, or -1 when it is on the floor.
func get_box_slot(box_id: String) -> int:
	return int(_locations.get(box_id, {}).get("held", -1))


func is_box_held(box_id: String) -> bool:
	return get_box_slot(box_id) >= 0


## Why the player can't pick up a box ("" = they can).
func can_pick_up_box(box_id: String) -> String:
	if get_kind(box_id) != KIND_BOX:
		return "There's no box there."
	if is_box_held(box_id):
		return "You're already holding it."
	if held_box_count() >= max_carried_boxes:
		return "You can only carry %d boxes at once." % max_carried_boxes
	if _free_hand() < 0:
		return "Your hotbar is full."
	return ""


## Puts a box into a hotbar slot: the selected one when it's empty, else the first empty
## one. The box's contents stay in the box. Returns the slot, or -1 when refused.
func pick_up_box(box_id: String) -> int:
	if can_pick_up_box(box_id) != "":
		return -1
	var slot := _free_hand()
	_locations[hand_id(slot)]["box"] = box_id
	_locations[box_id]["held"] = slot
	select_hand(slot)
	location_changed.emit(box_id)
	location_changed.emit(hand_id(slot))
	hotbar_changed.emit()
	return slot


## Takes a held box out of the hotbar and stands it on the floor of a map at pos (map
## pixels). Boxes can be put down on any map; they stay there until picked up again.
func put_down_box(box_id: String, pos: Vector2, map_id: String = BOX_HOME_MAP) -> bool:
	var slot := get_box_slot(box_id)
	if slot < 0 or map_id == "":
		return false
	_locations[hand_id(slot)]["box"] = ""
	_locations[box_id]["held"] = -1
	_locations[box_id]["pos"] = pos
	_locations[box_id]["map"] = map_id
	location_changed.emit(box_id)
	location_changed.emit(hand_id(slot))
	hotbar_changed.emit()
	return true


## Flattens and recycles an empty box the player is holding. False if it isn't one.
func discard_empty_box(box_id: String) -> bool:
	if get_kind(box_id) != KIND_BOX or not is_box_held(box_id) or total_units(box_id) > 0:
		return false
	_remove_box(box_id)
	return true


## Where a box stands on the floor, or null while it has no spot yet (new deliveries).
func get_box_position(box_id: String) -> Variant:
	return _locations.get(box_id, {}).get("pos")


## The map a box on the floor stands on (new deliveries arrive at Corner Stop).
func get_box_map(box_id: String) -> String:
	return str(_locations.get(box_id, {}).get("map", BOX_HOME_MAP))


## Moves a box that is on the floor (used when the store lays out new deliveries).
func set_box_position(box_id: String, pos: Vector2) -> void:
	if get_kind(box_id) == KIND_BOX and not is_box_held(box_id):
		_locations[box_id]["pos"] = pos


## The selected slot if it is empty, else the first empty slot; -1 when none.
func _free_hand() -> int:
	if is_hand_empty(selected_hand):
		return selected_hand
	for i in hotbar_size:
		if is_hand_empty(i):
			return i
	return -1


## Hand slots that will receive qty loose units of a product: [[hand_id, units], ...].
## Slots already holding the product fill first, then the selected slot, then the rest.
func _hand_fill_plan(product_id: String, qty: int) -> Array:
	var plan: Array = []
	var left := qty
	var max_stack := ProductDatabase.get_max_stack(product_id)
	var order: Array[int] = []
	for i in hotbar_size:
		if _locations[hand_id(i)]["box"] == "" and count(hand_id(i), product_id) > 0:
			order.append(i)
	if is_hand_empty(selected_hand):
		order.append(selected_hand)
	for i in hotbar_size:
		if is_hand_empty(i) and not order.has(i):
			order.append(i)
	for i in order:
		if left <= 0:
			break
		var put := mini(left, max_stack - count(hand_id(i), product_id))
		if put > 0:
			plan.append([hand_id(i), put])
			left -= put
	return plan


## Hand slots to take loose units from, the selected slot first: [[hand_id, units], ...].
func _hand_take_plan(product_id: String, qty: int) -> Array:
	var plan: Array = []
	var left := qty
	var order: Array[int] = [selected_hand]
	for i in range(hotbar_size - 1, -1, -1):
		if i != selected_hand:
			order.append(i)
	for i in order:
		var have := count(hand_id(i), product_id)
		if have > 0 and left > 0:
			plan.append([hand_id(i), mini(have, left)])
			left -= mini(have, left)
	return plan


# ================================================================ rules
## Why a move cannot happen, as a short player-facing sentence; "" when it can.
func can_move(from_id: String, to_id: String, product_id: String, qty: int, to_slot: int = -1) -> String:
	if not has_location(from_id) or not has_location(to_id) or from_id == to_id:
		return "That can't go there."
	if not ProductDatabase.has_product(product_id):
		return "Unknown product."
	if qty <= 0:
		return "Choose how many first."
	var name := ProductDatabase.get_product_name(product_id)
	if get_kind(from_id) == KIND_BOX and not _locations[from_id].get("opened", false):
		return "Open the box first."
	if count(from_id, product_id) < qty:
		return "There aren't enough %s here." % name
	var room := _room_for(to_id, product_id, to_slot, from_id)
	if room.has("reason"):
		return str(room["reason"])
	if int(room["room"]) < qty:
		return str(room["full_reason"])
	return ""


## The most units of a product that can move right now (0 if none).
func max_movable(from_id: String, to_id: String, product_id: String, to_slot: int = -1) -> int:
	if can_move(from_id, to_id, product_id, 1, to_slot) != "":
		return 0
	return mini(count(from_id, product_id), int(_room_for(to_id, product_id, to_slot, from_id)["room"]))


## How much a destination can take: {"room", "full_reason"} or {"reason"} when refused outright.
## from_id: a move between two loose hand slots doesn't change how much is carried.
func _room_for(to_id: String, product_id: String, to_slot: int, from_id: String = "") -> Dictionary:
	var name := ProductDatabase.get_product_name(product_id)
	if to_id == CARRIED:
		var by_limit := carry_limit - carried_total()
		if by_limit <= 0:
			return {"room": 0, "full_reason": "Your hands are full (%d/%d)." % [carried_total(), carry_limit]}
		var by_slots := 0
		for pair: Array in _hand_fill_plan(product_id, 1 << 20):
			by_slots += int(pair[1])
		if by_slots <= 0:
			return {"room": 0, "full_reason": "No free hotbar slot for %s." % name}
		return {"room": mini(by_limit, by_slots), "full_reason": "You can only carry %d more." % mini(by_limit, by_slots)}
	var to: Dictionary = _locations[to_id]
	match to["kind"]:
		KIND_HAND:
			if to["box"] != "":
				return {"reason": "That slot is holding a box."}
			var stacks: Array = to["stacks"]
			if not stacks.is_empty() and stacks[0]["product"] != product_id:
				return {"reason": "That slot holds something else."}
			var by_limit := carry_limit - carried_total()
			if get_kind(from_id) == KIND_HAND:
				by_limit = 1 << 20  # just rearranging the bag
			var by_stack := ProductDatabase.get_max_stack(product_id) - count(to_id, product_id)
			if by_limit <= 0:
				return {"room": 0, "full_reason": "Your hands are full (%d/%d)." % [carried_total(), carry_limit]}
			if by_stack <= 0:
				return {"room": 0, "full_reason": "That slot is full."}
			return {"room": mini(by_limit, by_stack), "full_reason": "You can only carry %d more." % mini(by_limit, by_stack)}
		KIND_BOX:
			# Any box takes stock one product at a time, held or on the floor (section 4B,
			# 2026-12-05): one product per box, up to a full case. A flat-pack holds a shelf.
			if is_flatpack(to_id):
				return {"reason": "That's a flat-pack shelf, not a box for stock."}
			var stacks: Array = to["stacks"]
			if not stacks.is_empty() and stacks[0]["product"] != product_id:
				return {"reason": "This box holds something else."}
			var free_box := ProductDatabase.get_case_size(product_id) - count(to_id, product_id)
			if free_box <= 0:
				return {"room": 0, "full_reason": "The box is full."}
			return {"room": free_box, "full_reason": "The box only has room for %d more." % free_box}
		KIND_STORAGE:
			var free: int = int(to["capacity"]) - total_units(to_id)
			return {"room": free, "full_reason": "This rack only has room for %d more." % maxi(free, 0)}
		KIND_SHELF:
			if not to["working"]:
				return {"reason": "This one is out of order."}
			var refusal := ProductDatabase.shelf_refusal(product_id, to["type"], str(to.get("category", "")))
			if refusal != "":
				return {"reason": refusal}
			if to_slot >= 0:
				var slot := _target_slot(to, product_id, to_slot)
				if slot < 0:
					return {"reason": "That space holds something else."}
				var free_slot: int = int(to["slot_capacity"]) - int(to["slots"][slot]["qty"])
				return {"room": free_slot, "full_reason": "That space only fits %d more." % free_slot}
			var room := 0
			for i in _fill_order(to, product_id):
				room += int(to["slot_capacity"]) - int(to["slots"][i]["qty"])
			if room <= 0:
				return {"reason": "This shelf is full." if _is_shelf_full(to) else "There's no free space for %s here." % name}
			return {"room": room, "full_reason": "Only %d more fit on this shelf." % room}
		KIND_BASKET:
			return {"room": 1 << 30, "full_reason": ""}
	return {"reason": "That can't go there."}


func _is_shelf_full(shelf: Dictionary) -> bool:
	for slot: Dictionary in shelf["slots"]:
		if int(slot["qty"]) < int(shelf["slot_capacity"]):
			return false
	return true


## Which slot a product goes into: the requested one (if empty or same product), else the
## first slot with the same product and room, else the first empty slot. -1 if none.
func _target_slot(shelf: Dictionary, product_id: String, to_slot: int) -> int:
	var slots: Array = shelf["slots"]
	var cap: int = int(shelf["slot_capacity"])
	if to_slot >= 0:
		if to_slot >= slots.size():
			return -1
		var s: Dictionary = slots[to_slot]
		return to_slot if s["product"] == "" or s["product"] == product_id else -1
	for i in slots.size():
		if slots[i]["product"] == product_id and int(slots[i]["qty"]) < cap:
			return i
	for i in slots.size():
		if slots[i]["product"] == "":
			return i
	return -1


## Slots an automatic placement fills, in order: spaces already holding the product
## (with room), then empty spaces.
func _fill_order(shelf: Dictionary, product_id: String) -> Array[int]:
	var order: Array[int] = []
	var slots: Array = shelf["slots"]
	for i in slots.size():
		if slots[i]["product"] == product_id and int(slots[i]["qty"]) < int(shelf["slot_capacity"]):
			order.append(i)
	for i in slots.size():
		if slots[i]["product"] == "":
			order.append(i)
	return order


## Which shelf slot a move would fill first (for placement animations), or -1.
func preview_slot(shelf_id: String, product_id: String, to_slot: int = -1) -> int:
	var loc: Dictionary = _locations.get(shelf_id, {})
	return _target_slot(loc, product_id, to_slot) if loc.get("kind") == KIND_SHELF else -1


# ================================================================ changes
## Moves units between locations. All-or-nothing: returns false (and changes nothing)
## if any rule fails. from_slot picks the shelf slot to take from (-1 = any).
func move(from_id: String, to_id: String, product_id: String, qty: int, to_slot: int = -1, from_slot: int = -1) -> bool:
	if can_move(from_id, to_id, product_id, qty, to_slot) != "":
		return false
	if to_id == CARRIED or from_id == CARRIED:
		return _move_via_hands(from_id, to_id, product_id, qty, to_slot, from_slot)
	var from: Dictionary = _locations[from_id]
	if from["kind"] == KIND_SHELF and from_slot >= 0:
		var s: Dictionary = from["slots"][from_slot]
		if s["product"] != product_id or int(s["qty"]) < qty:
			return false
	var to: Dictionary = _locations[to_id]
	var targets: Array[int] = []
	if to["kind"] == KIND_SHELF:
		if to_slot >= 0:
			targets.append(_target_slot(to, product_id, to_slot))
		else:
			targets = _fill_order(to, product_id)
	_remove(from, product_id, qty, from_slot)
	if to["kind"] == KIND_SHELF:
		var left := qty
		for slot in targets:
			var put := mini(left, int(to["slot_capacity"]) - int(to["slots"][slot]["qty"]))
			if put <= 0:
				continue
			to["slots"][slot]["product"] = product_id
			to["slots"][slot]["qty"] = int(to["slots"][slot]["qty"]) + put
			left -= put
	else:
		_add_to_stacks(to, product_id, qty)
	stock_moved.emit(from_id, to_id, product_id, qty)
	location_changed.emit(to_id)
	# An emptied box stays where it is (on the floor or in hand) so it can be refilled;
	# the player flattens it by picking it up and pressing E at an empty spot.
	location_changed.emit(from_id)
	var held_box: bool = (from["kind"] == KIND_BOX and is_box_held(from_id)) or (to["kind"] == KIND_BOX and is_box_held(to_id))
	if from["kind"] == KIND_HAND or to["kind"] == KIND_HAND or held_box:
		location_changed.emit(CARRIED)
		hotbar_changed.emit()
	return true


## "carried" moves: split over the hand slots (already checked by can_move).
func _move_via_hands(from_id: String, to_id: String, product_id: String, qty: int, to_slot: int, from_slot: int) -> bool:
	var plan := _hand_fill_plan(product_id, qty) if to_id == CARRIED else _hand_take_plan(product_id, qty)
	var ok := true
	for pair: Array in plan:
		if to_id == CARRIED:
			ok = move(from_id, str(pair[0]), product_id, int(pair[1]), -1, from_slot) and ok
		else:
			ok = move(str(pair[0]), to_id, product_id, int(pair[1]), to_slot) and ok
	return ok


## Swaps everything in two hotbar slots (a loose stack or a whole box), for rearranging
## the bag. Nothing is created or lost. False when either slot doesn't exist.
func swap_hands(a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0 or a >= hotbar_size or b >= hotbar_size:
		return false
	var la: Dictionary = _locations[hand_id(a)]
	var lb: Dictionary = _locations[hand_id(b)]
	var stacks: Array = la["stacks"]
	var box := str(la["box"])
	la["stacks"] = lb["stacks"]
	la["box"] = lb["box"]
	lb["stacks"] = stacks
	lb["box"] = box
	if str(la["box"]) != "":
		_locations[str(la["box"])]["held"] = a
	if str(lb["box"]) != "":
		_locations[str(lb["box"])]["held"] = b
	location_changed.emit(hand_id(a))
	location_changed.emit(hand_id(b))
	location_changed.emit(CARRIED)
	hotbar_changed.emit()
	return true


## Takes units out of the store's stock for good (sold back to a supplier, section 4).
## All-or-nothing like move(); a shelf slot can be named. Returns false when refused.
func remove_units(location_id: String, product_id: String, qty: int, from_slot: int = -1) -> bool:
	if qty <= 0 or location_id == CARRIED or not _locations.has(location_id):
		return false
	if get_kind(location_id) == KIND_BOX and is_flatpack(location_id):
		return false
	var loc: Dictionary = _locations[location_id]
	if from_slot >= 0 and loc["kind"] == KIND_SHELF:
		var s: Dictionary = loc["slots"][from_slot]
		if s["product"] != product_id or int(s["qty"]) < qty:
			return false
	elif count(location_id, product_id) < qty:
		return false
	_remove(loc, product_id, qty, from_slot)
	location_changed.emit(location_id)
	if loc["kind"] == KIND_HAND or (loc["kind"] == KIND_BOX and is_box_held(location_id)):
		location_changed.emit(CARRIED)
		hotbar_changed.emit()
	return true


## Takes a flat-pack out of the game (sold back to the furniture maker). False if it isn't one.
func remove_flatpack(box_id: String) -> bool:
	return use_flatpack(box_id)


## A customer takes up to qty units of a product from a shelf into their basket.
## Returns how many were taken: 0 when the shelf has none (Milestone 4 uses this).
func take_for_customer(shelf_id: String, product_id: String, qty: int, basket_id: String) -> int:
	if get_kind(shelf_id) != KIND_SHELF or qty <= 0:
		return 0
	if not _locations.has(basket_id):
		_locations[basket_id] = {"kind": KIND_BASKET, "stacks": []}
	var taken := mini(qty, count(shelf_id, product_id))
	if taken <= 0 or not move(shelf_id, basket_id, product_id, taken):
		return 0
	return taken


## Removes a customer's basket and returns what was in it (after checkout or leaving).
func clear_basket(basket_id: String) -> Array[Dictionary]:
	var stacks := get_stacks(basket_id)
	if get_kind(basket_id) == KIND_BASKET:
		_locations.erase(basket_id)
	return stacks


## Adds a new, closed delivery box holding one product. Returns its id.
func add_delivery_box(product_id: String, qty: int) -> String:
	if not ProductDatabase.has_product(product_id) or qty <= 0:
		push_warning("InventoryManager: bad delivery box %s x%d" % [product_id, qty])
		return ""
	var id := "box_%d" % _next_box
	_next_box += 1
	_locations[id] = {"kind": KIND_BOX, "opened": false, "stacks": [{"product": product_id, "qty": qty}], "held": -1}
	_box_order.append(id)
	box_added.emit(id)
	return id


## Adds a flat-pack furniture box (a bought shelf waiting to be placed). Returns its id.
func add_flatpack_box(furniture_kind: String) -> String:
	if not Furniture.get_kinds().get(furniture_kind, {}).has("shelf"):
		push_warning("InventoryManager: unknown flat-pack '%s'" % furniture_kind)
		return ""
	var id := "box_%d" % _next_box
	_next_box += 1
	_locations[id] = {"kind": KIND_BOX, "opened": false, "stacks": [], "held": -1, "furniture": furniture_kind}
	_box_order.append(id)
	box_added.emit(id)
	return id


func is_flatpack(box_id: String) -> bool:
	return get_flatpack_kind(box_id) != ""


## The furniture kind inside a flat-pack box ("" for product boxes).
func get_flatpack_kind(box_id: String) -> String:
	return str(_locations.get(box_id, {}).get("furniture", ""))


## Unpacks a held or floor flat-pack (its shelf has been placed). False if it isn't one.
func use_flatpack(box_id: String) -> bool:
	if not is_flatpack(box_id):
		return false
	_remove_box(box_id)
	hotbar_changed.emit()
	return true


# ================================================================ bought shelves
## Makes a new, empty shelf location for a bought furniture kind (data/store/furniture.json
## "shelf": type, slots, slot_capacity). Returns its id, or "" for an unknown kind.
func add_bought_shelf(furniture_kind: String, shelf_id: String = "") -> String:
	var spec: Dictionary = Furniture.get_kinds().get(furniture_kind, {}).get("shelf", {})
	if spec.is_empty() or not ProductDatabase.has_shelf_type(str(spec.get("type", ""))):
		return ""
	if shelf_id == "":
		shelf_id = "shelf_bought_%d" % _next_shelf
		_next_shelf += 1
	if has_location(shelf_id):
		return ""
	var slots: Array = []
	for i in int(spec.get("slots", 1)):
		slots.append({"product": "", "qty": 0})
	_locations[shelf_id] = {
		"kind": KIND_SHELF, "type": str(spec["type"]), "slot_capacity": int(spec.get("slot_capacity", 8)),
		"working": true, "slots": slots, "custom_name": "", "category": "", "furniture_kind": furniture_kind,
	}
	shelf_added.emit(shelf_id)
	return shelf_id


## Removes an empty bought shelf (its placement was cancelled). False otherwise.
func remove_bought_shelf(shelf_id: String) -> bool:
	if get_shelf_furniture_kind(shelf_id) == "" or total_units(shelf_id) > 0:
		return false
	_locations.erase(shelf_id)
	shelf_removed.emit(shelf_id)
	return true


## Bought shelves, in the order they were made.
func get_bought_shelves() -> Array[String]:
	var ids: Array[String] = []
	for id: String in _locations:
		if get_shelf_furniture_kind(id) != "":
			ids.append(id)
	return ids


## The furniture kind of a bought shelf ("" for the store's built-in shelves).
func get_shelf_furniture_kind(shelf_id: String) -> String:
	var loc: Dictionary = _locations.get(shelf_id, {})
	return str(loc.get("furniture_kind", "")) if loc.get("kind") == KIND_SHELF else ""


func open_box(box_id: String) -> bool:
	var loc: Dictionary = _locations.get(box_id, {})
	if loc.get("kind") != KIND_BOX or loc.get("opened", false):
		return false
	loc["opened"] = true
	location_changed.emit(box_id)
	return true


func _remove(loc: Dictionary, product_id: String, qty: int, from_slot: int) -> void:
	var remaining := qty
	if loc["kind"] == KIND_SHELF:
		var order: Array = range(loc["slots"].size())
		if from_slot >= 0:
			order = [from_slot]
		else:
			order.reverse()  # take from the last-filled facing first
		for i: int in order:
			var s: Dictionary = loc["slots"][i]
			if s["product"] != product_id or remaining <= 0:
				continue
			var take: int = mini(remaining, int(s["qty"]))
			s["qty"] = int(s["qty"]) - take
			remaining -= take
			if int(s["qty"]) == 0:
				s["product"] = ""
		return
	for entry: Dictionary in loc["stacks"]:
		if entry["product"] == product_id and remaining > 0:
			var take: int = mini(remaining, int(entry["qty"]))
			entry["qty"] = int(entry["qty"]) - take
			remaining -= take
	loc["stacks"] = loc["stacks"].filter(func(e: Dictionary) -> bool: return int(e["qty"]) > 0)


func _add_to_stacks(loc: Dictionary, product_id: String, qty: int) -> void:
	for entry: Dictionary in loc["stacks"]:
		if entry["product"] == product_id:
			entry["qty"] = int(entry["qty"]) + qty
			return
	loc["stacks"].append({"product": product_id, "qty": qty})


func _remove_box(box_id: String) -> void:
	var slot := get_box_slot(box_id)
	if slot >= 0:
		_locations[hand_id(slot)]["box"] = ""
	_locations.erase(box_id)
	_box_order.erase(box_id)
	box_removed.emit(box_id)
	if slot >= 0:
		location_changed.emit(hand_id(slot))
		location_changed.emit(CARRIED)
		hotbar_changed.emit()


func _entries(loc: Dictionary) -> Array:
	if loc.is_empty():
		return []
	return loc["slots"] if loc["kind"] == KIND_SHELF else loc["stacks"]


func _emit_all() -> void:
	for id: String in _locations:
		location_changed.emit(id)
	location_changed.emit(CARRIED)
	hotbar_changed.emit()


# ================================================================ save / load
func to_dict() -> Dictionary:
	var shelves := {}
	var names := {}
	var categories := {}
	var bought := {}
	for id in get_bought_shelves():
		bought[id] = get_shelf_furniture_kind(id)
	var storage := {}
	for id: String in _locations:
		var loc: Dictionary = _locations[id]
		if loc["kind"] == KIND_SHELF:
			shelves[id] = loc["slots"].duplicate(true)
			if loc["custom_name"] != "":
				names[id] = loc["custom_name"]
			if str(loc.get("category", "")) != "":
				categories[id] = loc["category"]
		elif loc["kind"] == KIND_STORAGE:
			storage[id] = loc["stacks"].duplicate(true)
	var boxes: Array = []
	for id in _box_order:
		var box: Dictionary = _locations[id]
		var entry := {"id": id, "opened": box["opened"], "contents": box["stacks"].duplicate(true), "held": get_box_slot(id)}
		if box.get("pos") is Vector2:
			entry["x"] = box["pos"].x
			entry["y"] = box["pos"].y
		if get_box_map(id) != BOX_HOME_MAP:
			entry["map"] = get_box_map(id)
		if is_flatpack(id):
			entry["furniture"] = get_flatpack_kind(id)
		boxes.append(entry)
	var hands: Array = []
	for i in hotbar_size:
		hands.append(_locations[hand_id(i)]["stacks"].duplicate(true))
	return {"shelves": shelves, "shelf_names": names, "shelf_categories": categories, "storage": storage,
		"bought_shelves": bought, "next_shelf": _next_shelf, "boxes": boxes,
		"hands": hands, "selected_hand": selected_hand, "next_box": _next_box}


## Validates the whole section first; on bad data nothing changes and false is returned.
## Unknown fixtures or products (e.g. removed in a later version) are skipped with a warning.
func from_dict(data: Dictionary) -> bool:
	if not is_valid_section(data):
		return false
	_reset_empty()
	var bought: Dictionary = data.get("bought_shelves", {})
	for id: String in bought:
		if add_bought_shelf(str(bought[id]), id) == "":
			push_warning("InventoryManager: save mentions unknown bought shelf '%s'" % id)
	_next_shelf = maxi(int(data.get("next_shelf", 1)), bought.size() + 1)
	for id: String in data["shelves"]:
		if get_kind(id) != KIND_SHELF:
			push_warning("InventoryManager: save mentions unknown shelf '%s'" % id)
			continue
		var slots: Array = _locations[id]["slots"]
		var saved: Array = data["shelves"][id]
		for i in mini(slots.size(), saved.size()):
			var product := str(saved[i]["product"])
			if product != "" and ProductDatabase.has_product(product) and int(saved[i]["qty"]) > 0:
				slots[i] = {"product": product, "qty": mini(int(saved[i]["qty"]), int(_locations[id]["slot_capacity"]))}
	var names: Dictionary = data.get("shelf_names", {})
	for id: String in names:
		if get_kind(id) == KIND_SHELF:
			_locations[id]["custom_name"] = sanitize_name(str(names[id]))
	var categories: Dictionary = data.get("shelf_categories", {})
	for id: String in categories:
		var cat := str(categories[id])
		if get_kind(id) == KIND_SHELF and ProductDatabase.has_category(cat):
			_locations[id]["category"] = cat
	for id: String in data["storage"]:
		if get_kind(id) != KIND_STORAGE:
			push_warning("InventoryManager: save mentions unknown rack '%s'" % id)
			continue
		_load_stacks(_locations[id], data["storage"][id])
	for box: Dictionary in data["boxes"]:
		var id := str(box["id"])
		_locations[id] = {"kind": KIND_BOX, "opened": bool(box["opened"]), "stacks": [], "held": -1}
		if box.has("x") and box.has("y"):
			_locations[id]["pos"] = Vector2(float(box["x"]), float(box["y"]))
		var flat := str(box.get("furniture", ""))
		if flat != "":
			if not Furniture.get_kinds().get(flat, {}).has("shelf"):
				continue
			_locations[id]["furniture"] = flat
		var box_map := str(box.get("map", BOX_HOME_MAP))
		if box_map != BOX_HOME_MAP and MapRegistry.has_map(box_map):
			_locations[id]["map"] = box_map
		_load_stacks(_locations[id], box["contents"])
		var slot := int(box.get("held", -1))
		_box_order.append(id)
		if slot >= 0 and slot < hotbar_size and _locations[hand_id(slot)]["box"] == "" and held_box_count() < max_carried_boxes:
			_locations[hand_id(slot)]["box"] = id
			_locations[id]["held"] = slot
	# The hotbar (section 4B). v3 saves' carried crate is turned into this by SaveMigrator.
	var hands: Array = data["hands"]
	for i in mini(hands.size(), hotbar_size):
		if _locations[hand_id(i)]["box"] == "":
			_load_stacks(_locations[hand_id(i)], hands[i])
			_locations[hand_id(i)]["stacks"] = _locations[hand_id(i)]["stacks"].slice(0, 1)
	selected_hand = clampi(int(data.get("selected_hand", 0)), 0, hotbar_size - 1)
	_next_box = maxi(int(data["next_box"]), _box_order.size() + 1)
	_emit_all()
	return true


func _load_stacks(loc: Dictionary, saved: Array) -> void:
	for entry: Dictionary in saved:
		var product := str(entry["product"])
		if ProductDatabase.has_product(product) and int(entry["qty"]) > 0:
			_add_to_stacks(loc, product, int(entry["qty"]))
		else:
			push_warning("InventoryManager: skipped saved stock %s" % entry)


## True when data has the shape to_dict() produces (unknown ids are allowed).
static func is_valid_section(data: Dictionary) -> bool:
	if not (data.get("shelves") is Dictionary and data.get("storage") is Dictionary and data.get("boxes") is Array):
		return false
	# The hotbar (section 4B). Older saves are migrated to it by SaveMigrator.
	if not (data.get("hands") is Array):
		return false
	for stacks: Variant in data["hands"]:
		if not (stacks is Array) or not _valid_stacks(stacks):
			return false
	var sel: Variant = data.get("selected_hand", 0)
	if not (sel is float or sel is int):
		return false
	if not (data.get("next_box") is float or data.get("next_box") is int):
		return false
	if not (data.get("shelf_names", {}) is Dictionary) or not (data.get("shelf_categories", {}) is Dictionary):
		return false
	if not (data.get("bought_shelves", {}) is Dictionary):
		return false
	for slots: Variant in data["shelves"].values():
		if not (slots is Array) or not _valid_stacks(slots):
			return false
	for stacks: Variant in data["storage"].values():
		if not (stacks is Array) or not _valid_stacks(stacks):
			return false
	for box: Variant in data["boxes"]:
		if not (box is Dictionary) or not (box.get("id") is String) or not (box.get("opened") is bool):
			return false
		if not (box.get("contents") is Array) or not _valid_stacks(box["contents"]):
			return false
		var held: Variant = box.get("held", -1)
		if not (held is float or held is int):
			return false
		if box.has("x") != box.has("y"):
			return false
		if box.has("map") and not (box["map"] is String):
			return false
		if box.has("furniture") and not (box["furniture"] is String):
			return false
		if box.has("x") and not ((box["x"] is float or box["x"] is int) and (box["y"] is float or box["y"] is int)):
			return false
	return true


static func _valid_stacks(stacks: Array) -> bool:
	for entry: Variant in stacks:
		if not (entry is Dictionary) or not (entry.get("product") is String):
			return false
		var qty: Variant = entry.get("qty")
		if not (qty is float or qty is int) or int(qty) < 0:
			return false
	return true
