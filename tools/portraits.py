"""64x72 character portraits and 96x128 Min-Hapi."""
from .pix import *  # noqa: F401,F403
from . import goddess

PEOPLE = {
    # key: (kind, skin, hair, cloth, trim, background)
    "moshe": ("man", (200, 136, 96), (56, 40, 40), (32, 144, 96), (232, 184, 48), (16, 40, 48)),
    "jacob": ("warrior", (216, 160, 120), (168, 88, 40), (88, 104, 136), (232, 184, 48), (40, 24, 32)),
    "sean": ("knight", (232, 184, 144), (232, 200, 112), (232, 232, 240), (48, 96, 216), (16, 24, 56)),
    "elara": ("nordic", (240, 208, 184), (240, 240, 232), (168, 200, 240), (248, 248, 255), (24, 48, 104)),
    "vrakh": ("reptile", (104, 136, 56), (168, 40, 32), (72, 24, 24), (136, 88, 56), (56, 16, 16)),
    "sethrak": ("reptile", (72, 144, 120), (200, 152, 40), (56, 72, 88), (64, 200, 192), (16, 32, 40)),
    "cube": ("cyborg", (144, 144, 168), (88, 40, 136), (40, 32, 56), (184, 80, 248), (16, 0, 32)),
    "aion": ("cyborg", (184, 192, 216), (40, 96, 152), (72, 88, 120), (64, 216, 248), (8, 24, 40)),
    "tzira": ("mantid", (184, 136, 40), (72, 184, 88), (72, 80, 40), (232, 224, 200), (32, 32, 8)),
    "dax": ("rogue", (160, 104, 72), (40, 32, 40), (152, 88, 48), (232, 112, 32), (40, 28, 20)),
}


def bust(kind, skin, hair, cloth, trim, bg):
    c = Canvas(64, 72)
    sk, hr, cl, tr = ramp(skin), ramp(hair), ramp(cloth), ramp(trim)
    c.rect((0, 0, 63, 71), ramp(bg, 0.6), "top", lo=0, hi=2.5)
    c.poly([(4, 72), (10, 54), (24, 48), (40, 48), (54, 54), (60, 72)], cl)
    c.poly([(24, 48), (32, 62), (40, 48)], tr)
    c.rect((27, 40, 37, 52), sk)
    if kind == "reptile":
        c.ellipse((16, 14, 48, 46), sk)
        c.poly([(22, 32), (42, 32), (38, 50), (26, 50)], sk)
        for k in range(5):
            x = 20 + k * 6
            c.poly([(x, 18), (x + 3, 4 + abs(2 - k) * 3), (x + 6, 18)], hr)
        for x in (24, 40):
            c.ellipse((x - 4, 25, x + 4, 31), ramp((248, 208, 40)), "flat")
            c.line([(x, 25), (x, 31)], (16, 8, 8))
        c.line([(26, 42), (38, 42)], (24, 8, 8), 2)
        c.px(29, 36, sk[0]); c.px(35, 36, sk[0])
    elif kind == "mantid":
        c.poly([(10, 18), (32, 12), (54, 18), (38, 46), (32, 50), (26, 46)], sk)
        for x, s in ((17, -1), (47, 1)):
            c.ellipse((x - 9, 16, x + 9, 34), hr)
            c.ellipse((x - 4, 19, x, 23), WHITE, "flat")
            c.line([(32 + s * 6, 14), (32 + s * 18, 2), (32 + s * 30, 6)], skin, 1)
        c.line([(28, 44), (32, 40), (36, 44)], (40, 24, 8))
    elif kind == "cyborg":
        c.poly([(18, 14), (46, 14), (50, 40), (40, 50), (24, 50), (14, 40)], sk)
        c.rect((18, 24, 46, 31), BLACK, "flat")
        c.rect((21, 26, 43, 28), tr, "flat", lo=3)
        for x in range(26, 40, 3):
            c.line([(x, 40), (x, 45)], hr[1])
        c.line([(46, 16), (54, 4)], skin)
        c.ellipse((52, 2, 57, 7), tr, "flat")
    else:
        if kind in ("nordic", "rogue"):
            c.poly([(16, 20), (48, 20), (52, 60), (42, 54), (22, 54), (12, 60)], hr)
        c.ellipse((18, 12, 46, 46), sk)
        c.ellipse((17, 8, 47, 26), hr)
        c.poly([(18, 18), (23, 16), (21, 34), (18, 32)], hr)
        c.poly([(46, 18), (41, 16), (43, 34), (46, 32)], hr)
        for x in (26, 38):
            c.line([(x - 3, 25), (x + 3, 25)], hr[0])
            c.line([(x - 2, 28), (x + 2, 28)], (248, 248, 248))
            c.px(x, 28, (32, 64, 120))
            c.line([(x - 2, 27), (x + 2, 27)], (24, 16, 24))
        c.line([(32, 29), (31, 35), (33, 35)], sk[1])
        c.line([(28, 40), (36, 40)], (136, 64, 64))
        if kind == "man":          # Moshe: short beard, emerald headband, ankh
            c.poly([(21, 34), (25, 41), (32, 43), (39, 41), (43, 34), (40, 48), (32, 51), (24, 48)], hr)
            c.line([(28, 40), (36, 40)], (184, 96, 88))
            c.rect((18, 16, 46, 19), EMERALD)
            c.paint(c.mask(lambda d: d.ellipse((29, 56, 35, 63), outline=1, width=2)), GOLD)
            c.rect((31, 62, 33, 70), GOLD)
            c.rect((28, 64, 36, 65), GOLD)
        if kind == "warrior":      # Jacob: full beard, pauldrons
            c.poly([(19, 32), (26, 40), (38, 40), (45, 32), (44, 48), (32, 56), (20, 48)], hr)
            c.line([(28, 41), (36, 41)], (64, 24, 16))
            for b in ((0, 50, 20, 68), (44, 50, 63, 68)):
                c.ellipse(b, STEEL)
                c.ellipse((b[0] + 7, b[1] + 6, b[0] + 12, b[1] + 11), GOLD)
        if kind == "knight":       # Sean: circlet and clean lines
            c.rect((18, 17, 46, 19), LAPIS)
            c.ellipse((29, 14, 35, 21), CYAN)
            for x in (8, 50):
                c.rect((x, 54, x + 6, 72), tr)
        if kind == "nordic":
            c.rect((18, 15, 46, 16), WHITE)
            c.ellipse((30, 12, 34, 18), CYAN)
        if kind == "rogue":
            c.line([(18, 20), (46, 34)], (24, 16, 16), 2)
            c.ellipse((34, 24, 43, 33), BLACK)
    img = c.image(outline=None)
    frame = Canvas(64, 72)
    frame.a = __import__("numpy").array(img)
    for i, col in enumerate((GOLD[1], GOLD[3])):
        frame.line([(i, i), (63 - i, i), (63 - i, 71 - i), (i, 71 - i), (i, i)], col)
    return frame.image(outline=None)


def build(out):
    for k, v in PEOPLE.items():
        bust(*v).save(out / f"{k}.png", optimize=True)
    goddess.draw(1.0).save(out / "minhapi.png", optimize=True)
