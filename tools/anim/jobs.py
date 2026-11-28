"""Anim Lab: Lune sampling jobs for mag-swap guns, with the same hand spots Viewmodel builds (gun.swapArg).
python tools/anim/jobs.py <out.json> Gun [Gun ...]   (tac + empty per gun, 48 steps)
rest = LeftGrip + SIMPLE.fist, mag = SIMPLE.mag, out = SIMPLE.out or down, bolt0 = SIMPLE.slap or the Bolt part + SIMPLE.bolt
(all grip space), durations from Config/Weapons."""
import sys, os, re, json

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "design"))
import gunkit

VM = open(os.path.join(ROOT, "src", "client", "Combat", "Viewmodel.luau"), encoding="utf-8").read()
WEAPONS = open(os.path.join(ROOT, "src", "shared", "Config", "Weapons.luau"), encoding="utf-8").read()
NUM = r"(-?[\d.]+)"


def kit(name):
    for f in ("BoxKit", "ArmouryKit", "GunKit", "ModelKit"):
        g = gunkit.load(os.path.join(ROOT, "src", "server", "Build", f + ".luau"))
        if name in g:
            return g[name]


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
