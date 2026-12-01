"""The 20 skin recipes (tools/skins/skin_tex.py renders them). Each takes the node helper G and returns
(colour socket, hole socket): hole 1 = cut out (the gun's glow colour shows through, Neon in game), 0 everywhere for the
Basic / Uncommon skins (no glow). Everything reads the tile through 4D torus points or integer-periodic maths, so
every tile wraps seamlessly."""
import math


def _zero(g):
    return g.val(0.0)


# ---------------------------------------------------------------- BASIC (no glow)
def urban_camo(g):
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 0.9, 0.9, 1.0)
    n = g.noise(vec, w, detail=3.0, rough=0.5, distort=0.35)
    vec2, w2 = g.torus_uv(u, v, 14, 14, 4.0)
    grit = g.noise(vec2, w2, detail=8.0, rough=0.7)
    col = g.ramp(n, [(0.0, (38, 40, 44)), (0.42, (78, 82, 88)), (0.53, (122, 126, 130)), (0.62, (168, 170, 172))], True)
    col = g.mix(g.mul(g.smooth(grit, 0.55, 0.8), 0.25), col, g.rgb((20, 20, 22)))
    return col, _zero(g)


def desert_tiger(g):
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 1.2, 1.2, 2.0)
    warp = g.noise(vec, w, detail=4.0, rough=0.55)
    vec2, w2 = g.torus_uv(u, v, 3.0, 3.0, 7.0)
    width = g.noise(vec2, w2, detail=2.0)
    s = g.add(g.sin01(g.add(g.mul(u, 5), g.mul(warp, 2.2))), g.mul(width, 0.35))
    col = g.mix(g.smooth(warp, 0.4, 0.65), g.rgb((196, 160, 104)), g.rgb((176, 138, 84)))
    col = g.mix(g.smooth(s, 0.78, 0.86), col, g.rgb((74, 50, 28)))
    col = g.mix(g.mul(g.smooth(s, 0.9, 0.95), 0.9), col, g.rgb((34, 24, 16)))
    return col, _zero(g)


def woodland(g):
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 1.1, 1.1, 3.0)
    n = g.noise(vec, w, detail=3.5, rough=0.55, distort=0.25)
    vec2, w2 = g.torus_uv(u, v, 2.2, 2.2, 9.0)
    n2 = g.noise(vec2, w2, detail=3.0, rough=0.5)
    col = g.ramp(n, [(0.0, (26, 28, 20)), (0.4, (58, 72, 40)), (0.55, (96, 108, 58)), (0.65, (84, 62, 40))], True)
    col = g.mix(g.smooth(n2, 0.62, 0.64), col, g.rgb((26, 26, 20)))
    return col, _zero(g)


def carbon_fibre(g):
    u, v = g.uv()
    k = 14
    cu, cv = g.math("FLOOR", g.mul(u, k)), g.math("FLOOR", g.mul(v, k))
    par = g.math("MODULO", g.add(cu, cv), 2.0)
    hu = g.math("POWER", g.math("SINE", g.mul(g.frac(g.mul(u, k)), math.pi)), 1.5)
    hv = g.math("POWER", g.math("SINE", g.mul(g.frac(g.mul(v, k)), math.pi)), 1.5)
    # each square: a woven bundle lit along its own direction, with fine fibres
    h = g.add(g.mul(par, hu), g.mul(g.math("SUBTRACT", 1.0, par), hv))
    fib = g.add(g.mul(par, g.sin01(g.mul(v, k * 9))), g.mul(g.math("SUBTRACT", 1.0, par), g.sin01(g.mul(u, k * 9))))
    vec, w = g.torus_uv(u, v, 1.0, 1.0, 5.0)
    sheen = g.noise(vec, w, detail=2.0)
    col = g.mix(g.mul(h, 0.9), g.rgb((10, 10, 12)), g.rgb((84, 88, 96)))
    col = g.mix(g.mul(fib, 0.18), col, g.rgb((6, 6, 8)))
    col = g.addc(g.mul(g.smooth(sheen, 0.5, 0.8), 0.22), col, g.rgb((130, 140, 165)))
    return col, _zero(g)



def arctic_digital(g):
    u, v = g.uv()
    qu, qv = g.quant(u, 56), g.quant(v, 56)
    vec, w = g.torus_uv(qu, qv, 1.2, 1.2, 6.0)
    n = g.noise(vec, w, detail=3.0, rough=0.6, distort=0.2)
    col = g.ramp(n, [(0.0, (236, 239, 243)), (0.45, (192, 200, 208)), (0.56, (132, 142, 152)), (0.64, (82, 90, 100))], True)
    return col, _zero(g)


# ---------------------------------------------------------------- UNCOMMON (no glow)
def spider_web(g):
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 0.8, 0.8, 2.0)
    warp = g.noise(vec, w, detail=3.0)
    vec2, w2 = g.torus_uv(u, v, 1.05, 1.05, 2.0)
    edge = g.voronoi(vec2, g.add(w2, g.mul(warp, 0.6)), "DISTANCE_TO_EDGE", randomness=0.9)
    vec3, w3 = g.torus_uv(u, v, 2.6, 2.6, 8.0)
    edge2 = g.voronoi(vec3, w3, "DISTANCE_TO_EDGE", randomness=1.0)
    vec4, w4 = g.torus_uv(u, v, 4.0, 4.0, 3.0)
    mott = g.noise(vec4, w4, detail=6.0, rough=0.65)
    col = g.mix(g.smooth(mott, 0.35, 0.7), g.rgb((70, 4, 10)), g.rgb((150, 14, 22)))
    col = g.mix(g.smooth(edge2, 0.03, 0.012), col, g.rgb((40, 2, 6)))
    col = g.mix(g.smooth(edge, 0.03, 0.014), col, g.rgb((12, 0, 2)))
    col = g.addc(g.mul(g.smooth(edge, 0.09, 0.03), 0.25), col, g.rgb((255, 40, 50)))
    return col, _zero(g)


def rust_bucket(g):
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 1.3, 1.3, 4.0)
    patch = g.noise(vec, w, detail=6.0, rough=0.62, distort=0.3)
    vec2, w2 = g.torus_uv(u, v, 30.0, 1.2, 9.0)
    scratch = g.noise(vec2, w2, detail=2.0)
    vec3, w3 = g.torus_uv(u, v, 12, 12, 1.0)
    grain = g.noise(vec3, w3, detail=8.0, rough=0.7)
    metal = g.mix(g.smooth(grain, 0.4, 0.7), g.rgb((62, 70, 78)), g.rgb((92, 100, 108)))
    rust = g.ramp(grain, [(0.0, (90, 36, 14)), (0.5, (140, 62, 24)), (1.0, (190, 100, 40))])
    col = g.mix(g.smooth(patch, 0.5, 0.58), metal, rust)
    col = g.mix(g.mul(g.smooth(scratch, 0.68, 0.72), 0.7), col, g.rgb((170, 176, 182)))
    return col, _zero(g)


def hazard(g):
    u, v = g.uv()
    s = g.frac(g.mul(g.add(u, v), 7.0))
    stripe = g.mul(g.smooth(s, 0.46, 0.5), g.smooth(s, 0.98, 0.95))
    vec, w = g.torus_uv(u, v, 2.0, 2.0, 5.0)
    chip = g.noise(vec, w, detail=8.0, rough=0.7)
    vec2, w2 = g.torus_uv(u, v, 6.0, 6.0, 2.0)
    grime = g.noise(vec2, w2, detail=6.0)
    col = g.mix(stripe, g.rgb((236, 186, 20)), g.rgb((22, 20, 18)))
    col = g.mix(g.mul(g.smooth(chip, 0.66, 0.7), 0.95), col, g.rgb((110, 112, 114)))
    col = g.mix(g.mul(g.smooth(grime, 0.5, 0.8), 0.35), col, g.rgb((40, 32, 20)))
    return col, _zero(g)


def cobalt_ripple(g):
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 1.0, 1.0, 3.0)
    n = g.noise(vec, w, detail=3.0, rough=0.5)
    s = g.sin01(g.add(g.mul(v, 6), g.mul(n, 3.0)))
    vec2, w2 = g.torus_uv(u, v, 2.4, 2.4, 6.0)
    caust = g.voronoi(vec2, w2, "SMOOTH_F1", randomness=1.0)
    col = g.ramp(s, [(0.0, (8, 20, 64)), (0.5, (30, 76, 190)), (1.0, (110, 170, 255))])
    col = g.addc(g.mul(g.smooth(caust, 0.25, 0.05), 0.35), col, g.rgb((170, 215, 255)))
    return col, _zero(g)


def copper_patina(g):
    """weathered copper: warm metal with green-blue verdigris creeping over it"""
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 8, 8, 1.0)
    grain = g.noise(vec, w, detail=8.0, rough=0.7)
    metal = g.ramp(grain, [(0.0, (120, 60, 30)), (0.5, (184, 100, 52)), (1.0, (230, 150, 90))])
    vec2, w2 = g.torus_uv(u, v, 1.3, 1.3, 6.0)
    patch = g.noise(vec2, w2, detail=7.0, rough=0.65, distort=0.3)
    vec3, w3 = g.torus_uv(u, v, 5, 5, 2.0)
    speck = g.noise(vec3, w3, detail=6.0)
    pat = g.ramp(speck, [(0.0, (40, 120, 100)), (0.5, (80, 170, 140)), (1.0, (140, 210, 180))])
    return g.mix(g.smooth(patch, 0.5, 0.56), metal, pat), _zero(g)


# ---------------------------------------------------------------- UNIQUE (glow)
def toxic_cells(g):
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 1.1, 1.1, 2.0)
    edge = g.voronoi(vec, w, "DISTANCE_TO_EDGE", randomness=0.8)
    vec2, w2 = g.torus_uv(u, v, 3, 3, 5.0)
    bub = g.noise(vec2, w2, detail=5.0)
    vec3, w3 = g.torus_uv(u, v, 5.0, 5.0, 8.0)
    spot = g.voronoi(vec3, w3, "F1", randomness=1.0)
    base = g.mix(g.smooth(bub, 0.4, 0.7), g.rgb((6, 18, 8)), g.rgb((18, 40, 14)))
    base = g.mix(g.mul(g.smooth(spot, 0.18, 0.08), 0.6), base, g.rgb((40, 90, 20)))
    col = g.addc(g.mul(g.smooth(edge, 0.07, 0.0), 0.3), base, g.rgb((120, 255, 60)))
    return col, g.smooth(edge, 0.026, 0.017)



def circuit(g):
    u, v = g.uv()
    k = 12
    qu, qv = g.quant(u, k), g.quant(v, k)
    vecr, wr = g.torus_uv(qu, qv, 3.0, 3.0, 2.0)
    pickH = g.smooth(g.noise(vecr, wr, detail=0.0), 0.5, 0.52)
    vecc, wc = g.torus_uv(qu, qv, 3.0, 3.0, 7.0)
    pickV = g.smooth(g.noise(vecc, wc, detail=0.0), 0.52, 0.54)
    fy = g.frac(g.mul(v, k))
    fx = g.frac(g.mul(u, k))
    lineH = g.mul(g.mul(g.smooth(fy, 0.44, 0.47), g.smooth(fy, 0.56, 0.53)), pickH)
    lineV = g.mul(g.mul(g.smooth(fx, 0.44, 0.47), g.smooth(fx, 0.56, 0.53)), pickV)
    dx = g.math("ABSOLUTE", g.math("SUBTRACT", fx, 0.5))
    dy = g.math("ABSOLUTE", g.math("SUBTRACT", fy, 0.5))
    ring = g.math("SQRT", g.add(g.mul(dx, dx), g.mul(dy, dy)))
    pad = g.mul(g.mul(g.smooth(ring, 0.17, 0.14), g.smooth(ring, 0.06, 0.09)), g.math("MAXIMUM", pickH, pickV))
    hole = g.math("MAXIMUM", g.math("MAXIMUM", lineH, lineV), pad)
    vec, w = g.torus_uv(u, v, 4, 4, 1.0)
    board = g.noise(vec, w, detail=4.0)
    col = g.mix(g.smooth(board, 0.4, 0.7), g.rgb((6, 24, 20)), g.rgb((12, 40, 32)))
    glow = g.mul(g.math("MAXIMUM", g.mul(g.smooth(fy, 0.3, 0.46), g.smooth(fy, 0.7, 0.54)), g.mul(g.smooth(fx, 0.3, 0.46), g.smooth(fx, 0.7, 0.54))), 0.0)
    col = g.addc(g.mul(g.math("MAXIMUM", g.mul(g.smooth(fy, 0.36, 0.47), g.smooth(fy, 0.64, 0.53)), 0.0), g.math("MAXIMUM", pickH, 0.0)), col, g.rgb((0, 60, 70)))
    return g.addc(glow, col, g.rgb((0, 0, 0))), hole



def dragon_scale(g):
    u, v = g.uv()
    # overlapping scales: rows of round cells, each shaded dark at its lower rim, a thin gold seam between
    k = 9
    row = g.math("FLOOR", g.mul(v, k))
    shift = g.mul(g.math("MODULO", row, 2.0), 0.5)
    cx = g.frac(g.add(g.mul(u, k), shift))
    cy = g.frac(g.mul(v, k))
    dx = g.math("SUBTRACT", cx, 0.5)
    dy = g.math("SUBTRACT", cy, 0.15)
    d = g.math("SQRT", g.add(g.mul(dx, dx), g.mul(g.mul(dy, dy), 0.8)))
    col = g.ramp(g.smooth(d, 0.1, 0.78), [(0.0, (220, 52, 28)), (0.55, (130, 16, 14)), (1.0, (34, 4, 6))])
    vec, w = g.torus_uv(u, v, 4, 4, 3.0)
    n = g.noise(vec, w, detail=6.0)
    col = g.mix(g.mul(g.smooth(n, 0.5, 0.8), 0.3), col, g.rgb((255, 120, 60)))
    rim = g.mul(g.smooth(d, 0.66, 0.7), g.smooth(d, 0.78, 0.74))
    return col, rim



def marble(g):
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 0.7, 0.7, 3.0)
    n = g.noise(vec, w, detail=5.0, rough=0.55, distort=0.6)
    vein = g.math("ABSOLUTE", g.math("SINE", g.mul(n, 14.0)))
    vec2, w2 = g.torus_uv(u, v, 2.0, 2.0, 8.0)
    cloud = g.noise(vec2, w2, detail=5.0)
    vec3, w3 = g.torus_uv(u, v, 1.6, 1.6, 5.0)
    n2 = g.noise(vec3, w3, detail=6.0, distort=0.8)
    vein2 = g.math("ABSOLUTE", g.math("SINE", g.mul(n2, 20.0)))
    col = g.mix(g.smooth(cloud, 0.4, 0.7), g.rgb((10, 10, 12)), g.rgb((36, 34, 40)))
    col = g.mix(g.mul(g.smooth(vein2, 0.06, 0.02), 0.5), col, g.rgb((120, 116, 110)))
    col = g.addc(g.mul(g.smooth(vein, 0.2, 0.0), 0.55), col, g.rgb((230, 180, 80)))
    return col, g.smooth(vein, 0.07, 0.035)



def frostbite(g):
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 1.0, 1.0, 2.0)
    e1 = g.voronoi(vec, w, "DISTANCE_TO_EDGE", randomness=1.0)
    vec2, w2 = g.torus_uv(u, v, 2.4, 2.4, 6.0)
    e2 = g.voronoi(vec2, w2, "DISTANCE_TO_EDGE", randomness=1.0)
    vec3, w3 = g.torus_uv(u, v, 5, 5, 1.0)
    frost = g.noise(vec3, w3, detail=8.0, rough=0.7)
    col = g.ramp(frost, [(0.0, (90, 140, 190)), (0.5, (160, 200, 235)), (1.0, (230, 244, 255))])
    col = g.mix(g.mul(g.smooth(e2, 0.03, 0.01), 0.75), col, g.rgb((40, 90, 150)))
    col = g.mix(g.mul(g.smooth(e1, 0.06, 0.02), 0.8), col, g.rgb((20, 60, 120)))
    return col, g.smooth(e1, 0.026, 0.014)


# ---------------------------------------------------------------- EPIC
def neon_lattice(g):
    """black carbon with a double-line pink lattice cut out (the neon shows through), a painted halo"""
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 0.95, 0.95, 0.0)
    edge = g.voronoi(vec, w, "DISTANCE_TO_EDGE", randomness=0.25)
    inner = g.smooth(edge, 0.026, 0.018)
    band = g.mul(g.smooth(edge, 0.052, 0.060), g.smooth(edge, 0.080, 0.072))
    hole = g.math("MAXIMUM", inner, band)
    vec2, w2 = g.torus_uv(u, v, 46.0, 46.0, 3.0)
    grain = g.noise(vec2, w2, detail=2.0, rough=0.4)
    vec3, w3 = g.torus_uv(u, v, 5.0, 5.0, 9.0)
    cloud = g.noise(vec3, w3, detail=6.0, rough=0.6)
    base = g.mix(g.smooth(grain, 0.35, 0.65), g.rgb((10, 9, 14)), g.rgb((24, 20, 30)))
    base = g.mix(g.mul(g.smooth(cloud, 0.45, 0.7), 0.5), base, g.rgb((34, 18, 36)))
    col = g.addc(g.mul(g.smooth(edge, 0.10, 0.0), 0.32), base, g.rgb((255, 70, 190)))
    return col, hole


def inferno(g):
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 0.9, 0.9, 3.0)
    warp = g.noise(vec, w, detail=3.0)
    vec2, w2 = g.torus_uv(u, v, 1.2, 1.2, 1.0)
    edge = g.voronoi(vec2, g.add(w2, g.mul(warp, 0.8)), "DISTANCE_TO_EDGE", randomness=1.0)
    vec3, w3 = g.torus_uv(u, v, 4, 4, 5.0)
    rock = g.noise(vec3, w3, detail=7.0, rough=0.65)
    col = g.mix(g.smooth(rock, 0.35, 0.75), g.rgb((14, 10, 10)), g.rgb((46, 36, 32)))
    col = g.addc(g.mul(g.smooth(edge, 0.14, 0.0), 0.55), col, g.rgb((255, 110, 20)))
    col = g.addc(g.mul(g.smooth(edge, 0.05, 0.0), 0.5), col, g.rgb((255, 220, 90)))
    return col, g.smooth(edge, 0.03, 0.018)


def galaxy(g):
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 0.8, 0.8, 2.0)
    neb = g.noise(vec, w, detail=6.0, rough=0.6, distort=0.5)
    vec2, w2 = g.torus_uv(u, v, 1.6, 1.6, 7.0)
    neb2 = g.noise(vec2, w2, detail=5.0, rough=0.55)
    col = g.ramp(neb, [(0.0, (3, 3, 12)), (0.45, (26, 10, 64)), (0.6, (110, 36, 160)), (0.75, (230, 90, 200))])
    col = g.addc(g.mul(g.smooth(neb2, 0.55, 0.8), 0.4), col, g.rgb((40, 120, 255)))
    vec3, w3 = g.torus_uv(u, v, 6.0, 6.0, 4.0)
    star = g.voronoi(vec3, w3, "F1", randomness=1.0)
    vec4, w4 = g.torus_uv(u, v, 2.2, 2.2, 11.0)
    big = g.voronoi(vec4, w4, "F1", randomness=1.0)
    stars = g.math("MAXIMUM", g.smooth(star, 0.11, 0.07), g.smooth(big, 0.13, 0.08))
    col = g.addc(g.mul(g.math("MAXIMUM", g.smooth(star, 0.25, 0.08), g.smooth(big, 0.3, 0.1)), 0.5), col, g.rgb((200, 200, 255)))
    return col, stars


# ---------------------------------------------------------------- LEGENDARY
def prism(g):
    u, v = g.uv()
    # holographic foil: hue swims with two noise layers over a dark base, cut into shards that catch the light
    vec, w = g.torus_uv(u, v, 0.7, 0.7, 5.0)
    n = g.noise(vec, w, detail=3.0, distort=0.6)
    vec2, w2 = g.torus_uv(u, v, 1.8, 1.8, 9.0)
    n2 = g.noise(vec2, w2, detail=4.0)
    hue = g.frac(g.add(g.mul(n, 2.4), g.mul(n2, 0.8)))
    hsv = g.node("ShaderNodeCombineColor", mode="HSV")
    g.link(hue, hsv.inputs[0])
    hsv.inputs[1].default_value = 0.85
    g.link(g.add(g.mul(g.smooth(n2, 0.3, 0.7), 0.45), 0.5), hsv.inputs[2])
    vec3, w3 = g.torus_uv(u, v, 1.4, 1.4, 2.0)
    shard = g.voronoi(vec3, w3, "DISTANCE_TO_EDGE", randomness=1.0)
    col = g.mix(g.mul(g.smooth(shard, 0.05, 0.0), 0.7), hsv.outputs[0], g.rgb((12, 8, 24)))
    vec4, w4 = g.torus_uv(u, v, 6.0, 6.0, 7.0)
    spark = g.voronoi(vec4, w4, "F1", randomness=1.0)
    hole = g.math("MAXIMUM", g.smooth(shard, 0.014, 0.007), g.smooth(spark, 0.06, 0.04))
    return col, hole


# ---------------------------------------------------------------- EXCLUSIVE
def outbreak(g):
    """a biohazard leak: black resin, thin branching acid veins (cut out: they glow) and drifting spores; no red"""
    u, v = g.uv()
    vec, w = g.torus_uv(u, v, 0.9, 0.9, 2.0)
    warp = g.noise(vec, w, detail=3.0)
    vein = g.voronoi(vec, g.add(w, g.mul(warp, 1.4)), "DISTANCE_TO_EDGE", randomness=1.0)
    vec2, w2 = g.torus_uv(u, v, 2.0, 2.0, 7.0)
    vein2 = g.voronoi(vec2, g.add(w2, g.mul(warp, 1.0)), "DISTANCE_TO_EDGE", randomness=1.0)
    vec3, w3 = g.torus_uv(u, v, 5.0, 5.0, 4.0)
    spore = g.voronoi(vec3, w3, "F1", randomness=1.0)
    vec4, w4 = g.torus_uv(u, v, 3.0, 3.0, 9.0)
    resin = g.noise(vec4, w4, detail=6.0, rough=0.6)
    col = g.mix(g.smooth(resin, 0.3, 0.75), g.rgb((4, 8, 8)), g.rgb((16, 30, 26)))
    col = g.addc(g.mul(g.smooth(vein, 0.09, 0.0), 0.4), col, g.rgb((150, 255, 40)))
    col = g.addc(g.mul(g.smooth(vein2, 0.04, 0.0), 0.3), col, g.rgb((60, 220, 160)))
    hole = g.math("MAXIMUM", g.smooth(vein, 0.016, 0.009), g.smooth(spore, 0.07, 0.05))
    return col, hole



SKINS = {
    "urban_camo": urban_camo, "desert_tiger": desert_tiger, "woodland": woodland, "carbon_fibre": carbon_fibre,
    "arctic_digital": arctic_digital,
    "spider_web": spider_web, "rust_bucket": rust_bucket, "hazard": hazard, "cobalt_ripple": cobalt_ripple,
    "copper_patina": copper_patina,
    "toxic_cells": toxic_cells, "circuit": circuit, "dragon_scale": dragon_scale, "marble": marble,
    "frostbite": frostbite,
    "neon_lattice": neon_lattice, "inferno": inferno, "galaxy": galaxy,
    "prism": prism,
    "outbreak": outbreak,
}
