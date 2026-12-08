extends StaticBody2D
## A standing NPC with a two-frame breathing idle. Used for shopkeepers until the NPC
## and schedule systems arrive (Milestones 5 and 7).
##
## The sprite uses the character grid shared with the player (6 x 4 frames of 32x48:
## columns 0-1 idle, 2-5 walk; rows down, up, left, right). The idle plays the two idle
## columns of the row the NPC faces.

const ROWS := {"down": 0, "up": 1, "left": 2, "right": 3}

@export var frame_time := 0.7
@export_enum("down", "up", "left", "right") var facing := "down"

var _time := 0.0
var _idle := 0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	_show()


func _process(delta: float) -> void:
	_time += delta
	if _time >= frame_time:
		_time = 0.0
		_idle = 1 - _idle
		_show()


func _show() -> void:
	sprite.frame = int(ROWS.get(facing, 0)) * sprite.hframes + _idle
