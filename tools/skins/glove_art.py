"""Glove tiles drawn in 2D (motifs Blender nodes can't draw) and the back-of-hand ARTWORK emblems (2026-12-03, user:
"distinct patterns, cool themes, artwork on some ... super high quality"; brief: assets/gloves/BRIEF.md).
Tiles wrap (every shape is drawn at the 9 tile shifts). Emblems are RGBA with a transparent background, made to sit on a
square panel on the back of the hand. Everything is drawn at 2x and downsampled. MODERATION: no blood / gore / drips;
red is only web lines and fire.

Run: python glove_art.py <outdir> [fn,fn]   -> gl_crimson.png, gl_aeri.png, gl_volt.png, art_*.png
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
os.makedirs(OUT, exist_ok=True)
S = 2048
SHIFTS = [(dx, dy) for dx in (-S, 0, S) for dy in (-S, 0, S)]


def wrap(fn):
    for dx, dy in SHIFTS:
        fn(dx, dy)


def save(img, name):
    img.resize((1024, 1024), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
    print("wrote", name)


def glow(layer, radius, strength=1.0):
    """a blurred copy of an RGBA layer under itself"""
    g = layer.filter(ImageFilter.GaussianBlur(radius))
    if strength != 1.0:
        a = np.asarray(g).astype(np.float32)
        a[..., 3] = np.clip(a[..., 3] * strength, 0, 255)
        g = Image.fromarray(a.astype(np.uint8))
    out = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    out.alpha_composite(g)
    out.alpha_composite(layer)
    return out


def lin_grad(size, c0, c1, angle=90.0, stops=None):
    """an RGBA gradient image; stops = [(t, (r, g, b)), ...] overrides c0 / c1"""
    w, h = size
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    a = math.radians(angle)
    t = (x / w - 0.5) * math.cos(a) + (y / h - 0.5) * math.sin(a) + 0.5
    t = np.clip(t, 0, 1)
    stops = stops or [(0.0, c0), (1.0, c1)]
    out = np.zeros((h, w, 4), np.float32)
    out[..., 3] = 255
    ts = [s[0] for s in stops]
    for ch in range(3):
        out[..., ch] = np.interp(t, ts, [s[1][ch] for s in stops])
    return Image.fromarray(out.astype(np.uint8))


def rad_grad(size, centre, radius, stops):
    w, h = size
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    t = np.clip(np.hypot(x - centre[0], y - centre[1]) / radius, 0, 1)
    out = np.zeros((h, w, 4), np.float32)
    out[..., 3] = 255
    for ch in range(3):
        out[..., ch] = np.interp(t, [s[0] for s in stops], [s[1][ch] for s in stops])
    return Image.fromarray(out.astype(np.uint8))


def fill_mask(img, mask, src):
    """paste src (an RGBA image) into img where mask (L) is set"""
    img.paste(src, (0, 0), mask)


def noise_img(size, scale, seed, lo=0, hi=255):
    rnd = np.random.default_rng(seed)
    small = rnd.random((size // scale + 2, size // scale + 2)).astype(np.float32)
    im = Image.fromarray((small * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)
    a = np.asarray(im).astype(np.float32) / 255
    return lo + (hi - lo) * a


def heart_pts(cx, cy, r, rot=0.0, n=96):
    pts = []
    c, s = math.cos(rot), math.sin(rot)
    for i in range(n):
        t = i / n * math.tau
        x = 16 * math.sin(t) ** 3
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        x, y = x * r / 16, y * r / 16
        pts.append((cx + x * c - y * s, cy + x * s + y * c))
    return pts


def star_pts(cx, cy, r, inner=0.45, n=5, rot=-math.pi / 2):
    pts = []
    for i in range(n * 2):
        a = rot + i / (n * 2) * math.tau
        rr = r if i % 2 == 0 else r * inner
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    return pts


# ================================================================ TILES
def crimson():
    """black brushed steel, red spider webs with a faint glow, a scatter of rising embers"""
    rnd = random.Random(5)
    base = np.zeros((S, S, 4), np.float32)
    streak = noise_img(S, 64, 1)
    # brushed: stretch noise along x
    br = np.asarray(Image.fromarray((noise_img(S, 8, 2) * 1).astype(np.uint8)).resize((S // 32, S), Image.BICUBIC).resize((S, S), Image.BICUBIC)).astype(np.float32)
    v = 14 + 10 * (streak / 255) + 8 * (br / 255)
    base[..., 0], base[..., 1], base[..., 2], base[..., 3] = v * 1.05, v * 0.95, v, 255
    img = Image.fromarray(base.astype(np.uint8))
    web = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(web)
    centres = [(0.22, 0.28, 0.42), (0.72, 0.7, 0.46), (0.78, 0.12, 0.3)]
    for cxf, cyf, rf in centres:
        cx, cy, R = cxf * S, cyf * S, rf * S
        spokes = 13
        angs = [i / spokes * math.tau + rnd.uniform(-0.12, 0.12) for i in range(spokes)]
        lens = [R * rnd.uniform(0.85, 1.05) for _ in angs]

        def draw(ox, oy, angs=angs, lens=lens, cx=cx, cy=cy, R=R):
            for a, ln in zip(angs, lens):
                d.line([(cx + ox, cy + oy), (cx + ox + math.cos(a) * ln, cy + oy + math.sin(a) * ln)], fill=(214, 26, 36, 255), width=7)
            ring = R * 0.12
            while ring < R * 0.95:
                for i in range(len(angs)):
                    a0, a1 = angs[i], angs[(i + 1) % len(angs)]
                    if a1 < a0:
                        a1 += math.tau
                    p0 = (cx + ox + math.cos(a0) * ring, cy + oy + math.sin(a0) * ring)
                    p1 = (cx + ox + math.cos(a1) * ring, cy + oy + math.sin(a1) * ring)
                    # sag towards the centre (a quadratic curve)
                    mid = ((a0 + a1) / 2)
                    pm = (cx + ox + math.cos(mid) * ring * 0.9, cy + oy + math.sin(mid) * ring * 0.9)
                    pts = []
                    for k in range(9):
                        t = k / 8
                        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * pm[0] + t * t * p1[0]
                        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * pm[1] + t * t * p1[1]
                        pts.append((x, y))
                    d.line(pts, fill=(200, 22, 32, 255), width=5)
                ring *= 1.32
        wrap(draw)
    web = glow(web, 10, 0.8)
    img.alpha_composite(web)
    # embers: small hot dots and short sparks rising up-right (never falling)
    em = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    e = ImageDraw.Draw(em)
    for _ in range(70):
        x, y, r = rnd.uniform(0, S), rnd.uniform(0, S), rnd.uniform(3, 9)
        col = rnd.choice([(255, 150, 40, 255), (255, 200, 80, 255), (255, 110, 30, 255)])
        spark = rnd.random() < 0.35
        ang = rnd.uniform(-1.9, -1.2)

        def dr(ox, oy, x=x, y=y, r=r, col=col, spark=spark, ang=ang):
            if spark:
                e.line([(x + ox, y + oy), (x + ox + math.cos(ang) * r * 6, y + oy + math.sin(ang) * r * 6)], fill=col, width=int(r))
            else:
                e.ellipse((x + ox - r, y + oy - r, x + ox + r, y + oy + r), fill=col)
        wrap(dr)
    em = glow(em, 8, 1.4)
    img.alpha_composite(em)
    save(img, "gl_crimson")


def aeri():
    """pastel pink cloth, embroidered hearts (satin stitch, white + hot pink), tiny stars, running-stitch trails"""
    rnd = random.Random(12)
    img = lin_grad((S, S), None, None, 90, [(0.0, (255, 200, 224)), (1.0, (255, 200, 224))])
    a = np.asarray(img).astype(np.float32)
    weave = (np.sin(np.arange(S) / S * math.tau * 256)[None, :] * np.sin(np.arange(S) / S * math.tau * 256)[:, None])
    a[..., :3] += weave[..., None] * 6
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    # a jittered grid of hearts (3 x 3), alternating white and hot pink, at slight angles
    for i in range(9):
        x = (i % 3 + 0.5) * S / 3 + rnd.uniform(-90, 90)
        y = (i // 3 + 0.5) * S / 3 + rnd.uniform(-90, 90)
        r = rnd.uniform(150, 200)
        rot = rnd.uniform(-0.4, 0.4)
        pink = i % 2 == 0
        fill = (255, 90, 170, 255) if pink else (255, 250, 252, 255)
        edge = (255, 250, 252, 255) if pink else (255, 90, 170, 255)

        def dr(ox, oy, x=x, y=y, r=r, rot=rot, fill=fill, edge=edge):
            pts = heart_pts(x + ox, y + oy, r, rot)
            d.polygon(pts, fill=fill)
            d.line(pts + [pts[0]], fill=edge, width=16, joint="curve")
            # satin stitch sheen: diagonal light lines inside
            inner = heart_pts(x + ox, y + oy, r * 0.82, rot)
            d.line(inner + [inner[0]], fill=(255, 255, 255, 90), width=6, joint="curve")
        wrap(dr)
    # stars + sparkles between
    for _ in range(26):
        x, y, r = rnd.uniform(0, S), rnd.uniform(0, S), rnd.uniform(28, 52)
        col = rnd.choice([(255, 255, 255, 255), (200, 160, 255, 255), (255, 140, 200, 255)])
        wrap(lambda ox, oy, x=x, y=y, r=r, col=col: d.polygon(star_pts(x + ox, y + oy, r, 0.3, 4, 0), fill=col))
    # running stitch trails (dashed wavy lines)
    for k in range(4):
        y0 = (k + 0.15) * S / 4
        pts = [(t, y0 + 40 * math.sin(t / S * math.tau * 3 + k)) for t in range(0, S + 1, 4)]
        for j in range(0, len(pts) - 6, 12):
            seg = pts[j:j + 6]
            wrap(lambda ox, oy, seg=seg: d.line([(p[0] + ox, p[1] + oy) for p in seg], fill=(255, 255, 255, 230), width=8))
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sa = np.asarray(layer).astype(np.float32)
    sh = np.zeros_like(sa)
    sh[..., 0:3] = (170, 60, 110)
    sh[..., 3] = sa[..., 3] * 0.45
    shadow = Image.fromarray(sh.astype(np.uint8)).filter(ImageFilter.GaussianBlur(6))
    img.alpha_composite(shadow, (6, 8))
    img.alpha_composite(layer)
    save(img, "gl_aeri")


# ================================================================ ARTWORK EMBLEMS (transparent background)
def medallion(size, ring, face_stops, rim_col, rim_w=40):
    """a round badge: a gradient face inside a metal ring; returns (img, face mask)"""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    c = size / 2
    r = size * 0.47
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).ellipse((c - r, c - r, c + r, c + r), fill=255)
    face = rad_grad((size, size), (c * 0.85, c * 0.8), r * 1.3, face_stops)
    img.paste(face, (0, 0), mask)
    d = ImageDraw.Draw(img)
    d.ellipse((c - r, c - r, c + r, c + r), outline=ring, width=rim_w)
    d.ellipse((c - r + rim_w * 0.55, c - r + rim_w * 0.55, c + r - rim_w * 0.55, c + r - rim_w * 0.55), outline=rim_col, width=max(4, rim_w // 5))
    inner = Image.new("L", (size, size), 0)
    ImageDraw.Draw(inner).ellipse((c - r + rim_w, c - r + rim_w, c + r - rim_w, c + r - rim_w), fill=255)
    return img, inner


def clip(layer, mask):
    a = np.asarray(layer).astype(np.float32)
    a[..., 3] *= np.asarray(mask).astype(np.float32) / 255
    return Image.fromarray(a.astype(np.uint8))


def art_hazard():
    """a hexagon warning badge: black rim, hazard-yellow face, a three-blade fan, worn a little"""
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = S / 2

    def hexp(r, rot=math.pi / 6):
        return [(c + math.cos(rot + i * math.tau / 6) * r, c + math.sin(rot + i * math.tau / 6) * r) for i in range(6)]
    d.polygon(hexp(S * 0.48), fill=(18, 18, 18, 255))
    face = lin_grad((S, S), None, None, 60, [(0.0, (255, 196, 60)), (1.0, (240, 140, 20))])
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).polygon(hexp(S * 0.42), fill=255)
    img.paste(face, (0, 0), m)
    d.line(hexp(S * 0.385) + [hexp(S * 0.385)[0]], fill=(18, 18, 18, 255), width=14)
    # three blades (annular sectors) + a hub ring
    r0, r1 = S * 0.09, S * 0.3
    for k in range(3):
        a0 = -90 + k * 120 - 32
        d.pieslice((c - r1, c - r1, c + r1, c + r1), a0, a0 + 64, fill=(18, 18, 18, 255))
    d.ellipse((c - r0 * 1.25, c - r0 * 1.25, c + r0 * 1.25, c + r0 * 1.25), fill=(245, 170, 40, 255))
    d.ellipse((c - r0 * 0.8, c - r0 * 0.8, c + r0 * 0.8, c + r0 * 0.8), fill=(18, 18, 18, 255))
    # wear: speckles of the black showing through the yellow
    n = noise_img(S, 24, 7)
    fine = noise_img(S, 3, 8)
    wearm = ((n > 200) & (fine > 170)).astype(np.uint8) * 255
    wm = Image.fromarray(wearm).filter(ImageFilter.GaussianBlur(1.2))
    a = np.asarray(img).astype(np.float32)
    w = np.asarray(wm).astype(np.float32)[..., None] / 255 * 0.6
    a[..., :3] = a[..., :3] * (1 - w) + np.array([60, 44, 24]) * w
    save(Image.fromarray(a.astype(np.uint8)), "art_hazard")


# ================================================================ round 2 (user 2026-12-03: "the emblems are SO bad")
def bez(pts, n=24):
    """a smooth path through control points: chained quadratic curves via the midpoints (Chaikin-like)"""
    out = [pts[0]]
    for i in range(1, len(pts) - 1):
        p0 = ((pts[i - 1][0] + pts[i][0]) / 2, (pts[i - 1][1] + pts[i][1]) / 2) if i > 1 else pts[0]
        p1 = pts[i]
        p2 = ((pts[i][0] + pts[i + 1][0]) / 2, (pts[i][1] + pts[i + 1][1]) / 2) if i < len(pts) - 2 else pts[-1]
        for k in range(1, n + 1):
            t = k / n
            out.append(((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
                        (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]))
    return out


def ellipse_pts(cx, cy, rx, ry, rot=0.0, n=96, a0=0.0, a1=math.tau):
    c, s = math.cos(rot), math.sin(rot)
    pts = []
    for i in range(n + 1):
        t = a0 + (a1 - a0) * i / n
        x, y = math.cos(t) * rx, math.sin(t) * ry
        pts.append((cx + x * c - y * s, cy + x * s + y * c))
    return pts


def sticker(img, border=46, shadow=True):
    """a die-cut sticker: a white border round the art's silhouette, a soft drop shadow"""
    a = img.getchannel("A")
    grown = a.filter(ImageFilter.GaussianBlur(border * 0.6))
    grown = grown.point(lambda v: 255 if v > 8 else 0).filter(ImageFilter.GaussianBlur(2))
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    if shadow:
        sh = Image.new("RGBA", img.size, (40, 10, 40, 0))
        sh.putalpha(grown.point(lambda v: int(v * 0.45)).filter(ImageFilter.GaussianBlur(14)))
        out.alpha_composite(sh, (0, 16))
    white = Image.new("RGBA", img.size, (255, 255, 255, 0))
    white.putalpha(grown)
    out.alpha_composite(white)
    out.alpha_composite(img)
    return out


def art_spider():
    """CRIMSON: a simple red spider filling the emblem: clean silhouette, body + 8 bent legs, a dark edge and a thin pale
    rim so it reads on the red web (round 1's thin legs vanished into the web at first-person size)"""
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx, cy = S / 2, S * 0.53
    red, dark, hi = (220, 30, 40, 255), (30, 4, 8, 255), (255, 120, 120, 255)
    # legs radiating from the front body: front pairs reach forward (up), back pairs back (down), knees bent outward
    for side in (-1, 1):
        for i, (ka, bend) in enumerate(((-60, -36), (-22, -28), (16, 28), (50, 36))):
            hx, hy = cx + side * S * 0.06, cy - S * 0.1 + i * S * 0.03
            k = math.radians(ka)
            kx, ky = hx + side * math.cos(k) * S * 0.18, hy + math.sin(k) * S * 0.18
            f = math.radians(ka + bend)
            fx, fy = kx + side * math.cos(f) * S * 0.18, ky + math.sin(f) * S * 0.18
            for col, w in ((dark, 88), (red, 60)):
                d.line([(hx, hy), (kx, ky), (fx, fy)], fill=col, width=w, joint="curve")
                for x, y in ((kx, ky), (fx, fy)):
                    d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=col)
    # cephalothorax + abdomen with a dark rim, glossy highlights, two eyes
    for col, grow in ((dark, 20), (red, 0)):
        d.ellipse((cx - S * 0.1 - grow, cy - S * 0.17 - grow, cx + S * 0.1 + grow, cy - S * 0.02 + grow), fill=col)
        d.ellipse((cx - S * 0.16 - grow, cy - S * 0.05 - grow, cx + S * 0.16 + grow, cy + S * 0.3 + grow), fill=col)
    d.ellipse((cx - S * 0.09, cy + S * 0.0, cx - S * 0.02, cy + S * 0.11), fill=hi)
    d.ellipse((cx - S * 0.06, cy - S * 0.15, cx - S * 0.02, cy - S * 0.11), fill=hi)
    for sd in (-1, 1):
        d.ellipse((cx + sd * S * 0.035 - 18, cy - S * 0.14 - 18, cx + sd * S * 0.035 + 18, cy - S * 0.14 + 18), fill=dark)
    # a thin pale rim round the whole silhouette
    rim = img.getchannel("A").filter(ImageFilter.GaussianBlur(9)).point(lambda v: 255 if v > 10 else 0).filter(ImageFilter.GaussianBlur(1.5))
    out = Image.new("RGBA", (S, S), (255, 214, 214, 0))
    out.putalpha(rim)
    out.alpha_composite(img)
    save(out, "art_spider")


def art_girl():
    """AERI: an original chibi anime girl sticker: pastel pink twin tails, big violet eyes, a hot-pink bow, a sailor collar"""
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    LINE = (96, 40, 86, 255)
    LW = 12
    HAIR, HAIR_D, HAIR_L = (250, 160, 206, 255), (214, 110, 172, 255), (255, 214, 236, 255)
    SKIN, SKIN_D = (255, 234, 222, 255), (246, 204, 196, 255)
    PINK = (255, 84, 164, 255)
    cx, cy = S / 2, S * 0.44

    def shape(pts, fill, width=LW):
        d.polygon(pts, fill=fill)
        d.line(pts + [pts[0]], fill=LINE, width=width, joint="curve")

    # twin tails (behind everything), curling out and down
    for s in (-1, 1):
        tail = bez([(cx + s * 330, cy - 40), (cx + s * 620, cy + 40), (cx + s * 640, cy + 420), (cx + s * 520, cy + 760),
                    (cx + s * 600, cy + 820), (cx + s * 760, cy + 520), (cx + s * 790, cy + 120), (cx + s * 560, cy - 180),
                    (cx + s * 330, cy - 40)])
        shape(tail, HAIR)
        # a darker strand line in each tail
        d.line(bez([(cx + s * 470, cy + 20), (cx + s * 640, cy + 260), (cx + s * 600, cy + 620)]), fill=HAIR_D, width=16, joint="curve")
    # back hair mass
    shape(ellipse_pts(cx, cy + 20, 470, 470), HAIR)
    # body: shoulders + sailor collar
    body = bez([(cx - 430, S * 0.97), (cx - 400, cy + 560), (cx - 200, cy + 470), (cx, cy + 460), (cx + 200, cy + 470),
                (cx + 400, cy + 560), (cx + 430, S * 0.97)])
    shape(body + [(cx + 430, S * 0.97), (cx - 430, S * 0.97)], (255, 252, 255, 255))
    collar = [(cx - 330, cy + 520), (cx, cy + 760), (cx + 330, cy + 520), (cx + 380, cy + 600), (cx, cy + 860), (cx - 380, cy + 600)]
    shape(collar, (150, 190, 255, 255))
    d.line([(cx - 350, cy + 560), (cx, cy + 805), (cx + 350, cy + 560)], fill=(255, 255, 255, 255), width=14)
    # neck
    shape([(cx - 70, cy + 330), (cx + 70, cy + 330), (cx + 80, cy + 500), (cx - 80, cy + 500)], SKIN)
    d.polygon([(cx - 70, cy + 340), (cx + 70, cy + 340), (cx + 60, cy + 400), (cx - 60, cy + 400)], fill=SKIN_D)
    # ribbon on the collar
    for s in (-1, 1):
        shape([(cx, cy + 620), (cx + s * 130, cy + 560), (cx + s * 150, cy + 690)], PINK)
    shape(ellipse_pts(cx, cy + 630, 38, 34), (255, 130, 190, 255))
    # face: wide at the cheeks, a soft chin
    face = []
    for i in range(97):
        t = i / 96 * math.tau
        x, y = math.cos(t), math.sin(t)
        squeeze = 1 - 0.18 * max(0.0, y) ** 1.6
        face.append((cx + x * 360 * squeeze, cy + 40 + y * 330))
    shape(face, SKIN)
    # ears hidden by the side locks; side locks framing the face
    for s in (-1, 1):
        lock = bez([(cx + s * 300, cy - 120), (cx + s * 400, cy + 120), (cx + s * 380, cy + 380), (cx + s * 300, cy + 470),
                    (cx + s * 290, cy + 300), (cx + s * 260, cy + 60), (cx + s * 300, cy - 120)])
        shape(lock, HAIR)
    # eyes: tall ovals, violet iris fading to pink, a dark pupil, two highlights, a thick upper lash with a flick
    for s in (-1, 1):
        ex, ey = cx + s * 150, cy + 90
        rx, ry = 92, 122
        m = Image.new("L", (S, S), 0)
        ImageDraw.Draw(m).ellipse((ex - rx, ey - ry, ex + rx, ey + ry), fill=255)
        iris = lin_grad((S, S), None, None, 90, [(0.0, (70, 30, 120)), ((ey - ry) / S, (70, 30, 120)), ((ey + ry * 0.2) / S, (150, 80, 220)), ((ey + ry) / S, (255, 150, 220)), (1.0, (255, 150, 220))])
        img.paste(iris, (0, 0), m)
        d = ImageDraw.Draw(img)
        d.ellipse((ex - rx * 0.45, ey - ry * 0.5, ex + rx * 0.45, ey + ry * 0.3), fill=(40, 14, 60, 255))
        d.ellipse((ex - rx, ey - ry, ex + rx, ey + ry), outline=LINE, width=10)
        d.ellipse((ex - rx * 0.62, ey - ry * 0.72, ex - rx * 0.05, ey - ry * 0.18), fill=(255, 255, 255, 255))
        d.ellipse((ex + rx * 0.2, ey + ry * 0.25, ex + rx * 0.5, ey + ry * 0.5), fill=(255, 255, 255, 255))
        lash = ellipse_pts(ex, ey + 6, rx + 14, ry + 10, 0, 40, math.pi * 1.08, math.pi * 1.92)
        d.line(lash, fill=LINE, width=26, joint="curve")
        tip = lash[-1] if s > 0 else lash[0]
        d.line([tip, (tip[0] + s * 40, tip[1] - 30)], fill=LINE, width=20)
    # blush with three little strokes, a small open smile
    for s in (-1, 1):
        bx, by = cx + s * 245, cy + 225
        blush = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(blush).ellipse((bx - 70, by - 30, bx + 70, by + 30), fill=(255, 130, 170, 150))
        img.alpha_composite(blush.filter(ImageFilter.GaussianBlur(4)))
        d = ImageDraw.Draw(img)
        for k in (-1, 0, 1):
            d.line([(bx + k * 30 - 8, by + 10), (bx + k * 30 + 8, by - 12)], fill=(240, 90, 140, 255), width=6)
    mouth = ellipse_pts(cx, cy + 250, 46, 38, 0, 24, 0, math.pi) + [(cx - 46, cy + 250)]
    d.polygon(mouth, fill=(200, 60, 110, 255))
    d.polygon(ellipse_pts(cx, cy + 275, 26, 12, 0, 16, 0, math.pi), fill=(255, 140, 170, 255))
    d.line(mouth, fill=LINE, width=8, joint="curve")
    # bangs: a cap over the head with five pointed locks along the brow
    top = ellipse_pts(cx, cy + 20, 470, 470, 0, 48, math.pi * 1.0, math.pi * 2.0)
    locks = [(cx + 430, cy - 40), (cx + 330, cy - 10), (cx + 280, cy + 70), (cx + 220, cy - 60), (cx + 120, cy + 40),
             (cx + 40, cy - 80), (cx - 40, cy + 30), (cx - 120, cy - 70), (cx - 210, cy + 50), (cx - 280, cy - 40),
             (cx - 330, cy + 90), (cx - 430, cy - 40)]
    bangs = top + bez(locks, 10)
    shape(bangs, HAIR)
    # shine band ("angel ring") on the hair
    ring = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring)
    for k in range(5):
        a = math.pi * (1.2 + k * 0.15)
        x, y = cx + math.cos(a) * 330, cy - 120 + math.sin(a) * 170
        rd.polygon(ellipse_pts(x, y, 60, 18, a + math.pi / 2, 24), fill=HAIR_L)
    img.alpha_composite(ring)
    d = ImageDraw.Draw(img)
    # the bow on the top right of the head
    bx, by = cx + 300, cy - 330
    for s in (-1, 1):
        loop = ellipse_pts(bx + s * 110, by, 120, 80, s * -0.4, 48)
        shape(loop, PINK)
        d.polygon(ellipse_pts(bx + s * 90, by, 60, 34, s * -0.4, 24), fill=(214, 40, 120, 255))
        shape([(bx, by + 10), (bx + s * 70, by + 170), (bx + s * 130, by + 150), (bx + s * 30, by + 10)], PINK)
    shape(ellipse_pts(bx, by, 48, 44), (255, 140, 200, 255))
    # small sparkles round her
    for x, y, r in ((cx - 620, cy - 380, 60), (cx + 650, cy + 300, 44), (cx - 560, cy + 560, 36)):
        d.polygon(star_pts(x, y, r, 0.3, 4, 0), fill=(255, 255, 255, 255))
        d.line(star_pts(x, y, r, 0.3, 4, 0) + [star_pts(x, y, r, 0.3, 4, 0)[0]], fill=(255, 120, 190, 255), width=6)
    save(sticker(img), "art_girl")


def volt():
    """VOLT: a dark circuit board, cyan copper traces turning at 45 degrees, amber power lines, pads and chips"""
    rnd = random.Random(21)
    img = Image.new("RGBA", (S, S), (10, 16, 30, 255))
    a = np.asarray(img).astype(np.float32)
    n = noise_img(S, 96, 3)
    a[..., 0] += n / 255 * 6
    a[..., 1] += n / 255 * 10
    a[..., 2] += n / 255 * 16
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    G = 64
    # a faint grid of the board
    for k in range(0, S, G * 2):
        d.line([(k, 0), (k, S)], fill=(18, 30, 52, 255), width=2)
        d.line([(0, k), (S, k)], fill=(18, 30, 52, 255), width=2)
    tr = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    td = ImageDraw.Draw(tr)
    dirs = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
    for i in range(46):
        x, y = rnd.randrange(0, S // G) * G, rnd.randrange(0, S // G) * G
        di = rnd.randrange(8) & ~1  # start straight
        pts = [(x, y)]
        for _ in range(rnd.randint(5, 13)):
            if rnd.random() < 0.35:
                di = (di + rnd.choice([-1, 1])) % 8
            for _ in range(rnd.randint(1, 3)):
                x += dirs[di][0] * G
                y += dirs[di][1] * G
                pts.append((x, y))
        amber = rnd.random() < 0.18
        col = (255, 186, 40, 255) if amber else (40, 220, 255, 255)
        w = 16 if amber else 10

        def dr(ox, oy, pts=pts, col=col, w=w):
            q = [(p[0] + ox, p[1] + oy) for p in pts]
            td.line(q, fill=col, width=w, joint="curve")
            for p in (q[0], q[-1]):
                td.ellipse((p[0] - 22, p[1] - 22, p[0] + 22, p[1] + 22), fill=col)
                td.ellipse((p[0] - 9, p[1] - 9, p[0] + 9, p[1] + 9), fill=(10, 16, 30, 255))
        wrap(dr)
    img.alpha_composite(glow(tr, 10, 1.1))
    d = ImageDraw.Draw(img)
    # chips: dark squares with pin rows and a dot
    for i in range(5):
        x, y = rnd.randrange(0, S // G) * G, rnd.randrange(0, S // G) * G
        w, h = rnd.choice([(3, 3), (4, 2), (2, 4)])

        def chip(ox, oy, x=x, y=y, w=w, h=h):
            x0, y0, x1, y1 = x + ox, y + oy, x + ox + w * G, y + oy + h * G
            for k in range(int(w * 2)):
                px = x0 + (k + 0.75) * G / 2
                d.rectangle((px - 6, y0 - 18, px + 6, y0), fill=(190, 200, 210, 255))
                d.rectangle((px - 6, y1, px + 6, y1 + 18), fill=(190, 200, 210, 255))
            d.rectangle((x0, y0, x1, y1), fill=(22, 24, 30, 255), outline=(70, 80, 96, 255), width=4)
            d.ellipse((x0 + 18, y0 + 18, x0 + 34, y0 + 34), fill=(80, 90, 104, 255))
        wrap(chip)
    save(img, "gl_volt")


if __name__ == "__main__":
    which = sys.argv[2].split(",") if len(sys.argv) > 2 else None
    for fn in (crimson, aeri, volt, art_hazard, art_spider, art_girl):
        if which is None or fn.__name__ in which:
            fn()
