# Last Stop v2 prop kit, part 4: polish round (2026-11-23). Real product meshes with printed labels from ONE shared atlas
# (textures/laststop_atlas.png -> Roblox TextureID set by BuildLevel2 on *_Glow_label/_Glow_print/_Glow_crack parts),
# visible glass, real swinging door leaves, hero props rebuilt from real parts. Overrides earlier parts by name.
from ls_props3 import *
import ls_props, ls_props2, ls_props3
import bmesh, bpy, os
from mathutils import Matrix
from pro_lib import MB, hull, tube

HERE = os.path.dirname(os.path.abspath(__file__))
ATLAS = os.path.join(HERE, 'textures', 'laststop_atlas.png')
for k in ('label', 'print', 'crack'):
    G.GLOW[k] = '#ffffff'; G.GLOW_E[k] = 0.0

# preview: atlas keys get the real atlas texture (Roblox gets it through TextureID)
_mats0 = G.materials
def _materials():
    M = _mats0()
    if not M.get('_atlas'):
        img = bpy.data.images.load(ATLAS, check_existing=True)
        for k in ('label', 'print', 'crack'):
            m = bpy.data.materials.new('Atlas_' + k); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']
            t = nt.nodes.new('ShaderNodeTexImage'); t.image = img
            nt.links.new(t.outputs['Color'], b.inputs['Base Color'])
            if k == 'crack':
                nt.links.new(t.outputs['Alpha'], b.inputs['Alpha'])
                try: m.blend_method = 'BLEND'
                except Exception: pass
            b.inputs['Roughness'].default_value = .6
            M[k] = m
        M['_atlas'] = True
    return M
G.materials = _materials

# ------------------------------------------------------------------ atlas UV helpers
def cell_uv(cx, cy, pad=.004):
    """atlas cell (col, row from the top) -> (u0, v0, u1, v1), v up from the image bottom"""
    return (cx / 4 + pad, 1 - (cy + 1) / 4 + pad, (cx + 1) / 4 - pad, 1 - cy / 4 - pad)
LABELS = [(i % 4, i // 4) for i in range(8)]
PRINTS = [(i, 2) for i in range(4)]
CRACKS = [(0, 3), (1, 3)]
FLYER, SHEET = (2, 3), (3, 3)

def planar_uv(cell, axis_u, axis_v, lo_u, hi_u, lo_v, hi_v):
    """shade fn: project loop verts on two axes (0 x, 1 y, 2 z, sign by tuple (axis, sign)) into the cell"""
    u0, v0, u1, v1 = cell_uv(*cell)
    def f(face):
        out = []
        for l in face.loops:
            co = l.vert.co
            a = co[axis_u[0]] * axis_u[1]; b = co[axis_v[0]] * axis_v[1]
            tu = clamp((a - lo_u) / (hi_u - lo_u)); tv = clamp((b - lo_v) / (hi_v - lo_v))
            out.append((u0 + (u1 - u0) * tu, v0 + (v1 - v0) * tv))
        return out
    return f

def add_print(P, bm, cell, key, axis_u, axis_v, lo_u, hi_u, lo_v, hi_v):
    P.glow.setdefault(key, MB()).add(bm, planar_uv(cell, axis_u, axis_v, lo_u, hi_u, lo_v, hi_v))

def label_band(P, r, y0, y1, cell, sides=8, key='label', off=(0, 0, 0), rot=None):
    """wrap-around label: open cylinder band, u = angle round the axis, v = height (one atlas cell)"""
    u0, v0, u1, v1 = cell_uv(*cell)
    bm = bmesh.new(); ring0 = []; ring1 = []
    for k in range(sides + 1):
        a = k * math.tau / sides
        ring0.append(bm.verts.new((math.cos(a) * r, y0, math.sin(a) * r))); ring1.append(bm.verts.new((math.cos(a) * r, y1, math.sin(a) * r)))
    uvs = {}
    for k in range(sides):
        f = bm.faces.new((ring0[k], ring0[k + 1], ring1[k + 1], ring1[k]))
        uvs[f] = [(u0 + (u1 - u0) * k / sides, v0), (u0 + (u1 - u0) * (k + 1) / sides, v0), (u0 + (u1 - u0) * (k + 1) / sides, v1), (u0 + (u1 - u0) * k / sides, v1)]
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.normal_update()
    for f in bm.faces:
        if f.normal.dot(f.calc_center_median() - V(0, f.calc_center_median().y, 0)) < 0: f.normal_flip()
    # keep the uv list aligned with loops after possible flips
    def fn(face, _m={id(f): uvs[f] for f in uvs}):
        base = _m.get(id(face))
        if base is None: return [(u0, v0)] * len(face.loops)
        return base if len(base) == len(face.loops) else [(u0, v0)] * len(face.loops)
    if rot: at(bm, (0, 0, 0), rot)
    at(bm, off)
    P.glow.setdefault(key, MB()).add(bm, fn)

# ------------------------------------------------------------------ product family (real silhouettes, labels from the atlas)
def _xf(bm, loc, rot):
    for r in rot: at(bm, (0, 0, 0), r)
    return at(bm, loc)

import kitlib as _kl
def _sub_emit(self, P, loc=(0, 0, 0), rots=()):
    for bm, sh, sm in self.items:
        b2 = bm.copy()
        for r in rots: at(b2, (0, 0, 0), r)
        at(b2, loc)
        if sm == 'glow': P.gadd(b2, sh)
        elif sm == 'atlas':
            fn, key = sh
            if hasattr(P, 'glow'): P.glow.setdefault(key, MB()).add(b2, fn)
            else: P.items.append((b2, sh, 'atlas'))
        else: P.add(b2, sh, sm)
_kl.Sub.emit = _sub_emit

class Item:
    """accumulates one product (solid pieces + label pieces) in local space, then emits into a prop with a transform"""
    def __init__(self): self.s = []; self.g = []
    def add(self, bm, sh, sm=False): self.s.append((bm, sh, sm))
    def lab(self, bm, fn, key='label'):
        # bake the atlas UVs NOW, in the item's local space (after the transform the planar/angle maps would clamp)
        uvs = [fn(f) for f in bm.faces]; it = {'i': 0}
        def baked(face, uvs=uvs, it=it):
            r = uvs[it['i'] % len(uvs)]; it['i'] += 1; return r
        self.g.append((bm, baked, key))
    def emit(self, P, loc, rots, settle=None):
        if settle is not None:                                     # rest ON the floor: lowest vertex at y = settle
            for bm, _, _ in self.s: _xf(bm, loc, rots)
            for bm, _, _ in self.g: _xf(bm, loc, rots)
            lo = min([v.co.y for bm, _, _ in self.s for v in bm.verts] + [v.co.y for bm, _, _ in self.g for v in bm.verts])
            for bm, _, _ in self.s + self.g: at(bm, (0, settle + .004 - lo, 0))
            loc, rots = (0, 0, 0), []
        for bm, sh, sm in self.s: P.add(_xf(bm, loc, rots), sh, sm)
        for bm, fn, key in self.g:
            if hasattr(P, 'glow'): P.glow.setdefault(key, MB()).add(_xf(bm, loc, rots), fn)
            else: P.items.append((_xf(bm, loc, rots), (fn, key), 'atlas'))

def band_bm(r, y0, y1, cell, sides=8):
    u0, v0, u1, v1 = cell_uv(*cell); bm = bmesh.new(); r0 = []; r1 = []
    for k in range(sides + 1):
        a = k * math.tau / sides
        r0.append(bm.verts.new((math.cos(a) * r, y0, -math.sin(a) * r))); r1.append(bm.verts.new((math.cos(a) * r, y1, -math.sin(a) * r)))
    for k in range(sides): bm.faces.new((r0[k], r0[k + 1], r1[k + 1], r1[k]))
    bm.normal_update()
    for f in bm.faces:
        c = f.calc_center_median()
        if f.normal.dot(V(c.x, 0, c.z)) < 0: f.normal_flip()
    def fn(face):
        out = []
        for l in face.loops:
            co = l.vert.co; a = math.atan2(-co.z, co.x) % math.tau
            out.append((u0 + (u1 - u0) * a / math.tau, v0 + (v1 - v0) * clamp((co.y - y0) / (y1 - y0))))
        return out
    return bm, fn

def item_bottle(rng, col, cell, big=False):
    it = Item(); r = (.13 if big else .1) * rng.uniform(.95, 1.05); h = (1.05 if big else .78) * rng.uniform(.95, 1.05)
    prof = [(r, 0), (r, h * .55), (r * .42, h * .78), (r * .3, h * .9), (0, h * .92)]
    it.add(lathe(prof, 5), S('glass', base=.55, up=.25, jit=0), True)
    it.add(at(cyl(r * .36, h * .07, 5), (0, h * .9, 0)), S(col, base=.45, up=.2, jit=0), True)           # cap
    b, fn = band_bm(r * 1.03, h * .16, h * .5, cell, 5); it.lab(b, fn)
    return it, r * 2

def item_can(rng, col, cell):
    it = Item(); r = .11; h = .4
    it.add(lathe([(r, 0), (r, h - .04), (r * .82, h), (0, h - .01)], 6), S('steel', base=.75, up=.25, jit=0), True)
    it.add(quad(.06, .09, 'y', h + .003, 0, .02), S('steel', base=.9, up=0, jit=0))                        # pull tab
    b, fn = band_bm(r * 1.02, .035, h - .045, cell, 6); it.lab(b, fn)
    return it, r * 2

def item_bag(rng, col, cell):
    it = Item(); w = rng.uniform(.42, .55); h = rng.uniform(.6, .8); d = .16
    pts = []
    for t in (0, .5, 1.0):
        fat = d * (1 - abs(t - .5) * 1.6) if .1 < t < .9 else .015
        for sx in (-1, 1):
            for sz in (-1, 1): pts.append(V(sx * w / 2 * (.92 if t in (0, 1.0) else 1), h * t, sz * max(.015, fat)))
    it.add(hull(pts), S(col, base=.55, up=.3, jit=.05, seed=rng.randint(0, 99)))
    for y in (h * .04, h * .96):                                   # crimped seals: zigzag strips
        z = bmesh.new(); vs = []
        for k in range(5):
            x = -w / 2 + k * w / 4; vs.append(z.verts.new((x, y + (.03 if k % 2 else -.03), -.03)))
        for k in range(4):
            a, b2 = vs[k], vs[k + 1]
            a2 = z.verts.new((a.co.x, a.co.y, .03)); b3 = z.verts.new((b2.co.x, b2.co.y, .03))
            z.faces.new((a, b2, b3, a2))
        it.add(z, S(col, base=.35, up=0, jit=0))
    q = quad(w * .82, h * .55, 'z', -d * .92, 0, h * .5); it.lab(q, planar_uv(cell, (0, 1), (1, 1), -w * .41, w * .41, h * .225, h * .775))
    return it, w

def item_box(rng, col, cell):
    it = Item(); w, h, d = rng.uniform(.36, .48), rng.uniform(.62, .95), rng.uniform(.18, .26)
    it.add(at(box((w, h, d), 0), (0, h / 2, 0)), S(col, base=.5, up=.2, jit=.04, seed=rng.randint(0, 99)))   # closed: it may lie tipped
    q = quad(w - .03, h - .04, 'z', -d / 2 - .006, 0, h / 2); it.lab(q, planar_uv(cell, (0, 1), (1, 1), -w / 2, w / 2, .02, h - .02))
    return it, w

def item_jug(rng, col, cell):
    it = Item(); w = .34; h = .82
    it.add(at(box((w, h * .8, w), 0), (0, h * .4, 0)), S('cream', base=.85, up=.15, jit=0))
    it.add(lathe([(w * .5, h * .8), (w * .14, h * .93), (w * .14, h), (0, h)], 6), S('cream', base=.85, up=.15, jit=0), True)
    it.add(at(cyl(w * .16, .07, 6), (0, h, 0)), S(col, base=.5, up=.2, jit=0), True)
    T(P=it, pts=None, r=None, col=None) if False else None
    it.add(tube([V(w * .3, h * .45, w * .5), V(w * .52, h * .62, w * .55), V(w * .3, h * .8, w * .45)], .035, 4), S('cream', base=.8, up=.1, jit=0), True)   # handle
    q = quad(w * .8, h * .38, 'z', -w / 2 - .005, 0, h * .38); it.lab(q, planar_uv(cell, (0, 1), (1, 1), -w * .4, w * .4, h * .19, h * .57))
    return it, w

def item_bar(rng, col, cell):
    it = Item(); w, h, d = .46, .1, .14
    it.add(drop_bottom(at(box((w - .06, h, d), 0), (0, h / 2, 0))), S(col, base=.45, up=.3, jit=0))
    for sx in (-1, 1):                                             # crimped wrapper ends
        it.add(at(box((.05, h * .4, d * 1.1), 0), (sx * (w / 2 - .02), h / 2, 0)), S(col, base=.35, up=.1, jit=0))
    q = quad(w - .1, d - .02, 'y', h + .006, 0, 0); it.lab(q, planar_uv(cell, (0, 1), (2, -1), -(w - .1) / 2, (w - .1) / 2, -(d - .02) / 2, (d - .02) / 2))
    return it, d + .02

def item_cup(rng, col, cell):
    it = Item(); r0, r1, h = .1, .14, .46
    it.add(lathe([(r0, 0), (r1, h), (0, h + .01)], 6), S('cream', base=.85, up=.2, jit=0), True)
    it.add(lathe([(r1 * 1.08, h), (r1 * .5, h + .09), (0, h + .1)], 6), S(col, base=.5, up=.25, jit=0), True)  # lid
    b, fn = band_bm(r0 * 1.2, .1, .34, cell, 6); it.lab(b, fn)
    return it, r1 * 2

KINDS = {'bottle': item_bottle, 'big': lambda r, c, l: item_bottle(r, c, l, True), 'can': item_can, 'bag': item_bag, 'box': item_box,
         'jug': item_jug, 'bar': item_bar, 'cup': item_cup}

def product(s, rng, kind, x, y, z, col, face=-1, tip=False, cell=None):
    """one product facing at (x, y, z), front toward `face` (-1 = -z). tip = lying on its side (spills)."""
    cell = cell or rng.choice(LABELS)
    it, w = KINDS[kind](rng, col, cell)
    yaw = (0 if face < 0 else 180) + rng.uniform(-6, 6)
    if tip:
        if kind in ('box', 'bag', 'jug'):                          # flat things lie on their back or front
            rots = [(rng.choice((-90, 90)) + rng.uniform(-4, 4), 0, rng.uniform(-6, 6)), (0, rng.uniform(0, 360), 0)]
        elif kind == 'bar':
            rots = [(0, 0, rng.uniform(-3, 3)), (0, rng.uniform(0, 360), 0)]
        else:                                                      # round things lie on their side
            rots = [(0, 0, 90 * rng.choice((-1, 1)) + rng.uniform(-3, 3)), (0, rng.uniform(0, 360), 0)]
        it.emit(s, (x, 0, z), rots, settle=y)
    else:
        it.emit(s, (x + rng.uniform(-.02, .02), y, z + rng.uniform(-.03, .03)), [(0, yaw, 0)])
    return w

def stock_shelf(s, rng, x0, x1, y, zc, face=-1, kinds=('box', 'bag', 'box', 'bottle', 'can', 'bar'), fill=.86, depth_rows=1, dz=.35):
    """2-4 facings per product group, slight random offset + turn, looted gaps"""
    x = x0 + .08
    while x < x1 - .55:                                                  # nothing hangs off the shelf end
        kind = rng.choice(kinds); col = rng.choice(PROD_COLS); cell = rng.choice(LABELS); n = rng.randint(2, 4)
        for _ in range(n):
            if x > x1 - .55: break
            if rng.random() > fill:
                x += .45; continue
            w = product(s, rng, kind, x + .22, y, zc, col, face, False, cell)
            x += w + .05
ls_props.product = product; ls_props.stock_shelf = stock_shelf

# ------------------------------------------------------------------ spills (real items on the floor) + broken bottle
def spill(seed=1, n=16, R=3.2):
    """items lying on their sides at random yaw resting on the floor, a few rolled away, crushed bags, a broken bottle in
    a dark liquid puddle"""
    rng = random.Random(seed); P = Prop('Spill_s%d' % seed)
    for k in range(n):                                           # fan toward -z from the source (shelf/counter at z 0)
        a = -math.pi / 2 + rng.uniform(-.9, .9); d = .4 + R * rng.random() ** 1.6 * (1.5 if k % 6 == 0 else 1)
        x, z = math.cos(a) * d * 1.3, math.sin(a) * d
        kind = rng.choice(['bottle', 'can', 'can', 'box', 'bag', 'bar', 'cup'])
        if False:                                                  # (stepped-on bags read as red bent shapes: removed)
            it, _ = item_bag(rng, rng.choice(PROD_COLS), rng.choice(LABELS))
            for bm, sh, sm in it.s + it.g: [setattr(v, 'co', V(v.co.x, v.co.y, v.co.z * .45)) for v in bm.verts]
            it.emit(P, (x, 0, z), [(-90 + rng.uniform(-3, 3), 0, 0), (0, rng.uniform(0, 360), 0)], settle=0)
        else:
            product(P, rng, kind, x, 0, z, rng.choice(PROD_COLS), -1, True)
    # broken bottle: neck + base ring + shards + puddle
    bx_, bz = rng.uniform(-1, 1), rng.uniform(-1, 1)
    pud = [(bx_ + math.cos(t) * rng.uniform(.6, 1.1), bz + math.sin(t) * rng.uniform(.5, .9)) for t in [k * math.tau / 10 for k in range(10)]]
    P.add(ngon_prism(pud, 0, .012), S('red', base=.16, up=0, jit=0))          # dark red-brown liquid, not a black hole
    neck = lathe([(.1, 0), (.1, .12), (.05, .25), (.04, .38), (0, .38)], 6); at(neck, (0, 0, 0), (0, 0, 80)); at(neck, (bx_ + .2, .08, bz))
    P.add(neck, S('glass', base=.5, up=.2, jit=0), True)
    for k in range(6):
        sh = ngon_prism([(0, 0), (rng.uniform(.08, .2), 0), (rng.uniform(0, .1), rng.uniform(.1, .22))], 0, .012)
        at(sh, (0, 0, 0), (0, rng.uniform(0, 360), 0)); at(sh, (bx_ + rng.uniform(-.6, .6), .015, bz + rng.uniform(-.5, .5)))
        P.add(sh, S('glass', base=.75, up=.1, jit=0))
    return P

def glass_shards(seed=1, R=2.0, n=14):
    """window glass on the floor under a smashed pane: flat jagged shards at random turns (resting on y 0)"""
    rng = random.Random(seed); P = Prop('Shards_s%d' % seed)
    for k in range(n):
        pts = [(math.cos(a) * rng.uniform(.1, .45), math.sin(a) * rng.uniform(.1, .45)) for a in sorted(rng.uniform(0, math.tau) for _ in range(4))]
        sh = ngon_prism(pts, 0, .02); at(sh, (0, 0, 0), (rng.uniform(-6, 6), rng.uniform(0, 360), rng.uniform(-6, 6)))
        a = rng.uniform(0, math.tau); d = rng.uniform(0, R)
        at(sh, (math.cos(a) * d, .01, math.sin(a) * d * .6)); P.add(sh, S('glass', base=.7, up=.2, jit=0))
    return P

# ------------------------------------------------------------------ wall paper: posters, flyers, clipboard, signs
def _sheet(W, H, cell, key, wave=.04, curl=True, seed=1, nx=4, ny=4):
    """slightly wavy paper sheet (back on z = 0, faces -z) with one corner curled; atlas-mapped"""
    rng = random.Random(seed); bm = bmesh.new(); vs = {}
    for i in range(nx + 1):
        for j in range(ny + 1):
            x = -W / 2 + W * i / nx; y = H * j / ny
            z = -.03 - wave * (1 + math.sin(i * 1.7 + j * 1.1 + seed)) * .5      # always in front of the backing sheet
            if curl and i == nx and j == ny: z -= .28
            if curl and ((i == nx and j == ny - 1) or (i == nx - 1 and j == ny)): z -= .08
            vs[i, j] = bm.verts.new((x, y, z))
    for i in range(nx):
        for j in range(ny): bm.faces.new((vs[i, j], vs[i + 1, j], vs[i + 1, j + 1], vs[i, j + 1]))
    bm.normal_update()
    for f in bm.faces:
        if f.normal.z > 0: f.normal_flip()
    return bm, planar_uv(cell, (0, 1), (1, 1), -W / 2, W / 2, 0, H)

def poster(W=3.0, H=4.0, seed=1):
    """printed poster: wavy sheet with a curled corner, picture from the atlas, tape strips on the corners, a back
    sheet so it never reads see-through"""
    rng = random.Random(seed); P = Prop('Poster_s%d' % seed)
    bm, fn = _sheet(W, H, PRINTS[seed % 4], 'print', seed=seed); P.glow.setdefault('print', MB()).add(bm, fn)
    back = box((W * .96, H * .96, .008), 0); at(back, (0, H / 2, -.005)); P.add(back, S('cream', base=.75, up=0, jit=0))
    for (x, y) in ((-W / 2 + .1, H - .1), (W / 2 - .15, .1), (-W / 2 + .1, .1)):
        P.add(at(box((.45, .14, .01), 0), (x, y, -.07), (0, 0, rng.uniform(-40, 40))), S('cream', base=.55, up=0, jit=0))
    return P

def flyer_cluster(seed=1, n=5):
    """notice board scatter: flyers + a lost-pet style sheet at overlapping angles, push-pins, tape"""
    rng = random.Random(seed); P = Prop('Flyers_s%d' % seed)
    for k in range(n):
        w, h = rng.uniform(.8, 1.1), rng.uniform(1.0, 1.4)
        bm, fn = _sheet(w, h, FLYER if k % 2 == 0 else SHEET, 'print', wave=.02, curl=k % 3 == 0, seed=seed + k, nx=2, ny=2)
        uvs = [fn(f) for f in bm.faces]; ctr = {'i': 0}
        def baked(face, uvs=uvs, ctr=ctr):
            r = uvs[ctr['i'] % len(uvs)]; ctr['i'] += 1; return r
        at(bm, (0, 0, -.004 * k), (0, 0, rng.uniform(-12, 12))); at(bm, (rng.uniform(-1.5, 1.5), rng.uniform(0, 1.2), 0))
        P.glow.setdefault('print', MB()).add(bm, baked)
        P.add(at(sphere(.05, 6, 4), (rng.uniform(-1.5, 1.5), 1.3, -.06)), S('red', base=.6, up=.2, jit=0), True)
    return P

def clipboard(seed=1):
    """hardboard clipboard hanging on a nail: board, steel clip with lever, ruled sheet (atlas), string"""
    P = Prop('Clipboard_s%d' % seed)
    P.add(at(rbox((1.0, 1.4, .05), .05, 1), (0, .7, -.03)), S('laminate', base=.5, up=0, jit=.03))
    bm, fn = _sheet(.9, 1.15, SHEET, 'print', wave=.01, curl=False, seed=seed, nx=1, ny=1); at(bm, (0, .05, -.04)); P.glow.setdefault('print', MB()).add(bm, fn)
    P.add(at(rbox((.5, .16, .1), .03, 1), (0, 1.32, -.08)), S('steel', base=.75, up=.2, jit=0))
    P.add(at(box((.3, .05, .14), .01), (0, 1.42, -.12), (-20, 0, 0)), S('steel', base=.85, up=.2, jit=0))
    T(P, [V(-.1, 1.4, -.03), V(0, 1.6, 0), V(.1, 1.4, -.03)], .015, 'rubber', 4, cap=False)
    return P
ls_props2.poster = poster

# ------------------------------------------------------------------ glass
def pane(W, H, seed=1, cracked=True, smashed=False):
    """visible glass pane (palette 'glass' -> BuildLevel2 makes it a tinted, reflective, see-through SmoothPlastic part),
    crack overlay from the atlas, smashed = only jagged pieces left in the frame. Pane plane at z 0, origin bottom centre."""
    rng = random.Random(seed); P = Prop('Pane%d_%d_s%d%s' % (int(W * 10), int(H * 10), seed, '_x' if smashed else ''))
    if smashed:
        for corner in ((-1, 0), (1, 0), (-1, 1), (1, 1), (0, 1)):
            cx = corner[0] * W / 2; cy = corner[1] * H
            pts = [(cx, cy), (cx - corner[0] * rng.uniform(.4, .9) * (1 if corner[0] else 0) + (rng.uniform(-.6, .6) if not corner[0] else 0), cy),
                   (cx - corner[0] * rng.uniform(.1, .4), cy + (1 - 2 * corner[1]) * rng.uniform(.5, 1.3))]
            bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, y, 0)) for x, y in pts]); f.normal_update()
            if f.normal.z > 0: f.normal_flip()
            ex = bmesh.ops.extrude_face_region(bm, geom=list(bm.faces)); bmesh.ops.translate(bm, vec=V(0, 0, .04), verts=[v for v in ex['geom'] if isinstance(v, bmesh.types.BMVert)])
            P.add(bm, S('glass', base=.6, up=0, jit=0))
        return P
    g = box((W, H, .04), 0); at(g, (0, H / 2, 0)); P.add(g, S('glass', base=.6, up=0, jit=0))
    if cracked:
        cw = min(W, H) * rng.uniform(.6, 1.0); cx = rng.uniform(-W / 2 + cw / 2, W / 2 - cw / 2); cy = rng.uniform(cw / 2, H - cw / 2)
        for side in (-1, 1):
            q = quad(cw, cw, 'z', side * .025, cx, cy, flip=side > 0)
            P.glow.setdefault('crack', MB()).add(q, planar_uv(rng.choice(CRACKS), (0, side * -1 if False else 1), (1, 1), cx - cw / 2, cx + cw / 2, cy - cw / 2, cy + cw / 2))
    return P

# ------------------------------------------------------------------ door leaf (swings when bought) + frame
def door_leaf(W=3.82, H=8.8, hand=1, kind='metal'):
    """one steel door leaf, origin at its HINGE edge bottom, leaf runs along +X*hand. Both faces modelled (never
    see-through): inset panels, vision panel (glass), push bar / pull handle, kick plates, red buyable stripe, hinges."""
    P = Prop('DoorPanel_%s_%s' % (kind, 'R' if hand > 0 else 'L'))
    cx = hand * W / 2; col = 'steel' if kind == 'metal' else 'teal'
    P.add(at(box((W - .06, H - .05, .3), .03), (cx, H / 2, 0)), S(col, base=.45, up=.05, jit=.02))
    for sd in (-1, 1):
        z = sd * .16
        P.add(at(box((W - .9, 2.6, .05), .02), (cx, 2.1, z)), S(col, base=.38, up=0, jit=0))          # lower panel
        P.add(at(box(((W - 1.0), 2.1, .05), 0), (cx, 6.4, z)), S('glass', base=.55, up=0, jit=0))    # vision panel
        for (dx, dy) in ((0, 7.48), (0, 5.32)): P.add(at(box((W - .9, .12, .07), 0), (cx + dx, dy, z)), S(col, base=.6, up=.1, jit=0))
        P.add(at(box((W - .3, .9, .04), 0), (cx, .5, z * 1.05)), S('steel', base=.8, up=.1, jit=0))   # kick plate
        P.add(at(box((W - .25, .45, .03), 0), (cx, 4.55, z * 1.06)), S('red', base=.6, up=0, jit=0))  # buyable stripe
    P.add(at(box((W - 1.0, .22, .2), .05), (cx, 3.6, -.34)), S('steel', base=.85, up=.2, jit=0))     # push bar
    for x in (cx - hand * (W / 2 - .7), cx + hand * (W / 2 - .7)): P.add(at(box((.12, .25, .2), .03), (x, 3.6, -.25)), S('steel', base=.5, up=0, jit=0))
    P.add(at(box((.12, 1.1, .12), .04), (cx + hand * (W / 2 - .45), 3.8, .3)), S('steel', base=.85, up=.2, jit=0))   # pull handle
    for y in (1.0, 4.5, 8.0): P.add(at(cyl(.09, .5, 6), (0, y - .25, 0)), S('steel', base=.6, up=.2, jit=0), True)   # hinge knuckles
    return P

def door_frame(W=8.0, H=9.0, T_=1.3):
    """steel door frame round a W-wide opening: jambs with stops both sides, head, threshold, rubber seals. Origin = opening
    bottom centre in the wall plane."""
    P = Prop('DoorFrame%d' % int(W))                              # sits INSIDE the opening: 7.3 clear in an 8 doorway
    for sx in (-1, 1):
        P.add(at(box((.34, H, T_), .03), (sx * (W / 2 - .17), H / 2, 0)), S('steel', base=.5, up=.05, jit=0))
        for sd in (-1, 1): P.add(at(box((.1, H - .4, .12), 0), (sx * (W / 2 - .39), H / 2 - .2, sd * .3)), S('rubber', base=.3, up=0, jit=0))
    P.add(at(box((W, .34, T_), .03), (0, H - .17, 0)), S('steel', base=.5, up=.05, jit=0))
    P.add(at(box((W - .7, .06, T_ + .2), .02), (0, .03, 0)), S('steel', base=.7, up=.2, jit=0))
    return P

def rollup_door(W=12.0, H=11.0, open_=0.0):
    """sectional roller door, solid both sides (ribbed slats on the outside, ribs + struts inside), bottom seal, header coil
    box. Origin: opening bottom centre, wall plane z 0, outside -z. BuildLevel2 rolls it up when bought."""
    P = Prop('Rollup%d_%d' % (int(W), int(open_ * 10)))
    for sx in (-1, 1): B(P, (.45, H + .6, .6), (sx * (W / 2 + .22), (H + .6) / 2, -.3), 'steel', .03, base=.45)
    B(P, (W + 1.3, 1.6, 1.4), (0, H + 1.0, -.45), 'steel', .06, base=.5)
    n = 8; ph = H / n; lift = open_ * (H - 1.2)
    for k in range(n):
        y = lift + k * ph
        if y + ph > H + .2: continue
        P.add(at(box((W, ph + .1, .3), .05), (0, y + ph / 2, -.2)), S('cream', base=.66 - .03 * (k % 2), up=.05, jit=.03, seed=k))   # slats overlap: no see-through seams
        for sd, zz in ((-1, -.37), (1, -.03)): P.add(at(box((W - .3, .07, .05), 0), (0, y + ph * .5, zz)), S('cream', base=.48, up=0, jit=0))
        if k == 5:
            for j in range(4): P.add(at(box((W / 4 - 1.2, ph * .45, .32), 0), (-W / 2 + W / 8 + j * W / 4, y + ph * .55, -.2)), S('glass', base=.35, up=0, jit=0))
    if H - lift > .5: P.add(at(box((W - .1, H - lift - .1, .05), 0), (0, lift + (H - lift) / 2, -.03)), S('cream', base=.5, up=0, jit=0))   # solid backing sheet
    for x in (-W / 3, 0, W / 3): P.add(at(box((.15, H - lift, .1), 0), (x, lift + (H - lift) / 2, .05)), S('steel', base=.4, up=0, jit=0))   # inside struts
    B(P, (W, .22, .4), (0, lift + .11, -.2), 'rubber', .02, base=.35)
    P.add(at(box((.6, .4, .3), .05), (W / 2 - 1.0, lift + 3.5, .12)), S('steel', base=.7, up=.1, jit=0))          # lift handle inside
    return P
ls_props2.rollup_door = rollup_door

# ------------------------------------------------------------------ hero rebuilds
def compressor():
    """garage air compressor: horizontal tank with dished welded end caps + weld rings, saddle feet, drain valve; motor with
    cooling fins, belt guard (rounded cage), twin-cylinder pump head with fins, pressure switch box with two gauges,
    ball valve + quick coupler, hose coil hanging on a wall hook next to it."""
    P = Prop('Compressor'); L = 5.0; R = 1.15
    t = lathe([(0, -L / 2 - .35), (R * .55, -L / 2 - .3), (R * .9, -L / 2 - .1), (R, -L / 2 + .15), (R, L / 2 - .15), (R * .9, L / 2 + .1), (R * .55, L / 2 + .3), (0, L / 2 + .35)], 14)
    at(t, (0, 0, 0), (0, 0, 90)); at(t, (0, R + .55, 0)); P.add(t, S('red', base=.5, up=.3, jit=0), True)
    for x in (-L / 2 + .15, L / 2 - .15):
        rg = lathe([(R + .04, -.05), (R + .04, .05)], 14, closed=False); at(rg, (0, 0, 0), (0, 0, 90)); at(rg, (x, R + .55, 0)); P.add(rg, S('red', base=.35, up=.1, jit=0), True)
    for x in (-L / 2 + .8, L / 2 - .8):                                    # saddle feet
        P.add(at(prism_z([(-.5, 0), (.5, 0), (.35, .7), (-.35, .7)], -R * .8, R * .8), (x, 0, 0)), S('rubber', base=.35, up=.1, jit=0))
        P.add(at(box((1.2, .12, R * 1.8), .02), (x, .06, 0)), S('rubber', base=.25, up=0, jit=0))
    P.add(at(cyl(.07, .35, 6), (0, .2, 0)), S('steel', base=.7, up=.1, jit=0))                                  # drain valve
    P.add(at(box((.25, .06, .06), 0), (.12, .25, 0)), S('red', base=.6, up=.1, jit=0))
    top = 2 * R + .55
    B(P, (L * .7, .12, 1.6), (0, top + .02, 0), 'rubber', .02, base=.3)                                       # deck plate
    m = cyl(.55, 1.5, 12, 0, None, -.75); at(m, (0, 0, 0), (0, 0, 90)); at(m, (-1.0, top + .65, -.2)); P.add(m, S('blue', base=.4, up=.25, jit=0), True)
    for k in range(9):                                                     # motor fins
        f = cyl(.62, .05, 12, 0, None, -.025); at(f, (0, 0, 0), (0, 0, 90)); at(f, (-1.6 + k * .15, top + .65, -.2)); P.add(f, S('blue', base=.3, up=.1, jit=0), True)
    P.add(at(box((.7, .5, .8), .05), (-1.0, top + 1.35, -.2)), S('blue', base=.35, up=.1, jit=0))             # junction box
    g = prism_x([(-.5, 0), (.5, 0), (.6, .35), (.6, 1.25), (.3, 1.5), (-.3, 1.5), (-.6, 1.25), (-.6, .35)], -.22, .22)
    at(g, (-.1, top + .05, .55)); P.add(g, S('yellow', base=.55, up=.2, jit=0))                              # belt guard
    for k in range(5): P.add(quad(.04, .9, 'x', .15 if False else -.33, .55 - .3 + k * .15, top + .7) if False else at(box((.42, .04, .04), 0), (-.1, top + .45 + k * .2, .32)), S('rubber', base=.3, up=0, jit=0))
    for k, x in enumerate((.6, 1.3)):                                     # pump cylinders with fins
        c = lathe([(.32, 0), (.32, .9), (.2, 1.0), (0, 1.0)], 10); at(c, (x, top + .1, -.15)); P.add(c, S('rubber', base=.4, up=.2, jit=0), True)
        for j in range(5): P.add(at(cyl(.4, .05, 10), (x, top + .25 + j * .14, -.15)), S('rubber', base=.3, up=.1, jit=0), True)
    T(P, [V(1.3, top + 1.0, -.15), V(1.8, top + 1.0, -.15), V(2.0, top - .1, .3), V(2.0, top - .6, .7)], .07, 'steel', 6)   # discharge pipe
    B(P, (.6, .7, .45), (2.0, top + .15, .8), 'rubber', .04, base=.35)                                       # pressure switch
    for k, (y, x) in enumerate(((top + .55, 1.75), (top + .55, 2.3))):                                        # gauges
        gg = lathe([(.18, 0), (.18, .06), (.15, .08), (0, .08)], 10); at(gg, (0, 0, 0), (-90, 0, 0)); at(gg, (x, y, 1.1)); P.add(gg, S('steel', base=.8, up=.1, jit=0), True)
        fc = cyl(.14, .02, 10); at(fc, (0, 0, 0), (-90, 0, 0)); at(fc, (x, y, 1.19)); P.add(fc, S('cream', base=.9, up=0, jit=0), True)
        P.add(at(box((.02, .11, .01), 0), (x, y + .03, 1.21), (0, 0, 30 - 70 * k)), S('red', base=.5, up=0, jit=0))
    P.add(at(box((.3, .08, .08), 0), (2.45, top - .1, .95)), S('red', base=.6, up=.1, jit=0))                # ball valve handle
    P.add(at(cyl(.08, .3, 6), (2.45, top - .4, .95)), S('steel', base=.8, up=.1, jit=0), True)                # coupler
    # wall hook + coiled hose hanging (helix with a bevelled section) behind the unit
    P.add(at(box((.5, .5, .1), .03), (3.6, 5.6, 1.35)), S('steel', base=.5, up=.1, jit=0))
    T(P, [V(3.6, 5.6, 1.3), V(3.6, 5.6, .9), V(3.6, 5.85, .75)], .06, 'steel', 6)
    pts = []
    for k in range(70):
        a = k * .5; pts.append(V(3.6 + math.sin(a) * .75, 4.75 + math.cos(a) * .75 - k * .004, 1.0 - k * .006))
    T(P, pts, .07, 'yellow', 6, cap=True)
    T(P, [pts[-1], V(3.2, 3.2, .8), V(2.6, 2.4, .9), V(2.45, top - .45, .95)], .07, 'yellow', 6)
    return P
ls_props2.compressor = compressor

def power_box():
    """fuse/power panel: steel cabinet with the door swung open on its hinges, two rows of breakers + a main breaker
    block inside, big throw lever on the right with a red handle, conduits into the wall and up to the ceiling with
    elbows + junction boxes, cable runs with clips, yellow warning-plate shape (no text), floor stand."""
    P = Prop('PowerBox')
    B(P, (2.6, 3.6, .8), (0, 4.6, -.4), 'steel', .05, base=.45, up=.05)
    P.add(quad(2.3, 3.3, 'z', -.81, 0, 4.6), S('steel', base=.32, up=0, jit=0))                           # cabinet interior
    for r in range(3):
        for c in range(6): B(P, (.26, .42, .2), (-.85 + c * .34, 5.6 - r * .62, -.9), 'rubber' if (r + c) % 4 else 'steel', .02, base=.4)
        for c in range(6): B(P, (.1, .14, .1), (-.85 + c * .34, 5.65 - r * .62, -1.02), 'cream', 0, base=.85)
    B(P, (1.6, .6, .3), (0, 3.4, -.92), 'steel', .03, base=.42)                                              # main breaker
    door = Sub(); door.add(at(box((2.5, 3.5, .1), .03), (1.25, 0, 0)), S('steel', base=.5, up=.05, jit=0))
    door.add(at(box((1.6, 1.0, .02), 0), (1.25, .8, -.06)), S('yellow', base=.7, up=0, jit=0))
    door.add(at(prism_z([(-.35, -.3), (.35, -.3), (0, .32)], -.02, .02), (1.25, .8, -.08)), S('rubber', base=.25, up=0, jit=0))   # warning triangle
    door.emit(P, (-1.3, 4.6, -.85), [(0, 115, 0)])
    for y in (3.3, 5.9): P.add(at(cyl(.07, .35, 6), (-1.3, y - .17, -.85)), S('steel', base=.7, up=.1, jit=0), True)
    B(P, (.5, 1.4, .55), (1.6, 4.5, -.4), 'steel', .04, base=.4)                                              # lever housing
    B(P, (.5, .5, .3), (1.9, 4.5, -.72), 'steel', .04, base=.55)                                              # lever hub (the lever is its own prop)
    for k, x in enumerate((-.8, 0, .8)):                                     # conduits run off to the LEFT, then up: the wall
        xo = -3.6 - k * .45; y0 = 6.55 + k * .3                              # above the panel stays clear for the POWER spray
        T(P, [V(x, 6.3, -.35), V(x, y0, -.35), V(x - .3, y0, -.2), V(xo + .3, y0, -.15), V(xo, y0 + .3, -.15), V(xo, 12.5, -.15)], .13, 'steel', 8)
        for y in (9.0, 11.0): P.add(at(cyl(.17, .25, 8), (xo, y, -.15)), S('steel', base=.75, up=.1, jit=0), True)
    T(P, [V(-1.4, 4.0, -.15), V(-3.0, 4.0, -.15), V(-3.0, 1.0, -.15)], .1, 'steel', 8)                         # conduit into the wall
    B(P, (.6, .6, .4), (-3.0, 4.0, -.2), 'steel', .04, base=.5)
    for k in range(5):                                                       # cable run with clips along the wall (below the spray)
        x = 2.3 + k * .7
        T(P, [V(x, 5.9, -.08), V(x + .7, 5.9 + (.05 if k % 2 else -.05), -.08)], .045, 'rubber', 5)
        P.add(at(box((.08, .16, .1), 0), (x, 5.9, -.08)), S('steel', base=.7, up=0, jit=0))
    B(P, (2.0, .3, .6), (0, 2.6, -.35), 'steel', .03, base=.4)                                               # stand
    for x in (-.8, .8): B(P, (.15, 2.6, .15), (x, 1.3, -.5), 'steel', .02, base=.4)
    return P
ls_props2.power_box = power_box

def cable_spool(seed=1):
    """wooden cable reel: two flanges with plank faces + bolts, drum wound with cable, end hanging off"""
    rng = random.Random(seed); P = Prop('Spool_s%d' % seed); R = 1.4; Wd = 1.3
    for sx in (-1, 1):
        f = cyl(R, .15, 14, 0, None, -.075); at(f, (0, 0, 0), (0, 0, 90)); at(f, (sx * Wd / 2, R, 0)); P.add(f, S('wood', base=.5, up=.2, jit=.04), True)
        for k in range(6):
            a = k * math.tau / 6; P.add(at(cyl(.06, .2, 6), (0, 0, 0), (0, 0, 90)) if False else at(box((.2, .08, .08), 0), (sx * (Wd / 2 + .08), R + math.sin(a) * .9, math.cos(a) * .9)), S('steel', base=.6, up=0, jit=0))
    d = cyl(.95, Wd, 14, 0, None, -Wd / 2); at(d, (0, 0, 0), (0, 0, 90)); at(d, (0, R, 0)); P.add(d, S('rubber', base=.3, up=.2, jit=0), True)
    for k in range(5):
        rr = lathe([(.97, -.06), (.99, 0), (.97, .06)], 14, closed=False); at(rr, (0, 0, 0), (0, 0, 90)); at(rr, (-Wd / 2 + .2 + k * .22, R, 0)); P.add(rr, S('rubber', base=.22, up=.1, jit=0), True)
    T(P, [V(.3, R - .95, -.3), V(.5, .2, -1.0), V(1.4, .05, -1.6)], .05, 'rubber', 5)
    return P

def steel_shelving(L=6.0, H=7.0, seed=1):
    """boltless steel shelving unit with stock: 4 angle posts, 4 decks, cartons (taped), a paint can row, a cable coil"""
    rng = random.Random(seed); P = Prop('Shelving_s%d' % seed); D = 2.0
    for x in (-L / 2 + .1, L / 2 - .1):
        for z in (-D / 2 + .1, D / 2 - .1):
            P.add(at(prism_z([(0, 0), (.18, 0), (.18, .03), (.03, .03), (.03, .18), (0, .18)], 0, 1) if False else box((.16, H, .16), .01), (x, H / 2, z)), S('steel', base=.45, up=.05, jit=0))
    for y in (.4, 2.2, 4.0, 5.8):
        B(P, (L, .08, D), (0, y, 0), 'steel', .01, base=.6)
        for sz in (-1, 1): B(P, (L, .2, .06), (0, y - .06, sz * D / 2), 'steel', .01, base=.5)
        x = -L / 2 + .3
        while x < L / 2 - .5:
            w = rng.uniform(.8, 1.4); h = rng.uniform(.6, 1.4)
            if rng.random() < .8:
                c = drop_bottom(at(box((w, h, D * .8), .02), (x + w / 2, y + .04 + h / 2, 0)))
                P.add(c, S('laminate', base=.6, up=.15, jit=.04, seed=rng.randint(0, 50)))
                P.add(quad(w + .01, .2, 'y', y + .04 + h + .005, x + w / 2, 0), S('laminate', base=.42, up=0, jit=0))
                if rng.random() < .5: add_print(P, quad(.5, .35, 'z', -D * .4 - .01, x + w / 2, y + .04 + h * .55), SHEET, 'print', (0, 1), (1, 1), x + w / 2 - .25, x + w / 2 + .25, y + .04 + h * .55 - .175, y + .04 + h * .55 + .175)
            x += w + .1
    return P

def wheelie_bin(col='teal', seed=1):
    """240 l wheelie bin: tapered ribbed body, overhanging lid on a hinge bar, handle, two wheels on an axle, front lip"""
    P = Prop('WheelieBin_%s_%d' % (col, seed)); W, D, H = 1.9, 2.4, 3.4
    body = hull([V(sx * W / 2 * (1 if y > 1 else .85), y, sz * D / 2 * (1 if y > 1 else .82)) for sx in (-1, 1) for sz in (-1, 1) for y in (.1, H)])
    P.add(body, S(col, base=.42, up=.2, jit=.03))
    for k in range(4): P.add(at(box((.08, H * .7, .05), 0), (-W / 2 + .35 + k * (W - .7) / 3, H * .5, -D / 2 - .02 + (.02 if False else 0)), (6, 0, 0)), S(col, base=.32, up=0, jit=0))
    lid = Sub(); lid.add(at(box((W + .2, .14, D + .2), .04), (0, 0, D / 2 + .1)), S(col, base=.5, up=.25, jit=0))
    lid.add(at(box((W, .1, .2), .03), (0, -.08, D + .15)), S(col, base=.4, up=0, jit=0))
    lid.emit(P, (0, H + .07, -D / 2 - .1), [(-4 if seed % 2 else 0, 0, 0)])
    B(P, (W * .9, .18, .25), (0, H - .2, D / 2 + .15), col, .04, base=.35)                                   # handle bar
    T(P, [V(-W / 2 - .05, .45, D / 2 - .1), V(W / 2 + .05, .45, D / 2 - .1)], .06, 'steel', 6)
    for sx in (-1, 1):
        w = ls_props3.wheel_sub(.45, .3, False, 'rubber', 0, 6); w.emit(P, (sx * (W / 2 - .05), .45, D / 2 - .1))
    return P

def dumpster(col='teal'):
    """steel dumpster: sloped front, ribbed sides (vertical channels), top rim, twin hinged plastic lids (one open),
    lifting sleeves each side, drain plug, casters"""
    P = Prop('Dumpster_%s' % col)
    prof = [(-3.3, .55), (3.3, .55), (3.6, 4.6), (-3.6, 4.6)]
    P.add(prism_z(prof, -3.0, 3.0), S(col, base=.42, up=.15, jit=.04))
    for x in (-2.4, -1.2, 0, 1.2, 2.4):
        B(P, (.28, 3.6, .22), (x, 2.6, -3.08), col, .03, base=.34)
        B(P, (.28, 3.6, .22), (x, 2.6, 3.08), col, .03, base=.34)
    for sx in (-1, 1):
        for z in (-1.4, 1.4): B(P, (.22, 3.4, .28), (sx * 3.52, 2.6, z), col, .03, base=.34)
        B(P, (.5, .6, 4.0), (sx * 3.75, 3.4, 0), 'steel', .05, base=.45)                                      # lifting sleeves
    B(P, (7.4, .25, 6.3), (0, 4.65, 0), col, .05, base=.5)                                                     # rim
    lidA = Sub(); lidA.add(at(rbox((3.6, .18, 6.1), .07, 1), (1.8, .1, 0)), S('steel', base=.42, up=.15, jit=0))
    for k in range(3): lidA.add(at(box((3.4, .08, .3), 0), (1.8, .22, -2 + k * 2)), S('rubber', base=.25, up=0, jit=0))
    lidA.emit(P, (-3.6, 4.8, 0), [(0, 0, 0)])
    lidB = Sub(); lidB.add(at(rbox((3.6, .18, 6.1), .07, 1), (-1.8, .1, 0)), S('steel', base=.42, up=.15, jit=0))
    lidB.emit(P, (3.6, 4.8, 0), [(0, 0, -105)])
    for x in (-2.8, 2.8):
        for z in (-2.4, 2.4): CY(P, .3, .55, (x, 0, z), 'rubber', 8)
    P.add(at(cyl(.15, .2, 6), (0, 0, 0), (90, 0, 0)) if False else at(box((.3, .3, .1), .05), (2.9, .9, -3.05)), S('steel', base=.5, up=0, jit=0))
    return P
ls_props2.dumpster = dumpster

def sawhorse(seed=1):
    """road barricade sawhorse: two A-frame steel legs on rubber feet, two striped boards (orange/white bands), a lamp"""
    P = Prop('Sawhorse_s%d' % seed); L = 6.0
    for sx in (-1, 1):
        for sz in (-1, 1): T(P, [V(sx * (L / 2 - .4), 3.3, 0), V(sx * (L / 2 - .4), 0, sz * 1.1)], .07, 'steel', 6)
        for sz in (-1, 1): B(P, (.4, .12, .5), (sx * (L / 2 - .4), .06, sz * 1.1), 'rubber', .03, base=.3)
    for y in (3.0, 1.9):
        B(P, (L, .55, .1), (0, y, 0), 'cream', .03, base=.85)
        for k in range(6):                                          # stripes: slanted quads on both faces (cheap)
            for sd in (-1, 1):
                bm = bmesh.new(); vs = [bm.verts.new((x + -L / 2 + .55 + k * 1.0, yy + y, sd * .065)) for x, yy in ((-.25, -.27), (.25, -.27), (.55, .27), (.05, .27))]
                f = bm.faces.new(vs if sd > 0 else list(reversed(vs))); P.add(bm, S('red', base=.55, up=0, jit=0))
    P.add(at(cyl(.18, .3, 8), (L / 2 - .7, 3.3, 0)), S('rubber', base=.3, up=.1, jit=0), True)
    P.gadd(at(cyl(.16, .2, 8), (L / 2 - .7, 3.6, 0)), 'sodium')
    return P

def cone(seed=1):
    """traffic cone: square rubber base, tapered body with two reflective bands"""
    P = Prop('Cone_s%d' % seed)
    B(P, (1.3, .12, 1.3), (0, .06, 0), 'rubber', .05, base=.3)
    P.add(lathe([(.5, .12), (.13, 2.3), (.1, 2.35), (0, 2.35)], 10), S('red', base=.6, up=.25, jit=0), True)
    for y0, y1 in ((.85, 1.15), (1.45, 1.7)):
        r0 = .5 - (.37 * (y0 - .12) / 2.2); r1 = .5 - (.37 * (y1 - .12) / 2.2)
        P.add(lathe([(r0 + .01, y0), (r1 + .01, y1)], 10, closed=False), S('cream', base=.9, up=.1, jit=0), True)
    return P

def police_tape(L=12.0, sag=.4):
    """barrier tape strung between two cones' tops: a flat sagging ribbon (two tone segments)"""
    P = Prop('Tape%d' % int(L)); n = 10
    for k in range(n):
        t0, t1 = k / n, (k + 1) / n
        y0 = 2.2 - sag * math.sin(math.pi * t0); y1 = 2.2 - sag * math.sin(math.pi * t1)
        x0, x1 = -L / 2 + L * t0, -L / 2 + L * t1
        q = bmesh.new(); vs = [q.verts.new(p) for p in ((x0, y0 - .12, 0), (x1, y1 - .12, 0), (x1, y1 + .12, 0), (x0, y0 + .12, 0))]
        q.faces.new(vs); q.faces.new(list(reversed([q.verts.new(v.co) for v in vs])))
        P.add(q, S('yellow' if k % 2 else 'rubber', base=.75 if k % 2 else .3, up=0, jit=0))
    return P

def picnic_table(seed=1):
    """timber picnic table: plank top on X-legs, two plank benches, steel bolts"""
    P = Prop('Picnic_s%d' % seed); L = 7.0
    for k in range(5): B(P, (L, .2, .55), (0, 2.6, -1.2 + k * .6), 'wood', .03, base=.5 + .04 * (k % 2), seed=k)
    for sz in (-1, 1):
        for k in range(2): B(P, (L, .18, .5), (0, 1.5, sz * (2.35 + k * .52 - .26)), 'wood', .03, base=.48, seed=k + 5)
    for x in (-L / 2 + .9, L / 2 - .9):
        for sd in (-1, 1): T(P, [V(x, 2.5, sd * -.9), V(x, 0, sd * 2.6)], .14, 'wood', 4)
        B(P, (.2, .2, 5.6), (x, 1.4, 0), 'wood', .02, base=.4)
    return P

def trash_can(seed=1):
    """steel slatted litter bin with a domed lid + liner rim"""
    P = Prop('TrashCan_s%d' % seed)
    P.add(lathe([(.97, .3), (.97, 2.9)], 10), S('teal', base=.4, up=.1, jit=0), True)                       # slatted body as one shell + slot lines
    for k in range(10):
        a = k * math.tau / 10; P.add(quad(.05, 2.4, 'x', 0, 0, 1.6), S('rubber', base=.2, up=0, jit=0)) if False else None
    for y in (.3, 2.9): P.add(lathe([(1.0, y - .08), (1.02, y), (1.0, y + .08)], 10, closed=True), S('teal', base=.35, up=.2, jit=0), True)
    P.add(lathe([(1.05, 3.1), (1.0, 3.35), (.5, 3.6), (0, 3.65)], 10), S('steel', base=.5, up=.3, jit=0), True)
    P.add(at(cyl(.9, .12, 12), (0, .05, 0)), S('rubber', base=.3, up=0, jit=0))
    return P

def condiment_cart():
    """condiment station: steel cart, three pump dispensers (lathe bodies + pump heads), napkin box, cup sleeve"""
    P = Prop('Condiments')
    B(P, (3.0, 2.9, 1.6), (0, 1.45, 0), 'steel', .05, base=.55, up=.1)
    for k in range(3): P.add(quad(.85, 2.2, 'z', -.81, -1.0 + k, 1.4), S('steel', base=.45, up=0, jit=0))
    for k, col in enumerate(('red', 'yellow', 'teal')):
        x = -1.0 + k
        P.add(lathe([(.25, 0), (.27, .6), (.12, .75), (.06, .95), (0, .95)], 8), S(col, base=.55, up=.25, jit=0), True) if False else None
        sub = Sub(); sub.add(lathe([(.25, 0), (.27, .6), (.12, .75), (.06, .95), (0, .95)], 8), S(col, base=.55, up=.25, jit=0), True)
        sub.add(at(box((.35, .08, .1), .02), (.12, .97, 0)), S('rubber', base=.3, up=0, jit=0)); sub.emit(P, (x, 2.9, .2))
    B(P, (.7, .5, .5), (1.0, 3.15, -.45), 'rubber', .03, base=.4)
    for k in range(3): B(P, (.45, .02, .4), (1.0, 3.42 + k * .02, -.45), 'cream', 0, base=.9)
    return P

def concession_hut(seed=1):
    """drive-in snack bar + projection booth: lap siding with corner trims and a base band, serving hatch (cut look:
    dark interior + frame + propped shutter on struts + stainless counter), menu board with picture panels (atlas
    prints, no text) and a lit menu lightbox, hip-free flat roof with overhang + fascia + gutter, roof vents + a chimney
    flue with a cap, projection booth on top with a lens port, side door, condiment cart, trash cans, picnic tables."""
    rng = random.Random(seed); P = Prop('Concession_s%d' % seed)
    W, D, H = 18.0, 12.0, 10.0
    core = box((W - .4, H, D - .4), .05); at(core, (0, H / 2, 0)); P.add(core, S('cream', base=.55, up=.02, jit=.02))
    for k in range(int(H / .55)):                                            # lap siding boards (all four sides)
        y = .6 + k * .55
        for sd in (-1, 1):
            P.add(at(box((W - .3, .5, .12), 0), (0, y, sd * (D / 2 - .14)), (sd * 6, 0, 0)), S('cream', base=.62 - .03 * (k % 2), up=0, jit=.02, seed=k))
            P.add(at(box((.12, .5, D - .3), 0), (sd * (W / 2 - .14), y, 0), (0, 0, -sd * 6)), S('cream', base=.6 - .03 * (k % 2), up=0, jit=.02, seed=k + 9))
    for sx in (-1, 1):
        for sz in (-1, 1): B(P, (.5, H, .5), (sx * (W / 2 - .05), H / 2, sz * (D / 2 - .05)), 'teal', .04, base=.45)
    for sd in (-1, 1): B(P, (W + .2, .6, .3), (0, .3, sd * (D / 2 + .02)), 'teal', .03, base=.35)
    # serving hatch on the front (-z)
    hx = -3.0
    P.add(quad(8.0, 3.6, 'z', -D / 2 - .22, hx, 5.0), S('rubber', base=.1, up=0, jit=0))
    for sx in (-1, 1): B(P, (.3, 4.0, .4), (hx + sx * 4.15, 5.0, -D / 2 - .2), 'teal', .03, base=.5)
    B(P, (8.6, .3, .4), (hx, 7.1, -D / 2 - .2), 'teal', .03, base=.5)
    B(P, (8.8, .2, 1.8), (hx, 3.2, -D / 2 - .7), 'steel', .04, base=.75, up=.2)                               # counter
    for x in (hx - 3.5, hx + 3.5): T(P, [V(x, 3.1, -D / 2 - 1.5), V(x, 1.2, -D / 2 - .3)], .06, 'steel', 5)   # brackets
    sh = Sub(); sh.add(at(box((8.4, .15, 3.8), .04), (0, 0, -1.9)), S('red', base=.5, up=.1, jit=0))
    for k in range(8): sh.add(at(box((8.4, .05, .06), 0), (0, .09, -.2 - k * .47)), S('red', base=.38, up=0, jit=0))
    sh.emit(P, (hx, 7.2, -D / 2 - .25), [(-35, 0, 0)])
    for x in (hx - 3.8, hx + 3.8): T(P, [V(x, 5.3, -D / 2 - .25), V(x, 6.0, -D / 2 - 3.4)], .05, 'steel', 5)  # shutter struts
    for k in range(4): B(P, (.6, .9, .5), (hx - 3 + k * 1.9, 3.75, -D / 2 - .5), rng.choice(['red', 'yellow', 'cream']), .05, base=.6)   # cups / boxes on the counter
    # menu board with picture panels + lightbox
    mx = 5.2
    B(P, (5.0, 3.6, .25), (mx, 5.4, -D / 2 - .2), 'rubber', .04, base=.25)
    for k in range(4):
        q = quad(2.0, 1.4, 'z', -D / 2 - .34, mx - 1.15 + (k % 2) * 2.3, 6.25 - (k // 2) * 1.6)
        add_print(P, q, PRINTS[k], 'print', (0, 1), (1, 1), mx - 2.15 + (k % 2) * 2.3, mx - .15 + (k % 2) * 2.3, 5.55 - (k // 2) * 1.6, 6.95 - (k // 2) * 1.6)
    B(P, (5.4, 1.0, .5), (mx, 7.8, -D / 2 - .3), 'steel', .05, base=.5)
    P.gadd(at(box((5.0, .7, .05), 0), (mx, 7.8, -D / 2 - .57)), 'amber')
    # side door (+x)
    P.add(quad(3.2, 7.0, 'x', W / 2 + .02, 3.0, 3.5), S('teal', base=.4, up=0, jit=0))
    P.add(at(box((.12, .12, .5), .03), (W / 2 + .1, 3.6, 4.2)), S('steel', base=.8, up=.1, jit=0))
    # roof: slab with overhang, fascia, gutter + downpipe, vents, chimney flue with cap
    B(P, (W + 3.0, .5, D + 3.0), (0, H + .25, 0), 'concrete', .06, base=.4)
    for sd in (-1, 1):
        B(P, (W + 3.2, .8, .25), (0, H + .3, sd * (D / 2 + 1.55)), 'teal', .03, base=.45)
        B(P, (.25, .8, D + 3.2), (sd * (W / 2 + 1.55), H + .3, 0), 'teal', .03, base=.45)
    T(P, [V(-W / 2 - 1.3, H - .1, -D / 2 - 1.3), V(-W / 2 - 1.3, .2, -D / 2 - 1.3)], .15, 'steel', 6)
    for (x, z) in ((-5.5, 3.0), (2.0, 4.0)):
        B(P, (1.4, .8, 1.4), (x, H + .9, z), 'steel', .05, base=.55); B(P, (1.7, .12, 1.7), (x, H + 1.35, z), 'steel', .03, base=.6)
    P.add(at(cyl(.4, 4.0, 10), (-7.0, H + .5, -3.0)), S('steel', base=.5, up=.1, jit=0), True)
    P.add(lathe([(.75, 0), (.75, .1), (.2, .55), (0, .6)], 10), S('steel', base=.45, up=.2, jit=0), True) if False else None
    cap = lathe([(.75, 0), (.75, .1), (.2, .55), (0, .6)], 10); at(cap, (-7.0, H + 4.7, -3.0)); P.add(cap, S('steel', base=.45, up=.2, jit=0), True)
    # projection booth with a lens port toward the screen (+z)
    B(P, (6.0, 4.0, 6.0), (1.0, H + 2.5, 2.0), 'cream', .08, base=.55)
    for k in range(int(4.0 / .5)): P.add(quad(6.02, .05, 'x', 4.02, 2.0, H + .7 + k * .5), S('cream', base=.42, up=0, jit=0))
    B(P, (6.8, .3, 6.8), (1.0, H + 4.65, 2.0), 'teal', .05, base=.45)
    port = cyl(.6, .5, 10); at(port, (0, -.25, 0), (-90, 0, 0)); at(port, (1.0, H + 2.8, 5.1)); P.add(port, S('rubber', base=.3, up=0, jit=0))
    lens = cyl(.35, .1, 10); at(lens, (0, -.05, 0), (-90, 0, 0)); at(lens, (1.0, H + 2.8, 5.35)); P.gadd(lens, 'screen')
    return P
ls_props2.concession_hut = concession_hut

def barrier_wall(W=12.0, H=10.0, seed=1):
    """zombie-only entry: a hoarding of plywood sheets on a timber frame with a framed window opening (plank socket: 6
    wide, sill 3, head 9) in the middle, braces on the inside, sandbags at the foot. Origin bottom centre, faces -z
    (outside), wall plane z 0."""
    rng = random.Random(seed); P = Prop('Barrier_s%d' % seed); ow = 6.0
    for x in (-W / 2, -ow / 2 - .3, ow / 2 + .3, W / 2): B(P, (.4, H, .4), (x, H / 2, .25), 'wood', .03, base=.45)
    for y in (.6, H - .4): B(P, (W, .35, .3), (0, y, .25), 'wood', .02, base=.45)
    for sx in (-1, 1):                                                       # plywood sheets beside the window
        xc = sx * (ow / 2 + .3 + (W / 2 - ow / 2 - .3) / 2)
        for k in range(2):
            P.add(at(box((W / 2 - ow / 2 - .4, H / 2 + .12, .12), .02), (xc, H / 4 + k * H / 2, -.05 - .02 * k), (0, 0, rng.uniform(-1.5, 1.5))), S('wood', base=.6 + .05 * k, up=0, jit=.05, seed=k + sx))   # sheets overlap: no slit
    P.add(at(box((ow + .2, 3.0, .12), .02), (0, 1.5, -.05)), S('wood', base=.55, up=0, jit=.05))           # under the sill
    P.add(at(box((ow + .2, H - 9.0, .12), .02), (0, 9.0 + (H - 9.0) / 2, -.05)), S('wood', base=.55, up=0, jit=.05))
    for sx in (-1, 1): B(P, (.3, 6.0, .5), (sx * (ow / 2 + .15), 6.0, 0), 'wood', .03, base=.4)               # window jambs
    B(P, (ow + .6, .3, .6), (0, 2.85, 0), 'wood', .03, base=.4); B(P, (ow + .6, .3, .5), (0, 9.15, 0), 'wood', .03, base=.4)
    for k in range(4):
        x = -W / 2 + .8 + k * (W - 1.6) / 3
        if abs(x) < ow / 2 + .5: continue
        P.add(at(G.blob(.6, k + seed), (x, .3, -.7), s=(1.4, .55, .9)) if False else at(hull([V(dx, dy, dz) for dx in (-.7, .7) for dy in (0, .55) for dz in (-.45, .45)]), (x, 0, -.7)), S('dirt', base=.5, up=.2, jit=.05, seed=k))
    return P

def parking_line(L=16.0):
    P = Prop('ParkLine%d' % int(L)); P.add(quad(.35, L, 'y', .02, 0, 0), S('cream', base=.8, up=0, jit=0)); return P

def wheel_stop(L=6.0):
    P = Prop('WheelStop%d' % int(L))
    P.add(prism_x([(-.4, -.05), (.4, -.05), (.25, .45), (-.25, .45)], -L / 2, L / 2), S('concrete', base=.65, up=.2, jit=.04))
    for x in (-L / 4, L / 4): P.add(quad(.8, .5, 'z', -.32, x, .2), S('yellow', base=.7, up=0, jit=0))
    return P

# cars v3 live in ls_props3.car (bevelled body, arch lips, window rubber, deeper bumpers, wheels on y 0)

# ------------------------------------------------------------------ shop floor display (replaces the case_stack box piles)
def shipper_display(seed=1):
    """corrugated shipper display: printed pallet skirt, 2-3 stepped cardboard trays (die-cut tapered sides, printed
    front lip) full of real product facings, a die-cut printed header card on top, the bottom tier shrink-wrapped,
    one crushed front corner, a few facings missing / knocked over. Origin bottom centre, front -z."""
    rng = random.Random(seed * 31 + 5); P = Prop('Shipper_s%d' % seed)
    W, D = 2.6, 1.7; kraft = lambda b=.42, sd=0: S('cream', base=b, up=.12, jit=.04, seed=sd)
    tiers = 3 if seed % 2 else 2
    kinds = [('can', 'can'), ('bottle', 'big'), ('box', 'bag')][seed % 3]
    # pallet skirt with a printed band
    B(P, (W + .1, .32, D + .1), (0, .16, 0), 'cream', .02, base=.36)
    q = quad(W - .1, .22, 'z', -D / 2 - .06, 0, .16); P.glow.setdefault('label', MB()).add(q, planar_uv(LABELS[(seed + 3) % 8], (0, 1), (1, 1), -(W - .1) / 2, (W - .1) / 2, .05, .27))
    y = .32; th = .95; dz = .0
    for t in range(tiers):
        d = D - t * .35; zc = D / 2 - d / 2                                   # each tier steps back: a stair of trays
        B(P, (W, .05, d), (0, y + .025, zc), 'cream', 0, base=.4)                   # tray floor
        B(P, (W, th, .05), (0, y + th / 2, zc + d / 2 - .03), 'cream', 0, base=.38)  # tray back
        for sx in (-1, 1):                                                       # die-cut sides: tall at the back, low at the front
            side = prism_z([(-.025, 0), (.025, 0), (.025, th), (-.025, th)], 0, 1) if False else None
            pts = [(zc - d / 2, 0), (zc - d / 2, .32), (zc - d / 2 + .35, .42), (zc + d / 2, th), (zc + d / 2, 0)]
            sb = prism_z(pts, -.025, .025); at(sb, (0, 0, 0), (0, 90, 0)); at(sb, (sx * (W / 2 - .025), y, 0)); P.add(sb, kraft(.4, t + sx))
        crushed = (t == tiers - 1)
        if crushed:                                                              # front lip: left half crushed in and down
            P.add(at(box((W / 2, .3, .05), 0), (W / 4, y + .15, zc - d / 2 + .02)), kraft(.43, t))
            P.add(at(box((W / 2, .22, .05), 0), (-W / 4, y + .1, zc - d / 2 + .1), (8, -10, -7)), kraft(.36, t))
            P.add(at(box((.05, .25, .3), 0), (-W / 2 + .1, y + .12, zc - d / 2 + .12), (0, 25, 12)), kraft(.3, t))   # crease
        else:
            P.add(at(box((W, .3, .05), 0), (0, y + .15, zc - d / 2 + .02)), kraft(.43, t))
        q = quad(W * (.48 if crushed else .96), .24, 'z', zc - d / 2 - .01, W / 4 if crushed else 0, y + .15)
        lo = (W / 4 - W * .24) if crushed else -W * .48
        P.glow.setdefault('label', MB()).add(q, planar_uv(LABELS[(seed + t) % 8], (0, 1), (1, 1), lo, lo + W * (.48 if crushed else .96), y + .03, y + .27))
        # product facings: front row + a back row (looted gaps on the top tier)
        kind = kinds[t % 2]; col = PROD_COLS[(seed * 3 + t) % len(PROD_COLS)]; cell = LABELS[(seed * 2 + t) % 8]
        for row, zz in enumerate((zc - d / 2 + .32, zc - d / 2 + .78)[:2 if t == 0 else 1]):   # back row only on the bottom tray
            x = -W / 2 + .18
            while x < W / 2 - .3:
                if t == tiers - 1 and rng.random() < .3: x += .3; continue
                w = product(P, rng, kind, x + .1, y + .05, zz, col, -1, False, cell)
                x += w + .04
        if t == 0 and seed % 2 == 0:                                             # shrink-wrap over the bottom tier
            pts = [V(sx * (W / 2 + .04) * (1 - .03 * (sy > 0)), y + sy * (th - .05), zc + sz * (d / 2 + .04)) for sx in (-1, 1) for sy in (0, 1) for sz in (-1, 1)]
            pts.append(V(rng.uniform(-.3, .3), y + th + .04, zc))
            P.add(hull(pts), S('glass', base=.7, up=.2, jit=0))
        y += th * .62
    # die-cut header card (arched top) with a printed picture, on two back struts
    hy = y + .45; hw = W * .92
    outline = [(-hw / 2, 0), (hw / 2, 0), (hw / 2, .9)] + [(math.cos(a) * hw / 2, .9 + math.sin(a) * .35) for a in [k * math.pi / 8 for k in range(1, 8)]] + [(-hw / 2, .9)]
    hc = prism_z(outline, -.03, .03); at(hc, (0, hy, D / 2 - .05)); P.add(hc, kraft(.5))
    q = quad(hw * .86, 1.0, 'z', D / 2 - .09, 0, hy + .6); P.glow.setdefault('print', MB()).add(q, planar_uv(PRINTS[3], (0, 1), (1, 1), -hw * .43, hw * .43, hy + .1, hy + 1.1))   # soda shipper: the cola ad
    for sx in (-1, 1): B(P, (.06, hy - .3, .06), (sx * (hw / 2 - .15), (hy + .3) / 2 + .2, D / 2 - .02), 'cream', 0, base=.34)
    for k in range(2 + seed % 2):                                                # knocked-over facings on the floor in front
        product(P, rng, kinds[0], rng.uniform(-1.1, 1.1), 0, -D / 2 - rng.uniform(.4, 1.0), PROD_COLS[(seed + k) % 8], -1, True)
    return P


def barrier_brace(H=10.0):
    """inside brace for a barrier hoarding: its own prop with collision none, so players can't walk up it (N26)"""
    P = Prop('BarrierBrace')
    T(P, [V(0, 0, 2.2), V(0, H * .75, .4)], .14, 'wood', 4)
    P.add(at(box((.5, .25, .6), .02), (0, .12, 2.2)), S('wood', base=.4, up=0, jit=0))                       # foot cleat
    return P


# ------------------------------------------------------------------ cooler doors with REAL glass (cracked / smashed)
def _baked(bm, fn):
    uvs = [fn(f) for f in bm.faces]; it = {'i': 0}
    def b(face, uvs=uvs, it=it):
        r = uvs[it['i'] % len(uvs)]; it['i'] += 1; return r
    return b

def _jagged(rng, W, H, z=0.0):
    """jagged glass pieces left in a frame (W x H, origin bottom centre): corner + edge shards"""
    out = []
    for cx, cy, dx, dy in ((-1, 0, 1, 1), (1, 0, -1, 1), (-1, 1, 1, -1), (1, 1, -1, -1), (0, 1, 0, -1), (-1, .5, 1, 0)):
        x0, y0 = cx * W / 2, cy * H
        if dx == 0:
            pts = [(x0 - rng.uniform(.3, .6), y0), (x0 + rng.uniform(.3, .6), y0), (x0 + rng.uniform(-.2, .2), y0 - rng.uniform(.6, 1.6))]
        elif dy == 0:
            pts = [(x0, y0 - rng.uniform(.4, .8)), (x0, y0 + rng.uniform(.4, .8)), (x0 + dx * rng.uniform(.4, .9), y0 + rng.uniform(-.2, .2))]
        else:
            pts = [(x0, y0), (x0 + dx * rng.uniform(.5, 1.0), y0), (x0 + dx * rng.uniform(.1, .3), y0 + dy * rng.uniform(.3, .7)), (x0, y0 + dy * rng.uniform(.8, 2.0))]
        bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, y, z - .015)) for x, y in pts]); f.normal_update()
        ex = bmesh.ops.extrude_face_region(bm, geom=list(bm.faces))
        bmesh.ops.translate(bm, vec=V(0, 0, .03), verts=[v for v in ex['geom'] if isinstance(v, bmesh.types.BMVert)])
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        out.append(bm)
    return out

_cooler0 = ls_props.cooler_bank
def cooler_bank(doors=4, seed=3, dead=(2,), cracked=(), smashed=()):
    P = _cooler0(doors, seed, dead)
    rng = random.Random(seed * 7 + 1); DW = 2.5; W = doors * DW + .2; DH = 6.7; y0 = .45; zf = -3.0
    for d in range(doors):
        if d == doors - 1: continue                                  # the ajar door keeps its glare streak only (swung)
        x = -W / 2 + .1 + DW * (d + .5); gw, gh = DW - .32, DH - .36; yb = y0 + .05 + .18
        if d in smashed:
            for bm in _jagged(rng, gw, gh):
                at(bm, (x, yb, zf - .17)); P.add(bm, S('glass', base=.6, up=0, jit=0))
            continue
        g = box((gw, gh, .03), 0); at(g, (x, yb + gh / 2, zf - .17)); P.add(g, S('glass', base=.6, up=0, jit=0))
        if d in cracked:
            cw = min(gw, gh) * rng.uniform(.85, 1.0); cx = x + rng.uniform(-.1, .1); cy = yb + rng.uniform(gh * .3, gh * .7)
            cell = rng.choice(CRACKS)
            for side in (-1, 1):
                q = quad(cw, cw, 'z', zf - .17 + side * .022, cx, cy, flip=side > 0)
                P.glow.setdefault('crack', MB()).add(q, _baked(q, planar_uv(cell, (0, 1), (1, 1), cx - cw / 2, cx + cw / 2, cy - cw / 2, cy + cw / 2)))
    for sx in (-1, 1):                                               # steel end caps: no open cabinet ends, shelves hidden
        B(P, (.12, 7.6, 3.15), (sx * (W / 2 + .26), 3.8, -1.55), 'steel', .02, base=.42)
    B(P, (W + .6, .4, .12), (0, 8.55, -4.6), 'steel', .02, base=.42)   # straight top trim: two banks side by side read as one run
    return P
ls_props.cooler_bank = cooler_bank

_bglass0 = ls_props2.boarded_glass
def boarded_glass(W=5.0, H=6.5, seed=1):
    """storefront pane behind plywood: now visibly cracked between the boards"""
    P = _bglass0(W, H, seed); rng = random.Random(seed * 13)
    for k in range(2):
        cw = rng.uniform(1.6, 2.4); cx = rng.uniform(-W / 2 + cw / 2, W / 2 - cw / 2); cy = rng.uniform(cw / 2, H - cw / 2)
        cell = CRACKS[(seed + k) % 2]
        for side in (-1, 1):
            q = quad(cw, cw, 'z', .1 + side * .04, cx, cy, flip=side > 0)
            P.glow.setdefault('crack', MB()).add(q, _baked(q, planar_uv(cell, (0, 1), (1, 1), cx - cw / 2, cx + cw / 2, cy - cw / 2, cy + cw / 2)))
    return P
ls_props2.boarded_glass = boarded_glass


def power_lever():
    """the breaker throw handle: its own prop so the server can pull it DOWN (pivot = hinge on the lever housing).
    Built in the UP pose (35 deg off vertical); BuildLevel2/Unlocks rotate it about the pivot's local Z."""
    P = Prop('PowerLever')
    lv = Sub(); lv.add(at(box((.16, 1.7, .16), .04), (0, .85, 0)), S('steel', base=.7, up=.2, jit=0))
    lv.add(at(box((.55, .35, .35), .08), (0, 1.75, 0)), S('red', base=.55, up=.2, jit=0))
    lv.add(at(cyl(.14, .3, 8), (0, 0, 0), (90, 0, 0)), S('steel', base=.8, up=.1, jit=0), True)
    lv.emit(P, (0, 0, 0), [(0, 0, -35)])
    return P


# ------------------------------------------------------------------ deferred review items (round 3)
def fuse_glow():
    """power-on lights for the fuse box (same origin + yaw as power_box): a row of indicator lamps on the cabinet head,
    a green 'mains' lamp by the lever, and a caged bulkhead lamp on the wall to the right of the POWER spray. All glow
    keys: BuildLevel2 tags them PowerNeon (dark until the power is on)."""
    P = Prop('FuseGlow')
    for k in range(6):
        g = box((.16, .16, .06), 0); at(g, (-.85 + k * .34, 6.15, -.84)); P.gadd(g, 'amber' if k % 3 else 'emerg')
    g = cyl(.12, .08, 8); at(g, (0, 0, 0), (90, 0, 0)); at(g, (1.6, 5.35, -.7)); P.gadd(g, 'cooler')
    B(P, (.9, .5, .45), (4.0, 8.6, -.22), 'steel', .03, base=.45)                                            # bulkhead body
    for k in range(3): P.add(at(box((.06, .5, .06), 0), (3.7 + k * .3, 8.6, -.5)), S('steel', base=.6, up=0, jit=0))   # cage bars
    g = box((.7, .3, .12), 0); at(g, (4.0, 8.6, -.42)); P.gadd(g, 'tube')
    return P

def wash_brush(H=10.0):
    """tunnel brush: shaft + motor housing, then fluffy stacked bristle rolls - each roll a bulging 12-sided drum with a
    jagged fringe of strands round its waist (blue foam / grey cloth alternating), splash ring at the foot."""
    s = Sub()
    s.add(at(cyl(.18, H, 8), (0, .4, 0)), S('steel', base=.7, up=.1, jit=0), True)
    s.add(at(box((1.4, 1.2, 1.4), .1), (0, H + 1.0, 0)), S('cream', base=.6, up=.15, jit=0))
    s.add(at(cyl(.45, .5, 8), (0, H + 1.6, 0)), S('steel', base=.45, up=.1, jit=0), True)
    rng = random.Random(int(H * 10)); prof = []; y = 1.0
    while y < H - .2:                                                     # a fluffy foam roll: bulges + dips every 0.35
        prof.append((1.55 + .22 * math.sin(y * 9.0) + rng.uniform(-.08, .08), y)); y += .35
    prof = [(.3, .95)] + prof + [(.3, H - .15)]
    roll = lathe(prof, 16)
    for v in roll.verts:                                                  # strand noise: every vertex pushed in/out a little
        r = math.hypot(v.co.x, v.co.z)
        if r > .5:
            f = 1 + rng.uniform(-.09, .09); v.co.x *= f; v.co.z *= f
    s.add(roll, SF(lambda c, n: ('blue', .5) if int((c.y - 1) / 1.6) % 2 == 0 else ('steel', .58), up=.15), True)
    s.add(lathe([(1.8, .3), (1.85, .5), (1.7, .55), (.2, .55)], 10), S('steel', base=.5, up=.1, jit=0), True)
    return s
ls_props3.wash_brush = wash_brush

def tool_chest2(seed=1):
    """roller tool chest + top box, varied per seed: size, drawer layout, colour + worn edges; seed 2 has drawers
    pulled out with tools in them and the lid propped open."""
    rng = random.Random(seed * 17); P = Prop('ToolChest2_s%d' % seed)
    W = 4.4 if seed == 1 else 3.4; D = 1.6; Hc = 3.2 if seed == 1 else 3.6; col = 'red' if seed == 1 else 'blue'
    for x in (-W / 2 + .4, W / 2 - .4):
        for z in (-.6, .6): P.add(at(cyl(.18, .35, 6), (0, 0, 0), (90, 0, 0)), S('rubber', base=.3, up=0, jit=0)) if False else B(P, (.3, .35, .3), (x, .18, z), 'rubber', .03, base=.3)
    B(P, (W, Hc, D), (0, .35 + Hc / 2, 0), col, .06, base=.5)
    rows = [.6, 1.0, 1.4, 1.8, 2.3, 2.9, 3.4][:(6 if seed == 1 else 7)]
    rows = [y for y in rows if y < Hc + .3]
    for i, y in enumerate(rows[:-1]):
        h = rows[i + 1] - y - .05; split = (i < 3) if seed == 1 else (i % 2 == 1)
        cols_ = ((-W / 4 - .02, W / 2 - .1), (W / 4 + .02, W / 2 - .1)) if split else ((0, W - .3),)
        for cx, cw in cols_:
            out_ = seed == 2 and i in (1, 3)                                      # drawers pulled out
            dz = -.9 if out_ else 0
            P.add(at(box((cw, h, .06), .01), (cx, y + h / 2 + .35, -D / 2 - .03 + dz)), S(col, base=.42, up=0, jit=.04))
            P.add(at(box((cw * .6, .06, .1), 0), (cx, y + h + .23, -D / 2 - .1 + dz)), S('steel', base=.82, up=.1, jit=0))
            if out_:
                P.add(at(box((cw - .1, .05, .9), 0), (cx, y + .37, -D / 2 - .45)), S('steel', base=.5, up=0, jit=0))   # drawer floor
                for t in range(3):                                                # spanners / screwdrivers in it
                    P.add(at(box((.5, .05, .08), 0), (cx - .4 + t * .4, y + .42, -D / 2 - .45 + rng.uniform(-.2, .2)), (0, rng.uniform(-30, 30), 0)), S(rng.choice(['steel', 'red', 'yellow']), base=.6, up=.1, jit=0))
    for k in range(5):                                                            # worn / scuffed edges
        P.add(quad(rng.uniform(.3, .8), rng.uniform(.06, .14), 'z', -D / 2 - .065, rng.uniform(-W / 2 + .4, W / 2 - .4), rng.uniform(.6, Hc)), S('steel', base=.55, up=0, jit=0))
    top = 1.6 if seed == 1 else 1.2
    B(P, (W, top, D - .1), (0, .35 + Hc + top / 2, .05), col, .06, base=.55)
    lid = Sub(); lid.add(at(box((W + .1, .18, D), .04), (0, 0, D / 2)), S(col, base=.4, up=.1, jit=0))
    lid.emit(P, (0, .35 + Hc + top + .1, -D / 2 + .05), [(-55 if seed == 2 else 0, 0, 0)])
    B(P, (W * .5, .12, .12), (0, .35 + Hc * .6, D / 2 + .25), 'steel', .03, base=.7)                    # push handle
    return P


def ice_vend_alcove():
    """snack + soda vending pair. Snack: dark cabinet, recessed interior, 5 rows of real products on wire spirals
    behind a real glass pane, keypad column with buttons, coin slot, pickup flap, printed logo band. Soda: red cabinet,
    printed picture panel (atlas), 6 selection buttons, coin slot, can hatch, logo band. Origin bottom centre, front -z."""
    P = Prop('VendPair'); rng = random.Random(4)
    # snack cabinet is HOLLOW at the front: back, sides, top, base, and a frame round the window (a solid box hid the stock)
    B(P, (3.2, 6.4, .3), (-1.8, 3.2, 1.25), 'rubber', .03, base=.3)
    for x in (-3.3, -.3): B(P, (.2, 6.4, 2.8), (x, 3.2, 0), 'rubber', .03, base=.3)
    B(P, (3.2, .4, 2.8), (-1.8, 6.2, 0), 'rubber', .03, base=.3); B(P, (3.2, 1.3, 2.8), (-1.8, .65, 0), 'rubber', .03, base=.3)
    B(P, (.2, 4.7, .15), (-.95, 3.65, -1.33), 'rubber', .02, base=.3)                         # frame between window + keypad
    P.add(quad(2.3, 4.7, 'z', .9, -2.15, 3.65, flip=True), S('cream', base=.35, up=0, jit=0))           # light back panel inside
    for r in range(5):
        y = 1.55 + r * .92
        P.add(at(box((2.3, .05, 1.0), 0), (-2.15, y - .03, -1.0)), S('steel', base=.55, up=0, jit=0))
        for c in range(4):
            if rng.random() < .2: continue
            kind = ['bar', 'bag', 'can', 'box'][(r + c) % 4]
            product(P, rng, kind, -2.95 + c * .55, y, -1.15, PROD_COLS[(r * 3 + c) % 8], -1, False, LABELS[(r + c) % 8])
    # (the window pane is its own prop, vend_glass(): inside VendPair it exported fused into a red opaque part)
    g = box((2.1, .14, .1), 0); at(g, (-2.15, 5.85, -1.25)); P.gadd(g, 'tube')                            # interior light: the stock reads at night
    for r in range(5): g = box((2.2, .05, .04), 0); at(g, (-2.15, 1.5 + r * .92, -1.38)); P.gadd(g, 'cooler')
    B(P, (.6, 4.7, .1), (-.55, 3.65, -1.44), 'steel', .02, base=.45)                          # keypad column
    for k in range(9): B(P, (.14, .14, .06), (-.65 + (k % 3) * .1, 4.6 - (k // 3) * .22, -1.5), 'steel', 0, base=.85)
    B(P, (.25, .08, .06), (-.55, 3.7, -1.5), 'rubber', 0, base=.1)                            # coin slot
    B(P, (2.0, .5, .1), (-2.1, .75, -1.45), 'rubber', .02, base=.18)                          # pickup flap
    B(P, (3.2, 6.4, 2.8), (1.8, 3.2, 0), 'red', .06, base=.5)
    q = quad(2.1, 3.4, 'z', -1.42, 1.55, 4.0)
    P.glow.setdefault('print', MB()).add(q, _baked(q, planar_uv(PRINTS[3], (0, 1), (1, 1), .5, 2.6, 2.3, 5.7)))   # soda picture
    for k in range(6): B(P, (.42, .26, .1), (2.95, 5.0 - k * .42, -1.45), 'steel', .02, base=.8)
    B(P, (.25, .08, .06), (2.95, 2.3, -1.5), 'rubber', 0, base=.1)
    B(P, (1.1, .55, .12), (1.6, .9, -1.45), 'rubber', .02, base=.2)                          # can hatch
    for x0 in (-1.8, 1.8):                                                                   # logo bands
        q = quad(3.0, .6, 'z', -1.43, x0, 6.0)
        P.glow.setdefault('label', MB()).add(q, _baked(q, planar_uv(LABELS[2 if x0 < 0 else 5], (0, 1), (1, 1), x0 - 1.5, x0 + 1.5, 5.7, 6.3)))
    return P
ls_props2.ice_vend_alcove = ice_vend_alcove


def vend_glass():
    """the snack machine's window pane on its own (same origin + yaw as ice_vend_alcove): BuildLevel2 makes it see-through"""
    P = Prop('VendGlass')
    g = box((2.05, 4.6, .04), 0); at(g, (-2.15, 3.65, -1.48)); P.add(g, S('glass', base=.6, up=0, jit=0))
    return P
