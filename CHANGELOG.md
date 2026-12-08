# Changelog

## [0.4.3] - 2026-12-07 - Visual benchmark for the master reference
- The user made `references/hanamori_master_reference.png` and `references/hanamori_style_sheet.png` the master reference for the game's look and layout.
- New playable benchmark `tools/art_test/benchmark.tscn` (art from `tools/art/benchmark.py`): Corner Stop inside and out, a bakery, the fountain corner of the square, a road with curbs and a crosswalk, trees, lamps, benches, flowers, walking townsfolk, collisions, a working door, and a dusk toggle.
- `docs/MASTER_REFERENCE_PLAN.md`: analysis of the reference, comparison with the project, the layout changes the master map asks for, and the plan. ART_GUIDE.md records the standard. Nothing in the game's maps has changed yet: they wait for approval.
- The trees' canopies are centred over their trunks (the cherry tree leaned).
- Four new townsfolk, `assets/characters/npcs/townsfolk_1..4.png` (`tools/art/townsfolk.py`), built from the same samples as the customers: a bob with a striped top, a high ponytail with overalls, big curly hair with an open jacket, and twin buns with a collar and scarf. They walk around the benchmark.
- The outdoor ground of every map is redrawn in the benchmark style (`tools/art/town_ground.py`, under the same tile names): grass, flagstone paths and pavements with curbs, warm roads, plaza, flowerbeds, fences and hedges.
- More depth, as in the reference: Corner Stop has a large blue hip roof seen from above, and the benchmark's square stands on a raised stone terrace with steps down to the road.
- `docs/concept/town_blueprint.png`: the proposed cut of the reference into playable district maps.

### Central Town (user: "Yes, start Central")
- New map `central_town` (48×34) replaces Corner Street and Town Square, laid out like the master reference: the clock-tower Town Hall, Corner Stop and the cottage on the north side of a paved square, the fountain with lamps and benches, a fenced cherry garden, the hokora and its locked footpath, and a stone terrace with steps down to the main road and bus stop.
- New art (`tools/art/central.py`, scenes from `tools/make_central_scenes.py`): the Town Hall, a new cottage with a terracotta roof, big green and cherry trees, lamp posts, park benches, the fountain, planters and flower bushes. Corner Stop's exterior uses the benchmark building.
- Terrace wall and steps tiles (`T`, `S` in layouts).
- The flower shop, café, bookstore and bakery moved to the south side of Market Street; its market stalls are gone.
- Exits renamed to `ToCentralTown`; spawns `from_central_town`, `from_hokora_path`, `at_town_hall`, `at_hokora`. `world.json`'s locations, connections and M-map overview follow the blueprint.
- Save version 6 moves players and boxes from the old maps into Central Town.
- Paving decals are petals, leaves and moss instead of cracks and litter.
- Fixed: the Town Hall's name board was cut off ("TOWN HAL"); it is now a framed board resting on the porch roof.

### Market Street redrawn (user: "Yes, redraw Market")
- All ten shops are redrawn in the master reference's style, each with its own architecture (`tools/art/market.py`, output in `assets/environments/market/`):
  - north of the road: Dahl Woodworks (a timber barn with a front gable and a lean-to of drying planks), Casa Sofia (peach stucco under a terracotta roof, arched windows of candlelit tables), Ribbon & Lace (a pink two-storey townhouse with a plum mansard roof and dormers), Santos Music (brick with a teal shopfront and a green roof, guitars in the window), Starlight Arcade (a flat-roofed navy block with a neon marquee) and Hanamori Auto (a block garage under a sawtooth metal roof, with a red car in the open bay);
  - south of the market: Petal & Stem (white boards and a sage roof, buckets of flowers), Lantern Cafe (timber frame, shingle gable with a coffee-cup sign, paper lanterns), Hanamori Books (a narrow brick townhouse with an indigo roof and a bay window of books) and Brooks Bakery (the approved benchmark bakery).
- `tools/make_market_scenes.py` points the building scenes at the new art (node names, doors and their lines are unchanged) and lays out the street: the shops are re-spaced to fit their new sizes, the map grows to 70×36 tiles so the south row has a front lane with lamps, a flowerbed strip and a hedge, and the door spawns follow the art.
- The street furniture uses the Central Town pieces: big trees, lamp posts, park benches, planters and flower bushes.

## [0.4.2] - 2026-12-07 - The town follows the user's town map picture, the reference art style, and the M town map

### Added

- **Town map (M)** (`scripts/ui/town_map.gd`, user request).
  - It shows the whole of Hanamori laid out like the user's picture, with the player's spot marked by a blinking pink "You".
  - Built areas are drawn with dots for shops, homes and public places, and districts still to come are dimmed.
  - Roads are drawn too, dashed when locked and dotted toward districts that don't exist yet.
  - It is drawn from the new `overview` section of `world.json`, so new districts appear without code changes.
- **East End** district (clinic and animal rescue, south-east of Corner Stop), planned for Stage B.

### Changed

- **The test area is redrawn in the style of the user's town map picture:**
  - Brooks Bakery as a two-storey townhouse: a steep slate hip roof with a front gable and a round lit window, warm weatherboard walls, cream sash windows with shutters and flower boxes, a sign board, a striped awning over the shopfront, wall lanterns, stone steps and flower hedges;
  - brighter, warmer grass, beige cobbles and deeper tree greens;
  - a cherry blossom tree.
- **Connections follow the picture:** Market Street joins Town Square's west road, and Corner Street (Corner Stop and the cottage) joins its east road, with the closed coast road beyond.
  - Corner Street's south path is closed toward the East End.
  - Market Street's north lane is closed toward Riverside Park.
  - The locked shortcut is now the overgrown hokora footpath from Corner Street up to the homes (`hokora_path`), replacing Market Street's delivery gate.
- Tests updated for the new roads, plus tests for the town map. 195 tests pass.

## [0.4.1] - 2026-12-07 - World map Stage A (Henrik's workshop, Residential, Market Street) and the art direction test area

### Added

- **Location and transition system** (WORLD_MAP.md section 6).
  - `data/maps/world.json` lists the districts, 28 named locations (each pointing at a spawn marker), every connection between maps, and the locks.
  - `WorldMap` (`scripts/maps/world_map.gd`) reads it, with lookups for districts, locations and locks, and a breadth-first `get_route()` between maps for NPCs in Milestone 5.
  - `MapExit` and `MapDoor` have a `lock_id`. The map builder copies it from the connection, so `world.json` stays the one source.
  - A locked exit shows its message and steps the player back; a locked door shows its message.
- **Residential Neighborhood** (64×44), north of Town Square through a new lane.
  - Ten homes in six house styles, each with its own door text and a nameplate mailbox: Ayu, Luna, Clara, Emi and Theo (with a garage) on the upper lane; Mika, Sora, Oliver, Sofia and Daniel on the lower lane.
  - The Hanamori Clinic, the clinic garden and a fenced community garden with its own notice board.
  - Closed-road barriers toward Riverside Park (west) and the Coastal District (east).
- **Market Street** (70×32), south of Corner Street through a new path.
  - **Dahl Woodworks**, a timber craftsman's workshop with a lean-to woodpile, which doubles as the hardware shop.
  - Casa Sofia, Ribbon & Lace, Santos Music, Starlight Arcade and Hanamori Auto, all standing and closed ("Opening soon").
  - A market square with stalls, benches and a notice board. Henrik's old lumber cart is parked there.
  - A padlocked back gate to Corner Stop's yard, the first locked path (`delivery_gate`, opened later by a store upgrade).
  - The station road is closed for now.
- **Dahl Woodworks interior** (18×13): plank walls (a new `b` wall tile), a workbench under a tool wall, a lathe, lumber racks, furniture samples, flat-packs and the counter. Henrik stands behind the counter and sells shelves from it.
- **Art direction test area** (`tools/art_test/`, `tools/art/art_test.py`, `assets/art_test/`), for the user's "Detailed, Dimensional Pixel Art" direction (CLAUDE.md section 18). It has:
  - a detailed bakery front, a tree, a street lamp and a bench;
  - grass and cobbles with grass edges as a real TileMapLayer;
  - the player beside the shop;
  - a dusk mode with lit windows and lamp glow (press D).

  The town is redrawn in this style only after the user approves it.
- Tests: world.json matches every exit and door, locations point at real markers, routes, and walking the new connections (south path, north lane, workshop door, and the locked gate before and after its flag). 193 tests pass.

### Changed

- **Town Square** is 44 tiles wide (4 columns added at the plaza centre) to fit the north lane. The crosswalk lines up with the lane, and the coast road east is closed with barriers. Henrik and his cart left the square.
- **Corner Street** has a south path to Market Street, and the hokora lane toward Riverside Park is closed with a barrier.
- Corner Stop's Open/Close sign is now in `corner_stop_props.json`, so rebuilding the maps keeps it.
- Scripts, scenes, data and tool files use LF line endings throughout. They were mostly CRLF, and new LF map files broke a layout test.

## [0.4.0] - 2026-12-07 - Milestone 4 begins: Hana coins, customer looks, the Open/Close sign and the daily report

Milestone 4 decisions from the user are recorded at the top of CLAUDE.md section 5.

### Added

- **Hana coins.** Hanamori's money is shown everywhere as `100 H` (`Money.format`, `scripts/economy/money.gd`). This covers the funds, shop rows, tooltips, order totals and messages.
- **Four customer looks** (`assets/characters/customers/customer_1..4.png`), made from the user's two sample sheets by `tools/art/import_customer_sheets.py`:
  - they use the player's 6×4 grid of 32×48 frames, with a 4-direction walk;
  - they differ in clothes, hair, skin, a cap and headbands;
  - the samples are kept in `docs/concept/`.
- **Sprite reference for townsfolk (user, 2026-12-07).** Every other NPC and generic townsperson also uses those samples as the reference for their sprites (CLAUDE.md section 5, ART_GUIDE "Characters").
- **EconomyManager** (new autoload):
  - It tracks the business day, whether the store is open, reputation (0–100, starting at 20, +1 per sale and −1 per walkout) and the day's ledger: takings, cost of goods, sales, items, walkouts, items sold and how people paid.
  - `record_sale()` is the one place a sale is paid into business funds, and it is counted once. It refuses empty or unknown sales.
  - Tuning lives in `data/balance/economy.json`.
- **Open/Close sign** (`scenes/store/open_sign.tscn`): an A-frame board inside Corner Stop's door, left of the mat. E opens the store ("Corner Stop is open!"). E again closes it: the day ends, the game autosaves into the new day, and the daily report is shown.
- **Daily report** (`scripts/ui/daily_report.gd`): a charcoal panel showing customers served, items sold, takings, cost of goods, profit, customers who left without buying, the best seller, takings per payment method, reputation and business funds. E, Enter, Esc or Done closes it.

### Changed

- **Henrik Dahl redrawn** in the townsfolk style (user request). He is built from the boy sample:
  - sandy hair with his maroon headband, and a short beard;
  - a green shirt under a carpenter's apron with a pencil in the pocket.

  His sheet is now the full 4-direction grid, ready for walking in Milestone 5. `IdleNpc` plays the idle frames of the row he faces. The hand-drawn version in `characters.py` is gone. Customers' second idle frame now "breathes" as well.
- **Saves are version 5.** They have a new `economy` section. Older saves load with day 1, the store closed and the starting reputation.

### Tests

- `test_economy_manager.gd` (7 tests), `test_open_sign.gd` (2 tests), `test_character_sheets_share_the_player_grid`. 186/186 pass.
- New captures: `44_open_sign_closed`, `45_open_sign_open`, `46_daily_report`, `47_customer_looks`.

## [0.3.8] - 2026-12-07 - Walk while moving shelves, category signs, new Corner Stop front

Requested by the user.

### Changed

- **Walk while carrying a fixture.** Holding E on an empty shelf (or setting up a flat-pack) no longer freezes the player. The player walks around with it, and the green or red ghost sits on the tiles in front of them, turning with them. Moving the mouse puts the ghost under the cursor until the player walks again. E places it, R turns it and Esc cancels, as before. Map exits are blocked while carrying ("Put it down first."), and other prompts are hidden. The player stands still only while choosing the category afterwards. (`FurniturePlacer.cell_in_front`)
- **Category signs.** A shelf set to one category shows a small sign with that category's word above it (SNACK, DRINK, FOOD, FRESH, BAKERY, DAILY, CARE, PAPER, SEASON), in that category's colour. The words and colours are data (`sign` and `sign_color` in `categories.json`; `ProductDatabase.get_category_sign` / `get_category_color`). Mixed shelves show none.
- **Gondola signs are always right.** The gondola's printed signs only exist for Snacks, Instant Food and Household. Other categories were mapped to the nearest printed sign, so a Bakery shelf still said SNACK. Now only exact matches use a printed sign. Any other category draws its own sign over the printed one (`sign_rects` in `furniture.json`; the narrow side sign shows the first letter).
- **Corner Stop front, third version.** A modern one-storey konbini after the user's newest reference picture (layout idea only):
  - a rooftop housing;
  - a wide lit sign with a green and an orange band and a cream "Corner Stop" oval with the logo, lit from a lamp bar;
  - three SALE price boards;
  - a full glass front lit from inside: a drink fridge, shelves, a 20% poster, a cardboard cat mascot in a Corner Stop apron and a magazine rack, with the sliding door in the middle.

  Same size and door position. The title backdrop and app icon were regenerated. The two-storey machiya fronts from 0.3.7 and earlier today are replaced.

### Tests

- `test_walk_while_carrying_a_shelf`, `test_category_sign_above_a_placed_shelf` (including the Bakery gondola). 176/176 pass.

## [0.3.7] - 2026-12-07 - Panel tubes, bigger conversation box, two-storey Corner Stop

Requested by the user, with two photos of traditional-style konbini fronts as references for the building style only (no real brand names, logos or signs copied).

### Changed

- **UI frames:** a square charcoal tube (dark edges, a light line along the middle, 5 px) is back around every panel: the hotbar, bag, shop and storage screens, their tabs, the pause menu and the conversation box. Slots, tags and tooltips stay flat squares.
- **Highlights are thinner:** the selected-slot ring is 1 px (was 2) and a hovered or focused button's pink tube is 2 px (was 4).
- **Conversation box:** text at twice the UI font size (18), a taller and wider box with more padding, a larger next arrow, and a nameplate above the box for whoever is speaking (`speaker` on Interactable; hidden when empty). Ready for Milestone 7's NPCs.
- **Corner Stop exterior** is now a two-storey machiya-style shop at the same 208×168 size: tiled upper roof, slate plaster upper floor with three wooden lattice windows, a tiled lower roof, a cedar sign beam with cream "Corner Stop" lettering and the brand tile, wooden posts, a glass shop window under a red welcome strip, the sliding door, a plaster-and-slat right bay with a paper lantern, and a green nobori banner. The upper floor is decoration only; there are no stairs. The door, window and collision positions are unchanged. The title screen backdrop and app icon were regenerated from it.

### Tests

- `test_message_box_text_size_and_nameplate`. 174/174 pass.

## [0.3.6] - 2026-12-07 - Charcoal UI, flat squares

Requested by the user: the UI uses the game's own palette instead of the warm wood/tube colours, and every frame is a flat square with no border. (0.3.7 puts a square tube back around panels.)

### Changed

- **Palette:** charcoal panels (#1c1a20), light text (#e8e4ea), dusty-pink accent (#e7b9c8 / #d3a0b1), across the hotbar, bag, shop and storage screens, menus, the category picker, tooltips, prompts and world tags. `UiStyle.CREAM` / `CREAM_DK` are renamed `FILL` / `FILL_HI`.
- **Shape:** `tools/art/ui.py` draws panels, buttons and slots as flat squares (no tube rings, no rounded corners). The tag, tooltip, LineEdit, shop row and portrait boxes lost their borders and corner radii. Buttons darken when pressed. A hovered or focused button keeps the pink tube border, now square.
- Screen dims and the portrait backgrounds are neutral charcoal instead of warm brown and sky blue.

### Fixed

- The first tooltip shown (for example hovering a hotbar slot right after starting) measured its wrapped description before the label had a width. The tooltip then ran the full height of the screen. The description now wraps at a fixed width (test: `test_first_show_is_a_sensible_size`).
- The capture tool waits for the tooltip's fade-in before shooting.

## [0.3.5] - 2026-12-07 - Bag, storage and shop screens; tube UI

Requested by the user, with three screenshots of another game used as layout references only. Recorded in CLAUDE.md section 4B and rule 40.

### Added

- **Bag screen** (`InventoryScreen`, I or Tab): 3 rows of 9 slots. The top row is the hotbar (numbered), and rows 2-3 are locked (`bag_rows` / `bag_unlocked_rows` in `stocking.json`). Below the grid: the player, business funds, carrying and boxes.
- **Shop screen** (`ShopScreen`, `ShopList`): portrait, greeting, a scrolling list with category headers and supplier tabs, business funds and the bag at the bottom right. It replaces the order terminal's and Henrik's list menus.
- **Selling back** at `sell_back_rate` (0.5) into business funds: `StoreManager.get_sell_price` / `can_sell` / `sell`, and `get_flatpack_sell_price` / `sell_flatpack`. The tooltip shows "Sells back for".
- **Mouse transfers** (`ItemTransfer`): a pending cursor (pick all / one / half, drop all / one), shift-click quick moves, a right click on a bag slot to send one item, "Add to existing stacks", and swapping bag slots. They are built on `InventoryManager.move`, the new `swap_hands` and `remove_units`.
- `BagScreen` (shared base), `ItemGrid` (slot grid, right-click repeat), `UiStyle` (colours and slot drawing).
- Tube UI art from `tools/art/ui.py`: panel, buttons, slots, a locked slot and icons (bag, box, rack, shelf, add-to-stacks).
- 9 tests (`test_bag_screens.gd`) and capture shots 41-43. Shots 19 and 34 now show the shop screens.

### Changed

- **The storage screen** (`ShelfView`) now shows the shelf, box or rack on top and the bag below. Names moved into the tooltip. `slot_clicked` became `take_slot()`.
- **The category field** appears beside the shelf that was just put down (`StockingManager.screen_rect_of`).
- **The whole UI** uses warm tube frames, cream fills, brown text and a coral accent: the theme, hotbar, tooltip, prompts, menus, tags and the rack fill tag.
- Moves between two loose bag slots ignore the carry limit, since nothing more is being carried.

**Tests:** 172, all passing.

## [0.3.4] - 2026-12-05 - One set of rules for every storage

Requested by the user. Recorded in CLAUDE.md section 4B and rule 39.

### Changed

- **Shelves, boxes and racks follow the same rules.** Holding stock, E puts one item in and F takes one out, at any of them. A floor box now takes stock back: its own product up to a full case, or any one product when it is empty.
- **Boxes:** with empty hands a tap of E takes the product out (as many as can be carried) and leaves the box. Holding E carries the box. F opens it visually in the chest-style view. The prompt reads "E Take / Hold E Carry", or "E Put in / F Take" while holding stock. An emptied box stays on the floor until carried and flattened.
- **Racks:** a tap of E takes their first product, F shows everything on them in the chest view, and holding E moves an empty rack. The old box and rack list menus are gone.
- **Chest view:** also used for boxes and racks. A left click on a slot takes as many as can be carried, a right click takes one, and a click outside closes it.
- **Category picker:** only the field and its dropdown, with no panel background or title.
- **Solid boxes:** delivery boxes have a collision body. Put-down spots never overlap the player, and StoreFloor checks boxes live rather than treating them as walls.

### Added

- `StockingManager.take_out()`, a generic `stock_one()` / `take_one()` for any `ProductContainer`, the `view_refused` signal, and `ShelfView.slot_clicked`.
- Tests for solid boxes, tap-to-take, the box view and the universal rack rules. Capture shots 39-40. Shots 18 and 28 now show the box and rack views.

### Fixed

- The chest view no longer logs a typed-array error when its tooltip is cleared after closing.

**Tests:** 163, all passing.

## [0.3.3] - 2026-12-05 - Chest-style shelf view

Requested by the user. Recorded in CLAUDE.md section 4B.

### Added

- `ShelfView` (`scripts/ui/shelf_view.gd`, node `UI/ShelfView`). With empty hands, a tap of E on a shelf opens it, like looking into a chest. The shelf's category is on top: the chosen category, otherwise the one category on the shelf, or "Mixed". Below it is one slot per space with the product's icon, count and name, and no other text. It updates as stock changes. Hovering a slot, or moving with A/D or the arrows, shows the item tooltip. E, Esc, F or a right click close it.
- `StockingManager.try_view()`. The tooltip controller has a new `view` source.
- 5 tests (`test_shelf_view.gd`) and capture shots 37-38.

### Changed

- With empty hands a shelf's prompt says "E Open" (was "E Manage"). F still opens the management panel (rename, category, storage, take back). Racks and the order terminal are unchanged.
- `StockingManager.close()` also closes the shelf view.

**Tests:** 160, all passing.

## [0.3.2] - 2026-12-04 - Bought shelves and the furniture maker

Requested by the user after section 4B. Recorded in CLAUDE.md section 4B and rule 38.

### Added

- **Henrik Dahl, furniture maker:** a standing NPC with a two-frame idle (`scenes/npcs/henrik_dahl.tscn`, `scripts/npc/idle_npc.gd`) and his hand cart (`lumber_cart.tscn`) in Town Square, right of the fountain. "E Shop" opens Dahl Woodworks (`FurnitureShop`, `data/store/furniture_shop.json`). The name is a placeholder.
- **Three shelf sizes:** `tier_shelf_small` / `medium` / `large` in `furniture.json` hold 1, 2 or 3 spaces of 8 items (8, 16, 24) and cost 600, 1100 and 1500 in business funds. They use the new `general_shelf` type, which takes anything that needs no fridge. There is new art for the three shelves and the flat-pack box.
- **Flat-packs:** a bought shelf arrives at Corner Stop as a flat-pack box with the next delivery (`StoreManager.pending_furniture`). Carry it like any box. Inside the store, E at an empty spot ("E Set up shelf") starts placement, and placing it uses up the flat-pack and opens the category field. Esc gives the flat-pack back. Outside the store, E just puts it down.
- **Bought shelves in the ledger:** `InventoryManager.add_bought_shelf` / `remove_bought_shelf` / `get_bought_shelves`, ids `shelf_bought_N`, spawned by `BoughtShelves` in the store map. Saved as `bought_shelves` and `next_shelf`. Flat-pack boxes save their `furniture` kind.
- Capture shots 33-36 and 11 new tests (`test_bought_shelves.gd`).

### Changed

- The five cells on the customer side of the checkout counter are now kept clear of furniture and boxes. The refusal reads "This spot has to stay clear." (was "Keep the doorways clear.").
- Built-in shelves are unchanged and still move when empty.

### Fixed

- A broken line in `hotbar.gd` from the flat-pack change stopped the hotbar script from loading.

**Tests:** 155, all passing.

## [0.3.1] - 2026-12-04 - Section 4B: store organization

Follows CLAUDE.md section 4B, plus the changes the user asked for after trying it (recorded there).

### Added

- **Categories (stage 1):** `data/products/categories.json` with 9 categories and their subcategories. Every product has a category and a subcategory, validated at load. Filters and lookups are in `ProductDatabase`.
- **Shelf organization (stage 2):** suggested names from the shelf's contents, free custom names (`TextPrompt`), and restoring the suggested name. Names never change what a shelf accepts. Storage needs (chilled) are checked. A candy display and a display rack join the sales floor.
- **Furniture (stage 3):** `Furniture`, `StoreFloor`, `FurniturePlacer` and `PlacementPreview`. Fixtures snap to the 16 px grid, gondolas and racks turn sideways (new side art), and spots are refused with a reason (walls, props, doorways, other furniture, boxes, blocked paths, an unreachable front, the player). Layouts are saved in `StoreManager.furniture`.
- **Hotbar (stage 4):** nine hand slots in the ledger, `Hotbar` UI, keys 1-9 and clicks. It replaces the carried crate and CarryHud.
- **Boxes (stage 5):** `CarryingController`. E picks up a whole box (up to 3). E with nothing in front puts it down where the "E Put down" marker shows, and an empty one is flattened.
- **One item per E (stage 6):** holding a box or stack at a shelf, E moves exactly one unit, with reasons for full, incompatible and empty.
- **Tooltips (stage 7):** one `ItemTooltip` fed by `TooltipController` from menus, the hotbar, boxes and shelf products under the mouse.
- **Stage 8:** save version 4 with migration from v3, five new sounds (box lift and drop, select, furniture lift and place), and capture shots 21-32.
- **User changes:**
  - F at a shelf takes one item back into the held box or stack, with the same animation in reverse (`StockingManager.take_one`). A held box refills with its own product up to a full case, and an empty one takes any product.
  - With empty hands, holding E (0.45 s, with a filling bar) on an empty shelf or rack lifts it, and a tap opens its panel. Stocked shelves can't be moved ("Empty it first to move it."), and panels have no Move.
  - Placing a shelf shows one "Shelf category" field (`CategoryPicker`). Clicking it or pressing E opens a dropdown: Mixed or one category from `category_options` in `furniture.json`. This is the only time a shelf's category changes. The chosen category limits what it accepts and sets the gondola's sign. It is saved in `shelf_categories`.
  - The shelf panel is simpler: rename, suggested name, category, what's on it, storage and take-back rows.
  - Boxes can be put down on any map. Putting one down falls back to the nearest free tile, boxes remember their map (saved as `map`), and every map gets a box layer.

### Changed

- Prompts: holding stock at a shelf shows "E Stock / F Take". With empty hands a shelf shows "E Manage", plus "Hold E Move" when it is empty. There is no Q key: E at an empty spot puts the held box down.
- `ProductDatabase.shelf_refusal()` takes an optional shelf category.
- Empty boxes still held when saving are kept on load.

### Notes

- The "failed to reload script" messages came from the Godot editor being open while scripts changed and `carry_hud.gd` was removed. A fresh load of the project shows no script errors.

**Tests:** 144, all passing.

## [0.3.0] - 2026-12-04 - Milestone 3: Store, products and inventory

Follows CLAUDE.md section 4A (physical stocking). There is no automatic shelf refill anywhere.

### Added

**Data (all JSON, nothing hardcoded in scripts)**
- `data/products/products.json`: 17 products in 10 categories (drinks, snacks, bakery, instant food, onigiri, sandwiches, bento, household, personal care, stationery). Each has cost, price, optional promo price, popularity, seasonal demand, best-before days, supplier, case size, max carry stack and icon frame.
- `data/products/categories.json`, `data/store/shelf_types.json` (accepted categories and the on-shelf display layout per shelf type).
- `data/suppliers/suppliers.json`: Hanamori Wholesale (drinks, snacks, instant food, everyday goods; minimum 1000, 10% off from 5 cases) and Seaside Fresh Kitchen (onigiri, sandwiches, bento, melon bread; minimum 600, 5% off from 6 cases).
- `data/store/corner_stop_fixtures.json`: 8 shelves (3 drink fridges, one of them broken; a fresh chiller; snack x2, instant food and household gondolas) and 2 storage racks.
- `data/balance/stocking.json`: carry limit 12, delivery area limit 12 boxes, starting business funds 5000, starter boxes and starter storage.

**Systems**
- `ProductDatabase` and `SupplierDatabase` (static, read-only): the one product database. Shelf compatibility is derived from the product category.
- `InventoryManager` (autoload): the single stock ledger. Every unit is in exactly one place: a delivery box, a storage rack, the player's hands, a shelf space, or (Milestone 4) a customer's basket. All changes go through one checked, all-or-nothing `move()`.
  - Closed boxes must be opened first, and an emptied box disappears.
  - Carrying is limited to 12 units in total and to each product's max stack.
  - Shelves accept only compatible categories, hold one product per space, never exceed space capacity, and an out-of-order fixture refuses stock.
  - `take_for_customer()` takes from a shelf (and returns 0 from an empty one) for Milestone 4.
- `StoreManager` (autoload): business funds, supplier quotes with bulk discounts, minimum orders, the delivery area limit, paid orders and their delivery as one box per case.
- Saves are now version 3 with a `sections` block (`inventory`, `store`). Every section is validated before anything is applied. Version 2 saves load with the new-game starter stock.

**Gameplay**
- **Delivery boxes** stand in a grid under the delivery door, each labelled with its product. Interact to open (cardboard sound), then take products out.
- **Storage racks** show how full they are (`16/120`) and let you take products or put carried ones away.
- **Carrying:** the player holds a crate while carrying, and a HUD (bottom left) shows the count and each product carried.
- **Shelves, fridges and the chiller** draw one product sprite per unit, so full, partly stocked, low and empty shelves look different. The stocking menu lists what you carry (with the reason when something doesn't fit), takes products back off the shelf, and shows empty spaces.
- **The order terminal** (an old computer behind the counter) lists both suppliers. Pick cases per product and place the order. Boxes arrive the next time you enter the store (until the clock in Milestone 5).
- Small product icons fly between the player and the fixture. New sounds: box opening, pickup, placement, a full shelf space, an order beep and a refusal bump.
- `ActionMenu`: a reusable keyboard and mouse list menu (choose, change amount, confirm, close).

**Art and audio**
- `tools/art/products.py`: product icons (16x16) and shelf sprites (5x7) for all 17 products, the stock shelves (SNACK / FOOD / DAILY signs), the working and broken drink fridge, the FRESH chiller, delivery boxes (closed and open), the carried crate and the order terminal. New `pk_*` and `box_*` palette colors.
- `tools/audio/sfx.py`: six synthesized WAV sound effects (original, regenerable).

**Tests:** 30 new (93 in total). Ledger rules, supplier orders, save sections and migration, and in-game stocking by keyboard.

### Changed
- Corner Stop's interior uses the new stock fixtures with their ids. The order terminal sits behind the counter, and the delivery area replaces the decorative boxes in the storage room. The delivery door's text now says suppliers leave boxes inside.
- `GameState` emits `new_game_started` so managers can reset to their starter state.
- The title screen reads "v0.3.0 - Milestone 3". The project version is 0.3.0.

## [0.2.1] - 2026-12-04 - A more vibrant look (before Milestone 3)

### Changed
- **The art is more colorful,** as the user requested.
  - `palette.py` gained a tint layer (`TINTS`, `VIBRANCE`). Each color family gets a hue and a moderate saturation while keeping its original lightness, so shading and contrast are unchanged.
  - The world now has green grass and trees, warm dirt, wood and brick, slate-blue roof tiles, pinker blossoms and flowers, a brighter Corner Stop brand, golden lamplight, a dusk-purple night sky, and warmer interiors.
  - UI colors are untinted.
  - `VIBRANCE = 0` brings back the monochrome look.
- The title screen version label now reads "v0.2.1 - Milestone 2". The project version is 0.2.1.

## [0.2.0] - 2026-12-04 - Milestone 2: Town maps and interactions

### Added

**Maps**
- **Corner Stop interior** (26×16):
  - Sales floor with three drink fridges (one broken: OUT OF ORDER), a bento chiller, four gondola shelves (empty, a few leftovers, one under a dust sheet), a magazine rack and a mop.
  - The checkout counter with the register under a dust sheet.
  - Wall posters, a clock and an opening-day photo signed "K.".
  - Storage room with racks, boxes and a rusted delivery door.
- **Your Cottage** (22×14): kitchen counter and fridge, TV, bookshelf (with a Corner Stop ledger), wardrobe, a bed in a tatami corner, rugs, a low table, moving boxes, a shoe rack and a genkan.
- **Town Square** (40×36), east of Corner Street:
  - Petal & Stem, Lantern Cafe, Hanamori Books and Brooks Bakery (closed for now, each with its own door sign and window text).
  - A fountain plaza with a town clock, benches, lanterns and a vending machine.
  - The street and utility poles continue from Corner Street.

**Map transitions**
- `MapDoor`: enter by interacting, with optional first-visit lines.
- `MapExit`: walk-in doorways and map edges.
- `game.change_map()` with fades, spawn facing and guards against double transitions, pausing or saving mid-fade.
- Small interiors are centered on screen.

**Map builder**
- `tools/build_maps.gd` builds every registered map.
- Interior tiles: wall caps, plaster, store and block wall faces, wood, store vinyl, tatami, genkan, indoor concrete and plaza cobbles, plus a wall-shadow decal.
- A floor-decor layer for rugs.
- Per-instance `set` overrides in the props JSON.

**Art**
- 34 new tiles (the atlas is now 8×14, 109 tiles).
- 19 furniture sprites (`tools/art/furniture.py`), four shopfronts, a fountain and a town clock (`tools/art/shops.py`).
- `tools/make_prop_scenes.py` writes 26 new prop scenes.
- **Trees: 4 new variants** (cedar, autumn maple, weeping willow, ginkgo), so there are 7 in total, mixed through both outdoor maps.

**Tests**
- 15 new tests, 63 in total: map transitions, map data integrity across all maps, and save migration.

### Changed
- `test_town` is now `corner_street`, with display name "Hanamori - Corner Street".
- Save format version 2, with an automatic migration from version 1.
- The store and cottage doors now open: the "closed for renovation" note became first-visit text.
- Moved two bushes that blocked the west lane and the east lane.

### Removed
- `tools/build_test_town.gd`, replaced by `tools/build_maps.gd`.

## [0.1.3] - 2026-12-04 - Bigger, more detailed buildings and a fuller town (before Milestone 2)

### Changed
- **Corner Stop redrawn at 208×168** (was 128×112), so it is in scale with the 46 px player:
  - a rooftop with AC units, pipes, a water tank, vents, a ladder, a puddle and moss
  - a weathered sign band with the logo and a bigger "Corner Stop"
  - a canopy with downlights
  - a large left window with shelves, posters and a crack, plus a narrow right window
  - a double sliding door with a CLOSED note, an hours plate, a camera, a lamp, a drainpipe, ivy and a cobweb
- **Player cottage redrawn at 160×144:**
  - a tiled kawara roof with ribs, a ridge, end tiles and a TV antenna
  - plaster walls with timber framing
  - a shuttered window with a flower box and a glowing shoji window
  - a sliding lattice door under its own eave, with a lamp, nameplate, wind chime and gas meter
  - a stone foundation with vents and an entry step
- Building collisions and door/window interaction zones were resized to match.
- **Test town grew to 56×36 tiles** (was 48×32):
  - a west lane up through the trees
  - a concrete side pad beside the store
  - a lane past the cottage gate
  - a bigger fenced yard
  - a wider park plaza
- The title screen and app icon use the new buildings.
- Test and capture coordinates were moved for the new layout.

### Added
- **7 new props:** a bus stop, a small roadside shrine (hokora), a laundry pole, a firewood stack, a garbage station, AC units and a chalkboard sign. Each has a scene, and the bus stop, shrine, garbage station and chalk sign are interactable.
- **The town now has 84 props** (was 54). New placements include:
  - two vending machines, the garbage station and AC units on the store's side pad
  - two bicycles
  - nine utility poles
  - a shrine with a lantern on the west lane
  - laundry, firewood, a sleeping cat and potted plants in the yard
  - stone lanterns in the park
  - more trees and bushes
- Hand-placed oil-stain and puddle decals.

## [0.1.2] - 2026-12-04 - Dark monochrome restyle and a more detailed town (before Milestone 2)

### Changed
- **New art direction: dark monochrome / gothic-cute,** chosen to match the player sprite.
  - The palette is near-greyscale with a faint violet tint.
  - Dusty pink is the single accent.
  - Corner Stop keeps a muted green/orange/red brand.
  - Every tile, prop, building and UI asset was re-toned through `palette.py`.
- **UI:**
  - Dark panels, light text, and a dusty-pink hover/focus.
  - The theme and menu label colors were updated.
  - The title screen is now a night scene with stars, a crescent moon and bare trees.
- **Tiles:**
  - Grass has short two-tone blades and 6 variants (was 4).
  - Sidewalk slabs vary in tone.
  - Asphalt has aggregate texture.

### Added
- **16 decal tiles** on a new collision-free Decals map layer: cracks, puddles, petals, leaves, pebbles, weeds, moss, mushrooms, tall grass, manholes, gutter drains, oil stains and litter.
  - `build_test_town.gd` scatters them per terrain with a fixed seed, adds a drain every 6 tiles along the curb, and reads hand-placed decals from the props JSON.
- **New props:**
  - utility poles with sagging wires and a small street light (one with a crow)
  - potted plants (2 variants)
  - a bicycle
  - a corner traffic mirror
  - a sleeping black cat
  - stone lanterns
  - an umbrella stand
- Trees gained a third variant, a bare gnarled tree.
- **Test town:**
  - Utility poles line the south sidewalk, replacing the two south street lamps.
  - 5 trees are now bare.
  - The new props and 2 manholes are placed.
  - It now has 54 props (was 40), including 4 new interactables: bicycle, mirror, cat and umbrella stand.


## [0.1.1] - 2026-12-04 - Player sprite replaced (before Milestone 2)

### Changed
- The player now uses the user-supplied sprite sheet, "Chibi Dark-Haired Girl Sprite Sheet", stored as `docs/concept/main_character_sprites.png`.
- New `tools/art/import_player_sheet.py` turns it into the in-game sheet:
  - cuts out the figures
  - scales them to about 46 px tall
  - makes the edges hard and removes stray specks
  - lightly sharpens
  - anchors every frame at the feet
  - mirrors the side frames for the left direction
- `generate_all.py` now runs the importer.
- `characters.py` only makes the ground shadow now. The hand-drawn player was removed.
- Same 32×48 frame grid and origin, so there are no code or collision changes. 48 of 48 tests pass.
- The concept art is kept in `docs/concept/`, which Godot ignores via `.gdignore`.

## [0.1.0] - 2026-12-04 - Milestone 1: Project foundation and player movement

### Added

**Project setup**
- Godot 4.7 project at a 640×360 pixel-perfect base resolution.
- Integer scaling, nearest filtering and the GL Compatibility renderer.
- Input map: WASD/arrows, E/Space/Enter, Esc, F5.

**Autoloads**
- `GameState`: session data.
- `SaveManager`: versioned atomic JSON saves with a backup and corruption fallback.
- `SceneManager`: fade transitions.
- `SaveMigrator`: framework for upgrading older saves.

**Menus**
- Main menu with New Game, Continue (only with a valid save) and Quit. Starting a new game over an existing save asks for confirmation.

**Player**
- Strict four-direction movement where the last key pressed wins.
- Idle and walk animation per direction.
- Feet-based collision.
- Smoothed camera clamped to the map.

**Interaction**
- Reusable `Interactable` component with one-time text tracked by persistent flags.
- Interaction prompt.
- Typewriter message box.
- Pause menu with Save and Main Menu. F5 quick save.

**Test town** (48×32 tiles)
- Corner Stop's rundown front, the player's cottage and fenced yard, sidewalks, a road and crosswalk, and a park.
- 10 interactable objects: store door, store window, vending machine, mailbox, trash bins, delivery crates, notice board, cottage door, and two benches.

**Data-driven map**
- ASCII layout and a props JSON, built into a TileSet and scene by `tools/build_test_town.gd`.
- Map registry in JSON.

**Original art** (generated by `tools/art/`)
- 57-tile town tileset.
- Player sprite sheet (24 frames).
- Corner Stop exterior and cottage.
- 9 props.
- UI frames, logo, menu backdrop and app icon.
- An original bitmap font, "Hanamori Pixel".

**Testing and tools**
- Lightweight test framework: runner, `TestCase` base and error-catching logger.
- 48 unit and integration tests.
- `tests/run_tests.ps1`.
- Screenshot capture tool.

**Documentation**
- GAME_DESIGN_DOCUMENT, TECHNICAL_ARCHITECTURE, DEVELOPMENT_ROADMAP, ART_GUIDE, SYSTEM_DOCUMENTATION, TESTING_CHECKLIST, CURRENT_PROGRESS.
