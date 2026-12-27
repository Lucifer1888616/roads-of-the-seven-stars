#!/usr/bin/env python3
"""Front, back and wraparound box art, built from the game's own drawing code.

    python3 tools/boxart.py            (the back needs marketing/shots/*.png)
"""
import math
import pathlib
import random
import sys
import numpy as np
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from tools import goddess, riders, ui                      # noqa: E402
from tools.raster import Mesh, render, ramp, rot_x, rot_y, rot_z, PAINT, SUIT, TRIM, BAYER  # noqa: E402
from tools.backgrounds import gradient                     # noqa: E402
from tools.pix import GOLD, EMERALD, IVORY, Canvas         # noqa: E402

OUT = ROOT / "marketing"
INK = (10, 6, 20, 255)

# ------------------------------------------------------------ finer geometry for large art
_ell, _limb = Mesh.ellipsoid, Mesh.limb


def fine_ellipsoid(self, centre, radii, col, n=9, m=7, glow=False, rot=None):
    _ell(self, centre, radii, col, max(n, 9) * 2, max(m, 7) * 2, glow, rot)


def fine_limb(self, a, b, r0, r1, col, n=7, glow=False):
    _limb(self, a, b, r0, r1, col, 16, glow)


Mesh.ellipsoid, Mesh.limb = fine_ellipsoid, fine_limb

_head = riders.head
FACE = {"skin": ramp((208, 144, 104)), "hair": ramp((64, 44, 44)), "beard": True, "band": ramp((32, 176, 112))}


def cover_head(kind, c):
    """An open face for the cover; other species keep their game heads."""
    if kind not in ("human", "nordic"):
        return _head(kind, c)
    m = Mesh()
    c = np.array(c)
    hair = FACE["hair"]
    m.ellipsoid(c, (0.125, 0.155, 0.13), FACE["skin"])
    m.ellipsoid(c + (0, 0.065, -0.035), (0.148, 0.125, 0.145), hair)
    for s in (-1, 1):
        m.limb(c + (s * 0.11, 0.06, -0.01), c + (s * 0.14, -0.12, -0.08), 0.052, 0.028, hair)
        m.ellipsoid(c + (s * 0.047, 0.012, 0.122), (0.030, 0.013, 0.012), ramp((240, 240, 240)))
        m.ellipsoid(c + (s * 0.047, 0.012, 0.135), (0.012, 0.012, 0.006), ramp((40, 56, 104)))
        m.limb(c + (s * 0.085, 0.048, 0.118), c + (s * 0.018, 0.040, 0.132), 0.011, 0.012, hair)
    m.limb(c + (0, 0.012, 0.13), c + (0, -0.038, 0.148), 0.014, 0.022, FACE["skin"])
    if FACE["beard"]:
        m.ellipsoid(c + (0, -0.095, 0.075), (0.082, 0.075, 0.062), hair)
    m.box(c + (0, -0.066, 0.138), (0.062, 0.015, 0.01), ramp((136, 64, 64)))
    if FACE["band"]:
        m.ellipsoid(c + (0, 0.078, 0.022), (0.143, 0.024, 0.135), FACE["band"])
    return m


riders.head = cover_head

PALETTES = {
    "moshe": (("#20b070", "#1f8a5c", "#e8b830"), dict(skin=(200, 136, 96), hair=(56, 40, 40), beard=True, band=(32, 176, 112))),
    "jacob": (("#c03828", "#586888", "#e8b830"), dict(skin=(216, 160, 120), hair=(168, 88, 40), beard=True, band=None)),
    "sean": (("#3060d8", "#e8e8f0", "#3060d8"), dict(skin=(232, 184, 144), hair=(232, 200, 112), beard=False, band=(48, 96, 216))),
    "vrakh": (("#a82018", "#482028", "#a06838"), None),
    "cube": (("#483868", "#787890", "#b850f8"), None),
    "tzira": (("#806018", "#586028", "#e8a028"), None),
}


def recolour(img, paint, suit, trim):
    a = np.array(img)
    for marks, hexcol in ((PAINT, paint), (SUIT, suit), (TRIM, trim)):
        base = tuple(int(hexcol[i:i + 2], 16) for i in (1, 3, 5))
        for mark, tone in zip(marks, ramp(base)):
            hit = (a[..., 0] == mark[0]) & (a[..., 1] == mark[1]) & (a[..., 2] == mark[2]) & (a[..., 3] > 0)
            a[hit, :3] = tone
    return Image.fromarray(a, "RGBA")


def hero(who, kind, body, pose, yaw, lean, scale):
    colours, face = PALETTES[who]
    if face:
        FACE.update(skin=ramp(face["skin"]), hair=ramp(face["hair"]), beard=face["beard"],
                    band=ramp(face["band"]) if face["band"] else None)
    bike = riders.bike(body)
    # Front-facing details the in-game rear view never needed.
    bike.ellipsoid((0, 0.80, 0.64), (0.10, 0.09, 0.05), ramp((255, 232, 144)), glow=True)
    bike.box((0, 0.63, 0.80), (0.17, 0.05, 0.34), PAINT, rot=rot_x(0.25))
    bike.box((0, 0.69, 0.66), (0.40, 0.05, 0.06), TRIM)
    r, hands = riders.rider(kind, pose)
    whole = bike.add(r)
    m = Mesh().add(whole, rot_y(math.pi + yaw) @ rot_z(lean))
    w, h = int(scale * 2.9), int(scale * 2.2)
    anchor = (w // 2, int(h * 0.93))
    img = render(m, w, h, scale, anchor, pitch=0.12)
    hand_px = {}
    for side, p in hands.items():
        v = rot_x(-0.12) @ (rot_y(math.pi + yaw) @ rot_z(lean) @ np.asarray(p))
        hand_px[side] = (anchor[0] + v[0] * scale, anchor[1] - v[1] * scale)
    return recolour(img, *colours), anchor, hand_px


def put(canvas, who, foot, **k):
    img, anchor, hands = hero(who, **k)
    at = (int(foot[0] - anchor[0]), int(foot[1] - anchor[1]))
    shadow = Image.new("RGBA", canvas.size)
    ImageDraw.Draw(shadow).ellipse((foot[0] - k["scale"] * 0.55, foot[1] - k["scale"] * 0.09,
                                    foot[0] + k["scale"] * 0.55, foot[1] + k["scale"] * 0.09), fill=(8, 0, 16, 150))
    canvas.alpha_composite(shadow)
    canvas.alpha_composite(img, at) if at[0] >= 0 and at[1] >= 0 else canvas.paste(img, at, img)
    return {s: (p[0] + at[0], p[1] + at[1]) for s, p in hands.items()}


# ------------------------------------------------------------ lettering
def text(canvas, x, y, s, col=(240, 232, 208), scale=1, align="left", shadow=True):
    s = s.upper()
    width = (len(s) * 6 - 1) * scale
    x -= width // 2 if align == "centre" else width if align == "right" else 0
    mask = Image.new("L", (width + scale, 7 * scale))
    d = ImageDraw.Draw(mask)
    for i, ch in enumerate(s):
        if ch not in ui.FONT:
            continue
        for gy, row in enumerate(ui.glyph(ch)):
            for gx, on in enumerate(row):
                if on:
                    px, py = (i * 6 + gx) * scale, gy * scale
                    d.rectangle((px, py, px + scale - 1, py + scale - 1), fill=255)
    if shadow:
        canvas.paste(INK, (x + scale, y + scale), mask)
    canvas.paste(tuple(col) + (255,), (x, y), mask)


def wrap(s, columns):
    lines, line = [], ""
    for word in s.split():
        if line and len(line) + 1 + len(word) > columns:
            lines.append(line)
            line = word
        else:
            line = f"{line} {word}".strip()
    return lines + [line]


def title(canvas, cx, y, scale):
    """The logo lettering at cover size, with a deep extruded shadow."""
    big = ui.big_text("MIN-HAPI", scale, GOLD)
    sub = ui.big_text("ROADS OF THE SEVEN STARS", max(1, scale // 3), EMERALD)
    for img, top in ((big, y), (sub, y + big.height + 5)):
        x = cx - img.width // 2
        solid = Image.new("RGBA", img.size, (56, 8, 32, 255))
        for k in range(max(2, scale // 2), 0, -1):
            canvas.paste(solid if k < scale // 2 else Image.new("RGBA", img.size, INK), (x + k, top + k), img)
        canvas.alpha_composite(img, (x, top))
    return y + big.height + 5 + sub.height


def cabinet(w, h):
    """The black packaging with a fine emerald grid and stars (an original pattern)."""
    img = Image.new("RGBA", (w, h), (8, 6, 16, 255))
    d = ImageDraw.Draw(img)
    for x in range(-h, w + h, 14):
        d.line((x, 0, x + h, h), fill=(20, 56, 48, 255))
        d.line((x, 0, x - h, h), fill=(20, 56, 48, 255))
    r = random.Random(3)
    for _ in range(w * h // 900):
        d.point((r.randrange(w), r.randrange(h)), fill=(232, 208, 136, 255))
    return img


def frame(d, box):
    x0, y0, x1, y1 = box
    for i, col in enumerate(((10, 6, 20), (255, 216, 96), (184, 136, 40), (10, 6, 20), (32, 160, 112))):
        d.rectangle((x0 - 5 + i, y0 - 5 + i, x1 + 5 - i, y1 + 5 - i), outline=col + (255,))


def burst(d, cx, cy, r, col, n=12, seed=1):
    rr = random.Random(seed)
    pts = []
    for i in range(n * 2):
        a = i * math.pi / n
        k = r if i % 2 == 0 else r * rr.uniform(0.3, 0.55)
        pts.append((cx + math.cos(a) * k, cy + math.sin(a) * k))
    d.polygon(pts, fill=col)


# ------------------------------------------------------------ the painting
def painting(w, h):
    img = gradient(w, h, [(0, (24, 8, 64)), (0.28, (120, 24, 104)), (0.46, (232, 72, 56)), (0.6, (255, 176, 64)), (1, (255, 224, 128))])
    d = ImageDraw.Draw(img)
    r = random.Random(11)
    horizon = int(h * 0.66)
    for _ in range(220):
        d.point((r.randrange(w), r.randrange(int(h * 0.3))), fill=(255, 255, 255, 255))
    cx = w // 2
    # Rays behind the Lady.
    rays = Image.new("RGBA", (w, h))
    rd = ImageDraw.Draw(rays)
    for i in range(22):
        a = i * math.tau / 22
        rd.polygon([(cx, 235), (cx + math.cos(a - 0.07) * 600, 235 + math.sin(a - 0.07) * 600),
                    (cx + math.cos(a + 0.07) * 600, 235 + math.sin(a + 0.07) * 600)], fill=(255, 236, 160, 70))
    img.alpha_composite(rays)
    # Saturn and the Black Cube.
    d.ellipse((w - 78, 118, w - 22, 174), fill=(184, 144, 112, 255))
    d.arc((w - 100, 132, w, 160), -15, 195, fill=(240, 224, 184, 255), width=3)

    def cube(x, y, s):
        d.polygon([(x, y - s), (x + s, y - s / 2), (x, y), (x - s, y - s / 2)], fill=(112, 88, 152, 255))
        d.polygon([(x - s, y - s / 2), (x, y), (x, y + s), (x - s, y + s / 2)], fill=(52, 40, 80, 255))
        d.polygon([(x, y), (x + s, y - s / 2), (x + s, y + s / 2), (x, y + s)], fill=(30, 22, 52, 255))
        d.line([(x - s, y - s / 2), (x, y - s), (x + s, y - s / 2), (x, y), (x - s, y - s / 2)], fill=(208, 120, 255, 255))
        d.line([(x, y), (x, y + s)], fill=(208, 120, 255, 255))
    cube(48, 148, 30)
    cube(22, 204, 11)
    cube(w - 36, 222, 14)
    # Pyramids and river palms on the horizon.
    for x, s in ((34, 62), (92, 36), (w - 40, 70), (w - 108, 34)):
        d.polygon([(x - s, horizon), (x, horizon - s * 0.85), (x, horizon)], fill=(216, 144, 88, 255))
        d.polygon([(x, horizon - s * 0.85), (x + s, horizon), (x, horizon)], fill=(128, 64, 72, 255))
    d.rectangle((0, horizon, w, h), fill=(104, 40, 64, 255))
    # The Lady.
    g = goddess.draw(2.45)                  # kept clear of the riders: all seven arms show
    img.alpha_composite(g, (cx - g.width // 2, 92))
    # The road, rushing out of the picture.
    d = ImageDraw.Draw(img)
    base = horizon + 26
    d.rectangle((0, horizon + 12, w, h), fill=(88, 32, 56, 255))
    y = base
    step, k = 2.0, 0
    while y < h:
        def half(yy):
            return 16 + (yy - base) * 2.1
        y2 = min(h, y + step)
        d.polygon([(cx - half(y) * 1.16, y), (cx + half(y) * 1.16, y), (cx + half(y2) * 1.16, y2), (cx - half(y2) * 1.16, y2)],
                  fill=(32, 168, 120, 255) if k % 2 else (240, 232, 208, 255))
        d.polygon([(cx - half(y), y), (cx + half(y), y), (cx + half(y2), y2), (cx - half(y2), y2)],
                  fill=(72, 56, 88, 255) if k % 2 else (82, 64, 98, 255))
        if k % 2:
            for off in (-0.34, 0.34):
                d.polygon([(cx + half(y) * off - 1, y), (cx + half(y) * off + 1, y),
                           (cx + half(y2) * off + 2, y2), (cx + half(y2) * off - 2, y2)], fill=(255, 255, 255, 255))
        y = y2
        step *= 1.2
        k += 1
    for _ in range(70):                                      # speed streaks
        side = r.choice((-1, 1))
        x, yy = cx + side * r.uniform(40, w / 2), r.uniform(horizon, h - 4)
        d.line((x, yy, x + side * (yy - horizon) * 0.35, yy + (yy - horizon) * 0.17), fill=(255, 224, 160, 255))
    # Rivals behind, then the brotherhood.
    put(img, "vrakh", (40, h - 100), kind="reptile", body="heavy", pose="atk_l1", yaw=0.45, lean=-0.10, scale=54)
    put(img, "cube", (w - 38, h - 102), kind="cyborg", body="celestial", pose="ride", yaw=-0.45, lean=0.12, scale=52)
    jacob = put(img, "jacob", (78, h - 26), kind="human", body="heavy", pose="atk_r1", yaw=0.34, lean=-0.07, scale=80)
    sean = put(img, "sean", (w - 78, h - 24), kind="human", body="celestial", pose="atk_l1", yaw=-0.34, lean=0.09, scale=80)
    put(img, "moshe", (cx, h - 4), kind="human", body="divine", pose="ride", yaw=0.20, lean=-0.05, scale=101)
    d = ImageDraw.Draw(img)
    hx, hy = jacob["r"]                                     # Jacob's chain
    for i in range(15):
        t = i / 14
        px, py = hx - math.sin(t * 2.6) * 12 + t * t * 26, hy - t * 54
        d.ellipse((px - 2, py - 2, px + 2, py + 2), outline=(232, 232, 248, 255))
    hx, hy = sean["l"]                                      # Sean's energy baton
    tip = (min(w - 8, hx + 26), hy - 26)
    d.line(((hx - 6, hy + 6), tip), fill=INK, width=7)
    d.line(((hx - 6, hy + 6), tip), fill=(64, 216, 248, 255), width=4)
    burst(d, tip[0], tip[1], 17, (255, 255, 255, 255), seed=4)
    burst(d, tip[0], tip[1], 10, (96, 232, 255, 255), seed=5)
    return img


def badge(canvas, x, y, lines, fill, w=64):
    d = ImageDraw.Draw(canvas)
    d.rectangle((x, y, x + w, y + len(lines) * 10 + 5), fill=fill, outline=(255, 216, 96, 255))
    for i, s in enumerate(lines):
        text(canvas, x + w // 2 + 1, y + 4 + i * 10, s, align="centre")


def front():
    W, H = 375, 525
    img = cabinet(W, H)
    pw, ph = 347, 443
    art = painting(pw, ph)
    img.alpha_composite(art, (14, 40))
    frame(ImageDraw.Draw(img), (14, 40, 14 + pw - 1, 40 + ph - 1))
    text(img, W // 2, 9, "16-BIT COMBAT RACING", (255, 216, 96), 2, "centre")
    text(img, W // 2, 26, "A PLEIADIAN WARS GAME", (120, 232, 176), 1, "centre")
    title(img, W // 2, 47, 7)
    badge(img, 14, H - 34, ["1-2", "PLAYERS"], (144, 24, 40, 255), 58)
    badge(img, W - 73, H - 34, ["12", "ROADS"], (24, 96, 72, 255), 58)
    text(img, W // 2, H - 33, "RIDE FOR THE GODDESS.", (255, 232, 160), 1, "centre")
    text(img, W // 2, H - 21, "BREAK THE BLACK CUBE.", (255, 232, 160), 1, "centre")
    return img


# ------------------------------------------------------------ back and spine
def back():
    W, H = 750, 1050
    img = cabinet(W, H)
    d = ImageDraw.Draw(img)

    def panel(box, fill=(14, 20, 34, 238)):
        d.rectangle(box, fill=fill)
        frame(d, box)

    band = gradient(722, 150, [(0, (24, 8, 64)), (0.6, (152, 32, 96)), (1, (255, 144, 64))])
    img.alpha_composite(band, (14, 14))
    g = goddess.draw(1.12)
    img.alpha_composite(g, (26, 20))
    img.alpha_composite(g, (750 - 26 - g.width, 20))
    frame(d, (14, 14, 735, 163))
    text(img, W // 2, 30, "THE ROADS ARE", (255, 232, 160), 5, "centre")
    text(img, W // 2, 72, "CLOSING.", (255, 232, 160), 5, "centre")
    text(img, W // 2, 122, "RIDE, FIGHT AND FREE THEM.", (150, 255, 200), 2, "centre")

    blurb = ("Under Hyperborea, Agartha and the lands of Kemet, the old highways between worlds have woken. "
             "The Black Cube means to seal them. As Moshe Reed, prophet of the seven-armed Goddess Min-Hapi, "
             "lead the brotherhood against Martian raiders and the machines of Saturn.")
    for i, line in enumerate(wrap(blurb, 58)):
        text(img, W // 2, 178 + i * 18, line, scale=2, align="centre")

    shots = [("combat", "STRIKE, KICK AND DISARM"), ("saturn", "TWELVE ROADS ACROSS THE WORLDS"),
             ("crash", "CRASH, RUN BACK, RIDE ON"), ("versus", "TWO RIDERS, ONE SCREEN")]
    for i, (name, caption) in enumerate(shots):
        x, y = 42 + (i % 2) * 346, 280 + (i // 2) * 262
        shot = Image.open(OUT / "shots" / f"{name}.png").convert("RGBA")
        if shot.size != (320, 224):
            shot = shot.resize((320, 224), Image.NEAREST)
        img.alpha_composite(shot, (x, y))
        frame(d, (x, y, x + 319, y + 223))
        text(img, x + 160, y + 234, caption, (255, 216, 96), 1, "centre")

    panel((24, 806, 468, 950))
    bullets = ["3 RIDERS WITH SPECIAL POWERS", "20 MOTORCYCLES IN 5 CLASSES", "6 RIVAL FACTIONS",
               "STORY AND CHAMPIONSHIP", "TIME TRIAL AND SURVIVAL", "A PEACEFUL PILGRIMAGE MODE",
               "ORIGINAL FM-STYLE SOUNDTRACK"]
    for i, b in enumerate(bullets):
        y = 815 + i * 18
        d.polygon([(36, y + 6), (42, y), (48, y + 6), (42, y + 12)], fill=(48, 224, 160, 255))
        text(img, 56, y, b, scale=2)
    panel((484, 806, 724, 950))
    text(img, 604, 815, "THE BROTHERHOOD", (255, 216, 96), 1, "centre")
    for i, (key, name) in enumerate((("moshe", "MOSHE"), ("jacob", "JACOB"), ("sean", "SEAN"))):
        p = Image.open(ROOT / "assets/portraits" / f"{key}.png").convert("RGBA")
        img.alpha_composite(p, (496 + i * 76, 828))
        text(img, 528 + i * 76, 903, name, align="centre")
    for i, f in enumerate(("brotherhood", "pleiadian", "blackscale", "cubelegion", "mantid", "orion")):
        img.alpha_composite(Image.open(ROOT / "assets/ui" / f"emblem_{f}.png").convert("RGBA"), (498 + i * 37, 914))

    d.rectangle((14, 962, 735, 1036), fill=(8, 6, 16, 255), outline=(184, 136, 40, 255))
    legal = ["FOR LINUX AND WINDOWS.  1-2 PLAYERS.  KEYBOARD OR CONTROLLER.",
             "SETTING ADAPTED FROM THE PLEIADIAN WARS: THE BLACK CUBE OF MARS, VOLUMES 1-3,",
             "(C) 2026 THE LOGOS / MOSHE REED.  STORY TEXT: CC BY-SA 4.0",
             "CREATIVECOMMONS.ORG/LICENSES/BY-SA/4.0      MADE WITH GODOT ENGINE"]
    for i, line in enumerate(legal):
        text(img, W // 2, 970 + i * 17, line, (240, 232, 208) if i == 0 else (168, 160, 184), 1, "centre")
    return img


def spine(height):
    w = 52
    strip = cabinet(height, w)
    text(strip, 26, 19, "MIN-HAPI", (255, 216, 96), 2)
    text(strip, 150, 19, "ROADS OF THE SEVEN STARS", (120, 232, 176), 2)
    out = strip.rotate(-90, expand=True)
    em = Image.open(ROOT / "assets/ui/emblem_brotherhood.png").convert("RGBA")
    out.alpha_composite(em, (10, height - 44))
    ImageDraw.Draw(out).rectangle((0, 0, w - 1, height - 1), outline=(184, 136, 40, 255))
    return out


def main():
    OUT.mkdir(exist_ok=True)
    f = front()
    f.resize((1500, 2100), Image.NEAREST).convert("RGB").save(OUT / "box_front.png", dpi=(300, 300), optimize=True)
    if not (OUT / "shots/combat.png").exists():
        print("front only: no screenshots yet")
        return
    b = back()
    b.resize((1500, 2100), Image.NEAREST).convert("RGB").save(OUT / "box_back.png", dpi=(300, 300), optimize=True)
    wrapimg = Image.new("RGB", (1500 * 2 + 208, 2100))
    wrapimg.paste(b.resize((1500, 2100), Image.NEAREST), (0, 0))
    wrapimg.paste(spine(525).resize((208, 2100), Image.NEAREST), (1500, 0))
    wrapimg.paste(f.resize((1500, 2100), Image.NEAREST), (1708, 0))
    wrapimg.save(OUT / "box_full_wrap.png", dpi=(300, 300), optimize=True)
    print("box art built")


if __name__ == "__main__":
    main()
