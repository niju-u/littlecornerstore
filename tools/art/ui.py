"""Generates UI art: 9-slice panels/buttons, prompt icons, logo, menu backdrop, app icon."""
import random

from pixel import Canvas
import font


def _square_tube(size, rings, fill):
    """A square "tube": nested square rings shaded like a pipe around a flat fill."""
    c = Canvas(size, size)
    for i, ring in enumerate(rings):
        c.rect(i, i, size - 2 * i, size - 2 * i, ring)
    n = len(rings)
    c.rect(n, n, size - 2 * n, size - 2 * n, fill)
    return c


# The pink tube a hovered or focused button keeps, two pixels thick (user requests, 2026-12-07).
HOVER_RINGS = ["ui_accent_dk", "ui_accent"]
# The square charcoal tube around every panel: dark edges, a light line along the middle.
PANEL_RINGS = ["ui_border", "ui_wood_lt", "ui_tube_hi", "ui_wood_lt", "ui_border"]


def _flat(size, fill):
    """A plain square: flat fill, no frame or rounded corners (user request, 2026-12-07)."""
    return Canvas(size, size, fill)


def panels(out_dir):
    import os

    def save(c, name):
        c.save(os.path.join(out_dir, name))

    save(_square_tube(32, PANEL_RINGS, "ui_fill"), "panel.png")
    save(_flat(16, "ui_wood"), "button_normal.png")
    save(_square_tube(16, HOVER_RINGS, "ui_hover"), "button_hover.png")
    save(_flat(16, "ui_fill_sh"), "button_pressed.png")
    save(_flat(16, "ui_slot_locked"), "button_disabled.png")
    # focus: the same pink tube, hollow (drawn over the button)
    save(_square_tube(16, HOVER_RINGS, (0, 0, 0, 0)), "button_focus.png")
    # dark translucent backdrop for dimming
    save(Canvas(4, 4, (14, 12, 16, 170)), "dim.png")
    # item slots (9-slice, 18 px): a flat square a shade off the panel, and a hatched one
    save(_flat(18, "ui_slot"), "slot.png")
    lk = _flat(18, "ui_slot_locked")
    for y in range(18):
        for x in range(18):
            if (x + y) % 4 == 0:
                lk.set(x, y, "ui_slot_locked_dk")
    save(lk, "slot_locked.png")
    icons(out_dir)


def icons(out_dir):
    """16x16 UI icons: the bag tab, the storage tabs and the add-to-stacks button."""
    import os
    bag = Canvas(16, 16)
    bag.round_rect(3, 5, 10, 10, 3, "ui_border")
    bag.round_rect(4, 6, 8, 8, 2, "ui_accent_dk")
    bag.hline(5, 7, 6, "ui_accent")
    bag.rect(6, 2, 4, 1, "ui_accent_dk")
    bag.vline(5, 3, 2, "ui_accent_dk")
    bag.vline(10, 3, 2, "ui_accent_dk")
    bag.rect(6, 10, 4, 3, "ui_border")
    bag.hline(7, 11, 2, "ui_accent")
    bag.save(os.path.join(out_dir, "icon_bag.png"))
    box = Canvas(16, 16)
    box.rect(2, 5, 12, 9, "box_card_dkr")
    box.rect(3, 6, 10, 7, "box_card")
    box.hline(3, 6, 10, "box_card_lt")
    box.rect(7, 6, 2, 7, "box_tape")
    box.rect(1, 4, 14, 2, "box_card_dk")
    box.save(os.path.join(out_dir, "icon_box.png"))
    rack = Canvas(16, 16)
    rack.vline(2, 1, 14, "ui_muted")
    rack.vline(13, 1, 14, "ui_muted")
    for y in (4, 9, 14):
        rack.hline(2, y, 12, "ui_muted")
    rack.rect(4, 2, 4, 2, "box_card")
    rack.rect(8, 7, 4, 2, "box_card")
    rack.rect(4, 12, 6, 2, "box_card")
    rack.save(os.path.join(out_dir, "icon_rack.png"))
    shelf = Canvas(16, 16)
    shelf.rect(1, 1, 14, 14, "ui_muted")
    shelf.rect(2, 2, 12, 12, "cs_green_dk")
    shelf.hline(2, 7, 12, "ui_muted")
    shelf.hline(2, 13, 12, "ui_muted")
    for x, col in ((3, "ui_accent"), (6, "cs_orange"), (9, "cs_green_lt"), (11, "ui_text")):
        shelf.rect(x, 4, 2, 3, col)
        shelf.rect(x, 10, 2, 3, col)
    shelf.save(os.path.join(out_dir, "icon_shelf.png"))
    stack = Canvas(16, 16)
    stack.rect(2, 9, 12, 6, "ui_muted")
    stack.rect(3, 10, 10, 4, "box_card")
    stack.hline(3, 10, 10, "box_card_lt")
    for i, w in enumerate((7, 5, 3, 1)):
        stack.hline(8 - w // 2, 4 + i, w, "ui_accent")
    stack.rect(7, 0, 3, 4, "ui_accent")
    stack.save(os.path.join(out_dir, "icon_stack.png"))


def prompt_key(path, letter="E"):
    c = Canvas(11, 12)
    c.round_rect(0, 0, 11, 12, 2, "ui_border")
    c.round_rect(1, 1, 9, 9, 1, "ui_fill")
    c.hline(1, 10, 9, "ui_wood")
    font.draw_text(c, 3, 2, letter, "ui_text")
    c.save(path)


def next_arrow(path):
    c = Canvas(7, 5)
    for i, w in enumerate((7, 5, 3, 1)):
        c.hline(i, i, w, "ui_accent")
    c.hline(0, 0, 7, "ui_accent_dk")
    c.save(path)


def logo(path):
    """Title art: 'Little' above 'Corner Store', original lettering."""
    top, bottom = "Little", "Corner Store"
    s_top, s_bot = 2, 3
    w_bot = (font.text_width(bottom) + len(bottom)) * s_bot
    W = w_bot + 12
    H = 9 * s_top + 9 * s_bot + 18
    c = Canvas(W, H)

    def lettering(text, scale, y, fill, shade):
        tw = (font.text_width(text) + len(text)) * scale
        x = (W - tw) // 2
        layer = Canvas(W, H)
        font.draw_text(layer, x, y + scale, text, shade, scale=scale, bold=True)
        font.draw_text(layer, x, y, text, fill, scale=scale, bold=True)
        layer.outline("outline", diagonal=True)
        layer.outline("white")
        c.paste(layer, 0, 0)

    lettering(top, s_top, 3, "cs_orange", "cs_orange_dk")
    lettering(bottom, s_bot, 9 * s_top + 8, "cs_green", "cs_green_dk")
    # brand stripes under the title
    y = H - 4
    c.hline(W // 2 - 36, y, 72, "cs_orange")
    c.hline(W // 2 - 36, y + 1, 72, "cs_orange_dk")
    c.rect(W // 2 - 1, y - 1, 3, 3, "cs_red")
    c.save(path)
    return c


def menu_background(path, store, cottage, trees_sheet):
    W, H = 640, 360
    c = Canvas(W, H)
    rng = random.Random(12)
    # dithered night sky
    bands = [("sky_top", 0), ("sky_mid", 110), ("sky_low", 190)]
    for y in range(H):
        col = bands[0][0]
        for name, start in bands:
            if y >= start:
                col = name
        c.hline(0, y, W, col)
        for name, start in bands[1:]:
            if start - 8 <= y < start:
                for x in range(W):
                    if (x + y) % 2 == 0 and (start - y) <= 4 + (x % 3):
                        c.set(x, y, name)
    # stars and a pale moon
    for _ in range(70):
        sx, sy = rng.randint(0, W - 1), rng.randint(0, 170)
        c.set(sx, sy, "cloud" if rng.random() < 0.7 else "white")
    c.ellipse(520, 26, 556, 62, "cream_sh")
    c.ellipse(522, 28, 554, 60, "cream")
    c.ellipse(531, 33, 561, 63, "sky_top")   # crescent bite
    # thin clouds
    for cx, cy, r in [(90, 90, 18), (120, 84, 22), (150, 92, 16), (420, 120, 20), (450, 112, 24), (485, 122, 16)]:
        c.ellipse(cx - r, cy - r // 2 + 3, cx + r, cy + r // 2 + 3, "cloud_sh")
        c.ellipse(cx - r, cy - r // 2, cx + r, cy + r // 2, "cloud")
    # hills
    for x in range(W):
        import math
        hf = int(210 + 18 * math.sin(x / 70.0) + 8 * math.sin(x / 23.0))
        c.vline(x, hf, H - hf, "hill_far")
        hn = int(245 + 14 * math.sin(x / 55.0 + 2) + 5 * math.sin(x / 17.0))
        c.vline(x, hn, H - hn, "hill_near")
    # ground
    c.rect(0, 280, W, 80, "grass")
    c.speckle(0, 280, W, 80, "grass_dk", 0.08, rng)
    c.speckle(0, 280, W, 80, "grass_lt", 0.05, rng)
    c.rect(0, 318, W, 12, "stone")
    c.hline(0, 318, W, "stone_lt")
    c.hline(0, 329, W, "curb_sh")
    c.rect(0, 330, W, 30, "asph")
    c.speckle(0, 330, W, 30, "asph_dk", 0.1, rng)
    for x in range(10, W, 28):
        c.rect(x, 344, 14, 2, "paint")
    # buildings and trees
    c.paste(store, 36, 150)
    c.paste(cottage, 438, 174)
    tree_bare = Canvas(48, 64)
    tree_bare.img = trees_sheet.img.crop((96, 0, 144, 64))
    tree_bare.px = tree_bare.img.load()
    tree_green = Canvas(48, 64)
    tree_green.img = trees_sheet.img.crop((0, 0, 48, 64))
    tree_green.px = tree_green.img.load()
    tree_pink = Canvas(48, 64)
    tree_pink.img = trees_sheet.img.crop((48, 0, 96, 64))
    tree_pink.px = tree_pink.img.load()
    for tx, ty, t in [(262, 252, tree_pink), (312, 262, tree_bare), (366, 254, tree_green), (598, 254, tree_pink), (0, 262, tree_bare)]:
        c.paste(t, tx, ty)
    c.save(path)


def icon(path, store):
    c = Canvas(64, 64, "sky_mid")
    small = store.img.crop((0, 36, 208, 168)).resize((64, 41), 0)
    c.img.alpha_composite(small, (0, 21))
    c.px = c.img.load()
    c.rect(0, 62, 64, 2, "grass")
    c.save(path)
