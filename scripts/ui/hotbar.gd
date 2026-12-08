class_name Hotbar
extends Control
## The quick-access bar at the bottom of the screen (CLAUDE.md section 4B). One slot per
## InventoryManager hand slot: its number, the product icon (with a box badge when the
## slot holds a whole delivery box), the quantity and a highlight on the selected slot.
## Keys 1-9 (handled by the game) or a click select a slot. It only draws what
## InventoryManager says; it never holds items itself.

signal slot_hovered(index: int)

const SLOT := 22
const GAP := 2
const BOTTOM_MARGIN := 9
## How far the tube frame reaches around the slots.
const FRAME := 6.0
const BOX_TEXTURE := preload("res://assets/store/delivery_box.png")
const FLATPACK_TEXTURE := preload("res://assets/store/flatpack_box.png")
const SELECT_SOUND := preload("res://assets/audio/sfx/select.wav")

var _font: Font
var _hovered: int = -1
var _pulse: float = 0.0
var _sfx := AudioStreamPlayer.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var theme_res := ThemeDB.get_project_theme()
	_font = theme_res.default_font if theme_res and theme_res.default_font else ThemeDB.fallback_font
	InventoryManager.hotbar_changed.connect(_on_hotbar_changed)
	add_child(_sfx)
	_sfx.stream = SELECT_SOUND
	InventoryManager.hand_selected.connect(_on_hand_selected)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _process(delta: float) -> void:
	if _pulse > 0.0:
		_pulse = maxf(_pulse - delta * 4.0, 0.0)
		queue_redraw()


## Screen rect of a slot in this control's space.
func get_slot_rect(index: int) -> Rect2:
	return Rect2(Vector2(index * (SLOT + GAP), 0), Vector2(SLOT, SLOT))


func slot_at(local_pos: Vector2) -> int:
	for i in InventoryManager.hotbar_size:
		if get_slot_rect(i).has_point(local_pos):
			return i
	return -1


func get_hovered_slot() -> int:
	return _hovered


func _layout() -> void:
	var n := InventoryManager.hotbar_size
	custom_minimum_size = Vector2(n * SLOT + (n - 1) * GAP, SLOT)
	size = custom_minimum_size
	var view := get_viewport_rect().size
	position = Vector2(roundf((view.x - size.x) / 2.0), view.y - size.y - BOTTOM_MARGIN)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var slot := slot_at(event.position)
		if slot != _hovered:
			_hovered = slot
			slot_hovered.emit(slot)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var slot := slot_at(event.position)
		if slot >= 0:
			InventoryManager.select_hand(slot)
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hovered != -1:
		_hovered = -1
		slot_hovered.emit(-1)


func _on_hand_selected(_index: int) -> void:
	_pulse = 1.0
	_sfx.play()


func _on_hotbar_changed() -> void:
	queue_redraw()


func _draw() -> void:
	# A tube frame around the slots (user request, 2026-12-07), then the slots themselves.
	draw_style_box(UiStyle.panel_box(), Rect2(Vector2.ZERO, size).grow(FRAME))
	for i in InventoryManager.hotbar_size:
		var r := get_slot_rect(i)
		var selected := i == InventoryManager.selected_hand
		var grow := roundf(_pulse) if selected else 0.0
		var hand := InventoryManager.get_hand(i)
		var item := {"product": hand["product"], "qty": hand["qty"], "box": hand["box"], "flatpack": hand.get("flatpack", ""),
			"open": hand["box"] != "" and InventoryManager.is_box_open(hand["box"])}
		UiStyle.draw_slot(self, r.grow(grow), item, selected, false, i == _hovered)
		draw_string(_font, r.position + Vector2(2, 8), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 9,
			UiStyle.ACCENT_DK if selected else UiStyle.MUTED)
