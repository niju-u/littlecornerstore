# Game Design Document: Little Corner Store

> *A little shop, a little town, and a whole lot of stories.*

The full, authoritative design lives in **CLAUDE.md**: the cast, schedules, systems and rules. This document records how the design is being realized, and any design details decided during development. It doesn't repeat CLAUDE.md.

## Core loop (target)

Wake up → open Corner Stop → receive deliveries and restock shelves → personally run the register (scan, total, payment) → close up → explore Hanamori, visit neighbors, follow routines, and build relationships → sleep. The town and its people are the heart of the game. The store is the daily rhythm.

## Design decisions made so far

| Date | Decision | Reason |
|---|---|---|
| 2026-12-04 | Strict four-direction movement where the last key pressed wins | Matches the spec. Reads cleanly with four-direction sprites. |
| 2026-12-04 | Base resolution 640×360, 16 px tiles, 32×48 characters | Integer scaling to common monitors. Characters are about 2.5 tiles tall, which leaves room for detail. |
| 2026-12-04 | Corner Stop brand: a green sign board, cream lettering, orange trim and a "corner" logo | Konbini feel in green/orange/red without the triple-stripe trade dress of a real chain. |
| 2026-12-04 | The game starts in front of the closed store, facing it | Sets up the premise: "The new owner arrives soon! ...That's you." |
| 2026-12-04 | Interaction text is plain and friendly, with light story hooks | Seeds of later content: the out-of-order note signed "K." (previous owner mystery), crates whose supplier name has worn off (find the original supplier), and a lost cat named Mochi (side quest). These are seeds only. Nothing is decided yet. |
| 2026-12-04 | No time pressure in Milestone 1 | The clock arrives in Milestone 5. |
| 2026-12-04 | The default player look is the user-supplied "Chibi Dark-Haired Girl" sprite sheet (long black hair, puffer jacket, hoodie, socks and sneakers) at about 46 px tall | Requested by the user. Milestone 6 customization will build on this as the default appearance. NPCs should match its scale and chibi style. |
| 2026-12-04 | Buildings are scaled to the chibi player (Corner Stop 208×168, cottage 160×144), and the town is denser with everyday clutter (bus stop, shrine, laundry, poles) | Requested by the user. The bigger sprite made the old buildings look small. Everyday clutter makes Hanamori feel lived in before NPCs arrive. |
| 2026-12-04 | Art direction changed to dark monochrome / gothic-cute (near-greyscale with a violet tint, dusty pink as the single accent, Corner Stop keeps a muted brand color) | Chosen by the user to fit the player sprite. This knowingly departs from CLAUDE.md's "colorful" art direction. Cozy is kept through warm lamplight, cute details (sleeping cat, crow, mushrooms) and soft shapes. Later seasons and festivals should add color through the accent and lighting, not saturated base colors. |
| 2026-12-04 | The look became "a bit vibrant": soft, moderate color on the same value structure (palette tint layer) | Requested by the user before Milestone 3. It keeps the gothic-cute mood and the player sprite's style, and moves back toward CLAUDE.md's colorful direction. Seasons can tune the tints later. |
| 2026-12-04 | Hanamori has five districts (central, residential, commercial, coastal, nature/community) with the train station as the main entrance (CLAUDE.md §3). The player's house stays beside Corner Stop, on the border of the central and residential districts | User decision. It keeps the home-behind-the-store premise and the existing Corner Street map. |
| 2026-12-04 | Buildings are entered by interacting with their door. Interiors are left by walking onto the doorway, and outdoor maps join at their edges | Interacting avoids walking into a store by accident while exploring. Walking out feels natural. |
| 2026-12-04 | Town Square shops are closed until their owners arrive (Milestones 7 and 11). Each has its own door sign and window text | Keeps Milestone 2 in scope while making the square feel lived in. |
| 2026-12-04 | Shop names: Petal & Stem (flowers, Emi works here), Lantern Cafe (Mika), Hanamori Books (Ayu), Brooks Bakery (Oliver) | Original names. A placeholder until the user decides otherwise. |
| 2026-12-04 | Stocking is physical (CLAUDE.md section 4A): box → rack or hands → shelf, with a 12-unit carry limit. Shelves have 3 spaces with one product each | Feels like working in a konbini. Spaces make organizing and prioritizing products a real choice. |
| 2026-12-04 | Stocking and ordering use small list menus at the fixture. The world keeps running | Physical walking does the work, the menu only picks what and how many. Customers (Milestone 4) shouldn't freeze while the player stocks. |
| 2026-12-04 | Starter state: 6 boxes of everyday stock, a little in storage, 5000 business funds, and two suppliers (Hanamori Wholesale, Seaside Fresh Kitchen) | Enough to stock part of the store on day one. Fresh food has to be ordered, which introduces the terminal. |
| 2026-12-04 | Until the clock exists, orders arrive the next time the player enters the store | Keeps ordering playable in Milestone 3. Supplier delivery days take over in Milestone 5. |
| 2026-12-04 | Store organization (CLAUDE.md section 4B): every product has a category and subcategory, shelves have free display names separate from their rules, furniture moves on a tile grid, a 1-9 hotbar, whole boxes are carried, one item per E, and one shared item tooltip | Requested by the user. The player organizes the store with their own hands. |
| 2026-12-04 | Shelves move only when empty (hold E with empty hands; a tap opens the panel). Boxes go down with E at an empty spot, not Q. A shelf's category is chosen when it is put down, and only then. F takes one item back while holding stock. Boxes can be put down on any map | Requested by the user after trying section 4B: simpler keys, fewer menus, fewer refusals. |
| 2026-12-04 | Built-in shelves stay (movable when empty). Extra shelves come from a new NPC, Henrik Dahl, a furniture maker with a stall in Town Square (Dahl Woodworks, placeholder name): small 8 items, medium 16, large 24 (1, 2 or 3 spaces of 8), paid from business funds and delivered as a flat-pack box that the player sets up in the store with E | Requested by the user. Expanding the store becomes a goal for business funds, and setting up a shelf is as physical as stocking it. |
| 2026-12-04 | Henrik Dahl: a bearded carpenter with a headband and apron, warm and practical, Scandinavian background. Recently set up in Hanamori and sells from a hand cart | Adds to the multicultural cast (CLAUDE.md section 3). His schedule, dialogue and workshop come with the NPC milestones (5 and 7); for now he stands at his stall. The name and details are placeholders the user can change. |
| 2026-12-07 | Henrik gets a craftsman's workshop, Dahl Woodworks on Market Street, which is also the street's hardware shop. He sells from its counter | Requested by the user, with the world map redesign (WORLD_MAP.md Stage A). |
| 2026-12-07 | Art direction: detailed, dimensional pixel art with rich, warm colour, cast shadows, layered shading and warm light (CLAUDE.md section 18). A visual test area is reviewed before the town is redrawn | User direction, with a town map illustration as the quality reference. It replaces the near-monochrome palette once approved. |
| 2026-12-04 | The customer side of the checkout counter is kept clear of furniture | Customers will queue there in Milestone 4. Before, a shelf could cover most of it. |
| 2026-12-05 | A tap of E on a shelf looks inside it like a chest: the category on top, the products' icons, counts and names, and no other text. Management stays on F | Requested by the user. Checking a shelf should be quick and visual. |
| 2026-12-04 | New story seeds: the broken drink fridge (main quest), the register card and the opening-day photo signed "K.", and a ledger "Corner Stop, Year One" in the cottage | Builds on the previous owner mystery. Nothing is decided beyond these seeds. |

## Section 4B player experience

1. Pick up a whole delivery box with E. It sits in a hotbar slot (1-9) and in your hands. Facing an empty spot, E puts it down there (or on the nearest free spot), in the store or anywhere in town.
2. Hold the box at a shelf: each E puts one item on it, and each F takes one back into the box. Each item flies across with a little reach and a sound.
3. With empty hands, hold E on an empty shelf to pick it up (a tap opens its panel). A green or red ghost shows where it can go, and R turns gondolas and racks sideways. Put it down, then choose what it holds: Snacks, Instant Food, Household... or Mixed. The shelf's sign follows.
4. F opens a shelf's panel: rename it anything ("Favorite Snacks"), go back to the suggested name, see its category, and take products back.
5. Hover over any product (hotbar, menus, boxes, shelves) to see what it is.
6. Need more room? Visit Henrik at Dahl Woodworks on Market Street and buy a small, medium or large shelf. It comes flat-packed with your next delivery. Carry the box to a free spot in the store, press E, place the shelf and choose what it holds.

## Milestone 3 player experience

1. The storage room holds a stack of delivery boxes under the delivery door, each labelled with what's inside.
2. Open a box (cardboard rip) and take a crate's worth of stock. The player carries it in both hands, and the HUD shows what's in it.
3. Walk to a shelf and stock it. The products appear on the shelf one by one, and a full space chimes. Drinks only go in fridges and snacks only on snack shelves. The menu says why when something doesn't fit.
4. Spare stock goes onto the storage racks for later.
5. The old computer behind the counter orders more from the wholesaler or the fresh kitchen. Come back in and the boxes are waiting.

## Milestone 2 player experience

1. After the arrival note, the store door slides open into a dusty Corner Stop: empty shelves, a broken fridge, the register under a sheet and a storage room behind it.
2. The cottage door opens into the player's new home, ready to unpack.
3. The road east leads to the Town Square: four closed shops, a fountain and a stopped clock.
4. Leaving any building returns the player to its door, facing outward. Saving anywhere, including indoors, continues in the same spot.

## Milestone 1 player experience

1. The title screen shows Corner Stop and the cottage under a moonlit night sky.
2. New Game fades into the street in front of the shuttered store.
3. The player can walk around the store front, yard, street and park. Facing an object shows an `[E] Verb` prompt, and interacting shows short descriptive text.
4. The mailbox holds a welcome letter from the neighbors. It is read once, then remembered after saving.
5. Esc opens the pause menu (save, main menu). Continue resumes exactly where the player saved.

## Open questions for later milestones

- Player naming and pronoun selection screen: planned for Milestone 6 alongside customization.
- Exact scale of building interiors relative to exteriors (Milestone 2).
