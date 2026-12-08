class_name MapDoor
extends Interactable
## A door the player uses by interacting (store doors, house doors).
##
## When target_map is set, the game shows this door's lines (if any), then moves
## the player to target_spawn on target_map. Without a target it behaves like a
## plain Interactable, e.g. a shop that is closed for now.
## Targets are usually set per map in the props JSON ("set": {"Door:target_map": ...}),
## so one building scene can lead to different interiors.

@export var target_map: String = ""
@export var target_spawn: String = ""
## A lock id from data/maps/world.json, set the same way as the targets.
@export var lock_id: String = ""


func leads_somewhere() -> bool:
	return target_map != ""
