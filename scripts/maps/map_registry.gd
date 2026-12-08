class_name MapRegistry
extends RefCounted
## Looks up map scenes by id from data/maps/maps.json (data-driven, no hardcoded paths).

const REGISTRY_PATH := "res://data/maps/maps.json"

static var _maps: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _maps.is_empty():
		return
	var text := FileAccess.get_file_as_string(REGISTRY_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary and parsed.get("maps") is Dictionary:
		_maps = parsed["maps"]
	else:
		push_error("MapRegistry: could not read %s" % REGISTRY_PATH)


static func has_map(map_id: String) -> bool:
	_ensure_loaded()
	return _maps.has(map_id)


static func get_scene_path(map_id: String) -> String:
	_ensure_loaded()
	return str(_maps.get(map_id, {}).get("scene", ""))


static func get_ids() -> Array:
	_ensure_loaded()
	return _maps.keys()
