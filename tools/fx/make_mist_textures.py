"""Soft photographic mist + ash textures for World/Mist (vault/models-vfx.md VFX bar: no flat sprites).
python tools/fx/make_mist_textures.py -> assets/fx/{mist_puffs,ash_flakes,light_shaft}.png
- mist_puffs: 1024, Grid2x2, four different fbm cloud puffs, white with soft alpha (never a hard disc edge)
- ash_flakes: 512, Grid2x2, three irregular torn flakes + one cluster of fine specks, pale grey-white
- light_shaft: 128x256, a soft beam: gaussian across, fading toward the far end (for Beam.Texture)"""
import os, numpy as np
from PIL import Image, ImageFilter
OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'fx'); os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)

def fbm(n, octaves=6, seed=0):
    r = np.random.default_rng(seed); acc = np.zeros((n, n)); amp, tot = 1.0, 0.0
    for o in range(octaves):
        s = 2 ** (o + 2)
        g = r.random((s + 1, s + 1))
        img = Image.fromarray((g * 255).astype(np.uint8)).resize((n, n), Image.BICUBIC)
        acc += amp * (np.asarray(img, float) / 255); tot += amp; amp *= .55
    return acc / tot

def puff(n, seed):
    y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
    r = np.sqrt(x * x + y * y)
    noise = fbm(n, 6, seed)
    warp = fbm(n, 4, seed + 100)
    rr = r + (warp - .5) * .55                                   # lumpy, not round
    a = np.clip(1 - rr, 0, 1) ** 1.6
    a *= np.clip((noise - .16) * 1.7, 0, 1)                       # wispy, soft holes
    a = np.clip(a * 1.25, 0, 1)
    img = Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(n / 90))
    a = np.asarray(img, float) / 255
    shade = .86 + .14 * fbm(n, 3, seed + 7)                        # faint internal shading
    rgb = np.stack([shade * 255] * 3, -1)
    return np.dstack([rgb, a * 255]).astype(np.uint8)

sheet = np.zeros((1024, 1024, 4), np.uint8)
for i in range(4):
    cx, cy = (i % 2) * 512, (i // 2) * 512
    sheet[cy:cy + 512, cx:cx + 512] = puff(512, 11 + i * 3)
Image.fromarray(sheet, 'RGBA').save(os.path.join(OUT, 'mist_puffs.png'))

def flake(n, seed, specks=False):
    r = np.random.default_rng(seed); a = np.zeros((n, n))
    if specks:
        for _ in range(26):
            cx, cy, rad = r.uniform(.15, .85) * n, r.uniform(.15, .85) * n, r.uniform(.01, .03) * n
            y, x = np.mgrid[0:n, 0:n]; a = np.maximum(a, np.clip(1 - np.hypot(x - cx, y - cy) / rad, 0, 1))
    else:
        ang = np.sort(r.uniform(0, 2 * np.pi, 9)); rad = r.uniform(.18, .38, 9) * n
        from PIL import ImageDraw
        im = Image.new('L', (n, n), 0); d = ImageDraw.Draw(im)
        d.polygon([(n / 2 + np.cos(t) * q, n / 2 + np.sin(t) * q) for t, q in zip(ang, rad)], fill=255)
        a = np.asarray(im.filter(ImageFilter.GaussianBlur(n / 40)), float) / 255
        a *= .55 + .45 * fbm(n, 4, seed + 3)                       # uneven, burnt-paper density
    a = np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2)), float) / 255
    rgb = np.dstack([np.full((n, n), 236), np.full((n, n), 232), np.full((n, n), 226)])
    return np.dstack([rgb, a * 255]).astype(np.uint8)

ash = np.zeros((512, 512, 4), np.uint8)
for i in range(4):
    cx, cy = (i % 2) * 256, (i // 2) * 256
    ash[cy:cy + 256, cx:cx + 256] = flake(256, 40 + i, specks=(i == 3))
Image.fromarray(ash, 'RGBA').save(os.path.join(OUT, 'ash_flakes.png'))

w, h = 128, 256
x = np.linspace(-1, 1, w)[None, :]; y = np.linspace(0, 1, h)[:, None]
a = np.exp(-(x / .42) ** 2) * (1 - y) ** 1.3 * (.85 + .15 * fbm(256, 4, 9)[:h, :w])
a = np.clip(a, 0, 1)
Image.fromarray(np.dstack([np.full((h, w), 255)] * 3 + [a * 255]).astype(np.uint8), 'RGBA').save(os.path.join(OUT, 'light_shaft.png'))
print('ok', OUT)

# ---- ash_soft: 512, Grid2x2, soft-edged ash (no hard torn outline: up close a flake must read as a soft grey mote)
#   0 soft round speck, 1 soft lumpy mote, 2 soft elongated flake, 3 a second lumpy mote (a speck cluster read as sparkles)
def soft(n, seed, kind):
    r = np.random.default_rng(seed); y, x = np.mgrid[0:n, 0:n] / n - .5
    if kind == 4:
        a = np.zeros((n, n))
        for _ in range(5):
            cx, cy, s = r.uniform(-.3, .3), r.uniform(-.3, .3), r.uniform(.03, .07)
            a = np.maximum(a, np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / (2 * s * s)))
    else:
        sx, sy = (.17, .17) if kind == 0 else ((.2, .15) if kind == 1 else ((.24, .09) if kind == 2 else (.15, .19)))
        ang = r.uniform(0, np.pi); xr = x * np.cos(ang) + y * np.sin(ang); yr = -x * np.sin(ang) + y * np.cos(ang)
        a = np.exp(-(xr ** 2 / (2 * sx * sx) + yr ** 2 / (2 * sy * sy)) * 2.2)
        if kind in (1, 3):
            a *= .7 + .6 * fbm(n, 4, seed)
    a = np.clip(a / a.max(), 0, 1) ** 1.3
    return a
n = 256
sheet = np.zeros((512, 512, 4), np.uint8)
for i in range(4):
    a = soft(n, 40 + i, i); v = 235
    sheet[(i // 2) * n:(i // 2 + 1) * n, (i % 2) * n:(i % 2 + 1) * n] = np.dstack([np.full((n, n), v)] * 3 + [a * 255]).astype(np.uint8)
Image.fromarray(sheet, 'RGBA').save(os.path.join(OUT, 'ash_soft.png'))
