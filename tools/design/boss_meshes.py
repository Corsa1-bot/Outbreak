# The bosses' blocks -> worked meshes, the zombies' way (user 2026-12-16: "same way we fixed our zombie limbs ... then add
# texture and depth"). Offline:  python tools/design/boss_meshes.py   (then zombie_glb.py glb / learn / kit with MESH=BossMesh)
#   in:  assets/design/BossMesh/source.txt + joints.txt (the kit models as baked, before this)
#   out: assets/design/BossMesh/out/geo.json + kit.json
# Every block keeps its place, size and colour. Its surface gets relief for what it is (cloth folds, muscle fibre, skin,
# stone, leather) and shading where pieces meet; upper arms end in a domed shoulder that sits in the chest, every other
# joint ends round in the limb's own shape (zombie_joints.close). No filler parts. Eyes, teeth, glow, held props stay parts.
import json, os, re, math
import numpy as np
import zombie_joints as zj
D = 'assets/design/BossMesh/'
CELL = 0.4
# studs the arms (hit boxes + shoulder joints too) sit closer, so the shoulder is in the body, not beside it
ARM_IN = dict(Boss=0.5, BossBoulder=0.4, BossBloat=0.35, BossAbom=0.5, OrderlyBoss=0.4, HeadDoctorBoss=0.28, PatientBoss=0.85, WardenBoss=0.4,
              NightGuardBoss=0.35, ContainmentChiefBoss=0.4, OvergrownBoss=0.55, DirectorBoss=0.3)  # Map 3 (2026-12-19): a model not listed here is skipped
SWELL = dict(PatientBoss=0.5)  # his shoulder was a ball joint: the arm itself thickens into it now
LIMBS = {a + b for a in ('Left', 'Right') for b in ('UpperArm', 'LowerArm', 'Hand', 'UpperLeg', 'LowerLeg', 'Foot')} | {'Head', 'UpperTorso', 'LowerTorso'}
KEEP = re.compile(r'Eye|Tooth|Teeth|Fang|Tusk|^Mouth|Pupil|^Core|^WeakSpot|Lens|Mirror|Dial|Gauge|Needle')
# Map 3 Lab bosses: parts their code finds by name stay parts (Presence / Boss/Chief: the air pack's valves + domes)
LAB = ('NightGuardBoss', 'ContainmentChiefBoss', 'OvergrownBoss', 'DirectorBoss')
LAB_CELL = dict(NightGuardBoss=1.1, ContainmentChiefBoss=1.2, OvergrownBoss=1.2, DirectorBoss=1.5)  # coarser grid: the 40k tri budget
LAB_KEEP = re.compile(r'TankValve|TankDome|^(Left|Right)Valve$')
# Lab kits are SmoothPlastic slots: the slot (source.txt field 12) says what a piece is made of
LAB_KIND = dict(cloth='HazYellow HazDark HazHood Tape LabCoat LabCoatDirty Suit Bandage Navy NavyDark Cloth Vest Hivis Rust Gown Smock Scrub',
                hard='Chrome Steel SteelDark Brass Rubber Polymer Glove Leather VestEdge Visor Torch Cable',
                fibre='Growth', bone='Bone Teeth')
LAB_KIND = {sl: k for k, v in LAB_KIND.items() for sl in v.split()}
JOINTBALL = re.compile(r'Elbow|Knee|Shoulder|Hock|Knuckle')
CLOTH = re.compile(r'Shirt|Coat|Sleeve|Trouser|Sweatpant|Pants|Cuff|Jacket|Gown|Rag|Apron|Collar|Lapel|Flap|Chest|Belly|Hump|Trap|Shoulder|Deltoid|Slab|Hem|Skirt|Bib|Pocket|Placket|Strip|Cap|Hunch|Elbow')
CLOTH_BOSS = {'OrderlyBoss': 'd', 'HeadDoctorBoss': 'd', 'PatientBoss': 'd', 'WardenBoss': 'd'}  # dressed ones: pale / coat coloured blocks are cloth

def cf(s):
    v = [float(x) for x in s.split(',')]; return np.array(v[3:]).reshape(3, 3), np.array(v[:3])
def h3(i, j, k, s=0):
    n = (i * 374761393 + j * 668265263 + k * 2147483647 + s * 1274126177) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffff) / 65535
def noise(p, f, s=0):  # value noise 0..1
    q = np.asarray(p) * f; i = np.floor(q).astype(int); t = q - i; t = t * t * (3 - 2 * t); r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                r += h3(int(i[0]) + a, int(i[1]) + b, int(i[2]) + c, s) * (t[0] if a else 1 - t[0]) * (t[1] if b else 1 - t[1]) * (t[2] if c else 1 - t[2])
    return r

def lum(c): return sum(int(c[i:i+2], 16) for i in (0, 2, 4)) / 765
def kind(model, q):
    n, m, c = q['name'], q['mat'], q['c']
    if model in LAB:
        if min(q['size']) < 0.1 and not re.search('Coat|Skirt|Rag|Gown|Apron|Tail|Flap|Tatter|Smock', n): return 'thin'
        if re.search('Boot|Shoe|Sole', n): return 'hard'
        return LAB_KIND.get(q['slot'], 'cloth' if m == 'Fabric' else 'hard' if m in ('Leather', 'Metal') else 'skin')
    if m == 'Slate': return 'rock'
    if m in ('Leather', 'Metal', 'DiamondPlate'): return 'hard'
    if m == 'Fabric': return 'cloth'
    if min(q['size']) < 0.1 and not re.search('Coat|Skirt|Rag|Gown|Apron|Tail|Flap', n): return 'thin'
    if q['limb'] == 'Head': return 'skin'
    if model == 'BossAbom': return 'bone' if lum(c) > 0.5 else 'fibre'
    if model == 'PatientBoss' and lum(c) < 0.62 and not CLOTH.search(n): return 'sinew'
    if model in ('OrderlyBoss', 'HeadDoctorBoss', 'PatientBoss', 'WardenBoss'):
        if 'Boot' in n or 'Shoe' in n or 'Sole' in n or 'Foot' in q['limb'] or 'Hand' in q['limb']: return 'hard'
        if model == 'WardenBoss': return 'cloth' if n.startswith('Coat') else 'fibre' if max(q['size']) > 0.8 else 'skin'
        if CLOTH.search(n): return 'cloth'
        return 'skin'
    if re.search('Sleeve|Trouser|Pants|Cuff|Rag|Coat', n): return 'cloth'
    if lum(c) > 0.68: return 'bone'
    if model == 'Boss' and max(q['size']) > 1.2 and 'Leg' not in q['limb']: return 'muscle'
    return 'skin'

def axis(h, b, cell):
    n = max(1, int(round((2 * h - 2 * b) / cell)))
    return [-h] + [(-1 + 2 * i / n) * (h - b) for i in range(n + 1)] + [h]

BEVEL = dict(BossBloat=0.34, Boss=0.2)  # big soft bodies: rounder edges
def block(q, K, others, warp, soft=0, cellk=1):  # rounded, subdivided box in limb space -> triangles (P, shade)
    h = np.array(q['size']) / 2; R, C = q['R'], q['C']; least = h.min(); thin = int(np.argmin(h))
    sheet = K == 'cloth' and least <= 0.09 and sorted(h)[1] > 0.2
    b = min(0.075 if K in ('cloth', 'skin', 'fibre', 'muscle', 'sinew') else 0.1 if K == 'rock' else 0.035, least * 0.55)
    if soft and K in ('skin', 'muscle') and least > 0.4: b = min(soft, least * 0.5)
    big = sorted(h)[1] > 0.22 and K in ('cloth', 'skin', 'fibre', 'muscle', 'sinew', 'rock')
    cell = (CELL * cellk * (0.8 if K in ('fibre', 'sinew') else 1.15 if K == 'rock' else 1)) if big else 99
    ax = [axis(h[a], b, cell if not (a == thin and sheet) else 99) for a in range(3)]
    if cellk != 1 and not big and sorted(h)[1] < 0.16: ax = [[-h[a], h[a]] for a in range(3)]  # Lab: a tiny piece (bolt, stitch, rim) is a plain box
    if K == 'fibre' or K == 'sinew': ax[1] = axis(h[1], b, 0.75) if big else ax[1]  # long strands: fine across, coarse along
    N = [len(a) - 1 for a in ax]; V = {}
    amp = {'cloth': 0.085, 'skin': 0.1, 'fibre': 0.075, 'muscle': 0.11, 'sinew': 0.06, 'rock': 0.13}.get(K, 0) * min(1, least / 0.45) if big else 0
    if sheet: amp = 0.05
    if soft > 0.3 and K == 'skin': amp *= 1.7
    hem = K == 'cloth' and re.search('Hem|Tail|Rag|Skirt|Flap|Tatter|Tuck|Stub', q['name']) and not re.search('SkirtSide|SkirtFront|SkirtBack', q['name']) and h[1] > 0.12
    limbish = q['limb'].endswith(('Arm', 'Leg')) and h[1] > 0.45 and not sheet and K != 'rock'
    def vert(i, j, k):
        if (i, j, k) in V: return V[i, j, k]
        p = np.array([ax[0][i], ax[1][j], ax[2][k]]); inn = np.clip(p, -(h - b), h - b); d = p - inn; l = np.linalg.norm(d); n = d / l
        if np.count_nonzero(np.abs(d) > 1e-6) > 1: p = inn + n * b
        w = R @ p + C; t = 1.0; e = 0
        if amp:
            if K == 'cloth':  # diagonal wrinkles that bunch up, deeper low down
                u = w[1] * 2.5 + (w[0] + w[2]) * 1.25 + noise(w, 0.9, 3) * 4.2
                e = abs(math.sin(u)) ** 0.8; e = (1 - e) * 0.8 + noise(w, 2.3, 5) * 0.35
            elif K == 'fibre' or K == 'sinew':  # strands along the limb
                a = math.atan2(p[2] / h[2], p[0] / h[0]) * (2 * (h[0] + h[2]) / math.pi) if q['limb'].endswith(('Arm', 'Leg')) else (p[0] + p[2])
                e = (1 - abs(math.sin(a * 4.2 + noise(w, 0.6, 7) * 2.2))) * 0.85 + noise(w, 1.7, 9) * 0.25
            elif K == 'muscle':  # broad heads of muscle with a groove between, and creased skin
                a = math.atan2(p[2] / h[2], p[0] / h[0]) * (2 * (h[0] + h[2]) / math.pi) if q['limb'].endswith('Arm') else (p[0] + p[2]) + w[1] * 0.55
                e = (1 - abs(math.sin(a * 2.1 + noise(w, 0.5, 7) * 2.6))) ** 1.6 * 0.95 + noise(w, 2.8, 9) * 0.28
            elif K == 'rock': e = h3(round(w[0] * 9), round(w[1] * 9), round(w[2] * 9), 1) * 0.9
            else:  # lumps, and creases between them
                c = 1 - abs(2 * noise(w, 1.15, 11) - 1); e = c ** 5 * 0.75 + noise(w, 2.6, 13) * 0.45
            e = min(e, 1); t -= e * (0.24 if K != 'rock' else 0.14)
            m = 1.0
            for o in others:  # something lies on it here: stay flush
                if o['vol'] < q['vol']:
                    z = np.abs(o['R'].T @ (w - o['C'])) - o['h']
                    if z.max() < 0.14: m = 0.15; break
            if sheet:
                dv = np.zeros(3); dv[thin] = (math.sin((w[2] if thin == 0 else w[0]) * 3.1 + w[1] * 0.7 + C[0]) + 0.5 * math.sin(w[1] * 2.3)) * amp * (0.25 + 0.75 * (0.5 - p[1] / h[1] / 2)); p = p + dv * m
            else: p = p - n * e * amp * m
        if limbish:  # a limb, not a beam: fuller in the middle
            s = 1 - 0.07 * (p[1] / h[1]) ** 2; p = np.array([p[0] * s, p[1], p[2] * s])
        if hem and p[1] < -h[1] + b + 0.01: p = p + np.array([0, h3(round(w[0] * 6), 3, round(w[2] * 6)) * min(0.22, h[1] * 0.5), 0]); t -= 0.12
        if K == 'hard' or K == 'bone': t = 0.97 - noise(w, 2.2, 15) * 0.1
        t -= noise(w, 0.8, 17) * 0.07
        w = R @ p + C; nw = R @ n
        # shade in the corners: how close the next piece is in front of this point
        occ = 0
        for dist, a in ((0.07, 0.16), (0.22, 0.1), (0.5, 0.07)):
            x = w + nw * dist
            for o in others:
                if (np.abs(o['R'].T @ (x - o['C'])) < o['h']).all(): occ += a; break
        hid = False
        for o in others:
            if o['h'].min() > 0.2 and (np.abs(o['R'].T @ (w - o['C'])) < o['h'] - 0.15).all() and o['vol'] > 0.2: hid = True; break
        V[i, j, k] = (warp(w), max(0.3, t - occ), hid); return V[i, j, k]
    out = []
    for a in range(3):
        u, v = (a + 1) % 3, (a + 2) % 3
        for s in (0, N[a]):
            for i in range(N[u]):
                for j in range(N[v]):
                    def g(x, y):
                        z = [0, 0, 0]; z[a] = s; z[u] = x; z[v] = y; return vert(*z)
                    c = [g(i, j), g(i + 1, j), g(i + 1, j + 1), g(i, j + 1)]
                    if all(x[2] for x in c): continue  # buried in the next piece
                    if s == 0: c.reverse()
                    f = 1 - (h3(round(c[0][0][0] * 50), round(c[0][0][1] * 50), round(c[0][0][2] * 50), a) * (0.14 if K == 'rock' else 0.05)) if big else 1
                    if (i + j) % 2: c = c[1:] + c[:1]  # alternate the fold lines
                    for x, y, z in ((0, 1, 2), (0, 2, 3)): out.append((np.array([c[x][0], c[y][0], c[z][0]]), np.array([c[x][1], c[y][1], c[z][1]]) * f))
    return out

def lathe(q, others, warp, lite=False):  # balls and cylinders that are not glow
    h = np.array(q['size']) / 2; out = []; n = 12
    r = max(sorted(h)[:2]) if q['sh'] == 'Cylinder' else h.max()
    if lite: n = 12 if r > 0.45 else 8 if r > 0.16 else 6  # Lab bosses (hundreds of bolts + cable links): fewer sides on small ones
    if q['sh'] == 'Cylinder': prof = [(-1, 0), (-1, 0.86), (-0.86, 1), (0.86, 1), (1, 0.86), (1, 0)] if not lite or r > 0.16 else [(-1, 0), (-1, 1), (1, 1), (1, 0)]
    else:
        rings = 7 if not lite or r > 0.3 else 4
        prof = [(math.cos(math.pi * k / rings) * -1, math.sin(math.pi * k / rings)) for k in range(rings + 1)]
    P = [[q['R'] @ (np.array([x, r * math.cos(2 * math.pi * k / n), r * math.sin(2 * math.pi * k / n)]) * h) + q['C'] for k in range(n)] for x, r in prof]
    for a in range(len(prof) - 1):
        for k in range(n):
            c = [P[a][k], P[a][(k + 1) % n], P[a + 1][(k + 1) % n], P[a + 1][k]]
            for t in ((c[0], c[1], c[2]), (c[0], c[2], c[3])):
                T = np.array([warp(v) for v in t])
                if np.linalg.norm(np.cross(T[1] - T[0], T[2] - T[0])) > 1e-7: out.append((T, np.full(3, 0.95 - 0.08 * noise(T[0], 2))))
    return out

def main():
    body, parts, piv = {}, {}, {}
    for l in open(D + 'source.txt'):
        f = l.rstrip('\n').split('|')
        if f[0] == 'B': body.setdefault(f[1], {})[f[2]] = (np.array([float(v) for v in f[3].split(',')]), *cf(f[4]))
        else:
            R, C = cf(f[7]); BR, BC = body[f[1]][f[2]][1:]
            s = np.array([float(v) for v in f[6].split(',')])
            parts.setdefault(f[1], []).append(dict(limb=f[2], name=f[3], sh=f[4], mesh=f[5] == '1', size=s, h=s / 2, vol=float(np.prod(s)), R=BR.T @ R, C=BR.T @ (C - BC), c=f[8], mat=f[9], tr=float(f[10]), slot=f[11] if len(f) > 11 else ''))
    for l in open(D + 'joints.txt'):
        m, j, p0, p1, c0, c1 = l.strip().split('|'); piv[m, j] = (cf(c0), cf(c1), p0)
    geo, kit, total = {}, {}, 0
    for name, ps in parts.items():
        if name not in ARM_IN: continue
        row = dict(armIn=ARM_IN[name], neck=None, meshes=[], keeps=[]); seen = {}; groups = {}
        for q in ps:
            k = (q['limb'], q['name']); seen[k] = seen.get(k, 0) + 1; q['n'] = seen[k]
            q['keep'] = q['limb'] not in LIMBS or q['mesh'] or q['tr'] > 0 or q['sh'] not in ('Block', 'Ball', 'Cylinder') or q['mat'] in ('Neon', 'Glass', 'ForceField') or bool(KEEP.search(q['name'])) or (name in LAB and bool(LAB_KEEP.search(q['name'])))
        def ankle(limb):  # the foot turns well in front of the shin: the shin leans to that point, so the two never part
            pv = piv[name, limb.replace('LowerLeg', 'Ankle')][0][1]; legs = [o for o in ps if o['limb'] == limb and not o['keep'] and o['sh'] == 'Block' and o['h'][1] > 0.4 and o['h'][0] > 0.2]
            low = min(legs, key=lambda o: o['C'][1] - o['h'][1]); hd = low['h'][2]; dz = pv[2] - low['C'][2]
            dz = math.copysign(max(0, abs(dz) - 0.3 * hd), dz); top = max(o['C'][1] for o in legs) + 0.35
            foot = body[name][limb.replace('LowerLeg', 'Foot')][0][1]; zj.ANKLES[name, limb[:-8]] = min(hd, foot * 0.72)
            def f(w):
                t = min(max((top - w[1]) / (top - pv[1]), 0), 1); return np.array([w[0], w[1], w[2] + dz * t * t * (3 - 2 * t)])
            return f
        for q in ps:
            if q['keep']:
                if q['limb'].endswith('LowerLeg'): q['C'] = ankle(q['limb'])(q['C'])
                row['keeps'].append(dict(limb=q['limb'], name=q['name'], n=q['n'], size=[round(float(v), 4) for v in q['size']], color=q['c'], cf=[round(float(v), 4) for v in (*q['C'], *q['R'].reshape(-1))])); continue
            others = [o for o in ps if o is not q and o['limb'] == q['limb'] and o['sh'] == 'Block']
            warp = lambda w: w
            if q['limb'].endswith('UpperArm'):  # the shoulder: a dome round the joint's own pivot
                yp = piv[name, q['limb'].replace('UpperArm', 'Shoulder')][1][1][1]; r = float(max(o['size'][0] for o in ps if o['limb'] == q['limb'] and o['h'][1] > 0.3)) / 2
                y0 = yp - r * 0.75
                sw = SWELL.get(name, 0)
                def warp(w, y0=y0, r=r, yp=yp, sw=sw):
                    if sw and w[1] > yp - 1.3: k = 1 + sw * math.sin(min((w[1] - yp + 1.3) / 1.3, 1) * math.pi / 2) ** 2; w = np.array([w[0] * k, w[1], w[2] * k])
                    if w[1] <= y0: return w
                    t = min((w[1] - y0) / (r * 0.75 + 0.12), 1); a = t * math.radians(68)
                    return np.array([w[0] * math.cos(a) ** 0.75, y0 + math.sin(a) / math.sin(math.radians(68)) * r * 1.12, w[2] * math.cos(a) ** 0.75])
            if q['limb'].endswith('LowerLeg'): warp = ankle(q['limb'])
            if q['sh'] == 'Ball' and JOINTBALL.search(q['name']) and 'Boil' not in q['name']:  # no ball joints
                if 'Shoulder' in q['name']: continue
                q = dict(q, size=q['size'] * [0.92, 0.84, 0.88], h=q['h'] * [0.92, 0.84, 0.88]); t = block(q, 'bone' if lum(q['c']) > .5 else 'skin', others, warp)
            elif q['sh'] != 'Block': t = lathe(q, others, warp, name in LAB)
            else: t = block(q, kind(name, q), others, warp, BEVEL.get(name, 0) if 'Torso' in q['limb'] else 0, LAB_CELL.get(name, 1))
            coat = name in ('WardenBoss', 'HeadDoctorBoss', 'DirectorBoss') and q['name'].startswith('Coat') and (name != 'HeadDoctorBoss' or q['limb'].endswith('Leg')) and 'Button' not in q['name'] and 'Grime' not in q['name']
            free = 'Scythe' in q['name']  # a blade runs past the wrist on purpose
            if t: groups.setdefault((q['limb'], ('Coat' if coat else 'Blade' if free else '') + q['c'] + q['mat'], q['c'], q['mat']), []).extend(t)
        tris = 0
        for i, (k, t) in enumerate(sorted(groups.items())):
            T, S = [], []
            for P, s in t:
                n = np.cross(P[1] - P[0], P[2] - P[0]); l = np.linalg.norm(n)
                if l > 1e-7: T.append((P, n / l, s))
            P = np.array([x[0] for x in T]); lo, hi = P.reshape(-1, 3).min(0), P.reshape(-1, 3).max(0); c = (lo + hi) / 2; id = '%s_%02d' % (name, i + 1)
            vol = abs(sum(np.dot(a, np.cross(b, d)) for a, b, d in P - c)) / 6
            geo[id] = dict(pos=(P - c).reshape(-1, 3).round(4).tolist(), nor=[x[1].round(4).tolist() for x in T], col=[int(round(min(1, v) * 255)) for x in T for v in x[2]])
            row['meshes'].append(dict(id=id, limb=k[0], name=k[1], size=(hi - lo).round(4).tolist(), at=c.round(4).tolist(), color=k[2], mat=k[3], fill=round(min(1.0, float(vol / np.prod(hi - lo))), 2))); tris += len(T)
        for m in row['meshes']:
            if m['name'].startswith('Coat') and m['limb'].endswith('Leg'):
                f = [q for q in ps if q['limb'] == m['limb'] and re.match('Coat(Front|SkirtFront|TailFront)', q['name'])]
                if f: m['xr'] = [float(f[0]['C'][0] - f[0]['h'][0] + 0.07), float(f[0]['C'][0] + f[0]['h'][0] - 0.07)]
        kit[name] = row; total += tris
        print(name, len(ps), 'parts ->', len(row['meshes']), 'meshes +', len(row['keeps']), 'kept,', tris, 'tris')
    os.makedirs(D + 'out', exist_ok=True)
    json.dump(geo, open(D + 'out/geo.json', 'w')); json.dump(kit, open(D + 'out/kit.json', 'w'))
    zj.D, zj.WRIST = D, 0.42; zj.main()
if __name__ == '__main__': main()
