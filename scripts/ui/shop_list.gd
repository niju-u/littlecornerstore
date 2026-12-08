class_name ShopList
extends Control
## The scrolling list of things a shop sells (ShopScreen): one row per item with its
## icon, name, an optional count in the cart and the price on the right. Category
## headers sit between groups. Rows only report clicks; the shop decides what they do.

signal row_pressed(index: int, button: int)
signal row_hovered(index: int)

const ROW := 18
const PAD := 3

## [{"text", "icon", "right", "badge", "product", "enabled", "reason", "header"}]
var rows: Array = []
var scroll: int = 0
var _hover: int = -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func set_rows(new_rows: Array) -> void:
	rows = new_rows
	scroll = clampi(scroll, 0, max_scroll())
	queue_redraw()


func visible_rows() -> int:
	return maxi(int(size.y) / ROW, 1)


func max_scroll() -> int:
	return maxi(rows.size() - visible_rows(), 0)


func row_at(local_pos: Vector2) -> int:
	if local_pos.x < 0 or local_pos.x > size.x or local_pos.y < 0:
		return -1
	var i := int(local_pos.y) / ROW + scroll
	return i if i < rows.size() else -1


func get_row_global_rect(index: int) -> Rect2:
	return Rect2(get_global_rect().position + Vector2(0, (index - scroll) * ROW), Vector2(size.x, ROW))


func get_hovered() -> int:
	return _hover


func _set_hover(index: int) -> void:
	if index == _hover:
		return
	_hover = index
	queue_redraw()
	row_hovered.emit(index)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hover(row_at(event.position))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll = clampi(scroll + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, max_scroll())
			_set_hover(row_at(event.position))
			queue_redraw()
			accept_event()
		elif event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			accept_event()
			var i := row_at(event.position)
			if i >= 0 and not bool(rows[i].get("header", false)):
				row_pressed.emit(i, event.button_index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_set_hover(-1)


func _draw() -> void:
	var font := UiStyle.font()
	for n in visible_rows():
		var i := n + scroll
		if i >= rows.size():
			break
		var row: Dictionary = rows[i]
		var r := Rect2(Vector2(0, n * ROW), Vector2(size.x, ROW))
		var header := bool(row.get("header", false))
		var enabled := bool(row.get("enabled", true))
		if header:
			draw_string(font, r.position + Vector2(PAD, 12), str(row.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UiStyle.ACCENT_DK)
			draw_line(r.position + Vector2(PAD, ROW - 2), r.position + Vector2(size.x - PAD, ROW - 2), Color(UiStyle.SLOT_EDGE, 0.6))
			continue
		var box := StyleBoxFlat.new()
		box.bg_color = UiStyle.FILL_HI if i == _hover else Color(UiStyle.FILL, 0.0)
		draw_style_box(box, r.grow(-1))
		var colour := UiStyle.TEXT if enabled else UiStyle.MUTED
		var icon: Texture2D = row.get("icon")
		if icon:
			var fit := minf(16.0 / icon.get_width(), 16.0 / icon.get_height())
			var isz := (Vector2(icon.get_width(), icon.get_height()) * minf(fit, 1.0)).round()
			var at := r.position + Vector2(PAD + 1, 1) + ((Vector2(16, 16) - isz) / 2.0).round()
			draw_texture_rect(icon, Rect2(at, isz), false, Color(1, 1, 1, 1.0 if enabled else 0.5))
		draw_string(font, r.position + Vector2(PAD + 22, 12), str(row.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, colour)
		var right := str(row.get("right", ""))
		var rw := font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		draw_string(font, Vector2(r.end.x - PAD - 4 - rw, r.position.y + 12), right, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, colour)
		var badge := int(row.get("badge", 0))
		if badge > 0:
			var text := "x%d" % badge
			var bw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			var at := Vector2(r.end.x - PAD - 4 - rw - 10 - bw, r.position.y + 3)
			var pill := StyleBoxFlat.new()
			pill.bg_color = UiStyle.ACCENT
			pill.set_corner_radius_all(0)
			draw_style_box(pill, Rect2(at - Vector2(3, 0), Vector2(bw + 6, 12)))
			draw_string(font, at + Vector2(0, 9), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UiStyle.FILL)
	# A thin scroll bar when the list is longer than the panel.
	if max_scroll() > 0:
		var track := Rect2(Vector2(size.x - 2, 0), Vector2(2, size.y))
		draw_rect(track, Color(UiStyle.SLOT_EDGE, 0.35))
		var h := maxf(size.y * visible_rows() / rows.size(), 8.0)
		var y := (size.y - h) * scroll / max_scroll()
		draw_rect(Rect2(Vector2(size.x - 2, y), Vector2(2, h)), UiStyle.TUBE)
