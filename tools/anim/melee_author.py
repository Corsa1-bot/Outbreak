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
  python tools/anim/melee_author.py <Weapon> [--dry] [--only=Move[,Move]]"""
import sys, os, re, json, math
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import melee_solve as ms  # Rx / Ry / Rz / rot / euler_xyz / unit / VM
import melee_2d as m2  # TAN_V / ASPECT (the sleeve-end screen test)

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


FLEXES = [(x, y) for x in range(-70, 71, 10) for y in range(-60, 61, 20)]  # wrist bends tried (deg about the fist's X, Y)
NO_BEND = [(0, 0)]
# the posed, detailed right hand (Viewmodel DETAILED_HAND) holds the handle in its fingers: no wrist bend for those
DETAILED = set(re.findall(r"(\w+) = true", re.search(r"local DETAILED_HAND = \{([^}]*)\}", open(VM_PATH, encoding="utf-8").read()).group(1)))
GRIP_CLEAR = 0.04  # the deepest weapon-into-cuff overlap a bend may make (melee_gate / E10: 0.045)
BUTT_MIN = 50  # deg: the handle's butt end stays this far off the forearm (a bend that drives it into the cuff clips)
FLEX_COST = 0.006  # per deg: a straight wrist unless a bend buys a better arm
RING_W = 3.0  # a key's r2 (the handle's screen direction) against the forearm cost: the video's handle wins
CONT = 1.5  # roll continuity weight (per 180 deg of turn from the previous key)
FORE_UP = -9.0  # (off: rolling single in-between frames broke continuity) an in-between frame's forearm never falls toward the hand (melee_gate: elbow not above the hand)
DEPTH_BAND = 0.2  # a key's fist stays within the rest's depth x (1 +- this) (lead 2026-11-28: +-25 %)
SCALES = [0.6, 0.75, 0.9, 1.0, 1.15, 1.3, 1.5, 1.75, 2.0, 2.5]  # on-screen length stretches tried per key
TIP_FLOOR, TIP_CEIL = 0.16, 0.35  # the least tip . look a filled key may have (lead 2026-11-28: >= 0.05 on every frame)
RATE = 15.0  # average turn per frame (60 fps, the move's Time) a gap between two keys may ask for
MOVES = {m.group(1): (float(m.group(2)), float(m.group(3))) for m in re.finditer(
    r'\{ Name = "(\w+)", Time = ([\d.]+), Hit = ([\d.]+)', open(os.path.join(ROOT, "src", "shared", "Config", "Weapons.luau"), encoding="utf-8").read())}


def retime(name, solved, hip):
    """spread the keys in time so no gap turns faster than RATE deg/frame on average: the contact key (u nearest
    Hit / Time) and both ends stay put; each side of contact keeps its length, the slow gaps give time to the fast ones"""
    if name not in MOVES or len(solved) < 3:
        return solved
    T, hit = MOVES[name]
    du_frame = 1 / (60 * T)
    us = [k[0] for k in solved]
    c = min(range(len(us)), key=lambda i: abs(us[i] - hit / T))
    # the WEAPON's turn (arm grip and wrist bend together)
    Gs = [(hip if k[1] is None else k[1])[:3, :3] @ bend(k[4] if len(k) > 4 else (0, 0)) for k in solved]
    need = [rot_angle(Gs[i], Gs[i + 1]) / RATE * du_frame for i in range(len(us) - 1)]
    new = list(us)
    for lo, hi in ((0, c), (c, len(us) - 1)):
        idx = list(range(lo, hi))
        if not idx:
            continue
        total = us[hi] - us[lo]
        gaps = [us[i + 1] - us[i] for i in idx]
        if sum(need[i] for i in idx) > total:
            print("  %s: %.3f of turn time needed in %.3f (u %.2f-%.2f): re-pose" % (name, sum(need[i] for i in idx), total, us[lo], us[hi]))
            sc = [need[i] / sum(need[j] for j in idx) * total for i in idx]
        else:
            a, b = 0.0, 1.0  # scale the gaps by s, floor each at its need, so they sum to the total
            for _ in range(60):
                s = (a + b) / 2
                if sum(max(need[i], g * s) for i, g in zip(idx, gaps)) > total:
                    b = s
                else:
                    a = s
            sc = [max(need[i], g * a) for i, g in zip(idx, gaps)]
            sc = [x * total / sum(sc) for x in sc]
        for k, i in enumerate(idx[:-1]):
            new[i + 1] = new[i] + sc[k]
    return [(round(new[i], 4),) + tuple(solved[i][1:]) for i in range(len(solved))]
FILL_DEG = 25.0  # widest turn between two written keys


def bend(wf):
    """the wrist bend rotation (wf = (about X, about Y) deg)"""
    return ms.Rx(math.radians(wf[0])) @ ms.Ry(math.radians(wf[1]))


def flexed(hold, wf):
    """the hold with the wrist bend in front of it (weapon = grip * Rx * Ry * hold)"""
    F = np.eye(4)
    F[:3, :3] = bend(wf)
    return F @ hold


_GRIP_CACHE = {}
ARM_NEAR = ("GloveCuff", "CuffTrim", "SleeveRollLip", "SleeveRoll", "Sleeve", "FoldBand1", "FoldBand2", "SleeveSeam",
            "TacStrap", "TacBuckle", "WristCuff")


def _obb_depth(A, ha, B, hb):
    """SAT overlap depth of two boxes (3x4 [R | c], half sizes); 0 when apart"""
    ax, bx = [A[:3, i] for i in range(3)], [B[:3, i] for i in range(3)]
    d = B[:3, 3] - A[:3, 3]
    axes = ax + bx + [np.cross(u, v) for u in ax for v in bx]
    best = 9.0
    for n in axes:
        ln = np.linalg.norm(n)
        if ln < 1e-6:
            continue
        n = n / ln
        pa = sum(ha[i] * abs(n.dot(ax[i])) for i in range(3))
        pb = sum(hb[i] * abs(n.dot(bx[i])) for i in range(3))
        o = pa + pb - abs(d.dot(n))
        if o <= 0:
            return 0.0
        best = min(best, o)
    return best


def _grip_parts(weapon):
    """the weapon's parts near its Grip (melee_dump, weapon space) and the right forearm's non-hand parts (Arms kit,
    arm-grip space)"""
    if weapon in _GRIP_CACHE:
        return _GRIP_CACHE[weapon]
    wparts = []
    for line in open(os.path.join(ROOT, "tools", "anim", "melee_dump", weapon + ".txt"), encoding="utf-8"):
        f = line.rstrip("\n").split("|")
        if len(f) == 5 and f[0] != "A":
            c = list(map(float, f[3].split(",")))
            M = np.array([[c[3], c[4], c[5], c[0]], [c[6], c[7], c[8], c[1]], [c[9], c[10], c[11], c[2]], [0, 0, 0, 1.0]])
            if np.linalg.norm(M[:3, 3]) < 1.0:
                wparts.append((M, np.array(list(map(float, f[2].split(",")))) / 2))
    sys.path.insert(0, os.path.join(ROOT, "tools", "design"))
    import kits
    arm = []
    for g in kits.load("Arms"):
        if g.get("group") == "RightArm":
            for q in g["parts"]:
                if q["name"] in ARM_NEAR:
                    c = q["cf"]
                    w, x, y, z = c[6], c[3], c[4], c[5]
                    n = math.sqrt(w * w + x * x + y * y + z * z)
                    w, x, y, z = w / n, x / n, y / n, z / n
                    R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
                    M = np.eye(4)
                    M[:3, :3], M[:3, 3] = R, c[:3]
                    arm.append((M, np.array(q["size"]) / 2))
    _GRIP_CACHE[weapon] = (wparts, arm, {})
    return _GRIP_CACHE[weapon]


def grip_ok(weapon, hold, wf):
    """no weapon part near the grip cuts into the right cuff / sleeve under this wrist bend (the bend turns wide parts,
    a tsuba or a handle wrap, into the wrist: review 2026-11-28)"""
    wparts, arm, memo = _grip_parts(weapon)
    if wf in memo:
        return memo[wf]
    F = np.eye(4)
    F[:3, :3] = bend(wf)
    worst = 0.0
    for M, h in wparts:
        Wm = F @ hold @ M
        for A, ha in arm:
            if np.linalg.norm(Wm[:3, 3] - A[:3, 3]) < 1.2:
                worst = max(worst, _obb_depth(A, ha, Wm, h))
    memo[wf] = worst < GRIP_CLEAR
    return memo[wf]


def butt_ok(hold, wf):
    butt = bend(wf) @ hold[:3, :3] @ np.array([0, 0, 1.0])
    return math.degrees(math.acos(max(-1.0, min(1.0, butt.dot(-FORE_G))))) >= BUTT_MIN


def settle(R, hold):
    """an in-between (fill / split) frame: tilt the haft into the TIP_FLOOR-TIP_CEIL band about the fist, then roll it
    about the haft the least that brings the forearm up from below the screen (FORE_UP), as melee_gate checks"""
    h = R @ hold[:3, :3] @ np.array([0, 0, -1.0])
    tz = min(max(-h[2], TIP_FLOOR), TIP_CEIL)
    if abs(tz + h[2]) > 1e-4:
        xy = np.array([h[0], h[1], 0.0])
        want = xy / max(np.linalg.norm(xy), 1e-6) * math.sqrt(1 - tz ** 2) + np.array([0, 0, -tz])
        R = _align(h, want) @ R
        h = R @ hold[:3, :3] @ np.array([0, 0, -1.0])
    if (R @ FORE_G)[1] < FORE_UP:
        best = None
        for deg in sorted(range(-90, 91, 3), key=abs):
            t = math.radians(deg)
            Kx = np.array([[0, -h[2], h[1]], [h[2], 0, -h[0]], [-h[1], h[0], 0]])
            Rr = (np.eye(3) + math.sin(t) * Kx + (1 - math.cos(t)) * Kx @ Kx) @ R
            y = (Rr @ FORE_G)[1]
            if y >= FORE_UP:
                return Rr
            if best is None or y > best[0]:
                best = (y, Rr)
        R = best[1]
    return R


def rot_angle(A, B):
    return math.degrees(math.acos(max(-1.0, min(1.0, (np.trace(A.T @ B) - 1) / 2))))


def slerp(A, B, t):
    R = A.T @ B
    ang = math.acos(max(-1.0, min(1.0, (np.trace(R) - 1) / 2)))
    if ang < 1e-6:
        return A.copy()
    if math.pi - ang < 1e-4:  # 180 deg: axis from the symmetric part
        w, v = np.linalg.eigh((R + R.T) / 2)
        ax = v[:, np.argmax(w)]
    else:
        ax = np.array([R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]]) / (2 * math.sin(ang))
    a = ang * t
    Kx = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]])
    return A @ (np.eye(3) + math.sin(a) * Kx + (1 - math.cos(a)) * Kx @ Kx)


def fore_turn(A, B, t):
    """A -> B (arm grips, camera space) for a fast flip copied from a video: the forearm swings the short way from one
    direction to the other while the hand turns ABOUT it (the wrist's roll, as a real flip of the claw), both evenly:
    an even turn every frame, the forearm still rising from below throughout (a plain slerp swung the haft through the
    lens, and the in-between's settle then re-rolled it all in one frame)"""
    R = B @ A.T
    f = A @ FORE_G
    f = f / np.linalg.norm(f)
    w = math.sqrt(max(0.0, 1 + np.trace(R))) / 2
    if w > 1e-6:
        v = np.array([R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]]) / (4 * w)
    else:  # 180 deg: the axis from the symmetric part
        ev, vec = np.linalg.eigh((R + np.eye(3)) / 2)
        v = vec[:, np.argmax(ev)]
    th = 2 * math.atan2(v.dot(f), w)
    th = (th + math.pi) % (2 * math.pi) - math.pi
    def about(ax, a):
        Kx = np.array([[0, -ax[2], ax[1]], [ax[2], 0, -ax[0]], [-ax[1], ax[0], 0]])
        return np.eye(3) + math.sin(a) * Kx + (1 - math.cos(a)) * Kx @ Kx
    Sw = R @ about(f, th).T
    return slerp(np.eye(3), Sw, t) @ about(f, th * t) @ A


def rotate_about(v, axis, deg):
    a = ms.unit(axis)
    t = math.radians(deg)
    return v * math.cos(t) + np.cross(a, v) * math.sin(t) + a * a.dot(v) * (1 - math.cos(t))


NO_FOREARM = False  # (set per weapon in solve: an R6 arm hung from the shoulder, Viewmodel R6_SHOULDER, is never wrong)


def forearm_cost(Grot, fist):
    if NO_FOREARM:
        return 0.0
    """the right forearm runs forward INTO the scene from off the bottom right (like every DI2 frame): elbow =
    fist - 0.85 * dir. Penalised: an elbow close to the eye (the sleeve fills the screen), above the fist, or a forearm
    pointing back at the camera."""
    d = Grot @ FORE_G
    elbow = fist - d * 0.85
    c = 0.6 * (1 - d.dot(ms.unit(np.array([-0.3, 0.35, -0.88]))))
    c += 4 * max(0.0, 0.75 - (-elbow[2]))  # elbow nearer the eye than 0.75: the sleeve fills the screen
    c += 4 * max(0.0, elbow[1] - fist[1])  # elbow above the fist (the sleeve slab over the crosshair, review 2026-11-28)
    c += 6 * max(0.0, d[2])  # pointing back at the camera (the long melee sleeve then runs off INTO the scene)
    c += 4 * max(0.0, 0.35 - d[1])  # the arm rises from below the screen: a level forearm sends its sleeve back past the eye
    # never end-on into the lens with its near end in view (melee_gate: axis . look <= 0.7 unless it rises from below)
    if elbow[2] < -0.05 and m2.screen(elbow)[1] < 1.05:
        c += 16 * max(0.0, -d[2] - 0.58)
    # the melee sleeve's far end (Viewmodel SLEEVE_RIGHT past the elbow) must be off the screen, never a cut-off box
    end = fist - d * (0.85 + 2.4)
    if end[2] < -0.05:
        sx, sy = abs(end[0] / -end[2]) / (m2.TAN_V * m2.ASPECT), abs(end[1] / -end[2]) / m2.TAN_V
        c += 8 * max(0.0, 1.12 - max(sx, sy))  # (melee_gate: the end must clear the frame by 5 %)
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
    global FORE_G, NO_FOREARM
    NO_FOREARM = weapon == "Hawk"  # its R6 arm runs from the fist to the shoulder (Viewmodel R6_SHOULDER), whatever the roll
    if weapon == "Knife":  # the plain knife's R6 block arm (Viewmodel FORE_GRIP, user 2026-12-01), not the posed forearm
        FORE_G = ms.unit(np.array([float(v) for v in re.search(r"local FORE_GRIP = Vector3\.new\(([^)]*)\)", VM).group(1).split(",")]))
    clip = json.load(open(os.path.join(ROOT, "tools", "anim", "melee_clips", weapon + ".json"), encoding="utf-8"))
    hip = cf(table_expr("HIP", weapon))
    hold = cf(table_expr("HOLD", weapon) or "")
    Hrot_inv = hold[:3, :3].T
    rest_G = hip  # the arm grip at rest (K = identity)
    rest_W = hip[:3, :3] @ hold[:3, :3]
    rest_fist = hip[:3, 3]
    rest_axis = rest_W @ np.array([0, 0, -1.0])
    rest_depth = -hip[2, 3]
    out = {}
    report = []
    import melee_2d as m2
    # a key's "r2" (the ring's screen spot, e.g. the Karambit's finger ring read off a video): the roll about the haft is
    # picked so the handle (grip -> ring) points the same way on screen (RING_W per 180 deg off)
    ring = next((np.array(list(map(float, l.split("|")[2].split(",")))) for l in open(os.path.join(ROOT, "tools", "anim", "melee_dump", weapon + ".txt"), encoding="utf-8") if l.startswith("A|Ring|")), None)

    def ring_cost(k, Grot, fist, wf):
        if "r2" not in k or ring is None:
            return 0.0
        rp = fist + Grot @ (flexed(hold, wf) @ np.array([*ring, 1.0]))[:3]
        if rp[2] > -0.05:
            return RING_W
        g, r = m2.screen(fist), m2.screen(rp)
        a = math.atan2(r[1] - g[1], (r[0] - g[0]) * m2.ASPECT)
        b = math.atan2(k["r2"][1] - k["g2"][1], (k["r2"][0] - k["g2"][0]) * m2.ASPECT)
        return RING_W * abs((a - b + math.pi) % (2 * math.pi) - math.pi) / math.pi
    L2d = float(np.linalg.norm((hold @ np.array([*m2.HEAD[weapon], 1.0]))[:3]))  # fist -> tip, arm-grip space
    for name, mv in clip["moves"].items():
        keys = mv["keys"]
        # a landmark-interpolated, fully solved key between every two posed keys (forearm cost + roll continuity at the
        # midpoint too, instead of only a slerped in-between): the arm keeps rising from below through fast sweeps
        dense = []
        for i, k in enumerate(keys):
            # (a move keyed on every video frame, "noMid", takes the shortest turn between its frames instead: the slerp fill)
            if i and "g2" in k and "g2" in keys[i - 1] and k["u"] - keys[i - 1]["u"] > 0.03 and not mv.get("noMid"):
                a, b = keys[i - 1], k
                mid = {"u": round((a["u"] + b["u"]) / 2, 4), "note": "", "mid": True,
                       "g2": [(a["g2"][j] + b["g2"][j]) / 2 for j in (0, 1)], "t2": [(a["t2"][j] + b["t2"][j]) / 2 for j in (0, 1)],
                       "rollRange": max(a.get("rollRange", 45), b.get("rollRange", 45))}
                if "td" in a and "td" in b:
                    mid["td"] = (a["td"] + b["td"]) / 2
                if "roll" in a or "roll" in b:  # a held, turned pose (the karambit inspect's look) keeps its turn between keys,
                    mid["roll"] = (a.get("roll", 0) + b.get("roll", 0)) / 2  # and eases into / out of it (no forearm flip)
                # the left hand keeps the earlier key's slide to the midpoint: it lets go only after contact, between
                # the midpoint and the key that drops it (review 2026-11-29: it left the katana before the cut landed)
                if a.get("leftDrop"):
                    mid["leftDrop"] = list(a["leftDrop"])
                dense.append(mid)
            dense.append(k)
        keys = dense
        # 2D landmark keys (review E18): "g2" / "t2" = grip / tip as screen fractions on the key's reference frame,
        # "td" = tip . look (default 0.3); solved to a camera-space fist + aim point at the weapon's real length
        for k in keys:
            if "g2" in k:
                # the depth (tip . look) is free within 0.1-0.45 unless the key fixes "td": the landmarks match at any
                # depth, so take the one whose best roll leaves the right forearm smallest / most natural
                best = None
                tds = [k["td"]] if "td" in k else [x / 20 for x in range(2, 10)]  # 0.10-0.45: deeper foreshortens the head to a stub (review E17)
                # the hand stays at the rest's distance (+-DEPTH_BAND): a key whose landmarks would push it far out (a
                # small, receding weapon, review 2026-11-28) or in close is stretched / shrunk on screen along its own
                # line from the grip instead, so a follow-through runs on off the screen edge at full size
                g2, t2 = np.array(k["g2"], float), np.array(k["t2"], float)
                # the wrist bend (wf, about the fist's X) is searched too: it lets an edge lead a sideways cut while
                # the forearm still rises from below (a straight wrist is preferred)
                flexes = [tuple(k["wf"])] if "wf" in k else (NO_BEND if weapon in DETAILED or weapon == "Knife" else [f for f in FLEXES if butt_ok(hold, f) and grip_ok(weapon, hold, f)])
                for sc in SCALES:
                    t2s = g2 + (t2 - g2) * sc
                    for td in tds:
                        sol = m2.solve2d(list(g2), list(t2s), L2d, td)
                        if sol is None:
                            continue
                        fist, tipp = sol
                        a = ms.unit(tipp - fist)
                        Kx = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
                        ratio = -fist[2] / rest_depth
                        c0 = 20 * max(0.0, abs(math.log(ratio)) - math.log(1 + DEPTH_BAND)) + 0.5 * abs(math.log(sc))
                        c0 += 2.0 * td  # side-on reads at full length (E21); deeper only when the arm needs it
                        for wf in flexes:
                            h = bend(wf) @ (hold @ np.array([*m2.HEAD[weapon], 1.0]))[:3]
                            R0 = _align(h, tipp - fist)
                            c = c0 + FLEX_COST * (abs(wf[0]) + abs(wf[1])) + min(
                                forearm_cost((np.eye(3) + math.sin(t) * Kx + (1 - math.cos(t)) * Kx @ Kx) @ R0, fist)
                                for t in np.radians(np.arange(0, 360, 10)))
                            if best is None or c < best[0]:
                                best = (c, td, sol, wf)
                if best is None:
                    raise SystemExit("%s %s u %g: no 2D solution" % (weapon, name, k["u"]))
                k["td_used"], k["wf_used"] = best[1], best[3]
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
        prevWF = (0.0, 0.0)
        prevW = rest_W  # roll continuity (review 2026-11-28: independent rolls flipped the blade 100+ deg between keys)
        solved = []  # (u, G 4x4 or None for a rest key, note, left slide)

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
                solved.append((k["u"], None, k.get("note", "rest"), None, (0.0, 0.0)))
                prevW, prevWF = rest_W, (0.0, 0.0)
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
            flexes = [tuple(k["wf"])] if "wf" in k else (NO_BEND if weapon in DETAILED or weapon == "Knife" else [f for f in FLEXES if butt_ok(hold, f) and grip_ok(weapon, hold, f)])
            for r0 in rolls:
                fr = rotate_about(edge0, axis, lead + k.get("roll", 0) + r0)
                W = frame(axis, fr)
                cw = abs(r0) / 150 + CONT * rot_angle(prevW, W) / 180
                for wf in flexes:  # the wrist bend: the same weapon pose from a better arm (edge-led sideways cuts)
                    Grot = W @ (bend(wf) @ hold[:3, :3]).T
                    c = cw + forearm_cost(Grot, fist) + ring_cost(k, Grot, fist, wf) + FLEX_COST * (abs(wf[0]) + abs(wf[1])) + 0.004 * (abs(wf[0] - prevWF[0]) + abs(wf[1] - prevWF[1]))
                    if best is None or c < best[0]:
                        best = (c, lead + r0, Grot, W, wf)
            _, r0, Grot, W, wf = best
            k["wf_used"] = wf
            prevW, prevWF = W, wf
            G = np.eye(4)
            G[:3, :3], G[:3, 3] = Grot, fist
            tipdot = float(-(W @ np.array([0, 0, -1.0]))[2])
            ls = k.get("leftShift")
            if "leftDrop" in k:  # camera-space slide of the left fist (off the grip, down out of view) -> grip space
                ls = [float(v) for v in k["leftDrop"]]  # camera space (Viewmodel applies it in camera space)
            solved.append((k["u"], G, k.get("note", ""), ls, tuple(k.get("wf_used", (0, 0)))))
            report.append((name, k["u"], k.get("note", ""), round(tipdot, 2), "roll %+d" % r0,
                           "forearm %s depth x%.2f wrist %s" % (np.round(Grot @ FORE_G, 2), -fist[2] / rest_depth, tuple(k.get("wf_used", (0, 0))))))
        # the sampler blends the XYZ angles component-wise, which strays far off the shortest turn between keys that are
        # far apart: fill every gap wider than FILL_DEG with keys ON the shortest turn (slerp; fist + left slide linear)
        full = []
        for i, (u, G, note, ls, wf) in enumerate(solved):
            if i:
                u0, G0, _, ls0, wf0 = solved[i - 1]
                A, B = (hip if G0 is None else G0), (hip if G is None else G)
                n = int(math.ceil(rot_angle(A[:3, :3] @ bend(wf0), B[:3, :3] @ bend(wf)) / FILL_DEG)) - 1
                # a video move (noMid): a one-frame gap is the wrist's even roll (fore_turn); a longer gap takes whichever
                # of the roll, the plain slerp and the settled slerp keeps the tip in band with the evenest turn (a settle can re-roll one
                # in-between all at once: a pop)
                # "easeEnd": the last gap (into the rest) eases out: the pose follows smoothstep in time, at least 10
                # in-betweens, so it settles into the exact rest with no step (karambit inspect, user 2026-11-30)
                eased = mv.get("easeEnd") and i == len(solved) - 1
                if eased:
                    n = max(n, 10)
                ts = [j / (n + 1) for j in range(1, n + 1)]
                ps = [t * t * (3 - 2 * t) for t in ts] if eased else ts  # the pose's fraction at each in-between
                wms = [(wf0[0] + (wf[0] - wf0[0]) * t, wf0[1] + (wf[1] - wf0[1]) * t) for t in ps]
                roll = [fore_turn(A[:3, :3], B[:3, :3], t) for t in ps]
                if mv.get("noMid") and (u - u0) * mv.get("time", 1) <= 0.04 and not mv.get("bestFill"):
                    rots = roll
                else:
                    rots = [settle(slerp(A[:3, :3], B[:3, :3], t), flexed(hold, w)) for t, w in zip(ps, wms)]
                    if mv.get("noMid") and n > 0:  # (n is -1 on a gap with no turn at all)
                        def score(Rs):
                            seq = [A[:3, :3]] + Rs + [B[:3, :3]]
                            steps = [rot_angle(seq[k], seq[k + 1]) for k in range(len(seq) - 1)]
                            tips = [-(R @ flexed(hold, w)[:3, :3] @ np.array([0, 0, -1.0]))[2] for R, w in zip(Rs, wms)]
                            return 10 * max(0.0, max(tips) - 0.5) + max(steps) / max(1e-6, sum(steps) / len(steps))
                        plain = [slerp(A[:3, :3], B[:3, :3], t) for t in ps]
                        rots = min((rots, roll, plain), key=score)
                for j, (t, pt, wm, R) in enumerate(zip(ts, ps, wms, rots)):
                    Gm = np.eye(4)
                    Gm[:3, :3] = R
                    Gm[:3, 3] = A[:3, 3] + (B[:3, 3] - A[:3, 3]) * pt
                    la, lb = np.array(ls0 or [0, 0, 0], float), np.array(ls or [0, 0, 0], float)
                    lm = la + (lb - la) * pt
                    full.append((u0 + (u - u0) * t, Gm, "", list(lm) if (ls0 or ls) else None, wm))
            full.append((u, G, note, ls, wf))
        if not mv.get("keepTime"):  # (a move copied frame by frame from a video keeps the video's timing)
            full = retime(name, full, hip)  # after the fill: time follows the turn actually written
        # Euler form per key: the sampler blends the XYZ angles component-wise, so of each key's equivalent forms
        # (the two XYZ solutions, each angle +-360) take the path with the least total angle change from rest to rest
        # (a greedy pick left the Hawk hook's recovery at (166, -171, -165) next to the rest's (0, 0, 0): a spin).
        # Near gimbal lock (Y ~ +-90) a small turn needs big angle changes and the blend wanders off the shortest turn:
        # check each gap's blended midpoint against the slerp midpoint and split the gap until they agree.
        def Kof(G):
            return np.eye(4) if G is None else np.linalg.inv(ELBOW) @ np.linalg.inv(hip) @ G @ ELBOW

        def forms(G):
            if G is None:
                return [np.zeros(3)]
            e = np.array(ms.euler_xyz(Kof(G)[:3, :3]))
            alt = np.array([e[0] + 180, 180 - e[1], e[2] + 180])
            cs = []
            for base in (e, alt):
                base = ((base + 180) % 360) - 180
                for dx in (-360, 0, 360):
                    for dy in (-360, 0, 360):
                        for dz in (-360, 0, 360):
                            cs.append(base + np.array([dx, dy, dz]))
            return cs

        def eul(e):
            return ms.Rx(math.radians(e[0])) @ ms.Ry(math.radians(e[1])) @ ms.Rz(math.radians(e[2]))

        for _ in range(8):
            cands = [forms(G) for (_, G, _, _, _) in full]
            cost, back = [np.zeros(len(cands[0]))], [None]
            for i in range(1, len(cands)):
                D = np.array([[np.abs(c - d).sum() for d in cands[i - 1]] for c in cands[i]]) + cost[-1][None, :]
                back.append(D.argmin(1))
                cost.append(D.min(1) + np.array([0.02 * np.abs(c).sum() for c in cands[i]]))
            pick = [int(np.argmin(cost[-1]))]
            for i in range(len(cands) - 1, 0, -1):
                pick.append(int(back[i][pick[-1]]))
            pick.reverse()
            chosen = [cs[j] for cs, j in zip(cands, pick)]
            split = []
            for i in range(1, len(full)):
                Ka, Kb = Kof(full[i - 1][1]), Kof(full[i][1])
                mid_true = slerp(Ka[:3, :3], Kb[:3, :3], 0.5)
                mid_blend = eul((chosen[i - 1] + chosen[i]) / 2)
                if rot_angle(mid_true, mid_blend) > 5 and full[i][0] - full[i - 1][0] > (0.001 if mv.get("noMid") else 0.004):
                    split.append(i)
            if not split:
                break
            for i in reversed(split):
                (u0, G0, _, l0, w0), (u1, G1, _, l1, w1) = full[i - 1], full[i]
                A, B = (hip if G0 is None else G0), (hip if G1 is None else G1)
                Gm = np.eye(4)
                Gm[:3, 3] = (A[:3, 3] + B[:3, 3]) / 2
                wm = ((w0[0] + w1[0]) / 2, (w0[1] + w1[1]) / 2)
                # (a video move's in-betweens are already close and even: the plain slerp, no settle re-roll)
                Gm[:3, :3] = slerp(A[:3, :3], B[:3, :3], 0.5) if mv.get("noMid") else settle(slerp(A[:3, :3], B[:3, :3], 0.5), flexed(hold, wm))
                lm = None if not (l0 or l1) else list((np.array(l0 or [0, 0, 0], float) + np.array(l1 or [0, 0, 0], float)) / 2)
                full.insert(i, ((u0 + u1) / 2, Gm, "", lm, wm))
        for (u, G, note, ls, wf), e in zip(full, chosen):
            if G is None:
                lines.append((u, [0, 0, 0], [0, 0, 0], note or "rest", None, (0.0, 0.0)))
                continue
            lines.append((round(u, 4), list(Kof(G)[:3, 3]), list(e), note, ls, wf))
        out[name] = (mv, lines)
    if write:
        mm = open(MM_PATH, encoding="utf-8").read()
        only = next((a.split("=", 1)[1].split(",") for a in sys.argv if a.startswith("--only=")), None)
        for name, (mv, lines) in out.items():
            if only and name not in only:
                continue  # (--only=Move[,Move]: write just these, the clip's other moves stay as they are)
            body = ["MeleeMoves.%s = { -- authored in camera space (tools/anim/melee_clips/%s.json, melee_author.py)%s" % (
                name, weapon, (": " + mv["ref"]) if mv.get("ref") else "")]
            for u, p, r, note, ls, wf in lines:
                # tw 0, then the left fist's camera-space slide, then the wrist bend
                bent = abs(wf[0]) > 0.05 or abs(wf[1]) > 0.05
                extra = ", 0, %.3f, %.3f, %.3f" % tuple(ls or [0, 0, 0]) if (ls or bent) else ""
                if bent:
                    extra += ", %.1f, %.1f" % tuple(wf)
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
