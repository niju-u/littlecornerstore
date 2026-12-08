extends Sprite2D
## What the player holds (CLAUDE.md section 4B): the selected hotbar slot. A whole
## delivery box shows as a box with its product's icon on the label; a loose stack shows
## the product itself; an empty slot leaves the hands empty. Follows the player's facing
## and bobs while walking.

const OFFSETS := {"down": Vector2(0, -15), "up": Vector2(0, -19), "left": Vector2(-7, -16), "right": Vector2(7, -16)}
const BOX_TEXTURE := preload("res://assets/store/delivery_box.png")
const FLATPACK_TEXTURE := preload("res://assets/store/flatpack_box.png")

var _time: float = 0.0
var _icon := Sprite2D.new()
@onready var player: Player = get_parent() as Player


func _ready() -> void:
	add_child(_icon)
	InventoryManager.hotbar_changed.connect(refresh)
	InventoryManager.stock_moved.connect(_on_stock_moved)
	refresh()


## "box", "item" or "" (tests and the stocking animation read this).
func get_held_kind() -> String:
	if not visible:
		return ""
	return "box" if texture == BOX_TEXTURE or texture == FLATPACK_TEXTURE else "item"


func refresh() -> void:
	var hand := InventoryManager.get_selected_hand()
	if str(hand.get("flatpack", "")) != "":
		texture = FLATPACK_TEXTURE
		hframes = 1
		frame = 0
		offset = Vector2(0, 2)
		_icon.visible = false
		visible = true
	elif hand["box"] != "":
		texture = BOX_TEXTURE
		hframes = 2
		frame = 1 if InventoryManager.is_box_open(hand["box"]) else 0
		offset = Vector2(0, 2)
		_icon.texture = ProductDatabase.get_icon(hand["product"]) if hand["product"] != "" else null
		_icon.scale = Vector2(0.5, 0.5)
		_icon.position = Vector2(-3.5, 7)
		_icon.visible = _icon.texture != null
		visible = true
	elif int(hand["qty"]) > 0:
		texture = ProductDatabase.get_icon(hand["product"])
		hframes = 1
		frame = 0
		offset = Vector2.ZERO
		_icon.visible = false
		visible = texture != null
	else:
		visible = false


## A quick "reach" when one item goes between the player's hands and a shelf, either
## way (E stocks, F takes; section 4B).
func _on_stock_moved(from_id: String, to_id: String, _product_id: String, _qty: int) -> void:
	if not visible:
		return
	var held := InventoryManager.held_location()
	var stocking := InventoryManager.get_kind(to_id) == InventoryManager.KIND_SHELF and from_id == held
	var taking := InventoryManager.get_kind(from_id) == InventoryManager.KIND_SHELF and to_id == held
	if not stocking and not taking:
		return
	var tween := create_tween()
	scale = Vector2(1.2, 0.85)
	tween.tween_property(self, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not visible or player == null:
		return
	_time += delta
	var bob := 1.0 if player.is_walking and fmod(_time * 8.0, TAU) < PI else 0.0
	position = OFFSETS.get(player.facing, OFFSETS["down"]) + Vector2(0, bob)
	# Drawn before the body sprite (behind it) when walking away from the camera.
	var body := player.sprite
	var behind := player.facing == "up"
	if behind != (get_index() < body.get_index()):
		player.move_child(self, body.get_index() if behind else body.get_index() + 1)
