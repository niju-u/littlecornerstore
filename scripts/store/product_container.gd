class_name ProductContainer
extends Interactable
## Base for things in the store that hold stock: shelves, delivery boxes and storage
## racks (CLAUDE.md section 4A). It is only a view: the stock itself lives in
## InventoryManager under fixture_id, so these nodes can be freed with the map at any
## time without losing anything. Interacting opens a stocking menu (StockingManager)
## instead of showing text.

## The InventoryManager location this node shows, e.g. "shelf_snacks_a" or "rack_a".
## Set per map instance in data/maps/<map>_props.json ("set": {"Shelf:fixture_id": ...}).
@export var fixture_id: String = ""


func _ready() -> void:
	super()
	InventoryManager.location_changed.connect(_on_location_changed)
	refresh()


func get_location_id() -> String:
	return fixture_id


## The movable-furniture component on this fixture, or null for fixed ones.
func get_furniture() -> Furniture:
	return get_parent().get_node_or_null("Furniture") as Furniture if get_parent() else null


## "front", "right" or "left" (CLAUDE.md section 4B); fixed fixtures face front.
func get_facing() -> String:
	var furniture := get_furniture()
	return furniture.facing if furniture else "front"


## True when the player can lift this fixture to move it (section 4B, as the user asked
## on 2026-12-04): it is movable furniture, it is empty, and the player's selected
## hotbar slot is empty.
func can_lift() -> bool:
	if get_furniture() == null or not opens_menu():
		return false
	return InventoryManager.total_units(fixture_id) == 0 and InventoryManager.held_location() == ""


## True when the stocking menu should open; false shows the normal messages instead.
func opens_menu() -> bool:
	return InventoryManager.has_location(fixture_id)


## Redraws to match the current stock. Subclasses also update prompt_text here.
func refresh() -> void:
	queue_redraw()


func _on_location_changed(location_id: String) -> void:
	if location_id == fixture_id:
		refresh()


## Top-left of the sibling "Sprite" node's current frame, in this node's space.
## Shelf layouts in shelf_types.json are measured from this point.
func _sprite_origin() -> Vector2:
	var sprite := get_parent().get_node_or_null("Sprite") as Sprite2D
	if sprite == null:
		sprite = get_node_or_null("Sprite") as Sprite2D
		return sprite.get_rect().position + sprite.position if sprite else Vector2.ZERO
	return sprite.position + sprite.get_rect().position - position
