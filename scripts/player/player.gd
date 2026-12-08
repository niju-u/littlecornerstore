class_name Player
extends CharacterBody2D
## The player character: strict four-direction movement, facing, animation and interaction.
##
## Movement uses "last pressed wins": holding Right then pressing Up walks up;
## releasing Up resumes walking right. There is never diagonal movement.
## The sprite sheet grid is shared with future layered sprites (Milestone 6):
## rows = direction (down, up, left, right), columns 0-1 idle, 2-5 walk.

signal interaction_requested(target: Interactable)
## E with nothing in front: the game puts a held box down there (section 4B).
signal ground_interaction_requested
signal facing_changed(facing: String)

const DIRECTION_VECTORS := {
	"down": Vector2.DOWN,
	"up": Vector2.UP,
	"left": Vector2.LEFT,
	"right": Vector2.RIGHT,
}
const ACTION_DIRECTIONS := {
	&"move_down": "down",
	&"move_up": "up",
	&"move_left": "left",
	&"move_right": "right",
}
const SHEET_ROWS := {"down": 0, "up": 1, "left": 2, "right": 3}
const SHEET_COLUMNS := 6
const IDLE_FRAMES: Array[int] = [0, 1]
const WALK_FRAMES: Array[int] = [2, 3, 4, 5]

@export var move_speed: float = 80.0
@export var idle_fps: float = 1.5
@export var walk_fps: float = 8.0

var facing: String = "down"
var is_walking: bool = false
var input_locked: bool = false:
	set = set_input_locked

var _held_actions: Array[StringName] = []
var _anim_time: float = 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var detector: InteractionDetector = $InteractionDetector
@onready var camera: Camera2D = $Camera


func _ready() -> void:
	detector.set_facing_vector(DIRECTION_VECTORS[facing])
	_update_frame()


func _physics_process(delta: float) -> void:
	_update_held_actions()
	var direction := get_input_direction()
	if direction != "":
		set_facing(direction)
		velocity = DIRECTION_VECTORS[direction] * move_speed
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	_set_walking(velocity != Vector2.ZERO)
	_anim_time += delta
	_update_frame()


func _unhandled_input(event: InputEvent) -> void:
	if input_locked:
		return
	if event.is_action_pressed("interact") and not event.is_echo():
		var target := detector.current_target
		get_viewport().set_input_as_handled()
		if target != null:
			interaction_requested.emit(target)
		else:
			ground_interaction_requested.emit()


## Returns the direction the player wants to walk in, or "" when standing still.
func get_input_direction() -> String:
	if input_locked or _held_actions.is_empty():
		return ""
	return ACTION_DIRECTIONS[_held_actions.back()]


func set_facing(new_facing: String) -> void:
	if not DIRECTION_VECTORS.has(new_facing) or new_facing == facing:
		return
	facing = new_facing
	if is_node_ready():
		detector.set_facing_vector(DIRECTION_VECTORS[facing])
		_update_frame()
	facing_changed.emit(facing)


func set_input_locked(value: bool) -> void:
	input_locked = value
	if value:
		velocity = Vector2.ZERO
		_set_walking(false)


## Limits the camera to the map so it never shows outside the world.
## A map smaller than the screen (a small interior) is centered instead,
## with the clear color around it.
func set_camera_limits(bounds: Rect2i) -> void:
	var view := Vector2i(Vector2(get_viewport_rect().size) / camera.zoom)
	var limits := bounds
	if bounds.size.x < view.x:
		limits.position.x = bounds.position.x - (view.x - bounds.size.x) / 2
		limits.size.x = view.x
	if bounds.size.y < view.y:
		limits.position.y = bounds.position.y - (view.y - bounds.size.y) / 2
		limits.size.y = view.y
	camera.limit_left = limits.position.x
	camera.limit_top = limits.position.y
	camera.limit_right = limits.end.x
	camera.limit_bottom = limits.end.y


## Call after teleporting the player so the camera doesn't glide across the map.
func snap_camera() -> void:
	camera.reset_smoothing()


func _update_held_actions() -> void:
	for action: StringName in ACTION_DIRECTIONS:
		var pressed := Input.is_action_pressed(action)
		var index := _held_actions.find(action)
		if pressed and index == -1:
			_held_actions.append(action)
		elif not pressed and index != -1:
			_held_actions.remove_at(index)


func _set_walking(value: bool) -> void:
	if value != is_walking:
		is_walking = value
		_anim_time = 0.0


func _update_frame() -> void:
	var frames := WALK_FRAMES if is_walking else IDLE_FRAMES
	var fps := walk_fps if is_walking else idle_fps
	var index := int(_anim_time * fps) % frames.size()
	sprite.frame = SHEET_ROWS[facing] * SHEET_COLUMNS + frames[index]
