class_name CategoryPicker
extends Control
## The one-field category chooser shown after a shelf is put down (CLAUDE.md section 4B),
## right beside that shelf (user request, 2026-12-07).
## Only a single field is shown (no panel, no title): it shows the shelf's category; clicking it (or E / Enter) drops down the
## list of categories. Choosing one applies it and closes; Esc keeps the current one.
##
## Keyboard: E / Enter / Space opens the list and chooses, Up/Down (W/S) move, Esc closes
## the list, or the picker when the list is already closed.

signal chosen(option_id: String)
signal cancelled

const FIELD_WIDTH := 150
const COLOR_TITLE := UiStyle.ACCENT_DK
const COLOR_TEXT := UiStyle.TEXT
const COLOR_HILITE := UiStyle.FILL_HI

var _panel: PanelContainer
var _title: Label
var _field: Button
var _list_panel: PanelContainer
var _list: VBoxContainer
var _ids: Array[String] = []
var _names: Array[String] = []
var _current: int = 0
var _hover: int = 0
var _callback: Callable
## The shelf's rect on screen; the field sits beside it ({} = centred on screen).
var _near: Rect2 = Rect2()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Just the field and its dropdown: no panel or title around them (user request, 2026-12-05).
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	_panel.add_child(box)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", COLOR_TITLE)
	box.add_child(_title)
	_title.hide()
	_field = Button.new()
	_field.custom_minimum_size = Vector2(FIELD_WIDTH, 16)
	_field.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_field.focus_mode = Control.FOCUS_NONE
	_field.pressed.connect(toggle_list)
	box.add_child(_field)
	_list_panel = PanelContainer.new()
	box.add_child(_list_panel)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 0)
	_list_panel.add_child(_list)
	hide()


func is_open() -> bool:
	return visible


func is_list_open() -> bool:
	return visible and _list_panel.visible


## Opens the picker. options = [[id, name], ...]; callback(id) runs when one is chosen.
## near: the shelf's rect on screen, so the field appears beside it.
func open(title: String, options: Array, current_id: String, callback: Callable, near: Rect2 = Rect2()) -> void:
	_near = near
	_title.text = title
	_ids.clear()
	_names.clear()
	for option: Array in options:
		_ids.append(str(option[0]))
		_names.append(str(option[1]))
	_current = maxi(_ids.find(current_id), 0)
	_hover = _current
	_callback = callback
	_build_list()
	_list_panel.hide()
	_update_field()
	show()
	_layout.call_deferred()


func get_option_names() -> Array[String]:
	return _names.duplicate()


## The field's text: the current choice.
func get_field_text() -> String:
	return _names[_current] if _current < _names.size() else ""


func toggle_list() -> void:
	if _list_panel.visible:
		_list_panel.hide()
	else:
		_hover = _current
		_list_panel.show()
		_refresh_list()
	_update_field()
	_layout.call_deferred()


## Chooses an option by index: applies it and closes.
func choose(index: int) -> void:
	if not visible or index < 0 or index >= _ids.size():
		return
	var id := _ids[index]
	hide()
	if _callback.is_valid():
		_callback.call(id)
	chosen.emit(id)


func cancel() -> void:
	if not visible:
		return
	hide()
	cancelled.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var handled := true
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if _list_panel.visible:
			toggle_list()
		else:
			cancel()
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if _list_panel.visible:
			choose(_hover)
		else:
			toggle_list()
	elif _list_panel.visible and (event.is_action_pressed("move_up", true) or event.is_action_pressed("ui_up", true)):
		_hover = posmod(_hover - 1, _ids.size())
		_refresh_list()
	elif _list_panel.visible and (event.is_action_pressed("move_down", true) or event.is_action_pressed("ui_down", true)):
		_hover = posmod(_hover + 1, _ids.size())
		_refresh_list()
	elif event is InputEventKey or event is InputEventAction:
		handled = event.is_action_type()  # swallow other game keys (no walking, no hotbar)
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _build_list() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for i in _names.size():
		var item := Button.new()
		item.text = _names[i]
		item.flat = true
		item.alignment = HORIZONTAL_ALIGNMENT_LEFT
		item.focus_mode = Control.FOCUS_NONE
		item.custom_minimum_size = Vector2(FIELD_WIDTH - 8, 13)
		item.pressed.connect(choose.bind(i))
		item.mouse_entered.connect(func() -> void:
			_hover = i
			_refresh_list())
		_list.add_child(item)


func _refresh_list() -> void:
	for i in _list.get_child_count():
		var item := _list.get_child(i) as Button
		var style := StyleBoxFlat.new()
		style.bg_color = COLOR_HILITE if i == _hover else Color(0, 0, 0, 0)
		style.set_content_margin_all(2)
		style.content_margin_left = 4
		for state in ["normal", "hover", "pressed", "focus"]:
			item.add_theme_stylebox_override(state, style)
		item.add_theme_color_override("font_color", COLOR_TITLE if i == _current else COLOR_TEXT)
		item.add_theme_color_override("font_hover_color", COLOR_TITLE if i == _current else COLOR_TEXT)


func _update_field() -> void:
	_field.text = " %s   %s" % [get_field_text(), "^" if _list_panel.visible else "v"]


## The field's rect on screen.
func get_field_rect() -> Rect2:
	return _field.get_global_rect()


## Beside the shelf (to its right, or its left near the screen edge), level with its
## middle; the list grows downwards and is kept on screen. Without a shelf rect, centred
## a little above the middle of the screen.
func _layout() -> void:
	_panel.reset_size()
	var view := get_viewport_rect().size
	if not _near.has_area():
		_panel.position = Vector2(roundf((view.x - _panel.size.x) / 2.0), roundf(view.y * 0.30))
		return
	var x := _near.end.x + 6.0
	if x + _panel.size.x > view.x - 4.0:
		x = _near.position.x - 6.0 - _panel.size.x
	var y := _near.get_center().y - 8.0
	y = clampf(y, 4.0, view.y - 4.0 - _panel.size.y)
	_panel.position = Vector2(clampf(x, 4.0, view.x - 4.0 - _panel.size.x), y).round()
