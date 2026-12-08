class_name BagScreen
extends Control
## Base for the screens that show the player's bag (user request, 2026-12-07): the
## inventory screen, the storage screen (ShelfView) and the shop screen. It builds the bag
## grid (three rows of nine, the top row being the hotbar, rows 2-3 locked for now),
## carries an item on the mouse cursor between clicks (ItemTransfer), reports hovered
## items to the one tooltip, and closes on Esc, E, F, I or Tab, or a click outside.
##
## Mouse, in every screen:
##   left click        pick up the whole stack / drop what the cursor holds
##   right click       pick up one (hold to keep pulling) / drop one
##   shift + right     pick up half the stack
##   shift + left      send the whole stack across (only where there is an "across")

signal closed
signal item_focused(product_id: String, extra: Dictionary, rect: Rect2)
signal item_unfocused
## A sound for StockingManager to play ("pickup", "place", "deny", ...).
signal sound(sound_name: String)
## Something couldn't be done (the reason, for a toast).
signal refused(reason: String)

const BAG_ICON := preload("res://assets/ui/icon_bag.png")

## What the mouse cursor is carrying (see ItemTransfer): {} when nothing.
var cursor: Dictionary = {}
var bag_grid: ItemGrid
var _cursor_layer: Control
var _panels: Array[Control] = []
## The grid and slot under the mouse, for the tooltip.
var _focus_grid: ItemGrid
var _focus_index: int = -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_cursor_layer = Control.new()
	_cursor_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cursor_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor_layer.draw.connect(_draw_cursor)
	add_child(_cursor_layer)
	InventoryManager.location_changed.connect(func(_id: String) -> void:
		if visible:
			refresh())
	InventoryManager.hotbar_changed.connect(func() -> void:
		if visible:
			refresh())
	get_viewport().size_changed.connect(func() -> void:
		if visible:
			_layout())
	hide()


## Subclasses add their panels here (call make_bag_panel for the bag).
func _build() -> void:
	pass


func is_open() -> bool:
	return visible


func open_screen() -> void:
	cursor = {}
	_focus_grid = null
	_focus_index = -1
	refresh()
	show()
	_layout.call_deferred()


func close() -> void:
	if not visible:
		return
	cursor = {}  # a pending pick never left its slot
	hide()
	item_unfocused.emit()
	closed.emit()


## Re-reads everything from InventoryManager.
func refresh() -> void:
	if bag_grid:
		bag_grid.set_items(ItemTransfer.bag_items(cursor))
		bag_grid.selected = InventoryManager.selected_hand
	_refresh_extra()
	if _cursor_layer:
		_cursor_layer.queue_redraw()
	_emit_focus.call_deferred()


func _refresh_extra() -> void:
	pass


## A tube panel added to the screen; its tab icon (if any) sits on its left edge.
func make_panel(icon: Texture2D = null) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	_panels.append(panel)
	if icon:
		var tab := PanelContainer.new()
		tab.name = "Tab"
		tab.add_theme_stylebox_override("panel", _tab_box())
		var tex := TextureRect.new()
		tex.texture = icon
		tex.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		tab.add_child(tex)
		tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.set_meta("tab", tab)
		add_child(tab)
	return panel


## Places a panel and its tab (the tab hangs off the panel's left edge, near the top).
func place_panel(panel: PanelContainer, at: Vector2) -> void:
	panel.reset_size()
	panel.position = at.round()
	if panel.has_meta("tab"):
		var tab: Control = panel.get_meta("tab")
		tab.reset_size()
		tab.position = (at + Vector2(-tab.size.x + 3, 10)).round()


func _tab_box() -> StyleBoxTexture:
	var box := UiStyle.panel_box().duplicate() as StyleBoxTexture
	box.content_margin_left = 6
	box.content_margin_right = 6
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box


## The bag: rows of nine, the top row numbered 1-9 (the hotbar).
func make_bag_panel() -> PanelContainer:
	var panel := make_panel(BAG_ICON)
	bag_grid = ItemGrid.new(InventoryManager.hotbar_size, InventoryManager.bag_rows, true)
	bag_grid.locked_from = InventoryManager.hotbar_size * InventoryManager.bag_unlocked_rows
	bag_grid.slot_pressed.connect(_on_bag_pressed)
	bag_grid.slot_hovered.connect(func(i: int) -> void: _set_focus(bag_grid, i))
	panel.add_child(bag_grid)
	return panel


func connect_grid(grid: ItemGrid, pressed: Callable) -> void:
	grid.slot_pressed.connect(pressed)
	grid.slot_hovered.connect(func(i: int) -> void: _set_focus(grid, i))


# ================================================================ bag clicks
func _on_bag_pressed(index: int, button: int, shift: bool) -> void:
	if button == MOUSE_BUTTON_LEFT and shift:
		bag_quick_move(index)
		return
	click(ItemTransfer.BAG, index, "", button, shift)


## Shift + left click on a bag slot: what "across" means depends on the screen.
func bag_quick_move(_index: int) -> void:
	pass


## The shared pick-up / drop rules for a click on a slot of either side.
func click(side: String, index: int, location_id: String, button: int, shift: bool) -> void:
	if cursor.is_empty():
		var amount := "all"
		if button == MOUSE_BUTTON_RIGHT:
			amount = "half" if shift else "one"
		var picked := ItemTransfer.pick(cursor, side, index, location_id, amount)
		if not picked.is_empty():
			cursor = picked
			sound.emit("pickup")
	elif button == MOUSE_BUTTON_RIGHT and not shift and cursor["side"] == side and int(cursor["index"]) == index \
			and (side == ItemTransfer.BAG or cursor["loc"] == location_id):
		# Right click on the slot it came from: one more onto the cursor.
		var before := int(cursor["qty"])
		cursor = ItemTransfer.pick(cursor, side, index, location_id, "one")
		if int(cursor["qty"]) > before:
			sound.emit("pickup")
	else:
		var result := ItemTransfer.drop(cursor, side, index, location_id, button == MOUSE_BUTTON_RIGHT)
		cursor = result["cursor"]
		if str(result["reason"]) != "":
			sound.emit("deny")
			refused.emit(str(result["reason"]))
		elif int(result["moved"]) > 0:
			sound.emit("place")
	refresh()


# ================================================================ input
func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion and not cursor.is_empty():
		_cursor_layer.queue_redraw()
		return
	var handled := true
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") \
			or event.is_action_pressed("manage") or event.is_action_pressed("inventory"):
		close()
	elif _handle_key(event):
		pass
	elif event is InputEventKey or event is InputEventAction:
		handled = event.is_action_type()  # swallow other game keys (no walking, no hotbar)
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


## Extra keys a screen handles; true when used.
func _handle_key(_event: InputEvent) -> bool:
	return false


## A click outside every panel puts the cursor's item back, or closes the screen.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		for panel in _panels:
			if panel.visible and panel.get_global_rect().has_point(event.global_position):
				return
		accept_event()
		if not cursor.is_empty():
			cursor = {}
			refresh()
		else:
			close()


# ================================================================ drawing and tooltips
## A soft dim over the game behind the screen.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.06, 0.08, 0.45))


func _draw_cursor() -> void:
	if cursor.is_empty():
		return
	var at := _cursor_layer.get_local_mouse_position() + Vector2(2, 2)
	var item := {"product": cursor["product"], "qty": cursor["qty"], "box": cursor["box"],
		"flatpack": InventoryManager.get_flatpack_kind(str(cursor["box"])) if str(cursor["box"]) != "" else "",
		"open": str(cursor["box"]) != "" and InventoryManager.is_box_open(str(cursor["box"]))}
	UiStyle.draw_item(_cursor_layer, Rect2(at, Vector2(ItemGrid.SLOT, ItemGrid.SLOT)), item)


func _set_focus(grid: ItemGrid, index: int) -> void:
	if index < 0 and grid != _focus_grid:
		return
	_focus_grid = grid if index >= 0 else null
	_focus_index = index
	_emit_focus()


func _emit_focus() -> void:
	if not visible or _focus_grid == null or _focus_index < 0:
		item_unfocused.emit()
		return
	var item := _focus_grid.get_item(_focus_index)
	if str(item.get("product", "")) == "":
		item_unfocused.emit()
		return
	var extra := {"qty": int(item.get("qty", 0))}
	if str(item.get("box", "")) != "":
		extra["context"] = "Delivery box (%s)" % ("open" if bool(item.get("open", false)) else "closed")
	_add_tooltip_extra(_focus_grid, _focus_index, extra)
	item_focused.emit(str(item["product"]), extra, _focus_grid.get_slot_global_rect(_focus_index))


## Screens add lines to a hovered item's tooltip (the shop's sell-back price).
func _add_tooltip_extra(_grid: ItemGrid, _index: int, _extra: Dictionary) -> void:
	pass


func _layout() -> void:
	pass
