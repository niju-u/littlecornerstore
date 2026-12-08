@tool
extends StaticBody2D
## Lets one prop scene offer several looks from a horizontal sprite sheet
## (e.g. green tree / cherry blossom tree). Set `variant` per instance.

@export var variant: int = 0:
	set(value):
		variant = value
		_apply()


func _ready() -> void:
	_apply()


func _apply() -> void:
	var sprite := get_node_or_null("Sprite") as Sprite2D
	if sprite:
		sprite.frame = clampi(variant, 0, sprite.hframes * sprite.vframes - 1)
