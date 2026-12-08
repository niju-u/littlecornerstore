"""The town's ground in the approved benchmark style (ART_GUIDE.md, "Detailed, dimensional
pixel art"; reference references/hanamori_master_reference.png).

tiles.build() draws the original atlas first, then calls restyle(), which redraws the
outdoor ground tiles here under the same names and atlas cells. Map layouts,
build_maps.gd and collisions don't change; every map gets the new look when it is rebuilt.

Redrawn: grass_0..5, flowerbed_a/b, stepping_stone, path_0..15 (flagstone paths with grass
lapping over the sides facing grass), sidewalk_0..15, the road tiles, plaza_a/b, fences
and hedges. Interiors and decals keep their art for now.
"""
import random

from pixel import Canvas, hash2
import benchmark as bm
from art_test import OUTLINE, LEAF, LEAF_OUTLINE, WOOD, mix, darken

T = 16


# ------------------------------------------------------------------------- ground
def grass(v):
    if v == 4:
        return bm.grass(1).flipped()
    if v == 5:
        return bm.grass(2).flipped()
    return bm.grass(v)


def grass_edges(c, mask, seed=0):
    """Grass laps over a stone tile on each side whose bit is set (N=1, E=2, S=4, W=8):
    a ragged edge, a dark lip toward the stone and a lit top, and a thin shadow on the
    stone below it."""
    lawn = bm.grass(0)
    cover = [[False] * T for _ in range(T)]
    for i in range(T):
        d = lambda side: 2 + hash2(i, side * 7 + seed, 31) % 3
        if mask & 1:
            for y in range(d(1)):
                cover[y][i] = True
        if mask & 4:
            for y in range(d(4)):
                cover[T - 1 - y][i] = True
        if mask & 8:
            for x in range(d(8)):
                cover[i][x] = True
        if mask & 2:
            for x in range(d(2)):
                cover[i][T - 1 - x] = True
    for y in range(T):
        for x in range(T):
            if cover[y][x]:
                c.set(x, y, lawn.get(x, y))
    for y in range(T):
        for x in range(T):
            if not cover[y][x]:
                continue
            below = y + 1 < T and not cover[y + 1][x]
            right = x + 1 < T and not cover[y][x + 1]
            if below or right:
                c.set(x, y, bm.at.GRASS[1])
            if (y > 0 and not cover[y - 1][x]) or (x > 0 and not cover[y][x - 1]):
                c.set(x, y, bm.at.GRASS[3])
            if below:
                c.set(x, y + 1, bm.FLAG_GROUT)
            if right:
                c.set(x + 1, y, bm.FLAG[1])


def path(mask):
    c = bm.paving(mask % 3)
    grass_edges(c, mask, mask)
    return c


def sidewalk(mask):
    """Flagstone pavement. Facing something else above (N): a dark grout edge. Facing the
    road below (S): a lit stone curb with its shaded face."""
    c = bm.paving((mask // 4) % 3)
    if mask & 1:
        c.hline(0, 0, T, bm.FLAG_GROUT)
    if mask & 4:
        c.rect(0, 12, T, 2, bm.PAVE[4])
        c.hline(0, 12, T, (248, 232, 204))
        c.rect(0, 14, T, 2, bm.PAVE[1])
        c.hline(0, 15, T, bm.PAVE[0])
        for x in (0, 8):
            c.vline(x, 12, 4, bm.PAVE[0])
    return c


def road(kind):
    if kind == "plain":
        return bm.road(0)
    if kind == "dash":
        return bm.road(1)
    if kind in ("cross", "cross_shadow"):
        c = bm.road(4)
    else:
        c = bm.road(0)
    if kind.endswith("shadow"):
        # the curb above throws a soft shadow onto the road
        for y in range(3):
            for x in range(T):
                p = c.get(x, y)
                c.set(x, y, darken(p[:3], 0.7 + y * 0.1))
    return c


def flowerbed(v):
    return bm.flowerbed(v)


def stepping_stone():
    c = bm.grass(0)
    for y in range(3, 13):
        for x in range(3, 13):
            nx, ny = (x - 7.5) / 5, (y - 8) / 4.6
            d = nx * nx + ny * ny
            if d > 1:
                continue
            k = 3 if nx + ny < -0.5 else 1 if nx + ny > 0.7 else 2
            c.set(x, y, bm.FLAG[k])
    for x in range(4, 12):
        c.set(x, 13, bm.at.GRASS[0])
    return c


# ------------------------------------------------------------------------- fences and hedges
def fence(kind):
    """Low picket fence like the benchmark's: posts, two rails and pickets, dark outline."""
    c = Canvas(T, T)
    if kind == "v":
        c.rect(6, 0, 4, T, WOOD[2])
        c.vline(6, 0, T, WOOD[3])
        c.vline(9, 0, T, WOOD[0])
        for y in range(2, T, 5):
            c.rect(5, y, 6, 3, WOOD[1])
            c.hline(5, y, 6, WOOD[3])
        c.outline(OUTLINE)
        return c
    x0 = 2 if kind == "l" else 0
    x1 = 14 if kind == "r" else T
    for x in range(x0, x1, 5):
        c.rect(x, 5, 3, 10, WOOD[2])
        c.vline(x, 5, 10, WOOD[3])
        c.vline(x + 2, 5, 10, WOOD[0])
        c.set(x + 1, 4, WOOD[3])
    for y in (7, 11):
        c.rect(x0, y, x1 - x0, 2, WOOD[1])
        c.hline(x0, y, x1 - x0, WOOD[3])
    c.outline(OUTLINE)
    return c


def hedge(kind):
    """A clipped hedge: lumpy leafy top lit from the upper left, darker face, a few flowers."""
    c = Canvas(T, T)
    x0 = 1 if kind in ("l", "single") else 0
    x1 = 15 if kind in ("r", "single") else T
    rng = random.Random({"l": 1, "m": 2, "r": 3, "single": 4}[kind])
    for x in range(x0, x1):
        top = 4 + (1 if (x + rng.randrange(3)) % 4 == 0 else 0)
        if (kind in ("l", "single") and x < x0 + 2) or (kind in ("r", "single") and x > x1 - 3):
            top += 1
        for y in range(top, 15):
            if y < top + 2:
                k = 4 if hash2(x, y, 61) % 3 == 0 else 3
            elif y < 10:
                k = 2 if hash2(x, y, 62) % 4 else 3
            else:
                k = 1 if hash2(x, y, 63) % 3 else 0
            c.set(x, y, LEAF[k])
    for _ in range(2):
        fx, fy = rng.randrange(x0 + 1, x1 - 1), rng.randrange(6, 11)
        c.set(fx, fy, bm.FLOWERS[rng.randrange(4)])
    c.outline(LEAF_OUTLINE)
    return c


# ------------------------------------------------------------------------- restyle
def painters():
    out = {}
    for v in range(6):
        out["grass_%d" % v] = lambda v=v: grass(v)
    out["flowerbed_a"] = lambda: flowerbed(0)
    out["flowerbed_b"] = lambda: flowerbed(1)
    out["stepping_stone"] = stepping_stone
    for m in range(16):
        out["path_%d" % m] = lambda m=m: path(m)
        out["sidewalk_%d" % m] = lambda m=m: sidewalk(m)
    for kind in ("plain", "dash", "shadow", "cross", "cross_shadow"):
        out["road_" + kind] = lambda k=kind: road(k)
    out["plaza_a"] = lambda: bm.paving(0)
    out["plaza_b"] = lambda: bm.paving(2)
    for k in ("l", "m", "r", "v"):
        out["fence_" + k] = lambda k=k: fence(k)
    for k in ("l", "m", "r", "single"):
        out["hedge_" + k] = lambda k=k: hedge(k)
    return out


def restyle(sheet, index):
    """Redraws every tile named in painters() in place on the atlas."""
    for name, paint in painters().items():
        col, row = index[name]["coords"]
        x, y = col * T, row * T
        sheet.img.paste((0, 0, 0, 0), (x, y, x + T, y + T))
        sheet.paste(paint(), x, y)
