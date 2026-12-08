class_name BoughtShelves
extends Node2D
## Shows the shelves the player bought from the furniture maker (sizes of 8, 16 and 24
## items) inside Corner Stop. They aren't part of the map: each one is a ledger shelf
## (InventoryManager.get_bought_shelves) plus a placement (StoreManager.furniture), and
## this node instances the right scene for it. Once placed they behave like the built-in
## shelves: stocked with E, managed with F, moved by holding E when empty.
## y_sort_enabled so they sort with the player and the other fixtures.


func _ready() -> void:
	y_sort_enabled = true
	InventoryManager.shelf_removed.connect(_on_shelf_removed)
	for id in InventoryManager.get_bought_shelves():
		if not StoreManager.get_furniture_placement(id).is_empty():
			spawn(id)


## Instances the scene for a bought shelf (its placement must already be recorded).
func spawn(shelf_id: String) -> Node2D:
	var existing := get_node_or_null(shelf_id) as Node2D
	if existing != null:
		return existing
	var kind := InventoryManager.get_shelf_furniture_kind(shelf_id)
	var path := str(Furniture.get_kinds().get(kind, {}).get("scene", ""))
	if path == "" or not ResourceLoader.exists(path):
		push_warning("BoughtShelves: no scene for '%s' (%s)" % [shelf_id, kind])
		return null
	var root := (load(path) as PackedScene).instantiate() as Node2D
	root.name = shelf_id
	(root.get_node("Shelf") as ProductContainer).fixture_id = shelf_id
	add_child(root)
	return root


func get_shelf_node(shelf_id: String) -> Node2D:
	return get_node_or_null(shelf_id) as Node2D


func _on_shelf_removed(shelf_id: String) -> void:
	var node := get_node_or_null(shelf_id)
	if node != null:
		remove_child(node)
		node.queue_free()
