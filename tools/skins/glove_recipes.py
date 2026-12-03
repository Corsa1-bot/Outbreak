"""Glove skin tiles (2026-12-03, user: CS-style glove finishes, each glove its own pattern family; assets/gloves/BRIEF.md).
Rendered by skin_tex.py like the gun skins: (colour socket, hole socket), hole is always 0 (gloves have no cut-outs).
Everything reads the tile through 4D torus points or integer-periodic maths, so every tile wraps seamlessly.

gl_*  the pattern on the glove's cloth (Fabric tone), full colour
lt_*  a neutral leather overlay (greys, multiplied by the tone colour in game: Texture.Color3)
"""
import math


def _zero(g):
    return g.val(0.0)


def sub(g, a, b):
    return g.math("SUBTRACT", a, b)


def absv(g, a):
    return g.math("ABSOLUTE", a)


def mn(g, a, b):
    return g.math("MINIMUM", a, b)


def mx(g, a, b):
    return g.math("MAXIMUM", a, b)


def length(g, x, y):
    return g.math("SQRT", g.add(g.mul(x, x), g.mul(y, y)))


def grain(g, u, v, col, amount=0.12, R=40, seed=11.0, tint=(0, 0, 0)):
    """fine print grain / wear over a colour (keeps tiles from looking flat)"""
    vec, w = g.torus_uv(u, v, R, R, seed)
    n = g.noise(vec, w, detail=6.0, rough=0.7)
    col = g.mix(g.mul(g.smooth(n, 0.5, 0.85), amount), col, g.rgb(tint))
    return col


def wear(g, u, v, col, amount=0.18, seed=21.0, tint=(255, 255, 255)):
    """a few worn, lighter patches (printed cloth rubbed at the knuckles)"""
    vec, w = g.torus_uv(u, v, 1.6, 1.6, seed)
    n = g.noise(vec, w, detail=5.0, rough=0.6)
    vec2, w2 = g.torus_uv(u, v, 30, 30, seed + 3)
    fine = g.noise(vec2, w2, detail=4.0)
    m = g.mul(g.smooth(n, 0.62, 0.78), g.smooth(fine, 0.45, 0.65))
    return g.mix(g.mul(m, amount), col, g.rgb(tint))


def cell_centre(g, u, v, mu, mv):
    """u, v snapped to the centre of their (1/mu x 1/mv) cell: integer mu, mv keep it seamless"""
    uc = g.math("DIVIDE", g.add(g.math("FLOOR", g.mul(u, mu)), 0.5), mu)
    vc = g.math("DIVIDE", g.add(g.math("FLOOR", g.mul(v, mv)), 0.5), mv)
    return uc, vc


def hexgrid(g, u, v, k):
    """a regular hex lattice, k cells across (rows = k / sqrt 3, rounded): (distance to the centre, distance to the edge)"""
    r = max(2, round(k / math.sqrt(3)))
    a, b = 1.0 / k, 1.0 / r
    ax = g.mul(sub(g, g.frac(g.mul(u, k)), 0.5), a)
    ay = g.mul(sub(g, g.frac(g.mul(v, r)), 0.5), b)
    bx = g.mul(sub(g, g.frac(g.add(g.mul(u, k), 0.5)), 0.5), a)
    by = g.mul(sub(g, g.frac(g.add(g.mul(v, r), 0.5)), 0.5), b)
    da, db = length(g, ax, ay), length(g, bx, by)
    daa = length(g, sub(g, a, absv(g, ax)), ay)
    dbb = length(g, sub(g, a, absv(g, bx)), by)
    near = mn(g, da, db)
    nearA = g.math("LESS_THAN", da, db)  # the same-lattice edge only counts inside that lattice's own cells
    same = g.add(g.mul(nearA, sub(g, daa, da)), g.mul(sub(g, 1.0, nearA), sub(g, dbb, db)))
    edge = mn(g, absv(g, sub(g, da, db)), same)
    return near, g.mul(edge, 0.5), a


# ---------------------------------------------------------------- patterns
def gl_blackout(g):
    """hex honeycomb over a carbon twill: black cells, gunmetal rims, each cell lit a little differently"""
    u, v = g.uv()
    k0 = 9
    near, edge, a = hexgrid(g, u, v, k0)
    z = 14 / k0  # the edge distance scales with the cell (0 .. 0.012 at 14 cells)
    # twill inside the cells
    k = 56
    tw = g.sin01(g.mul(g.add(u, v), k))
    vec, w = g.torus_uv(u, v, 2.0, 2.0, 4.0)
    lit = g.noise(vec, w, detail=2.0)
    col = g.mix(g.mul(tw, 0.35), g.rgb((14, 14, 16)), g.rgb((40, 42, 46)))
    col = g.mix(g.mul(g.smooth(lit, 0.45, 0.75), 0.6), col, g.rgb((56, 60, 68)))
    # a bevel: lighter towards the rim, then the dark groove and a bright gunmetal edge
    # (the edge distance runs 0 .. 0.012 at 14 cells): a glossy dome per cell, a gunmetal rim, a black groove
    col = g.addc(g.mul(g.smooth(near, 0.035 * z, 0.0), 0.14), col, g.rgb((90, 96, 112)))
    col = g.addc(g.mul(g.smooth(edge, 0.004 * z, 0.011 * z), 0.18), col, g.rgb((90, 96, 110)))
    col = g.mix(g.smooth(edge, 0.0034 * z, 0.0022 * z), col, g.rgb((128, 134, 148)))
    col = g.mix(g.smooth(edge, 0.0013 * z, 0.0006 * z), col, g.rgb((4, 4, 6)))
    col = grain(g, u, v, col, 0.15)
    return col, _zero(g)


def gl_desert(g):
    """digital pixel camo, sand / tan / brown / dark, two pixel sizes"""
    u, v = g.uv()
    uc, vc = cell_centre(g, u, v, 48, 48)
    vec, w = g.torus_uv(uc, vc, 1.3, 1.3, 2.0)
    n = g.noise(vec, w, detail=3.0, rough=0.55, distort=0.25)
    uc2, vc2 = cell_centre(g, u, v, 24, 24)
    vec2, w2 = g.torus_uv(uc2, vc2, 1.9, 1.9, 7.0)
    n2 = g.noise(vec2, w2, detail=2.0)
    col = g.ramp(n, [(0.0, (214, 192, 146)), (0.44, (188, 158, 112)), (0.56, (146, 114, 76)), (0.66, (92, 70, 46))], True)
    col = g.mix(g.smooth(n2, 0.66, 0.67), col, g.rgb((232, 216, 176)))
    col = grain(g, u, v, col, 0.12, tint=(60, 44, 30))
    col = wear(g, u, v, col, 0.15, tint=(236, 224, 196))
    return col, _zero(g)


def gl_arctic(g):
    """splinter camo: long tilted shards (cells of a sheared grid, coloured from noise at each shard's centre)"""
    u, v = g.uv()
    # shard coordinates: p = 3u + v, q = -u + 3v (inverse 1/10 [[3, -1], [1, 3]] maps a cell back to the tile)
    p = g.add(g.mul(u, 3.0), v)
    q = g.add(g.mul(u, -1.0), g.mul(v, 3.0))
    P = g.math("DIVIDE", g.add(g.math("FLOOR", g.mul(p, 2.0)), 0.5), 2.0)
    Q = g.math("DIVIDE", g.add(g.math("FLOOR", g.mul(q, 7.0)), 0.5), 7.0)
    uc = g.mul(sub(g, g.mul(P, 3.0), Q), 0.1)
    vc = g.mul(g.add(P, g.mul(Q, 3.0)), 0.1)
    vec, w = g.torus_uv(uc, vc, 1.4, 1.4, 3.0)
    n = g.noise(vec, w, detail=2.0, rough=0.5)
    col = g.ramp(n, [(0.0, (238, 242, 246)), (0.42, (204, 212, 220)), (0.54, (150, 162, 176)), (0.64, (96, 140, 176))], True)
    # a second, finer shard layer at the other slant
    p2 = g.add(g.mul(u, 1.0), g.mul(v, -3.0))
    q2 = g.add(g.mul(u, 3.0), v)
    P2 = g.math("DIVIDE", g.add(g.math("FLOOR", g.mul(p2, 3.0)), 0.5), 3.0)
    Q2 = g.math("DIVIDE", g.add(g.math("FLOOR", g.mul(q2, 9.0)), 0.5), 9.0)
    uc2 = g.mul(g.add(P2, g.mul(Q2, 3.0)), 0.1)
    vc2 = g.mul(sub(g, Q2, g.mul(P2, 3.0)), 0.1)
    vec2, w2 = g.torus_uv(uc2, vc2, 1.7, 1.7, 9.0)
    n2 = g.noise(vec2, w2, detail=2.0)
    col = g.mix(g.smooth(n2, 0.64, 0.65), col, g.rgb((62, 72, 86)))
    col = grain(g, u, v, col, 0.1, tint=(90, 100, 116))
    return col, _zero(g)


def gl_hazard(g):
    """tactical tape wraps: rows of overlapping tape, orange tape with black chevrons, plain black grip tape between"""
    u, v = g.uv()
    rows = 6
    rv = g.add(g.mul(v, rows), g.mul(u, 2.0))  # the wraps run at a slant round the hand
    row = g.math("FLOOR", rv)
    fv = g.frac(rv)
    odd = g.math("FLOORED_MODULO", row, 2.0)
    # hazard stripes across the orange tape
    hz = g.frac(g.mul(sub(g, u, g.mul(v, 1.0)), 9.0))
    stripe = g.mul(g.smooth(hz, 0.47, 0.5), g.smooth(hz, 0.97, 0.94))
    orange = g.mix(stripe, g.rgb((232, 112, 26)), g.rgb((22, 20, 18)))
    # black grip tape: a fine diamond knurl
    kn = g.mul(g.sin01(g.mul(g.add(u, v), 90)), g.sin01(g.mul(sub(g, u, v), 90)))
    black = g.mix(g.mul(kn, 0.5), g.rgb((20, 19, 18)), g.rgb((46, 44, 42)))
    col = g.mix(odd, orange, black)
    # tape edges: the next row overlaps -> a shadow under the top edge, a light lip at the bottom edge
    col = g.mix(g.mul(g.smooth(fv, 0.08, 0.0), 0.7), col, g.rgb((6, 6, 6)))
    col = g.mix(g.mul(g.smooth(fv, 0.94, 1.0), 0.35), col, g.rgb((255, 220, 170)))
    col = grain(g, u, v, col, 0.14, tint=(10, 8, 6))
    col = wear(g, u, v, col, 0.3, tint=(120, 96, 70))
    return col, _zero(g)


def gl_medic(g):
    """quilted diamond padding: puffed blue diamonds, sunken seams, white dashed stitching along them"""
    u, v = g.uv()
    k = 5
    a = g.frac(g.mul(g.add(u, v), k))
    b = g.frac(g.mul(sub(g, u, v), k))
    ea = absv(g, sub(g, a, 0.5))
    eb = absv(g, sub(g, b, 0.5))
    seam = sub(g, 0.5, mx(g, ea, eb))  # 0 on a seam, 0.5 in the middle of a diamond
    puff = g.math("POWER", g.mul(seam, 2.0), 0.6)
    col = g.ramp(puff, [(0.0, (14, 26, 60)), (0.35, (44, 80, 160)), (1.0, (96, 150, 228))])
    # light from the top-left on each puff
    hl = g.smooth(sub(g, b, a), 0.0, 0.6)
    col = g.mix(g.mul(g.mul(hl, puff), 0.25), col, g.rgb((170, 205, 250)))
    # stitches: dashes along both seam families, just off the seam line
    da = g.sin01(g.mul(g.add(u, g.mul(v, -1.0)), k * 10))
    db = g.sin01(g.mul(g.add(u, v), k * 10))
    onA = g.mul(g.smooth(ea, 0.43, 0.445), g.smooth(ea, 0.47, 0.455))
    onB = g.mul(g.smooth(eb, 0.43, 0.445), g.smooth(eb, 0.47, 0.455))
    st = mx(g, g.mul(onA, g.smooth(da, 0.45, 0.6)), g.mul(onB, g.smooth(db, 0.45, 0.6)))
    col = g.mix(st, col, g.rgb((246, 248, 252)))
    col = grain(g, u, v, col, 0.1, tint=(10, 20, 40))
    return col, _zero(g)


def gl_nightfall(g):
    """dusk fade: violet into near black, a soft nebula haze and a scatter of small stars"""
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 0.9, 0.9, 5.0)
    haze = g.noise(vec, w, detail=5.0, rough=0.6, distort=0.4)
    f = g.sin01(g.add(g.mul(v, 1.0), g.mul(haze, 0.18)))
    col = g.ramp(f, [(0.0, (8, 4, 16)), (0.35, (30, 10, 52)), (0.7, (96, 36, 150)), (1.0, (180, 90, 230))])
    col = g.addc(g.mul(g.smooth(haze, 0.55, 0.8), 0.25), col, g.rgb((120, 60, 200)))
    vec2, w2 = g.torus_uv(u, v, 9.0, 9.0, 2.0)
    star = g.voronoi(vec2, w2, "F1", randomness=1.0)
    vec3, w3 = g.torus_uv(u, v, 9.0, 9.0, 31.0)
    pick = g.noise(vec3, w3, detail=1.0)
    s = g.mul(g.smooth(star, 0.1, 0.03), g.smooth(pick, 0.5, 0.58))
    col = g.addc(s, col, g.rgb((255, 240, 255)))
    vec4, w4 = g.torus_uv(u, v, 20.0, 20.0, 6.0)
    star2 = g.voronoi(vec4, w4, "F1", randomness=1.0)
    col = g.addc(g.mul(g.smooth(star2, 0.08, 0.02), 0.7), col, g.rgb((220, 200, 255)))
    return col, _zero(g)


def gl_bone(g):
    """crocodile: irregular domed scutes, wider than tall, in loose rows; ivory with deep umber creases"""
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 1.6, 2.6, 3.0)
    e = g.voronoi(vec, w, "DISTANCE_TO_EDGE", randomness=0.75)
    f1 = g.voronoi(vec, w, "F1", randomness=0.75)
    vec2, w2 = g.torus_uv(u, v, 3.4, 5.0, 8.0)
    e2 = g.voronoi(vec2, w2, "DISTANCE_TO_EDGE", randomness=1.0)
    dome = g.add(g.mul(g.smooth(e, 0.0, 0.16), 0.75), g.mul(g.smooth(f1, 0.45, 0.0), 0.25))
    col = g.ramp(dome, [(0.0, (70, 54, 38)), (0.2, (150, 132, 102)), (0.6, (212, 200, 172)), (1.0, (244, 238, 220))])
    # finer creases cutting some scutes in two
    col = g.mix(g.mul(g.smooth(e2, 0.025, 0.008), 0.45), col, g.rgb((120, 100, 74)))
    col = g.mix(g.smooth(e, 0.03, 0.006), col, g.rgb((54, 40, 28)))
    vec3, w3 = g.torus_uv(u, v, 24, 24, 7.0)
    pore = g.voronoi(vec3, w3, "F1", randomness=1.0)
    col = g.mix(g.mul(g.smooth(pore, 0.1, 0.03), 0.2), col, g.rgb((150, 132, 104)))
    return col, _zero(g)


def gl_cryo(g):
    """ice crystal facets: flat-shaded cells in ice blues, bright edges, a frost bloom"""
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 1.6, 1.6, 4.0)
    cellc = g.voronoi(vec, w, "F1", randomness=1.0, out="Color")
    sep = g.node("ShaderNodeSeparateColor")
    g.link(cellc, sep.inputs[0])
    shade = sep.outputs[0]
    edge = g.voronoi(vec, w, "DISTANCE_TO_EDGE", randomness=1.0)
    col = g.ramp(shade, [(0.0, (60, 110, 160)), (0.35, (110, 170, 214)), (0.7, (170, 216, 240)), (1.0, (226, 244, 252))])
    vec2, w2 = g.torus_uv(u, v, 3.2, 3.2, 8.0)
    edge2 = g.voronoi(vec2, w2, "DISTANCE_TO_EDGE", randomness=1.0)
    col = g.mix(g.mul(g.smooth(edge2, 0.02, 0.006), 0.35), col, g.rgb((240, 252, 255)))
    col = g.mix(g.smooth(edge, 0.03, 0.008), col, g.rgb((250, 254, 255)))
    vec3, w3 = g.torus_uv(u, v, 10, 10, 2.0)
    frost = g.noise(vec3, w3, detail=8.0, rough=0.7)
    col = g.mix(g.mul(g.smooth(frost, 0.55, 0.8), 0.3), col, g.rgb((255, 255, 255)))
    return col, _zero(g)


def gl_gilded(g):
    """guilloche: two families of engraved wave lines crossing in a basket weave, polished gold with a light sweep"""
    u, v = g.uv()
    k, m = 10, 2
    w1 = g.frac(g.mul(g.add(v, g.mul(g.math("SINE", g.mul(u, math.tau * m)), 0.13)), k))
    w2 = g.frac(g.mul(g.add(v, g.mul(g.math("SINE", g.add(g.mul(u, math.tau * m), math.pi)), 0.13)), k))
    # each line a V-cut groove: dark on one wall, bright on the other
    def cut(wv):
        d = sub(g, wv, 0.5)
        dark = g.smooth(absv(g, d), 0.09, 0.02)
        lit = g.mul(g.smooth(d, 0.09, 0.14), g.smooth(d, 0.2, 0.14))
        return dark, lit
    d1, l1 = cut(w1)
    d2, l2 = cut(w2)
    sweep = g.sin01(g.mul(g.add(u, v), 1.0))
    col = g.ramp(sweep, [(0.0, (176, 120, 30)), (0.5, (232, 182, 64)), (1.0, (255, 230, 150))])
    col = g.mix(g.mul(mx(g, d1, d2), 0.85), col, g.rgb((80, 48, 8)))
    col = g.addc(g.mul(mx(g, l1, l2), 0.45), col, g.rgb((255, 240, 190)))
    vec, w = g.torus_uv(u, v, 40, 2, 4.0)
    brush = g.noise(vec, w, detail=3.0)
    col = g.mix(g.mul(g.smooth(brush, 0.45, 0.75), 0.12), col, g.rgb((255, 236, 170)))
    return col, _zero(g)


def gl_dawn(g):
    """sunrise: purple at the top fading through magenta to orange and gold, retro sun bands in the warm half, halftone"""
    u, v = g.uv()
    f = g.sin01(g.add(g.mul(v, 1.0), 0.25))  # 0 at v = 0.5 (dark), 1 at v = 0 / 1 (warm)
    col = g.ramp(f, [(0.0, (34, 14, 70)), (0.3, (98, 28, 112)), (0.55, (200, 50, 96)), (0.78, (255, 120, 48)), (1.0, (255, 196, 84))])
    # retro bands: dark gaps that get thicker towards the warm edge
    bands = g.frac(g.mul(v, 22))
    thick = g.mul(g.smooth(f, 0.55, 1.0), 0.35)
    col = g.mix(g.mul(g.math("LESS_THAN", bands, thick), 0.85), col, g.rgb((60, 16, 76)))
    # halftone dots in the dark half
    dx = sub(g, g.frac(g.mul(u, 40)), 0.5)
    dy = sub(g, g.frac(g.mul(v, 40)), 0.5)
    dd = length(g, dx, dy)
    rad = g.mul(g.smooth(f, 0.5, 0.0), 0.32)
    col = g.mix(g.mul(g.smooth(sub(g, dd, rad), 0.03, -0.03), 0.4), col, g.rgb((255, 110, 160)))
    col = grain(g, u, v, col, 0.1, tint=(20, 6, 30))
    return col, _zero(g)


def gl_recon(g):
    """woodland: layered organic blobs, olive base, green and brown shapes, black branches on top"""
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 1.3, 1.3, 2.0)
    a = g.noise(vec, w, detail=4.0, rough=0.55, distort=0.3)
    vec2, w2 = g.torus_uv(u, v, 1.5, 1.5, 6.0)
    b = g.noise(vec2, w2, detail=4.0, rough=0.55, distort=0.3)
    vec3, w3 = g.torus_uv(u, v, 2.2, 2.2, 11.0)
    c = g.noise(vec3, w3, detail=3.0, rough=0.5, distort=0.4)
    col = g.rgb((96, 104, 66))
    col = g.mix(g.smooth(a, 0.52, 0.54), col, g.rgb((52, 70, 40)))
    col = g.mix(g.smooth(b, 0.56, 0.58), col, g.rgb((104, 78, 50)))
    # black branches: thin ridges of a third noise
    br = absv(g, sub(g, c, 0.5))
    col = g.mix(g.smooth(br, 0.03, 0.02), col, g.rgb((24, 24, 20)))
    col = grain(g, u, v, col, 0.12, tint=(20, 20, 14))
    col = wear(g, u, v, col, 0.12, tint=(150, 150, 120))
    return col, _zero(g)


def gl_frontline(g):
    """tiger stripe: broken horizontal brush strokes, black over olive and brown"""
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 1.1, 1.1, 3.0)
    warp = g.noise(vec, w, detail=3.0)
    vec2, w2 = g.torus_uv(u, v, 2.6, 1.0, 5.0)
    brk = g.noise(vec2, w2, detail=4.0, rough=0.6)
    vec3, w3 = g.torus_uv(u, v, 1.0, 1.0, 9.0)
    base = g.noise(vec3, w3, detail=3.0)
    s = g.sin01(g.add(g.mul(v, 9), g.mul(warp, 2.4)))
    col = g.mix(g.smooth(base, 0.48, 0.52), g.rgb((132, 98, 60)), g.rgb((98, 96, 58)))
    mask = g.mul(g.smooth(s, 0.72, 0.76), g.smooth(brk, 0.4, 0.46))
    col = g.mix(mask, col, g.rgb((26, 22, 16)))
    s2 = g.sin01(g.add(g.mul(v, 9), g.add(g.mul(warp, 2.4), 0.5)))
    mask2 = g.mul(g.smooth(s2, 0.85, 0.88), g.smooth(brk, 0.55, 0.6))
    col = g.mix(mask2, col, g.rgb((60, 44, 28)))
    col = grain(g, u, v, col, 0.12, tint=(20, 16, 10))
    return col, _zero(g)


def gl_viper(g):
    """snakeskin: overlapping kite scales, emerald, with a chain of black diamond saddles edged in lime"""
    u, v = g.uv()
    rows, cols = 14, 10
    rv = g.mul(v, rows)
    odd = g.math("FLOORED_MODULO", g.math("FLOOR", rv), 2.0)
    x = sub(g, g.frac(g.add(g.mul(u, cols), g.mul(odd, 0.5))), 0.5)
    y = g.frac(rv)
    kite = g.add(g.mul(absv(g, x), 1.4), g.mul(absv(g, sub(g, y, 0.45)), 1.0))
    scale = g.smooth(kite, 0.9, 0.3)
    # saddles: a diamond lattice (3 x 3 per tile), edges warped a little
    vec, w = g.torus_uv(u, v, 2.0, 2.0, 4.0)
    wob = g.mul(sub(g, g.noise(vec, w, detail=2.0), 0.5), 0.25)
    sx = g.mul(absv(g, sub(g, g.frac(g.mul(u, 3.0)), 0.5)), 2.0)
    sy = g.mul(absv(g, sub(g, g.frac(g.add(g.mul(v, 3.0), 0.5)), 0.5)), 2.0)
    dia = g.add(g.add(g.mul(sx, 0.8), g.mul(sy, 1.2)), wob)
    base = g.mix(g.smooth(dia, 0.72, 0.68), g.rgb((24, 128, 70)), g.rgb((8, 18, 12)))
    rim = g.mul(g.smooth(dia, 0.66, 0.7), g.smooth(dia, 0.8, 0.76))
    base = g.mix(rim, base, g.rgb((170, 220, 60)))
    col = g.mix(g.smooth(scale, 0.0, 0.5), g.mix(0.6, base, g.rgb((2, 8, 4))), base)
    col = g.addc(g.mul(g.smooth(y, 0.25, 0.0), g.mul(scale, 0.22)), col, g.rgb((140, 220, 160)))
    return col, _zero(g)


def gl_koi(g):
    """wave scallops: rows of overlapping concentric arcs (indigo water, white crests), a few gold flecks"""
    u, v = g.uv()
    rows, cols = 8, 8
    rv = g.mul(v, rows)
    odd = g.math("FLOORED_MODULO", g.math("FLOOR", g.mul(rv, 2.0)), 2.0)
    # scallops: each half row's arcs sit on centres spaced 1/cols, shifted by half on odd half rows
    x = sub(g, g.frac(g.add(g.mul(u, cols), g.mul(odd, 0.5))), 0.5)
    y = g.frac(g.mul(rv, 2.0))
    # distance from the arc centre (bottom of the half-row), in cell units (aspect: half-row is 1/16 tall vs 1/8 wide)
    d = length(g, x, g.mul(y, 0.5))
    ring = g.frac(g.mul(d, 7.0))
    inside = g.smooth(d, 0.5, 0.48)
    lines = g.mul(g.smooth(absv(g, sub(g, ring, 0.5)), 0.28, 0.36), inside)
    col = g.mix(g.smooth(d, 0.0, 0.5), g.rgb((40, 70, 150)), g.rgb((16, 28, 72)))
    col = g.mix(lines, col, g.rgb((228, 236, 248)))
    col = g.mix(g.mul(g.smooth(d, 0.47, 0.5), g.smooth(d, 0.53, 0.5)), col, g.rgb((10, 16, 44)))
    col = grain(g, u, v, col, 0.1, tint=(6, 10, 30))
    return col, _zero(g)


# ---------------------------------------------------------------- leather overlays (greys: multiplied by the tone colour)
def lt_grain(g):
    """pebbled leather: small domed pebbles, darker creases"""
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 7.0, 7.0, 3.0)
    f1 = g.voronoi(vec, w, "F1", randomness=1.0)
    e = g.voronoi(vec, w, "DISTANCE_TO_EDGE", randomness=1.0)
    vec2, w2 = g.torus_uv(u, v, 2.0, 2.0, 9.0)
    n = g.noise(vec2, w2, detail=4.0)
    shade = g.add(g.mul(g.smooth(e, 0.0, 0.12), 0.7), g.mul(g.smooth(f1, 0.4, 0.0), 0.3))
    col = g.ramp(shade, [(0.0, (110, 110, 110)), (0.5, (205, 205, 205)), (1.0, (255, 255, 255))])
    col = g.mix(g.mul(g.smooth(n, 0.4, 0.7), 0.15), col, g.rgb((170, 170, 170)))
    return col, _zero(g)


def lt_suede(g):
    """suede nap: soft brushed streaks and finger-rubbed patches"""
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 30, 3, 4.0)
    st = g.noise(vec, w, detail=5.0, rough=0.6)
    vec2, w2 = g.torus_uv(u, v, 1.5, 1.5, 8.0)
    patch = g.noise(vec2, w2, detail=3.0)
    col = g.ramp(st, [(0.0, (175, 175, 175)), (0.5, (225, 225, 225)), (1.0, (255, 255, 255))])
    col = g.mix(g.mul(g.smooth(patch, 0.45, 0.7), 0.35), col, g.rgb((160, 160, 160)))
    return col, _zero(g)


def lt_grip(g):
    """rubber grip: a grid of raised round dots on a fine matte texture"""
    u, v = g.uv()
    k = 16
    dx = sub(g, g.frac(g.mul(u, k)), 0.5)
    dy = sub(g, g.frac(g.add(g.mul(v, k), g.mul(g.math("FLOORED_MODULO", g.math("FLOOR", g.mul(u, k)), 2.0), 0.5))), 0.5)
    d = length(g, dx, dy)
    dot = g.smooth(d, 0.3, 0.22)
    hl = g.mul(g.smooth(d, 0.2, 0.0), g.smooth(sub(g, dy, dx), -0.2, 0.3))
    col = g.mix(dot, g.rgb((150, 150, 150)), g.rgb((225, 225, 225)))
    col = g.mix(g.mul(hl, 0.6), col, g.rgb((255, 255, 255)))
    col = g.mix(g.mul(g.smooth(d, 0.36, 0.3), g.smooth(d, 0.24, 0.3)), col, g.rgb((90, 90, 90)))
    vec, w = g.torus_uv(u, v, 30, 30, 2.0)
    n = g.noise(vec, w, detail=6.0)
    col = g.mix(g.mul(n, 0.12), col, g.rgb((120, 120, 120)))
    return col, _zero(g)


def lt_croc(g):
    """croc belly: square-ish scales in neat rows, deep creases"""
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 2.0, 2.0, 5.0)
    wu = g.noise(vec, w, detail=3.0)
    uu = g.add(u, g.mul(sub(g, wu, 0.5), 0.03))
    rows, cols = 10, 10
    rv = g.mul(v, rows)
    odd = g.math("FLOORED_MODULO", g.math("FLOOR", rv), 2.0)
    x = g.mul(absv(g, sub(g, g.frac(g.add(g.mul(uu, cols), g.mul(odd, 0.3))), 0.5)), 2.0)
    y = g.mul(absv(g, sub(g, g.frac(rv), 0.5)), 2.0)
    d = g.math("POWER", g.add(g.math("POWER", x, 6.0), g.math("POWER", y, 6.0)), 1.0 / 6.0)
    col = g.ramp(g.smooth(d, 1.0, 0.3), [(0.0, (80, 80, 80)), (0.3, (190, 190, 190)), (1.0, (255, 255, 255))])
    return col, _zero(g)


GLOVES = {
    "gl_blackout": gl_blackout, "gl_desert": gl_desert, "gl_arctic": gl_arctic, "gl_hazard": gl_hazard,
    "gl_medic": gl_medic, "gl_nightfall": gl_nightfall, "gl_bone": gl_bone, "gl_cryo": gl_cryo,
    "gl_gilded": gl_gilded, "gl_dawn": gl_dawn, "gl_recon": gl_recon, "gl_frontline": gl_frontline,
    "gl_viper": gl_viper, "gl_koi": gl_koi,
    "lt_grain": lt_grain, "lt_suede": lt_suede, "lt_grip": lt_grip, "lt_croc": lt_croc,
}
