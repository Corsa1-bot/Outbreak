"""Lane B melee frame gate (lead 2026-11-28): every melee move sampled at u step 0.005 exactly as the game (Lune,
melee_dense.luau), composed like Viewmodel (camera <- HIP * ELBOW * K * ELBOW^-1 = arm grip; weapon = grip * HOLD * Rz(tw)).
Hard gates per frame (E19, E20): 0.05 <= tip . look <= 0.5 (the weapon's front never faces the player, nor points so far in that
it foreshortens to a stub) and the weapon's turn per frame at
full speed (60 fps, the move's Time) <= MAX_DEG; while the weapon is on screen its visible length (grip -> tip on screen)
>= MIN_SIZE x the rest's (it never shrinks off into the distance); while the right fist is on screen its forearm + melee
sleeve (Viewmodel SLEEVE_RIGHT) reach past a screen edge (no whole forearm box floating mid-view) and the forearm never
hangs from above (elbow above the hand). Exit 1 if any fails. python tools/anim/melee_gate.py"""
import sys, os, re, json, math, subprocess
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import melee_author as ma
import melee_solve as ms
import melee_2d as m2

MAX_DEG, MIN_TIP, MAX_TIP, MIN_SIZE = 30.0, 0.05, 0.5, 0.6
SLEEVE_BACK = 0.85 + float(re.search(r"local SLEEVE_GUN, SLEEVE_MELEE, SLEEVE_RIGHT = [\d.]+, [\d.]+, ([\d.]+)", open(ma.VM_PATH, encoding="utf-8").read()).group(1))
WEAPON = {"Axe": "Firebreak", "Hawk": "Hawk", "Knuckle": "Knuckler", "Katana": "Tsukiyo"}
TIME = {"AxeOverhead": 1.0, "AxeCleave": 0.85, "AxeJab": 0.5, "HawkChop": 0.62, "HawkHook": 0.7, "KnuckleStab": 0.42,
        "KnucklePunch": 0.45, "KatanaDiag": 0.55, "KatanaFlat": 0.62, "KatanaThrust": 0.45}
LUNE = os.path.expanduser("~/.tools/bin/lune")
data = json.loads(subprocess.run([LUNE, "run", "tools/anim/melee_dense.luau", "0.005"], cwd=ma.ROOT, capture_output=True,
                                 text=True, check=True).stdout)


def angles(r):
    return ms.Rx(math.radians(r[0])) @ ms.Ry(math.radians(r[1])) @ ms.Rz(math.radians(r[2]))


bad = 0
for move, rows in data.items():
    w = next(v for k, v in WEAPON.items() if move.startswith(k))
    hip, hold = ma.cf(ma.table_expr("HIP", w)), ma.cf(ma.table_expr("HOLD", w) or "")
    E = ma.ELBOW[:3, :3]
    prevW, worst_rate, min_tip, max_tip, fails = None, (0, 0), (9, 0), (-9, 0), []
    du_frame = 1 / (60 * TIME[move])
    head = np.array([*m2.HEAD[w], 1.0])

    def onscreen(q, m=0.0):
        if q[2] > -0.05:
            return False
        x, y = m2.screen(q)
        return -m <= x <= 1 + m and -m <= y <= 1 + m

    rest_len = None
    for u, p, r, tw, l in rows:
        K = np.eye(4)
        K[:3, :3], K[:3, 3] = angles(r), p
        G4 = hip @ ma.ELBOW @ K @ np.linalg.inv(ma.ELBOW)
        G = G4[:3, :3]
        W = G @ hold[:3, :3] @ ms.Rz(math.radians(tw))
        tip = float(-(W @ np.array([0, 0, -1.0]))[2])
        fist = G4[:3, 3]
        tp = (G4 @ hold @ np.diag([1, 1, 1, 1.0]) @ np.array([*(ms.Rz(math.radians(tw)) @ head[:3]), 1.0]))[:3]
        size = m2.landmarks(fist, tp)["length"] if fist[2] < -0.05 and tp[2] < -0.05 else None
        if rest_len is None:
            rest_len = size
        if size is not None and (onscreen(fist) or onscreen(tp)) and size < MIN_SIZE * rest_len:
            fails.append("u %.3f size %.2f of rest" % (u, size / rest_len))
        if onscreen(fist):
            end = fist - (G @ ma.FORE_G) * SLEEVE_BACK
            if onscreen(end, 0.05):  # the sleeve's back end inside the frame: a forearm box floating mid-view
                fails.append("u %.3f sleeve end on screen" % u)
            if (G @ ma.FORE_G)[1] < -0.05:  # the elbow above the hand: the forearm hangs down into view from above
                fails.append("u %.3f forearm hangs from above" % u)
        if tip < min_tip[0]:
            min_tip = (tip, u)
        if tip > max_tip[0]:
            max_tip = (tip, u)
        if tip < MIN_TIP or tip > MAX_TIP:
            fails.append("u %.3f tip %.2f" % (u, tip))
        if prevW is not None:
            d = prevW.T @ W
            ang = math.degrees(math.acos(max(-1, min(1, (np.trace(d) - 1) / 2))))
            rate = ang * du_frame / 0.005
            if rate > worst_rate[0]:
                worst_rate = (rate, u)
            if rate > MAX_DEG:
                fails.append("u %.3f turn %.0f deg/frame" % (u, rate))
        prevW = W
    bad += len(fails)
    print("%-13s %-9s tip %.2f-%.2f  max turn %4.1f deg/frame @%.3f  %s" % (
        move, w, min_tip[0], max_tip[0], worst_rate[0], worst_rate[1], ("FAIL " + "; ".join(fails[:6]) + (" ..." if len(fails) > 6 else "")) if fails else "ok"))
sys.exit(1 if bad else 0)
