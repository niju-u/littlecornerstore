"""Four more townsfolk (user, 2026-12-07): "4 more npcs with different hairstyles, not just
hair color, different clothes, but overall style of sprite should be the same".

They are built exactly like the customers (import_customer_sheets.py): from the user's two
sample sheets, recoloured and scaled with the same steps, so outline weight, shading and
proportions match. What is new is drawn on the full-size source figures *before* they are
scaled down, so it passes through the same downscale and looks hand-drawn in the same way:

- hairstyles: a chin-length bob, a high ponytail, big curly hair and twin buns;
- clothes: a striped top, bib overalls, an open jacket over a shirt, a dress with a collar,
  and a scarf.

Output: assets/characters/npcs/townsfolk_1..4.png, in the player's 6 x 4 grid of 32x48.
Run:  python tools/art/townsfolk.py
"""
import math
import os

from PIL import Image

import import_customer_sheets as cs
import import_player_sheet as player

OUTLINE = (46, 28, 34)
OUT_DIR = cs.NPC_DIR

LOOKS = {
    # A smooth chin-length bob; mustard and cream striped top, navy trousers.
    "townsfolk_1": {
        "base": "boy",
        "hair": (58, 40, 72), "skin": (244, 208, 182), "top": (232, 188, 76),
        "bottom": (62, 70, 112), "shoes": (150, 60, 58),
        "style": "bob", "stripes": (246, 236, 214),
    },
    # A high ponytail with a hair tie; coral tee under denim bib overalls, red sneakers.
    "townsfolk_2": {
        "base": "boy",
        "hair": (150, 62, 44), "skin": (238, 196, 160), "top": (226, 122, 112),
        "bottom": (78, 112, 162), "shoes": (204, 72, 64),
        "style": "ponytail", "tie": (246, 206, 92), "overalls": True,
    },
    # Big curly hair; a plum jacket open over a cream shirt, charcoal trousers.
    "townsfolk_3": {
        "base": "boy",
        "hair": (48, 34, 30), "skin": (112, 72, 52), "top": (128, 84, 138),
        "bottom": (58, 58, 68), "shoes": (122, 84, 58),
        "style": "curly", "inner": (240, 228, 196),
    },
    # Twin buns; a sage shirt with a white collar, a red scarf and tan trousers.
    "townsfolk_4": {
        "base": "boy",
        "hair": (210, 150, 84), "skin": (250, 218, 194), "top": (128, 170, 128),
        "bottom": (176, 146, 104), "shoes": (96, 70, 60),
        "style": "buns", "collar": (246, 242, 230), "scarf": (204, 70, 70),
    },
}


def _luma(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def _tone(base, shade):
    return tuple(max(0, min(255, round(c + shade))) for c in base) + (255,)


def _dark(c):
    return c[3] and max(c[:3]) < 70


# ----------------------------------------------------------------------------- shapes
def _blob(fig, cx, cy, rx, ry, colour, behind=True, line=5):
    """A shaded ellipse of hair with the samples' outline weight: lit upper left, a mid
    tone and a shaded lower right, then a dark rim. behind: only fills empty pixels."""
    px = fig.load()
    w, h = fig.size
    for y in range(int(cy - ry - line), int(cy + ry + line) + 1):
        for x in range(int(cx - rx - line), int(cx + rx + line) + 1):
            if not (0 <= x < w and 0 <= y < h):
                continue
            nx, ny = (x - cx) / (rx + line), (y - cy) / (ry + line)
            outer = nx * nx + ny * ny
            if outer > 1:
                continue
            if behind and px[x, y][3]:
                continue
            ix, iy = (x - cx) / rx, (y - cy) / ry
            inner = ix * ix + iy * iy
            if inner > 1:
                px[x, y] = OUTLINE + (255,)
                continue
            lum = -(ix * -0.55 + iy * -0.8) * 0.6 + math.sqrt(max(0.0, 1 - inner)) * 0.3
            shade = 30 if lum > 0.45 else 12 if lum > 0.1 else -10 if lum > -0.25 else -34
            px[x, y] = _tone(colour, shade)


def _strands(fig, cx, cy, rx, ry, colour, seed):
    """A few darker curved strand lines inside a hair shape, like the samples' hair."""
    px = fig.load()
    w, h = fig.size
    for k in range(5):
        a0 = (seed * 37 + k * 71) % 360
        for t in range(14):
            a = math.radians(a0 + t * 3)
            r = 0.35 + k * 0.1
            x = round(cx + math.cos(a) * rx * r)
            y = round(cy + math.sin(a) * ry * r)
            for dx in (0, 1, 2):
                if 0 <= x + dx < w and 0 <= y < h and px[x + dx, y][3] and not _dark(px[x + dx, y]):
                    px[x + dx, y] = _tone(colour, -30)


def _smooth_volume(fig, parts, cx, cy, rx, ry, hair, cut=None):
    """Hair volume behind the existing hair (so the face stays in front). The short
    hair's own outline inside the new shape turns into hair, except along the face.
    cut: rows below it are left out, and the shape gets a straight dark lower edge."""
    px = fig.load()
    w, h = fig.size
    if cut is not None:
        saved = {(x, y): px[x, y] for y in range(int(cut) + 1, h) for x in range(w)}
    _blob(fig, cx, cy, rx, ry, hair)
    if cut is not None:
        for (x, y), c in saved.items():
            px[x, y] = c
        for x in range(int(cx - rx - 5), int(cx + rx + 6)):
            for y in range(int(cut) - 4, int(cut) + 1):
                if 0 <= x < w and px[x, y][3] and ((x - cx) / (rx + 5)) ** 2 + ((y - cy) / (ry + 5)) ** 2 <= 1                         and (x, y) not in skin_set(parts):
                    if not any((x, yy) in skin_set(parts) for yy in range(y - 4, y + 1)):
                        px[x, y] = OUTLINE + (255,)
    skin = skin_set(parts)
    for y in range(int(cy - ry), int(cy + ry)):
        for x in range(int(cx - rx), int(cx + rx)):
            if not (0 <= x < w and 0 <= y < h) or not _dark(px[x, y]):
                continue
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 > 0.8 or (cut is not None and y > cut - 6):
                continue
            if any((x + dx, y + dy) in skin for dx in range(-6, 7, 3) for dy in range(-6, 7, 3)):
                continue
            px[x, y] = _tone(hair, -12)


_SKIN_CACHE = {}


def skin_set(parts):
    key = id(parts)
    if key not in _SKIN_CACHE:
        _SKIN_CACHE.clear()
        _SKIN_CACHE[key] = set(parts.get("skin", []))
    return _SKIN_CACHE[key]


def _head(hair_rows):
    top = min(hair_rows)
    xs = [x for xs in hair_rows.values() for x in xs]
    return top, min(xs), max(xs)


# ----------------------------------------------------------------------------- hairstyles
def _style_hair(fig, hair_rows, parts, look, view):
    if not hair_rows:
        return
    style = look.get("style")
    h = fig.height
    top, left, right = _head(hair_rows)
    cx = (left + right) / 2
    width = right - left
    hair = look["hair"]
    if style == "bob":
        # a smooth rounded bob behind the short hair, down to the jaw, cut straight
        rx, ry = width * 0.5, h * 0.19
        cy = top + ry + 2
        _smooth_volume(fig, parts, cx, cy, rx, ry, hair, cut=top + h * 0.33)
    elif style == "buns":
        r = width * 0.17
        y = top + r + 5            # frames have no headroom: keep the buns inside the old outline
        spots = {"front": (left + r * 0.8, right - r * 0.8), "back": (left + r * 0.8, right - r * 0.8),
                 "right": (cx - width * 0.38,), "left": (cx + width * 0.38,)}[view]
        for sx in spots:
            _blob(fig, sx, y, r, r * 0.95, hair, behind=view not in ("back", "right", "left"))
            _strands(fig, sx, y, r, r, hair, int(sx))
    elif style == "ponytail":
        tie = look.get("tie", (240, 200, 90))
        if view == "back":
            # crown knot, then the tail hanging down the back, over the shirt
            _blob(fig, cx, top + h * 0.15, width * 0.1, h * 0.025, tie, behind=False, line=4)
            _blob(fig, cx, top + h * 0.29, width * 0.1, h * 0.11, hair, behind=False)
            _strands(fig, cx, top + h * 0.29, width * 0.1, h * 0.11, hair, 3)
            _blob(fig, cx, top + h * 0.17, width * 0.1, h * 0.025, tie, behind=False, line=4)
        elif view in ("right", "left"):
            back = -1 if view == "right" else 1
            bx = cx + back * width * 0.47
            _blob(fig, bx, top + h * 0.08, width * 0.1, h * 0.03, tie, behind=True, line=4)
            _blob(fig, cx + back * width * 0.66, top + h * 0.2, width * 0.15, h * 0.12, hair)
        else:
            # from the front only the top of the tail shows, above the head
            _blob(fig, cx + width * 0.3, top + h * 0.06, width * 0.14, h * 0.04, hair)
    elif style == "curly":
        # a big round head of curls behind the original hair; the old hair edge inside it
        # becomes hair, then curl marks over the lot
        rx, ry = width * 0.55, h * 0.15
        cy = top + ry + 2          # grows sideways; frames have no headroom above
        _smooth_volume(fig, parts, cx, cy, rx, ry, hair)
        px = fig.load()
        skin = set(parts.get("skin", []))
        for k in range(26):
            a = math.radians(k * 137.5)
            d = math.sqrt((k + 0.5) / 26)
            x = round(cx + math.cos(a) * rx * d * 0.92)
            y = round(cy + math.sin(a) * ry * d * 0.92)
            if y > cy + ry * 0.35 and view != "back":
                continue
            for t in range(-3, 4):
                yy = y + abs(t) // 2
                for xx in (x + t,):
                    if 0 <= xx < fig.width and 0 <= yy < fig.height and px[xx, yy][3] and not _dark(px[xx, yy]) \
                            and (xx, yy) not in skin:
                        px[xx, yy] = _tone(hair, 26 if t < 0 else -26)


# ----------------------------------------------------------------------------- clothes
def _style_clothes(fig, parts, look, view):
    px = fig.load()
    h = fig.height
    tops = parts.get("top", [])
    if not tops:
        return
    top_y = min(y for _, y in tops)
    xs = [x for x, _ in tops]
    mid = (min(xs) + max(xs)) / 2
    width = max(xs) - min(xs)
    if "stripes" in look:
        band = max(4, int(h * 0.022))
        for x, y in tops:
            if ((y - top_y) // band) % 2 and px[x, y][3] and not _dark(px[x, y]):
                shade = (_luma(px[x, y]) - _luma(look["top"])) * 0.7
                px[x, y] = _tone(look["stripes"], shade)
    if "inner" in look and view == "front":
        for x, y in tops:
            if abs(x - mid) < width * 0.1 and not _dark(px[x, y]):
                shade = (_luma(px[x, y]) - _luma(look["top"])) * 0.5
                px[x, y] = _tone(look["inner"], shade)
            elif abs(abs(x - mid) - width * 0.11) < 3 and not _dark(px[x, y]):
                px[x, y] = _tone(look["top"], -40)
    if look.get("overalls"):
        cs._apron(fig, parts, dict(look, apron=look["bottom"], pencil=look["bottom"]), view)
    if "collar" in look and view != "back":
        for x, y in tops:
            if y < top_y + h * 0.035 and not _dark(px[x, y]):
                if view == "front" and abs(x - mid) > width * 0.3:
                    continue
                px[x, y] = _tone(look["collar"], 0 if y < top_y + h * 0.02 else -24)
    if "scarf" in look:
        for x, y in tops:
            if y < top_y + h * 0.045 and not _dark(px[x, y]):
                px[x, y] = _tone(look["scarf"], 14 if (x // 4 + y // 4) % 2 else -8)
        if view == "front":
            for x, y in tops:
                if top_y + h * 0.045 <= y < top_y + h * 0.13 and mid + width * 0.08 < x < mid + width * 0.22 \
                        and not _dark(px[x, y]):
                    px[x, y] = _tone(look["scarf"], -16)


# ----------------------------------------------------------------------------- build
def _to_frame(fig, ref_h):
    """player._to_frame, but a figure taller than the frame loses its top rows instead of
    sliding down, so the feet always stay on FEET_Y."""
    scale = player.FIGURE_HEIGHT / ref_h
    small = fig.resize((max(1, round(fig.width * scale)), max(1, round(fig.height * scale))), Image.LANCZOS)
    small = player._sharpen(player._remove_specks(player._harden(small)))
    small = small.crop(small.getbbox())
    frame = Image.new("RGBA", (player.FW, player.FH), (0, 0, 0, 0))
    x = round(player.FW / 2 - player._torso_centre(small))
    y = player.FEET_Y + 1 - small.height
    if y < 0:
        small = small.crop((0, -y, small.width, small.height))
        y = 0
    frame.alpha_composite(small, (x, y)) if x >= 0 else frame.paste(small.crop((-x, 0, small.width, small.height)), (0, y), small.crop((-x, 0, small.width, small.height)))
    return frame


def build_look(figures, look, spec):
    ref_h = figures[0][0].height
    sheet = Image.new("RGBA", (player.FW * 6, player.FH * 4), (0, 0, 0, 0))
    for out_row, src_row in enumerate(cs.OUT_ROWS):
        view = cs.VIEWS[src_row]
        frames = []
        for fig in figures[src_row]:
            pad = Image.new("RGBA", (fig.width + 120, fig.height + 40), (0, 0, 0, 0))
            pad.alpha_composite(fig, (60, 40))
            fig = pad
            parts = {}
            hair = cs._recolour(fig, look, spec["hair_to"], spec["top_from"], parts)
            _style_clothes(fig, parts, look, view)
            _style_hair(fig, hair, parts, look, view)
            fig = fig.crop(fig.getbbox())
            frames.append(_to_frame(fig, ref_h))
        for col, frame in enumerate([frames[0], cs._breathe(frames[0])] + frames):
            sheet.alpha_composite(frame, (col * player.FW, out_row * player.FH))
    return sheet


def build():
    os.makedirs(OUT_DIR, exist_ok=True)
    cache = {}
    sheets = {}
    for name, look in LOOKS.items():
        if look["base"] not in cache:
            cache[look["base"]] = cs._load(look["base"])
        sheet = build_look(cache[look["base"]], look, cs.SHEETS[look["base"]])
        sheet.save(os.path.join(OUT_DIR, name + ".png"))
        sheets[name] = sheet
    return sheets


if __name__ == "__main__":
    build()
    print("Townsfolk sheets written to", os.path.relpath(OUT_DIR, cs.ROOT))
