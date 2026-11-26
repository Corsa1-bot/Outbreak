"""Boss acid v3 textures (greyscale + alpha, tinted in game). Built from the liquid-VFX research in vault/models-vfx.md:
an organic silhouette (never a clean disc), fake specular baked from a height field (reads wet), erosion frames so the
pool spreads in and dries out keeping its edge detail (instead of a flat fade), a looping caustic shine on top so the
surface moves, and two variants that the game rotates at random.

  acid_pool_<v>.png   1024  4x4 erosion flipbook of one pool (frame 0 = a small core .. frame 15 = fully spread)
  acid_shine_<v>.png  1024  4x4 seamless loop of moving caustic highlights, masked to that pool's full shape
  acid_blobs.png       512  2x2 liquid blobs for the spit + splash particles (dome shaded, highlight, dark rim)
  acid_mist.png        256  a cloud of fine droplets (the spray round the gush)
  acid_bubble.png      128  a wet bubble (thin ring, glint)
Run: python tools/fx/acid_tex2.py  -> assets/fx/
"""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'fx')
os.makedirs(OUT, exist_ok=True)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def value_noise(s, cells, rng):
    g = rng.random((cells + 1, cells + 1))
    img = Image.fromarray((g * 255).astype(np.uint8)).resize((s, s), Image.BICUBIC)
    return np.asarray(img, np.float32) / 255


def fbm(s, rng, octaves=((4, 0.5), (9, 0.28), (20, 0.14), (44, 0.08))):
    out = np.zeros((s, s), np.float32)
    for cells, amp in octaves:
        out += amp * value_noise(s, cells, rng)
    return out / sum(a for _, a in octaves)


def rgba(lum, alpha):
    lum = (np.clip(lum, 0, 1) * 255).astype(np.uint8)
    return np.dstack([lum, lum, lum, (np.clip(alpha, 0, 1) * 255).astype(np.uint8)])


def normals(h, k):
    gy, gx = np.gradient(h)
    n = np.dstack([-gx * k, -gy * k, np.ones_like(h)])
    return n / np.linalg.norm(n, axis=2, keepdims=True)


LIGHT = np.array([-0.45, -0.55, 0.7]); LIGHT /= np.linalg.norm(LIGHT)
HALF = LIGHT + np.array([0, 0, 1.0]); HALF /= np.linalg.norm(HALF)


def pool_field(s, seed):
    """F: ~1 in the middle of the pool, 0 at its full edge, below 0 outside. Lobed, noisy, with runs + flung drops."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
    u, v = (xx - s / 2) / (s / 2), (yy - s / 2) / (s / 2)
    r, th = np.sqrt(u * u + v * v), np.arctan2(v, u)
    R = 0.6 + sum(rng.uniform(0.02, 0.07) / (k ** 0.6) * np.sin(k * th + rng.uniform(0, 6.3)) for k in range(2, 9))
    n = fbm(s, rng)
    F = 1 - r / R + 0.32 * (n - 0.5)
    # runs: the splash flung fingers out that pooled thinner
    for _ in range(rng.integers(4, 7)):
        a = rng.uniform(0, 2 * np.pi)
        along, across = u * np.cos(a) + v * np.sin(a), -u * np.sin(a) + v * np.cos(a)
        length, width = rng.uniform(0.7, 0.84), rng.uniform(0.07, 0.12)
        t = np.clip((along - 0.35) / (length - 0.35), 0, 1)
        w = width * (1 - t) ** 0.8 + 0.012
        finger = ((1 - np.abs(across) / w) * 0.2 + 0.12 * (1 - t)) * smooth(0.25, 0.45, along) * (along < length)
        F = np.maximum(F, finger - 0.02)
        # a bead at the tip of the run
        bx, by = np.cos(a) * length, np.sin(a) * length
        F = np.maximum(F, 0.25 * (1 - np.sqrt((u - bx) ** 2 + (v - by) ** 2) / rng.uniform(0.03, 0.05)))
    # flung droplets round the edge
    for _ in range(rng.integers(10, 16)):
        a, d = rng.uniform(0, 2 * np.pi), rng.uniform(0.66, 0.92)
        rad = rng.uniform(0.012, 0.035)
        F = np.maximum(F, 0.22 * (1 - np.sqrt((u - np.cos(a) * d) ** 2 + (v - np.sin(a) * d) ** 2) / rad))
    return F, rng


def pool(seed, tag):
    s, grid = 256, 4
    F, rng = pool_field(s, seed)
    mottle = fbm(s, rng, ((16, 0.6), (40, 0.4)))
    sheet = np.zeros((s * grid, s * grid, 4), np.uint8)
    for k in range(16):
        th = 0.8 * (1 - k / 15) ** 1.35  # erosion threshold: high = a small core, 0 = fully spread
        e = F - th
        alpha = smooth(0, 0.035, e)
        depth = np.clip(e / 0.4, 0, 1)
        height = smooth(0, 0.14, e) + 0.012 * mottle  # a meniscus at the edge, flat on top
        n = normals(height, 40)
        diff = n @ LIGHT
        spec = np.clip(n @ HALF, 0, 1) ** 60
        lum = 0.56 + 0.2 * depth + 0.07 * (mottle - 0.5)
        lum *= 1 - 0.45 * np.exp(-e.clip(0) / 0.025) * alpha  # dark rim right inside the edge
        lum += np.clip(0.6 * (diff - LIGHT[2]), -0.12, 0.3) + 1.0 * spec
        a = alpha * (0.86 + 0.12 * depth)
        r, c = divmod(k, grid)
        sheet[r * s:(r + 1) * s, c * s:(c + 1) * s] = rgba(lum, a)
    Image.fromarray(sheet, 'RGBA').save(os.path.join(OUT, f'acid_pool_{tag}.png'))

    # the shine loop: interfering ripples whose zero lines make a caustic net; integer time frequencies -> seamless
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float32) / s
    mask = smooth(0.06, 0.2, F)
    waves = [(rng.uniform(0, 2 * np.pi), rng.uniform(4, 11), rng.choice([-2, -1, 1, 2]), rng.uniform(0, 6.3), rng.uniform(0.6, 1))
             for _ in range(18)]
    glints = [(rng.uniform(0.25, 0.75), rng.uniform(0.25, 0.75), rng.uniform(0.04, 0.09), rng.uniform(0, 6.3)) for _ in range(5)]
    sheet = np.zeros((s * grid, s * grid, 4), np.uint8)
    for f in range(16):
        ph = 2 * np.pi * f / 16
        G = sum(amp * np.sin(2 * np.pi * kk * (xx * np.cos(d) + yy * np.sin(d)) + m * ph + p) for d, kk, m, p, amp in waves)
        G /= np.sqrt(len(waves) / 2)
        lines = np.clip(1 - np.abs(G) / 0.3, 0, 1) ** 4
        glow = np.zeros_like(G)
        for gx, gy, gr, gp in glints:  # slow sliding specular glints
            cx, cy = gx + 0.05 * np.cos(ph + gp), gy + 0.05 * np.sin(ph + gp)
            glow = np.maximum(glow, np.clip(1 - np.sqrt((xx - cx) ** 2 + ((yy - cy) * 1.8) ** 2) / gr, 0, 1) ** 2)
        a = np.clip(0.75 * lines + 0.8 * glow, 0, 1) * mask
        r, c = divmod(f, grid)
        sheet[r * s:(r + 1) * s, c * s:(c + 1) * s] = rgba(np.ones_like(a), a)
    Image.fromarray(sheet, 'RGBA').save(os.path.join(OUT, f'acid_shine_{tag}.png'))


def blobs():
    s, grid = 256, 2
    sheet = np.zeros((s * grid, s * grid, 4), np.uint8)
    for k in range(4):
        rng = np.random.default_rng(50 + k)
        yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
        u, v = (xx - s / 2) / (s / 2), (yy - s / 2) / (s / 2)
        r, th = np.sqrt(u * u + v * v), np.arctan2(v, u)
        R = 0.62 + sum(rng.uniform(0.02, 0.06) * np.sin(kk * th + rng.uniform(0, 6.3)) for kk in range(2, 6))
        F = 1 - r / R + 0.12 * (fbm(s, rng) - 0.5)
        for _ in range(rng.integers(2, 5)):  # satellite droplets clinging to the blob
            a, d, rad = rng.uniform(0, 6.3), rng.uniform(0.6, 0.85), rng.uniform(0.06, 0.13)
            F = np.maximum(F, 1 - np.sqrt((u - np.cos(a) * d) ** 2 + (v - np.sin(a) * d) ** 2) / rad)
        alpha = smooth(0, 0.08, F)
        height = np.sqrt(np.clip(F * (2 - F), 0, 1))  # a round dome
        n = normals(height, 18)
        diff = np.clip(n @ LIGHT, 0, 1)
        spec = np.clip(n @ HALF, 0, 1) ** 40
        lum = 0.38 + 0.45 * diff + 1.2 * spec
        lum *= 1 - 0.35 * np.exp(-np.clip(F, 0, 1) / 0.06)  # dark edge: thick liquid
        r0, c0 = divmod(k, grid)
        sheet[r0 * s:(r0 + 1) * s, c0 * s:(c0 + 1) * s] = rgba(lum, alpha)
    Image.fromarray(sheet, 'RGBA').save(os.path.join(OUT, 'acid_blobs.png'))


def mist():
    s = 256
    rng = np.random.default_rng(70)
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
    u, v = (xx - s / 2) / (s / 2), (yy - s / 2) / (s / 2)
    haze = np.clip(1 - np.sqrt(u * u + v * v), 0, 1) ** 2 * 0.3
    lum, alpha = np.full((s, s), 0.85, np.float32), haze.copy()
    for _ in range(90):
        rr = np.sqrt(rng.random()) * 0.85
        a = rng.uniform(0, 6.3)
        cx, cy, rad = np.cos(a) * rr, np.sin(a) * rr, rng.uniform(0.012, 0.035) * (1.2 - rr)
        d = np.sqrt((u - cx) ** 2 + (v - cy) ** 2) / rad
        drop = np.clip(1 - d, 0, 1)
        alpha = np.maximum(alpha, smooth(0, 0.4, drop))
        lum = np.where(drop > 0, 0.6 + 0.4 * np.clip(1 - np.sqrt((u - cx + rad * 0.3) ** 2 + (v - cy + rad * 0.3) ** 2) / (rad * 0.5), 0, 1), lum)
    Image.fromarray(rgba(lum, alpha), 'RGBA').save(os.path.join(OUT, 'acid_mist.png'))


def bubble():
    s = 128
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
    u, v = (xx - s / 2) / (s / 2), (yy - s / 2) / (s / 2)
    r = np.sqrt(u * u + v * v)
    ring = np.exp(-((r - 0.82) / 0.07) ** 2)
    film = 0.18 * smooth(0.9, 0.7, r)
    glint = np.clip(1 - np.sqrt((u + 0.35) ** 2 + (v + 0.4) ** 2) / 0.2, 0, 1) ** 1.5
    alpha = np.clip(ring * 0.9 + film + glint, 0, 1) * smooth(1.0, 0.92, r)
    lum = np.clip(0.7 + 0.3 * glint + 0.15 * ring, 0, 1)
    Image.fromarray(rgba(lum, alpha), 'RGBA').save(os.path.join(OUT, 'acid_bubble.png'))


if __name__ == '__main__':
    pool(11, 'a')
    pool(23, 'b')
    blobs()
    mist()
    bubble()
    print('ok')
