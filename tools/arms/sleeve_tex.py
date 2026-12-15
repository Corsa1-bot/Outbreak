# The army-green sleeve (user 2026-12-19): the cloth's height field, shared by the mesh (sleeve_mesh.py) and its textures.
#   python sleeve_tex.py  -> out/sleeve_color.png, out/sleeve_normal.png, out/sleeve_rough.png
# u = round the arm (0..1), v = along it from the hem at the glove (0) towards the elbow; 1 = LEN studs. From HEM to 1 the
# folds repeat, so a long arm runs on without a break.
import os, numpy as np
LEN, PERIM, HEM = 1.92, 0.96, 0.1
TAU = 2 * np.pi
# a fold family: (rounds u, repeats along v, phase, height, sharpness, warp)
FOLDS = [(1, 3, .3, .55, 1.6, .9), (-1, 4, 2.1, .45, 1.8, 1.1), (2, 5, 4.0, .28, 2.2, 1.3), (-2, 3, 1.2, .30, 2.0, .8), (0, 7, 5.1, .22, 2.4, 1.5), (3, 8, .7, .12, 2.5, 1.2)]


def folds(u, v):
    """0..1, sharp-topped creases running across the arm, fading out under the watch and the hem"""
    p = (v - HEM) / (1 - HEM); h = 0
    w1 = np.sin(TAU * (u + 2 * p) + 1.3) + .6 * np.sin(TAU * (2 * u - p) + 4.4)
    w2 = np.sin(TAU * (u - p) + 3.0) + .5 * np.sin(TAU * (3 * u + 2 * p) + .4)
    for k, (m, n, ph, a, s, w) in enumerate(FOLDS):
        x = np.sin(TAU * (m * u + n * p) + ph + w * (w1 if k % 2 else w2))
        gate = .5 + .5 * np.sin(TAU * ((k % 3) * u + (k % 2 + 1) * p) + k * 1.9)      # every fold starts and dies somewhere
        h = h + a * (1 - np.abs(x)) ** s * (.25 + .75 * gate)
    return h / 1.35


def calm(v):                       # flat where the watch sits (v < .14), full folds from .26 on
    t = np.clip((v - .13) / .14, 0, 1); return t * t * (3 - 2 * t)


def noise(n, size, seed):
    """tileable value noise"""
    r = np.random.default_rng(seed).random((n[0], n[1]))
    y = np.linspace(0, n[0], size[0], endpoint=False); x = np.linspace(0, n[1], size[1], endpoint=False)
    yi, xi = y.astype(int), x.astype(int); fy, fx = y - yi, x - xi; fy = (fy * fy * (3 - 2 * fy))[:, None]; fx = (fx * fx * (3 - 2 * fx))[None]
    g = lambda a, b: r[np.ix_((yi + a) % n[0], (xi + b) % n[1])]
    return (g(0, 0) * (1 - fx) + g(0, 1) * fx) * (1 - fy) + (g(1, 0) * (1 - fx) + g(1, 1) * fx) * fy


def blur(a, r):
    for ax in (0, 1):
        for _ in range(2):
            p = np.concatenate([np.take(a, range(-r, 0), ax), a, np.take(a, range(r + 1), ax)], ax); c = np.cumsum(p, ax)
            a = (np.take(c, range(2 * r, 2 * r + a.shape[ax]), ax) - np.take(c, range(0, a.shape[ax]), ax)) / (2 * r)
    return a


def main():
    from PIL import Image
    W, H = 1024, 2048; u, v = np.meshgrid((np.arange(W) + .5) / W, (np.arange(H) + .5) / H)
    big = folds(u, v) * calm(v); st = W / PERIM                                    # pixels per stud
    X, Y = np.meshgrid(np.arange(W), np.arange(H))
    tw = np.sin(TAU * (X + Y) / 8) * .5 + .25 * np.sin(TAU * (X - Y) / 4)                     # twill
    rip = np.maximum(np.exp(-((X % 32) - 16) ** 2 / 3.), np.exp(-((Y % 32) - 16) ** 2 / 3.))   # ripstop grid
    fine = np.zeros_like(u); stitch = np.zeros_like(u); dark = np.zeros_like(u)
    def line(pos, width, axis, depth):
        d = np.abs((u if axis == 'u' else v) - pos) * (W if axis == 'u' else H); return np.exp(-(d / width) ** 2) * depth
    def sew(pos, axis):
        d = np.abs((u if axis == 'u' else v) - pos) * (W if axis == 'u' else H); run = Y if axis == 'u' else X
        return (d < 2.2) * ((run % 12) < 8) * np.sqrt(np.clip(1 - (d / 2.2) ** 2, 0, 1)) * .8
    # the hem: a doubled band with two rows of stitching; the felled seam under the arm; a buttoned cuff tab's edge
    hem = np.clip((.036 - v) * 90, 0, 1); fine += hem * 2.4; dark += line(.0385, 5, 'v', .5)
    for p in (.008, .030): stitch = np.maximum(stitch, sew(p, 'v')); dark += line(p, 6, 'v', .12)
    seam = np.clip(1 - np.abs(u - .75) * W / 15, 0, 1); fine += np.minimum(seam * 3, 1) * 2.0; dark += line(.75 + 17 / W, 4, 'u', .4) + line(.75 - 17 / W, 4, 'u', .25)
    for p in (.75 - 9 / W, .75 + 9 / W): stitch = np.maximum(stitch, sew(p, 'u'))
    pucker = (np.exp(-np.abs(u - .75) * 26) * np.sin(TAU * Y / 48) + np.exp(-np.abs(v - .035) * 55) * np.sin(TAU * X / 42))        # cloth gathered by the thread
    fine += stitch * 2.2 + pucker * .9 + tw * .32 + rip * .45
    hgt = big * 34 + fine                                                          # in pixels
    cav = np.clip((big - blur(big, 26)) * 2.2, -1, 1) + np.clip((big - blur(big, 70)) * 1.1, -1, 1)
    n1 = noise((16, 8), (H, W), 3) * .5 + noise((48, 24), (H, W), 4) * .3 + noise((160, 80), (H, W), 5) * .2
    val = 1 + .20 * cav - .34 * np.clip(-cav, 0, 1) + .05 * tw + .05 * rip - dark * .5 + .16 * (n1 - .5)
    wear = np.clip(cav - .42, 0, 1) * (noise((90, 45), (H, W), 6) > .42) * .5 + hem * .12                            # rubbed pale on the fold tops
    grime = np.clip(noise((10, 5), (H, W), 7) * 1.5 - .75, 0, 1) * .34
    base = np.array([92, 100, 62.]); pale = np.array([146, 148, 112.]); dirt = np.array([62, 56, 40.]); thread = np.array([128, 130, 92.])
    c = base[None, None] * val[..., None]; c += (pale - c) * np.clip(wear, 0, .5)[..., None]; c += (dirt - c) * grime[..., None]
    c = c * (1 - stitch[..., None]) + thread * (.75 + .25 * stitch[..., None]) * stitch[..., None]
    os.makedirs('out', exist_ok=True); Image.fromarray(np.clip(c, 0, 255).astype('uint8')).save('out/sleeve_color.png')
    s = big * 10 + fine * .85                                                       # the mesh carries the big folds: the map adds to them
    dx = (np.roll(s, -1, 1) - np.roll(s, 1, 1)) / 2; dy = (np.roll(s, -1, 0) - np.roll(s, 1, 0)) / 2; dy[0] = dy[-1] = 0
    # image rows run from the hem (v 0) down; the mesh maps v so that the top row is the hem (GL green = up the image)
    n = np.stack([-dx, dy, np.ones_like(dx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * .5 + .5) * 255).astype('uint8')).save('out/sleeve_normal.png')
    r = np.clip(.86 - .10 * np.clip(cav, 0, 1) - .06 * stitch + .05 * (n1 - .5), 0, 1); Image.fromarray(np.stack([np.ones_like(r) * 255, r * 255, r * 0], -1).astype('uint8')).save('out/sleeve_rough.png')


if __name__ == '__main__': main()
