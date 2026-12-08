class_name OpenSign
extends Interactable
## The Open/Close sign by Corner Stop's door (Milestone 4, user decision 2026-12-07).
## E flips it: opening starts the business day (customers come while it's open), closing
## ends the day and shows the daily report. Game does the flipping through
## EconomyManager; the sign only shows the state. Milestone 5's clock will later tie
## this to the 7 AM-10 PM opening hours.

@export var sprite_path: NodePath = ^"../Sprite"


func _ready() -> void:
	super()
	EconomyManager.store_opened.connect(func(_day: int) -> void: _refresh())
	EconomyManager.store_closed.connect(func(_report: Dictionary) -> void: _refresh())
	_refresh()


func get_prompt_text() -> String:
	return "Close the store" if EconomyManager.is_open else "Open the store"


func get_prompt_title() -> String:
	return "Day %d: %s" % [EconomyManager.day, "open" if EconomyManager.is_open else "closed"]


func _refresh() -> void:
	var sprite := get_node_or_null(sprite_path) as Sprite2D
	if sprite != null:
		sprite.frame = 1 if EconomyManager.is_open else 0
