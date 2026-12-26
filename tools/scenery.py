"""Roadside sprites. Drawn at native size; the engine scales them with distance."""
import math
import random
from PIL import Image
from . import goddess
from .pix import *  # noqa: F401,F403

S = {}


def sprite(w, h):
    def reg(fn):
        S[fn.__name__] = (w, h, fn)
        return fn
    return reg


@sprite(56, 96)
def palm(c, r):
    c.limb([(26, 95), (28, 70), (32, 45), (30, 26)], BARK, 6)
    for y in range(30, 94, 6):
        c.line([(25, y), (33, y - 1)], BARK[0])
    for ang in (-170, -135, -100, -60, -20, 15, 195):
        a = math.radians(ang)
        ex, ey = 30 + math.cos(a) * 26, 26 + math.sin(a) * 18 + abs(math.cos(a)) * 8
        mx, my = 30 + math.cos(a) * 15, 26 + math.sin(a) * 18 - 4
        c.poly([(30, 26), (mx, my - 4), (ex, ey), (mx, my + 4)], LEAF)
        c.line([(30, 26), (mx, my), (ex, ey)], LEAF[0])
    for x in (26, 33, 30):
        c.ellipse((x - 3, 27, x + 3, 34), AMBER)


@sprite(128, 80)
def pyramid(c, r):
    c.poly([(2, 79), (62, 2), (82, 79)], SAND, "flat")
    c.poly([(62, 2), (126, 68), (82, 79)], ramp((168, 128, 72)), "flat")
    for y in range(12, 78, 6):
        t = (y - 2) / 77
        c.line([(62 - 60 * t, y), (62 + 20 * t, y)], SAND[0])
    c.poly([(62, 2), (55, 12), (70, 13)], GOLD)


@sprite(96, 128)
def statue_minhapi(c, r):
    c.a[:] = __import__("numpy").array(goddess.draw(1.0, stone=True))


@sprite(24, 96)
def obelisk(c, r):
    c.poly([(6, 90), (9, 14), (12, 3), (15, 14), (18, 90)], SAND, "right")
    c.poly([(9, 14), (12, 3), (15, 14)], GOLD)
    for y in range(20, 84, 7):
        c.rect((10, y, 13, y + 3), ramp((96, 72, 48)), "flat")
    c.rect((3, 89, 21, 95), STONE)


@sprite(64, 88)
def pylon(c, r):
    c.poly([(2, 87), (10, 14), (54, 14), (62, 87)], SAND)
    c.rect((6, 8, 58, 15), EMERALD)
    c.rect((4, 4, 60, 8), GOLD)
    c.rect((24, 48, 40, 87), BLACK, "flat")
    for x in (16, 46):
        c.ellipse((x - 5, 26, x + 5, 36), GOLD)
        c.line([(x, 38), (x, 70)], LAPIS[2], 2)


@sprite(48, 80)
def column(c, r):
    c.rect((14, 18, 34, 74), IVORY)
    for x in (19, 24, 29):
        c.line([(x, 20), (x, 72)], IVORY[1])
    c.poly([(8, 8), (40, 8), (34, 20), (14, 20)], EMERALD)
    c.rect((6, 3, 42, 8), GOLD)
    c.rect((10, 73, 38, 79), STONE)
    c.rect((14, 58, 34, 63), TURQ)


@sprite(32, 40)
def brazier(c, r):
    c.poly([(8, 20), (24, 20), (20, 28), (12, 28)], GOLD)
    c.rect((14, 28, 18, 36), GOLD)
    c.rect((8, 36, 24, 39), STONE)
    c.poly([(10, 20), (13, 6), (16, 13), (19, 1), (23, 20)], ORANGE, "top")
    c.poly([(13, 20), (16, 11), (19, 20)], AMBER, "top")


@sprite(40, 32)
def reeds(c, r):
    for i in range(18):
        x = 3 + i * 2
        top = r.randint(2, 16)
        c.line([(x, 31), (x + r.randint(-4, 4), top)], LEAF[r.randint(1, 3)])
        if i % 3 == 0:
            c.ellipse((x - 2, top - 2, x + 2, top + 3), IVORY)


@sprite(72, 56)
def house_nile(c, r):
    c.rect((6, 20, 66, 55), SAND)
    c.rect((4, 16, 68, 20), ramp((168, 104, 64)))
    c.rect((30, 34, 42, 55), BLACK, "flat")
    for x in (14, 52):
        c.rect((x, 28, x + 7, 36), BLACK, "flat")
    c.poly([(8, 16), (20, 4), (36, 16)], EMERALD)


@sprite(48, 40)
def rock(c, r):
    c.poly([(2, 39), (6, 20), (16, 8), (30, 12), (42, 22), (46, 39)], ROCK)
    c.poly([(16, 8), (22, 24), (12, 39), (6, 20)], ramp((144, 136, 152)))


@sprite(48, 96)
def pine(c, r):
    c.rect((21, 80, 27, 95), BARK)
    for i, (y, w) in enumerate(((84, 23), (64, 20), (46, 16), (30, 11))):
        c.poly([(24 - w, y), (24, y - 34), (24 + w, y)], PINE)
        c.poly([(24 - w // 2, y - 17), (24, y - 34), (24 + w // 2, y - 17), (24, y - 21)], SNOW)


@sprite(80, 72)
def nordic_temple(c, r):
    c.rect((12, 38, 68, 71), ramp((168, 120, 80)))
    c.poly([(2, 40), (40, 4), (78, 40)], ramp((88, 104, 152)))
    c.poly([(8, 34), (40, 4), (72, 34), (40, 14)], SNOW)
    c.line([(40, 4), (30, 0)], GOLD[3], 2)
    c.line([(40, 4), (50, 0)], GOLD[3], 2)
    c.rect((33, 50, 47, 71), BLACK, "flat")
    for x in (16, 24, 54, 62):
        c.rect((x, 40, x + 3, 71), IVORY)


@sprite(40, 64)
def runestone(c, r):
    c.poly([(8, 63), (6, 16), (18, 2), (32, 12), (34, 63)], ROCK)
    for y in range(16, 56, 9):
        x = 14 + r.randint(0, 6)
        c.line([(x, y), (x, y + 6), (x + 5, y + 2)], CYAN[2])
    c.rect((2, 60, 38, 63), SNOW)


@sprite(72, 56)
def lodge(c, r):
    c.rect((8, 26, 64, 55), BARK)
    for y in range(30, 55, 5):
        c.line([(8, y), (64, y)], BARK[0])
    c.poly([(2, 30), (36, 4), (70, 30)], SNOW)
    c.rect((30, 36, 42, 55), BLACK, "flat")
    for x in (14, 50):
        c.rect((x, 34, x + 9, 43), AMBER, "flat")


@sprite(64, 96)
def crystal_big(c, r):
    for x, w, h, t in ((14, 9, 52, VIOLET), (46, 10, 64, CYAN), (30, 13, 92, ramp((64, 232, 176)))):
        c.poly([(x - w, 95), (x - w, 95 - h + 16), (x, 95 - h), (x, 95)], t, "flat", lo=2, hi=2)
        c.poly([(x, 95), (x, 95 - h), (x + w, 95 - h + 14), (x + w, 95)], t, "flat", lo=1, hi=1)
        c.line([(x, 95 - h + 2), (x, 94)], t[3])


@sprite(40, 32)
def crystal_small(c, r):
    for x, w, h, t in ((10, 6, 20, CYAN), (30, 6, 16, VIOLET), (20, 7, 30, ramp((64, 232, 176)))):
        c.poly([(x - w, 31), (x, 31 - h), (x + w, 31)], t, "right")


@sprite(56, 64)
def stalagmite(c, r):
    c.poly([(2, 63), (16, 30), (22, 2), (30, 34), (38, 18), (54, 63)], ramp((104, 88, 112)))


@sprite(96, 72)
def agartha_house(c, r):
    c.ellipse((6, 14, 58, 90), ramp((160, 184, 184)))
    c.ellipse((46, 34, 92, 100), ramp((136, 160, 168)))
    for x, y in ((18, 36), (32, 30), (44, 40), (62, 52), (76, 50), (24, 56), (38, 56)):
        c.ellipse((x, y, x + 7, y + 9), ramp((80, 255, 200)), "flat")
    c.line([(32, 14), (32, 2)], GOLD[3], 2)
    c.ellipse((29, 0, 35, 6), CYAN)


@sprite(96, 96)
def mars_fort(c, r):
    c.rect((10, 40, 86, 95), RED)
    for x in (4, 40, 74):
        c.rect((x, 22, x + 18, 95), ramp((152, 56, 40)))
        c.poly([(x - 3, 24), (x + 9, 4), (x + 21, 24)], BRONZE)
        c.rect((x + 6, 32, x + 11, 42), AMBER, "flat")
    c.rect((38, 62, 58, 95), BLACK, "flat")
    for y in range(66, 94, 6):
        c.line([(38, y), (58, y)], BRONZE[2])


@sprite(48, 80)
def mars_spire(c, r):
    c.poly([(8, 79), (14, 50), (10, 34), (22, 2), (26, 28), (38, 40), (32, 56), (42, 79)], ramp((184, 80, 48)))
    for y in (44, 58, 70):
        c.line([(14, y), (36, y - 3)], RED[0])


@sprite(64, 64)
def mars_banner(c, r):
    c.rect((8, 2, 11, 63), BRONZE)
    c.poly([(11, 4), (52, 6), (50, 44), (32, 36), (11, 46)], RED)
    c.poly([(22, 14), (32, 9), (42, 14), (42, 26), (32, 31), (22, 26)], BLACK, "flat")
    c.rect((28, 16, 36, 24), RED, "flat", lo=3, hi=3)


@sprite(96, 72)
def radar_base(c, r):
    c.rect((10, 48, 86, 71), STEEL)
    c.rect((44, 26, 52, 48), STEEL)
    c.ellipse((20, 2, 62, 36), ramp((176, 184, 200)))
    c.line([(41, 19), (64, 4)], RED[2], 2)
    for x in range(16, 82, 12):
        c.rect((x, 55, x + 6, 61), AMBER, "flat")


@sprite(80, 96)
def factory(c, r):
    c.rect((4, 46, 76, 95), ramp((160, 104, 72)))
    for x in (12, 34, 56):
        c.rect((x, 10, x + 10, 46), STEEL)
        c.rect((x - 2, 10, x + 12, 15), ORANGE)
        c.ellipse((x - 2, 0, x + 14, 10), ramp((136, 128, 136)), "round")
    for x in range(10, 72, 12):
        c.rect((x, 58, x + 7, 68), AMBER, "flat")
        c.rect((x, 76, x + 7, 86), BLACK, "flat")


@sprite(64, 72)
def neon_sign(c, r):
    for x in (12, 50):
        c.rect((x, 30, x + 3, 71), STEEL)
    c.rect((2, 4, 62, 34), BLACK, "flat")
    c.line([(5, 7), (58, 7), (58, 30), (5, 30), (5, 7)], (255, 72, 200))
    c.paint(c.mask(lambda d: d.ellipse((10, 11, 24, 25), outline=1, width=2)), ramp((255, 216, 72)), "flat", lo=3)
    c.line([(28, 25), (36, 11), (44, 25), (28, 25)], (72, 255, 255))
    for x in (48, 53):
        c.line([(x, 12), (x, 24)], (255, 72, 200))


@sprite(96, 56)
def cargo_ship(c, r):
    c.ellipse((4, 12, 92, 40), STEEL)
    c.poly([(20, 30), (6, 50), (30, 36)], ORANGE)
    c.poly([(76, 30), (90, 50), (66, 36)], ORANGE)
    c.ellipse((34, 6, 62, 24), ramp((96, 168, 232)))
    for x in range(20, 80, 10):
        c.ellipse((x, 30, x + 4, 34), AMBER, "flat")
    c.rect((28, 44, 68, 55), BRONZE)


@sprite(32, 88)
def lamp_post(c, r):
    c.rect((14, 8, 17, 87), STEEL)
    c.rect((6, 6, 26, 10), STEEL)
    c.ellipse((3, 9, 13, 17), ramp((255, 224, 136)), "flat")
    c.ellipse((19, 9, 29, 17), ramp((255, 224, 136)), "flat")


@sprite(72, 112)
def black_monolith(c, r):
    c.poly([(14, 111), (14, 24), (36, 12), (36, 100)], ramp((56, 48, 72)), "flat", lo=2, hi=2)
    c.poly([(36, 100), (36, 12), (60, 24), (60, 111)], ramp((40, 32, 56)), "flat", lo=1, hi=1)
    c.poly([(14, 24), (36, 12), (60, 24), (36, 34)], ramp((80, 64, 104)), "flat")
    for y in range(40, 100, 14):
        c.line([(18, y), (32, y + 7)], VIOLET[2])
        c.line([(40, y + 7), (56, y)], VIOLET[1])
    c.ellipse((31, 56, 41, 66), ramp((232, 48, 64)), "flat")


@sprite(64, 80)
def cube_float(c, r):
    top = [(32, 6), (58, 20), (32, 34), (6, 20)]
    c.poly(top, ramp((104, 88, 136)), "flat")
    c.poly([(6, 20), (32, 34), (32, 62), (6, 48)], ramp((56, 48, 80)), "flat")
    c.poly([(32, 34), (58, 20), (58, 48), (32, 62)], ramp((40, 32, 56)), "flat", lo=1)
    c.line(top + [top[0]], VIOLET[3])
    c.line([(32, 34), (32, 62)], VIOLET[2])
    c.ellipse((14, 72, 50, 79), ramp((88, 40, 120)), "flat")


@sprite(40, 96)
def watcher(c, r):
    c.rect((17, 26, 22, 95), ramp((88, 80, 112)))
    c.poly([(2, 18), (20, 2), (38, 18), (20, 34)], ramp((72, 56, 96)))
    c.ellipse((12, 10, 28, 26), WHITE)
    c.ellipse((16, 14, 24, 22), ramp((232, 48, 64)), "flat")


@sprite(96, 56)
def white_city(c, r):
    for x, w, h in ((6, 14, 34), (24, 18, 50), (46, 12, 40), (62, 20, 28)):
        c.rect((x, 55 - h, x + w, 55), WHITE)
        c.ellipse((x, 55 - h - w / 2, x + w, 55 - h + w / 2), ramp((184, 216, 255)))
        for y in range(55 - h + 8, 52, 7):
            c.line([(x + 3, y), (x + w - 3, y)], (72, 152, 232))


@sprite(64, 40)
def flyer(c, r):
    c.ellipse((8, 10, 56, 28), WHITE)
    c.ellipse((22, 4, 42, 18), ramp((96, 176, 248)))
    c.poly([(12, 22), (0, 34), (22, 26)], STEEL)
    c.poly([(52, 22), (63, 34), (42, 26)], STEEL)
    c.ellipse((24, 30, 40, 36), CYAN, "flat")


@sprite(80, 96)
def mantid_crane(c, r):
    c.limb([(14, 95), (26, 56), (16, 30), (44, 8), (72, 24)], OLIVE, 7)
    c.limb([(40, 95), (30, 62), (26, 56)], OLIVE, 5)
    c.line([(72, 24), (68, 58)], AMBER[2], 2)
    c.poly([(58, 58), (78, 58), (72, 72), (64, 72)], AMBER)
    for x, y in ((26, 56), (16, 30), (44, 8)):
        c.ellipse((x - 6, y - 6, x + 6, y + 6), AMBER)


@sprite(64, 56)
def bio_pod(c, r):
    c.ellipse((10, 4, 54, 56), AMBER)
    c.ellipse((20, 14, 42, 44), ramp((120, 200, 64)))
    c.ellipse((27, 24, 35, 36), BLACK, "flat")
    for x in (4, 56):
        c.limb([(32, 50), (x + 2, 42), (x, 55)], OLIVE, 4)


@sprite(80, 72)
def ruin(c, r):
    c.poly([(4, 71), (4, 20), (14, 26), (20, 8), (28, 30), (36, 22), (38, 71)], ramp((136, 128, 120)))
    c.poly([(44, 71), (44, 40), (56, 32), (60, 46), (76, 38), (76, 71)], ramp((120, 112, 104)))
    for x in (10, 22, 50, 64):
        for y in (38, 54):
            c.rect((x, y, x + 7, y + 9), BLACK, "flat")


@sprite(40, 80)
def pole_broken(c, r):
    c.limb([(16, 79), (22, 4)], BARK, 4)
    c.line([(8, 14), (36, 8)], BARK[2], 3)
    c.line([(10, 14), (2, 40), (0, 62)], BLACK[1])
    c.line([(34, 9), (39, 30)], BLACK[1])


@sprite(72, 40)
def wreck(c, r):
    c.poly([(2, 34), (8, 20), (24, 18), (32, 6), (52, 8), (60, 22), (70, 26), (70, 34)], ramp((160, 88, 56)))
    c.poly([(30, 18), (35, 10), (49, 12), (52, 20)], BLACK, "flat")
    for x in (10, 50):
        c.ellipse((x, 26, x + 14, 39), BLACK)


@sprite(64, 96)
def veil_gate(c, r):
    c.paint(c.mask(lambda d: d.ellipse((4, 4, 60, 100), outline=1, width=7)), VIOLET, "top")
    c.paint(c.mask(lambda d: d.ellipse((12, 12, 52, 92), outline=1, width=3)), CYAN, "top")
    for _ in range(26):
        c.px(r.randint(18, 46), r.randint(20, 84), WHITE[r.randint(1, 3)])


@sprite(48, 64)
def shard(c, r):
    c.poly([(24, 2), (40, 26), (28, 50), (10, 30)], VIOLET, "right")
    c.poly([(24, 2), (28, 50), (10, 30)], CYAN, "left")
    c.ellipse((14, 58, 34, 63), ramp((88, 56, 152)), "flat")


@sprite(64, 72)
def emerald_tree(c, r):
    c.limb([(32, 71), (30, 46)], BARK, 7)
    for x, y, s in ((18, 34, 17), (46, 34, 17), (32, 18, 19), (32, 38, 16)):
        c.ellipse((x - s, y - s * 0.8, x + s, y + s * 0.8), EMERALD)
    for _ in range(14):
        c.px(r.randint(10, 54), r.randint(8, 46), GOLD[3])


@sprite(48, 48)
def shrine(c, r):
    c.rect((6, 40, 42, 47), STONE)
    c.rect((12, 16, 36, 40), IVORY)
    c.poly([(6, 18), (24, 4), (42, 18)], GOLD)
    c.rect((18, 22, 30, 40), EMERALD, "flat", lo=1, hi=1)
    c.paint(c.mask(lambda d: d.ellipse((21, 24, 27, 30), outline=1, width=1)), GOLD, "flat", lo=3)
    c.line([(24, 30), (24, 38)], GOLD[3])
    c.line([(21, 32), (27, 32)], GOLD[3])


# ----------------------------------------------- road objects and pickups
@sprite(40, 24)
def barrier(c, r):
    c.rect((2, 6, 37, 16), IVORY)
    for x in range(2, 34, 10):
        c.poly([(x, 16), (x + 5, 6), (x + 10, 6), (x + 5, 16)], RED)
    for x in (6, 30):
        c.rect((x, 16, x + 3, 23), STEEL)


@sprite(36, 16)
def oil(c, r):
    c.ellipse((1, 4, 34, 15), ramp((56, 40, 80)))
    c.ellipse((8, 6, 20, 11), ramp((120, 80, 168)))


@sprite(32, 24)
def debris(c, r):
    c.poly([(2, 23), (8, 10), (14, 18), (20, 8), (30, 23)], ramp((136, 112, 96)))


@sprite(24, 28)
def manuscript(c, r):
    c.rect((5, 6, 18, 22), IVORY)
    c.ellipse((2, 2, 21, 8), GOLD)
    c.ellipse((2, 20, 21, 26), GOLD)
    for y in (10, 13, 16):
        c.line([(8, y), (15, y)], LAPIS[1])


@sprite(24, 24)
def ankh(c, r):
    c.paint(c.mask(lambda d: d.ellipse((7, 1, 16, 12), outline=1, width=3)), GOLD)
    c.rect((10, 11, 13, 22), GOLD)
    c.rect((4, 13, 19, 16), GOLD)


@sprite(32, 40)
def prisoner(c, r):
    c.ellipse((11, 2, 21, 12), ramp((216, 152, 112)))
    c.poly([(10, 12), (22, 12), (24, 30), (8, 30)], ramp((200, 160, 96)))
    c.limb([(12, 14), (4, 4)], ramp((216, 152, 112)), 3)
    c.limb([(20, 14), (28, 4)], ramp((216, 152, 112)), 3)
    for x in (12, 20):
        c.rect((x - 2, 30, x + 1, 39), BLACK)


@sprite(32, 16)
def weapon_drop(c, r):
    c.limb([(3, 12), (28, 4)], GOLD, 3)
    c.ellipse((24, 1, 31, 8), CYAN)


def build(out):
    for name, (w, h, fn) in S.items():
        c = Canvas(w, h)
        fn(c, random.Random(name))
        c.image().save(out / f"{name}.png", optimize=True)
    return sorted(S)
