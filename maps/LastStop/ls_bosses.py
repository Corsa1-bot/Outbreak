# Outbreak bosses 2-4 (user 2026-11-26): modelled on the Behemoth's R15 rig so they share its joints and its animation set
# (Modules/BossPose). Every piece is built in ROOT space (HumanoidRootPart at the origin, Roblox axes: y up, front -z,
# floor at y = -5.25) and named Boss<Kind>_<BodyPart>; Build/Remodel welds each to that body part in the rest pose.
# Style = the Behemoth's: chunky flat-shaded blocks, a few big shapes first (silhouette), detail on top, one glowing focal
# point (the core). Kinds: Boulder (round 10), Bloat (round 15), Abom (round 20, original design).
from ls_props12 import *
from ls_props12 import _facing, _outward

FLOOR = -5.25
BODY = {  # centre (root space) and size of the rig's body parts
    'LowerTorso': ((0, 0, 0), (2.95, .9, 2.29)), 'UpperTorso': ((0, 2.351, -.037), (5.3, 3.792, 3.817)),
    'Head': ((0, 4.938, -.981), (2.86, 3.276, 3.412)),
    'UpperArm': ((3.765, 1.991, -.099), (1.98, 3.27, 1.81)), 'LowerArm': ((4.05, -1.21, 0), (1.6, 3.3, 1.84)),
    'Hand': ((4.3, -3.59, -.256), (2.1, 1.43, 1.74)),
    'UpperLeg': ((1.01, -1.505, -.134), (1.14, 2.11, 1.12)), 'LowerLeg': ((1.0, -3.665, -.224), (.9, 2.231, 1.08)),
    'Foot': ((1.0, -5.03, -.694), (1.238, .44, 1.97)),
}
LIMBS = ('UpperArm', 'LowerArm', 'Hand', 'UpperLeg', 'LowerLeg', 'Foot')


def side(name, sx): return ('Right' if sx > 0 else 'Left') + name


def c(part, sx=1, dx=0, dy=0, dz=0):
    """a point relative to a body part's centre (x mirrored for the left side)"""
    (x, y, z), _ = BODY[part]
    return (sx * (x + dx), y + dy, z + dz)


def rock(s, size, loc, rot, sh, seed, j=.16, bev=.1):
    """a chunky stone: bevelled box, corners pushed about (same push for verts that share a spot)"""
    bm = box(size, bev); rng = random.Random(seed); cache = {}
    for v in bm.verts:
        key = (round(v.co.x / size[0] * 2), round(v.co.y / size[1] * 2), round(v.co.z / size[2] * 2))
        if key not in cache: cache[key] = V(rng.uniform(-j, j) * size[0], rng.uniform(-j, j) * size[1], rng.uniform(-j, j) * size[2])
        v.co += cache[key]
    s.add(at(bm, loc, rot), sh)


def ball(s, r, loc, sh, n=8, rings=5, sq=(1, 1, 1), glow=None):
    bm = sphere(r, n, rings)
    for v in bm.verts: v.co = V(v.co.x * sq[0], v.co.y * sq[1], v.co.z * sq[2])
    at(bm, loc)
    if glow: s.gadd(bm, glow)
    else: s.add(bm, sh)


def teeth(s, n, x0, x1, y, z, h, sh, down=True, seed=1, w=.12):
    rng = random.Random(seed)
    for k in range(n):
        x = x0 + (x1 - x0) * (k + .5) / n; hh = h * rng.uniform(.6, 1.1)
        pts = [(-w / 2, 0), (w / 2, 0), (0, -hh if down else hh)]
        s.add(at(prism_z(pts, -.05, .05), (x, y, z), (0, 0, rng.uniform(-8, 8))), sh)


class Kit:
    """one boss = a Prop per body part (+ a preview that holds them all)"""
    def __init__(self, kind):
        self.kind, self.subs = kind, {}

    def s(self, part):
        return self.subs.setdefault(part, Sub())

    def props(self):
        out = []
        for part, sub in self.subs.items():
            P = Prop('Boss%s_%s' % (self.kind, part)); sub.emit(P); out.append(P)
        return out

    def preview(self):
        P = Prop('Boss%sPreview' % self.kind)
        for sub in self.subs.values(): sub.emit(P)
        return P


# =========================================================================== BOULDER: a brute grown into a rock crust
def boulder():
    K = Kit('Boulder')
    ST, ST_D, ST_L = S('concrete', base=.42, up=.12, jit=.05), S('concrete', base=.26, up=.08, jit=.04), S('concrete', base=.58, up=.1, jit=.04)
    FL, FL_D = S('red', base=.2, up=.08, jit=.03), S('red', base=.12, up=.05, jit=.02)   # dark meat between the stones
    BONE, MAW = S('cream', base=.7, up=.1, jit=.02), S('red', base=.12, up=0, jit=0)
    # ---- torso: flesh core, a stone breastplate split down the middle (the core glows in the gap), a boulder hump on the back
    t = K.s('UpperTorso')
    t.add(at(box((4.4, 3.3, 3.2), .15), c('UpperTorso')), FL)
    for sx in (-1, 1):
        rock(t, (2.4, 2.9, .9), c('UpperTorso', sx, 1.25, .1, -1.55), (4, sx * -14, sx * 4), ST, 10 + sx)
        rock(t, (1.7, 1.3, .8), c('UpperTorso', sx, 1.55, 1.55, -1.25), (-12, sx * -10, sx * 12), ST_L, 12 + sx)
        rock(t, (1.9, 1.1, .7), c('UpperTorso', sx, 1.2, -1.15, -1.5), (10, sx * -8, 0), ST_D, 14 + sx)
    t.add(at(box((1.1, 2.8, .4), 0), c('UpperTorso', 1, 0, .1, -1.72)), MAW)                               # the split
    ball(t, .8, c('UpperTorso', 1, 0, .25, -1.7), None, 8, 5, (1, 1.3, .6), glow='core')                 # -> Core
    for k, (dx, dy, rz) in enumerate(((-.6, 1.3, 35), (.6, 1.2, -30), (-.65, -.8, -40), (.6, -1.0, 30), (0, 1.55, 0))):
        t.gadd(at(box((.1, .9, .06), 0), c('UpperTorso', 1, dx, dy, -2.02 - abs(dx) * .1), (0, 0, rz)), 'core')     # the glow cracking out
    for dy, w in ((1.2, .9), (-.9, .7)): t.gadd(at(box((.12, w, .06), 0), c('UpperTorso', 1, .08, dy, -1.98), (0, 0, 8)), 'core')
    for k, (dx, dy, dz, sz, rx) in enumerate(((0, 1.9, 1.9, (5.4, 2.2, 3.0), -24), (-1.7, 1.0, 2.2, (2.6, 2.6, 2.2), 10), (1.8, .9, 2.2, (2.4, 2.4, 2.0), 6),
                                               (.2, .1, 2.3, (3.0, 1.8, 1.8), 20), (0, 2.75, 1.2, (3.4, 1.1, 2.0), -30))):
        rock(t, sz, c('UpperTorso', 1, dx, dy, dz), (rx, k * 23 - 40, k * 7 - 14), ST if k % 2 else ST_D, 20 + k, .2, .14)     # the hump
    for k in range(5): t.gadd(at(box((.1, .7, .08), 0), c('UpperTorso', 1, -1.6 + k * .8, 1.9 + (k % 2) * .5, 2.75 - abs(k - 2) * .25), (20, 0, 30 - k * 15)), 'core')   # cracks
    lt = K.s('LowerTorso')
    lt.add(at(box((3.1, 1.2, 2.5), .1), c('LowerTorso', 1, 0, -.1, 0)), FL_D)
    rock(lt, (3.4, .9, 1.0), c('LowerTorso', 1, 0, -.2, -1.1), (6, 0, 2), ST_D, 30)
    for sx in (-1, 1): rock(lt, (1.4, 1.1, 2.4), c('LowerTorso', sx, 1.2, -.3, .2), (0, 0, sx * 10), ST, 31 + sx)
    # ---- head: low and small, a brow of stone, ember eyes, an underbite of broken teeth
    h = K.s('Head')
    h.add(at(box((2.0, 1.6, 2.0), .12), c('Head', 1, 0, -.55, .25)), FL)
    rock(h, (2.6, .9, 1.5), c('Head', 1, 0, .2, -.15), (8, 0, 0), ST_D, 40, .12)
    rock(h, (1.6, .7, 1.3), c('Head', 1, -.6, .6, .4), (0, 20, 14), ST, 41)
    h.add(at(box((1.9, .55, 1.3), .08), c('Head', 1, 0, -1.25, -.45)), FL_D)                              # jaw
    h.add(at(box((1.6, .25, .2), 0), c('Head', 1, 0, -1.0, -1.05)), MAW)
    teeth(h, 6, c('Head', 1, -.7)[0], c('Head', 1, .7)[0], c('Head')[1] - 1.0, c('Head')[2] - 1.1, .3, BONE, False, 3)
    for sx in (-1, 1): ball(h, .16, c('Head', sx, .45, -.2, -.82), None, 6, 4, glow='core')
    # ---- arms: stone pauldrons, forearms swallowed by rock, boulder fists
    for sx in (-1, 1):
        u = K.s(side('UpperArm', sx))
        u.add(at(box((1.7, 3.0, 1.6), .12), c('UpperArm', sx, 0, -.2)), FL)
        rock(u, (2.6, 1.9, 2.4), c('UpperArm', sx, .25, 1.35, 0), (0, sx * 10, sx * -18), ST, 50 + sx, .18)
        rock(u, (1.6, 1.0, 1.8), c('UpperArm', sx, .4, .2, 0), (0, 0, sx * -8), ST_D, 52 + sx)
        u.gadd(at(box((.08, .8, .06), 0), c('UpperArm', sx, .55, 1.3, -1.2), (0, 0, sx * 25)), 'core')
        l = K.s(side('LowerArm', sx))
        rock(l, (2.0, 3.3, 2.1), c('LowerArm', sx, .1, -.1, 0), (0, sx * 8, 0), ST, 60 + sx, .12)
        rock(l, (1.3, 1.4, 1.4), c('LowerArm', sx, .6, .6, -.6), (14, 0, sx * -12), ST_L, 62 + sx)
        l.gadd(at(box((.08, 1.2, .06), 0), c('LowerArm', sx, -.2, -.3, -1.08), (0, 0, sx * -10)), 'core')
        f = K.s(side('Hand', sx))
        rock(f, (2.7, 2.1, 2.5), c('Hand', sx, .1, -.35, 0), (6, sx * 12, sx * 6), ST_D, 70 + sx, .2, .16)
        for k in range(4): rock(f, (.5, .6, .55), c('Hand', sx, -.75 + k * .5, -.95, -1.15), (0, 0, 0), ST, 72 + k)        # knuckles
    # ---- legs: short, thick, rock kneecaps and stone feet
    for sx in (-1, 1):
        u = K.s(side('UpperLeg', sx))
        u.add(at(box((1.5, 2.1, 1.5), .1), c('UpperLeg', sx)), FL_D)
        rock(u, (1.7, 1.2, 1.6), c('UpperLeg', sx, .1, .4, -.2), (0, 0, sx * -6), ST, 80 + sx)
        l = K.s(side('LowerLeg', sx))
        l.add(at(box((1.3, 2.2, 1.3), .1), c('LowerLeg', sx)), FL)
        rock(l, (1.3, .9, .9), c('LowerLeg', sx, 0, .85, -.55), (10, 0, 0), ST_L, 82 + sx)
        rock(l, (1.5, 1.3, 1.5), c('LowerLeg', sx, 0, -.6, 0), (0, 0, 0), ST_D, 84 + sx)
        ft = K.s(side('Foot', sx))
        rock(ft, (1.7, .7, 2.5), c('Foot', sx, 0, .1, -.2), (0, 0, 0), ST, 86 + sx, .1)
    return K


# =========================================================================== BLOAT: a gut too big for the body it hangs on
def bloat():
    K = Kit('Bloat')
    SK, SK_D, SK_L = S('dirt', base=.78, up=.1, jit=.03), S('dirt', base=.6, up=.06, jit=.03), S('dirt', base=.9, up=.08, jit=.02)   # sallow, stretched
    VEIN, MAW, BONE = S('red', base=.28, up=0, jit=0), S('red', base=.1, up=0, jit=0), S('cream', base=.72, up=.1, jit=0)
    # ---- the gut: a huge sagging sac hung off the chest, folds, stretch scars, bile boils, an oozing split
    t = K.s('UpperTorso')
    t.add(at(box((4.6, 3.2, 3.6), .2), c('UpperTorso', 1, 0, .4, .2)), SK_D)                         # ribcage under it
    ball(t, 2.9, c('UpperTorso', 1, 0, -1.2, -1.0), SK, 12, 8, (1.12, .95, 1.0))                    # the belly
    ball(t, 2.0, c('UpperTorso', 1, 0, -2.75, -1.55), SK, 10, 6, (1.15, .6, .95))                  # the sag at the bottom
    ball(t, 2.2, c('UpperTorso', 1, 0, 1.1, 1.4), SK_D, 10, 6, (1.15, .9, .8))                      # the hump behind
    for k, (dx, dy, dz, r) in enumerate(((-1.6, -.4, -3.25, .38), (1.3, -1.6, -3.4, .3), (.3, .7, -3.3, .26), (-1.1, -2.3, -3.0, .34), (2.4, -.2, -2.4, .3),
                                          (-2.5, -1.2, -2.2, .28), (.8, 2.0, 2.5, .36), (-.9, 1.6, 2.6, .3), (1.9, 1.0, 2.1, .25))):
        ball(t, r * 1.25, c('UpperTorso', 1, dx, dy, dz), SK_L, 7, 4)                                 # the skin domed round each boil
        ball(t, r, c('UpperTorso', 1, dx, dy, dz - (.18 if dz < 0 else -.18)), None, 7, 4, glow='bile')
    for k in range(5):                                                                              # stretch scars round the gut
        a = math.radians(-60 + k * 30); x, z = math.sin(a) * 3.15, -1.0 - math.cos(a) * 2.85
        t.add(at(box((.12, 1.6, .1), 0), c('UpperTorso', 1, x, -1.0 + (k % 2) * .4, z), (0, -math.degrees(a), 6 - k * 3)), VEIN)
    t.gadd(at(box((.3, 1.3, .1), 0), c('UpperTorso', 1, .1, -1.9, -3.9), (0, 0, 4)), 'bile')            # the navel split, oozing
    t.gadd(at(box((.16, .9, .08), 0), c('UpperTorso', 1, .2, -2.9, -3.85), (0, 0, -6)), 'bile')
    lt = K.s('LowerTorso')
    lt.add(at(box((3.2, 1.3, 2.6), .12), c('LowerTorso', 1, 0, -.2, .1)), SK_D)
    # ---- head: small for the body, sunk on a swollen throat sac (the spit organ), jaw hanging open, bile spilling out
    h = K.s('Head')
    ball(h, 1.5, c('Head', 1, 0, -1.05, -.35), SK_L, 10, 6, (1.15, .8, 1.0))                        # throat sac
    ball(h, .95, c('Head', 1, 0, -1.15, -1.25), None, 8, 5, (1.1, .75, .55), glow='bile')            # its glow through the skin
    h.add(at(box((1.7, 1.4, 1.7), .14), c('Head', 1, 0, .2, -.35)), SK)
    h.add(at(box((1.85, .35, .9), .06), c('Head', 1, 0, .7, -.85), (-12, 0, 0)), SK_D)                # heavy brow
    for sx in (-1, 1): ball(h, .45, c('Head', sx, .7, .1, -.2), SK_D, 6, 4)                              # swollen cheeks
    h.add(at(box((1.5, .4, .3), 0), c('Head', 1, 0, -.45, -1.2)), MAW)
    h.add(at(box((1.5, .35, 1.3), .06), c('Head', 1, 0, -.85, -.85), (22, 0, 0)), SK_D)          # the hanging jaw
    teeth(h, 5, c('Head', 1, -.6)[0], c('Head', 1, .6)[0], c('Head')[1] - .28, c('Head')[2] - 1.28, .22, BONE, True, 5)
    for k, x in enumerate((-.35, .15, .45)): h.gadd(at(box((.12, .7 + k * .2, .08), 0), c('Head', 1, x, -1.0 - k * .1, -1.42)), 'bile')   # drool
    for sx in (-1, 1): ball(h, .14, c('Head', sx, .42, .35, -1.2), None, 6, 4, glow='bile')
    # ---- arms: thin for the bulk, hanging, swollen elbows, hooked fingers
    for sx in (-1, 1):
        u = K.s(side('UpperArm', sx))
        u.add(at(box((1.2, 2.9, 1.2), .1), c('UpperArm', sx, -.2, -.1)), SK_D)
        ball(u, .9, c('UpperArm', sx, -.1, 1.2, 0), SK, 8, 5)
        ball(u, .3, c('UpperArm', sx, .3, .3, -.5), None, 6, 4, glow='bile')
        l = K.s(side('LowerArm', sx))
        l.add(at(box((1.0, 3.2, 1.0), .1), c('LowerArm', sx, -.1, 0)), SK)
        ball(l, .65, c('LowerArm', sx, -.1, 1.3, 0), SK_D, 7, 4)
        f = K.s(side('Hand', sx))
        f.add(at(box((1.2, .9, 1.1), .1), c('Hand', sx, -.1, .2, 0)), SK_D)
        for k in range(3): f.add(tube([V(*c('Hand', sx, -.45 + k * .4, -.2, -.3)), V(*c('Hand', sx, -.45 + k * .42, -.85, -.55)), V(*c('Hand', sx, -.45 + k * .44, -1.05, -.2))], .1, 4, False, True), BONE)
    # ---- legs: short, fat, splayed, flat feet
    for sx in (-1, 1):
        u = K.s(side('UpperLeg', sx))
        ball(u, 1.05, c('UpperLeg', sx, .1, .1, 0), SK_D, 9, 5, (1, 1.15, 1))
        l = K.s(side('LowerLeg', sx))
        l.add(at(box((1.3, 2.2, 1.3), .14), c('LowerLeg', sx)), SK)
        ball(l, .75, c('LowerLeg', sx, 0, -.9, 0), SK_D, 8, 4, (1.1, .7, 1.1))
        ft = K.s(side('Foot', sx))
        ft.add(at(box((1.6, .5, 2.4), .1), c('Foot', sx, 0, .05, -.2)), SK_D)
        for k in range(3): ft.add(at(box((.35, .3, .4), .05), c('Foot', sx, -.5 + k * .5, 0, -1.45)), BONE)
    return K


# =========================================================================== ABOM: original design (round 20, after the Behemoth falls)
# raw flesh with bone breaking through; the ribcage opens like a vertical jaw round a purple core; forearms end in bone
# scythes, heavy with muscle (bone alone reads weak); a ridge of spine spikes; an eyeless head that splits to the throat.
def abom():
    K = Kit('Abom')
    FL, FL_D, FL_L = S('red', base=.26, up=.1, jit=.03), S('red', base=.15, up=.06, jit=.03), S('laminate', base=.42, up=.1, jit=.03)
    BONE, BONE_D, MAW = S('cream', base=.74, up=.1, jit=.02), S('cream', base=.48, up=.08, jit=.02), S('red', base=.08, up=0, jit=0)
    # ---- torso: muscle mass, the rib-jaw open round the core, spine spikes, purple veins
    t = K.s('UpperTorso')
    t.add(at(box((4.8, 3.4, 3.4), .18), c('UpperTorso', 1, 0, .2, .2)), FL_D)
    for sx in (-1, 1):
        t.add(at(box((2.0, 2.6, 1.6), .14), c('UpperTorso', sx, 1.5, .5, -.9), (0, sx * -12, sx * 6)), FL)          # pectoral slabs
        for k in range(5):                                                                                       # ribs prised open, curling forward like teeth
            y = 1.7 - k * .65
            t.add(tube([V(*c('UpperTorso', sx, .9, y, -1.7)), V(*c('UpperTorso', sx, 1.7 - k * .08, y - .1, -2.5)), V(*c('UpperTorso', sx, 1.0, y - .3, -3.05))], .16, 4, False, True), BONE)
    t.add(at(box((2.1, 3.3, .6), .05), c('UpperTorso', 1, 0, .1, -1.55)), MAW)                                   # the open chest
    ball(t, .9, c('UpperTorso', 1, 0, .2, -1.85), None, 8, 5, (1, 1.15, .8), glow='void')                      # -> Core
    for k in range(6): t.add(at(prism_x([(0, 0), (1.1 + (k % 2) * .4, .2), (0, .45)], -.13, .13), c('UpperTorso', 1, 0, 2.1 - k * .35, 1.3 + k * .2), (-40 - k * 6, 0, 0)), BONE)   # spine spikes
    for k, (x, y, z, rz) in enumerate(((-1.6, 1.2, -1.75, 30), (1.7, .6, -1.7, -40), (-1.2, -.6, -1.7, -20), (2.1, 1.6, -1.2, 60))):
        t.gadd(at(box((.08, 1.1, .06), 0), c('UpperTorso', 1, x, y, z), (0, 0, rz)), 'void')                   # veins
    t.add(at(box((4.2, 1.6, 2.6), .2), c('UpperTorso', 1, 0, 1.9, .9), (-25, 0, 0)), FL)                           # trapezius hump behind the head
    for sx in (-1, 1): t.add(at(box((1.2, 2.4, .5), .08), c('UpperTorso', sx, 1.6, .1, 1.9), (0, sx * 20, 0)), BONE_D)   # shoulder-blade plates
    lt = K.s('LowerTorso')
    lt.add(at(box((3.0, 1.3, 2.5), .12), c('LowerTorso', 1, 0, -.1, .1)), FL)
    for sx in (-1, 1): lt.add(at(box((.9, .5, 1.8), .05), c('LowerTorso', sx, 1.0, -.2, 0), (0, 0, sx * 14)), BONE_D)
    # ---- head: long eyeless skull, bone crest, jaw split down the middle into two hanging halves
    h = K.s('Head')
    h.add(at(box((1.6, 1.4, 3.0), .14), c('Head', 1, 0, .25, -.55)), FL_L)                                         # long, eyeless
    h.add(at(box((1.5, .5, 2.4), .08), c('Head', 1, 0, 1.05, .1), (-8, 0, 0)), BONE)                              # crest
    for k in range(3): h.add(at(prism_x([(0, 0), (.55, .2), (0, .35)], -.08, .08), c('Head', 1, 0, 1.2, .7 + k * .45), (-30, 0, 0)), BONE)
    for sx in (-1, 1):
        g = Sub()                                                                                            # half jaw, swung out
        g.add(at(box((.7, .4, 1.9), .06), (0, 0, -.9)), FL)
        teeth(g, 5, -.25, .25, .2, -.2, .3, BONE, False, 7 + sx)
        for k in range(5): g.add(at(prism_z([(-.06, 0), (.06, 0), (0, .28)], -.05, .05), (sx * -.3, .2, -.3 - k * .35), (0, 90, 0)), BONE)
        g.emit(h, c('Head', 1, sx * .45, -.45, -.5), [(-38, 0, 0), (0, sx * -16, sx * 12)])   # hanging open
    h.add(at(box((.9, .6, 1.2), 0), c('Head', 1, 0, -.35, -.9)), MAW)
    for k in range(3): h.gadd(at(box((.1, .5, .06), 0), c('Head', 1, -.3 + k * .3, .3 + (k % 2) * .2, -1.52), (0, 0, 20 - k * 20)), 'void')
    # ---- arms: big shoulders, forearms thick with muscle, a bone scythe from each wrist (the slash)
    for sx in (-1, 1):
        u = K.s(side('UpperArm', sx))
        u.add(at(box((1.9, 3.1, 1.8), .14), c('UpperArm', sx, 0, -.1)), FL)
        u.add(at(box((2.3, 1.4, 2.0), .14), c('UpperArm', sx, .2, 1.3, 0), (0, 0, sx * -10)), FL_D)
        for k in range(3): u.add(at(prism_x([(0, 0), (.9, .2), (0, .42)], -.12, .12), c('UpperArm', sx, .7, 2.0 - k * .45, .5), (-50, sx * 35, sx * -20)), BONE)   # shoulder spikes
        l = K.s(side('LowerArm', sx))
        l.add(at(box((1.9, 3.3, 1.9), .14), c('LowerArm', sx, 0, .1)), FL)
        l.add(at(box((2.3, 1.6, 2.2), .16), c('LowerArm', sx, 0, -.9)), FL_D)                                   # heavy forearm
        l.add(at(box((1.2, 2.0, 1.0), .1), c('LowerArm', sx, .3, .6, -.7)), FL_L)
        l.gadd(at(box((.08, 1.4, .06), 0), c('LowerArm', sx, -.5, 0, -.97), (0, 0, 15)), 'void')
        # the scythe: a long curved bone blade growing out of the forearm, past the hand and hooking forward (the slash)
        prof = [(0, 0), (.45, -.8), (.6, -2.2), (.4, -3.8), (-.2, -5.0), (-.85, -5.5), (-.4, -4.4), (-.2, -2.8), (-.4, -1.2), (-.35, 0)]
        l.add(at(prism_x([(z, y) for z, y in prof], -.15, .15), c('LowerArm', sx, .95, 1.0, .1), (-28, 0, sx * 4)), BONE)
        l.add(at(box((.7, 1.6, .9), .08), c('LowerArm', sx, .95, .8, .1)), BONE_D)                          # where it breaks out
        f = K.s(side('Hand', sx))
        f.add(at(box((1.6, 1.1, 1.5), .1), c('Hand', sx, 0, .3, 0)), FL_D)
        # the scythe: a curved bone blade out of the wrist, forward and down past the knuckles
        f.add(at(box((.6, .6, .7), .06), c('Hand', sx, .5, .55, -.2)), BONE_D)
        for k in range(3): f.add(tube([V(*c('Hand', sx, -.5 + k * .4, -.2, -.6)), V(*c('Hand', sx, -.5 + k * .4, -.75, -.85))], .09, 4, False, True), BONE)
    # ---- legs: digitigrade look (heel high, long toes with claws)
    for sx in (-1, 1):
        u = K.s(side('UpperLeg', sx))
        u.add(at(box((1.5, 2.2, 1.6), .12), c('UpperLeg', sx, 0, 0, .1)), FL)
        l = K.s(side('LowerLeg', sx))
        l.add(at(box((1.1, 2.3, 1.2), .1), c('LowerLeg', sx)), FL_D)
        l.add(at(box((.6, .6, .5), .06), c('LowerLeg', sx, 0, .9, -.55)), BONE_D)                              # knee spur
        ft = K.s(side('Foot', sx))
        ft.add(at(box((1.3, .6, 1.6), .08), c('Foot', sx, 0, .15, .1)), FL)
        for k in range(3): ft.add(tube([V(*c('Foot', sx, -.4 + k * .4, 0, -.6)), V(*c('Foot', sx, -.4 + k * .45, -.05, -1.5)), V(*c('Foot', sx, -.4 + k * .48, -.2, -1.8))], .1, 4, False, True), BONE)
    return K


KITS = [boulder, bloat, abom]
BOSS_PARTS = [(lambda P=P: P, 9) for K in () for P in ()]  # filled by remodel_export (props() per kit)
