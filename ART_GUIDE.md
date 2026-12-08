# Art Guide: Little Corner Store

All art is original or supplied by the user. The player sprite is user-supplied: see "Characters". The other Milestone 1 assets are drawn procedurally by `tools/art/*.py` from one shared palette, so they can be regenerated or tweaked consistently. A hand-drawn PNG can replace any generated file, as long as it keeps the same file name, size and frame grid.

## Detailed, dimensional pixel art (2026-12-07)

The user's direction (CLAUDE.md section 18) supersedes the flat look of the earlier generated art.

**Master reference (user, 2026-12-07):** `references/hanamori_master_reference.png` (the town map) and `references/hanamori_style_sheet.png` (shop row, playable view, Corner Stop interior and style guide). They are the master design reference for the look *and* the layout of Hanamori, not loose inspiration. The playable world is built from tiles, sprites, collisions and scenes so that it reads as the same world. Never trace them or use them as a background. The older `docs/concept/town_map_reference*.webp` and `style_guide_reference.webp` are the same pictures.

**Status:** the benchmark (`tools/art_test/benchmark.tscn`, art in `tools/art/benchmark.py` and `tools/art/art_test.py`) awaits the user's approval. Until then, all the art in the game's maps (ground, buildings, trees, props, interiors) counts as **temporary placeholders** and will be redrawn district by district in the approved style.

**The benchmark sets the standard.** It is a playable slice of Central Town with Corner Stop inside and out, a two-storey bakery, the fountain corner of the square, a road with curbs and a crosswalk, trees, lamps, benches, planters, a fence, and townsfolk walking. Every new asset is checked against the reference and the benchmark side by side before it goes in.

**What the reference shows, and how the benchmark matches it:**
- **Palette:** warm and saturated. Grass is a mid/yellow green (`GRASS`), the paving is warm pink-beige (`FLAG`), the asphalt is warm grey-brown (`ASPHALT`), wood is red-brown (`PLANK`, `WOOD`) and lit glass is cream-gold. No cold greys except slate roofs and steel.
- **Ground:** big rounded flagstones (about 8 px, four per tile, lit upper-left rim, shaded lower-right rim, warm grout) for the square and pavements; grass with tufts and the odd flower; flowerbeds edging the square; asphalt with a cream centre dash, light stone curbs and a zebra crosswalk.
- **Density:** no empty grass. Trees stand in tight overlapping canopies behind buildings and along edges, the square is lined with planters, bushes, lamps and benches, and something sits every few tiles.
- **Buildings:** each with its own silhouette and materials (the bakery's slate roof, gable and weatherboards; Corner Stop's flat roof with a rooftop unit, a blue roof band, a lit white sign with red letters, a green canopy and a glass front showing a bright, crowded shop). Corner Stop never has green, orange and red stripes together (the reference's stripes are a real chain's), so its canopy is green with a white pinstripe.
- **Interiors:** warm tiled floor, a cream block wall over a wooden wainscot with a green rail, wooden shelves crowded with colourful products, blue glass fridges lit from inside, a wooden counter with a register, plants, fruit crates, a red rug at the door, a clock and posters.
- **Light:** from the upper left; soft cast shadows down-right; dark hue-shifted outlines; at dusk, warm window, sign and lamp glow drawn as additive layers.
- **People:** the chibi 32×48 townsfolk sheets, walking about. They read larger against the buildings than in the reference; see "Open questions" below.

**Open questions for the user:** whether characters should be drawn smaller (the reference shows them at about a third of a shop's height; ours are about a quarter of the bakery and a third of Corner Stop), and whether the UI moves from the charcoal and pink look to the reference's cream labels with brown frames.

**Earlier notes on the look (2026-12-07, first town picture):**
- **Roofs:** steep, dark slate (`SLATE` ramp) seen well from above, with front gables, dormers or round gable windows, ridges and chimneys. Some Market Street roofs are terracotta.
- **Walls:** warm weatherboards and tan boards in two storeys, with darker timber corner posts and floor beams.
- **Windows:** cream sash frames with four warm panes, shutters and flower boxes.
- **Shop fronts:** striped awnings (red, orange or pink with cream), sign boards, wall lanterns, stone steps, and flower hedges in planters.
- **Trees:** round, dense canopies with yellow-green highlights, and pink cherry blossoms.

Rules every new asset follows:
- **Light from the upper left.** Each object gets a top/left highlight band, a mid tone and a bottom/right shade, plus a darkest edge pixel line toward the shadow side. Never a single flat fill.
- **Outlines:** dark, hue-shifted (not pure black) outer pixels, lighter on lit edges where the silhouette sits against the sky or a lit surface.
- **Cast shadows** fall down and to the right, as a soft-edged translucent ground shape baked under the sprite, and are wider than the object's base. Use ambient occlusion (darker pixels) where an object meets the ground, at wall corners, under eaves and inside window recesses.
- **Buildings:**
  - A roof with thickness: a lit front edge, tile or shingle rows, and an overhang that throws a shadow band on the wall.
  - Textured walls (brick, planks or plaster with variation).
  - Recessed windows: frame, sill, glass reflection and a warm lit interior.
  - Framed doors with a handle and a step.
  - A foundation strip, attached signs, flower boxes and an outdoor display.
  - Each shop has its own architecture.
- **Nature:** trees made of clustered foliage blobs in four or more shades, with highlights on the upper left, a dark underside and a visible trunk with roots. Bushes have uneven outlines. Grass mixes tufts, flowers and weeds. Paths have uneven stones, mortar, edge pebbles and grass creeping over them.
- **Warm light:** window and lamp glow is drawn into the art (a lit pane and a halo) and can be strengthened at dusk by a light layer in Godot.

## Pixel density and resolution

- The game renders at **640×360** and scales by a whole number (×2 at 1280×720, ×3 at 1080p).
- One art pixel is one game pixel. Don't scale art inside the game.
- Textures use nearest-neighbour filtering only.

## Perspective and lighting

- Top-down 3/4 view. Ground is seen from above, and buildings and props show their front face plus a sliver of roof.
- Light comes from the **upper left**. Highlights go on top and left edges, shadows on the bottom and right.
- Props have a soft ground shadow ellipse in `SHADOW` (RGBA 46,36,48,80) baked in.

## Tiles

- **16×16 px.** Atlas: `assets/tilesets/town_tiles.png` (8×10), indexed by name in `town_tiles.json`.
- **Grass** has 6 variants: plain, dense, wildflowers, clover, stones and damp.
- **Decals** (`decal_*`) are transparent overlay tiles on the map's Decals layer: cracks, puddles, petals, leaves, pebbles, weeds, moss, mushrooms, tall grass, manholes, drains, oil stains and litter. The map builder scatters them per terrain (seeded) and also places hand-picked ones from the props JSON.
- Terrain transitions use 4-bit edge masks (N=1, E=2, S=4, W=8) instead of full autotiles. For example, `path_5` is a path with grass on its north and south sides.
- Obstacle tiles (fences, hedges) have transparent backgrounds and sit on a y-sorted layer.

## Buildings

- Buildings are drawn at the player's scale. The 46 px player should be about a third of a storefront's height.
  - **Corner Stop exterior** is 208×168. The scene's base is the centre of the foundation, and the door is centred 24 px right of the base.
    - Since 0.3.8 it is a modern one-storey konbini (the user's reference picture, layout idea only). From the top: rooftop housing and roof edge (y 0-25), a wide lit sign with a green band, an orange band and a cream logo oval (26-63), three SALE price boards (64-83), a full glass front lit from inside (84-151), the base (152-157) and paving (158-167).
    - Its dark frame uses the `machiya_dark*` palette entries, and the lit sign uses `sign_lit*`. Never put green, orange and red stripes together on the sign (see Branding).
  - **The cottage** is 160×144, with the door centred on the base.
- **Detail layers, top to bottom:** roof clutter (equipment, moss, puddles), signage or eaves, the facade with windows that show an interior, door furniture (lamps, plates, notes), and a foundation with vents and steps.
- Wear (cracks, rust, ivy, cobwebs) is shown, but kept light so the buildings read as neglected, not ruined.

## Interiors (Milestone 2)

- **Walls in 3/4 view:**
  - A wall cap (`wallcap_*`, near-black with a lighter rim on the room side) is the top of any wall.
  - The north wall of a room also shows a two-tile face: plaster for the cottage, white tiles with Corner Stop's green band for the store, painted block for storage.
  - The lower face tile carries the baseboard.
  - Hang wall decor (`wall_decor.png`, 32×24 frames) with its base just above the floor line, so the player always draws in front.
- **Floors:** wood boards, a soft vinyl checker in the store, 32×16 tatami mats, polished genkan stone, and indoor concrete with dust and scuffs.
- **Furniture** (`tools/art/furniture.py`) uses the same 3/4 recipe as props: a lighter top strip, a front face, a dark right and bottom edge, an outline and a baked floor shadow. Pieces stand against the back wall with their sprite overlapping the wall face.
- Rugs go on the map's FloorDecor layer, never in Entities.
- **Shopfronts** (`tools/art/shops.py`) share one 144×128 painter: roof (kawara or flat), sign board, striped awning, two lit display windows and a centered door. The sign text, palette, window display and one extra detail per shop make each distinct.

## Store stock (Milestone 3)

- **Products** (`tools/art/products.py`): every product has a 16x16 **icon** (menus, HUD, flying effect) and a 5x7 **mini** (drawn once per unit on shelves and box labels). Both sheets use the frame order of `icon` in `products.json`. Packaging colors (`pk_*`) are deliberately brighter than the world so stock pops. They have no tint entry.
- **Stock fixtures are drawn empty.** Units are drawn in-game at the positions in `data/store/shelf_types.json` (`display`), measured from the top-left of the fixture's sprite frame. When redrawing a fixture, keep its shelf rows where the layout expects them, or update the layout.
  - Gondolas (`stock_shelf.png`, 48x50): 3 rows on rails at y 23/31/39, 6 units of 6 px each. Signs are SNACK (orange), FOOD (red) and DAILY (green).
  - Drink fridge (`stock_fridge.png`, 32x58): frame 0 working and lit, frame 1 broken. Three glass shelves, 4 units per row across both doors.
  - Fresh chiller (`fresh_chiller.png`, 52x36): three wells with 4 units each, in two staggered rows.
- **Movable furniture (section 4B):** gondolas and display racks have side-facing art (`stock_shelf_side.png`, `display_rack_side.png`, drawn facing right and mirrored for left) with their own `display_side` unit layout. The gondola's three sign frames (SNACK, FOOD, DAILY) follow the category chosen when it is placed (`sign_frames` in `data/store/furniture.json`).
- **Placement and drop feedback:** the ghost and the box drop marker use `PlacementPreview.VALID` (soft green) and `INVALID` (soft red), translucent fill with a 1 px outline.
- **Bought shelves** (`tier_shelf_small/medium/large.png`, 34 px wide, 28/40/52 px tall): plain wood with a green sign strip showing one dot per space, and one 8-unit row per space at y 7 + 12 per row (`general_shelf` layout in `shelf_types.json`). The flat-pack box (`flatpack_box.png`) is a long, flat cardboard parcel with two tape bands, one 24x22 frame (the same size as a delivery box).
- Delivery boxes (24x22: closed, open) have a paper label where the product mini goes. The carried crate is 16x12. The order terminal is a cream CRT on a small desk.

## Characters

- **Frame:** 32×48 px. The feet (origin) are at x=16, y=46. In Godot the sprite offset is (0, -22) with `centered` on.
- **Player source art:**
  - The player sprite comes from the user-supplied sheet `docs/concept/main_character_sprites.png` (made by the user with ChatGPT). `docs/concept/main_character_concept.webp` is the matching concept sheet.
  - `tools/art/import_player_sheet.py` builds `assets/characters/player/player_base.png` from it, and `generate_all.py` runs the importer. Never hand-edit the output PNG: change the source or the importer.
- **Importer steps:**
  - Cut each figure out, splitting figures whose hair touches.
  - Scale to a 46 px standing height, with a separate reference height per source row because the source rows differ in scale.
  - Make the alpha hard and remove stray specks.
  - Lightly sharpen.
  - Place each figure with its feet on y=45 and the torso centred on x=16.
  - Quantizing to a small palette was tried and erased the faces, so the importer doesn't.
- **Style:** chibi, a head about 45% of a ~46 px figure. Long near-black hair, dark puffer jacket, white hoodie, dark skirt, white socks and dark sneakers. Soft shading with a dark outline. NPCs drawn later should sit at the same scale (about 44–46 px standing).
- **Views:** front, back, and side. The source's side frames face right, so the left row is the mirrored right row. The side idle uses one frame for both idle columns.
- **Sheet grid** (shared with future layered sprites): 6 columns × 4 rows.
  - Rows: down, up, left, right.
  - Columns 0–1: idle.
  - Columns 2–5: the source's 4-frame walk cycle at 8 fps.
- **Unused source poses** (more walk variants, talking, emotes, sitting, sleeping) stay in the source sheet for later milestones. Add them by extending `GROUPS` in the importer.
- **Henrik Dahl** (`assets/characters/npcs/henrik_dahl.png`, redrawn 2026-12-07 at the user's request) follows the townsfolk samples below. He is built from the boy sample with sandy hair, a maroon headband, a short beard, a green work shirt, a brown carpenter's apron with a pencil in its pocket, slate trousers and brown boots. His sheet is the full 6×4 grid. `IdleNpc` plays the two idle frames of the row he faces; the second idle frame "breathes", with the head and body one pixel lower. His cart is `assets/environments/props/lumber_cart.png` (48x36), still drawn in `characters.py`.
- **Townsfolk and customers (user samples, 2026-12-07):**
  - Style reference: `docs/concept/customer_girl_sprites.webp` and `docs/concept/customer_boy_sprites.webp`, from the user. They show a long-haired girl and a messy-haired boy in plain everyday clothes, with Front, Right, Back and Left rows of 4 frames each.
  - **The user asked for every generic townsperson and other NPC still to come to follow these samples:** the same chibi build, soft shading, dark outline and full 4-direction walk, made different with clothes, hair and skin.
  - `tools/art/import_customer_sheets.py` builds `assets/characters/customers/customer_1..4.png`. `generate_all.py` runs it. It uses the player's grid (6×4 frames of 32×48, feet on y=45) and the player importer's scaling and sharpening.
  - **How a look is made:**
    - The importer removes the samples' baked-in checker background.
    - It sorts each pixel into hair, skin, top, bottom or shoes, and moves it onto the look's colour, keeping its shading.
    - It can add a cap or a headband.
  - The samples' own left rows are used, not mirrored.
  - Add a customer look by adding an entry to `LOOKS`, and a named NPC by adding one to `NPC_LOOKS`. A named NPC's sheet is written to `assets/characters/npcs/`.
  - Extras for named NPCs: `apron` (with `pencil`), `beard` and `headband_y`. The beard is drawn on the finished 32x48 frames, because the samples' faces are only a few pixels tall there. Mix skin tones as well as clothes, because Hanamori is multicultural.
  - The current four looks:
    1. Ginger hair with a clip band, rose top, grey skirt.
    2. Black hair with a red headband, sage top, brown skirt, darker skin.
    3. Blond hair, teal tee, charcoal trousers.
    4. Black hair under an orange cap, green tee, khaki trousers, deep skin.
  - **Named characters** (the romance cast and neighbours) get their own art in the same style when their milestones come.
- **Layering plan for Milestone 6,** bottom to top: body/skin → bottoms → shoes → tops/dresses → hair → hats/accessories. Every layer uses the same grid and origin.

### Townsfolk with their own hairstyles (2026-12-07)

The user asked for NPCs with different hairstyles and clothes, not only different colours, in the same sprite style. `tools/art/townsfolk.py` builds them from the customer samples like `import_customer_sheets.py` does. The new hair and clothes are drawn on the full-size source figure *before* it is scaled down, with the same outline weight (5 source px), so they pass through the same downscale and match the samples. The figure is padded first so that hair can grow past its old outline.
- **Hairstyles:** a bob, a high ponytail with a tie, big curly hair and twin buns. They are drawn as shaded volumes behind the face. The old hair's outline inside them turns to hair, except along the face.
- **Clothes:** stripes, bib overalls, an open jacket over a shirt, a collar and a scarf.
- **Height limit:** frames have no headroom (the figures are 46 px tall with the feet on row 45), so hair grows sideways and backwards, never upwards.
- **Avoid cutting long hair shorter.** It leaves broken outlines, so short styles start from the short-haired sample.

## Portraits (from Milestone 7)

- 128×128 px or larger, with a transparent background, framed at the shoulders.
- Same palette families, with a slightly higher detail level than the sprites.

## Palette

The master list is `tools/art/palette.py`. Never put hex values directly in an asset script.

**Vibe: cozy gothic-cute with soft color.** It began as dark monochrome (chosen by the user on 2026-12-04 to match the player sprite) and was made "a bit vibrant" the same day at the user's request.

**How color works:** the hex values in `PALETTE` set each color's *lightness*, which is the value structure. `TINTS` then gives every color family (matched by name prefix) a hue and a saturation, keeping that lightness. `VIBRANCE` scales all tints together (0 = monochrome, 1 = current). The family table below lists the untinted base values.
- Keep saturation moderate (most families are 0.1–0.5). Stone, concrete and metal stay nearly neutral, so the plants, brand and accents stand out.
- New colors: add the base value to `PALETTE`, and add a `TINTS` entry if the family is new.

The original monochrome rules still guide value and mood:
- Near-greyscale with a faint violet tint.
- **Dusty pink is the only accent:** blossoms, flowers, petals and UI highlights.
- **Corner Stop keeps a muted green/orange/red brand,** as the town's one quiet splash of color.
- New colors should stay low-saturation. Use pink sparingly so it stays special.

| Family | Colors |
|---|---|
| Outline | `outline` #1a171c, `ink` #26222a |
| Grass | #343835 · #404441 · #4c514d · #5a605b · #727a73 |
| Dirt / path | #5f5a62 · #757076 · #8d888c · #a19ca0 |
| Stone / sidewalk | #6d6a73 · #89868e · #a9a6ad · #bebbc2 |
| Asphalt | #2a292f · #35343a · #3e3d44 · #4a4950 |
| Wood | #3b353a · #514950 · #675e64 · #7c7277 |
| Foliage | leaf #25292a → #6b736c; blossom (accent) #7f5c69 → #d9b5c0 |
| Details | puddle #2a2b35 / #5d6374 / #9aa1b3, moss #566050, mushroom cap #b88a98 |
| Extra trees | cedar #2a302d → #47504a, maple #56363f → #ad7782, ginkgo #6a634c → #c1b893 |
| Interiors | wall cap #2b2830, plaster #b9b2b4, wall tile #d4d1d7, wood floor #5e5458, vinyl #b2afb6, tatami #878672, fabric #5c5566, quilt #b08f9b |
| Night sky | #2f2c36 · #4a4653 · #76717e, moon cream #e4dfe6 |
| UI | panel #1c1a20, button #2e2b34, hover #423d4a, slot #2a2730 (locked #1f1d23 hatched #2c2931), text #e8e4ea, muted #8c8794, accent #e7b9c8 / #d3a0b1 (dusty pink) |

**Corner Stop brand (original):**

| Role | Color |
|---|---|
| Green | #4d7a64 (dark #3a5e4d, light #6c9781) |
| Orange | #c08859 (dark #9c6a43) |
| Red accent | #a65853 |

The sign is a green board with cream lettering and an orange dotted trim. The logo is a cream tile with an orange "corner" and a red dot. Avoid horizontal green/orange/red triple stripes, so the brand never echoes a real konbini chain's trade dress.

## UI

- **Square tubes and flat fills (2026-12-07):** every panel (the hotbar, bag, shop and storage screens, their tabs, menus and the conversation box) has a 5 px square charcoal tube: dark outline, mid grey, a light line along the middle, mid grey, dark outline. `panel.png` is 32 px with 8 px margins. Slots, buttons, tags and tooltips are flat squares with no border or rounded corners. Buttons darken when pressed. A hovered or focused button gets a 2 px square pink tube (`button_hover.png`, and the hollow `button_focus.png`) and pink text. The layout idea for the bag, shop and storage screens came from the user's reference screenshots. The art is original.
- Text is light (`ui_text`). Titles, selection and focus use the dusty pink (`ui_accent` / `ui_accent_dk`). Disabled text is muted grey.
- **Item slots:** `slot.png` (18 px) is a flat square one shade lighter than the panel. `slot_locked.png` is darker with a diagonal hatch for bag rows that aren't unlocked. The selected slot gets a 1 px pink ring and a hovered slot a thin grey outline. Quantities sit bottom right with a dark outline. `UiStyle.draw_slot()` draws them all the same way.
- **Shelf category signs:** a shelf set to one category gets a 9 px sign: a board in the category's `sign_color`, a darker edge, a light line along the top and the category's short `sign` word in cream. It sits centred just above the shelf, or over a gondola's printed sign when the printed one doesn't match.
- **Conversation box:** a tube panel across the bottom of the screen with text at 18 px (the UI font doubled). When someone is speaking, their name sits on a small tube nameplate above its top-left corner, in pink.
- **Icons** (16 px): `icon_bag`, `icon_box`, `icon_rack`, `icon_shelf` (the tabs on the screens' left edges) and `icon_stack` (add to existing stacks).
- The hotbar is nine 22 px slots in a square tube panel at the bottom centre, with the slot number top left. A box in a slot shows the box with a small product icon.
- The item tooltip is a flat square one shade lighter than the panels (so it reads where it overlaps them), with a pink name, a muted category line and light detail text. Its description wraps at a fixed width. Tags over the world (location, toasts, prompts, rack fill) are flat dark squares with light text.
- The title screen is a night scene: stars, a crescent moon, thin clouds, and bare and blossom trees.
- **Font: "Hanamori Pixel"** (`assets/ui/fonts/hanamori_pixel.fnt` + `.png`).
  - An original proportional bitmap font with 7 px caps, a 5 px x-height and 2 px descenders.
  - Theme size is 9. It covers ASCII 32–126 only, so game text must be ASCII for now.

## Animation requirements (current and planned)

| Subject | Animation | Status |
|---|---|---|
| Player | Idle (2 frames), walk (4 frames) per direction | Done |
| Player | Interaction | Milestone 6 |
| Player | Holding the stock crate (follows facing, bobs while walking) | Done (Milestone 3) |
| Stock | Product icon flies between player and fixture; box opens (frame swap) | Done (Milestone 3) |
| Stock | One item per E/F: the icon flies to or from the shelf space, and the held item does a quick "reach" squash | Done (section 4B) |
| Boxes / furniture | Box lifts into the hands and drops; furniture fades while its ghost is placed | Done (section 4B) |
| Player | Dedicated pick-up / place poses | Milestone 6 (layered sprites) |
| Environment | Swaying trees, flowers, lamp glow at night | Milestone 9 or 12 |

## Naming conventions and file formats

- `snake_case.png`, named for what it shows: `corner_stop_exterior.png`, `vending_machine.png`.
- Sheets with variants use horizontal frames (`trees.png`: leafy, blossom, bare, cedar, maple, willow, ginkgo), selected with the `variant` export.
- Folders:

| Folder | Contents |
|---|---|
| `assets/characters/<player\|npcs\|customers>/` | Character sprites |
| `assets/environments/<buildings\|props>/` | Buildings and props |
| `assets/tilesets/` | Tile atlases |
| `assets/ui/` | UI art and fonts |
| `assets/items/` | Product icons and minis |
| `assets/store/` | Stock fixtures, delivery boxes, crate, terminal |
| `assets/audio/sfx/` | Sound effects (WAV, generated by `tools/audio/sfx.py`) |

- Formats: PNG with alpha for all sprites. The font is BMFont text (`.fnt`) plus a PNG atlas.
