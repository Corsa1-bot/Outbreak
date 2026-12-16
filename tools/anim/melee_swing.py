"""Melee swings as true arcs, baked at 60 frames a second (user 2026-12-16: "60fps framing ... smoothing out the actual
moves with accurate angles"). Writes src/client/Combat/MeleeFrames.luau and review sheets.

Each key is a WEAPON pose in camera space (+X right, +Y up, -Z ahead): t (s), fist, haft direction, edge direction.
The edge always faces the travel of the strike. Between keys the fist runs straight and the weapon turns the shortest way
(quaternions: no Euler flips), then both are smoothed over time (a Gaussian as wide as the keys around it are apart:
tight in the strike, loose in the recovery), so speed and turn rate never jump. The hand is locked to the handle; the
forearm hangs from the shoulder (Viewmodel R6_HANG), so nothing else needs solving.
  python tools/anim/melee_swing.py [sheet folder]"""
import sys, os, re, math
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
VM = open(os.path.join(ROOT, "src/client/Combat/Viewmodel.luau"), encoding="utf-8").read()
FPS = 60


def rx(a, i):
    c, s = math.cos(a), math.sin(a); m = np.eye(4); j, k = [(1, 2), (2, 0), (0, 1)][i]
    m[j, j] = c; m[k, k] = c; m[j, k] = -s; m[k, j] = s
    return m


def num(s):
    m = re.fullmatch(r"rad\((-?[\d.]+)\)", s.strip()); return math.radians(float(m.group(1))) if m else float(s)


def cf(expr):
    m = np.eye(4)
    for kind, body in re.findall(r"CFrame\.(new|Angles)\(((?:[^()]|\([^()]*\))*)\)", expr):
        v = [num(a) for a in body.split(",")]
        if kind == "new":
            t = np.eye(4); t[:3, 3] = v
        else:
            t = rx(v[0], 0) @ rx(v[1], 1) @ rx(v[2], 2)
        m = m @ t
    return m


def expr(table, key):
    i = VM.index("\nlocal %s = {" % table)
    return cf(re.compile(r"\n\t%s = (CFrame[^\n]*?),?\s*(--[^\n]*)?\n" % key).search(VM, i).group(1))


ELBOW = cf(re.search(r"local ELBOW = (CFrame[^\n]*)", VM).group(1))
unit = lambda v: np.array(v, float) / np.linalg.norm(v)
inv = np.linalg.inv


def quat(m):
    m = m[:3, :3]; t = np.trace(m)
    if t > 0:
        s = math.sqrt(t + 1) * 2; q = [(m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, s / 4]
    else:
        i = int(np.argmax(np.diag(m))); j, k = (i + 1) % 3, (i + 2) % 3
        s = math.sqrt(1 + m[i, i] - m[j, j] - m[k, k]) * 2; q = [0, 0, 0, (m[k, j] - m[j, k]) / s]
        q[i] = s / 4; q[j] = (m[j, i] + m[i, j]) / s; q[k] = (m[k, i] + m[i, k]) / s
    return np.array(q)


def mat(q, p=(0, 0, 0)):
    x, y, z, w = unit(q); m = np.eye(4)
    m[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                 [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                 [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
    m[:3, 3] = p
    return m


def slerp(a, b, t):
    d = float(np.dot(a, b))
    if d < 0: b, d = -b, -d
    if d > .9995: return unit(a + (b - a) * t)
    o = math.acos(d); return (a * math.sin((1 - t) * o) + b * math.sin(t * o)) / math.sin(o)


# t, fist, haft, edge (None = the rest hold)
R = None
SWINGS = {
    "Firebreak": {
        # over the right shoulder, held a beat, driven straight down the middle, the weight carries it below the view
        "AxeOverhead": (1.0, .47, [R, (.15, (.60, -.30, -.82), (.35, .88, -.30), (-.35, -.2, -.9)),
            (.30, (.44, .10, -.66), (.30, .82, .48), (-.1, .5, -.86)), (.385, (.42, .14, -.63), (.27, .74, .62), (-.1, .64, -.76)),
            (.47, (.17, -.17, -1.12), (-.12, .50, -.86), (-.05, -.86, -.5)), (.535, (.10, -.60, -1.12), (-.13, -.12, -.98), (0, -.99, .12)),
            (.60, (.12, -.86, -1.06), (-.13, -.36, -.92), (0, -.93, .36)), (.70, (.26, -.90, -.96), (-.08, -.20, -.98), (-.1, -.97, .2)),
            (.85, (.62, -.52, -.80), (.12, .42, -.90), (-.35, -.85, -.4)), R]),
        # laid over flat, swept from the right shoulder across to the left
        "AxeCleave": (.85, .36, [R, (.12, (.68, -.22, -.74), (.72, .66, -.20), (-.2, -.1, -.97)),
            (.21, (.66, -.14, -.62), (.84, .42, .34), (.35, .05, -.94)), (.27, (.60, -.16, -.66), (.86, .36, .18), (.2, .02, -.98)),
            (.36, (.16, -.28, -1.16), (.14, .42, -.90), (-.98, -.06, -.18)), (.425, (-.28, -.38, -1.0), (-.74, .32, -.59), (-.60, -.10, .79)),
            (.50, (-.52, -.60, -.86), (-.95, .30, .03), (.05, -.1, .99)), (.60, (-.28, -.88, -.80), (-.84, .18, -.50), (-.5, -.2, .80)),
            (.73, (.36, -.74, -.76), (-.05, .40, -.92), (-.7, -.6, -.3)), R]),
        # the quick one: a short diagonal chop off the shoulder, high right to low left
        "AxeJab": (.75, .24, [R, (.07, (.66, -.12, -.78), (.55, .80, -.22), (-.3, -.1, -.94)),
            (.14, (.58, .00, -.68), (.60, .76, .25), (-.05, .35, -.93)), (.24, (.19, -.24, -1.16), (.08, .46, -.88), (-.72, -.64, -.28)),
            (.31, (-.14, -.58, -1.06), (-.56, .20, -.80), (-.65, -.65, .30)), (.39, (-.28, -.82, -.94), (-.82, .20, -.54), (-.5, -.5, .60)),
            (.52, (.14, -.90, -.84), (-.36, .26, -.90), (-.6, -.7, .2)), (.63, (.58, -.52, -.80), (.18, .55, -.81), (-.4, -.75, -.5)), R]),
    },
    "Tsukiyo": {
        # a full cut on the diagonal, high right to low left
        "KatanaDiag": (.55, .20, [R, (.055, (.46, -.22, -.86), (.35, .90, -.24), (-.3, -.15, -.94)),
            (.115, (.48, -.02, -.72), (.58, .78, .22), (-.1, .33, -.94)), (.20, (.22, -.33, -1.05), (.02, .25, -.97), (-.72, -.67, -.19)),
            (.255, (-.16, -.60, -1.04), (-.66, -.02, -.75), (-.62, -.55, .56)), (.32, (-.34, -.80, -.94), (-.92, .04, -.40), (-.36, -.35, .86)),
            (.42, (-.04, -.94, -.86), (-.62, .30, -.73), (-.6, -.4, .35)), R]),
        # the return cut: gathered on the left, drawn across and a little down to the right (user 2026-12-16)
        "KatanaBack": (.58, .21, [R, (.06, (.24, -.40, -.84), (-.30, .86, -.42), (-.1, -.40, -.91)),
            (.125, (-.02, -.26, -.80), (-.86, .48, -.17), (.05, -.25, -.97)), (.21, (.12, -.26, -1.08), (-.04, .16, -.98), (.97, -.22, -.08)),
            (.27, (.42, -.38, -1.0), (.78, -.06, -.62), (.60, -.20, .77)), (.34, (.60, -.52, -.84), (.95, -.14, .10), (.1, -.2, .97)),
            (.45, (.58, -.64, -.80), (.74, .36, -.56), (.5, .1, .86)), R]),
        # level across the view, both arms through it
        "KatanaFlat": (.62, .25, [R, (.07, (.56, -.34, -.80), (.70, .68, -.22), (-.2, -.1, -.97)),
            (.15, (.62, -.22, -.64), (.88, .26, .40), (.4, .05, -.91)), (.25, (.14, -.30, -1.10), (.06, .30, -.95), (-.99, -.08, -.08)),
            (.31, (-.32, -.42, -1.02), (-.86, .24, -.45), (-.45, -.05, .89)), (.38, (-.54, -.56, -.84), (-.97, .22, .08), (.1, -.05, .99)),
            (.48, (-.10, -.90, -.82), (-.66, .26, -.70), (-.6, -.25, .5)), R]),
        # one hand: drawn back to the hip, driven straight in, the point on the crosshair
        "KatanaThrust": (.45, .14, [R, (.075, (.42, -.46, -.52), (-.14, .16, -.98), (-.35, -.92, -.1)),
            (.14, (.16, -.28, -1.42), (-.06, .11, -.99), (-.3, -.94, -.08)), (.195, (.15, -.27, -1.46), (-.06, .105, -.99), (-.3, -.94, -.08)),
            (.31, (.32, -.60, -.86), (-.02, .42, -.91), (-.4, -.8, -.4)), R]),
    },
    "Hawk": {
        "HawkChop": (.9, .22, [R, (.07, (.56, -.14, -.74), (.28, .95, -.14), (-.25, -.1, -.96)),
            (.14, (.50, .13, -.68), (.26, .82, .50), (-.05, .52, -.85)), (.22, (.20, -.10, -1.22), (-.12, .42, -.90), (-.12, -.89, -.43)),
            (.28, (.06, -.50, -1.08), (-.18, -.48, -.86), (-.05, -.86, .5)), (.35, (.08, -.74, -.90), (-.16, -.80, -.58), (0, -.58, .81)),
            (.46, (.34, -.74, -.80), (-.05, -.30, -.95), (-.1, -.94, .3)), (.70, (.60, -.56, -.66), (.08, .62, -.78), (-.3, -.74, -.6)), R]),
        "HawkHook": (.95, .21, [R, (.06, (.66, -.24, -.70), (.62, .75, -.22), (-.2, -.1, -.97)),
            (.13, (.70, -.10, -.62), (.82, .42, .38), (.38, .05, -.92)), (.21, (.20, -.16, -1.20), (.12, .18, -.98), (-.98, -.12, -.14)),
            (.27, (-.28, -.28, -1.02), (-.82, -.02, -.57), (-.57, -.08, .82)), (.35, (-.46, -.48, -.84), (-.95, -.24, .20), (.2, -.05, .98)),
            (.50, (-.04, -.76, -.78), (-.55, -.40, -.73), (-.6, -.4, .7)), (.74, (.54, -.62, -.66), (.08, .58, -.81), (-.3, -.74, -.6)), R]),
    },
}

def pose(weapon, key, rest, hold):
    if key is R: return rest[:3, 3].copy(), quat(rest)
    _, f, h, e = key
    h = unit(h); e = np.array(e, float); e = unit(e - h * e.dot(h))
    W = np.eye(4); W[:3, 2] = -h; W[:3, 1] = -e; W[:3, 0] = np.cross(-e, -h)
    return np.array(f, float), quat(W @ inv(hold))


def bake(keys, dur, hit):
    """keys (t, fist, quat) -> frames every 1 / FPS"""
    T = [k[0] for k in keys]; Q = [keys[0][2]]
    for k in keys[1:]: Q.append(k[2] if np.dot(k[2], Q[-1]) >= 0 else -k[2])
    SUB = 8; n = round(dur * FPS); dt = 1 / FPS / SUB; N = n * SUB
    def raw(t):
        t = min(max(t, 0), dur); i = min(max(int(np.searchsorted(T, t, "right")) - 1, 0), len(T) - 2)
        u = (t - T[i]) / (T[i + 1] - T[i]); return keys[i][1] + (keys[i + 1][1] - keys[i][1]) * u, slerp(Q[i], Q[i + 1], u)
    pad = int(.25 / dt); P, S = zip(*[raw(i * dt) for i in range(-pad, N + pad + 1)]); P, S = np.array(P), np.array(S)
    for i in range(1, len(S)):
        if np.dot(S[i], S[i - 1]) < 0: S[i] = -S[i]
    gap = [min(T[i] - T[i - 1] if i else 9, T[i + 1] - T[i] if i < len(T) - 1 else 9) for i in range(len(T))]
    out = []
    for f in range(n + 1):
        t = f / FPS; sig = float(np.interp(t, T, gap)) * (.34 + .12 * min(max((t - hit) / .12, 0), 1))  # looser after the hit
        sig = max(.008, min(sig, .05 if t < hit else .075, max(t, 1e-4) / 2.2 + .0001, max(dur - t, 1e-4) / 2.2 + .0001)); c = f * SUB + pad; r = int(3 * sig / dt) + 1
        w = np.exp(-.5 * (np.arange(-r, r + 1) * dt / sig) ** 2); w /= w.sum()
        q = S[c - r:c + r + 1]; out.append(((P[c - r:c + r + 1] * w[:, None]).sum(0), unit((q * w[:, None]).sum(0))))
    out[0] = (keys[0][1], Q[0]); out[-1] = (keys[-1][1], Q[-1])
    return out


def build():
    res = {}
    for weapon, moves in SWINGS.items():
        hip, hold = expr("HIP", weapon), expr("HOLD", weapon)
        for name, spec in moves.items():
            dur, hit, ks = spec; keys = []
            for i, k in enumerate(ks):
                p, q = pose(weapon, k, hip, hold); keys.append((0 if i == 0 else dur if k is R else k[0], p, q))
            res[name] = (weapon, dur, hit, bake(keys, dur, hit), hip, hold)
    return res


def write(res):
    L = ["-- GENERATED by tools/anim/melee_swing.py (edit the keys there, not here): every swing as 60 frames a second.",
         "-- name -> flat { x, y, z, qx, qy, qz, qw, ... }, the arm's grip pose in MeleeMoves' key space (about the ELBOW).", "return {"]
    for name, (w, dur, hit, fr, hip, hold) in res.items():
        L.append("\t%s = { -- %s, %.2f s" % (name, w, dur)); last = None
        for p, q in fr:
            g = inv(ELBOW) @ inv(hip) @ mat(q, p) @ ELBOW; qq = quat(g)
            if last is not None and np.dot(qq, last) < 0: qq = -qq
            last = qq; L.append("\t\t" + ", ".join("%.4f" % (v + 0.0) for v in (*g[:3, 3], *qq)) + ",")
        L.append("\t},")
    L.append("}\n")
    open(os.path.join(ROOT, "src/client/Combat/MeleeFrames.luau"), "w", encoding="utf-8", newline="\n").write("\n".join(L))


# --- review sheets: the built weapon's boxes + the arm, painted back to front ---
def load(w):
    out, marks = [], {}
    for line in open(os.path.join(ROOT, "tools/anim/melee_dump", w + ".txt"), encoding="utf-8"):
        f = line.rstrip("\n").split("|")
        if f[0] == "A": marks[f[1]] = np.array([float(x) for x in f[2].split(",")])
        elif len(f) == 5:
            c = [float(x) for x in f[3].split(",")]; m = np.eye(4); m[:3, 3] = c[:3]; m[:3, :3] = np.array(c[3:]).reshape(3, 3)
            s = [float(x) for x in f[2].split(",")]
            if max(s) > .05: out.append((s, m, tuple(int(f[4][i:i + 2], 16) for i in (0, 2, 4))))
    return out, marks


def look(a, b):
    z = unit(b - a); x = unit(np.cross([0, 1, 0], z)); m = np.eye(4); m[:3, 0] = x; m[:3, 1] = np.cross(z, x); m[:3, 2] = z; m[:3, 3] = (a + b) / 2
    return m


def sheets(res, out):
    from PIL import Image, ImageDraw
    os.makedirs(out, exist_ok=True); TW, TH = 477, 225; foc = TH / 2 / math.tan(math.radians(75 / 2)); LT = unit((.3, .8, .5))
    for name, (w, dur, hit, fr, hip, hold) in res.items():
        parts, marks = load(w); cols, n = 5, 15; hi = round((hit or 0) * FPS)
        idx = sorted({0, *[round(i * (len(fr) - 1) / (n - 1)) for i in range(n)]})
        if hit:  # every other frame round the strike
            idx = [0, hi - 14, hi - 9, hi - 6, hi - 4, hi - 2, hi - 1, hi, hi + 1, hi + 3, hi + 5, hi + 9, hi + 14, hi + 21, hi + 28]
        idx = [min(max(i, 0), len(fr) - 1) for i in idx]; im = Image.new("RGB", (TW * cols, TH * 3))
        fore = np.array([-.166, .412, -.726]); fore /= np.linalg.norm(fore); sh = hip[:3, 3] - hip[:3, :3] @ fore * 1.6
        sm = re.search(r"\n\t%s = \{ fist = Vector3\.new\(([^)]*)\), hold = Vector3\.new\(([^)]*)\)" % w, VM)
        for k, i in enumerate(idx):
            p, q = fr[i]; G = mat(q, p); W = G @ hold; tile = Image.new("RGB", (TW, TH), (70, 88, 112)); d = ImageDraw.Draw(tile); faces = []
            def box(s, m, col):
                h = np.array(s) / 2
                for a in range(3):
                    for sg in (-1, 1):
                        nrm = m[:3, a] * sg; c = m[:3, 3] + nrm * h[a]
                        if nrm.dot(c) >= 0: continue
                        b, e = (a + 1) % 3, (a + 2) % 3
                        pts = [c + m[:3, b] * h[b] * u + m[:3, e] * h[e] * v for u, v in ((1, 1), (1, -1), (-1, -1), (-1, 1))]
                        if max(v[2] for v in pts) > -.08:  # clip against the near plane
                            o = []
                            for a1, b1 in zip(pts, pts[1:] + pts[:1]):
                                if a1[2] <= -.08: o.append(a1)
                                if (a1[2] <= -.08) != (b1[2] <= -.08): o.append(a1 + (b1 - a1) * ((-.08 - a1[2]) / (b1[2] - a1[2])))
                            pts = o
                        if len(pts) > 2: faces.append((np.linalg.norm(c), [(TW / 2 + v[0] / -v[2] * foc, TH / 2 - v[1] / -v[2] * foc) for v in pts], tuple(int(x * (.55 + .45 * max(0, nrm.dot(LT)))) for x in col)))
            for s, m, col in parts: box(s, W @ m, col)
            def arm(f, s, col, far=2.26):
                z = unit(s - f); L = 3.6; box((.24, .24, .26), look(f - z * .13, f + z * .13), (96, 92, 70))
                for j in range(8): box((.22, .22, L / 8), look(f + z * (.13 + L * j / 8), f + z * (.13 + L * (j + 1) / 8)), col)
            arm(p, sh, (74, 92, 52))
            if sm and "LeftGrip" in marks and name != "KatanaThrust":
                fo, ho = [np.array([float(x) for x in g.split(",")]) for g in sm.groups()]
                gp = np.append((hold @ np.append(marks["LeftGrip"], 1))[:3] + (fo if i in (0, len(fr) - 1) else hold[:3, 2] * hold[:3, 2].dot(fo)), 1); lp = (G @ gp)[:3]; dl = lp - (hip @ gp)[:3]
                ho = np.array([ho[0] + dl[0] * .6, min(ho[1] + dl[1] * .45, -1.15), ho[2] + dl[2] * .5]); arm(lp, ho, (60, 80, 60), 2)  # as Viewmodel
            for _, pts, col in sorted(faces, key=lambda f: -f[0]): d.polygon(pts, fill=col)
            d.line((TW / 2 - 6, TH / 2, TW / 2 + 6, TH / 2), fill=(255, 255, 255)); d.line((TW / 2, TH / 2 - 6, TW / 2, TH / 2 + 6), fill=(255, 255, 255))
            d.text((4, 4), "%s %.3fs%s" % (name, i / FPS, "  HIT" if hit and i == hi else ""), fill=(255, 220, 90)); im.paste(tile, ((k % cols) * TW, (k // cols) * TH))
        im.save(os.path.join(out, name + ".png"))


if __name__ == "__main__":
    res = build(); write(res)
    for name, (w, dur, hit, fr, hip, hold) in res.items():  # how far the turn rate / speed jumps frame to frame
        turn = [2 * math.degrees(math.acos(min(1, abs(float(np.dot(a[1], b[1])))))) for a, b in zip(fr, fr[1:])]
        print("%-15s frames %3d  peak turn %5.1f deg/frame  biggest change of turn %5.1f" % (name, len(fr), max(turn), max(abs(a - b) for a, b in zip(turn, turn[1:]))))
    if len(sys.argv) > 1: sheets(res, sys.argv[1])
