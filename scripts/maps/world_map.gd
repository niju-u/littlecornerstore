class_name WorldMap
extends RefCounted
## Hanamori's districts, named locations, connections and locks, read from
## data/maps/world.json (WORLD_MAP.md section 6). It is the single source for how
## maps join up: the map builder copies each connection's lock onto its exit, NPC
## schedules (Milestone 5) refer to location ids, and routes between maps come from a
## breadth-first search over the connections, so NPCs walk the roads the player does.

const WORLD_PATH := "res://data/maps/world.json"

static var _data: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _data.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(WORLD_PATH))
	if parsed is Dictionary:
		_data = parsed
	else:
		push_error("WorldMap: could not read %s" % WORLD_PATH)


static func get_districts() -> Dictionary:
	_ensure_loaded()
	return _data.get("districts", {})


## The district a map belongs to, or "" if none lists it.
static func get_district_of(map_id: String) -> String:
	var districts := get_districts()
	for district_id: String in districts:
		if map_id in districts[district_id].get("maps", []):
			return district_id
	return ""


static func get_location_ids() -> Array:
	_ensure_loaded()
	return _data.get("locations", {}).keys()


## {map, marker, kind, name}: marker is a spawn point in that map.
static func get_location(location_id: String) -> Dictionary:
	_ensure_loaded()
	return _data.get("locations", {}).get(location_id, {})


## Every connection: {from, exit, to, spawn, lock?}. `exit` names the MapExit or the
## door's building node in the `from` map.
static func get_connections() -> Array:
	_ensure_loaded()
	return _data.get("connections", [])


## The lock on the exit or door called exit_name in map_id, or "".
static func get_lock_for(map_id: String, exit_name: String) -> String:
	for c: Dictionary in get_connections():
		if c.get("from") == map_id and c.get("exit") == exit_name:
			return str(c.get("lock", ""))
	return ""


static func has_lock(lock_id: String) -> bool:
	_ensure_loaded()
	return _data.get("locks", {}).has(lock_id)


## Locked while the lock's GameState flag is unset. Unknown ids are never locked.
static func is_locked(lock_id: String) -> bool:
	if lock_id.is_empty() or not has_lock(lock_id):
		return false
	# Looked up at run time, so the map builder (run with --script, no autoloads) can use
	# this class too.
	var state := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameState")
	return state == null or not bool(state.get_flag(str(_data["locks"][lock_id]["flag"]), false))


static func get_lock_message(lock_id: String) -> String:
	_ensure_loaded()
	return str(_data.get("locks", {}).get(lock_id, {}).get("message", "It won't open."))


## The maps to walk through from one map to another, both included; [] if there is no
## way. Locked connections count only when include_locked is true.
static func get_route(from_map: String, to_map: String, include_locked := false) -> Array:
	if from_map == to_map:
		return [from_map]
	var previous := {from_map: ""}
	var queue: Array = [from_map]
	while not queue.is_empty():
		var current: String = queue.pop_front()
		for c: Dictionary in get_connections():
			if c.get("from") != current or previous.has(c.get("to")):
				continue
			if not include_locked and is_locked(str(c.get("lock", ""))):
				continue
			previous[c["to"]] = current
			if c["to"] == to_map:
				var route: Array = [to_map]
				while route[0] != from_map:
					route.push_front(previous[route[0]])
				return route
			queue.append(c["to"])
	return []


## The M town map's layout: {size, sea_from_x, maps, districts, inside, closed_roads}.
static func get_overview() -> Dictionary:
	_ensure_loaded()
	return _data.get("overview", {})


static var _sizes: Dictionary = {}
static var _spawns: Dictionary = {}


## A map's size in pixels, read from its layout file (16 px tiles).
static func get_map_pixel_size(map_id: String) -> Vector2:
	if not _sizes.has(map_id):
		var rows := 0
		var width := 0
		var path := str(_registry_entry(map_id).get("layout", ""))
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var trimmed := line.strip_edges(false, true)
			if trimmed.is_empty() or trimmed == "#" or trimmed.begins_with("# "):
				continue
			rows += 1
			width = trimmed.length()
		_sizes[map_id] = Vector2(width * 16, rows * 16)
	return _sizes[map_id]


## A spawn point's position in a map, read from its props file.
static func get_spawn_point(map_id: String, spawn_id: String) -> Vector2:
	if not _spawns.has(map_id):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(_registry_entry(map_id).get("props", ""))))
		_spawns[map_id] = parsed.get("spawns", {}) if parsed is Dictionary else {}
	var s: Dictionary = _spawns[map_id].get(spawn_id, {})
	return Vector2(float(s.get("x", 0)), float(s.get("y", 0)))


## Where a point of a map sits on the town map, in overview units; INF if the map isn't shown.
## Interiors are shown at the door outside them.
static func to_overview(map_id: String, pos: Vector2) -> Vector2:
	var ov := get_overview()
	var inside: Array = ov.get("inside", {}).get(map_id, [])
	if inside.size() == 2:
		return to_overview(str(inside[0]), get_spawn_point(str(inside[0]), str(inside[1])))
	var r: Array = ov.get("maps", {}).get(map_id, [])
	if r.size() != 4:
		return Vector2.INF
	var size := get_map_pixel_size(map_id)
	var t := Vector2(clampf(pos.x / size.x, 0.0, 1.0), clampf(pos.y / size.y, 0.0, 1.0))
	return Vector2(float(r[0]), float(r[1])) + t * Vector2(float(r[2]), float(r[3]))


static func _registry_entry(map_id: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MapRegistry.REGISTRY_PATH))
	return parsed.get("maps", {}).get(map_id, {}) if parsed is Dictionary else {}
