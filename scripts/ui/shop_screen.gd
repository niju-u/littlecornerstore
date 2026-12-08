class_name ShopScreen
extends BagScreen
## A shop counter (user request, 2026-12-07): the shopkeeper's portrait and greeting on
## the left, the list of what they sell on the right (with tabs when there are several
## suppliers), business funds under the list and the player's bag at the bottom right.
## Clicking a row buys (or, for orders, adds a case; a right click takes one off);
## clicking something in the bag sells it back when the shop buys it (left: the whole
## stack, right: one). The bag can still be rearranged with a shift + right click or by
## clicking things the shop doesn't buy.
##
## What a shop sells, buys and costs is given by StockingManager in a spec dictionary:
##   title, greeting, portrait (Texture2D)
##   tabs (Array of names), tab (index), on_tab(index)
##   rows() -> Array of ShopList rows, on_row(index, button)
##   footer() -> {"text", "enabled", "reason"} or {}, on_footer()
##   sell(bag_index, just_one) -> reason ("" when sold), sell_price(bag_index) -> int

var spec: Dictionary = {}
var list: ShopList

var _portrait_panel: PanelContainer
var _portrait: TextureRect
var _greeting_panel: PanelContainer
var _greeting: Label
var _list_panel: PanelContainer
var _title: Label
var _tabs: HBoxContainer
var _footer: Button
var _bag_panel: PanelContainer
var _funds: Label


func _build() -> void:
	_portrait_panel = make_panel()
	var frame := PanelContainer.new()
	var sky := StyleBoxFlat.new()
	sky.bg_color = Color("4a4653")
	frame.add_theme_stylebox_override("panel", sky)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(64, 64)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(_portrait)
	_portrait_panel.add_child(frame)
	_greeting_panel = make_panel()
	_greeting = Label.new()
	_greeting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_greeting.custom_minimum_size = Vector2(86, 0)
	_greeting_panel.add_child(_greeting)

	_list_panel = make_panel()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	_list_panel.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	column.add_child(head)
	_title = Label.new()
	_title.add_theme_color_override("font_color", UiStyle.ACCENT_DK)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 2)
	head.add_child(_tabs)
	list = ShopList.new()
	list.custom_minimum_size = Vector2(420, ShopList.ROW * 7)
	list.row_pressed.connect(_on_row_pressed)
	list.row_hovered.connect(_on_row_hovered)
	column.add_child(list)
	_footer = Button.new()
	_footer.focus_mode = Control.FOCUS_NONE
	_footer.pressed.connect(_on_footer)
	column.add_child(_footer)

	_bag_panel = make_bag_panel()
	_funds = Label.new()
	_funds.add_theme_stylebox_override("normal", UiStyle.tag_box())
	add_child(_funds)
	StoreManager.funds_changed.connect(func(_f: int) -> void:
		if visible:
			refresh())


## Opens the counter for a shop described by spec (see the class comment).
func open_shop(new_spec: Dictionary) -> void:
	spec = new_spec
	_title.text = str(spec.get("title", "Shop"))
	_greeting.text = str(spec.get("greeting", ""))
	_greeting_panel.visible = _greeting.text != ""
	_portrait.texture = spec.get("portrait")
	_build_tabs()
	list.scroll = 0
	open_screen()


func close() -> void:
	if not visible:
		return
	super()
	spec = {}


func set_greeting(text: String) -> void:
	spec["greeting"] = text
	_greeting.text = text
	_greeting_panel.visible = text != ""
	if visible:
		_layout.call_deferred()


func get_rows() -> Array:
	return list.rows


## Runs a row as if it were clicked (tests and keyboard).
func press_row(index: int, button: int = MOUSE_BUTTON_LEFT) -> void:
	_on_row_pressed(index, button)


func set_tab(index: int) -> void:
	if spec.get("on_tab") is Callable:
		(spec["on_tab"] as Callable).call(index)
	spec["tab"] = index
	list.scroll = 0
	_build_tabs()
	refresh()


func _build_tabs() -> void:
	for child in _tabs.get_children():
		_tabs.remove_child(child)
		child.queue_free()
	var names: Array = spec.get("tabs", [])
	if names.size() < 2:
		return
	for i in names.size():
		var tab := Button.new()
		tab.text = str(names[i])
		tab.toggle_mode = true
		tab.button_pressed = i == int(spec.get("tab", 0))
		tab.focus_mode = Control.FOCUS_NONE
		tab.pressed.connect(set_tab.bind(i))
		_tabs.add_child(tab)


func _refresh_extra() -> void:
	if spec.is_empty():
		return
	if spec.get("rows") is Callable:
		list.set_rows((spec["rows"] as Callable).call())
	var footer: Dictionary = (spec["footer"] as Callable).call() if spec.get("footer") is Callable else {}
	_footer.visible = not footer.is_empty()
	if not footer.is_empty():
		_footer.text = str(footer.get("text", ""))
		_footer.disabled = not bool(footer.get("enabled", true))
		_footer.tooltip_text = str(footer.get("reason", ""))
	var funds := "Business funds  %s" % Money.format(StoreManager.business_funds)
	var pending := StoreManager.pending_box_count()
	if pending > 0:
		funds += "    Boxes on the way  %d" % pending
	_funds.text = funds
	_funds.reset_size()


func _on_row_pressed(index: int, button: int) -> void:
	if index < 0 or index >= list.rows.size():
		return
	var row: Dictionary = list.rows[index]
	if not bool(row.get("enabled", true)) and button == MOUSE_BUTTON_LEFT:
		sound.emit("deny")
		refused.emit(str(row.get("reason", "")))
		return
	if spec.get("on_row") is Callable:
		(spec["on_row"] as Callable).call(index, button)
	refresh()


func _on_footer() -> void:
	if spec.get("on_footer") is Callable:
		(spec["on_footer"] as Callable).call()
	refresh()


func _on_row_hovered(index: int) -> void:
	var row: Dictionary = list.rows[index] if index >= 0 and index < list.rows.size() else {}
	var product := str(row.get("product", ""))
	if product == "":
		if _focus_grid == null:
			item_unfocused.emit()
		return
	_focus_grid = null
	item_focused.emit(product, {}, list.get_row_global_rect(index))


## Clicking in the bag sells to the shop when it buys that thing; anything else (and
## shift + right click) moves things around the bag as usual.
func _on_bag_pressed(index: int, button: int, shift: bool) -> void:
	if cursor.is_empty() and not shift and spec.get("sell") is Callable and _sell_price(index) > 0:
		var reason: String = (spec["sell"] as Callable).call(index, button == MOUSE_BUTTON_RIGHT)
		if reason != "":
			sound.emit("deny")
			refused.emit(reason)
		else:
			sound.emit("order")
		refresh()
		return
	super(index, button, shift)


func _sell_price(index: int) -> int:
	return int((spec["sell_price"] as Callable).call(index)) if spec.get("sell_price") is Callable else 0


func _add_tooltip_extra(grid: ItemGrid, index: int, extra: Dictionary) -> void:
	if grid == bag_grid and _sell_price(index) > 0:
		extra["sell"] = _sell_price(index)


## Portrait and greeting on the left, the list on the right, funds under the list and
## the bag below that, right-aligned with the list.
func _layout() -> void:
	var view := get_viewport_rect().size
	for panel: PanelContainer in [_portrait_panel, _greeting_panel, _list_panel, _bag_panel]:
		panel.reset_size()
	var left_w := maxf(_portrait_panel.size.x, _greeting_panel.size.x)
	var total_w := left_w + 8.0 + _list_panel.size.x
	var x0 := roundf((view.x - total_w) / 2.0)
	var y0 := 14.0
	place_panel(_portrait_panel, Vector2(x0 + (left_w - _portrait_panel.size.x) / 2.0, y0))
	place_panel(_greeting_panel, Vector2(x0, y0 + _portrait_panel.size.y + 4.0))
	var lx := x0 + left_w + 8.0
	place_panel(_list_panel, Vector2(lx, y0))
	var below := y0 + _list_panel.size.y + 4.0
	_funds.reset_size()
	_funds.position = Vector2(lx, below).round()
	place_panel(_bag_panel, Vector2(lx + _list_panel.size.x - _bag_panel.size.x, below + 2.0))
