"""Original 5x7 pixel font, title logo, faction emblems and the campaign map."""
import math
import random
from PIL import Image, ImageDraw
import numpy as np
from .raster import add_outline
from .pix import *  # noqa: F401,F403
from .backgrounds import gradient

# Each glyph is seven rows of five bits, written as base-32 digits.
FONT = {
    "A": "4AHHVHH", "B": "UHHUHHU", "C": "EHGGGHE", "D": "SIHHHIS", "E": "VGGUGGV", "F": "VGGUGGG",
    "G": "EHGNHHF", "H": "HHHVHHH", "I": "E44444E", "J": "72222IC", "K": "HIKOKIH", "L": "GGGGGGV",
    "M": "HRLLHHH", "N": "HPPLJJH", "O": "EHHHHHE", "P": "UHHUGGG", "Q": "EHHHLID", "R": "UHHUKIH",
    "S": "FGGE11U", "T": "V444444", "U": "HHHHHHE", "V": "HHHHHA4", "W": "HHHLLLA", "X": "HHA4AHH",
    "Y": "HHA4444", "Z": "V1248GV",
    "0": "EHJLPHE", "1": "4C4444E", "2": "EH1248V", "3": "V2421HE", "4": "26AIV22", "5": "VGU11HE",
    "6": "68GUHHE", "7": "V124888", "8": "EHHEHHE", "9": "EHHF12C",
    " ": "0000000", ".": "00000CC", ",": "0000C48", "!": "4444404", "?": "EH12404", "'": "4480000",
    '"': "AAA0000", ":": "0CC0CC0", ";": "0CC0C48", "-": "000E000", "+": "044V440", "/": "0124 8G0".replace(" ", ""),
    "(": "2488842", ")": "8422248", "%": "OP248J3", "$": "4FKE5U4", "#": "AAVAVAA", "*": "04LELO4".replace("O", "4"),
    "=": "00V0V00", "<": "248G842", ">": "8421248", "_": "000000V", "&": "CIK8LID",
}
ORDER = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,!?'\":;-+/()%$#*=<>_&"


def glyph(ch):
    return [[(int(d, 32) >> (4 - x)) & 1 for x in range(5)] for d in FONT[ch]]


def build_font(out):
    img = Image.new("RGBA", (6 * len(ORDER), 8))
    for i, ch in enumerate(ORDER):
        for y, row in enumerate(glyph(ch)):
            for x, on in enumerate(row):
                if on:
                    img.putpixel((i * 6 + x, y), (255, 255, 255, 255))
    img.save(out / "font.png")
    (out / "font.txt").write_text(ORDER)


def big_text(text, scale, tones):
    """Display lettering: the pixel font with flared Kemetic serifs and a banded gradient."""
    w = len(text) * 6 * scale + 2 * scale
    h = 7 * scale + 2
    mask = np.zeros((h, w), bool)
    for i, ch in enumerate(text):
        g = glyph(ch)
        ox = i * 6 * scale + scale
        for y, row in enumerate(g):
            for x, on in enumerate(row):
                if on:
                    mask[y * scale + 1:(y + 1) * scale + 1, ox + x * scale:ox + (x + 1) * scale] = True
        for x in range(5):
            for y, edge in ((0, 1), (6, 7 * scale)):
                if g[y][x]:
                    flare = max(1, scale // 2)
                    x0 = ox + x * scale
                    mask[edge - 0:edge + 1, max(0, x0 - flare):x0 + scale + flare] = True
    c = Canvas(w, h)
    t = (np.mgrid[0:h, 0:w][0] / h)
    idx = np.where(t < 0.3, 3, np.where(t < 0.52, 2, np.where(t < 0.66, 3, np.where(t < 0.86, 1, 0))))
    lut = np.array([(*col, 255) for col in tones], np.uint8)
    c.a[mask] = lut[idx[mask]]
    return c.image()


def build_logo(out):
    img = Image.new("RGBA", (304, 74))
    a = big_text("MIN-HAPI", 6, GOLD)
    img.alpha_composite(a, ((304 - a.width) // 2, 0))
    b = big_text("ROADS OF THE SEVEN STARS", 2, EMERALD)
    img.alpha_composite(b, ((304 - b.width) // 2, 50))
    d = ImageDraw.Draw(img)
    for i in range(7):
        x, y = 80 + i * 24, 70 + (abs(3 - i) % 2)
        d.line((x - 3, y, x + 3, y), fill=(255, 255, 255, 255))
        d.line((x, y - 3, x, y + 3), fill=(255, 255, 255, 255))
    img.save(out / "logo.png")


def star(d, x, y, r, col):
    d.polygon([(x, y - r), (x + r * 0.3, y - r * 0.3), (x + r, y), (x + r * 0.3, y + r * 0.3), (x, y + r),
               (x - r * 0.3, y + r * 0.3), (x - r, y), (x - r * 0.3, y - r * 0.3)], fill=col)


def build_emblems(out):
    def save(name, fn):
        img = Image.new("RGBA", (32, 32))
        fn(ImageDraw.Draw(img))
        a = np.array(img)
        add_outline(a, (16, 8, 24))
        Image.fromarray(a).save(out / f"emblem_{name}.png")

    def brotherhood(d):
        for i in range(7):
            a = -math.pi / 2 + i * math.tau / 7
            d.line((16, 16, 16 + math.cos(a) * 14, 16 + math.sin(a) * 14), fill=(255, 216, 72), width=2)
        d.ellipse((7, 7, 25, 25), fill=(32, 160, 104), outline=(255, 216, 72))
        d.ellipse((13, 9, 19, 16), outline=(255, 240, 216), width=2)
        d.line((16, 15, 16, 23), fill=(255, 240, 216), width=2)
        d.line((11, 17, 21, 17), fill=(255, 240, 216), width=2)

    def pleiadian(d):   # seven golden stars around an open silver circle
        d.arc((8, 8, 24, 24), 30, 330, fill=(216, 224, 240), width=2)
        for i in range(7):
            a = -math.pi / 2 + i * math.tau / 7
            star(d, 16 + math.cos(a) * 12, 16 + math.sin(a) * 12, 3.5, (255, 216, 72))

    def blackscale(d):  # black cube within a crimson hexagon
        d.polygon([(16 + 14 * math.cos(i * math.pi / 3), 16 + 14 * math.sin(i * math.pi / 3)) for i in range(6)],
                  fill=(144, 88, 48), outline=(232, 32, 32), width=2)
        d.polygon([(16, 7), (24, 12), (24, 21), (16, 26), (8, 21), (8, 12)], fill=(24, 16, 24))
        d.line((8, 12, 16, 17, 24, 12), fill=(232, 32, 32))
        d.line((16, 17, 16, 26), fill=(232, 32, 32))

    def cubelegion(d):  # seven concentric rings around a dark core
        cols = [(144, 144, 168), (152, 72, 216)]
        for i in range(7):
            r = 15 - i * 2
            d.ellipse((16 - r, 16 - r, 16 + r, 16 + r), outline=cols[i % 2], fill=(24, 16, 40))
        d.rectangle((14, 14, 18, 18), fill=(232, 48, 64))

    def mantid(d):
        d.polygon([(16, 1), (29, 28), (3, 28)], outline=(232, 224, 200), fill=(72, 80, 40), width=2)
        for x, y in ((16, 13), (10, 23), (22, 23)):
            d.ellipse((x - 5, y - 5, x + 5, y + 5), outline=(232, 160, 40), width=2)

    def orion(d):
        d.polygon([(16, 1), (30, 9), (30, 23), (16, 31), (2, 23), (2, 9)], fill=(104, 72, 48), outline=(232, 112, 32), width=2)
        for x, y in ((9, 21), (16, 16), (23, 11)):
            star(d, x, y, 4, (255, 232, 200))

    for n, f in (("brotherhood", brotherhood), ("pleiadian", pleiadian), ("blackscale", blackscale),
                 ("cubelegion", cubelegion), ("mantid", mantid), ("orion", orion)):
        save(n, f)


MAP_NODES = [(34, 168), (58, 128), (40, 86), (94, 66), (122, 112), (140, 164), (192, 172), (210, 122),
             (178, 82), (226, 58), (268, 88), (282, 38)]


def build_map(out):
    img = gradient(320, 224, [(0, (16, 8, 48)), (0.6, (32, 24, 72)), (1, (16, 48, 72))])
    d = ImageDraw.Draw(img)
    r = random.Random(7)
    for _ in range(260):
        d.point((r.randrange(320), r.randrange(224)), fill=r.choice([(255, 255, 255), (144, 176, 255), (255, 216, 144)]))
    for cx, cy, rad, col in ((40, 160, 46, (168, 136, 80)), (66, 74, 34, (120, 152, 200)), (182, 176, 30, (168, 64, 48)),
                             (216, 92, 34, (40, 136, 112)), (270, 56, 36, (96, 48, 136))):
        for y in range(cy - rad, cy + rad):
            for x in range(cx - rad, cx + rad):
                q = ((x - cx) ** 2 + ((y - cy) * 1.5) ** 2) ** 0.5 / rad
                if q < 1 and r.random() < (1 - q) * 0.9 and 0 <= x < 320 and 0 <= y < 224:
                    img.putpixel((x, y), col + (255,))
    for a, b in zip(MAP_NODES, MAP_NODES[1:]):
        n = int(math.dist(a, b) / 6)
        for i in range(n + 1):
            x, y = a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n
            d.rectangle((x - 1, y - 1, x, y), fill=(232, 184, 48))
    img.save(out / "map.png")


def build(out):
    build_font(out)
    build_logo(out)
    build_emblems(out)
    build_map(out)
    # Application icon: the brotherhood emblem.
    Image.open(out / "emblem_brotherhood.png").resize((256, 256), Image.NEAREST).save(out / "icon.png")
