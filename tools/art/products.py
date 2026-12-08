"""Milestone 3 art: product icons and shelf sprites, the stock-holding fixtures, delivery
boxes, the carried crate and the order terminal.

Frame order of product_icons.png / product_minis.png follows the "icon" field in
data/products/products.json. Same rules as furniture.py: 3/4 view, light from the
upper left, palette names only, dark outline.
"""
import random

from pixel import Canvas, hash2
from furniture import _sheet, _shadowed, _box
import font

# icon index -> (drawing function name, main color, dark color, accent)
PRODUCTS = [
    ("bottle", "pk_tea", "pk_tea_dk", "white"),            # 0 green_tea
    ("can", "pk_soda", "pk_soda_dk", "white"),             # 1 fizz_soda
    ("bottle", "pk_milk", "pk_milk_dk", "pk_choco"),       # 2 milk_tea
    ("bottle", "pk_water", "pk_water_dk", "white"),        # 3 mineral_water
    ("bag", "pk_chips", "pk_chips_dk", "cs_red"),          # 4 potato_chips
    ("box", "pk_choco", "pk_choco_dk", "pk_milk"),         # 5 choco_cookies
    ("bag", "pk_candy", "pk_candy_dk", "pk_egg"),          # 6 fruit_candy
    ("bun", "pk_melon", "pk_melon_dk", "pk_bread"),        # 7 melon_bread
    ("cup", "pk_noodle", "pk_noodle_dk", "cs_red"),        # 8 cup_noodles
    ("pouch", "pk_curry", "pk_curry_dk", "pk_egg"),        # 9 curry_pouch
    ("onigiri", "pk_rice", "pk_rice_sh", "pk_salmon"),     # 10 salmon_onigiri
    ("onigiri", "pk_rice", "pk_rice_sh", "pk_tuna"),       # 11 tuna_onigiri
    ("sandwich", "pk_bread", "pk_bread_dk", "pk_egg"),     # 12 egg_sandwich
    ("bento", "pk_bento", "pk_rice", "pk_karaage"),        # 13 karaage_bento
    ("tissue", "pk_tissue", "pk_tissue_dk", "white"),      # 14 tissue_box
    ("pump", "pk_soap", "pk_soap_dk", "white"),            # 15 hand_soap
    ("pen", "pk_pen", "pk_pen_dk", "white"),               # 16 ballpoint_pen
]


# ====================================================================== 16x16 icons
def _icon(kind, c, dk, acc):
    t = Canvas(16, 16)
    if kind == "bottle":
        t.rect(6, 1, 4, 2, "cream")                  # cap
        t.rect(6, 3, 4, 2, c)                        # neck
        t.rect(4, 5, 8, 10, c)
        t.vline(11, 5, 10, dk)
        t.rect(4, 8, 8, 4, acc)                      # label
        t.hline(5, 9, 5, dk)
        t.vline(5, 5, 3, "white")                    # shine
    elif kind == "can":
        t.rect(4, 2, 8, 13, c)
        t.hline(4, 2, 8, "metal_lt")
        t.hline(4, 14, 8, "metal_dk")
        t.vline(11, 3, 11, dk)
        t.rect(5, 6, 6, 4, acc)
        t.set(7, 7, c)
        t.set(8, 8, c)
        t.vline(5, 3, 3, "white")
    elif kind == "bag":
        t.polygon([(3, 2), (12, 2), (13, 14), (2, 14)], c)
        t.hline(3, 2, 10, dk)
        t.hline(2, 14, 12, dk)
        for x in range(3, 13, 2):
            t.set(x, 1, dk)
            t.set(x, 15, dk)
        t.ellipse(5, 6, 10, 11, acc)
        t.set(6, 7, "white")
        t.vline(11, 3, 11, dk)
    elif kind == "box":
        _box(t, 2, 3, 12, 11, "pk_milk", c, 3, dk)
        t.ellipse(5, 7, 10, 12, acc)
        for x, y in ((6, 9), (8, 8), (8, 10)):
            t.set(x, y, dk)
    elif kind == "bun":
        t.ellipse(2, 4, 13, 14, dk)
        t.ellipse(2, 3, 13, 12, c)
        for x in (5, 8, 11):
            t.vline(x, 5, 6, dk)
        for y in (6, 9):
            t.hline(4, y, 8, dk)
        t.set(5, 4, "white")
    elif kind == "cup":
        t.polygon([(2, 4), (13, 4), (11, 14), (4, 14)], c)
        t.rect(2, 2, 12, 3, "paper")                 # lid
        t.hline(2, 2, 12, "white")
        t.rect(3, 7, 10, 3, acc)
        t.hline(4, 13, 8, dk)
        t.set(12, 2, "cs_orange")
    elif kind == "pouch":
        t.round_rect(3, 2, 10, 13, 2, c)
        t.hline(4, 2, 8, dk)
        t.ellipse(5, 7, 10, 12, acc)
        t.rect(6, 9, 4, 2, "pk_curry_dk")
        t.vline(12, 4, 10, dk)
        t.set(4, 4, "white")
    elif kind == "onigiri":
        t.polygon([(8, 1), (15, 14), (1, 14)], c)
        t.hline(2, 14, 13, dk)
        t.rect(5, 10, 6, 5, "pk_nori")
        t.rect(7, 6, 2, 2, acc)                      # filling peek
        t.set(6, 4, "white")
    elif kind == "sandwich":
        t.polygon([(2, 3), (14, 3), (2, 14)], c)
        t.polygon([(3, 5), (12, 5), (3, 12)], acc)
        t.hline(2, 3, 13, dk)
        t.vline(2, 3, 12, dk)
        t.polygon([(4, 6), (10, 6), (4, 10)], "pk_rice")
    elif kind == "bento":
        _box(t, 1, 4, 14, 10, "glass_lt", c, 2, "outline")
        t.rect(3, 7, 5, 5, acc)                      # karaage
        t.set(4, 8, "pk_bread")
        t.rect(9, 7, 4, 5, dk)                       # rice
        t.set(11, 9, "pk_soda")                      # umeboshi
        t.hline(2, 4, 12, "white")
    elif kind == "tissue":
        _box(t, 1, 6, 14, 8, "white", c, 3, dk)
        t.polygon([(6, 6), (8, 1), (10, 6)], "white")
        t.ellipse(5, 9, 10, 12, "pk_water")
    elif kind == "pump":
        t.rect(7, 1, 4, 2, "metal_lt")
        t.vline(7, 3, 2, "metal_dk")
        t.rect(4, 5, 8, 10, c)
        t.vline(11, 5, 10, dk)
        t.rect(5, 8, 6, 4, acc)
        t.set(7, 9, "flower_pink")
        t.vline(5, 5, 2, "white")
    elif kind == "pen":
        for i in range(12):
            t.rect(2 + i, 12 - i, 2, 2, c)
        t.set(14, 1, dk)
        t.set(13, 1, "white")
        t.rect(2, 13, 2, 2, "metal_lt")
        t.set(1, 15, "ink")
        t.set(10, 3, acc)
    t.outline("outline")
    return t


def product_icons(path):
    _sheet([_icon(*spec) for spec in PRODUCTS]).save(path)


# ====================================================================== 5x7 shelf minis
def _mini(kind, c, dk, acc):
    t = Canvas(5, 7)
    if kind in ("bottle", "pump"):
        t.rect(2, 0, 1, 1, "cream" if kind == "bottle" else "metal_lt")
        t.rect(1, 1, 3, 1, c)
        t.rect(0, 2, 5, 5, c)
        t.hline(0, 4, 5, acc)
        t.vline(4, 2, 5, dk)
    elif kind == "can":
        t.rect(0, 1, 5, 6, c)
        t.hline(0, 1, 5, "metal_lt")
        t.hline(1, 4, 3, acc)
        t.vline(4, 2, 5, dk)
    elif kind in ("bag", "pouch"):
        t.rect(0, 0, 5, 7, c)
        t.hline(0, 0, 5, dk)
        t.rect(1, 3, 3, 2, acc)
        t.vline(4, 1, 6, dk)
    elif kind == "box":
        t.rect(0, 1, 5, 6, c)
        t.hline(0, 1, 5, acc)
        t.set(2, 4, acc)
        t.vline(4, 2, 5, dk)
    elif kind == "bun":
        t.ellipse(0, 2, 4, 6, c)
        t.set(2, 4, dk)
        t.hline(0, 6, 5, dk)
    elif kind == "cup":
        t.rect(0, 1, 5, 1, "paper")
        t.rect(0, 2, 5, 5, c)
        t.hline(0, 4, 5, acc)
        t.set(0, 6, None)
        t.vline(4, 2, 5, dk)
    elif kind == "onigiri":
        t.polygon([(2, 1), (4, 6), (0, 6)], c)
        t.rect(1, 5, 3, 2, "pk_nori")
        t.set(2, 3, acc)
    elif kind == "sandwich":
        t.polygon([(0, 1), (4, 6), (0, 6)], c)
        t.vline(1, 4, 2, acc)
        t.vline(0, 1, 6, dk)
    elif kind == "bento":
        t.rect(0, 2, 5, 5, c)
        t.rect(1, 3, 2, 3, acc)
        t.rect(3, 3, 1, 3, dk)
        t.hline(0, 2, 5, "glass_lt")
    elif kind == "tissue":
        t.rect(0, 3, 5, 4, c)
        t.set(2, 2, "white")
        t.hline(1, 3, 3, "white")
        t.vline(4, 3, 4, dk)
    elif kind == "pen":
        t.vline(2, 0, 6, c)
        t.set(2, 0, dk)
        t.set(2, 6, "metal_lt")
        t.vline(1, 0, 1, c)
        t.vline(3, 1, 5, c)
        t.set(3, 2, acc)
    return t


def product_minis(path):
    _sheet([_mini(*spec) for spec in PRODUCTS]).save(path)


# ====================================================================== fixtures
# Shelf sprites are drawn empty: the Shelf node draws one product mini per unit on top,
# at the slot origins listed in data/store/shelf_types.json ("display").
SHELF_SIGNS = [("SNACK", "cs_orange", "cs_orange_dk"), ("FOOD", "cs_red", "cs_red_dk"),
               ("DAILY", "cs_green", "cs_green_dk")]


def stock_shelf(path):
    """Gondola shelf for stock: 0 snacks, 1 instant food, 2 household. Three rows (slots)."""
    frames = []
    for v, (label, col, col_dk) in enumerate(SHELF_SIGNS):
        t = Canvas(48, 50)
        _box(t, 2, 10, 44, 38, "metal_lt", "metal", 4, "metal_dk")
        t.rect(6, 0, 36, 9, col_dk)                   # category sign on top
        t.rect(7, 1, 34, 7, col)
        font.draw_text(t, 24 - font.text_width(label) // 2, 1, label, "cream")
        t.rect(4, 15, 40, 30, "metal_dk")             # back panel
        t.rect(5, 15, 38, 1, "pole_lt")
        for sy in (23, 31, 39):                       # shelf lips with price rails
            t.hline(3, sy, 42, "metal_lt")
            t.hline(3, sy + 1, 42, "paper_sh")
            for px in range(6, 42, 7):
                t.set(px, sy + 1, col)
        t.rect(3, 44, 42, 3, "metal_dk")              # kick plate
        t.hline(3, 44, 42, col_dk)
        frames.append(_shadowed(t, (2, 44, 46, 50)))
    _sheet(frames).save(path)


def stock_fridge(path):
    """Drink fridge: 0 working (lit, empty, three glass shelves), 1 broken (dark, OUT OF ORDER)."""
    frames = []
    for v in range(2):
        lit = v == 0
        t = Canvas(32, 58)
        _box(t, 1, 2, 30, 54, "metal_lt", "metal", 3, "metal_dk")
        t.rect(2, 5, 28, 5, "cs_green")
        t.hline(2, 5, 28, "cs_green_lt")
        t.rect(4, 6, 4, 3, "cream")
        t.set(7, 6, "cs_orange")
        if lit:
            t.rect(24, 6, 4, 3, "led")
        for dx in (3, 16):
            t.rect(dx, 12, 13, 40, "glass_lt" if lit else "glass_dkr")
            t.rect(dx + 1, 13, 11, 38, "glass" if lit else "glass_dkr")
            t.vline(dx, 12, 40, "metal_dk")
            for sy in (25, 37, 49):                  # glass shelves the slots sit on
                t.hline(dx + 1, sy, 12, "white" if lit else "glass_dk")
            t.vline(dx + 12, 16, 8, "metal_lt")      # handle
        if not lit:
            t.rect(9, 30, 14, 8, "paper")
            t.hline(9, 30, 14, "white")
            for x in range(10, 22, 2):
                t.set(x, 32, "cs_red")
                t.set(x + 1, 35, "ink")
            t.speckle(3, 12, 26, 40, "glass_dk", 0.04, random.Random(81))
        t.rect(2, 52, 28, 3, "metal_dk")
        frames.append(_shadowed(t, (1, 52, 31, 58)))
    _sheet(frames).save(path)


def fresh_chiller(path):
    """Open chiller for onigiri, sandwiches and bento: three wells (slots), switched on."""
    t = Canvas(52, 36)
    _box(t, 2, 4, 48, 30, "metal_lt", "tile_wht", 4, "tile_wht_sh")
    t.rect(4, 7, 44, 12, "glass_dk")
    for x in (19, 34):
        t.vline(x, 7, 12, "metal_lt")
    t.hline(4, 7, 44, "glass_lt")
    t.rect(2, 19, 48, 4, "cs_green")
    t.hline(2, 19, 48, "cs_green_lt")
    font.draw_text(t, 26 - font.text_width("FRESH") // 2, 24, "FRESH", "cs_green_dk")
    t.rect(44, 25, 3, 2, "led")
    t.rect(2, 31, 48, 3, "metal_dk")
    _shadowed(t, (2, 29, 50, 36)).save(path)


def delivery_box(path):
    """0 = closed delivery box (taped), 1 = opened. The product icon is drawn on it in-game."""
    frames = []
    for v in range(2):
        t = Canvas(24, 22)
        _box(t, 2, 6, 20, 15, "box_card_lt", "box_card", 4, "box_card_dk")
        if v == 0:
            t.vline(12, 6, 4, "box_tape")
            t.rect(11, 10, 3, 2, "box_tape")
            t.hline(3, 7, 18, "box_card_lt")
        else:
            t.rect(4, 6, 16, 4, "box_card_dkr")      # the open mouth
            t.polygon([(2, 6), (0, 1), (8, 3), (10, 6)], "box_card_lt")
            t.polygon([(22, 6), (23, 0), (15, 3), (14, 6)], "box_card_dk")
        t.rect(5, 12, 7, 6, "paper")                 # label (icon goes here)
        frames.append(_shadowed(t, (2, 17, 22, 22)))
    _sheet(frames).save(path)


def carry_crate(path):
    """The open crate the player holds while carrying stock."""
    t = Canvas(16, 12)
    t.rect(1, 3, 14, 8, "box_card")
    t.rect(2, 1, 4, 3, "pk_tea")                     # things poking out
    t.rect(7, 0, 3, 4, "pk_soda")
    t.rect(11, 2, 3, 2, "pk_chips")
    t.rect(1, 3, 14, 2, "box_card_lt")
    t.hline(1, 10, 14, "box_card_dk")
    t.vline(14, 3, 8, "box_card_dk")
    t.rect(6, 6, 4, 2, "box_card_dkr")               # hand hole
    t.outline("outline")
    t.save(path)


def order_terminal(path):
    """The old order computer on a small desk in the storage room."""
    t = Canvas(32, 40)
    _box(t, 2, 20, 28, 18, "wood_lt", "wood", 4, "wood_dk")
    t.vline(4, 24, 14, "wood_dk")
    t.vline(27, 24, 14, "wood_dk")
    t.rect(7, 3, 18, 15, "cream_sh")                  # CRT
    t.rect(8, 4, 16, 11, "screen")
    t.rect(9, 5, 14, 9, "screen_lt")
    for y in (6, 8, 10):
        t.hline(10, y, 6 + hash2(y, 3) % 6, "led")
    t.rect(13, 17, 6, 3, "cream_sh")
    t.rect(6, 21, 20, 3, "cream")                     # keyboard
    for x in range(7, 25, 2):
        t.set(x, 22, "cream_sh")
    t.rect(22, 15, 3, 2, "cs_orange")                 # a sticky note
    _shadowed(t, (2, 34, 30, 40)).save(path)


def candy_display(path):
    """Small two-tier candy stand (Candy and Chocolate only). Rows at y 9 and 19."""
    t = Canvas(38, 32)
    t.rect(2, 0, 34, 7, "blossom_dk")                 # pink header
    t.rect(3, 1, 32, 5, "blossom")
    for x in range(5, 34, 4):
        t.set(x, 3, "blossom_lt")
    _box(t, 1, 7, 36, 23, "wood_lt", "wood", 2, "wood_dk")
    t.rect(3, 9, 32, 8, "wood_dkr")                   # back of the upper tier
    t.rect(3, 19, 32, 8, "wood_dkr")
    for y in (16, 26):                                # tier lips
        t.hline(2, y, 34, "blossom_lt")
        t.hline(2, y + 1, 34, "blossom_dk")
    t.rect(2, 28, 34, 2, "wood_dk")
    _shadowed(t, (1, 27, 37, 32)).save(path)


def display_rack(path):
    """Open wire display rack for mixed goods (snacks and stationery). Rows at y 9, 19, 29."""
    t = Canvas(40, 42)
    for x in (2, 36):
        t.rect(x, 2, 2, 38, "metal_dk")
        t.vline(x, 2, 38, "metal_lt")
    t.rect(4, 2, 32, 4, "cs_green")                   # little top sign strip
    t.hline(4, 2, 32, "cs_green_lt")
    for x in range(6, 36, 3):
        t.vline(x, 6, 33, "pole_lt")                  # wire back
    for y in (16, 26, 36):
        t.hline(2, y, 36, "metal_lt")
        t.hline(2, y + 1, 36, "metal")
        for x in range(5, 36, 6):
            t.set(x, y + 1, "paper")
    t.rect(3, 38, 34, 2, "metal_dk")
    _shadowed(t, (2, 36, 38, 42)).save(path)


# ---- Section 4B: side-facing views for fixtures that can be turned (gondolas, display rack).
# Seen from the south end: the top (where the products sit, along the right edge) and the
# end panel. Products face right; the left-facing view is the same sprite mirrored in-game.
def stock_shelf_side(path):
    """Gondola shelf turned sideways (1 x 3 tiles). Frames match stock_shelf's variants."""
    frames = []
    for v, (label, col, col_dk) in enumerate(SHELF_SIGNS):
        t = Canvas(22, 84)
        t.rect(2, 0, 18, 49, "metal_lt")              # top, seen from above
        t.rect(2, 0, 5, 49, "metal_dk")               # back panel spine (left)
        t.vline(6, 0, 49, "pole_lt")
        t.rect(7, 1, 12, 47, "metal")                 # shelf floor the products sit on
        for sy in (16, 32):                           # price rails between spaces
            t.hline(7, sy, 12, col)
            t.hline(7, sy - 1, 12, "metal_lt")
        t.vline(19, 0, 49, col_dk)                    # front lip
        _box(t, 2, 49, 18, 31, "metal_lt", "metal", 2, "metal_dk")   # end panel
        t.rect(4, 53, 14, 9, col_dk)                  # category sign
        t.rect(5, 54, 12, 7, col)
        font.draw_text(t, 11 - font.text_width(label[0]) // 2, 54, label[0], "cream")
        t.rect(3, 76, 16, 3, "metal_dk")              # kick plate
        frames.append(_shadowed(t, (1, 76, 21, 84)))
    _sheet(frames).save(path)


def display_rack_side(path):
    """Wire display rack turned sideways (1 x 2 tiles). Products along the right edge."""
    t = Canvas(20, 64)
    t.rect(2, 0, 16, 33, "metal_dk")                  # wire floor, seen from above
    for y in range(1, 33, 3):
        t.hline(3, y, 14, "metal")
    t.rect(2, 0, 3, 33, "cs_green")                   # sign strip along the back
    t.vline(2, 0, 33, "cs_green_lt")
    for sy in (10, 20):
        t.hline(5, sy, 13, "metal_lt")
    t.vline(17, 0, 33, "metal_lt")
    t.rect(4, 33, 12, 26, "metal")                    # wire end panel
    for x in range(5, 16, 3):
        t.vline(x, 33, 26, "pole_lt")
    for x in (2, 16):                                  # end poles
        t.rect(x, 33, 2, 27, "metal_dk")
        t.vline(x, 33, 27, "metal_lt")
    for y in (40, 48, 56):
        t.hline(2, y, 16, "metal_lt")
        t.hline(2, y + 1, 16, "metal")
    t.rect(3, 58, 14, 2, "metal_dk")
    _shadowed(t, (1, 57, 19, 64)).save(path)


# ---- Bought shelves: 8 / 16 / 24 items (one, two or three spaces of 8), sold by the
# furniture maker. Wooden, 2 tiles wide. Rows (slot origins) at y 9, 21, 33.
TIER_ROWS = {"small": 1, "medium": 2, "large": 3}


def tier_shelf(path, size):
    rows = TIER_ROWS[size]
    h = 16 + rows * 12
    t = Canvas(34, h)
    _box(t, 1, 5, 32, h - 9, "wood_lt", "wood", 2, "wood_dk")
    t.rect(2, 0, 30, 5, "cs_green_dk")                # little sign strip on top
    t.rect(3, 1, 28, 3, "cs_green")
    for i in range(rows):                             # one dot per space, so the size reads at a glance
        t.rect(int(16 + (i - (rows - 1) / 2) * 4) - 1, 2, 2, 1, "cream")
    for r in range(rows):
        y = 7 + r * 12
        t.rect(3, y, 28, 10, "wood_dkr")              # back of the space
        t.hline(2, y + 10, 30, "wood_lt")             # lip with a price rail
        t.hline(2, y + 11, 30, "wood_dk")
        for x in range(5, 31, 7):
            t.set(x, y + 11, "paper")
    t.rect(2, h - 9, 30, 2, "wood_dk")
    _shadowed(t, (1, h - 9, 33, h)).save(path)


def tier_shelf_small(path):
    tier_shelf(path, "small")


def tier_shelf_medium(path):
    tier_shelf(path, "medium")


def tier_shelf_large(path):
    tier_shelf(path, "large")


def flatpack_box(path):
    """A long flat cardboard pack for furniture deliveries (24x22 like a delivery box)."""
    t = Canvas(24, 22)
    _box(t, 1, 10, 22, 11, "box_card_lt", "box_card", 3, "box_card_dk")
    t.hline(2, 11, 20, "box_card_lt")
    for x in (6, 17):
        t.vline(x, 10, 11, "box_tape")
    t.rect(9, 14, 6, 4, "paper")                      # label: a tiny shelf
    t.hline(10, 15, 4, "wood_dk")
    t.hline(10, 17, 4, "wood_dk")
    _shadowed(t, (1, 17, 23, 22)).save(path)


def open_sign(path):
    """The Open/Close A-frame sign by Corner Stop's door (Milestone 4). Two 32x28 frames:
    0 "Closed" (dark board, red word), 1 "Open" (green board, white word, a lamp lit)."""
    W, H = 32, 28
    sheet = Canvas(W * 2, H)
    for frame, (word, board, ink) in enumerate((("Closed", "ink", "cs_red"), ("Open", "cs_green", "white"))):
        c = Canvas(W, H)
        c.ellipse(2, H - 4, W - 3, H - 1, (10, 55, 38, 63))
        t = Canvas(W, H)
        t.polygon([(0, H - 3), (3, 1), (W - 4, 1), (W - 1, H - 3)], "wood")
        t.hline(3, 1, W - 6, "wood_lt")
        t.rect(2, 4, W - 4, 12, board)
        t.hline(2, 4, W - 4, "cs_green_dk" if frame else "outline")
        tw = font.text_width(word)
        font.draw_text(t, (W - tw) // 2, 6, word, ink)
        t.rect(4, 18, W - 8, 3, "cs_orange")
        t.hline(4, 20, W - 8, "cs_orange_dk")
        t.hline(3, H - 5, W - 6, "wood_dk")
        if frame:
            t.set(W // 2, 2, "white")
        t.outline("outline")
        c.paste(t, 0, 0)
        sheet.paste(c, frame * W, 0)
    sheet.save(path)
