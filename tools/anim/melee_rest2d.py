"""Lane B: a melee REST hold from 2D landmarks on a reference frame (review E18).
python tools/anim/melee_rest2d.py <Weapon> gx,gy tx,ty td [face=x,y,z [facew=w]] [fore=x,y,z [forew=w]] [--write]
Solves the fist (depth from the visible length) and turns the fist so the weapon's real tip (melee_2d.HEAD through the
current HOLD) lands on the reference tip; the roll about that line is searched so the right forearm comes in from the
bottom right (melee_author.forearm_cost) and the edge faces away (edge . look > 0). Prints / writes Viewmodel HIP[Weapon]."""
import sys, os, re, math
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import melee_author as ma
import melee_solve as ms
import melee_2d as m2


def align(a, b):
    a, b = ms.unit(a), ms.unit(b)
    v = np.cross(a, b)
    s, c = np.linalg.norm(v), float(a.dot(b))
    if s < 1e-9:
        return np.eye(3)
    vx = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + vx + vx @ vx * ((1 - c) / (s * s))


def rest(weapon, grip, tip, td, face=None, facew=1.0, fore=None, forew=2.0):
    hold = ma.cf(ma.table_expr("HOLD", weapon) or "")
    h = (hold @ np.array([*m2.HEAD[weapon], 1.0]))[:3]  # the tip in arm-grip space
    L = float(np.linalg.norm(h))
    sol = m2.solve2d(grip, tip, L, td)
    if sol is None:
        raise SystemExit("no solution: td %.2f, L %.2f" % (td, L))
    fist, tipp = sol
    v = tipp - fist
    R0 = align(h, v)
    best = None
    for deg in range(0, 360, 3):
        R = ms.Rx(0)  # placeholder for type
        a = ms.unit(v)
        t = math.radians(deg)
        K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
        Rroll = np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * K @ K
        Grot = Rroll @ R0
        W = Grot @ hold[:3, :3]
        edge = W @ np.array([0, -1.0, 0])
        fc = 0.0 if fore is None else forew * (1 - (Grot @ ma.FORE_G).dot(ms.unit(fore)))  # the forearm's way in (camera)
        if face is not None:  # the edge / underside faces this camera-space way (Ripsaw: the chain toward the centre)
            c = ma.forearm_cost(Grot, fist) + fc + facew * (1 - edge.dot(ms.unit(face)))
        else:
            c = ma.forearm_cost(Grot, fist) + fc + 0.8 * max(0.0, -(-edge[2])) + 0.3 * (1 - (-edge[2]))
        if best is None or c < best[0]:
            best = (c, deg, Grot, W)
    _, deg, Grot, W = best
    e = ms.euler_xyz(Grot)
    line = "CFrame.new(%s) * CFrame.Angles(rad(%.0f), rad(%.0f), rad(%.0f))" % (", ".join("%.3f" % x for x in fist), *e)
    tipdot = float(-(W @ np.array([0, 0, -1.0]))[2])
    edgedot = float(-(W @ np.array([0, -1.0, 0]))[2])
    return line, fist, tipp, tipdot, edgedot, m2.landmarks(fist, tipp), Grot


if __name__ == "__main__":
    w = sys.argv[1]
    g = [float(x) for x in sys.argv[2].split(",")]
    t = [float(x) for x in sys.argv[3].split(",")]
    td = float(sys.argv[4])
    fa = [a[5:] for a in sys.argv if a.startswith("face=")]
    fw = [float(a[6:]) for a in sys.argv if a.startswith("facew=")]
    fo = [[float(x) for x in a[5:].split(",")] for a in sys.argv if a.startswith("fore=")]
    fow = [float(a[6:]) for a in sys.argv if a.startswith("forew=")]
    line, fist, tipp, tipdot, edgedot, lm, Grot = rest(w, g, t, td, [float(x) for x in fa[0].split(",")] if fa else None,
                                                     fw[0] if fw else 1.0, fo[0] if fo else None, fow[0] if fow else 2.0)
    print("HIP %s = %s," % (w, line))
    print("fist", np.round(fist, 3), "tip", np.round(tipp, 3), "tip.look %.2f edge.look %.2f" % (tipdot, edgedot))
    print("ours", lm, " ref", m2.ref_landmarks(g, t), " forearm", np.round(Grot @ ma.FORE_G, 2))
    if "--write" in sys.argv:
        p = ma.VM_PATH
        s = open(p, encoding="utf-8").read()
        i = s.index("\nlocal HIP = {")
        m = re.compile(r"\n\t%s = CFrame[^\n]*\n" % w).search(s, i)
        s = s[:m.start()] + "\n\t%s = %s,\n" % (w, line) + s[m.end():]
        open(p, "w", encoding="utf-8", newline="\n").write(s)
        print("written")
