# Current Progress

_Last updated: 2026-12-07 (0.4.1)_

## Status

**World map Stage A is built (detour from Milestone 4, approved by the user).**
- Henrik now has his own craftsman's workshop on Market Street, Dahl Woodworks, with a full interior.
- The Residential Neighborhood and the first part of Market Street exist.
- `world.json` drives connections, locations and locks.

See WORLD_MAP.md and CHANGELOG 0.4.1.

**The art direction is under review.** The user asked for detailed, dimensional pixel art (CLAUDE.md section 18). A visual test area is built (`tools/art_test/art_test.tscn`; captures in `docs/concept/art_test_day_2x.png` and `art_test_dusk_2x.png`). Until the user approves it, the town's earlier flat buildings, trees and ground count as temporary placeholders. No more environments are drawn until then.

**0.4.3 (waiting for approval):** the user made `references/hanamori_master_reference.png` the master reference for the look and layout. A playable benchmark (`tools/art_test/benchmark.tscn`) shows the proposed standard, and `docs/MASTER_REFERENCE_PLAN.md` holds the analysis, the layout changes and the plan. Nothing in the game's maps has been redrawn or moved until the user approves. Open questions: character size against buildings, and whether the UI moves to the reference's cream and brown look.

**0.4.2:**
- The town's connections follow the user's town map picture (Market Street west of the square, Corner Stop east of it).
- The test area is redrawn in the picture's style.
- **M** opens the town map with the player marked.

**Next, after the art review:** redraw the existing districts in the approved style, then return to Milestone 4 (customers, then the hands-on checkout).

**Milestone 4 has started (approved by the user). Done so far:**
- the decisions are recorded;
- Hana coins;
- four customer looks from the user's samples;
- EconomyManager: business day, reputation and ledger, saved in a version 5 save;
- the Open/Close sign;
- the daily report with an autosave.

All 186 tests pass. Henrik Dahl has been redrawn in the townsfolk style.

**Next:** customers who walk in, browse and queue, then the hands-on checkout (stages 1–6 below).

Milestones 1, 2 and 3 are done. Milestone 4 is in progress.

## Environment

- Engine: Godot **4.7.2 stable**, unzipped to `C:\Godot\`
  - Editor: `C:\Godot\Godot_v4.7.2-stable_win64.exe`
  - Console build (tests/tools): `C:\Godot\Godot_v4.7.2-stable_win64_console.exe`
- Renderer: GL Compatibility.
- Art generator: Python 3.14 with Pillow 12 (`tools/art/`).
- Version control: git repository initialized in the project folder. Nothing has been committed yet.

## What works now

- Main menu with New Game, Continue (disabled unless a valid save exists) and Quit. Starting a new game over an existing save asks for confirmation first.
- Six connected maps (registry: `data/maps/maps.json`; connections and locks: `data/maps/world.json`): **Central Town**, **Residential** (64×44), **Market Street** (70×36), and the Corner Stop, cottage and **Dahl Woodworks** interiors.
  - **Central Town** (48×34, since 0.4.3; replaced Corner Street and Town Square): the Town Hall, Corner Stop and the cottage on the north side of the fountain square, the cherry garden, the hokora, and a terrace with steps down to the main road.
  - **Corner Stop interior** (26×16): a dusty sales floor, a broken drink fridge, the checkout counter and a storage room with a rusted delivery door.
  - **Your Cottage** (22×14): kitchen, living area, tatami bedroom, storage corner and genkan.
  - **Market Street** (redrawn in the master reference style in 0.4.3, each shop with its own architecture): the workshop, restaurant, boutique, music shop, arcade and mechanic north of the road, and the flower shop, cafe, bookstore and bakery (closed for now) on the south side of the market, facing a front lane.
- Moving between maps:
  - Enter Corner Stop and the cottage by interacting with their doors. The first visit shows a short note.
  - Leave interiors by walking onto the doorway mat or genkan.
  - Walk off the west edge of Central Town to reach Market Street, or up the north lane to Residential, and back.
  - Every transition fades and places the player at a named spawn with a set facing. Pausing, saving and interacting are blocked during a fade.
- Small interiors are centered on screen with a dark surround.
- Player movement:
  - Strict four-direction movement where the last key pressed wins.
  - Idle and walk animations for each direction.
  - Collision with buildings, props, fences, hedges and the map edges.
- Camera follows the player with smoothing and stays inside the map.
- Interaction: an `[E] Verb` prompt appears when facing an interactable. Messages use a typewriter effect. One-time messages are tracked with persistent flags (the mailbox letter).
- Pause menu (Esc) with Resume, Save Game and Main Menu. F5 quick-saves.
- **Stocking (Milestone 3, CLAUDE.md section 4A):**
  - A new game starts with 6 closed delivery boxes (tea, soda, chips, noodles, cookies, tissues) under the storage room's delivery door, pens and soap on rack A, water on rack B, and 5000 business funds.
  - Open a box, take products (up to 12 carried in total, shown as a crate in the player's hands and on the HUD), put them away on a rack or stock them onto a compatible shelf. Every unit is drawn on the shelf.
  - Shelves refuse incompatible products and overfilling, with the reason shown. The broken fridge refuses stock.
  - The order terminal behind the counter orders cases from two suppliers (minimum order, bulk discount, funds). Orders arrive as boxes the next time you enter the store.
  - Stock in boxes, racks, hands and shelves, funds and pending orders are all saved.
- **Store organization (section 4B):**
  - Every product has a category and subcategory (`data/products/categories.json`).
  - Hotbar 1-9 at the bottom: loose stacks or whole boxes (up to 3 boxes, 12 loose units).
  - Shelves, boxes and racks share one set of rules. Holding stock, E puts one item in and F takes one out. With empty hands, a tap of E takes a box's or rack's product (the box stays), holding E carries a box, and F opens a box or rack in the chest view (click a slot to take). Boxes are solid, and an emptied box stays until carried and flattened.
  - Holding a box, E with nothing in front puts it down in front of you (or on the nearest free tile), on any map. An empty box is flattened.
  - With empty hands, a tap of E opens a shelf's panel. Holding E on an empty shelf, fridge or rack lifts it into placement mode (arrows or mouse, R turns, E places, Esc cancels). After placing a shelf, pick its category or Mixed. That is the only time the category changes.
  - A tap of E with empty hands looks inside a shelf like a chest: its category on top, then one slot per space with the product's icon, count and name (hover for the tooltip).
  - **Bag, storage and shop screens (2026-12-07):**
    - I or Tab opens the bag: 3 rows of 9, the hotbar on top, rows 2-3 locked.
    - A shelf, box or rack shows its slots above the bag.
    - Shops (the order terminal, Henrik) list what they sell on the right with the bag at the bottom right, and buy things back for half price.
    - The mouse moves items: click to pick up and drop, right click for one, shift + right for half, shift + left to send a whole stack, plus "Add to existing stacks".
    - The category field appears beside the shelf just put down.
    - The UI is square and charcoal with light text and a dusty-pink accent: panels have a square tube, slots and tags are flat, and highlights are thin.
    - The conversation box has 18 px text and a speaker nameplate.
    - Corner Stop's front is a modern one-storey konbini with a lit sign, SALE boards and a lit glass front (0.3.8).
    - Lifted shelves are carried: the player walks and the ghost stays in front of them.
    - Shelves set to one category show a category sign (data-driven words and colours).
  - F opens a shelf's panel: rename, suggested name, category, storage, and take-back rows.
  - Hovering over any product shows one shared tooltip.
- **Bought shelves (2026-12-04):**
  - Henrik Dahl sells from the counter of his workshop, Dahl Woodworks on Market Street (since 0.4.1; he used to have a stall in Town Square). "E Shop" sells a small (8 items), medium (16) and large (24) shelf for 600 / 1100 / 1500 business funds.
  - A bought shelf arrives at Corner Stop as a flat-pack box the next time you enter. Carry it, and press E at an empty spot in the store to set it up, then pick its category. The built-in shelves stay and still move when empty.
  - Nothing can be placed on the customer side of the checkout counter.
- Save system (version 4):
  - Versioned JSON with atomic writes and a `.bak` backup.
  - Falls back to the backup when the main file is corrupt, and runs a migration step on load.
  - Bad or out-of-map positions are clamped into the map.

## How to continue development

- Open the editor with `C:\Godot\Godot_v4.7.2-stable_win64.exe --path C:\laragon\www\LittleCornerStore -e`.
- Run the tests with `.\tests\run_tests.ps1` (144 tests).
- If the open editor shows "failed to reload script" after scripts change outside it, use Project > Reload Current Project, or restart it. Don't save scenes from a stale editor.
- Regenerate the art with `python tools/art/generate_all.py`, then `godot --headless --path . --import`.
- Rebuild every map after editing `data/maps/*`:
  `godot --headless --path . --script res://tools/build_maps.gd`
- Regenerate the prop scenes (furniture, shops, Milestone 3 stock fixtures) after changing their specs:
  `python tools/make_prop_scenes.py`
- Regenerate the sound effects with `python tools/audio/sfx.py`.
- Products, suppliers, fixtures and balance live in `data/products`, `data/suppliers`, `data/store` and `data/balance`. Adding a product needs a JSON entry and an icon frame in `tools/art/products.py`, nothing else.
- Capture screenshots of a scripted play session:
  `godot --path . res://tools/capture/capture.tscn -- --out=<folder>`

## Known limitations

- The flower shop, cafe, bookstore and bakery on Market Street are closed: their doors show a sign. Shop interiors arrive with their owners (Milestones 7 and 11).
- Corner Stop has no customers or working register yet (Milestone 4). Stock only moves when the player moves it.
- Deliveries arrive the next time the player enters the store, not on supplier days: the clock comes in Milestone 5. Expiry (`best_before_days`), seasonal demand and popularity are stored but not used yet.
- Shelf spaces show the units themselves rather than a number badge. The exact counts are in the shelf panel and tooltips.
- Boxes left outside the store stay there until picked up. There is no lost-and-found yet.
- Only the gondola has category sign frames. Fridges and display racks keep their look whatever category is chosen.
- Business funds are not shown on a HUD yet, only in the order terminal (full HUD in Milestones 4 and 5). Personal funds arrive with the economy in Milestone 4.
- Stocking animations are the held item's "reach" and products flying to and from fixtures. Dedicated pick-up and place poses for the player come with the layered sprites (Milestone 6).
- Sounds play on the Master bus. There are no volume settings yet (Milestone 12).
- The west lane and the plaza's south exit lead nowhere yet (map edges).
- There is one save slot. There is no time, clock or HUD beyond the location tag (Milestone 5).
- There is no audio (Milestone 12).
- The player sprite is a single combined sheet. Layered customization comes in Milestone 6.
- 2026-12-04: the player sprite now comes from the user-supplied sheet `docs/concept/main_character_sprites.png` via `tools/art/import_player_sheet.py` (see CHANGELOG 0.1.1). The faces are soft at 46 px. A taller frame is an option if more detail is wanted, and only needs a new sprite offset in `player.tscn`.
- 2026-12-04: art direction is now dark monochrome / gothic-cute, and the test town has a Decals layer plus 7 new prop types (CHANGELOG 0.1.2).
- 2026-12-04: Corner Stop (208×168) and the cottage (160×144) were redrawn bigger and more detailed, the town grew to 56×36, and 7 more prop types fill the surroundings (84 props; CHANGELOG 0.1.3).
- 2026-12-04: trees now have 7 variants (added cedar, autumn maple, weeping willow, ginkgo).
- 2026-12-04: the look is more vibrant: the palette tint layer adds soft color (CHANGELOG 0.2.1). `VIBRANCE` in `tools/art/palette.py` adjusts it globally.
- Message text is plain lines, not the dialogue system (Milestone 7).
- There's no options menu yet (resolution, fullscreen, volume). The window is resizable and scales in whole-number steps.

## Milestone 4 plan (agreed stages)

1. **Customers.**
   - Data-driven personalities and the 4 looks.
   - Walking on the StoreFloor grid with AStarGrid2D.
   - More arrivals with higher reputation, and only while the sign says Open.
2. **Browsing.**
   - Popularity-weighted shopping lists.
   - Items move from shelf to basket through InventoryManager.
   - An empty shelf gives nothing.
3. **Queue** on the row in front of the counter (cells 12–16, row 13), with generous patience.
4. **Checkout at the register.**
   - Scan each item, remove a wrong scan, confirm the total.
   - The customer pays by cash, card or the made-up phone payment.
   - Cash change is picked from the till's coins and bills.
   - `EconomyManager.record_sale` runs once per sale. Cancelling returns the items.
5. **Reputation effects and walkouts** (`EconomyManager.record_walkout`).
6. **Save integrity** (customers aren't saved mid-visit, and baskets go back to the shelves), then audio, animation and docs.

## Next proposed milestone

**Milestone 4: customer AI, hands-on cashier simulation and economy** (CLAUDE.md sections 5 and 24).
- Customers enter Corner Stop, browse the stocked shelves and take products into a basket through `InventoryManager.take_for_customer()`. Empty shelves give nothing.
- A visible checkout queue. The player stands behind the counter, opens the register, scans each item, confirms the total and takes cash (with change), card or a fictional digital payment.
- Revenue is recorded exactly once and is safe across saves. Stock leaves the basket only when a sale completes, and a cancelled sale returns it to the shelves.
- Business funds, personal funds, store reputation and a daily report.
