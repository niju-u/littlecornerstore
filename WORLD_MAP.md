# Hanamori World Map: Proposed Plan

_**Central Town rebuilt 2026-12-07** (master reference, `docs/concept/town_blueprint.png`): Corner Street and Town Square are now one map, `central_town`. The Town Hall, Corner Stop and the cottage face the fountain square from the north, the cherry garden is south-east, and a terrace with steps meets the main road along the south. The café, bookstore, bakery and flower shop moved to the south side of Market Street. Where this file still names Corner Street or Town Square, read Central Town; `data/maps/world.json` is the source of truth._

_Status: approved 2026-12-07 ("Yes, start Stage A"). **Stage A is built** (0.4.1):_
- _`world.json` with locations, connections and locks;_
- _the Town Square north lane and the Corner Street south path;_
- _the Residential Neighborhood;_
- _Market Street, first part;_
- _the Dahl Woodworks interior with Henrik._

_Stages B-D wait. The user's art direction (CLAUDE.md section 18) is being tested first._

_**Revised 2026-12-07 to follow the user's town map picture** (`docs/concept/town_map_reference.webp`, "This is what I want. Please follow the image and its style"):_
- _Market Street is west of Town Square, and Corner Street (Corner Stop and the cottage) is east of it, with the coast road beyond._
- _The clinic and the animal rescue center form an **East End** south-east of Corner Stop._
- _The train station is south of the square, Riverside Park and the Highlands are north-west, and the homes are north._
- _The locked shortcut is now the overgrown hokora footpath from Corner Street up to the homes (`hokora_path`)._
- _The tables below still describe the first proposal; where they differ, the diagram and `data/maps/world.json` win. The clinic exterior currently stands in Residential and moves to the East End when that is built._
- _**M** opens the town map (`TownMap`, drawn from world.json's `overview`) with the player's position marked._

This plan follows the user's "Hanamori World Map and Neighborhood Design" brief (2026-12-07), which replaces the five-district layout from 2026-12-04. The town is split into seven districts. Each district is its own scene, joined to its neighbours by roads and paths. The town square is the hub.

It keeps what already exists:
- **Corner Street:** Corner Stop, the player's cottage, the pocket park and the roadside hokora.
- **Town Square:** café, bookstore, bakery, flower shop, fountain, clock and notice board.

Together those two maps become **Central Town**. The player's house stays beside Corner Stop (user decision, 2026-12-04).

---

## 1. Top-down world layout

North is up. The sea is on the east side. Not to scale: each box is one district scene. `✖` marks a path that starts blocked and opens through progression.

```
┌──────────────────┐ ┌────────────────┐ ┌─────────────────────────┐   ┌───────────┐
│ NORTHERN         │ │ RIVERSIDE PARK │ │ RESIDENTIAL NEIGHBORHOOD│   │ COASTAL   │
│ HIGHLANDS        ├─┤ pond · gazebo  ├─┤ homes · gardens         ├───┤ DISTRICT  │
│ shrine · torii · │ │ library ·school│ │                         │   │ lighthouse│
│ waterfall ·forest│ └───────┬────────┘ └────────┬────────────┬───┘   │ beach ·   │
└──────────────────┘   river steps          north lane   ✖ hokora     │ dock      │
┌────────────────────┐ ┌────────┴──────────────┴──┐ ┌─────┴────────┐  │           │
│ MARKET STREET      ├─┤ TOWN SQUARE              ├─┤ CORNER STREET├──┤ coast road│
│ restaurant · shops │ │ clock hall · fountain ·  │ │ Corner Stop ·│  │           │
│ Dahl Woodworks ·   │ │ café · bookstore ·       │ │ your cottage │  └───────────┘
│ mechanic · arcade  │ │ bakery · flower shop     │ └──────┬───────┘
└────────────────────┘ └────────────┬─────────────┘ ┌──────┴───────┐
                       ┌────────────┴─────────────┐ │ EAST END     │
                       │ SOUTHERN ENTRANCE        │ │ clinic ·     │
                       │ train station · railway  │ │ animal rescue│
                       └──────────────────────────┘ └──────────────┘
```

**Landmarks for finding your way:**
- Town Square: the clock tower and fountain.
- Northern Highlands: the shrine's red torii.
- Coastal District: the lighthouse.
- Riverside Park: the gazebo and the big pond.
- Southern Entrance: the station's platform roof.
- Market Street: the shop banners over the street.

Each one can be seen from the edge of the neighbouring district.

**Size:** each exterior is about 40–60 × 30–40 tiles. That makes walking across one district roughly 20–40 seconds, and walking from Corner Stop to any neighbouring district under a minute.

---

## 2. District-by-district locations

| District | Identity | Locations |
|---|---|---|
| **Central Town** (built: Corner Street + Town Square) | Busy, tidy, lit shop fronts, cobbled plaza | Corner Stop, your cottage, pocket park, roadside hokora; town square with fountain and clock, café, bookstore, bakery, flower shop, community notice board, outdoor seating, vending machines, public phone |
| **Residential Neighborhood** | Quiet lanes, fences, porches, mailboxes, gardens, pets | NPC homes in varied styles, shared community garden, clinic with a small garden, a little shrine-side bench corner |
| **Market Street** | Lively, awnings, banners, crates, music from doorways | Sofia's restaurant, Luna's fashion boutique, Theo's mechanic workshop, Gabriel's music shop, **Dahl Woodworks** (Henrik's hardware and furniture workshop), weekend local market stalls, arcade |
| **Riverside Park** | Green and calm, water, flowers, wooden bridges | river, central pond, footbridges, gazebo, picnic lawn and tables, playground, flower field, walking trail, library with a reading garden, school and community learning center, animal rescue center (kennels, cat house, adoption yard), Amara's art studio and small gallery |
| **Coastal District** | Sand, salt-bleached wood, nets, gulls | main beach, fishing dock, boardwalk, small lighthouse, seafood restaurant, lifeguard station, outdoor activity rental hut, beachside vending machines, rocky shoreline, music studio and venue ("the Tidehouse") at the boardwalk's end |
| **Northern Highlands** | Wild, cedar forest, moss, mist | old shrine (the large one; the hokora stays on Corner Street), dense forest, waterfall, mountain trail, small cave, abandoned cabin (a lead into the previous store owner's story), flower meadow, hidden pond, scenic overlook |
| **Southern Entrance** | Country station, open fields, the outside world | small train station, bus stop, railway crossing, road out of town, parking area, tourist information board, delivery truck access road |

---

## 3. Road and path connections

Every district has at least two ways in, apart from the Highlands at first. There are no dead-end main roads.

| From | To | Route | State at first |
|---|---|---|---|
| Corner Street | Town Square | the main road, east (already built) | open |
| Corner Street | Riverside Park | the hokora lane, north-west (already a path on Corner Street) | open |
| Corner Street | Market Street | the south path below the pocket park | open |
| Town Square | Residential | the north lane between the shop rows | open |
| Town Square | Coastal | the coast road, east along the main road | open |
| Town Square | Southern Entrance | the plaza steps, south (today's "road to the station: closed for repairs" notice) | open once Southern Entrance is built |
| Residential | Riverside Park | the river bridge, west | open |
| Residential | Riverside Park | a gap in the overgrown hedge, a second shortcut | ✖ overgrown: cleared through a quest |
| Residential | Coastal | the seaside lane, east | open |
| Market Street | Southern Entrance | the station road, east | open |
| Market Street | Corner Stop's delivery yard | a back gate, a shortcut to the store | ✖ locked: opens with a store upgrade |
| Riverside Park | Northern Highlands | the forest trail, north | open |
| Riverside Park | Highlands waterfall | the old footbridge | ✖ broken: repaired through a quest |
| Coastal | Northern Highlands | the cliff path, north | ✖ fallen tree: cleared through a quest |
| Southern Entrance | outside Hanamori | the road out of town | ✖ story-locked (future travel) |

Until a district is built, its exits show a closed-road sign instead of leading nowhere: "The road to the beach is being repaved."

---

## 4. Building placement

- **Central Town:**
  - Corner Stop stays a short walk from the plaza, as now.
  - The notice board, vending machines and phone stand at the plaza's edges, where people walk past.
  - Outdoor seating goes by the café.
- **Residential:**
  - Two short streets in a loose "T", with homes spread out (not all romanceable characters side by side).
  - The clinic sits at the south end, close to Town Square, so patients can reach it easily.
  - The community garden is in the middle.
  - Theo's house is on the eastern outskirts, with a garage.
- **Market Street:**
  - One street lined with shops on both sides, running east to the station road.
  - Dahl Woodworks stands at the western end, nearest Corner Street, so buying shelves is a short trip.
  - The arcade and the weekend market stalls are near the eastern end.
- **Riverside Park:**
  - The river runs north–south through the middle, with the pond and gazebo on the east bank.
  - The library and school share a lawn on the west bank.
  - The animal rescue is at the northern edge, by the forest trail, with Tessa's home next door.
- **Coastal:**
  - The boardwalk runs along the beach, with the dock at the north end and the lighthouse on the rocks beyond.
  - The Tidehouse (music studio and venue) and the seafood restaurant face the boardwalk.
- **Highlands:**
  - The trail climbs from the south-west. The shrine is in a clearing halfway up.
  - The waterfall and hidden pond are east of the shrine.
  - The cabin and cave are high up in the north.
- **Southern Entrance:**
  - The station platform runs along the railway at the bottom.
  - The bus stop and parking are beside the station building.
  - The level crossing is on the station road.
  - The delivery trucks' road joins here.

### Henrik's workshop: Dahl Woodworks (Market Street)

Henrik moves from his cart in Town Square into a real craftsman's workshop.

**Outside:**
- a timber building with a pitched shingle roof and big sliding barn doors left open;
- a carved sign with a crossed saw and plane;
- planks stacked under a side awning;
- a sawhorse with a half-cut board, and wood shavings on the ground;
- a finished bench and chair set out front as samples.

**Inside:**
- a long workbench with a vise and clamps, and a pegboard wall of saws, chisels, planes and squares;
- lumber racks, a lathe in the corner and a sawdust-dusted floor;
- the three sample shelves he sells, on display;
- a small sales counter where he stands.

He sells from the counter, with the same shop screen as today. He also covers the "small hardware shop" from your list: shelves now, and later tools and store-equipment upgrades.

His home is a small room behind the workshop. His cart in Town Square leaves, or comes back for festivals.

---

## 5. Homes and workplaces

**Romanceable characters**

| Character | Home | Workplace and usual places | Checked against CLAUDE.md schedules |
|---|---|---|---|
| Ayu Takahashi | Residential, west street (quiet, a book-filled porch) | Bookstore (Town Square); café mornings; lunch at Riverside Park | ✔ |
| Luna Hayes | Residential, central (pink-trimmed house, rose garden) | Fashion boutique (Market Street); Town Square, café | ✔ |
| Theo Bennett | Residential outskirts, east (house with a garage) | Mechanic workshop (Market Street); Town Square lunches | ✔ |
| Mika Fujimoto | Residential, south end, nearest Town Square | Café (Town Square); park (Riverside); restaurant | ✔ |
| Sora Watanabe | Residential, beside the clinic | Clinic and clinic garden (Residential) | ✔ |
| Yui Hayashi | Coastal, cottage above the boardwalk | Music studio and venue, the Tidehouse (Coastal); beach lunches | ✔ |
| Elias Rivera | Coastal, beach house by the rental hut | Riverside Park mornings, beach afternoons; outdoor hut | ✔ |
| Tessa Brooks | Riverside Park, next to the rescue | Animal rescue center (Riverside); park lunches | ✔ |

**Neighbours**

| Character | Home | Workplace and usual places |
|---|---|---|
| Oliver Brooks | Residential | Bakery (Town Square), Town Square |
| Sofia Martinez | Residential, east street | Restaurant (Market Street), local market |
| Daniel Kim | Residential, a rented room | School and library (Riverside), café, arcade (Market Street) |
| Amara Okafor | Riverside, above her art studio | Art studio and gallery (Riverside), park |
| Clara Bennett | Residential (big garden) | Library (Riverside), Town Square |
| Noah Williams | Coastal, a fisherman's hut | Fishing dock, beach |
| Emi Sato | Residential | Flower shop (Town Square), park |
| Gabriel Santos | Market Street, above the music shop | Music shop (Market Street), the Tidehouse venue (Coastal) |
| Henrik Dahl | Market Street, behind the workshop | Dahl Woodworks (Market Street) |

**Every Corner Stop visit is a short trip:** Central Town is next to every district except the Highlands. The seafood restaurant has no owner yet; that is a new NPC for Milestone 11.

---

## 6. Proposed scene structure

```
data/maps/
  maps.json                 every map: scene, district, kind, display name, layout, props
  world.json                NEW: districts, locations, connections, locks, map markers
  <map>_layout.txt          ground layout (as now; tools/build_maps.gd builds the tilemaps)
  <map>_props.json          buildings and props (as now)
scenes/maps/
  central_town.tscn                              Central Town
  residential.tscn, market_street.tscn, riverside_park.tscn,
  coastal.tscn, highlands.tscn, south_entrance.tscn        one scene per district
  corner_stop.tscn, cottage.tscn, dahl_woodworks.tscn, ...  interiors, one scene each
```

`world.json` is the single source for the location and transition system:

- **Districts:** id, name, identity colour, the maps that belong to it.
- **Locations:** a unique id (for example `bookstore`, `riverside_gazebo`, `clinic_garden`), its map, a marker node inside that map, a kind (shop, home, public, hidden) and a world-map marker position. NPC schedules (Milestone 5) refer to these ids, never to scene paths. A validation test checks that every location has a real marker in its scene.
- **Connections:** from a map and exit, to a map and spawn point. Some carry a `lock` naming a GameState flag ("cliff_path_cleared"), the message shown while locked, and the closed-road sign used until the target district exists.
- **NPC navigation:** each map builds a walk grid from its layout and collisions. Between maps, a route comes from a breadth-first search over the connections (for example, residential → town square → market street). So NPCs walk the same roads the player does and never teleport.

**Code changes:**
- `MapExit` and `MapDoor` gain an optional `lock_id`, read from `world.json`.
- `MapRegistry` gains district, location and route lookups.
- The town-map UI later reads the same file.
- No district needs new transition code.

**Seasons** change tiles, trees, decorations and outfits through each district's season variants, never the layout. Roads, doors and markers stay where they are all year.

---

## 7. Development plan

Each stage is built, tested in game (walk every connection, check collisions, save and load in every district) and reported before the next one. Stage A comes first, because Henrik's workshop and the residential streets are what you asked for now.

| Stage | Builds | Notes |
|---|---|---|
| **A: initial playable town** | `world.json` with locations, connections, locks and closed-road signs; Central Town edges reworked for the new connections; **Residential Neighborhood** (homes as exteriors, the clinic exterior, the community garden); **Market Street, first part**: **Dahl Woodworks exterior and interior** with Henrik moved in, and the other shop fronts standing but closed ("Opening soon") | The user's "initial playable town" plus the part of Market Street Henrik needs |
| **B: Expansion 1** | The rest of Market Street's fronts; **Riverside Park** (library, school, animal rescue, art studio exteriors; pond, bridges, gazebo, playground) | Needed before NPC schedules in Milestone 5 |
| **C: Expansion 2** | **Coastal District** and **Southern Entrance**; the plaza-steps road opens | The station becomes the town's entrance |
| **D: Expansion 3** | **Northern Highlands**, shrine, waterfall, cave, cabin, hidden areas, and their locked shortcuts | Ties into the main quests (Milestone 10) |
| **E: Final** | Interiors as their milestones need them (homes in Milestone 7, the clinic, library, Tidehouse, arcade and others), more homes and special places | Milestone 11 |

**Fitting this into Milestone 4:**
- Stage A is a detour from Milestone 4 (customers and checkout).
- I suggest finishing Stage A now, then going back to customers.
- Stages B and C fit naturally before or during Milestone 5, when NPCs start walking their schedules.

**Decided here (needs your OK):**
- The school goes in Riverside Park, next to the library.
- The arcade goes on Market Street.

This settles the open question in CLAUDE.md about where the school and arcade go.
