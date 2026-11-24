# Distant forest panorama for World/Backdrop: 2048x512 RGBA, tiles left-right. Four pine layers, paler and softer the
# further back, sunk in mist toward the ground; transparent sky. Run: python tools/fx/make_backdrop.py
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'fx', 'forest_backdrop.png')
W, H, SS = 2048, 512, 2
rng = np.random.default_rng(41)


def pine(d, x, base, h, r):
    """low-poly pine: stacked skirts with drooping tips, like the map's pines"""
    w = h * r.uniform(.30, .40)
    n = int(r.integers(6, 9))
    d.rectangle([x - h * .012, base - h * .3, x + h * .012, base], fill=255)
    for i in range(n):
        t0, t1 = i / n, (i + 1.55) / n
        y0, y1 = base - h * (1 - t0 * .93), base - h * (1 - min(t1, 1.02) * .93)
        hw = w * .5 * (.12 + .88 * (i + 1) / n) * r.uniform(.88, 1.1)
        skew = r.uniform(-.05, .05) * hw
        d.polygon([(x + skew, y0), (x + hw, y1), (x + hw * .55, y1 - (y1 - y0) * .22), (x, y1 - (y1 - y0) * .1),
                   (x - hw * .55, y1 - (y1 - y0) * .22), (x - hw, y1)], fill=255)


def ridge(seed, amp):
    r = np.random.default_rng(seed)
    x = np.arange(W * SS) / (W * SS) * 2 * np.pi
    return sum(amp / k * np.sin(k * x + r.uniform(0, 6.28)) for k in (1, 2, 3, 5))      # periodic: the strip tiles


canvas = np.zeros((H, W, 4), float)
# back to front: colour, tree height range (of H), ridge base, spacing, blur, alpha
LAYERS = [((74, 88, 102), (.20, .34), .60, 11, 2.4, .55), ((58, 72, 86), (.26, .42), .68, 15, 1.5, .72),
          ((42, 55, 66), (.32, .52), .78, 21, .8, .88), ((27, 38, 46), (.38, .62), .90, 30, .4, 1)]
for li, (col, hr, base, step, blur, al) in enumerate(LAYERS):
    im = Image.new('L', (W * SS, H * SS), 0)
    d = ImageDraw.Draw(im)
    rd = ridge(7 + li, .035 * H * SS)
    x = 0.0
    while x < W * SS:
        yb = base * H * SS + rd[int(x) % (W * SS)] + 8
        h = rng.uniform(*hr) * H * SS * (1 if rng.random() > .12 else 1.18)
        s = int(rng.integers(1 << 30))
        for off in (-W * SS, 0, W * SS):
            pine(d, x + off, yb, h, np.random.default_rng(s))
        x += step * SS * rng.uniform(.6, 1.5)
    pts = [(i, (base - .12) * H * SS + rd[i]) for i in range(0, W * SS, 8)]                 # solid undergrowth: no light gaps between trunks
    d.polygon([(0, H * SS)] + pts + [(W * SS, (base - .12) * H * SS + rd[0]), (W * SS, H * SS)], fill=255)
    a = np.asarray(im.resize((W, H), Image.LANCZOS), float) / 255
    tri = np.concatenate([a, a, a], 1)                                                  # blur across the seam
    a = np.asarray(Image.fromarray((tri * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur)), float)[:, W:2 * W] / 255 * al
    y = np.linspace(0, 1, H)[:, None]
    mist = np.clip((y - (base - .30)) / .42, 0, 1) ** 1.4 * (.75 if li < 3 else .55)   # each layer's feet sink in mist
    c = np.array(col)[None, None] * (1 - mist[..., None]) + np.array((92, 106, 122))[None, None] * mist[..., None]
    out_a = a + canvas[..., 3] * (1 - a)
    rgb = (c * a[..., None] + canvas[..., :3] * (canvas[..., 3] * (1 - a))[..., None]) / np.maximum(out_a, 1e-6)[..., None]
    canvas = np.dstack([rgb, out_a])
y = np.linspace(0, 1, H)[:, None]
canvas[..., 3] *= np.clip((1 - y) / .10, 0, 1) ** .8                                    # melts into the ground fog
img = np.dstack([np.clip(canvas[..., :3], 0, 255), np.clip(canvas[..., 3] * 255, 0, 255)]).astype(np.uint8)
for i, part in enumerate('ab'):                                                         # two seamless halves: Roblox caps images at 1024
    Image.fromarray(img[:, i * 1024:(i + 1) * 1024], 'RGBA').save(OUT.replace('.png', '_%s.png' % part))
