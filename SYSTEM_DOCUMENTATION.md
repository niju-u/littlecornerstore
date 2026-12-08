# System Documentation

Reference for each implemented system. Milestone 1 systems are listed below.

## GameState (`scripts/core/game_state.gd`, autoload)

Session data only.

| API | Purpose |
|---|---|
| `new_game()` | Reset everything and start a session. |
| `end_session()` | End the session (return to menu). |
| `set_flag(id, value=true)`, `get_flag(id, default=false)` | Persistent story and interaction flags. Values must be JSON-safe. |
| `set_player_location(map_id, position, facing)` | Record the player's location. |
| `to_dict()` / `from_dict(data) -> bool` | Serialization. `from_dict` validates everything first and changes nothing on bad data. |

Signals: `session_started`, `session_ended`, `flag_changed(id, value)`.

Playtime accumulates in `_process` and stops while the tree is paused.

## SaveManager (`scripts/save/save_manager.gd`, autoload)

| API | Purpose |
|---|---|
| `save_game() -> Error` | Atomic write of `build_payload()` (temp file → verify → back up the previous valid save → rename). |
| `load_game() -> Error` | Main file, then backup. Loads into GameState. |
| `has_valid_save() -> bool` | Drives the Continue button. |
| `delete_save()` | Removes the slot, its backup and any temp file. |
| `read_save_file(path) -> Dictionary` | Parse, validate and migrate one file. Returns `{}` if invalid. |
| `save_dir` | Overridable folder. Tests use `user://test_saves`. |

Signals: `game_saved(path)`, `game_loaded(path)`, `save_failed(error)`.

## SaveMigrator (`scripts/save/save_migrator.gd`)

`migrate(data, target_version) -> Dictionary` upgrades data one version at a time. It returns `{}` for a missing or invalid version, or one newer than the game. To add a migration, add `_migrate_vN_to_vN1` and a matching `match` branch.

## SceneManager (`scripts/core/scene_manager.gd`, autoload)

`fade_out()` / `fade_in()` cover in-game map changes. `is_fading` is true in between, and the pause menu ignores Esc while it is set.

`change_scene(path, fade_time=0.25)` fades out, changes the scene, unpauses the tree, then fades in. It ignores calls while `is_changing` is true.

## Player (`scenes/player/player.tscn`, `scripts/player/player.gd`)

- **Movement:** strict four-direction, last pressed wins. Speed is set by `move_speed` (80 px/s). It uses `move_and_slide()` in floating motion mode, so it doesn't depend on frame rate.
- **API:**

| Member | Purpose |
|---|---|
| `facing` | Current direction (down, up, left, right). |
| `set_facing(dir)` | Turn the player. |
| `input_locked` | Stops movement and interaction. |
| `set_camera_limits(rect)` | Keep the camera inside the map. |
| `snap_camera()` | Jump the camera to the player with no glide. |

- **Signals:** `interaction_requested(target)`, `facing_changed(facing)`.
- **Animation:** sets `Sprite.frame = row * 6 + column` (see ART_GUIDE.md).
- **Collision:** a 12×6 box at the feet, on layer 2 with mask 1.

## InteractionDetector (`scripts/player/interaction_detector.gd`)

An Area2D (14×14) placed in front of the player according to facing. It masks layer 3. Every physics frame it picks the closest enabled `Interactable` and emits `target_changed(target)`.

## Interactable (`scripts/objects/interactable.gd`)

Add it as an Area2D, with a CollisionShape2D, to any object.

| Export | Purpose |
|---|---|
| `prompt_text` | Verb shown in the prompt, e.g. "Check". |
| `messages` | Lines shown every time. |
| `first_time_messages` + `seen_flag` | Shown once. The flag persists in saves. |
| `prompt_offset` | Where the prompt floats. |
| `enabled` | Turns the interaction on or off. |

`interact(interactor) -> PackedStringArray` returns the lines to show and emits `interacted`. Later milestones can connect to that signal or extend the class.

## GameMap (`scripts/maps/game_map.gd`)

| Member | Purpose |
|---|---|
| `map_id`, `display_name`, `map_size_tiles` | Exported map info. |
| `get_bounds()` | Map rectangle in pixels. |
| `get_spawn_position(id)` | Spawn point, falling back to the center with a warning. |
| `has_spawn(id)` | Whether a spawn point exists. |
| `clamp_to_bounds(pos)` | Keep a position inside the map. |
| `get_entities_root()` | The y-sorted node the player is added to. |
| `kind` | `"exterior"` or `"interior"`. |
| `get_spawn_facing(id)` | The facing stored on a spawn, or `""`. |
| `get_spawn_ids()`, `get_exits()`, `get_doors()` | Used by the game scene and the data tests. |

It builds four boundary walls automatically.

## MapDoor (`scripts/objects/map_door.gd`)

An `Interactable` with `target_map` and `target_spawn`.
- With a target, its lines (often first-visit only, through `first_time_messages` + `seen_flag`) show first, then the map changes. With no lines, the map changes at once.
- Without a target it is a plain interactable, for example a closed shop.

## MapExit (`scripts/maps/map_exit.gd`)

A walk-in Area2D (mask: player layer) with `target_map` and `target_spawn`. It emits `player_entered`. The builder creates these from the props JSON `exits`.

## MapRegistry (`scripts/maps/map_registry.gd`)

Static lookup of map id → scene path from `data/maps/maps.json`.

## WorldMap (`scripts/maps/world_map.gd`)

Static lookups over `data/maps/world.json`, the single source for how Hanamori fits together:
- districts and `get_district_of(map)`;
- named locations (`get_location(id)` → map and spawn marker), for NPC schedules in Milestone 5;
- connections, `get_lock_for(map, exit)`, and `is_locked(lock)` (a GameState flag);
- `get_route(from, to)`: a breadth-first search over open connections;
- the town map overview: `get_overview()`, `to_overview(map, pos)` (interiors map to the door outside), `get_map_pixel_size`, `get_spawn_point`.

The map builder copies each connection's `lock` onto its MapExit or MapDoor (`lock_id`). A locked exit shows a toast and steps the player back; a locked door shows the lock's message.

## Game scene (`scripts/main/game.gd`)

Loads the map named in GameState and creates exactly one player.

- `sync_state()` copies the player's position and facing into GameState. `save_game()` syncs, then saves.
- Routes interactions to the MessageBox, saves from the pause menu, and quick-saves with F5.
- Shows the location name on entry and after every map change.
- `change_map(map_id, spawn_id) -> bool` (awaitable): fades out, swaps the map and player, places the player at the spawn with its facing, and fades in. It returns false for an unknown map or while another transition runs (`is_transitioning`). Quick save, pause and interactions are blocked during a transition.
- `map_changed(map_id)` signal.

## ProductDatabase / SupplierDatabase (`scripts/inventory/`)

Static, read-only lookups over the JSON data.

- `ProductDatabase`: `has_product`, `get_product`, `get_ids`, `get_product_name`, `get_description`, `get_category`, `get_subcategory`, `get_storage`, `get_price` (promo price when set), `get_cost`, `get_case_size`, `get_max_stack`, `fits_shelf(product, shelf_type)`, `shelf_refusal(product, shelf_type, category = "")` (with a chosen category only that category fits; storage always applies), `get_compatible_shelf_types`, `get_icon` (16x16), `get_mini` (5x7 shelf sprite), plus shelf type lookups.
- Categories and subcategories (section 4B) live in `data/products/categories.json`: `get_category_ids`, `get_category_name`, `get_subcategory_ids`, `get_subcategory_name`, `get_subcategory_parent`, `filter_products`, `categories_of`, `validate()`. Adding a category is a JSON edit.
- `SupplierDatabase`: `has_supplier`, `get_supplier`, `get_ids`, `get_products`, `sells`.

## InventoryManager (`scripts/inventory/inventory_manager.gd`, autoload)

The stock ledger (CLAUDE.md sections 4A and 4B). Locations have a kind: `box`, `storage`, `hand` (`hand_1`..`hand_9`, the hotbar), `shelf` or `basket`. `"carried"` is an alias over the loose hand stacks (12 units in total).

| Call | Does |
|---|---|
| `can_move(from, to, product, qty, to_slot = -1)` | `""` if allowed, otherwise a player-facing reason |
| `max_movable(from, to, product, to_slot = -1)` | The most units that can move now |
| `move(from, to, product, qty, to_slot = -1, from_slot = -1)` | All or nothing. Without `to_slot`, a shelf fills spaces holding the product, then empty spaces. |
| `swap_hands(a, b)`, `remove_units(loc, product, qty)`, `remove_flatpack(box)` | Rearranging the bag, and taking stock out of the game when it is sold back. Moves between two loose bag slots ignore the carry limit. |
| `open_box(id)`, `add_delivery_box(product, qty)` | Boxes start closed. An emptied box stays where it is (on the floor or in hand) until it is carried and E at an empty spot flattens it. |
| `select_hand(i)`, `get_hand(i)`, `get_selected_hand()`, `held_location()` | The hotbar. `held_location()` is the held box, the selected loose stack, or `""`. |
| `pick_up_box(id)`, `put_down_box(id, pos, map_id)`, `discard_empty_box(id)`, `get_box_position`, `get_box_map` | Whole boxes in hands (at most 3). Boxes go down on any map. |
| `set_shelf_name`, `reset_shelf_name`, `get_shelf_name`, `get_suggested_shelf_name` | Display names only. They never change rules or contents. |
| `set_shelf_category(id, category)`, `get_shelf_category(id)` | The category chosen when an empty shelf is placed (`""` = mixed). Refused while the shelf holds stock. |
| `take_for_customer(shelf, product, qty, basket)`, `clear_basket(basket)` | For Milestone 4 customers |
| `count`, `total_units`, `total_in_store`, `get_stacks`, `get_shelf_slots`, `get_shelf_info`, `get_location_ids(kind)`, `carried_total` | Read-only queries (copies) |
| `add_flatpack_box(kind)`, `is_flatpack(id)`, `get_flatpack_kind(id)`, `use_flatpack(id)` | Flat-pack boxes: a bought shelf waiting to be set up. They hold no stock. |
| `add_bought_shelf(kind, id = "")`, `remove_bought_shelf(id)`, `get_bought_shelves()`, `get_shelf_furniture_kind(id)` | Bought shelves (`shelf_bought_N`), sized from the kind's `shelf` entry in `furniture.json`. Only an empty bought shelf can be removed. |
| `reset_to_starter()`, `to_dict()`, `from_dict()`, `is_valid_section()` | New game and saving |

Signals: `location_changed(id)`, `box_added(id)`, `box_removed(id)`, `stock_moved(from, to, product, qty)`, `shelf_renamed(id)`, `shelf_category_changed(id)`, `hotbar_changed`, `hand_selected(i)`, `shelf_added(id)`, `shelf_removed(id)`.

A box takes stock whether held or on the floor: one product per box, up to a full case; an empty box takes any one product. A flat-pack refuses with "That's a flat-pack shelf, not a box for stock."

## StoreManager (`scripts/store/store_manager.gd`, autoload)

`business_funds`, `pending_orders`, `furniture` (moved fixtures: id → cell and facing; `get/set_furniture_placement`, signal `furniture_moved`). `quote(supplier, {product: cases})` returns subtotal, cases, discount and total. `can_order()` returns a reason or `""`. `place_order()` charges once and queues the order. `deliver_pending()` adds one box per case and clears the queue. `get_furniture_price(kind)`, `can_buy_furniture(kind)` (a reason or `""`) and `buy_furniture(kind)` sell bought shelves for business funds. The kind goes into `pending_furniture`, and `deliver_pending()` turns it into a flat-pack box. Signals: `funds_changed`, `order_placed`, `orders_delivered`.

## Store views (`scripts/store/`)

| Script | Node | Behavior |
|---|---|---|
| `ProductContainer` | base, extends `Interactable` | `fixture_id` = ledger location. Redraws on `location_changed`. `opens_menu()` decides menu or messages. `can_lift()`: movable, empty, and the player's selected slot is empty. |
| `Shelf` | `Shelf` area in `stock_shelf`, `stock_fridge`, `fresh_chiller`, `candy_display`, `display_rack` scenes | Draws one mini per unit using the shelf type's `display` (or `display_side`) layout. Prompts: holding stock "E Stock / F Take"; empty hands "E Manage", plus "Hold E Move" when the shelf is empty (`get_secondary_key()`). `product_at()` for hover tooltips. |
| `DeliveryBox` | `scenes/store/delivery_box.tscn` | Solid (`Body` StaticBody2D). Prompt "E Take / Hold E Carry" with empty hands, "E Put in / F Take" holding stock, "E Carry" for a flat-pack. F opens it in the chest view. Title "Product xN" or "Empty box", open frame, product sprite on the label. |
| `StorageRack` | `Rack` area in `scenes/store/storage_rack.tscn` | Fill tag such as `16/120`. Prompt "E Take" (empty hands) or "E Put in / F Take" (holding stock). F opens the chest view; holding E moves an empty rack. |
| `Furniture` | `Furniture` child of every movable fixture | Kind from `data/store/furniture.json`: footprint, facings, side art, category options and sign frames. Places its root on the grid from StoreManager and keeps the sprite, collision and interaction zone in step. |
| `StoreFloor` | RefCounted | Grid rules. `for_map()` (store only) checks furniture spots with a reason. `boxes_for_map()` (any map) checks box tiles: walls, props, furniture, doorways, exits, other boxes. |
| `FurniturePlacer` | `Placer` node | Placement mode: arrows/WASD or the mouse move, R turns, E or click places, Esc or right click cancels. Emits `finished(placed)`. |
| `PlacementPreview` | runtime Node2D | Green (valid) or red (refused) ghost of the footprint and sprite. |
| `CarryingController` | `Carrying` node | E picks up a box. E with nothing in front (`Player.ground_interaction_requested`) puts the selected box down in front of the player, or on the nearest free tile (sides, then corners), on any map, or flattens an empty one. Shows a drop marker with "E Put down". |
| `OrderTerminal` | `Terminal` area in `order_terminal.tscn` | Opens the order menu. |
| `BagScreen` | base of the three screens below | The bag grid (`bag_rows` x `hotbar_size`, numbered top row, locked rows), the pending mouse cursor, tooltips (`item_focused`), `sound` and `refused` signals, closing on Esc/E/F/I/Tab or a click outside. |
| `ItemGrid` | built in code | A slot grid drawn with `UiStyle`. `slot_pressed(index, button, shift)` (a held right click repeats), `slot_hovered`. |
| `ItemTransfer` | `scripts/inventory/item_transfer.gd` | Static mouse-transfer rules: `pick` (all / one / half), `drop` (all / one, swaps in the bag), `quick_move`, `send_one`, `add_to_existing`, and the grid contents minus the cursor. The cursor is a pending move: nothing leaves its slot until `InventoryManager.move` runs. |
| `InventoryScreen` | `UI/InventoryScreen` | The bag (I or Tab, `game.open_inventory()`). A left click on a hotbar slot also selects it. |
| `ShopScreen` / `ShopList` | `UI/ShopScreen` | The shop counter, opened by `StockingManager.open_order_counter()` and `open_furniture_counter()` from a spec (rows, on_row, footer, tabs, sell, sell_price). |
| `UiStyle` | `scripts/ui/ui_style.gd` | Tube UI colours, `panel_box()`, `tag_box()`, `draw_slot()`, `draw_item()`. |
| `ShelfView` | `UI/ShelfView` in `game.tscn` | The storage screen (a `BagScreen`): the shelf, box or rack on top (`store_grid`, title from `category_title()`), the bag below, and "Add to existing stacks" (`add_to_existing()`). `take_slot(index, just_one)` takes a stack (or one) into the bag. Title from `category_title()`, one slot per space (`get_slot_contents()`), names under the slots. Emits `item_focused` / `item_unfocused` for the tooltip, and `closed`. |
| `FurnitureShop` | `Shop` area in `scenes/objects/furniture/wood_counter.tscn` (and on Henrik himself) | Henrik's counter in Dahl Woodworks. Reads `data/store/furniture_shop.json` (name, owner, greeting, stock). StockingManager opens the shop menu: one row per shelf with its price and size, disabled with a reason when it can't be bought. |
| `BoughtShelves` | `BoughtShelves` node in the store map | Spawns a scene for each placed bought shelf, and frees it when the shelf is removed. |
| `DeliveryArea` | `scenes/store/delivery_area.tscn` | One per map (the game adds it where missing). Shows the boxes on that map. In the store it also delivers pending orders and gives new boxes a free delivery cell. |
| carry visual | `Carry` sprite in `player.tscn` | Shows the selected hotbar slot (a box or the product). Follows facing and bobs while walking. A quick "reach" when one item is stocked or taken. |
| `StockingManager` | `Stocking` node in `game.tscn` | `stock_one(container)` (E) and `take_one(container)` (F) work on any `ProductContainer`, same sound and fly-to effect in opposite directions. `take_out(container)` is the empty-handed tap on a box or rack. `try_view()` opens the storage screen. `open_order_counter()` / `open_furniture_counter()` open the shop screen. It builds the shelf management panel and the category picker, which now opens beside the shelf (`screen_rect_of`). The shelf panel holds rename, suggested name, category, storage and take-back rows. |

## UI

| Component | Behavior |
|---|---|
| MessageBox | `show_lines(lines)`. Typewriter at 50 chars/s. Interact or Accept finishes the line, then advances. Emits `closed`. Handles input in `_input`, so the key that advances text never reaches the player. |
| InteractionPrompt | `show_for(target)` and `hide_prompt()`. Bobs gently and hides while the game is paused. |
| PauseMenu | Esc toggles it. Pausing the tree freezes gameplay, playtime and tweens. Emits `save_requested` and `main_menu_requested`. |
| ActionMenu | `open(title, rows, subtitle)`, `set_rows`, `close`. Rows carry text, icon, a right-hand note, an optional quantity picker (`qty`, `qty_min`, `qty_max`), `enabled` with a `reason`, and `confirm` and `changed` callables. W/S choose, A/D change the amount, E confirms, Esc closes. Mouse: click to choose, click again to confirm, wheel for the amount. Does not pause the game. |
| Hotbar | Bottom centre, slots 1-9: icon, quantity, a box badge, a highlight on the selected slot. Click or 1-9 to select. |
| ItemTooltip | The one item tooltip: icon, name, category > subcategory, description, quantity, prices, best-before and storage. Placed beside what it describes, never over it. |
| TooltipController | Feeds the tooltip from menu rows, hotbar slots (hover or a key press) and boxes or shelf products under the mouse. |
| TextPrompt | One-line text entry (shelf names). |
| CategoryPicker | One field showing a shelf's category. A click or E opens a dropdown, W/S move, E or a click chooses (applies and closes), and Esc closes the list, then keeps the category. `open(title, [[id, name]...], current, callback)`. |
| TownMap | M. The whole town from world.json's `overview`: built maps in beige with dots for shops, homes and public places, unbuilt districts dimmed, roads (solid, dashed when locked, dotted toward unbuilt districts), the sea on the east. The current area is ringed in pink and a blinking pink "You" marker shows the player (`get_marker()`). Interiors show the marker at their door. M, Esc or E closes it. |
| MainMenu | `refresh_continue()` enables Continue only when there's a valid save. New Game over an existing save asks first. |

## Controls

| Action | Keys |
|---|---|
| Move | W A S D / arrow keys |
| Interact / advance text | E, Space, Enter |
| Pause menu | Esc |
| Quick save | F5 |
| Town map | M |
| Menus (stocking, ordering) | W/S or arrows choose, A/D or arrows change amount, E confirms, Esc closes |
| Pick up a box / stock one | E |
| Take one back off a shelf (holding something) / open a panel | F |
| Put the selected box down / flatten an empty one | E with nothing in front |
| Move an empty shelf or rack | Hold E (tap E opens its panel) |
| Select hotbar slot | 1-9 |
| Turn furniture while placing | R |
