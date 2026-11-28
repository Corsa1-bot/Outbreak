"""Lane B melee swings, authored in CAMERA space (user 2026-11-28: "use blender creating a fresh animation of swinging
each to get position right using our research"). A clip = tools/anim/melee_clips/<Weapon>.json:
  { "weapon": "Firebreak", "moves": { "AxeOverhead": { "time": 1.0, "hit": 0.47, "ref": "...", "keys": [
      { "u": 0, "rest": true },
      { "u": 0.3, "fist": [x, y, z], "aim": [x, y, z], "note": "wind-up: over the right shoulder" },
      { "u": 0.47, "fist": [...], "aim": [0, 0, -2], "note": "contact: head on the crosshair" }, ... ] } } }
fist = where the right block fist is (camera space, studs, -Z ahead); aim = the point the head / blade tip points at
(grip -> aim = the weapon's -Z). The edge (weapon -Y) LEADS THE MOTION by itself: it faces the way the head travels
between the neighbouring keys (E8); "face" overrides it, "roll" (deg) turns the weapon about its own haft on top. With
"autoRoll" (default on) the roll is searched (+-75 deg) so the right forearm comes in from the bottom right (elbow below,
right of and behind the fist), never from in front of the camera.
Each key becomes a MeleeMoves K(u, p, r) relative to the rest hold: K = E^-1 * HIP^-1 * G * E with the arm grip
G = CFrame(fist) * (W * HOLD^-1).rotation. Writes the move tables into src/client/Combat/MeleeMoves.luau.
  python tools/anim/melee_author.py <Weapon> [--dry]"""
import sys, os, re, json, math
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import melee_solve as ms  # Rx / Ry / Rz / rot / euler_xyz / unit / VM

VM_PATH = os.path.join(ROOT, "src", "client", "Combat", "Viewmodel.luau")
MM_PATH = os.path.join(ROOT, "src", "client", "Combat", "MeleeMoves.luau")
VM = open(VM_PATH, encoding="utf-8").read()
FORE_G = ms.unit(np.array([-0.166, 0.412, -0.726]))  # Arms RightArm sleeve -> grip (grip space)


def cf(expr):
    """Lua CFrame expression -> 4x4 (CFrame.new / CFrame.Angles terms, in order)"""
    M = np.eye(4)
    for kind, body in re.findall(r"CFrame\.(new|Angles)\(((?:[^()]|\([^()]*\))*)\)", expr):
        v = [ms.num(a) for a in body.split(",")]
        T = np.eye(4)
        if kind == "new":
            T[:3, 3] = v
        else:
            T[:3, :3] = ms.Rx(v[0]) @ ms.Ry(v[1]) @ ms.Rz(v[2])
        M = M @ T
    return M


def table_expr(table, key):
    i = VM.index("\nlocal %s = {" % table)
    m = re.compile(r"\n\t%s = (CFrame[^\n]*?),?\s*(--[^\n]*)?\n" % key).search(VM, i, VM.index("\n}", i) + 1)  # +1: the last entry's newline
    return m.group(1) if m else None


ELBOW = cf(re.search(r"local ELBOW = (CFrame[^\n]*)", VM).group(1))


def frame(axis, face):
    up = ms.unit(axis)
    f = np.array(face, float)
    f = ms.unit(f - up * f.dot(up))
    Z, Y = -up, -f
    X = np.cross(Y, Z)
    return np.column_stack([X, Y, Z])


def rotate_about(v, axis, deg):
    a = ms.unit(axis)
    t = math.radians(deg)
    return v * math.cos(t) + np.cross(a, v) * math.sin(t) + a * a.dot(v) * (1 - math.cos(t))


def forearm_cost(Grot, fist):
    """the right forearm runs forward INTO the scene from off the bottom right (like every DI2 frame): elbow =
    fist - 0.85 * dir. Penalised: an elbow close to the eye (the sleeve fills the screen), above the fist, or a forearm
    pointing back at the camera."""
    d = Grot @ FORE_G
    elbow = fist - d * 0.85
    c = 0.6 * (1 - d.dot(ms.unit(np.array([-0.3, 0.35, -0.88]))))
    c += 4 * max(0.0, 0.75 - (-elbow[2]))  # elbow nearer the eye than 0.75: the sleeve fills the screen
    c += 1.5 * max(0.0, elbow[1] - fist[1])  # elbow above the fist
    c += 2 * max(0.0, d[2])  # pointing back at the camera
    return c


def _align(a, b):
    a, b = ms.unit(a), ms.unit(b)
    v = np.cross(a, b)
    s, c = np.linalg.norm(v), float(a.dot(b))
    if s < 1e-9:
        return np.eye(3)
    vx = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + vx + vx @ vx * ((1 - c) / (s * s))


def solve(weapon, write=True):
    clip = json.load(open(os.path.join(ROOT, "tools", "anim", "melee_clips", weapon + ".json"), encoding="utf-8"))
    hip = cf(table_expr("HIP", weapon))
    hold = cf(table_expr("HOLD", weapon) or "")
    Hrot_inv = hold[:3, :3].T
    rest_G = hip  # the arm grip at rest (K = identity)
    rest_W = hip[:3, :3] @ hold[:3, :3]
    rest_fist = hip[:3, 3]
    rest_axis = rest_W @ np.array([0, 0, -1.0])
    out = {}
    report = []
    import melee_2d as m2
    L2d = float(np.linalg.norm((hold @ np.array([*m2.HEAD[weapon], 1.0]))[:3]))  # fist -> tip, arm-grip space
    for name, mv in clip["moves"].items():
        keys = mv["keys"]
        # 2D landmark keys (review E14): "g2" / "t2" = grip / tip as screen fractions on the key's reference frame,
        # "td" = tip . look (default 0.3); solved to a camera-space fist + aim point at the weapon's real length
        for k in keys:
            if "g2" in k:
                # the depth (tip . look) is free within 0.1-0.6 unless the key fixes "td": the landmarks match at any
                # depth, so take the one whose best roll leaves the right forearm smallest / most natural
                h = (hold @ np.array([*m2.HEAD[weapon], 1.0]))[:3]
                best = None
                tds = [k["td"]] if "td" in k else [x / 20 for x in range(2, 13)]
                for td in tds:
                    sol = m2.solve2d(k["g2"], k["t2"], L2d, td)
                    if sol is None:
                        continue
                    fist, tipp = sol
                    R0 = _align(h, tipp - fist)
                    a = ms.unit(tipp - fist)
                    Kx = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
                    c = min(forearm_cost((np.eye(3) + math.sin(t) * Kx + (1 - math.cos(t)) * Kx @ Kx) @ R0, fist)
                            for t in np.radians(np.arange(0, 360, 10)))
                    if best is None or c < best[0]:
                        best = (c, td, sol)
                if best is None:
                    raise SystemExit("%s %s u %g: no 2D solution" % (weapon, name, k["u"]))
                k["td_used"] = best[1]
                k["fist"], k["aim"] = [float(v) for v in best[2][0]], [float(v) for v in best[2][1]]
        L = L2d if any("g2" in k for k in keys) else mv.get("reach", 1.0)
        # head points (fist + L * axis) for the motion direction
        pts = []
        for k in keys:
            if k.get("rest"):
                pts.append(rest_fist + L * rest_axis)
            else:
                f = np.array(k["fist"], float)
                pts.append(f + L * ms.unit(np.array(k["aim"], float) - f))
        lines, prev = [], None

        def transport(W, axis):  # the shortest turn taking W's haft onto `axis` (no twist about it)
            a0 = W @ np.array([0, 0, -1.0])
            v = np.cross(a0, axis)
            sn, cs = np.linalg.norm(v), float(a0.dot(axis))
            if sn < 1e-6:
                return W
            vx = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
            return (np.eye(3) + vx + vx @ vx * ((1 - cs) / (sn * sn))) @ W

        # the weapon frame is CARRIED key to key, forward from the start rest and backward from the end rest, and the two
        # are blended across the swing: no flips, and both ends land exactly on the rest's twist
        axes = [rest_axis if k.get("rest") else ms.unit(np.array(k["aim"], float) - np.array(k["fist"], float)) for k in keys]
        fwd, W = [], rest_W
        for ax in axes:
            W = transport(W, ax)
            fwd.append(W)
        bwd, W = [None] * len(axes), rest_W
        for j in range(len(axes) - 1, -1, -1):
            W = transport(W, axes[j])
            bwd[j] = W
        for i, k in enumerate(keys):
            if k.get("rest"):
                lines.append((k["u"], [0, 0, 0], [0, 0, 0], k.get("note", "rest"), None))
                prev = np.zeros(3)
                report.append((name, k["u"], "rest", round(float(-(rest_W @ np.array([0, 0, -1.0]))[2]), 2), "", ""))
                continue
            fist = np.array(k["fist"], float)
            axis = axes[i]
            ef, eb = fwd[i] @ np.array([0, -1.0, 0]), bwd[i] @ np.array([0, -1.0, 0])
            gap = math.degrees(math.atan2(np.cross(ef, eb).dot(axis), ef.dot(eb)))
            t = k["u"]  # blend by the move's own time
            edge0 = rotate_about(ef, axis, gap * t)
            # the edge leans toward the head's travel (E8): the roll about the haft that best lines it up, capped
            if "face" in k:
                want = np.array(k["face"], float)
            else:
                a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
                want = b - a
            want = want - axis * want.dot(axis)
            lead = 0.0
            if np.linalg.norm(want) > 0.05:
                want = ms.unit(want)
                lead = math.degrees(math.atan2(np.cross(edge0, want).dot(axis), edge0.dot(want)))
                lead = max(-k.get("maxLead", 20), min(k.get("maxLead", 20), lead))
            best = None
            rolls = range(-k.get("rollRange", 45), k.get("rollRange", 45) + 1, 5) if k.get("autoRoll", True) else [0]
            for r0 in rolls:
                fr = rotate_about(edge0, axis, lead + k.get("roll", 0) + r0)
                W = frame(axis, fr)
                Grot = W @ Hrot_inv
                c = forearm_cost(Grot, fist) + abs(r0) / 150
                if best is None or c < best[0]:
                    best = (c, lead + r0, Grot, W)
            _, r0, Grot, W = best
            G = np.eye(4)
            G[:3, :3], G[:3, 3] = Grot, fist
            K = np.linalg.inv(ELBOW) @ np.linalg.inv(hip) @ G @ ELBOW
            e = np.array(ms.euler_xyz(K[:3, :3]))
            # the sampler interpolates the angles component-wise: take the smaller of the two XYZ solutions (keys are
            # turns off the rest, well under 180), each angle wrapped into -180..180
            alt = np.array([e[0] + 180, 180 - e[1], e[2] + 180])
            cand = [((c + 180) % 360) - 180 for c in (e, alt)]
            e = min(cand, key=lambda c: np.abs(c).sum() + (0 if prev is None else 0.3 * np.abs(c - prev).sum()))
            prev = e
            p = K[:3, 3]
            tipdot = float(-(W @ np.array([0, 0, -1.0]))[2])
            ls = k.get("leftShift")
            if "leftDrop" in k:  # camera-space slide of the left fist (off the grip, down out of view) -> grip space
                ls = [float(v) for v in k["leftDrop"]]  # camera space (Viewmodel applies it in camera space)
            lines.append((k["u"], list(p), list(e), k.get("note", ""), ls))
            report.append((name, k["u"], k.get("note", ""), round(tipdot, 2), "roll %+d" % r0,
                           "forearm %s" % np.round(Grot @ FORE_G, 2)))
        out[name] = (mv, lines)
    if write:
        mm = open(MM_PATH, encoding="utf-8").read()
        for name, (mv, lines) in out.items():
            body = ["MeleeMoves.%s = { -- authored in camera space (tools/anim/melee_clips/%s.json, melee_author.py)%s" % (
                name, weapon, (": " + mv["ref"]) if mv.get("ref") else "")]
            for u, p, r, note, ls in lines:
                extra = ", 0, %.3f, %.3f, %.3f" % tuple(ls) if ls else ""  # tw 0, then the left fist's shift (grip space)
                body.append("\tK(%s, %s, %s, %s, %s, %s, %s%s),%s" % (
                    ("%g" % u), *("%.3f" % v for v in p), *("%.1f" % v for v in r), extra, (" -- " + note) if note else ""))
            body.append("}")
            new = "\n".join(body)
            pat = re.compile(r"MeleeMoves\.%s = \{.*?\n\}" % name, re.S)
            assert pat.search(mm), "no MeleeMoves." + name
            mm = pat.sub(lambda m: new, mm, count=1)
        open(MM_PATH, "w", encoding="utf-8", newline="\n").write(mm)
    return report


if __name__ == "__main__":
    for row in solve(sys.argv[1], write="--dry" not in sys.argv):
        print(*row)
