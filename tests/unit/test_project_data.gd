extends TestCase
## Validates project configuration and the data-driven maps (Milestones 1-2).

func test_input_actions_have_bindings() -> void:
	for action in ["move_up", "move_down", "move_left", "move_right", "interact", "pause", "quick_save"]:
		assert_true(InputMap.has_action(action), "action exists: " + action)
		if InputMap.has_action(action):
			assert_true(InputMap.action_get_events(action).size() > 0, "action has keys: " + action)


func test_display_settings_are_pixel_perfect() -> void:
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_width"), 640, "base width")
	assert_eq(ProjectSettings.get_setting("display/window/size/viewport_height"), 360, "base height")
	assert_eq(ProjectSettings.get_setting("display/window/stretch/scale_mode"), "integer", "integer scaling")
	assert_eq(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"), 0, "nearest filter")


const LAYOUT_LEGEND := ".psr=xc|kmo*fFhz#wnvb,_tgqTS"
const EXPECTED_MAPS := ["central_town", "corner_stop", "cottage", "residential", "market_street", "dahl_woodworks"]


func _layout_rows(path: String) -> Array[String]:
	var rows: Array[String] = []
	for line in FileAccess.get_file_as_string(path).split("\n"):
		var trimmed := line.strip_edges(false, true)  # also drops a carriage return
		if trimmed.is_empty() or trimmed == "#" or trimmed.begins_with("# "):
			continue
		rows.append(trimmed)
	return rows


func _registry() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(MapRegistry.REGISTRY_PATH))["maps"]


func _instance(map_id: String) -> GameMap:
	return (load(MapRegistry.get_scene_path(map_id)) as PackedScene).instantiate() as GameMap


func test_map_registry_points_to_existing_scenes() -> void:
	for map_id: String in EXPECTED_MAPS:
		assert_true(MapRegistry.has_map(map_id), map_id + " registered")
	for map_id: String in MapRegistry.get_ids():
		var path := MapRegistry.get_scene_path(map_id)
		assert_true(ResourceLoader.exists(path), "scene exists for " + map_id)


func test_layouts_are_rectangular_and_use_known_tiles() -> void:
	var registry := _registry()
	for map_id: String in registry:
		var rows := _layout_rows(str(registry[map_id]["layout"]))
		assert_true(rows.size() > 0, map_id + " layout has rows")
		for i in rows.size():
			assert_eq(rows[i].length(), rows[0].length(), "%s row %d width" % [map_id, i])
			for ch in rows[i]:
				if not LAYOUT_LEGEND.contains(ch):
					fail("%s: unknown layout char '%s' in row %d" % [map_id, ch, i])
					break


func test_central_town_scene_matches_layout() -> void:
	var map := _instance("central_town")
	assert_eq(map.map_id, "central_town", "map id")
	assert_eq(map.map_size_tiles, Vector2i(48, 34), "map size")
	var ground := map.get_node("Ground") as TileMapLayer
	assert_eq(ground.get_used_cells().size(), 48 * 34, "every ground cell painted")
	assert_true(map.has_spawn("start"), "start spawn exists")
	assert_true(Rect2(map.get_bounds()).has_point(map.get_spawn_position("start")), "spawn inside map")
	map.free()


func test_every_map_scene_matches_its_registry_entry() -> void:
	var registry := _registry()
	for map_id: String in registry:
		var map := _instance(map_id)
		var rows := _layout_rows(str(registry[map_id]["layout"]))
		assert_eq(map.map_id, map_id, "map id of " + map_id)
		assert_eq(map.kind, str(registry[map_id]["kind"]), "kind of " + map_id)
		assert_eq(map.map_size_tiles, Vector2i(rows[0].length(), rows.size()), "size of " + map_id)
		var ground := map.get_node("Ground") as TileMapLayer
		assert_eq(ground.get_used_cells().size(), rows[0].length() * rows.size(), map_id + ": every cell painted")
		assert_true(map.get_spawn_ids().size() > 0, map_id + " has a spawn")
		for spawn_id in map.get_spawn_ids():
			assert_true(Rect2(map.get_bounds()).has_point(map.get_spawn_position(spawn_id)), "%s:%s inside map" % [map_id, spawn_id])
		map.free()


func test_every_door_and_exit_leads_to_a_real_spawn() -> void:
	var links := 0
	for map_id: String in MapRegistry.get_ids():
		var map := _instance(map_id)
		var targets: Array = []
		for exit in map.get_exits():
			targets.append([exit.target_map, exit.target_spawn, "%s exit %s" % [map_id, exit.name]])
		for door in map.get_doors():
			if door.leads_somewhere():
				targets.append([door.target_map, door.target_spawn, "%s door %s" % [map_id, door.get_parent().name]])
		for t: Array in targets:
			links += 1
			assert_true(MapRegistry.has_map(t[0]), t[2] + " -> known map " + t[0])
			if MapRegistry.has_map(t[0]):
				var target := _instance(t[0])
				assert_true(target.has_spawn(t[1]), t[2] + " -> spawn " + t[1])
				target.free()
		map.free()
	assert_true(links >= 6, "expected at least 6 map links, found %d" % links)


func test_every_map_can_be_left() -> void:
	for map_id: String in MapRegistry.get_ids():
		var map := _instance(map_id)
		var ways_out := map.get_exits().size()
		for door in map.get_doors():
			ways_out += 1 if door.leads_somewhere() else 0
		assert_true(ways_out > 0, map_id + " has a way out")
		map.free()


func test_all_interactables_have_text() -> void:
	var found := 0
	for map_id: String in MapRegistry.get_ids():
		var map := _instance(map_id)
		for node in map.find_children("*", "Area2D", true, false):
			var interactable := node as Interactable
			if interactable == null:
				continue
			found += 1
			var where := "%s:%s" % [map_id, map.get_path_to(interactable)]
			assert_false(interactable.prompt_text.is_empty(), "prompt text on " + where)
			var door := interactable as MapDoor
			var container := interactable as ProductContainer
			if container != null:
				# Stock fixtures open a menu; they need a real InventoryManager location.
				assert_true(InventoryManager.has_location(container.fixture_id), "fixture id on " + where)
			elif interactable is OrderTerminal or interactable is FurnitureShop or interactable is OpenSign:
				pass
			elif door == null or not door.leads_somewhere():
				assert_false(interactable.messages.is_empty(), "messages on " + where)
			if not interactable.first_time_messages.is_empty():
				assert_false(interactable.seen_flag.is_empty(), "first-time text needs a flag: " + where)
		map.free()
	assert_true(found >= 30, "expected at least 30 interactables, found %d" % found)


func test_all_scenes_load() -> void:
	for path in [
		"res://scenes/main/main_menu.tscn",
		"res://scenes/main/game.tscn",
		"res://scenes/player/player.tscn",
		"res://scenes/maps/central_town.tscn",
		"res://scenes/maps/corner_stop.tscn",
		"res://scenes/maps/cottage.tscn",
		"res://scenes/maps/residential.tscn",
		"res://scenes/maps/market_street.tscn",
		"res://scenes/maps/dahl_woodworks.tscn",
		"res://scenes/ui/message_box.tscn",
		"res://scenes/ui/pause_menu.tscn",
		"res://scenes/ui/interaction_prompt.tscn",
	]:
		var packed := load(path) as PackedScene
		assert_true(packed != null and packed.can_instantiate(), "loads: " + path)


## Customers and named NPCs share the player's grid (6 x 4 frames of 32x48), built from
## the user's townsfolk samples (2026-12-07).
func test_character_sheets_share_the_player_grid() -> void:
	var sheets := ["res://assets/characters/player/player_base.png", "res://assets/characters/npcs/henrik_dahl.png"]
	for i in 4:
		sheets.append("res://assets/characters/customers/customer_%d.png" % (i + 1))
		sheets.append("res://assets/characters/npcs/townsfolk_%d.png" % (i + 1))
	for path: String in sheets:
		var tex := load(path) as Texture2D
		assert_true(tex != null, "loads: " + path)
		if tex != null:
			assert_eq(tex.get_size(), Vector2(192, 192), "6 x 4 frames of 32x48: " + path)
	var henrik: Node = load("res://scenes/npcs/henrik_dahl.tscn").instantiate()
	var sprite := henrik.get_node("Sprite") as Sprite2D
	assert_eq(sprite.hframes * 100 + sprite.vframes, 604, "Henrik's sprite uses the whole grid")
	henrik.free()


## World map (WORLD_MAP.md section 6): world.json is the single source for connections.
## Every exit and door in every map is listed there with the same target, and every
## connection exists in its map.
func test_world_connections_match_the_maps() -> void:
	var listed := {}
	for c: Dictionary in WorldMap.get_connections():
		listed["%s/%s" % [c["from"], c["exit"]]] = c
		assert_true(MapRegistry.has_map(str(c["from"])) and MapRegistry.has_map(str(c["to"])), "known maps: %s" % c)
		if c.has("lock"):
			assert_true(WorldMap.has_lock(str(c["lock"])), "known lock: %s" % c["lock"])
	var found := 0
	for map_id: String in MapRegistry.get_ids():
		var map := _instance(map_id)
		var links: Array = []
		for exit in map.get_exits():
			links.append([exit.name, exit.target_map, exit.target_spawn, exit.lock_id])
		for door in map.get_doors():
			if door.leads_somewhere():
				links.append([door.get_parent().name, door.target_map, door.target_spawn, door.lock_id])
		for link: Array in links:
			found += 1
			var key := "%s/%s" % [map_id, link[0]]
			assert_true(listed.has(key), "world.json lists " + key)
			if listed.has(key):
				var c: Dictionary = listed[key]
				assert_eq([c["to"], c["spawn"], str(c.get("lock", ""))], [link[1], link[2], link[3]], "same target and lock: " + key)
		map.free()
	assert_eq(found, WorldMap.get_connections().size(), "every connection exists in its map")


func test_world_locations_point_at_real_markers() -> void:
	assert_true(WorldMap.get_location_ids().size() >= 25, "locations listed")
	for location_id: String in WorldMap.get_location_ids():
		var loc := WorldMap.get_location(location_id)
		var map_id := str(loc.get("map", ""))
		assert_true(MapRegistry.has_map(map_id), location_id + " is on a known map")
		if MapRegistry.has_map(map_id):
			var map := _instance(map_id)
			assert_true(map.has_spawn(str(loc.get("marker", ""))), "%s marker %s" % [location_id, loc.get("marker")])
			map.free()
	for district_id: String in WorldMap.get_districts():
		for map_id: String in WorldMap.get_districts()[district_id]["maps"]:
			assert_true(MapRegistry.has_map(map_id), "%s map %s" % [district_id, map_id])
	for map_id: String in MapRegistry.get_ids():
		assert_true(WorldMap.get_district_of(map_id) != "", map_id + " belongs to a district")


func test_world_routes_follow_the_roads() -> void:
	assert_eq(WorldMap.get_route("residential", "dahl_woodworks"),
		["residential", "central_town", "market_street", "dahl_woodworks"], "home to the workshop")
	assert_eq(WorldMap.get_route("cottage", "cottage"), ["cottage"], "already there")
	# Market Street is west of Central Town, where Corner Stop faces the square (master reference).
	assert_eq(WorldMap.get_route("market_street", "corner_stop"), ["market_street", "central_town", "corner_stop"], "into town")
	assert_eq(WorldMap.get_route("corner_stop", "residential"), ["corner_stop", "central_town", "residential"], "up the north lane")
	for from_id: String in MapRegistry.get_ids():
		for to_id: String in MapRegistry.get_ids():
			assert_false(WorldMap.get_route(from_id, to_id).is_empty(), "%s reaches %s" % [from_id, to_id])


## The M town map: every built outdoor map and every interior has a place on it.
func test_every_map_is_on_the_town_map() -> void:
	for map_id: String in MapRegistry.get_ids():
		var spot := WorldMap.to_overview(map_id, WorldMap.get_map_pixel_size(map_id) / 2.0)
		assert_true(spot != Vector2.INF, map_id + " is on the town map")
	assert_eq(WorldMap.get_map_pixel_size("central_town"), Vector2(48 * 16, 34 * 16), "size from the layout")
