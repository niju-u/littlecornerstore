class_name Furniture
extends Node
## Makes a store fixture movable (CLAUDE.md section 4B). A child of the fixture's root
## (the StaticBody2D whose origin is its base). It places the root on the tile grid
## from StoreManager's saved layout, turns it (side-facing sprite, collision and
## interaction zone) and answers footprint questions for StoreFloor and the placer.
##
## The furniture id is the fixture's InventoryManager id (its Shelf / Rack child's
## fixture_id), so the contents, categories and shelf name stay with it wherever it goes.

const DATA_PATH := "res://data/store/furniture.json"
const TILE := 16

## Key into data/store/furniture.json "kinds".
@export var kind: String = ""

var cell: Vector2i = Vector2i.ZERO
var facing: String = "front"

var _front := {}  # the scene's own (front-facing) sprite and interaction setup

static var _data: Dictionary = {}


static func get_kinds() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
		_data = parsed if parsed is Dictionary else {"kinds": {}}
	return _data.get("kinds", {})


func _ready() -> void:
	add_to_group("furniture")
	_capture_front()
	var root := get_parent() as Node2D
	var placement := StoreManager.get_furniture_placement(get_furniture_id())
	if placement.is_empty():
		var size := get_size("front")
		cell = Vector2i(roundi(root.position.x / TILE - size.x / 2.0), roundi(root.position.y / TILE) - size.y)
		facing = "front"
	else:
		cell = placement["cell"]
		facing = placement["facing"] if can_face(placement["facing"]) else "front"
	apply()
	StoreManager.furniture_moved.connect(_on_furniture_moved)
	InventoryManager.shelf_category_changed.connect(_on_category_changed)


func get_info() -> Dictionary:
	return get_kinds().get(kind, {})


## Categories the player may pick for this fixture when putting it down (section 4B).
## Fewer than two means there is nothing to choose.
func get_category_options() -> Array[String]:
	var out: Array[String] = []
	for c: Variant in get_info().get("category_options", []):
		if ProductDatabase.has_category(str(c)):
			out.append(str(c))
	return out


## The sign frame for the shelf's chosen category, or -1 to keep the scene's own.
func _sign_frame() -> int:
	var frames: Dictionary = get_info().get("sign_frames", {})
	var category := InventoryManager.get_shelf_category(get_furniture_id())
	return int(frames.get(category, -1)) if category != "" else -1


func get_container() -> ProductContainer:
	for child in get_parent().get_children():
		if child is ProductContainer:
			return child
	return null


func get_furniture_id() -> String:
	var container := get_container()
	return container.fixture_id if container else ""


## Player-facing name: the shelf's display name, or the storage rack's.
func get_display_name() -> String:
	var id := get_furniture_id()
	match InventoryManager.get_kind(id):
		InventoryManager.KIND_SHELF:
			return InventoryManager.get_shelf_name(id)
		InventoryManager.KIND_STORAGE:
			return InventoryManager.get_storage_name(id)
	return str(get_info().get("name", "it"))


func get_facings() -> Array:
	return get_info().get("facings", ["front"])


func can_face(f: String) -> bool:
	return get_facings().has(f)


## The facing after f when the player turns the fixture (R).
func next_facing(f: String) -> String:
	var facings := get_facings()
	return facings[(facings.find(f) + 1) % facings.size()]


## Footprint size in tiles for a facing: turned fixtures swap width and depth.
func get_size(f: String) -> Vector2i:
	var s: Array = get_info().get("size", [1, 1])
	var size := Vector2i(int(s[0]), int(s[1]))
	return size if f == "front" else Vector2i(size.y, size.x)


func footprint(at_cell: Vector2i = cell, f: String = facing) -> Rect2i:
	return Rect2i(at_cell, get_size(f))


## The fixture's base (bottom-centre of the footprint) in map pixels.
func base_position(at_cell: Vector2i = cell, f: String = facing) -> Vector2:
	var size := get_size(f)
	return Vector2((at_cell.x + size.x / 2.0) * TILE, (at_cell.y + size.y) * TILE)


## Cells a person stands on to use the fixture (in front of its product side).
func access_cells(at_cell: Vector2i = cell, f: String = facing) -> Array[Vector2i]:
	var size := get_size(f)
	var cells: Array[Vector2i] = []
	match f:
		"right":
			for y in size.y:
				cells.append(Vector2i(at_cell.x + size.x, at_cell.y + y))
		"left":
			for y in size.y:
				cells.append(Vector2i(at_cell.x - 1, at_cell.y + y))
		_:
			for x in size.x:
				cells.append(Vector2i(at_cell.x + x, at_cell.y + size.y))
	return cells


## How the sprite looks for a facing: {texture, hframes, frame, offset, flip}.
func get_sprite_look(f: String) -> Dictionary:
	if f == "front" or not get_info().has("side"):
		return _front["sprite"]
	var side: Dictionary = get_info()["side"]
	var look: Dictionary = _front["sprite"].duplicate()
	look["texture"] = load(str(side["texture"]))
	look["hframes"] = int(side.get("hframes", 1))
	look["offset"] = _vec(side["offset"])
	look["flip"] = f == "left"
	return look


## Moves the root to the current cell and swaps sprite, collision and interaction zone.
func apply() -> void:
	var root := get_parent() as Node2D
	root.position = base_position()
	var size_px := Vector2(get_size(facing) * TILE)
	var collision := root.get_node_or_null("Collision") as CollisionShape2D
	if collision:
		var body := RectangleShape2D.new()
		body.size = size_px - Vector2(2, 4)
		collision.shape = body
		collision.position = Vector2(0, -body.size.y / 2.0)
	var sprite := root.get_node_or_null("Sprite") as Sprite2D
	if sprite:
		var look := get_sprite_look(facing)
		sprite.texture = look["texture"]
		sprite.hframes = look["hframes"]
		var frame := _sign_frame()
		sprite.frame = clampi(frame if frame >= 0 else int(look["frame"]), 0, sprite.hframes - 1)
		sprite.offset = look["offset"]
		sprite.flip_h = look["flip"]
	var container := get_container()
	if container:
		var zone_pos: Vector2 = _front["zone_pos"]
		var zone_size: Vector2 = _front["zone_size"]
		var prompt: Vector2 = _front["prompt_offset"]
		if facing != "front" and get_info().has("side"):
			var side: Dictionary = get_info()["side"]
			var mirror := -1.0 if facing == "left" else 1.0
			zone_pos = _vec(side["interact_pos"]) * Vector2(mirror, 1)
			zone_size = _vec(side["interact_size"])
			prompt = _vec(side["prompt_offset"]) * Vector2(mirror, 1)
		container.position = zone_pos
		container.prompt_offset = prompt
		var shape_node := container.get_node_or_null("Shape") as CollisionShape2D
		if shape_node:
			var zone := RectangleShape2D.new()
			zone.size = zone_size
			shape_node.shape = zone
		container.refresh()


func _capture_front() -> void:
	var root := get_parent()
	var sprite := root.get_node_or_null("Sprite") as Sprite2D
	_front["sprite"] = {
		"texture": sprite.texture if sprite else null,
		"hframes": sprite.hframes if sprite else 1,
		"frame": sprite.frame if sprite else 0,
		"offset": sprite.offset if sprite else Vector2.ZERO,
		"flip": false,
	}
	if root.get("variant") != null and sprite:
		_front["sprite"]["frame"] = int(root.get("variant"))
	var container := get_container()
	_front["zone_pos"] = container.position if container else Vector2.ZERO
	_front["prompt_offset"] = container.prompt_offset if container else Vector2.ZERO
	var shape_node := container.get_node_or_null("Shape") as CollisionShape2D if container else null
	var rect := shape_node.shape as RectangleShape2D if shape_node else null
	_front["zone_size"] = rect.size if rect else Vector2(16, 16)


func _on_furniture_moved(furniture_id: String) -> void:
	if furniture_id != get_furniture_id():
		return
	var placement := StoreManager.get_furniture_placement(furniture_id)
	cell = placement["cell"]
	facing = placement["facing"] if can_face(placement["facing"]) else "front"
	apply()


func _on_category_changed(shelf_id: String) -> void:
	if shelf_id == get_furniture_id():
		apply()


static func _vec(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))
