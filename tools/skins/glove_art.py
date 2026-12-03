"""Glove tiles drawn in 2D (motifs Blender nodes can't draw) and the back-of-hand ARTWORK emblems (2026-12-03, user:
"distinct patterns, cool themes, artwork on some ... super high quality"; brief: assets/gloves/BRIEF.md).
Tiles wrap (every shape is drawn at the 9 tile shifts). Emblems are RGBA with a transparent background, made to sit on a
square panel on the back of the hand. Everything is drawn at 2x and downsampled. MODERATION: no blood / gore / drips;
red is only web lines and fire.

Run: python glove_art.py <outdir>     -> gl_crimson.png, gl_aeri.png, art_*.png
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


def flame(d, x0, y0, ang, length, width, col, curl=0.25):
    """a pointed flame / feather: a curved leaf from (x0, y0) along ang, curling to one side"""
    pts_l, pts_r = [], []
    for k in range(25):
        t = k / 24
        a = ang + curl * t * t
        x = x0 + math.cos(ang) * length * t + math.cos(a + math.pi / 2) * length * curl * 0.3 * t * t
        y = y0 + math.sin(ang) * length * t + math.sin(a + math.pi / 2) * length * curl * 0.3 * t * t
        wdt = width * math.sin(math.pi * min(1.0, t * 1.15)) ** 0.8 * (1 - t) ** 0.35
        nx, ny = math.cos(a + math.pi / 2), math.sin(a + math.pi / 2)
        pts_l.append((x + nx * wdt, y + ny * wdt))
        pts_r.append((x - nx * wdt, y - ny * wdt))
    d.polygon(pts_l + pts_r[::-1], fill=col)


def art_phoenix():
    """CRIMSON: an ember phoenix rising, wings of flame feathers, on a black steel medallion with a red rim"""
    img, inner = medallion(S, (40, 40, 44, 255), [(0.0, (34, 30, 34)), (1.0, (6, 5, 6))], (200, 28, 36, 255))
    c = S / 2
    fire = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(fire)
    body_x, body_y = c, c + S * 0.06
    # wings: long flame feathers sweeping up and out each side, longest at the middle of the wing
    for side in (-1, 1):
        for i in range(9):
            t = i / 8
            ang = -math.pi / 2 + side * (0.25 + t * 1.25)
            ln = S * (0.3 + 0.1 * math.sin(math.pi * t))
            for col, sc, wd in (((160, 22, 16, 255), 1.0, 0.04), ((244, 96, 24, 255), 0.82, 0.03), ((255, 196, 80, 255), 0.6, 0.02), ((255, 240, 180, 255), 0.35, 0.01)):
                flame(d, body_x + side * S * 0.02, body_y - S * 0.06, ang, ln * sc, S * wd, col, curl=-side * 0.7)
    # tail: flames curling out sideways and up from under the body (never hanging down)
    for side in (-1, 1):
        for k, (ang, ln) in enumerate(((math.pi / 2 + side * 0.5, 0.2), (math.pi / 2 + side * 1.0, 0.17))):
            for col, sc, wd in (((160, 22, 16, 255), 1.0, 0.03), ((244, 96, 24, 255), 0.78, 0.022), ((255, 196, 80, 255), 0.5, 0.012)):
                flame(d, body_x, body_y + S * 0.08, ang, S * ln * sc, S * wd, col, curl=side * 2.6)
    # body + head + crest
    d.ellipse((body_x - S * 0.05, body_y - S * 0.1, body_x + S * 0.05, body_y + S * 0.11), fill=(244, 96, 24, 255))
    d.ellipse((body_x - S * 0.03, body_y - S * 0.07, body_x + S * 0.03, body_y + S * 0.08), fill=(255, 206, 100, 255))
    hx, hy = body_x, body_y - S * 0.15
    d.ellipse((hx - S * 0.038, hy - S * 0.038, hx + S * 0.038, hy + S * 0.038), fill=(255, 176, 56, 255))
    for k in (-1, 0, 1):
        flame(d, hx + k * S * 0.012, hy - S * 0.025, -math.pi / 2 + k * 0.4, S * 0.09, S * 0.014, (255, 226, 130, 255), curl=k * 0.8)
    d.polygon([(hx + S * 0.03, hy - S * 0.005), (hx + S * 0.075, hy + S * 0.012), (hx + S * 0.03, hy + S * 0.022)], fill=(255, 236, 170, 255))
    d.ellipse((hx + S * 0.006, hy - S * 0.014, hx + S * 0.02, hy), fill=(40, 10, 8, 255))
    fire = glow(fire, 26, 1.3)
    # embers round it
    rnd = random.Random(4)
    e = ImageDraw.Draw(fire)
    for _ in range(40):
        a = rnd.uniform(0, math.tau)
        rr = rnd.uniform(S * 0.2, S * 0.4)
        x, y, r = c + math.cos(a) * rr, c + math.sin(a) * rr - S * 0.03, rnd.uniform(4, 10)
        e.ellipse((x - r, y - r, x + r, y + r), fill=rnd.choice([(255, 170, 50, 255), (255, 220, 120, 255)]))
    img.alpha_composite(clip(fire, inner))
    save(img, "art_phoenix")


def art_heartbow():
    """AERI: a glossy pink heart wrapped by a neon tube outline, a satin bow on top, sparkles"""
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    c = S / 2
    cy = c + S * 0.06
    r = S * 0.3
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).polygon(heart_pts(c, cy, r), fill=255)
    fillg = lin_grad((S, S), None, None, 90, [(0.0, (255, 196, 226)), (0.55, (255, 120, 190)), (1.0, (230, 60, 150))])
    img.paste(fillg, (0, 0), mask)
    d = ImageDraw.Draw(img)
    # glossy highlight
    hl = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(hl).ellipse((c - r * 0.62, cy - r * 0.55, c - r * 0.25, cy - r * 0.3), fill=(255, 255, 255, 110))
    img.alpha_composite(clip(hl.filter(ImageFilter.GaussianBlur(14)), mask))
    # neon tube outline, offset outward
    neon = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    nd = ImageDraw.Draw(neon)
    pts = heart_pts(c, cy, r * 1.12)
    nd.line(pts + [pts[0]], fill=(255, 60, 180, 255), width=34, joint="curve")
    nd.line(pts + [pts[0]], fill=(255, 220, 245, 255), width=12, joint="curve")
    neon = glow(neon, 30, 1.6)
    img.alpha_composite(neon)
    d = ImageDraw.Draw(img)
    # the bow: two rounded loops (tilted ellipses with a darker inner fold), two ribbon tails, a round knot
    bx, by = c, cy - r * 0.66
    bow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bow)

    def ell(cx2, cy2, rx, ry, ang, fill):
        pts = []
        for k in range(48):
            u = k / 48 * math.tau
            ex, ey = math.cos(u) * rx, math.sin(u) * ry
            pts.append((cx2 + ex * math.cos(ang) - ey * math.sin(ang), cy2 + ex * math.sin(ang) + ey * math.cos(ang)))
        bd.polygon(pts, fill=fill)
    for sd in (-1, 1):
        bd.polygon([(bx, by), (bx + sd * S * 0.05, by + S * 0.2), (bx + sd * S * 0.11, by + S * 0.18), (bx + sd * S * 0.02, by + S * 0.01)], fill=(255, 250, 255, 255))
        ell(bx + sd * S * 0.1, by - S * 0.03, S * 0.11, S * 0.065, sd * -0.35, (255, 250, 255, 255))
        ell(bx + sd * S * 0.085, by - S * 0.02, S * 0.06, S * 0.03, sd * -0.35, (226, 196, 246, 255))
    bd.ellipse((bx - S * 0.04, by - S * 0.045, bx + S * 0.04, by + S * 0.04), fill=(255, 236, 250, 255))
    bd.ellipse((bx - S * 0.02, by - S * 0.03, bx + S * 0.01, by - S * 0.005), fill=(255, 255, 255, 255))
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sh.paste(Image.new("RGBA", (S, S), (150, 40, 110, 160)), (0, 0), bow.getchannel("A"))
    img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(10)), (0, 12))
    img.alpha_composite(bow)
    d = ImageDraw.Draw(img)
    for x, y, rr in ((c + r * 1.05, cy - r * 0.9, 50), (c - r * 1.1, cy + r * 0.2, 36), (c + r * 0.7, cy + r * 0.95, 30)):
        d.polygon(star_pts(x, y, rr, 0.28, 4, 0), fill=(255, 255, 255, 255))
    save(img, "art_heartbow")


def art_laurel():
    """GILDED: a gold laurel wreath round a five-point star, on black enamel inside a polished gold ring"""
    img, inner = medallion(S, (214, 166, 60, 255), [(0.0, (30, 26, 22)), (1.0, (8, 7, 6))], (255, 226, 140, 255), 56)
    c = S / 2
    gold = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    m = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(m)
    R = S * 0.3
    for side in (-1, 1):
        # stem: an arc up each side
        stem = [(c + side * math.sin(t) * R, c + math.cos(t) * R) for t in np.linspace(0.35, 2.6, 40)]
        md.line(stem, fill=255, width=18)
        for i, t in enumerate(np.linspace(0.5, 2.55, 9)):
            px, py = c + side * math.sin(t) * R, c + math.cos(t) * R
            # tangent along the arc, leaves point outward-forward
            tx, ty = side * math.cos(t), -math.sin(t)
            for off in (1, -1):
                a = math.atan2(ty, tx) + off * 0.75
                ln = S * 0.075
                lx, ly = px + math.cos(a) * ln * 0.55, py + math.sin(a) * ln * 0.55
                leaf = []
                for k in range(20):
                    u = k / 19 * math.tau
                    ex, ey = math.cos(u) * ln * 0.55, math.sin(u) * ln * 0.2
                    leaf.append((lx + ex * math.cos(a) - ey * math.sin(a), ly + ex * math.sin(a) + ey * math.cos(a)))
                md.polygon(leaf, fill=255)
    md.polygon(star_pts(c, c, S * 0.15, 0.42), fill=255)
    goldg = lin_grad((S, S), None, None, 55, [(0.0, (255, 236, 160)), (0.45, (232, 182, 66)), (1.0, (140, 92, 24))])
    gold.paste(goldg, (0, 0), m)
    # bevel: a dark drop under it, a light rim on top
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sh.paste(Image.new("RGBA", (S, S), (0, 0, 0, 200)), (0, 0), m)
    sh = sh.filter(ImageFilter.GaussianBlur(8))
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    layer.alpha_composite(sh, (6, 10))
    layer.alpha_composite(gold)
    edge = m.filter(ImageFilter.FIND_EDGES).filter(ImageFilter.GaussianBlur(1.5))
    rim = Image.new("RGBA", (S, S), (90, 56, 10, 255))
    rim.putalpha(edge)
    layer.alpha_composite(rim)
    img.alpha_composite(clip(layer, inner))
    save(img, "art_laurel")


def art_skyline():
    """DAWN: the sun rising over a city skyline: a purple-to-orange sky, a striped sun, dark towers with a few lit windows"""
    img, inner = medallion(S, (255, 150, 60, 255), [(0.0, (60, 20, 80)), (1.0, (60, 20, 80))], (255, 210, 120, 255), 48)
    c = S / 2
    sky = lin_grad((S, S), None, None, 90, [(0.0, (40, 16, 86)), (0.4, (150, 40, 120)), (0.62, (255, 110, 70)), (0.75, (255, 190, 90)), (1.0, (255, 200, 110))])
    art = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    art.alpha_composite(sky)
    d = ImageDraw.Draw(art)
    # stars in the high sky
    rnd = random.Random(9)
    for _ in range(40):
        x, y, r = rnd.uniform(0, S), rnd.uniform(0, S * 0.35), rnd.uniform(3, 7)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 230, 255, 200))
    # the sun with retro cut bands in its lower half
    sr = S * 0.22
    sx, sy = c, S * 0.6
    sun = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sm = Image.new("L", (S, S), 0)
    ImageDraw.Draw(sm).ellipse((sx - sr, sy - sr, sx + sr, sy + sr), fill=255)
    smd = ImageDraw.Draw(sm)
    for k in range(6):
        y = sy + k * sr * 0.16
        smd.rectangle((0, y, S, y + sr * (0.02 + k * 0.012)), fill=0)
    sung = lin_grad((S, S), None, None, 90, [(0.0, (255, 240, 170)), (0.5, (255, 200, 90)), (0.7, (255, 120, 60)), (1.0, (255, 80, 110))])
    sun.paste(sung, (0, 0), sm)
    art.alpha_composite(glow(sun, 40, 1.2))
    d = ImageDraw.Draw(art)
    # skyline: towers of varied height, two shades for depth
    ground = S * 0.74
    for shade, seed, hmin, hmax in (((70, 24, 90, 255), 2, 0.08, 0.2), ((24, 8, 36, 255), 3, 0.06, 0.28)):
        r2 = random.Random(seed)
        x = 0
        while x < S:
            w = r2.uniform(S * 0.04, S * 0.09)
            h = r2.uniform(hmin, hmax) * S
            d.rectangle((x, ground - h, x + w, S), fill=shade)
            if shade[0] < 40:
                if r2.random() < 0.3:
                    d.rectangle((x + w * 0.45, ground - h - S * 0.05, x + w * 0.55, ground - h), fill=shade)
                for wy in np.arange(ground - h + S * 0.02, ground, S * 0.03):
                    for wx in np.arange(x + w * 0.18, x + w * 0.82, w * 0.25):
                        if r2.random() < 0.22:
                            d.rectangle((wx, wy, wx + w * 0.1, wy + S * 0.012), fill=(255, 190, 90, 255))
            x += w + r2.uniform(0, S * 0.01)
    # a water reflection band under the city
    d.rectangle((0, ground, S, S), fill=(24, 8, 36, 255))
    for k in range(10):
        y = ground + S * 0.02 + k * S * 0.02
        half = sr * (0.9 - k * 0.08)
        d.line((sx - half, y, sx + half, y), fill=(255, 150, 80, 220), width=8)
    img.alpha_composite(clip(art, inner))
    save(img, "art_skyline")


def art_koi():
    """KOI: an orange and white koi curling through indigo water rings, inside a pale ring"""
    img, inner = medallion(S, (230, 236, 248, 255), [(0.0, (36, 62, 140)), (1.0, (10, 18, 54))], (255, 140, 40, 255), 44)
    c = S / 2
    art = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(art)
    for k in range(5):
        rr = S * (0.12 + k * 0.07)
        d.ellipse((c - rr + S * 0.08, c - rr + S * 0.1, c + rr + S * 0.08, c + rr + S * 0.1), outline=(120, 150, 220, 90), width=8)
    # the spine: a long curve round the badge, head at the lower left, tail at the upper right
    N = 80
    spine = []
    for k in range(N):
        t = k / (N - 1)
        a = math.radians(215 - 250 * t)
        rr = S * (0.24 - 0.04 * math.sin(math.pi * t))
        spine.append((c + math.cos(a) * rr, c + math.sin(a) * rr * 0.95))
    # width: a rounded head, widest a quarter along, a slim tail stock
    width = []
    for k in range(N):
        t = k / (N - 1)
        head = min(1.0, t / 0.12) ** 0.5
        width.append(S * 0.075 * head * (1 - t) ** 0.9 + S * 0.008)

    def tangent(i):
        j2, i0 = min(i + 1, N - 1), max(i - 1, 0)
        dx, dy = spine[j2][0] - spine[i0][0], spine[j2][1] - spine[i0][1]
        n = math.hypot(dx, dy) or 1
        return dx / n, dy / n
    L, R = [], []
    for i, (x, y) in enumerate(spine):
        tx, ty = tangent(i)
        L.append((x - ty * width[i], y + tx * width[i]))
        R.append((x + ty * width[i], y - tx * width[i]))
    body = L + R[::-1]
    fins = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fins)
    # tail: two long flowing lobes
    tx, ty = tangent(N - 1)
    ta = math.atan2(ty, tx)
    ex, ey = spine[-1]
    for sd in (-1, 1):
        flame(fd, ex, ey, ta + sd * 0.45, S * 0.17, S * 0.05, (255, 140, 60, 220), curl=sd * 0.9)
        flame(fd, ex, ey, ta + sd * 0.45, S * 0.12, S * 0.025, (255, 220, 200, 200), curl=sd * 0.9)
    # pectoral fins (both sides) and a dorsal fin, flowing back
    for i, sd, ln in ((16, 1, 0.13), (16, -1, 0.13), (40, -1, 0.09)):
        x, y = spine[i]
        tx2, ty2 = tangent(i)
        a = math.atan2(ty2, tx2) + sd * 2.3
        flame(fd, x, y, a, S * ln, S * 0.035, (255, 236, 226, 210), curl=-sd * 0.8)
    art.alpha_composite(fins)
    d = ImageDraw.Draw(art)
    d.polygon(body, fill=(252, 248, 242, 255))
    bm = Image.new("L", (S, S), 0)
    ImageDraw.Draw(bm).polygon(body, fill=255)
    patch = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    pd = ImageDraw.Draw(patch)
    for i, rr, off in ((5, 0.05, 0.3), (24, 0.08, -0.2), (44, 0.06, 0.4), (60, 0.04, -0.3)):
        x, y = spine[i]
        tx2, ty2 = tangent(i)
        x, y = x - ty2 * width[i] * off, y + tx2 * width[i] * off
        pd.ellipse((x - S * rr, y - S * rr * 0.75, x + S * rr, y + S * rr * 0.75), fill=(255, 104, 26, 255))
    # a soft shade along one flank
    for i in range(0, N, 2):
        x, y = R[i]
        pd.ellipse((x - 20, y - 20, x + 20, y + 20), fill=(190, 200, 225, 120))
    art.alpha_composite(clip(patch.filter(ImageFilter.GaussianBlur(3)), bm))
    d = ImageDraw.Draw(art)
    for i in range(14, 64, 5):
        x, y = spine[i]
        d.arc((x - 16, y - 16, x + 16, y + 16), 200, 340, fill=(210, 140, 90, 150), width=4)
    hx, hy = spine[3]
    tx2, ty2 = tangent(3)
    d.ellipse((hx - ty2 * 26 - 12, hy + tx2 * 26 - 12, hx - ty2 * 26 + 12, hy + tx2 * 26 + 12), fill=(20, 20, 30, 255))
    # bubbles
    for x, y, r in ((c + S * 0.05, c - S * 0.05, 22), (c + S * 0.09, c - S * 0.12, 15), (c + S * 0.03, c - S * 0.16, 10)):
        d.ellipse((x - r, y - r, x + r, y + r), outline=(230, 240, 255, 220), width=6)
    img.alpha_composite(clip(glow(art, 6, 0.6), inner))
    save(img, "art_koi")


if __name__ == "__main__":
    which = sys.argv[2].split(",") if len(sys.argv) > 2 else None
    for fn in (crimson, aeri, art_hazard, art_phoenix, art_heartbow, art_laurel, art_skyline, art_koi):
        if which is None or fn.__name__ in which:
            fn()
