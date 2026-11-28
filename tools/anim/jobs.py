"""Anim Lab: Lune sampling jobs for mag-swap guns, with the same hand spots Viewmodel builds (gun.swapArg).
python tools/anim/jobs.py <out.json> Gun [Gun ...]   (tac + empty per gun, 48 steps)
rest = LeftGrip + SIMPLE.fist, mag = SIMPLE.mag, out = SIMPLE.out or down, bolt0 = SIMPLE.slap or the Bolt part + SIMPLE.bolt
(all grip space), durations from Config/Weapons."""
import sys, os, re, json

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "design"))
import gunkit
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kits
kit = kits.load  # BuildModels' view of a kit (OVERRIDE / RECOLOR / DROP)

VM = open(os.path.join(ROOT, "src", "client", "Combat", "Viewmodel.luau"), encoding="utf-8").read()
WEAPONS = open(os.path.join(ROOT, "src", "shared", "Config", "Weapons.luau"), encoding="utf-8").read()
NUM = r"(-?[\d.]+)"




def simple(name):
    m = re.search(r"\n\t%s = \{ (fist = [^\n]*)\}" % name, VM[VM.index("local SIMPLE = {"):])
    out = {}
    for k, x, y, z in re.findall(r"(\w+) = Vector3\.new\(%s, %s, %s\)" % (NUM, NUM, NUM), m.group(1)):
        out[k] = [float(x), float(y), float(z)]
    return out


def times(name):
    block = WEAPONS[WEAPONS.index("\n\t%s = {" % name):]
    block = block[:block.index("\n\t},")]
    tac = float(re.search(r"\n\t\tReload = %s" % NUM, block).group(1))
    emp = re.search(r"\n\t\tReloadEmpty = %s" % NUM, block)
    return tac, float(emp.group(1)) if emp else tac


def arg(name):
    g, s = kit(name), simple(name)
    marks = {x["group"]: x["marker"] for x in g if "marker" in x}
    grip = marks.get("Grip", [0, 0, 0])
    for x in g:  # markers can also sit inside a group
        for m in x.get("markers", []):
            marks.setdefault(m["name"], m["pos"])
    lg = [marks["LeftGrip"][i] - grip[i] for i in range(3)]
    rest = [lg[i] + s["fist"][i] for i in range(3)]
    a = {"rest": rest, "mag": s["mag"], "out": s.get("out", [0, -1, 0]), "boltVia": s.get("boltVia", [-0.16, -0.02, 0.02]),
         "boltPull": 0.13, "slap": "slap" in s, "bolt0": rest}
    if "slap" in s:
        a["bolt0"] = s["slap"]
    else:
        bolt = next((x for x in g if x.get("group") == "Bolt"), None)
        if bolt:
            b = max(bolt["parts"], key=lambda p: p["size"][0] * p["size"][1] * p["size"][2])
            a["bolt0"] = [b["cf"][i] - grip[i] + s.get("bolt", [0, 0, 0])[i] for i in range(3)]
    return a


if __name__ == "__main__":
    jobs = []
    for name in sys.argv[2:]:
        tac, emp = times(name)
        for empty, dur in ((False, tac), (True, emp)):
            jobs.append({"gun": name, "kind": "magSwap", "empty": empty, "n": 48, "dur": dur, "arg": arg(name)})
    json.dump(jobs, open(sys.argv[1], "w"))
    print(len(jobs), "jobs")


# --- break-action (Coachgun / Thumper): Viewmodel's gun.breakArg + gun.rest, for tools/anim/sample_lune.luau ---
import math
import numpy as np

def _rot(axis, a):
    axis = np.asarray(axis, float) / np.linalg.norm(axis)
    x, y, z = axis
    c, s, C = math.cos(a), math.sin(a), 1 - math.cos(a)
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s], [y * x * C + z * s, c + y * y * C, y * z * C - x * s],
                     [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])

def _yxz(rx, ry, rz):  # CFrame.fromEulerAnglesYXZ = Ry * Rx * Rz
    return _rot((0, 1, 0), ry) @ _rot((1, 0, 0), rx) @ _rot((0, 0, 1), rz)

def left_entry(name):
    block = VM[VM.index("local LEFT = {"):]
    m = re.search(r"\n\t%s = \{([^\n]*(?:\n\t\t[^\n]*)?)\}" % name, block)
    e = {}
    for k, x, y, z in re.findall(r"(\w+) = Vector3\.new\(%s, %s, %s\)" % (NUM, NUM, NUM), m.group(1)):
        e[k] = np.array([float(x), float(y), float(z)])
    for k, v in re.findall(r"(roll|yaw|tilt|openDrop) = %s" % NUM, m.group(1)):
        e[k] = float(v)
    return e

def break_arg(name):
    g, s = kit(name), simple(name)
    arms = kit("Arms")
    am = {x["group"]: np.array(x["marker"]) for x in arms if "marker" in x}
    left = next(x for x in arms if x.get("group") == "LeftArm")["parts"]
    fore = max(left, key=lambda p: p["size"][0] * p["size"][1] * p["size"][2])
    palm = next(p for p in left if p["name"] == "Palm")
    rest_hand = am["LeftGrip"] - am["RightGrip"]
    rest_elbow = np.array(fore["cf"][:3]) - am["RightGrip"]
    rest_palm = np.array(palm["cf"][:3]) - am["RightGrip"]
    marks = {x["group"]: np.array(x["marker"]) for x in g if "marker" in x}
    grip = marks.get("Grip", np.zeros(3))
    hinge, hand = marks["Hinge"] - grip, marks["LeftGrip"] - grip
    angle = math.radians(float(re.search(r"%s = rad\(%s\)" % (name, NUM), VM[VM.index("local BREAK_ANGLES"):]).group(1))) \
        if re.search(r"local BREAK_ANGLES = \{[^}]*%s = " % name, VM) else math.radians(float(re.search(r"local BREAK_DEFAULT = rad\(%s\)" % NUM, VM).group(1)))
    def broken(open_, p):
        return hinge + _rot((1, 0, 0), -angle * open_) @ (p - hinge)
    seats = []
    for n in ("Shell1", "Shell2"):
        sh = next((x for x in g if x.get("group") == n), None)
        if sh:
            b = max(sh["parts"], key=lambda p: p["size"][0] * p["size"][1] * p["size"][2])
            seats.append(list(broken(1, np.array(b["cf"][:3]) - grip)))
    e = left_entry(name)
    frm = (rest_hand - rest_elbow) / np.linalg.norm(rest_hand - rest_elbow)
    to = -e["elbow"] / np.linalg.norm(e["elbow"])
    ax = np.cross(frm, to)
    turn = _rot(ax, math.acos(max(-1, min(1, frm @ to)))) if np.linalg.norm(ax) > 1e-4 else np.eye(3)
    turn = _yxz(math.radians(e.get("tilt", 0)), math.radians(e.get("yaw", 0)), math.radians(e.get("roll", 0))) @ turn
    target = hand + e["offset"]
    pivot = target + turn @ (rest_palm - rest_hand)  # gun.left * restPalm
    return {"hinge": list(hinge), "breakAngle": angle, "hand": list(hand), "seats": seats, "pivot": list(pivot),
            "drop": [0, -e.get("openDrop", 0), 0], "rest": list(hand + np.array(s["fist"])), "out": [0, -1, 0],
            "single": len(seats) == 1}

def break_jobs(path, names):
    jobs = []
    for name in names:
        tac, _ = times(name)
        jobs.append({"gun": name, "kind": "breakAction", "empty": True, "n": 64, "dur": tac, "arg": break_arg(name)})
    json.dump(jobs, open(path, "w"), default=float)
