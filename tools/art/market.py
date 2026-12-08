"""Market Street art in the approved style (user, 2026-12-07: "Yes, redraw Market").

Every shop has its own architecture, as ART_GUIDE.md asks: its own roof shape and colour,
wall material, shopfront, awning and sign. They share the master reference's depth cues:
deep roofs seen from above with eaves that shade the wall, framed windows with lit
interiors and reflections, stone foundations and steps, and a soft cast shadow to the
lower right (light from the upper left).

Output (assets/environments/market/), one PNG per building. Each building's sprite has its
walls starting at x = WALL_X; SPECS below gives the anchor (the door's centre) and the
base line, which tools/make_market_scenes.py uses for the scenes.

Run:  python tools/art/market.py
"""
import math
import os
import random

from pixel import Canvas, hash2
import font
import art_test as at
from art_test import (PLANK, TAN, TRIM, BRICK, STONE, SLATE, ROOF, IRON, BRASS, DOOR, WOOD,
                      GLASS_WARM, REFLECT, LAMP_GLOW, LEAF, FLOWERS, BLOSSOM, AWNING_RED,
                      AWNING_CREAM, BREAD, mix, darken, shade_region, soft_shadow, _planks,
                      _lit_window, _brick_wall, _plaster_wall, _beam, _timber)
from central import _roof, _eave, _foundation, _steps, _door, _lantern, GREEN_ROOF

OUT = os.path.join(at.ROOT, "assets", "environments", "market")
WALL_X = 16

PINK = [(150, 72, 96), (196, 106, 130), (228, 150, 168), (246, 192, 202), (255, 224, 230)]
PLUM_ROOF = [(48, 30, 50), (70, 44, 70), (94, 60, 92), (122, 84, 118), (156, 118, 150)]
TEAL = [(26, 62, 66), (36, 86, 88), (52, 114, 112), (82, 148, 140), (128, 184, 170)]
NAVY = [(28, 28, 54), (40, 42, 78), (56, 60, 106), (82, 88, 138), (118, 126, 174)]
NAVY_ROOF = [(28, 32, 54), (38, 44, 72), (52, 60, 94), (72, 82, 120), (102, 114, 152)]
STUCCO = [(198, 142, 104), (224, 172, 130), (240, 198, 156), (250, 222, 186)]
METAL = [(66, 74, 86), (92, 102, 114), (120, 130, 140), (154, 162, 170), (194, 200, 206)]
BLOCK = [(118, 114, 108), (148, 144, 136), (174, 170, 160), (202, 198, 188)]
WHITE = [(170, 168, 160), (204, 202, 194), (230, 228, 220), (248, 246, 240)]
SHINGLE = [(62, 38, 30), (90, 56, 40), (120, 78, 52), (154, 106, 70), (188, 140, 96)]
SAGE = [(52, 86, 62), (72, 114, 80), (98, 144, 100), (140, 180, 130)]
GREEN_STRIPE = [(40, 92, 64), (56, 120, 82), (80, 150, 104)]
PINK_STRIPE = [(168, 80, 108), (210, 116, 142), (236, 156, 176)]
TEAL_STRIPE = [(30, 82, 84), (44, 108, 106), (66, 136, 128)]
NIGHT = [(26, 20, 44), (40, 30, 66), (60, 44, 92)]
NEON = [(90, 230, 240), (250, 110, 200), (255, 220, 90), (150, 120, 255)]

# name: (anchor_x, base) in sprite pixels; the door's centre stands on the base line.
SPECS = {}


# ------------------------------------------------------------------------- helpers
def _new(W, H, x1, base, roof_top, seed):
    c = Canvas(W, H)
    soft_shadow(c, [(x1 - 2, roof_top + 30), (x1 + 20, roof_top + 44), (x1 + 20, base + 8),
                    (WALL_X + 16, base + 8), (WALL_X + 4, base), (x1, base)], seed=seed)
    return c, Canvas(W, H)


WALLS = {}


def _finish(c, b, name, anchor, base, walls=None):
    WALLS[name] = walls
    at.outline_dark(b)
    c.paste(b, 0, 0)
    c.save(os.path.join(OUT, name + ".png"))
    SPECS[name] = (anchor, base)


def _hip(b, ramp, top, eave, x0, x1, inset=24, over=8, seed=0):
    _roof(ramp, b, top, eave, x0 + inset, x1 - inset, x0 - over, x1 + over, seed=seed)
    _eave(b, x0 - over, x1 + over, eave, ramp)
    shade_region(b, x0, eave + 4, x1, eave + 10, 0.62)


def _gable(b, ramp, wall, cx, top, bottom, half, verge=5):
    """A front gable: the triangular wall face, then the roof's edge boards over it."""
    for y in range(top + verge, bottom):
        h = round((y - top) / (bottom - top) * (half - verge))
        for x in range(cx - h, cx + h + 1):
            b.set(x, y, wall[2] if (y - top) % 4 else wall[3])
    for k in range(verge):
        for y in range(top + k, bottom + 1):
            h = round((y - top) / (bottom - top) * half)
            b.set(cx - h + k, y, ramp[4] if k == 0 else ramp[2] if k < 3 else ramp[1])
            b.set(cx + h - k, y, ramp[3] if k == 0 else ramp[1] if k < 3 else ramp[0])
    b.set(cx, top - 1, ramp[4])
    shade_region(b, cx - half + verge + 1, bottom - 1, cx + half - verge, bottom + 5, 0.7)


def _awning(b, x0, x1, y0, y1, a, c2=AWNING_CREAM, stripe=7, scallop=True):
    for y in range(y0, y1):
        t = (y - y0) / max(1, y1 - y0)
        for x in range(x0, x1):
            ramp = a if ((x - x0) // stripe) % 2 == 0 else c2
            b.set(x, y, ramp[0 if t < 0.2 else 1 if t < 0.6 else 2])
    b.hline(x0, y0, x1 - x0, darken(a[0], 0.8))
    if scallop:
        for x in range(x0, x1):
            ramp = a if ((x - x0) // stripe) % 2 == 0 else c2
            ph = (x - x0) % stripe
            if 0 < ph < stripe - 1:
                b.set(x, y1, ramp[1])
            if 1 < ph < stripe - 2:
                b.set(x, y1 + 1, ramp[0])
    shade_region(b, x0, y1 + 2, x1, y1 + 6, 0.66)


def _sign(b, cx, y, text, board, ink, frame=None, pad=5, h=13):
    tw = font.text_width(text)
    x = cx - tw // 2 - pad
    frame = frame or darken(board, 0.55)
    shade_region(b, x + 2, y + 2, x + tw + 2 * pad + 2, y + h + 2, 0.65)
    b.rect(x, y, tw + 2 * pad, h, frame)
    b.rect(x + 1, y + 1, tw + 2 * pad - 2, h - 2, board)
    b.hline(x + 1, y + 1, tw + 2 * pad - 2, mix(board, (255, 255, 255), 0.3))
    b.hline(x + 1, y + h - 2, tw + 2 * pad - 2, darken(board, 0.8))
    font.draw_text(b, cx - tw // 2, y + (h - 7) // 2, text, ink)
    return x, x + tw + 2 * pad


def _glass(b, x, y, w, h, top=GLASS_WARM[3], bottom=GLASS_WARM[1]):
    for yy in range(h):
        b.hline(x, y + yy, w, mix(top, bottom, yy / max(1, h - 1)))


def _reflect(b, x, y, w, h):
    for k in range(min(h, 10)):
        if x + 3 + k < x + w:
            b.set(x + 3 + k, y + 9 - k, REFLECT) if 9 - k < h else None
        if x + 6 + k < x + w and 9 - k < h:
            b.set(x + 6 + k, y + 9 - k, mix(REFLECT, GLASS_WARM[3], 0.4))


def _frame(b, x, y, w, h, ramp=TRIM, mullions=1):
    b.rect(x - 3, y - 3, w + 6, h + 6, ramp[1])
    b.hline(x - 3, y - 3, w + 6, ramp[2])
    b.vline(x - 3, y - 3, h + 6, ramp[2])
    b.vline(x + w + 2, y - 3, h + 6, ramp[0])
    b.hline(x - 3, y + h + 2, w + 6, ramp[0])


def _mullions(b, x, y, w, h, n, col):
    for i in range(1, n + 1):
        b.vline(x + round(w * i / (n + 1)), y, h, col)


def _sill(b, x, y, w):
    b.rect(x - 4, y, w + 8, 3, STONE[3])
    b.hline(x - 4, y + 2, w + 8, STONE[1])


def _shop_door(b, cx, top, bottom, ramp=DOOR, glass=True, w=20):
    x0 = cx - w // 2
    b.rect(x0 - 3, top - 3, w + 6, bottom - top + 3, TRIM[1])
    b.hline(x0 - 3, top - 3, w + 6, TRIM[2])
    b.vline(x0 + w + 2, top - 3, bottom - top + 3, TRIM[0])
    b.rect(x0, top, w, bottom - top, ramp[2])
    b.vline(x0, top, bottom - top, ramp[0])
    b.hline(x0, top, w, ramp[0])
    b.vline(x0 + w - 1, top, bottom - top, ramp[1])
    if glass:
        _glass(b, x0 + 3, top + 3, w - 6, min(14, bottom - top - 12))
        b.set(x0 + 4, top + 4, REFLECT)
    b.rect(x0 + w - 5, top + 16, 2, 3, BRASS[1])


def _planter_row(b, x0, x1, base, seed):
    b.rect(x0, base - 3, x1 - x0, 5, STONE[2])
    b.hline(x0, base - 3, x1 - x0, STONE[4])
    b.hline(x0, base + 1, x1 - x0, STONE[0])
    for x in range(x0, x1):
        hgt = 4 + hash2(x // 2, 0, seed) % 3
        for y in range(base - 3 - hgt, base - 3):
            k = 3 if y < base - 1 - hgt else 2 if (x + y) % 3 else 1
            b.set(x, y, LEAF[k])
        if hash2(x, 1, seed + 1) % 4 == 0:
            b.set(x, base - 2 - hgt, FLOWERS[hash2(x, 2, seed + 2) % 4])


def _pot(b, x, base, flower=0, h=7):
    b.rect(x, base - h, 8, h, (176, 92, 60))
    b.hline(x, base - h, 8, (214, 128, 86))
    b.vline(x + 7, base - h, h, (130, 64, 44))
    for k in range(10):
        b.set(x - 1 + k, base - h - 1 - (k % 3 == 1), LEAF[2 + k % 2])
    for k in (1, 4, 7):
        b.set(x + k, base - h - 3, FLOWERS[(flower + k) % 4])


# ------------------------------------------------------------------------- window contents
def _flowers_in(b, x, y, w, h, rng):
    for bx in range(x + 1, x + w - 4, 5):
        by = y + h - 5
        b.rect(bx, by, 4, 5, METAL[2])
        b.hline(bx, by, 4, METAL[4])
        for k in range(6):
            fx, fy = bx + rng.randrange(-1, 5), by - 1 - rng.randrange(0, 7)
            b.set(fx, fy + 1, LEAF[2])
            b.set(fx, fy, FLOWERS[rng.randrange(4)] if k % 2 else BLOSSOM[rng.randrange(2, 5)])


def _cups_in(b, x, y, w, h, rng):
    for sy in (y + h // 2 - 1, y + h - 3):
        b.hline(x, sy, w, WOOD[1])
        b.hline(x, sy + 1, w, WOOD[0])
        for cx in range(x + 2, x + w - 3, 5):
            col = [(240, 236, 226), (120, 168, 176), (214, 120, 96)][rng.randrange(3)]
            b.rect(cx, sy - 3, 3, 3, col)
            b.set(cx + 3, sy - 2, darken(col, 0.8))
            b.set(cx, sy - 3, mix(col, (255, 255, 255), 0.4))


def _books_in(b, x, y, w, h, rng):
    cols = [(150, 56, 56), (58, 92, 140), (64, 120, 80), (196, 156, 70), (120, 70, 120), (220, 206, 180), (60, 60, 70)]
    shelves = [y + 2 + i * 8 for i in range(max(1, (h - 2) // 8))]
    for sy in shelves:
        bx = x + 1
        while bx < x + w - 2:
            bw = 2 if rng.random() < 0.8 else 3
            bh = rng.randrange(5, 8)
            col = cols[rng.randrange(len(cols))]
            b.rect(bx, sy + 7 - bh, bw, bh, col)
            b.vline(bx, sy + 7 - bh, bh, mix(col, (255, 255, 255), 0.25))
            bx += bw
        b.hline(x, sy + 7, w, WOOD[0])


def _dresses_in(b, x, y, w, h, rng):
    cols = [PINK, [(110, 90, 160), (150, 126, 200), (190, 170, 230)], [(200, 150, 60), (236, 196, 96), (250, 226, 150)]]
    n = max(1, w // 12)
    for i in range(n):
        cx = x + round((i + 0.5) * w / n)
        ramp = cols[i % 3]
        b.ellipse(cx - 2, y + 3, cx + 2, y + 7, (236, 214, 196))
        for k in range(h - 12):
            half = 2 + k // 3
            for xx in range(cx - half, cx + half + 1):
                b.set(xx, y + 8 + k, ramp[2] if xx < cx else ramp[1])
        b.vline(cx, y + h - 4, 4, IRON[2])


def _guitars_in(b, x, y, w, h, rng):
    for i, gx in enumerate(range(x + 6, x + w - 4, 11)):
        col = [(176, 96, 46), (60, 40, 34), (214, 70, 60)][i % 3]
        by = y + h - 9
        b.ellipse(gx - 4, by, gx + 4, by + 7, col)
        b.ellipse(gx - 3, by - 4, gx + 3, by + 1, col)
        b.set(gx, by + 3, (30, 22, 20))
        b.vline(gx, y + 2, by - y - 3, WOOD[0])
        b.rect(gx - 1, y + 1, 3, 2, WOOD[0])
        b.set(gx - 2, by - 2, mix(col, (255, 255, 255), 0.4))


def _arcade_in(b, x, y, w, h, rng):
    _glass(b, x, y, w, h, NIGHT[2], NIGHT[0])
    for i, cx in enumerate(range(x + 3, x + w - 8, 11)):
        b.rect(cx, y + 4, 8, h - 4, (34, 30, 52))
        b.rect(cx + 1, y + 6, 6, 5, NEON[i % 4])
        b.set(cx + 2, y + 7, (255, 255, 255))
        b.hline(cx, y + 3, 8, NEON[(i + 1) % 4])
        b.set(cx + 2, y + 13, NEON[(i + 2) % 4])
        b.set(cx + 5, y + 13, NEON[(i + 3) % 4])


def _dining_in(b, x, y, w, h, rng):
    for tx in range(x + 4, x + w - 8, 14):
        ty = y + h - 7
        b.rect(tx, ty, 10, 3, (236, 230, 220))
        b.hline(tx, ty + 3, 10, (176, 60, 52))
        b.vline(tx + 5, ty + 4, 3, WOOD[0])
        b.set(tx + 4, ty - 1, (255, 240, 190))
        b.set(tx + 4, ty - 2, LAMP_GLOW[2])
    for px in range(x + 5, x + w - 2, 12):
        b.vline(px, y, 3, IRON[1])
        b.rect(px - 1, y + 3, 3, 2, LAMP_GLOW[1])


def _window_box(b, x, y, w, h, contents, rng, ramp=TRIM, mullions=1, glass=True, flowers=False):
    _frame(b, x, y, w, h, ramp)
    if glass:
        _glass(b, x, y, w, h)
    contents(b, x, y, w, h, rng)
    b.hline(x, y, w, darken(GLASS_WARM[0], 0.7) if glass else NIGHT[0])
    b.vline(x, y, h, darken(GLASS_WARM[0], 0.75) if glass else NIGHT[0])
    _mullions(b, x, y, w, h, mullions, ramp[1])
    _reflect(b, x, y, w, h)
    _sill(b, x, y + h + 3, w)
    if flowers:
        by = y + h + 6
        b.rect(x - 2, by, w + 4, 4, PLANK[1])
        b.hline(x - 2, by, w + 4, PLANK[3])
        for k in range(0, w + 4, 2):
            b.set(x - 2 + k, by - 1, LEAF[2 + (k // 2) % 2])
            if hash2(x + k, by, 5) % 3 == 0:
                b.set(x - 2 + k, by - 2, FLOWERS[hash2(k, by, 6) % 4])


# ------------------------------------------------------------------------- north side
def dahl_woodworks():
    """Henrik's workshop: a barn-like timber hall with a steep front gable in red-brown
    shingles, dark-stained boards, big double doors, a carved sign, and an open lean-to on
    the right stacked with planks drying in the air."""
    W, H = 232, 184
    x0, x1, lean1, base = WALL_X, WALL_X + 138, WALL_X + 190, 172
    c, b = _new(W, H, lean1, base, 30, 51)
    stain = [(70, 46, 36), (96, 62, 44), (122, 82, 56), (150, 106, 72)]
    # lean-to: posts, a shallow shingle roof and stacked planks
    b.rect(x1, 96, lean1 - x1, base - 8 - 96, (58, 40, 32))
    for py in range(base - 40, base - 8, 5):
        b.rect(x1 + 4, py, lean1 - x1 - 10, 4, WOOD[2 + (py // 5) % 2])
        b.hline(x1 + 4, py, lean1 - x1 - 10, WOOD[3])
        b.vline(x1 + 4, py, 4, WOOD[0])
        for k in range(x1 + 10, lean1 - 8, 9):
            b.set(k, py + 2, WOOD[1])
    for k in range(5):
        b.rect(x1 + 6 + k * 8, base - 56 - k % 2 * 3, 6, 16 + k % 2 * 3, WOOD[3 - k % 2])
    for px in (x1 + 1, lean1 - 4):
        _timber(b, px, 96, 4, base - 8 - 96)
    for y in range(78, 98):
        t = (y - 78) / 20
        for x in range(x1 - 6, lean1 + 6):
            k = 3 if (y - 78) % 3 == 0 else 2 if x < x1 + 30 else 1
            b.set(x, y, SHINGLE[k])
    _eave(b, x1 - 6, lean1 + 6, 96, SHINGLE)
    shade_region(b, x1, 100, lean1, 108, 0.6)
    # main hall
    _planks(b, x0, 76, x1, base - 8, stain, 8)
    for y in range(76, base - 8):           # vertical board-and-batten
        for x in range(x0 + 3, x1, 9):
            b.set(x, y, stain[0])
            b.set(x + 1, y, stain[3])
    for tx in (x0, x1 - 4):
        _timber(b, tx, 76, 4, base - 8 - 76)
    _beam(b, x0 - 1, 112, x1 - x0 + 2, 5)
    _foundation(b, x0 - 2, lean1 + 2, base - 8, base)
    cx = (x0 + x1) // 2
    _roof(SHINGLE, b, 26, 74, cx - 30, cx + 30, x0 - 10, x1 + 10, seed=51)
    _eave(b, x0 - 10, x1 + 10, 74, SHINGLE)
    shade_region(b, x0, 78, x1, 84, 0.6)
    _gable(b, SHINGLE, TAN + [TAN[3]], cx, 14, 76, 44)
    b.ellipse(cx - 7, 42, cx + 7, 56, TRIM[1])          # round vent window
    b.ellipse(cx - 5, 44, cx + 5, 54, GLASS_WARM[2])
    b.vline(cx, 44, 11, TRIM[1])
    b.set(cx - 3, 46, REFLECT)
    # windows
    rng = random.Random(51)
    _lit_window(b, x0 + 12, 86, 16, 16, shutters=False, box=False, seed=1)
    _lit_window(b, x1 - 28, 86, 16, 16, seed=2)
    # double barn doors with a cross brace, open a crack
    dx = cx - 8
    b.rect(dx - 20, 122, 40, base - 8 - 122, (44, 30, 24))
    for k, ox in enumerate((dx - 18, dx + 1)):
        b.rect(ox, 124, 17, base - 10 - 124, WOOD[1])
        b.vline(ox, 124, base - 10 - 124, WOOD[3])
        b.vline(ox + 16, 124, base - 10 - 124, WOOD[0])
        for i in range(base - 10 - 124):
            b.set(ox + round(i * 16 / (base - 10 - 124)) if k == 0 else ox + 16 - round(i * 16 / (base - 10 - 124)), 124 + i, WOOD[3])
        b.rect(ox + (13 if k == 0 else 2), 140, 2, 4, IRON[2])
    b.vline(dx, 124, base - 10 - 124, LAMP_GLOW[0])
    _sign(b, cx, 102, "DAHL WOODWORKS", (196, 150, 96), (60, 36, 24), pad=5)
    _lantern(b, dx - 28, 128)
    _lantern(b, dx + 24, 128)
    _steps(b, dx, 20, base, 1)
    b.rect(x0 + 4, base - 16, 12, 8, WOOD[2])               # a sawhorse
    b.hline(x0 + 2, base - 17, 16, WOOD[3])
    shade_region(b, x1 - 8, 84, x1, base - 8, 0.85)
    _finish(c, b, "dahl_woodworks", dx, base)
    return {"wood": lean1 - 22 - dx}


def casa_sofia():
    """Sofia's restaurant: warm peach stucco under a terracotta hip roof, arched windows
    glowing with candlelit tables, a red-and-cream awning, a chalkboard and potted herbs."""
    W, H = 188, 170
    x0, x1, base = WALL_X, WALL_X + 140, 158
    c, b = _new(W, H, x1, base, 28, 52)
    rng = random.Random(52)
    _plaster_wall(b, x0, 70, x1, base - 8)
    for y in range(70, base - 8):
        for x in range(x0, x1):
            p = b.get(x, y)
            if p[3]:
                b.set(x, y, mix(p[:3], STUCCO[2], 0.55))
    _foundation(b, x0 - 2, x1 + 2, base - 8, base)
    _hip(b, ROOF, 22, 66, x0, x1, inset=30, over=9, seed=52)
    for x in range(x0 - 9, x1 + 9, 4):                       # tile ridges on the eave
        b.vline(x, 66, 4, ROOF[0])
    cx = (x0 + x1) // 2
    _sign(b, cx, 76, "Casa Sofia", (120, 40, 40), (252, 226, 170))
    _awning(b, x0 + 4, x1 - 4, 94, 104, AWNING_RED)
    for wx in (x0 + 10, x1 - 46):
        b.ellipse(wx - 3, 107, wx + 39, 121, TRIM[1])         # arched top
        b.ellipse(wx, 110, wx + 36, 124, GLASS_WARM[3])
        _window_box(b, wx, 116, 36, 18, _dining_in, rng, mullions=1, flowers=True)
    _shop_door(b, cx, 112, base - 8, DOOR)
    b.ellipse(cx - 13, 104, cx + 13, 118, TRIM[1])
    b.ellipse(cx - 10, 107, cx + 10, 118, GLASS_WARM[2])
    _shop_door(b, cx, 114, base - 8, [(90, 40, 34), (122, 56, 44), (150, 74, 56), (180, 100, 74)])
    _steps(b, cx, 14, base, 1)
    b.rect(x1 - 12, base - 26, 12, 16, (40, 44, 42))           # chalkboard
    b.rect(x1 - 11, base - 25, 10, 14, (52, 60, 56))
    for k in range(3):
        b.hline(x1 - 9, base - 22 + k * 4, 6, (220, 220, 210))
    b.vline(x1 - 12, base - 10, 3, WOOD[0])
    b.vline(x1 - 1, base - 10, 3, WOOD[0])
    _pot(b, x0 + 2, base, 0)
    shade_region(b, x1 - 8, 72, x1, base - 8, 0.86)
    _finish(c, b, "casa_sofia", cx, base)
    return {"window": -cx + x0 + 28}


def ribbon_and_lace():
    """Luna's favourite boutique: a narrow two-storey townhouse in pink boards with white
    trim under a plum mansard roof, a scalloped pink awning, a bow on the sign and big
    display windows of dresses."""
    W, H = 172, 196
    x0, x1, base = WALL_X, WALL_X + 124, 184
    c, b = _new(W, H, x1, base, 20, 53)
    rng = random.Random(53)
    _planks(b, x0, 60, x1, base - 8, PINK[1:], 53)
    _beam(b, x0 - 1, 112, x1 - x0 + 2, 4)
    for y in range(112, 116):
        b.hline(x0 - 1, y, x1 - x0 + 2, WHITE[3] if y == 112 else WHITE[1])
    for tx in (x0, x1 - 4):
        b.rect(tx, 60, 4, base - 8 - 60, WHITE[2])
        b.vline(tx, 60, base - 8 - 60, WHITE[3])
        b.vline(tx + 3, 60, base - 8 - 60, WHITE[0])
    _foundation(b, x0 - 2, x1 + 2, base - 8, base)
    # mansard: steep lower slope with dormers, flat-ish top
    _roof(PLUM_ROOF, b, 10, 56, x0 + 20, x1 - 20, x0 - 8, x1 + 8, seed=53)
    _eave(b, x0 - 8, x1 + 8, 56, PLUM_ROOF)
    shade_region(b, x0, 60, x1, 66, 0.6)
    for dx in (x0 + 26, x1 - 26):
        b.rect(dx - 9, 24, 18, 24, WHITE[2])
        b.ellipse(dx - 9, 18, dx + 9, 32, WHITE[2])
        _glass(b, dx - 5, 26, 10, 14)
        b.vline(dx, 26, 14, WHITE[1])
        b.set(dx - 3, 28, REFLECT)
        b.rect(dx - 10, 46, 20, 2, PLUM_ROOF[1])
    for wx in (x0 + 12, x1 - 32):
        _lit_window(b, wx, 70, 20, 20, shutters=False, box=True, seed=wx)
    cx = (x0 + x1) // 2
    sx0, sx1 = _sign(b, cx, 98, "Ribbon & Lace", WHITE[3], PINK[0], PINK[1])
    for k in range(5):                                         # the bow
        b.hline(sx1 - 2 - k, 95 + k, 2 * k + 1, PINK[2])
    b.rect(sx1 - 2, 98, 3, 3, PINK[0])
    _awning(b, x0 + 2, x1 - 2, 120, 130, PINK_STRIPE, [WHITE[1], WHITE[2], WHITE[3]], stripe=6)
    _window_box(b, x0 + 8, 136, 34, base - 16 - 136, _dresses_in, rng, ramp=[WHITE[1], WHITE[2], WHITE[3]], mullions=0)
    _window_box(b, x1 - 42, 136, 34, base - 16 - 136, _dresses_in, rng, ramp=[WHITE[1], WHITE[2], WHITE[3]], mullions=0)
    _shop_door(b, cx, 136, base - 8, [(150, 72, 96), (196, 106, 130), (228, 150, 168), (246, 192, 202)])
    _steps(b, cx, 12, base, 1)
    shade_region(b, x1 - 8, 64, x1, base - 8, 0.86)
    _finish(c, b, "ribbon_and_lace", cx, base)
    return {"window": x0 + 25 - cx}


def santos_music():
    """Gabriel's music shop: a red-brick front with a deep teal shopfront, a green hip roof
    with a round attic window, guitars in the window and a big note on the sign."""
    W, H = 180, 180
    x0, x1, base = WALL_X, WALL_X + 132, 168
    c, b = _new(W, H, x1, base, 24, 54)
    rng = random.Random(54)
    _brick_wall(b, x0, 62, x1, base - 8)
    _foundation(b, x0 - 2, x1 + 2, base - 8, base)
    _hip(b, GREEN_ROOF, 18, 58, x0, x1, inset=30, seed=54)
    cx = (x0 + x1) // 2
    b.ellipse(cx - 9, 26, cx + 9, 44, GREEN_ROOF[1])          # attic eye
    b.ellipse(cx - 6, 29, cx + 6, 41, GLASS_WARM[2])
    b.vline(cx, 29, 13, TRIM[1])
    b.set(cx - 3, 31, REFLECT)
    for wx in (x0 + 14, x1 - 34):
        _lit_window(b, wx, 70, 20, 20, shutters=True, box=False, seed=wx)
    # teal shopfront: pilasters, fascia with the sign, windows
    b.rect(x0 + 2, 100, x1 - x0 - 4, base - 8 - 100, TEAL[1])
    for px in (x0 + 2, x1 - 8, cx - 18, cx + 13):
        b.rect(px, 100, 5, base - 8 - 100, TEAL[2])
        b.vline(px, 100, base - 8 - 100, TEAL[3])
        b.vline(px + 4, 100, base - 8 - 100, TEAL[0])
    b.rect(x0, 98, x1 - x0, 16, TEAL[2])
    b.hline(x0, 98, x1 - x0, TEAL[4])
    b.hline(x0, 113, x1 - x0, TEAL[0])
    tw = font.text_width("Santos Music")
    font.draw_text(b, cx - tw // 2 + 6, 102, "Santos Music", (250, 230, 170))
    nx = cx - tw // 2 - 6                                     # a music note
    b.vline(nx + 3, 101, 7, (250, 230, 170))
    b.rect(nx, 106, 4, 3, (250, 230, 170))
    b.hline(nx + 3, 101, 3, (250, 230, 170))
    shade_region(b, x0, 114, x1, 118, 0.7)
    _window_box(b, x0 + 10, 122, 36, base - 18 - 122, _guitars_in, rng, ramp=[TEAL[1], TEAL[2], TEAL[3]], mullions=0)
    _window_box(b, x1 - 46, 122, 36, base - 18 - 122, _guitars_in, rng, ramp=[TEAL[1], TEAL[2], TEAL[3]], mullions=0)
    _shop_door(b, cx, 122, base - 8, TEAL + [TEAL[3]])
    _steps(b, cx, 12, base, 1)
    _lantern(b, cx - 24, 120)
    shade_region(b, x1 - 8, 64, x1, base - 8, 0.86)
    _finish(c, b, "santos_music", cx, base)
    return {"window": x0 + 28 - cx}


def starlight_arcade():
    """The arcade: a boxy navy building with a flat roof behind a parapet, a marquee with
    light bulbs and a star, and windows glowing with game cabinets."""
    W, H = 184, 168
    x0, x1, base = WALL_X, WALL_X + 136, 156
    c, b = _new(W, H, x1, base, 36, 55)
    rng = random.Random(55)
    # flat roof seen from above: gravel deck, parapet rim, a vent unit
    for y in range(12, 58):
        for x in range(x0 - 2, x1 + 2):
            b.set(x, y, METAL[1] if hash2(x, y, 55) % 5 else METAL[0])
    shade_region(b, x0 - 2, 12, x1 + 2, 18, 0.75)          # the parapet's shadow on the deck
    shade_region(b, x0 - 2, 12, x0 + 4, 58, 0.75)
    b.rect(x0 - 4, 9, x1 - x0 + 8, 4, NAVY[3])
    b.hline(x0 - 4, 9, x1 - x0 + 8, NAVY[4])
    b.rect(x0 - 4, 9, 3, 51, NAVY[3])
    b.rect(x1 + 1, 9, 3, 51, NAVY[1])
    b.rect(x1 - 40, 24, 20, 14, METAL[3])
    b.hline(x1 - 40, 24, 20, METAL[4])
    for k in range(4):
        b.hline(x1 - 38, 27 + k * 3, 16, METAL[1])
    shade_region(b, x1 - 20, 26, x1 - 14, 40, 0.7)
    b.rect(x0 + 14, 22, 12, 12, METAL[2])                     # roof hatch
    b.hline(x0 + 14, 22, 12, METAL[4])
    shade_region(b, x0 + 26, 24, x0 + 30, 36, 0.7)
    # facade
    for y in range(58, base - 8):
        for x in range(x0, x1):
            k = 2 if (x - x0) % 12 else 1
            if y == 58 or y == 59:
                k = 3
            b.set(x, y, NAVY[k])
    _foundation(b, x0 - 2, x1 + 2, base - 8, base)
    cx = (x0 + x1) // 2
    # marquee
    my0, my1 = 64, 90
    b.rect(cx - 52, my0, 104, my1 - my0, (40, 30, 60))
    b.rect(cx - 50, my0 + 2, 100, my1 - my0 - 4, (64, 44, 96))
    for k in range(0, 104, 5):
        b.set(cx - 52 + k, my0, NEON[2])
        b.set(cx - 52 + k, my1 - 1, NEON[2])
    text = "STARLIGHT"
    tw = font.text_width(text)
    font.draw_text(b, cx - tw, 68, text, NEON[1], scale=2)
    for i, (sx, sy) in enumerate(((cx - 46, 70), (cx + 42, 72))):     # little stars
        b.hline(sx - 2, sy, 5, NEON[2])
        b.vline(sx, sy - 2, 5, NEON[2])
    b.rect(cx - 24, my1, 48, 8, NEON[0])
    font.draw_text(b, cx - font.text_width("ARCADE") // 2, my1, "ARCADE", NIGHT[0])
    shade_region(b, cx - 52, my1 + 8, cx + 52, my1 + 12, 0.7)
    _window_box(b, x0 + 8, 108, 40, base - 18 - 108, _arcade_in, rng, ramp=[NAVY[2], NAVY[3], NAVY[4]], mullions=0, glass=False)
    _window_box(b, x1 - 48, 108, 40, base - 18 - 108, _arcade_in, rng, ramp=[NAVY[2], NAVY[3], NAVY[4]], mullions=0, glass=False)
    _shop_door(b, cx, 110, base - 8, [(40, 30, 60), (64, 44, 96), (90, 66, 130), (130, 100, 176)], w=22)
    _steps(b, cx, 14, base, 1)
    shade_region(b, x1 - 8, 60, x1, base - 8, 0.86)
    _finish(c, b, "starlight_arcade", cx, base)
    return {"window": x0 + 28 - cx}


def hanamori_auto():
    """Theo's garage: a wide concrete-block workshop under a corrugated sawtooth roof, a
    roll-up door raised over a red car, an office door with a glass panel, the AUTO sign,
    stacked tyres and an oil drum."""
    W, H = 220, 168
    x0, x1, base = WALL_X, WALL_X + 168, 156
    c, b = _new(W, H, x1, base, 30, 56)
    # sawtooth corrugated roof: three ridges seen from above
    for y in range(12, 66):
        for x in range(x0 - 8, x1 + 8):
            seg = (x - x0 + 8) % 60
            k = 4 if seg < 3 else 3 if seg < 24 else 2 if seg < 50 else 1
            if (x % 3) == 0:
                k -= 1
            b.set(x, y, METAL[max(0, k)])
    for x in range(x0 - 8, x1 + 8, 60):
        b.vline(x + 50, 12, 54, METAL[0])
        b.hline(x, 12, min(50, x1 + 8 - x), METAL[4])
    _eave(b, x0 - 8, x1 + 8, 64, METAL)
    shade_region(b, x0, 68, x1, 74, 0.62)
    for y in range(68, base - 8):                       # block walls
        row = (y - 68) // 6
        for x in range(x0, x1):
            in_b = (x - x0 + (8 if row % 2 else 0)) % 16
            k = 0 if (y - 68) % 6 == 5 or in_b == 15 else 3 if (y - 68) % 6 == 0 else 2
            b.set(x, y, BLOCK[k])
    _foundation(b, x0 - 2, x1 + 2, base - 8, base)
    # office on the left, garage bay on the right
    ox = x0 + 26
    _shop_door(b, ox, 110, base - 8, [(130, 40, 36), (170, 56, 46), (200, 80, 62), (226, 110, 84)])
    _lit_window(b, ox + 18, 112, 18, 16, seed=56)
    gx0, gx1 = x0 + 72, x1 - 10
    b.rect(gx0 - 4, 92, gx1 - gx0 + 8, base - 8 - 92, METAL[2])
    b.rect(gx0, 96, gx1 - gx0, base - 8 - 96, (36, 32, 36))
    for y in range(96, 112):                             # raised door slats
        b.hline(gx0, y, gx1 - gx0, METAL[3] if y % 3 == 0 else METAL[2])
    shade_region(b, gx0, 112, gx1, 116, 0.6)
    cy = base - 22                                       # the red car, bonnet up
    cxm = (gx0 + gx1) // 2
    b.rect(cxm - 30, cy, 60, 12, (176, 44, 40))
    b.rect(cxm - 22, cy - 8, 40, 9, (150, 36, 36))
    b.rect(cxm - 18, cy - 7, 32, 6, (120, 160, 180))
    b.hline(cxm - 30, cy, 60, (214, 80, 70))
    for wx in (cxm - 22, cxm + 14):
        b.ellipse(wx, cy + 8, wx + 9, cy + 16, (26, 24, 28))
        b.ellipse(wx + 3, cy + 11, wx + 6, cy + 13, METAL[3])
    b.rect(cxm + 22, cy - 2, 4, 4, LAMP_GLOW[2])
    b.rect(gx0 + 4, 120, 10, 14, (180, 46, 40))          # toolbox
    b.hline(gx0 + 4, 124, 10, (120, 30, 28))
    # AUTO sign on the fascia
    _sign(b, (gx0 + gx1) // 2, 76, "HANAMORI AUTO", (34, 66, 110), (250, 236, 200), pad=6)
    # tyres and an oil drum by the office
    for k in range(3):
        b.ellipse(x0 + 2, base - 14 - k * 5, x0 + 16, base - 7 - k * 5, (30, 28, 32))
        b.ellipse(x0 + 6, base - 12 - k * 5, x0 + 12, base - 9 - k * 5, (60, 58, 62))
    b.rect(x0 + 52, base - 22, 10, 14, (40, 96, 150))
    b.hline(x0 + 52, base - 18, 10, (30, 70, 110))
    b.hline(x0 + 52, base - 22, 10, (90, 140, 190))
    shade_region(b, x1 - 8, 72, x1, base - 8, 0.86)
    _finish(c, b, "hanamori_auto", ox, base)
    return {"garage": cxm - ox}


# ------------------------------------------------------------------------- south side
def petal_and_stem():
    """Emi's flower shop: a little white-boarded cottage shop with a sage-green roof, a
    green-and-white awning, buckets of flowers in the window and outside the door."""
    W, H = 172, 156
    x0, x1, base = WALL_X, WALL_X + 124, 144
    c, b = _new(W, H, x1, base, 24, 57)
    rng = random.Random(57)
    _planks(b, x0, 58, x1, base - 8, WHITE, 57)
    for tx in (x0, x1 - 4):
        _timber(b, tx, 58, 4, base - 8 - 58)
    _foundation(b, x0 - 2, x1 + 2, base - 8, base)
    _hip(b, GREEN_ROOF, 18, 54, x0, x1, inset=26, seed=57)
    cx = (x0 + x1) // 2
    _sign(b, cx, 62, "Petal & Stem", (246, 236, 214), SAGE[0], SAGE[1])
    _awning(b, x0 + 4, x1 - 4, 80, 90, GREEN_STRIPE, [WHITE[1], WHITE[2], WHITE[3]], stripe=6)
    _window_box(b, x0 + 8, 98, 34, base - 20 - 98, _flowers_in, rng, mullions=1)
    _window_box(b, x1 - 42, 98, 34, base - 20 - 98, _flowers_in, rng, mullions=1)
    _shop_door(b, cx, 98, base - 8, SAGE + [SAGE[3]])
    _steps(b, cx, 12, base, 1)
    for k, fx in enumerate((x0 + 4, x0 + 14, x1 - 22, x1 - 12)):   # buckets outside
        b.rect(fx, base - 10, 7, 8, METAL[2])
        b.hline(fx, base - 10, 7, METAL[4])
        for j in range(8):
            b.set(fx + j % 7, base - 12 - j % 3, LEAF[2 + j % 2])
            b.set(fx + (j * 3) % 7, base - 13 - j % 4, BLOSSOM[2 + j % 3] if k % 2 else FLOWERS[j % 4])
    shade_region(b, x1 - 8, 62, x1, base - 8, 0.86)
    _finish(c, b, "petal_and_stem", cx, base)
    return {"window": x0 + 25 - cx}


def lantern_cafe():
    """Mika's cafe: a timber-framed front with a brown shingle roof and a front gable,
    paper lanterns along the eave, a coffee-cup sign, cosy windows of cups and two little
    tables outside."""
    W, H = 180, 168
    x0, x1, base = WALL_X, WALL_X + 132, 156
    c, b = _new(W, H, x1, base, 20, 58)
    rng = random.Random(58)
    _planks(b, x0, 64, x1, base - 8, PLANK, 58)
    for tx in (x0, x1 - 4, x0 + 44, x1 - 48):
        _timber(b, tx, 64, 4, base - 8 - 64)
    _beam(b, x0 - 1, 64, x1 - x0 + 2, 4)
    _foundation(b, x0 - 2, x1 + 2, base - 8, base)
    cx = (x0 + x1) // 2
    _roof(SHINGLE, b, 22, 60, cx - 34, cx + 34, x0 - 8, x1 + 8, seed=58)
    _eave(b, x0 - 8, x1 + 8, 60, SHINGLE)
    shade_region(b, x0, 64, x1, 70, 0.62)
    _gable(b, SHINGLE, TAN + [TAN[3]], cx, 8, 62, 34)
    b.ellipse(cx - 9, 30, cx + 9, 46, (60, 36, 28))           # coffee cup sign in the gable
    b.ellipse(cx - 7, 32, cx + 7, 44, (240, 232, 214))
    b.rect(cx - 5, 36, 10, 7, (240, 232, 214))
    b.ellipse(cx - 4, 34, cx + 4, 38, (120, 70, 40))
    b.rect(cx + 5, 37, 3, 3, (240, 232, 214))
    for k in range(3):
        b.set(cx - 2 + k * 2, 31 - k % 2, (250, 250, 250))
    for i, lx in enumerate(range(x0 + 4, x1 - 2, 16)):          # paper lanterns on a string
        b.hline(lx, 66, 16, (60, 40, 30))
        b.ellipse(lx + 5, 67, lx + 11, 75, [(220, 70, 60), (240, 170, 80)][i % 2])
        b.hline(lx + 6, 69, 5, LAMP_GLOW[2])
        b.hline(lx + 6, 67, 5, (60, 40, 30))
    _sign(b, cx, 80, "Lantern Cafe", (60, 36, 28), (252, 224, 160))
    for wx in (x0 + 8, x1 - 42):
        _window_box(b, wx, 100, 34, base - 22 - 100, _cups_in, rng, ramp=[PLANK[1], PLANK[2], PLANK[3]], mullions=1, flowers=True)
    _shop_door(b, cx, 100, base - 8, [(40, 70, 60), (54, 94, 80), (74, 120, 100), (104, 150, 126)])
    _steps(b, cx, 12, base, 1)
    _lantern(b, cx - 20, 104)
    shade_region(b, x1 - 8, 68, x1, base - 8, 0.86)
    _finish(c, b, "lantern_cafe", cx, base)
    return {"window": x0 + 25 - cx}


def hanamori_books():
    """Ayu's bookstore: a tall, narrow brick townhouse with a deep indigo roof and two
    dormers, a bay window packed with books, a hanging book sign and a cart of bargains."""
    W, H = 172, 200
    x0, x1, base = WALL_X, WALL_X + 120, 188
    c, b = _new(W, H, x1, base, 20, 59)
    rng = random.Random(59)
    _brick_wall(b, x0, 64, x1, base - 8)
    _beam(b, x0 - 1, 116, x1 - x0 + 2, 4)
    _foundation(b, x0 - 2, x1 + 2, base - 8, base)
    _hip(b, NAVY_ROOF, 14, 60, x0, x1, inset=24, seed=59)
    for dx in (x0 + 28, x1 - 28):
        b.rect(dx - 9, 28, 18, 22, TRIM[1])
        for k in range(10):
            b.hline(dx - 11 + k // 2 - 4 + 4, 20 + k, 22 - k + k, NAVY_ROOF[3] if k < 3 else NAVY_ROOF[2])
        _glass(b, dx - 6, 32, 12, 14)
        b.vline(dx, 32, 14, TRIM[1])
        b.set(dx - 4, 34, REFLECT)
        shade_region(b, dx - 9, 30, dx + 9, 33, 0.7)
    for wx in (x0 + 12, x1 - 32):
        _lit_window(b, wx, 74, 20, 26, shutters=True, box=True, seed=wx)
    cx = (x0 + x1) // 2
    _sign(b, cx, 102, "Hanamori Books", (40, 50, 86), (246, 230, 190))
    # bay window: a box that juts out, roofed in lead
    bx0, bx1 = x0 + 6, x0 + 58
    b.rect(bx0 - 2, 126, bx1 - bx0 + 4, 4, NAVY_ROOF[2])
    b.hline(bx0 - 2, 126, bx1 - bx0 + 4, NAVY_ROOF[4])
    _window_box(b, bx0 + 2, 134, bx1 - bx0 - 4, base - 18 - 134, _books_in, rng, mullions=2)
    _shop_door(b, x1 - 30, 126, base - 8, [(60, 30, 34), (90, 42, 46), (120, 58, 60), (150, 80, 80)])
    # hanging book sign on an iron bracket
    b.hline(x1 - 4, 124, 14, IRON[1])
    b.rect(x1 + 2, 125, 10, 12, (170, 60, 56))
    b.vline(x1 + 6, 125, 12, (240, 220, 180))
    b.vline(x1 + 2, 125, 12, (120, 40, 40))
    # bargain cart
    b.rect(x1 - 54, base - 18, 18, 9, WOOD[1])
    b.hline(x1 - 54, base - 18, 18, WOOD[3])
    for k in range(6):
        b.rect(x1 - 53 + k * 3, base - 23, 2, 5, [(150, 56, 56), (58, 92, 140), (196, 156, 70)][k % 3])
    b.ellipse(x1 - 54, base - 10, x1 - 49, base - 5, IRON[1])
    b.ellipse(x1 - 41, base - 10, x1 - 36, base - 5, IRON[1])
    _steps(b, x1 - 30, 12, base, 1)
    shade_region(b, x1 - 8, 64, x1, base - 8, 0.86)
    _finish(c, b, "hanamori_books", x1 - 30, base)
    return {"window": (bx0 + bx1) // 2 - (x1 - 30)}


def brooks_bakery():
    """Oliver's bakery is the approved two-storey benchmark townhouse (art_test.bakery)."""
    at.bakery(os.path.join(OUT, "brooks_bakery.png"), os.path.join(OUT, "brooks_bakery_glow.png"))
    SPECS["brooks_bakery"] = ((12 + 172) // 2, 186)
    return {"window": 12 + 31 - (12 + 172) // 2}


EXTRAS = {}


def build():
    os.makedirs(OUT, exist_ok=True)
    for fn in (dahl_woodworks, casa_sofia, ribbon_and_lace, santos_music, starlight_arcade,
               hanamori_auto, petal_and_stem, lantern_cafe, hanamori_books, brooks_bakery):
        EXTRAS[fn.__name__] = fn()
    return SPECS, EXTRAS


if __name__ == "__main__":
    specs, extras = build()
    for k, v in specs.items():
        print(k, v, extras.get(k))
