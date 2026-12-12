# Blackwell look-pilot texture sets (procedural, no photos): tileable PBR maps for MaterialVariants.
#   python tools/look/make_look_textures.py            -> tools/look/out/<set>_{color,normal,rough[,metal]}.png
# Every map is periodic by construction (spectral noise from an FFT, integer-period stripes/rings), so it tiles.
# ColorMaps are near-neutral and light: Roblox multiplies them by each part's palette Color, so one set serves every
# wood / brass / paint colour in the map (shared trim-sheet style: no per-prop maps). Asylum palette: grimy, muted,
# no red or orange streaks (moderation rule).
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out')
N = 1024


def spectral(n, beta, seed, ax=1.0, ay=1.0, lo=0.0):
    """periodic noise in 0..1: white noise shaped by 1/f^beta in the frequency domain (ax/ay stretch it)"""
    rng = np.random.default_rng(seed)
    f = np.fft.fftfreq(n) * n
    kx, ky = np.meshgrid(f * ax, f * ay)
    k = np.sqrt(kx ** 2 + ky ** 2); k[0, 0] = 1.0
    amp = 1.0 / k ** beta
    if lo: amp[k < lo] = 0.0
    amp[0, 0] = 0.0
    z = np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * amp).real
    z -= z.min(); return z / max(z.max(), 1e-9)


def blur(a, r):
    """periodic box blur (np.roll), r px"""
    out = np.zeros_like(a)
    for dx in range(-r, r + 1):
        out += np.roll(a, dx, axis=1)
    a2 = out / (2 * r + 1); out = np.zeros_like(a)
    for dy in range(-r, r + 1):
        out += np.roll(a2, dy, axis=0)
    return out / (2 * r + 1)


def normal_from_height(h, strength):
    """tangent-space normal (OpenGL +Y, what Roblox uses) from a periodic height field"""
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * strength
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * strength
    nz = np.ones_like(h)
    l = np.sqrt(dx ** 2 + dy ** 2 + nz ** 2)
    nm = np.stack([-dx / l, dy / l, nz / l], axis=-1)
    return ((nm * .5 + .5) * 255).astype(np.uint8)


def save(name, arr, size=None):
    os.makedirs(OUT, exist_ok=True)
    a = arr if arr.dtype == np.uint8 else (np.clip(arr, 0, 1) * 255).astype(np.uint8)
    im = Image.fromarray(a)
    if size and size != a.shape[0]: im = im.resize((size, size), Image.LANCZOS)
    im.save(os.path.join(OUT, name + '.png'), optimize=True)


def rgb(v, tint):
    return np.stack([v * tint[0], v * tint[1], v * tint[2]], axis=-1)


def grime(seed, n=N):
    """soft blotches (water marks, handling grime): 0 clean .. 1 dirty"""
    g = spectral(n, 1.6, seed)
    return np.clip((g - .55) * 3.0, 0, 1)


def wood():
    y = np.arange(N)[:, None] / N
    tone = spectral(N, 2.4, 13, ax=3.0)                           # board-to-board tone drift
    warp = spectral(N, 1.5, 11, ax=14.0, ay=1.0)                  # varies across the grain, slowly along it: uneven ring spacing
    streak = spectral(N, .9, 12, ax=24.0, ay=1.0)                 # fine straight fibres along x
    rings = .5 + .5 * np.sin(2 * np.pi * (y * 24 + warp * 9.0 + .6 * tone))   # 24 bands, unevenly spaced, near-straight   # 18 growth bands per tile (integer: periodic)
    rings = rings ** 4                                            # thin dark late-wood lines
    g = grime(14) * .6
    seam = (np.abs(((y * 4) % 1)) < .004).astype(float)            # 4 boards per tile: a thin dark joint
    v = .80 - .10 * rings + .16 * (streak - .5) + .10 * (tone - .5) - .18 * g - .35 * seam
    save('wood_color', rgb(np.clip(v, 0, 1), (1.0, .96, .9)))
    h = .45 * (1 - rings) + .55 * streak - 1.5 * blur(seam, 1)
    save('wood_normal', normal_from_height(h, 2.2))
    save('wood_rough', np.clip(.66 + .10 * rings + .16 * g - .06 * streak, 0, 1), 512)


def wallpaper():
    x = np.arange(N)[None, :] / N
    bands = (np.floor(x * 8) % 2)                                  # 8 broad faded stripes per tile
    pin = (np.abs(((x * 8) % 1) - .5) < .012).astype(float)        # a thin pinstripe in each band centre
    fibre = spectral(N, .9, 21)
    fade = spectral(N, 2.0, 22)
    stain = spectral(N, 2.6, 23)
    ring = np.clip(1 - np.abs(stain - .7) * 30, 0, 1) * .55         # the dark tide mark round a water stain
    wet = np.clip((stain - .7) * 4, 0, 1)
    mould = np.clip((spectral(N, .6, 24) - .8) * 6, 0, 1) * np.clip((fade - .4) * 3, 0, 1)
    seam = (np.abs(((x * 2) % 1) - .0) < .002).astype(float)       # paper strip seams every half tile
    v = .86 - .10 * bands - .12 * pin + .05 * (fibre - .5) + .08 * (fade - .5) - .14 * ring - .07 * wet - .22 * mould - .10 * seam
    save('wallpaper_color', rgb(np.clip(v, 0, 1), (1.0, .98, .93)))
    save('wallpaper_normal', normal_from_height(.6 * fibre + .4 * blur(seam, 2) * -1 + .3 * pin, 1.2))
    save('wallpaper_rough', np.clip(.86 - .08 * wet + .04 * fibre, 0, 1), 512)


def paintmetal():
    peel = spectral(N, .7, 31)
    chips_n = spectral(N, 1.25, 32)
    chip = np.clip((chips_n - .74) * 30, 0, 1)                     # sharp-edged chips through the paint
    edge = np.clip(1 - np.abs(chips_n - .74) * 40, 0, 1)           # raised paint lip round each chip
    g = grime(33) * .5
    metal = spectral(N, .5, 34)
    v = (.84 + .04 * (peel - .5)) * (1 - chip) + (.42 + .1 * metal) * chip - .2 * g + .05 * edge
    save('paintmetal_color', rgb(np.clip(v, 0, 1), (1.0, 1.0, .98)))
    save('paintmetal_normal', normal_from_height(.3 * peel - .8 * chip + .3 * edge, 2.0))
    save('paintmetal_rough', np.clip(.52 + .1 * peel - .2 * chip + .25 * g, 0, 1), 512)
    save('paintmetal_metal', np.clip(chip * .85, 0, 1), 512)


def brass():
    tarn = spectral(N, 1.5, 41)
    t = np.clip((tarn - .55) * 2.0, 0, 1) * .7
    scratch = spectral(N, .8, 42, ax=1.0, ay=14.0)                 # fine polish scratches
    rub = blur(spectral(N, 2.4, 43), 6)                            # rubbed-bright high spots
    v = .9 - .32 * t + .06 * (scratch - .5) + .06 * (rub - .5)
    save('brass_color', rgb(np.clip(v, 0, 1), (1.0, .97, .88)))
    save('brass_normal', normal_from_height(.5 * scratch + .2 * tarn, .8))
    save('brass_rough', np.clip(.28 + .34 * t + .08 * scratch, 0, 1), 512)
    save('brass_metal', np.clip(.95 - .25 * t, 0, 1), 512)


def leather():
    a = spectral(N, 2.0, 51); b = spectral(N, 2.0, 52)
    crease = np.clip(1 - np.abs(a - .5) * 30, 0, 1) ** 2 + .6 * np.clip(1 - np.abs(b - .5) * 36, 0, 1) ** 2   # a few long soft creases
    crease = np.clip(crease, 0, 1)
    pores = blur(spectral(N, .2, 53, lo=90), 1)                    # fine pebble grain (band-passed)
    wear = blur(spectral(N, 2.0, 54), 4)
    worn = np.clip((wear - .58) * 4, 0, 1)                         # rubbed lighter, matte patches
    v = .78 - .12 * crease + .22 * (pores - .5) + .10 * worn
    save('leather_color', rgb(np.clip(v, 0, 1), (1.0, .95, .9)))
    save('leather_normal', normal_from_height(-.4 * crease + .9 * pores, 3.0))
    save('leather_rough', np.clip(.36 + .25 * crease + .25 * worn, 0, 1), 512)


if __name__ == '__main__':
    for f in (wood, wallpaper, paintmetal, brass, leather): f(); print('made', f.__name__)
    print('LOOK_TEX', OUT, len(os.listdir(OUT)))
