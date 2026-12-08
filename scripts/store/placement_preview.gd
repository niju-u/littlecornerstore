class_name PlacementPreview
extends Node2D
## The ghost shown while placing furniture (CLAUDE.md section 4B): the fixture's sprite
## tinted green (valid) or red (invalid), its footprint outlined on the floor, and small
## marks on the tiles in front of it where a person would stand to use it.

const VALID := Color(0.45, 0.95, 0.55)
const INVALID := Color(1.0, 0.38, 0.32)

var valid: bool = true
var _rect := Rect2()
var _access: Array[Rect2] = []
var _sprite := Sprite2D.new()


func _ready() -> void:
	_sprite.centered = false
	add_child(_sprite)


func show_at(furniture: Furniture, cell: Vector2i, facing: String, is_valid: bool) -> void:
	valid = is_valid
	var size := furniture.get_size(facing)
	var base := furniture.base_position(cell, facing)
	_rect = Rect2(Vector2(cell * Furniture.TILE), Vector2(size * Furniture.TILE))
	_access.clear()
	for c in furniture.access_cells(cell, facing):
		_access.append(Rect2(Vector2(c * Furniture.TILE) + Vector2(5, 5), Vector2(6, 6)))
	var look := furniture.get_sprite_look(facing)
	_sprite.texture = look["texture"]
	_sprite.hframes = look["hframes"]
	_sprite.frame = clampi(int(look["frame"]), 0, _sprite.hframes - 1)
	_sprite.offset = look["offset"]
	_sprite.flip_h = look["flip"]
	_sprite.position = base
	_sprite.modulate = Color(VALID if valid else INVALID, 0.7)
	queue_redraw()


func _draw() -> void:
	var color := VALID if valid else INVALID
	draw_rect(_rect, Color(color, 0.25))
	draw_rect(_rect.grow(-0.5), Color(color, 0.9), false, 1.0)
	for r in _access:
		draw_rect(r, Color(color, 0.6))
