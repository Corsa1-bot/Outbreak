"""The AERI bundle skins (user 2026-12-02: "a pink girly bundle ... pastel pink colours and some neon lighting, something
kawaii, cute anime girls on one of the skins, the other has a heart with a bow like an Ares sticker"). Drawn in 2D with
PIL (motifs Blender's procedural nodes can't draw), seamless: every shape is also drawn shifted by one tile in x and y.
Same format as skin_tex.py: RGBA PNG, alpha 0 = a cut-out where the gun's Neon glow colour shows through.
Rendered at 2x and downsampled for clean edges.

Run: python aeri_tiles.py   -> out/aeri_*.png
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
os.makedirs(OUT, exist_ok=True)
S = 2048  # working size (saved at 1024)
SHIFTS = [(dx, dy) for dx in (-S, 0, S) for dy in (-S, 0, S)]


def wrap(fn):
    """call fn(ox, oy) for the tile and its 8 neighbours so shapes crossing an edge wrap round"""
    for dx, dy in SHIFTS:
        fn(dx, dy)


def heart(d, cx, cy, r, fill=None, outline=None, width=0):
    # two circles + a triangle
    pts = []
    for i in range(64):
        t = i / 64 * math.tau
        x = 16 * math.sin(t) ** 3
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((cx + x * r / 16, cy + y * r / 16))
    d.polygon(pts, fill=fill, outline=outline, width=width)
    return pts


def star4(d, cx, cy, r, fill):
    pts = []
    for i in range(8):
        a = i / 8 * math.tau - math.pi / 2
        rr = r if i % 2 == 0 else r * 0.28
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    d.polygon(pts, fill=fill)


def star5(d, cx, cy, r, fill=None, outline=None, width=0):
    pts = []
    for i in range(10):
        a = i / 10 * math.tau - math.pi / 2
        rr = r if i % 2 == 0 else r * 0.45
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    if outline:
        d.line(pts + [pts[0]], fill=outline, width=width, joint='curve')
    else:
        d.polygon(pts, fill=fill)


def finish(img, name):
    img = img.resize((1024, 1024), Image.LANCZOS)
    img.save(os.path.join(OUT, name + '.png'))
    print('wrote', name)


# ---------------------------------------------------------------- AERI: pastel pink, clouds, sparkles, neon cut-outs
def aeri():
    rnd = random.Random(3)
    img = Image.new('RGBA', (S, S), (255, 196, 222, 255))
    d = ImageDraw.Draw(img)
    # soft clouds
    for _ in range(14):
        x, y, r = rnd.uniform(0, S), rnd.uniform(0, S), rnd.uniform(120, 260)
        col = rnd.choice([(255, 214, 232, 255), (246, 200, 240, 255), (255, 226, 238, 255)])
        wrap(lambda ox, oy: [d.ellipse((x + ox + k * r * 0.6 - r, y + oy - r * 0.7, x + ox + k * r * 0.6 + r, y + oy + r * 0.7), fill=col) for k in (-1, 0, 1)])
    img = img.filter(ImageFilter.GaussianBlur(18))
    d = ImageDraw.Draw(img)
    # glow halos (painted), then the cut-outs on top
    halo = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    shapes = []
    for i in range(9):
        x, y = (i % 3) * S / 3 + rnd.uniform(60, S / 3 - 60), (i // 3) * S / 3 + rnd.uniform(60, S / 3 - 60)
        kind = rnd.choice(['heart', 'heart', 'star'])
        r = rnd.uniform(110, 170)
        shapes.append((kind, x, y, r))
        wrap(lambda ox, oy: (heart(hd, x + ox, y + oy, r * 1.25, fill=(255, 90, 190, 150)) if kind == 'heart' else star5(hd, x + ox, y + oy, r * 1.25, fill=(255, 90, 190, 150))))
    halo = halo.filter(ImageFilter.GaussianBlur(26))
    img = Image.alpha_composite(img, halo)
    d = ImageDraw.Draw(img)
    for _ in range(40):
        x, y, r = rnd.uniform(0, S), rnd.uniform(0, S), rnd.uniform(14, 40)
        wrap(lambda ox, oy: star4(d, x + ox, y + oy, r, (255, 255, 255, 255)))
    # the cut-outs: outlines only (neon tubes), alpha 0
    mask = Image.new('L', (S, S), 255)
    md = ImageDraw.Draw(mask)
    for kind, x, y, r in shapes:
        if kind == 'heart':
            wrap(lambda ox, oy: heart(md, x + ox, y + oy, r, outline=0, width=26))
        else:
            wrap(lambda ox, oy: star5(md, x + ox, y + oy, r, outline=0, width=26))
    img.putalpha(Image.composite(img.getchannel('A'), Image.new('L', (S, S), 0), mask))
    finish(img, 'aeri_neon')


# ---------------------------------------------------------------- KAWAII: chibi anime girls with cat ears, hearts
def chibi(d, cx, cy, r, hair, eye):
    skin = (255, 226, 210, 255)
    line = (120, 70, 110, 255)
    # back hair + side tails
    d.ellipse((cx - r * 1.15, cy - r * 1.05, cx + r * 1.15, cy + r * 1.2), fill=hair)
    for s in (-1, 1):
        d.ellipse((cx + s * r * 1.05 - r * 0.32, cy + r * 0.1, cx + s * r * 1.05 + r * 0.32, cy + r * 1.35), fill=hair)
    # cat ears
    for s in (-1, 1):
        ex = cx + s * r * 0.62
        d.polygon([(ex - r * 0.36, cy - r * 0.7), (ex + s * r * 0.15, cy - r * 1.45), (ex + r * 0.36, cy - r * 0.62)], fill=hair)
        d.polygon([(ex - r * 0.18, cy - r * 0.78), (ex + s * r * 0.1, cy - r * 1.2), (ex + r * 0.18, cy - r * 0.72)], fill=(255, 170, 205, 255))
    # face
    d.ellipse((cx - r * 0.86, cy - r * 0.7, cx + r * 0.86, cy + r * 0.95), fill=skin)
    # bangs: three rounded scallops
    for k in (-1, 0, 1):
        d.pieslice((cx + k * r * 0.52 - r * 0.42, cy - r * 1.0, cx + k * r * 0.52 + r * 0.42, cy - r * 0.15), 0, 180, fill=hair)
    # big eyes with shine
    for s in (-1, 1):
        ex, ey = cx + s * r * 0.36, cy + r * 0.18
        d.ellipse((ex - r * 0.2, ey - r * 0.27, ex + r * 0.2, ey + r * 0.27), fill=line)
        d.ellipse((ex - r * 0.16, ey - r * 0.2, ex + r * 0.16, ey + r * 0.24), fill=eye)
        d.ellipse((ex - r * 0.12, ey - r * 0.18, ex + r * 0.02, ey - r * 0.04), fill=(255, 255, 255, 255))
        d.ellipse((ex + r * 0.04, ey + r * 0.06, ex + r * 0.1, ey + r * 0.12), fill=(255, 255, 255, 255))
        # blush
        d.ellipse((ex - r * 0.18 + s * r * 0.06, ey + r * 0.3, ex + r * 0.18 + s * r * 0.06, ey + r * 0.42), fill=(255, 150, 180, 255))
    # tiny cat smile
    d.arc((cx - r * 0.14, cy + r * 0.48, cx, cy + r * 0.62), 0, 180, fill=line, width=max(2, int(r * 0.04)))
    d.arc((cx, cy + r * 0.48, cx + r * 0.14, cy + r * 0.62), 0, 180, fill=line, width=max(2, int(r * 0.04)))
    # a little bow in the hair
    bx, by = cx + r * 0.62, cy - r * 0.62
    d.polygon([(bx, by), (bx - r * 0.28, by - r * 0.18), (bx - r * 0.28, by + r * 0.18)], fill=(255, 90, 160, 255))
    d.polygon([(bx, by), (bx + r * 0.28, by - r * 0.18), (bx + r * 0.28, by + r * 0.18)], fill=(255, 90, 160, 255))
    d.ellipse((bx - r * 0.07, by - r * 0.07, bx + r * 0.07, by + r * 0.07), fill=(255, 60, 140, 255))


def kawaii():
    rnd = random.Random(8)
    img = Image.new('RGBA', (S, S), (255, 205, 226, 255))
    d = ImageDraw.Draw(img)
    # checker of two soft pinks
    n = 8
    for i in range(n):
        for j in range(n):
            if (i + j) % 2 == 0:
                d.rectangle((i * S / n, j * S / n, (i + 1) * S / n, (j + 1) * S / n), fill=(255, 216, 234, 255))
    hairs = [(200, 160, 240, 255), (255, 170, 210, 255), (170, 200, 255, 255), (250, 230, 170, 255)]
    eyes = [(140, 90, 220, 255), (220, 70, 150, 255), (70, 120, 220, 255), (200, 110, 60, 255)]
    # four girls on a staggered grid
    k = 0
    for gy in range(2):
        for gx in range(2):
            cx = gx * S / 2 + S / 4 + (S / 8 if gy else 0)
            cy = gy * S / 2 + S / 4
            h, e = hairs[k % 4], eyes[k % 4]
            wrap(lambda ox, oy: chibi(d, cx + ox, cy + oy, 230, h, e))
            k += 1
    # small hearts between them: cut-outs (they glow neon pink on the gun)
    mask = Image.new('L', (S, S), 255)
    md = ImageDraw.Draw(mask)
    for _ in range(10):
        x, y = rnd.uniform(0, S), rnd.uniform(0, S)
        r = rnd.uniform(40, 60)
        wrap(lambda ox, oy: heart(md, x + ox, y + oy, r, fill=0))
    for _ in range(26):
        x, y, r = rnd.uniform(0, S), rnd.uniform(0, S), rnd.uniform(12, 26)
        wrap(lambda ox, oy: star4(d, x + ox, y + oy, r, (255, 255, 255, 255)))
    img.putalpha(Image.composite(img.getchannel('A'), Image.new('L', (S, S), 0), mask))
    finish(img, 'aeri_kawaii')


# ---------------------------------------------------------------- HEART BOW: a sticker heart with a bow, polka dots
def bow(d, cx, cy, r, col, knot):
    d.polygon([(cx, cy), (cx - r, cy - r * 0.62), (cx - r * 1.05, cy + r * 0.5)], fill=col)
    d.polygon([(cx, cy), (cx + r, cy - r * 0.62), (cx + r * 1.05, cy + r * 0.5)], fill=col)
    d.polygon([(cx - r * 0.1, cy), (cx - r * 0.45, cy + r * 1.1), (cx - r * 0.2, cy + r * 1.0)], fill=col)
    d.polygon([(cx + r * 0.1, cy), (cx + r * 0.45, cy + r * 1.1), (cx + r * 0.2, cy + r * 1.0)], fill=col)
    d.ellipse((cx - r * 0.24, cy - r * 0.24, cx + r * 0.24, cy + r * 0.24), fill=knot)


def heartbow():
    rnd = random.Random(5)
    img = Image.new('RGBA', (S, S), (255, 222, 236, 255))
    d = ImageDraw.Draw(img)
    # polka dots
    n = 10
    for i in range(n):
        for j in range(n):
            x, y = (i + 0.5 + (0.5 if j % 2 else 0)) * S / n, (j + 0.5) * S / n
            wrap(lambda ox, oy: d.ellipse((x + ox - 26, y + oy - 26, x + ox + 26, y + oy + 26), fill=(255, 196, 222, 255)))
    # the stickers: a white die-cut border, a soft shadow, the heart with a highlight, a bow on top
    shadow = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    spots = [(S * 0.27, S * 0.3, 330, -12), (S * 0.75, S * 0.78, 300, 10), (S * 0.78, S * 0.24, 200, 18), (S * 0.22, S * 0.8, 210, -20)]
    for x, y, r, _ in spots:
        wrap(lambda ox, oy: heart(sd, x + ox + 14, y + oy + 18, r * 1.2, fill=(150, 60, 110, 90)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(16))
    img = Image.alpha_composite(img, shadow)
    d = ImageDraw.Draw(img)
    for x, y, r, rot in spots:
        def one(ox, oy):
            heart(d, x + ox, y + oy, r * 1.2, fill=(255, 255, 255, 255))
            heart(d, x + ox, y + oy, r, fill=(255, 92, 160, 255))
            heart(d, x + ox - r * 0.02, y + oy - r * 0.05, r * 0.82, fill=(255, 128, 186, 255))
            d.ellipse((x + ox - r * 0.62, y + oy - r * 0.62, x + ox - r * 0.3, y + oy - r * 0.38), fill=(255, 220, 236, 255))
            bow(d, x + ox, y + oy - r * 0.98, r * 0.42, (255, 255, 255, 255), (255, 92, 160, 255))
            bow(d, x + ox, y + oy - r * 0.98, r * 0.34, (190, 150, 255, 255), (150, 100, 240, 255))
        wrap(one)
    for _ in range(30):
        x, y, r = rnd.uniform(0, S), rnd.uniform(0, S), rnd.uniform(12, 28)
        wrap(lambda ox, oy: star4(d, x + ox, y + oy, r, (255, 255, 255, 255)))
    finish(img, 'aeri_heartbow')


aeri()
kawaii()
heartbow()
