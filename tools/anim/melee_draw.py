"""Draw (pull-out) moves, authored in camera space and solved by melee_author.py like every melee clip (user 2026-12-01:
"when pulling out karambit have a flip of the karambit as the pull out animation from right to left (a horizontal
flip)"). Writes the move's keys into tools/anim/melee_clips/<Weapon>.json: the fist rises from below the screen on the
right to the rest hold, the blade kept on the rest's line and edge (its turn comes from MeleeMoves.drawSpin, the ring
flip, applied on top by Viewmodel). Then: python tools/anim/melee_author.py <Weapon> --only=<Move>
  python tools/anim/melee_draw.py Karambit"""
import sys, os, json
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import melee_author as ma

DRAW = {
    # (u, camera-space offset of the fist from its rest spot, note)
    "Karambit": ("KarambitDraw", 0.7, [
        (0.0, (0.2, -0.5, 0.15), "below the screen on the right"),
        (0.18, (0.06, -0.12, 0.04), "up into view, the fingers opening"),
        (0.5, (0.0, 0.01, 0.0), "the flip right to left round the ring, in view"),
        (0.8, (-0.005, 0.008, -0.003), "caught, a touch past the hold"),
    ]),
}


def build(weapon):
    move, time, rows = DRAW[weapon]
    hip = ma.cf(ma.table_expr("HIP", weapon))
    hold = ma.cf(ma.table_expr("HOLD", weapon) or "")
    W = hip[:3, :3] @ hold[:3, :3]
    axis = W @ np.array([0, 0, -1.0])
    edge = W @ np.array([0, -1.0, 0])
    rest = hip[:3, 3]
    keys = []
    for u, off, note in rows:
        f = rest + np.array(off)
        keys.append({"u": u, "fist": [round(float(v), 4) for v in f], "aim": [round(float(v), 4) for v in f + axis],
                     "face": [round(float(v), 4) for v in edge], "autoRoll": False, "maxLead": 180, "note": note})
    keys.append({"u": 1, "rest": True})
    path = os.path.join(ma.ROOT, "tools", "anim", "melee_clips", weapon + ".json")
    clip = json.load(open(path, encoding="utf-8"))
    clip["moves"][move] = {"time": time, "hit": 0, "noMid": True, "keepTime": True, "keys": keys,
                           "ref": "the pull-out (melee_draw.py, user 2026-12-01): up from below on the right into the hold, "
                                  "one right-to-left flip round the ring on the way (MeleeMoves.drawSpin)"}
    json.dump(clip, open(path, "w", encoding="utf-8", newline="\n"), indent=1)
    print("wrote", move)


if __name__ == "__main__":
    build(sys.argv[1])
