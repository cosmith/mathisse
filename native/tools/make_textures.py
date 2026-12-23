"""Makes the small tileable textures used by the 3D materials (assets/textures).

noise.png   R: soft clouds noise, G: fine grain, B: cells (distance to the nearest point)
grass.png   R: blades of grass seen from above (light on dark), G: tufts, big soft patches
leaves.png  R: overlapping leaves (height), used as colour and relief on trees and bushes
wood.png    R: wood grain running along V, G: slow tint changes

Usage: python3 tools/make_textures.py   (needs numpy, pillow)
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
rng = np.random.default_rng(7)


def norm(a, lo=0.0, hi=1.0):
    a = (a - a.min()) / (a.max() - a.min())
    return lo + a * (hi - lo)


def value_noise(n, cells_x, cells_y):
    g = rng.random((cells_y, cells_x))
    x = np.arange(n) * cells_x / n
    y = np.arange(n) * cells_y / n
    xi, yi = x.astype(int), y.astype(int)
    fx, fy = x - xi, y - yi
    fx, fy = (f * f * f * (f * (f * 6 - 15) + 10) for f in (fx, fy))
    x1, y1 = (xi + 1) % cells_x, (yi + 1) % cells_y
    a = g[np.ix_(yi, xi)] * (1 - fx) + g[np.ix_(yi, x1)] * fx
    b = g[np.ix_(y1, xi)] * (1 - fx) + g[np.ix_(y1, x1)] * fx
    return a * (1 - fy)[:, None] + b * fy[:, None]


def fbm(n, cx, cy, octaves, gain=0.5):
    out, amp = np.zeros((n, n)), 1.0
    for _ in range(octaves):
        out += amp * value_noise(n, cx, cy)
        cx, cy, amp = cx * 2, cy * 2, amp * gain
    return out


def cells(n, k):
    pts = (np.stack(np.meshgrid(np.arange(k), np.arange(k)), -1).reshape(-1, 2) + rng.random((k * k, 2))) / k
    yy, xx = np.mgrid[0:n, 0:n] / n
    d = np.full((n, n), 9.0)
    for px, py in pts:
        dx = np.abs(xx - px); dx = np.minimum(dx, 1 - dx)
        dy = np.abs(yy - py); dy = np.minimum(dy, 1 - dy)
        d = np.minimum(d, np.hypot(dx, dy))
    return np.clip(d * k / 1.1, 0, 1)


def save(name, *chans):
    c = [np.clip(x * 255, 0, 255).astype(np.uint8) for x in chans]
    while len(c) < 3:
        c.append(np.zeros_like(c[0]))
    Image.fromarray(np.stack(c, -1)).save(os.path.join(OUT, name), optimize=True)


def stamp(img, pts, fill, n):
    """Draws a polygon with wrap-around, so that the texture tiles."""
    d = ImageDraw.Draw(img)
    for ox in (-n, 0, n):
        for oy in (-n, 0, n):
            q = [(x + ox, y + oy) for x, y in pts]
            if max(x for x, _ in q) < 0 or min(x for x, _ in q) > n or max(y for _, y in q) < 0 or min(y for _, y in q) > n:
                continue
            d.polygon(q, fill=fill)


def grass(n=512):
    s = 2
    N = n * s
    img = Image.new("L", (N, N), 70)
    count = 5200
    for i in range(count):
        x, y = rng.random(2) * N
        a = -np.pi / 2 + rng.normal(0, 0.55)
        ln = rng.uniform(16, 38) * s
        w = rng.uniform(1.6, 3.2) * s
        # Later blades are lighter: they lie on top of the others.
        v = int(np.clip(80 + 130 * i / count + rng.normal(0, 22), 40, 250))
        bend = rng.normal(0, 0.25)
        tip = (x + np.cos(a + bend) * ln, y + np.sin(a + bend) * ln)
        mid = (x + np.cos(a) * ln * 0.55, y + np.sin(a) * ln * 0.55)
        px, py = -np.sin(a) * w, np.cos(a) * w
        stamp(img, [(x - px, y - py), (mid[0] - px * 0.8, mid[1] - py * 0.8), tip, (mid[0] + px * 0.8, mid[1] + py * 0.8), (x + px, y + py)], v, N)
    g = np.asarray(img.resize((n, n), Image.LANCZOS)) / 255.0
    save("grass.png", norm(g), norm(fbm(n, 3, 3, 4)))


def leaves(n=512):
    s = 2
    N = n * s
    img = Image.new("L", (N, N), 40)
    count = 900
    for i in range(count):
        x, y = rng.random(2) * N
        a = rng.random() * 2 * np.pi
        ln, w = rng.uniform(26, 40) * s, rng.uniform(10, 15) * s
        base = 60 + 160 * i / count + rng.normal(0, 12)
        for side, dv in ((1, 0), (-1, 22)):
            pts = []
            for t in np.linspace(0, 1, 9):
                pts.append((t * ln, side * np.sin(np.pi * t ** 0.8) * w))
            c, sn = np.cos(a), np.sin(a)
            stamp(img, [(x + px * c - py * sn, y + px * sn + py * c) for px, py in pts], int(np.clip(base + dv, 0, 255)), N)
    img = img.filter(ImageFilter.GaussianBlur(1.6 * s))
    save("leaves.png", norm(np.asarray(img.resize((n, n), Image.LANCZOS)) / 255.0))


def wood(n=512):
    warp = (fbm(n, 2, 1, 3) - 0.9) * 0.10 + (fbm(n, 6, 1, 2) - 0.7) * 0.02
    x = np.arange(n)[None, :] / n + warp
    rings = 0.5 + 0.5 * np.sin(2 * np.pi * x * 9)
    fibre = fbm(n, 96, 4, 2)
    fine = fbm(n, 40, 2, 2)
    g = 0.45 * rings ** 1.6 + 0.3 * norm(fibre) + 0.35 * norm(fine)
    save("wood.png", norm(g), norm(fbm(n, 3, 2, 3)))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    n = 256
    save("noise.png", norm(fbm(n, 4, 4, 5)), norm(fbm(n, 24, 24, 3, 0.7)), cells(n, 7))
    grass()
    leaves()
    wood()
