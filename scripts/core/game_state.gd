extends Node
## Autoload "GameState": the data of the current play session.
##
## Holds plain data only (no node references), so it stays independent of the
## scene tree and can be serialized by SaveManager. Gameplay scenes read from it
## when they load and write back to it before saving.
## Later milestones add their own managers with their own save sections instead
## of growing this script (see TECHNICAL_ARCHITECTURE.md).

signal session_started
signal session_ended
## Emitted by new_game() only (not on load), so other managers can reset to their starter state.
signal new_game_started
signal flag_changed(flag_id: String, value: Variant)

const DEFAULT_MAP_ID := "central_town"
const DEFAULT_SPAWN_ID := "start"
const DEFAULT_FACING := "up"
const VALID_FACINGS: Array[String] = ["down", "up", "left", "right"]

var player_name: String = "Newcomer"
var map_id: String = DEFAULT_MAP_ID
## Used to place the player when no exact position is known (new game, map change).
var spawn_id: String = DEFAULT_SPAWN_ID
var player_position: Vector2 = Vector2.ZERO
var has_player_position: bool = false
var player_facing: String = DEFAULT_FACING
var playtime_seconds: float = 0.0
## Story / interaction flags, e.g. "read_welcome_letter": true. Values must be JSON-safe.
var flags: Dictionary = {}
var is_session_active: bool = false


func _process(delta: float) -> void:
	# Pausable autoload: playtime stops automatically while the tree is paused.
	if is_session_active:
		playtime_seconds += delta


## Resets everything to a fresh new-game state and starts a session.
func new_game() -> void:
	_reset()
	new_game_started.emit()
	is_session_active = true
	session_started.emit()


## Ends the current session (e.g. returning to the main menu).
func end_session() -> void:
	if is_session_active:
		is_session_active = false
		session_ended.emit()


func set_flag(flag_id: String, value: Variant = true) -> void:
	if flags.get(flag_id) == value:
		return
	flags[flag_id] = value
	flag_changed.emit(flag_id, value)


func get_flag(flag_id: String, default_value: Variant = false) -> Variant:
	return flags.get(flag_id, default_value)


func set_player_location(new_map_id: String, position: Vector2, facing: String) -> void:
	map_id = new_map_id
	player_position = position
	has_player_position = true
	if facing in VALID_FACINGS:
		player_facing = facing


## Moves the player to a spawn point on another map (doors, exits).
## The exact position is unknown until the map loads, so the spawn is used.
func enter_map(new_map_id: String, new_spawn_id: String) -> void:
	map_id = new_map_id
	spawn_id = new_spawn_id
	has_player_position = false


## Serializes the session into JSON-safe data.
func to_dict() -> Dictionary:
	return {
		"player": {
			"name": player_name,
			"map_id": map_id,
			"spawn_id": spawn_id,
			"has_position": has_player_position,
			"position": {"x": player_position.x, "y": player_position.y},
			"facing": player_facing,
		},
		"playtime_seconds": playtime_seconds,
		"flags": flags.duplicate(true),
	}


## Restores the session from data produced by to_dict().
## Validates first; on invalid data nothing is changed and false is returned.
func from_dict(data: Dictionary) -> bool:
	var player: Variant = data.get("player")
	if not (player is Dictionary):
		return false
	var new_map_id: Variant = player.get("map_id")
	if not (new_map_id is String) or new_map_id.is_empty():
		return false
	var pos: Variant = player.get("position", {})
	if not (pos is Dictionary) or not _is_number(pos.get("x")) or not _is_number(pos.get("y")):
		return false
	var new_flags: Variant = data.get("flags", {})
	if not (new_flags is Dictionary):
		return false
	var new_playtime: Variant = data.get("playtime_seconds", 0.0)
	if not _is_number(new_playtime):
		return false

	_reset()
	player_name = str(player.get("name", player_name))
	map_id = new_map_id
	spawn_id = str(player.get("spawn_id", DEFAULT_SPAWN_ID))
	player_position = Vector2(float(pos.x), float(pos.y))
	has_player_position = bool(player.get("has_position", true))
	var facing := str(player.get("facing", DEFAULT_FACING))
	player_facing = facing if facing in VALID_FACINGS else DEFAULT_FACING
	playtime_seconds = maxf(0.0, float(new_playtime))
	flags = new_flags.duplicate(true)
	is_session_active = true
	session_started.emit()
	return true


func _reset() -> void:
	player_name = "Newcomer"
	map_id = DEFAULT_MAP_ID
	spawn_id = DEFAULT_SPAWN_ID
	player_position = Vector2.ZERO
	has_player_position = false
	player_facing = DEFAULT_FACING
	playtime_seconds = 0.0
	flags = {}


static func _is_number(value: Variant) -> bool:
	return value is float or value is int
