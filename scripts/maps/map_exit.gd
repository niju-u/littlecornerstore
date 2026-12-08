class_name MapExit
extends Area2D
## Walk-in trigger that moves the player to another map: interior doorways and
## the edges of outdoor maps. Needs a CollisionShape2D child.
## The game connects to `player_entered` when the map loads.

signal player_entered(exit: MapExit)

## Physics layer 2 ("player").
const PLAYER_LAYER_BIT := 1 << 1

@export var target_map: String = ""
@export var target_spawn: String = ""
## A lock id from data/maps/world.json; the builder copies it from the connection.
## While locked, the game shows the lock's message instead of changing maps.
@export var lock_id: String = ""


func _ready() -> void:
	collision_layer = 0
	collision_mask = PLAYER_LAYER_BIT
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Player and target_map != "":
		player_entered.emit(self)
