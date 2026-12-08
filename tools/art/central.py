"""Central Town art in the approved style (user, 2026-12-07: "Yes, start Central").

The buildings follow references/hanamori_master_reference*.png: deep roofs seen from
above, walls with texture, framed lit windows, steps, lanterns and planting, and cast
shadows to the lower right. Props reuse the benchmark art (benchmark.py, art_test.py).

Output (assets/environments/town/):
  corner_stop.png        Corner Stop with its blue hip roof (the benchmark building)
  town_hall.png          the clock-tower hall on the north side of the square
  cottage.png            the player's cottage beside Corner Stop
  big_trees.png          2 frames of 100x124: green, cherry
  lamp_post.png, park_bench.png, fountain.png, planter.png, flower_bush.png

Run:  python tools/art/central.py
"""
import os
import random
import shutil

from PIL import Image

from pixel import Canvas
import font
import art_test as at
import benchmark as bm
from art_test import (OUTLINE, PLANK, TAN, TRIM, BRICK, STONE, SLATE, ROOF, IRON, BRASS, DOOR,
                      GLASS_WARM, REFLECT, LAMP_GLOW, LEAF, FLOWERS, mix, darken, shade_region,
                      soft_shadow, _planks, _lit_window, _brick_wall, _beam, _timber, _slate_roof)

ROOT = at.ROOT
OUT = os.path.join(ROOT, "assets", "environments", "town")
GREEN_ROOF = [(26, 52, 44), (36, 72, 58), (50, 96, 74), (72, 126, 94), (108, 160, 122)]


def _roof(ramp, *args, **kw):
    """_slate_roof in another colour (it reads art_test.SLATE when it runs)."""
    old = at.SLATE
    at.SLATE = ramp
    try:
        _slate_roof(*args, **kw)
    finally:
        at.SLATE = old


def _eave(b, x0, x1, y, ramp):
    b.rect(x0, y, x1 - x0, 4, ramp[1])
    b.hline(x0, y, x1 - x0, ramp[3])
    b.hline(x0, y + 3, x1 - x0, ramp[0])


def _foundation(b, x0, x1, y0, y1):
    for x in range(x0, x1):
        for y in range(y0, y1):
            seam = (x - x0 + (5 if y >= (y0 + y1) // 2 else 0)) % 10 == 0 or y == (y0 + y1) // 2
            b.set(x, y, STONE[0] if seam else STONE[3] if y == y0 else STONE[2])


def _steps(b, cx, half, base, n=2):
    for i in range(n):
        y = base - 4 * (n - i)
        w = half + 4 * (n - i)
        b.rect(cx - w, y, 2 * w, 4, STONE[3])
        b.hline(cx - w, y, 2 * w, STONE[4])
        b.hline(cx - w, y + 3, 2 * w, STONE[1])


def _door(b, cx, top, bottom, double=False):
    w = 26 if double else 20
    x0 = cx - w // 2
    b.rect(x0 - 3, top - 3, w + 6, bottom - top + 3, TRIM[1])
    b.hline(x0 - 3, top - 3, w + 6, TRIM[2])
    b.vline(x0 + w + 2, top - 3, bottom - top + 3, TRIM[0])
    b.rect(x0, top, w, bottom - top, DOOR[2])
    b.vline(x0, top, bottom - top, DOOR[0])
    b.hline(x0, top, w, DOOR[0])
    for yy in range(top + 3, top + 13):
        b.hline(x0 + 3, yy, w - 6, mix(GLASS_WARM[3], GLASS_WARM[1], (yy - top - 3) / 10))
    if double:
        b.vline(cx, top, bottom - top, DOOR[0])
        b.rect(cx - 3, top + 16, 2, 3, BRASS[1])
        b.rect(cx + 1, top + 16, 2, 3, BRASS[1])
    else:
        b.vline(cx, top + 3, 10, DOOR[1])
        b.rect(x0 + w - 5, top + 15, 2, 3, BRASS[1])
    b.set(x0 + 4, top + 4, REFLECT)


def _lantern(b, x, y):
    b.rect(x, y, 5, 2, IRON[1])
    b.rect(x, y + 2, 5, 6, IRON[1])
    b.rect(x + 1, y + 3, 3, 4, LAMP_GLOW[1])
    b.set(x + 1, y + 3, LAMP_GLOW[2])
    b.hline(x, y + 8, 5, IRON[0])


# ------------------------------------------------------------------------- buildings
def corner_stop():
    for name in ("bm_corner_stop.png", "bm_corner_stop_glow.png"):
        shutil.copy(os.path.join(bm.OUT, name), os.path.join(OUT, name.replace("bm_", "")))


def town_hall():
    """Hanamori's clock-tower hall: two brick-and-timber wings with deep slate hip roofs
    and lit windows, a taller middle block with a gabled porch, and a square clock
    tower with a pointed roof rising above it all."""
    W, H = 312, 262
    base = 248
    c = Canvas(W, H)
    soft_shadow(c, [(296, 120), (312, 136), (312, base + 10), (40, base + 10), (24, base), (296, base)], seed=41)
    b = Canvas(W, H)
    wings = ((16, 118), (194, 296))
    for x0, x1 in wings:
        _planks(b, x0, 132, x1, 180, TAN + [TAN[3]], 5 + x0)
        _brick_wall(b, x0, 184, x1, base - 8)
        _beam(b, x0 - 1, 179, x1 - x0 + 2, 5)
        for tx in (x0, x1 - 4):
            _timber(b, tx, 132, 4, base - 8 - 132)
        _foundation(b, x0 - 2, x1 + 2, base - 8, base)
        _roof(SLATE, b, 76, 130, x0 + 22, x1 - 22, x0 - 8, x1 + 8, seed=x0)
        _eave(b, x0 - 8, x1 + 8, 130, SLATE)
        shade_region(b, x0, 134, x1, 140, 0.62)
        for wx in (x0 + 18, x0 + 58):
            _lit_window(b, wx, 146, 18, 20, shutters=False, box=True, seed=wx)
            _lit_window(b, wx, 196, 18, 26, seed=wx + 1)
        # a dormer on each wing's roof
        dx = (x0 + x1) // 2
        b.rect(dx - 10, 90, 20, 22, TAN[2])
        _lit_window(b, dx - 6, 96, 12, 12, seed=dx)
        for k in range(14):
            b.hline(dx - 12 - k // 2 + 7, 76 + k, 24 + k - 14 + 6, SLATE[3] if k < 3 else SLATE[2])
        shade_region(b, dx - 10, 90, dx + 10, 93, 0.7)
    # middle block
    m0, m1 = 112, 200
    _brick_wall(b, m0, 120, m1, base - 8)
    _foundation(b, m0 - 2, m1 + 2, base - 8, base)
    for tx in (m0, m1 - 4):
        _timber(b, tx, 120, 4, base - 8 - 120)
    _roof(SLATE, b, 84, 118, m0 + 16, m1 - 16, m0 - 6, m1 + 6, seed=7)
    _eave(b, m0 - 6, m1 + 6, 118, SLATE)
    shade_region(b, m0, 122, m1, 128, 0.62)
    cx = (m0 + m1) // 2
    _lit_window(b, cx - 30, 134, 16, 22, seed=3)
    _lit_window(b, cx + 14, 134, 16, 22, seed=4)
    # the clock tower
    t0, t1 = cx - 22, cx + 22
    _planks(b, t0, 40, t1, 120, TAN + [TAN[3]], 9)
    for tx in (t0, t1 - 4):
        _timber(b, tx, 40, 4, 80)
    _beam(b, t0 - 1, 86, t1 - t0 + 2, 4)
    b.ellipse(cx - 15, 46, cx + 15, 76, BRASS[1])
    b.ellipse(cx - 13, 48, cx + 13, 74, (250, 246, 232))
    for k in range(12):
        import math
        a = math.radians(k * 30)
        b.set(round(cx + math.cos(a) * 10), round(61 + math.sin(a) * 10), (60, 44, 40))
    b.vline(cx, 52, 9, (40, 30, 30))
    b.hline(cx, 61, 8, (40, 30, 30))
    b.set(cx - 6, 52, (255, 255, 255))
    _lit_window(b, cx - 6, 94, 12, 16, seed=5)
    for y in range(0, 42):                                   # pointed tower roof
        half = round(y / 41 * 30)
        for x in range(cx - half, cx + half + 1):
            k = 3 if x < cx - half * 0.4 else 2 if x < cx + half * 0.3 else 1
            if (y % 4) == 3:
                k -= 1
            b.set(x, y, SLATE[max(0, k)])
    _eave(b, cx - 31, cx + 31, 40, SLATE)
    b.rect(cx - 1, 0, 3, 4, BRASS[2])
    shade_region(b, t0, 44, t1, 48, 0.65)
    # gabled porch with columns over the double door
    p0, p1, ptop = cx - 30, cx + 30, 176
    tw = font.text_width("TOWN HALL")
    for y in range(ptop - 20, ptop):
        half = round((y - (ptop - 20)) / 20 * (tw // 2 + 12))
        for x in range(cx - half, cx + half + 1):
            b.set(x, y, SLATE[3] if x < cx else SLATE[2])
    _eave(b, p0 - 4, p1 + 4, ptop, SLATE)
    # framed name board resting on the porch roof, casting a soft shadow on the brick
    bx, by, bw, bh = cx - tw // 2 - 5, ptop - 15, tw + 10, 14
    shade_region(b, bx + 2, by + 2, bx + bw + 2, by + bh, 0.6)
    b.rect(bx, by, bw, bh, (88, 58, 40))
    b.rect(bx + 1, by + 1, bw - 2, bh - 2, (150, 104, 66))
    b.rect(bx + 2, by + 2, bw - 4, bh - 4, TRIM[1])
    b.hline(bx + 2, by + 2, bw - 4, TRIM[2])
    b.hline(bx + 2, by + bh - 3, bw - 4, TRIM[0])
    font.draw_text(b, cx - tw // 2, by + 3, "TOWN HALL", (70, 50, 40))
    for px in (p0, p1 - 5):
        b.rect(px, ptop + 4, 5, base - 8 - ptop - 4, TRIM[2])
        b.vline(px + 4, ptop + 4, base - 8 - ptop - 4, TRIM[0])
    shade_region(b, p0 + 5, ptop + 4, p1 - 5, ptop + 10, 0.6)
    _door(b, cx, 200, base - 8, double=True)
    _lantern(b, cx - 24, 196)
    _lantern(b, cx + 20, 196)
    _steps(b, cx, 22, base + 0, 2)
    for x0, x1 in wings:
        shade_region(b, x1 - 8, 140, x1, base - 8, 0.86)
    at.outline_dark(b)
    c.paste(b, 0, 0)
    c.save(os.path.join(OUT, "town_hall.png"))


def cottage():
    """The player's cottage beside Corner Stop: one storey of warm weatherboards under a
    deep terracotta roof, a little porch with a striped-free canopy, two lit windows with
    flower boxes, a chimney and stone steps."""
    W, H = 176, 176
    x0, x1, base = 14, 150, 164
    c = Canvas(W, H)
    soft_shadow(c, [(x1 - 2, 60), (x1 + 20, 74), (x1 + 20, base + 8), (x0 + 16, base + 8), (x0 + 4, base), (x1, base)], seed=43)
    b = Canvas(W, H)
    _planks(b, x0, 92, x1, base - 8, PLANK, 6)
    for tx in (x0, x1 - 4):
        _timber(b, tx, 92, 4, base - 8 - 92)
    _foundation(b, x0 - 2, x1 + 2, base - 8, base)
    # chimney behind the roof
    _brick_wall(b, x1 - 40, 4, x1 - 28, 40)
    b.rect(x1 - 41, 4, 14, 3, STONE[2])
    _roof(ROOF, b, 22, 90, x0 + 24, x1 - 24, x0 - 8, x1 + 8, seed=11)
    _eave(b, x0 - 8, x1 + 8, 90, ROOF)
    shade_region(b, x0, 94, x1, 100, 0.62)
    cx = (x0 + x1) // 2
    _lit_window(b, x0 + 16, 108, 20, 18, shutters=True, box=True, seed=12)
    _lit_window(b, x1 - 36, 108, 20, 18, shutters=True, box=True, seed=13)
    # porch canopy and posts
    for y in range(100, 112):
        for x in range(cx - 20, cx + 21):
            b.set(x, y, ROOF[3] if y < 104 else ROOF[2] if y < 109 else ROOF[1])
    b.hline(cx - 20, 112, 41, ROOF[0])
    for px in (cx - 19, cx + 16):
        b.rect(px, 113, 3, base - 8 - 113, PLANK[3])
        b.vline(px + 2, 113, base - 8 - 113, PLANK[1])
    shade_region(b, cx - 16, 113, cx + 16, 118, 0.62)
    _door(b, cx, 122, base - 8)
    _lantern(b, cx + 12, 124)
    _steps(b, cx, 16, base, 2)
    b.rect(cx - 30, base - 14, 6, 6, (176, 92, 60))          # a flower pot by the steps
    b.hline(cx - 31, base - 16, 8, LEAF[3])
    b.set(cx - 28, base - 17, FLOWERS[0])
    shade_region(b, x1 - 8, 100, x1, base - 8, 0.86)
    at.outline_dark(b)
    c.paste(b, 0, 0)
    c.save(os.path.join(OUT, "cottage.png"))


# ------------------------------------------------------------------------- props
def props():
    green = Image.open(os.path.join(bm.OUT, "tree.png"))
    cherry = Image.open(os.path.join(bm.OUT, "cherry_tree.png"))
    sheet = Image.new("RGBA", (green.width * 2, green.height), (0, 0, 0, 0))
    sheet.alpha_composite(green, (0, 0))
    sheet.alpha_composite(cherry, (green.width, 0))
    sheet.save(os.path.join(OUT, "big_trees.png"))
    for src, dst in (("street_lamp.png", "lamp_post.png"), ("street_lamp_glow.png", "lamp_post_glow.png"),
                     ("bench.png", "park_bench.png"), ("bm_fountain.png", "fountain.png"),
                     ("bm_planter.png", "planter.png"), ("bm_bush.png", "flower_bush.png")):
        shutil.copy(os.path.join(bm.OUT, src), os.path.join(OUT, dst))


def build():
    os.makedirs(OUT, exist_ok=True)
    at.build()
    bm.build()
    corner_stop()
    town_hall()
    cottage()
    props()


if __name__ == "__main__":
    build()
    print("Central Town art written to", os.path.relpath(OUT, ROOT))
