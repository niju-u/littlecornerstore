extends Node2D
## Root of the in-game scene. Loads the current map from GameState, places the
## player, and wires the player to the UI (prompt, message box, pause menu).
## Owns no game data itself: everything persistent lives in GameState.

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const MAIN_MENU_SCENE := "res://scenes/main/main_menu.tscn"
const LOCATION_HOLD_TIME := 2.5
const TRANSITION_FADE_TIME := 0.2
## Seconds E must be held to carry a box or move an empty shelf or rack (section 4B).
const HOLD_TO_MOVE := 0.45

signal map_changed(map_id: String)

var map: GameMap
var player: Player
## True while fading between maps; blocks saving, pausing and new transitions.
var is_transitioning: bool = false
## A door whose lines are being shown; the transition runs when the box closes.
var _pending_door: MapDoor
var _location_tween: Tween
## The fixture the player lifted (E on an empty shelf); asked for a category once placed.
var _lifted: Furniture
## A fixture or box E is being held on: a quick release takes or looks (_tap), a long
## hold carries the box or moves the fixture.
var _hold_target: ProductContainer
## A bought shelf being set up from a flat-pack: {"shelf": id, "box": id} while placing.
var _setting_up: Dictionary = {}
var _hold_time: float = 0.0

@onready var world: Node2D = $World
@onready var prompt: InteractionPrompt = $World/InteractionPrompt
@onready var message_box: MessageBox = $UI/MessageBox
@onready var pause_menu: PauseMenu = $UI/PauseMenu
@onready var location_label: Label = $UI/LocationLabel
@onready var toast_label: Label = $UI/Toast
@onready var stocking: StockingManager = $Stocking
@onready var placer: FurniturePlacer = $Placer
@onready var carrying: CarryingController = $Carrying
@onready var inventory_screen: InventoryScreen = $UI/InventoryScreen
@onready var daily_report: DailyReport = $UI/DailyReport
@onready var town_map: TownMap = $UI/TownMap


func _ready() -> void:
	# Lets developers run this scene directly (F6) without the main menu.
	if not GameState.is_session_active:
		GameState.new_game()
	StoreManager.orders_delivered.connect(_on_orders_delivered)
	load_map(GameState.map_id)
	message_box.closed.connect(_on_message_closed)
	stocking.menu_closed.connect(_on_stocking_closed)
	stocking.view_refused.connect(show_toast)
	InventoryManager.hotbar_changed.connect(_on_hotbar_changed)
	placer.finished.connect(_on_placement_finished)
	pause_menu.save_requested.connect(_on_save_requested)
	pause_menu.main_menu_requested.connect(_on_main_menu_requested)
	toast_label.modulate.a = 0.0
	toast_label.z_index = 20
	inventory_screen.closed.connect(_on_stocking_closed)
	inventory_screen.sound.connect(stocking.play)
	inventory_screen.refused.connect(show_toast)
	daily_report.closed.connect(_on_report_closed)
	town_map.closed.connect(_on_town_map_closed)
	_show_location_name()


## True while a menu, message, placement or map change has the player's attention.
func is_busy() -> bool:
	if message_box.is_open() or pause_menu.is_open() or is_transitioning or stocking.is_open() or inventory_screen.is_open():
		return true
	if daily_report.is_open() or town_map.is_open():
		return true
	return placer.is_active() or player == null or player.input_locked


func _unhandled_input(event: InputEvent) -> void:
	# M: the town map, showing where the player is (user request, 2026-12-07).
	if event.is_action_pressed("town_map") and not is_busy():
		get_viewport().set_input_as_handled()
		open_town_map()
		return
	# I or Tab: the bag (user request, 2026-12-07).
	if event.is_action_pressed("inventory") and not is_busy():
		get_viewport().set_input_as_handled()
		open_inventory()
		return
	# F (section 4B): holding stock at a shelf, box or rack, it takes one item back into the box or
	# stack in hand; otherwise it opens a shelf's panel, or looks inside a box or rack.
	if event.is_action_pressed("manage") and not is_busy():
		var target := player.detector.current_target
		var holding_at := target as ProductContainer
		if holding_at != null and holding_at.opens_menu() and InventoryManager.held_location() != "":
			get_viewport().set_input_as_handled()
			var reason := stocking.take_one(holding_at, player)
			if reason != "":
				show_toast(reason)
			_on_target_changed(player.detector.current_target)
			return
		if target != null and stocking.try_open(target, player):
			get_viewport().set_input_as_handled()
			prompt.hide_prompt()
			player.input_locked = true
			return
	# Keys 1-9 pick the hotbar slot in the player's hands (section 4B).
	if not stocking.is_open() and not placer.is_active() and not message_box.is_open():
		for i in InventoryManager.hotbar_size:
			if event.is_action_pressed("hotbar_%d" % (i + 1)):
				get_viewport().set_input_as_handled()
				InventoryManager.select_hand(i)
				return
	if event.is_action_pressed("quick_save") and not message_box.is_open() and not is_transitioning and not stocking.is_open() and not placer.is_active():
		get_viewport().set_input_as_handled()
		_show_toast("Game saved." if save_game() == OK else "Couldn't save.")


## Opens the bag screen; the player stands still until it closes.
## Opens the town map with the player's current spot marked.
func open_town_map() -> bool:
	if is_busy() or map == null:
		return false
	prompt.hide_prompt()
	player.input_locked = true
	town_map.open(map.map_id, player.global_position)
	return true


func _on_town_map_closed() -> void:
	player.input_locked = false
	_on_target_changed(player.detector.current_target)


func open_inventory() -> bool:
	if is_busy():
		return false
	_end_hold()
	prompt.hide_prompt()
	player.input_locked = true
	inventory_screen.open()
	return true


## Instantiates the map and exactly one player.
func load_map(map_id: String) -> void:
	if not MapRegistry.has_map(map_id):
		push_warning("Unknown map '%s', using default." % map_id)
		map_id = GameState.DEFAULT_MAP_ID
		GameState.has_player_position = false
	if map != null:
		world.remove_child(map)
		map.free()
	map = (load(MapRegistry.get_scene_path(map_id)) as PackedScene).instantiate() as GameMap
	world.add_child(map)
	world.move_child(map, 0)  # keep the prompt drawn above the map
	_ensure_box_layer()

	player = PLAYER_SCENE.instantiate() as Player
	var start := GameState.player_position if GameState.has_player_position else map.get_spawn_position(GameState.spawn_id)
	if not GameState.has_player_position:
		var spawn_facing := map.get_spawn_facing(GameState.spawn_id)
		if spawn_facing != "":
			GameState.player_facing = spawn_facing
	player.position = map.clamp_to_bounds(start)
	map.get_entities_root().add_child(player)
	player.set_facing(GameState.player_facing)
	player.set_camera_limits(map.get_bounds())
	player.snap_camera()
	player.interaction_requested.connect(_on_interaction_requested)
	player.ground_interaction_requested.connect(_on_ground_interaction)
	player.detector.target_changed.connect(_on_target_changed)
	for exit in map.get_exits():
		exit.player_entered.connect(_on_exit_entered)
	GameState.map_id = map_id
	map_changed.emit(map_id)


## The node showing the boxes standing on the current map (boxes can be put down on
## any map, so every map gets one).
func get_box_layer() -> DeliveryArea:
	return map.find_child("DeliveryArea", true, false) as DeliveryArea if map else null


func _ensure_box_layer() -> void:
	if get_box_layer() == null:
		var layer := (load("res://scenes/store/delivery_area.tscn") as PackedScene).instantiate()
		map.get_entities_root().add_child(layer)


## Fades out, swaps to another map at the given spawn point, and fades back in.
## Returns false if a transition is already running or the map is unknown.
func change_map(map_id: String, spawn_id: String) -> bool:
	if is_transitioning:
		return false
	if not MapRegistry.has_map(map_id):
		push_warning("change_map: unknown map '%s'" % map_id)
		return false
	is_transitioning = true
	player.input_locked = true
	prompt.hide_prompt()
	await SceneManager.fade_out(TRANSITION_FADE_TIME)
	GameState.enter_map(map_id, spawn_id)
	load_map(map_id)
	_show_location_name()
	# Let physics settle so exits next to the spawn don't fire on arrival.
	await get_tree().physics_frame
	await SceneManager.fade_in(TRANSITION_FADE_TIME)
	is_transitioning = false
	return true


## Copies live scene state (player position/facing) into GameState.
func sync_state() -> void:
	GameState.set_player_location(map.map_id, player.global_position, player.facing)


func save_game() -> Error:
	sync_state()
	return SaveManager.save_game()


func _on_interaction_requested(target: Interactable) -> void:
	if message_box.is_open() or pause_menu.is_open() or is_transitioning or stocking.is_open() or placer.is_active():
		return
	# A flat-pack has nothing inside: E just picks it up.
	if target is DeliveryBox and InventoryManager.is_flatpack((target as DeliveryBox).fixture_id):
		carrying.pick_up(target)
		return
	# Shelves, boxes and racks share one set of rules (section 4B; user request 2026-12-05).
	var fixture := target as ProductContainer
	if fixture != null and fixture.opens_menu():
		# Holding stock: E moves exactly one item in.
		if InventoryManager.held_location() != "":
			var reason := stocking.stock_one(fixture, player)
			if reason != "":
				show_toast(reason)
			_on_target_changed(player.detector.current_target)
			return
		# Empty hands: a tap takes or looks (see _tap), holding E carries a box or moves
		# an empty shelf or rack.
		if fixture is DeliveryBox or fixture.get_furniture() != null:
			_hold_target = fixture
			_hold_time = 0.0
			prompt.set_hold_progress(0.0)
			return
		_tap(fixture)
		return
	# The Open/Close sign starts and ends the business day (Milestone 4).
	if target is OpenSign:
		flip_open_sign()
		return
	# The order terminal and shops open their menus.
	if stocking.try_open(target, player):
		prompt.hide_prompt()
		player.input_locked = true
		return
	if target is MapDoor and WorldMap.is_locked((target as MapDoor).lock_id):
		prompt.hide_prompt()
		player.input_locked = true
		message_box.show_lines(PackedStringArray([WorldMap.get_lock_message((target as MapDoor).lock_id)]))
		return
	var lines := target.interact(player)
	var door := target as MapDoor
	if door != null and door.leads_somewhere():
		if lines.is_empty():
			change_map(door.target_map, door.target_spawn)
			return
		_pending_door = door
	if lines.is_empty():
		return
	prompt.hide_prompt()
	player.input_locked = true
	message_box.show_lines(lines, target.speaker)


## Opens the store, or closes it: the day's report is shown and the game autosaves, so
## the new day starts from a save.
func flip_open_sign() -> void:
	if not EconomyManager.is_open:
		EconomyManager.open_store()
		show_toast("Corner Stop is open!")
		_on_target_changed(player.detector.current_target)
		return
	var report := EconomyManager.close_store()
	var saved := save_game() == OK
	prompt.hide_prompt()
	player.input_locked = true
	daily_report.open(report)
	if not saved:
		show_toast("Couldn't save.")


func _on_report_closed() -> void:
	player.input_locked = false
	show_toast("Day %d begins. Game saved." % EconomyManager.day)
	_on_target_changed(player.detector.current_target)


func _on_message_closed() -> void:
	if _pending_door != null:
		var door := _pending_door
		_pending_door = null
		change_map(door.target_map, door.target_spawn)
		return
	player.input_locked = false
	_on_target_changed(player.detector.current_target)


func _on_stocking_closed() -> void:
	if placer.is_active():
		return
	player.input_locked = false
	_on_target_changed(player.detector.current_target)


## E with nothing in front: puts the held box down there, or flattens an empty one. A
## flat-pack held inside the store is set up as a shelf instead.
func _on_ground_interaction() -> void:
	var box := str(InventoryManager.get_selected_hand()["box"])
	if is_busy() or box == "":
		return
	if InventoryManager.is_flatpack(box) and StoreFloor.has_rules(map.map_id):
		set_up_flatpack(box)
		return
	carrying.drop_selected()


## Unpacks a held flat-pack into a new shelf and starts placing it (section 4B). The shelf
## exists only while placing: cancelling removes it and the flat-pack stays in hand.
func set_up_flatpack(box_id: String) -> bool:
	var kind := InventoryManager.get_flatpack_kind(box_id)
	var layer := map.find_child("BoughtShelves", true, false) as BoughtShelves
	if kind == "" or layer == null or placer.is_active():
		return false
	var shelf_id := InventoryManager.add_bought_shelf(kind)
	if shelf_id == "":
		return false
	var size: Array = Furniture.get_kinds()[kind].get("size", [2, 1])
	var front := StoreFloor.cell_at(player.global_position + CarryingController.DROP_OFFSETS.get(player.facing, Vector2(0, 14)))
	StoreManager.set_furniture_placement(shelf_id, front - Vector2i(int(size[0]) / 2, int(size[1]) - 1), "front")
	var root := layer.spawn(shelf_id)
	var furniture := root.get_node_or_null("Furniture") as Furniture if root else null
	if furniture == null or not placer.start(furniture, map, player):
		_undo_set_up(shelf_id)
		return false
	_setting_up = {"shelf": shelf_id, "box": box_id}
	_lifted = furniture
	prompt.hide_prompt()  # the player keeps walking, carrying it (FurniturePlacer)
	return true


func _undo_set_up(shelf_id: String) -> void:
	StoreManager.clear_furniture_placement(shelf_id)
	InventoryManager.remove_bought_shelf(shelf_id)


func _input(event: InputEvent) -> void:
	if _hold_target != null and event.is_action_released("interact"):
		var tapped := _hold_target
		_end_hold()
		if is_instance_valid(tapped) and not is_busy():
			_tap(tapped)


## A tap of E with empty hands: a shelf shows what's on it; a box or rack hands over its
## product (as much as can be carried) and stays put, or shows that it's empty.
func _tap(container: ProductContainer) -> void:
	if not (container is Shelf) and InventoryManager.total_units(container.fixture_id) > 0:
		var reason := stocking.take_out(container, player)
		if reason != "":
			show_toast(reason)
		_on_target_changed(player.detector.current_target)
		return
	if stocking.try_view(container, player):
		prompt.hide_prompt()
		player.input_locked = true


func _process(delta: float) -> void:
	if _hold_target == null:
		return
	if not is_instance_valid(_hold_target) or player.detector.current_target != _hold_target or is_busy():
		_end_hold()
		return
	_hold_time += delta
	prompt.set_hold_progress(_hold_time / HOLD_TO_MOVE)
	if _hold_time >= HOLD_TO_MOVE:
		var held := _hold_target
		_end_hold()
		if held is DeliveryBox:
			carrying.pick_up(held)
		elif held.can_lift():
			lift(held)
		else:
			show_toast("Empty it first to move it.")


func _end_hold() -> void:
	_hold_target = null
	_hold_time = 0.0
	if prompt.visible:
		prompt.set_hold_progress(-1.0)


## Lifts an empty fixture into placement mode (section 4B). The player walks around with
## it, the ghost on the tiles in front of them (user request, 2026-12-07); once it is put
## down, a shelf asks which category it holds.
func lift(container: ProductContainer) -> bool:
	if not container.can_lift() or not placer.start(container.get_furniture(), map, player):
		return false
	_lifted = container.get_furniture()
	prompt.hide_prompt()
	return true


func _on_placement_finished(placed: bool) -> void:
	var lifted := _lifted
	_lifted = null
	if not _setting_up.is_empty():
		var setting := _setting_up
		_setting_up = {}
		if placed:
			InventoryManager.use_flatpack(setting["box"])
		else:
			_undo_set_up(setting["shelf"])
			lifted = null
	if placed and lifted != null and is_instance_valid(lifted):
		var shelf := lifted.get_container() as Shelf
		if shelf != null and stocking.open_category_picker(shelf, player):
			player.input_locked = true  # stand still while choosing
			prompt.hide_prompt()
			return
	_on_stocking_closed()


func _on_orders_delivered(box_count: int) -> void:
	_show_toast("Delivery: %d box%s" % [box_count, "" if box_count == 1 else "es"])


func _on_exit_entered(exit: MapExit) -> void:
	if message_box.is_open() or stocking.is_open():
		return
	if placer.is_active():
		show_toast("Put it down first.")  # a fixture stays in its own store
		return
	if WorldMap.is_locked(exit.lock_id):
		show_toast(WorldMap.get_lock_message(exit.lock_id))
		# Step back out of the trigger, so walking in again shows the message again.
		player.position -= Player.DIRECTION_VECTORS[player.facing] * 12.0
		return
	# Deferred: never swap maps from inside a physics callback.
	change_map.call_deferred(exit.target_map, exit.target_spawn)


## What the player holds changes some prompts (a shelf says Stock instead of Manage).
func _on_hotbar_changed() -> void:
	if player != null and not is_busy():
		_on_target_changed(player.detector.current_target)


func _on_target_changed(target: Interactable) -> void:
	if target != null and not message_box.is_open() and not stocking.is_open() and not placer.is_active():
		prompt.show_for(target)
	else:
		prompt.hide_prompt()


func _on_save_requested() -> void:
	var err := save_game()
	pause_menu.show_status("Game saved." if err == OK else "Couldn't save. Please try again.")


func _on_main_menu_requested() -> void:
	pause_menu.close()
	GameState.end_session()
	SceneManager.change_scene(MAIN_MENU_SCENE)


func _show_location_name() -> void:
	location_label.text = map.display_name
	location_label.modulate.a = 1.0
	if _location_tween:
		_location_tween.kill()
	_location_tween = create_tween()
	_location_tween.tween_interval(LOCATION_HOLD_TIME)
	_location_tween.tween_property(location_label, "modulate:a", 0.0, 0.8)


func show_toast(text: String) -> void:
	_show_toast(text)


func _show_toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(1.2)
	tween.tween_property(toast_label, "modulate:a", 0.0, 0.5)
