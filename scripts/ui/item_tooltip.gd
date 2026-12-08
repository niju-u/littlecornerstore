class_name ItemTooltip
extends PanelContainer
## The one item tooltip used everywhere (CLAUDE.md section 4B): hotbar slots, stocking
## and order menus, delivery boxes and shelves in the store. Shows the product's icon,
## name, category and subcategory, description, and, where they apply, quantity,
## purchase and selling price, expiry and storage. Everything comes from ProductDatabase,
## so a new product needs no tooltip work.
##
## It is placed beside the thing it describes and never covers it: prefer "above"
## (hotbar, things in the world) or "side" (menu rows), falling back to the other spots
## that fit on screen.

const WIDTH := 168
const MARGIN := 4
const COLOR_NAME := UiStyle.ACCENT_DK
const COLOR_TEXT := UiStyle.TEXT
const COLOR_MUTED := UiStyle.MUTED

## The product shown right now ("" when hidden).
var product_id: String = ""
## Where the tooltip was asked to stay clear of, in screen pixels.
var anchor: Rect2

var _icon: TextureRect
var _name: Label
var _category: Label
var _description: Label
var _details: Label
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 10
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiStyle.FILL_HI, 0.98)  # a shade lighter than the panels it may overlap
	style.set_content_margin_all(5)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	box.add_child(head)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(16, 16)
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	head.add_child(_icon)
	_name = _make_label(COLOR_NAME)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_name)
	_category = _make_label(COLOR_MUTED)
	box.add_child(_category)
	_description = _make_label(COLOR_TEXT)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# A fixed wrap width: without it the first show measures the text before the label
	# has a width, one character per line, and the tooltip fills the screen's height.
	_description.custom_minimum_size.x = WIDTH - 10
	box.add_child(_description)
	_details = _make_label(COLOR_TEXT)
	box.add_child(_details)
	custom_minimum_size = Vector2(WIDTH, 0)
	hide()


## Shows a product. extra may hold "qty" (units here), "context" (a first line such as
## "Delivery box (closed)"). prefer = "above" or "side".
func show_item(new_product_id: String, at: Rect2, extra: Dictionary = {}, prefer: String = "above") -> void:
	if not ProductDatabase.has_product(new_product_id):
		hide_item()
		return
	var changed := new_product_id != product_id or at != anchor or not visible
	product_id = new_product_id
	anchor = at
	_fill(extra)
	if changed:
		_place(prefer)
		if not visible:
			modulate.a = 0.0
			show()
			if _tween:
				_tween.kill()
			_tween = create_tween()
			_tween.tween_property(self, "modulate:a", 1.0, 0.08)


func hide_item() -> void:
	product_id = ""
	if _tween:
		_tween.kill()
	hide()


## The detail lines for a product (tests read these; the label shows them).
static func describe(pid: String, extra: Dictionary = {}) -> PackedStringArray:
	var lines := PackedStringArray()
	if extra.has("context"):
		lines.append(str(extra["context"]))
	if extra.has("qty"):
		lines.append("Quantity: %d" % int(extra["qty"]))
	if extra.has("sell"):
		lines.append("Sells back for: %s each" % Money.format(int(extra["sell"])))
	lines.append("Purchase price: %s" % Money.format(ProductDatabase.get_cost(pid)))
	lines.append("Selling price: %s" % Money.format(ProductDatabase.get_price(pid)))
	var days: Variant = ProductDatabase.get_product(pid).get("best_before_days")
	lines.append("Best before: %d days" % int(days) if days != null else "Doesn't expire")
	lines.append("Storage: %s" % ProductDatabase.get_storage_name(ProductDatabase.get_storage(pid)))
	return lines


func get_category_text() -> String:
	return _category.text


func get_details_text() -> String:
	return _details.text


func _fill(extra: Dictionary) -> void:
	_icon.texture = ProductDatabase.get_icon(product_id)
	_name.text = ProductDatabase.get_product_name(product_id)
	_category.text = "%s > %s" % [ProductDatabase.get_category_name(ProductDatabase.get_category(product_id)),
		ProductDatabase.get_subcategory_name(ProductDatabase.get_subcategory(product_id))]
	_description.text = ProductDatabase.get_description(product_id)
	_details.text = "\n".join(describe(product_id, extra))


## Puts the tooltip next to the anchor without covering it, inside the screen.
func _place(prefer: String) -> void:
	reset_size()
	var tip := get_combined_minimum_size()
	size = tip
	var view := get_viewport_rect().size
	var spots := {
		"above": Vector2(anchor.position.x, anchor.position.y - tip.y - MARGIN),
		"below": Vector2(anchor.position.x, anchor.end.y + MARGIN),
		"right": Vector2(anchor.end.x + MARGIN, anchor.position.y),
		"left": Vector2(anchor.position.x - tip.x - MARGIN, anchor.position.y),
	}
	var order := ["above", "below", "right", "left"] if prefer == "above" else ["right", "left", "above", "below"]
	var chosen: Vector2 = spots[order[0]]
	for key: String in order:
		var p: Vector2 = spots[key]
		if key == "above" or key == "below":
			p.x = clampf(p.x, MARGIN, view.x - tip.x - MARGIN)
		else:
			p.y = clampf(p.y, MARGIN, view.y - tip.y - MARGIN)
		if Rect2(p, tip).grow(-0.5).intersects(anchor):
			continue
		if p.x >= 0 and p.y >= 0 and p.x + tip.x <= view.x and p.y + tip.y <= view.y:
			chosen = p
			break
	position = chosen.round()


func _make_label(color: Color) -> Label:
	var l := Label.new()
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
