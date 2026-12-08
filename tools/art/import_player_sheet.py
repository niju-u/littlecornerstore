"""Builds the player's in-game sprite sheet from the user-supplied source sheet.

Source: docs/concept/main_character_sprites.png ("Chibi Dark-Haired Girl Sprite
Sheet", 1536x1024, transparent background, ~125x245 px per figure).
Output: assets/characters/player/player_base.png (6 x 4 frames of 32x48).

Steps:
  1. Cut each figure out of the source using the source boxes in GROUPS. Groups
     whose hair touches are split at the emptiest column near each boundary.
  2. Scale each figure so a standing pose is FIGURE_HEIGHT px tall. Each group
     has its own reference height, because the source draws row 2 a little
     smaller than row 1.
  3. Make the alpha hard (pixel art has no soft edges) and drop stray specks
     (bits of a neighbouring figure's hair).
  4. Place each figure in its 32x48 frame: feet on y=45, torso centred on x=16.
  5. A light unsharp mask restores the face detail that downscaling softens.
     (Quantizing to a small shared palette was tried and erased the faces.)

The source's side views face right, so the right row uses them as drawn and
the left row mirrors them.

Run:  python tools/art/import_player_sheet.py
"""
import os
from collections import deque

from PIL import Image, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SOURCE = os.path.join(ROOT, "docs", "concept", "main_character_sprites.png")
OUTPUT = os.path.join(ROOT, "assets", "characters", "player", "player_base.png")

FW, FH = 32, 48
FEET_Y = 45                  # last opaque row; the origin (y=46) is just below
FIGURE_HEIGHT = 46
ALPHA_CUTOFF = 110
SHARPEN = 60                 # unsharp-mask strength (percent)
MIN_SPECK = 6                # opaque islands smaller than this are removed

# name: (y0, y1, x0, x1, figures, reference standing height in source px)
GROUPS = {
    "front_idle": (12, 262, 20, 400, 3, 250),
    "side_idle": (12, 262, 424, 552, 1, 249),
    "back_idle": (20, 266, 1144, 1508, 3, 250),
    "front_walk": (280, 510, 20, 452, 4, 230),
    "side_walk": (284, 510, 520, 952, 4, 226),
    "back_walk": (288, 514, 1016, 1416, 4, 226),
}

# Sheet rows (down, up, left, right) x columns (idle, idle, walk x4).
LAYOUT = [
    ([("front_idle", 0), ("front_idle", 1)], [("front_walk", i) for i in range(4)], False),
    ([("back_idle", 0), ("back_idle", 1)], [("back_walk", i) for i in range(4)], False),
    ([("side_idle", 0), ("side_idle", 0)], [("side_walk", i) for i in range(4)], True),
    ([("side_idle", 0), ("side_idle", 0)], [("side_walk", i) for i in range(4)], False),
]


def _split(alpha, y0, y1, x0, x1, count):
    """Column positions that separate `count` figures inside one box."""
    cols = [sum(1 for y in range(y0, y1) if alpha[x, y] > 40) for x in range(x0, x1)]
    cuts = [x0]
    step = (x1 - x0) / count
    for i in range(1, count):
        centre = int(step * i)
        lo, hi = max(0, centre - 25), min(len(cols), centre + 25)
        cuts.append(x0 + min(range(lo, hi), key=lambda j: cols[j]))
    cuts.append(x1)
    return cuts


def _cut_figures(src):
    alpha = src.getchannel("A").load()
    figures = {}
    for name, (y0, y1, x0, x1, count, ref_h) in GROUPS.items():
        cuts = _split(alpha, y0, y1, x0, x1, count)
        figures[name] = []
        for i in range(count):
            fig = src.crop((cuts[i], y0, cuts[i + 1], y1))
            fig = fig.crop(fig.getbbox())
            figures[name].append((fig, ref_h))
    return figures


def _harden(img):
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a >= ALPHA_CUTOFF else (0, 0, 0, 0)
    return img


def _remove_specks(img):
    px = img.load()
    w, h = img.size
    seen = set()
    for sy in range(h):
        for sx in range(w):
            if px[sx, sy][3] == 0 or (sx, sy) in seen:
                continue
            island, queue = [], deque([(sx, sy)])
            seen.add((sx, sy))
            while queue:
                x, y = queue.popleft()
                island.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in seen and px[nx, ny][3]:
                        seen.add((nx, ny))
                        queue.append((nx, ny))
            if len(island) < MIN_SPECK:
                for x, y in island:
                    px[x, y] = (0, 0, 0, 0)
    return img


def _torso_centre(img):
    """Horizontal centre of the torso band (stable across walk poses)."""
    px = img.load()
    xs = [x for y in range(int(img.height * 0.55), int(img.height * 0.75))
          for x in range(img.width) if px[x, y][3]]
    return sum(xs) / len(xs) if xs else img.width / 2


def _to_frame(fig, ref_h, mirror):
    scale = FIGURE_HEIGHT / ref_h
    small = fig.resize((max(1, round(fig.width * scale)), max(1, round(fig.height * scale))),
                       Image.LANCZOS)
    small = _sharpen(_remove_specks(_harden(small)))
    if mirror:
        small = small.transpose(Image.FLIP_LEFT_RIGHT)
    small = small.crop(small.getbbox())
    frame = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    x = round(FW / 2 - _torso_centre(small))
    y = FEET_Y + 1 - small.height
    frame.alpha_composite(small, (max(0, x), max(0, y)) if small.width <= FW else (x, max(0, y)))
    return frame


def _sharpen(img):
    alpha = img.getchannel("A")
    rgb = img.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1, percent=SHARPEN, threshold=2))
    out = rgb.convert("RGBA")
    out.putalpha(alpha)
    return out


def build(source=SOURCE, output=OUTPUT):
    src = Image.open(source).convert("RGBA")
    figures = _cut_figures(src)
    sheet = Image.new("RGBA", (FW * 6, FH * 4), (0, 0, 0, 0))
    for row, (idle, walk, mirror) in enumerate(LAYOUT):
        for col, (name, index) in enumerate(idle + walk):
            fig, ref_h = figures[name][index]
            sheet.alpha_composite(_to_frame(fig, ref_h, mirror), (col * FW, row * FH))
    os.makedirs(os.path.dirname(output), exist_ok=True)
    sheet.save(output)
    return sheet


if __name__ == "__main__":
    build()
    print("Player sheet written to", os.path.relpath(OUTPUT, ROOT))
