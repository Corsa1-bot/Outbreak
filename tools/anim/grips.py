"""Lane B: custom closed right-hand grips for the melees on the detailed hand (user 2026-11-30: "fingers are sticking out
it should just have a 'grip' feel ... create custom grips for each so it fits nicely").
The posed pistol hand runs its index finger and thumb straight forward (trigger finger, thumb along the frame). Here, per
weapon, the index, middle and ring fingers become bars wrapped round THAT handle (at its radius, on the handle's
line through the fist: Viewmodel HOLD Rx), and the thumb lies across the front of the fingers: a closed fist. The
Karambit's index finger goes through its ring instead.
python tools/anim/grips.py  -> tools/anim/grips.json (kit space, for melee.py) and the GRIPS table in Viewmodel.luau
(palm space: the runtime places each finger off the Palm part, so the RightGrip attachment's own turn doesn't matter)."""
import os, re, json, math
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
VM = os.path.join(ROOT, "src", "client", "Combat", "Viewmodel.luau")

FINGER = (0.15, 0.04, 0.045)  # kit MiddleFinger / RingFinger (along X across the front, width, depth)
THUMB = (0.11, 0.035, 0.032)
GAP = 0.004
# weapon: HOLD Rx (deg: the handle's line through the fist), handle radius at the fist, finger slots along the handle
# (s: + toward the top of the fist), and an optional ring slot for the index finger (s, through the handle's axis)
SPEC = {
    "Knife": {"rx": 55, "r": 0.046, "thick": 1.45, "s": [0.018, -0.024, -0.066], "thumb_s": -0.003, "pinky_s": -0.108},  # the plain knife (user 2026-11-30: a simple grip, no loose fingers)
    "Firebreak": {"rx": 90, "r": 0.053, "s": [0.018, -0.024, -0.066], "thumb_s": -0.003, "pinky_s": -0.108},
    "Hawk": {"rx": 75, "r": 0.06, "s": [0.018, -0.024, -0.066], "thumb_s": -0.003, "pinky_s": -0.108},
    "Karambit": {"rx": -80, "r": 0.04, "s": [None, 0.005, -0.056], "thumb_s": -0.02, "ring_s": 0.103, "ring_f": 0.032, "pinky_s": -0.114, "hx": 0.031},  # Claude Design model (0629e5e): fingers in the three grooves, the ring 0.032 in front of the axis
}
PALM = (np.array([0.065, -0.018, 0.01]), (-0.13, 0.0, 0.0, 0.992))  # kit Palm cf (position, quaternion x y z w)


def quat(q):
    x, y, z, w = q
    n = math.sqrt(x * x + y * y + z * z + w * w)
    x, y, z, w = x / n, y / n, z / n, w / n
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def cf(R, p):
    M = np.eye(4)
    M[:3, :3], M[:3, 3] = R, p
    return M


def grip(spec):
    t = math.radians(spec["rx"])
    a = np.array([0.0, -math.sin(t), math.cos(t)])  # the handle's line in grip space (Viewmodel HOLD Rx * weapon z)
    if a[1] < 0:
        a = -a  # "up" the fist
    f = np.array([0.0, a[2], -a[1]])  # in front of the handle (-z side), square to it
    x = np.array([1.0, 0, 0])
    R = np.column_stack([x, a, np.cross(x, a)])
    r = spec["r"]
    k = spec.get("thick", 1.0)  # a fuller fist (the plain knife, user 2026-11-30: "the grip needs to be a bit thicker")
    fd = FINGER[2] * k  # finger block depth
    d = r + fd / 2 + GAP  # finger block centre, in front of the handle
    out = {}
    fold = lambda M: (M, (0.02, 0.02, 0.02))  # a part folded away inside the block it belongs to
    slots = [v for v in spec["s"] if v is not None] + ([spec["pinky_s"]] if "pinky_s" in spec else [])
    lo, hi = min(slots) - FINGER[1] / 2, max(slots) + FINGER[1] / 2
    mid, span = (lo + hi) / 2, hi - lo
    # the wrapped fingers: ONE block across the front, from the palm side to the handle's far side (separate bars seen
    # from the thumb side read as fingers sticking out); their tips ONE block curling back round the far side
    x0, x1 = -(r + 0.012 * k), r + 0.03 * k
    block = cf(R, (x0 + x1) / 2 * x + mid * a + d * f)
    out["MiddleFinger"] = (block, (x1 - x0, span, fd))
    tips = cf(R, (x0 + 0.015 * k) * x + mid * a + (d / 2) * f)
    out["MiddleTip"] = (tips, (0.03 * k, span, d + fd / 2))
    for n in ("RingFinger", "PinkyFinger"):
        out[n] = fold(block)
    for n in ("RingTip", "PinkyTip"):
        out[n] = fold(tips)
    # the palm, the back of the hand and its seam on the near (+x) side of the handle; the heel behind it; the web on top
    pal = mid + 0.01
    hx = spec.get("hx", r)  # the handle's half thickness toward the palm (a flat handle: the Karambit's scales 0.031)
    out["Palm"] = (cf(R, (hx + 0.002 + 0.02 * k) * x + pal * a), (0.04 * k, max(0.2, span + 0.06), 0.13 * k))
    out["BackOfHand"] = (cf(R, (hx + 0.002 + 0.04 * k + 0.015 * k) * x + pal * a), (0.03 * k, max(0.17, span + 0.03), 0.11 * k))
    out["BackSeam"] = (cf(R, (hx + 0.002 + 0.07 * k) * x + pal * a), (0.006, max(0.15, span), 0.01))
    out["KnucklePad"] = (cf(R, (hx + 0.045 * k) * x + mid * a + 0.7 * d * f), (0.035 * k, span, 0.04 * k))
    out["Heel"] = (cf(R, 0.01 * x + pal * a - (r + 0.02 * k) * f), (2 * r + 0.03 * k, max(0.12, span), 0.04 * k))
    out["Web"] = (cf(R, 0.01 * x + (hi + 0.025) * a), (0.09, 0.04, 0.05))
    if "ring_s" in spec:  # the Karambit: the index finger through the ring, on the handle's axis
        # thick and long enough to fill the ring's hole and stand out of both sides of it: the finger reads as THROUGH
        # the ring (user 2026-11-30: "have the hand kind of in the knife so its not just floating")
        out["IndexFinger"] = (cf(R, -0.01 * x + spec["ring_s"] * a + spec.get("ring_f", 0) * f), (2 * r + 0.1, 0.044, 0.044))
        out["Web"] = (cf(R, 0.01 * x + (hi + 0.02) * a - 0.02 * f), (0.07, 0.03, 0.04))
    else:
        out["IndexFinger"] = fold(block)
    # the knuckle and the thumb's root tucked into the fist; the thumb across the front of the fingers (a closed fist)
    out["IndexBase"] = fold(block)
    thumb = cf(R, 0.005 * x + spec["thumb_s"] * a + (d + fd / 2) * f)  # half sunk in the fingers' front: one fist
    out["Thumb"] = (thumb, (2 * r, THUMB[1] * k, THUMB[2] * k))  # inside the fist's width: no end standing off its side
    out["ThumbBase"] = fold(thumb)
    return out


FORE = np.array([-0.166, 0.412, -0.726])  # the right forearm, sleeve -> grip (grip space; melee_author FORE_G)
CUFF_Z = 0.139  # the glove cuff's front end, behind the grip along the forearm


def fist_frame():
    """the straight hand's frame (user 2026-11-30: "a simple hand ... without this weird bend in the joint so its
    straight"): z back along the forearm (to the wrist, as the kit Palm's z), x the back of the hand (the kit Palm's x
    square to the forearm), y = z x x the knuckle line"""
    z = -FORE / np.linalg.norm(FORE)
    x = np.array([1.0, 0, 0]) - z[0] * z
    x /= np.linalg.norm(x)
    return np.column_stack([x, np.cross(z, x), z])


def fist(spec):
    """the simple closed fist, straight in line with the forearm (no wrist bend whatever the handle's angle): one
    solid fist from the glove cuff to past the grip, holding the handle INSIDE it (the handle passes through: no gap
    on any frame), a plate on the back of the hand, the knuckle ridge, the curled fingers' band and the thumb across
    them; the Karambit keeps its index finger through the ring"""
    Rf = fist_frame()
    at = lambda x, y, z: Rf @ np.array([x, y, z])
    hx, hy, back, front = 0.078, 0.092, CUFF_Z, -0.08  # half thickness / knuckle half width / wrist end / knuckle end
    cx, cy, cz, hz = 0.006, -0.012, (back + front) / 2, (back - front) / 2  # (the cuff's axis sits 0.017, -0.033 off)
    out = {}
    body = cf(Rf, at(cx, cy, cz))
    out["Palm"] = (body, (2 * hx, 2 * hy, 2 * hz))
    out["BackOfHand"] = (cf(Rf, at(cx + hx + 0.006, cy, cz + 0.01)), (0.014, 2 * hy - 0.03, 2 * hz - 0.05))
    out["BackSeam"] = (cf(Rf, at(cx + hx + 0.014, cy, cz + 0.01)), (0.006, 2 * hy - 0.06, 0.01))
    out["KnucklePad"] = (cf(Rf, at(cx + hx - 0.025, cy, front - 0.004)), (0.05, 2 * hy - 0.01, 0.026))
    out["MiddleFinger"] = (cf(Rf, at(cx - hx - 0.005, cy - 0.006, front + 0.045)), (0.016, 2 * hy - 0.02, 0.085))
    out["Thumb"] = (cf(Rf, at(cx - hx - 0.012, cy + hy - 0.03, front + 0.06)), (0.026, 0.036, 0.1))
    for n in ("RingFinger", "PinkyFinger", "MiddleTip", "RingTip", "PinkyTip", "Heel", "Web", "IndexBase", "ThumbBase", "IndexFinger"):
        out[n] = (body, (0.02, 0.02, 0.02))  # folded away inside the fist
    if "ring_s" in spec:  # the Karambit: the index finger through the ring (and the web up to it)
        old = grip(spec)
        out["IndexFinger"], out["Web"] = old["IndexFinger"], old["Web"]
    return out


def open_grip(spec):
    """the inspect's open hand (Karambit ring spin): the index finger stays through the ring as the axle; the fist's
    bulk eases off toward the back of the hand, out of the plane the knife flips in"""
    out = fist(spec)
    Rf = fist_frame()
    for n in ("Palm", "BackOfHand", "BackSeam", "KnucklePad", "MiddleFinger", "Thumb"):
        M, sz = out[n]
        M = M.copy()
        M[:3, 3] = M[:3, 3] + Rf[:, 0] * 0.05
        out[n] = (M, sz)
    return out


def main():
    data = {w: {n: {"cf": [float(v) for v in list(M[:3, 3]) + list(M[:3, :3].flatten())], "size": list(sz)}
                for n, (M, sz) in fist(s).items()} for w, s in SPEC.items()}
    data["KarambitOpen"] = {n: {"cf": [float(v) for v in list(M[:3, 3]) + list(M[:3, :3].flatten())], "size": list(sz)}
                            for n, (M, sz) in open_grip(SPEC["Karambit"]).items()}
    json.dump(data, open(os.path.join(ROOT, "tools", "anim", "grips.json"), "w"), indent=1)
    P = cf(quat(PALM[1]), PALM[0])
    Pi = np.linalg.inv(P)
    lines = ["local GRIPS = { -- tools/anim/grips.py (generated): per melee, the closed right-hand grip's finger boxes in Palm space"]
    for w, parts in data.items():
        lines.append("\t%s = {" % w)
        for n, v in parts.items():
            M = np.eye(4)
            M[:3, 3] = v["cf"][:3]
            M[:3, :3] = np.array(v["cf"][3:]).reshape(3, 3)
            L = Pi @ M
            comps = list(L[:3, 3]) + list(L[:3, :3].flatten())
            lines.append("\t\t%s = { cf = CFrame.new(%s), size = Vector3.new(%s) }," % (
                n, ", ".join("%.4f" % c for c in comps), ", ".join("%.3f" % c for c in v["size"])))
        lines.append("\t},")
    lines.append("}")
    s = open(VM, encoding="utf-8").read()
    block = "\n".join(lines)
    if "local GRIPS = {" in s:
        s = re.sub(r"local GRIPS = \{.*?\n\}", lambda m: block, s, count=1, flags=re.S)
    else:
        s = s.replace("local HAND_SCALE = ", block + "\nlocal HAND_SCALE = ", 1)
    open(VM, "w", encoding="utf-8", newline="\n").write(s)
    print("grips:", ", ".join("%s %d parts" % (w, len(p)) for w, p in data.items()))


if __name__ == "__main__":
    main()
