"""Town Square buildings and landmarks (Milestone 2): four shopfronts, a fountain
and a town clock. One shared shopfront painter keeps the shops consistent while
each gets its own sign, awning, roof and window display. All designs are original.
"""
import random

from pixel import Canvas, hash2
from palette import SHADOW
import font

W, H = 144, 128
DOOR_W = 24


def _roof(c, style, accent):
    if style == "kawara":   # tiled roof with ribs and a ridge
        c.polygon([(0, 34), (8, 6), (136, 6), (143, 34)], "roof_tile_dk")
        c.polygon([(2, 32), (10, 8), (134, 8), (141, 32)], "roof_tile")
        for x in range(10, 136, 6):
            c.vline(x, 9, 22, "roof_tile_lt")
            c.set(x, 31, "roof_tile_hi")
        c.rect(6, 3, 132, 5, "roof_tile_dk")
        c.hline(6, 3, 132, "roof_tile_hi")
        c.rect(0, 32, W, 4, "roof_tile_dk")
        c.hline(0, 32, W, "roof_tile_hi")
    else:                   # flat roof with a parapet, a vent and a planter
        c.rect(2, 6, 140, 28, "roof_flat")
        c.speckle(2, 6, 140, 28, "roof_flat_dk", 0.06, random.Random(len(accent)))
        c.rect(0, 2, W, 5, "wall_sh")
        c.hline(0, 2, W, "wall")
        c.rect(0, 30, W, 6, "wall_sh")
        c.hline(0, 30, W, "wall")
        c.rect(14, 12, 14, 10, "metal")
        c.hline(14, 12, 14, "metal_lt")
        c.rect(104, 14, 26, 8, "wood_dk")
        for x in range(106, 128, 4):
            c.rect(x, 10, 3, 4, accent)
            c.set(x + 1, 9, "leaf_lt")


def _awning(c, y, a, b):
    """Striped scalloped awning."""
    c.rect(4, y, 136, 10, a)
    for x in range(4, 140, 12):
        c.rect(x, y, 6, 10, b)
    for x in range(4, 140, 6):
        c.ellipse(x, y + 8, x + 5, y + 13, a if (x // 6) % 2 else b)
    c.hline(4, y, 136, "white")
    c.hline(4, y + 1, 136, "cream_sh")


def _window_display(c, x, y, w, h, kind, rng):
    c.rect(x, y, w, h, "glass_dk")
    c.rect(x + 1, y + 1, w - 2, h - 2, "glass")
    c.rect(x + 2, y + 2, w - 6, h // 2 - 2, "lamp_glow")  # warm lit interior
    c.speckle(x + 2, y + 2, w - 6, h // 2 - 2, "warm_light", 0.2, rng)
    shelf = y + h - 9
    c.hline(x + 1, shelf, w - 2, "wood_dk")
    if kind == "cups":
        for k in range(x + 4, x + w - 6, 7):
            c.rect(k, shelf - 4, 4, 4, "cream")
            c.set(k + 4, shelf - 3, "cream")
            c.set(k + 1, shelf - 6, "cloud")       # steam
        c.rect(x + 3, y + 3, 10, 7, "ink")         # chalk menu
        c.hline(x + 4, y + 5, 7, "paper")
        c.hline(x + 4, y + 7, 5, "paper")
    elif kind == "books":
        k = x + 3
        while k < x + w - 4:
            bw, bh = rng.randint(2, 3), rng.randint(6, 9)
            c.rect(k, shelf - bh, bw, bh, rng.choice(["flower_red", "cs_green", "paper", "flower_pur", "ginkgo", "fabric_lt"]))
            k += bw
        c.rect(x + w // 2 - 4, y + 4, 8, 10, "paper")   # a featured book
        c.hline(x + w // 2 - 3, y + 6, 6, "ink")
    elif kind == "bread":
        for k in range(x + 3, x + w - 8, 9):
            c.ellipse(k, shelf - 5, k + 7, shelf, "ginkgo_dk")
            c.ellipse(k + 1, shelf - 5, k + 6, shelf - 2, "ginkgo")
            c.set(k + 3, shelf - 4, "ginkgo_lt")
        c.rect(x + 3, y + 4, w - 8, 3, "cream")
    else:  # flowers
        for k in range(x + 3, x + w - 4, 6):
            c.rect(k, shelf - 4, 5, 4, "pole_lt")
            col = ["flower_pink", "flower_wht", "flower_pur", "flower_red", "blossom_lt"][(k // 6) % 5]
            c.ellipse(k - 1, shelf - 10, k + 5, shelf - 4, "leaf")
            for j in range(3):
                c.set(k + j * 2, shelf - 9 + j % 2, col)
    c.vline(x + 2, y + 2, h - 4, "glass_lt")
    c.set(x + 4, y + 2, "white")


def _sign(c, y, text, board, ink):
    tw = font.text_width(text)
    bw = tw + 14
    bx = (W - bw) // 2
    c.rect(bx, y, bw, 13, "outline")
    c.rect(bx + 1, y + 1, bw - 2, 11, board)
    c.hline(bx + 1, y + 1, bw - 2, "white")
    font.draw_text(c, bx + 7, y + 3, text, ink)


def shopfront(path, name, roof, wall, awning, sign_board, sign_ink, window, door_style, extra=None):
    """A two-tile-deep shop facade, 144x128. The door is centered (x 60-83)."""
    c = Canvas(W, H)
    rng = random.Random(hash2(len(name), ord(name[0]), 11))
    _roof(c, roof, awning[0])
    # facade
    c.rect(0, 36, W, 82, wall[0])
    c.speckle(0, 36, W, 82, wall[1], 0.05, rng)
    c.rect(0, 36, 4, 82, wall[1])
    c.rect(140, 36, 4, 82, wall[2])
    c.hline(0, 36, W, wall[2])
    _sign(c, 40, name, sign_board, sign_ink)
    _awning(c, 56, *awning)
    # windows either side of the door
    _window_display(c, 8, 72, 46, 34, window, rng)
    _window_display(c, 90, 72, 46, 34, window, rng)
    # door
    dx = (W - DOOR_W) // 2
    c.rect(dx - 2, 68, DOOR_W + 4, 50, "wood_dkr")
    if door_style == "glass":
        c.rect(dx, 70, DOOR_W, 48, "glass_dk")
        c.rect(dx + 2, 72, DOOR_W - 4, 30, "glass")
        c.rect(dx + 3, 73, 6, 6, "lamp_glow")
        c.vline(dx + DOOR_W // 2, 70, 48, "metal_dk")
    else:
        c.rect(dx, 70, DOOR_W, 48, "wood")
        c.rect(dx + 3, 73, DOOR_W - 6, 14, "glass")
        c.rect(dx + 3, 90, DOOR_W - 6, 24, "wood_dk")
        c.rect(dx + 4, 91, DOOR_W - 8, 22, "wood")
    c.rect(dx + DOOR_W - 5, 94, 2, 4, "metal_lt")
    c.rect(dx + 4, 80, DOOR_W - 8, 7, "paper")      # CLOSED / hours card
    c.hline(dx + 5, 82, DOOR_W - 10, "cs_red")
    c.hline(dx + 5, 84, DOOR_W - 13, "ink")
    # lamps, planters and a foundation
    for lx in (dx - 8, dx + DOOR_W + 5):
        c.rect(lx, 74, 3, 5, "lamp_glow")
        c.hline(lx - 1, 73, 5, "pole")
    c.rect(0, 118, W, 10, "stone_dk")
    c.hline(0, 118, W, "stone_lt")
    for x in range(8, W, 16):
        c.vline(x, 119, 9, "stone_dkr")
    c.rect(dx - 2, 118, DOOR_W + 4, 3, "stone_lt")  # entry step
    for px in (2, 130):
        c.rect(px, 106, 12, 10, "wood_dk")
        c.hline(px, 106, 12, "wood")
        c.ellipse(px, 98, px + 11, 108, "leaf_dk")
        c.ellipse(px + 2, 98, px + 9, 104, "leaf")
        c.set(px + 4, 100, awning[1] if awning[1] not in ("white", "cream") else "flower_pink")
    if extra:
        extra(c, rng)
    c.outline("outline")
    c.save(path)
    return c


def _cafe_extra(c, rng):
    # a hanging coffee-cup sign on a bracket
    c.hline(124, 44, 14, "pole")
    c.rect(128, 45, 10, 9, "wood")
    c.rect(130, 47, 5, 5, "cream")
    c.set(135, 49, "cream")


def _books_extra(c, rng):
    c.rect(12, 108, 22, 9, "wood_dk")               # a sidewalk bargain cart
    c.rect(13, 104, 20, 5, "wood")
    for x in range(14, 32, 3):
        c.rect(x, 101, 2, 4, rng.choice(["paper", "flower_red", "cs_green", "ginkgo"]))


def _bakery_extra(c, rng):
    c.rect(66, 8, 12, 18, "brick")                  # oven chimney with smoke
    c.hline(66, 8, 12, "brick_lt")
    for i, (x, y) in enumerate([(71, 4), (74, 1), (69, 0)]):
        c.set(x, y, "cloud")


def _flowers_extra(c, rng):
    for x in range(100, 136, 8):                    # buckets out front
        c.rect(x, 110, 6, 7, "metal")
        c.ellipse(x - 1, 103, x + 7, 111, "leaf")
        c.set(x + 2, 105, "flower_pink")
        c.set(x + 4, 104, "flower_wht")


SHOPS = {
    "cafe": dict(name="Lantern Cafe", roof="flat", wall=("plaster", "wall_sh", "wall_dk"),
                 awning=("fabric_dk", "cream"), sign_board="wood_dk", sign_ink="cream",
                 window="cups", door_style="glass", extra=_cafe_extra),
    "bookstore": dict(name="Hanamori Books", roof="kawara", wall=("wood", "wood_dk", "wood_dkr"),
                      awning=("cs_green_dk", "cream_sh"), sign_board="cream", sign_ink="ink",
                      window="books", door_style="wood", extra=_books_extra),
    "bakery": dict(name="Brooks Bakery", roof="kawara", wall=("brick_lt", "brick", "brick_dk"),
                   awning=("cs_orange_dk", "cream"), sign_board="cream", sign_ink="brick_dk",
                   window="bread", door_style="wood", extra=_bakery_extra),
    "flower_shop": dict(name="Petal & Stem", roof="flat", wall=("plaster_in_lt", "plaster_in", "plaster_in_sh"),
                        awning=("blossom_dk", "blossom_lt"), sign_board="white", sign_ink="blossom_dkr",
                        window="flowers", door_style="glass", extra=_flowers_extra),
}


def fountain(path):
    """Round stone fountain with a two-tier basin and falling water."""
    c = Canvas(72, 56)
    c.ellipse(2, 20, 70, 54, SHADOW)
    c.ellipse(2, 18, 69, 50, "stone_dkr")             # outer rim
    c.ellipse(3, 17, 68, 47, "stone_lt")
    c.ellipse(7, 20, 64, 44, "stone")
    c.ellipse(9, 22, 62, 42, "puddle")                # water
    c.ellipse(11, 23, 60, 40, "puddle_lt")
    c.ellipse(14, 25, 57, 38, "glass_dk")
    for (x, y) in [(18, 30), (48, 33), (26, 37), (44, 27)]:
        c.hline(x, y, 4, "puddle_hi")
    c.rect(32, 14, 8, 20, "stone_dk")                 # column
    c.vline(32, 14, 20, "stone_lt")
    c.ellipse(22, 8, 50, 18, "stone_dkr")             # upper bowl
    c.ellipse(23, 7, 49, 16, "stone_lt")
    c.ellipse(26, 8, 46, 14, "puddle_lt")
    c.rect(34, 1, 4, 8, "stone")                      # spout
    for x in (24, 48):                                # falling water
        for y in range(15, 30, 2):
            c.set(x + (1 if y % 4 else 0), y, "puddle_hi")
    c.set(36, 0, "puddle_hi")
    c.set(35, 2, "white")
    for (x, y) in [(20, 31), (52, 30)]:               # coins at the bottom
        c.set(x, y, "flower_ctr")
    c.outline("outline")
    c.save(path)


def town_clock(path):
    """A cast-iron clock post for the square."""
    c = Canvas(24, 64)
    c.ellipse(4, 56, 20, 63, SHADOW)
    c.rect(10, 18, 4, 42, "pole")
    c.vline(10, 18, 42, "pole_lt")
    c.rect(7, 56, 10, 4, "pole")
    c.hline(7, 56, 10, "pole_lt")
    c.ellipse(1, 1, 22, 21, "pole")
    c.ellipse(3, 3, 20, 19, "cream")
    c.ellipse(4, 4, 19, 18, "white")
    for a, (dx, dy) in enumerate([(0, -6), (6, 0), (0, 6), (-6, 0)]):
        c.set(11 + dx, 11 + dy, "ink")
    c.vline(11, 6, 5, "ink")
    c.hline(11, 11, 4, "ink")
    c.set(11, 11, "cs_red")
    c.rect(9, 0, 6, 2, "pole_lt")
    c.outline("outline")
    c.save(path)
