"""2D pixel-art helpers: shaded polygons with ordered dithering and outlines."""
import numpy as np
from PIL import Image, ImageDraw
from .raster import BAYER, ramp, add_outline, snap


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)
        yy, xx = np.mgrid[0:h, 0:w]
        self.xx, self.yy = xx, yy
        self.dither = BAYER[yy % 4, xx % 4]

    def mask(self, draw):
        m = Image.new("1", (self.w, self.h))
        draw(ImageDraw.Draw(m))
        return np.array(m, bool)

    def paint(self, mask, tones, light="left", lo=0.0, hi=3.0, noise=0.8):
        """Fill `mask` with a ramp, shading across the shape's bounding box."""
        if not mask.any():
            return
        ys, xs = np.nonzero(mask)
        x = (self.xx - xs.min()) / max(1, xs.max() - xs.min())
        y = (self.yy - ys.min()) / max(1, ys.max() - ys.min())
        t = {"left": 1 - x, "right": x, "top": 1 - y, "round": 1 - ((x - 0.35) ** 2 + (y - 0.3) ** 2) ** 0.5 * 1.3,
             "flat": np.full(x.shape, 0.67)}[light]
        lum = lo + (hi - lo) * np.clip(t, 0, 1) + noise * self.dither
        idx = np.clip(np.floor(lum + 0.5), 0, len(tones) - 1).astype(int)
        lut = np.array([(*c, 255) for c in tones], np.uint8)
        self.a[mask] = lut[idx[mask]]

    def poly(self, pts, tones, light="left", **k):
        self.paint(self.mask(lambda d: d.polygon([tuple(map(float, p)) for p in pts], fill=1)), tones, light, **k)

    def ellipse(self, box, tones, light="round", **k):
        self.paint(self.mask(lambda d: d.ellipse(box, fill=1)), tones, light, **k)

    def rect(self, box, tones, light="left", **k):
        self.paint(self.mask(lambda d: d.rectangle(box, fill=1)), tones, light, **k)

    def line(self, pts, col, width=1):
        m = self.mask(lambda d: d.line([tuple(map(float, p)) for p in pts], fill=1, width=width))
        self.a[m] = (*col, 255)

    def px(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (*col, 255)

    def limb(self, pts, tones, width):
        m = self.mask(lambda d: d.line([tuple(map(float, p)) for p in pts], fill=1, width=width, joint="curve"))
        for p in (pts[0], pts[-1]):
            r = width / 2 - 0.5
            m |= self.mask(lambda d: d.ellipse((p[0] - r, p[1] - r, p[0] + r, p[1] + r), fill=1))
        self.paint(m, tones, "left")

    def image(self, outline=(16, 8, 24)):
        a = self.a.copy()
        if outline:
            add_outline(a, outline)
        return Image.fromarray(a, "RGBA")


GOLD = ramp((232, 184, 48))
IVORY = ramp((232, 224, 200))
EMERALD = ramp((32, 168, 104))
SKIN_MH = ramp((24, 144, 88))
TURQ = ramp((48, 200, 192))
LAPIS = ramp((48, 72, 192))
STONE = ramp((168, 152, 128))
SAND = ramp((224, 184, 112))
BARK = ramp((136, 88, 48))
LEAF = ramp((56, 152, 56))
PINE = ramp((32, 104, 80))
SNOW = ramp((224, 232, 248))
ROCK = ramp((120, 112, 128))
RED = ramp((192, 48, 40))
BRONZE = ramp((136, 88, 56))
BLACK = ramp((48, 40, 56))
STEEL = ramp((136, 144, 168))
VIOLET = ramp((152, 72, 216))
AMBER = ramp((232, 160, 40))
OLIVE = ramp((112, 128, 48))
CYAN = ramp((64, 216, 248))
WHITE = ramp((240, 240, 255))
ORANGE = ramp((232, 112, 32))
