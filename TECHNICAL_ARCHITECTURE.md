# Technical Architecture

## Engine and project settings

| Setting | Value | Why |
|---|---|---|
| Engine | Godot 4.7.2, GDScript | Project requirement. |
| Renderer | GL Compatibility | Widest Windows GPU support, and plenty for 2D. |
| Base resolution | 640×360 | 40×22.5 tiles of 16 px. Scales evenly to 720p (×2), 1080p (×3) and 1440p (×4). |
| Stretch | `viewport` + `keep` + `integer` | Pixel-perfect rendering with no uneven pixels. |
| Texture filter | Nearest | Crisp pixel art. |
| 2D snapping | Transforms and vertices snapped to pixels | Prevents shimmer. |
| User data folder | `%APPDATA%\LittleCornerStore` | Custom user dir, so saves are easy to find. |

## Physics layers

| Layer | Name | Used by |
|---|---|---|
| 1 | world | Buildings, props, obstacle tiles, map boundaries. |
| 2 | player | Player body (mask: world). |
| 3 | interactable | `Interactable` areas, detected by the player's `InteractionDetector`. |

## Autoloads (five, each with a clear reason)

| Autoload | Script | Responsibility |
|---|---|---|
| `GameState` | `scripts/core/game_state.gd` | Plain session data (player map, position, facing, flags, playtime). Holds no node references. |
| `SaveManager` | `scripts/save/save_manager.gd` | Versioned JSON saves with atomic writes, backup, validation and migration. |
| `SceneManager` | `scripts/core/scene_manager.gd` | Fade transitions between top-level scenes. |
| `InventoryManager` | `scripts/inventory/inventory_manager.gd` | The stock ledger (Milestone 3). An autoload because stock must outlive the store map and be saved. Map nodes are only views of it. |
| `StoreManager` | `scripts/store/store_manager.gd` | Business funds, supplier orders and deliveries (Milestone 3). Holds no stock counts. |

Each manager owns its own save section (`sections` in the payload) instead of growing GameState. Managers reset to their starter state on `GameState.new_game_started`.

`ProductDatabase` and `SupplierDatabase` are static classes (not autoloads): read-only JSON lookups with no state worth saving.

## Scene structure

```
MainMenu (Control)                         scenes/main/main_menu.tscn
Game (Node2D, game.gd)                     scenes/main/game.tscn
├── World (Node2D)
│   ├── <Map> (GameMap)                    loaded via MapRegistry from data/maps/maps.json
│   │   ├── Ground (TileMapLayer)
│   │   ├── Decals (TileMapLayer, no collision: cracks, puddles, petals...)
│   │   ├── FloorDecor (Node2D: rugs, always under the y-sorted entities)
│   │   ├── Entities (Node2D, y-sorted)
│   │   │   ├── Obstacles (TileMapLayer, y-sorted: fences, hedges)
│   │   │   ├── props / buildings (StaticBody2D scenes)
│   │   │   ├── stock fixtures (Shelf / StorageRack / OrderTerminal areas inside prop scenes)
│   │   │   ├── movable fixtures (each with a Furniture child: grid cell, facing, side art)
│   │   │   ├── DeliveryArea (y-sorted, one DeliveryBox per box on this map; the game adds one to maps without it)
│   │   │   └── Player (added at runtime)
│   │   ├── SpawnPoints (Marker2D children, optional "facing" metadata)
│   │   ├── Exits (MapExit Area2D triggers)
│   │   └── Boundaries (built at runtime from map_size_tiles)
│   └── InteractionPrompt (Node2D, z=100)
├── Stocking (StockingManager: panels, one-item stock/take, category picker, order menus, sounds, fly-to effects)
├── Placer (FurniturePlacer: placement mode with a green/red PlacementPreview)
├── Carrying (CarryingController: pick up and put down whole boxes, drop marker)
├── Tooltips (TooltipController: decides which item the one ItemTooltip shows)
└── UI (CanvasLayer)
    ├── Hotbar (slots 1-9 at the bottom)
    ├── PlacementHint
    ├── LocationLabel, Toast
    ├── MessageBox
    ├── PauseMenu (process_mode = Always)
    ├── ActionMenu (after PauseMenu, so Esc closes it first)
    ├── TextPrompt (shelf renaming)
    ├── CategoryPicker (one-field category dropdown after placing a shelf)
    └── ItemTooltip (last, drawn above everything)
```

## Data flow

- **New Game:** `GameState.new_game()` → `SceneManager.change_scene(game)` → `game.gd` loads the map and places the player at spawn `start`.
- **Continue:** `SaveManager.load_game()` → `GameState.from_dict()` → game scene → player placed at the saved position. The position is clamped into the map.
- **Save:** `game.sync_state()` copies the player's position and facing into GameState → `SaveManager.save_game()`. The save never serializes scene nodes, so loading can't duplicate entities: the scene always creates exactly one player.
- **Map change:** a `MapDoor` (interact) or `MapExit` (walk-in) → `game.change_map(map_id, spawn_id)`: lock input → `SceneManager.fade_out()` → `GameState.enter_map()` → free the old map and player → load the new map, one new player at the spawn with its facing → `fade_in()`. Exits defer the change out of the physics callback. A second request while one runs is refused.
- **Stocking:** interacting with a `ProductContainer` (shelf, delivery box, storage rack) or the `OrderTerminal` → `StockingManager.try_open()` → `ActionMenu`. A confirmed row calls `InventoryManager.move()` (or `StoreManager.place_order()`). The ledger emits `location_changed`, and every view (shelf sprites, box labels, rack tags, the carried crate, the HUD) redraws from the ledger. Views never keep their own counts.
- **Unit lifecycle:** delivery box → storage rack ⇄ carried → shelf space → customer basket (Milestone 4). `move()` checks every rule first (box opened, carry limit, max stack, shelf working, category, space capacity, rack capacity) and then applies all of it or nothing.
- **Hands and boxes (section 4B):** the nine hotbar slots are ledger locations (`hand_1`..`hand_9`); each holds one loose stack or one whole box. E on a box picks it up into a slot, and E with nothing in front puts it down on any map (`CarryingController` asks `StoreFloor.boxes_for_map()` and a physics check for a free tile). E at a shelf moves one unit from what is held to the shelf. F moves one back.
- **Furniture:** holding E (0.45 s, timed in `game.gd`; a release before that opens the panel) on an empty fixture with empty hands → `FurniturePlacer` → `StoreFloor.check()` (walls, props, doorways, other furniture, boxes, reachability) → `StoreManager.set_furniture_placement()` → the `Furniture` node moves itself. Contents, names and categories stay in InventoryManager under the same id. Placing a shelf then opens the category picker.
- **Deliveries:** `StoreManager.place_order()` charges funds and queues the order. When the store map loads, `DeliveryArea` calls `deliver_pending()`, which adds one closed box per case to the ledger.
- **Interaction:** `InteractionDetector` picks the nearest `Interactable` → `Player.interaction_requested` → `game.gd` calls `Interactable.interact()` → MessageBox. The player stays locked until the box closes.

## Save format (version 4)

```json
{
  "save_version": 4,
  "game_version": "0.3.5",
  "saved_at_unix": 1796000000,
  "state": {
    "player": {"name": "...", "map_id": "corner_stop", "spawn_id": "entrance",
               "has_position": true, "position": {"x": 272, "y": 238}, "facing": "up"},
    "playtime_seconds": 12.5,
    "flags": {"read_welcome_letter": true}
  },
  "sections": {
    "inventory": {
      "shelves": {"fridge_tea": [{"product": "green_tea", "qty": 4}, {"product": "", "qty": 0}, ...]},
      "shelf_names": {"shelf_snacks_a": "Favorite Snacks"},
      "shelf_categories": {"shelf_instant": "instant_food"},
      "storage": {"rack_a": [{"product": "hand_soap", "qty": 6}]},
      "boxes": [{"id": "box_3", "opened": true, "contents": [{"product": "potato_chips", "qty": 7}],
                 "held": -1, "x": 328, "y": 94},
                {"id": "box_5", "opened": false, "contents": [...], "held": -1, "x": 200, "y": 190, "map": "corner_street"},
                {"id": "box_6", "opened": true, "contents": [], "held": 2}],
      "hands": [[{"product": "green_tea", "qty": 5}], [], [], [], [], [], [], [], []],
      "selected_hand": 2,
      "next_box": 7,
      "bought_shelves": {"shelf_bought_1": "tier_shelf_medium"},
      "next_shelf": 2
    },
    "store": {"business_funds": 4280, "pending_orders": [...],
              "furniture": {"shelf_snacks_a": {"x": 3, "y": 8, "facing": "right"}},
              "pending_furniture": ["tier_shelf_small"]}
  }
}
```

- `held` is the hotbar slot holding a box, or -1 when it is on the floor. `x`/`y` are its floor position and `map` its map (missing = `corner_stop`). An empty box is kept only while held.
- `hands` holds one loose stack per hotbar slot. A slot holding a box has its contents in the box entry.
- `shelf_categories` holds the category the player chose when placing a shelf. A missing entry means mixed (the shelf type's rules).
- `furniture` stores moved fixtures by their fixture id, as a tile cell and a facing. Unmoved fixtures keep their scene position.
- `bought_shelves` maps each bought shelf id to its furniture kind. Loading creates those shelf locations before their contents, names and categories are applied. `next_shelf` keeps new ids from reusing old ones. A flat-pack box entry has `"furniture": "<kind>"` and no contents, and is kept even though it is empty. `pending_furniture` lists bought shelves not delivered yet. These fields are optional, so version 4 saves without them still load (no version bump).

The write is atomic:

1. Write `slot_1.json.tmp` and check that it parses.
2. If the current `slot_1.json` is valid, move it to `.bak`. A corrupt main file is deleted instead, so it never replaces a good backup.
3. Rename the temp file to `slot_1.json`.

Version 2 (Milestone 2) only renamed the map id `test_town` to `corner_street`. Version 3 (Milestone 3) added `sections`. Version 4 (section 4B) replaced the single `carried` crate with the nine `hands` (the migrator puts the old crate into the first slots). Version 5 (Milestone 4) added the `economy` section. Version 6 (2026-12-07) merged the maps `corner_street` and `town_square` into `central_town`: a player on either is moved to Corner Stop's front or the fountain, and boxes left on either are lined up in front of Corner Stop. `SaveMigrator` upgrades older saves one step at a time. A save without a section gives that manager its new-game starter state.

On load, `SaveManager` validates every section and the player state before applying anything, so a bad section can't leave a half-loaded game. Unknown products or fixture ids (for example after a content change) are skipped with a warning. Customer baskets are not saved: Milestone 4 must return basket stock before saving (the plan is to save during checkout as "not started").

Loading tries the main file first, then the backup. `SaveMigrator` upgrades older versions one step at a time and rejects versions that are missing or newer than the game.

## Data-driven content

| Data | File |
|---|---|
| Map registry | `data/maps/maps.json` |
| Ground layout per map (ASCII, legend in each file) | `data/maps/<id>_layout.txt` |
| Props, buildings, spawns, exits, per-instance overrides | `data/maps/<id>_props.json` |
| Prop scene specs (furniture, shops, landmarks) | `tools/make_prop_scenes.py` |
| Tile index (names → atlas coords, collision) | `assets/tilesets/town_tiles.json` (generated) |
| Interactable text | Exported properties on each prop scene (`scenes/objects/**`) |
| Products, categories | `data/products/products.json`, `categories.json` |
| Shelf types (accepted categories, on-shelf layout) | `data/store/shelf_types.json` |
| Corner Stop shelves and racks (ids, slots, capacity, working) | `data/store/corner_stop_fixtures.json` |
| Suppliers | `data/suppliers/suppliers.json` |
| Carry limit, delivery limit, starting funds and stock | `data/balance/stocking.json` |

`tools/build_maps.gd` builds `assets/tilesets/town_tileset.tres` once, then every map listed in `maps.json` into `scenes/maps/<id>.tscn`. Re-running it overwrites those scenes.

Props JSON features:
- `"layer": "floor"` puts a prop under the y-sorted entities (rugs).
- `"set": {"Door:target_map": "corner_stop"}` overrides a property on the prop or one of its children. The builder marks such instances editable so the override is saved. One building scene can lead to different places on different maps, and generic furniture can carry map-specific text.
- `"exits"` are rectangles (top-left x/y, w, h) with `target_map` and `target_spawn`.
- `"spawns"` can carry `"facing"`.

Interior layouts use `#` for wall caps (rows may start with `#`, so only `"# "` lines are comments), `w`/`n`/`v` for two-tile wall faces (plaster, store tiles, block), and floor characters for wood, store vinyl, tatami, genkan and indoor concrete. Wall caps and faces collide. The floor right below a wall face gets a shadow decal.

## Testing

`tests/test_runner.tscn` runs every `test_*.gd` suite in `tests/unit` and `tests/integration` (based on `TestCase`, with no plugins). A custom `Logger` counts engine and script errors during each test, so a crash fails the test. The runner exits with code 1 on any failure.

## Structural changes from the CLAUDE.md suggestion

| Addition | Reason |
|---|---|
| `tools/` | Art generator, map builder and screenshot capture. These are developer-only and not shipped. |
| `scenes/objects/buildings/` and `scenes/objects/props/` | Separate large buildings from small props. |
| `scripts/maps/`, `scripts/objects/`, `scripts/ui/`, `scripts/main/` | Folders for map, object, UI and top-level scene scripts. |
| `data/maps/` | Map data. |
| `data/store/`, `data/suppliers/` | Store fixtures, shelf types and suppliers (Milestone 3). |
| `assets/store/`, `assets/items/` | Stock fixtures and product art. |
| `tools/audio/` | Sound effect generator. |

Folders for later milestones will be created when they are needed. Godot doesn't track empty folders.
