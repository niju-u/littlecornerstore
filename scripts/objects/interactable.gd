class_name Interactable
extends Area2D
## Reusable interaction component. Add as a child (with a CollisionShape2D) to any object.
##
## In Milestone 1 interactions show text messages. Later systems (dialogue, shops,
## doors to interiors) connect to the `interacted` signal or extend this class.

signal interacted(interactor: Node)

## Physics layer 3 ("interactable"), see Project Settings > Layer Names.
const INTERACTABLE_LAYER_BIT := 1 << 2

## Verb shown in the on-screen prompt, e.g. "Check", "Open", "Read".
@export var prompt_text: String = "Check"
## Lines shown every time (after the first time, if first_time_messages is set).
@export var messages: PackedStringArray = []
## Who is talking, shown on a nameplate above the conversation box ("" for none).
@export var speaker: String = ""
## Lines shown only on the first interaction. Requires seen_flag.
@export var first_time_messages: PackedStringArray = []
## GameState flag set after interacting; persists through saves.
@export var seen_flag: String = ""
## Where the prompt floats, relative to this node.
@export var prompt_offset: Vector2 = Vector2(0, -28)
@export var enabled: bool = true


func _ready() -> void:
	collision_layer = INTERACTABLE_LAYER_BIT
	collision_mask = 0
	monitoring = false
	monitorable = true


## The lines this object would show right now.
func get_lines() -> PackedStringArray:
	if not first_time_messages.is_empty() and seen_flag != "" and not GameState.get_flag(seen_flag):
		return first_time_messages
	return messages


## Performs the interaction and returns the lines to display.
func interact(interactor: Node) -> PackedStringArray:
	var lines := get_lines()
	if seen_flag != "":
		GameState.set_flag(seen_flag, true)
	interacted.emit(interactor)
	return lines


## Optional name shown above the prompt (e.g. a shelf's display name). "" = none.
func get_prompt_title() -> String:
	return ""


## Verb for the F key shown beside the main prompt (e.g. "Open" on a box). "" = none.
## The key shown before the secondary prompt: "F", or "Hold E" for hold actions.
func get_secondary_key() -> String:
	return "F"


func get_secondary_prompt() -> String:
	return ""


## Verb for the E key right now; most objects always say prompt_text.
func get_prompt_text() -> String:
	return prompt_text


func get_prompt_position() -> Vector2:
	return global_position + prompt_offset
