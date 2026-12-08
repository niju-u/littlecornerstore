class_name FurniturePlacer
extends Node
## Furniture placement mode (CLAUDE.md section 4B). Started from a fixture's Move option:
## a ghost of the fixture snaps to the tile grid, green where it can go and red where it
## can't (StoreFloor says why). The player walks around carrying it (user request,
## 2026-12-07): the ghost sits on the tiles in front of them. Moving the mouse puts the
## ghost under the cursor instead, until the player walks again. R turns fixtures that
## have side-facing art, E or a left click places it, Esc or a right click cancels.
## Placing only records the new tile and facing in StoreManager; the fixture moves itself
## and keeps its contents, categories and name, which live in InventoryManager.

signal finished(placed: bool)

const SFX := {
	"lift": preload("res://assets/audio/sfx/furniture_lift.wav"),
	"place": preload("res://assets/audio/sfx/furniture_place.wav"),
	"deny": preload("res://assets/audio/sfx/deny.wav"),
	"turn": preload("res://assets/audio/sfx/select.wav"),
}
const HINT := "Walk to carry it   R: turn   E: place   Esc: cancel"

@export var world_path: NodePath
@export var hint_path: NodePath

var furniture: Furniture
var cell: Vector2i
var facing: String = "front"
## Why the current spot is refused ("" = it can go here).
var reason: String = ""

var _floor: StoreFloor
var _player_ref: WeakRef
var _preview: PlacementPreview
## True while the ghost follows the player (false after the mouse moves it).
var _follow_player: bool = true
var _last_player_pos: Vector2
var _last_player_facing: String = ""

@onready var world: Node2D = get_node_or_null(world_path)
@onready var hint: Label = get_node_or_null(hint_path)
@onready var sfx_player := AudioStreamPlayer.new()


func _ready() -> void:
	add_child(sfx_player)
	if hint:
		hint.hide()


func is_active() -> bool:
	return furniture != null


## Enters placement mode for a fixture on the given map. False when it can't be moved here.
func start(target: Furniture, map: GameMap, player: Node2D) -> bool:
	if is_active() or target == null:
		return false
	_floor = StoreFloor.for_map(map)
	if _floor == null:
		return false
	furniture = target
	cell = target.cell
	facing = target.facing
	_player_ref = weakref(player)
	_follow_player = true
	_last_player_pos = player.global_position if player else Vector2.ZERO
	_last_player_facing = str(player.get("facing")) if player else ""
	(furniture.get_parent() as CanvasItem).modulate.a = 0.35
	_preview = PlacementPreview.new()
	_preview.z_index = 50
	(world if world else map).add_child(_preview)
	_play("lift")
	_update()
	return true


## Places the fixture if the spot is valid. Returns true when it was placed.
func confirm() -> bool:
	if not is_active():
		return false
	_update()
	if reason != "":
		_play("deny")
		_show_hint()
		return false
	StoreManager.set_furniture_placement(furniture.get_furniture_id(), cell, facing)
	_play("place")
	_end(true)
	return true


func cancel() -> void:
	if is_active():
		_end(false)


## Moves the ghost by whole tiles, keeping the footprint on the map.
func move_by(step: Vector2i) -> void:
	move_to(cell + step)


func move_to(new_cell: Vector2i) -> void:
	if not is_active():
		return
	var size := furniture.get_size(facing)
	cell = new_cell.clamp(Vector2i.ZERO, _floor.map_size - size)
	_update()


## Turns the fixture to its next facing (fixtures without side art stay front).
func turn() -> void:
	if not is_active():
		return
	var next := furniture.next_facing(facing)
	if next == facing:
		_play("deny")
		reason = "This one can only face the front."
		_show_hint()
		return
	facing = next
	_play("turn")
	move_to(cell)


## The tiles in front of a player for a fixture of this size: the ghost's top-left cell.
static func cell_in_front(player_pos: Vector2, player_facing: String, size: Vector2i) -> Vector2i:
	var pc := StoreFloor.cell_at(player_pos)
	match player_facing:
		"up":
			return Vector2i(pc.x - size.x / 2, pc.y - size.y)
		"left":
			return Vector2i(pc.x - size.x, pc.y - (size.y - 1))
		"right":
			return Vector2i(pc.x + 1, pc.y - (size.y - 1))
	return Vector2i(pc.x - size.x / 2, pc.y + 1)


## Keeps the ghost in front of the player as they walk.
func _physics_process(_delta: float) -> void:
	if not is_active():
		return
	var player: Node2D = _player_ref.get_ref() if _player_ref else null
	if player == null:
		return
	var moved := player.global_position.distance_to(_last_player_pos) > 0.5
	var turned := str(player.get("facing")) != _last_player_facing
	_last_player_pos = player.global_position
	_last_player_facing = str(player.get("facing"))
	if moved or turned:
		_follow_player = true
		var size := furniture.get_size(facing)
		cell = cell_in_front(player.global_position, _last_player_facing, size).clamp(Vector2i.ZERO, _floor.map_size - size)
		_update()


func _input(event: InputEvent) -> void:
	if not is_active():
		return
	var handled := true
	if event.is_action_pressed("pause"):
		cancel()
	elif event.is_action_pressed("interact"):
		confirm()
	elif event.is_action_pressed("rotate"):
		turn()
	elif event is InputEventMouseMotion and _preview:
		_follow_player = false
		handled = false
		var size := furniture.get_size(facing)
		var mouse := _preview.get_global_mouse_position()
		move_to(StoreFloor.cell_at(mouse) - Vector2i(size.x / 2, size.y - 1))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			confirm()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			cancel()
		else:
			handled = false
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _update() -> void:
	var avoid: Array[Rect2] = []
	var player: Node2D = _player_ref.get_ref() if _player_ref else null
	if player:
		avoid.append(Rect2(player.global_position + Vector2(-6, -6), Vector2(12, 6)))
	reason = _floor.check(furniture, cell, facing, avoid)
	if _preview:
		_preview.show_at(furniture, cell, facing, reason == "")
	_show_hint()


func _show_hint() -> void:
	if hint == null:
		return
	hint.text = HINT if reason == "" else reason
	hint.show()


func _end(placed: bool) -> void:
	(furniture.get_parent() as CanvasItem).modulate.a = 1.0
	furniture = null
	_floor = null
	if _preview:
		_preview.queue_free()
		_preview = null
	if hint:
		hint.hide()
	finished.emit(placed)


func _play(sound: String) -> void:
	if is_inside_tree() and SFX.has(sound):
		sfx_player.stream = SFX[sound]
		sfx_player.play()
