"""Small pixel-art drawing toolkit used by the Little Corner Store art generators.

Everything here is original code. Colors come from palette.py so every asset
shares one palette (see ART_GUIDE.md).
"""
from PIL import Image, ImageDraw

from palette import color


class Canvas:
    """A transparent RGBA image with pixel-art friendly drawing helpers."""

    def __init__(self, w, h, fill=None):
        self.w = w
        self.h = h
        self.img = Image.new("RGBA", (w, h), color(fill) if fill else (0, 0, 0, 0))
        self.px = self.img.load()

    # -- basic pixels -------------------------------------------------------
    def inside(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h

    def set(self, x, y, c):
        if c is not None and self.inside(x, y):
            self.px[x, y] = color(c)

    def get(self, x, y):
        return self.px[x, y] if self.inside(x, y) else (0, 0, 0, 0)

    def opaque(self, x, y):
        return self.inside(x, y) and self.px[x, y][3] > 0

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.set(xx, yy, c)

    def hline(self, x, y, w, c):
        self.rect(x, y, w, 1, c)

    def vline(self, x, y, h, c):
        self.rect(x, y, 1, h, c)

    def ellipse(self, x0, y0, x1, y1, c):
        ImageDraw.Draw(self.img).ellipse([x0, y0, x1, y1], fill=color(c))
        self.px = self.img.load()

    def polygon(self, pts, c):
        ImageDraw.Draw(self.img).polygon(pts, fill=color(c))
        self.px = self.img.load()

    def round_rect(self, x, y, w, h, r, c):
        ImageDraw.Draw(self.img).rounded_rectangle([x, y, x + w - 1, y + h - 1], r, fill=color(c))
        self.px = self.img.load()

    def speckle(self, x, y, w, h, c, density, rng, only_on=None):
        """Scatter single pixels. only_on limits speckles to pixels of that color."""
        target = color(only_on) if only_on else None
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                if rng.random() < density:
                    if target is None or self.get(xx, yy) == target:
                        self.set(xx, yy, c)

    def recolor(self, src, dst, region=None):
        x0, y0, x1, y1 = region if region else (0, 0, self.w, self.h)
        s = color(src)
        for yy in range(y0, y1):
            for xx in range(x0, x1):
                if self.get(xx, yy) == s:
                    self.set(xx, yy, dst)

    # -- composition --------------------------------------------------------
    def outline(self, c, diagonal=False):
        """Draws an outline on transparent pixels touching opaque ones."""
        snapshot = [[self.opaque(x, y) for x in range(self.w)] for y in range(self.h)]
        offsets = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        if diagonal:
            offsets += [(1, 1), (-1, -1), (1, -1), (-1, 1)]
        for y in range(self.h):
            for x in range(self.w):
                if snapshot[y][x]:
                    continue
                for dx, dy in offsets:
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and snapshot[ny][nx]:
                        self.set(x, y, c)
                        break

    def paste(self, other, x, y):
        self.img.alpha_composite(other.img, (x, y))
        self.px = self.img.load()

    def flipped(self):
        c = Canvas(self.w, self.h)
        c.img = self.img.transpose(Image.FLIP_LEFT_RIGHT)
        c.px = c.img.load()
        return c

    def scaled(self, factor):
        c = Canvas(self.w * factor, self.h * factor)
        c.img = self.img.resize((self.w * factor, self.h * factor), Image.NEAREST)
        c.px = c.img.load()
        return c

    def save(self, path):
        self.img.save(path)


def hash2(x, y, seed=0):
    """Deterministic small integer hash for repeatable 'random' details."""
    h = (x * 374761393 + y * 668265263 + seed * 2147483647) & 0xFFFFFFFF
    h = (h ^ (h >> 13)) * 1274126177 & 0xFFFFFFFF
    return h ^ (h >> 16)
