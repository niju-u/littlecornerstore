class_name ActionMenu
extends Control
## A small list menu used for stocking and ordering (CLAUDE.md section 4A): rows with a
## product icon, a name, a right-hand note and an optional quantity picker.
##
## Keyboard: Up/Down (or W/S) choose a row, Left/Right (A/D) change the quantity,
## E/Space/Enter confirms, Esc closes. Mouse: click a row to choose it, click it again
## to confirm, scroll the wheel over it to change the quantity.
## The world keeps running while it is open (it does not pause the game).
##
## Rows are Dictionaries:
##   text: String         icon: Texture2D or null      right: String (note on the right)
##   header: bool         (a section title, never selectable)
##   enabled: bool        reason: String (shown in the footer when a disabled row is chosen)
##   qty, qty_min, qty_max: int   (a quantity picker is shown when qty_min < qty_max)
##   qty_labels: Array[String]    (optional: the picker shows qty_labels[qty] instead of the number,
##                                 e.g. a category filter)
##   confirm: Callable(qty: int)  changed: Callable(qty: int)
##   product: String       (the row is about this product: hovering or choosing it shows the
##                          item tooltip, section 4B)   product_qty: int (units shown in it)

signal closed
## The hovered row (or, without a mouse, the chosen row) is about a product.
signal item_focused(product_id: String, extra: Dictionary, rect: Rect2)
signal item_unfocused

const ROW_HEIGHT := 14
const PANEL_WIDTH := 270
const COLOR_TEXT := UiStyle.TEXT
const COLOR_MUTED := UiStyle.MUTED
const COLOR_ACCENT := UiStyle.ACCENT_DK
const COLOR_SELECTED := UiStyle.FILL_HI

var rows: Array[Dictionary] = []
var selected: int = -1

var _panel: PanelContainer
var _title: Label
var _subtitle: Label
var _list: VBoxContainer
var _footer: Label
var _hint: Label
var _row_nodes: Array[Control] = []
var _hover: int = -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	hide()


func is_open() -> bool:
	return visible


func open(title: String, new_rows: Array[Dictionary], subtitle: String = "") -> void:
	_title.text = title
	set_subtitle(subtitle)
	selected = -1
	show()
	set_rows(new_rows)


func close() -> void:
	if not visible:
		return
	hide()
	_hover = -1
	item_unfocused.emit()
	closed.emit()


func set_title(text: String) -> void:
	_title.text = text


func set_subtitle(text: String) -> void:
	_subtitle.text = text
	_subtitle.visible = text != ""


## Replaces the rows, keeping the same row chosen when possible.
func set_rows(new_rows: Array[Dictionary]) -> void:
	var keep := selected
	rows = new_rows
	for node in _row_nodes:
		node.queue_free()
	_row_nodes.clear()
	_hover = -1
	for i in rows.size():
		var node := _make_row(i)
		_list.add_child(node)
		_row_nodes.append(node)
	selected = -1
	if keep >= 0 and keep < rows.size() and not rows[keep].get("header", false):
		selected = keep
	else:
		_move_selection(1, keep)
	_refresh()


func get_selected_row() -> Dictionary:
	return rows[selected] if selected >= 0 and selected < rows.size() else {}


## Confirms the chosen row (as if the player pressed E). Returns false if it is disabled.
func confirm_selected() -> bool:
	var row := get_selected_row()
	if row.is_empty() or not row.get("enabled", true) or not row.has("confirm"):
		return false
	(row["confirm"] as Callable).call(int(row.get("qty", 0)))
	return true


## Changes the chosen row's quantity by delta (clamped). Used by keys, the wheel and tests.
func change_quantity(delta: int) -> void:
	var row := get_selected_row()
	if row.is_empty() or not _has_picker(row):
		return
	var q := clampi(int(row.get("qty", 0)) + delta, int(row.get("qty_min", 1)), int(row.get("qty_max", 1)))
	if q == int(row.get("qty", 0)):
		return
	row["qty"] = q
	if row.has("changed"):
		(row["changed"] as Callable).call(q)
	_refresh()


func select_row(index: int) -> void:
	if index >= 0 and index < rows.size() and not rows[index].get("header", false):
		selected = index
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var handled := true
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("move_up", true) or event.is_action_pressed("ui_up", true):
		_move_selection(-1, selected)
		_refresh()
	elif event.is_action_pressed("move_down", true) or event.is_action_pressed("ui_down", true):
		_move_selection(1, selected)
		_refresh()
	elif event.is_action_pressed("move_left", true) or event.is_action_pressed("ui_left", true):
		change_quantity(-1)
	elif event.is_action_pressed("move_right", true) or event.is_action_pressed("ui_right", true):
		change_quantity(1)
	elif (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")) and not event.is_echo():
		confirm_selected()
	else:
		handled = event is InputEventKey  # swallow other keys so the game doesn't react
	if handled:
		get_viewport().set_input_as_handled()


func _move_selection(step: int, from: int) -> void:
	if rows.is_empty():
		selected = -1
		return
	var i := from
	for n in rows.size():
		i = wrapi(i + step, 0, rows.size())
		if not rows[i].get("header", false):
			selected = i
			return
	selected = -1


static func _has_picker(row: Dictionary) -> bool:
	return row.has("qty") and int(row.get("qty_min", 1)) < int(row.get("qty_max", 1))


# ================================================================ drawing
func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.07, 0.06, 0.08, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			close())
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_panel.add_child(box)
	_title = _label(COLOR_ACCENT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_subtitle = _label(COLOR_MUTED)
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_subtitle)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 0)
	box.add_child(_list)
	_footer = _label(COLOR_ACCENT)
	_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer.custom_minimum_size = Vector2(PANEL_WIDTH - 16, 12)
	box.add_child(_footer)
	_hint = _label(COLOR_MUTED)
	_hint.text = "E: do it   A/D: amount   Esc: close"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_hint)


func _label(color: Color) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", color)
	return l


func _make_row(index: int) -> Control:
	var row := rows[index]
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var h := HBoxContainer.new()
	h.name = "H"
	h.add_theme_constant_override("separation", 4)
	panel.add_child(h)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(16, ROW_HEIGHT)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.texture = row.get("icon")
	icon.name = "Icon"
	h.add_child(icon)
	var name_label := _label(COLOR_TEXT)
	name_label.name = "Name"
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	h.add_child(name_label)
	var right := _label(COLOR_MUTED)
	right.name = "Right"
	h.add_child(right)
	var qty := _label(COLOR_TEXT)
	qty.name = "Qty"
	qty.custom_minimum_size = Vector2(40, 0)
	qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(qty)
	if row.get("header", false):
		icon.custom_minimum_size.x = 0
	else:
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.gui_input.connect(_on_row_input.bind(index))
		panel.mouse_entered.connect(_on_row_hover.bind(index, true))
		panel.mouse_exited.connect(_on_row_hover.bind(index, false))
	return panel


func _on_row_input(event: InputEvent, index: int) -> void:
	if not (event is InputEventMouseButton) or not event.pressed:
		return
	match event.button_index:
		MOUSE_BUTTON_LEFT:
			if selected == index:
				confirm_selected()
			else:
				select_row(index)
		MOUSE_BUTTON_WHEEL_UP:
			select_row(index)
			change_quantity(1)
		MOUSE_BUTTON_WHEEL_DOWN:
			select_row(index)
			change_quantity(-1)


func _on_row_hover(index: int, inside: bool) -> void:
	if inside:
		_hover = index
	elif _hover == index:
		_hover = -1
	_emit_focus()


## Tells the tooltip which product row is hovered (mouse) or chosen (keyboard). Also
## called every frame by the tooltip controller, since rows only get their final
## position after the menu's containers lay them out.
func refresh_focus() -> void:
	_emit_focus()


func _emit_focus() -> void:
	var index := _hover if _hover >= 0 else selected
	var has_row := index >= 0 and index < rows.size() and index < _row_nodes.size()
	if not visible or not has_row or not rows[index].has("product"):
		item_unfocused.emit()
		return
	var row_rect := _row_nodes[index].get_global_rect()
	var panel_rect := _panel.get_global_rect()
	var at := Rect2(panel_rect.position.x, row_rect.position.y, panel_rect.size.x, row_rect.size.y)
	var extra := {}
	if rows[index].has("product_qty"):
		extra["qty"] = int(rows[index]["product_qty"])
	item_focused.emit(str(rows[index]["product"]), extra, at)


func _refresh() -> void:
	for i in _row_nodes.size():
		var row := rows[i]
		var node := _row_nodes[i]
		var is_header: bool = row.get("header", false)
		var enabled: bool = row.get("enabled", true)
		var name_label := node.get_node("H/Name") as Label
		name_label.text = str(row.get("text", ""))
		name_label.add_theme_color_override("font_color", COLOR_ACCENT if is_header else (COLOR_TEXT if enabled else COLOR_MUTED))
		(node.get_node("H/Right") as Label).text = str(row.get("right", ""))
		var qty_label := node.get_node("H/Qty") as Label
		var shown := str(int(row.get("qty", 0)))
		var labels: Array = row.get("qty_labels", [])
		if int(row.get("qty", 0)) < labels.size():
			shown = str(labels[int(row["qty"])])
		qty_label.text = ("< %s >" % shown) if _has_picker(row) and enabled else ""
		var style := StyleBoxFlat.new()
		style.bg_color = COLOR_SELECTED if i == selected else Color(0, 0, 0, 0)
		if i == selected:
			style.border_color = COLOR_ACCENT
			style.border_width_left = 1
		node.add_theme_stylebox_override("panel", style)
	var row := get_selected_row()
	_footer.text = str(row.get("reason", "")) if not row.is_empty() and not row.get("enabled", true) else str(row.get("note", ""))
	_emit_focus()
