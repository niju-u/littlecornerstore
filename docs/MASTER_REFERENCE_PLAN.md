# Master reference: analysis and plan

The user's brief of 2026-12-07 ("Master Visual and World Design Reference") makes `references/hanamori_master_reference.png` and `references/hanamori_style_sheet.png` the master reference for Hanamori's look and layout. This file covers the analysis, the comparison with the current project and the plan. The visual standard itself is in ART_GUIDE.md.

## 1. What the reference shows

**Look**
- Warm, saturated colour throughout:
  - yellow-green grass;
  - pink-beige flagstones;
  - red-brown wood;
  - slate, terracotta, green and blue roofs;
  - cream-gold lit windows.
- Every building has its own silhouette: roof shape, materials, awnings, signs, flower boxes and lamps.
- Dense planting. Trees grow in tight canopies, hedges and flowerbeds edge every path, and cherry trees add pink accents.
- Dark outlines, light from the upper left, soft cast shadows and warm glow from windows and lamps.
- Small chibi townsfolk walking about, which makes the town feel lived in.

**Layout (master map)**

| Area | Place in the picture | What is there |
|---|---|---|
| Northern Highlands | upper left | torii gate and shrine, waterfall, river, cliffs, forest, stone steps |
| Riverside Park | upper middle-left | pond, wooden bridge, gazebo, library |
| Residential | upper middle and right | individual houses with gardens and fences |
| Coastal District | upper right | lighthouse, beach, umbrellas, dock, boats |
| Market Street | middle left | music shop, AUTO mechanic, restaurants and shops |
| Central Town | middle | large paved square, fountain, clock-tower hall on its north side, Corner Stop on its east side |
| Clinic and Animal Rescue | middle right | clinic with a red cross; rescue center with a paw sign, kennels and a fenced yard |
| Quiet Homes | lower left | houses, a vegetable garden, fences |
| Southern Entrance | bottom middle | train station with a clock gable, platform, train and a railway across the whole south edge |

A main road curves from the west, past Market Street and south of the square, then east past the clinic.

## 2. Comparison with the current project

| Part | Now | Gap |
|---|---|---|
| Ground, walls and props in the maps | earlier flat, near-monochrome tiles | redraw everything in the benchmark style |
| Buildings (Corner Stop, cottage, square shops, houses, Market Street shops, woodworks) | flat placeholders | redraw, each with its own design |
| Interiors (Corner Stop, cottage, woodworks) | flat placeholders | redraw in the benchmark interior style. Shelves must still show their real stock (section 4A). |
| Characters | chibi 32×48 sheets in the reference's style | same style. Their size against buildings is an open question. |
| UI | charcoal and dusty pink (the user's choice, 2026-12-07) | the reference uses cream labels with brown frames. The user decides. |
| Layout | matches the first picture: Market Street west, Corner Stop east, homes north, park and highlands north-west, coast east, station south, clinic and rescue in an "East End" south-east | the master map changes a few things, listed below |

**Layout changes the master map asks for**
1. A **clock-tower civic hall** stands on the north side of Town Square.
2. The **clinic and animal rescue** sit middle-right, east of Corner Stop, instead of south-east. The coast is reached north of them.
3. A new **Quiet Homes** area (southern residential) lies lower left, south of Market Street and west of the station.
4. The **station and railway** run along the whole south edge. The main road curves south of the square.
5. Corner Stop faces the square from its east side. Today it is on Corner Street, the map just east of the square. That keeps the same relationship, so the map split stays. The player's cottage stays beside it (the user's decision of 2026-12-04).

These go into `data/maps/world.json` and WORLD_MAP.md when the user approves them. The town map (M) follows automatically.

## 3. The benchmark (step 10's visual sample)

`tools/art_test/benchmark.tscn` contains:
- Corner Stop inside and out;
- a two-storey bakery;
- the fountain corner of the square, with lamps, benches, planters and bushes;
- a road with curbs and a crosswalk, a pavement, a fence, and green and cherry trees;
- four townsfolk walking;
- the real Player scene.

It works as a playable area:
- solid footprints on every object;
- Corner Stop's door leads inside and back out;
- the camera fits each area;
- D toggles dusk lighting.

Captures are in `docs/concept/benchmark_*_2x.png`. The art comes from `tools/art/benchmark.py`, built on the ramps and helpers in `tools/art/art_test.py`.

## 4. Plan after approval

The steps run in this order, each reviewed with the user:

1. **Tileset:**
   - grass, flowers, flowerbeds, flagstones, dirt, asphalt, curbs, crosswalks and water edges;
   - interior floors and walls.

   `tools/build_maps.gd` learns the new tiles, so map layouts keep working.
2. **Central Town** (built 2026-12-07 as one map, `central_town`; the café, bookstore, bakery and flower shop moved to Market Street; their new exteriors and the interiors are still to come):
   - Town Square: the fountain, the clock-tower hall, and the café, bookstore, bakery and flower shop, each distinct.
   - Corner Street: the new Corner Stop front, the cottage and the hokora.
   - The Corner Stop and cottage interiors. The new shelf, fridge and rack art keeps the full, partly stocked, low and empty states, plus the category signs.
3. **Market Street, the Residential district and Dahl Woodworks**, redrawn. (Market Street's ten shops done 2026-12-07 with `tools/art/market.py`; Residential and the workshop interior are next.)
4. **Layout update** for the master map (section 2), then Stages B–D in the new style:
   - Riverside Park and the clinic and rescue;
   - the coast, the station and the Quiet Homes;
   - the Highlands.
5. **Seasonal variants** (blossom, summer green, autumn foliage, snow on roofs and trees), keeping every layout the same.
6. **UI restyle**, if the user wants the reference's cream and brown look.

After that, work returns to Milestone 4: customers, the queue and the hands-on checkout.
