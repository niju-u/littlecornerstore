class_name ItemGrid
extends Control
## A grid of item slots (user request, 2026-12-07): the bag, a shelf, box or rack, drawn
## the same way everywhere through UiStyle. It only draws the items it is given and
## reports clicks; the screen that owns it decides what a click does. Holding the right
## mouse button on a slot repeats the click, so items can be pulled one at a time.

## A slot was clicked: button is MOUSE_BUTTON_LEFT or MOUSE_BUTTON_RIGHT.
signal slot_pressed(index: int, button: int, shift: bool)
## The mouse moved onto a slot (-1 = off the grid).
signal slot_hovered(index: int)

const SLOT := 20
const GAP := 2
const NUMBER_ROW := 9
const REPEAT_DELAY := 0.35
const REPEAT_EVERY := 0.09

var columns: int = 9
var rows: int = 1
## Slots from this index on are drawn locked and ignore clicks (-1 = none).
var locked_from: int = -1
## Numbers 1-9 above the top row (the hotbar row of the bag).
var numbered: bool = false
## The slot drawn with the selection ring (-1 = none).
var selected: int = -1
## One dictionary per slot ({"product", "qty", "box", "flatpack", "open"}); missing = empty.
var items: Array = []

var _hover: int = -1
var _repeat_index: int = -1
var _repeat_time: float = 0.0


func _init(new_columns: int = 9, new_rows: int = 1, is_numbered: bool = false) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	setup(new_columns, new_rows, is_numbered)


func setup(new_columns: int, new_rows: int, is_numbered: bool = false) -> void:
	columns = maxi(new_columns, 1)
	rows = maxi(new_rows, 1)
	numbered = is_numbered
	custom_minimum_size = Vector2(columns * SLOT + (columns - 1) * GAP,
		(NUMBER_ROW if numbered else 0) + rows * SLOT + (rows - 1) * GAP)
	size = custom_minimum_size
	queue_redraw()


func set_items(new_items: Array) -> void:
	items = new_items
	queue_redraw()


func slot_count() -> int:
	return columns * rows


func is_locked(index: int) -> bool:
	return locked_from >= 0 and index >= locked_from


func get_slot_rect(index: int) -> Rect2:
	var col := index % columns
	var row := index / columns
	return Rect2(Vector2(col * (SLOT + GAP), (NUMBER_ROW if numbered else 0) + row * (SLOT + GAP)), Vector2(SLOT, SLOT))


func get_slot_global_rect(index: int) -> Rect2:
	var r := get_slot_rect(index)
	r.position += get_global_rect().position
	return r


func slot_at(local_pos: Vector2) -> int:
	for i in slot_count():
		if get_slot_rect(i).has_point(local_pos):
			return i
	return -1


func get_hovered() -> int:
	return _hover


func get_item(index: int) -> Dictionary:
	return items[index] if index >= 0 and index < items.size() and items[index] is Dictionary else {}


func set_hover(index: int) -> void:
	if index == _hover:
		return
	_hover = index
	queue_redraw()
	slot_hovered.emit(index)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		set_hover(slot_at(event.position))
	elif event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var index := slot_at(event.position)
		if event.pressed:
			accept_event()
			if index >= 0 and not is_locked(index):
				slot_pressed.emit(index, event.button_index, event.shift_pressed)
				if event.button_index == MOUSE_BUTTON_RIGHT and not event.shift_pressed:
					_repeat_index = index
					_repeat_time = -REPEAT_DELAY
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_repeat_index = -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_repeat_index = -1
		set_hover(-1)
	elif what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_repeat_index = -1


func _process(delta: float) -> void:
	if _repeat_index < 0:
		return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or _hover != _repeat_index:
		_repeat_index = -1
		return
	_repeat_time += delta
	while _repeat_time >= REPEAT_EVERY:
		_repeat_time -= REPEAT_EVERY
		slot_pressed.emit(_repeat_index, MOUSE_BUTTON_RIGHT, false)


func _draw() -> void:
	var font := UiStyle.font()
	if numbered:
		for i in mini(columns, 9):
			var r := get_slot_rect(i)
			var text := str(i + 1)
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			draw_string(font, Vector2(r.position.x + roundf((SLOT - w) / 2.0), 7), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
				UiStyle.ACCENT_DK if i == selected else UiStyle.MUTED)
	for i in slot_count():
		UiStyle.draw_slot(self, get_slot_rect(i), get_item(i), i == selected, is_locked(i), i == _hover)
