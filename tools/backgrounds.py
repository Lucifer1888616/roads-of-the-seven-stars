"""Sky and two parallax silhouette layers per theme. All tile horizontally."""
import math
import random
from PIL import Image, ImageDraw
import numpy as np
from .raster import BAYER, snap

W, SKY_H, FAR_H, NEAR_H = 512, 128, 72, 48


def q(c):
    return tuple(snap(min(255, max(0, v))) for v in c)


def gradient(w, h, stops):
    yy, xx = np.mgrid[0:h, 0:w]
    d = BAYER[yy % 4, xx % 4]
    bands = 14
    t = np.clip(np.floor(yy / (h - 1) * bands + d) / bands, 0, 1)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., 3] = 255
    pos = [s[0] for s in stops]
    for ch in range(3):
        v = np.interp(t, pos, [s[1][ch] for s in stops])
        out[..., ch] = np.clip(np.round(np.round((v / 255 * 15) + d * 0.6) * 17), 0, 255)
    return Image.fromarray(out, "RGBA")


def wrap(draw_fn, pts, **k):
    for off in (-W, 0, W):
        draw_fn([(x + off, y) for x, y in pts], **k)


def ridge(d, r, base, amp, col, lit, jag=16, smooth=False):
    n = W // jag
    ys = [base - r.random() * amp for _ in range(n)]
    pts = [(i * jag, ys[i % n]) for i in range(n + 1)]
    if smooth:
        pts = [(x, base - amp * (0.5 + 0.3 * math.sin(x / W * math.tau * 3) + 0.2 * math.sin(x / W * math.tau * 7 + 1)))
               for x in range(0, W + 1, 4)]
    d.polygon(pts + [(W, 100), (0, 100)], fill=col)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        if y1 < y0:
            d.polygon([(x0, y0), (x1, y1), (x1 - (x1 - x0) * 0.2, y1 + amp * 0.45)], fill=lit)


def skyline(d, r, base, kind, col, lit, glow):
    x = 0
    while x < W - 8:
        w = r.randint(10, 30)
        h = r.randint(8, 34)
        if kind == "city":
            d.rectangle((x, base - h, x + w - 3, 100), fill=col)
            d.ellipse((x, base - h - w // 3, x + w - 3, base - h + w // 3), fill=lit)
        elif kind == "factory":
            d.rectangle((x, base - h // 2, x + w, 100), fill=col)
            d.rectangle((x + w // 3, base - h, x + w // 3 + 4, base), fill=col)
            for s in range(3):
                d.ellipse((x + w // 3 - s * 2 - 3, base - h - 6 - s * 6, x + w // 3 + 7 + s, base - h - s * 6), fill=lit)
        elif kind == "cube":
            h += 8
            d.polygon([(x, base - h + 5), (x + w // 2, base - h), (x + w, base - h + 5), (x + w, 100), (x, 100)], fill=col)
            d.line([(x + w // 2, base - h), (x + w // 2, base)], fill=lit)
        elif kind == "ruins":
            d.polygon([(x, 100), (x, base - h), (x + w // 3, base - h + 8), (x + w // 2, base - h - 4),
                       (x + w, base - h // 2), (x + w, 100)], fill=col)
        elif kind == "frames":
            d.line([(x, base), (x, base - h), (x + w, base - h - 6), (x + w, base)], fill=col, width=3)
            d.line([(x, base), (x + w, base - h)], fill=lit, width=1)
            d.rectangle((x, base - 6, x + w, 100), fill=col)
        for _ in range(h // 6):
            px, py = x + r.randrange(2, max(3, w - 3)), r.randrange(base - h + 4, base)
            d.point((px, py), fill=glow)
            d.point((px + 1, py), fill=glow)
        x += w + r.randint(-2, 6)


def trees(d, r, base, col, pine):
    for x in range(0, W, 9):
        h = r.randint(8, 22)
        x += r.randint(-3, 3)
        if pine:
            d.polygon([(x - 6, base), (x, base - h), (x + 6, base)], fill=col)
        else:
            d.line([(x, base), (x + 2, base - h)], fill=col, width=2)
            for a in (-2.7, -2.0, -1.1, -0.4):
                d.line([(x + 2, base - h), (x + 2 + math.cos(a) * 8, base - h + math.sin(a) * 5 + 3)], fill=col, width=2)


def pyramids(d, r, base, col, lit):
    for cx, h in ((60, 44), (140, 28), (330, 54), (430, 34)):
        d.polygon([(cx - h * 1.2, base), (cx, base - h), (cx + h * 1.2, base)], fill=col)
        d.polygon([(cx - h * 1.2, base), (cx, base - h), (cx - h * 0.2, base)], fill=lit)


def stalactites(d, r, col, lit, h):
    for x in range(0, W, 14):
        l = r.randint(10, h)
        d.polygon([(x, 0), (x + 18, 0), (x + 9, l)], fill=col)
        d.line([(x + 4, 0), (x + 9, l - 2)], fill=lit)


def cubes(d, r, col, lit, edge, n):
    for _ in range(n):
        x, y, s = r.randrange(20, W - 40), r.randrange(8, 70), r.randint(6, 20)
        top = [(x, y), (x + s, y - s // 2), (x + 2 * s, y), (x + s, y + s // 2)]
        d.polygon(top, fill=lit, outline=edge)
        d.polygon([(x, y), (x + s, y + s // 2), (x + s, y + s * 1.6), (x, y + s)], fill=col, outline=edge)
        d.polygon([(x + s, y + s // 2), (x + 2 * s, y), (x + 2 * s, y + s), (x + s, y + s * 1.6)], fill=col, outline=edge)


# name: sky stops, far kind, far colours, near kind, near colours, extras
THEMES = {
    "nile": dict(sky=[(0, (40, 104, 216)), (0.6, (120, 192, 248)), (1, (248, 224, 168))], far="pyramids", fc=((184, 136, 112), (232, 184, 136)), near="palms", nc=(40, 112, 64), sun=(400, 30, (255, 240, 176)), clouds=(240, 240, 255)),
    "hyperborea": dict(sky=[(0, (24, 48, 136)), (0.55, (80, 136, 216)), (1, (216, 232, 255))], far="peaks", fc=((96, 112, 168), (232, 240, 255)), near="pines", nc=(32, 72, 88), sun=(90, 40, (255, 255, 232)), clouds=(216, 232, 255), stars=30),
    "agartha": dict(sky=[(0, (16, 8, 40)), (0.6, (24, 64, 96)), (1, (64, 168, 160))], far="crystals", fc=((40, 96, 128), (96, 232, 208)), near="peaks", nc=(48, 32, 72), roof=(56, 40, 80)),
    "mars": dict(sky=[(0, (72, 16, 32)), (0.55, (200, 72, 40)), (1, (248, 176, 104))], far="mesas", fc=((136, 48, 40), (208, 96, 56)), near="factory", nc=(80, 32, 32), sun=(380, 56, (255, 216, 168))),
    "sanctuary": dict(sky=[(0, (32, 40, 120)), (0.5, (184, 112, 168)), (1, (255, 216, 136))], far="pyramids", fc=((64, 120, 104), (136, 200, 152)), near="palms", nc=(24, 88, 72), sun=(256, 60, (255, 232, 152)), stars=40, goddess=True),
    "orion": dict(sky=[(0, (16, 16, 48)), (0.6, (104, 56, 72)), (1, (232, 136, 56))], far="factory", fc=((72, 56, 72), (136, 104, 104)), near="factory", nc=(40, 32, 48), stars=60, ships=True),
    "saturn": dict(sky=[(0, (8, 0, 24)), (0.6, (56, 16, 88)), (1, (136, 56, 152))], far="cube", fc=((40, 32, 64), (96, 72, 136)), near="cube", nc=(16, 12, 32), ring=True, cubes=9),
    "coast": dict(sky=[(0, (24, 120, 224)), (0.7, (136, 216, 255)), (1, (232, 255, 255))], far="sea", fc=((24, 152, 176), (168, 248, 240)), near="city", nc=(224, 232, 248), sun=(130, 34, (255, 255, 224)), clouds=(255, 255, 255), ships=True),
    "mantid": dict(sky=[(0, (40, 40, 16)), (0.6, (136, 120, 40)), (1, (232, 200, 104))], far="frames", fc=((104, 96, 48), (184, 152, 56)), near="frames", nc=(56, 64, 32), grid=True),
    "terran": dict(sky=[(0, (48, 56, 80)), (0.6, (144, 120, 136)), (1, (216, 176, 144))], far="ruins", fc=((88, 80, 104), (136, 120, 136)), near="ruins", nc=(48, 44, 60), sun=(300, 76, (255, 152, 104)), clouds=(168, 144, 160), ships=True),
    "veil": dict(sky=[(0, (8, 0, 40)), (0.4, (88, 24, 168)), (0.75, (32, 144, 176)), (1, (232, 184, 248))], far="crystals", fc=((72, 40, 136), (168, 120, 255)), near="pyramids", nc=(40, 24, 88), stars=120, cubes=4, ring=True),
    "liberation": dict(sky=[(0, (16, 0, 24)), (0.45, (120, 24, 72)), (0.8, (232, 120, 56)), (1, (255, 232, 152))], far="cube", fc=((64, 32, 72), (152, 64, 104)), near="ruins", nc=(32, 16, 40), sun=(256, 92, (200, 255, 200)), cubes=7, stars=50, goddess=True),
}


def build(out):
    from . import goddess
    for name, t in THEMES.items():
        r = random.Random(name)
        sky = gradient(W, SKY_H, [(p, c) for p, c in t["sky"]])
        d = ImageDraw.Draw(sky)
        for _ in range(t.get("stars", 0)):
            x, y = r.randrange(W), r.randrange(80)
            d.point((x, y), fill=q((255, 255, 255)) if r.random() < 0.6 else q((144, 176, 255)))
        if "sun" in t:
            x, y, c = t["sun"]
            d.ellipse((x - 17, y - 17, x + 17, y + 17), fill=q(tuple(v * 0.9 for v in c)))
            d.ellipse((x - 13, y - 13, x + 13, y + 13), fill=q(c))
        if t.get("ring"):
            d.ellipse((340, 18, 396, 74), fill=q((184, 152, 120)))
            d.arc((318, 34, 418, 58), -20, 200, fill=q((232, 216, 184)), width=3)
        if t.get("goddess"):
            # A faint vision of Min-Hapi above the horizon.
            g = goddess.draw(0.85, held=True)
            a = np.array(g)
            yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
            a[..., 3] = np.where((a[..., 3] > 0) & ((xx + yy) % 2 == 0), 255, 0)
            sky.alpha_composite(Image.fromarray(a, "RGBA"), (96, 8))
        for _ in range(9 if "clouds" in t else 0):
            x, y = r.randrange(W), r.randrange(18, 80)
            for off in (-W, 0, W):
                for k in range(5):
                    d.ellipse((x + off + k * 9 - 4, y - (4 if k in (1, 2) else 0), x + off + k * 9 + 14, y + 6), fill=q(t["clouds"]))
                d.line([(x + off - 2, y + 6), (x + off + 46, y + 6)], fill=q(tuple(v * 0.8 for v in t["clouds"])))
        if t.get("cubes"):
            cubes(d, r, q((32, 24, 56)), q((80, 56, 120)), q((184, 96, 248)), t["cubes"])
        if t.get("grid"):
            for x in range(0, W, 64):
                d.line([(x, 0), (x + 40, SKY_H)], fill=q((88, 80, 32)))
                d.line([(x + 40, 0), (x, SKY_H)], fill=q((88, 80, 32)))
        if t.get("ships"):
            for x, y in ((70, 40), (250, 24), (452, 52)):
                d.ellipse((x, y, x + 34, y + 9), fill=q((136, 144, 176)))
                d.ellipse((x + 10, y - 4, x + 24, y + 4), fill=q((168, 216, 255)))
                for k in range(4):
                    d.point((x + 6 + k * 7, y + 6), fill=q((255, 216, 72)))
        if "roof" in t:
            stalactites(d, r, q(t["roof"]), q((112, 88, 152)), 46)
        sky.save(out / f"{name}_sky.png", optimize=True)

        for layer, kind, h, seed in (("far", t["far"], FAR_H, 1), ("near", t["near"], NEAR_H, 2)):
            img = Image.new("RGBA", (W, h))
            d = ImageDraw.Draw(img)
            rr = random.Random(name + layer)
            if layer == "far":
                col, lit = (q(c) for c in t["fc"])
            else:
                col = q(t["nc"])
                lit = q(tuple(v * 1.35 + 16 for v in t["nc"]))
            base = h - 6
            if kind == "pyramids":
                pyramids(d, rr, base, col, lit)
                d.rectangle((0, base, W, h), fill=col)
            elif kind == "peaks":
                ridge(d, rr, base, h - 16, col, lit, 32 if layer == "far" else 16)
            elif kind == "mesas":
                ridge(d, rr, base, h * 0.5, col, lit, smooth=True)
                for x in (40, 200, 390):
                    d.polygon([(x, base - 8), (x + 12, base - 46), (x + 52, base - 46), (x + 66, base - 8)], fill=col)
                    d.polygon([(x, base - 8), (x + 12, base - 46), (x + 20, base - 46), (x + 16, base - 8)], fill=lit)
            elif kind == "crystals":
                ridge(d, rr, base, 18, col, col, smooth=True)
                for x in range(10, W - 20, 38):
                    hh, ww = rr.randint(18, h - 8), rr.randint(5, 11)
                    d.polygon([(x - ww, base), (x, base - hh), (x + ww, base)], fill=col)
                    d.polygon([(x - ww, base), (x, base - hh), (x, base)], fill=lit)
            elif kind == "sea":
                d.rectangle((0, h - 30, W, h), fill=col)
                for _ in range(130):
                    x, y = rr.randrange(W), rr.randrange(h - 29, h)
                    d.line([(x, y), (x + rr.randint(2, 7), y)], fill=lit)
                for x in (60, 300):
                    d.polygon([(x, h - 30), (x + 40, h - 52), (x + 70, h - 40), (x + 100, h - 30)], fill=q((72, 128, 112)))
            elif kind in ("palms", "pines"):
                ridge(d, rr, h - 4, 10, col, col, smooth=True)
                trees(d, rr, h - 8, col, kind == "pines")
            else:
                skyline(d, rr, base, kind, col, lit, q((255, 216, 72)) if kind != "cube" else q((200, 72, 248)))
                d.rectangle((0, base, W, h), fill=col)
            if layer == "far":
                d.rectangle((0, h - 6, W, h), fill=col)
            img.save(out / f"{name}_{layer}.png", optimize=True)
