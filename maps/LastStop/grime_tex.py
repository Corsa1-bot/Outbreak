# Floor dirt as soft alpha textures (user 2026-11-25: shop + diner floors grimier, alley + back lot grass). python grime_tex.py -> out/grime/*.png
# Every image is one floor seen from above: left = -X, top = -Z, so Build/Remodel can lay it on a flat sheet (Decal, Top face).
import numpy as np, math, os, random
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out', 'grime'); os.makedirs(OUT, exist_ok=True)


def fbm(w, h, cell, seed, octaves=5):
    rs = np.random.RandomState(seed); out = np.zeros((h, w)); amp, tot = 1.0, 0
    for o in range(octaves):
        c = max(2, cell / 2 ** o); gw, gh = int(w / c) + 3, int(h / c) + 3
        g = Image.fromarray((rs.rand(gh, gw) * 255).astype('uint8')).resize((int(gw * c), int(gh * c)), Image.BICUBIC)
        out += amp * np.asarray(g, float)[:h, :w] / 255; tot += amp; amp *= .55
    return out / tot


def smooth(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0, 1); return t * t * (3 - 2 * t)


class Sheet:
    def __init__(s, x0, x1, z0, z1, W, H, seed):
        s.r = (x0, x1, z0, z1); s.W, s.H, s.seed = W, H, seed; s.rng = random.Random(seed); s.px = W / (x1 - x0); s.pz = H / (z1 - z0)
        s.X, s.Z = np.meshgrid(x0 + (np.arange(W) + .5) / s.px, z0 + (np.arange(H) + .5) / s.pz)
        s.rgb = np.zeros((H, W, 3)); s.a = np.zeros((H, W)); s.k = 0

    def noise(s, studs, octaves=5):
        s.k += 1; return fbm(s.W, s.H, studs * s.px, s.seed * 100 + s.k, octaves)

    def put(s, mask, col, var=14):
        """layer a colour over what is there (premultiplied over)"""
        m = np.clip(mask, 0, 1); n = (s.noise(.5, 3) - .5) * 2 * var; c = np.array(col, float)[None, None] + n[..., None]
        a = m + s.a * (1 - m); s.rgb = np.where(a[..., None] > 1e-4, (c * m[..., None] + s.rgb * (s.a * (1 - m))[..., None]) / np.maximum(a, 1e-4)[..., None], s.rgb); s.a = a

    def seg_dist(s, pts):
        d = np.full((s.H, s.W), 1e9)
        for (ax, az), (bx, bz) in zip(pts, pts[1:]):
            dx, dz = bx - ax, bz - az; t = np.clip(((s.X - ax) * dx + (s.Z - az) * dz) / (dx * dx + dz * dz), 0, 1); d = np.minimum(d, np.hypot(s.X - ax - dx * t, s.Z - az - dz * t))
        return d

    def rect_dist(s, r): return np.hypot(np.maximum(np.maximum(r[0] - s.X, s.X - r[1]), 0), np.maximum(np.maximum(r[2] - s.Z, s.Z - r[3]), 0))

    def edge_dist(s, r): return np.minimum(np.minimum(s.X - r[0], r[1] - s.X), np.minimum(s.Z - r[2], r[3] - s.Z))

    def lane(s, pts, w, strength, col):
        d = s.seg_dist(pts) + (s.noise(3) - .5) * w * 1.5; m = smooth(-d, -w, -w * .15) * (.35 + .65 * smooth(s.noise(1.6), .38, .66)); s.put(m * strength, col)

    def draw(s, fn, blur):
        im = Image.new('L', (s.W * 2, s.H * 2)); fn(ImageDraw.Draw(im), lambda x, z: ((x - s.r[0]) * s.px * 2, (z - s.r[2]) * s.pz * 2)); im = im.resize((s.W, s.H), Image.LANCZOS)
        return np.asarray(im.filter(ImageFilter.GaussianBlur(blur)), float) / 255

    def stain(s, x, z, r, strength, col, ring=0.0):
        d = np.hypot(s.X - x, (s.Z - z) * s.rng.uniform(.8, 1.3)) / r + (s.noise(r * .9, 4) - .5) * .9; m = smooth(-d, -1.0, -.72) * .7
        if ring: m = m * .45 + smooth(-np.abs(d - .86), -.16, -.02) * ring
        s.put(m * strength, col, 8)

    def steps(s, pts, gap, col, strength):
        """boot prints along a path, fading"""
        L = [];
        for (ax, az), (bx, bz) in zip(pts, pts[1:]):
            n = int(math.hypot(bx - ax, bz - az) / gap); L += [(ax + (bx - ax) * k / n, az + (bz - az) * k / n, math.atan2(bz - az, bx - ax)) for k in range(n)]
        def fn(d, P):
            for i, (x, z, a) in enumerate(L):
                sd = .32 if i % 2 else -.32; x, z = x - math.sin(a) * sd, z + math.cos(a) * sd; a += s.rng.uniform(-.2, .2); v = int(255 * (1 - i / len(L) * .75))
                for off, rl, rw in ((.16, .3, .17), (-.3, .16, .14)):
                    c = (x + math.cos(a) * off, z + math.sin(a) * off); q = []
                    for k in range(14):
                        t = k * math.tau / 14; lx, lz = math.cos(t) * rl, math.sin(t) * rw; q.append(P(c[0] + lx * math.cos(a) - lz * math.sin(a), c[1] + lx * math.sin(a) + lz * math.cos(a)))
                    d.polygon(q, fill=v)
        s.put(s.draw(fn, 1.0) * strength * (.35 + .65 * smooth(s.noise(.35, 3), .35, .6)), col, 6)

    def scratches(s, n, col, strength, rects=()):
        def fn(d, P):
            for _ in range(n):
                x, z, a, L = s.rng.uniform(s.r[0], s.r[1]), s.rng.uniform(s.r[2], s.r[3]), s.rng.uniform(0, math.tau), s.rng.uniform(.4, 3.2); c = s.rng.uniform(-.5, .5); q = []
                for k in range(8): t = k / 7; q.append(P(x + math.cos(a + c * t) * L * t, z + math.sin(a + c * t) * L * t))
                d.line(q, fill=s.rng.randrange(60, 220), width=s.rng.choice((1, 2, 2, 4)))
        s.put(s.draw(fn, .6) * strength, col, 4)

    def specks(s, n, col, strength):
        def fn(d, P):
            for _ in range(n):
                x, z, r = s.rng.uniform(s.r[0], s.r[1]), s.rng.uniform(s.r[2], s.r[3]), s.rng.choice((.03, .04, .06, .1)); p = P(x, z); d.ellipse((p[0] - r * s.px * 2, p[1] - r * s.pz * 2, p[0] + r * s.px * 2, p[1] + r * s.pz * 2), fill=s.rng.randrange(90, 255))
        s.put(s.draw(fn, .5) * strength, col, 4)

    def save(s, name, fade=None):
        a = s.a if fade is None else s.a * smooth(s.edge_dist(s.r), 0, fade)
        Image.fromarray(np.dstack([np.clip(s.rgb, 0, 255), np.clip(a * 255, 0, 255)]).astype('uint8'), 'RGBA').save(os.path.join(OUT, name + '.png'))
        back = Image.open(os.path.join(OUT, name + '.png')); bg = Image.new('RGBA', back.size, (116, 128, 112, 255)); bg.alpha_composite(back); bg.convert('RGB').save(os.path.join(OUT, name + '_pv.jpg'), quality=88)


def floor(name, r, size, seed, furniture, lanes, steps, stains, dirt, film, rings, amt=.4):
    """amt scales everything (user 2026-11-25: the first pass at 1.0 was far too dirty)"""
    s = Sheet(*r, *size, seed)
    s.put((.06 + .14 * smooth(s.noise(7), .45, .75)) * (.6 + .4 * s.noise(1.2)), film)                      # old grey film all over, patchy
    ed = s.edge_dist(r) + (s.noise(2.2) - .5) * 2.4
    for f in furniture: ed = np.minimum(ed, s.rect_dist(f) * 1.25 + (s.noise(1.6) - .5) * 1.4)
    s.put(smooth(-ed, -1.1, .2) * .6 * amt / .4 * .55 * (.5 + .5 * smooth(s.noise(.9), .3, .62)), dirt)                       # dirt gathers where nobody walks
    for pts, w, k in lanes: s.lane(pts, w, k * amt, dirt)
    for x, z, q, k, col, ring in stains[:2]: s.stain(x, z, q * .8, k * .6, col, 0)
    for _ in range(rings // 5):
        x, z = s.rng.uniform(r[0] + 1, r[1] - 1), s.rng.uniform(r[2] + 1, r[3] - 1); s.stain(x, z, s.rng.uniform(.35, 1.3), s.rng.uniform(.2, .4), [c * s.rng.uniform(.7, 1.2) for c in dirt], 0)
    for pts, k in steps: s.steps(pts, .95, [c * .8 for c in dirt], k * amt)
    s.scratches(30, (40, 34, 28), .35); s.specks(120, (58, 48, 38), .35)
    s.save(name)


def ground(name, r, size, seed, paths, puddles, fade):
    """trodden earth over grass: soft-edged paths with stones, puddles, dead grass round them"""
    s = Sheet(*r, *size, seed)
    s.put(.4 * smooth(s.noise(5), .56, .76), (112, 102, 58), 10)                                               # dry patches
    s.put(.3 * smooth(s.noise(4), .6, .8), (46, 66, 34), 8)                                              # lush dark ones
    d = np.full((s.H, s.W), 1e9)
    for pts, w in paths: d = np.minimum(d, s.seg_dist(pts) / w)
    d += (s.noise(1.8) - .5) * 1.3 + (s.noise(.5, 3) - .5) * .5
    s.put(smooth(-d, -1.15, -.35) * .9, (104, 84, 62), 16); s.put(smooth(-d, -.6, .0) * .45, (80, 64, 48), 10)
    for x, z, q in puddles: s.stain(x, z, q, .8, (62, 54, 46), .35)
    s.put(smooth(-d, -.9, -.3) * smooth(s.noise(.16, 2), .7, .8) * .3, (136, 124, 106), 8)                      # gravel
    s.specks(160, (70, 60, 46), .4)
    s.save(name, fade)


if __name__ == '__main__':
    DIRT, FILM, GREASE = (92, 74, 52), (88, 82, 66), (96, 80, 48)
    floor('shop', (-24.5, 24.5, 8.5, 47.5), (1024, 816), 3,
          [(-19, -15, 25.5, 36.5), (-9, -5.2, 25.6, 36.4), (-5.5, -1.6, 31, 36.4), (-17.6, -.6, 44, 47.6), (14, 17, 14.8, 24.2), (23.4, 25, 14, 25), (-.8, 5.6, 45.2, 47.6), (22.4, 25, 40, 48)],
          [([(0, 9), (1, 18), (3, 24), (9, 31), (15, 40), (17, 47)], 2.2, .85), ([(-24, 20), (-16, 20.5), (-8, 20), (1, 19)], 2.0, .8), ([(-12, 22), (-12, 31), (-12, 40)], 1.6, .7), ([(3, 24), (12, 24.5), (19, 27), (20, 19), (19.5, 12)], 1.5, .65), ([(-12, 40), (0, 41), (10, 40), (15, 40)], 1.6, .7), ([(-16, 9.5), (-10, 14), (1, 18)], 1.4, .6)],
          [([(17, 47), (14, 39), (7, 30), (2, 22), (0, 12)], .6), ([(-24, 20), (-13, 21), (-12, 33), (-6, 40)], .5)],
          [(-9.5, 41.0, 3.0, .85, (67, 70, 67), .8), (12, 12.5, 2.0, .8, (56, 50, 43), .5), (-20, 38, 2.2, .8, (73, 63, 50), .4), (6, 36, 1.8, .75, (67, 56, 46), 0), (-3, 27, 2.4, .6, (84, 53, 43), 0)], DIRT, FILM, 34)
    floor('diner', (40.5, 79.5, -39.5, -6.5), (1024, 864), 8,
          [(67.4, 80, -18.6, -6), (40, 67.4, -9.8, -6), (44, 66, -14.6, -10.2), (44.6, 49.8, -40, -31.5), (57.4, 62.6, -40, -31.5)],
          [([(41, -24), (48, -24.5), (58, -23), (70, -27), (79, -30)], 2.2, .85), ([(54, -24), (54, -30), (54, -38)], 1.7, .7), ([(58, -23), (61, -18.5), (66, -16.5), (67, -12)], 1.6, .75), ([(44, -24), (43, -16), (43, -11)], 1.6, .7), ([(70, -27), (71, -34), (68, -38.5)], 1.7, .7), ([(52, -38), (56, -33), (58, -24)], 1.4, .6)],
          [([(41, -24), (52, -24), (60, -22), (66, -17)], .6), ([(68, -38), (70, -30), (78, -30)], .5)],
          [(64, -27, 2.0, .8, (104, 53, 39), .4), (47, -20, 2.4, .75, (77, 60, 39), .7), (75, -22, 1.8, .8, (60, 53, 46), .5), (52, -17, 2.6, .8, GREASE, 0), (62, -17, 2.2, .75, GREASE, .4)], DIRT, (90, 82, 64), 30)
    lot = [([(17, 48.6), (18.5, 53), (24, 57.5), (36, 60.5), (48, 63.5), (60, 65)], 2.2), ([(18.5, 53), (8, 57.5), (-8, 58), (-27, 59)], 1.8), ([(29, 48.4), (28.6, 53.5), (25, 57.5)], 1.7), ([(-1, 70), (1, 64), (6, 58.5)], 1.5), ([(29, 70), (29.6, 64), (32, 60)], 1.5), ([(52, 48), (52, 56), (46, 62)], 1.3)]
    ground('lot', (-27.6, 60.4, 48.55, 70.2), (2048, 504), 4, lot, [(8, 57, 1.8), (-12, 58.4, 1.5), (2, 64, 1.2), (22, 56, 1.9), (41, 61.8, 2.0), (30, 64, 1.2), (52, 56, 1.4)], 0)
    im = Image.open(os.path.join(OUT, 'lot.png'))                              # one picture, two sheets: no seam
    im.crop((0, 0, 1024, 504)).save(os.path.join(OUT, 'lot_w.png')); im.crop((1024, 0, 2048, 504)).save(os.path.join(OUT, 'lot_e.png'))
    ground('alley', (25.55, 32.45, 6.2, 48.6), (256, 1024), 11, [([(29, 5), (28.4, 16), (29.6, 26), (28.6, 36), (29, 50)], 1.5)], [(28.8, 31, 1.3), (29.2, 13, 1.0), (29.6, 43, 1.1)], 0)
