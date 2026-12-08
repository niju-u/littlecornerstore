"""Visual test area for the detailed, dimensional art direction (CLAUDE.md section 18,
user direction 2026-12-07).

Draws one detailed shop (a bakery), a tree, a street lamp, a bench, grass and a stone
path (with grass edges) so the style can be judged in game before the rest of the town
is redrawn. Light comes from the upper left everywhere: highlights on top and left
edges, shade on the bottom and right, cast shadows falling down and to the right.

These ramps are richer and warmer than palette.py's near-monochrome families on purpose:
once the user approves the look they move into palette.py and the other generators.

Run from the project folder:  python tools/art/art_test.py
Writes assets/art_test/*.png
"""
import math
import os
import random

from pixel import Canvas, hash2
import font

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "art_test")

# ---------------------------------------------------------------------------- ramps
OUTLINE = (34, 26, 32)
SHADOW = (30, 22, 40, 92)
SHADOW_SOFT = (30, 22, 40, 50)

GRASS = [(42, 84, 38), (60, 112, 44), (84, 140, 50), (114, 166, 60), (160, 196, 84)]
STONE = [(104, 84, 70), (146, 122, 100), (176, 152, 124), (200, 178, 148), (224, 208, 178)]
STONE_TINTS = [(0, 0, 0), (8, 2, -8), (-8, -6, 0)]
MORTAR = (112, 92, 78)

ROOF = [(98, 40, 38), (132, 54, 46), (164, 72, 56), (192, 98, 72), (222, 136, 96)]
BRICK = [(112, 62, 54), (146, 74, 58), (170, 88, 64), (196, 116, 82)]
PLASTER = [(196, 172, 140), (216, 196, 162), (234, 218, 186), (246, 236, 210)]
TIMBER = [(62, 40, 32), (90, 60, 44), (118, 82, 58), (148, 108, 76)]
DOOR = [(30, 62, 62), (44, 88, 84), (62, 116, 106), (92, 148, 130)]
FOUND = [(84, 76, 78), (112, 104, 102), (140, 132, 126), (170, 162, 152)]
GLASS_WARM = [(214, 144, 80), (236, 178, 104), (250, 210, 138), (255, 236, 182)]
REFLECT = (255, 248, 226)
BRASS = [(120, 84, 40), (196, 150, 70), (244, 214, 128)]
AWNING_RED = [(120, 34, 38), (162, 48, 48), (196, 70, 62)]
AWNING_CREAM = [(196, 176, 150), (226, 212, 188), (248, 240, 222)]
BREAD = [(118, 66, 36), (170, 102, 52), (210, 146, 78), (240, 196, 122)]
LEAF = [(28, 60, 38), (42, 88, 44), (64, 120, 50), (102, 156, 60), (164, 200, 86)]
LEAF_OUTLINE = (24, 44, 32)
BARK = [(54, 38, 34), (80, 56, 44), (108, 78, 56), (138, 104, 74)]
SLATE = [(34, 32, 44), (48, 46, 60), (64, 62, 78), (86, 84, 102), (118, 116, 136)]
PLANK = [(82, 50, 34), (112, 70, 44), (140, 92, 58), (166, 116, 74), (192, 144, 98)]
TAN = [(150, 112, 80), (178, 138, 100), (202, 164, 122), (224, 192, 150)]
TRIM = [(170, 150, 124), (214, 198, 170), (240, 230, 208)]
BLOSSOM = [(132, 60, 92), (186, 92, 128), (224, 134, 166), (244, 180, 204), (255, 222, 234)]
IRON = [(30, 28, 36), (50, 48, 58), (78, 76, 90), (116, 114, 128)]
LAMP_GLOW = [(236, 168, 84), (252, 206, 126), (255, 238, 186)]
WOOD = [(96, 58, 38), (136, 86, 52), (176, 118, 72), (210, 156, 102)]
FLOWERS = [(232, 118, 146), (246, 206, 92), (236, 236, 244), (186, 132, 214)]


def mix(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def darken(c, k):
    return tuple(max(0, round(v * k)) for v in c[:3])


def add(c, d):
    return tuple(max(0, min(255, c[i] + d[i])) for i in range(3))


def noise(x, y, seed):
    return (hash2(x, y, seed) % 1000) / 1000.0


def shade_region(c, x0, y0, x1, y1, k):
    """Multiplies the opaque pixels of a region (ambient shadow, eave shadow)."""
    for y in range(y0, y1):
        for x in range(x0, x1):
            p = c.get(x, y)
            if p[3] > 0:
                c.set(x, y, (*darken(p, k), p[3]))


def soft_shadow(c, pts, seed=1):
    """A cast shadow: a translucent polygon whose border pixels are lighter and dithered."""
    s = Canvas(c.w, c.h)
    s.polygon(pts, SHADOW)
    for y in range(s.h):
        for x in range(s.w):
            if s.get(x, y)[3] == 0:
                continue
            edge = any(s.get(x + dx, y + dy)[3] == 0 for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if edge:
                s.set(x, y, SHADOW_SOFT if hash2(x, y, seed) % 3 else (0, 0, 0, 0))
    c.paste(s, 0, 0)


def outline_dark(c, col=OUTLINE):
    c.outline(col)


# ---------------------------------------------------------------------------- ground
def grass_tile(variant):
    """16x16 grass: a mottled base, blade tufts lit on top, tiny shadows under each tuft."""
    c = Canvas(16, 16)
    for y in range(16):
        for x in range(16):
            n = noise(x // 4, y // 3, 40 + variant) * 0.75 + noise(x, y, 60 + variant) * 0.25
            c.set(x, y, GRASS[1] if n < 0.2 else GRASS[2] if n < 0.9 else GRASS[3])
    rng = random.Random(900 + variant)
    for _ in range(4):
        x, y = rng.randrange(16), rng.randrange(3, 15)
        for dx, h in ((-1, 2), (0, 3), (1, 2)):
            xx = (x + dx) % 16
            for k in range(h):
                c.set(xx, y - k, GRASS[3] if k == h - 1 else GRASS[2])
            c.set(xx, y - h + 1, GRASS[4] if dx <= 0 else GRASS[3])
        c.set((x + 1) % 16, y + 1 if y < 15 else y, GRASS[0])
        c.set(x % 16, y + 1 if y < 15 else y, GRASS[1])
    if variant == 2:      # wildflowers
        for (fx, fy, col) in ((3, 4, 0), (11, 9, 1), (6, 13, 2)):
            c.set(fx, fy, FLOWERS[col])
            c.set(fx + 1, fy, darken(FLOWERS[col], 0.8))
            c.set(fx, fy + 1, GRASS[0])
            c.set(fx + 1, fy + 1, GRASS[0])
    if variant == 3:      # a pebble and clover
        c.rect(9, 10, 3, 2, STONE[2])
        c.set(9, 10, STONE[4])
        c.hline(9, 12, 3, GRASS[0])
        c.set(12, 11, GRASS[0])
        for (fx, fy) in ((3, 4), (4, 3), (4, 5), (5, 4)):
            c.set(fx, fy, GRASS[4])
        c.set(4, 4, GRASS[1])
    return c


def _stone_points(variant):
    """Jittered stone centres, 2.5 per row, repeating every 16 px so tiles join up."""
    rng = random.Random(77 + variant * 13)
    pts = []
    for gy in range(3):
        for gx in range(3):
            pts.append((gx * 16 / 3 + rng.uniform(0.5, 4.8), gy * 16 / 3 + rng.uniform(0.5, 4.8), rng.randrange(3)))
    return pts


def stone_tile(mask=0, variant=0):
    """16x16 cobbles: rounded stones (seamless Voronoi), each lit on its upper-left rim and
    shaded on its lower-right rim, set in dark mortar with a little moss. Grass creeps over
    each side whose bit is set in mask (N=1, E=2, S=4, W=8)."""
    c = Canvas(16, 16)
    pts = _stone_points(variant)
    for y in range(16):
        for x in range(16):
            best = []
            for px, py, t in pts:
                for ox in (-16, 0, 16):
                    for oy in (-16, 0, 16):
                        dx, dy = x + 0.5 - (px + ox), y + 0.5 - (py + oy)
                        best.append((math.hypot(dx, dy), dx, dy, t, round(px + ox), round(py + oy)))
            best.sort()
            d1, dx, dy, t, sx, sy = best[0]
            gap = best[1][0] - d1
            if gap < 1.25:
                moss = hash2(x, y, 50 + variant) % 9 == 0
                c.set(x, y, GRASS[1] if moss else MORTAR if gap > 0.6 else darken(MORTAR, 0.8))
                continue
            rim = gap < 2.6
            lit = -(dx * 0.6 + dy * 0.8) / max(0.5, d1 + gap * 0.5)
            k = 2
            if rim and lit > 0.25:
                k = 3
            elif rim and lit < -0.25:
                k = 1
            if gap < 1.7 and lit < -0.1:
                k = 0
            if k == 2 and hash2(x, y, 9 + variant) % 13 == 0:
                k = 3 if lit > 0 else 1
            if k == 3 and lit > 0.6 and gap < 2.0:
                k = 4
            c.set(x, y, add(STONE[k], STONE_TINTS[t]))
    if mask:
        _grass_edges(c, mask, variant)
    return c


def _grass_edges(c, mask, variant=0):
    """Grass laps over the stones with a ragged edge, darker at its lip, and throws a one
    pixel shadow onto the stones below and to the right of it."""
    def depth(i, side):
        return 2 + hash2(i, side * 7 + variant, 31) % 3

    grass = grass_tile(0)
    cover = [[False] * 16 for _ in range(16)]
    for i in range(16):
        if mask & 1:
            for y in range(depth(i, 1)):
                cover[y][i] = True
        if mask & 4:
            for y in range(depth(i, 4)):
                cover[15 - y][i] = True
        if mask & 8:
            for x in range(depth(i, 8)):
                cover[i][x] = True
        if mask & 2:
            for x in range(depth(i, 2)):
                cover[i][15 - x] = True
    for y in range(16):
        for x in range(16):
            if cover[y][x]:
                c.set(x, y, grass.get(x, y))
    for y in range(16):
        for x in range(16):
            if not cover[y][x]:
                continue
            below = y + 1 < 16 and not cover[y + 1][x]
            right = x + 1 < 16 and not cover[y][x + 1]
            above = y > 0 and not cover[y - 1][x]
            left = x > 0 and not cover[y][x - 1]
            if below or right:
                c.set(x, y, GRASS[1])
            if above or left:
                c.set(x, y, GRASS[3])
            if below:
                c.set(x, y + 1, STONE[0])
                if hash2(x, y, 32 + variant) % 4 == 0 and y + 2 < 16:
                    c.set(x, y + 1, GRASS[3])       # a blade tip over the stones
                    c.set(x, y + 2, STONE[0])
            if right:
                c.set(x + 1, y, MORTAR)


def ground_atlas(path):
    """Row 0: grass variants 0-3. Rows 1-3: stone tiles for edge masks 0-15 (column = mask),
    one row per stone variant."""
    sheet = Canvas(16 * 16, 16 * 4)
    for v in range(4):
        sheet.paste(grass_tile(v), v * 16, 0)
    for v in range(3):
        for m in range(16):
            sheet.paste(stone_tile(m, v), m * 16, 16 * (1 + v))
    sheet.save(path)


# ---------------------------------------------------------------------------- shop
def _brick_wall(c, x0, y0, x1, y1):
    for y in range(y0, y1):
        row = (y - y0) // 4
        in_row = (y - y0) % 4
        for x in range(x0, x1):
            off = 0 if row % 2 == 0 else 4
            in_brick = (x - x0 + off) % 8
            if in_row == 3 or in_brick == 7:
                c.set(x, y, BRICK[0])
                continue
            tone = BRICK[2] if hash2((x - x0 + off) // 8, row, 3) % 3 else BRICK[1]
            if in_row == 0:
                tone = BRICK[3] if in_brick < 6 else BRICK[2]
            elif in_row == 2 and in_brick > 4:
                tone = darken(tone, 0.88)
            c.set(x, y, tone)


def _plaster_wall(c, x0, y0, x1, y1):
    for y in range(y0, y1):
        for x in range(x0, x1):
            n = noise(x // 2, y // 3, 12) * 0.7 + noise(x, y, 13) * 0.3
            tone = PLASTER[2] if n < 0.78 else PLASTER[1] if n < 0.93 else PLASTER[3]
            # faint fall-off to the right (light from the upper left)
            if x > x1 - 14 and hash2(x, y, 14) % (x1 - x + 2) == 0:
                tone = PLASTER[1]
            c.set(x, y, tone)


def _timber(c, x, y, w, h):
    c.rect(x, y, w, h, TIMBER[2])
    c.vline(x, y, h, TIMBER[3])
    c.vline(x + w - 1, y, h, TIMBER[1])
    for yy in range(y + 3, y + h, 7):
        c.set(x + 1 + hash2(x, yy, 2) % max(1, w - 2), yy, TIMBER[1])


def _beam(c, x, y, w, h):
    c.rect(x, y, w, h, TIMBER[2])
    c.hline(x, y, w, TIMBER[3])
    c.hline(x, y + h - 1, w, TIMBER[0])


def _window(c, x, y, w, h, rng):
    """A recessed shop window: frame, sill, warm lit interior with bread on shelves,
    glass reflections and a flower box."""
    c.rect(x - 2, y - 2, w + 4, h + 4, TIMBER[2])
    c.hline(x - 2, y - 2, w + 4, TIMBER[3])
    c.vline(x - 2, y - 2, h + 4, TIMBER[3])
    c.hline(x - 2, y + h + 1, w + 4, TIMBER[1])
    c.vline(x + w + 1, y - 2, h + 4, TIMBER[1])
    for yy in range(h):
        t = yy / max(1, h - 1)
        col = mix(GLASS_WARM[3], GLASS_WARM[1], t)
        c.hline(x, y + yy, w, col)
    for sy in (y + h // 2 - 1, y + h - 4):
        c.hline(x, sy, w, WOOD[1])
        c.hline(x, sy + 1, w, WOOD[0])
        bx = x + 2
        while bx < x + w - 6:
            kind = rng.randrange(3)
            if kind == 0:     # round loaf
                c.ellipse(bx, sy - 4, bx + 5, sy, BREAD[1])
                c.ellipse(bx + 1, sy - 4, bx + 4, sy - 2, BREAD[2])
                c.set(bx + 2, sy - 4, BREAD[3])
                c.hline(bx + 1, sy - 1, 4, BREAD[0])
                bx += 7
            elif kind == 1:   # baguettes leaning
                for k in range(5):
                    c.set(bx + k // 2, sy - 1 - k, BREAD[2])
                    c.set(bx + 1 + k // 2, sy - 1 - k, BREAD[1])
                bx += 5
            else:             # croissant
                c.hline(bx, sy - 2, 5, BREAD[2])
                c.hline(bx + 1, sy - 3, 3, BREAD[3])
                c.set(bx, sy - 1, BREAD[0])
                c.set(bx + 4, sy - 1, BREAD[0])
                c.hline(bx + 1, sy - 1, 3, BREAD[1])
                bx += 7
    # mullions, recess shadow (top and left inner edge), reflections
    c.vline(x + w // 2, y, h, TIMBER[2])
    c.vline(x + w // 2 + 1, y, h, TIMBER[1])
    c.hline(x, y, w, darken(GLASS_WARM[0], 0.7))
    c.vline(x, y, h, darken(GLASS_WARM[0], 0.75))
    for k in range(min(h, 9)):
        c.set(x + 3 + k, y + 8 - k, REFLECT)
        c.set(x + 5 + k, y + 8 - k, REFLECT if k % 3 else GLASS_WARM[3])
        c.set(x + w // 2 + 4 + k, y + 6 - k, REFLECT) if k < 7 else None
    # sill
    c.rect(x - 4, y + h + 2, w + 8, 3, FOUND[3])
    c.hline(x - 4, y + h + 4, w + 8, FOUND[1])
    c.hline(x - 3, y + h + 5, w + 6, darken(PLASTER[1], 0.7))
    # flower box
    by = y + h + 5
    c.rect(x - 2, by, w + 4, 6, WOOD[1])
    c.hline(x - 2, by, w + 4, WOOD[2])
    c.hline(x - 2, by + 5, w + 4, WOOD[0])
    for k in range(0, w + 2, 3):
        lx = x - 1 + k
        c.set(lx, by - 1, LEAF[2])
        c.set(lx + 1, by - 2, LEAF[3])
        c.set(lx + 1, by - 1, LEAF[1])
        c.set(lx, by - 2, LEAF[3] if k % 2 else LEAF[2])
        if k % 6 == 0:
            f = FLOWERS[(k // 6) % 4]
            c.set(lx + 1, by - 3, f)
            c.set(lx + 2, by - 3, darken(f, 0.8))
            c.set(lx + 1, by - 4, mix(f, (255, 255, 255), 0.35))


def bakery_single(path, glow_path):
    W, H = 188, 166
    x0, x1 = 8, 160           # wall left/right
    base = 152                # ground line (scene origin)
    c = Canvas(W, H)
    rng = random.Random(4)

    # Cast shadow (down and to the right), drawn first.
    soft_shadow(c, [(x1 - 2, 62), (x1 + 20, 74), (x1 + 20, base + 10), (x0 + 16, base + 10), (x0 + 4, base), (x1, base)])

    b = Canvas(W, H)
    # Walls: plaster above, brick plinth below, timber frame.
    _plaster_wall(b, x0, 60, x1, 122)
    _brick_wall(b, x0, 122, x1, base - 8)
    _beam(b, x0, 119, x1 - x0, 4)
    for tx in (x0, x1 - 4):
        _timber(b, tx, 60, 4, 62)
    _timber(b, 62, 60, 3, 60)
    _timber(b, 98, 60, 3, 60)
    # Foundation stones and the door step.
    for x in range(x0 - 2, x1 + 2):
        for y in range(base - 8, base):
            seam = (x - x0 + (4 if y >= base - 4 else 0)) % 12 == 0 or y == base - 5
            tone = FOUND[0] if seam else FOUND[2] if y == base - 8 or y == base - 4 else FOUND[1]
            if y == base - 8 and not seam:
                tone = FOUND[3]
            b.set(x, y, tone)
    # Roof: tile rows with a lit top edge per row, lighter towards the upper left,
    # hip sides (left lit, right in shade), ridge cap and an overhanging eave.
    rx0, rx1, rtop, reave = x0 - 6, x1 + 6, 10, 54
    for y in range(rtop, reave):
        t = (y - rtop) / (reave - rtop)
        lx = round(rx0 + 22 * (1 - t))
        rxx = round(rx1 - 22 * (1 - t))
        row = (y - rtop) // 5
        in_row = (y - rtop) % 5
        for x in range(lx, rxx):
            side = "left" if x < lx + 10 else "right" if x > rxx - 11 else "front"
            seam = (x + (4 if row % 2 else 0)) % 8 == 0
            k = 3 if in_row == 0 else 2 if in_row < 3 else 1
            if in_row == 4 or seam:
                k = 0 if in_row == 4 else 1
            if side == "left":
                k = min(4, k + 1)
            elif side == "right":
                k = max(0, k - 1)
            if side == "front" and x < x0 + 40 and k >= 2 and hash2(x, y, 7) % 4 == 0:
                k = min(4, k + 1)
            b.set(x, y, ROOF[k])
    for y in range(rtop, reave):
        t = (y - rtop) / (reave - rtop)
        b.set(round(rx0 + 22 * (1 - t)) + 10, y, ROOF[4])
        b.set(round(rx1 - 22 * (1 - t)) - 11, y, ROOF[0])
    b.rect(rx0 + 22, rtop - 3, rx1 - rx0 - 44, 4, ROOF[1])
    b.hline(rx0 + 22, rtop - 3, rx1 - rx0 - 44, ROOF[4])
    for x in range(rx0 + 24, rx1 - 22, 6):
        b.vline(x, rtop - 2, 3, ROOF[0])
    # Chimney with its shadow on the roof.
    cx = x1 - 40
    _brick_wall(b, cx, 0, cx + 12, 22)
    b.rect(cx - 1, 0, 14, 3, FOUND[2])
    b.hline(cx - 1, 0, 14, FOUND[3])
    b.vline(cx + 11, 3, 19, BRICK[0])
    shade_region(b, cx + 12, 14, cx + 18, 24, 0.72)
    # Eave fascia and the shadow it throws on the wall.
    b.rect(rx0, reave, rx1 - rx0, 5, TIMBER[2])
    b.hline(rx0, reave, rx1 - rx0, TIMBER[3])
    b.hline(rx0, reave + 4, rx1 - rx0, TIMBER[0])
    shade_region(b, x0, reave + 5, x1, reave + 11, 0.66)
    shade_region(b, x0, reave + 11, x1, reave + 13, 0.84)
    # Sign board on the roof face.
    text = "BROOKS BAKERY"
    tw = font.text_width(text)
    sx = (x0 + x1) // 2 - tw // 2 - 6
    b.rect(sx + 1, 28, tw + 12, 14, darken(ROOF[0], 0.8))          # its shadow on the roof
    b.rect(sx, 26, tw + 12, 14, WOOD[1])
    b.hline(sx, 26, tw + 12, WOOD[3])
    b.vline(sx, 26, 14, WOOD[2])
    b.hline(sx, 39, tw + 12, WOOD[0])
    b.vline(sx + tw + 11, 26, 14, WOOD[0])
    b.rect(sx + 2, 28, tw + 8, 10, (72, 44, 32))
    font.draw_text(b, sx + 6, 30, text, (250, 228, 170))
    for k in (sx + 3, sx + tw + 8):
        b.set(k, 30, BRASS[2])
        b.set(k, 35, BRASS[1])
    # Striped awning over the front, with a scalloped edge and its shadow.
    ay0, ay1 = 66, 80
    for y in range(ay0, ay1):
        t = (y - ay0) / (ay1 - ay0)
        for x in range(x0 + 4, x1 - 4):
            red = ((x - x0) // 6) % 2 == 0
            ramp = AWNING_RED if red else AWNING_CREAM
            k = 0 if t < 0.15 else 1 if t < 0.55 else 2
            b.set(x, y, ramp[k])
    for x in range(x0 + 4, x1 - 4):
        red = ((x - x0) // 6) % 2 == 0
        ph = (x - x0) % 6
        if ph in (1, 2, 3, 4):
            b.set(x, ay1, (AWNING_RED if red else AWNING_CREAM)[1])
        if ph in (2, 3):
            b.set(x, ay1 + 1, (AWNING_RED if red else AWNING_CREAM)[0])
    b.hline(x0 + 4, ay0, x1 - x0 - 8, darken(AWNING_CREAM[0], 0.7))
    shade_region(b, x0 + 4, ay1 + 2, x1 - 4, ay1 + 6, 0.7)
    # Windows and door.
    _window(b, 18, 88, 38, 22, rng)
    _window(b, 110, 88, 38, 22, rng)
    dx0, dx1, dy0 = 70, 94, 86
    b.rect(dx0 - 3, dy0 - 3, dx1 - dx0 + 6, base - 8 - dy0 + 3, TIMBER[1])
    b.hline(dx0 - 3, dy0 - 3, dx1 - dx0 + 6, TIMBER[3])
    b.vline(dx0 - 3, dy0 - 3, base - 8 - dy0 + 3, TIMBER[3])
    b.rect(dx0, dy0, dx1 - dx0, base - 8 - dy0, DOOR[2])
    b.vline(dx0, dy0, base - 8 - dy0, DOOR[0])          # recess shadow
    b.hline(dx0, dy0, dx1 - dx0, DOOR[0])
    b.vline(dx1 - 1, dy0, base - 8 - dy0, DOOR[1])
    for yy in range(dy0 + 3, dy0 + 21):                  # door glass, lit inside
        b.hline(dx0 + 4, yy, dx1 - dx0 - 8, mix(GLASS_WARM[3], GLASS_WARM[1], (yy - dy0 - 3) / 18))
    for k in range(6):
        b.set(dx0 + 6 + k, dy0 + 12 - k, REFLECT)
    b.hline(dx0 + 4, dy0 + 2, dx1 - dx0 - 8, DOOR[0])
    for py in (dy0 + 25, dy0 + 39):                      # raised panels
        b.rect(dx0 + 4, py, dx1 - dx0 - 8, 11, DOOR[1])
        b.rect(dx0 + 5, py + 1, dx1 - dx0 - 10, 9, DOOR[2])
        b.hline(dx0 + 5, py + 1, dx1 - dx0 - 10, DOOR[3])
        b.vline(dx0 + 5, py + 1, 9, DOOR[3])
    b.rect(dx1 - 6, dy0 + 32, 2, 4, BRASS[1])
    b.set(dx1 - 6, dy0 + 32, BRASS[2])
    b.set(dx1 - 5, dy0 + 35, BRASS[0])
    # Door step slab.
    b.rect(dx0 - 6, base - 4, dx1 - dx0 + 12, 4, FOUND[2])
    b.hline(dx0 - 6, base - 4, dx1 - dx0 + 12, FOUND[3])
    b.hline(dx0 - 6, base - 1, dx1 - dx0 + 12, FOUND[0])
    # Wall lantern beside the door.
    lx, ly = 101, 92
    b.rect(lx, ly, 6, 2, IRON[1])
    b.rect(lx + 1, ly + 2, 5, 7, IRON[1])
    b.rect(lx + 2, ly + 3, 3, 5, LAMP_GLOW[1])
    b.set(lx + 2, ly + 3, LAMP_GLOW[2])
    b.hline(lx + 1, ly + 9, 5, IRON[0])
    # Ambient occlusion where the walls meet the foundation and at the corners.
    shade_region(b, x0, base - 10, x1, base - 8, 0.8)
    shade_region(b, x1 - 8, 60, x1, base - 8, 0.9)
    # A-frame chalkboard standing outside, left of the door.
    ax = 40
    b.polygon([(ax, base + 6), (ax + 3, base - 14), (ax + 13, base - 14), (ax + 16, base + 6)], WOOD[1])
    b.polygon([(ax + 2, base + 3), (ax + 4, base - 12), (ax + 12, base - 12), (ax + 14, base + 3)], (46, 56, 52))
    b.hline(ax + 3, base - 14, 11, WOOD[3])
    for yy, ww, col in ((base - 9, 6, (236, 232, 220)), (base - 6, 8, (246, 206, 92)), (base - 3, 5, (236, 232, 220))):
        b.hline(ax + 5, yy, ww, col)
    outline_dark(b)
    c.paste(b, 0, 0)
    soft_shadow(c, [(ax + 14, base + 6), (ax + 22, base + 8), (ax + 20, base + 9), (ax + 4, base + 8)], seed=3)
    c.save(path)

    # Glow layer: the lit window panes, door glass and lantern, plus a soft halo. Shown
    # additively at dusk and at night (blend add, unshaded in Godot).
    g = Canvas(W, H)
    glass = [(18, 88, 38, 22), (110, 88, 38, 22), (dx0 + 4, dy0 + 3, dx1 - dx0 - 8, 18), (lx + 2, ly + 3, 3, 5)]
    for gx, gy, gw, gh in glass:
        for y in range(gy, gy + gh):
            for x in range(gx, gx + gw):
                p = b.get(x, y)
                if p[3] and p[0] > 180 and p[0] - p[2] > 50:
                    g.set(x, y, (255, 200, 120, 140))
    _halo(g, [(37, 99, 26, 1.3), (129, 99, 26, 1.3), (82, 98, 16, 1.3), (104, 97, 12, 1.3)])
    # light pools on the ground in front of the windows and the door
    _halo(g, [(37, base + 6, 22, 3.2), (129, base + 6, 22, 3.2), (82, base + 6, 14, 3.2)], strength=0.8)
    g.save(glow_path)


def _halo(g, spots, strength=1.0):
    """Soft stepped glow ellipses (x, y, radius, vertical squash) on a glow canvas."""
    for (cx, cy, r, squash) in spots:
        for y in range(round(cy - r / squash), round(cy + r / squash) + 1):
            for x in range(cx - r, cx + r + 1):
                d = math.hypot(x - cx, (y - cy) * squash) / r
                if d >= 1 or g.get(x, y)[3] > 100:
                    continue
                a = 46 if d < 0.45 else 26 if d < 0.75 else 12
                if d > 0.6 and hash2(x, y, 8) % 2:
                    a //= 2
                a = max(g.get(x, y)[3], round(a * strength))
                g.set(x, y, (255, 184, 96, a))



# ---------------------------------------------------------------------------- townhouse shop
def _planks(c, x0, y0, x1, y1, ramp, seed):
    """Horizontal weatherboards: each 4 px board is lit on top and shaded at its lower lip."""
    for y in range(y0, y1):
        k = (y - y0) % 4
        for x in range(x0, x1):
            tone = ramp[3] if k == 0 else ramp[2] if k < 3 else ramp[1]
            if k in (1, 2) and noise(x // 3, (y - y0) // 4, seed) > 0.86:
                tone = ramp[1]
            if (x - x0 + ((y - y0) // 4) * 11) % 29 == 0 and k:
                tone = ramp[0]                       # board joints
            c.set(x, y, tone)


def _lit_window(c, x, y, w, h, shutters=False, box=False, seed=0):
    """A cream-framed sash window with four warm panes, a sill and a recess shadow."""
    c.rect(x - 2, y - 2, w + 4, h + 4, TRIM[1])
    c.hline(x - 2, y - 2, w + 4, TRIM[2])
    c.vline(x - 2, y - 2, h + 4, TRIM[2])
    c.vline(x + w + 1, y - 2, h + 4, TRIM[0])
    for yy in range(h):
        c.hline(x, y + yy, w, mix(GLASS_WARM[3], GLASS_WARM[1], yy / max(1, h - 1)))
    c.hline(x, y, w, GLASS_WARM[0])
    c.vline(x, y, h, GLASS_WARM[0])
    c.vline(x + w // 2, y, h, TRIM[1])
    c.hline(x, y + h // 2, w, TRIM[1])
    c.set(x + 2, y + 2, REFLECT)
    c.set(x + 3, y + 1 + 1, REFLECT)
    c.set(x + w // 2 + 2, y + h // 2 + 2, REFLECT)
    c.rect(x - 3, y + h + 2, w + 6, 2, TRIM[2])
    c.hline(x - 3, y + h + 3, w + 6, TRIM[0])
    if shutters:
        for sx in (x - 7, x + w + 3):
            c.rect(sx, y - 1, 4, h + 2, (52, 86, 70))
            c.vline(sx, y - 1, h + 2, (74, 116, 92))
            for yy in range(y + 1, y + h, 3):
                c.hline(sx + 1, yy, 3, (38, 64, 54))
    if box:
        by = y + h + 4
        c.rect(x - 2, by, w + 4, 4, PLANK[1])
        c.hline(x - 2, by, w + 4, PLANK[3])
        for k in range(0, w + 4, 2):
            lx = x - 2 + k
            c.set(lx, by - 1, LEAF[2 + (k // 2) % 2])
            c.set(lx, by - 2, LEAF[3] if k % 4 else LEAF[2])
            if hash2(lx, by, seed) % 3 == 0:
                c.set(lx, by - 3, FLOWERS[hash2(lx, by, seed + 1) % 4])


def _slate_roof(c, top, eave, xl_top, xr_top, xl_eave, xr_eave, seed=0):
    """A hip roof seen from above: slate rows (3 px) with staggered seams, the left slope
    lit, the right slope in shade, light falling off toward the lower right."""
    for y in range(top, eave):
        t = (y - top) / max(1, eave - top)
        lx = round(xl_top + (xl_eave - xl_top) * t)
        rx = round(xr_top + (xr_eave - xr_top) * t)
        row = (y - top) // 3
        in_row = (y - top) % 3
        for x in range(lx, rx):
            side = 1 if x < lx + (xl_top - xl_eave) * 0.9 * (1 - 0) and x < lx + 14 else -1 if x > rx - 15 else 0
            k = 3 if in_row == 0 else 2
            if in_row == 2:
                k = 1
            if (x + row * 5) % 7 == 0 and in_row:
                k = 1
            k += side
            if side == 0 and (x - lx) + (y - top) * 0.6 > (rx - lx) * 0.85 and k > 0:
                k -= 1
            if hash2(x, y, seed) % 17 == 0:
                k += 1
            c.set(x, y, SLATE[max(0, min(4, k))])
    for y in range(top, eave):          # hip lines
        t = (y - top) / max(1, eave - top)
        lx = round(xl_top + (xl_eave - xl_top) * t)
        rx = round(xr_top + (xr_eave - xr_top) * t)
        c.set(lx + 14, y, SLATE[4])
        c.set(rx - 15, y, SLATE[0])
    c.rect(xl_top, top - 2, xr_top - xl_top, 3, SLATE[1])     # ridge
    c.hline(xl_top, top - 2, xr_top - xl_top, SLATE[4])


def bakery(path, glow_path):
    """Brooks Bakery as a two-storey Hanamori townhouse (the user's town map reference):
    steep slate hip roof with a front gable, warm weatherboard walls, cream sash windows,
    a striped awning over the shopfront, stone steps and flower hedges."""
    W, H = 196, 200
    x0, x1 = 12, 172
    base = 186
    c = Canvas(W, H)
    rng = random.Random(4)
    soft_shadow(c, [(x1 - 2, 84), (x1 + 20, 98), (x1 + 20, base + 10), (x0 + 16, base + 10), (x0 + 4, base), (x1, base)])
    b = Canvas(W, H)
    # Upper storey (warm tan boards) and ground floor (darker planks), split by a beam.
    _planks(b, x0, 82, x1, 128, TAN + [TAN[3]], 3)
    _planks(b, x0, 132, x1, base - 8, PLANK, 4)
    _beam(b, x0 - 1, 127, x1 - x0 + 2, 5)
    for tx in (x0, x1 - 4):                       # corner posts
        _timber(b, tx, 82, 4, base - 8 - 82)
    # Foundation, stone steps.
    for x in range(x0 - 2, x1 + 2):
        for y in range(base - 8, base):
            seam = (x - x0 + (5 if y >= base - 4 else 0)) % 10 == 0 or y == base - 5
            tone = STONE[0] if seam else STONE[3] if y in (base - 8, base - 4) else STONE[2]
            b.set(x, y, tone)
    # Roof: main hip roof, then the front gable over the middle.
    _slate_roof(b, 18, 80, 44, 140, x0 - 8, x1 + 8)
    b.rect(x0 - 8, 80, x1 - x0 + 16, 4, SLATE[1])            # eave edge
    b.hline(x0 - 8, 80, x1 - x0 + 16, SLATE[3])
    b.hline(x0 - 8, 83, x1 - x0 + 16, SLATE[0])
    shade_region(b, x0, 84, x1, 90, 0.62)                     # overhang shadow on the wall
    shade_region(b, x0, 90, x1, 92, 0.82)
    gx, gtop, gbot, gw = (x0 + x1) // 2, 32, 86, 30           # gable apex, eave, half width
    for y in range(gtop + 4, gbot):                           # gable wall face
        half = round((y - gtop) / (gbot - gtop) * (gw - 4))
        for x in range(gx - half, gx + half + 1):
            b.set(x, y, TAN[2] if (y - gtop) % 4 else TAN[3])
    for k in range(5):                                        # verge boards (the gable's roof edge)
        for y in range(gtop + k, gbot + 1):
            half = round((y - gtop) / (gbot - gtop) * gw)
            col_l = SLATE[4] if k == 0 else SLATE[2] if k < 3 else SLATE[1]
            col_r = SLATE[3] if k == 0 else SLATE[1] if k < 3 else SLATE[0]
            b.set(gx - half + k, y, col_l)
            b.set(gx + half - k, y, col_r)
    b.set(gx, gtop - 1, SLATE[4])
    shade_region(b, gx - gw + 6, gbot - 2, gx + gw - 5, gbot + 4, 0.7)
    # round lit window in the gable
    b.ellipse(gx - 7, 50, gx + 7, 64, TRIM[1])
    b.ellipse(gx - 5, 52, gx + 5, 62, GLASS_WARM[2])
    b.vline(gx, 52, 11, TRIM[1])
    b.hline(gx - 5, 57, 11, TRIM[1])
    b.set(gx - 3, 54, REFLECT)
    # Chimney.
    cx = x1 - 46
    _brick_wall(b, cx, 0, cx + 12, 26)
    b.rect(cx - 1, 0, 14, 3, STONE[2])
    b.hline(cx - 1, 0, 14, STONE[4])
    b.vline(cx + 11, 3, 23, BRICK[0])
    shade_region(b, cx + 12, 16, cx + 19, 30, 0.7)
    # Upper windows with shutters and flower boxes.
    _lit_window(b, x0 + 18, 96, 18, 18, shutters=True, box=True, seed=1)
    _lit_window(b, x1 - 36, 96, 18, 18, shutters=True, box=True, seed=2)
    # Sign board on the beam line.
    text = "BROOKS BAKERY"
    tw = font.text_width(text)
    sx = gx - tw // 2 - 6
    b.rect(sx, 108, tw + 12, 13, PLANK[1])
    b.hline(sx, 108, tw + 12, PLANK[4])
    b.vline(sx, 108, 13, PLANK[3])
    b.hline(sx, 120, tw + 12, PLANK[0])
    b.vline(sx + tw + 11, 108, 13, PLANK[0])
    b.rect(sx + 2, 110, tw + 8, 9, (58, 36, 28))
    font.draw_text(b, sx + 6, 111, text, (252, 226, 160))
    shade_region(b, sx + 2, 121, sx + tw + 13, 123, 0.7)
    # Striped awning over the shopfront.
    ay0, ay1 = 133, 145
    for y in range(ay0, ay1):
        t = (y - ay0) / (ay1 - ay0)
        for x in range(x0 + 3, x1 - 3):
            red = ((x - x0) // 7) % 2 == 0
            ramp = AWNING_RED if red else AWNING_CREAM
            b.set(x, y, ramp[0 if t < 0.2 else 1 if t < 0.6 else 2])
    for x in range(x0 + 3, x1 - 3):
        red = ((x - x0) // 7) % 2 == 0
        ph = (x - x0) % 7
        ramp = AWNING_RED if red else AWNING_CREAM
        if ph in (1, 2, 3, 4, 5):
            b.set(x, ay1, ramp[1])
        if ph in (2, 3, 4):
            b.set(x, ay1 + 1, ramp[0])
    shade_region(b, x0 + 3, ay1 + 2, x1 - 3, ay1 + 6, 0.68)
    # Shop windows (bread on shelves) and the door.
    _window(b, x0 + 10, 150, 42, 20, rng)
    _window(b, x1 - 52, 150, 42, 20, rng)
    dx0, dx1, dy0 = gx - 11, gx + 11, 148
    b.rect(dx0 - 3, dy0 - 3, dx1 - dx0 + 6, base - 8 - dy0 + 3, TRIM[1])
    b.hline(dx0 - 3, dy0 - 3, dx1 - dx0 + 6, TRIM[2])
    b.vline(dx1 + 2, dy0 - 3, base - 8 - dy0 + 3, TRIM[0])
    b.rect(dx0, dy0, dx1 - dx0, base - 8 - dy0, DOOR[2])
    b.vline(dx0, dy0, base - 8 - dy0, DOOR[0])
    b.hline(dx0, dy0, dx1 - dx0, DOOR[0])
    b.vline(dx1 - 1, dy0, base - 8 - dy0, DOOR[1])
    for yy in range(dy0 + 3, dy0 + 15):
        b.hline(dx0 + 4, yy, dx1 - dx0 - 8, mix(GLASS_WARM[3], GLASS_WARM[1], (yy - dy0 - 3) / 12))
    b.vline(gx, dy0 + 3, 12, DOOR[1])
    b.set(dx0 + 5, dy0 + 5, REFLECT)
    b.rect(dx0 + 4, dy0 + 18, dx1 - dx0 - 8, 9, DOOR[1])
    b.rect(dx0 + 5, dy0 + 19, dx1 - dx0 - 10, 7, DOOR[2])
    b.hline(dx0 + 5, dy0 + 19, dx1 - dx0 - 10, DOOR[3])
    b.rect(dx1 - 5, dy0 + 15, 2, 3, BRASS[1])
    b.set(dx1 - 5, dy0 + 15, BRASS[2])
    b.rect(dx0 - 7, base - 4, dx1 - dx0 + 14, 4, STONE[3])
    b.hline(dx0 - 7, base - 4, dx1 - dx0 + 14, STONE[4])
    b.hline(dx0 - 7, base - 1, dx1 - dx0 + 14, STONE[0])
    # Wall lanterns either side of the door.
    for lx in (dx0 - 10, dx1 + 5):
        b.rect(lx, 152, 5, 2, IRON[1])
        b.rect(lx, 154, 5, 6, IRON[1])
        b.rect(lx + 1, 155, 3, 4, LAMP_GLOW[1])
        b.set(lx + 1, 155, LAMP_GLOW[2])
        b.hline(lx, 160, 5, IRON[0])
    shade_region(b, x0, base - 10, x1, base - 8, 0.78)
    shade_region(b, x1 - 8, 92, x1, base - 8, 0.88)
    # Flower hedges in stone planters along the front.
    for hx0, hx1 in ((x0 - 2, dx0 - 12), (dx1 + 12, x1 + 2)):
        b.rect(hx0, base - 3, hx1 - hx0, 5, STONE[2])
        b.hline(hx0, base - 3, hx1 - hx0, STONE[4])
        b.hline(hx0, base + 1, hx1 - hx0, STONE[0])
        for x in range(hx0, hx1):
            hgt = 5 + hash2(x // 2, 0, 41) % 3
            for y in range(base - 3 - hgt, base - 3):
                k = 3 if y < base - 1 - hgt else 2 if (x + y) % 3 else 1
                b.set(x, y, LEAF[k])
            b.set(x, base - 4, LEAF[0])
            if hash2(x, 1, 42) % 4 == 0:
                b.set(x, base - 3 - hgt + 1, FLOWERS[hash2(x, 2, 43) % 4])
    outline_dark(b)
    c.paste(b, 0, 0)
    c.save(path)

    g = Canvas(W, H)
    glass = [(x0 + 10, 150, 42, 20), (x1 - 52, 150, 42, 20), (dx0 + 4, dy0 + 3, dx1 - dx0 - 8, 12),
             (x0 + 18, 96, 18, 18), (x1 - 36, 96, 18, 18), (gx - 5, 52, 11, 11), (dx0 - 9, 155, 3, 4), (dx1 + 6, 155, 3, 4)]
    for gx0, gy0, gw0, gh0 in glass:
        for y in range(gy0, gy0 + gh0):
            for x in range(gx0, gx0 + gw0):
                p = b.get(x, y)
                if p[3] and p[0] > 180 and p[0] - p[2] > 50:
                    g.set(x, y, (255, 200, 120, 140))
    _halo(g, [(x0 + 31, 160, 28, 1.4), (x1 - 31, 160, 28, 1.4), (gx, 158, 16, 1.4), (x0 + 27, 105, 14, 1.3), (x1 - 27, 105, 14, 1.3)])
    _halo(g, [(x0 + 31, base + 6, 24, 3.2), (x1 - 31, base + 6, 24, 3.2), (gx, base + 6, 16, 3.2)], strength=0.8)
    g.save(glow_path)


# ---------------------------------------------------------------------------- tree
def tree(path, leaf=None, leaf_outline=None):
    leaf = leaf or LEAF
    leaf_outline = leaf_outline or LEAF_OUTLINE
    W, H = 100, 124
    c = Canvas(W, H)
    base = 116
    soft_shadow(c, [(28, base - 3), (70, base - 7), (94, base + 1), (88, base + 7), (40, base + 7), (24, base + 2)], seed=5)
    t = Canvas(W, H)
    # trunk and roots
    for y in range(60, base):
        w = 9 if y < base - 7 else 9 + (y - (base - 7))
        x0 = 47 - w // 2
        for x in range(x0, x0 + w):
            k = 3 if x == x0 else 0 if x == x0 + w - 1 else 2 if x < x0 + w // 2 else 1
            if (x * 7 + y) % 11 == 0 and 0 < x - x0 < w - 1:
                k = 1
            t.set(x, y, BARK[k])
    # canopy centred over the trunk (x 47): blob x 34 maps to 47
    blobs = [(round(47 + (x - 34) * 1.4), int(6 + y * 1.4), int(r * 1.4)) for x, y, r in
             [(34, 14, 10), (24, 20, 11), (45, 20, 11), (34, 27, 16), (17, 32, 11), (51, 32, 11),
              (26, 41, 12), (43, 41, 12), (34, 46, 10), (14, 44, 7), (55, 44, 7)]]
    L = (-0.55, -0.83)
    for cx, cy, r in sorted(blobs, key=lambda b: b[1]):
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                nx, ny = (x - cx) / r, (y - cy) / r
                d2 = nx * nx + ny * ny
                wobble = (hash2(x, y, 21) % 100) / 100 * 0.18
                if d2 > 1.0 - wobble:
                    continue
                nz = math.sqrt(max(0.0, 1 - d2))
                lum = -(nx * L[0] + ny * L[1]) * 0.55 + nz * 0.35 - (y - 26) / 84 * 0.55
                lum += ((hash2(x, y, 22) % 100) / 100 - 0.5) * 0.18
                k = 4 if lum > 0.5 else 3 if lum > 0.22 else 2 if lum > -0.05 else 1 if lum > -0.3 else 0
                t.set(x, y, leaf[k])
        # each blob's lower right rim darkens, so the clusters separate
        for a in range(0, 360, 6):
            rad = math.radians(a)
            x = round(cx + math.cos(rad) * (r - 1))
            y = round(cy + math.sin(rad) * (r - 1))
            if 10 < a < 150 and t.get(x, y)[3]:
                t.set(x, y, leaf[max(0, [i for i, l in enumerate(leaf) if l == t.get(x, y)[:3]][0] - 1)] if t.get(x, y)[:3] in leaf else leaf[1])
    # leaf sparkles on the lit side, a few dark gaps in the shade
    for y in range(H):
        for x in range(W):
            p = t.get(x, y)
            if p[:3] == leaf[3] and hash2(x, y, 23) % 9 == 0:
                t.set(x, y, leaf[4])
            elif p[:3] == leaf[1] and hash2(x, y, 24) % 11 == 0:
                t.set(x, y, leaf[0])
    # the canopy shades the top of the trunk
    shade_region(t, 40, 72, 56, 82, 0.7)
    t.outline(leaf_outline)
    c.paste(t, 0, 0)
    c.save(path)


# ---------------------------------------------------------------------------- lamp
def street_lamp(path, glow_path):
    W, H = 28, 70
    base = 64
    c = Canvas(W, H)
    soft_shadow(c, [(13, base - 1), (24, base + 1), (27, base + 4), (14, base + 3)], seed=6)
    s = Canvas(W, H)
    # plinth
    s.rect(8, base - 6, 9, 6, IRON[1])
    s.hline(8, base - 6, 9, IRON[3])
    s.vline(8, base - 6, 6, IRON[2])
    s.vline(16, base - 6, 6, IRON[0])
    s.rect(9, base - 9, 7, 3, IRON[1])
    s.hline(9, base - 9, 7, IRON[2])
    # post
    for y in range(20, base - 9):
        s.set(11, y, IRON[3])
        s.set(12, y, IRON[2])
        s.set(13, y, IRON[1])
    for y in (30, 44):
        s.rect(10, y, 5, 2, IRON[1])
        s.hline(10, y, 5, IRON[3])
    # lantern: cap, glass with a warm core, frame bars
    s.polygon([(6, 9), (12, 3), (13, 3), (19, 9)], IRON[1])
    s.hline(7, 8, 12, IRON[2])
    s.set(12, 1, IRON[2])
    s.set(12, 2, IRON[3])
    s.rect(7, 10, 11, 9, LAMP_GLOW[0])
    s.rect(8, 11, 9, 7, LAMP_GLOW[1])
    s.rect(10, 12, 5, 5, LAMP_GLOW[2])
    for x in (7, 12, 17):
        s.vline(x, 10, 9, IRON[1])
    s.hline(6, 19, 13, IRON[1])
    s.hline(7, 20, 11, IRON[0])
    s.set(8, 11, (255, 252, 236))
    s.outline(OUTLINE)
    c.paste(s, 0, 0)
    c.save(path)
    g = Canvas(W + 36, H + 8)          # wider halo, centred on the lantern, and a pool below
    cx, cy = 12 + 18, 14
    for y in range(H):
        for x in range(W + 36):
            d = math.hypot(x - cx, y - cy) / 24
            if d < 1:
                a = 90 if d < 0.25 else 44 if d < 0.5 else 22 if d < 0.75 else 10
                g.set(x, y, (255, 196, 110, a))
    _halo(g, [(cx, base + 2, 26, 3.0)], strength=0.9)
    g.save(glow_path)


# ---------------------------------------------------------------------------- bench
def bench(path):
    W, H = 46, 32
    base = 27
    c = Canvas(W, H)
    soft_shadow(c, [(4, base - 3), (40, base - 3), (45, base + 2), (8, base + 2)], seed=7)
    s = Canvas(W, H)
    for y0 in (4, 9):                       # back slats
        s.rect(3, y0, 38, 3, WOOD[2])
        s.hline(3, y0, 38, WOOD[3])
        s.hline(3, y0 + 2, 38, WOOD[1])
    for x in (6, 37):                       # back posts
        s.rect(x, 3, 3, 13, IRON[1])
        s.vline(x, 3, 13, IRON[2])
    s.rect(2, 15, 40, 3, WOOD[2])           # seat, seen from above
    s.hline(2, 15, 40, WOOD[3])
    s.rect(2, 18, 40, 3, WOOD[2])
    s.hline(2, 18, 40, WOOD[3])
    s.hline(2, 17, 40, WOOD[1])
    s.rect(2, 21, 40, 2, WOOD[0])           # front edge in shade
    for x in (4, 38):                       # legs and armrests
        s.rect(x, 12, 3, 2, IRON[2])
        s.rect(x, 23, 3, base - 23, IRON[1])
        s.vline(x, 23, base - 23, IRON[2])
    shade_region(s, 4, 23, 41, 25, 0.7)
    for x in range(6, 38, 9):
        s.set(x, 16, WOOD[1])
    s.outline(OUTLINE)
    c.paste(s, 0, 0)
    c.save(path)


def build():
    os.makedirs(OUT, exist_ok=True)
    ground_atlas(os.path.join(OUT, "ground.png"))
    bakery(os.path.join(OUT, "bakery.png"), os.path.join(OUT, "bakery_glow.png"))
    tree(os.path.join(OUT, "tree.png"))
    tree(os.path.join(OUT, "cherry_tree.png"), BLOSSOM, (92, 40, 66))
    street_lamp(os.path.join(OUT, "street_lamp.png"), os.path.join(OUT, "street_lamp_glow.png"))
    bench(os.path.join(OUT, "bench.png"))


if __name__ == "__main__":
    build()
    print("Art test assets written to", OUT)
