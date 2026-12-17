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


# ------------------------------------------------------------------ the shared LOOK LIBRARY (Build/LookLibrary.luau)
# python tools/look/make_look_textures.py lib -> tools/look/out/lk_*.png (only the NEW library images; the pilot's
# paint/wallpaper/brass/leather maps that the library reuses keep their uploaded ids). Colour 1024 where players look
# close, normal/rough at 512, no metal map on non-metals; 4 px flat metalness images for brass/steel.

def lk_wood():
    """v3: richer grain than v2 (Roblox Wood had more): bold dark late-wood lines, cathedral arches, fibre streaks"""
    x = np.arange(N)[None, :] / N; y = np.arange(N)[:, None] / N
    tone = spectral(N, 2.4, 113, ax=3.0)
    warp = spectral(N, 1.6, 111, ax=10.0, ay=1.0)
    arch = .5 + .5 * np.sin(2 * np.pi * (x * 2 + .3 * spectral(N, 2.2, 115)))   # slow arching of the rings along a board
    streak = spectral(N, .9, 112, ax=24.0, ay=1.0)
    ph = y * 20 + warp * 7.0 + 1.4 * arch * (tone - .2)
    rings = (.5 + .5 * np.sin(2 * np.pi * ph)) ** 2.5             # wider late-wood bands than v2 (^4 -> ^2.5)
    fine = (.5 + .5 * np.sin(2 * np.pi * ph * 3)) ** 6             # thin secondary lines inside each band
    board = np.floor(y * 4) % 4
    btone = np.choose(board.astype(int) % 4, [0.0, .06, -.04, .03]) # each of the 4 boards a slightly different tone
    g = grime(114) * .5
    seam = (np.abs(((y * 4) % 1)) < .004).astype(float)
    # v3b: grain a little calmer than v3 (.26 -> .19) so the panel/frame tone gap still reads (user: depth got lost)
    v = .76 + btone - .19 * rings - .06 * fine + .12 * (streak - .5) + .10 * (tone - .5) - .14 * g - .40 * seam
    save('lk_wood_cb', rgb(np.clip(v, 0, 1), (1.0, .95, .88)))
    h = .55 * (1 - rings) + .45 * streak - .2 * fine - 1.5 * blur(seam, 1)
    save('lk_wood_n', normal_from_height(h, 2.6), 512)
    save('lk_wood_r', np.clip(.62 + .14 * rings + .14 * g - .06 * streak, 0, 1), 512)


def lk_concrete():
    cloud = spectral(N, 2.1, 121)
    fine = spectral(N, .6, 122)
    pores = np.clip((spectral(N, .15, 123, lo=120) - .64) * 7, 0, 1)   # small dark air holes
    drip = spectral(N, 1.8, 124, ax=8.0, ay=1.0)                      # faint vertical rain streaks (grey, never red)
    streaks = np.clip((drip - .6) * 2.5, 0, 1) * np.clip(1.2 - np.arange(N)[:, None] / N, 0, 1)
    g = grime(125) * .6
    v = .80 + .12 * (cloud - .5) + .10 * (fine - .5) - .30 * pores - .10 * streaks - .14 * g
    save('lk_concrete_c', rgb(np.clip(v, 0, 1), (1.0, 1.0, .98)))
    save('lk_concrete_n', normal_from_height(.4 * fine - .9 * pores + .2 * cloud, 1.6), 512)
    save('lk_concrete_r', np.clip(.84 + .08 * fine - .10 * streaks, 0, 1), 512)


def lk_brick():
    """running bond: 16 courses x 6 bricks per tile (StudsPerTile 4 -> 0.25 stud courses, 0.67 stud bricks)"""
    x = np.arange(N)[None, :] / N; y = np.arange(N)[:, None] / N
    row = np.floor(y * 16)
    u = x * 6 + .5 * (row % 2)
    col = np.floor(u) % 6
    fu, fv = u % 1, (y * 16) % 1
    mj = np.minimum(np.minimum(fu, 1 - fu) * (1 / 6) * 16, np.minimum(fv, 1 - fv))   # distance to the joint (course units)
    mortar = np.clip(1 - (mj - .06) * 30, 0, 1)
    rng = np.random.default_rng(131)
    btab = rng.uniform(-.10, .08, (16, 6))
    bt = btab[row.astype(int) % 16 + 0 * col.astype(int), col.astype(int)]
    chips = np.clip((spectral(N, .9, 132) - .76) * 10, 0, 1) * np.clip(1 - mj * 4, 0, 1)   # chipped arrises
    face = spectral(N, .8, 133)
    g = grime(134) * .7
    # b: brighter (mean .72 -> .86): a near-white map keeps the palette brick tone (v1 darkened the walls ~25% at night)
    v = (.86 + bt + .08 * (face - .5)) * (1 - mortar) + .96 * mortar - .10 * chips - .12 * g
    save('lk_brick_cb', rgb(np.clip(v, 0, 1), (1.0, .97, .94)))
    save('lk_brick_n', normal_from_height((1 - mortar) * .9 + .15 * face - .5 * chips, 2.4), 512)
    save('lk_brick_r', np.clip(.86 + .06 * face - .04 * mortar, 0, 1), 512)


def lk_tile():
    """glazed ceramic WITHOUT a grout grid (the kit models its tiles): crazing, grime, worn glaze"""
    a = spectral(N, 1.1, 141); b = spectral(N, 1.1, 142)
    craze = np.clip(1 - np.abs(a - .5) * 70, 0, 1) * .7 + np.clip(1 - np.abs(b - .5) * 70, 0, 1) * .5
    craze *= np.clip((spectral(N, 2.0, 143) - .45) * 3, 0, 1)        # crazing only in patches
    g = grime(144) * .7
    glaze = spectral(N, 2.2, 145)
    v = .90 - .18 * craze - .16 * g + .04 * (glaze - .5)
    save('lk_tile_c', rgb(np.clip(v, 0, 1), (1.0, 1.0, .97)))
    save('lk_tile_n', normal_from_height(-.6 * craze + .15 * glaze, 1.4), 512)
    save('lk_tile_r', np.clip(.22 + .45 * g + .10 * craze + .06 * glaze, 0, 1), 512)


def lk_resized():
    """512 versions of pilot maps (new pixels = new ids): paint normal, leather colour + normal"""
    for src, dst in (('paintmetal_normal', 'lk_paint_n'), ('leather_color', 'lk_leather_c'), ('leather_normal', 'lk_leather_n')):
        Image.open(os.path.join(OUT, src + '.png')).resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, dst + '.png'), optimize=True)


def lk_flat():
    """4 px flat metalness: white = bare metal (small brass/steel only), grey .35 = big steel surfaces (a full metal
    roof mirrors the black night sky and goes near-black)"""
    for name, v in (('lk_metal_white', 255), ('lk_metal_grey', 89)):
        Image.fromarray(np.full((4, 4), v, np.uint8)).save(os.path.join(OUT, name + '.png'))


def lk_wall():
    """calm wall plaster for BIG surfaces (user 2026-12-12: the paint set's smudges repeated on walls): near-white, low
    contrast, only large soft tonal drift + a faint fine grain - nothing a player can recognise repeating"""
    broad = spectral(N, 3.0, 161)                                  # very low frequency: whole-tile tonal drift
    mid = spectral(N, 2.2, 162)
    fine = spectral(N, .5, 163)
    v = .86 + .07 * (broad - .5) + .03 * (mid - .5) + .02 * (fine - .5)
    save('lk_wall_c', rgb(np.clip(v, 0, 1), (1.0, .99, .96)))


# ------------------------------------------------------------------ calm v2 maps + the placed stain atlas
# User 2026-12-12: stains baked into TILED maps repeat every tile (one cloud, one tide ring on every wall). Tiled maps
# stay calm; stains are placed cards (Build/LookStains.luau), each a different type and shape.

def lk_calm():
    x = np.arange(N)[None, :] / N
    bands = (np.floor(x * 8) % 2)
    pin = (np.abs(((x * 8) % 1) - .5) < .012).astype(float)
    fibre = spectral(N, .9, 21)
    fade = spectral(N, 2.0, 22)
    seam = (np.abs(((x * 2) % 1) - .0) < .002).astype(float)
    v = .86 - .10 * bands - .12 * pin + .05 * (fibre - .5) + .04 * (fade - .5) - .10 * seam     # no tide ring / wet / mould
    save('lk_wallpaper_c2', rgb(np.clip(v, 0, 1), (1.0, .98, .93)))
    peel = spectral(N, .7, 31)
    chips_n = spectral(N, 1.25, 32)
    chip = np.clip((chips_n - .74) * 30, 0, 1)
    edge = np.clip(1 - np.abs(chips_n - .74) * 40, 0, 1)
    metal = spectral(N, .5, 34)
    v = (.84 + .04 * (peel - .5)) * (1 - chip) + (.42 + .1 * metal) * chip + .05 * edge            # no grime cloud
    save('lk_paint_c2', rgb(np.clip(v, 0, 1), (1.0, 1.0, .98)))
    # c3 (user 2026-12-12: chips read as black blotches at night): chips mid-grey, never dark; metal capped at .35
    v = (.84 + .04 * (peel - .5)) * (1 - chip) + (.66 + .06 * metal) * chip + .03 * edge
    save('lk_paint_c3', rgb(np.clip(v, 0, 1), (1.0, .99, .96)))
    save('lk_paint_m2', np.clip(chip * .35, 0, 1), 512)
    cloud = spectral(N, 2.1, 121)
    mott = spectral(N, 1.3, 126)
    fine = spectral(N, .6, 122)
    pores = np.clip((spectral(N, .15, 123, lo=120) - .64) * 7, 0, 1)
    v = .84 + .04 * (cloud - .5) + .06 * (mott - .5) + .10 * (fine - .5) - .30 * pores               # no bands, no streaks
    save('lk_concrete_c2', rgb(np.clip(v, 0, 1), (1.0, 1.0, .98)))
    a = spectral(N, 1.1, 141); b = spectral(N, 1.1, 142)
    craze = np.clip(1 - np.abs(a - .5) * 70, 0, 1) * .7 + np.clip(1 - np.abs(b - .5) * 70, 0, 1) * .5
    craze *= np.clip((spectral(N, 2.0, 143) - .45) * 3, 0, 1)
    glaze = spectral(N, 2.2, 145)
    v = .90 - .08 * craze + .04 * (glaze - .5)                                                       # no grime clouds
    save('lk_tile_c2', rgb(np.clip(v, 0, 1), (1.0, 1.0, .97)))


S = 512


def noise2(seed, beta, ax=1.0, ay=1.0):
    return spectral(S, beta, seed, ax, ay)


def border(w=.08):
    """alpha falloff to 0 at the card edges"""
    u = np.linspace(0, 1, S)
    e = np.clip(np.minimum(u, 1 - u) / w, 0, 1)
    return np.outer(e, e)


def save_stain(name, alpha, tone=None):
    a = np.clip(alpha, 0, 1) * border()
    t = .92 + .08 * (noise2(hash(name) % 997, 1.5) - .5) if tone is None else tone
    rgbv = np.clip(np.stack([t, t, t], -1), 0, 1)
    arr = np.concatenate([rgbv, a[..., None]], -1)
    Image.fromarray((arr * 255).astype(np.uint8), 'RGBA').save(os.path.join(OUT, name + '.png'), optimize=True)


def lk_stains():
    yy, xx = np.mgrid[0:S, 0:S] / S
    # 1 tide mark: one thin irregular ring + faint inside (used rarely)
    warp = noise2(201, 2.4) - .5
    r = np.sqrt((xx - .5) ** 2 + (yy - .5) ** 2) * 2 + .35 * warp
    a = .75 * np.exp(-((r - .72) / .025) ** 2) + .14 * np.clip(.72 - r, 0, 1) * (noise2(202, 1.2) + .3)
    save_stain('lk_stain_tide', a)
    # 2 damp streak: runs down from the top edge (ceiling corner / sill), uneven columns, fading out
    cols = noise2(211, 1.4, ax=1.0, ay=18.0)
    length = .35 + .6 * noise2(212, 2.0, ax=1.0, ay=40.0)
    a = np.clip((length - yy) / length, 0, 1) ** 1.3 * (.35 + .65 * cols) * np.clip(1 - np.abs(xx - .5) * 2.2, 0, 1) ** .6
    save_stain('lk_stain_damp', a * .9)
    # 3 mould: fine speckle that thickens toward the lower-left corner (a room corner), never a solid blob
    spk = np.clip((noise2(221, .2) - .55) * 9, 0, 1)
    dens = np.clip(1.0 - np.sqrt((xx - .3) ** 2 + (yy - .7) ** 2) * 2.4 + .35 * (noise2(222, 2.2) - .5), 0, 1)   # fades out before the card edge
    a = dens ** 1.5 * (.35 + .65 * spk) + .18 * dens ** 3
    save_stain('lk_stain_mould', a)
    # 4 soot fan: rises from the bottom centre and spreads upward (above lamps, fires)
    h = 1 - yy
    width = .08 + .42 * h
    a = np.clip(1 - np.abs(xx - .5) / width, 0, 1) ** 1.6 * np.clip(1.1 - h, 0, 1) ** .8 * (.7 + .3 * noise2(231, 1.8))
    save_stain('lk_stain_soot', a * .85)
    # 5 rust drip: a few thin runs of different lengths from the top (under pipes, brackets)
    rng = np.random.default_rng(241)
    a = np.zeros((S, S))
    for _ in range(7):
        cx, w, ln = rng.uniform(.25, .75), rng.uniform(.006, .02), rng.uniform(.3, .95)
        a = np.maximum(a, np.exp(-((xx - cx) / w) ** 2) * np.clip((ln - yy) / ln, 0, 1) ** .7)
    a = np.maximum(a, np.exp(-((yy - .03) / .04) ** 2) * np.exp(-((xx - .5) / .22) ** 2))   # the wet patch at the source
    save_stain('lk_stain_rust', a * .85)
    # 6 scuffs: short horizontal strokes near the bottom (kick marks, trolley rubs)
    a = np.zeros((S, S))
    for _ in range(14):
        cx, cy, ln, th = rng.uniform(.1, .9), rng.uniform(.5, .92), rng.uniform(.04, .2), rng.uniform(.006, .02)
        ang = rng.uniform(-.15, .15)
        u = (xx - cx) * np.cos(ang) + (yy - cy) * np.sin(ang)
        v = -(xx - cx) * np.sin(ang) + (yy - cy) * np.cos(ang)
        a = np.maximum(a, np.exp(-(v / th) ** 2) * np.clip(1 - np.abs(u) / ln, 0, 1) ** .5 * rng.uniform(.4, .9))
    save_stain('lk_stain_scuff', a)
    # 7 sun-fade / dirt gradient: very soft, large, faint
    a = np.clip(noise2(261, 3.0) * 1.3 - .25, 0, 1) * np.clip(1 - ((xx - .5) ** 2 + (yy - .5) ** 2) * 3.5, 0, 1)
    save_stain('lk_stain_fade', a * .45)
    # 8 thin splash: fine droplets + a few thin streaks thrown one way (no lobed blob)
    a = np.zeros((S, S))
    for _ in range(60):
        d = rng.uniform(0, .45); ang = rng.normal(0, .5)
        cx, cy = .2 + d * np.cos(ang), .5 + d * np.sin(ang)
        rad = rng.uniform(.004, .014) * (1 - d)
        a = np.maximum(a, np.clip(1 - np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / max(rad, 1e-3), 0, 1) ** .6)
    for _ in range(5):
        ang = rng.normal(0, .35); ln = rng.uniform(.2, .55)
        u = (xx - .2) * np.cos(ang) + (yy - .5) * np.sin(ang)
        v = -(xx - .2) * np.sin(ang) + (yy - .5) * np.cos(ang)
        a = np.maximum(a, np.exp(-(v / (.006 + .01 * np.clip(1 - u / ln, 0, 1))) ** 2) * (u > 0) * np.clip(1 - u / ln, 0, 1))
    save_stain('lk_stain_splash', a * .9)


def lk_edge():
    """dirt swept against a wall: solid along the top edge (the wall foot), breaking up into the room, ends fading (Build/GrimePass)"""
    yy, xx = np.mgrid[0:S, 0:S] / S
    reach = .42 + .5 * noise2(271, 2.2, ax=1.0, ay=6.0)
    a = np.clip(1 - yy / reach, 0, 1) ** 1.25 * (.62 + .38 * noise2(272, 1.0)) * np.clip(np.minimum(xx, 1 - xx) / .16, 0, 1) ** .8
    a = np.maximum(a, np.clip((noise2(273, .3) - .6) * 6, 0, 1) * np.clip(1 - yy * 1.25, 0, 1) * np.clip(np.minimum(xx, 1 - xx) / .2, 0, 1) * .5)
    a = np.clip(a, 0, 1) * np.clip((1 - yy) / .1, 0, 1)                      # no border(): the top edge stays solid
    arr = np.concatenate([np.full((S, S, 3), .95), a[..., None]], -1)
    Image.fromarray((arr * 255).astype(np.uint8), 'RGBA').resize((512, 512)).save(os.path.join(OUT, 'lk_stain_edge.png'), optimize=True)


def lk_floor():
    """walked-in floor dirt: broken islands with ragged edges and clean gaps, never one round blob (user: "circle stains wayy to many")"""
    yy, xx = np.mgrid[0:S, 0:S] / S
    big, mid, fine = noise2(281, 2.2), noise2(282, 1.7, ax=1.0, ay=2.0), noise2(283, .7)
    body = big * .5 + mid * .36 + fine * .14
    body = (body - body.mean()) / body.std()
    far = np.sqrt(((xx - .5) * 2) ** 2 + ((yy - .5) * 2) ** 2)
    fall = np.clip(1.1 - far, 0, 1)
    a = np.clip((body + .55 - 2.9 * np.clip(far - .22, 0, 2) ** 1.25) * .62, 0, 1) * (.65 + .35 * fine)   # the edge eats in, it does not fade: no outline
    a = np.maximum(a, np.clip((noise2(284, .25) - .63) * 7, 0, 1) * fall * .55)   # grit between the islands
    arr = np.concatenate([np.full((S, S, 3), .95), np.clip(a, 0, 1)[..., None]], -1)
    Image.fromarray((arr * 255).astype(np.uint8), 'RGBA').resize((512, 512)).save(os.path.join(OUT, 'lk_stain_floor.png'), optimize=True)


if __name__ == '__main__':
    import sys
    fs = (lk_wood, lk_concrete, lk_brick, lk_tile, lk_resized, lk_flat, lk_wall) if 'lib' in sys.argv else (wood, wallpaper, paintmetal, brass, leather)
    if 'wall' in sys.argv: fs = (lk_wall,)
    if 'woodb' in sys.argv: fs = (lk_wood,)
    if 'brickb' in sys.argv: fs = (lk_brick,)
    if 'stains' in sys.argv: fs = (lk_calm, lk_stains)
    if 'floor' in sys.argv: fs = (lk_floor,)
    if 'edge' in sys.argv: fs = (lk_edge,)
    for f in fs: f(); print('made', f.__name__)
    print('LOOK_TEX', OUT, len(os.listdir(OUT)))
