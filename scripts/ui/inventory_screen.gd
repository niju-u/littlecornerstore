class_name InventoryScreen
extends BagScreen
## The bag (user request, 2026-12-07), opened with I or Tab: three rows of nine with the
## hotbar as the numbered top row (rows 2 and 3 are locked until a bigger bag exists),
## and below it the player with business funds and how much they are carrying. Items can
## be rearranged with the mouse (see BagScreen); a click on a hotbar slot with nothing on
## the cursor also selects it.

const PLAYER_SHEET := preload("res://assets/characters/player/player_base.png")

var _panel: PanelContainer
var _funds: Label
var _carry: Label
var _boxes: Label
var _hint: Label


func _build() -> void:
	_panel = make_bag_panel()
	# The bag grid moves into a column with the player's details under it.
	_panel.remove_child(bag_grid)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_panel.add_child(column)
	column.add_child(bag_grid)
	var rule := ColorRect.new()
	rule.color = UiStyle.SLOT_EDGE
	rule.custom_minimum_size = Vector2(0, 2)
	column.add_child(rule)
	var lower := HBoxContainer.new()
	lower.add_theme_constant_override("separation", 10)
	column.add_child(lower)
	var portrait := PanelContainer.new()
	portrait.add_theme_stylebox_override("panel", _portrait_box())
	var picture := TextureRect.new()
	var atlas := AtlasTexture.new()
	atlas.atlas = PLAYER_SHEET
	atlas.region = Rect2(0, 0, 32, 48)
	picture.texture = atlas
	picture.custom_minimum_size = Vector2(32, 48)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	portrait.add_child(picture)
	lower.add_child(portrait)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lower.add_child(info)
	var name_label := Label.new()
	name_label.text = "Corner Stop"
	name_label.add_theme_color_override("font_color", UiStyle.ACCENT_DK)
	info.add_child(name_label)
	_funds = Label.new()
	info.add_child(_funds)
	_carry = Label.new()
	info.add_child(_carry)
	_boxes = Label.new()
	info.add_child(_boxes)
	_hint = Label.new()
	_hint.add_theme_color_override("font_color", UiStyle.MUTED)
	_hint.text = "Rows 2-3: a bigger bag comes later."
	info.add_child(_hint)
	StoreManager.funds_changed.connect(func(_f: int) -> void:
		if visible:
			refresh())


func _portrait_box() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("4a4653")
	box.set_content_margin_all(4)
	return box


func open() -> void:
	open_screen()


func _refresh_extra() -> void:
	_funds.text = "Business funds  %s" % Money.format(StoreManager.business_funds)
	_carry.text = "Carrying  %d/%d" % [InventoryManager.carried_total(), InventoryManager.carry_limit]
	_boxes.text = "Boxes  %d/%d" % [InventoryManager.held_box_count(), InventoryManager.max_carried_boxes]
	_hint.visible = InventoryManager.bag_unlocked_rows < InventoryManager.bag_rows


func _on_bag_pressed(index: int, button: int, shift: bool) -> void:
	# A plain left click on a hotbar slot with nothing picked up yet also puts it in hand.
	if button == MOUSE_BUTTON_LEFT and not shift and cursor.is_empty() and index < InventoryManager.hotbar_size:
		InventoryManager.select_hand(index)
	super(index, button, shift)


func _layout() -> void:
	var view := get_viewport_rect().size
	_panel.reset_size()
	place_panel(_panel, Vector2(roundf((view.x - _panel.size.x) / 2.0), roundf((view.y - _panel.size.y) / 2.0) - 8.0))
