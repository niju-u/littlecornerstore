class_name DeliveryArea
extends Node2D
## Shows the delivery boxes standing on one map's floor (CLAUDE.md sections 4A, 4B).
## Corner Stop has one in its scene; the game adds one to any other map that lacks it,
## because boxes can be put down anywhere. On the store map, paid orders are delivered
## when it loads (until the clock exists in Milestone 5) and new boxes are given a spot
## by the delivery door (StoreFloor's delivery cells); after that a box stays wherever
## the player put it down, on whatever map, saved in InventoryManager. Boxes in the
## player's hotbar have no node anywhere.
## y_sort_enabled so the boxes sort with the player and furniture around them.

const BOX_SCENE := preload("res://scenes/store/delivery_box.tscn")


func _ready() -> void:
	y_sort_enabled = true
	if _map_id() == InventoryManager.BOX_HOME_MAP:
		StoreManager.deliver_pending()
	InventoryManager.box_added.connect(func(_id: String) -> void: _sync())
	InventoryManager.box_removed.connect(_remove_box)
	InventoryManager.hotbar_changed.connect(_sync)
	# Furniture finishes placing itself during this frame; lay boxes out after it.
	_sync.call_deferred()


func get_box_node(box_id: String) -> DeliveryBox:
	return get_node_or_null(box_id) as DeliveryBox


## Adds, moves and removes box nodes to match InventoryManager.
func _sync() -> void:
	if not is_inside_tree():
		return
	var floor: StoreFloor = null
	var here := _map_id()
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.is_box_held(box_id) or InventoryManager.get_box_map(box_id) != here:
			_remove_box(box_id)
			continue
		var pos: Variant = InventoryManager.get_box_position(box_id)
		if not (pos is Vector2):
			if floor == null:
				floor = StoreFloor.for_map(_map())
			var c := floor.free_delivery_cell() if floor else Vector2i(-1, -1)
			pos = StoreFloor.box_position(c) if c.x >= 0 else global_position
			InventoryManager.set_box_position(box_id, pos)
		var box := get_box_node(box_id)
		if box == null or box.is_queued_for_deletion():
			box = BOX_SCENE.instantiate() as DeliveryBox
			box.name = box_id
			box.fixture_id = box_id
			add_child(box)
		box.global_position = pos


func _remove_box(box_id: String) -> void:
	var node := get_node_or_null(box_id)
	if node != null:
		remove_child(node)
		node.queue_free()


func _map_id() -> String:
	var map := _map()
	return map.map_id if map else ""


func _map() -> GameMap:
	var node := get_parent()
	while node != null and not (node is GameMap):
		node = node.get_parent()
	return node as GameMap
