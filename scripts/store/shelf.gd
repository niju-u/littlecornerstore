class_name Shelf
extends ProductContainer
## A store shelf, fridge or chiller (CLAUDE.md section 4A). Draws one small product
## sprite per unit actually on the shelf, at the positions from the shelf type's
## "display" layout, so the picture always matches InventoryManager: full, partly
## stocked, low and empty shelves look different by themselves.
## Out-of-order fixtures (the broken fridge) show their messages instead of a menu.
## A shelf set to one category shows a small sign with it above the shelf, unless its art
## already has a printed sign for that category (user request, 2026-12-07).


func opens_menu() -> bool:
	return bool(InventoryManager.get_shelf_info(fixture_id).get("working", false))


func refresh() -> void:
	if opens_menu():
		prompt_text = "Manage"
	queue_redraw()


## What E does at a shelf (section 4B): holding stock, E stocks one item; with empty
## hands, a tap opens the panel and holding E moves an empty shelf.
func get_prompt_text() -> String:
	if opens_menu() and InventoryManager.held_location() != "":
		return "Stock"
	return "Open" if opens_menu() else prompt_text


## F takes one item back while holding stock; "Hold E Move" when the shelf can be lifted.
func get_secondary_prompt() -> String:
	if get_prompt_text() == "Stock":
		return "Take"
	return "Move" if can_lift() else ""


func get_secondary_key() -> String:
	return "Hold E" if get_secondary_prompt() == "Move" else "F"


## The shelf's display name (custom or suggested), shown above the prompt.
func get_prompt_title() -> String:
	return InventoryManager.get_shelf_name(fixture_id) if opens_menu() else ""


## Number of product sprites drawn right now (tests compare it with the real stock).
func get_visible_unit_count() -> int:
	var count := 0
	var layout := _layout()
	var slots := InventoryManager.get_shelf_slots(fixture_id)
	for i in mini(slots.size(), layout.get("slots", []).size()):
		count += mini(int(slots[i]["qty"]), layout.get("units", []).size())
	return count


## The product drawn under a global position (mouse hover tooltips, section 4B):
## {"product", "qty", "rect" (global, around that space's units)} or {}.
func product_at(global_pos: Vector2) -> Dictionary:
	var layout := _layout()
	if layout.is_empty():
		return {}
	var origin := _sprite_origin()
	var slot_pos: Array = layout["slots"]
	var unit_pos: Array = layout["units"]
	var slots := InventoryManager.get_shelf_slots(fixture_id)
	for i in mini(slots.size(), slot_pos.size()):
		var qty := int(slots[i]["qty"])
		if qty <= 0:
			continue
		var tex := ProductDatabase.get_mini(str(slots[i]["product"]))
		var unit_size := tex.get_size() if tex else Vector2(5, 7)
		var area := Rect2()
		for u in mini(qty, unit_pos.size()):
			var pos := origin + _unit_offset(Vector2(slot_pos[i][0], slot_pos[i][1]) + Vector2(unit_pos[u][0], unit_pos[u][1]), unit_size)
			var r := Rect2(to_global(pos), unit_size)
			area = r if u == 0 else area.merge(r)
		if area.grow(1).has_point(global_pos):
			return {"product": str(slots[i]["product"]), "qty": qty, "rect": area}
	return {}


## Global position of a slot's first unit (placement animations fly there).
func get_slot_global_position(slot: int) -> Vector2:
	var slots: Array = _layout().get("slots", [])
	if slot < 0 or slot >= slots.size():
		return global_position
	return to_global(_sprite_origin() + _unit_offset(Vector2(slots[slot][0], slots[slot][1]), Vector2(5, 7)) + Vector2(2, 3))


## The display layout for the way the shelf faces: "display", or "display_side" when it
## has been turned (section 4B).
func _layout() -> Dictionary:
	var info := InventoryManager.get_shelf_info(fixture_id)
	if info.is_empty():
		return {}
	var shelf_type: Dictionary = ProductDatabase.get_shelf_types().get(info["type"], {})
	if get_facing() != "front" and shelf_type.has("display_side"):
		return shelf_type["display_side"]
	return shelf_type.get("display", {})


## A unit's top-left in the sprite frame; facing left mirrors the right-facing layout.
func _unit_offset(pos: Vector2, unit_size: Vector2) -> Vector2:
	if get_facing() != "left":
		return pos
	var sprite := get_parent().get_node_or_null("Sprite") as Sprite2D
	var frame_w := sprite.get_rect().size.x if sprite else 0.0
	return Vector2(frame_w - pos.x - unit_size.x, pos.y)


## The word on the sign drawn for this shelf, or "" when none is drawn: no category
## chosen (Mixed), or the fixture's art already prints that category's sign.
func get_sign_text() -> String:
	var category := InventoryManager.get_shelf_category(fixture_id)
	if category == "" or not opens_menu():
		return ""
	var furniture := get_furniture()
	if furniture != null and (furniture.get_info().get("sign_frames", {}) as Dictionary).has(category):
		return ""
	return ProductDatabase.get_category_sign(category)


## Where the sign goes, in this node's space: over the printed sign (sign_rects) when the
## art has one, else centred just above the shelf.
func get_sign_rect(text: String) -> Rect2:
	var sprite := get_parent().get_node_or_null("Sprite") as Sprite2D
	var width := sprite.get_rect().size.x if sprite else 32.0
	var origin := _sprite_origin()
	var furniture := get_furniture()
	var rects: Dictionary = furniture.get_info().get("sign_rects", {}) if furniture else {}
	var key := "front" if get_facing() == "front" else "side"
	if rects.has(key):
		var r: Array = rects[key]
		var x := float(r[0])
		if get_facing() == "left":
			x = width - x - float(r[2])
		return Rect2(origin + Vector2(x, float(r[1])), Vector2(float(r[2]), float(r[3])))
	var text_w := UiStyle.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var w := maxf(text_w + 6.0, 16.0)
	return Rect2((origin + Vector2((width - w) / 2.0, -8.0)).round(), Vector2(w, 9))


func _draw_sign() -> void:
	var text := get_sign_text()
	if text == "":
		return
	var f := UiStyle.font()
	var board := get_sign_rect(text)
	var needed := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 4.0
	if board.size.x < 20.0:
		text = text.left(1)  # the narrow side sign shows the first letter, like the printed ones
	elif needed > board.size.x:
		var extra := roundf((needed - board.size.x) / 2.0)
		board = board.grow_individual(extra, 0, extra, 0)
	var colour := ProductDatabase.get_category_color(InventoryManager.get_shelf_category(fixture_id))
	draw_rect(board, colour.darkened(0.35))
	draw_rect(board.grow(-1), colour)
	draw_line(board.position + Vector2(1, 1.5), board.position + Vector2(board.size.x - 1, 1.5), colour.lightened(0.2))
	var text_w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	draw_string(f, (board.position + Vector2((board.size.x - text_w) / 2.0, 8)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("fbf7ee"))


func _draw() -> void:
	_draw_sign()
	var layout := _layout()
	if layout.is_empty():
		return
	var origin := _sprite_origin()
	var slot_pos: Array = layout["slots"]
	var unit_pos: Array = layout["units"]
	var slots := InventoryManager.get_shelf_slots(fixture_id)
	for i in mini(slots.size(), slot_pos.size()):
		var qty := int(slots[i]["qty"])
		if qty <= 0:
			continue
		var tex := ProductDatabase.get_mini(str(slots[i]["product"]))
		if tex == null:
			continue
		var base := Vector2(slot_pos[i][0], slot_pos[i][1])
		var unit_size := tex.get_size()
		for u in mini(qty, unit_pos.size()):
			draw_texture(tex, origin + _unit_offset(base + Vector2(unit_pos[u][0], unit_pos[u][1]), unit_size), Color.WHITE)
