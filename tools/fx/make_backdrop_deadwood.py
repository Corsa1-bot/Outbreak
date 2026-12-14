# Distant DEAD woods for World/Backdrop on Blackwell (user 2026-12-14: "dark dead/leafless woods ring + low hill line"):
# 2048x512 RGBA, tiles left-right. A low hill line at the back, then three rows of leafless trees (recursive branches),
# paler and softer the further back, their feet sunk in ground mist; transparent sky.
# Same format as make_backdrop.py (two seamless 1024 halves). Run: python tools/fx/make_backdrop_deadwood.py
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'fx', 'deadwood_backdrop.png')
W, H, SS = 2048, 512, 2
rng = np.random.default_rng(23)


def branch(d, x, y, ang, ln, wd, depth, r):
    """one limb and its children: lengths shrink, widths taper, angles fan and droop a little"""
    x2, y2 = x + math.cos(ang) * ln, y - math.sin(ang) * ln
    d.line([(x, y), (x2, y2)], fill=255, width=max(1, int(wd)))
    if depth == 0 or ln < 3:
        return
    kids = 2 if r.random() < .7 else 3
    for k in range(kids):
        spread = r.uniform(.25, .7) * (1 if k % 2 == 0 else -1)
        a2 = ang + spread + r.uniform(-.15, .15)
        a2 = a2 - .08 * (a2 - math.pi / 2)                  # gentle pull back toward up: crowns stay crowns
        branch(d, x2, y2, a2, ln * r.uniform(.62, .8), wd * .62, depth - 1, r)


def tree(d, x, base, h, r):
    lean = r.uniform(-.12, .12)
    trunk = h * r.uniform(.32, .45)
    wd = h * r.uniform(.022, .032)
    xt, yt = x + math.cos(math.pi / 2 + lean) * trunk, base - math.sin(math.pi / 2 + lean) * trunk
    d.polygon([(x - wd, base), (x + wd, base), (xt + wd * .6, yt), (xt - wd * .6, yt)], fill=255)
    for k in range(int(r.integers(2, 4))):                 # main limbs off the trunk top
        a = math.pi / 2 + lean + r.uniform(-.6, .6)
        branch(d, xt, yt, a, h * r.uniform(.22, .34), wd * 1.1, int(r.integers(4, 6)), r)
    if r.random() < .5:                                    # a low side limb, often broken short
        yb = base - trunk * r.uniform(.4, .7)
        a = math.pi / 2 + r.choice([-1, 1]) * r.uniform(.7, 1.1)
        branch(d, x + lean * (base - yb), yb, a, h * r.uniform(.12, .2), wd * .6, 2, r)


def ridge(seed, amp, ks=(1, 2, 3, 5)):
    r = np.random.default_rng(seed)
    x = np.arange(W * SS) / (W * SS) * 2 * np.pi
    return sum(amp / k * np.sin(k * x + r.uniform(0, 6.28)) for k in ks)      # periodic: the strip tiles


def layer_alpha(draw_fn, blur, al):
    im = Image.new('L', (W * SS, H * SS), 0)
    draw_fn(ImageDraw.Draw(im))
    a = np.asarray(im.resize((W, H), Image.LANCZOS), float) / 255
    tri = np.concatenate([a, a, a], 1)                                          # blur across the seam
    return np.asarray(Image.fromarray((tri * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur)), float)[:, W:2 * W] / 255 * al


canvas = np.zeros((H, W, 4), float)
MIST = np.array((86, 96, 106))


def comp(a, col, mist_from, mist_amt):
    global canvas
    y = np.linspace(0, 1, H)[:, None]
    mist = np.clip((y - mist_from) / .4, 0, 1) ** 1.3 * mist_amt
    c = np.array(col)[None, None] * (1 - mist[..., None]) + MIST[None, None] * mist[..., None]
    out_a = a + canvas[..., 3] * (1 - a)
    rgb = (c * a[..., None] + canvas[..., :3] * (canvas[..., 3] * (1 - a))[..., None]) / np.maximum(out_a, 1e-6)[..., None]
    canvas = np.dstack([rgb, out_a])


# 1. the low hill line far behind: a soft ridge, barely darker than the sky haze
hill = ridge(5, .07 * H * SS, (1, 2, 3, 6))


def hills(d):
    pts = [(i, .34 * H * SS + hill[i]) for i in range(0, W * SS, 8)]                      # crests over the back row's crowns
    d.polygon([(0, H * SS)] + pts + [(W * SS, .34 * H * SS + hill[0]), (W * SS, H * SS)], fill=255)


comp(layer_alpha(hills, 2.5, .75), (58, 68, 82), .3, .6)

# 2. three rows of dead trees, back to front: colour, height range (of H), ridge base, spacing, blur, alpha
ROWS = [((66, 74, 84), (.2, .3), .66, 28, 1.6, .7), ((48, 55, 63), (.26, .4), .76, 40, .9, .86),
        ((30, 35, 40), (.34, .52), .88, 62, .45, 1)]
for li, (col, hr, base, step, blur, al) in enumerate(ROWS):
    rd = ridge(11 + li, .03 * H * SS)

    def row(d, rd=rd, base=base, hr=hr, step=step):
        x = 0.0
        while x < W * SS:
            yb = base * H * SS + rd[int(x) % (W * SS)] + 8
            h = rng.uniform(*hr) * H * SS
            s = int(rng.integers(1 << 30))
            for off in (-W * SS, 0, W * SS):
                tree(d, x + off, yb, h, np.random.default_rng(s))
            x += step * SS * rng.uniform(.55, 1.45)
        pts = [(i, (base - .03) * H * SS + rd[i]) for i in range(0, W * SS, 8)]       # undergrowth line: no sky under it
        d.polygon([(0, H * SS)] + pts + [(W * SS, (base - .03) * H * SS + rd[0]), (W * SS, H * SS)], fill=255)

    comp(layer_alpha(row, blur, al), col, base - .3, .7 if li < 2 else .5)

y = np.linspace(0, 1, H)[:, None]
canvas[..., 3] *= np.clip((1 - y) / .10, 0, 1) ** .8                                    # melts into the ground fog
img = np.dstack([np.clip(canvas[..., :3], 0, 255), np.clip(canvas[..., 3] * 255, 0, 255)]).astype(np.uint8)
os.makedirs(os.path.dirname(OUT), exist_ok=True)
Image.fromarray(img, 'RGBA').save(OUT)
for i, part in enumerate('ab'):                                                         # two seamless halves: Roblox caps images at 1024
    Image.fromarray(img[:, i * 1024:(i + 1) * 1024], 'RGBA').save(OUT.replace('.png', '_%s.png' % part))
print('wrote', OUT)
