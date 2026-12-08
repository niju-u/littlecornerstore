class_name TooltipController
extends Node
## Decides what the one ItemTooltip shows (CLAUDE.md section 4B):
##   menu   - the hovered (or keyboard-chosen) product row of a stocking or order menu
##   view   - the hovered (or keyboard-chosen) slot of the chest-style shelf view
##   hotbar - the hovered hotbar slot
##   key    - a slot just chosen with keys 1-9, shown briefly above the hotbar
##   world  - a delivery box or a product on a shelf under the mouse in the store
## Menus win over the hotbar, the hotbar over the world.

const KEY_TIP_TIME := 1.6

@export var game_path: NodePath
@export var tooltip_path: NodePath
@export var hotbar_path: NodePath

## Which source the tooltip shows right now ("" = hidden).
var source: String = ""
var _key_timer: float = 0.0
var _hovered_slot: int = -1

@onready var game: Node = get_node(game_path)
@onready var tooltip: ItemTooltip = get_node(tooltip_path)
@onready var hotbar: Hotbar = get_node(hotbar_path)


func _ready() -> void:
	# The game's own references are filled in when it is ready (after its children).
	game.ready.connect(_connect, CONNECT_ONE_SHOT)


func _connect() -> void:
	game.stocking.menu.item_focused.connect(_on_menu_focused)
	game.stocking.menu.item_unfocused.connect(func() -> void: _hide_if("menu"))
	# The bag, storage and shop screens all report hovered items the same way.
	for screen: BagScreen in [game.stocking.shelf_view, game.stocking.shop_screen, game.inventory_screen]:
		if screen == null:
			continue
		screen.item_focused.connect(func(p: String, extra: Dictionary, rect: Rect2) -> void:
			_show("view", p, rect, extra, "above"))
		screen.item_unfocused.connect(func() -> void: _hide_if("view"))
	hotbar.slot_hovered.connect(_on_hotbar_hovered)
	InventoryManager.hand_selected.connect(_on_hand_selected)
	InventoryManager.hotbar_changed.connect(_on_hotbar_changed)


func _process(delta: float) -> void:
	if not game.is_node_ready():
		return
	if source == "menu":
		game.stocking.menu.refresh_focus()
	if source == "key":
		_key_timer -= delta
		if _key_timer <= 0.0:
			_hide_if("key")
	if source == "" or source == "world":
		_check_world()


## Extra tooltip lines for a hotbar slot: quantity, and whether it is a whole box.
static func hand_extra(hand: Dictionary) -> Dictionary:
	var extra := {"qty": int(hand["qty"])}
	if hand["box"] != "":
		extra["context"] = "Delivery box (%s)" % ("open" if InventoryManager.is_box_open(hand["box"]) else "closed")
	return extra


func _on_menu_focused(product_id: String, extra: Dictionary, rect: Rect2) -> void:
	_show("menu", product_id, rect, extra, "side")


func _on_hotbar_hovered(index: int) -> void:
	_hovered_slot = index
	if source == "menu" or source == "view":
		return
	_show_slot("hotbar", index)


func _on_hand_selected(index: int) -> void:
	if source == "menu" or source == "view" or source == "hotbar":
		return
	_key_timer = KEY_TIP_TIME
	_show_slot("key", index)


func _on_hotbar_changed() -> void:
	if source == "hotbar" or source == "key":
		_show_slot(source, _hovered_slot if source == "hotbar" else InventoryManager.selected_hand)


func _show_slot(from: String, index: int) -> void:
	var hand := InventoryManager.get_hand(index) if index >= 0 else {}
	if hand.is_empty() or str(hand["product"]) == "":
		_hide_if(from)
		if from == "hotbar":
			_hide_if("key")
		return
	var r := hotbar.get_slot_rect(index)
	r.position += hotbar.get_global_rect().position
	_show(from, hand["product"], r, hand_extra(hand), "above")


## Delivery boxes and shelf products under the mouse, while nothing else is going on.
func _check_world() -> void:
	if game.map == null or game.is_busy():
		_hide_if("world")
		return
	var mouse: Vector2 = game.world.get_global_mouse_position()
	var found := {}
	var area: DeliveryArea = game.get_box_layer()
	if area:
		for node in area.get_children():
			var box := node as DeliveryBox
			if box and Rect2(box.global_position + Vector2(-11, -20), Vector2(22, 20)).has_point(mouse):
				var product := box.get_product_id()
				if product != "":
					var state := "open" if InventoryManager.is_box_open(box.fixture_id) else "closed"
					found = {"product": product, "rect": Rect2(box.global_position + Vector2(-12, -21), Vector2(24, 22)),
						"extra": {"qty": InventoryManager.total_units(box.fixture_id), "context": "Delivery box (%s)" % state}}
	if found.is_empty():
		for node in game.map.find_children("Shelf", "Area2D", true, false):
			var shelf := node as Shelf
			if shelf == null:
				continue
			var hit := shelf.product_at(mouse)
			if not hit.is_empty():
				found = {"product": hit["product"], "rect": hit["rect"],
					"extra": {"qty": int(hit["qty"]), "context": "On %s" % InventoryManager.get_shelf_name(shelf.fixture_id)}}
				break
	if found.is_empty():
		_hide_if("world")
		return
	var screen_rect: Rect2 = game.get_viewport().get_canvas_transform() * (found["rect"] as Rect2)
	_show("world", found["product"], screen_rect, found["extra"], "above")


func _show(from: String, product_id: String, rect: Rect2, extra: Dictionary, prefer: String) -> void:
	source = from
	tooltip.show_item(product_id, rect, extra, prefer)


func _hide_if(from: String) -> void:
	if source != from:
		return
	source = ""
	tooltip.hide_item()
	if from == "menu" and _hovered_slot >= 0:
		_show_slot("hotbar", _hovered_slot)
