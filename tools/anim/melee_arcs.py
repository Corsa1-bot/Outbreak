"""Melee swings from a physical arc model (user 2026-12-01: the Hawk / Firebreak swing sets "bad, angles dont make sense,
remake it in blender"). Writes the keys of the named moves into tools/anim/melee_clips/<Weapon>.json; then
melee_author.py solves them and melee.py renders them (the Blender review), as for every melee clip.

The model, in CAMERA space (studs, -Z ahead, +X right, +Y up):
- the arm turns about a pivot P (the right shoulder for a one-hander, the chest for a two-hander) in ONE swing plane;
  the fist sits at P + r * d(theta), d = the plane's direction at angle theta, r = the arm's reach (bent on the wind-up,
  out straight at contact)
- the haft points out along the arm (radially), turned in the plane by the wrist: phi < 0 trails behind the travel
  (wind-up, the drive), phi > 0 snaps past after contact
- the edge ("face") always faces the strike's travel (the plane's tangent at that point, one fixed sense for the whole
  move, so the weapon never rolls over)
- contact: theta where the head (fist + haft * head length) lies on the crosshair ray
Each move = rest -> keys (theta in degrees from contact, r, phi, u) -> rest; noMid + keepTime + autoRoll off.
  python tools/anim/melee_arcs.py <Weapon>"""
import sys, os, json, math
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import melee_2d as m2


def unit(v):
    v = np.array(v, float)
    return v / np.linalg.norm(v)


def rot(v, axis, deg):  # Rodrigues
    a = unit(axis)
    t = math.radians(deg)
    return v * math.cos(t) + np.cross(a, v) * math.sin(t) + a * a.dot(v) * (1 - math.cos(t))


# per weapon: the pivot and the moves. wind = the direction (from P) the head is cocked toward at wind-up; the plane runs
# through it and the contact direction. keys: (u, theta in % of the wind-up -> contact arc, measured from contact
# (-100 = cocked at the wind-up direction, + = carried on past contact), r, phi deg, note), or ("abs", u, fist, haft
# direction, note) for a key off the plane (the recovery coming back up from below the screen on the right).
SPEC = {
    "Hawk": {
        "pivot": (0.5, -0.8, -0.3),  # a forward elbow-ish pivot: the arc happens in front of the camera, in view
        "moves": {
            # a one-handed chop: cocked high at the upper right, down through the crosshair, on down-left off screen
            "HawkChop": {"time": 0.9, "hit": 0.22, "wind": (0.12, 0.95, -0.3), "rc": 0.55, "keys": [
                (0.09, -60, 0.45, -10, "the elbow lifts, the head tips back"),
                (0.16, -95, 0.36, -20, "wind-up: cocked high, the fist kept in view at the right (user 2026-12-01: arm residue)"),
                (0.2, -70, 0.47, -16, "the drive starts: the elbow leads"),
                (0.225, -35, 0.52, -10, "the head still behind"),
                (0.245, 0, 0.55, 0, "contact: the head through the crosshair, arm out"),
                (0.285, 50, 0.55, 15, "follow-through: the wrist snaps over"),
                (0.34, 110, 0.5, 20, "off the bottom left"),
                (0.5, 140, 0.38, 20, "below the screen"),
                ("abs", 0.72, (0.62, -0.8, -0.45), (0.15, 0.85, -0.5), "recovery: back up from below on the right"),
            ]},
            # a side hook: drawn back out right, across through the crosshair, carried on off the left
            "HawkHook": {"time": 0.95, "hit": 0.21, "wind": (0.75, 0.45, -0.45), "rc": 0.55, "keys": [
                (0.08, -60, 0.45, -10, "drawn back out right"),
                (0.15, -95, 0.36, -22, "the body turns: the fist kept in view at the right, the head trails"),
                (0.19, -45, 0.5, -18, "accelerating"),
                (0.221, 0, 0.55, 0, "contact: across the crosshair"),
                (0.27, 45, 0.55, 15, "carried on, the wrist rolls over"),
                (0.33, 85, 0.5, 20, "off the left"),
                (0.5, 105, 0.38, 20, "below the screen"),
                ("abs", 0.72, (0.62, -0.8, -0.45), (0.15, 0.85, -0.5), "recovery: back up from below on the right"),
            ]},
        },
    },
    "Firebreak": {
        "pivot": (0.25, -0.85, -0.25),  # two hands: in front of the chest
        "moves": {
            # heavy overhead chop straight down the middle
            "AxeOverhead": {"time": 1.0, "hit": 0.47, "wind": (0.25, 0.92, -0.25), "rc": 0.5, "keys": [
                (0.12, -55, 0.45, -8, "a small sink, the head tips back"),
                (0.3, -100, 0.38, -25, "lifted and cocked over the right shoulder"),
                (0.38, -104, 0.38, -30, "held: the weight at the top"),
                (0.43, -50, 0.45, -20, "the drive down: the arms lead, the head trails"),
                (0.47, 0, 0.5, 0, "contact: through the crosshair"),
                (0.53, 45, 0.48, 12, "follow-through down"),
                (0.62, 90, 0.42, 15, "the weight carries it below the screen"),
                ("abs", 0.71, (0.15, -1.0, -0.4), (0.15, -0.35, -0.92), "carried back across low, out of view"),
                ("abs", 0.82, (0.62, -0.85, -0.45), (0.4, 0.15, -0.9), "recovery: hauled back up from below on the right"),
            ]},
            # a diagonal cleave from the upper right down to the lower left
            "AxeCleave": {"time": 0.85, "hit": 0.36, "wind": (0.85, 0.55, -0.25), "rc": 0.5, "keys": [
                (0.1, -55, 0.45, -8, "anticipation"),
                (0.25, -100, 0.38, -28, "wound up high right, the head trailing"),
                (0.32, -50, 0.45, -18, "the drive"),
                (0.4235, 0, 0.5, 0, "contact: through the crosshair"),
                (0.5, 50, 0.48, 12, "follow-through down-left"),
                (0.6, 100, 0.42, 15, "off the bottom left"),
                ("abs", 0.71, (0.15, -1.0, -0.4), (0.15, -0.35, -0.92), "carried back across low, out of view"),
                ("abs", 0.82, (0.62, -0.85, -0.45), (0.4, 0.15, -0.9), "recovery: back up from below on the right"),
            ]},
            # the third swing: a flat sweep (user 2026-12-01: the rising backhand "doesnt make sense"): drawn back out to
            # the right, level across the crosshair, carried on off the left
            "AxeJab": {"time": 0.75, "hit": 0.24, "wind": (0.95, 0.3, -0.2), "rc": 0.5, "keys": [
                (0.1, -55, 0.45, -8, "drawn back to the right"),
                (0.22, -100, 0.4, -25, "wound back out right, the head trailing"),
                (0.28, -45, 0.46, -15, "the sweep: the arms lead"),
                (0.32, 0, 0.5, 0, "contact: level through the crosshair"),
                (0.4, 50, 0.48, 12, "carried on across"),
                (0.5, 95, 0.42, 15, "off the left"),
                ("abs", 0.64, (0.15, -1.0, -0.4), (0.15, -0.35, -0.92), "carried back across low, out of view"),
                ("abs", 0.78, (0.62, -0.85, -0.45), (0.4, 0.15, -0.9), "recovery: back up from below on the right"),
            ]},
        },
    },
}


def build(weapon):
    spec = SPEC[weapon]
    P = np.array(spec["pivot"], float)
    head = float(np.linalg.norm(m2.HEAD[weapon]))  # grip -> head centre along the haft (studs)
    path = os.path.join(ROOT, "tools", "anim", "melee_clips", weapon + ".json")
    clip = json.load(open(path, encoding="utf-8"))
    for name, mv in spec["moves"].items():
        # contact direction: from P toward the crosshair ray at the reach where |head - P| = rc + head length
        R = mv["rc"] + head
        dz = -math.sqrt(max(R * R - P[0] ** 2 - P[1] ** 2, 0.01))  # Q = (0, 0, P.z + dz) on the ray, |Q - P| = R
        dC = unit(np.array([0.0, 0.0, P[2] + dz]) - P)
        dW = unit(mv["wind"])
        n = unit(np.cross(dW, dC))  # the swing plane's normal: positive theta turns from the wind-up through contact
        arc = math.degrees(math.acos(max(-1.0, min(1.0, float(dW.dot(dC))))))  # wind-up -> contact (deg)
        tC = unit(np.cross(n, dC))  # the strike's travel at contact: the edge's sense for absolute keys
        keys = [{"u": 0, "rest": True}]
        for row in mv["keys"]:
            if row[0] == "abs":
                _, u, fist, hd, note = row
                fist, h = np.array(fist, float), unit(hd)
                face = unit(tC - h * tC.dot(h))
                keys.append({"u": round(u, 4), "fist": [float(v) for v in fist], "aim": [round(float(v), 4) for v in fist + h],
                             "face": [round(float(v), 4) for v in face], "autoRoll": False, "maxLead": 180, "note": note})
                continue
            u, th, r, phi, note = row
            d = rot(dC, n, th / 100 * arc)  # theta in % of the wind-up arc (-100 = the wind-up direction)
            t = unit(np.cross(n, d))  # the travel direction at d (toward increasing theta)
            fist = P + r * d
            h = unit(math.cos(math.radians(phi)) * d + math.sin(math.radians(phi)) * t)
            keys.append({"u": round(u, 4), "fist": [round(float(v), 4) for v in fist],
                         "aim": [round(float(v), 4) for v in fist + h], "face": [round(float(v), 4) for v in t],
                         "autoRoll": False, "maxLead": 180, "note": note})
        keys.append({"u": 1, "rest": True})
        m = clip["moves"].setdefault(name, {})
        m.update({"time": mv["time"], "hit": mv["hit"], "noMid": True, "keepTime": True, "keys": keys,
                  "ref": "arc model (tools/anim/melee_arcs.py, user 2026-12-01 'angles dont make sense'): the arm turns about "
                         "the %s in one plane, the haft out along it (trailing on the wind-up, snapping past after contact), "
                         "the edge facing the travel; %s" % ("chest" if weapon == "Firebreak" else "right shoulder",
                                                              mv["keys"][len(mv["keys"]) // 2][-1])})
        for k in ("bestFill", "easeEnd"):
            m.pop(k, None)
    json.dump(clip, open(path, "w", encoding="utf-8", newline="\n"), indent=1)
    print("wrote", path, list(spec["moves"]))


if __name__ == "__main__":
    build(sys.argv[1])
