"""Generates the 16x16 town ground/obstacle tileset and its JSON tile index."""
import random

from pixel import Canvas, hash2

T = 16
N, E, S, W = 1, 2, 4, 8  # edge mask bits: set when the neighbor on that side is a different terrain


# ---------------------------------------------------------------- grass
def grass(c, ox, oy, variant):
    """Grass with short two-tone blades. Variants add small details."""
    rng = random.Random(100 + variant)
    c.rect(ox, oy, T, T, "grass")
    c.speckle(ox, oy, T, T, "grass_dk", 0.10, rng)
    # short blades: light tip over a dark root
    for _ in range(14 if variant != 1 else 22):
        bx, by = ox + rng.randint(0, 15), oy + rng.randint(1, 15)
        c.set(bx, by, "grass_dkr")
        c.set(bx, by - 1, "grass_lt")
    tufts = {0: 1, 1: 2, 2: 1, 3: 1, 4: 0, 5: 1}[variant]
    for _ in range(tufts):
        tuft(c, ox + rng.randint(2, 13), oy + rng.randint(3, 13))
    if variant == 2:  # tiny pale wildflowers with one pink
        for col in ("flower_wht", "flower_pink", "flower_wht"):
            fx, fy = ox + rng.randint(2, 13), oy + rng.randint(2, 13)
            c.set(fx, fy, col)
            c.set(fx, fy + 1, "grass_dkr")
    if variant == 3:  # clover patch
        for _ in range(5):
            fx, fy = ox + rng.randint(3, 12), oy + rng.randint(3, 12)
            c.set(fx, fy, "grass_dk")
            c.set(fx + 1, fy, "grass_dk")
            c.set(fx, fy - 1, "grass_hi")
    if variant == 4:  # a couple of half-buried stones
        for _ in range(2):
            fx, fy = ox + rng.randint(3, 11), oy + rng.randint(4, 12)
            c.hline(fx, fy, 3, "stone_dk")
            c.hline(fx, fy - 1, 2, "stone")
            c.hline(fx, fy + 1, 3, "grass_dkr")
    if variant == 5:  # darker damp patch
        c.speckle(ox + 2, oy + 2, 12, 12, "grass_dkr", 0.25, rng)


def tuft(c, x, y):
    c.set(x, y - 2, "grass_hi")
    c.set(x - 1, y - 1, "grass_lt")
    c.set(x + 1, y - 1, "grass_lt")
    c.set(x, y - 1, "grass_lt")
    c.set(x - 1, y, "grass_dk")
    c.set(x, y, "grass_dkr")
    c.set(x + 1, y, "grass_dk")


def grass_fringe(c, ox, oy, side, seed):
    """Grass edge overhanging into a path/plaza tile from the given side."""
    for i in range(T):
        depth = 1 + hash2(i, side, seed) % 3
        for d in range(depth):
            col = "grass" if d < depth - 1 else "grass_dk"
            if side == N:
                c.set(ox + i, oy + d, col)
            elif side == S:
                c.set(ox + i, oy + T - 1 - d, "grass_lt" if d == depth - 1 else "grass")
            elif side == W:
                c.set(ox + d, oy + i, col)
            elif side == E:
                c.set(ox + T - 1 - d, oy + i, col)
        # soft shadow cast onto the dirt below/next to the grass lip
        if side == N:
            c.set(ox + i, oy + depth, "dirt_dk")
        elif side == W:
            c.set(ox + depth, oy + i, "dirt_dk")


# ---------------------------------------------------------------- dirt path
def dirt(c, ox, oy, mask):
    rng = random.Random(200 + mask)
    c.rect(ox, oy, T, T, "dirt")
    c.speckle(ox, oy, T, T, "dirt_dk", 0.07, rng)
    c.speckle(ox, oy, T, T, "dirt_lt", 0.06, rng)
    for _ in range(2):
        px, py = ox + rng.randint(3, 12), oy + rng.randint(3, 12)
        c.set(px, py, "dirt_dkr")
        c.set(px + 1, py, "dirt_dk")
        c.set(px, py - 1, "dirt_lt")
    for side in (N, E, S, W):
        if mask & side:
            grass_fringe(c, ox, oy, side, mask)


# ---------------------------------------------------------------- sidewalk
def sidewalk(c, ox, oy, mask):
    rng = random.Random(300 + mask)
    c.rect(ox, oy, T, T, "stone")
    c.speckle(ox, oy, T, T, "stone_dk", 0.04, rng)
    c.speckle(ox, oy, T, T, "stone_lt", 0.04, rng)
    for sx in (0, 8):  # each 8x8 slab gets its own slight tone
        for sy in (0, 8):
            if hash2(sx + mask, sy, 9) % 3 == 0:
                c.speckle(ox + sx, oy + sy, 8, 8, "stone_dk", 0.12, rng)
    for k in (0, 8):  # 8x8 slabs
        c.hline(ox, oy + k, T, "stone_dk")
        c.vline(ox + k, oy, T, "stone_dk")
        c.hline(ox + 1, oy + k + 1, T - 1, "stone_lt")
        c.vline(ox + k + 1, oy + 1, T - 1, "stone_lt")
    if mask & N:
        c.hline(ox, oy, T, "stone_dkr")
        c.hline(ox, oy + 1, T, "stone_lt")
    if mask & W:
        c.vline(ox, oy, T, "stone_dkr")
        c.vline(ox + 1, oy, T, "stone_lt")
    if mask & E:
        c.vline(ox + T - 1, oy, T, "stone_dkr")
    if mask & S:  # visible curb face in 3/4 view
        c.hline(ox, oy + 12, T, "stone_lt")
        c.hline(ox, oy + 13, T, "curb_face")
        c.hline(ox, oy + 14, T, "curb_face")
        c.hline(ox, oy + 15, T, "curb_sh")


# ---------------------------------------------------------------- road & concrete
def asphalt(c, ox, oy, seed):
    rng = random.Random(400 + seed)
    c.rect(ox, oy, T, T, "asph")
    c.speckle(ox, oy, T, T, "asph_dk", 0.14, rng)
    c.speckle(ox, oy, T, T, "asph_lt", 0.08, rng)
    c.speckle(ox, oy, T, T, "stone_dkr", 0.015, rng)  # light aggregate


def road(c, ox, oy, kind):
    asphalt(c, ox, oy, 0)
    if kind in ("dash",):
        c.rect(ox + 2, oy + 7, 12, 2, "paint")
        c.set(ox + 5, oy + 7, "paint_worn")
        c.set(ox + 11, oy + 8, "paint_worn")
    if kind in ("cross", "cross_shadow"):
        rng = random.Random(7)
        for by in (2, 10):
            c.rect(ox + 1, oy + by, 14, 4, "paint")
        c.speckle(ox + 1, oy + 2, 14, 12, "paint_worn", 0.06, rng, only_on="paint")
    if kind in ("shadow", "cross_shadow"):
        c.hline(ox, oy, T, "asph_sh")
        c.hline(ox, oy + 1, T, "asph_sh")
        for x in range(T):
            if hash2(x, 3) % 2:
                c.set(ox + x, oy + 2, "asph_sh")


def concrete(c, ox, oy, kind):
    rng = random.Random(500 + len(kind))
    c.rect(ox, oy, T, T, "conc")
    c.speckle(ox, oy, T, T, "conc_dk", 0.05, rng)
    c.speckle(ox, oy, T, T, "conc_lt", 0.05, rng)
    c.hline(ox, oy + T - 1, T, "conc_dk")
    c.vline(ox + T - 1, oy, T, "conc_dk")
    if kind == "line":
        c.rect(ox + 7, oy, 2, T, "paint")
        c.speckle(ox + 7, oy, 2, T, "paint_worn", 0.15, rng, only_on="paint")
    if kind == "crack":
        x, y = ox + 3, oy + 4
        for step in range(9):
            c.set(x, y, "conc_dk")
            c.set(x + 1, y, "stone_dkr" if step % 3 == 0 else "conc_dk")
            x += 1
            y += 1 if step % 2 == 0 else 0
        c.set(ox + 9, oy + 10, "grass_dk")  # a stubborn weed
        c.set(ox + 9, oy + 9, "grass_lt")


def entrance_mat(c, ox, oy, right):
    c.rect(ox, oy, T, T, "conc")
    c.hline(ox, oy + T - 1, T, "conc_dk")
    x0 = ox if right else ox + 2
    w = T - 2
    c.rect(x0, oy + 2, w, 12, "asph_dk")
    for y in range(oy + 4, oy + 12, 2):
        c.hline(x0 + 1, y, w - 2, "asph_lt")
    c.hline(x0, oy + 2, w, "cs_green")
    c.hline(x0, oy + 13, w, "cs_orange")
    if not right:
        c.vline(x0, oy + 2, 12, "cs_green_dk")
    else:
        c.vline(x0 + w - 1, oy + 2, 12, "cs_green_dk")


# ---------------------------------------------------------------- decorative ground
def flowerbed(c, ox, oy, variant):
    c.rect(ox, oy, T, T, "brick")
    for y in (0, 15):
        c.hline(ox, oy + y, T, "brick_dk")
    for x in (0, 15):
        c.vline(ox + x, oy, T, "brick_dk")
    c.hline(ox + 1, oy + 1, 14, "brick_lt")
    c.rect(ox + 2, oy + 2, 12, 12, "soil")
    c.hline(ox + 2, oy + 2, 12, "soil_dk")
    colors = [("flower_pink", "flower_yel", "flower_wht"), ("flower_pur", "flower_red", "flower_yel")][variant]
    spots = [(4, 5), (10, 4), (7, 8), (4, 11), (11, 10)]
    for i, (fx, fy) in enumerate(spots):
        x, y = ox + fx, oy + fy
        c.set(x - 1, y + 1, "leaf")
        c.set(x + 1, y + 1, "leaf_dk")
        petal = colors[i % 3]
        for dx, dy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
            c.set(x + dx, y + dy, petal)
        c.set(x, y, "flower_ctr")


def stepping_stone(c, ox, oy):
    grass(c, ox, oy, 0)
    c.ellipse(ox + 2, oy + 4, ox + 13, oy + 12, "grass_dkr")
    c.ellipse(ox + 2, oy + 3, ox + 13, oy + 11, "stone")
    c.hline(ox + 5, oy + 4, 5, "stone_lt")
    c.set(ox + 4, oy + 5, "stone_lt")
    c.hline(ox + 5, oy + 10, 6, "stone_dk")
    c.set(ox + 9, oy + 7, "stone_dk")


# ---------------------------------------------------------------- obstacles (transparent)
def fence(c, ox, oy, kind):
    t = Canvas(T, T)
    if kind == "v":
        t.rect(6, 0, 4, T, "wood")
        t.vline(6, 0, T, "wood_lt")
        t.vline(9, 0, T, "wood_dk")
        for py in (1, 9):
            t.rect(5, py, 6, 5, "wood_lt")
            t.hline(5, py + 4, 6, "wood_dk")
            t.set(7, py + 1, "wood")
    else:
        x0 = 2 if kind == "l" else 0
        x1 = 13 if kind == "r" else T
        for ry in (6, 10):
            t.hline(x0, ry, x1 - x0, "wood_lt")
            t.hline(x0, ry + 1, x1 - x0, "wood_dk")
        posts = [2, 10] if kind != "r" else [2, 10]
        if kind == "r":
            posts = [2, 10]
        for px in posts:
            t.rect(px, 3, 3, 11, "wood")
            t.vline(px, 3, 11, "wood_lt")
            t.vline(px + 2, 3, 11, "wood_dk")
            t.set(px + 1, 2, "wood_lt")
            t.hline(px, 13, 3, "wood_dkr")
    t.outline("outline")
    c.paste(t, ox, oy)


def hedge(c, ox, oy, kind):
    t = Canvas(T, T)
    left_round = kind in ("l", "single")
    right_round = kind in ("r", "single")
    for x in range(T):
        top = 3 + (hash2(x // 3, 11) % 2)
        if left_round and x < 3:
            top += 3 - x
        if right_round and x > 12:
            top += x - 12
        if (left_round and x == 0) or (right_round and x == T - 1):
            continue
        for y in range(top, T):
            col = "leaf"
            if y >= 12:
                col = "leaf_dk"
            if y == T - 1:
                col = "leaf_dkr"
            if y <= top + 1:
                col = "leaf_lt"
            t.set(x, y, col)
    rng = random.Random(77)
    t.speckle(0, 4, T, 8, "leaf_hi", 0.07, rng, only_on="leaf")
    t.speckle(0, 4, T, 10, "leaf_dk", 0.10, rng, only_on="leaf")
    t.outline("outline")
    c.paste(t, ox, oy)


# ---------------------------------------------------------------- decals (transparent overlays)
# Painted on a separate "Decals" layer above the ground, so one decal works on
# any terrain. They never collide.
def _decal(painter):
    def paint(c, ox, oy):
        t = Canvas(T, T)
        painter(t)
        c.paste(t, ox, oy)
    return paint


def _crack(t, seed):
    x, y = 2 + seed * 3, 3 + seed
    for step in range(11):
        t.set(x, y, "ink")
        if step % 3 == 1:
            t.set(x, y + 1, "ink")
        if step == 5:  # a small branch
            t.set(x + 1, y - 1, "ink")
            t.set(x + 2, y - 2, "ink")
        x += 1
        y += 1 if hash2(step, seed, 3) % 3 else 0


def _puddle(t, big):
    if big:
        t.ellipse(1, 5, 14, 13, "puddle")
        t.hline(4, 7, 5, "puddle_lt")
        t.hline(3, 8, 3, "puddle_lt")
        t.hline(9, 10, 3, "puddle_lt")
        t.set(5, 7, "puddle_hi")
        t.hline(3, 13, 9, "asph_sh")
    else:
        t.ellipse(4, 7, 11, 11, "puddle")
        t.hline(6, 8, 3, "puddle_lt")
        t.set(6, 8, "puddle_hi")


def _petals(t, seed):
    rng = random.Random(600 + seed)
    for _ in range(6 + seed * 2):
        x, y = rng.randint(1, 13), rng.randint(1, 13)
        t.set(x, y, "blossom")
        t.set(x + 1, y, "blossom_lt" if rng.random() < 0.5 else "blossom_dk")


def _leaves(t):
    for x, y, col in ((3, 4, "trunk_lt"), (10, 3, "leaf_dk"), (6, 10, "trunk"), (12, 11, "leaf_dkr")):
        t.hline(x, y, 3, col)
        t.set(x + 1, y - 1, col)
        t.set(x + 1, y + 1, "trunk_dk")


def _pebbles(t):
    for x, y in ((3, 5), (9, 4), (6, 10), (12, 12)):
        t.set(x, y, "stone_lt")
        t.set(x + 1, y, "stone_dk")
        t.set(x, y + 1, "stone_dkr")


def _weeds(t):
    for x, y in ((4, 12), (11, 6)):
        t.set(x, y, "grass_dkr")
        t.set(x - 1, y - 1, "grass")
        t.set(x + 1, y - 1, "grass_lt")
        t.set(x, y - 2, "grass_hi")


def _moss(t):
    rng = random.Random(661)
    for _ in range(18):
        x, y = rng.randint(1, 14), rng.randint(9, 15)
        t.set(x, y, "moss" if rng.random() < 0.6 else "moss_dk")


def _mushrooms(t):
    for x, y, h in ((4, 11, 2), (8, 9, 3), (11, 12, 2)):
        t.vline(x, y - h + 1, h, "mushroom_sh")
        t.hline(x - 1, y - h, 3, "mushroom_cap")
        t.set(x, y - h - 1, "mushroom_cap")
        t.set(x - 1, y - h, "mushroom")
        t.set(x + 1, y + 1, "grass_dkr")


def _tall_grass(t):
    for x, h in ((4, 6), (6, 9), (8, 7), (10, 10), (12, 6)):
        t.vline(x, 14 - h, h, "grass_lt")
        t.vline(x + 1, 15 - h, h - 1, "grass_dk")
        t.set(x, 14 - h, "grass_hi")
    t.hline(3, 14, 11, "grass_dkr")


def _manhole(t):
    t.ellipse(2, 3, 13, 12, "metal_dk")
    t.ellipse(3, 4, 12, 11, "asph_lt")
    for y in (5, 7, 9):
        t.hline(5, y, 6, "metal_dk")
    t.hline(4, 12, 8, "asph_sh")


def _drain(t):
    t.rect(3, 0, 10, 4, "asph_sh")
    for x in range(4, 13, 2):
        t.vline(x, 0, 4, "metal_dk")
    t.hline(3, 4, 10, "asph_lt")


def _oil(t):
    t.ellipse(3, 6, 12, 11, "asph_dk")
    t.ellipse(5, 7, 9, 9, "asph")
    t.set(6, 7, "puddle_lt")


def _litter(t):
    t.rect(6, 7, 4, 3, "paper")
    t.hline(6, 9, 4, "paper_sh")
    t.set(9, 7, "paper_sh")


DECALS = {
    "decal_crack_a": lambda t: _crack(t, 0),
    "decal_crack_b": lambda t: _crack(t, 1),
    "decal_puddle_small": lambda t: _puddle(t, False),
    "decal_puddle_big": lambda t: _puddle(t, True),
    "decal_petals_a": lambda t: _petals(t, 0),
    "decal_petals_b": lambda t: _petals(t, 1),
    "decal_leaves": _leaves,
    "decal_pebbles": _pebbles,
    "decal_weeds": _weeds,
    "decal_moss": _moss,
    "decal_mushrooms": _mushrooms,
    "decal_tall_grass": _tall_grass,
    "decal_manhole": _manhole,
    "decal_drain": _drain,
    "decal_oil": _oil,
    "decal_litter": _litter,
}


# ---------------------------------------------------------------- atlas
def build(png_path, json_path):
    import json

    cols, rows = 8, 16
    c = Canvas(cols * T, rows * T)
    index = {}

    def put(name, col, row, painter, collision=None):
        painter(c, col * T, row * T)
        entry = {"coords": [col, row]}
        if collision:
            entry["collision"] = collision  # [x, y, w, h] in tile pixels
        index[name] = entry

    for v in range(4):
        put("grass_%d" % v, v, 0, lambda cc, x, y, v=v: grass(cc, x, y, v))
    for v in (4, 5):
        put("grass_%d" % v, v - 2, 7, lambda cc, x, y, v=v: grass(cc, x, y, v))
    put("flowerbed_a", 4, 0, lambda cc, x, y: flowerbed(cc, x, y, 0))
    put("flowerbed_b", 5, 0, lambda cc, x, y: flowerbed(cc, x, y, 1))
    put("stepping_stone", 6, 0, stepping_stone)
    for m in range(16):
        put("path_%d" % m, m % 8, 1 + m // 8, lambda cc, x, y, m=m: dirt(cc, x, y, m))
    for m in range(16):
        put("sidewalk_%d" % m, m % 8, 3 + m // 8, lambda cc, x, y, m=m: sidewalk(cc, x, y, m))
    for i, kind in enumerate(["plain", "dash", "shadow", "cross", "cross_shadow"]):
        put("road_" + kind, i, 5, lambda cc, x, y, k=kind: road(cc, x, y, k))
    for i, kind in enumerate(["plain", "line", "crack"]):
        put("concrete_" + kind, 5 + i, 5, lambda cc, x, y, k=kind: concrete(cc, x, y, k))
    put("mat_l", 0, 6, lambda cc, x, y: entrance_mat(cc, x, y, False))
    put("mat_r", 1, 6, lambda cc, x, y: entrance_mat(cc, x, y, True))
    put("fence_l", 2, 6, lambda cc, x, y: fence(cc, x, y, "l"), [2, 8, 14, 6])
    put("fence_m", 3, 6, lambda cc, x, y: fence(cc, x, y, "m"), [0, 8, 16, 6])
    put("fence_r", 4, 6, lambda cc, x, y: fence(cc, x, y, "r"), [0, 8, 14, 6])
    put("fence_v", 5, 6, lambda cc, x, y: fence(cc, x, y, "v"), [5, 0, 6, 16])
    put("hedge_l", 6, 6, lambda cc, x, y: hedge(cc, x, y, "l"), [1, 6, 15, 10])
    put("hedge_m", 7, 6, lambda cc, x, y: hedge(cc, x, y, "m"), [0, 6, 16, 10])
    put("hedge_r", 0, 7, lambda cc, x, y: hedge(cc, x, y, "r"), [0, 6, 15, 10])
    put("hedge_single", 1, 7, lambda cc, x, y: hedge(cc, x, y, "single"), [1, 6, 14, 10])

    for i, (name, painter) in enumerate(DECALS.items()):
        put(name, i % 8, 8 + i // 8, _decal(painter))

    import interior_tiles
    interior_tiles.register(put, _decal)

    # raised terraces (Central Town's square): a two-tile stone wall and steps down it
    import benchmark as bm
    put("terrace_top", 0, 15, lambda cc, x, y: cc.paste(bm.retaining_wall(), x, y), [0, 4, 16, 12])
    put("terrace_low", 1, 15, lambda cc, x, y: cc.paste(bm.retaining_wall(True), x, y), [0, 0, 16, 14])
    put("steps_top", 2, 15, lambda cc, x, y: cc.paste(bm.steps(), x, y))
    put("steps_low", 3, 15, lambda cc, x, y: cc.paste(bm.steps(True), x, y))

    # the outdoor ground in the approved benchmark style (2026-12-07)
    import town_ground
    town_ground.restyle(c, index)

    c.save(png_path)
    with open(json_path, "w", newline="\n") as f:
        json.dump({"tile_size": T, "tiles": index}, f, indent=2, sort_keys=True)
    return c
