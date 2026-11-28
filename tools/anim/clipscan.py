"""Anim Lab clip scan (offline): the reload's fresh mag vs the gun's own parts, per sampled frame, in grip space.
python tools/anim/clipscan.py <samples.json> <index>
A mag may only overlap the gun while it sits square in the well column (no sideways offset from the well axis): any
overlap with a sideways offset is a clip (it reads as mesh cutting through the grip). Also prints the mag's length
along the well axis (what the reload's line-up gap needs)."""
import sys, os, re, json
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "design"))
import gunkit
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kits
kit = kits.load  # BuildModels' view of a kit (OVERRIDE / RECOLOR / DROP)




def quat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


BELT = re.compile(r"^Link\d+$|^Round\d+(Case|Bullet)$")
HIDDEN = re.compile(r"^Sling\d|^SlingBuckle$|^SlingKeeper$")  # Combat/Strap hides these and draws its own rope


def boxes(groups, want):
    grip = next((np.array(g["marker"]) for g in groups if g.get("group") == "Grip"), np.zeros(3))
    out = []
    for g in groups:
        if "parts" in g and want(g["group"]):
            for p in g["parts"]:
                if HIDDEN.match(p["name"]):
                    continue
                out.append((p["name"], np.array(p["cf"][:3]) - grip, quat(p["cf"][3:]), np.array(p["size"]) / 2))
    return out


def depth(a, b):
    """SAT overlap depth of two boxes (0 = apart)"""
    _, ca, ra, ha = a
    _, cb, rb, hb = b
    d, best = cb - ca, 9.0
    axes = [ra[:, i] for i in range(3)] + [rb[:, i] for i in range(3)]
    axes += [np.cross(ra[:, i], rb[:, j]) for i in range(3) for j in range(3)]
    for ax in axes:
        n = np.linalg.norm(ax)
        if n < 1e-6:
            continue
        ax = ax / n
        pa = sum(ha[i] * abs(ax @ ra[:, i]) for i in range(3))
        pb = sum(hb[i] * abs(ax @ rb[:, i]) for i in range(3))
        o = pa + pb - abs(d @ ax)
        if o <= 0:
            return 0.0
        best = min(best, o)
    return best


if __name__ == "__main__":
    clip = json.load(open(sys.argv[1]))[int(sys.argv[2])]
    groups = kit(clip["gun"])
    # the belt (Link<i>, Round<i>Case/Bullet) hides while the box is out (Viewmodel: arg.out1), so only the box itself can clip
    mag = [m for m in boxes(groups, lambda g: g == "Mag") if not BELT.match(m[0])]
    gun = boxes(groups, lambda g: g not in ("Mag",))
    seat = np.array(clip.get("out") or [0, -0.9659, 0.2588])
    up = -seat / np.linalg.norm(seat)
    ext = [c @ up + sum(h[i] * abs(r[:, i] @ up) for i in range(3)) for _, c, r, h in mag]
    low = [c @ up - sum(h[i] * abs(r[:, i] @ up) for i in range(3)) for _, c, r, h in mag]
    print("%s mag length along the well: %.3f" % (clip["gun"], max(ext) - min(low)))
    clear = next(k / 200 for k in range(200) if not any(depth((m[0], m[1] - up * k / 200, m[2], m[3]), g) > 0.001 for m in mag for g in gun))
    print("%s mag clears the gun %.3f out along the well" % (clip["gun"], clear))
    bad = []
    for f in clip["frames"]:
        at = f[7]
        if not at or not any(at):
            continue
        at = np.array(at)
        side = np.linalg.norm(at - (at @ up) * up)
        worst = (0.0, "")
        for m in mag:
            mm = (m[0], m[1] + at, m[2], m[3])
            for g in gun:
                dd = depth(mm, g)
                if dd > worst[0]:
                    worst = (dd, "%s x %s" % (m[0], g[0]))
        if worst[0] > 0.002 and side > 0.004:
            bad.append((f[0], round(worst[0], 3), round(side, 3), worst[1]))
    print("clips (u, depth, sideways, parts):", bad if bad else "none")
