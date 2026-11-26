"""Boss acid textures (white, tinted in game by Beam.Color / Decal.Color3):
  acid_stream.png  512x128  a liquid stream for Beams along the spit arc: dense wet core, ragged broken edges,
                   bubbles and blobs, tiling along x (TextureMode Wrap, TextureSpeed makes it flow)
  acid_splat.png   512x512  a floor splat for the puddle: a pooled centre, lobes, flung droplets, a darker drying rim
Run: python tools/fx/acid_tex.py  -> assets/fx/
"""
import os
import numpy as np
from PIL import Image, ImageFilter

rng = np.random.default_rng(7)
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'fx')
os.makedirs(OUT, exist_ok=True)


def tile_noise(w, h, cells, seed):
    """smooth value noise that wraps in x"""
    r = np.random.default_rng(seed)
    g = r.random((cells[1] + 1, cells[0]))
    g = np.concatenate([g, g[:, :1]], axis=1)
    img = Image.fromarray((g * 255).astype(np.uint8)).resize((w + w // cells[0], h), Image.BICUBIC)
    return np.asarray(img, dtype=np.float32)[:, :w] / 255


def stream():
    w, h = 512, 128
    y = (np.arange(h) - (h - 1) / 2) / (h / 2)  # -1..1 across the stream
    Y = np.repeat(y[:, None], w, axis=1)
    n1 = tile_noise(w, h, (8, 4), 1)
    n2 = tile_noise(w, h, (24, 8), 2)
    # the stream's width wobbles along its length (thick gulps, thin necks)
    width = 0.55 + 0.25 * tile_noise(w, 1, (6, 1), 3)[0] + 0.1 * tile_noise(w, 1, (20, 1), 4)[0]
    edge = np.abs(Y) / width[None, :] + 0.35 * (n2 - 0.5)
    alpha = np.clip((1.0 - edge) * 3.0, 0, 1)
    # bubbles / blobs inside: brighter specks
    bub = np.zeros((h, w), np.float32)
    for _ in range(45):  # wet glints: small filled highlights, not rings
        cx, cy, r = rng.integers(0, w), rng.normal(0, h * 0.12) + h / 2, rng.uniform(1.2, 3.2)
        xx, yy = np.meshgrid(np.arange(w), np.arange(h))
        dx = np.minimum(np.abs(xx - cx), w - np.abs(xx - cx))
        d = np.sqrt(dx ** 2 + ((yy - cy) * 1.6) ** 2)
        bub = np.maximum(bub, np.clip(1 - d / r, 0, 1) * 0.7)
    core = np.clip(1 - np.abs(Y) / (width[None, :] * 0.35), 0, 1)
    bright = np.clip(0.55 + 0.35 * core + 0.2 * (n1 - 0.5) + 0.35 * bub, 0, 1)
    # loose droplets beside the stream
    for _ in range(40):
        cx, cy, r = rng.integers(0, w), rng.choice([rng.uniform(4, 18), rng.uniform(h - 18, h - 4)]), rng.uniform(1.5, 3.5)
        xx, yy = np.meshgrid(np.arange(w), np.arange(h))
        dx = np.minimum(np.abs(xx - cx), w - np.abs(xx - cx))
        d = np.sqrt(dx ** 2 + (yy - cy) ** 2)
        a = np.clip(1 - d / r, 0, 1)
        alpha = np.maximum(alpha, a)
        bright = np.maximum(bright, a * 0.9)
    rgb = (bright * 255).astype(np.uint8)
    img = Image.fromarray(np.dstack([rgb, rgb, rgb, (alpha * 255).astype(np.uint8)]), 'RGBA')
    img = img.filter(ImageFilter.GaussianBlur(0.7))
    img.save(os.path.join(OUT, 'acid_stream.png'))


def splat():
    s = 512
    yy, xx = np.mgrid[0:s, 0:s].astype(np.float32)
    cx = cy = s / 2
    dx, dy = xx - cx, yy - cy
    r = np.sqrt(dx ** 2 + dy ** 2) / (s / 2)
    th = np.arctan2(dy, dx)
    # lobed outline: a few big lobes + many small ones
    lobes = 0.5 + 0.09 * np.sin(3 * th + 0.4) + 0.06 * np.sin(5 * th + 1.3) + 0.025 * np.sin(9 * th + 2.1)
    n = np.asarray(Image.fromarray((rng.random((12, 12)) * 255).astype(np.uint8)).resize((s, s), Image.BICUBIC), np.float32) / 255
    body = np.clip((lobes + 0.03 * (n - 0.5) - r) * 45, 0, 1)
    # finger runs flung outward
    runs = np.zeros_like(body)
    for k in range(9):
        a = rng.uniform(0, 2 * np.pi)
        length = rng.uniform(0.62, 0.9)
        width = rng.uniform(0.018, 0.04)
        along = dx * np.cos(a) + dy * np.sin(a)
        across = -dx * np.sin(a) + dy * np.cos(a)
        t = along / (s / 2)
        wv = width * (1 - np.clip((t - 0.3) / (length - 0.3), 0, 1)) + 0.004
        runs = np.maximum(runs, ((t > 0.3) & (t < length) & (np.abs(across) / (s / 2) < wv)).astype(np.float32))
        # a droplet at the end
        ex, ey = cx + np.cos(a) * length * s / 2, cy + np.sin(a) * length * s / 2
        runs = np.maximum(runs, np.clip(1 - np.sqrt((xx - ex) ** 2 + (yy - ey) ** 2) / (rng.uniform(5, 10)), 0, 1) * 1.6)
    drops = np.zeros_like(body)
    for _ in range(45):
        a, d = rng.uniform(0, 2 * np.pi), rng.uniform(0.55, 0.97)
        px, py, rr = cx + np.cos(a) * d * s / 2, cy + np.sin(a) * d * s / 2, rng.uniform(2, 7)
        drops = np.maximum(drops, np.clip((rr - np.sqrt((xx - px) ** 2 + (yy - py) ** 2)) * 0.8, 0, 1))
    alpha = np.clip(np.maximum(np.maximum(body, np.clip(runs, 0, 1)), drops), 0, 1)
    # value: wet bright pool in the middle, mottled, darker drying rim at the edge of the body
    rim = np.clip(1 - np.abs(lobes - r) * 12, 0, 1) * body
    bright = 0.72 + 0.25 * (1 - r) + 0.12 * (n - 0.5) - 0.4 * rim
    # a glossy highlight off-centre (wet surface catching the light)
    hl = np.clip(1 - np.sqrt(((xx - cx + s * 0.09) / (s * 0.13)) ** 2 + ((yy - cy + s * 0.1) / (s * 0.07)) ** 2), 0, 1)
    bright = np.clip(bright + 0.35 * hl * body, 0.25, 1)
    rgb = (bright * 255).astype(np.uint8)
    img = Image.fromarray(np.dstack([rgb, rgb, rgb, (alpha * 235).astype(np.uint8)]), 'RGBA').filter(ImageFilter.GaussianBlur(1.1))
    img.save(os.path.join(OUT, 'acid_splat.png'))


if __name__ == '__main__':
    stream()
    splat()
    print('wrote', OUT)
