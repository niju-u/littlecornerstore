class_name DeliveryBox
extends ProductContainer
## A delivery box standing on a floor (CLAUDE.md sections 4A and 4B). It is a solid,
## physical object with the same rules as shelves and racks (user request, 2026-12-05):
## with empty hands a tap of E takes its product out (the box stays), holding E carries
## the whole box, and F opens it to look inside. Holding stock, E puts one item in and F
## takes one out. The product's sprite is drawn on the label so boxes are identifiable at
## a glance. Spawned by DeliveryArea.

const FLATPACK_TEXTURE := preload("res://assets/store/flatpack_box.png")

@onready var sprite: Sprite2D = $Sprite


func refresh() -> void:
	prompt_text = "Carry" if InventoryManager.is_flatpack(fixture_id) else "Take"
	if sprite and InventoryManager.is_flatpack(fixture_id):
		sprite.texture = FLATPACK_TEXTURE
		sprite.hframes = 1
		sprite.frame = 0
	elif sprite:
		sprite.frame = 1 if InventoryManager.is_box_open(fixture_id) else 0
	queue_redraw()


## A flat-pack holds a bought shelf, not stock: nothing to open.
func opens_menu() -> bool:
	return super() and not InventoryManager.is_flatpack(fixture_id)


func get_product_id() -> String:
	var stacks := InventoryManager.get_stacks(fixture_id)
	return str(stacks[0]["product"]) if not stacks.is_empty() else ""


## "Potato Chips x12" above the prompt.
func get_prompt_title() -> String:
	var flat := InventoryManager.get_flatpack_kind(fixture_id)
	if flat != "":
		return "%s (flat-pack)" % str(Furniture.get_kinds()[flat].get("name", "Shelf"))
	var product := get_product_id()
	if product == "":
		return "Empty box"
	return "%s x%d" % [ProductDatabase.get_product_name(product), InventoryManager.total_units(fixture_id)]


## Holding stock: "E Put in / F Take". Empty hands: "E Take" (or "E Look" when it is
## empty) and "Hold E Carry". A flat-pack: "E Carry".
func get_prompt_text() -> String:
	if InventoryManager.is_flatpack(fixture_id):
		return "Carry"
	if InventoryManager.held_location() != "":
		return "Put in"
	return "Take" if InventoryManager.total_units(fixture_id) > 0 else "Look"


func get_secondary_prompt() -> String:
	if InventoryManager.is_flatpack(fixture_id):
		return ""
	return "Take" if InventoryManager.held_location() != "" else "Carry"


func get_secondary_key() -> String:
	return "F" if InventoryManager.held_location() != "" else "Hold E"


## Drawn over the box: the Sprite child has show_behind_parent set in delivery_box.tscn.
func _draw() -> void:
	var tex := ProductDatabase.get_mini(get_product_id())
	if tex != null:
		draw_texture(tex, _sprite_origin() + Vector2(6, 11))
