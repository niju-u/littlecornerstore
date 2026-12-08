"""Interior furniture for Corner Stop and the player's cottage (Milestone 2).

Same rules as props.py: 3/4 view (top surface strip, then the front face),
light from the upper left, palette names only, dark outline. Every function
saves one PNG; sheets with variants use equal-width horizontal frames.
"""
import random

from pixel import Canvas, hash2
from palette import SHADOW
import font


def _sheet(frames):
    w, h = frames[0].w, frames[0].h
    c = Canvas(w * len(frames), h)
    for i, f in enumerate(frames):
        c.paste(f, i * w, 0)
    return c


def _shadowed(t, box):
    """Bakes a soft floor shadow under the outlined sprite."""
    t.outline("outline")
    s = Canvas(t.w, t.h)
    s.ellipse(*box, SHADOW)
    s.paste(t, 0, 0)
    return s


def _box(t, x, y, w, h, top, front, top_h=4, dark=None):
    """A block: a lighter top strip and a front face with a shaded bottom/right edge."""
    t.rect(x, y, w, top_h, top)
    t.rect(x, y + top_h, w, h - top_h, front)
    t.hline(x, y + top_h, w, dark or front)
    t.vline(x + w - 1, y + top_h, h - top_h, dark or front)
    t.hline(x, y + h - 1, w, dark or front)


# ====================================================================== Corner Stop
def store_shelf(path):
    """Gondola shelf. 0 = empty and dusty, 1 = a few leftover items, 2 = under a dust sheet."""
    frames = []
    for v in range(3):
        t = Canvas(48, 44)
        _box(t, 2, 4, 44, 38, "metal_lt", "metal", 4, "metal_dk")
        t.rect(4, 9, 40, 30, "metal_dk")           # shelf back panel
        t.speckle(4, 9, 40, 30, "pole_lt", 0.015, random.Random(60 + v))
        for sy in (17, 25, 33):                     # shelf lips with price rails
            t.hline(3, sy, 42, "metal_lt")
            t.hline(3, sy + 1, 42, "paper_sh")
            for px in range(6, 42, 9):
                t.set(px, sy + 1, "cs_orange" if hash2(px, sy, v) % 3 == 0 else "paper")
        t.rect(3, 38, 42, 3, "metal_dk")            # kick plate
        if v == 1:
            items = [(7, 13, "cs_red"), (12, 13, "cs_orange"), (30, 21, "glass_lt"), (34, 21, "glass_lt"),
                     (20, 29, "paper"), (24, 29, "cs_green_lt"), (38, 13, "flower_yel")]
            for x, y, col in items:
                t.rect(x, y, 3, 4, col)
                t.hline(x, y, 3, "white")
        t.speckle(3, 4, 42, 4, "dust", 0.35, random.Random(70 + v))
        if v == 2:
            t.polygon([(1, 6), (46, 4), (47, 40), (34, 42), (22, 39), (10, 42), (1, 40)], "paper_sh")
            t.polygon([(3, 6), (44, 5), (40, 18), (24, 14), (8, 20)], "paper")
            for x in (12, 24, 36):
                t.vline(x, 18, 20, "cream_sh")
        frames.append(_shadowed(t, (2, 38, 46, 44)))
    _sheet(frames).save(path)


def drink_fridge(path):
    """Glass-door drink fridge. 0 = dark and broken (OUT OF ORDER), 1 = humming but empty."""
    frames = []
    for v in range(2):
        t = Canvas(32, 58)
        _box(t, 1, 2, 30, 54, "metal_lt", "metal", 3, "metal_dk")
        t.rect(2, 5, 28, 5, "cs_green")             # header with a little logo
        t.hline(2, 5, 28, "cs_green_lt")
        t.rect(4, 6, 4, 3, "cream")
        t.set(7, 6, "cs_orange")
        lit = v == 1
        for dx in (3, 16):                           # two glass doors
            t.rect(dx, 12, 13, 40, "glass" if lit else "glass_dkr")
            t.vline(dx, 12, 40, "metal_dk")
            for sy in (20, 29, 38, 47):
                t.hline(dx + 1, sy, 12, "glass_lt" if lit else "glass_dk")
            t.vline(dx + 11, 22, 10, "metal_lt")     # handle
            t.set(dx + 2, 14, "white")
            t.vline(dx + 3, 14, 5, "glass_lt")
        if lit:
            t.rect(5, 21, 3, 7, "cs_orange")
            t.rect(20, 39, 3, 7, "flower_wht")
        else:
            t.rect(9, 30, 14, 8, "paper")            # OUT OF ORDER tag
            t.hline(9, 30, 14, "white")
            for x in range(10, 22, 2):
                t.set(x, 32, "cs_red")
                t.set(x + 1, 35, "ink")
            t.speckle(3, 12, 26, 40, "glass_dk", 0.04, random.Random(81))
        t.rect(2, 52, 28, 3, "metal_dk")
        frames.append(_shadowed(t, (1, 52, 31, 58)))
    _sheet(frames).save(path)


def checkout_counter(path):
    """The counter with a register under a dust sheet, a scanner and a card terminal."""
    t = Canvas(88, 48)
    _box(t, 2, 18, 84, 28, "wood_lt", "cs_green", 7, "cs_green_dk")
    t.hline(2, 18, 84, "white")
    t.rect(3, 26, 82, 2, "cs_orange")               # trim
    for x in range(8, 84, 12):                      # front panels
        t.vline(x, 29, 15, "cs_green_dk")
    t.rect(10, 31, 14, 9, "cream")                  # small faded sign
    font.draw_text(t, 12, 32, "CS", "cs_green_dk")
    # register under a dust sheet
    t.polygon([(28, 19), (31, 4), (51, 3), (55, 19)], "paper_sh")
    t.polygon([(31, 17), (33, 6), (49, 5), (51, 17)], "paper")
    t.vline(40, 6, 12, "cream_sh")
    t.speckle(30, 4, 24, 15, "dust", 0.1, random.Random(90))
    # scanner window, terminal, bag hooks
    t.rect(60, 19, 12, 4, "ink")
    t.hline(61, 20, 10, "cs_red_dk")
    t.rect(76, 9, 7, 11, "pole_lt")
    t.rect(77, 10, 5, 4, "screen")
    t.rect(78, 15, 3, 3, "metal_dk")
    t.rect(6, 12, 14, 7, "paper_sh")                # a stack of old receipts
    t.hline(6, 12, 14, "paper")
    t.set(10, 14, "ink")
    t.set(13, 16, "ink")
    _shadowed(t, (2, 40, 86, 48)).save(path)


def magazine_rack(path):
    t = Canvas(32, 40)
    _box(t, 2, 6, 28, 32, "metal_lt", "metal_dk", 3, "pole")
    for i, y in enumerate((10, 19, 28)):
        t.rect(4, y, 24, 7, "metal")
        t.hline(4, y + 6, 24, "metal_lt")
        if i != 1:
            t.rect(6 + i * 3, y + 1, 7, 6, "paper" if i == 0 else "flower_pur")
            t.hline(6 + i * 3, y + 2, 5, "ink")
    t.speckle(4, 6, 24, 4, "dust", 0.3, random.Random(95))
    _shadowed(t, (2, 33, 30, 40)).save(path)


def open_chiller(path):
    """Low open chiller for bento and onigiri: empty, with a cracked price rail."""
    t = Canvas(52, 36)
    _box(t, 2, 4, 48, 30, "metal_lt", "tile_wht", 4, "tile_wht_sh")
    t.rect(4, 8, 44, 10, "glass_dkr")               # the well
    t.rect(5, 9, 42, 3, "glass_dk")
    for x in (16, 28, 40):
        t.vline(x, 9, 9, "metal_dk")
    t.rect(2, 18, 48, 4, "cs_green")
    t.hline(2, 18, 48, "cs_green_lt")
    font.draw_text(t, 6, 23, "BENTO", "cs_green_dk")
    t.set(37, 19, "ink")                            # crack in the rail
    t.set(38, 20, "ink")
    t.set(39, 20, "ink")
    t.rect(2, 31, 48, 3, "metal_dk")
    _shadowed(t, (2, 29, 50, 36)).save(path)


def cardboard_boxes(path):
    """0 = a stack of moving/delivery boxes, 1 = one open box."""
    frames = []
    for v in range(2):
        t = Canvas(32, 32)
        boxes = [(2, 14, 16, 16), (16, 16, 14, 14), (6, 2, 15, 13)] if v == 0 else [(4, 12, 24, 18)]
        for i, (x, y, w, h) in enumerate(boxes):
            _box(t, x, y, w, h, "dirt_lt", "dirt", 4, "dirt_dk")
            t.vline(x + w // 2, y, 4, "paper")     # tape
            t.rect(x + 2, y + 6, 5, 3, "paper")    # label
            t.set(x + 3, y + 7, "ink")
        if v == 1:
            t.polygon([(4, 12), (0, 6), (10, 9), (14, 12)], "dirt_dk")
            t.polygon([(28, 12), (31, 5), (22, 9), (18, 12)], "dirt_lt")
            t.rect(8, 12, 16, 3, "dirt_dkr")
            t.rect(11, 10, 4, 3, "paper")
        frames.append(_shadowed(t, (1, 26, 31, 32)))
    _sheet(frames).save(path)


def mop_bucket(path):
    t = Canvas(20, 32)
    t.rect(4, 20, 12, 10, "cs_orange")
    t.hline(4, 20, 12, "cs_orange_dk")
    t.rect(5, 21, 10, 2, "glass_dk")
    t.hline(4, 25, 12, "cs_orange_dk")
    t.vline(12, 2, 22, "wood_lt")
    t.vline(13, 2, 22, "wood")
    t.rect(10, 18, 6, 4, "cream_sh")
    t.set(11, 22, "cream")
    _shadowed(t, (3, 27, 17, 32)).save(path)


def storage_rack(path):
    """Metal shelving in the storage room, with a few dusty boxes."""
    t = Canvas(48, 52)
    for x in (2, 44):
        t.rect(x, 2, 3, 48, "metal_dk")
        t.vline(x, 2, 48, "metal_lt")
    for y in (8, 22, 36, 48):
        t.rect(2, y, 45, 2, "metal")
        t.hline(2, y, 45, "metal_lt")
    rng = random.Random(110)
    for y in (8, 22, 36):
        x = 6
        while x < 40:
            w = rng.randint(7, 12)
            h = rng.randint(6, 11)
            if rng.random() < 0.8:
                _box(t, x, y - h, min(w, 43 - x), h, "dirt_lt", "dirt", 2, "dirt_dk")
            x += w + 1
    t.speckle(2, 2, 45, 48, "dust", 0.02, rng)
    _shadowed(t, (2, 46, 47, 52)).save(path)


def back_door(path):
    """Steel delivery door set into the storage room's back wall."""
    t = Canvas(28, 34)
    t.rect(0, 0, 28, 34, "metal_dk")
    t.rect(2, 2, 24, 32, "metal")
    t.vline(2, 2, 32, "metal_lt")
    t.rect(5, 6, 18, 8, "metal_lt")
    t.rect(6, 7, 16, 6, "metal_dk")
    t.rect(20, 18, 4, 2, "pole_lt")                 # push bar
    t.rect(6, 18, 14, 2, "metal_lt")
    t.rect(8, 23, 12, 6, "paper")                   # DELIVERIES sign
    t.hline(9, 25, 10, "cs_red")
    t.hline(9, 27, 7, "ink")
    t.outline("outline")
    t.save(path)


# ====================================================================== wall decor
def wall_decor(path):
    """Things hung on wall faces (no collision). 0 faded onigiri poster, 1 Corner Stop
    poster, 2 clock, 3 framed photo, 4 calendar, 5 window with curtains, 6 notice."""
    frames = []
    for v in range(7):
        t = Canvas(32, 24)
        if v == 0:
            t.rect(6, 1, 20, 22, "paper_sh")
            t.rect(7, 2, 18, 20, "paper")
            t.polygon([(16, 5), (10, 15), (22, 15)], "white")
            t.rect(12, 12, 8, 4, "ink")
            t.rect(10, 17, 12, 4, "cs_red")
            t.hline(11, 18, 10, "paper")
            t.speckle(7, 2, 18, 20, "grime", 0.08, random.Random(120))
            t.set(25, 2, "paper_sh")              # a peeling corner
            t.set(24, 2, "plaster_in_sh")
        elif v == 1:
            t.rect(5, 1, 22, 22, "cs_green_dk")
            t.rect(6, 2, 20, 20, "cs_green")
            t.rect(12, 4, 8, 8, "cream")
            t.rect(16, 4, 4, 4, "cs_orange")
            t.set(13, 10, "cs_red")
            font.draw_text(t, 8, 14, "OPEN", "cream")
        elif v == 2:
            t.ellipse(9, 3, 23, 17, "ink")
            t.ellipse(10, 4, 22, 16, "cream")
            t.vline(16, 6, 5, "ink")
            t.hline(16, 10, 4, "ink")
            t.set(16, 5, "cs_red")
        elif v == 3:
            t.rect(8, 3, 16, 14, "wood_dk")
            t.rect(10, 5, 12, 10, "sky_low")
            t.ellipse(12, 7, 16, 11, "cream_sh")   # two blurry people
            t.ellipse(17, 7, 21, 11, "cream_sh")
            t.rect(11, 11, 10, 4, "ink")
            t.set(15, 18, "pole_lt")
        elif v == 4:
            t.rect(9, 1, 14, 20, "paper")
            t.rect(9, 1, 14, 5, "flower_red")
            for y in range(8, 20, 3):
                for x in range(10, 22, 3):
                    t.set(x, y, "paper_sh")
            t.set(13, 11, "cs_red")
        elif v == 5:
            t.rect(4, 2, 24, 18, "wood_dk")
            t.rect(6, 4, 20, 14, "sky_mid")
            t.set(10, 7, "cream")
            t.set(20, 9, "cloud")
            t.vline(16, 4, 14, "wood_dk")
            t.hline(6, 11, 20, "wood_dk")
            t.rect(4, 2, 5, 19, "quilt")           # curtains
            t.rect(23, 2, 5, 19, "quilt")
            t.vline(8, 2, 19, "quilt_dk")
            t.vline(23, 2, 19, "quilt_dk")
            t.rect(3, 20, 26, 2, "wood")
        else:
            t.rect(6, 2, 20, 18, "wood")
            t.rect(7, 3, 18, 16, "cream_sh")
            t.rect(9, 5, 7, 6, "paper")
            t.rect(17, 7, 6, 8, "paper")
            t.set(12, 5, "cs_red")
            t.set(20, 7, "ui_accent")
        t.outline("outline")
        frames.append(t)
    _sheet(frames).save(path)


# ====================================================================== cottage
def bed(path):
    """Single bed seen from above at a slant: headboard, pillow, dusty-pink quilt."""
    t = Canvas(32, 52)
    t.rect(2, 2, 28, 10, "wood_dk")                  # headboard
    t.hline(2, 2, 28, "wood_lt")
    t.rect(3, 4, 26, 6, "wood")
    _box(t, 2, 10, 28, 38, "cream", "wood", 2, "wood_dk")
    t.rect(4, 12, 24, 8, "white")                    # pillow
    t.hline(4, 19, 24, "cream_sh")
    t.rect(3, 20, 26, 22, "quilt")                   # quilt
    t.hline(3, 20, 26, "blossom_lt")
    for y in range(24, 42, 6):
        t.hline(3, y, 26, "quilt_dk")
    for x in range(8, 28, 8):
        t.vline(x, 21, 21, "quilt_dk")
    t.rect(3, 42, 26, 4, "quilt_dk")
    t.rect(3, 46, 26, 2, "wood_dk")
    _shadowed(t, (1, 44, 31, 52)).save(path)


def wardrobe(path):
    t = Canvas(32, 52)
    _box(t, 2, 2, 28, 48, "wood_lt", "wood", 3, "wood_dk")
    t.vline(16, 6, 40, "wood_dk")
    for x in (5, 18):
        t.rect(x, 8, 10, 34, "wood_dk")
        t.rect(x + 1, 9, 8, 32, "wood")
        t.hline(x + 1, 9, 8, "wood_lt")
    t.rect(13, 22, 2, 5, "metal_lt")
    t.rect(18, 22, 2, 5, "metal_lt")
    t.rect(4, 44, 24, 4, "wood_dk")
    t.rect(10, 0, 10, 3, "dirt")                      # a box on top
    t.hline(10, 0, 10, "dirt_lt")
    _shadowed(t, (1, 45, 31, 52)).save(path)


def kitchen_counter(path):
    """Counter against the back wall: cabinets, sink, two-ring stove, kettle."""
    t = Canvas(64, 44)
    t.rect(2, 2, 60, 12, "tile_wht")                 # splashback
    for x in range(2, 62, 6):
        t.vline(x, 2, 12, "grout")
    t.hline(2, 8, 60, "grout")
    t.rect(6, 3, 12, 4, "wood")                      # spice shelf
    t.set(8, 2, "cs_red")
    t.set(11, 2, "flower_yel")
    t.set(14, 2, "leaf_lt")
    _box(t, 2, 14, 60, 28, "stone_lt", "wood", 6, "wood_dk")
    t.rect(8, 15, 16, 5, "metal_dk")                 # sink
    t.rect(9, 16, 14, 3, "glass_dk")
    t.vline(16, 12, 4, "metal_lt")
    t.rect(36, 15, 22, 5, "ink")                     # stove
    t.ellipse(38, 15, 45, 19, "pole_lt")
    t.ellipse(48, 15, 55, 19, "pole_lt")
    t.rect(40, 11, 6, 6, "metal_lt")                 # kettle
    t.set(39, 13, "metal_lt")
    t.hline(41, 11, 4, "metal")
    for x in (2, 22, 42):                            # cabinet doors
        t.rect(x + 2, 23, 16, 16, "wood_dk")
        t.rect(x + 3, 24, 14, 14, "wood")
        t.rect(x + 15, 30, 1, 3, "metal_lt")
    _shadowed(t, (2, 38, 62, 44)).save(path)


def small_fridge(path):
    t = Canvas(22, 40)
    _box(t, 2, 2, 18, 36, "white", "cream", 3, "cream_sh")
    t.hline(3, 15, 16, "cream_sh")
    t.vline(16, 7, 6, "metal_dk")
    t.vline(16, 19, 10, "metal_dk")
    t.rect(5, 18, 5, 4, "paper")                     # a note on the door
    t.set(6, 19, "ink")
    t.set(9, 17, "cs_red")                           # magnet
    _shadowed(t, (1, 33, 21, 40)).save(path)


def low_table(path):
    """Chabudai with a teapot and two floor cushions."""
    t = Canvas(52, 32)
    for x in (2, 38):                                # cushions
        t.round_rect(x, 16, 12, 10, 2, "fabric_dk")
        t.round_rect(x, 15, 12, 9, 2, "fabric")
        t.set(x + 6, 19, "fabric_lt")
    t.ellipse(12, 6, 40, 20, "wood_dk")
    t.ellipse(12, 5, 40, 18, "wood")
    t.ellipse(15, 6, 30, 11, "wood_lt")
    t.rect(16, 18, 3, 8, "wood_dk")
    t.rect(33, 18, 3, 8, "wood_dk")
    t.rect(23, 7, 6, 5, "ink")                       # teapot and cup
    t.set(29, 9, "ink")
    t.set(22, 8, "ink")
    t.rect(32, 9, 3, 3, "cream")
    _shadowed(t, (8, 22, 44, 30)).save(path)


def bookshelf(path):
    t = Canvas(32, 48)
    _box(t, 2, 2, 28, 44, "wood_lt", "wood_dk", 3, "wood_dkr")
    rng = random.Random(130)
    cols = ["flower_red", "cs_green", "paper", "flower_pur", "cream_sh", "fabric_lt", "ginkgo", "quilt"]
    for y in (6, 17, 28):
        x = 4
        while x < 27:
            w = rng.randint(2, 3)
            h = rng.randint(7, 9)
            if rng.random() < 0.85:
                t.rect(x, y + 10 - h, w, h, rng.choice(cols))
                t.vline(x, y + 10 - h, h, "ink")
            x += w
        t.hline(3, y + 10, 26, "wood")
    t.rect(4, 39, 24, 5, "dirt")                     # a box on the bottom shelf
    _shadowed(t, (1, 40, 31, 48)).save(path)


def crt_tv(path):
    t = Canvas(32, 36)
    _box(t, 2, 20, 28, 14, "wood_lt", "wood", 3, "wood_dk")
    t.rect(6, 25, 9, 6, "wood_dk")
    t.rect(17, 25, 9, 6, "wood_dk")
    t.rect(5, 2, 22, 19, "pole")
    t.rect(7, 4, 15, 13, "screen")
    t.rect(8, 5, 4, 3, "screen_lt")
    t.rect(23, 6, 2, 2, "metal_lt")
    t.rect(23, 10, 2, 2, "metal_lt")
    t.vline(10, 0, 2, "metal")                       # rabbit ears
    t.vline(21, 0, 2, "metal")
    _shadowed(t, (2, 30, 30, 36)).save(path)


def shoe_rack(path):
    t = Canvas(32, 22)
    _box(t, 2, 6, 28, 14, "wood_lt", "wood", 3, "wood_dk")
    t.rect(5, 2, 8, 5, "ink")                        # sneakers on top
    t.hline(5, 6, 8, "white")
    t.rect(17, 3, 9, 4, "fabric")
    t.hline(4, 13, 24, "wood_dk")
    _shadowed(t, (2, 17, 30, 22)).save(path)


def rug(path):
    """0 = round woven rug (living room), 1 = runner by the bed. Floor layer, no collision."""
    frames = []
    for v in range(2):
        t = Canvas(56, 36)
        if v == 0:
            t.ellipse(1, 1, 54, 34, "fabric_dk")
            t.ellipse(3, 3, 52, 32, "fabric")
            t.ellipse(10, 8, 45, 27, "fabric_lt")
            t.ellipse(18, 12, 37, 23, "quilt")
            t.ellipse(23, 15, 32, 20, "fabric")
        else:
            t.rect(4, 10, 48, 16, "fabric_dk")
            t.rect(6, 12, 44, 12, "quilt_dk")
            for x in range(8, 48, 6):
                t.rect(x, 15, 3, 6, "quilt")
            for x in range(4, 52, 2):
                t.set(x, 9, "cream_sh")
                t.set(x, 26, "cream_sh")
        frames.append(t)
    _sheet(frames).save(path)
