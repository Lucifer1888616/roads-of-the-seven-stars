"""Rider + motorcycle sprite sheets, and traffic vehicles."""
import json
import numpy as np
from PIL import Image
from .raster import Mesh, render, ramp, rot_x, rot_y, rot_z, PAINT, SUIT, TRIM

FW, FH = 88, 80
ANCHOR = (44, 74)
SCALE = 41.0

BODIES = ["sport", "cruiser", "heavy", "celestial", "divine"]
HEADS = ["human", "nordic", "reptile", "mantid", "cyborg"]
FRAMES = ["lean-3", "lean-2", "lean-1", "lean0", "lean1", "lean2", "lean3",
          "atk_l0", "atk_l1", "atk_r0", "atk_r1", "kick_l", "kick_r", "block",
          "fly0", "fly1", "fly2", "down", "run0", "run1", "run2", "run3", "bike_down", "victory"]

BLACK = ramp((48, 40, 56))
CHROME = ramp((168, 168, 184), 1.2)
DARK = ramp((88, 80, 96))
RED = ramp((232, 24, 24))
SKIN = ramp((216, 152, 112))
GOLD = ramp((232, 184, 48))
HAIR = ramp((232, 216, 160))
SCALES = ramp((96, 136, 56))
CHITIN = ramp((184, 128, 32))
METAL = ramp((136, 136, 160))
VIOLET = ramp((184, 80, 248))
LIGHT = ramp((255, 224, 120))


def bike(body):
    m = Mesh()
    wide = {"sport": 1.0, "cruiser": 1.08, "heavy": 1.3, "celestial": 1.05, "divine": 1.15}[body]
    m.wheel((0, 0.30, -0.55), 0.30, 0.20 * wide, BLACK, CHROME)
    m.wheel((0, 0.30, 0.72), 0.30, 0.13 * wide, BLACK, CHROME)
    m.box((0, 0.42, 0.05), (0.30 * wide, 0.30, 0.66), DARK)                       # engine
    m.ellipsoid((0, 0.72, 0.18), (0.20 * wide, 0.14, 0.34), PAINT)                # tank
    m.box((0, 0.66, -0.40), (0.30 * wide, 0.13, 0.52), PAINT, taper=0.7)          # tail
    m.box((0, 0.655, -0.67), (0.20 * wide, 0.07, 0.03), RED, glow=True)           # tail light
    m.box((0, 0.52, -0.72), (0.22, 0.13, 0.02), CHROME)                           # plate
    for s in (-1, 1):
        m.limb((s * 0.16 * wide, 0.34, -0.20), (s * 0.19 * wide, 0.40, -0.80), 0.055, 0.075, CHROME)
        m.limb((s * 0.07, 0.34, 0.72), (s * 0.07, 0.90, 0.48), 0.035, 0.035, CHROME)  # forks
        m.limb((s * 0.06, 0.92, 0.48), (s * 0.36, 0.95, 0.42), 0.028, 0.028, BLACK)   # bars
        m.ellipsoid((s * 0.33, 1.02, 0.48), (0.055, 0.035, 0.03), CHROME)             # mirrors
        m.box((s * 0.19 * wide, 0.55, -0.05), (0.05, 0.20, 0.55), PAINT)             # side panels
        m.box((s * 0.222 * wide, 0.56, -0.05), (0.01, 0.04, 0.50), TRIM)
    if body == "cruiser":
        for s in (-1, 1):
            m.box((s * 0.25, 0.46, -0.50), (0.14, 0.24, 0.36), PAINT, taper=0.8)
            m.box((s * 0.25, 0.59, -0.50), (0.15, 0.03, 0.38), TRIM)
    elif body == "heavy":
        m.box((0, 0.80, -0.56), (0.46, 0.18, 0.26), PAINT, taper=0.8)
        m.box((0, 0.90, -0.56), (0.48, 0.03, 0.28), TRIM)
        for s in (-1, 1):
            m.limb((s * 0.27, 0.30, -0.45), (s * 0.29, 0.34, -0.85), 0.085, 0.10, DARK)
    elif body == "celestial":
        for s in (-1, 1):
            m.quad((s * 0.14, 0.72, -0.30), (s * 0.52, 0.86, -0.76), (s * 0.48, 0.74, -0.72), (s * 0.14, 0.58, -0.50), PAINT)
            m.limb((s * 0.50, 0.82, -0.72), (s * 0.50, 0.82, -0.82), 0.035, 0.015, TRIM, glow=True)
        m.ellipsoid((0, 0.55, -0.80), (0.10, 0.07, 0.05), ramp((64, 200, 255)), glow=True)
    elif body == "divine":
        for s in (-1, 1):
            for k, h in enumerate((0.0, 0.13, 0.26)):
                m.limb((s * 0.17, 0.55 + h * 0.5, -0.45), (s * (0.44 + 0.05 * k), 0.62 + h * 1.3, -0.80), 0.04, 0.012, TRIM)
        m.limb((0, 0.70, -0.62), (0, 1.00, -0.80), 0.045, 0.012, TRIM)          # the seventh ray
        m.ellipsoid((0, 0.55, -0.80), (0.11, 0.08, 0.05), ramp((48, 232, 160)), glow=True)
    else:
        m.box((0, 0.78, -0.62), (0.26, 0.06, 0.20), PAINT, rot=rot_x(0.35))
    m.box((0, 0.80, 0.55), (0.34 * wide, 0.22, 0.14), PAINT, rot=rot_x(-0.5))     # fairing
    m.box((0, 0.94, 0.54), (0.26, 0.12, 0.03), ramp((96, 168, 216)), rot=rot_x(-0.5))
    return m


def head(kind, c):
    m = Mesh()
    c = np.array(c)
    if kind == "human":
        m.ellipsoid(c, (0.145, 0.155, 0.155), PAINT)
        m.box(c + (0, 0.0, -0.145), (0.05, 0.24, 0.03), TRIM)
        m.ellipsoid(c + (0, -0.02, 0.09), (0.13, 0.07, 0.09), BLACK)
    elif kind == "nordic":
        m.ellipsoid(c, (0.14, 0.15, 0.15), CHROME)
        m.box(c + (0, 0.13, -0.02), (0.04, 0.08, 0.24), TRIM)
        m.limb(c + (0, -0.07, -0.11), c + (0, -0.27, -0.17), 0.10, 0.04, HAIR)
    elif kind == "reptile":
        m.ellipsoid(c, (0.155, 0.135, 0.18), SCALES)
        for k in range(4):
            y = 0.13 - 0.075 * k
            m.limb(c + (0, y, -0.11), c + (0, y + 0.05, -0.27), 0.035, 0.006, RED)
        for s in (-1, 1):
            m.limb(c + (s * 0.12, 0.03, 0), c + (s * 0.23, 0.09, -0.08), 0.035, 0.006, SCALES)
    elif kind == "mantid":
        m.ellipsoid(c + (0, 0.02, 0), (0.175, 0.12, 0.13), CHITIN)
        for s in (-1, 1):
            m.ellipsoid(c + (s * 0.165, 0.06, 0.02), (0.075, 0.085, 0.07), ramp((72, 200, 96)))
            m.limb(c + (s * 0.05, 0.12, 0), c + (s * 0.24, 0.36, -0.08), 0.016, 0.008, CHITIN)
    else:
        m.box(c, (0.27, 0.27, 0.27), METAL, taper=0.82)
        m.box(c + (0, 0.02, -0.140), (0.21, 0.045, 0.012), VIOLET, glow=True)
        m.limb(c + (0.10, 0.12, 0), c + (0.17, 0.33, -0.04), 0.012, 0.012, CHROME)
        m.ellipsoid(c + (0.17, 0.34, -0.04), (0.025, 0.025, 0.025), VIOLET, glow=True)
    return m


def skin_for(kind):
    return {"reptile": SCALES, "mantid": CHITIN, "cyborg": METAL}.get(kind, SKIN)


def rider(kind, pose):
    """pose: 'ride', 'atk_l0', ..., 'block', 'fly', 'run<n>', 'victory'."""
    m = Mesh()
    hand_skin = skin_for(kind)
    if pose.startswith("run") or pose == "victory":
        n = int(pose[3]) if pose.startswith("run") else 0
        swing = [0.28, 0.0, -0.28, 0.0][n]
        lift = [0.0, 0.10, 0.0, 0.10][n]
        if pose == "victory":
            swing, lift = 0.0, 0.0
        hip = np.array((0, 0.74, 0.0))
        chest = np.array((0, 1.20, 0.03))
        for s in (-1, 1):
            fz = swing * s
            foot = np.array((s * 0.15, 0.06 + (lift if s > 0 else 0.10 - lift), fz))
            knee = (hip + foot) / 2 + (s * 0.02, 0.02, 0.10)
            m.limb(hip + (s * 0.09, 0, 0), knee, 0.10, 0.075, SUIT)
            m.limb(knee, foot, 0.075, 0.06, SUIT)
            m.box(foot + (0, -0.01, 0.04), (0.13, 0.10, 0.22), BLACK)
            sh = chest + (s * 0.21, 0.04, 0)
            if pose == "victory":
                el, hand = sh + (s * 0.18, 0.12, 0), sh + (s * 0.22, 0.45, 0)
            else:
                el, hand = sh + (s * 0.10, -0.24, -fz * 0.5), sh + (s * 0.11, -0.42, -fz)
            m.limb(sh, el, 0.08, 0.062, SUIT)
            m.limb(el, hand, 0.062, 0.05, SUIT)
            m.ellipsoid(hand, (0.055, 0.055, 0.055), hand_skin)
        m.limb(hip, chest, 0.16, 0.20, SUIT)
        m.box(hip + (0, 0.04, 0), (0.34, 0.08, 0.25), TRIM)
        m.box(chest + (0, -0.03, -0.195), (0.05, 0.28, 0.02), TRIM)
        m.add(head(kind, chest + (0, 0.34, 0.02)))
        return m, {}
    hip = np.array((0, 0.80, -0.30))
    lean_fwd = 0.04 if pose == "block" else 0.0
    chest = np.array((0, 1.17 - lean_fwd, -0.02 + lean_fwd))
    m.ellipsoid(hip, (0.19, 0.12, 0.15), SUIT)
    m.limb(hip, chest, 0.15, 0.20, SUIT)
    m.box(hip + (0, 0.07, -0.03), (0.35, 0.06, 0.22), TRIM)
    m.box((0, 1.04, -0.29), (0.055, 0.28, 0.03), TRIM, rot=rot_x(0.6))
    m.add(head(kind, chest + (0, 0.28, 0.10)))
    hands = {}
    for s in (-1, 1):
        side = "l" if s < 0 else "r"
        kicking = pose == "kick_" + side
        knee = np.array((s * 0.29, 0.70, 0.08))
        foot = np.array((s * 0.27, 0.34, -0.08))
        if kicking:
            knee, foot = np.array((s * 0.46, 0.78, -0.10)), np.array((s * 0.90, 0.66, -0.06))
        m.limb(hip + (s * 0.12, 0, 0), knee, 0.105, 0.08, SUIT)
        m.limb(knee, foot, 0.08, 0.062, SUIT)
        m.box(foot + (s * 0.02, -0.02, 0.02), (0.13, 0.11, 0.20), BLACK)
        sh = chest + (s * 0.22, 0.03, 0)
        el = np.array((s * 0.36, 0.95, 0.14))
        hand = np.array((s * 0.33, 0.96, 0.42))
        if pose == "atk_%s0" % side:
            el, hand = sh + (s * 0.20, 0.16, -0.08), sh + (s * 0.20, 0.44, -0.10)
        elif pose == "atk_%s1" % side:
            el, hand = sh + (s * 0.30, -0.02, 0.02), sh + (s * 0.62, -0.08, 0.04)
        elif pose == "block":
            el, hand = sh + (s * 0.14, -0.10, -0.05), np.array((s * 0.12, 1.30, -0.04))
        m.ellipsoid(sh, (0.095, 0.09, 0.09), PAINT)
        m.limb(sh, el, 0.075, 0.06, SUIT)
        m.limb(el, hand, 0.06, 0.048, SUIT)
        m.ellipsoid(hand, (0.055, 0.055, 0.055), hand_skin)
        hands[side] = hand
    return m, hands


def project(p, pitch=0.22):
    v = rot_x(-pitch) @ np.asarray(p)
    return [int(round(ANCHOR[0] + v[0] * SCALE - FW / 2)), int(round(ANCHOR[1] - v[1] * SCALE - ANCHOR[1]))]


def compose(body, kind, frame):
    """Returns (mesh, hand offset from the ground anchor or None)."""
    m = Mesh()
    hand = None
    if frame.startswith("run") or frame == "victory":
        return rider(kind, frame)[0], None
    if frame.startswith("fly") or frame == "down":
        r, _ = rider(kind, "run1")
        centred = Mesh().add(r, offset=(0, -0.9, 0))
        angle = {"fly0": 0.9, "fly1": 2.3, "fly2": 4.0, "down": 1.57}[frame]
        height = 0.22 if frame == "down" else 0.85
        m.add(centred, rot_z(angle), (0, height, 0))
        return m, None
    if frame == "bike_down":
        down = Mesh().add(bike(body), rot_y(0.5) @ rot_z(1.42), (0.45, 0.25, 0))
        return down, None
    lean = int(frame[4:]) if frame.startswith("lean") else 0
    pose = "ride" if frame.startswith("lean") else frame
    r, hands = rider(kind, pose)
    whole = bike(body).add(r, rot_z(-lean * 0.02))
    # Roll about the tyre contact patch, with a little yaw so the flank shows.
    m.add(whole, rot_y(lean * 0.06) @ rot_z(-lean * 0.155))
    if pose[:3] == "atk":
        side = pose[4]
        h = rot_y(0) @ hands[side]
        hand = project(h)
    return m, hand


def build_riders(out):
    hands = {}
    for body in BODIES:
        for kind in HEADS:
            sheet = Image.new("RGBA", (FW * len(FRAMES), FH))
            for i, f in enumerate(FRAMES):
                mesh, hand = compose(body, kind, f)
                sheet.paste(render(mesh, FW, FH, SCALE, ANCHOR), (i * FW, 0))
                if hand:
                    hands[f] = hand
            sheet.save(out / f"{body}_{kind}.png", optimize=True)
    (out / "sheet.json").write_text(json.dumps({"w": FW, "h": FH, "anchor": ANCHOR, "frames": FRAMES, "hands": hands}))


# ---------------------------------------------------------------- traffic
def vehicle(kind, front):
    m = Mesh()
    lamp = LIGHT if front else RED
    def lamps(y, x, z):
        for s in (-1, 1):
            m.box((s * x, y, z), (0.22, 0.12, 0.03), lamp, glow=True)
    def wheels(x, r, zs):
        for s in (-1, 1):
            for z in zs:
                m.wheel((s * x, r, z), r, 0.28, BLACK, CHROME)
    if kind == "sedan":
        body = ramp((40, 168, 152))
        wheels(0.72, 0.30, (-0.9, 0.9))
        m.box((0, 0.62, 0), (1.68, 0.50, 2.7), body, taper=0.92)
        m.box((0, 1.08, 0.05), (1.45, 0.45, 1.3), body, taper=0.75)
        m.box((0, 1.09, -0.62), (1.22, 0.30, 0.03), ramp((88, 136, 200)), rot=rot_x(0.2))
        lamps(0.68, 0.58, -1.36)
        m.box((0, 0.44, -1.37), (1.7, 0.10, 0.06), CHROME)
    elif kind == "hauler":
        wheels(0.85, 0.38, (-1.2, 0.0, 1.2))
        m.box((0, 0.70, 0), (1.9, 0.30, 3.4), DARK)
        m.box((0, 1.55, -0.35), (2.05, 1.45, 2.6), ramp((216, 168, 112)))
        for y in (1.1, 1.55, 2.0):
            m.box((0, y, -1.66), (1.95, 0.05, 0.03), ramp((136, 88, 56)))
        m.box((0, 1.35, 1.35), (1.8, 1.1, 0.8), ramp((200, 64, 40)))
        lamps(0.70, 0.75, -1.72)
    elif kind == "sled":
        for s in (-1, 1):
            m.limb((s * 0.75, 0.12, -1.0), (s * 0.75, 0.12, 1.1), 0.09, 0.09, CHROME)
        m.box((0, 0.60, 0), (1.5, 0.55, 2.0), ramp((136, 88, 48)), taper=1.12)
        m.ellipsoid((0, 1.05, -0.1), (0.62, 0.45, 0.8), ramp((200, 208, 232)))
        lamps(0.55, 0.55, -1.02)
    elif kind == "crystal":
        wheels(0.85, 0.36, (-0.9, 0.9))
        m.box((0, 0.70, 0), (1.9, 0.40, 2.8), DARK)
        for x, z, h in ((-0.45, -0.6, 1.2), (0.3, -0.2, 1.6), (0.5, -0.9, 0.9), (-0.2, 0.5, 1.0)):
            m.limb((x, 0.8, z), (x * 1.3, 0.8 + h, z), 0.26, 0.02, ramp((72, 232, 200)), n=5, glow=False)
        lamps(0.66, 0.72, -1.42)
    elif kind == "warwagon":
        wheels(0.95, 0.42, (-1.0, 1.0))
        m.box((0, 0.95, 0), (2.1, 0.90, 2.9), ramp((136, 40, 32)), taper=0.85)
        m.box((0, 1.60, 0.1), (1.3, 0.55, 1.4), ramp((88, 56, 40)), taper=0.7)
        for s in (-1, 1):
            m.limb((s * 0.9, 1.4, -1.2), (s * 1.15, 2.2, -1.5), 0.10, 0.01, CHROME, n=5)
        lamps(0.95, 0.70, -1.47)
    elif kind == "hover":
        m.ellipsoid((0, 0.95, 0), (1.05, 0.45, 1.6), ramp((232, 232, 248)), n=14)
        m.ellipsoid((0, 1.28, 0.1), (0.6, 0.34, 0.8), ramp((96, 176, 248)))
        for s in (-1, 1):
            m.box((s * 1.05, 0.85, -0.2), (0.25, 0.18, 1.3), ramp((184, 192, 216)))
            m.ellipsoid((s * 0.6, 0.42, -0.6), (0.30, 0.06, 0.30), ramp((96, 216, 255)), glow=True)
        lamps(0.95, 0.55, -1.52)
    elif kind == "cubedrone":
        m.box((0, 1.05, 0), (1.35, 1.35, 1.35), ramp((72, 64, 88)), rot=rot_y(0.6) @ rot_z(0.12))
        m.ellipsoid((0, 1.05, -0.95), (0.22, 0.22, 0.10), VIOLET, glow=True)
        for s in (-1, 1):
            m.limb((s * 0.9, 0.9, 0), (s * 1.3, 0.35, 0), 0.08, 0.04, METAL)
            m.ellipsoid((s * 1.3, 0.3, 0), (0.18, 0.07, 0.18), VIOLET, glow=True)
    elif kind == "walker":
        shell = ramp((120, 128, 48))
        for s in (-1, 1):
            for z in (-0.8, 0.0, 0.8):
                m.limb((s * 0.6, 0.9, z), (s * 1.25, 1.15, z * 1.2), 0.09, 0.07, CHITIN)
                m.limb((s * 1.25, 1.15, z * 1.2), (s * 1.35, 0.03, z * 1.35), 0.07, 0.04, CHITIN)
        m.ellipsoid((0, 1.10, 0), (0.85, 0.55, 1.3), shell, n=12)
        m.ellipsoid((0, 1.55, -0.3), (0.3, 0.2, 0.3), ramp((255, 176, 40)), glow=True)
        lamps(1.0, 0.35, -1.30)
    return m


VEHICLES = ["sedan", "hauler", "sled", "crystal", "warwagon", "hover", "cubedrone", "walker"]


def build_traffic(out):
    for k in VEHICLES:
        for name, front in (("rear", False), ("front", True)):
            img = render(vehicle(k, front), 120, 96, 34.0, (60, 90), pitch=0.2)
            img.save(out / f"{k}_{name}.png", optimize=True)
