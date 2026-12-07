"""Vault Cell VFX textures (World/VaultCellFX). Grayscale on black: used additively (Beam / particle LightEmission 1)
and as ForceField-material patterns on the Blender meshes (black = see-through there). Tileable along U.

    python tools/fx/vault_tex.py <out_dir>

energy_streaks.png 512x256  flowing energy: thin bright filaments + soft bands, wraps in U and V (coil, seam ring)
shock_band.png     512x128  a ring's cross-section: hot leading edge at the top (V=0 -> outer rim) fading inward,
                            broken along U so the ring reads as torn energy, not a disc
Element themes (World/VaultCellFX THEMES; each element's coil / seam / floor ring uses its own pattern):
ice_frost.png      512x256  hexagonal frost: straight crystal spines at 0/60/120 deg with side branches + glints, wraps in U
fire_flow.png      512x256  flame tongues licking from V=1 up to V=0 (domain-warped noise), wraps in U
metal_flux.png     512x256  magnetic flux: thin field lines along U carrying bright dashes, faint plate seams
frost_floor.png    512x128  frost ring band (outer rim V=0): crystal fringe at the rim fading in, wraps in U
snowflake.png      256x256  six-arm ice crystal sprite (additive)
shard.png          128x128  RGBA metal flake: dark steel body, bright bevel edge (lit, not additive)
floor_<theme>.png  512x512  RGBA floor discs (white + alpha, tinted in code, shown on a SurfaceGui: LightInfluence 0 so
                            they glow, alpha-blended, ImageLabel.Rotation spins them). Polar remaps of the bands above:
                            ice = frost over the whole disc + a crystal fringe at the rim, electric = a static annulus,
                            fire = a scorch ring of flame licks pointing out, metal = concentric flux rings
"""
import sys, os
import numpy as np
from PIL import Image, ImageFilter

rng = np.random.default_rng(7)


def tile_noise(w, h, fx, fy, octaves=4):
    """Periodic value noise from summed random-phase sines (tileable in both axes)."""
    u = np.linspace(0, 2 * np.pi, w, endpoint=False)[None, :]
    v = np.linspace(0, 2 * np.pi, h, endpoint=False)[:, None]
    out = np.zeros((h, w))
    amp = 1.0
    for o in range(octaves):
        for _ in range(4):
            kx = int(rng.integers(1, fx * 2 ** o + 1))
            ky = int(rng.integers(0, fy * 2 ** o + 1))
            out += amp * np.sin(kx * u + ky * v + rng.uniform(0, 2 * np.pi))
        amp *= 0.55
    out -= out.min()
    return out / out.max()


def save(arr, path):
    img = Image.fromarray(np.clip(arr * 255, 0, 255).astype(np.uint8), "L").convert("RGB")
    img.save(path)
    print("wrote", path, img.size)


def energy_streaks(path):
    w, h = 512, 256
    warp = tile_noise(w, h, 2, 1, 3)
    v = np.linspace(0, 1, h, endpoint=False)[:, None]
    img = np.zeros((h, w))
    # filaments: thin ridges of a warped sine across V, each its own frequency / phase, broken along U
    for k, (freq, width, gain) in enumerate([(3, 0.035, 1.0), (5, 0.025, 0.8), (7, 0.018, 0.65), (2, 0.06, 0.45)]):
        phase = rng.uniform(0, 1)
        ridge = np.abs(np.sin(np.pi * (v * freq + phase + warp * (0.9 + 0.3 * k))))
        line = np.exp(-((ridge) ** 2) / (2 * width ** 2))
        breakup = tile_noise(w, h, 3 + k, 1, 2)
        img += gain * line * np.clip((breakup - 0.35) * 2.2, 0, 1)
    # soft body glow under the filaments
    body = tile_noise(w, h, 2, 1, 2)
    img += 0.22 * np.clip(body - 0.3, 0, 1)
    img = img / img.max()
    img = np.clip(img * 1.7, 0, 1) ** 0.85
    pil = Image.fromarray((img * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(0.8))
    save(np.asarray(pil) / 255.0, path)


def shock_band(path):
    # 1024x256 + a soft blur: the 512x128 band read as stepped / pixel edges on a 15-stud floor ring (review B1)
    w, h = 1024, 256
    v = np.linspace(0, 1, h)[:, None]  # 0 = outer rim (leading edge), 1 = inner
    edge = np.exp(-((v - 0.1) ** 2) / (2 * 0.05 ** 2))
    trail = np.exp(-v * 3.0) * 0.55
    tear = tile_noise(w, 1, 6, 0, 3)[0][None, :]
    tear2 = tile_noise(w, 1, 12, 0, 2)[0][None, :]
    body = (edge + trail) * (0.35 + 0.65 * np.clip(tear * 1.1, 0, 1)) * (0.7 + 0.3 * tear2)
    body *= np.clip(1 - v * 1.05, 0, 1) * np.clip(v / 0.04, 0, 1)
    body = body / body.max()
    pil = Image.fromarray((body * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(2.5))
    save(np.asarray(pil) / 255.0, path)


def _wrap_line(img, x0, y0, x1, y1, val, width):
    """anti-aliased line on a U-wrapping canvas (drawn at x and x +- w)."""
    h, w = img.shape
    n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 2
    xs = np.linspace(x0, x1, n)
    ys = np.linspace(y0, y1, n)
    r = int(np.ceil(width * 2.5))
    for x, y in zip(xs, ys):
        iy0, iy1 = max(int(y) - r, 0), min(int(y) + r + 1, h)
        if iy0 >= iy1:
            continue
        for ix in range(int(x) - r, int(x) + r + 1):
            dx = ix - x
            yy = np.arange(iy0, iy1)
            d2 = dx * dx + (yy - y) ** 2
            v = val * np.exp(-d2 / (2 * width * width))
            col = ix % w
            img[iy0:iy1, col] = np.maximum(img[iy0:iy1, col], v)


def ice_frost(path):
    w, h = 512, 256
    img = np.zeros((h, w))
    for _ in range(46):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        ang = rng.choice([0, 60, 120]) + rng.uniform(-6, 6)
        length = rng.uniform(30, 110)
        a = np.radians(ang)
        dx, dy = np.cos(a) * length / 2, np.sin(a) * length / 2
        _wrap_line(img, x - dx, y - dy, x + dx, y + dy, rng.uniform(0.6, 1.0), rng.uniform(0.7, 1.3))
        # side branches at 60 deg, getting shorter toward the tips
        for t in np.linspace(-0.4, 0.4, 5):
            bx, by = x + dx * 2 * t, y + dy * 2 * t
            bl = length * 0.28 * (1 - abs(t) * 1.6) * rng.uniform(0.6, 1.1)
            for side in (-1, 1):
                b = a + side * np.radians(60)
                _wrap_line(img, bx, by, bx + np.cos(b) * bl, by + np.sin(b) * bl, rng.uniform(0.35, 0.7), 0.6)
    haze = tile_noise(w, h, 3, 2, 3)
    img = np.clip(img + 0.12 * np.clip(haze - 0.4, 0, 1) * 2, 0, 1)
    for _ in range(14):  # glints
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        _wrap_line(img, x - 2.5, y, x + 2.5, y, 0.9, 0.5)
        _wrap_line(img, x, y - 2.5, x, y + 2.5, 0.9, 0.5)
    save(img, path)


def fire_flow(path):
    w, h = 512, 256
    v = np.linspace(0, 1, h, endpoint=False)[:, None]  # 0 = tips, 1 = base
    warp = tile_noise(w, h, 3, 2, 4)
    detail = tile_noise(w, h, 7, 4, 3)
    tongues = tile_noise(w, 1, 9, 0, 3)[0][None, :]
    height = 0.25 + 0.65 * tongues  # how far each tongue reaches toward v=0
    reach = (v - (1 - height) + 0.18 * (warp - 0.5)) / np.maximum(height, 0.05)
    body = np.clip(reach, 0, 1) ** 0.8
    img = body * (0.55 + 0.45 * detail)
    img *= np.clip((v - 0.02) * 6, 0, 1)
    img *= 1 - 0.55 * np.clip((v - 0.55) / 0.45, 0, 1)  # the base thins out: tongues, not a solid block
    img = np.clip(img * 1.4, 0, 1)
    pil = Image.fromarray((img * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(1.2))
    save(np.asarray(pil) / 255.0, path)


def metal_flux(path):
    w, h = 512, 256
    img = np.zeros((h, w))
    u = np.linspace(0, 1, w, endpoint=False)[None, :]
    for i, y in enumerate(np.linspace(14, h - 14, 9)):
        wob = 3 * np.sin(2 * np.pi * (u * rng.integers(1, 3) + rng.uniform(0, 1)))
        yy = np.arange(h)[:, None]
        line = np.exp(-((yy - (y + wob)) ** 2) / (2 * 1.1 ** 2))
        k = int(rng.integers(3, 7))
        dash = np.clip(np.sin(2 * np.pi * (u * k + rng.uniform(0, 1))) * 3 - 1.6, 0, 1)
        img += line * (0.25 + 0.75 * dash)
    seams = np.zeros((h, w))
    for x in np.linspace(0, w, 8, endpoint=False):
        seams[:, int(x)] = 0.18
    img = np.clip(img + seams, 0, 1)
    pil = Image.fromarray((img * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(0.7))
    save(np.asarray(pil) / 255.0, path)


def frost_floor(path):
    w, h = 512, 128
    img = np.zeros((h, w))
    for _ in range(70):  # crystal fringe growing in from the rim
        x = rng.uniform(0, w)
        length = rng.uniform(25, 90)
        a = np.radians(90 + rng.uniform(-35, 35))
        _wrap_line(img, x, 2, x + np.cos(a) * length, 2 + np.sin(a) * length, rng.uniform(0.6, 1), 0.9)
        for t in (0.35, 0.6):
            bx, by = x + np.cos(a) * length * t, 2 + np.sin(a) * length * t
            for side in (-1, 1):
                b = a + side * np.radians(55)
                bl = length * 0.25
                _wrap_line(img, bx, by, bx + np.cos(b) * bl, by + np.sin(b) * bl, 0.5, 0.6)
    v = np.linspace(0, 1, h)[:, None]
    frost = tile_noise(w, h, 6, 2, 3)
    img = np.clip(img + 0.35 * np.exp(-v * 4) * frost + 0.5 * np.exp(-((v - 0.02) ** 2) / 0.0006), 0, 1)
    img *= np.clip(1 - v * 1.1, 0, 1)
    save(img, path)


def snowflake(path):
    n = 256
    img = np.zeros((n, n))
    c = n / 2
    for arm in range(6):
        a = np.radians(arm * 60 + 90)
        L = 108
        _wrap_line(img, c, c, c + np.cos(a) * L, c + np.sin(a) * L, 1.0, 2.0)
        for t, bl in ((0.35, 34), (0.6, 28), (0.82, 16)):
            bx, by = c + np.cos(a) * L * t, c + np.sin(a) * L * t
            for side in (-1, 1):
                b = a + side * np.radians(60)
                _wrap_line(img, bx, by, bx + np.cos(b) * bl, by + np.sin(b) * bl, 0.85, 1.5)
    yy, xx = np.mgrid[0:n, 0:n]
    r = np.hypot(xx - c, yy - c) / c
    img = np.clip(img + 0.35 * np.exp(-r * 5), 0, 1) * np.clip((1 - r) * 3, 0, 1)
    pil = Image.fromarray((img * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(0.8))
    save(np.asarray(pil) / 255.0, path)


def shard(path):
    from PIL import ImageDraw
    n = 128
    pts = [(64 + 52 * np.cos(a) * rr, 64 + 30 * np.sin(a) * rr) for a, rr in
           zip(np.linspace(0, 2 * np.pi, 7, endpoint=False) + 0.3, (1, 0.6, 0.95, 0.7, 1, 0.55, 0.85))]
    mask = Image.new("L", (n, n), 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    edge = Image.new("L", (n, n), 0)
    ImageDraw.Draw(edge).line(pts + [pts[0]], fill=255, width=4)
    yy, xx = np.mgrid[0:n, 0:n]
    shade = 0.35 + 0.35 * (xx / n) + 0.15 * np.sin(yy / 6.0)
    rgb = np.clip(shade * 255, 0, 255)
    e = np.asarray(edge) / 255.0
    rgb = np.clip(rgb * (1 - e) + 250 * e, 0, 255).astype(np.uint8)
    out = np.dstack([rgb, rgb, np.clip(rgb * 1.05, 0, 255).astype(np.uint8), np.asarray(mask)])
    Image.fromarray(out, "RGBA").save(path)
    print("wrote", path, (n, n))


def polar_disc(path, src, tiles, inner, outer, gain=1.0, fringe=None, fill=0.0, soft=False, ragged=0.0):
    """src (grey HxW, tileable in U) wrapped round a disc: U = angle (x tiles), V = 0 at the outer rim -> 1 at inner."""
    n = 512
    sh, sw = src.shape
    yy, xx = np.mgrid[0:n, 0:n]
    c = (n - 1) / 2
    r = np.hypot(xx - c, yy - c) / c
    th = (np.arctan2(yy - c, xx - c) / (2 * np.pi)) % 1.0
    v = np.clip((outer - r) / max(outer - inner, 1e-3), 0, 1)
    su = ((th * tiles) % 1.0 * sw).astype(int) % sw
    sv = (v * (sh - 1)).astype(int)
    a = src[sv, su] * gain
    a = np.where((r <= outer) & (r >= inner), a, 0)
    if soft:
        a = a * np.sin(np.pi * v) ** 0.6
    if fill:
        a = np.maximum(a, fill * np.clip(1 - r / outer, 0, 1) ** 0.5 * (r <= outer))
    if fringe is not None:
        fv = np.clip((outer - r) / 0.25, 0, 1)
        fh, fw = fringe.shape
        fa = fringe[(fv * (fh - 1)).astype(int), ((th * 6) % 1.0 * fw).astype(int) % fw]
        a = np.maximum(a, np.where(r <= outer, fa, 0))
    if ragged:
        # a creeping frost edge: the rim radius wanders by angle and alpha fades to 0 over it (a hard rim = decal, review I1)
        rn = tile_noise(1024, 1, 7, 0, 3)[0]
        rn = (rn - rn.min()) / (rn.max() - rn.min())
        edge = outer - ragged * rn[(th * 1024).astype(int) % 1024]
        a *= np.clip((edge - r) / (ragged * 0.9), 0, 1) ** 1.4
    a *= np.clip((1 - r) * 40, 0, 1)  # hard stop at the edge of the image
    a = np.clip(a, 0, 1)
    rgb = np.full((n, n), 255, np.uint8)
    out = np.dstack([rgb, rgb, rgb, (a * 255).astype(np.uint8)])
    Image.fromarray(out, "RGBA").save(path)
    print("wrote", path, (n, n))


def floor_discs(out):
    load = lambda name: np.asarray(Image.open(os.path.join(out, "vault_" + name + ".png")).convert("L")) / 255.0
    frost, fflow, flux, energy, ffloor = load("ice_frost"), load("fire_flow"), load("metal_flux"), load("energy"), load("frost_floor")
    polar_disc(os.path.join(out, "vault_floor_ice.png"), frost * 0.8, 5, 0.0, 0.98, fringe=ffloor, fill=0.35, ragged=0.2)
    polar_disc(os.path.join(out, "vault_floor_electric.png"), energy, 6, 0.55, 0.98, gain=1.1, soft=True)
    polar_disc(os.path.join(out, "vault_floor_fire.png"), fflow, 8, 0.45, 0.98, gain=0.9)
    polar_disc(os.path.join(out, "vault_floor_metal.png"), flux, 4, 0.5, 0.98, gain=1.0, soft=True)


def spark(path):
    """a real grinder spark for VelocityParallel particles: thin white-hot line, bright head at the top, fading tail,
    faint glow round it (the old 'streak' was a soft glow blob squashed: user 2026-12-07 'sparks are terrible')."""
    n = 128
    yy, xx = np.mgrid[0:n, 0:n] / (n - 1)
    dx = xx - 0.5
    along = np.clip((yy - 0.06) / 0.84, 0, 1)  # 0 = head (top) -> 1 = tail end
    inside = np.clip((yy - 0.03) / 0.06, 0, 1) * (yy < 0.92)
    width = 0.016 * (1 - 0.6 * along) + 0.004
    core = np.exp(-(dx ** 2) / (2 * width ** 2)) * (1 - along) ** 1.3 * inside
    glow = np.exp(-(dx ** 2) / (2 * 0.07 ** 2)) * (1 - along) ** 2.2 * 0.28 * inside
    head = np.exp(-((dx / 0.05) ** 2 + ((yy - 0.1) / 0.06) ** 2)) * 0.6
    a = np.clip(core + glow + head, 0, 1)
    a *= np.clip(np.minimum(yy, 1 - yy) * 25, 0, 1)
    save(a, path)


def frost_vignette(path, frostsrc):
    """screen-edge frost for the Ice upgrade (user 2026-12-07 'screen gets colder on outskirts'): RGBA, clear centre,
    frost crystals (ice_frost, tiled in screen space) creeping in from a ragged edge over a light haze, white."""
    w, h = 1024, 576
    yy, xx = np.mgrid[0:h, 0:w]
    u, v = xx / (w - 1) - 0.5, yy / (h - 1) - 0.5
    e = np.hypot(u / 0.5, v / 0.5)  # 1 at the edge midpoints, ~1.41 in the corners
    wob = tile_noise(w, h, 5, 3, 3)
    wob = (wob - wob.min()) / (wob.max() - wob.min())
    edge = e + 0.22 * (wob - 0.5)
    haze = np.clip((edge - 0.7) / 0.55, 0, 1) ** 1.5 * 0.5
    fh, fw = frostsrc.shape
    t1 = frostsrc[yy % fh, xx % fw]
    t2 = frostsrc[(yy * 0.7 + 91).astype(int) % fh, (xx * 0.7 + 203).astype(int) % fw]
    crystals = np.maximum(t1, t2 * 0.85) * np.clip((edge - 0.72) / 0.28, 0, 1)
    a = np.clip(haze + crystals * 0.9, 0, 1)
    rgb = np.full((h, w), 255, np.uint8)
    pil = Image.fromarray(np.dstack([rgb, rgb, rgb, (a * 255).astype(np.uint8)]), "RGBA")
    pil.save(path)
    print("wrote", path, (w, h))


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    energy_streaks(os.path.join(out, "vault_energy.png"))
    shock_band(os.path.join(out, "vault_shock.png"))
    for name, fn in (("ice_frost", ice_frost), ("fire_flow", fire_flow), ("metal_flux", metal_flux),
                     ("frost_floor", frost_floor), ("snowflake", snowflake), ("shard", shard)):
        fn(os.path.join(out, "vault_" + name + ".png"))
    floor_discs(out)
    spark(os.path.join(out, "vault_spark.png"))
    ifr = np.asarray(Image.open(os.path.join(out, "vault_ice_frost.png")).convert("L")) / 255.0
    frost_vignette(os.path.join(out, "vault_frost_vignette.png"), ifr)
