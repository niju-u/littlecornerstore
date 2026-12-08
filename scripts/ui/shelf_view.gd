class_name ShelfView
extends BagScreen
## The storage screen (user requests 2026-12-05 and 2026-12-07): a tap of E with empty
## hands on a shelf, or F on a delivery box or storage rack, opens it. The shelf, box or
## rack is on top (its category as the title, one slot per shelf space or per product)
## and the player's bag is below it, like looking into a chest.
##
## Mouse (see BagScreen): left click picks a stack up onto the cursor and drops it, right
## click picks up one (hold to keep pulling), shift + right click half. Shift + left click
## sends a stack straight across. A right click on a bag slot sends one item in. The
## button beside the top panel adds everything in the bag that is already stored here.
## Every move is an InventoryManager move, so shelf categories, capacity and the carry
## limit still apply.

const ICONS := {
	"box": preload("res://assets/ui/icon_box.png"),
	"storage": preload("res://assets/ui/icon_rack.png"),
	"shelf": preload("res://assets/ui/icon_shelf.png"),
}
const STACK_ICON := preload("res://assets/ui/icon_stack.png")

## The location shown (shelf, box or rack) ("" when closed).
var shelf_id: String = ""
var store_grid: ItemGrid

var _top: PanelContainer
var _bottom: PanelContainer
var _title: Label
var _stack_button: Button
var _tab_icon: TextureRect


func _build() -> void:
	_top = make_panel(ICONS["shelf"])
	_tab_icon = (_top.get_meta("tab") as Control).get_child(0) as TextureRect
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_top.add_child(box)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", UiStyle.ACCENT_DK)
	box.add_child(_title)
	store_grid = ItemGrid.new()
	store_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	connect_grid(store_grid, _on_store_pressed)
	box.add_child(store_grid)
	_bottom = make_bag_panel()
	_stack_button = Button.new()
	_stack_button.icon = STACK_ICON
	_stack_button.focus_mode = Control.FOCUS_NONE
	_stack_button.tooltip_text = "Add to existing stacks"
	_stack_button.pressed.connect(add_to_existing)
	add_child(_stack_button)
	_panels.append(_stack_button)


func open(new_shelf_id: String) -> void:
	shelf_id = new_shelf_id
	var kind := InventoryManager.get_kind(shelf_id)
	_tab_icon.texture = ICONS.get(kind, ICONS["shelf"])
	_reshape()
	open_screen()


func close() -> void:
	if not visible:
		return
	super()
	shelf_id = ""


func get_title() -> String:
	return _title.text


## What each top slot shows: [{"product", "qty", "name"}], "" product for an empty one.
## A shelf has one slot per space; a box or rack one per product (at least one).
func get_slot_contents() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var source: Array = InventoryManager.get_shelf_slots(shelf_id)
	if InventoryManager.get_kind(shelf_id) != InventoryManager.KIND_SHELF:
		source = InventoryManager.get_stacks(shelf_id)
		if source.is_empty():
			source = [{"product": "", "qty": 0}]
	for slot: Dictionary in source:
		var product := str(slot["product"]) if int(slot["qty"]) > 0 else ""
		out.append({"product": product, "qty": int(slot["qty"]),
			"name": ProductDatabase.get_product_name(product) if product != "" else ""})
	return out


## The title: the shelf's chosen category; a mixed shelf names what is on it, or "Mixed";
## an empty box or rack says "Empty".
static func category_title(id: String) -> String:
	if InventoryManager.get_kind(id) != InventoryManager.KIND_SHELF and InventoryManager.total_units(id) == 0:
		return "Empty"
	var chosen := InventoryManager.get_shelf_category(id)
	if chosen != "":
		return ProductDatabase.get_category_name(chosen)
	var found: Array[String] = []
	for stack in InventoryManager.get_stacks(id):
		var cat := ProductDatabase.get_category(str(stack["product"]))
		if not found.has(cat):
			found.append(cat)
	return ProductDatabase.get_category_name(found[0]) if found.size() == 1 else "Mixed"


## Hovers a top slot as if the mouse were on it (keyboard and tests).
func _set_hover(index: int) -> void:
	store_grid.set_hover(index)


## Shift + left click on a top slot (or a script): takes that stack into the bag.
func take_slot(index: int, just_one: bool = false) -> void:
	if just_one:
		click(ItemTransfer.STORE, index, shelf_id, MOUSE_BUTTON_RIGHT, false)
		_drop_into_bag()
		return
	_report(ItemTransfer.quick_move(ItemTransfer.STORE, index, shelf_id), "pickup")


## Puts what the cursor holds into the bag wherever it fits (as a shift-click would).
func _drop_into_bag() -> void:
	if cursor.is_empty():
		return
	var from := str(cursor["loc"])
	var product := str(cursor["product"])
	var qty := mini(int(cursor["qty"]), InventoryManager.max_movable(from, InventoryManager.CARRIED, product))
	if qty > 0 and InventoryManager.move(from, InventoryManager.CARRIED, product, qty, -1, int(cursor["slot"])):
		sound.emit("pickup")
	cursor = {}
	refresh()


func add_to_existing() -> int:
	if shelf_id == "":
		return 0
	var moved := ItemTransfer.add_to_existing(shelf_id)
	sound.emit("place" if moved > 0 else "deny")
	if moved == 0:
		refused.emit("Nothing in your bag is stored here yet.")
	refresh()
	return moved


func _on_store_pressed(index: int, button: int, shift: bool) -> void:
	if button == MOUSE_BUTTON_LEFT and shift:
		take_slot(index)
		return
	click(ItemTransfer.STORE, index, shelf_id, button, shift)


func bag_quick_move(index: int) -> void:
	_report(ItemTransfer.quick_move(ItemTransfer.BAG, index, shelf_id), "place")


func _on_bag_pressed(index: int, button: int, shift: bool) -> void:
	# A right click in the bag sends one item in (when nothing is on the cursor).
	if button == MOUSE_BUTTON_RIGHT and not shift and cursor.is_empty():
		_report(ItemTransfer.send_one(index, shelf_id), "place")
		return
	super(index, button, shift)


func _report(result: Dictionary, ok_sound: String) -> void:
	if str(result["reason"]) != "":
		sound.emit("deny")
		refused.emit(str(result["reason"]))
	elif int(result["moved"]) > 0:
		sound.emit(ok_sound)
	refresh()


func _refresh_extra() -> void:
	if shelf_id == "" or not InventoryManager.has_location(shelf_id):
		return
	if store_grid.slot_count() != _shape_count():
		_reshape()
	_title.text = category_title(shelf_id)
	store_grid.set_items(ItemTransfer.store_items(shelf_id, cursor))


func _shape_count() -> int:
	var shape := ItemTransfer.store_shape(shelf_id)
	return shape.x * shape.y


func _reshape() -> void:
	var shape := ItemTransfer.store_shape(shelf_id)
	store_grid.setup(shape.x, shape.y)
	if visible:
		_layout.call_deferred()


func _handle_key(event: InputEvent) -> bool:
	if event.is_action_pressed("move_left", true) or event.is_action_pressed("ui_left", true):
		_set_hover(posmod(maxi(store_grid.get_hovered(), 0) - 1, store_grid.slot_count()))
		return true
	if event.is_action_pressed("move_right", true) or event.is_action_pressed("ui_right", true):
		_set_hover(posmod(store_grid.get_hovered() + 1, store_grid.slot_count()))
		return true
	return false


## The storage panel above the bag, both centred; the add-to-stacks button on the right
## of the storage panel.
func _layout() -> void:
	var view := get_viewport_rect().size
	_top.reset_size()
	_bottom.reset_size()
	var width := maxf(_top.size.x, _bottom.size.x)
	_top.custom_minimum_size.x = width
	_bottom.custom_minimum_size.x = width
	_top.reset_size()
	_bottom.reset_size()
	var gap := 10.0
	var total := _top.size.y + gap + _bottom.size.y
	var y := roundf((view.y - total) / 2.0) - 6.0
	var x := roundf((view.x - width) / 2.0)
	place_panel(_top, Vector2(x, y))
	place_panel(_bottom, Vector2(x, y + _top.size.y + gap))
	_stack_button.reset_size()
	_stack_button.position = Vector2(x + width + 2, y + 10).round()
