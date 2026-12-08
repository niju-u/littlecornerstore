"""Visual quality benchmark (user direction 2026-12-07, step 7): one complete shop exterior
(Corner Stop), its interior, a road, trees, street lamps, flowers and a character, drawn to
match the user's reference sheets (docs/concept/style_guide_reference.webp,
town_map_reference*.webp).

Matching points taken from the reference:
- a warm, golden palette everywhere (even stone and asphalt lean warm);
- big rounded paving stones with dark grout; grass in saturated greens with flower clusters;
- dark outlines, a lit top-left and a shaded bottom-right on every object, cast shadows;
- Corner Stop: blue roof band, a white lit sign with red letters, a green canopy and a
  glass front showing a bright, colourful interior (brand rule: never green, orange and
  red stripes together, so the canopy is green with a white pinstripe);
- the interior: warm floor tiles, a stone back wall, wooden shelves crowded with colourful
  products, blue glass fridges, a wooden counter, a red rug, plants and a fruit crate.

Run from the project folder:  python tools/art/benchmark.py   (writes assets/art_test/bm_*.png)
"""
import math
import os
import random

from pixel import Canvas, hash2
import font
import art_test as at
from art_test import (OUTLINE, GRASS, STONE, LEAF, FLOWERS, PLANK, TRIM, SLATE, IRON, WOOD, BRASS,
                      GLASS_WARM, REFLECT, LAMP_GLOW, mix, darken, add, noise, shade_region, soft_shadow)

OUT = at.OUT

PAVE = [(110, 78, 64), (158, 120, 96), (190, 152, 122), (212, 178, 144), (232, 206, 172)]
GROUT = (96, 66, 56)
ASPHALT = [(70, 60, 60), (92, 80, 78), (108, 96, 92), (126, 114, 108)]
PAINT = (242, 226, 186)
SOIL = [(70, 44, 36), (96, 62, 46), (122, 84, 60)]
BLUE = [(26, 50, 112), (38, 74, 156), (58, 108, 200), (98, 150, 232), (156, 196, 246)]
GREEN = [(24, 92, 56), (34, 126, 72), (52, 160, 92), (108, 200, 128)]
SIGN_RED = [(150, 24, 32), (206, 38, 46)]
SIGN_WHITE = [(214, 214, 214), (240, 238, 232), (255, 254, 248)]
FLOOR = [(186, 150, 114), (214, 182, 142), (232, 206, 168), (244, 226, 192)]
WALL_STONE = [(170, 138, 112), (214, 188, 156), (232, 212, 180), (246, 232, 206)]
FRIDGE_GLOW = [(150, 190, 220), (196, 226, 244), (236, 248, 255)]
PRODUCT = [(214, 64, 60), (236, 140, 52), (246, 206, 80), (96, 176, 84), (70, 130, 210),
           (150, 96, 190), (236, 120, 160), (240, 238, 230), (60, 168, 170)]
FRUIT = [(206, 52, 44), (238, 130, 40), (120, 180, 60), (246, 196, 60)]


def _save(c, name):
    c.save(os.path.join(OUT, name))


# ---------------------------------------------------------------------------- ground tiles
def grass(variant):
    """Saturated grass: soft darker patches, tufts drawn as little dark 'v's with lit tips,
    and (variant 2) a small cluster of flowers."""
    c = Canvas(16, 16)
    for y in range(16):
        for x in range(16):
            n = noise((x + 3) // 5, (y + 1) // 4, 70 + variant) * 0.8 + noise(x, y, 71) * 0.2
            c.set(x, y, GRASS[1] if n < 0.22 else GRASS[2] if n < 0.88 else GRASS[3])
    rng = random.Random(500 + variant)
    for _ in range(5 if variant != 3 else 8):
        x, y = rng.randrange(16), rng.randrange(2, 15)
        c.set(x, y, GRASS[1])
        c.set((x + 2) % 16, y, GRASS[1])
        c.set((x + 1) % 16, y + 1, GRASS[0])
        c.set(x, y - 1, GRASS[3])
        c.set((x + 2) % 16, y - 1, GRASS[4])
    if variant == 2:
        for (fx, fy, k) in ((5, 6, 0), (7, 5, 2), (6, 8, 1)):
            c.set(fx, fy + 1, GRASS[0])
            c.set(fx, fy, FLOWERS[k])
            c.set(fx + 1, fy, darken(FLOWERS[k], 0.82))
            c.set(fx, fy - 1, at.mix(FLOWERS[k], (255, 255, 255), 0.4))
    return c


def flowerbed(variant):
    """Soil packed with leafy clumps and flowers in several colours."""
    c = Canvas(16, 16)
    c.rect(0, 0, 16, 16, SOIL[1])
    for y in range(16):
        for x in range(16):
            if noise(x, y, 80 + variant) > 0.7:
                c.set(x, y, SOIL[0])
    rng = random.Random(600 + variant)
    for _ in range(7):
        cx, cy = rng.randrange(1, 15), rng.randrange(2, 15)
        for dx, dy in ((0, 0), (-1, 0), (1, 0), (0, -1), (-1, 1), (1, 1), (0, 1)):
            c.set((cx + dx) % 16, (cy + dy) % 16, LEAF[2 if dy < 1 else 1])
        c.set(cx % 16, (cy - 1) % 16, LEAF[3])
    for _ in range(6):
        fx, fy = rng.randrange(1, 15), rng.randrange(1, 14)
        k = rng.randrange(4)
        col = FLOWERS[k]
        c.set(fx, fy, col)
        c.set(fx + 1, fy, darken(col, 0.8))
        c.set(fx, fy + 1, darken(col, 0.7))
        c.set(fx + 1, fy + 1, darken(col, 0.6))
        c.set(fx, fy - 1, mix(col, (255, 255, 255), 0.45))
    return c


FLAG = [(120, 88, 74), (170, 134, 112), (204, 170, 140), (226, 198, 166), (244, 226, 198)]
FLAG_GROUT = (112, 84, 74)


def paving(variant):
    """Plaza flagstones: big rounded stones (a seamless Voronoi with four stones a tile),
    lit on the upper-left rim and shaded on the lower-right, in warm grout."""
    rng = random.Random(300 + variant * 7)
    pts = [(gx * 8 + rng.uniform(1.5, 6.5), gy * 8 + rng.uniform(1.5, 6.5), rng.randrange(3))
           for gy in range(2) for gx in range(2)]
    tints = [(0, 0, 0), (10, 4, -6), (-8, -6, 2)]
    c = Canvas(16, 16)
    for y in range(16):
        for x in range(16):
            best = []
            for px, py, t in pts:
                for ox in (-16, 0, 16):
                    for oy in (-16, 0, 16):
                        dx, dy = x + 0.5 - (px + ox), y + 0.5 - (py + oy)
                        best.append((math.hypot(dx, dy), dx, dy, t))
            best.sort()
            d1, dx, dy, t = best[0]
            gap = best[1][0] - d1
            if gap < 1.1:
                c.set(x, y, FLAG_GROUT if gap > 0.5 else darken(FLAG_GROUT, 0.85))
                continue
            lit = -(dx * 0.6 + dy * 0.8) / max(0.5, d1 + gap * 0.5)
            k = 2
            if gap < 2.4 and lit > 0.2:
                k = 3
            elif gap < 2.4 and lit < -0.2:
                k = 1
            if k == 3 and lit > 0.55 and gap < 1.9:
                k = 4
            if k == 2 and hash2(x, y, 301 + variant) % 17 == 0:
                k = 1
            c.set(x, y, add(FLAG[k], tints[t]))
    return c


def road(kind):
    """Warm asphalt. kind: 0 plain, 1 centre dash, 2 curb above, 3 curb below, 4 crosswalk."""
    c = Canvas(16, 16)
    for y in range(16):
        for x in range(16):
            n = noise(x, y, 95 + kind)
            c.set(x, y, ASPHALT[2] if n < 0.75 else ASPHALT[1] if n < 0.92 else ASPHALT[3])
    if kind == 1:
        c.rect(3, 7, 10, 2, PAINT)
        c.hline(3, 9, 10, ASPHALT[0])
    if kind == 2:                           # curb along the top: lit stone top, face, shadow
        c.rect(0, 0, 16, 3, PAVE[4])
        c.hline(0, 0, 16, (246, 228, 196))
        c.rect(0, 3, 16, 2, PAVE[1])
        c.hline(0, 5, 16, ASPHALT[0])
        for x in range(0, 16, 8):
            c.vline(x, 0, 5, PAVE[0])
    if kind == 3:                           # curb along the bottom: its face catches no light
        c.hline(0, 13, 16, ASPHALT[0])
        c.rect(0, 14, 16, 2, PAVE[3])
        c.hline(0, 14, 16, PAVE[4])
    if kind == 4:
        for x in (1, 2, 3, 4, 5, 9, 10, 11, 12, 13):
            c.vline(x, 0, 16, PAINT)
        for x in (5, 13):
            c.vline(x, 0, 16, mix(PAINT, ASPHALT[2], 0.4))
    return c


def floor_tile(variant):
    """Warm 16 px floor tiles with a thin grout line and a bevel."""
    c = Canvas(16, 16)
    base = FLOOR[2] if variant == 0 else FLOOR[1]
    c.rect(0, 0, 16, 16, base)
    c.hline(0, 0, 16, FLOOR[0])
    c.vline(0, 0, 16, FLOOR[0])
    c.hline(1, 1, 15, FLOOR[3])
    c.vline(1, 1, 15, FLOOR[3])
    c.hline(1, 15, 15, darken(base, 0.9))
    c.vline(15, 1, 15, darken(base, 0.9))
    for y in range(2, 15):
        for x in range(2, 15):
            if hash2(x, y, 120 + variant) % 23 == 0:
                c.set(x, y, darken(base, 0.94))
    return c


def wall_tile(part):
    """Store back wall: 0 = dark cap, 1 = stone blocks, 2 = wooden wainscot with a green rail."""
    c = Canvas(16, 16)
    if part == 0:
        c.rect(0, 0, 16, 16, (56, 40, 36))
        c.hline(0, 15, 16, (84, 62, 50))
        return c
    if part == 1:
        for y in range(16):
            row = y // 8
            for x in range(16):
                bx = (x + (8 if row else 0)) % 16
                if y % 8 == 7 or bx == 15:
                    c.set(x, y, WALL_STONE[0])
                    continue
                tone = 2 if hash2((x + (8 if row else 0)) // 16, row, 130) % 2 else 1
                if y % 8 == 0 or bx == 0:
                    tone = 3
                if hash2(x, y, 131) % 13 == 0:
                    tone = max(1, tone - 1)
                c.set(x, y, WALL_STONE[tone])
        return c
    c.rect(0, 0, 16, 16, PLANK[2])
    for x in range(0, 16, 4):
        c.vline(x, 3, 13, PLANK[1])
        c.vline(x + 1, 3, 13, PLANK[3])
    c.rect(0, 0, 16, 3, GREEN[1])
    c.hline(0, 0, 16, GREEN[3])
    c.hline(0, 15, 16, PLANK[0])
    return c


WALL_BLOCK = [(84, 62, 58), (122, 94, 82), (150, 118, 100), (176, 144, 120)]


def retaining_wall(lower=False):
    """The face of a raised terrace, two tiles tall: a lit stone lip on the top tile,
    then courses of big stone blocks, darker toward the foot, where the ground below
    gets a soft shadow."""
    c = Canvas(16, 16)
    y0 = 0
    if not lower:
        c.rect(0, 0, 16, 4, PAVE[4])
        c.hline(0, 0, 16, (250, 236, 210))
        c.hline(0, 3, 16, PAVE[1])
        c.hline(0, 4, 16, WALL_BLOCK[0])
        y0 = 5
    for y in range(y0, 16):
        course = (y - y0) // 6 + (0 if not lower else 2)
        for x in range(16):
            bx = (x + (7 if course % 2 else 0)) % 12
            if (y - y0) % 6 == 5 or bx == 11:
                c.set(x, y, WALL_BLOCK[0])
                continue
            k = 3 if (y - y0) % 6 == 0 or bx == 0 else 2
            if hash2((x + (7 if course % 2 else 0)) // 12, course, 140) % 3 == 0:
                k -= 1
            if hash2(x, y, 141) % 9 == 0:
                k = max(1, k - 1)
            col = WALL_BLOCK[k]
            if lower:
                col = darken(col, 0.92 - y * 0.012)
            c.set(x, y, col)
    if lower:
        c.hline(0, 14, 16, WALL_BLOCK[0])
        c.hline(0, 15, 16, (60, 44, 44))
    return c


def steps(lower=False):
    """Stone steps down the terrace face (two tiles tall): treads lit on their noses,
    with dark risers, getting darker toward the foot."""
    c = Canvas(16, 16)
    for i in range(4):
        y = i * 4
        if lower:
            c.rect(0, y, 16, 4, darken(PAVE[2], 0.9))
            c.hline(0, y, 16, PAVE[3])
            c.hline(0, y + 3, 16, WALL_BLOCK[1])
            continue
        c.rect(0, y, 16, 4, PAVE[3] if i % 2 == 0 else PAVE[2])
        c.hline(0, y, 16, PAVE[4])
        c.hline(0, y + 3, 16, PAVE[1])
    return c


def ground_atlas():
    """bm_ground.png. Row 0: grass 0-3, flowerbed 4-5, paving 6-8. Row 1: road kinds 0-4.
    Row 2: floor 0-1, wall cap, stone wall, wainscot."""
    sheet = Canvas(16 * 10, 16 * 3)
    for v in range(4):
        sheet.paste(grass(v), v * 16, 0)
    for v in range(2):
        sheet.paste(flowerbed(v), (4 + v) * 16, 0)
    for v in range(3):
        sheet.paste(paving(v), (6 + v) * 16, 0)
    for k in range(5):
        sheet.paste(road(k), k * 16, 16)
    for v in range(2):
        sheet.paste(floor_tile(v), v * 16, 32)
    for p in range(3):
        sheet.paste(wall_tile(p), (2 + p) * 16, 32)
    sheet.paste(retaining_wall(), 5 * 16, 32)
    sheet.paste(steps(), 6 * 16, 32)
    sheet.paste(retaining_wall(True), 7 * 16, 32)
    sheet.paste(steps(True), 8 * 16, 32)
    _save(sheet, "bm_ground.png")


# ---------------------------------------------------------------------------- products
def _product_row(c, x0, x1, y_base, rng, height=6):
    """A crowded row of products standing on a shelf at y_base: boxes, bottles, bags and cans."""
    x = x0
    while x < x1 - 2:
        kind = rng.randrange(4)
        col = PRODUCT[rng.randrange(len(PRODUCT))]
        lit, dk = mix(col, (255, 255, 255), 0.35), darken(col, 0.62)
        if kind == 0 and x + 4 <= x1:          # box
            h = height - rng.randrange(2)
            c.rect(x, y_base - h, 4, h, col)
            c.vline(x, y_base - h, h, lit)
            c.hline(x, y_base - h, 4, lit)
            c.vline(x + 3, y_base - h, h, dk)
            c.set(x + 1, y_base - h + 2, (250, 250, 240))
            x += 5
        elif kind == 1:                        # bottle
            h = height
            c.rect(x, y_base - h + 2, 2, h - 2, col)
            c.set(x, y_base - h + 2, lit)
            c.set(x, y_base - h + 1, dk)
            c.set(x, y_base - h, (240, 240, 236))
            c.vline(x + 1, y_base - h + 3, h - 3, dk)
            x += 3
        elif kind == 2 and x + 5 <= x1:        # snack bag
            h = height - 1
            c.rect(x, y_base - h, 5, h, col)
            c.hline(x, y_base - h, 5, lit)
            c.set(x + 2, y_base - h + 2, PRODUCT[(PRODUCT.index(col) + 3) % len(PRODUCT)])
            c.set(x + 2, y_base - h + 3, PRODUCT[(PRODUCT.index(col) + 3) % len(PRODUCT)])
            c.vline(x + 4, y_base - h + 1, h - 1, dk)
            x += 6
        else:                                  # can
            c.rect(x, y_base - 4, 3, 4, col)
            c.hline(x, y_base - 4, 3, (220, 220, 220))
            c.vline(x + 2, y_base - 3, 3, dk)
            x += 4


# ---------------------------------------------------------------------------- Corner Stop exterior
def corner_stop():
    W, H = 236, 172
    x0, x1, base = 14, 206, 162
    c = Canvas(W, H)
    soft_shadow(c, [(x1 - 2, 24), (x1 + 22, 38), (x1 + 22, base + 8), (x0 + 16, base + 8), (x0 + 6, base), (x1, base)])
    b = Canvas(W, H)
    rng = random.Random(11)
    # flat roof seen from above, with a rooftop unit
    b.rect(x0 - 2, 4, x1 - x0 + 4, 12, (150, 140, 136))
    b.hline(x0 - 2, 4, x1 - x0 + 4, (184, 176, 170))
    for y in range(6, 16, 3):
        b.hline(x0, y, x1 - x0, (138, 128, 126))
    b.rect(x1 - 44, 0, 26, 10, (176, 176, 182))
    b.hline(x1 - 44, 0, 26, (214, 214, 220))
    b.vline(x1 - 19, 1, 9, (120, 120, 130))
    for x in range(x1 - 42, x1 - 22, 3):
        b.vline(x, 3, 5, (130, 130, 140))
    shade_region(b, x1 - 18, 4, x1 - 12, 14, 0.75)
    # blue roof band
    b.rect(x0 - 4, 16, x1 - x0 + 8, 16, BLUE[2])
    b.hline(x0 - 4, 16, x1 - x0 + 8, BLUE[4])
    b.hline(x0 - 4, 17, x1 - x0 + 8, BLUE[3])
    b.hline(x0 - 4, 30, x1 - x0 + 8, BLUE[1])
    b.hline(x0 - 4, 31, x1 - x0 + 8, BLUE[0])
    for x in range(x0, x1, 12):
        b.vline(x, 19, 10, BLUE[1])
    # the lit white sign with red letters
    text = "CORNER STOP"
    tw = font.text_width(text) * 2
    sw = tw + 24
    sx = (x0 + x1) // 2 - sw // 2
    b.rect(sx - 2, 34, sw + 4, 32, (176, 176, 176))
    b.rect(sx, 36, sw, 28, SIGN_WHITE[1])
    b.hline(sx, 36, sw, SIGN_WHITE[2])
    b.hline(sx, 63, sw, SIGN_WHITE[0])
    font.draw_text(b, sx + 13, 44, text, SIGN_RED[0], scale=2)
    font.draw_text(b, sx + 12, 43, text, SIGN_RED[1], scale=2)
    # facade beside the sign: white panels with blue edge
    for px0, px1 in ((x0, sx - 2), (sx + sw + 2, x1)):
        b.rect(px0, 32, px1 - px0, 36, (232, 228, 220))
        b.hline(px0, 32, px1 - px0, (250, 248, 242))
        b.vline(px1 - 1, 32, 36, (196, 192, 186))
    # poster boards on the side panels
    b.rect(x0 + 6, 38, 16, 22, (246, 206, 80))
    b.rect(x0 + 8, 41, 12, 5, SIGN_RED[1])
    b.hline(x0 + 8, 50, 12, (214, 64, 60))
    b.hline(x0 + 8, 54, 9, (70, 130, 210))
    b.rect(x1 - 22, 38, 16, 22, (98, 176, 230))
    b.rect(x1 - 20, 41, 12, 8, (250, 250, 250))
    b.set(x1 - 15, 44, SIGN_RED[1])
    b.hline(x1 - 20, 53, 12, (250, 250, 250))
    # green canopy with a white pinstripe, and its shadow on the glass
    b.rect(x0 - 3, 68, x1 - x0 + 6, 9, GREEN[2])
    b.hline(x0 - 3, 68, x1 - x0 + 6, GREEN[3])
    b.hline(x0 - 3, 72, x1 - x0 + 6, (246, 246, 240))
    b.hline(x0 - 3, 75, x1 - x0 + 6, GREEN[1])
    b.hline(x0 - 3, 76, x1 - x0 + 6, GREEN[0])
    # glass front showing the shop inside
    gy0, gy1 = 77, base - 10
    for y in range(gy0, gy1):
        t = (y - gy0) / (gy1 - gy0)
        b.hline(x0, y, x1 - x0, mix((255, 246, 214), (240, 214, 160), t))
    b.hline(x0, gy0, x1 - x0, darken(GREEN[0], 0.8))
    b.hline(x0, gy0 + 1, x1 - x0, (255, 250, 230))           # ceiling light strip
    for sy in (gy0 + 18, gy0 + 34, gy0 + 50):                  # shelves inside, crowded
        b.hline(x0 + 2, sy, x1 - x0 - 4, PLANK[2])
        b.hline(x0 + 2, sy + 1, x1 - x0 - 4, PLANK[0])
        _product_row(b, x0 + 3, x1 - 3, sy, rng, 7)
    fr0 = x1 - 46                                              # fridge glow at the right
    b.rect(fr0, gy0 + 6, 38, gy1 - gy0 - 12, FRIDGE_GLOW[1])
    for sy in range(gy0 + 16, gy1 - 6, 12):
        b.hline(fr0 + 1, sy, 36, (160, 190, 210))
        _product_row(b, fr0 + 2, fr0 + 37, sy, rng, 8)
    # frames: corner columns, mullions, the sliding doors
    cx = (x0 + x1) // 2
    for mx in (x0, x0 + 46, cx - 22, cx + 21, x1 - 48, x1 - 4):
        b.rect(mx, gy0, 4, gy1 - gy0, (220, 218, 214))
        b.vline(mx, gy0, gy1 - gy0, (250, 250, 248))
        b.vline(mx + 3, gy0, gy1 - gy0, (160, 156, 152))
    b.vline(cx, gy0 + 4, gy1 - gy0 - 4, (200, 198, 194))
    b.vline(cx - 1, gy0 + 4, gy1 - gy0 - 4, (240, 240, 236))
    b.rect(cx - 6, gy0 + 30, 2, 8, (150, 150, 150))
    b.rect(cx + 4, gy0 + 30, 2, 8, (150, 150, 150))
    b.rect(cx - 13, gy0 + 3, 26, 9, SIGN_RED[1])               # door sticker "OPEN"
    b.hline(cx - 13, gy0 + 3, 26, (236, 90, 90))
    font.draw_text(b, cx - 11, gy0 + 4, "OPEN", (255, 248, 230))
    # posters on the glass
    for px, col in ((x0 + 10, (214, 64, 60)), (x0 + 28, (246, 206, 80)), (x1 - 40, (70, 130, 210))):
        b.rect(px, gy0 + 52, 12, 16, col)
        b.rect(px + 2, gy0 + 55, 8, 4, (250, 248, 238))
        b.hline(px + 2, gy0 + 62, 8, darken(col, 0.6))
    # glass reflections
    for k in range(14):
        for (rx, ry) in ((x0 + 8, gy0 + 22), (cx + 28, gy0 + 22)):
            if 0 <= k:
                b.set(rx + k, ry + 14 - k, mix(b.get(rx + k, ry + 14 - k)[:3], (255, 255, 255), 0.55))
                b.set(rx + k + 2, ry + 14 - k, mix(b.get(rx + k + 2, ry + 14 - k)[:3], (255, 255, 255), 0.4))
    # base: dark tiled kick plate and a step
    b.rect(x0, gy1, x1 - x0, base - gy1, (92, 86, 92))
    b.hline(x0, gy1, x1 - x0, (130, 124, 128))
    for x in range(x0, x1, 8):
        b.vline(x, gy1 + 1, base - gy1 - 1, (74, 68, 74))
    b.rect(cx - 26, base - 4, 52, 4, PAVE[3])
    b.hline(cx - 26, base - 4, 52, PAVE[4])
    b.hline(cx - 26, base - 1, 52, PAVE[1])
    shade_region(b, x1 - 6, 32, x1, base - 4, 0.86)
    at.outline_dark(b)
    c.paste(b, 0, 0)
    _save(c, "bm_corner_stop.png")
    # glow: the whole glass front, the sign, and a pool of light on the paving
    g = Canvas(W, H + 16)
    for y in range(gy0, gy1):
        for x in range(x0 + 1, x1 - 1):
            p = b.get(x, y)
            if p[3] and sum(p[:3]) > 560:
                g.set(x, y, (255, 214, 140, 90))
    for y in range(36, 64):
        for x in range(sx, sx + sw):
            g.set(x, y, (255, 250, 230, 70))
    at._halo(g, [(cx, base + 8, 92, 4.0)], strength=1.0)
    at._halo(g, [(cx, 50, sw // 2 + 14, 1.6)], strength=0.6)
    g.save(os.path.join(OUT, "bm_corner_stop_glow.png"))


ROOF_LIFT = 44


def corner_stop_roof():
    """Gives Corner Stop the reference's depth (user, 2026-12-07: "make ours look more 3D"):
    the flat front gets a big blue hip roof seen from above, with lit left and front
    slopes, a shaded right slope, hip ridges, a flat deck with a rooftop unit, and an eave
    that throws a shadow onto the sign band. The front is moved down by ROOF_LIFT."""
    from PIL import Image
    x0, x1 = 14, 206
    old = Image.open(os.path.join(OUT, "bm_corner_stop.png"))
    W, H = old.width, old.height + ROOF_LIFT
    c = Canvas(W, H)
    # the taller building throws a longer shadow down and to the right
    soft_shadow(c, [(x1 + 4, 20), (x1 + 30, 40), (x1 + 30, H - 2), (x1, H - 8)], seed=31)
    c.img.alpha_composite(old, (0, ROOF_LIFT))
    c.px = c.img.load()
    r = Canvas(W, H)
    eave = ROOF_LIFT + 16
    dx0, dx1, dy0, dy1 = x0 + 30, x1 - 30, 4, 22
    outer = [(x0 - 1, 6), (x1 + 1, 6), (x1 + 7, eave), (x0 - 7, eave)]
    r.polygon(outer, BLUE[2])
    r.polygon([(x0 - 1, 6), (dx0, dy0), (dx0, dy1), (x0 - 7, eave)], BLUE[3])        # left slope, lit
    r.polygon([(x1 + 1, 6), (dx1, dy0), (dx1, dy1), (x1 + 7, eave)], BLUE[1])        # right slope, shade
    r.polygon([(dx0, dy1), (dx1, dy1), (x1 + 7, eave), (x0 - 7, eave)], BLUE[2])     # front slope
    for y in range(dy1 + 4, eave, 4):                                               # tile courses
        t = (y - dy1) / (eave - dy1)
        lx = round(dx0 + (x0 - 7 - dx0) * t)
        rx = round(dx1 + (x1 + 7 - dx1) * t)
        r.hline(lx + 1, y, rx - lx - 1, BLUE[1])
        r.hline(lx + 1, y + 1, rx - lx - 1, mix(BLUE[2], BLUE[3], 0.5))
    for y in range(8, eave, 4):
        t = (y - 6) / (eave - 6)
        lx = round(x0 - 1 + (x0 - 7 - (x0 - 1)) * t)
        hx = round(dx0 + (x0 - 7 - dx0) * min(1, max(0, (y - dy1) / (eave - dy1)))) if y > dy1 else dx0
        r.hline(lx + 1, y, max(0, hx - lx - 2), BLUE[2])
    for k in range(eave - dy1 + 1):                                                 # hip ridges
        t = k / (eave - dy1)
        r.set(round(dx0 + (x0 - 7 - dx0) * t), dy1 + k, BLUE[4])
        r.set(round(dx1 + (x1 + 7 - dx1) * t), dy1 + k, BLUE[3])
    # the flat deck and a rooftop unit
    r.rect(dx0, dy0, dx1 - dx0, dy1 - dy0, (156, 150, 150))
    r.hline(dx0, dy0, dx1 - dx0, (196, 190, 188))
    r.hline(dx0, dy1 - 1, dx1 - dx0, (120, 114, 116))
    r.rect(dx1 - 40, dy0 + 3, 24, 11, (186, 188, 196))
    r.hline(dx1 - 40, dy0 + 3, 24, (226, 228, 234))
    for x in range(dx1 - 38, dx1 - 18, 3):
        r.vline(x, dy0 + 6, 6, (130, 132, 142))
    r.rect(dx1 - 16, dy0 + 6, 6, 8, (96, 96, 108))
    r.rect(dx0 + 10, dy0 + 6, 10, 8, (176, 170, 166))
    r.hline(dx0 + 10, dy0 + 6, 10, (210, 206, 200))
    # eave edge: a white gutter line, and its shadow on the blue band below
    r.hline(x0 - 7, eave, x1 - x0 + 14, (236, 238, 244))
    r.hline(x0 - 7, eave + 1, x1 - x0 + 14, BLUE[0])
    r.outline(OUTLINE)
    c.paste(r, 0, 0)
    for y in range(eave + 2, eave + 6):
        for x in range(x0 - 4, x1 + 4):
            p = c.get(x, y)
            if p[3]:
                c.set(x, y, darken(p[:3], 0.72 + (y - eave - 2) * 0.07))
    _save(c, "bm_corner_stop.png")
    g = Image.open(os.path.join(OUT, "bm_corner_stop_glow.png"))
    g2 = Image.new("RGBA", (g.width, g.height + ROOF_LIFT), (0, 0, 0, 0))
    g2.alpha_composite(g, (0, ROOF_LIFT))
    g2.save(os.path.join(OUT, "bm_corner_stop_glow.png"))


# ---------------------------------------------------------------------------- street props
def planter():
    """A wooden planter box overflowing with flowers."""
    c = Canvas(36, 26)
    soft_shadow(c, [(3, 21), (33, 21), (36, 25), (6, 25)], seed=12)
    p = Canvas(36, 26)
    p.rect(2, 12, 30, 10, PLANK[2])
    p.hline(2, 12, 30, PLANK[4])
    p.hline(2, 16, 30, PLANK[1])
    p.hline(2, 21, 30, PLANK[0])
    p.vline(2, 12, 10, PLANK[3])
    p.vline(31, 12, 10, PLANK[1])
    rng = random.Random(13)
    for x in range(1, 33):
        h = 4 + rng.randrange(4)
        for y in range(12 - h, 13):
            p.set(x, y, LEAF[3] if y < 14 - h else LEAF[2] if (x + y) % 3 else LEAF[1])
    for _ in range(14):
        fx, fy = rng.randrange(2, 31), rng.randrange(4, 11)
        col = FLOWERS[rng.randrange(4)]
        p.set(fx, fy, col)
        p.set(fx + 1, fy, darken(col, 0.8))
        p.set(fx, fy + 1, darken(col, 0.7))
        p.set(fx, fy - 1, mix(col, (255, 255, 255), 0.45))
    p.outline(OUTLINE)
    c.paste(p, 0, 0)
    _save(c, "bm_planter.png")


def fence():
    """A 32 px run of low wooden fence (post, two rails, pickets)."""
    c = Canvas(32, 22)
    soft_shadow(c, [(0, 18), (32, 18), (34, 21), (2, 21)], seed=14)
    f = Canvas(32, 22)
    for x in range(1, 32, 5):
        f.rect(x, 6, 3, 13, WOOD[2])
        f.vline(x, 6, 13, WOOD[3])
        f.vline(x + 2, 6, 13, WOOD[0])
        f.set(x + 1, 5, WOOD[3])
    for y in (9, 14):
        f.rect(0, y, 32, 2, WOOD[1])
        f.hline(0, y, 32, WOOD[3])
    f.outline(OUTLINE)
    c.paste(f, 0, 0)
    _save(c, "bm_fence.png")


def bush():
    """A rounded, uneven bush with flowers."""
    c = Canvas(30, 26)
    soft_shadow(c, [(4, 20), (26, 19), (30, 24), (8, 25)], seed=15)
    b = Canvas(30, 26)
    for cx, cy, r in ((10, 14, 8), (19, 13, 9), (14, 9, 7), (22, 17, 6)):
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                nx, ny = (x - cx) / r, (y - cy) / r
                if nx * nx + ny * ny > 1 - (hash2(x, y, 16) % 10) / 60:
                    continue
                lum = -(nx * -0.6 + ny * -0.8) * 0.6 + (1 - nx * nx - ny * ny) ** 0.5 * 0.3
                k = 4 if lum > 0.55 else 3 if lum > 0.25 else 2 if lum > -0.1 else 1
                b.set(x, y, LEAF[k])
    rng = random.Random(17)
    for _ in range(6):
        fx, fy = rng.randrange(6, 26), rng.randrange(6, 18)
        if b.get(fx, fy)[3]:
            b.set(fx, fy, FLOWERS[0])
            b.set(fx + 1, fy, darken(FLOWERS[0], 0.8))
    b.outline(at.LEAF_OUTLINE)
    c.paste(b, 0, 0)
    _save(c, "bm_bush.png")


# ---------------------------------------------------------------------------- interior furniture
def shelf_unit():
    """A wooden gondola shelf, three shelves crowded with products."""
    W, H = 52, 46
    c = Canvas(W, H)
    soft_shadow(c, [(4, 41), (48, 41), (52, 45), (8, 45)], seed=20)
    s = Canvas(W, H)
    rng = random.Random(21)
    s.rect(2, 4, 46, 38, PLANK[0])                 # back panel
    s.rect(2, 2, 46, 3, PLANK[3])                  # top board, lit
    s.hline(2, 2, 46, PLANK[4])
    for sy in (16, 28, 40):
        _product_row(s, 4, 46, sy - 1, rng, 8)
        s.rect(2, sy - 1, 46, 3, PLANK[2])
        s.hline(2, sy - 1, 46, PLANK[3])
        s.hline(2, sy + 1, 46, PLANK[1])
        for tx in range(6, 46, 8):                 # price tags
            s.set(tx, sy, (250, 248, 236))
    s.vline(2, 2, 40, PLANK[3])
    s.vline(3, 4, 38, PLANK[2])
    s.vline(47, 2, 40, PLANK[1])
    s.vline(46, 4, 38, PLANK[1])
    s.outline(OUTLINE)
    c.paste(s, 0, 0)
    _save(c, "bm_shelf.png")


def fridge():
    """A blue glass-door drinks fridge with a lit header and rows of bottles."""
    W, H = 36, 60
    c = Canvas(W, H)
    soft_shadow(c, [(2, 55), (32, 55), (36, 59), (6, 59)], seed=22)
    f = Canvas(W, H)
    rng = random.Random(23)
    f.rect(1, 1, 32, 56, BLUE[1])
    f.vline(1, 1, 56, BLUE[3])
    f.hline(1, 1, 32, BLUE[3])
    f.vline(32, 1, 56, BLUE[0])
    f.rect(3, 3, 28, 6, SIGN_WHITE[1])             # lit header panel
    f.hline(3, 3, 28, SIGN_WHITE[2])
    font.draw_text(f, 6, 3, "COLD", (60, 120, 200))
    f.rect(3, 11, 28, 42, FRIDGE_GLOW[1])
    for sy in (21, 31, 41, 51):
        _product_row(f, 4, 30, sy, rng, 8)
        f.hline(3, sy + 1, 28, (150, 180, 200))
    f.vline(16, 11, 42, BLUE[2])                   # two doors
    f.vline(17, 11, 42, BLUE[0])
    f.rect(14, 26, 1, 8, (230, 230, 236))
    f.rect(19, 26, 1, 8, (230, 230, 236))
    for k in range(10):
        f.set(5 + k, 22 - k, mix(f.get(5 + k, 22 - k)[:3], (255, 255, 255), 0.6))
        f.set(20 + k, 30 - k, mix(f.get(20 + k, 30 - k)[:3], (255, 255, 255), 0.5))
    f.rect(1, 53, 32, 4, BLUE[0])
    f.outline(OUTLINE)
    c.paste(f, 0, 0)
    _save(c, "bm_fridge.png")
    g = Canvas(W, H)
    for y in range(11, 53):
        for x in range(3, 31):
            g.set(x, y, (200, 230, 255, 46))
    g.save(os.path.join(OUT, "bm_fridge_glow.png"))


def counter():
    """The wooden checkout counter with a register, a card terminal and a gum rack."""
    W, H = 84, 46
    c = Canvas(W, H)
    soft_shadow(c, [(2, 40), (78, 40), (84, 45), (8, 45)], seed=24)
    k = Canvas(W, H)
    k.rect(2, 18, 76, 6, TRIM[2])                   # counter top, seen from above
    k.hline(2, 18, 76, (252, 246, 230))
    k.hline(2, 23, 76, TRIM[0])
    k.rect(2, 24, 76, 17, PLANK[2])                 # front panel
    for x in range(2, 78, 6):
        k.vline(x, 25, 16, PLANK[1])
        k.vline(x + 1, 25, 16, PLANK[3])
    k.rect(2, 28, 76, 3, GREEN[2])                  # brand rail
    k.hline(2, 28, 76, GREEN[3])
    k.hline(2, 40, 76, PLANK[0])
    # register
    k.rect(46, 6, 22, 14, (74, 74, 84))
    k.hline(46, 6, 22, (120, 120, 132))
    k.rect(49, 8, 14, 6, (90, 200, 160))
    k.hline(49, 8, 14, (160, 236, 200))
    k.rect(47, 15, 20, 4, (110, 110, 120))
    for x in range(49, 65, 3):
        k.set(x, 16, (230, 230, 236))
    # card terminal and a little gum rack
    k.rect(36, 12, 6, 8, (50, 50, 58))
    k.rect(37, 13, 4, 3, (120, 200, 240))
    k.rect(8, 10, 16, 9, PLANK[1])
    _product_row(k, 9, 23, 18, random.Random(25), 6)
    k.outline(OUTLINE)
    c.paste(k, 0, 0)
    _save(c, "bm_counter.png")


def fruit_crate():
    W, H = 40, 30
    c = Canvas(W, H)
    soft_shadow(c, [(3, 25), (36, 25), (40, 29), (7, 29)], seed=26)
    k = Canvas(W, H)
    rng = random.Random(27)
    for _ in range(26):
        fx, fy = rng.randrange(5, 34), rng.randrange(6, 13)
        col = FRUIT[rng.randrange(4)]
        k.ellipse(fx - 2, fy - 2, fx + 2, fy + 2, darken(col, 0.75))
        k.ellipse(fx - 2, fy - 2, fx + 1, fy + 1, col)
        k.set(fx - 1, fy - 1, mix(col, (255, 255, 255), 0.5))
    k.rect(2, 12, 36, 13, PLANK[2])
    for y in (12, 18):
        k.hline(2, y, 36, PLANK[4])
        k.hline(2, y + 5, 36, PLANK[0])
    k.vline(2, 12, 13, PLANK[3])
    k.vline(37, 12, 13, PLANK[0])
    k.outline(OUTLINE)
    c.paste(k, 0, 0)
    _save(c, "bm_fruit_crate.png")


def potted_plant():
    W, H = 22, 34
    c = Canvas(W, H)
    soft_shadow(c, [(4, 30), (18, 30), (21, 33), (7, 33)], seed=28)
    p = Canvas(W, H)
    p.polygon([(5, 22), (17, 22), (15, 31), (7, 31)], (176, 92, 60))
    p.hline(5, 22, 13, (210, 128, 86))
    p.vline(16, 23, 8, (128, 64, 44))
    for a in range(0, 360, 30):
        r = math.radians(a)
        for d in range(2, 11):
            x = round(11 + math.cos(r) * d * 0.9)
            y = round(15 + math.sin(r) * d * 0.7 - (d * 0.4 if math.sin(r) < 0.3 else 0))
            p.set(x, y, LEAF[3] if math.cos(r) < 0 and math.sin(r) < 0 else LEAF[2] if d < 7 else LEAF[1])
    p.outline(OUTLINE)
    c.paste(p, 0, 0)
    _save(c, "bm_plant.png")


def rug():
    c = Canvas(48, 26)
    c.rect(0, 0, 48, 26, (150, 40, 40))
    c.rect(2, 2, 44, 22, (186, 58, 52))
    c.rect(4, 4, 40, 18, (166, 46, 44))
    for x in range(0, 48, 3):
        c.set(x, 0, (232, 196, 120))
        c.set(x, 25, (232, 196, 120))
    c.polygon([(24, 7), (31, 13), (24, 19), (17, 13)], (232, 176, 92))
    c.polygon([(24, 10), (28, 13), (24, 16), (20, 13)], (246, 214, 140))
    _save(c, "bm_rug.png")


def wall_clock():
    c = Canvas(16, 16)
    c.ellipse(0, 0, 15, 15, PLANK[1])
    c.ellipse(2, 2, 13, 13, (248, 244, 230))
    c.vline(7, 4, 4, (40, 30, 30))
    c.hline(8, 8, 3, (40, 30, 30))
    c.set(4, 4, (255, 255, 255))
    c.outline(OUTLINE)
    _save(c, "bm_clock.png")


def poster():
    c = Canvas(24, 26)
    c.rect(1, 1, 22, 24, (246, 236, 210))
    c.rect(2, 3, 20, 9, SIGN_RED[1])
    font.draw_text(c, 3, 4, "NEW", (255, 246, 220))
    c.ellipse(7, 13, 16, 22, (236, 140, 52))
    c.ellipse(8, 14, 12, 17, (250, 190, 110))
    c.outline(OUTLINE)
    _save(c, "bm_poster.png")


WATER = [(36, 84, 140), (52, 118, 180), (84, 160, 214), (150, 206, 240), (232, 248, 255)]


def fountain():
    """The town-square fountain: a round stone basin seen from above at a slant, rippling
    blue water, a fluted pillar with a small bowl, and water spilling from the top."""
    W, H = 76, 62
    c = Canvas(W, H)
    soft_shadow(c, [(8, 48), (68, 48), (76, 56), (64, 61), (14, 61), (4, 54)], seed=40)
    f = Canvas(W, H)
    cx, cy, rx, ry = 37, 42, 33, 14
    # basin rim (outer ellipse), its front face, then the water inside
    for y in range(cy - ry, cy + ry + 8):
        for x in range(cx - rx, cx + rx + 1):
            nx = (x - cx) / rx
            top = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
            face = ((x - cx) / rx) ** 2 + ((y - cy - 7) / ry) ** 2
            if top <= 1:
                inner = ((x - cx) / (rx - 4)) ** 2 + ((y - cy) / (ry - 3)) ** 2
                if inner <= 1:
                    d = (y - (cy - ry + 3)) / (2 * ry)
                    k = 3 if d < 0.25 else 2 if d < 0.7 else 1
                    if hash2(x // 3, y, 41) % 7 == 0:
                        k = min(4, k + 1)
                    f.set(x, y, WATER[k])
                else:
                    lit = -nx * 0.5 - (y - cy) / ry * 0.9
                    f.set(x, y, FLAG[4] if lit > 0.5 else FLAG[3] if lit > -0.3 else FLAG[2])
            elif face <= 1 and y > cy:
                k = 2 if nx < 0.2 else 1
                if (x + (y // 3) * 3) % 7 == 0 or y % 3 == 0 and hash2(x, y, 42) % 3 == 0:
                    k -= 1
                f.set(x, y, FLAG[max(0, k)])
    # ripples around the pillar
    for r in (8, 13, 19):
        for a in range(0, 360, 6):
            import math as _m
            x = round(cx + _m.cos(_m.radians(a)) * r)
            y = round(cy + 1 + _m.sin(_m.radians(a)) * r * 0.42)
            p = f.get(x, y)
            if p[3] and p[:3] in [tuple(w) for w in WATER[1:4]] and a % 18 < 12:
                f.set(x, y, WATER[4] if a > 180 else WATER[3])
    # pillar and the upper bowl
    f.rect(cx - 4, 16, 8, 26, FLAG[2])
    f.vline(cx - 4, 16, 26, FLAG[4])
    f.vline(cx - 3, 16, 26, FLAG[3])
    f.vline(cx + 3, 16, 26, FLAG[1])
    f.vline(cx, 18, 22, FLAG[1])
    for y in range(12, 19):
        w = 13 - abs(y - 14) * 2 if y > 14 else 13
        for x in range(cx - w, cx + w + 1):
            f.set(x, y, FLAG[3] if y < 14 else FLAG[2] if x < cx + 4 else FLAG[1])
    for x in range(cx - 10, cx + 11):
        f.set(x, 12, WATER[3])
        f.set(x, 13, WATER[2])
    # spray from the top and falling sheets
    for y in range(2, 12):
        f.set(cx, y, WATER[4] if y % 3 else WATER[3])
        f.set(cx - 1, y + 1, WATER[3])
    for k, (sx, ex) in enumerate(((cx - 12, cx - 18), (cx + 12, cx + 18))):
        for y in range(14, 32):
            t = (y - 14) / 18
            x = round(sx + (ex - sx) * t ** 0.6)
            f.set(x, y, WATER[4] if y % 4 else WATER[3])
            f.set(x + (1 if k else -1), y, WATER[3])
    for x in range(cx - 2, cx + 3):
        f.set(x, 1, WATER[4])
    f.outline(OUTLINE)
    c.paste(f, 0, 0)
    _save(c, "bm_fountain.png")


def build():
    os.makedirs(OUT, exist_ok=True)
    ground_atlas()
    corner_stop()
    corner_stop_roof()
    planter()
    fence()
    bush()
    shelf_unit()
    fridge()
    counter()
    fruit_crate()
    potted_plant()
    rug()
    wall_clock()
    poster()
    fountain()


if __name__ == "__main__":
    at.build()
    build()
    print("Benchmark assets written to", OUT)
