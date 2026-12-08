"""Builds the four generic customer sprite sheets from the user's two sample sheets.

Sources (the user's samples, 2026-12-07, 1536x1024, 4 x 4 figures, rows Front,
Right, Back, Left):
  docs/concept/customer_girl_sprites.webp  long brown hair, cream top, navy skirt
                                           (drawn on a baked-in checker background)
  docs/concept/customer_boy_sprites.webp   messy brown hair, cream tee, navy jeans
Output: assets/characters/customers/customer_1..4.png and named NPCs in
assets/characters/npcs/ (NPC_LOOKS), in the player's layout: 6 x 4
frames of 32x48 (idle x2, walk x4; rows down, up, left, right), feet on y=45.

The user asked for four customers in the samples' style "and just change their
clothes, hairstyle, etc.". Each look (LOOKS) starts from one sample and changes:
  - colours of hair, skin, top, bottom and shoes. Pixels are sorted into those
    parts by colour (and shoes by height), then moved onto the new colour while
    keeping their light and shade, so the samples' shading survives;
  - an optional cap or headband drawn over the hair.

Steps:
  1. Remove the background: flood-fill from the sheet's edges through background
     pixels (transparent, or the girl sheet's light grey checker). The figures'
     dark outlines stop the fill, so their cream tops and white shoes stay.
  2. Cut each figure from its grid cell (the largest opaque shapes in the cell).
  3. Recolour the figure for the look, and add its cap or headband.
  4. Scale, harden, de-speck, sharpen and place it exactly like the player sheet
     (import_player_sheet.py), so customers and the player match.

Run:  python tools/art/import_customer_sheets.py
"""
import colorsys
import os
from collections import deque

from PIL import Image

import import_player_sheet as player

ROOT = player.ROOT
CONCEPT = os.path.join(ROOT, "docs", "concept")
OUT_DIR = os.path.join(ROOT, "assets", "characters", "customers")

# Grid of each sample: column and row boundaries in source pixels, and the
# standing height of the front idle figure (the scale reference).
SHEETS = {
    "girl": {
        "file": "customer_girl_sprites.webp",
        "cols": [300, 530, 778, 1025, 1270],
        "rows": [0, 245, 502, 760, 1010],
        "checker": True,
        # hair reaches hair_to of the figure's height; the top starts at top_from
        # (light specks above it are leftover background between hair strands)
        "hair_to": 0.64,
        "top_from": 0.45,
    },
    "boy": {
        "file": "customer_boy_sprites.webp",
        "cols": [305, 535, 765, 995, 1250],
        "rows": [0, 250, 492, 730, 1000],
        "checker": False,
        "hair_to": 0.46,
        "top_from": 0.38,
    },
}
# Source rows: 0 front, 1 right, 2 back, 3 left. Output rows: down, up, left, right.
OUT_ROWS = [0, 2, 3, 1]

# The parts' new colours (mid tones; shading keeps the source's light and dark).
LOOKS = [
    {   # 1: ginger bob-length hair with a clip, rose top, light grey skirt
        "base": "girl",
        "hair": (176, 92, 52), "skin": (246, 206, 176), "top": (232, 150, 160),
        "bottom": (172, 168, 176), "shoes": (120, 84, 70),
        "headband": (240, 220, 120),
    },
    {   # 2: black hair with a headband, sage top, brown skirt, darker skin
        "base": "girl",
        "hair": (44, 38, 48), "skin": (168, 112, 80), "top": (150, 182, 140),
        "bottom": (120, 84, 62), "shoes": (232, 228, 220),
        "headband": (220, 96, 96),
    },
    {   # 3: blond hair, teal tee, charcoal trousers
        "base": "boy",
        "hair": (226, 190, 110), "skin": (240, 196, 162), "top": (84, 150, 160),
        "bottom": (66, 64, 74), "shoes": (226, 224, 216),
    },
    {   # 4: black hair under an orange cap, green tee, khaki trousers, deep skin
        "base": "boy",
        "hair": (40, 34, 40), "skin": (122, 80, 58), "top": (98, 150, 92),
        "bottom": (176, 154, 112), "shoes": (232, 230, 224),
        "cap": (226, 124, 64),
    },
]

# The samples' own mid tones for each part (measured), the anchors for recolouring.
SOURCE_TONES = {
    "hair": (88, 52, 48), "skin": (240, 200, 176), "top": (238, 230, 214),
    "bottom": (44, 52, 96), "shoes": (232, 230, 230),
}
SHOE_BAND = 0.11     # the bottom 11 % of a figure is its shoes


def _is_background(r, g, b, a, checker):
    if a < 100:
        return True
    return checker and min(r, g, b) >= 200 and max(r, g, b) - min(r, g, b) <= 10


def _remove_background(img, checker):
    px = img.load()
    w, h = img.size
    seen = bytearray(w * h)
    queue = deque()
    for x in range(w):
        queue.extend(((x, 0), (x, h - 1)))
    for y in range(h):
        queue.extend(((0, y), (w - 1, y)))
    while queue:
        x, y = queue.popleft()
        i = y * w + x
        if seen[i] or not _is_background(*px[x, y], checker):
            continue
        seen[i] = 1
        px[x, y] = (0, 0, 0, 0)
        if x > 0: queue.append((x - 1, y))
        if x < w - 1: queue.append((x + 1, y))
        if y > 0: queue.append((x, y - 1))
        if y < h - 1: queue.append((x, y + 1))
    return img


def _cut(img, box):
    """The figure in a grid cell: its big opaque shapes, cropped."""
    cell = img.crop(box)
    px = cell.load()
    w, h = cell.size
    seen = set()
    islands = []
    for sy in range(h):
        for sx in range(w):
            if px[sx, sy][3] == 0 or (sx, sy) in seen:
                continue
            island, queue = [], deque([(sx, sy)])
            seen.add((sx, sy))
            while queue:
                x, y = queue.popleft()
                island.append((x, y))
                for nx in (x - 1, x, x + 1):
                    for ny in (y - 1, y, y + 1):
                        if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in seen and px[nx, ny][3]:
                            seen.add((nx, ny))
                            queue.append((nx, ny))
            islands.append(island)
    biggest = max(len(i) for i in islands)
    for island in islands:
        if len(island) < biggest * 0.02:
            for x, y in island:
                px[x, y] = (0, 0, 0, 0)
    return cell.crop(cell.getbbox())


def _part(r, g, b, y, shoe_y, hair_y):
    """Which part a source pixel belongs to, or None for outline and eyes. Hair only
    reaches hair_y; brownish pixels below it are skin shading (hands, arms)."""
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    hue = h * 360
    if v < 0.2:
        return None
    if s < 0.16 and v > 0.62:
        return "shoes" if y >= shoe_y else "top"
    if 190 <= hue <= 260 and s > 0.2:
        return "bottom"
    if (hue <= 45 or hue >= 330) and v > 0.66 and s < 0.5:
        return "skin"
    if hue <= 40 or hue >= 330:
        if v > 0.74 or y > hair_y:
            return "skin"
        return "hair"
    return None


def _luma(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def _shift(c, part, target):
    """Moves a pixel onto the target colour, keeping how much lighter or darker
    than its part's mid tone it was (scaled for very dark or very light targets)."""
    ref = SOURCE_TONES[part]
    delta = _luma(c) - _luma(ref)
    room = max(30.0, min(_luma(target), 255 - _luma(target)))
    scale = min(1.0, room / 90.0) if delta > 0 else 1.0
    # A dark part (the navy bottom, the brown hair) has small swings; a light target
    # needs them a little bigger to show the folds.
    if _luma(ref) < 90 and _luma(target) > 90:
        scale *= 1.3
    return tuple(max(0, min(255, round(t + delta * scale))) for t in target)


def _on_edge(px, x, y, w, h):
    return any(not (0 <= nx < w and 0 <= ny < h) or px[nx, ny][3] == 0
               for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)))


def _near_skin(src, x, y, w, h, reach=8):
    for ny in range(max(0, y - reach), min(h, y + reach + 1)):
        for nx in range(max(0, x - reach), min(w, x + reach + 1)):
            r, g, b, a = src[nx, ny]
            if a and _part(r, g, b, 0, h, h) == "skin" and max(r, g, b) - min(r, g, b) > 40:
                return True
    return False


def _recolour(fig, look, hair_to, top_from, parts=None):
    px = fig.load()
    w, h = fig.size
    shoe_y = h * (1 - SHOE_BAND)
    hair_y = h * hair_to
    hair_rows = {}
    src = fig.copy().load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if not a:
                continue
            part = _part(r, g, b, y, shoe_y, hair_y)
            if part == "top" and y < h * top_from:
                # background left between hair strands: cut away at the edge, painted
                # as shaded hair inside it. Light pixels near skin are eye highlights.
                if _on_edge(px, x, y, w, h):
                    px[x, y] = (0, 0, 0, 0)
                elif not _near_skin(src, x, y, w, h):
                    px[x, y] = tuple(round(c * 0.8) for c in look["hair"]) + (255,)
                    hair_rows.setdefault(y, []).append(x)
                continue
            if part is None:
                continue
            px[x, y] = _shift((r, g, b), part, look[part]) + (a,)
            if parts is not None:
                parts.setdefault(part, []).append((x, y))
            if part == "hair":
                hair_rows.setdefault(y, []).append(x)
    return hair_rows


def _accessory(fig, hair_rows, look, view):
    """A cap over the top of the hair, or a headband across it."""
    if not hair_rows:
        return
    px = fig.load()
    top = min(hair_rows)
    h = fig.height
    if "cap" in look:
        cap, dark = look["cap"], tuple(max(0, c - 70) for c in look["cap"])
        crown = top + int(h * 0.19)
        for y, xs in hair_rows.items():
            if y < crown:
                for x in xs:
                    shade = _luma(px[x, y]) - _luma(look["hair"])
                    px[x, y] = tuple(max(0, min(255, round(c + shade * 0.6))) for c in cap) + (255,)
        # the brim: a darker band, sticking out in front on side views
        band = range(crown, crown + max(4, int(h * 0.03)))
        for y in band:
            xs = [x for x in range(fig.width) if px[x, y][3]]
            if not xs:
                continue
            for x in hair_rows.get(y, []):
                px[x, y] = dark + (255,)
            if view in ("right", "left"):
                reach = int(fig.width * 0.16)
                edge = max(xs) if view == "right" else min(xs)
                step = 1 if view == "right" else -1
                for i in range(1, reach):
                    x = edge + i * step
                    if 0 <= x < fig.width:
                        px[x, y] = dark + (255,)
    if "headband" in look:
        band_y = top + int(h * look.get("headband_y", 0.075))
        for y in range(band_y, band_y + max(5, int(h * 0.025))):
            for x in hair_rows.get(y, []):
                shade = _luma(px[x, y]) - _luma(look["hair"])
                px[x, y] = tuple(max(0, min(255, round(c + shade * 0.4))) for c in look["headband"]) + (255,)


def _tone(base, shade):
    return tuple(max(0, min(255, round(c + shade))) for c in base) + (255,)


def _beard(frame, look, view):
    """A short beard along the chin, drawn on the finished 32x48 frame (the samples'
    faces are only a few source pixels tall, mostly under the bangs). Front and side
    views: the lowest three rows of the face with sideburns above them, and a smile on
    the front view."""
    if "beard" not in look or view == "back":
        return frame
    px = frame.load()

    def near(c, target):
        return sum((c[i] - target[i]) ** 2 for i in range(3))

    def is_skin(x, y):
        # nearer the look's skin than its hair (light hair passes a plain hue test)
        r, g, b, a = px[x, y]
        return a and _part(r, g, b, 0, 99, 99) == "skin" and near((r, g, b), look["skin"]) < near((r, g, b), look["hair"])

    # The chin: the lowest skin above row 24 in the frame's centre columns (the torso is
    # centred on x=16, so the face is too). Lower skin is the hands or arms.
    mid = player.FW // 2
    chin = -1
    for y in range(23, 11, -1):
        if any(is_skin(x, y) for x in (mid - 1, mid, mid + 1)):
            chin = y
            break
    if chin < 0:
        return frame
    rows = range(chin - 2, chin + 1)
    side = range(chin - 5, chin - 2)

    def keep(x):
        if view == "right":
            return x >= mid - 1
        if view == "left":
            return x <= mid + 1
        return abs(x - mid) <= 6

    for y in rows:
        for x in range(frame.width):
            if is_skin(x, y) and keep(x):
                px[x, y] = _tone(look["beard"], -22 if y == chin else 0)
    # sideburns: the outermost face pixel on each side, a little higher up
    for y in side:
        xs = [x for x in range(frame.width) if is_skin(x, y) and keep(x)]
        if not xs:
            continue
        ends = (min(xs), max(xs)) if view == "front" else ((max(xs),) if view == "left" else (min(xs),))
        for x in ends:
            px[x, y] = _tone(look["beard"], -10)
    # a smile in the beard on the front view
    if view == "front" and is_skin(mid, chin - 3) is not None:
        for x in (mid - 1, mid):
            if px[x, chin - 2][3]:
                px[x, chin - 2] = _tone(look["beard"], -40)
    return frame


def _apron(fig, parts, look, view):
    """A work apron over the top and trousers: a bib and skirt in front, a strip on
    side views, crossed straps and a tie on the back."""
    if "apron" not in look:
        return
    px = fig.load()
    h = fig.height
    cloth = [(x, y) for x, y in parts.get("top", []) + parts.get("bottom", [])]
    if not cloth:
        return
    top_y = min(y for _, y in parts.get("top", cloth))
    body = [x for x, y in cloth if y < top_y + h * 0.12]
    left, right = min(body), max(body)
    width = right - left
    apron, dark = look["apron"], tuple(max(0, c - 34) for c in look["apron"])
    bottom_y = top_y + h * 0.46
    tie_y = top_y + h * 0.13
    for x, y in cloth:
        if y > bottom_y:
            continue
        if view == "front":
            inside = left + width * 0.2 <= x <= right - width * 0.2
            edge = abs(x - (left + width * 0.2)) < 4 or abs(x - (right - width * 0.2)) < 4
        elif view in ("right", "left"):
            front = right - width * 0.32 if view == "right" else left + width * 0.32
            inside = x >= front if view == "right" else x <= front
            edge = abs(x - front) < 4
        else:
            mid = (left + right) / 2
            strap = abs(abs(x - mid) - width * 0.17) < 4 and y < tie_y
            inside = strap or abs(y - tie_y) < 4
            edge = True
        if not inside:
            continue
        shade = (_luma(px[x, y]) - _luma(look["top"] if y < top_y + h * 0.2 else look["bottom"])) * 0.4
        px[x, y] = _tone(dark if edge else apron, shade)
    if view == "front":
        # a pocket with a pencil in it
        py = int(top_y + h * 0.17)
        x0, x1 = int(left + width * 0.32), int(right - width * 0.32)
        for y in range(py, py + int(h * 0.06)):
            for x in range(x0, x1):
                if px[x, y][3]:
                    px[x, y] = dark + (255,)
        for y in range(py - int(h * 0.04), py):
            for x in range(x0 + 4, x0 + 9):
                if px[x, y][3]:
                    px[x, y] = tuple(look.get("pencil", (224, 184, 74))) + (255,)


def _breathe(frame):
    """The second idle frame: head and body one pixel lower, the feet still."""
    out = Image.new("RGBA", frame.size, (0, 0, 0, 0))
    split = player.FEET_Y - 9
    out.alpha_composite(frame.crop((0, 0, frame.width, split)), (0, 1))
    out.alpha_composite(frame.crop((0, split + 1, frame.width, frame.height)), (0, split + 1))
    return out


def _load(name):
    spec = SHEETS[name]
    img = Image.open(os.path.join(CONCEPT, spec["file"])).convert("RGBA")
    img = _remove_background(img, spec["checker"])
    cols, rows = spec["cols"], spec["rows"]
    figures = [[_cut(img, (cols[c], rows[r], cols[c + 1], rows[r + 1])) for c in range(4)]
               for r in range(4)]
    return figures


VIEWS = ["front", "right", "back", "left"]


def build_look(figures, look, spec):
    ref_h = figures[0][0].height
    sheet = Image.new("RGBA", (player.FW * 6, player.FH * 4), (0, 0, 0, 0))
    for out_row, src_row in enumerate(OUT_ROWS):
        frames = []
        for fig in figures[src_row]:
            fig = fig.copy()
            parts = {}
            hair = _recolour(fig, look, spec["hair_to"], spec["top_from"], parts)
            _accessory(fig, hair, look, VIEWS[src_row])
            _apron(fig, parts, look, VIEWS[src_row])
            frames.append(_beard(player._to_frame(fig, ref_h, False), look, VIEWS[src_row]))
        for col, frame in enumerate([frames[0], _breathe(frames[0])] + frames):
            sheet.alpha_composite(frame, (col * player.FW, out_row * player.FH))
    return sheet


# Named NPCs drawn from the same samples (user, 2026-12-07: every NPC follows them).
# Output name -> look; the extra keys are "apron" (with "pencil") and "beard".
NPC_DIR = os.path.join(ROOT, "assets", "characters", "npcs")
NPC_LOOKS = {
    # Henrik Dahl, the furniture maker (GAME_DESIGN_DOCUMENT 2026-12-04): sandy hair
    # with a maroon headband, a short beard, a green work shirt, a brown carpenter's
    # apron with a pencil in the pocket, slate trousers and brown boots.
    "henrik_dahl": {
        "base": "boy",
        "hair": (201, 164, 106), "skin": (236, 194, 156), "top": (93, 122, 90),
        "bottom": (69, 71, 92), "shoes": (96, 74, 62),
        "headband": (122, 64, 72), "headband_y": 0.15, "beard": (186, 148, 94),
        "apron": (138, 106, 76), "pencil": (224, 184, 74),
    },
}


def build():
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(NPC_DIR, exist_ok=True)
    cache = {}
    sheets = []

    def make(look):
        if look["base"] not in cache:
            cache[look["base"]] = _load(look["base"])
        return build_look(cache[look["base"]], look, SHEETS[look["base"]])

    for i, look in enumerate(LOOKS, 1):
        sheet = make(look)
        sheet.save(os.path.join(OUT_DIR, "customer_%d.png" % i))
        sheets.append(sheet)
    for name, look in NPC_LOOKS.items():
        sheet = make(look)
        sheet.save(os.path.join(NPC_DIR, name + ".png"))
        sheets.append(sheet)
    return sheets


if __name__ == "__main__":
    build()
    print("Customer and NPC sheets written to", os.path.relpath(OUT_DIR, ROOT), "and", os.path.relpath(NPC_DIR, ROOT))
