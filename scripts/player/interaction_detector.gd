class_name InteractionDetector
extends Area2D
## Sits in front of the player and tracks the closest enabled Interactable.

signal target_changed(target: Interactable)

## Offsets from the player's feet for each facing direction.
const FACING_OFFSETS := {
	Vector2.DOWN: Vector2(0, 8),
	Vector2.UP: Vector2(0, -14),
	Vector2.LEFT: Vector2(-12, -5),
	Vector2.RIGHT: Vector2(12, -5),
}

var current_target: Interactable = null


func _ready() -> void:
	collision_layer = 0
	collision_mask = Interactable.INTERACTABLE_LAYER_BIT
	monitoring = true
	monitorable = false


func _physics_process(_delta: float) -> void:
	refresh_target()


func set_facing_vector(direction: Vector2) -> void:
	position = FACING_OFFSETS.get(direction, Vector2.ZERO)


## Recomputes the closest interactable; emits target_changed when it differs.
func refresh_target() -> void:
	var best: Interactable = null
	var best_distance := INF
	for area in get_overlapping_areas():
		var candidate := area as Interactable
		if candidate == null or not candidate.enabled:
			continue
		var distance := candidate.global_position.distance_squared_to(global_position)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	if best != current_target:
		current_target = best
		target_changed.emit(best)
