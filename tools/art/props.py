"""Generates buildings and props for the Milestone 1 test town. All designs are original."""
import random

from pixel import Canvas, hash2
from palette import SHADOW, color
import font


# ====================================================================== Corner Stop
def _kawara(c, x0, x1, top, bottom, rng):
    """A band of grey kawara roof tiles between top and bottom (inclusive): ribs every
    6 px, a course line every 6 rows, and a row of round lip tiles along the eave."""
    for y in range(top, bottom - 2):
        for x in range(x0, x1):
            rib = (x - x0) % 6
            col = "roof_tile"
            if rib == 0:
                col = "roof_tile_dk"
            elif rib == 1:
                col = "roof_tile_lt"
            if (y - top) % 6 == 5:
                col = "roof_tile_dk"
            elif (y - top) % 6 == 0 and rib in (2, 3):
                col = "roof_tile_hi"
            c.set(x, y, col)
    c.speckle(x0 + 4, top + 1, x1 - x0 - 8, bottom - top - 4, "moss_dk", 0.02, rng, only_on="roof_tile")
    c.rect(x0, bottom - 2, x1 - x0, 3, "roof_tile_dk")
    for x in range(x0 + 1, x1 - 2, 6):
        c.rect(x, bottom - 2, 4, 2, "roof_tile_lt")
        c.set(x + 1, bottom - 2, "roof_tile_hi")


def corner_stop(path):
    """Front of Corner Stop: a modern one-storey konbini with a wide lit sign, promo
    boards and a full glass front lit from inside (user request with a reference picture,
    2026-12-07). 208x168, base at the bottom edge. Original art: only the layout idea
    follows the reference. The sign uses Corner Stop's own logo, a green and an orange
    band, and never a chain's triple stripes (ART_GUIDE.md, "Branding").

    Layout (y): roof and rooftop housing 0-25, lit sign 26-63, promo boards 64-83,
    glass front 84-151, base 152-157, paving 158-167. The sliding door is centred on
    x=128 (scene offset +24). Still rundown: a cracked pane, a CLOSED note, faded letters.
    """
    W, H = 208, 168
    c = Canvas(W, H)
    rng = random.Random(4)

    # --- roof edge and a rooftop housing (y 0..25)
    c.rect(36, 0, 84, 18, "machiya_dark")
    c.hline(36, 0, 84, "machiya_dark_lt")
    c.vline(36, 0, 18, "machiya_dark_lt")
    for vx in range(42, 116, 6):
        c.vline(vx, 4, 10, "machiya_dark_dk")
    c.rect(4, 16, W - 8, 10, "machiya_dark")
    c.hline(4, 16, W - 8, "machiya_dark_lt")
    c.speckle(4, 17, W - 8, 8, "machiya_dark_dk", 0.08, rng)
    c.rect(132, 20, 34, 3, "metal_lt")              # lamp bar over the sign
    c.rect(134, 23, 30, 2, "lamp_glow")

    # --- lit sign box (y 26..63)
    c.rect(4, 26, W - 8, 38, "machiya_dark_dk")
    c.rect(6, 28, W - 12, 34, "sign_lit")
    c.hline(6, 28, W - 12, "white")
    c.rect(6, 32, W - 12, 12, "cs_green")           # green band
    c.hline(6, 32, W - 12, "cs_green_lt")
    c.hline(6, 43, W - 12, "cs_green_dk")
    c.rect(6, 47, W - 12, 9, "cs_orange")           # orange band
    c.hline(6, 47, W - 12, "flower_yel")
    c.hline(6, 55, W - 12, "cs_orange_dk")
    c.rect(6, 58, W - 12, 4, "sign_lit_sh")
    for y in range(28, 62):                         # light from the lamp bar
        spread = (y - 26) // 2
        for x in range(148 - spread, 150 + spread):
            if 6 <= x < W - 6 and c.get(x, y) != color("white"):
                cur = c.get(x, y)
                c.set(x, y, tuple(min(255, v + 26) for v in cur[:3]) + (255,))
    # the logo oval on the right
    ox, oy, ow, oh = 104, 34, 92, 20
    c.round_rect(ox - 1, oy - 1, ow + 2, oh + 2, 9, "cs_red_dk")
    c.round_rect(ox, oy, ow, oh, 8, "cream")
    c.round_rect(ox + 2, oy + 2, ow - 4, oh - 4, 6, "sign_lit")
    c.rect(ox + 8, oy + 5, 10, 10, "cs_green")      # logo tile: green with an orange corner
    c.rect(ox + 13, oy + 5, 5, 5, "cs_orange")
    c.rect(ox + 10, oy + 11, 2, 2, "cs_red")
    label = "Corner Stop"
    font.draw_text(c, ox + 22, oy + 6, label, "cs_green_dk", bold=True)
    for x in range(ox + 52, ox + 66):               # faded letters
        for y in range(oy + 5, oy + 15):
            if c.get(x, y) == color("cs_green_dk") and hash2(x, y) % 3 == 0:
                c.set(x, y, "cs_green")
    c.rect(18, 36, 60, 4, "cs_green_lt")            # a dead tube in the green band
    for k in range(6):
        c.set(24 + k * 9, 37, "cs_green_dk")

    # --- promo boards (y 64..83) and the dark transom behind them
    c.rect(4, 64, W - 8, 20, "machiya_dark")
    c.rect(150, 66, 52, 16, "glass_dkr")            # ceiling light seen through the top glass
    c.rect(156, 70, 40, 2, "white")
    for k, (bx, price) in enumerate(((10, "120"), (56, "250"), (102, "90"))):
        c.rect(bx, 64, 42, 20, "machiya_dark_dk")
        c.rect(bx + 1, 65, 40, 18, "flower_yel")
        c.hline(bx + 1, 65, 40, "cream")
        font.draw_text(c, bx + 21 - font.text_width("SALE!") // 2, 66, "SALE!", "cs_red_dk")
        c.rect(bx + 4, 74, 34, 8, "ink")
        font.draw_text(c, bx + 21 - font.text_width(price) // 2, 74, price, "flower_yel")

    # --- glass front (y 84..151)
    c.rect(4, 84, W - 8, 68, "machiya_dark_dk")
    c.rect(6, 86, W - 12, 6, "sign_lit")            # top window strip
    c.hline(6, 90, W - 12, "cs_red")

    def interior(x, y, w, h):
        c.rect(x, y, w, h, "glass")
        c.rect(x, y, w, 4, "white")                 # bright ceiling
        c.rect(x, y + h - 5, w, 5, "tile_wht_sh")   # floor
        for sy in range(y + 14, y + h - 6, 9):
            c.hline(x + 1, sy, w - 2, "metal_dk")
            for k in range(x + 2, x + w - 3, 4):
                if hash2(k, sy) % 2 == 0:
                    col = ["cs_orange", "flower_yel", "cs_red", "cream", "cs_green", "pk_soda"][hash2(k, sy, 2) % 6]
                    c.rect(k, sy - 4, 3, 4, col)

    panes = [(7, 45), (54, 43), (104, 23), (128, 23), (154, 47)]
    for px, pw in panes:
        interior(px, 93, pw, 58)
    # left pane: a drink fridge with crates and water jugs
    c.rect(9, 99, 20, 46, "metal_lt")
    c.rect(10, 100, 18, 44, "glass_lt")
    for sy in (110, 121, 132):
        c.hline(10, sy, 18, "white")
        for k in range(11, 27, 4):
            c.rect(k, sy - 5, 3, 5, ["pk_water", "pk_tea", "pk_soda"][k % 3])
    for k in range(3):
        c.rect(31 + k * 6, 139, 5, 7, "pk_water")
        c.hline(31 + k * 6, 139, 5, "white")
    for dx, dy in [(0, 0), (1, 1), (2, 1), (3, 2), (4, 3), (1, -1), (2, -2), (-1, 1), (-2, 3), (5, 5)]:
        c.set(44 + dx, 104 + dy, "white")           # the crack
    # middle pane: a 20% OFF poster on the glass
    c.rect(62, 104, 22, 26, "paper")
    c.rect(62, 104, 22, 5, "cs_red")
    font.draw_text(c, 73 - font.text_width("20%") // 2, 111, "20%", "cs_red_dk", bold=True)
    c.rect(65, 121, 16, 6, "cs_orange")
    c.ellipse(68, 121, 76, 127, "leaf")
    # right pane: a magazine rack and a cardboard cat mascot (Corner Stop's own)
    c.rect(186, 112, 14, 32, "metal_dk")
    for my in range(114, 142, 7):
        c.rect(188, my, 10, 5, ["paper", "blossom", "glass_lt", "flower_yel"][my % 4])
    c.ellipse(164, 116, 178, 128, "cs_orange")      # cat head
    c.set(165, 115, "cs_orange")
    c.set(176, 115, "cs_orange")
    c.rect(167, 120, 2, 2, "ink")
    c.rect(173, 120, 2, 2, "ink")
    c.rect(166, 128, 10, 14, "cs_green")            # in a Corner Stop apron
    c.rect(168, 131, 6, 4, "cream")
    c.rect(160, 129, 6, 3, "cs_orange")             # waving
    # mullions and the sliding door (x 104..151)
    for mx in (52, 102, 152):
        c.rect(mx, 86, 2, 66, "machiya_dark_dk")
    c.vline(127, 93, 58, "metal_dk")
    c.vline(128, 93, 58, "metal_lt")
    c.rect(104, 93, 48, 2, "metal_dk")
    for dx in (104, 128):
        for i in range(58):                         # reflections on the door glass
            xx = dx + 5 + (58 - i) // 4
            if dx <= xx < dx + 23:
                c.set(xx, 93 + i, "glass_lt")
        c.rect(dx + 2, 124, 19, 2, "cs_green")
    c.rect(122, 126, 2, 12, "metal_dk")             # handles
    c.rect(132, 126, 2, 12, "metal_dk")
    c.rect(108, 101, 12, 10, "paper")               # CLOSED note
    c.hline(109, 103, 10, "cs_red")
    c.hline(109, 106, 8, "paper_sh")
    c.hline(109, 108, 9, "paper_sh")

    # --- base and paving
    c.rect(4, 151, W - 8, 7, "machiya_dark")
    c.hline(4, 151, W - 8, "machiya_dark_lt")
    c.rect(100, 156, 56, 2, "metal_lt")             # door rail
    c.rect(0, 158, W, 10, "stone_dk")
    c.hline(0, 158, W, "stone")
    for x in range(0, W, 16):
        c.vline(x, 159, 9, "stone_dkr")
    c.hline(0, 163, W, "stone_dkr")
    c.rect(104, 159, 48, 9, "stone")                # light spilling out of the door
    c.outline("outline")
    c.save(path)
    return c


# ====================================================================== Cottage
def cottage(path):
    """The player's small Japanese-style house behind the store. 160x144.

    Layout (y): tiled roof 0-75, eave shadow 76-81, wall 82-133, foundation
    134-143. The sliding entry door is centred on x=80 (scene offset 0).
    """
    W, H = 160, 144
    c = Canvas(W, H)
    rng = random.Random(9)

    # --- TV antenna behind the ridge
    c.vline(118, 0, 14, "pole")
    for k, w in ((2, 12), (5, 9), (8, 6)):
        c.hline(118 - w // 2, k, w, "pole")

    # --- kawara tiled roof (y 8..75)
    top, bottom = 12, 74
    for y in range(top, bottom + 1):
        inset = 10 - (y - top) * 10 // (bottom - top)
        x0, x1 = inset, W - 1 - inset
        for x in range(x0, x1 + 1):
            rib = (x - x0) % 6
            col = "roof_tile"
            if rib == 0:
                col = "roof_tile_dk"
            elif rib == 1:
                col = "roof_tile_lt"
            if (y - top) % 8 == 7:
                col = "roof_tile_dk"           # course line between tile rows
            elif (y - top) % 8 == 0 and rib in (2, 3):
                col = "roof_tile_hi"           # light catching each tile's lip
            c.set(x, y, col)
    c.speckle(14, 16, W - 28, 50, "moss_dk", 0.015, rng, only_on="roof_tile")
    # ridge with decorative end tiles (onigawara)
    c.rect(6, 6, W - 12, 7, "roof_tile_dk")
    c.hline(6, 6, W - 12, "roof_tile_hi")
    c.hline(6, 7, W - 12, "roof_tile_lt")
    for x in range(10, W - 10, 8):
        c.set(x, 9, "roof_tile_hi")
    for ex in (2, W - 12):
        c.rect(ex, 3, 10, 11, "roof_tile_dk")
        c.rect(ex + 1, 4, 8, 3, "roof_tile_lt")
        c.ellipse(ex + 3, 6, ex + 7, 10, "roof_tile_hi")
    # eaves: front edge tiles and shadowed underside with rafter ends
    c.rect(0, 72, W, 4, "roof_tile_dk")
    for x in range(0, W, 5):
        c.rect(x, 72, 3, 3, "roof_tile_lt")
        c.set(x + 1, 72, "roof_tile_hi")
    c.rect(4, 76, W - 8, 6, "wood_dkr")
    for x in range(8, W - 8, 10):
        c.rect(x, 76, 3, 3, "wood_dk")

    # --- plaster wall with dark timber frame (y 82..133)
    c.rect(6, 82, W - 12, 52, "plaster")
    c.speckle(8, 84, W - 16, 48, "wall_sh", 0.04, rng)
    c.speckle(8, 120, W - 16, 12, "grime", 0.05, rng)
    for bx in (6, 52, 106, W - 9):
        c.rect(bx, 82, 3, 52, "wood_dk")
        c.vline(bx, 82, 52, "wood")
    c.rect(6, 82, W - 12, 3, "wood_dk")
    c.hline(6, 112, W - 12, "wood_dk")         # tie beam (hidden behind door and windows)

    # left window with open wooden shutters and a flower box
    wx, wy = 16, 90
    c.rect(wx - 1, wy - 1, 30, 22, "wood_dkr")
    c.rect(wx, wy, 28, 20, "glass_dk")
    c.rect(wx, wy, 28, 8, "lamp_glow")         # warm light from inside
    c.rect(wx, wy + 8, 28, 2, "flower_yel")
    for gx in (wx + 9, wx + 18):
        c.vline(gx, wy, 20, "wood_dk")
    c.hline(wx, wy + 10, 28, "wood_dk")
    for sx in (wx - 8, wx + 29):               # shutters with slats
        c.rect(sx, wy - 1, 7, 22, "wood")
        for yy in range(wy + 1, wy + 20, 3):
            c.hline(sx + 1, yy, 5, "wood_dk")
        c.vline(sx, wy - 1, 22, "wood_lt")
    c.rect(wx - 3, wy + 21, 34, 5, "wood")
    c.hline(wx - 3, wy + 21, 34, "wood_lt")
    c.hline(wx - 3, wy + 25, 34, "wood_dkr")
    for fx in range(wx - 1, wx + 30, 3):
        col = ["flower_pink", "flower_wht", "blossom_lt"][(fx // 3) % 3]
        c.set(fx, wy + 20, "leaf")
        c.set(fx + 1, wy + 19, "leaf_dk")
        c.set(fx, wy + 18, col)
        c.set(fx + 1, wy + 20, "leaf_lt")

    # right window: shoji lattice glowing warm
    rx, ry = 116, 88
    c.rect(rx - 2, ry - 2, 36, 30, "wood_dkr")
    c.rect(rx, ry, 32, 26, "lamp_glow")
    for gx in range(rx + 5, rx + 32, 6):
        c.vline(gx, ry, 26, "wood_dk")
    for gy in range(ry + 6, ry + 26, 7):
        c.hline(rx, gy, 32, "wood_dk")
    c.rect(rx + 18, ry + 8, 8, 12, "flower_yel")   # a silhouette of a lamp inside
    c.hline(rx - 3, ry + 27, 38, "wood")
    c.hline(rx - 3, ry + 28, 38, "wood_dkr")

    # entrance: small eave, lamp, nameplate, wind chime, sliding lattice door
    c.rect(60, 80, 40, 5, "roof_tile_dk")
    c.hline(60, 80, 40, "roof_tile_lt")
    c.rect(62, 85, 36, 2, "wood_dkr")
    c.rect(66, 87, 28, 47, "wood_dkr")         # door frame
    c.rect(67, 88, 26, 46, "wood")
    c.vline(80, 88, 46, "wood_dk")
    for dx in (69, 82):                         # lattice glass panels
        c.rect(dx, 91, 10, 26, "glass_dk")
        c.rect(dx, 91, 10, 9, "lamp_glow")
        for gx in range(dx + 3, dx + 10, 3):
            c.vline(gx, 91, 26, "wood_dk")
        for gy in range(91 + 4, 117, 5):
            c.hline(dx, gy, 10, "wood_dk")
    c.rect(69, 120, 23, 12, "wood_dk")         # kick panels
    c.hline(69, 120, 23, "wood_lt")
    c.rect(77, 102, 2, 6, "metal_dk")          # door pulls
    c.rect(83, 102, 2, 6, "metal_dk")
    c.rect(100, 92, 5, 7, "pole")              # wall lamp
    c.rect(101, 93, 3, 5, "lamp_glow")
    c.set(102, 91, "pole")
    c.rect(56, 96, 7, 12, "wood_lt")           # nameplate
    c.vline(59, 98, 8, "ink")
    c.vline(58, 87, 3, "ink")                  # wind chime: string, bell, paper strip
    c.rect(57, 90, 3, 3, "glass_lt")
    c.set(58, 90, "white")
    c.vline(58, 93, 5, "blossom")

    # gas meter and an outdoor AC unit on the right
    c.rect(146, 118, 6, 8, "metal_lt")
    c.set(148, 120, "ink")

    # --- stone foundation with vents, and the entry step (y 134..143)
    c.rect(4, 134, W - 8, 10, "stone_dk")
    c.hline(4, 134, W - 8, "stone")
    for x in range(8, W - 8, 13):
        c.vline(x, 135, 8, "stone_dkr")
    for vx in (24, 128):
        c.rect(vx, 137, 10, 4, "ink")
        for gx in range(vx + 1, vx + 10, 2):
            c.vline(gx, 137, 4, "metal_dk")
    c.speckle(4, 135, W - 8, 8, "moss", 0.05, rng)
    c.rect(62, 134, 36, 10, "stone")           # genkan step
    c.hline(62, 134, 36, "stone_lt")
    c.hline(62, 143, 36, "stone_dkr")
    c.outline("outline")
    c.save(path)
    return c


# ====================================================================== Trees & bushes
def _tree(c, ox, blossom):
    base = ("blossom", "blossom_lt", "blossom_dk", "blossom_dkr") if blossom else ("leaf", "leaf_lt", "leaf_dk", "leaf_dkr")
    mid, lt, dk, dkr = base
    t = Canvas(48, 64)
    # trunk with roots
    t.rect(20, 38, 8, 22, "trunk")
    t.vline(20, 38, 22, "trunk_lt")
    t.vline(27, 38, 22, "trunk_dk")
    t.rect(17, 57, 14, 3, "trunk")
    t.hline(17, 59, 14, "trunk_dk")
    t.set(22, 46, "trunk_dk")
    t.set(25, 51, "trunk_dk")
    # canopy clusters: dark base then lighter highlights
    for (x0, y0, x1, y1) in [(4, 14, 26, 40), (20, 12, 44, 40), (10, 2, 38, 30), (2, 22, 22, 42), (26, 22, 46, 42)]:
        t.ellipse(x0, y0, x1, y1, dkr)
    for (x0, y0, x1, y1) in [(5, 13, 25, 37), (21, 11, 43, 37), (11, 1, 37, 28), (3, 21, 21, 39), (27, 21, 45, 39)]:
        t.ellipse(x0, y0, x1, y1, dk)
    for (x0, y0, x1, y1) in [(7, 12, 23, 32), (22, 10, 40, 32), (12, 1, 34, 24)]:
        t.ellipse(x0, y0, x1, y1, mid)
    for (x0, y0, x1, y1) in [(14, 3, 28, 13), (9, 14, 18, 21), (25, 12, 35, 19)]:
        t.ellipse(x0, y0, x1, y1, lt)
    rng = random.Random(31 + blossom)
    t.speckle(4, 4, 40, 34, "leaf_hi" if not blossom else "white", 0.03, rng, only_on=lt)
    t.speckle(4, 4, 40, 34, dk, 0.06, rng, only_on=mid)
    t.outline("outline")
    # ground shadow first so the tree sits on it
    s = Canvas(48, 64)
    s.ellipse(10, 55, 38, 63, SHADOW)
    s.paste(t, 0, 0)
    c.paste(s, ox, 0)


def _bare_tree(c, ox):
    """A leafless, gnarled tree (recursive branching): the gothic-cute
    counterpart to the blossom tree."""
    import math
    t = Canvas(48, 64)

    def line(x0, y0, x1, y1, width, col):
        steps = max(1, int(max(abs(x1 - x0), abs(y1 - y0))))
        for k in range(steps + 1):
            x = round(x0 + (x1 - x0) * k / steps)
            y = round(y0 + (y1 - y0) * k / steps)
            for w in range(width):
                t.set(x + w, y, col if w < width - 1 or width == 1 else "trunk_dk")

    def branch(x, y, angle, length, depth, seed):
        x1 = x + math.cos(angle) * length
        y1 = y - math.sin(angle) * length
        width = 3 if depth == 0 else (2 if depth == 1 else 1)
        line(x, y, x1, y1, width, "trunk" if depth < 3 else "trunk_lt")
        if depth >= 4:
            if hash2(seed, 7, 3) % 3 == 0:     # a last dusty-pink leaf on some tips
                t.set(round(x1), round(y1), "blossom")
            return
        spread = 0.45 + (hash2(seed, depth, 5) % 20) / 100
        tilt = ((hash2(seed, depth, 9) % 21) - 10) / 60
        branch(x1, y1, angle + spread + tilt, length * 0.68, depth + 1, seed * 2 + 1)
        branch(x1, y1, angle - spread + tilt, length * 0.72, depth + 1, seed * 2 + 2)

    branch(23, 59, math.pi / 2, 17, 0, 1)
    t.rect(19, 57, 10, 3, "trunk")             # roots
    t.hline(19, 59, 10, "trunk_dk")
    t.set(18, 59, "trunk")
    t.set(29, 59, "trunk")
    t.outline("outline")
    s = Canvas(48, 64)
    s.ellipse(12, 56, 36, 63, SHADOW)
    s.paste(t, 0, 0)
    c.paste(s, ox, 0)


def _trunk(t, x, top, bottom, w=6):
    t.rect(x, top, w, bottom - top, "trunk")
    t.vline(x, top, bottom - top, "trunk_lt")
    t.vline(x + w - 1, top, bottom - top, "trunk_dk")
    t.rect(x - 3, bottom - 3, w + 6, 3, "trunk")
    t.hline(x - 3, bottom - 1, w + 6, "trunk_dk")


def _finish_tree(c, t, ox, shadow=(10, 55, 38, 63)):
    t.outline("outline")
    s = Canvas(48, 64)
    s.ellipse(*shadow, SHADOW)
    s.paste(t, 0, 0)
    c.paste(s, ox, 0)


def _cedar_tree(c, ox):
    """Tall Japanese cedar: stacked dark tiers narrowing to a point."""
    t = Canvas(48, 64)
    _trunk(t, 21, 44, 60)
    rng = random.Random(41)
    tiers = [(44, 20), (36, 17), (28, 14), (21, 11), (14, 8), (8, 5)]
    for i, (y, half) in enumerate(tiers):
        pts = [(24 - half, y), (24 + half, y), (24, y - 14)]
        t.polygon(pts, "cedar_dk")
        t.polygon([(24 - half + 2, y - 2), (24 + half - 3, y - 2), (24, y - 13)], "cedar")
        t.polygon([(24 - half + 4, y - 3), (24 - 1, y - 3), (24 - 1, y - 11)], "cedar_lt")
        for k in range(-half + 1, half, 3):  # ragged needle fringe
            t.set(24 + k, y + (k % 2), "cedar_dk")
    t.speckle(6, 0, 36, 44, "leaf_hi", 0.025, rng, only_on="cedar_lt")
    _finish_tree(c, t, ox, (12, 56, 36, 63))


def _clustered_canopy(t, clusters, cols, seed, hi):
    mid, lt, dk, dkr = cols
    for (x0, y0, x1, y1) in clusters:
        t.ellipse(x0, y0 + 1, x1, y1 + 1, dkr)
    for (x0, y0, x1, y1) in clusters:
        t.ellipse(x0 + 1, y0, x1 - 1, y1 - 2, dk)
    for (x0, y0, x1, y1) in clusters:
        t.ellipse(x0 + 2, y0, x1 - 4, y1 - 5, mid)
    for (x0, y0, x1, y1) in clusters[:4]:
        t.ellipse(x0 + 3, y0 + 1, x0 + (x1 - x0) // 2, y0 + (y1 - y0) // 3, lt)
    rng = random.Random(seed)
    t.speckle(2, 0, 44, 46, hi, 0.03, rng, only_on=lt)
    t.speckle(2, 0, 44, 46, dk, 0.05, rng, only_on=mid)


def _maple_tree(c, ox):
    """Autumn maple: layered, wide crown in muted crimson with falling leaves."""
    t = Canvas(48, 64)
    _trunk(t, 21, 34, 60)
    t.vline(18, 30, 8, "trunk")   # forked branches
    t.vline(29, 28, 9, "trunk")
    clusters = [(1, 18, 22, 36), (24, 16, 47, 35), (8, 8, 30, 28), (19, 4, 42, 24), (4, 4, 20, 20), (12, 22, 36, 40)]
    _clustered_canopy(t, clusters, ("maple", "maple_lt", "maple_dk", "maple_dkr"), 43, "blossom_lt")
    for (x, y) in [(6, 46), (39, 50), (31, 57), (10, 56)]:  # a few leaves on the ground
        t.set(x, y, "maple")
        t.set(x + 1, y, "maple_dk")
    _finish_tree(c, t, ox, (6, 55, 42, 63))


def _willow_tree(c, ox):
    """Weeping willow: a rounded top with long hanging strands."""
    t = Canvas(48, 64)
    _trunk(t, 21, 30, 60)
    t.ellipse(6, 2, 42, 26, "leaf_dkr")
    t.ellipse(8, 2, 40, 23, "leaf_dk")
    t.ellipse(12, 3, 34, 16, "leaf")
    t.ellipse(15, 4, 26, 10, "leaf_lt")
    for i, x in enumerate(range(4, 45, 2)):  # strands of differing length
        top = 12 + abs(x - 24) // 4
        length = 22 + hash2(x, 3, 7) % 18 - abs(x - 24) // 3
        col = "leaf_dk" if i % 3 else "leaf"
        for y in range(top, min(62, top + length)):
            sway = 1 if (y // 7 + i) % 4 == 0 else 0
            t.set(x + sway, y, col)
        t.set(x, min(61, top + length), "leaf_lt")
    _finish_tree(c, t, ox, (8, 55, 40, 63))


def _ginkgo_tree(c, ox):
    """Ginkgo in autumn: an upright, oval crown in pale gold-grey."""
    t = Canvas(48, 64)
    _trunk(t, 21, 36, 60)
    clusters = [(10, 2, 38, 24), (6, 14, 26, 38), (22, 14, 42, 38), (12, 20, 36, 42), (14, 0, 32, 14)]
    _clustered_canopy(t, clusters, ("ginkgo", "ginkgo_lt", "ginkgo_dk", "ginkgo_dkr"), 47, "cream")
    rng = random.Random(48)
    for _ in range(9):  # fan-shaped leaves scattered at the foot
        x, y = rng.randint(8, 40), rng.randint(52, 62)
        t.set(x, y, "ginkgo_lt")
        t.set(x + 1, y, "ginkgo")
    _finish_tree(c, t, ox, (10, 55, 38, 63))


TREE_VARIANTS = 7


def trees(path):
    """Variants: 0 dark leafy, 1 dusty-pink blossom, 2 bare, 3 cedar, 4 autumn maple,
    5 weeping willow, 6 ginkgo."""
    c = Canvas(48 * TREE_VARIANTS, 64)
    _tree(c, 0, False)
    _tree(c, 48, True)
    _bare_tree(c, 96)
    _cedar_tree(c, 144)
    _maple_tree(c, 192)
    _willow_tree(c, 240)
    _ginkgo_tree(c, 288)
    c.save(path)


def bushes(path):
    c = Canvas(64, 24)
    for i, flowers in enumerate((False, True)):
        b = Canvas(32, 24)
        b.ellipse(2, 18, 29, 23, SHADOW)
        t = Canvas(32, 24)
        t.ellipse(3, 6, 28, 22, "leaf_dkr")
        t.ellipse(4, 5, 27, 20, "leaf_dk")
        t.ellipse(6, 4, 22, 16, "leaf")
        t.ellipse(9, 4, 17, 9, "leaf_lt")
        rng = random.Random(55 + i)
        t.speckle(5, 5, 22, 12, "leaf_hi", 0.05, rng, only_on="leaf")
        if flowers:
            for fx, fy in [(9, 8), (16, 6), (21, 11), (12, 14), (19, 16)]:
                t.set(fx, fy, "flower_pink")
                t.set(fx + 1, fy, "flower_wht")
        t.outline("outline")
        b.paste(t, 0, 0)
        c.paste(b, i * 32, 0)
    c.save(path)


# ====================================================================== Street furniture
def bench(path):
    c = Canvas(32, 24)
    c.ellipse(2, 19, 29, 23, SHADOW)
    t = Canvas(32, 24)
    # legs
    for lx in (4, 26):
        t.rect(lx, 12, 2, 10, "pole")
    # backrest slats
    for y in (2, 6):
        t.rect(2, y, 28, 3, "wood")
        t.hline(2, y, 28, "wood_lt")
        t.hline(2, y + 2, 28, "wood_dk")
    t.rect(5, 9, 2, 4, "pole")
    t.rect(25, 9, 2, 4, "pole")
    # seat
    t.rect(1, 12, 30, 5, "wood")
    t.hline(1, 12, 30, "wood_lt")
    t.hline(1, 14, 30, "wood_dk")
    t.hline(1, 16, 30, "wood_dkr")
    t.set(27, 13, "wood_dkr")  # the tiny carved cat
    t.set(28, 13, "wood_dkr")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def vending_machine(path):
    c = Canvas(24, 40)
    c.ellipse(1, 35, 22, 39, SHADOW)
    t = Canvas(24, 40)
    t.rect(1, 1, 22, 37, "cs_green")
    t.vline(22, 1, 37, "cs_green_dk")
    t.vline(1, 1, 37, "cs_green_lt")
    t.rect(3, 3, 18, 4, "lamp_glow")  # header panel
    t.hline(3, 6, 18, "flower_yel")
    t.rect(3, 9, 18, 16, "glass_dkr")
    can_colors = ["cs_red", "cs_orange", "white", "flower_yel", "shirt", "cs_red"]
    for row, y in enumerate((10, 15, 20)):
        for k, x in enumerate(range(4, 20, 3)):
            col = can_colors[(k + row) % len(can_colors)]
            t.rect(x, y, 2, 4, col)
            t.set(x, y, "white")
    t.rect(4, 27, 8, 2, "metal_dk")  # buttons
    t.rect(15, 26, 4, 4, "metal_lt")  # coin slot
    t.set(17, 27, "ink")
    t.rect(4, 31, 16, 5, "ink")  # dispenser
    t.hline(4, 31, 16, "metal_dk")
    # out of order sticky note
    t.rect(13, 11, 7, 6, "flower_yel")
    t.hline(14, 13, 5, "rust")
    t.hline(14, 15, 4, "rust")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def mailbox(path):
    c = Canvas(16, 28)
    c.ellipse(3, 24, 12, 27, SHADOW)
    t = Canvas(16, 28)
    t.rect(7, 12, 3, 14, "wood")
    t.vline(9, 12, 14, "wood_dk")
    t.round_rect(2, 3, 12, 10, 3, "cs_green")
    t.rect(2, 9, 12, 4, "cs_green_dk")
    t.hline(4, 4, 7, "cs_green_lt")
    t.rect(3, 7, 9, 1, "ink")  # letter slot
    t.rect(13, 2, 2, 6, "cs_red")  # flag
    t.rect(11, 2, 3, 2, "cs_red")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def street_lamp(path):
    c = Canvas(16, 48)
    c.ellipse(3, 44, 12, 47, SHADOW)
    t = Canvas(16, 48)
    t.rect(7, 8, 2, 37, "pole")
    t.vline(7, 8, 37, "pole_lt")
    t.rect(5, 42, 6, 4, "pole")
    t.rect(3, 2, 10, 3, "pole")
    t.rect(4, 5, 8, 5, "lamp_glow")
    t.hline(4, 9, 8, "flower_yel")
    t.set(5, 6, "white")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def trash_bins(path):
    c = Canvas(24, 24)
    c.ellipse(1, 19, 22, 23, SHADOW)
    t = Canvas(24, 24)
    for bx, label in ((1, "glass"), (12, "cs_green")):
        t.rect(bx, 4, 11, 17, "cream")
        t.vline(bx + 10, 4, 17, "cream_sh")
        t.rect(bx, 2, 11, 3, "metal_lt")
        t.rect(bx + 3, 3, 5, 1, "ink")
        t.rect(bx + 2, 9, 7, 3, label)
        t.hline(bx, 20, 11, "cream_sh")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def crates(path):
    """Plastic delivery crates, stacked."""
    c = Canvas(32, 24)
    c.ellipse(1, 19, 30, 23, SHADOW)
    t = Canvas(32, 24)

    def crate(x, y, col, dk):
        t.rect(x, y, 14, 9, col)
        t.hline(x, y + 8, 14, dk)
        for gx in range(x + 2, x + 13, 3):
            t.rect(gx, y + 3, 2, 3, dk)
        t.hline(x, y, 14, "white")

    crate(2, 12, "cs_orange", "cs_orange_dk")
    crate(16, 12, "cs_green", "cs_green_dk")
    crate(8, 3, "cs_orange", "cs_orange_dk")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def notice_board(path):
    c = Canvas(32, 40)
    c.ellipse(3, 35, 28, 39, SHADOW)
    t = Canvas(32, 40)
    for lx in (4, 26):
        t.rect(lx, 18, 2, 20, "wood_dk")
    t.rect(1, 3, 30, 18, "wood")
    t.rect(3, 5, 26, 14, "dirt")  # cork
    t.hline(1, 3, 30, "wood_lt")
    t.hline(1, 20, 30, "wood_dkr")
    t.polygon([(0, 3), (16, 0), (31, 3)], "roof_tile")
    papers = [(5, 6, 7, 8, "paper"), (13, 7, 6, 6, "flower_yel"), (21, 6, 6, 9, "paper"), (8, 13, 8, 5, "blossom_lt")]
    for x, y, w, h, col in papers:
        t.rect(x, y, w, h, col)
        t.set(x + w // 2, y, "cs_red")
        t.hline(x + 1, y + 2, w - 2, "paper_sh")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


# ====================================================================== Added detail props
def utility_pole(path):
    """Wooden utility pole with a small street light and two sagging wires that
    reach the next pole 96 px to the right. Variant 1 has a crow on the wire."""
    W, H = 112, 72
    c = Canvas(W * 2, H)
    for v in range(2):
        f = Canvas(W, H)
        f.ellipse(2, 67, 14, 71, SHADOW)
        t = Canvas(W, H)
        t.rect(6, 4, 4, 66, "wood_dk")
        t.vline(6, 4, 66, "wood")
        t.rect(2, 8, 12, 2, "pole")            # crossarm
        for ix in (3, 12):
            t.set(ix, 7, "cream_sh")           # insulators
        t.rect(9, 30, 6, 2, "pole")            # street light arm
        t.rect(13, 32, 4, 2, "lamp_glow")
        t.rect(5, 44, 6, 8, "cream")           # address plate
        t.hline(6, 46, 4, "ink")
        t.hline(6, 48, 3, "ink")
        t.outline("outline")
        f.paste(t, 0, 0)
        for wy in (8, 12):                     # wires, drawn after the outline
            for x in range(14, W):
                sag = int(6 * (1 - ((x - 14) / (W - 14) * 2 - 1) ** 2))
                f.set(x, wy + sag, "wire")
        if v == 1:                             # crow perched mid-span
            cx, cy = 58, 8 + 6 - 1
            crow = Canvas(10, 8)
            crow.rect(2, 2, 5, 4, "cat")
            crow.rect(6, 1, 2, 2, "cat")
            crow.set(8, 2, "metal_dk")         # beak
            crow.set(7, 1, "cat_eye")
            crow.hline(0, 3, 2, "cat")         # tail
            crow.set(4, 6, "metal_dk")
            crow.set(5, 6, "metal_dk")
            crow.set(3, 2, "cat_lt")
            crow.outline("outline")
            f.paste(crow, cx - 4, cy - 7)
        c.paste(f, v * W, 0)
    c.save(path)


def potted_plants(path):
    """Variant 0: leafy plant in a dark pot. Variant 1: dusty-pink flowers."""
    c = Canvas(32, 24)
    for v in range(2):
        f = Canvas(16, 24)
        f.ellipse(2, 20, 13, 23, SHADOW)
        t = Canvas(16, 24)
        t.rect(4, 14, 8, 7, "roof_tile")
        t.hline(3, 14, 10, "roof_tile_lt")
        t.vline(11, 15, 6, "roof_tile_dk")
        if v == 0:
            for x0, y0, x1, y1 in [(2, 4, 9, 14), (7, 2, 14, 13), (4, 0, 11, 10)]:
                t.ellipse(x0, y0, x1, y1, "leaf_dk")
            t.ellipse(5, 2, 10, 8, "leaf")
            t.set(6, 3, "leaf_hi")
            t.set(10, 6, "leaf_lt")
        else:
            t.ellipse(3, 6, 12, 14, "leaf_dk")
            for x, y in [(5, 6), (9, 5), (7, 9), (11, 9), (4, 10)]:
                t.set(x, y, "flower_pink")
                t.set(x + 1, y, "blossom_lt")
                t.set(x, y + 1, "blossom_dk")
        t.outline("outline")
        f.paste(t, 0, 0)
        c.paste(f, v * 16, 0)
    c.save(path)


def bicycle(path):
    c = Canvas(32, 24)
    c.ellipse(2, 19, 29, 23, SHADOW)
    t = Canvas(32, 24)
    for wx in (7, 24):                         # wheels
        t.ellipse(wx - 6, 9, wx + 6, 21, "ink")
        t.ellipse(wx - 5, 10, wx + 5, 20, (0, 0, 0, 0))
        t.ellipse(wx - 1, 14, wx + 1, 16, "metal")
    for a, b in [((7, 15), (14, 15)), ((14, 15), (20, 8)), ((20, 8), (24, 15)), ((14, 15), (12, 8)), ((12, 8), (20, 8))]:
        steps = max(abs(b[0] - a[0]), abs(b[1] - a[1]))
        for k in range(steps + 1):
            t.set(round(a[0] + (b[0] - a[0]) * k / steps), round(a[1] + (b[1] - a[1]) * k / steps), "cs_green_dk")
    t.rect(10, 6, 5, 2, "ink")                 # saddle
    t.rect(19, 4, 3, 2, "metal_lt")            # handlebar
    t.rect(19, 6, 6, 3, "metal_dk")            # front basket
    t.hline(19, 6, 6, "metal_lt")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def traffic_mirror(path):
    """The round orange-rimmed corner mirror found at Japanese crossings."""
    c = Canvas(16, 48)
    c.ellipse(4, 44, 11, 47, SHADOW)
    t = Canvas(16, 48)
    t.rect(7, 12, 2, 33, "cs_orange_dk")
    t.vline(7, 12, 33, "cs_orange")
    t.ellipse(1, 0, 14, 13, "cs_orange")
    t.ellipse(2, 1, 13, 12, "glass_dk")
    t.ellipse(3, 2, 10, 8, "glass")
    t.set(4, 3, "glass_lt")
    t.set(5, 3, "glass_lt")
    t.set(4, 4, "glass_lt")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def black_cat(path):
    """A small black cat curled up asleep (single frame)."""
    c = Canvas(16, 12)
    c.ellipse(1, 8, 14, 11, SHADOW)
    t = Canvas(16, 12)
    t.ellipse(2, 3, 13, 10, "cat")             # curled body
    t.ellipse(1, 4, 7, 9, "cat")               # head tucked in
    t.set(2, 3, "cat")                         # ears
    t.set(5, 3, "cat")
    t.hline(3, 7, 2, "cat_lt")                 # closed eye
    t.hline(8, 4, 3, "cat_lt")                 # fur highlight
    t.hline(9, 9, 5, "cat_lt")                 # tail wrapped around
    t.set(14, 8, "cat")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def stone_lantern(path):
    c = Canvas(16, 32)
    c.ellipse(1, 28, 14, 31, SHADOW)
    t = Canvas(16, 32)
    t.rect(4, 26, 8, 3, "stone_dk")            # base
    t.rect(6, 17, 4, 9, "stone")               # shaft
    t.vline(9, 17, 9, "stone_dk")
    t.rect(3, 14, 10, 3, "stone_dk")           # platform
    t.rect(4, 8, 8, 6, "stone")                # light box
    t.rect(6, 9, 4, 4, "lamp_glow")
    t.vline(9, 9, 4, "flower_yel")
    t.polygon([(1, 8), (8, 2), (14, 8)], "stone_dkr")   # roof
    t.hline(2, 7, 12, "stone_dk")
    t.rect(7, 0, 2, 2, "stone_dkr")
    t.speckle(3, 2, 10, 26, "moss", 0.06, random.Random(8), only_on="stone")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def umbrella_stand(path):
    c = Canvas(16, 24)
    c.ellipse(1, 20, 14, 23, SHADOW)
    t = Canvas(16, 24)
    t.rect(3, 12, 10, 9, "metal_dk")
    t.hline(3, 12, 10, "metal_lt")
    t.vline(12, 13, 8, "pole")
    for x, top, col in ((5, 3, "ink"), (8, 1, "blossom_dk"), (10, 4, "glass_lt")):
        t.vline(x, top, 12 - top, col)          # furled umbrellas
        t.set(x - 1, top + 3, col)
        t.set(x, top - 1, "metal")              # tips / handles
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


# ====================================================================== Surroundings (round 2)
def bus_stop(path):
    """A small bus shelter: tin roof on posts, a bench, a timetable sign. 48x48."""
    c = Canvas(48, 48)
    c.ellipse(2, 43, 45, 47, SHADOW)
    t = Canvas(48, 48)
    for px in (4, 40):                              # posts
        t.rect(px, 10, 3, 34, "metal_dk")
        t.vline(px, 10, 34, "metal")
    t.rect(1, 4, 46, 7, "roof_tile")                # tin roof
    t.hline(1, 4, 46, "roof_tile_hi")
    for x in range(3, 46, 4):
        t.vline(x, 5, 5, "roof_tile_dk")
    t.hline(1, 10, 46, "roof_tile_dk")
    t.rect(7, 12, 33, 20, "glass_dk")               # back panel
    t.hline(7, 12, 33, "glass_lt")
    t.rect(10, 15, 12, 9, "paper")                  # timetable
    for y in (17, 19, 21):
        t.hline(11, y, 10, "stone_dk")
    t.rect(8, 33, 32, 4, "wood")                    # bench
    t.hline(8, 33, 32, "wood_lt")
    t.hline(8, 36, 32, "wood_dkr")
    for lx in (10, 36):
        t.rect(lx, 37, 2, 6, "pole")
    t.rect(26, 24, 8, 8, "ink")                     # a forgotten black umbrella
    t.set(30, 23, "metal")
    t.outline("outline")
    c.paste(t, 0, 0)
    sign = Canvas(48, 48)                           # stop sign on a pole, right side
    sign.ellipse(41, 0, 47, 6, "cs_green")
    sign.ellipse(42, 1, 46, 5, "cream")
    sign.outline("outline")
    c.paste(sign, 0, 0)
    c.save(path)


def hokora(path):
    """A tiny roadside shrine on a stone base, with offerings. 24x32."""
    c = Canvas(24, 32)
    c.ellipse(1, 27, 22, 31, SHADOW)
    t = Canvas(24, 32)
    t.rect(3, 22, 18, 7, "stone_dk")                # stone base
    t.hline(3, 22, 18, "stone")
    t.speckle(3, 23, 18, 6, "moss", 0.15, random.Random(3))
    t.rect(6, 11, 12, 11, "wood")                   # shrine box
    t.vline(6, 11, 11, "wood_lt")
    t.vline(17, 11, 11, "wood_dk")
    t.rect(9, 14, 6, 7, "wood_dkr")                 # doors
    t.vline(12, 14, 7, "wood_dk")
    t.polygon([(2, 12), (12, 4), (21, 12)], "roof_tile")   # little gabled roof
    t.hline(2, 11, 20, "roof_tile_hi")
    t.hline(3, 12, 18, "roof_tile_dk")
    t.rect(11, 2, 2, 3, "roof_tile_dk")
    t.hline(6, 13, 12, "white")                     # paper streamer
    t.set(9, 14, "white")
    t.set(15, 14, "white")
    t.rect(5, 19, 2, 3, "flower_pink")              # offerings: flowers and a cup
    t.rect(17, 20, 3, 2, "cream")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def laundry_pole(path):
    """Two posts, a bamboo pole, and laundry drying. 48x40."""
    c = Canvas(48, 40)
    c.ellipse(2, 35, 45, 39, SHADOW)
    t = Canvas(48, 40)
    for px in (3, 42):
        t.rect(px, 6, 3, 32, "metal_dk")
        t.vline(px, 6, 32, "metal")
        t.rect(px - 1, 5, 5, 2, "metal_lt")
    t.rect(2, 7, 44, 2, "dirt_lt")                  # bamboo pole
    for x in range(6, 44, 7):
        t.set(x, 7, "dirt_dk")
    items = [(8, 9, 9, 11, "white", "cream_sh"), (19, 9, 8, 14, "ink", "cat_lt"),
             (29, 9, 6, 8, "blossom_lt", "blossom_dk"), (36, 9, 5, 7, "glass_lt", "glass")]
    for x, y, w, h, col, sh in items:
        t.rect(x, y, w, h, col)
        t.vline(x + w - 1, y, h, sh)
        t.set(x + 1, y, "metal_dk")                 # pegs
        t.set(x + w - 2, y, "metal_dk")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def firewood(path):
    """A covered firewood stack. 32x24."""
    c = Canvas(32, 24)
    c.ellipse(1, 19, 30, 23, SHADOW)
    t = Canvas(32, 24)
    t.rect(1, 3, 30, 3, "roof_tile")                # tin cover
    t.hline(1, 3, 30, "roof_tile_hi")
    for px in (2, 28):
        t.rect(px, 6, 2, 15, "wood_dkr")
    t.rect(4, 7, 24, 14, "wood_dkr")               # dark gaps between logs
    for row, y in enumerate((7, 11, 15)):
        for k in range(5):
            x = 4 + k * 5 + (2 if row % 2 else 0)
            if x > 24:
                continue
            t.rect(x, y, 4, 4, "wood_lt")             # log end grain
            t.set(x, y, "wood_dkr")
            t.set(x + 3, y + 3, "wood_dk")
            t.set(x + 1, y + 1, "dirt_lt")
            t.set(x + 2, y + 2, "wood")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def garbage_station(path):
    """Neighbourhood garbage point: bags under a net, a sorting sign. 32x28."""
    c = Canvas(32, 28)
    c.ellipse(1, 23, 30, 27, SHADOW)
    t = Canvas(32, 28)
    t.rect(24, 2, 2, 22, "pole")                    # sign post
    t.rect(20, 2, 10, 8, "cream")
    t.hline(21, 4, 8, "cs_green_dk")
    t.hline(21, 6, 6, "ink")
    for x, y, r in ((7, 18, 6), (15, 17, 6), (11, 13, 5), (20, 19, 4)):
        t.ellipse(x - r, y - r, x + r, y + r, "white")
        t.ellipse(x - r + 2, y - r + 2, x + r - 1, y + r - 1, "cream_sh")
        t.set(x, y - r, "ink")                      # knots
    for x in range(1, 27, 3):                       # net
        for y in range(8, 25, 3):
            if t.opaque(x, y):
                t.set(x, y, "cs_green_dk")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def ac_unit(path):
    """Outdoor air-conditioner unit on a stand. 24x20."""
    c = Canvas(24, 20)
    c.ellipse(1, 16, 22, 19, SHADOW)
    t = Canvas(24, 20)
    t.rect(1, 2, 22, 13, "metal_lt")
    t.hline(1, 2, 22, "white")
    t.vline(22, 2, 13, "metal")
    t.ellipse(3, 4, 13, 13, "metal")
    t.ellipse(6, 7, 10, 10, "metal_dk")
    for gx in range(4, 13, 2):
        t.vline(gx, 5, 8, "metal_dk")
    t.rect(16, 5, 4, 2, "metal_dk")
    t.rect(2, 15, 2, 3, "pole")
    t.rect(20, 15, 2, 3, "pole")
    t.vline(22, 0, 3, "pole")                       # pipe up the wall
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)


def chalk_sign(path):
    """A-frame chalkboard sign: 'Soon' with a little doodled cat. 28x28."""
    c = Canvas(28, 28)
    c.ellipse(2, 24, 25, 27, SHADOW)
    t = Canvas(28, 28)
    t.polygon([(0, 25), (4, 1), (23, 1), (27, 25)], "wood")
    t.hline(4, 1, 20, "wood_lt")
    t.rect(2, 3, 24, 17, "ink")
    tw = font.text_width("Soon")
    font.draw_text(t, 2 + (24 - tw) // 2, 5, "Soon", "white")
    for x, y in ((11, 15), (16, 15), (10, 14), (17, 14)):   # doodle: cat face
        t.set(x, y, "blossom_lt")
    t.hline(12, 17, 4, "blossom_lt")
    t.set(13, 16, "blossom")
    t.hline(5, 22, 18, "wood_dk")
    t.outline("outline")
    c.paste(t, 0, 0)
    c.save(path)
