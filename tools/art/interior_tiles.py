"""Interior and plaza ground tiles (Milestone 2): wall caps, wall faces, floors.

Walls follow the 3/4 view: a dark wall *cap* is the top of a wall seen from
above, and the north wall of a room shows its *face* two tiles tall (upper and
lower, the lower one has the baseboard). Side and south walls show only caps.
"""
import random

from pixel import Canvas, hash2

T = 16
N, E, S, W = 1, 2, 4, 8


# ---------------------------------------------------------------- walls
def wall_cap(c, ox, oy, mask):
    """Top of a wall. `mask` has a bit for each side facing a room (draw a rim)."""
    c.rect(ox, oy, T, T, "wallcap")
    rng = random.Random(900 + mask)
    c.speckle(ox, oy, T, T, "outline", 0.05, rng)
    if mask & N:
        c.hline(ox, oy, T, "wallcap_hi")
        c.hline(ox, oy + 1, T, "wallcap_rim")
    if mask & W:
        c.vline(ox, oy, T, "wallcap_hi")
        c.vline(ox + 1, oy, T, "wallcap_rim")
    if mask & E:
        c.vline(ox + T - 1, oy, T, "outline")
        c.vline(ox + T - 2, oy, T, "wallcap_rim")
    if mask & S:
        c.hline(ox, oy + T - 1, T, "outline")
        c.hline(ox, oy + T - 2, T, "wallcap_rim")


def wall_face(c, ox, oy, style, lower):
    rng = random.Random(950 + len(style) + (1 if lower else 0))
    if style == "plaster":
        c.rect(ox, oy, T, T, "plaster_in")
        c.speckle(ox, oy, T, T, "plaster_in_sh", 0.06, rng)
        c.speckle(ox, oy, T, T, "plaster_in_lt", 0.04, rng)
        if not lower:  # a timber rail near the ceiling
            c.hline(ox, oy + 2, T, "wood_dk")
            c.hline(ox, oy + 3, T, "wood")
            c.hline(ox, oy + 4, T, "plaster_in_sh")
        else:
            c.rect(ox, oy + 11, T, 4, "wood_dk")
            c.hline(ox, oy + 11, T, "wood_lt")
            c.hline(ox, oy + 15, T, "outline")
    elif style == "store":
        # White wall tiles with Corner Stop's green band.
        c.rect(ox, oy, T, T, "tile_wht")
        for k in (0, 8):
            c.hline(ox, oy + k, T, "grout")
            c.vline(ox + (k + (4 if lower else 0)) % T, oy, T, "grout")
        c.speckle(ox, oy, T, T, "tile_wht_sh", 0.05, rng)
        c.speckle(ox, oy, T, T, "grime", 0.03, rng)
        if not lower:
            c.rect(ox, oy + 9, T, 4, "cs_green")
            c.hline(ox, oy + 9, T, "cs_green_lt")
            c.hline(ox, oy + 13, T, "cs_orange")
        else:
            c.rect(ox, oy + 12, T, 3, "cs_green_dk")
            c.hline(ox, oy + 12, T, "cs_green")
            c.hline(ox, oy + 15, T, "outline")
    elif style == "plank":
        # Vertical pine boards for Henrik's workshop, with a tool rail up high.
        c.rect(ox, oy, T, T, "wood")
        for k in range(0, T, 4):
            c.vline(ox + k, oy, T, "wood_dk")
            c.vline(ox + k + 1, oy, T, "wood_lt")
        c.speckle(ox, oy, T, T, "wood_dk", 0.05, rng)
        if not lower:
            c.rect(ox, oy + 4, T, 3, "wood_dkr")
            c.hline(ox, oy + 4, T, "wood_lt")
        else:
            c.rect(ox, oy + 12, T, 3, "wood_dkr")
            c.hline(ox, oy + 15, T, "outline")
    else:  # block: painted concrete blocks for the storage room
        c.rect(ox, oy, T, T, "conc")
        c.speckle(ox, oy, T, T, "conc_dk", 0.08, rng)
        for k in (0, 8):
            c.hline(ox, oy + k, T, "conc_dk")
            shift = 8 if (k == 8) != lower else 0
            c.vline(ox + shift, oy + k, 8, "conc_dk")
            c.hline(ox, oy + k + 1, T, "conc_lt")
        if lower:
            c.rect(ox, oy + 13, T, 2, "stone_dkr")
            c.hline(ox, oy + 15, T, "outline")


# ---------------------------------------------------------------- floors
def wood(c, ox, oy, variant):
    """Long floorboards running left to right, 4 px each."""
    rng = random.Random(970 + variant)
    c.rect(ox, oy, T, T, "floor_wood")
    for i, by in enumerate(range(0, T, 4)):
        c.hline(ox, oy + by, T, "floor_gap")
        c.hline(ox, oy + by + 1, T, "floor_wood_lt")
        end = (hash2(i, variant, 3) % 12) + 2
        c.vline(ox + end, oy + by, 4, "floor_gap")
        if (i + variant) % 2:
            c.hline(ox + 2, oy + by + 2, 5, "floor_wood_dk")
    c.speckle(ox, oy, T, T, "floor_wood_dk", 0.05, rng)
    if variant == 1:  # a knot
        c.set(ox + 9, oy + 6, "floor_gap")
        c.set(ox + 10, oy + 6, "floor_wood_dk")


def store_floor(c, ox, oy, variant):
    """Konbini vinyl tiles in a soft checker; variant b is the darker square."""
    rng = random.Random(980 + variant)
    base, edge = ("vinyl", "vinyl_lt") if variant == 0 else ("vinyl_dk", "vinyl")
    c.rect(ox, oy, T, T, base)
    c.hline(ox, oy, T, edge)
    c.vline(ox, oy, T, edge)
    c.hline(ox, oy + T - 1, T, "vinyl_dk" if variant == 0 else "stone_dk")
    c.vline(ox + T - 1, oy, T, "vinyl_dk" if variant == 0 else "stone_dk")
    c.speckle(ox + 1, oy + 1, T - 2, T - 2, "grime", 0.05, rng)
    # A shine streak from the ceiling lights.
    if variant == 0:
        c.set(ox + 4, oy + 4, "white")
        c.set(ox + 5, oy + 4, "vinyl_lt")


def tatami(c, ox, oy, right):
    """Half of a 32x16 tatami mat with dark cloth edging on the long sides."""
    rng = random.Random(990 + (1 if right else 0))
    c.rect(ox, oy, T, T, "tatami")
    for y in range(oy + 2, oy + T - 2, 2):  # woven rush lines
        c.hline(ox, y, T, "tatami_lt")
    c.speckle(ox, oy, T, T, "tatami_dk", 0.08, rng)
    c.rect(ox, oy, T, 2, "tatami_edge")
    c.rect(ox, oy + T - 2, T, 2, "tatami_edge")
    if right:
        c.vline(ox + T - 1, oy, T, "tatami_dk")
    else:
        c.vline(ox, oy, T, "tatami_dk")


def genkan(c, ox, oy):
    """Polished stone at the entrance, a step lower than the floor."""
    c.rect(ox, oy, T, T, "stone_dk")
    for k in (0, 8):
        c.hline(ox, oy + k, T, "stone_dkr")
        c.vline(ox + k, oy, T, "stone_dkr")
    c.set(ox + 3, oy + 3, "stone")
    c.set(ox + 11, oy + 11, "stone")
    c.speckle(ox, oy, T, T, "stone", 0.04, random.Random(995))


def plaza(c, ox, oy, variant):
    """Town square cobbles: rounded stones in two tones."""
    rng = random.Random(1000 + variant)
    c.rect(ox, oy, T, T, "stone_dkr")
    stones = [(0, 0, 7, 5), (8, 0, 8, 5), (0, 6, 5, 5), (6, 6, 6, 5), (13, 6, 3, 5), (0, 12, 8, 4), (9, 12, 7, 4)]
    for i, (sx, sy, w, h) in enumerate(stones):
        tone = "stone" if (hash2(i, variant, 5) % 3) else "stone_dk"
        if variant == 1 and i == 3:
            tone = "stone_lt"
        c.round_rect(ox + sx, oy + sy, w, h, 1, tone)
        c.hline(ox + sx + 1, oy + sy, w - 2, "stone_lt" if tone != "stone_lt" else "white")
    c.speckle(ox, oy, T, T, "moss", 0.02, rng, only_on="stone_dkr")


# ---------------------------------------------------------------- decals
def decal_dust(t):
    rng = random.Random(1010)
    for _ in range(7):
        x, y = rng.randint(3, 12), rng.randint(3, 12)
        t.set(x, y, "dust")
        t.set(x + 1, y, (168, 164, 172, 120))
    t.set(8, 8, "grime")
    t.set(9, 9, "grime")


def decal_scuff(t):
    for i in range(6):
        t.set(4 + i, 9 - i // 2, (60, 54, 62, 110))
    t.set(11, 7, (60, 54, 62, 70))


def decal_wall_shadow(t):
    for x in range(T):
        t.set(x, 0, (20, 16, 24, 110))
        t.set(x, 1, (20, 16, 24, 70))
        t.set(x, 2, (20, 16, 24, 35))


DECALS = {
    "decal_dust": decal_dust,
    "decal_scuff": decal_scuff,
    "decal_wall_shadow": decal_wall_shadow,
}


def register(put, decal):
    """Adds every interior tile to the atlas via tiles.build's `put` helper."""
    full = [0, 0, T, T]
    for m in range(16):
        put("wallcap_%d" % m, m % 8, 10 + m // 8, lambda cc, x, y, m=m: wall_cap(cc, x, y, m), full)
    col = 0
    for style in ("plaster", "store", "block"):
        for part in ("upper", "lower"):
            put("wall_%s_%s" % (style, part), col, 12,
                lambda cc, x, y, s=style, p=part: wall_face(cc, x, y, s, p == "lower"), full)
            col += 1
    put("wood_a", 6, 12, lambda cc, x, y: wood(cc, x, y, 0))
    put("wood_b", 7, 12, lambda cc, x, y: wood(cc, x, y, 1))
    put("storefloor_a", 0, 13, lambda cc, x, y: store_floor(cc, x, y, 0))
    put("storefloor_b", 1, 13, lambda cc, x, y: store_floor(cc, x, y, 1))
    put("tatami_l", 2, 13, lambda cc, x, y: tatami(cc, x, y, False))
    put("tatami_r", 3, 13, lambda cc, x, y: tatami(cc, x, y, True))
    put("genkan", 4, 13, genkan)
    put("plaza_a", 5, 13, lambda cc, x, y: plaza(cc, x, y, 0))
    put("plaza_b", 6, 13, lambda cc, x, y: plaza(cc, x, y, 1))
    for i, part in enumerate(("upper", "lower")):
        put("wall_plank_%s" % part, i, 14, lambda cc, x, y, p=part: wall_face(cc, x, y, "plank", p == "lower"), full)
    for i, (name, painter) in enumerate(DECALS.items()):
        put(name, 4 + i, 7, decal(painter))
