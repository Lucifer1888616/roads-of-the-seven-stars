"""Min-Hapi. One drawing routine for every depiction, so her form never drifts:
emerald skin, exactly seven arms (three symmetrical pairs and one central),
golden eyes lined in black, long black hair, golden Atef crown, white linen and
a broad Wesekh collar."""
from .pix import Canvas, GOLD, IVORY, SKIN_MH, TURQ, LAPIS, BLACK, STONE, ramp

ARM_COUNT = 7


def arm_paths():
    """Arms in a 96x128 design space, shoulder -> elbow -> hand."""
    pairs = [
        [(37, 52), (20, 40), (16, 20)],   # raised
        [(36, 56), (14, 58), (4, 46)],    # outstretched
        [(37, 60), (20, 76), (10, 90)],   # lowered
    ]
    arms = []
    for p in pairs:
        arms.append(p)
        arms.append([(96 - x, y) for x, y in p])
    arms.append([(48, 56), (38, 68), (48, 66)])  # the central ceremonial arm
    return arms


def draw(scale=1.0, stone=False, held=True):
    w, h = int(96 * scale), int(128 * scale)
    c = Canvas(w, h)
    S = lambda pts: [(x * scale, y * scale) for x, y in pts]
    B = lambda *b: tuple(v * scale for v in b)
    skin = STONE if stone else SKIN_MH
    linen = ramp((184, 168, 144)) if stone else IVORY
    gold = ramp((200, 168, 104)) if stone else GOLD
    hair = ramp((104, 96, 96)) if stone else ramp((40, 32, 48))
    aw = max(2, int(round(5 * scale)))
    arms = arm_paths()
    # Hair falls behind the shoulders.
    c.poly(S([(40, 30), (56, 30), (63, 70), (33, 70)]), hair)
    for a in arms[:6]:
        c.limb(S(a), skin, aw)
        e, hd = a[1], a[2]
        c.ellipse(B(hd[0] - 3.5, hd[1] - 3.5, hd[0] + 3.5, hd[1] + 3.5), skin)
        mx, my = (e[0] + hd[0]) / 2, (e[1] + hd[1]) / 2
        c.line(S([(mx - 2.5, my), (mx + 2.5, my)]), gold[3], max(1, int(2 * scale)))
    # Torso, linen dress.
    c.poly(S([(39, 50), (57, 50), (54, 74), (42, 74)]), skin)
    c.poly(S([(40, 60), (56, 60), (55, 72), (58, 84), (68, 122), (28, 122), (38, 84), (41, 72)]), linen)
    for x in (41, 48, 55):
        c.line(S([(48 + (x - 48) * 0.3, 84), (x + (x - 48) * 1.4, 121)]), linen[1])
    c.poly(S([(40, 74), (56, 74), (56, 80), (40, 80)]), gold)
    c.poly(S([(45, 80), (51, 80), (53, 112), (43, 112)]), TURQ if not stone else STONE)
    for x in (37, 59):
        c.ellipse(B(x - 5, 119, x + 5, 127), skin)
    # Head.
    c.poly(S([(44, 42), (52, 42), (52, 50), (44, 50)]), skin)
    c.ellipse(B(39, 24, 57, 46), skin)
    c.poly(S([(38, 28), (43, 24), (40, 56), (35, 56)]), hair)
    c.poly(S([(58, 28), (53, 24), (56, 56), (61, 56)]), hair)
    c.ellipse(B(39, 22, 57, 31), hair)
    # Wesekh collar.
    c.paint(c.mask(lambda d: d.pieslice(B(33, 37, 63, 63), 0, 180, fill=1)), gold, "left")
    c.paint(c.mask(lambda d: d.pieslice(B(37, 39, 59, 59), 0, 180, fill=1)), LAPIS if not stone else STONE, "left")
    c.paint(c.mask(lambda d: d.pieslice(B(41, 41, 55, 55), 0, 180, fill=1)), TURQ if not stone else STONE, "left")
    c.paint(c.mask(lambda d: d.pieslice(B(44, 42, 52, 51), 0, 180, fill=1)), skin, "left")
    # Atef crown: white central crown between two plumes, on horns, with disc.
    c.poly(S([(40, 23), (36, 6), (41, 2), (44, 22)]), gold)
    c.poly(S([(56, 23), (60, 6), (55, 2), (52, 22)]), gold)
    c.poly(S([(43, 24), (45, 6), (48, 2), (51, 6), (53, 24)]), linen)
    c.ellipse(B(45, 0, 51, 6), gold)
    c.line(S([(30, 21), (37, 25), (48, 24), (59, 25), (66, 21)]), gold[2], max(1, int(2 * scale)))
    c.line(S([(39, 26), (57, 26)]), gold[3], max(1, int(2 * scale)))
    # The central arm lies over the breast, holding an ankh.
    a = arms[6]
    c.limb(S(a), skin, aw)
    c.ellipse(B(a[2][0] - 3.5, a[2][1] - 3.5, a[2][0] + 3.5, a[2][1] + 3.5), skin)
    if held:
        lw = max(1, int(round(2 * scale)))
        c.paint(c.mask(lambda d: d.ellipse(B(45, 56, 51, 64), outline=1, width=lw)), gold)
        c.line(S([(48, 63), (48, 76)]), gold[3], lw)
        c.line(S([(43, 66), (53, 66)]), gold[3], lw)
    # Face: kohl-lined golden eyes, drawn last so they stay crisp.
    ex = lambda x: int(round(x * scale))
    k, iris, lip = (16, 8, 16), ((255, 216, 72) if not stone else STONE[3]), ((144, 64, 72) if not stone else STONE[0])
    for sx in (44, 52):
        y = ex(34)
        x = ex(sx)
        r = max(1, int(round(scale * 1.6)))
        c.line([(x - r, y - 1), (x + r, y - 1)], k)
        c.line([(x - r, y), (x + r, y)], iris)
        c.px(x, y, iris if scale < 1.5 else k)
        c.px(x + (r + 1 if sx > 48 else -r - 1), y, k)
        c.line([(x - r, y - 3), (x + r, y - 3)], hair[0])
    c.line([(ex(48), ex(36)), (ex(48), ex(38))], skin[0])
    c.line([(ex(46), ex(41)), (ex(50), ex(41))], lip)
    return c.image()
