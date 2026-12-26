"""Tiny software rasteriser used to pre-render 16-bit sprites from simple 3D shapes.

Coordinates: x right, y up, z forward (away from the camera). Orthographic camera
behind the subject, pitched down slightly. Lighting is quantised into the steps of
a colour ramp with ordered dithering, then a dark outline is added.
"""
import numpy as np
from PIL import Image

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47


def ramp(rgb, spread=1.0):
    """Four tones (dark to light) snapped to the 9-bit console palette."""
    out = []
    for k in (0.42, 0.66, 0.9, 1.18):
        k = 1.0 + (k - 1.0) * spread
        out.append(tuple(snap(min(255, c * k + (18 if k > 1.05 else 0))) for c in rgb))
    return out


def snap(v):
    return int(round(v / 255.0 * 7) * 255 / 7)


# Marker ramps: swapped for real colours at runtime (see src/core/art.gd).
PAINT = [(96, 0, 96), (160, 0, 160), (216, 0, 216), (255, 0, 255)]
SUIT = [(0, 96, 96), (0, 160, 160), (0, 216, 216), (0, 255, 255)]
TRIM = [(96, 96, 0), (160, 160, 0), (216, 216, 0), (255, 255, 0)]


def rot_x(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def rot_y(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rot_z(a):
    c, s = np.cos(a), np.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


class Mesh:
    def __init__(self):
        self.tris = []  # (3x3 vertices, ramp, emissive)

    def tri(self, a, b, c, col, glow=False):
        self.tris.append((np.array([a, b, c], float), col, glow))

    def quad(self, a, b, c, d, col, glow=False):
        self.tri(a, b, c, col, glow)
        self.tri(a, c, d, col, glow)

    def add(self, other, matrix=None, offset=(0, 0, 0)):
        off = np.array(offset, float)
        for v, col, glow in other.tris:
            w = v if matrix is None else v @ matrix.T
            self.tris.append((w + off, col, glow))
        return self

    def box(self, centre, size, col, rot=None, glow=False, taper=1.0):
        cx, cy, cz = centre
        sx, sy, sz = (s / 2.0 for s in size)
        p = []
        for x in (-1, 1):
            for y in (-1, 1):
                for z in (-1, 1):
                    k = taper if y > 0 else 1.0
                    v = np.array([x * sx * k, y * sy, z * sz * k])
                    if rot is not None:
                        v = rot @ v
                    p.append(v + (cx, cy, cz))
        for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
            self.quad(*[p[i] for i in f], col, glow)

    def ellipsoid(self, centre, radii, col, n=9, m=7, glow=False, rot=None):
        def pt(i, j):
            th = np.pi * j / m - np.pi / 2
            ph = 2 * np.pi * i / n
            v = np.array([radii[0] * np.cos(th) * np.cos(ph), radii[1] * np.sin(th),
                          radii[2] * np.cos(th) * np.sin(ph)])
            if rot is not None:
                v = rot @ v
            return v + centre
        for i in range(n):
            for j in range(m):
                self.quad(pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1), col, glow)

    def limb(self, a, b, r0, r1, col, n=7, glow=False):
        a, b = np.array(a, float), np.array(b, float)
        d = b - a
        d /= np.linalg.norm(d) + 1e-9
        u = np.cross(d, (0.0, 0.0, 1.0) if abs(d[2]) < 0.9 else (1.0, 0.0, 0.0))
        u /= np.linalg.norm(u)
        v = np.cross(d, u)

        def ring(c, r, i):
            t = 2 * np.pi * i / n
            return c + r * (np.cos(t) * u + np.sin(t) * v)
        for i in range(n):
            self.quad(ring(a, r0, i), ring(a, r0, i + 1), ring(b, r1, i + 1), ring(b, r1, i), col, glow)
        self.ellipsoid(a, (r0, r0, r0), col, 6, 4, glow)
        self.ellipsoid(b, (r1, r1, r1), col, 6, 4, glow)

    def wheel(self, centre, radius, width, tyre, hub, n=14):
        cx, cy, cz = centre

        def p(x, r, i):
            t = 2 * np.pi * i / n
            return (cx + x, cy + r * np.sin(t), cz + r * np.cos(t))
        h = width / 2
        for i in range(n):
            self.quad(p(-h, radius, i), p(h, radius, i), p(h, radius, i + 1), p(-h, radius, i + 1), tyre)
            for x in (-h, h):
                self.tri((cx + x, cy, cz), p(x, radius * 0.55, i), p(x, radius * 0.55, i + 1), hub)
                self.quad(p(x, radius * 0.55, i), p(x, radius, i), p(x, radius, i + 1), p(x, radius * 0.55, i + 1), tyre)


def render(mesh, w, h, scale, anchor, pitch=0.22, outline=(16, 8, 24)):
    """Rasterise to an RGBA image. `anchor` is the pixel where world (0,0,0) lands."""
    view = rot_x(-pitch)
    light = np.array([-0.45, 0.75, -0.55])
    light /= np.linalg.norm(light)
    color = np.zeros((h, w, 4), np.uint8)
    depth = np.full((h, w), 1e9)
    yy, xx = np.mgrid[0:h, 0:w]
    dither = BAYER[yy % 4, xx % 4]
    for verts, col, glow in mesh.tris:
        v = verts @ view.T
        sx = anchor[0] + v[:, 0] * scale
        sy = anchor[1] - v[:, 1] * scale
        x0, x1 = max(int(np.floor(sx.min())), 0), min(int(np.ceil(sx.max())) + 1, w)
        y0, y1 = max(int(np.floor(sy.min())), 0), min(int(np.ceil(sy.max())) + 1, h)
        if x0 >= x1 or y0 >= y1:
            continue
        den = (sy[1] - sy[2]) * (sx[0] - sx[2]) + (sx[2] - sx[1]) * (sy[0] - sy[2])
        if abs(den) < 1e-9:
            continue
        px, py = xx[y0:y1, x0:x1] + 0.5, yy[y0:y1, x0:x1] + 0.5
        l0 = ((sy[1] - sy[2]) * (px - sx[2]) + (sx[2] - sx[1]) * (py - sy[2])) / den
        l1 = ((sy[2] - sy[0]) * (px - sx[2]) + (sx[0] - sx[2]) * (py - sy[2])) / den
        l2 = 1 - l0 - l1
        z = l0 * v[0, 2] + l1 * v[1, 2] + l2 * v[2, 2]
        inside = (l0 >= -0.02) & (l1 >= -0.02) & (l2 >= -0.02) & (z < depth[y0:y1, x0:x1])
        if not inside.any():
            continue
        nrm = np.cross(v[1] - v[0], v[2] - v[0])
        nrm /= np.linalg.norm(nrm) + 1e-12
        if nrm[2] > 0:
            nrm = -nrm
        lum = 3.0 if glow else 0.5 + 2.5 * max(0.0, float(nrm @ light))
        idx = np.clip(np.floor(lum + 0.5 + (0 if glow else 0.7) * dither[y0:y1, x0:x1]), 0, 3).astype(int)
        rgba = np.array([(*c, 255) for c in col], np.uint8)
        block = color[y0:y1, x0:x1]
        block[inside] = rgba[idx[inside]]
        d = depth[y0:y1, x0:x1]
        d[inside] = z[inside]
    if outline:
        add_outline(color, outline)
    return Image.fromarray(color, "RGBA")


def add_outline(arr, col):
    a = arr[:, :, 3] > 0
    grow = np.zeros_like(a)
    grow[1:, :] |= a[:-1, :]
    grow[:-1, :] |= a[1:, :]
    grow[:, 1:] |= a[:, :-1]
    grow[:, :-1] |= a[:, 1:]
    arr[grow & ~a] = (*col, 255)
