class_name CarryingController
extends Node
## Carrying whole delivery boxes (CLAUDE.md section 4B). E on a box picks it up into the
## hotbar; E with nothing in front puts the box in the selected slot down on the tile in
## front of the player (or the nearest free tile), on any map, and flattens an empty one.
## While a box is selected, a small marker shows where it would go:
## green when the spot is free, red when it isn't. Box contents never change here; the
## box keeps its stock in InventoryManager wherever it is.

const SFX := {
	"pickup": preload("res://assets/audio/sfx/box_lift.wav"),
	"drop": preload("res://assets/audio/sfx/box_drop.wav"),
	"deny": preload("res://assets/audio/sfx/deny.wav"),
}
## How far in front of the player's feet a box is put down, per facing.
const DROP_OFFSETS := {"down": Vector2(0, 14), "up": Vector2(0, -18), "left": Vector2(-16, -4), "right": Vector2(16, -4)}
const LIFT_TIME := 0.12

## The game scene (map, player, toast, busy state).
@export var game_path: NodePath

var _marker: DropMarker
var _floor: StoreFloor
var _floor_map: GameMap
@onready var game: Node = get_node(game_path)
@onready var sfx_player := AudioStreamPlayer.new()


func _ready() -> void:
	add_child(sfx_player)


## Picks a floor box up into the hotbar. Returns false (and says why) when it can't.
func pick_up(box: DeliveryBox) -> bool:
	var reason := InventoryManager.can_pick_up_box(box.fixture_id)
	if reason != "":
		_refuse(reason)
		return false
	var from := box.global_position
	if InventoryManager.pick_up_box(box.fixture_id) < 0:
		_refuse("You can't pick that up.")
		return false
	_play("pickup")
	_fly_box(from, game.player.global_position + Vector2(0, -16))
	return true


## Where the selected box would go: {"cell", "reason"}; reason "" = free. {} when the
## selected slot holds no box. Tries the tile in front of the player first, then the
## tiles around them, so a box can go down almost anywhere. Boxes are solid, so never on
## the player.
func get_drop_spot() -> Dictionary:
	var hand := InventoryManager.get_selected_hand()
	var box_id := str(hand["box"])
	var flat := InventoryManager.is_flatpack(box_id) if box_id != "" else false
	if box_id == "" or (int(hand["qty"]) == 0 and not flat) or game.map == null or game.player == null:
		return {}
	var floor := _get_floor()
	if floor == null:
		return {}
	var feet: Vector2 = game.player.global_position
	var front := StoreFloor.cell_at(feet + DROP_OFFSETS.get(game.player.facing, DROP_OFFSETS["down"]))
	var own := StoreFloor.cell_at(feet - Vector2(0, 1))
	var first := ""
	for cell: Vector2i in [front] + _around(own):
		if cell == own:
			continue
		var reason := floor.box_refusal(cell, box_id)
		if reason == "" and not _cell_is_free(cell):
			reason = "There's no room to put it down here."
		if reason == "":
			return {"cell": cell, "reason": ""}
		if first == "":
			first = reason
	return {"cell": front, "reason": first}


## Puts the selected box down in front of the player. Returns true when it was put down.
func drop_selected() -> bool:
	var hand := InventoryManager.get_selected_hand()
	if hand["box"] == "":
		if int(hand["qty"]) > 0:
			_refuse("Only whole boxes can be put down. Stock loose items on a shelf or a rack.")
		return false
	if int(hand["qty"]) == 0 and not InventoryManager.is_flatpack(hand["box"]):
		InventoryManager.discard_empty_box(hand["box"])
		_play("drop")
		game.show_toast("You flatten the empty box for recycling.")
		return true
	var spot := get_drop_spot()
	if str(spot["reason"]) != "":
		_refuse(str(spot["reason"]))
		return false
	var pos := StoreFloor.box_position(spot["cell"])
	InventoryManager.put_down_box(hand["box"], pos, game.map.map_id)
	_play("drop")
	return true


func _physics_process(_delta: float) -> void:
	var spot: Dictionary = {} if game.is_busy() else get_drop_spot()
	var show := not spot.is_empty() and (spot["cell"] as Vector2i).x >= 0
	if show and _marker == null:
		_marker = DropMarker.new()
		_marker.z_index = 40
		game.world.add_child(_marker)
	if _marker:
		_marker.visible = show
		if show:
			var flat := InventoryManager.is_flatpack(InventoryManager.get_selected_hand()["box"])
			_marker.label = "E Set up shelf" if flat and StoreFloor.has_rules(game.map.map_id) else "E Put down"
			_marker.set_spot(spot["cell"], str(spot["reason"]) == "")


## The current map's floor rules, read once per map (walls and fixed props don't move;
## furniture and boxes are read live).
func _get_floor() -> StoreFloor:
	if _floor_map != game.map:
		_floor_map = game.map
		_floor = StoreFloor.boxes_for_map(game.map)
	return _floor


## The tiles around a tile: sides first, then corners.
static func _around(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP,
			Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		out.append(c + d)
	return out


## Physics check for the box's footprint on a tile: catches walls and props that the
## grid rules can't see (odd-shaped collisions on outdoor maps).
func _cell_is_free(c: Vector2i) -> bool:
	var space: PhysicsDirectSpaceState2D = game.world.get_world_2d().direct_space_state if game.world else null
	if space == null:
		return true
	var query := PhysicsShapeQueryParameters2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12, 8)
	query.shape = rect
	query.transform = Transform2D(0.0, StoreFloor.box_position(c) - Vector2(0, 4))
	query.collision_mask = 1
	query.collide_with_areas = false
	if not space.intersect_shape(query, 1).is_empty():
		return false
	# Boxes are solid: never put one down where it would trap the player.
	var box_rect := Rect2(StoreFloor.box_position(c) - Vector2(8, 8), Vector2(16, 8))
	var feet: Vector2 = game.player.global_position
	return not box_rect.intersects(Rect2(feet - Vector2(6, 6), Vector2(12, 6)))


func _refuse(reason: String) -> void:
	_play("deny")
	game.show_toast(reason)


func _fly_box(from: Vector2, to: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = preload("res://assets/store/delivery_box.png")
	sprite.hframes = 2
	sprite.offset = Vector2(0, -10)
	sprite.z_index = 20
	game.world.add_child(sprite)
	sprite.global_position = from
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "global_position", to, LIFT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "scale", Vector2(0.7, 0.7), LIFT_TIME)
	tween.tween_callback(sprite.queue_free)


func _play(sound: String) -> void:
	if is_inside_tree() and SFX.has(sound):
		sfx_player.stream = SFX[sound]
		sfx_player.play()


## Small floor marker for where a carried box would be put down.
class DropMarker extends Node2D:
	var label := "E Put down":
		set(value):
			if value != label:
				label = value
				queue_redraw()
	var _rect := Rect2()
	var _ok := true

	func set_spot(cell: Vector2i, ok: bool) -> void:
		var r := Rect2(Vector2(cell * StoreFloor.TILE) + Vector2(2, 4), Vector2(12, 10))
		if r != _rect or ok != _ok:
			_rect = r
			_ok = ok
			queue_redraw()

	func _draw() -> void:
		var color := PlacementPreview.VALID if _ok else PlacementPreview.INVALID
		draw_rect(_rect, Color(color, 0.22))
		draw_rect(_rect.grow(-0.5), Color(color, 0.85), false, 1.0)
		if _ok:
			var theme := ThemeDB.get_project_theme()
			var font: Font = theme.default_font if theme and theme.default_font else ThemeDB.fallback_font
			var text := label
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			var at := Vector2(_rect.get_center().x - w / 2.0, _rect.end.y + 8).round()
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, 2, Color(UiStyle.FILL, 0.95))
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UiStyle.TEXT)
