# Joints without fillers (user 2026-12-15: the parts stuffed in the gaps were "horrible ... too big ... don't match").
# Each limb is cut at the joint's own pivot and closed with a round end of exactly its own cross-section, in its own mesh
# (same cloth, colour, shading). Both halves turn round the same axis, so any bend stays closed and nothing sticks out.
#   python tools/design/zombie_joints.py    after zombie_meshes.luau, before zombie_glb.py: rewrites out/geo.json + kit.json
# joints.txt: the rigs' Motor6Ds as baked (model|joint|part0|part1|C0|C1).
import json
import numpy as np
D = 'assets/design/ZombieMesh/'
HINGES = ('Elbow', 'Knee', 'Hip', 'Waist', 'Wrist')
STEPS = 6
WRIST = 0.16
ANKLES = {}  # boss_meshes.py: (model, side) -> how deep the leg's round end sits in the foot

def hull(p):
    p = sorted(set(map(tuple, np.round(p, 4))))
    def half(q):
        h = []
        for a in q:
            while len(h) > 1 and (h[-1][0]-h[-2][0])*(a[1]-h[-2][1]) - (h[-1][1]-h[-2][1])*(a[0]-h[-2][0]) <= 0: h.pop()
            h.append(a)
        return h
    a, b = half(p), half(p[::-1])
    return np.array(a[:-1] + b[:-1])

def span(h, x):  # z range of the convex outline at x
    z = []
    for i in range(len(h)):
        a, b = h[i], h[(i + 1) % len(h)]
        lo, hi = min(a[0], b[0]), max(a[0], b[0])
        if lo - 1e-6 <= x <= hi + 1e-6:
            if hi - lo < 1e-6: z += [a[1], b[1]]
            else: z.append(a[1] + (b[1]-a[1]) * (x-a[0]) / (b[0]-a[0]))
    return min(z), max(z)

def clip(tris, y, s):  # keep s*(Y - y) <= 0 ; tris: list of (3x3 pos, normal, 3 col)
    out, ring, rc = [], [], []
    for P, n, c in tris:
        d = s * (P[:, 1] - y)
        if (d <= 1e-6).all(): out.append((P, n, c)); continue
        if (d > 0).all(): continue
        q, qc = [], []
        for i in range(3):
            j = (i + 1) % 3
            if d[i] <= 0: q.append(P[i]); qc.append(c[i])
            if (d[i] <= 0) != (d[j] <= 0):
                t = d[i] / (d[i] - d[j]); p = P[i] + (P[j]-P[i]) * t; k = c[i] + (c[j]-c[i]) * t
                q.append(p); qc.append(k); ring.append(p[[0, 2]]); rc.append(k)
        for i in range(1, len(q) - 1): out.append((np.array([q[0], q[i], q[i+1]]), n, np.array([qc[0], qc[i], qc[i+1]])))
    return out, ring, rc

def face(out, pts, away, col):
    P = np.array(pts); n = np.cross(P[1]-P[0], P[2]-P[0]); l = np.linalg.norm(n)
    if l < 1e-9: return
    n = n / l
    if n.dot(P.mean(0) - away) < 0: P = P[::-1]; n = -n
    out.append((P, n, np.full(3, col)))

def close(tris, yc, piv, s, keep=False, deep=9, fit=None, xr=None):  # cut at yc, straight wall to the pivot if the limb was short of it, then the round end
    out, ring, rc = clip(tris, yc, s)
    if keep: out = [t for t in tris if not (t[1][1] < -0.9 and t[0][:, 1].mean() < yc - 0.1)]  # (its dark underside goes) a shirt keeps its hem hanging over the belt; the round end sits inside it
    if len(ring) < 3: return None
    h = hull(np.array(ring))
    if fit is not None: h = hull(np.clip(h, np.array([piv[0], zc0 := piv[2]]) - fit, np.array([piv[0], zc0]) + fit))  # a belly is never wider than the pelvis it turns in
    if xr: h[:, 0] = h[:, 0].clip(*xr)  # a coat's cap stays behind its front panel
    if keep: h = h.mean(0) + (h - h.mean(0)) * 0.985
    col = float(np.mean(rc)) * 0.97; zc = piv[2]
    xs = sorted(set(np.round(np.concatenate([h[:, 0], np.linspace(h[:, 0].min(), h[:, 0].max(), 4)]), 3)))
    xs = [x for i, x in enumerate(xs) if i == 0 or x - xs[i-1] > 0.05]; xs[0], xs[-1] = h[:, 0].min(), h[:, 0].max()
    rows = []
    for x in xs:
        a, b = span(h, x); r = (b - a) / 2
        row = [(x, yc, a)] if abs(yc - piv[1]) > 1e-3 else []
        for k in range(STEPS + 1):
            t = np.pi * k / STEPS; c = np.cos(t); f = 0.97 if s > 0 and 0 < k < STEPS else 1  # the lower half a hair inside the upper: no flicker
            row.append((x, piv[1] + s * np.sin(t) * min(r, deep) * f, zc + f * (c * (a - zc) if c > 0 else -c * (b - zc))))
        if abs(yc - piv[1]) > 1e-3: row.append((x, yc, b))
        rows.append([np.array(p) for p in row])
    mid = np.array([h[:, 0].mean(), yc - s * 0.05, zc])
    for i in range(len(rows) - 1):
        for k in range(len(rows[0]) - 1):
            a, b, c, d = rows[i][k], rows[i+1][k], rows[i+1][k+1], rows[i][k+1]
            face(out, (a, b, c), mid, col); face(out, (a, c, d), mid, col)
    for r, in ((rows[0],), (rows[-1],)):
        for k in range(1, len(r) - 1): face(out, (r[0], r[k], r[k+1]), mid, col)
    return out

def main():
    geo, kit = json.load(open(D + 'out/geo.json')), json.load(open(D + 'out/kit.json'))
    ends = {}  # model, limb -> [(pivot, side)]: side -1 = the lower end, 1 = the upper end
    for l in open(D + 'joints.txt'):
        m, j, p0, p1, c0, c1 = l.strip().split('|')
        if any(h in j for h in HINGES):
            a, b = [float(v) for v in c0.split(',')[:3]], [float(v) for v in c1.split(',')[:3]]
            deep = {'Waist': 0.6}.get(j, WRIST if 'Wrist' in j else 9)  # a wrist bends little and the fist is flat
            if p0 != 'LowerTorso': ends.setdefault((m, p0), []).append((np.array(a), -1, deep))
            if 'Wrist' not in j: ends.setdefault((m, p1), []).append((np.array(b), -1 if j == 'Waist' else 1, deep))  # waist: only the torso is round, it turns inside the belt
        elif (m, j[:-5]) in ANKLES: ends.setdefault((m, p0), []).append((np.array([float(v) for v in c0.split(',')[:3]]), -1, ANKLES[m, j[:-5]]))
    done = 0
    for name, row in kit.items():
        fit = max((np.array([q['size'][0], q['size'][2]]) / 2 for q in row['meshes'] if q['limb'] == 'LowerTorso' and q['size'][1] > 0.2), key=lambda v: v[0] * v[1])
        shirt = max((q for q in row['meshes'] if q['limb'] == 'UpperTorso' and q['at'][1] - q['size'][1] / 2 < -0.5), key=lambda q: np.prod(q['size']) * q['fill'], default=None)  # one garment carries the belly
        for m in row['meshes']:
            g = geo[m['id']]; at = np.array(m['at'])
            pos = np.array(g['pos']).reshape(-1, 3, 3) + at; col = np.array(g['col'], float).reshape(-1, 3)
            tris = [(pos[i], np.array(g['nor'][i]), col[i]) for i in range(len(pos))]
            changed = False
            if m['name'].startswith('Blade'): continue
            widest = max((q['size'][0] for q in row['meshes'] if q['limb'] == m['limb']), default=0)
            for piv, s, deep in ends.get((name, m['limb']), []):
                ys = np.array([t[0][:, 1] for t in tris]); end = s * (ys * s).max(); size = m['size']
                over = s * (end - piv[1])  # > 0: runs past the pivot
                body = min(size[0], size[2]) >= 0.3 and min(size[0], size[2]) >= 0.5 * widest and size[1] >= (0.35 if 'Torso' in m['limb'] else 0.5)
                if body and (m is shirt or m['limb'] != 'UpperTorso') and over > (-0.5 if m['limb'] == 'UpperTorso' else -0.3):
                    top = m['limb'] == 'UpperTorso'
                    cut = max(piv[1], end + 0.22) if top else piv[1] if over > 0.03 else end - s * 0.03  # a shirt: above its ragged hem
                    new = close(tris, cut, piv, s, top, min(deep, 0.55) if 'xr' in m else deep, fit if top else None, m.get('xr'))
                    if new: tris, changed, done = new, True, done + 1
                elif over > 0.02 and size[1] > 0 and not body and 'Torso' not in m['limb']:  # a wound, pad or strap: stays on its own half
                    if over / size[1] > 0.35:
                        tris = [(P - np.array([0, s * over, 0]), n, c) for P, n, c in tris]
                    else: tris = clip(tris, piv[1], s)[0]
                    changed = True
            if changed:
                P = np.array([t[0] for t in tris]); lo, hi = P.reshape(-1, 3).min(0), P.reshape(-1, 3).max(0); c = (lo + hi) / 2
                vol = abs(sum(np.dot(a, np.cross(b, d)) for a, b, d in P - c)) / 6
                m['at'], m['size'] = [round(float(v), 4) for v in c], [round(float(v), 4) for v in hi - lo]
                m['fill'] = round(float(vol / np.prod(hi - lo)), 2)
                g['pos'] = [[round(float(v), 4) for v in p] for p in (P - c).reshape(-1, 3)]
                g['nor'] = [[round(float(v), 4) for v in t[1]] for t in tris]
                g['col'] = [int(round(v)) for t in tris for v in t[2]]
    json.dump(geo, open(D + 'out/geo.json', 'w')); json.dump(kit, open(D + 'out/kit.json', 'w'))
    print('round ends', done, 'triangles', sum(len(g['nor']) for g in geo.values()))

if __name__ == '__main__': main()
