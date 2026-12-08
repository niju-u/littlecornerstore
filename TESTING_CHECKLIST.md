# Testing Checklist

How to run the automated tests: `.\tests\run_tests.ps1`. Add `-Only <suite_prefix>` to run one suite.

## Milestone 1: automated (48 tests, all passing on 2026-12-04)

### Unit (`tests/unit`)

**GameState**
- [x] New game resets map, spawn, position, facing, flags and playtime.
- [x] Flags can be set and read, including custom defaults.
- [x] Round-trip through JSON preserves position, facing, flags and playtime.
- [x] Invalid data is rejected and leaves the state unchanged.
- [x] An invalid facing falls back to the default.
- [x] Playtime advances, and stops while paused.

**SaveMigrator**
- [x] The current version passes through.
- [x] A JSON float version (1.0) is accepted.
- [x] Missing, string, zero or future versions are rejected.
- [x] The input data is never modified.

**SaveManager**
- [x] No save exists initially, and load reports "not found".
- [x] The versioned file and its metadata are written, with no `.tmp` left behind.
- [x] Save and load round-trip correctly.
- [x] A second save keeps the previous one as `.bak`.
- [x] A corrupt main file falls back to the backup.
- [x] A corrupt main file never overwrites a good backup.
- [x] When every file is corrupt, loading fails cleanly without changing state.
- [x] A save with a newer version is rejected, and so is one missing its state.
- [x] Deleting removes all files.

**Project data**
- [x] Input actions exist and have key bindings.
- [x] Pixel-perfect display settings.
- [x] Map registry scenes exist.
- [x] The layout is 56×36 and uses known characters.
- [x] The test town scene matches the layout: every cell painted, spawn inside the map.
- [x] All interactables have a prompt and text. First-time text has a flag.
- [x] All Milestone 1 scenes load.

### Integration (`tests/integration`)

**Player movement**
- [x] Exactly one player spawns at the start spawn, facing the store.
- [x] Moves in all 4 directions with no sideways drift, and facing updates.
- [x] Distance equals speed × time (independent of frame rate).
- [x] No diagonal movement: the last key pressed wins, and releasing it resumes the earlier key.
- [x] Collision with the store wall, fence tiles and map boundaries.
- [x] The camera is clamped at the map edges and centered elsewhere.
- [x] Input lock stops movement.
- [x] Walk and idle animation frames use the correct direction row.

**Interaction**
- [x] An object in front is targeted. Facing away clears the target and the prompt.
- [x] Interacting opens the message, locks the player and sets the flag. Advancing closes it and unlocks. Repeat text appears afterwards.
- [x] Interacting with nothing does nothing.
- [x] The store door is interactable.
- [x] The pause menu pauses and resumes the tree.

**Save/load flow**
- [x] Save from the game, then Continue restores position, facing and flags with exactly one player.
- [x] Repeated loads never duplicate the player, map or flags.
- [x] A stale or out-of-map position is clamped into the map.
- [x] An unknown map id falls back to the default map and spawn.
- [x] The Continue button tracks save state, including a corrupt save.
- [x] Saving from the pause menu (while paused) works and shows its status.

**Harness self-check (manual, 2026-12-04):** deliberately failing assertions, null-access script errors and `push_error` all reported FAIL.

## Milestone 1: visual / manual

- [x] The windowed game launches with no errors or warnings in the console (GL Compatibility, NVIDIA).
- [x] Scripted screenshot run (`tools/capture/`) reviewed:
  - main menu
  - spawn view
  - walking
  - interaction prompt
  - message box
  - pause menu (prompt hidden)
  - park area
- [ ] **User playtest:** movement feel, camera smoothing, readability at your monitor's resolution.
- [ ] **User playtest:** full-screen / maximized window scaling (integer scaling may leave borders).
- [ ] Clean Windows install test (planned for Milestone 12 packaging).

## Milestone 2: automated (63 tests in total, all passing on 2026-12-04)

### Unit (`tests/unit/test_project_data.gd`, `test_save_migrator.gd`)
- [x] All four maps are registered and their scenes exist.
- [x] Every layout is rectangular and uses only legend characters.
- [x] Each map scene matches its registry entry: id, kind, size, every cell painted, and spawns inside the map.
- [x] Every door and exit leads to a registered map and an existing spawn (at least 6 links).
- [x] Every map has a way out.
- [x] Every interactable on every map has a prompt and text, apart from doors that lead somewhere. First-time text has a flag. There are at least 30 interactables.
- [x] A v1 save on `test_town` migrates to `corner_street`. Other maps are untouched.

### Integration (`tests/integration/test_map_transitions.gd`)
- [x] The store door shows the note on the first visit, then enters the store at the entrance spawn, facing up.
- [x] Later visits enter directly.
- [x] Walking onto the store mat returns to the street at `from_store`, facing down.
- [x] Cottage door → cottage, and the genkan → back to the yard.
- [x] The east road edge → Town Square, and the west edge → back.
- [x] A closed shop door shows its sign and doesn't transition.
- [x] A second transition is refused while one runs. Unknown maps are refused.
- [x] Saving inside the cottage and continuing restores the map, position and facing.
- [x] Repeated round trips never duplicate the player or the map.

## Milestone 2: visual / manual

- [x] Screenshots reviewed (`tools/capture/out/08`–`13`): store sales floor and storage room, cottage, Town Square arrival, shops and plaza.
- [ ] **User playtest:** walk through every door and exit, and check that nothing blocks a path or traps the player.

## Milestone 3: automated (93 tests in total, all passing on 2026-12-04)

### Unit (`test_inventory_manager.gd`, `test_store_manager.gd`, additions to `test_save_manager.gd`, `test_save_migrator.gd`, `test_project_data.gd`)
- [x] A new game has 6 closed starter boxes, starter storage, empty hands and empty shelves.
- [x] Closed boxes refuse until opened. An emptied box stays and can be refilled.
- [x] The carry limit (12 in total) and per-product max stack are enforced, and a refused move changes nothing.
- [x] Incompatible products are refused (chips in a drink fridge). The broken fridge refuses stock.
- [x] Space and shelf capacity are respected. Automatic placement spreads over spaces, all or nothing.
- [x] One product per shelf space.
- [x] No unit is ever created or lost across a series of moves.
- [x] Customers take only from stocked shelves, never more than is there. Shelves can be restocked afterwards.
- [x] The ledger survives a JSON round trip. Bad data is rejected with no change. Unknown products are skipped.
- [x] Supplier quotes, the bulk discount, minimum order, funds, supplier range and the delivery area limit.
- [x] An order is charged once, delivers one full case per box, and never delivers twice.
- [x] Saves include stock and funds. A bad section rejects the whole save with nothing half-loaded. Version 2 saves load with starter stock.
- [x] Every stock fixture on a map points at a real ledger location.

### Integration (`tests/integration/test_stocking.gd`)
- [x] The delivery area shows one node per starter box.
- [x] Facing a box and pressing E opens it and the menu. A/D changes the amount, E picks up, and the crate and HUD appear. Esc closes the menu without opening the pause menu.
- [x] Facing a snack shelf and pressing E stocks all 12 chips over two spaces. The drawn unit count matches, and it drops after a customer takes some.
- [x] The fridge menu disables chips with a reason, and confirming does nothing.
- [x] The broken fridge shows its OUT OF ORDER message, not a menu.
- [x] Storage racks: take stored products and put carried ones away.
- [x] An order from the terminal arrives as boxes on the next store visit and is paid once.
- [x] Saving mid-stocking (carrying, partly stocked fridge, opened boxes) and continuing restores everything with no duplicated boxes.

## Milestone 3: visual / manual

- [x] Screenshots reviewed (`tools/capture/out/14`–`20`): starter boxes, a stocked store, carrying, the shelf menu with a refused product, the box menu, the order menu, and the storage room with labelled boxes.
- [ ] **User playtest:** do a full loop (open boxes, store some on a rack, stock every shelf type, order, leave, come back for the delivery) and check that the menus feel good with keyboard and mouse.
- [ ] Customer purchases reducing shelves in play: Milestone 4 (only the ledger part is tested now).

## Section 4B (store organization): automated (144 tests in total, all passing on 2026-12-04)

### Unit (`test_product_categories.gd`, `test_shelf_organization.gd`, additions to `test_inventory_manager.gd`, `test_save_manager.gd`, `test_save_migrator.gd`)
- [x] Every product has a valid category and subcategory. Categories come from `categories.json`, and products can be filtered by category.
- [x] Shelves recognize the categories on them and suggest a name. Renaming and restoring the suggested name never change rules or contents.
- [x] Incompatible products and storage needs (chilled) are refused with a reason. Mixed-category shelves accept every category their type allows.
- [x] The hotbar ledger: 9 hand slots, at most 3 boxes, 12 loose units, no duplication or loss when switching.
- [x] Save version 4: hands, held boxes, box positions and maps, shelf names and categories, furniture. Version 3 saves migrate their carried crate into the hands.

### Integration
- [x] `test_furniture.gd` (9): the default layout is valid. Holding E on a stocked shelf says "Empty it first to move it.", a tap opens its panel, and it has no Move. An empty shelf shows "Hold E Move", isn't lifted after 0.2 s, is lifted after holding E, moved one tile and placed, then the one-field category dropdown (closed until E opens it) sets Instant Food (the sign changes, chips are refused, it saves). Esc on the picker keeps the category. Invalid spots say why (walls, other furniture, the counter, doorways, blocking a path, an unreachable front, the player). A gondola turns and a fridge doesn't. Esc cancels placement without the pause menu. Layouts survive save and load, and bad layout data is rejected.
- [x] `test_hotbar.gd` (6): keys 1-9 select slots, loose stacks fill slots and show in hand, boxes go into slots up to the limit, an emptied held box stays until put away, the hotbar survives save and load, and a v3 crate becomes hotbar stacks.
- [x] `test_boxes.gd` (7): starter boxes stand by the delivery door. E picks a box up and E at an empty spot puts it down in front, and it can be picked up again. A blocked front tile falls back to a free one, the doorway is never used, and loose items can't be dropped. Furniture can't land on a box. F looks inside without picking up. Boxes keep their spots through save and load. A box put down on Corner Street is still there later, and its map is saved.
- [x] `test_one_item_stocking.gd` (9): each E moves exactly one item. Incompatible, full and empty cases say why. F takes one back into the held box with the same animation in reverse, until "This shelf is empty.". An empty held box takes a product, a box holds one product, and a floor box takes its own product back. Loose stacks take back too. With empty hands, E opens a stocked shelf's panel.
- [x] `test_tooltips.gd` (5): a product is described fully (name, category > subcategory, description, prices, storage). Hotbar hover and key presses, stocking menu rows, order menu rows, and boxes and shelf products under the mouse all show it.
- [x] `test_stocking.gd`: 12 E presses fill two spaces of a snack shelf. The shelf panel is simple: rename, suggested name, one category line, take-back rows, no stocking section and no Move.

## Section 4B: visual / manual

- [x] Screenshots reviewed (`tools/capture/out/21`–`32`): green and red placement ghosts, a turned gondola, holding a box at a shelf, four items stocked one by one, the drop marker, hotbar and menu tooltips, F taking one back, the "E Manage / Hold E Move" prompt on an empty shelf, the "E Put down" marker, the category field and its open dropdown, and a box standing on Corner Street.
- [ ] **User playtest:** lift and place a few empty shelves, pick their categories, stock and take back with E and F, and carry boxes around the store and outside.

## Bought shelves: automated (155 tests in total, all passing on 2026-12-04)

- [x] `test_bought_shelves.gd` (11): the three sizes hold 8, 16 and 24, and built-in shelves aren't for sale. A full small shelf refuses the ninth item. Buying charges business funds and the flat-pack is delivered on the next store visit (it has no contents menu). Too few funds refuses and charges nothing. E at an empty spot in the store ("E Set up shelf") places it, uses up the flat-pack, opens the category field, and the shelf stocks with E. Esc keeps the flat-pack and leaves no shelf behind. Outside the store a flat-pack is just put down. A bought shelf keeps its kind, size, stock, name and spot through save and load, and new ids don't reuse saved ones. Built-in shelves stay movable. Henrik in Town Square shows "Shop", lists the three sizes, and buying from the menu charges and queues the delivery. The customer side of the counter refuses furniture.
- [x] `test_project_data.gd`: the shop interactable opens a menu, so it needs no messages.

## Bought shelves: visual / manual

- [x] Screenshots reviewed (`tools/capture/out/33`–`36`): Henrik and his cart in Town Square with the "Henrik Dahl / E Shop" prompt, the shop menu, holding a flat-pack with "E Set up shelf", and the three sizes stocked (8 pens, 12 soap, 24 water drawn correctly).
- [ ] **User playtest:** buy a shelf from Henrik, walk to the store, carry the flat-pack to a free spot, set it up and choose a category, then stock it.

## Shelf view: automated (160 tests in total, all passing on 2026-12-05)

- [x] `test_shelf_view.gd` (5): a tap of E with empty hands ("E Open") shows the view, not the list menu. The title is the category, there is one slot per space with product, count and name, an empty space stays empty, and the only text is the title and the names. E closes it and frees the player. Titles: "Mixed" for an empty mixed shelf, the chosen category, "Mixed" for two categories. The count follows stock changes. Arrow keys move the hover and show the tooltip without walking, and Esc closes without the pause menu. F still opens the management panel with Rename. Holding stock, E still stocks one item.

## Shelf view: visual / manual

- [x] Screenshots reviewed (`tools/capture/out/37`–`38`): "Snacks" on top, Choco Cookies 5 and Salted Chips 3 with their names, an empty third space, and the item tooltip on the hovered slot.
- [ ] **User playtest:** tap E on a few shelves with empty hands and check the view.

## Future milestone checklists

See the testing categories in CLAUDE.md §25. They will be filled in as each milestone lands.

## Universal storage rules (0.3.4, 2026-12-05)

- [x] Boxes are solid: the player can't walk through them, and put-down spots never overlap the player.
- [x] A tap of E on a box takes its product (up to 12) and leaves the box; holding stock, E puts one in and F takes one out; an empty floor box takes any product, then only that one.
- [x] Holding E carries a box.
- [x] F opens a box visually in the chest view; right click takes one, left click the rest, the title becomes "Empty".
- [x] Racks: a tap takes the first product, E/F put in and take out one at a time, F shows every product, clicking a slot takes that one.
- [x] The category picker shows only the field and dropdown.
- [x] Capture shots 18, 28, 31, 39 and 40 reviewed.

## Bag, storage and shop screens (0.3.5, 2026-12-07)

- [x] I / Tab open and close the bag: 27 slots, the numbered hotbar row on top, rows 2-3 locked; the player stands still while it is open.
- [x] Cursor: a left click picks up a stack (the ledger is untouched until it drops), shift + right picks up half, a right click on the same slot adds one, a right click elsewhere drops one, locked slots refuse, and closing puts everything back.
- [x] A whole box and a loose stack swap bag slots; moves inside the bag ignore the carry limit; `remove_units` takes stock out of the game.
- [x] Storage: rack to bag by cursor; a right click in the bag sends one; shift + left both ways; the carry limit leaves the rest on the cursor; closing returns it; no pen made or lost.
- [x] "Add to existing stacks" only moves products already stored there; a snack shelf refuses pens with the reason.
- [x] Order terminal: the bag is at the bottom right below the list; left/right click change cases; "Place order" pays; selling a stack and one item pays half the purchase price; a supplier that doesn't sell the product doesn't buy it.
- [x] Henrik buys back an unopened flat-pack for half its price.
- [x] The category field appears right beside the shelf just put down.
- [x] Capture shots 17, 19, 28, 31, 31b, 34, 41, 42, 43 and the main and pause menus reviewed in the tube theme.
