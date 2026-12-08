extends Node
## Developer tool: plays through a short scripted session and saves screenshots,
## so visuals can be checked without manual play. Needs a real renderer (not --headless).
## Usage:
##   godot --path . res://tools/capture/capture.tscn -- --out=C:/some/folder
## Uses an isolated save folder so it never touches real saves.

var out_dir := "user://captures"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	SaveManager.save_dir = "user://capture_saves"
	SaveManager.delete_save()
	await _run()
	SaveManager.delete_save()
	get_tree().quit()


func _run() -> void:
	# Scenes are instanced under this node (not via SceneManager), so this
	# script survives between them.
	var menu: Node = load("res://scenes/main/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames(20)
	await _shot("01_main_menu")
	menu.queue_free()

	GameState.new_game()
	var game: Node = load("res://scenes/main/game.tscn").instantiate()
	add_child(game)
	await _frames(30)
	await _shot("02_new_game_spawn")
	await _walk("move_down", 1.2)
	await _walk("move_left", 1.6)
	await _shot("03_walked_southwest")

	# Face the mailbox and read the letter.
	game.player.global_position = Vector2(652, 300)
	game.player.snap_camera()
	await _walk("move_up", 0.1)
	await _frames(5)
	await _shot("04_prompt_mailbox")
	Input.parse_input_event(_action_event("interact"))
	await _frames(60)
	await _shot("05_message_box")
	for i in 6:
		Input.parse_input_event(_action_event("interact"))
		await _frames(30)
	game.message_box.show_lines(PackedStringArray(["Morning! The shelves you ordered came in on the cart. Mind the corners, they're fresh-sanded."]), "Henrik Dahl")
	await _frames(150)
	await _shot("05b_message_box_speaker")
	game.message_box.close()
	await _frames(5)

	game.pause_menu.open()
	await _frames(5)
	await _shot("06_pause_menu")
	game.pause_menu.close()

	game.player.global_position = Vector2(560, 420)
	game.player.snap_camera()
	await _frames(10)
	await _shot("07_cherry_garden")

	# Milestone 2: interiors and the town square.
	await game.change_map("corner_stop", "entrance")
	await _frames(20)
	await _shot("08_store_interior")
	game.player.global_position = Vector2(352, 120)
	game.player.snap_camera()
	await _frames(10)
	await _shot("09_store_storage")
	await game.change_map("cottage", "entrance")
	await _frames(20)
	await _shot("10_cottage_interior")
	await game.change_map("central_town", "at_town_hall")
	await _frames(20)
	await _shot("11_town_hall")
	game.player.global_position = Vector2(248, 420)
	game.player.snap_camera()
	await _frames(10)
	await _shot("12_fountain_square")
	game.player.global_position = Vector2(384, 500)
	game.player.snap_camera()
	await _frames(10)
	await _shot("13_terrace_and_road")

	# Milestone 3: stocking (CLAUDE.md section 4A).
	await game.change_map("corner_stop", "entrance")
	await _frames(20)
	await _shot("14_store_starter_stock")
	var c := InventoryManager.CARRIED
	InventoryManager.add_delivery_box("salmon_onigiri", 8)
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		InventoryManager.open_box(box_id)
	var plan := [["green_tea", "fridge_tea", 7], ["fizz_soda", "fridge_soda", 12], ["potato_chips", "shelf_snacks_a", 12],
		["choco_cookies", "shelf_snacks_b", 5], ["cup_noodles", "shelf_instant", 9], ["salmon_onigiri", "chiller_fresh", 6]]
	for step: Array in plan:
		for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
			if InventoryManager.count(box_id, step[0]) > 0:
				InventoryManager.move(box_id, c, step[0], step[2])
				InventoryManager.move(c, step[1], step[0], step[2])
				break
	InventoryManager.move("rack_a", c, "ballpoint_pen", 10)
	InventoryManager.move(c, "shelf_household", "ballpoint_pen", 10)
	game.player.global_position = Vector2(100, 160)
	game.player.set_facing("down")
	game.player.snap_camera()
	await _frames(10)
	await _shot("15_store_stocked")
	# Carry from a box and open a shelf menu that can't take it.
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.count(box_id, "choco_cookies") > 0:
			InventoryManager.move(box_id, c, "choco_cookies", 7)
	InventoryManager.move("rack_b", c, "mineral_water", 3)
	game.player.global_position = Vector2(124, 156)
	game.player.set_facing("up")
	game.player.snap_camera()
	await _frames(10)
	await _shot("16_carrying_crate")
	var shelf := game.map.find_child("SnackShelfB", true, false).get_node("Shelf") as Interactable
	game.stocking.try_open(shelf, game.player)
	game.stocking.menu.select_row(2)
	await _frames(5)
	await _shot("17_shelf_menu")
	game.stocking.close()
	var area: Node = game.map.find_child("DeliveryArea", true, false)
	var box_node := area.get_child(0) as Interactable
	game.player.global_position = box_node.global_position + Vector2(0, 18)
	game.player.snap_camera()
	game.stocking.try_open(box_node, game.player)
	await _frames(5)
	await _shot("18_box_view")
	game.stocking.close()
	var terminal := game.map.find_child("OrderTerminal", true, false).get_node("Terminal") as Interactable
	game.player.global_position = Vector2(270, 170)
	game.player.snap_camera()
	game.stocking.try_open(terminal, game.player)
	var order_shop := game.get_node("UI/ShopScreen") as ShopScreen
	for i in order_shop.get_rows().size():
		if str(order_shop.get_rows()[i].get("product", "")) == "green_tea":
			order_shop.press_row(i)
			order_shop.press_row(i)
	await _frames(5)
	await _shot("19_order_shop")
	game.stocking.close()
	game.player.global_position = Vector2(352, 140)
	game.player.set_facing("down")
	game.player.snap_camera()
	await _frames(10)
	await _shot("20_storage_and_boxes")
	# Section 4B: moving furniture. A valid (green) and a refused (red) spot, then a turned gondola.
	game.player.global_position = Vector2(232, 150)
	game.player.set_facing("left")
	game.player.snap_camera()
	var snack_a := game.map.find_child("SnackShelfA", true, false).get_node("Furniture") as Furniture
	game.placer.start(snack_a, game.map, game.player)
	game.placer.turn()
	game.placer.move_to(Vector2i(13, 4))
	await _frames(5)
	await _shot("21_place_furniture_valid")
	game.placer.move_to(Vector2i(6, 7))
	await _frames(5)
	await _shot("22_place_furniture_refused")
	game.placer.move_to(Vector2i(13, 4))
	game.placer.confirm()
	await _frames(10)
	await _shot("23_turned_shelf")
	# Section 4B: hotbar, carrying a whole box, one item per E, the drop marker, tooltips.
	var chips_box := InventoryManager.add_delivery_box("potato_chips", 12)
	await _frames(2)
	InventoryManager.select_hand(2)
	InventoryManager.pick_up_box(chips_box)
	var shelf_b := game.map.find_child("SnackShelfB", true, false) as Node2D
	game.player.global_position = shelf_b.global_position + Vector2(0, 22)
	game.player.set_facing("up")
	game.player.snap_camera()
	await _frames(10)
	await _shot("24_holding_a_box_at_a_shelf")
	for i in 4:
		game.stocking.stock_one(shelf_b.get_node("Shelf") as Shelf, game.player)
	await _frames(10)
	await _shot("25_stocked_four_one_by_one")
	game.player.global_position = Vector2(232, 120)
	game.player.set_facing("down")
	await _frames(10)
	await _shot("26_drop_marker")
	var hotbar := game.get_node("UI/Hotbar") as Hotbar
	hotbar.slot_hovered.emit(2)
	await _frames(20)
	await _shot("27_tooltip_hotbar")
	hotbar.slot_hovered.emit(-1)
	var rack_node := game.map.find_child("StorageRackA", true, false).get_node("Rack") as Interactable
	game.stocking.try_open(rack_node, game.player)
	await _frames(5)
	await _shot("28_rack_view")
	game.stocking.close()
	# User changes (2026-12-04): F takes one back, empty shelves lift, a category is
	# chosen on placing, boxes go down anywhere.
	InventoryManager.select_hand(2)
	game.player.global_position = shelf_b.global_position + Vector2(0, 22)
	game.player.set_facing("up")
	game.player.snap_camera()
	await _frames(5)
	game.stocking.take_one(shelf_b.get_node("Shelf") as Shelf, game.player)
	await _frames(3)
	await _shot("29_f_takes_one_back")
	var rack_a := game.map.find_child("DisplayRackA", true, false) as Node2D
	InventoryManager.select_hand(5)
	game.player.global_position = rack_a.global_position + Vector2(0, 22)
	game.player.set_facing("up")
	game.player.snap_camera()
	await _frames(10)
	await _shot("30_empty_shelf_hold_e_to_move")
	game.lift(rack_a.get_node("Shelf") as ProductContainer)
	game.placer.move_by(Vector2i.RIGHT)
	game.placer.confirm()
	await _frames(5)
	await _shot("31_category_picker")
	var picker := game.get_node("UI/CategoryPicker") as CategoryPicker
	picker.toggle_list()
	await _frames(5)
	await _shot("31b_category_dropdown_open")
	picker.cancel()
	InventoryManager.select_hand(2)
	await game.change_map("central_town", "from_store")
	await _frames(20)
	game.carrying.drop_selected()
	await _frames(10)
	await _shot("32_box_on_the_street")
	# Bought shelves (user request 2026-12-04): Henrik's stall, a flat-pack, three sizes.
	# Henrik sells from the counter of Dahl Woodworks (world map Stage A).
	await game.change_map("dahl_woodworks", "counter")
	await _frames(20)
	await _shot("33_henrik_dahl_workshop")
	var counter := game.map.find_child("Counter", true, false) as Node2D
	game.stocking.try_open(counter.get_node("Shop") as Interactable, game.player)
	await _frames(5)
	await _shot("34_furniture_shop")
	game.stocking.close()
	StoreManager.business_funds += 5000
	for kind in ["tier_shelf_small", "tier_shelf_medium", "tier_shelf_large"]:
		StoreManager.buy_furniture(kind)
	await game.change_map("corner_stop", "entrance")
	await _frames(20)
	var flatpack := ""
	for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
		if InventoryManager.get_flatpack_kind(box_id) == "tier_shelf_large":
			flatpack = box_id
	InventoryManager.select_hand(6)
	InventoryManager.pick_up_box(flatpack)
	game.player.global_position = Vector2(232, 232)
	game.player.set_facing("down")
	game.player.snap_camera()
	await _frames(10)
	await _shot("35_holding_a_flat_pack")
	# Set the three up side by side, stock them, and show them together.
	var spots := {"tier_shelf_small": Vector2i(2, 13), "tier_shelf_medium": Vector2i(4, 13), "tier_shelf_large": Vector2i(8, 10)}
	for kind: String in spots:
		for box_id in InventoryManager.get_location_ids(InventoryManager.KIND_BOX):
			if InventoryManager.get_flatpack_kind(box_id) == kind:
				InventoryManager.select_hand(6)
				if InventoryManager.get_hand(6)["box"] != box_id:
					InventoryManager.pick_up_box(box_id)
				game.set_up_flatpack(box_id)
				game.placer.move_to(spots[kind])
				if game.placer.reason != "":
					print("  capture: ", kind, " at ", spots[kind], ": ", game.placer.reason)
				if not game.placer.confirm():
					game.placer.cancel()
				picker.cancel()
				await _frames(3)
				break
	var bought := InventoryManager.get_bought_shelves()
	for i in mini(bought.size(), 3):  # their categories show on signs above them
		InventoryManager.set_shelf_category(bought[i], ["stationery", "personal_care", "drinks"][i])
	var fill := [["ballpoint_pen", 5], ["hand_soap", 12], ["mineral_water", 24]]
	InventoryManager.carry_limit = 99  # capture shortcut: one trip per shelf
	for i in mini(bought.size(), fill.size()):
		var box := InventoryManager.add_delivery_box(fill[i][0], fill[i][1])
		InventoryManager.open_box(box)
		InventoryManager.select_hand(7)
		InventoryManager.move(box, c, fill[i][0], fill[i][1])
		InventoryManager.move(c, bought[i], fill[i][0], fill[i][1])
	var first := game.map.find_child(bought[0], true, false) as Node2D
	game.player.global_position = first.global_position + Vector2(56, -36)
	game.player.set_facing("down")
	game.player.snap_camera()
	await _frames(10)
	await _shot("36_three_bought_shelves")
	# Category signs (user request, 2026-12-07): over a gondola's printed sign when it has
	# none for the chosen category (the shelf must be empty to change it).
	var gondola_a := game.map.find_child("SnackShelfA", true, false) as Node2D
	var gondola_id := (gondola_a.get_node("Shelf") as Shelf).fixture_id
	var moved_out: Array = InventoryManager.get_stacks(gondola_id).duplicate(true)
	for stack: Dictionary in moved_out:
		InventoryManager.move(gondola_id, "rack_a", str(stack["product"]), int(stack["qty"]))
	var keep := InventoryManager.get_shelf_category(gondola_id)
	InventoryManager.set_shelf_category(gondola_id, "bakery")
	await _frames(10)
	await _shot("36b_category_signs")
	InventoryManager.set_shelf_category(gondola_id, keep)
	for stack: Dictionary in moved_out:
		InventoryManager.move("rack_a", gondola_id, str(stack["product"]), int(stack["qty"]))
	# The chest-style shelf view (user request 2026-12-05): a tap of E with empty hands.
	var snack_b := game.map.find_child("SnackShelfB", true, false) as Node2D
	game.player.global_position = snack_b.global_position + Vector2(0, 22)
	game.player.set_facing("up")
	game.player.snap_camera()
	await _frames(5)
	game.stocking.try_view(snack_b.get_node("Shelf") as Interactable, game.player)
	await _frames(5)
	await _shot("37_shelf_view")
	var shelf_view := game.get_node("UI/ShelfView") as ShelfView
	shelf_view._set_hover(0)
	await _frames(20)
	await _shot("38_shelf_view_tooltip")
	game.stocking.close()
	# Universal storage rules (user request 2026-12-05): a solid box, "E Take / Hold E Carry",
	# and holding stock at an empty box, "E Put in / F Take".
	InventoryManager.select_hand(5)
	var tea_id := InventoryManager.add_delivery_box("green_tea", 12)
	await _frames(3)
	var tea: DeliveryBox = null
	for node in game.map.find_children("*", "DeliveryBox", true, false):
		if (node as DeliveryBox).fixture_id == tea_id:
			tea = node
	game.player.global_position = tea.global_position + Vector2(0, 18)
	game.player.set_facing("up")
	game.player.snap_camera()
	await _frames(10)
	await _shot("39_box_take_or_carry")
	game.stocking.take_out(tea, game.player)
	await _frames(10)
	await _shot("40_box_emptied_put_in_or_take")
	# The bag (user request 2026-12-07): I or Tab, then a stack carried on the cursor.
	game.open_inventory()
	await _frames(5)
	await _shot("41_inventory")
	var bag := game.get_node("UI/InventoryScreen") as InventoryScreen
	bag.cursor = ItemTransfer.pick({}, ItemTransfer.BAG, 5, "", "half")
	bag.refresh()
	get_viewport().warp_mouse(bag.bag_grid.get_slot_global_rect(7).get_center())
	await _frames(5)
	await _shot("42_inventory_carrying_half")
	bag.close()
	await _frames(2)
	# The storage screen with the bag below it, on the tea box.
	game.stocking.try_view(tea, game.player)
	await _frames(5)
	await _shot("43_storage_screen_box")
	game.stocking.close()
	# Milestone 4: the Open/Close sign by the door, the daily report, and the customers.
	var sign := game.map.find_child("OpenSign", true, false) as Node2D
	game.player.global_position = sign.global_position + Vector2(0, -20)
	game.player.set_facing("down")
	game.player.snap_camera()
	await _frames(10)
	await _shot("44_open_sign_closed")
	game.flip_open_sign()
	await _frames(10)
	await _shot("45_open_sign_open")
	EconomyManager.record_sale([{"product": "green_tea", "qty": 2, "price": ProductDatabase.get_price("green_tea")},
		{"product": "potato_chips", "qty": 1, "price": ProductDatabase.get_price("potato_chips")}], "cash")
	EconomyManager.record_sale([{"product": "fizz_soda", "qty": 1, "price": ProductDatabase.get_price("fizz_soda")}], "card")
	game.flip_open_sign()
	await _frames(10)
	await _shot("46_daily_report")
	game.daily_report.close()
	for i in 4:
		var looks := Sprite2D.new()
		looks.texture = load("res://assets/characters/customers/customer_%d.png" % (i + 1))
		looks.hframes = 6
		looks.vframes = 4
		looks.frame = [0, 2, 12, 20][i]
		looks.position = sign.global_position + Vector2(-24 + i * 22, -40)
		looks.offset = Vector2(0, -22)
		game.map.add_child(looks)
	await _frames(5)
	await _shot("47_customer_looks")

	# World map Stage A (WORLD_MAP.md): the new districts and connections.
	var views := [
		["central_town", Vector2(416, 200), "48_central_north_lane"],
		["residential", Vector2(512, 640), "49_residential_entry"],
		["residential", Vector2(240, 300), "50_residential_upper_homes"],
		["residential", Vector2(640, 250), "51_community_garden"],
		["residential", Vector2(384, 610), "52_clinic_and_lower_homes"],
		["residential", Vector2(900, 300), "53_theo_garage"],
		["central_town", Vector2(120, 140), "54_central_hokora_path"],
		["market_street", Vector2(260, 500), "54b_market_south_shops"],
		["market_street", Vector2(900, 500), "54c_market_bookstore_bakery"],
		["market_street", Vector2(200, 260), "55_market_street_woodworks"],
		["market_street", Vector2(480, 250), "56_market_street_shops"],
		["market_street", Vector2(860, 260), "57_market_street_east"],
		["market_street", Vector2(592, 400), "58_market"],
		["dahl_woodworks", Vector2(144, 150), "59_workshop_interior"],
	]
	for view: Array in views:
		if game.map.map_id != view[0]:
			await game.change_map(view[0], _first_spawn(view[0]))
			await _frames(20)
		game.player.global_position = view[1]
		game.player.set_facing("down")
		game.player.snap_camera()
		await _frames(10)
		await _shot(view[2])
	# The M town map (user request 2026-12-07).
	await game.change_map("market_street", "from_woodworks")
	await _frames(20)
	game.open_town_map()
	await _frames(5)
	await _shot("60_town_map")
	game.town_map.close()


func _first_spawn(map_id: String) -> String:
	var map := (load(MapRegistry.get_scene_path(map_id)) as PackedScene).instantiate() as GameMap
	var spawn_id: String = map.get_spawn_ids()[0]
	map.free()
	return spawn_id


func _walk(action: String, seconds: float) -> void:
	Input.action_press(action)
	await get_tree().create_timer(seconds).timeout
	Input.action_release(action)
	await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(out_dir.path_join(shot_name + ".png"))
	print("Captured ", shot_name)


func _action_event(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event
