"""World map Stage A art (WORLD_MAP.md, 2026-12-07): Henrik's workshop (Dahl Woodworks),
the residential houses and clinic, the Market Street shop fronts, the market stalls,
road barriers and the workshop's furniture.

Same rules as props.py and shops.py: 3/4 view, light from the upper left, palette names
(or a few raw colours for wood tones the palette lacks), dark outline. All designs are
original.
"""
import random

from pixel import Canvas, hash2
from palette import SHADOW
import font
import shops

# Extra wood tones for the workshop (cedar shingles, fresh-cut pine).
SHINGLE = (104, 74, 58)
SHINGLE_DK = (78, 54, 44)
SHINGLE_LT = (132, 96, 72)
PINE = (214, 178, 122)
PINE_DK = (176, 138, 88)
PINE_LT = (236, 206, 150)


def _sheet(frames):
    w, h = frames[0].w, frames[0].h
    c = Canvas(w * len(frames), h)
    for i, f in enumerate(frames):
        c.paste(f, i * w, 0)
    return c


def _shadowed(t, box):
    t.outline("outline")
    s = Canvas(t.w, t.h)
    s.ellipse(*box, SHADOW)
    s.paste(t, 0, 0)
    return s


def _foundation(c, x, y, w, h=8):
    c.rect(x, y, w, h, "stone_dk")
    c.hline(x, y, w, "stone_lt")
    for k in range(x + 6, x + w, 14):
        c.vline(k, y + 1, h - 1, "stone_dkr")


# ====================================================================== Dahl Woodworks
def dahl_woodworks(path):
    """Henrik's workshop, 176x144: a timber workshop with a shingled gable, board-and-
    batten walls, open sliding barn doors with the lit workshop inside, a carved sign
    with a saw and plane, lit windows, and a lean-to with stacked planks on the right.
    The doorway is centred on x=80."""
    W, H = 176, 144
    c = Canvas(W, H)
    rng = random.Random(4402)
    # lean-to on the right (behind the main wall): a sloped roof over a woodpile
    c.polygon([(140, 58), (174, 70), (174, 76), (140, 66)], SHINGLE_DK)
    c.polygon([(140, 60), (172, 71), (172, 74), (140, 64)], SHINGLE)
    c.vline(170, 74, 60, "wood_dkr")
    c.vline(171, 74, 60, "wood_dk")
    for row, y in enumerate(range(96, 134, 6)):     # stacked planks, ends showing
        for k, x in enumerate(range(146, 168, 6)):
            tone = [PINE, PINE_DK, PINE_LT][(row + k) % 3]
            c.rect(x, y, 6, 6, tone)
            c.hline(x, y, 6, PINE_LT)
            c.set(x + 2, y + 3, PINE_DK)            # growth rings
            c.set(x + 3, y + 2, PINE_DK)
    c.rect(144, 86, 26, 8, "wood")                  # long boards on top
    c.hline(144, 86, 26, "wood_lt")
    c.rect(146, 80, 24, 6, PINE)
    c.hline(146, 80, 24, PINE_LT)
    # main gable roof (shingles in staggered rows)
    c.polygon([(0, 62), (80, 6), (160, 62)], SHINGLE_DK)
    c.polygon([(4, 60), (80, 10), (156, 60)], SHINGLE)
    for y in range(16, 60, 5):
        half = int((y - 8) * 80 / 52)
        x0, x1 = 80 - half, 80 + half
        c.hline(x0, y, x1 - x0, SHINGLE_DK)
        off = 0 if (y // 5) % 2 else 4
        for x in range(x0 + off, x1, 8):
            c.vline(x, y + 1, 4, SHINGLE_DK)
            c.set(x + 1, y + 1, SHINGLE_LT)
    c.rect(76, 4, 8, 4, "wood_dkr")                  # ridge cap
    c.polygon([(0, 62), (80, 6), (84, 8), (6, 63)], "wood_dkr")    # bargeboards
    c.polygon([(160, 62), (80, 6), (76, 8), (154, 63)], "wood_dkr")
    # a small round vent in the gable with a carved plane on the board under it
    c.ellipse(72, 26, 88, 40, "wood_dkr")
    c.ellipse(74, 28, 86, 38, "lamp_glow")
    c.vline(80, 28, 10, "wood_dkr")
    c.hline(74, 33, 12, "wood_dkr")
    # walls: board and batten
    c.rect(4, 62, 152, 70, "wood")
    for x in range(4, 156, 8):
        c.vline(x, 62, 70, "wood_lt")
        c.vline(x + 1, 62, 70, "wood_dk")
    c.speckle(4, 62, 152, 70, "wood_dk", 0.04, rng)
    c.rect(4, 62, 152, 3, "wood_dkr")               # eave shadow
    # carved sign: "Dahl Woodworks" with a saw and plane
    text = "Dahl Woodworks"
    tw = font.text_width(text)
    sw = tw + 30
    sx = 80 - sw // 2
    c.rect(sx, 66, sw, 15, "outline")
    c.rect(sx + 1, 67, sw - 2, 13, PINE)
    c.hline(sx + 1, 67, sw - 2, PINE_LT)
    c.hline(sx + 1, 79, sw - 2, PINE_DK)
    font.draw_text(c, sx + 15, 70, text, "wood_dkr")
    # saw (left) and plane (right) on the sign's ends
    c.rect(sx + 3, 71, 9, 4, "metal_lt")
    for k in range(3, 12, 2):
        c.set(sx + k, 75, "metal_dk")
    c.rect(sx + 10, 70, 3, 5, "wood_dk")
    c.rect(sx + sw - 13, 72, 10, 4, "wood_dk")
    c.rect(sx + sw - 11, 70, 4, 2, "wood_dkr")
    c.hline(sx + sw - 13, 76, 10, "metal_lt")
    # open barn doorway (x 56-104) showing the lit workshop
    c.rect(54, 84, 52, 48, "wood_dkr")
    c.rect(56, 86, 48, 46, "machiya_dark")
    c.rect(56, 86, 48, 20, "lamp_glow")             # warm light inside
    c.speckle(56, 86, 48, 20, "warm_light", 0.25, rng)
    c.rect(60, 90, 40, 10, "wood_dk")               # pegboard with tools
    for x in range(62, 98, 6):
        c.vline(x, 91, 7, "metal_lt")
        c.set(x + 1, 91, "metal")
    c.rect(58, 112, 44, 6, PINE_DK)                 # workbench top
    c.hline(58, 112, 44, PINE_LT)
    c.vline(60, 118, 12, "wood_dkr")
    c.vline(99, 118, 12, "wood_dkr")
    c.rect(66, 106, 10, 6, "metal")                 # vise
    c.rect(84, 108, 12, 4, PINE)                    # a board being planed
    c.speckle(56, 124, 48, 8, PINE_LT, 0.3, rng)    # shavings on the floor
    # the two sliding doors pushed aside, with X bracing, on a rail
    c.hline(30, 84, 100, "metal_dk")
    for dx in (30, 106):
        c.rect(dx, 86, 24, 46, "wood_lt")
        c.rect(dx + 1, 87, 22, 44, "wood")
        c.rect(dx + 1, 87, 22, 3, "wood_dk")
        c.rect(dx + 1, 128, 22, 3, "wood_dk")
        for i in range(22):
            c.set(dx + 1 + i, 88 + i * 2, "wood_dk")
            c.set(dx + 1 + i, 89 + i * 2, "wood_dk")
            c.set(dx + 22 - i, 88 + i * 2, "wood_dk")
            c.set(dx + 22 - i, 89 + i * 2, "wood_dk")
        c.rect(dx + 10, 84, 4, 3, "metal")          # rail wheels
    # windows either side (four panes, warm light, flower box on the left one)
    for wx in (10, 132):
        c.rect(wx, 92, 18, 20, "wood_dkr")
        c.rect(wx + 1, 93, 16, 18, "lamp_glow")
        c.vline(wx + 9, 93, 18, "wood_dkr")
        c.hline(wx + 1, 102, 16, "wood_dkr")
        c.set(wx + 3, 95, "white")
    c.rect(8, 112, 22, 5, "wood_dk")
    c.hline(8, 112, 22, "wood_lt")
    for x in range(10, 28, 4):
        c.ellipse(x - 1, 108, x + 3, 113, "leaf")
        c.set(x + 1, 109, "flower_yel")
    # lanterns beside the doorway
    for lx in (48, 110):
        c.hline(lx - 1, 88, 5, "pole")
        c.rect(lx, 89, 3, 5, "lamp_glow")
    _foundation(c, 0, 132, 160, 12)
    c.rect(54, 132, 52, 4, "stone_lt")               # wide entry step
    c.outline("outline")
    c.save(path)
    return c


# ====================================================================== houses
# One painter, several looks: (roof, roof colours, wall, wall colours, trim, extras).
HOUSES = [
    # 0 timber Japanese house: tiled roof, plaster with dark beams (Ayu)
    dict(roof="kawara", wall="beams", walls=("plaster", "wall_sh", "wood_dkr"),
         door="slide", flowers="flower_wht", porch=False, garage=False),
    # 1 blue clapboard with a white porch (Clara, Sofia)
    dict(roof="gable", roofs=("brick_dk", "brick", "brick_lt"), wall="clapboard",
         walls=((112, 146, 178), (88, 120, 152), "white"), door="panel", flowers="flower_red",
         porch=True, garage=False),
    # 2 cream cottage with pink trim and roses (Luna)
    dict(roof="gable", roofs=("blossom_dkr", "blossom_dk", "blossom"), wall="clapboard",
         walls=("cream", "cream_sh", "blossom_lt"), door="panel", flowers="flower_pink",
         porch=True, garage=False),
    # 3 small modern house, flat roof, two tones (Daniel, Emi)
    dict(roof="flat", wall="panel", walls=("plaster_in_lt", "plaster_in", "cs_green_dk"),
         door="glass", flowers="flower_yel", porch=False, garage=False),
    # 4 charcoal timber house with a red door curtain (Oliver, Mika)
    dict(roof="kawara", wall="beams", walls=("machiya_wall", "machiya_wall_dk", "machiya_dark"),
         door="noren", flowers="flower_pur", porch=False, garage=False),
    # 5 green-grey house with a garage (Theo)
    dict(roof="gable", roofs=("stone_dkr", "stone_dk", "stone"), wall="clapboard",
         walls=((128, 146, 128), (104, 120, 104), "white"), door="panel", flowers="leaf_lt",
         porch=False, garage=True),
]
HOUSE_W, HOUSE_H = 112, 112


def _house(spec, seed):
    W, H = HOUSE_W, HOUSE_H
    c = Canvas(W, H)
    rng = random.Random(seed)
    wall, wall_sh, trim = spec["walls"]
    top = 44
    # roof
    if spec["roof"] == "kawara":
        c.polygon([(0, top + 2), (10, 8), (W - 10, 8), (W - 1, top + 2)], "roof_tile_dk")
        c.polygon([(2, top), (12, 10), (W - 12, 10), (W - 3, top)], "roof_tile")
        for x in range(12, W - 12, 5):
            c.vline(x, 11, top - 12, "roof_tile_lt")
            c.set(x, top - 1, "roof_tile_hi")
        c.rect(8, 5, W - 16, 5, "roof_tile_dk")
        c.hline(8, 5, W - 16, "roof_tile_hi")
        c.rect(0, top, W, 4, "roof_tile_dk")
        c.hline(0, top, W, "roof_tile_hi")
    elif spec["roof"] == "gable":
        dk, mid, lt = spec["roofs"]
        c.polygon([(0, top + 3), (W // 2, 4), (W - 1, top + 3)], dk)
        c.polygon([(4, top + 1), (W // 2, 8), (W - 5, top + 1)], mid)
        for y in range(12, top, 4):
            half = int((y - 6) * (W // 2) / (top - 4))
            c.hline(W // 2 - half, y, 2 * half, dk)
            for x in range(W // 2 - half + (y % 8), W // 2 + half, 7):
                c.set(x, y + 1, lt)
        c.ellipse(W // 2 - 6, 18, W // 2 + 6, 30, trim)      # attic window
        c.ellipse(W // 2 - 4, 20, W // 2 + 4, 28, "glass")
        c.vline(W // 2, 20, 8, trim)
    else:
        c.rect(2, 16, W - 4, top - 14, "roof_flat")
        c.speckle(2, 16, W - 4, top - 14, "roof_flat_dk", 0.06, rng)
        c.rect(0, 12, W, 5, wall_sh)
        c.hline(0, 12, W, wall)
        c.rect(0, top - 2, W, 4, wall_sh)
        c.rect(14, 22, 12, 8, "metal")              # a solar panel / vent
        c.hline(14, 22, 12, "metal_lt")
        for x in range(70, 96, 5):                  # rooftop planters
            c.rect(x, 26, 4, 4, "wood_dk")
            c.set(x + 1, 25, "leaf_lt")
    # walls
    body_top = top + 3
    c.rect(4, body_top, W - 8, 100 - body_top, wall)
    c.speckle(4, body_top, W - 8, 100 - body_top, wall_sh, 0.05, rng)
    if spec["wall"] == "beams":
        for x in (4, 36, 74, W - 6):
            c.rect(x, body_top, 3, 100 - body_top, trim)
        c.rect(4, body_top, W - 8, 3, trim)
        c.rect(4, 82, W - 8, 2, trim)
    elif spec["wall"] == "clapboard":
        for y in range(body_top + 3, 100, 4):
            c.hline(4, y, W - 8, wall_sh)
        c.rect(4, body_top, 3, 100 - body_top, trim)
        c.rect(W - 7, body_top, 3, 100 - body_top, trim)
    else:
        c.rect(4, 82, W - 8, 18, wall_sh)           # two-tone panel wall
        c.hline(4, 82, W - 8, trim)
    c.rect(4, body_top, W - 8, 2, "outline")        # eave shadow
    # windows (left always; right unless there's a garage)
    def window(x, y, w=22, h=18):
        c.rect(x, y, w, h, trim if spec["wall"] != "beams" else "wood_dkr")
        c.rect(x + 2, y + 2, w - 4, h - 4, "glass")
        c.rect(x + 3, y + 3, w - 8, 5, "lamp_glow")
        c.vline(x + w // 2, y + 2, h - 4, trim if spec["wall"] != "beams" else "wood_dkr")
        c.set(x + 3, y + 3, "white")
        c.rect(x - 1, y + h, w + 2, 4, "wood_dk")   # flower box
        for k in range(x, x + w, 4):
            c.ellipse(k, y + h - 3, k + 4, y + h + 1, "leaf")
            c.set(k + 2, y + h - 2, spec["flowers"])
    window(12, 58)
    if spec["garage"]:
        c.rect(70, 60, 36, 40, "wood_dkr")          # garage door
        c.rect(72, 62, 32, 38, "metal")
        for y in range(64, 100, 5):
            c.hline(72, y, 32, "metal_dk")
        c.hline(72, 62, 32, "metal_lt")
        c.rect(78, 70, 8, 3, "glass")
        c.rect(90, 70, 8, 3, "glass")
    else:
        window(W - 34, 58)
    # door (centred x 46-65), a step, a porch roof if any, and a lamp
    dx, dw = 46, 20
    c.rect(dx - 2, 64, dw + 4, 36, "wood_dkr")
    if spec["door"] == "slide":
        c.rect(dx, 66, dw, 34, "wood")
        for x in range(dx + 2, dx + dw, 3):
            c.vline(x, 67, 32, "wood_dk")           # lattice
        c.hline(dx, 80, dw, "wood_dk")
        c.rect(dx + 2, 68, dw - 4, 10, "paper")
    elif spec["door"] == "glass":
        c.rect(dx, 66, dw, 34, "glass_dk")
        c.rect(dx + 2, 68, dw - 4, 20, "glass")
        c.rect(dx + 3, 69, 5, 5, "lamp_glow")
    elif spec["door"] == "noren":
        c.rect(dx, 66, dw, 34, "machiya_dark")
        c.rect(dx, 66, dw, 14, "cs_red")            # short door curtain
        c.vline(dx + dw // 2, 66, 14, "cs_red_dk")
        c.hline(dx, 66, dw, "cs_red_dk")
    else:
        c.rect(dx, 66, dw, 34, "wood")
        c.rect(dx + 3, 69, dw - 6, 10, "wood_lt")
        c.rect(dx + 3, 83, dw - 6, 14, "wood_lt")
        c.rect(dx + 4, 70, dw - 8, 8, "glass")
    c.rect(dx + dw - 5, 84, 2, 3, "metal_lt")
    if spec["porch"]:
        c.rect(dx - 10, 56, dw + 20, 5, trim)       # porch roof on posts
        c.hline(dx - 10, 56, dw + 20, "white")
        c.rect(dx - 10, 61, dw + 20, 1, wall_sh)
        c.vline(dx - 8, 61, 39, trim)
        c.vline(dx + dw + 7, 61, 39, trim)
    c.rect(dx - 5, 62, 3, 5, "lamp_glow")
    c.hline(dx - 6, 61, 5, "pole")
    _foundation(c, 0, 100, W, 12)
    c.rect(dx - 4, 100, dw + 8, 4, "stone_lt")       # step
    c.outline("outline")
    return c


def houses(path):
    frames = [_house(spec, 300 + i) for i, spec in enumerate(HOUSES)]
    _sheet(frames).save(path)


# ====================================================================== clinic and Market Street
def _blinds(c, x, y, w, h):
    c.rect(x + 1, y + 1, w - 2, h - 2, "cloud")
    for k in range(y + 3, y + h - 1, 3):
        c.hline(x + 1, k, w - 2, "cloud_sh")


def _clinic_extra(c, rng):
    _blinds(c, 8, 72, 46, 34)
    _blinds(c, 90, 72, 46, 34)
    # a green cross sign on the parapet
    c.rect(64, 8, 16, 16, "white")
    c.rect(70, 10, 4, 12, "cs_green")
    c.rect(66, 14, 12, 4, "cs_green")
    c.rect(4, 100, 24, 6, "metal")                  # a bench rail for waiting
    c.hline(4, 100, 24, "metal_lt")


def _restaurant_extra(c, rng):
    for x in range(6, 140, 6):                      # string lights under the sign
        c.set(x, 54 + (x // 6) % 2, "lamp_glow")
    c.rect(10, 96, 10, 10, "wood_dk")               # a menu easel
    c.rect(11, 97, 8, 7, "ink")
    c.hline(12, 99, 6, "paper")
    c.hline(12, 101, 4, "paper")


def _boutique_extra(c, rng):
    for wx in (14, 34, 96, 116):                    # mannequins in dresses
        c.ellipse(wx, 78, wx + 5, 83, "skin")
        col = ["blossom", "flower_pur", "cs_orange", "fabric_lt"][(wx // 20) % 4]
        c.polygon([(wx - 2, 98), (wx + 1, 84), (wx + 4, 84), (wx + 7, 98)], col)
        c.vline(wx + 2, 98, 6, "metal_dk")
    c.rect(124, 44, 12, 9, "white")                 # a hanging ribbon sign
    c.set(128, 47, "blossom_dk")
    c.set(131, 47, "blossom_dk")
    c.rect(129, 48, 2, 3, "blossom_dk")


def _music_extra(c, rng):
    for gx in (16, 36, 98, 118):                    # guitars on stands
        c.ellipse(gx, 88, gx + 9, 99, "wood_lt" if gx % 3 else "cs_red")
        c.ellipse(gx + 3, 92, gx + 6, 95, "wood_dkr")
        c.rect(gx + 3, 76, 3, 13, "wood_dk")
        c.rect(gx + 2, 74, 5, 3, "wood_dkr")
    c.rect(124, 44, 12, 10, "wood_dk")              # a note sign
    c.vline(131, 45, 7, "flower_yel")
    c.ellipse(127, 50, 131, 53, "flower_yel")


def _arcade_extra(c, rng):
    for wx in (12, 30, 94, 112):                    # cabinets with glowing screens
        c.rect(wx, 80, 14, 24, "machiya_dark")
        c.rect(wx + 2, 82, 10, 8, "screen_lt")
        c.set(wx + 4, 84, "flower_pink")
        c.set(wx + 8, 86, "flower_yel")
        c.rect(wx + 3, 93, 8, 2, "cs_red")
    for x in range(4, 140, 4):                      # neon trim
        c.set(x, 39, "flower_pink" if (x // 4) % 2 else "screen_lt")


def market_shops(out_dir):
    import os
    specs = {
        "clinic": dict(name="Hanamori Clinic", roof="flat", wall=("white", "cloud_sh", "cloud_sh"),
                       awning=("cs_green", "white"), sign_board="white", sign_ink="cs_green_dk",
                       window="books", door_style="glass", extra=_clinic_extra),
        "restaurant": dict(name="Casa Sofia", roof="kawara", wall=("brick_lt", "brick", "brick_dk"),
                           awning=("cs_red", "cream"), sign_board="cream", sign_ink="cs_red_dk",
                           window="cups", door_style="wood", extra=_restaurant_extra),
        "boutique": dict(name="Ribbon & Lace", roof="flat", wall=("plaster_in_lt", "plaster_in", "plaster_in_sh"),
                         awning=("blossom_dk", "white"), sign_board="white", sign_ink="blossom_dkr",
                         window="books", door_style="glass", extra=_boutique_extra),
        "music_shop": dict(name="Santos Music", roof="kawara", wall=("wood", "wood_dk", "wood_dkr"),
                           awning=("flower_pur", "cream"), sign_board="ink", sign_ink="flower_yel",
                           window="books", door_style="wood", extra=_music_extra),
        "arcade": dict(name="Starlight Arcade", roof="flat", wall=("machiya_dark_lt", "machiya_dark", "machiya_dark_dk"),
                       awning=("cs_orange", "flower_yel"), sign_board="ink", sign_ink="screen_lt",
                       window="books", door_style="glass", extra=_arcade_extra),
    }
    for name, spec in specs.items():
        shops.shopfront(os.path.join(out_dir, name + ".png"), **spec)


def mechanic(path):
    """Hanamori Auto, 176x128: a garage with a half-open roll-up door, a car's nose
    inside, stacked tyres, an oil drum and a side door on the left (x 16-36)."""
    W, H = 176, 128
    c = Canvas(W, H)
    rng = random.Random(77)
    c.rect(2, 8, W - 4, 30, "roof_flat")
    c.speckle(2, 8, W - 4, 30, "roof_flat_dk", 0.06, rng)
    c.rect(0, 4, W, 5, "conc_dk")
    c.hline(0, 4, W, "conc_lt")
    c.rect(0, 34, W, 5, "conc_dk")
    c.rect(0, 38, W, 80, "conc")
    c.speckle(0, 38, W, 80, "conc_dk", 0.06, rng)
    for y in range(46, 118, 8):
        c.hline(0, y, W, "conc_dk")
    # sign
    text = "Hanamori Auto"
    tw = font.text_width(text)
    c.rect(88 - tw // 2 - 8, 42, tw + 16, 13, "outline")
    c.rect(88 - tw // 2 - 7, 43, tw + 14, 11, "cs_orange")
    font.draw_text(c, 88 - tw // 2, 45, text, "white")
    # roll-up door, half open, a car inside
    c.rect(50, 58, 108, 60, "wood_dkr")
    c.rect(52, 60, 104, 58, "machiya_dark")
    c.rect(52, 60, 104, 30, "metal")
    for y in range(62, 90, 4):
        c.hline(52, y, 104, "metal_dk")
    c.hline(52, 89, 104, "metal_lt")
    c.rect(70, 98, 68, 14, "cs_red")                # the car's nose
    c.rect(74, 94, 60, 6, "cs_red_dk")
    c.rect(78, 92, 52, 4, "glass")
    c.rect(72, 102, 8, 4, "lamp_glow")
    c.rect(128, 102, 8, 4, "lamp_glow")
    c.rect(90, 104, 28, 5, "metal_dk")
    c.rect(66, 110, 10, 8, "ink")
    c.rect(132, 110, 10, 8, "ink")
    # side door with a window
    c.rect(14, 74, 24, 44, "wood_dkr")
    c.rect(16, 76, 20, 42, "metal")
    c.rect(19, 79, 14, 10, "glass")
    c.rect(31, 96, 2, 4, "metal_lt")
    # tyres and an oil drum
    for i, ty in enumerate((106, 98, 90)):
        c.ellipse(160, ty, 174, ty + 10, "ink")
        c.ellipse(164, ty + 3, 170, ty + 7, "metal_dk")
    c.rect(2, 98, 10, 18, "cs_green_dk")
    c.hline(2, 98, 10, "cs_green")
    c.hline(2, 106, 10, "cs_green")
    c.rect(0, 118, W, 10, "stone_dk")
    c.hline(0, 118, W, "stone_lt")
    c.outline("outline")
    c.save(path)


# ====================================================================== street props
def market_stalls(path):
    """Weekend market stalls, three 48x48 frames: vegetables, fruit, crafts."""
    frames = []
    goods = [("flower_red", "leaf", "ginkgo"), ("cs_orange", "flower_yel", "maple"), ("wood_lt", "fabric_lt", "blossom")]
    roofs = [("cs_green", "white"), ("cs_orange", "cream"), ("flower_pur", "cream")]
    for i in range(3):
        c = Canvas(48, 48)
        c.ellipse(4, 42, 44, 47, SHADOW)
        t = Canvas(48, 48)
        t.vline(5, 12, 32, "wood_dk")
        t.vline(42, 12, 32, "wood_dk")
        a, b = roofs[i]
        t.rect(1, 6, 46, 9, a)
        for x in range(1, 47, 8):
            t.rect(x, 6, 4, 9, b)
        t.hline(1, 6, 46, "white")
        _box = (3, 28, 42, 16)
        t.rect(3, 28, 42, 4, "wood_lt")
        t.rect(3, 32, 42, 12, "wood")
        t.hline(3, 43, 42, "wood_dk")
        rng = random.Random(i)
        for x in range(5, 43, 5):                   # goods in crates
            t.rect(x, 24, 4, 4, "box_card_dk")
            for k in range(3):
                t.set(x + rng.randint(0, 3), 23 + rng.randint(0, 2), goods[i][k])
        t.rect(18, 34, 12, 6, "paper")
        t.hline(19, 36, 10, "ink")
        t.outline("outline")
        c.paste(t, 0, 0)
        frames.append(c)
    _sheet(frames).save(path)


def road_barrier(path):
    """Road works, two 48x32 frames: 0 a striped barrier with a sign, 1 a locked
    wooden gate with a padlock."""
    a = Canvas(48, 32)
    a.ellipse(2, 27, 46, 31, SHADOW)
    t = Canvas(48, 32)
    t.vline(5, 10, 18, "metal_dk")
    t.vline(42, 10, 18, "metal_dk")
    t.rect(2, 12, 44, 7, "white")
    for x in range(2, 46, 8):
        t.polygon([(x, 19), (x + 4, 12), (x + 8, 12), (x + 4, 19)], "cs_red")
    t.rect(16, 0, 16, 11, "flower_yel")              # a "closed" sign
    t.hline(16, 0, 16, "white")
    t.rect(19, 3, 10, 2, "ink")
    t.rect(19, 6, 7, 2, "ink")
    t.vline(24, 11, 1, "metal_dk")
    t.rect(2, 26, 7, 3, "ink")
    t.rect(39, 26, 7, 3, "ink")
    t.set(6, 10, "lamp_glow")
    t.set(42, 10, "lamp_glow")
    t.outline("outline")
    a.paste(t, 0, 0)
    b = Canvas(48, 32)
    b.ellipse(2, 27, 46, 31, SHADOW)
    t = Canvas(48, 32)
    t.rect(1, 2, 5, 28, "wood_dkr")
    t.rect(42, 2, 5, 28, "wood_dkr")
    for x in range(6, 42, 6):
        t.rect(x, 6, 5, 22, "wood")
        t.vline(x, 6, 22, "wood_lt")
        t.polygon([(x, 6), (x + 2, 3), (x + 4, 6)], "wood")
    t.rect(6, 10, 36, 3, "wood_dk")
    t.rect(6, 22, 36, 3, "wood_dk")
    t.rect(21, 14, 6, 7, "metal")                    # padlock and chain
    t.rect(22, 12, 4, 3, "metal_dk")
    t.set(24, 17, "ink")
    t.outline("outline")
    b.paste(t, 0, 0)
    _sheet([a, b]).save(path)


# ====================================================================== workshop interior
def workbench(path):
    """A long pine workbench with a vise, clamps, a plane and shavings, 64x40."""
    t = Canvas(64, 40)
    t.rect(2, 14, 60, 6, PINE)
    t.hline(2, 14, 60, PINE_LT)
    t.hline(2, 19, 60, PINE_DK)
    t.rect(2, 20, 60, 14, "wood")
    t.rect(4, 22, 56, 4, "wood_dk")                 # a tool shelf under the top
    for x in (6, 30, 54):
        t.rect(x, 20, 4, 18, "wood_dkr")
    t.rect(4, 8, 10, 7, "metal")                    # vise
    t.hline(4, 8, 10, "metal_lt")
    t.rect(13, 10, 6, 2, "metal_dk")
    t.rect(26, 10, 14, 4, "wood_dk")                # a plane on a board
    t.rect(30, 8, 5, 2, "wood_dkr")
    t.rect(22, 12, 26, 2, PINE_LT)
    t.rect(46, 4, 3, 11, "cs_red")                  # a clamp
    t.rect(46, 4, 9, 2, "metal_dk")
    t.rect(52, 6, 3, 9, "metal_dk")
    for x, y in ((18, 13), (44, 13), (20, 36), (38, 37), (12, 37)):
        t.set(x, y, PINE_LT)
        t.set(x + 1, y, PINE)
    _shadowed(t, (2, 34, 62, 40)).save(path)


def tool_wall(path):
    """A pegboard of saws, chisels, a square and a mallet, hung on the wall. 48x28."""
    t = Canvas(48, 28)
    t.rect(0, 0, 48, 26, "wood_dk")
    t.rect(1, 1, 46, 24, PINE_DK)
    for y in range(3, 24, 4):
        for x in range(3, 46, 4):
            t.set(x, y, "wood_dkr")
    t.polygon([(4, 4), (16, 4), (16, 10), (4, 7)], "metal_lt")    # a hand saw
    t.rect(14, 3, 5, 8, "wood")
    for x in range(5, 15, 2):
        t.set(x, 7 + (x - 4) // 4, "metal_dk")
    for k, x in enumerate(range(22, 34, 3)):        # chisels
        t.rect(x, 4, 2, 6, "wood")
        t.rect(x, 10, 2, 6, "metal_lt")
    t.rect(36, 4, 2, 12, "metal")                   # a square
    t.rect(36, 14, 8, 2, "metal")
    t.rect(6, 15, 4, 8, "wood")                     # a mallet
    t.rect(3, 13, 10, 4, "wood_dkr")
    t.outline("outline")
    t.save(path)


def lumber_rack(path):
    """An upright rack of boards and planks, 40x48."""
    t = Canvas(40, 48)
    t.vline(3, 2, 42, "wood_dkr")
    t.vline(36, 2, 42, "wood_dkr")
    for y in (12, 24, 36):
        t.rect(2, y, 36, 3, "wood_dk")
    rng = random.Random(9)
    for y in (4, 16, 28):                           # boards on each shelf, ends out
        for x in range(5, 35, 5):
            tone = rng.choice([PINE, PINE_DK, PINE_LT, "wood_lt"])
            t.rect(x, y + 2, 5, 6, tone)
            t.hline(x, y + 2, 5, PINE_LT)
            t.set(x + 2, y + 5, PINE_DK)
    t.rect(6, 38, 28, 6, PINE)                      # a long plank leaning in front
    t.hline(6, 38, 28, PINE_LT)
    _shadowed(t, (2, 42, 38, 48)).save(path)


def lathe(path):
    """A small wood lathe with a half-turned table leg, 40x32."""
    t = Canvas(40, 32)
    t.rect(2, 16, 36, 5, "metal_dk")
    t.hline(2, 16, 36, "metal")
    t.rect(2, 6, 9, 10, "cs_green_dk")               # headstock
    t.hline(2, 6, 9, "cs_green")
    t.rect(30, 9, 7, 7, "cs_green_dk")              # tailstock
    t.rect(11, 9, 19, 5, PINE)                      # the turned leg
    for x in range(13, 29, 4):
        t.vline(x, 9, 5, PINE_DK)
    t.hline(11, 9, 19, PINE_LT)
    t.rect(5, 21, 4, 9, "metal_dk")
    t.rect(31, 21, 4, 9, "metal_dk")
    t.speckle(4, 24, 32, 6, PINE_LT, 0.3, random.Random(3))
    _shadowed(t, (2, 26, 38, 32)).save(path)


def wood_counter(path):
    """Henrik's sales counter: pine top, plank front, an order book and a bell, 64x32."""
    t = Canvas(64, 32)
    t.rect(2, 10, 60, 6, PINE)
    t.hline(2, 10, 60, PINE_LT)
    t.rect(2, 16, 60, 14, "wood")
    for x in range(4, 62, 6):
        t.vline(x, 16, 14, "wood_dk")
    t.hline(2, 29, 60, "wood_dkr")
    t.rect(8, 6, 12, 5, "paper")                    # order book
    t.vline(14, 6, 5, "paper_sh")
    t.hline(9, 8, 4, "ink")
    t.ellipse(44, 5, 50, 11, "ginkgo")              # a little brass bell
    t.set(47, 4, "ginkgo_dk")
    t.rect(28, 7, 10, 4, PINE_DK)                   # a ruler
    for x in range(29, 38, 2):
        t.set(x, 7, "ink")
    _shadowed(t, (2, 26, 62, 32)).save(path)


def furniture_samples(path):
    """Finished pieces on show: a chair, a stool and a small shelf, 56x40."""
    t = Canvas(56, 40)
    # chair
    t.rect(4, 6, 3, 30, "wood_dk")
    t.rect(16, 18, 3, 18, "wood_dk")
    t.rect(4, 18, 15, 4, PINE)
    t.hline(4, 18, 15, PINE_LT)
    for y in (8, 12):
        t.hline(5, y, 2, PINE)
    t.rect(6, 24, 12, 2, "wood_dk")
    # stool
    t.ellipse(24, 20, 34, 24, PINE)
    t.vline(25, 24, 12, "wood_dk")
    t.vline(32, 24, 12, "wood_dk")
    t.hline(25, 30, 8, "wood_dk")
    # a little shelf with a jar and a book
    t.rect(38, 8, 16, 28, "wood")
    t.rect(40, 10, 12, 10, "wood_dkr")
    t.rect(40, 22, 12, 12, "wood_dkr")
    t.rect(42, 14, 4, 6, "glass_lt")
    t.rect(47, 26, 3, 8, "cs_red")
    t.rect(44, 27, 3, 7, "cs_green")
    t.rect(52, 36, 0, 0, "wood")
    _shadowed(t, (2, 34, 54, 40)).save(path)


# ====================================================================== all
def build(out):
    """out(*parts) -> absolute path, as in generate_all.py."""
    import os
    dahl_woodworks(out("assets", "environments", "buildings", "dahl_woodworks.png"))
    houses(out("assets", "environments", "buildings", "houses.png"))
    market_shops(os.path.dirname(out("assets", "environments", "buildings", "x.png")))
    mechanic(out("assets", "environments", "buildings", "mechanic.png"))
    market_stalls(out("assets", "environments", "props", "market_stalls.png"))
    road_barrier(out("assets", "environments", "props", "road_barrier.png"))
    for name in ("workbench", "tool_wall", "lumber_rack", "lathe", "wood_counter", "furniture_samples"):
        globals()[name](out("assets", "environments", "furniture", name + ".png"))
