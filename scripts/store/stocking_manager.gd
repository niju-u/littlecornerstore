class_name StockingManager
extends Node
## The hands-on stocking flow in the game scene (CLAUDE.md section 4A): opens the right
## menu for the delivery box, storage rack, shelf or order terminal the player uses,
## turns menu choices into InventoryManager / StoreManager calls, and plays the small
## feedback (sounds, a product flying between the player and the fixture).
## It holds no stock itself; every count shown is read back from InventoryManager.

signal menu_closed
## One unit went from the player's hands onto a shelf (E while holding stock).
signal stocked_one(container: ProductContainer, product_id: String)
## One unit went from a shelf into the player's hands (F while holding stock).
signal took_one(container: ProductContainer, product_id: String)
## Something in the chest view couldn't be taken (the reason, for a toast).
signal view_refused(reason: String)

const CARRIED := InventoryManager.CARRIED
const FLY_TIME := 0.18
const SFX := {
	"box_open": preload("res://assets/audio/sfx/box_open.wav"),
	"pickup": preload("res://assets/audio/sfx/pickup.wav"),
	"place": preload("res://assets/audio/sfx/place.wav"),
	"stock": preload("res://assets/audio/sfx/stock.wav"),
	"order": preload("res://assets/audio/sfx/order.wav"),
	"deny": preload("res://assets/audio/sfx/deny.wav"),
	"select": preload("res://assets/audio/sfx/select.wav"),
}

@export var menu_path: NodePath
@export var world_path: NodePath
@export var text_prompt_path: NodePath
@export var category_picker_path: NodePath
@export var shelf_view_path: NodePath
@export var shop_screen_path: NodePath

## The fixture or terminal the open menu belongs to.
var target: Interactable
var _rebuild: Callable
var _cart: Dictionary = {}  # order terminal: product -> cases
var _supplier: String = ""
var _player_ref: WeakRef

@onready var menu: ActionMenu = get_node(menu_path)
@onready var world: Node2D = get_node(world_path)
@onready var text_prompt: TextPrompt = get_node_or_null(text_prompt_path)
@onready var category_picker: CategoryPicker = get_node_or_null(category_picker_path)
@onready var shelf_view: ShelfView = get_node_or_null(shelf_view_path)
@onready var shop_screen: ShopScreen = get_node_or_null(shop_screen_path)
@onready var sfx_player: AudioStreamPlayer = AudioStreamPlayer.new()


func _ready() -> void:
	add_child(sfx_player)
	menu.closed.connect(_on_menu_closed)
	if category_picker:
		category_picker.chosen.connect(func(_id: String) -> void: _on_picker_closed())
		category_picker.cancelled.connect(_on_picker_closed)
	for screen: BagScreen in [shelf_view, shop_screen]:
		if screen == null:
			continue
		screen.closed.connect(func() -> void:
			target = null
			menu_closed.emit())
		screen.sound.connect(play)
		screen.refused.connect(func(reason: String) -> void:
			if reason != "":
				view_refused.emit(reason))


func is_open() -> bool:
	return menu.is_open() or (category_picker != null and category_picker.is_open()) \
		or (shelf_view != null and shelf_view.is_open()) or (shop_screen != null and shop_screen.is_open())


## The chest-style look inside a shelf, delivery box or storage rack (ShelfView): a tap
## of E with empty hands on a shelf, F with empty hands on a box or rack. A box opens on
## the way. False for anything else (try_open handles those).
func try_view(new_target: Interactable, player: Node2D) -> bool:
	var container := new_target as ProductContainer
	if container == null or shelf_view == null or not container.opens_menu():
		return false
	if not (container is Shelf or container is DeliveryBox or container is StorageRack):
		return false
	_player_ref = weakref(player)
	target = container
	if container is DeliveryBox and not InventoryManager.is_box_open(container.fixture_id):
		InventoryManager.open_box(container.fixture_id)
	shelf_view.open(container.fixture_id)
	play("box_open")
	return true


## F with empty hands: a shelf's management panel (rename, category, take back), the
## order and shop menus, or the chest-style view of a box or rack. Returns false when the
## target has none, so the game shows its messages instead.
func try_open(new_target: Interactable, player: Node2D) -> bool:
	_player_ref = weakref(player)
	if new_target is OrderTerminal and shop_screen:
		target = new_target
		open_order_counter()
		return true
	if new_target is FurnitureShop and shop_screen:
		target = new_target
		open_furniture_counter()
		return true
	var container := new_target as ProductContainer
	if container == null or not container.opens_menu():
		return false
	if container is DeliveryBox or container is StorageRack:
		return try_view(container, player)
	if container is Shelf:
		target = container
		_rebuild = _shelf_rows
		menu.open(InventoryManager.get_shelf_name(container.fixture_id), _shelf_rows(), _shelf_subtitle())
		return true
	return false


func close() -> void:
	menu.close()
	if shelf_view and shelf_view.is_open():
		shelf_view.close()
	if shop_screen and shop_screen.is_open():
		shop_screen.close()


func play(sound: String) -> void:
	if SFX.has(sound) and is_inside_tree():
		sfx_player.stream = SFX[sound]
		sfx_player.play()


# ================================================================ one item per E (section 4B)
# The same rules for every place stock is kept: shelves, delivery boxes and storage
# racks (the user's request, 2026-12-05).

## Holding stock (the selected hotbar slot: a box or a loose stack): E moves exactly one
## unit into a shelf, box or rack. A closed held box is opened on the way. Returns "" on
## success, else the reason to show ("This shelf is full.", "The box is empty.", ...).
func stock_one(container: ProductContainer, player: Node2D) -> String:
	_player_ref = weakref(player)
	var hand := InventoryManager.get_selected_hand()
	var from := InventoryManager.held_location()
	if hand["box"] != "" and int(hand["qty"]) == 0:
		play("deny")
		return "The box is empty."
	if from == "":
		return "Your hands are empty."
	if from == container.fixture_id:
		return ""
	var product := str(hand["product"])
	if hand["box"] != "" and not InventoryManager.is_box_open(from):
		InventoryManager.open_box(from)
		play("box_open")
	var reason := InventoryManager.can_move(from, container.fixture_id, product, 1)
	if reason != "":
		play("deny")
		return reason
	var previous := target
	target = container
	do_move(from, container.fixture_id, product, 1)
	target = previous
	stocked_one.emit(container, product)
	return ""


## The reverse of stock_one (F while holding something): moves exactly one unit out of a
## shelf, box or rack into the held box or loose stack, with the same feedback played
## the other way. It takes the held product; an empty held box takes the last-filled
## product. Returns "" on success, else the reason to show.
func take_one(container: ProductContainer, player: Node2D) -> String:
	_player_ref = weakref(player)
	if InventoryManager.held_location() == "":
		return "Hold a box to take items off a shelf."
	var hand := InventoryManager.get_selected_hand()
	var product := str(hand["product"]) if int(hand["qty"]) > 0 else ""
	var pick := _pick_source(container.fixture_id, product)
	if pick.is_empty():
		play("deny")
		if InventoryManager.total_units(container.fixture_id) == 0:
			return _empty_text(container)
		return "There's no %s %s." % [ProductDatabase.get_product_name(product), _where_text(container)]
	var reason := _take(container, str(pick["product"]), 1, int(pick["slot"]))
	if reason == "":
		took_one.emit(container, str(pick["product"]))
	return reason


## Empty hands, a tap of E at a box or rack (or a click in the chest view): takes a
## product out into the hands, as many as can be carried (qty -1) or qty units. With no
## product given, the box's product or the rack's first one. The box stays where it is.
func take_out(container: ProductContainer, player: Node2D, product: String = "", qty: int = -1, from_slot: int = -1) -> String:
	_player_ref = weakref(player)
	if product == "":
		var pick := _pick_source(container.fixture_id, "")
		if pick.is_empty():
			play("deny")
			return _empty_text(container)
		product = str(pick["product"])
		if from_slot < 0:
			from_slot = int(pick["slot"])
	var to := InventoryManager.held_location()
	if to == "":
		to = CARRIED
	if container is DeliveryBox and not InventoryManager.is_box_open(container.fixture_id):
		InventoryManager.open_box(container.fixture_id)
		play("box_open")
	var available := InventoryManager.count(container.fixture_id, product)
	if from_slot >= 0 and InventoryManager.get_kind(container.fixture_id) == InventoryManager.KIND_SHELF:
		available = int(InventoryManager.get_shelf_slots(container.fixture_id)[from_slot]["qty"])
	var most := mini(InventoryManager.max_movable(container.fixture_id, to, product), available)
	if qty > 0:
		most = mini(most, qty)
	if most <= 0:
		play("deny")
		var why := InventoryManager.can_move(container.fixture_id, to, product, 1)
		return why if why != "" else "Your hands are full."
	return _take(container, product, most, from_slot)


## Where a product would come from: {"product", "slot"} (slot -1 for boxes and racks),
## {} when there is none. A shelf gives its last-filled space with the product.
func _pick_source(location_id: String, product: String) -> Dictionary:
	if InventoryManager.get_kind(location_id) == InventoryManager.KIND_SHELF:
		var slots := InventoryManager.get_shelf_slots(location_id)
		for i in range(slots.size() - 1, -1, -1):
			if int(slots[i]["qty"]) > 0 and (product == "" or slots[i]["product"] == product):
				return {"product": str(slots[i]["product"]), "slot": i}
		return {}
	var stacks := InventoryManager.get_stacks(location_id)
	if product == "":
		return {"product": str(stacks[0]["product"]), "slot": -1} if not stacks.is_empty() else {}
	return {"product": product, "slot": -1} if InventoryManager.count(location_id, product) > 0 else {}


func _take(container: ProductContainer, product: String, qty: int, from_slot: int) -> String:
	var to := InventoryManager.held_location()
	if to == "":
		to = CARRIED
	var hand := InventoryManager.get_selected_hand()
	if hand["box"] != "" and not InventoryManager.is_box_open(to):
		InventoryManager.open_box(to)
		play("box_open")
	if container is DeliveryBox and not InventoryManager.is_box_open(container.fixture_id):
		InventoryManager.open_box(container.fixture_id)
		play("box_open")
	var reason := InventoryManager.can_move(container.fixture_id, to, product, qty)
	if reason != "":
		play("deny")
		return reason
	var previous := target
	target = container
	do_move(container.fixture_id, to, product, qty, -1, from_slot)
	target = previous
	return ""


func _empty_text(container: ProductContainer) -> String:
	if container is DeliveryBox:
		return "The box is empty."
	if container is StorageRack:
		return "Nothing is stored here."
	return "This shelf is empty."


func _where_text(container: ProductContainer) -> String:
	if container is DeliveryBox:
		return "in this box"
	if container is StorageRack:
		return "on this rack"
	return "on this shelf"


# ================================================================ moves
## Moves stock and updates the open menu. Returns true on success.
func do_move(from_id: String, to_id: String, product_id: String, qty: int, to_slot: int = -1, from_slot: int = -1) -> bool:
	var slot := InventoryManager.preview_slot(to_id, product_id, to_slot)
	if not InventoryManager.move(from_id, to_id, product_id, qty, to_slot, from_slot):
		play("deny")
		return false
	if to_id == CARRIED or to_id == InventoryManager.held_location():
		play("pickup")
		_fly(product_id, _fixture_position(from_id, from_slot), _player_position())
	elif InventoryManager.get_kind(to_id) == InventoryManager.KIND_SHELF:
		play("stock" if _slot_full(to_id, slot) else "place")
		_fly(product_id, _player_position(), _fixture_position(to_id, slot))
	else:
		play("place")
		_fly(product_id, _player_position(), _fixture_position(to_id, -1))
	_refresh_menu()
	return true


func _refresh_menu() -> void:
	if not menu.is_open():
		return
	# A box that was flattened or carried off: close its menu.
	if target is ProductContainer and not InventoryManager.has_location((target as ProductContainer).fixture_id):
		menu.close()
		return
	if _rebuild.is_valid():
		menu.set_rows(_rebuild.call())
	if target is Shelf:
		menu.set_title(InventoryManager.get_shelf_name((target as Shelf).fixture_id))
		menu.set_subtitle(_shelf_subtitle())


func _slot_full(shelf_id: String, slot: int) -> bool:
	var slots := InventoryManager.get_shelf_slots(shelf_id)
	return slot >= 0 and slot < slots.size() and int(slots[slot]["qty"]) >= int(slots[slot]["capacity"])


# ================================================================ rows
func _carry_text() -> String:
	return "Carrying %d/%d" % [InventoryManager.carried_total(), InventoryManager.carry_limit]


func _shelf_subtitle() -> String:
	var id := (target as ProductContainer).fixture_id
	var info := InventoryManager.get_shelf_info(id)
	var used := InventoryManager.total_units(id)
	return "%s   %d/%d (%d free)   %s" % [ProductDatabase.get_shelf_type_name(info["type"]), used, int(info["capacity"]),
		int(info["capacity"]) - used, _carry_text()]


## A row that moves a product from one location to another.
func _move_row(from_id: String, to_id: String, product_id: String, right: String, from_slot: int = -1, to_slot: int = -1) -> Dictionary:
	var most := InventoryManager.max_movable(from_id, to_id, product_id, to_slot)
	if from_slot >= 0:
		var slots := InventoryManager.get_shelf_slots(from_id)
		most = mini(most, int(slots[from_slot]["qty"]))
	var reason := InventoryManager.can_move(from_id, to_id, product_id, 1, to_slot) if most <= 0 else ""
	return {
		"text": ProductDatabase.get_product_name(product_id), "icon": ProductDatabase.get_icon(product_id), "right": right,
		"enabled": most > 0, "reason": reason, "qty": most, "qty_min": 1, "qty_max": maxi(most, 1),
		"product": product_id,
		"product_qty": int(InventoryManager.get_shelf_slots(from_id)[from_slot]["qty"]) if from_slot >= 0 else InventoryManager.count(from_id, product_id),
		"confirm": func(q: int) -> void: do_move(from_id, to_id, product_id, q, to_slot, from_slot),
	}


func _header(text: String) -> Dictionary:
	return {"text": text, "header": true}


func _info(text: String, reason: String = "") -> Dictionary:
	return {"text": text, "enabled": false, "reason": reason}


func _shelf_rows() -> Array[Dictionary]:
	var id := (target as ProductContainer).fixture_id
	var info := InventoryManager.get_shelf_info(id)
	var custom := InventoryManager.get_custom_shelf_name(id)
	var suggested := InventoryManager.get_suggested_shelf_name(id)
	var rows: Array[Dictionary] = [
		{"text": "Rename", "right": custom if custom != "" else "(suggested)",
			"note": "Give this shelf any name. It doesn't change what the shelf accepts.",
			"confirm": func(_q: int) -> void: _ask_rename(id)},
		{"text": "Use suggested name", "right": suggested, "enabled": custom != "",
			"reason": "Already using the suggested name: %s." % suggested,
			"note": "Suggested from what's on the shelf.",
			"confirm": func(_q: int) -> void: _rename(id, "")},
	]
	rows.append(_header("Shelf"))
	var furniture := (target as ProductContainer).get_furniture()
	var change_note := "This kind of shelf always holds these."
	if furniture != null and furniture.get_category_options().size() >= 2:
		change_note = "Set when the shelf is put down. Empty it and hold E to move it and change it."
	rows.append(_info("Category: " + _category_text(id), change_note))
	var subs: Array[String] = []
	var present := InventoryManager.get_shelf_contents_categories(id)
	for cid: String in present:
		for sid: String in present[cid]:
			subs.append(ProductDatabase.get_subcategory_name(sid))
	if not subs.is_empty():
		rows.append(_info("On it now: " + ", ".join(subs)))
	var storage_names: Array[String] = []
	for st: Variant in ProductDatabase.get_shelf_types()[info["type"]].get("storage", ["ambient"]):
		storage_names.append(ProductDatabase.get_storage_name(str(st)))
	rows.append(_info("Storage: " + ", ".join(storage_names), "Products that must be kept colder can't go here."))
	rows.append(_header("On this shelf"))
	var slots := InventoryManager.get_shelf_slots(id)
	var any := false
	for i in slots.size():
		var slot := slots[i]
		if int(slot["qty"]) <= 0:
			continue
		any = true
		var row := _move_row(id, CARRIED, slot["product"], "%d/%d" % [int(slot["qty"]), int(slot["capacity"])], i)
		row["text"] = "%s (take back)" % row["text"]
		rows.append(row)
	if not any:
		rows.append(_info("Nothing on it yet.", "Hold a box here and press E to stock it one item at a time."))
	return rows


## "Snacks", or "Mixed (Snacks, Bakery)" when no category was chosen.
func _category_text(shelf_id: String) -> String:
	var category := InventoryManager.get_shelf_category(shelf_id)
	if category != "":
		return ProductDatabase.get_category_name(category)
	var accepts := ProductDatabase.get_shelf_type_accepts(InventoryManager.get_shelf_info(shelf_id)["type"])
	return accepts[0] if accepts.size() == 1 else "Mixed (%s)" % ", ".join(accepts)


# ================================================================ category on placement
## Asks which category an empty shelf should hold, right after it was put down
## (section 4B: the only time a shelf's category changes): one dropdown field, Mixed
## or one category. Esc keeps the current one. Returns false when there is nothing to
## choose.
func open_category_picker(shelf: Shelf, player: Node2D) -> bool:
	var furniture := shelf.get_furniture()
	if furniture == null or furniture.get_category_options().size() < 2 or category_picker == null:
		return false
	if InventoryManager.total_units(shelf.fixture_id) > 0:
		return false
	_player_ref = weakref(player)
	var id := shelf.fixture_id
	var options: Array = [["", "Mixed"]]
	for cid in furniture.get_category_options():
		options.append([cid, ProductDatabase.get_category_name(cid)])
	category_picker.open("Shelf category", options, InventoryManager.get_shelf_category(id),
		func(category: String) -> void: _choose_category(id, category), screen_rect_of(shelf))
	return true


## Where a fixture is drawn on screen (its sprite), for UI placed beside it.
static func screen_rect_of(node: Node2D) -> Rect2:
	var xf := node.get_viewport().get_canvas_transform()
	var sprite := node.get_parent().get_node_or_null("Sprite") as Sprite2D if node.get_parent() else null
	if sprite:
		return xf * (sprite.get_global_transform() * sprite.get_rect())
	return xf * Rect2(node.global_position - Vector2(16, 32), Vector2(32, 32))


func _on_picker_closed() -> void:
	menu_closed.emit()


func _choose_category(shelf_id: String, category: String) -> void:
	play("place" if InventoryManager.set_shelf_category(shelf_id, category) else "deny")


func _ask_rename(shelf_id: String) -> void:
	if text_prompt == null:
		return
	text_prompt.ask("Rename shelf", InventoryManager.get_shelf_name(shelf_id), InventoryManager.MAX_SHELF_NAME,
		func(text: String) -> void: _rename(shelf_id, text))


func _rename(shelf_id: String, new_name: String) -> void:
	InventoryManager.set_shelf_name(shelf_id, new_name)
	play("place")
	_refresh_menu()


# ================================================================ shop counters
# The order terminal and Henrik's stall open the shop screen (user request, 2026-12-07):
# what they sell on the right, the bag at the bottom right to sell back from.
const TERMINAL_TEXTURE := preload("res://assets/store/order_terminal.png")
const HENRIK_TEXTURE := preload("res://assets/characters/npcs/henrik_dahl.png")


func _funds_text() -> String:
	var pending := StoreManager.pending_box_count()
	var text := "Business funds %s" % Money.format(StoreManager.business_funds)
	return text + ("   Boxes on the way %d" % pending if pending > 0 else "")


## The order terminal: one tab per supplier, a click adds a case to the order (a right
## click takes one off), "Place order" pays. Selling back goes to the chosen supplier.
func open_order_counter() -> void:
	var ids := SupplierDatabase.get_ids()
	if _supplier == "" or not ids.has(_supplier):
		_supplier = ids[0]
	_cart.clear()
	var names: Array = []
	for sid in ids:
		names.append(SupplierDatabase.get_supplier(sid)["name"])
	shop_screen.open_shop({
		"title": "Order stock", "greeting": SupplierDatabase.get_supplier(_supplier).get("description", ""),
		"portrait": TERMINAL_TEXTURE, "tabs": names, "tab": ids.find(_supplier),
		"on_tab": _on_supplier_tab,
		"rows": _order_rows, "on_row": _on_order_row,
		"footer": _order_footer, "on_footer": _place_order,
		"sell": _sell_to_supplier, "sell_price": _supplier_sell_price,
	})


func _on_supplier_tab(index: int) -> void:
	_supplier = SupplierDatabase.get_ids()[index]
	_cart.clear()
	shop_screen.set_greeting(str(SupplierDatabase.get_supplier(_supplier).get("description", "")))


func _order_rows() -> Array:
	var sold: Array = SupplierDatabase.get_products(_supplier)
	var rows: Array = []
	for cid in ProductDatabase.categories_of(sold):
		rows.append({"text": ProductDatabase.get_category_name(cid), "header": true})
		for pid in ProductDatabase.filter_products(cid, "", sold):
			var case_cost := ProductDatabase.get_case_size(pid) * ProductDatabase.get_cost(pid)
			rows.append({"text": "%s  x%d" % [ProductDatabase.get_product_name(pid), ProductDatabase.get_case_size(pid)],
				"icon": ProductDatabase.get_icon(pid), "right": Money.format(case_cost), "badge": int(_cart.get(pid, 0)), "product": pid})
	return rows


func _on_order_row(index: int, button: int) -> void:
	var row: Dictionary = shop_screen.get_rows()[index]
	var pid := str(row.get("product", ""))
	if pid == "":
		return
	var cases := int(_cart.get(pid, 0)) + (1 if button == MOUSE_BUTTON_LEFT else -1)
	_set_cart(pid, clampi(cases, 0, 9))
	play("select")


func _order_footer() -> Dictionary:
	var q := StoreManager.quote(_supplier, _cart)
	var reason := StoreManager.can_order(_supplier, _cart)
	var text := "Place order   %d case%s   total %s" % [int(q["cases"]), "" if int(q["cases"]) == 1 else "s", Money.format(int(q["total"]))]
	if int(q["discount"]) > 0:
		text += " (-%d)" % int(q["discount"])
	return {"text": text, "enabled": reason == "", "reason": reason}


## Cases of each product in the order being put together.
func get_cart() -> Dictionary:
	return _cart.duplicate()


func _set_cart(product_id: String, cases: int) -> void:
	if cases > 0:
		_cart[product_id] = cases
	else:
		_cart.erase(product_id)


func _place_order() -> void:
	var reason := StoreManager.can_order(_supplier, _cart)
	if reason != "" or not StoreManager.place_order(_supplier, _cart):
		play("deny")
		view_refused.emit(reason)
		return
	play("order")
	_cart.clear()


## What the bag slot holds that could be sold: {"loc", "product", "qty"} ({} for nothing
## or a flat-pack).
func _bag_stock(index: int) -> Dictionary:
	var hand := InventoryManager.get_hand(index)
	if str(hand["product"]) == "" or str(hand.get("flatpack", "")) != "":
		return {}
	var loc := str(hand["box"]) if hand["box"] != "" else InventoryManager.hand_id(index)
	return {"loc": loc, "product": str(hand["product"]), "qty": int(hand["qty"])}


func _supplier_sell_price(index: int) -> int:
	var stock := _bag_stock(index)
	return StoreManager.get_sell_price(_supplier, stock["product"]) if not stock.is_empty() else 0


func _sell_to_supplier(index: int, just_one: bool) -> String:
	var stock := _bag_stock(index)
	if stock.is_empty():
		return ""
	var qty := 1 if just_one else int(stock["qty"])
	var reason := StoreManager.can_sell(_supplier, stock["loc"], stock["product"], qty)
	if reason == "" and not StoreManager.sell(_supplier, stock["loc"], stock["product"], qty):
		reason = "Couldn't sell that."
	return reason


## Henrik's stall: one row per shelf he sells (paid from business funds; it arrives at
## Corner Stop as a flat-pack box with the next delivery, section 4B). He buys back
## flat-packs that haven't been set up.
func open_furniture_counter() -> void:
	var data := FurnitureShop.get_data()
	var portrait := AtlasTexture.new()
	portrait.atlas = HENRIK_TEXTURE
	portrait.region = Rect2(0, 4, 32, 32)
	shop_screen.open_shop({
		"title": str(data.get("name", "Furniture")), "greeting": str(data.get("greeting", "")), "portrait": portrait,
		"rows": _shop_rows, "on_row": _on_shop_row,
		"sell": _sell_flatpack, "sell_price": _flatpack_price,
	})


func _sell_flatpack(index: int, _just_one: bool) -> String:
	var box := str(InventoryManager.get_hand(index)["box"])
	if StoreManager.sell_flatpack(box):
		return ""
	return "%s only buys back flat-packed shelves." % str(FurnitureShop.get_data().get("owner", "He"))


func _flatpack_price(index: int) -> int:
	var box := str(InventoryManager.get_hand(index)["box"])
	return StoreManager.get_flatpack_sell_price(box) if box != "" else 0


func _shop_rows() -> Array:
	var rows: Array = [{"text": "Shelves", "header": true}]
	for kind in FurnitureShop.get_stock():
		var info: Dictionary = Furniture.get_kinds()[kind]
		var shelf: Dictionary = info.get("shelf", {})
		var spaces := int(shelf.get("slots", 1))
		var each := int(shelf.get("slot_capacity", 0))
		var reason := StoreManager.can_buy_furniture(kind)
		rows.append({
			"text": "%s  (%d items)" % [str(info.get("name", kind)), spaces * each],
			"icon": _shelf_icon(kind),
			"right": Money.format(StoreManager.get_furniture_price(kind)), "enabled": reason == "", "reason": reason, "kind": kind,
		})
	return rows


## The shelf's own art, for the shop list (ShopList fits it into the icon space).
func _shelf_icon(kind: String) -> Texture2D:
	var path := "res://assets/store/%s.png" % kind
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _on_shop_row(index: int, button: int) -> void:
	var row: Dictionary = shop_screen.get_rows()[index]
	if button != MOUSE_BUTTON_LEFT or not row.has("kind"):
		return
	if not StoreManager.buy_furniture(str(row["kind"])):
		play("deny")
		view_refused.emit(StoreManager.can_buy_furniture(str(row["kind"])))
		return
	play("order")


# ================================================================ feedback
func _player_position() -> Vector2:
	var player: Node2D = _player_ref.get_ref() if _player_ref else null
	return player.global_position + Vector2(0, -18) if player else Vector2.ZERO


func _fixture_position(location_id: String, slot: int) -> Vector2:
	if target is Shelf and (target as Shelf).fixture_id == location_id:
		return (target as Shelf).get_slot_global_position(slot)
	if target is ProductContainer and (target as ProductContainer).fixture_id == location_id:
		return target.global_position + Vector2(0, -12)
	return _player_position()


## A product icon flies between the player and the fixture (purely visual).
func _fly(product_id: String, from: Vector2, to: Vector2) -> void:
	if world == null or from == to:
		return
	var sprite := Sprite2D.new()
	sprite.texture = ProductDatabase.get_icon(product_id)
	sprite.z_index = 20
	world.add_child(sprite)
	sprite.global_position = from
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "global_position", to, FLY_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "scale", Vector2(0.5, 0.5), FLY_TIME)
	tween.tween_callback(sprite.queue_free)


func _on_menu_closed() -> void:
	target = null
	_rebuild = Callable()
	menu_closed.emit()
