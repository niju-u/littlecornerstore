class_name SaveMigrator
extends RefCounted
## Upgrades save data written by older versions of the game, one version at a time.
##
## To add a migration when SaveManager.SAVE_VERSION goes from N to N+1:
##   1. Add a static func _migrate_vN_to_vN1(data: Dictionary) -> Dictionary.
##   2. Add a "N:" branch to the match in migrate().
## Never edit an existing migration after release.


## Returns migrated data at target_version, or an empty Dictionary if the data
## cannot be migrated (unknown, missing or newer-than-supported version).
static func migrate(data: Dictionary, target_version: int) -> Dictionary:
	var raw_version: Variant = data.get("save_version")
	if not (raw_version is int or raw_version is float):
		return {}
	var version := int(raw_version)
	if version < 1 or version > target_version:
		return {}
	var result := data.duplicate(true)
	while version < target_version:
		match version:
			1:
				result = _migrate_v1_to_v2(result)
			2:
				result = _migrate_v2_to_v3(result)
			3:
				result = _migrate_v3_to_v4(result)
			4:
				result = _migrate_v4_to_v5(result)
			5:
				result = _migrate_v5_to_v6(result)
			_:
				push_warning("SaveMigrator: no migration from version %d" % version)
				return {}
		version += 1
		result["save_version"] = version
	result["save_version"] = version
	return result


## v2 (Milestone 2): the Milestone 1 map "test_town" became "corner_street".
static func _migrate_v1_to_v2(data: Dictionary) -> Dictionary:
	var state: Variant = data.get("state")
	if state is Dictionary and state.get("player") is Dictionary:
		var player: Dictionary = state["player"]
		if player.get("map_id") == "test_town":
			player["map_id"] = "corner_street"
	return data


## v3 (Milestone 3): saves gained "sections" for InventoryManager and StoreManager.
## Older saves get an empty sections block; SaveManager then gives those managers their
## new-game starter state (starter boxes, storage and funds) when loading.
static func _migrate_v2_to_v3(data: Dictionary) -> Dictionary:
	if not (data.get("sections") is Dictionary):
		data["sections"] = {}
	return data


## v4 (section 4B, store organization): the 12-unit carried crate became the 1-9 hotbar.
## The crate's stacks are spread over hotbar slots (one product per slot, up to its
## max_stack), slot 1 selected. Boxes and furniture keep their places: boxes without a
## floor spot get one by the delivery door when the store loads, furniture without a
## saved layout stands where the map puts it.
static func _migrate_v3_to_v4(data: Dictionary) -> Dictionary:
	var sections: Variant = data.get("sections")
	if not (sections is Dictionary) or not (sections.get("inventory") is Dictionary):
		return data
	var inventory: Dictionary = sections["inventory"]
	if inventory.has("hands") or not (inventory.get("carried") is Array):
		return data
	var hands: Array = []
	for i in 9:
		hands.append([])
	var slot := 0
	for entry: Variant in inventory["carried"]:
		if not (entry is Dictionary):
			continue
		var product := str(entry.get("product", ""))
		var left := int(entry.get("qty", 0)) if (entry.get("qty") is int or entry.get("qty") is float) else 0
		var max_stack := ProductDatabase.get_max_stack(product) if ProductDatabase.has_product(product) else maxi(left, 1)
		while left > 0 and slot < hands.size():
			var put := mini(left, max_stack)
			hands[slot] = [{"product": product, "qty": put}]
			left -= put
			slot += 1
	inventory.erase("carried")
	inventory["hands"] = hands
	inventory["selected_hand"] = 0
	return data



## v5 (Milestone 4): saves gained an "economy" section (business day, reputation, the
## day's ledger). Nothing to convert: a save without it loads EconomyManager's starter
## state (day 1, store closed, starting reputation).
static func _migrate_v4_to_v5(data: Dictionary) -> Dictionary:
	return data


## v6 (master reference, 2026-12-07): Corner Street and Town Square became one map,
## "central_town". A player on either old map stands in front of Corner Stop (Corner
## Street) or by the fountain (Town Square). Boxes put down on either map are lined up on
## the pavement in front of Corner Stop, so nothing is lost or stuck inside a building.
const OLD_TOWN_SPOTS := {"corner_street": Vector2(530, 292), "town_square": Vector2(248, 410)}
const BOX_ROW_START := Vector2(456, 304)

static func _migrate_v5_to_v6(data: Dictionary) -> Dictionary:
	var state: Variant = data.get("state")
	if state is Dictionary and state.get("player") is Dictionary:
		var player: Dictionary = state["player"]
		var old_map := str(player.get("map_id", ""))
		if OLD_TOWN_SPOTS.has(old_map):
			var spot: Vector2 = OLD_TOWN_SPOTS[old_map]
			player["map_id"] = "central_town"
			player["position"] = {"x": spot.x, "y": spot.y}
			player["has_position"] = true
	var sections: Variant = data.get("sections")
	if sections is Dictionary and sections.get("inventory") is Dictionary:
		var boxes: Variant = sections["inventory"].get("boxes")
		if boxes is Array:
			var n := 0
			for box: Variant in boxes:
				if box is Dictionary and OLD_TOWN_SPOTS.has(str(box.get("map", ""))):
					box["map"] = "central_town"
					box["x"] = BOX_ROW_START.x + (n % 8) * 20.0
					box["y"] = BOX_ROW_START.y + floorf(n / 8.0) * 20.0
					n += 1
	return data
