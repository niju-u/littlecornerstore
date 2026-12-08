class_name StoreFloor
extends RefCounted
## Placement rules for moving store furniture (CLAUDE.md section 4B), on the 16 px tile
## grid of one map. Built from the live map: walls (tiles with collision) and fixed props
## (static bodies that aren't movable furniture, such as the counter) block cells, the
## map's floor rules keep the entrance and doorways clear, and every fixture's front plus
## each "must_reach" spot (the counter, the order computer...) has to stay reachable on
## foot from the entrance.
##
## check() returns a player-facing reason, or "" when the spot is fine. It never moves
## anything; the placer stores the result in StoreManager.
##
## Every map has a floor for putting boxes down (walls, fixed props and exits block it);
## only maps with floor rules (the store) allow moving furniture.

const TILE := 16
## Floor rules per map: the "floor" section of these files.
const RULE_FILES := {"corner_stop": "res://data/store/corner_stop_fixtures.json"}

var map_size: Vector2i
var _blocked: Dictionary = {}  # Vector2i -> true: walls and fixed props
var _no_place: Dictionary = {}
var _entrance: Array[Vector2i] = []
var _must_reach: Array[Dictionary] = []  # {"name", "cells": Array[Vector2i]}
var _furniture: Array[Furniture] = []
var _delivery_cells: Array[Vector2i] = []
var _map_id: String = ""


static func has_rules(map_id: String) -> bool:
	return RULE_FILES.has(map_id)


## Reads a map's walls, fixed props and furniture. Null when the map has no floor rules
## (furniture can only be moved inside the store).
static func for_map(map: GameMap) -> StoreFloor:
	if map == null or not has_rules(map.map_id):
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(RULE_FILES[map.map_id]))
	if not (parsed is Dictionary) or not (parsed.get("floor") is Dictionary):
		return null
	var floor := StoreFloor.new()
	floor._read_rules(parsed["floor"])
	floor._read_map(map)
	return floor


## The floor of any map, for putting boxes down: the store's rules where it has them,
## otherwise just its walls, fixed props and exits. Null only without a map.
static func boxes_for_map(map: GameMap) -> StoreFloor:
	if map == null:
		return null
	var floor := for_map(map)
	if floor == null:
		floor = StoreFloor.new()
		floor._read_map(map)
	return floor


func is_blocked(c: Vector2i) -> bool:
	return _blocked.has(c) or not Rect2i(Vector2i.ZERO, map_size).has_point(c)


func get_furniture() -> Array[Furniture]:
	return _furniture


## Why furniture can't go to cell/facing ("" = it can). avoid = pixel rects that must stay
## clear, such as the player standing there.
func check(furniture: Furniture, cell: Vector2i, facing: String, avoid: Array[Rect2] = []) -> String:
	if not furniture.can_face(facing):
		return "It can't face that way."
	var rect := furniture.footprint(cell, facing)
	for c in _cells(rect):
		if is_blocked(c):
			return "It doesn't fit there."
		if _no_place.has(c):
			return "This spot has to stay clear."
	for other in _furniture:
		if other != furniture and other.footprint().intersects(rect):
			return "Something is already there."
	for c in _cells(rect):
		if box_at(c) != "":
			return "Move the boxes out of the way first."
	var rect_px := Rect2(Vector2(rect.position * TILE), Vector2(rect.size * TILE))
	for r in avoid:
		if r.intersects(rect_px):
			return "You're standing there."
	# Nothing may cut off the way from the entrance.
	var occupied := _blocked.duplicate()
	for other in _furniture:
		for c in _cells(rect if other == furniture else other.footprint()):
			occupied[c] = true
	var reached := _flood(occupied)
	for group in _must_reach:
		if not _any_reached(group["cells"], reached):
			return "That would block the way to %s." % group["name"]
	if not _any_reached(furniture.access_cells(cell, facing), reached):
		return "You couldn't reach its front there."
	for other in _furniture:
		if other != furniture and not _any_reached(other.access_cells(), reached):
			return "That would block the way to %s." % other.get_display_name()
	return ""


## Cells reachable on foot from the entrance with the current furniture in place.
func reachable_now() -> Dictionary:
	var occupied := _blocked.duplicate()
	for other in _furniture:
		for c in _cells(other.footprint()):
			occupied[c] = true
	return _flood(occupied)


# ================================================================ boxes on the floor
## Where a box standing on a cell is drawn: the cell's bottom centre (its base).
static func box_position(c: Vector2i) -> Vector2:
	return Vector2(c.x * TILE + TILE / 2.0, c.y * TILE + TILE - 2)


## The cell a box at a base position stands on.
static func box_cell(pos: Vector2) -> Vector2i:
	return cell_at(pos - Vector2(0, 1))


## Id of a box on the floor at a cell ("" = none). ignore skips one box.
func box_at(c: Vector2i, ignore: String = "") -> String:
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if box_id == ignore or InventoryManager.is_box_held(box_id) or InventoryManager.get_box_map(box_id) != _map_id:
			continue
		var pos: Variant = InventoryManager.get_box_position(box_id)
		if pos is Vector2 and box_cell(pos) == c:
			return box_id
	return ""


## Why a box can't be put down on a cell ("" = it can).
func box_refusal(c: Vector2i, ignore: String = "") -> String:
	if is_blocked(c):
		return "There's no room to put it down here."
	if _no_place.has(c):
		return "This spot has to stay clear."
	for f in _furniture:
		if f.footprint().has_point(c):
			return "There's no room to put it down here."
	if box_at(c, ignore) != "":
		return "There's already a box there."
	return ""


## Where the next delivery is left: the first free delivery cell, else any free cell
## reachable from the entrance; Vector2i(-1, -1) when the floor is completely full.
func free_delivery_cell() -> Vector2i:
	for c in _delivery_cells:
		if box_refusal(c) == "":
			return c
	var reached := reachable_now()
	for c: Vector2i in reached:
		if box_refusal(c) == "":
			return c
	return Vector2i(-1, -1)


## Map cell under a pixel position.
static func cell_at(pos: Vector2) -> Vector2i:
	return Vector2i(floori(pos.x / TILE), floori(pos.y / TILE))


func _read_rules(rules: Dictionary) -> void:
	for c: Array in rules.get("entrance", []):
		_entrance.append(Vector2i(int(c[0]), int(c[1])))
	for c: Array in rules.get("no_place", []):
		_no_place[Vector2i(int(c[0]), int(c[1]))] = true
	for c: Array in rules.get("delivery_cells", []):
		_delivery_cells.append(Vector2i(int(c[0]), int(c[1])))
	for group: Dictionary in rules.get("must_reach", []):
		var cells: Array[Vector2i] = []
		for c: Array in group.get("cells", []):
			cells.append(Vector2i(int(c[0]), int(c[1])))
		_must_reach.append({"name": str(group.get("name", "the counter")), "cells": cells})


func _read_map(map: GameMap) -> void:
	map_size = map.map_size_tiles
	_map_id = map.map_id
	for exit in map.get_exits():
		for shape_node: Node in exit.get_children():
			var shape := shape_node as CollisionShape2D
			if shape == null or not (shape.shape is RectangleShape2D):
				continue
			var exit_size: Vector2 = (shape.shape as RectangleShape2D).size
			var er := Rect2(shape.global_position - exit_size / 2.0, exit_size).grow(-0.5)
			for y in range(floori(er.position.y / TILE), floori(er.end.y / TILE) + 1):
				for x in range(floori(er.position.x / TILE), floori(er.end.x / TILE) + 1):
					_no_place[Vector2i(x, y)] = true
	for layer: Node in map.find_children("*", "TileMapLayer", true, false):
		var tiles := layer as TileMapLayer
		if not tiles.collision_enabled:
			continue
		for c in tiles.get_used_cells():
			var data := tiles.get_cell_tile_data(c)
			if data != null and tiles.tile_set.get_physics_layers_count() > 0 and data.get_collision_polygons_count(0) > 0:
				_blocked[c] = true
	for node: Node in map.find_children("*", "Furniture", true, false):
		_furniture.append(node as Furniture)
	for node: Node in map.find_children("*", "StaticBody2D", true, false):
		# Boxes are solid but move around: they are checked live (box_at), not as walls.
		if node.name == "Boundaries" or node.get_node_or_null("Furniture") is Furniture or node.get_parent() is DeliveryBox:
			continue
		for shape_node: Node in node.get_children():
			var shape := shape_node as CollisionShape2D
			if shape == null or shape.disabled or not (shape.shape is RectangleShape2D):
				continue
			var size: Vector2 = (shape.shape as RectangleShape2D).size
			var r := Rect2(shape.global_position - size / 2.0, size).grow(-0.5)
			for y in range(floori(r.position.y / TILE), floori(r.end.y / TILE) + 1):
				for x in range(floori(r.position.x / TILE), floori(r.end.x / TILE) + 1):
					_blocked[Vector2i(x, y)] = true


func _flood(occupied: Dictionary) -> Dictionary:
	var reached := {}
	var queue: Array[Vector2i] = []
	for c in _entrance:
		if not occupied.has(c):
			reached[c] = true
			queue.append(c)
	var bounds := Rect2i(Vector2i.ZERO, map_size)
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + step
			if bounds.has_point(n) and not occupied.has(n) and not reached.has(n):
				reached[n] = true
				queue.append(n)
	return reached


static func _any_reached(cells: Array[Vector2i], reached: Dictionary) -> bool:
	for c in cells:
		if reached.has(c):
			return true
	return false


static func _cells(rect: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			out.append(Vector2i(x, y))
	return out
