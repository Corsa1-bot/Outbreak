# Last Stop v2 prop kit, part 7: remodels (user 2026-11-25): mystery box, raised 3D sign letters, buy door, debris
# barricade, denser chain-link, diner coffee machine. Rules from vault/armoury.md "Model bar": three depths, two dark
# tones + one warm accent, real recesses, curves from splines / lathes, bevels that catch light, readable silhouettes.
import bpy, re, os
from ls_props6 import *

BRASS = ('yellow', .5)


def _outward(bm):
    """closed pieces turned inside out (prism_z on some profiles): Blender shows them, Roblox culls them"""
    if len(bm.faces) > 3 and all(len(e.link_faces) == 2 for e in bm.edges) and bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
    return bm


if not hasattr(Prop, '_add'):
    Prop._add = Prop.add
    Prop.add = lambda self, bm, sh, smooth=False: Prop._add(self, _outward(bm), sh, smooth)


FONT = 'C:/Windows/Fonts/arialbd.ttf'                                       # plain bold grotesque, like printed shop letters


def _font(cu):
    if os.path.exists(FONT): cu.font = bpy.data.fonts.load(FONT, check_existing=True)


def text3d(P, text, h, depth, loc, col='cream', base=.8, face=None, fat=.012, glow=None, spacing=1.06, res=2, bev=.018):
    """raised letters: bevelled extrusion, centred on loc, reading from -Z. face = (colour, base) of the front faces."""
    cu = bpy.data.curves.new('t', 'FONT')
    _font(cu)
    cu.body, cu.align_x, cu.align_y, cu.size = text, 'CENTER', 'CENTER', 1
    cu.extrude, cu.bevel_depth, cu.bevel_resolution, cu.resolution_u = depth / h / 2, bev, 0, res
    cu.offset, cu.space_character = fat, spacing
    ob = bpy.data.objects.new('t', cu)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.update()
    me = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    bm = bmesh.new(); bm.from_mesh(me)
    ob.to_mesh_clear(); bpy.data.objects.remove(ob); bpy.data.curves.remove(cu)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004)
    bmesh.ops.dissolve_limit(bm, angle_limit=.09, verts=bm.verts, edges=bm.edges)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    for v in bm.verts: v.co = V(-v.co.x * h + loc[0], v.co.y * h + loc[1], -v.co.z * h + loc[2])
    bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    back = [f for f in bm.faces if f.normal.z > .9]
    bmesh.ops.delete(bm, geom=back, context='FACES')                       # against the board
    if glow:
        fr = bm.copy()
        bmesh.ops.delete(fr, geom=[f for f in fr.faces if f.normal.z > -.9], context='FACES')
        for v in fr.verts: v.co.z -= .004
        P.gadd(fr, glow)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -.9], context='FACES')
    elif face:
        fr = bm.copy()
        bmesh.ops.delete(fr, geom=[f for f in fr.faces if f.normal.z > -.9], context='FACES')
        for v in fr.verts: v.co.z -= .004
        P.add(fr, S(face[0], base=face[1], up=0, jit=0))
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -.9], context='FACES')
    P.add(bm, S(col, base=base, up=.1, jit=0))


def stadium(w, h, n=5):
    """rounded slot outline (w along x, h along y)"""
    r = min(w, h) / 2
    cx, cy = w / 2 - r, h / 2 - r
    pts = []
    for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for k in range(n):
            a = math.radians(a0 + 90 * k / (n - 1))
            p = (sx * cx + math.cos(a) * r, sy * cy + math.sin(a) * r)
            if not pts or (abs(p[0] - pts[-1][0]) + abs(p[1] - pts[-1][1])) > 1e-4: pts.append(p)
    return pts


def slot(P, w, h, x, y, z, rim='steel', rb=.4):
    """recessed slot on a -Z face: raised rim ring, dark floor set back"""
    o, i = stadium(w + .09, h + .09), stadium(w, h)
    bm = bmesh.new()
    O = [bm.verts.new((a + x, b + y, z)) for a, b in o]; F = [bm.verts.new((a + x, b + y, z - .035)) for a, b in [(p[0] * .985, p[1] * .985) for p in o]]
    I = [bm.verts.new((a + x, b + y, z - .035)) for a, b in i]; D = [bm.verts.new((a + x, b + y, z - .002)) for a, b in i]
    n = len(o)
    for A, Bb in ((O, F), (F, I), (I, D)):
        for k in range(n): bm.faces.new((A[k], A[(k + 1) % n], Bb[(k + 1) % n], Bb[k]))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    if sum(f.normal.z for f in bm.faces if abs(f.normal.z) > .8) > 0: bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
    P.add(bm, S(rim, base=rb, up=.1, jit=0))
    fl = bmesh.new(); f = fl.faces.new([fl.verts.new((a + x, b + y, z - .004)) for a, b in i]); f.normal_update()
    if f.normal.z > 0: f.normal_flip()
    P.add(fl, S('rubber', base=.05, up=0, jit=0))


def bolt(P, x, y, z, r=.06, col='steel', base=.75):
    P.add(at(lathe([(r, 0), (r, .03), (r * .6, .06), (0, .06)], 6), (x, y, z), (-90, 0, 0)), S(col, base=base, up=.2, jit=0))


def chain(P, ctrl, r=.11, col='steel', base=.5, step=.3):
    """links along a spline, every other one turned"""
    pts = spline(ctrl, 60); d = 0; last = pts[0]; k = 0
    for p in pts[1:]:
        d += (p - last).length
        if d >= step:
            t = (p - last).normalized(); s = t.orthogonal().normalized(); u = t.cross(s)
            if k % 2: s, u = u, s
            ring = [p + t * math.cos(a) * step * .72 + s * math.sin(a) * r for a in [j * math.tau / 6 for j in range(7)]]
            P.add(tube(ring, r * .32, 3, False, False), S(col, base=base, up=.15, jit=0), True)
            d = 0; k += 1
        last = p


# ------------------------------------------------------------------ mystery box (7 x 2.6 x 2.6, front -Z)
def _arch(L, W, y0, rise, n=8):
    """lid profile in Z-Y: shallow barrel arch"""
    return [(-W / 2, y0)] + [(-W / 2 * math.cos(math.pi * k / n), y0 + rise * .35 + rise * .65 * math.sin(math.pi * k / n)) for k in range(n + 1)] + [(W / 2, y0)]


def mystery_box_body():
    P = Prop('MysteryBoxBody'); W, D, H = 6.8, 2.5, 1.75; y0 = .3
    # skid feet: curved rockers
    for x in (-2.5, 2.5):
        pts = [V(x, .12 + .1 * (abs(z) / 1.25) ** 2, z) for z in [-1.25 + 2.5 * k / 8 for k in range(9)]]
        P.add(tube(pts, .13, 6, True, True), S('steel', base=.22, up=.1, jit=0), True)
        for z in (-.9, .9): CY(P, .09, .3, (x, .12, z), 'steel', 6, base=.3)
    # hollow shell: 4 walls + floor, outer skin dark, mouth rim rounded
    t = .16
    for sz in (-1, 1): P.add(at(rbox((W, H, t), .05, 2), (0, y0 + H / 2, sz * (D / 2 - t / 2))), S('steel', base=.16, up=.12, jit=.02))
    for sx in (-1, 1): P.add(at(rbox((t, H, D - .2), .05, 2), (sx * (W / 2 - t / 2), y0 + H / 2, 0)), S('steel', base=.16, up=.12, jit=.02))
    B(P, (W - .2, .1, D - .2), (0, y0 + .06, 0), 'rubber', 0, base=.05)
    for sz in (-1, 1):                                                         # padded inner liner, seen when open
        for k in range(6): P.add(at(rbox((W / 6 - .12, H - .35, .1), .05, 1), (-W / 2 + .62 + k * (W - .25) / 6, y0 + H / 2, sz * (D / 2 - t - .05))), S('red', base=.12, up=.1, jit=.02, seed=k))
    rim = [V(-W / 2, y0 + H, -D / 2), V(W / 2, y0 + H, -D / 2), V(W / 2, y0 + H, D / 2), V(-W / 2, y0 + H, D / 2), V(-W / 2, y0 + H, -D / 2)]
    for a, b in zip(rim, rim[1:]): P.add(tube([a, b], .09, 6, True, True), S(BRASS[0], base=BRASS[1], up=.2, jit=0), True)
    for sz in (-1, 1):
        z = sz * D / 2
        # raised side plates with slots, brass waist rail, bolts (front and back built facing -Z, back one turned)
        Q = Prop('q') if False else P
        s = Sub()
        for xc in (-2.25, 2.25):
            s.add(at(prism_z([(-.98, -.62), (.98, -.62), (.98, .38), (.74, .62), (-.74, .62), (-.98, .38)], -.06, .06), (xc, y0 + .86, -D / 2 - .05)), S('steel', base=.27, up=.14, jit=0))
        s.add(at(prism_z([(-1.05, -.7), (1.05, -.7), (1.05, .5), (.8, .74), (-.8, .74), (-1.05, .5)], -.08, .08), (0, y0 + .86, -D / 2 - .06)), S(BRASS[0], base=.36, up=.14, jit=0))
        s.add(at(prism_z([(-.93, -.58), (.93, -.58), (.93, .44), (.72, .64), (-.72, .64), (-.93, .44)], -.06, .06), (0, y0 + .86, -D / 2 - .12)), S('steel', base=.13, up=.1, jit=0))
        s.emit(P, (0, 0, 0), [] if sz < 0 else [(0, 180, 0)])
    z = -D / 2
    for xc in (-2.25, 2.25):
        for dx in (-.42, 0, .42): slot(P, .2, .72, xc + dx, y0 + .86, z - .112)
        for dx in (-.86, .86):
            for dy in (-.5, .3): bolt(P, xc + dx, y0 + .86 + dy, z - .11, .05, BRASS[0], .6)
    for y, r in ((y0 + .08, .1), (y0 + H - .14, .07)):                           # waist + foot rails, all round, curved at the corners
        loop = []
        for sx, sz, a0 in ((1, -1, 0), (1, 1, 90), (-1, 1, 180), (-1, -1, 270)):
            for k in range(4):
                a = math.radians(a0 - 90 + 90 * k / 3)
                loop.append(V(sx * (W / 2 - .12) + math.cos(a) * .2, y, sz * (D / 2 - .12) + math.sin(a) * .2))
        loop.append(loop[0])
        P.add(tube(loop, r, 6, False, False), S(BRASS[0], base=BRASS[1], up=.18, jit=0), True)
    for sx in (-1, 1):                                                         # corner posts (rounded) + carry handles
        for sz in (-1, 1): P.add(at(lathe([(.19, 0), (.22, .08), (.16, .2), (.16, H - .3), (.22, H - .16), (.2, H - .02), (0, H)], 8), (sx * (W / 2 - .02), y0, sz * (D / 2 - .02))), S('steel', base=.3, up=.15, jit=0), True)
        hx = sx * (W / 2 + .05)
        pts = [(hx, y0 + 1.2, -.55), (hx + sx * .3, y0 + 1.16, -.5), (hx + sx * .42, y0 + 1.02, -.2), (hx + sx * .42, y0 + 1.02, .2), (hx + sx * .3, y0 + 1.16, .5), (hx, y0 + 1.2, .55)]
        P.add(tube(spline(pts, 12), .075, 6, True, True), S('steel', base=.5, up=.15, jit=0), True)
        for zz in (-.55, .55): P.add(at(rbox((.14, .34, .26), .05, 1), (hx, y0 + 1.2, zz)), S(BRASS[0], base=.4, up=.15, jit=0))
    text3d(P, '?', 1.35, .16, (0, y0 + .86, z - .24), 'yellow', .45, glow='amber')
    P.gadd(at(box((W - .5, .05, .03), 0), (0, y0 + H - .02, z - .085)), 'amber')   # light in the seam
    for xc in (-1.35, 1.35):                                                    # hasps, half on the body
        P.add(at(rbox((.34, .5, .14), .05, 2), (xc, y0 + H - .3, z - .1)), S(BRASS[0], base=.55, up=.2, jit=0))
        P.add(at(lathe([(.09, 0), (.12, .05), (.05, .1), (0, .1)], 8), (xc, y0 + H - .36, z - .17), (-90, 0, 0)), S('steel', base=.2, up=.2, jit=0), True)
    chain(P, [(-3.3, y0 + H + .02, -1.1), (-2.9, y0 + 1.1, z - .24), (-1.6, y0 + .35, z - .3), (-.1, y0 + .16, z - .3), (1.6, y0 + .4, z - .3), (2.9, y0 + 1.15, z - .24), (3.3, y0 + H + .02, -1.1)], .1, 'steel', .42, .26)
    return P


def mystery_box_lid():
    """origin on the hinge line (bottom back edge), front -Z, closed pose"""
    P = Prop('MysteryBoxLid'); W, D = 6.9, 2.6; zc = -D / 2
    prof = _arch(W, D, 0, .85)
    outer = prism_x([(z, y) for z, y in prof], -W / 2, W / 2)
    P.add(at(outer, (0, .05, zc)), S('steel', base=.17, up=.16, jit=.02))
    n = 8
    for xc, w, off, col, b in ((-2.6, .42, .07, 'steel', .3), (2.6, .42, .07, 'steel', .3), (-1.35, .22, .1, BRASS[0], .5), (1.35, .22, .1, BRASS[0], .5)):  # straps bent over the arch
        pts = [V(xc, y + .05 + off * .4, z + zc) for z, y in _arch(W, D + off, 0, .85 + off)]
        for a, b_ in zip(pts, pts[1:]):
            d = b_ - a
            P.add(at(box((w, .09, d.length + .05), .02), tuple((a + b_) / 2), (math.degrees(math.atan2(-d.y, d.z)), 0, 0)), S(col, base=b, up=.15, jit=0))
    for sx in (-1, 1):                                                         # end caps: layered arch plates with a round vent
        for k, (g, b, c) in enumerate(((.0, .28, 'steel'), (-.22, .13, 'steel'))):
            pr = [(z * (1 + g * .6), y * (1 + g) + .06) for z, y in prof]
            P.add(at(prism_x(pr, -.05, .05), (sx * (W / 2 + .04 + k * .05), .03, zc)), S(c, base=b, up=.12, jit=0))
        P.add(at(lathe([(.3, 0), (.3, .06), (.22, .1), (.18, .03), (0, .03)], 12), (sx * (W / 2 + .13), .5, zc), (0, 0, -90 * sx)), S(BRASS[0], base=.5, up=.15, jit=0), True)
    for k in range(6):                                                         # padded underside in a brass frame, seen when it is open
        P.add(at(rbox((W / 6 - .16, .1, D - .75), .05, 1), (-W / 2 + .62 + k * (W - .25) / 6, .03, zc)), S('red', base=.12, up=.1, jit=.02, seed=k))
    for z in (-.22, -D + .22): P.add(at(box((W - .3, .1, .12), .02), (0, .03, z)), S(BRASS[0], base=.45, up=.1, jit=0))
    for sx in (-1, 1): P.add(at(box((.12, .1, D - .3), .02), (sx * (W / 2 - .14), .03, zc)), S(BRASS[0], base=.45, up=.1, jit=0))
    ridge = [V(x, .97 + .03 * math.sin(x * 3), zc) for x in [-W / 2 + .3 + k * (W - .6) / 10 for k in range(11)]]
    P.add(tube(ridge, .1, 6, True, True), S(BRASS[0], base=.45, up=.2, jit=0), True)
    for xc in (-1.35, 1.35): P.add(at(rbox((.3, .34, .16), .05, 2), (xc, .02, -D - .07)), S(BRASS[0], base=.55, up=.2, jit=0))
    text3d(P, '?', .8, .12, (0, .42, -D - .02), 'yellow', .45, glow='amber')
    CY(P, .1, W - .4, (W / 2 - .2, .02, 0), 'steel', 8, rot=(0, 0, 90), base=.35)
    return P


# ------------------------------------------------------------------ raised signs
def sign_board(name, lines, W=10.0, H=2.2, h=1.1, col='red', letters=('cream', .85), arrow=False):
    P = Prop(name)
    P.add(at(prism_z([(x * W / 2, y * H / 2) for x, y in [(-1, -.8), (-.965, -1), (.965, -1), (1, -.8), (1, .8), (.965, 1), (-.965, 1), (-1, .8)]], -.11, .11), (0, H / 2, 0)), S('steel', base=.3, up=.12, jit=0))
    P.add(at(prism_z([(x * (W / 2 - .18), y * (H / 2 - .18)) for x, y in [(-1, -.8), (-.965, -1), (.965, -1), (1, -.8), (1, .8), (.965, 1), (-.965, 1), (-1, .8)]], -.05, .05), (0, H / 2, -.13)), S(col, base=.36, up=.08, jit=.02))
    for k, l in enumerate(lines):
        text3d(P, l, h, .26, (0, H / 2 + ((len(lines) - 1) / 2 - k) * h * 1.02, -.3), letters[0], letters[1] - .3, face=letters)
    for sx in (-1, 1):
        for y in (.24, H - .24): bolt(P, sx * (W / 2 - .28), y, -.18, .07)
        P.add(tube(spline([(sx * (W / 2 - 1.2), H, 0), (sx * (W / 2 - 1.15), H + .35, .05), (sx * (W / 2 - .9), H + .7, .1), (sx * (W / 2 - .95), H + 1.1, .1)], 8), .05, 5, True, True), S('steel', base=.4, up=.1, jit=0), True)
    return P


# ------------------------------------------------------------------ buy door leaf (3.62 x 8.6, origin on the hinge, front -Z)
def buy_door(hand=1):
    P = Prop('DoorPanelB_%s' % ('R' if hand > 0 else 'L')); W, H = 3.62, 8.6; hx0 = hand * W / 2
    P.add(at(rbox((W, H, .34), .06, 1), (hx0, H / 2, 0)), S('steel', base=.2, up=.1, jit=.02))
    for sz in (-1, 1):
        s = Sub()
        s.add(at(prism_z([(-1.7, -.95), (1.7, -.95), (1.7, .72), (1.42, .95), (-1.42, .95), (-1.7, .72)], -.05, .05), (0, 1.35, -.2)), S('steel', base=.32, up=.12, jit=0))        # kick plate
        s.add(at(prism_z([(-1.7, -1.05), (1.7, -1.05), (1.7, 1.05), (-1.7, 1.05)], -.05, .05), (0, 3.75, -.2)), S('red', base=.42, up=.1, jit=0))                                        # red lock band: the thing you notice
        for k in range(5):                                                      # raised hazard bars across the band
            x = -1.55 + k * .6
            s.add(at(prism_z([(0, -.95), (.32, -.95), (.75, .95), (.43, .95)], -.03, .03), (x - .1, 3.75, -.265)), S('yellow', base=.55, up=.05, jit=0))
        fr = [V(math.cos(a) * 1.02, 6.5 + math.sin(a) * 1.02, -.22) for a in [k * math.tau / 12 for k in range(13)]]                                                                  # porthole
        s.add(tube(fr, .13, 5, False, False), S('steel', base=.55, up=.15, jit=0), True)
        s.add(at(lathe([(.98, .03), (0, .03)], 12), (0, 6.5, -.17), (-90, 0, 0)), S('glass', base=.35, up=0, jit=0))
        for k in range(6 if sz < 0 else 0):
            a = k * math.tau / 6 + .2
            s.add(at(lathe([(.07, 0), (.07, .04), (0, .06)], 6), (math.cos(a) * 1.24, 6.5 + math.sin(a) * 1.24, -.17), (-90, 0, 0)), S('steel', base=.75, up=.2, jit=0))
        for k in (-1, 0, 1): s.add(at(box((.04, 1.96 * math.sqrt(max(.05, 1 - (k * .36) ** 2)), .03), 0), (k * .36, 6.5, -.215)), S('steel', base=.3, up=0, jit=0))
        if sz > 0:
            s.emit(P, (hx0, 0, 0), [(0, 180, 0)]); continue
        # wheel lock: rim, spokes, hub
        c = V(0, 3.75, -.52)
        s.add(tube([c + V(math.cos(a) * .62, math.sin(a) * .62, 0) for a in [k * math.tau / 12 for k in range(13)]], .085, 5, False, False), S('steel', base=.7, up=.2, jit=0), True)
        for k in range(3):
            a = k * math.tau / 3 + .5
            s.add(tube(spline([tuple(c + V(0, 0, .12)), tuple(c + V(math.cos(a) * .3, math.sin(a) * .3, .06)), tuple(c + V(math.cos(a) * .6, math.sin(a) * .6, 0))], 5), .06, 5, True, True), S('steel', base=.6, up=.2, jit=0), True)
        s.add(at(lathe([(.24, 0), (.2, .2), (.12, .34), (0, .36)], 8), (c.x, c.y, -.2), (-90, 0, 0)), S('steel', base=.4, up=.2, jit=0), True)
        s.emit(P, (hx0, 0, 0), [])
    for y in (1.0, 4.3, 7.6):                                                  # hinges
        P.add(at(cyl(.14, .8, 6), (0, y - .4, -.1)), S('steel', base=.5, up=.15, jit=0), True)
        P.add(at(prism_z([(0, -.28), (1.1, -.14), (1.22, 0), (1.1, .14), (0, .28)], -.04, .04), (0, y, -.2), (0, 0, 0 if hand > 0 else 180)), S('steel', base=.45, up=.15, jit=0))
    P.gadd(at(box((W - .5, .07, .04), 0), (hx0, 4.95, -.19)), 'emerg')
    P.gadd(at(box((W - .5, .07, .04), 0), (hx0, 2.55, -.19)), 'emerg')
    return P


# ------------------------------------------------------------------ debris barricade (8 wide, 7 tall, front -Z)
def barricade(seed=1, W=8.0):
    rng = random.Random(seed); P = Prop('Debris_b%d' % seed); P.tips = []
    # tipped shelf / fridge slab at the back
    P.add(at(rbox((3.0, 6.2, 1.5), .18, 1), (-1.9, 3.0, .6), (-8, 10, -11)), S('cream', base=.42, up=.15, jit=.02))
    P.add(at(rbox((2.5, 2.4, .12), .08, 1), (-2.2, 4.4, -.3), (-8, 10, -11)), S('cream', base=.55, up=.15, jit=0))
    P.add(at(rbox((2.5, 2.8, .12), .08, 1), (-1.75, 1.7, -.28), (-8, 10, -11)), S('cream', base=.5, up=.15, jit=0))
    P.add(tube(spline([(-1.2, 5.2, -.5), (-1.05, 4.9, -.72), (-.95, 4.3, -.72), (-.95, 3.9, -.5)], 5), .07, 5, True, True), S('steel', base=.75, up=.2, jit=0), True)
    # tyres: lathed, leaning / stacked
    tyre = lathe([(.55, -.28), (.86, -.34), (1.0, -.2), (1.02, 0), (1.0, .2), (.86, .34), (.55, .28), (.5, 0)], 8, True)
    for loc, rot in (((2.6, .34, -.6), (0, 0, 0)), ((2.75, 1.0, -.55), (4, 0, 3)), ((2.45, 1.66, -.5), (-5, 0, -4)), ((.9, 1.0, -1.15), (78, 18, 0))):
        P.add(at(tyre.copy(), loc, rot), S('rubber', base=.38, up=.2, jit=.02), True)
        P.add(at(lathe([(0, .02), (.3, .06), (.5, .2), (.52, 0), (.5, -.2), (0, -.02)], 8), loc, rot), S('steel', base=.3, up=.1, jit=0), True)
    # oil drum on its side, ribbed
    drum = lathe([(0, 0), (.82, 0), (.86, .06), (.8, .12), (.8, .85), (.88, .92), (.8, .99), (.8, 1.75), (.88, 1.82), (.8, 1.89), (.8, 2.6), (.86, 2.66), (.82, 2.72), (0, 2.72)], 8)
    P.add(at(drum.copy(), (-.2, .86, -1.5), (0, 24, 90)), S('teal', base=.45, up=.18, jit=.03), True)
    P.add(at(drum.copy(), (3.3, 0, .9), (0, 0, -6)), S('red', base=.36, up=.18, jit=.03), True)
    # planks: warped, nailed across
    for k in range(7):
        y, tilt = .9 + k * .95 + rng.uniform(-.15, .15), rng.uniform(-13, 13)
        L, bow = rng.uniform(6.2, 8.2), rng.uniform(-.25, .25)
        pts = [V(-L / 2 + L * i / 6, bow * math.sin(math.pi * i / 6), rng.uniform(-.02, .02)) for i in range(7)][::2]
        for a, b in zip(pts, pts[1:]):
            m, d = (a + b) / 2, b - a
            ang = math.degrees(math.atan2(d.y, d.x))
            c, s_ = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
            P.add(at(box((d.length + .04, .62, .14), .025), (m.x * c - m.y * s_ + rng.uniform(-.01, .01), y + m.x * s_ + m.y * c, -.9 - (k % 3) * .16), (0, 0, tilt + ang)), S('wood', base=.42 + .05 * (k % 3), up=.1, jit=.04, seed=k))
        for x in (-L / 2 + .4, L / 2 - .4)[:k % 2 * 2]: bolt(P, x * math.cos(math.radians(tilt)), y + x * math.sin(math.radians(tilt)), -.98 - (k % 3) * .16, .05)
    # chair: bent tube legs, curved back
    c = V(.6, 3.3, -1.5)
    for sx in (-.5, .5):
        P.add(tube(spline([tuple(c + V(sx, -1.5, -.5)), tuple(c + V(sx, -.1, -.45)), tuple(c + V(sx, 0, 0)), tuple(c + V(sx, 0, .5)), tuple(c + V(sx, .6, .62)), tuple(c + V(sx * .8, 1.6, .8))], 7), .06, 4, True, True), S('steel', base=.6, up=.2, jit=0), True)
    P.add(at(rbox((1.15, .16, 1.1), .07, 1), tuple(c + V(0, .1, 0))), S('red', base=.45, up=.15, jit=0))
    P.add(at(rbox((1.05, .7, .14), .07, 1), tuple(c + V(0, 1.2, .74)), (-12, 0, 0)), S('red', base=.45, up=.15, jit=0))
    # sandbags at the foot: pinched pillows
    for k in range(5):
        x = -W / 2 + .7 + k * (W - 1.4) / 4
        bag = rbox((1.5, .55, .85), .24, 1)
        for v in bag.verts: v.co.y *= 1 - .35 * (abs(v.co.x) / .75) ** 2
        P.add(at(bag, (x, .27 + .02 * (k % 2), -2.1 + .25 * (k % 2)), (0, rng.uniform(-14, 14), rng.uniform(-3, 3))), S('dirt', base=.55, up=.22, jit=.04, seed=k), True)
    # cables + a chain slung over it
    wire(P, [(-3.6, 6.2, -.4), (-2.4, 5.3, -1.2), (-.6, 5.0, -1.5), (1.6, 5.6, -1.3), (3.4, 6.4, -.5)], .07, SHEATH[0], rng, 10, end=False)
    wire(P, [(2.2, 6.6, -.4), (2.6, 5.4, -1.2), (2.4, 4.2, -1.45), (2.9, 3.2, -1.3), (2.7, 2.6, -1.5)], .06, SHEATH[1], rng, 9)
    chain(P, [(-3.5, 4.6, -1.0), (-1.8, 3.7, -1.5), (0, 3.4, -1.55), (1.8, 3.8, -1.5), (3.5, 4.7, -1.0)], .13, 'steel', .5, .62)
    P.add(at(rbox((.62, .55, .28), .1, 1), (0, 3.05, -1.62)), S(BRASS[0], base=.55, up=.2, jit=0))
    P.add(tube(spline([(-.2, 3.3, -1.62), (-.2, 3.62, -1.62), (0, 3.75, -1.62), (.2, 3.62, -1.62), (.2, 3.3, -1.62)], 5), .06, 5, True, True), S('steel', base=.75, up=.2, jit=0), True)
    return P


# ------------------------------------------------------------------ chain-link: woven flat wires, twice as dense, barbed arms
def chainlink2(name, W, left=True, right=True, arms=True, H=7.0):
    """W = distance between the post lines; an end without a post stops .22 short (its neighbour owns the post)"""
    P = Prop(name)
    xl, xr = -W / 2 + (0 if left else .22), W / 2 - (0 if right else .22)
    for x, on in ((-W / 2, left), (W / 2, right)):
        if not on: continue
        P.add(at(cyl(.15, H + .5, 6), (x, -.5, 0)), S('steel', base=.6, up=.1, jit=0), True)
        P.add(at(lathe([(.2, 0), (.2, .1), (.12, .24), (0, .28)], 6), (x, H, 0)), S('steel', base=.55, up=.1, jit=0), True)
        if arms: P.add(tube(spline([(x, H, 0), (x, H + .5, -.1), (x, H + .95, -.45)], 4), .07, 4, True, True), S('steel', base=.5, up=.1, jit=0), True)
    T(P, [V(xl, H - .15, 0), V(xr, H - .15, 0)], .08, 'steel', 5)
    T(P, [V(xl + (xr - xl) * k / 6, .14 + .05 * math.sin(k * 2.1), 0) for k in range(7)], .035, 'steel', 3)
    y0, y1, sp, w = .2, H - .2, 1.0, .03
    bm = bmesh.new()
    for k in range(-int((y1 - y0) / sp) - 2, int((xr - xl + y1 - y0) / sp) + 3):
        for d in (-1, 1):
            x0 = xl + k * sp; ya, yb = y0, y1
            if d > 0: ya, yb = max(ya, y0 + xl - x0), min(yb, y0 + xr - x0)
            else: ya, yb = max(ya, y0 + x0 - xr), min(yb, y0 + x0 - xl)
            if yb - ya < .15: continue
            a, b = V(x0 + d * (ya - y0), ya, d * .02), V(x0 + d * (yb - y0), yb, d * .02)
            n = V(-(b - a).y, (b - a).x, 0).normalized() * w
            for flip in (0,):                                              # one side: the part is DoubleSided in Studio
                vs = [bm.verts.new(p) for p in (a + n, b + n, b - n, a - n)]
                bm.faces.new(vs if flip else vs[::-1])
    P.add(bm, S('steel', base=.55, up=0, jit=0))
    for k in range(2 if arms else 0):
        y, z = H + .42 + k * .42, -.08 - k * .28
        T(P, [V(xl + (xr - xl) * i / 3, y - .07 * math.sin(math.pi * i / 3), z) for i in range(4)], .024, 'steel', 3)
    return P


# ------------------------------------------------------------------ diner coffee machine (4 x 2 x 3.4, front -Z)
def espresso(P=None):
    P = P or Prop('Espresso'); W = 3.8
    prof = [(-.95, 0), (.95, 0), (1.0, .25), (.95, 1.9), (.6, 2.5), (-.35, 2.62), (-.85, 2.3), (-.98, 1.95), (-.55, 1.75), (-.5, .55), (-.95, .42)]
    P.add(prism_x(prof, -W / 2, W / 2), S('steel', base=.66, up=.2, jit=0))
    for sx in (-1, 1):
        P.add(at(prism_x([(z * 1.06, y * 1.03 + .02) for z, y in prof], -.07, .07), (sx * (W / 2 + .05), 0, 0)), S('red', base=.42, up=.15, jit=0))
        P.add(at(lathe([(.42, 0), (.42, .05), (.3, .1), (0, .1)], 14), (sx * (W / 2 + .12), 1.25, .15), (0, 0, -90 * sx)), S('steel', base=.75, up=.2, jit=0), True)
    P.add(tube(spline([(-W / 2, 2.72, -.5), (-W / 4, 2.86, -.5), (0, 2.9, -.5), (W / 4, 2.86, -.5), (W / 2, 2.72, -.5)], 6), .07, 6, True, True), S('steel', base=.85, up=.2, jit=0), True)
    P.add(tube(spline([(-W / 2, 2.72, .5), (-W / 4, 2.86, .5), (0, 2.9, .5), (W / 4, 2.86, .5), (W / 2, 2.72, .5)], 6), .07, 6, True, True), S('steel', base=.85, up=.2, jit=0), True)
    for i in range(3):                                                         # group heads + portafilters
        x = -1.15 + i * 1.15
        P.add(at(lathe([(0, -.1), (.3, -.1), (.34, 0), (.34, .22), (.22, .3), (.2, .42), (0, .42)], 8), (x, 1.45, -.72)), S('steel', base=.8, up=.25, jit=0), True)
        P.add(at(lathe([(0, 0), (.16, 0), (.26, .14), (.28, .3), (0, .3)], 8), (x, 1.04, -.72)), S('steel', base=.55, up=.2, jit=0), True)
        P.add(tube(spline([(x, 1.2, -.95), (x, 1.18, -1.25), (x, 1.1, -1.5), (x, 1.02, -1.7)], 6), [.07, .08, .1, .1, .1, .09, .06], 8, True, True) if False else tube(spline([(x, 1.2, -.95), (x, 1.18, -1.25), (x, 1.1, -1.5), (x, 1.02, -1.7)], 4), .085, 6, True, True), S('rubber', base=.3, up=.2, jit=0), True)
        for sx in (-.07, .07): P.add(tube(spline([(x + sx, 1.06, -.72), (x + sx * 1.6, .96, -.74), (x + sx * 1.3, .88, -.74)], 2), .03, 4, True, True), S('steel', base=.8, up=.2, jit=0), True)
        P.add(at(lathe([(.15, 0), (.15, .05), (.1, .1), (0, .1)], 10), (x, 2.12, -.95), (-70, 0, 0)), S('rubber', base=.25, up=.2, jit=0), True)
        P.gadd(at(box((.16, .06, .02), 0), (x + .35, 2.1, -.965), (20, 0, 0)), 'display')
        cup = lathe([(0, 0), (.13, 0), (.15, .05), (.2, .3), (.17, .3), (.12, .06), (0, .06)], 8)
        P.add(at(cup, (x, .58, -.74)), S('cream', base=.85, up=.2, jit=0), True)
        P.add(tube([V(x + .19 + math.sin(a) * .1, .73 + math.cos(a) * .09, -.74) for a in [k * math.pi / 3 for k in range(4)]], .025, 4, True, True), S('cream', base=.8, up=.2, jit=0), True)
    for sx in (-1, 1):                                                         # steam wands
        x = sx * 1.72
        P.add(tube(spline([(x, 1.75, -.85), (x + sx * .12, 1.6, -1.1), (x + sx * .16, 1.2, -1.2), (x + sx * .06, .85, -1.1)], 6), .045, 5, True, True), S('steel', base=.85, up=.2, jit=0), True)
        P.add(at(lathe([(.1, 0), (.14, .06), (.14, .14), (.06, .2), (0, .2)], 8), (x, 1.82, -.98), (-90, 0, 0)), S('rubber', base=.25, up=.2, jit=0), True)
    for k in range(9): B(P, (W - .5, .03, .04), (0, .5, -.92 + k * .05), 'rubber', 0, base=.2)          # drip grate
    P.add(at(lathe([(.34, 0), (.36, .04), (.3, .08), (0, .06)], 16), (0, 2.2, -.93), (-72, 0, 0)), S('cream', base=.8, up=.1, jit=0), True)   # gauge
    for k in range(6):                                                         # cups stacked on the warmer
        for j in range(1 + k % 2): P.add(at(lathe([(.14, 0), (.2, .26), (.17, .26), (.1, .05), (0, .05)], 7), (-1.4 + k * .55, 2.6 + j * .2, .1), (0, 0, 0)), S('cream', base=.8, up=.2, jit=0), True)
    return P


# ------------------------------------------------------------------ raised letters for the blank sign faces (origin = face centre)
def letters(name, text, W, H, depth=.1, col='cream', base=.8, glow=None, res=2, bev=.012):
    words = re.sub(' +', '   ', text)
    cu = bpy.data.curves.new('m', 'FONT'); _font(cu); cu.body, cu.size, cu.space_character = words, 1, 1.06
    ob = bpy.data.objects.new('m', cu); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.update()
    w = ob.dimensions.x; bpy.data.objects.remove(ob); bpy.data.curves.remove(cu)
    P = Prop(name)
    text3d(P, words, min(H * 1.05, W * .95 / w), depth, (0, 0, -depth / 2), col, base - .3, face=(col, base), glow=glow, res=res, bev=bev)
    return P


# ------------------------------------------------------------------ diner back bar with the espresso machine (replaces Backbar_s4)
class _Shift:
    """a Prop stand-in: builds into another prop, moved"""
    def __init__(self, P, loc): self.P, self.loc = P, loc
    def add(self, bm, sh, smooth=False): self.P.add(at(bm, self.loc), sh, smooth)
    def gadd(self, bm, key): self.P.gadd(at(bm, self.loc), key)


def backbar2(L=20.0):
    import ls_props2
    P = ls_props2.backbar(L, 4, urns=False); P.name = 'Backbar_b'
    espresso(_Shift(P, (-L / 2 + 2.5, 3.32, -1.15)))
    for k in range(9):                                                         # plates on the shelf, syrup bottles, tip jar
        P.add(at(lathe([(0, 0), (.16, .02), (.3, .07), (.29, .09), (.14, .04), (0, .04)], 8), (-L * .25 + .6 + (k // 5) * .75, 6.08 + (k % 5) * .06, -.45)), S('cream', base=.75, up=.2, jit=0), True)
    for k, c in enumerate(('red', 'yellow', 'laminate', 'teal')):
        P.add(at(lathe([(0, 0), (.17, 0), (.18, .5), (.08, .72), (.06, .9), (.1, .92), (.1, .98), (0, 1)], 8), (-L / 2 + 7.4 + k * .42, 3.32, -.7)), S(c, base=.5, up=.2, jit=0), True)
    P.add(at(lathe([(0, 0), (.3, 0), (.32, .55), (.26, .62), (.28, .68), (0, .7)], 10), (-L / 2 + 9.4, 3.32, -1.5)), S('glass', base=.55, up=.1, jit=0), True)
    return P
