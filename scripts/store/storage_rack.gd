class_name StorageRack
extends ProductContainer
## A backroom storage rack (CLAUDE.md section 4A). Shows how full it is on a small tag.
## Same rules as shelves and boxes (user request, 2026-12-05): with empty hands a tap of
## E takes its first product, F shows everything on it (click a slot to take that one),
## and holding E moves it when empty. Holding stock, E puts one item in, F takes one out.

const TAG_COLOR := Color(UiStyle.FILL, 0.95)
const TEXT_COLOR := UiStyle.TEXT


func refresh() -> void:
	prompt_text = "Storage"
	queue_redraw()


func _draw() -> void:
	if not InventoryManager.has_location(fixture_id):
		return
	var font := ThemeDB.get_project_theme().default_font if ThemeDB.get_project_theme() else ThemeDB.fallback_font
	var text := "%d/%d" % [InventoryManager.total_units(fixture_id), InventoryManager.get_storage_capacity(fixture_id)]
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
	var top := _sprite_origin() + Vector2(24 - roundf(size.x / 2) - 3, -10)
	draw_rect(Rect2(top, Vector2(size.x + 6, 10)), TAG_COLOR)
	draw_string(font, top + Vector2(3, 8), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, TEXT_COLOR)


func get_prompt_text() -> String:
	if InventoryManager.held_location() != "":
		return "Put in"
	return "Take" if InventoryManager.total_units(fixture_id) > 0 else "Look"


## Holding stock: F takes one out. Empty hands: holding E moves an empty rack.
func get_secondary_prompt() -> String:
	if InventoryManager.held_location() != "":
		return "Take"
	return "Move" if can_lift() else ""


func get_secondary_key() -> String:
	return "F" if InventoryManager.held_location() != "" else "Hold E"
