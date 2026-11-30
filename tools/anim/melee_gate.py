"""Lane B melee frame gate (lead 2026-11-28): every melee move sampled at u step 0.005 exactly as the game (Lune,
melee_dense.luau), composed like Viewmodel (camera <- HIP * ELBOW * K * ELBOW^-1 = arm grip; weapon = grip * HOLD * Rz(tw)).
Hard gates per frame (E20, E21): 0.05 <= tip . look <= 0.5 (the weapon's front never faces the player, nor points so far in that
it foreshortens to a stub) and the weapon's turn per frame at
full speed (60 fps, the move's Time) <= MAX_DEG; while the weapon is on screen its visible length (grip -> tip on screen)
>= MIN_SIZE x the rest's (it never shrinks off into the distance); while the right fist is on screen its forearm + melee
sleeve (Viewmodel SLEEVE_RIGHT) reach past a screen edge, the forearm is never seen end-on into the lens
(axis . look <= 0.7 with its near end in view) and covers <= 20 % of the screen, (no whole forearm box floating mid-view) and the forearm never
hangs from above (elbow above the hand). Exit 1 if any fails. python tools/anim/melee_gate.py"""
import sys, os, re, json, math, subprocess
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import melee_author as ma
import melee_solve as ms
import melee_2d as m2

MAX_SPEED = 0.3  # the right fist's screen speed (screen heights per frame) while on screen: no jumps (approved swings <= 0.28)
MAX_DEG, MIN_TIP, MAX_TIP, MIN_SIZE, MAX_ENDON, MAX_COVER = 30.0, 0.05, 0.5, 0.6, 0.7, 0.20
# the Karambit copies the user's videos frame by frame (lead 2026-11-30: "the user's video wins over our 30 deg/frame turn
# gate"): its claw flips (the wrist rolling the claw over in one 30 fps video frame, melee_author fore_turn) may turn up
# to FLIP_DEG per frame, evenly (no pops); mid-flip the claw sweeps through pointing into the screen, as in the video, so
# those frames skip the tip <= MAX_TIP and size rules (never facing the player: tip >= MIN_TIP still holds). No pops: a
# sample over MAX_DEG may not turn more than POP x both its neighbours (a spike, not a flip spread over its frames)
VIDEO_FLIPS, FLIP_DEG, POP = {"KarambitInspect"}, 135.0, 1.8  # (the swings: no exemption, user 2026-11-30 "when swinging the animations bug a little")
ARM_R = 0.16  # the sleeve's half width (Arms kit Sleeve 0.32)
SLEEVE_BACK = 0.85 + float(re.search(r"local SLEEVE_GUN, SLEEVE_MELEE, SLEEVE_RIGHT = [\d.]+, [\d.]+, ([\d.]+)", open(ma.VM_PATH, encoding="utf-8").read()).group(1))
WEAPON = {"KnifeSwing": "Knife", "Axe": "Firebreak", "Hawk": "Hawk", "Karambit": "Karambit", "Katana": "Tsukiyo"}
TIME = {"KnifeSwing1": 0.5, "KnifeSwing2": 0.6, "AxeOverhead": 1.0, "AxeCleave": 0.85, "AxeJab": 0.5, "HawkChop": 0.62, "HawkHook": 0.7, "KarambitSlash": 0.84,
        "KarambitHook": 1.12, "KarambitStab": 0.9, "KarambitInspect": 3.8 * 1.35, "KatanaDiag": 0.55, "KatanaFlat": 0.62, "KatanaThrust": 0.45}
LUNE = os.path.expanduser("~/.tools/bin/lune")
data = json.loads(subprocess.run([LUNE, "run", "tools/anim/melee_dense.luau", "0.005"], cwd=ma.ROOT, capture_output=True,
                                 text=True, check=True).stdout)


GX, GY = np.meshgrid((np.arange(32) + 0.5) / 32, (np.arange(18) + 0.5) / 18)


def cover(a, b):
    """share of a 32x18 screen grid the right forearm + sleeve (a capsule a -> b, radius ARM_R) covers; parts nearer
    the lens than the near plane (0.1) are not drawn"""
    hit = np.zeros(GX.shape, bool)
    for t in np.linspace(0, 1, 60):
        q = a + (b - a) * t
        if q[2] > -0.1:
            continue
        sx, sy = m2.screen(q)
        rad = ARM_R / (-q[2] * 2 * m2.TAN_V)  # in screen heights
        hit |= ((GX - sx) * m2.ASPECT) ** 2 + (GY - sy) ** 2 < rad ** 2
    return float(hit.mean())


def angles(r):
    return ms.Rx(math.radians(r[0])) @ ms.Ry(math.radians(r[1])) @ ms.Rz(math.radians(r[2]))


bad = 0
for move, rows in data.items():
    w = next(v for k, v in WEAPON.items() if move.startswith(k))
    if not ma.table_expr("HIP", w):  # a weapon renamed / not posed yet (the Knuckler -> Karambit, 2026-11-30)
        print("%-13s %-9s SKIP (no Viewmodel HIP entry yet)" % (move, w))
        continue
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

    rest_len, worst_cov, rates, prev_sp, worst_sp = None, (0, 0), [], None, (0, 0)
    for u, p, r, tw, l, wf, wy in rows:
        K = np.eye(4)
        K[:3, :3], K[:3, 3] = angles(r), p
        G4 = hip @ ma.ELBOW @ K @ np.linalg.inv(ma.ELBOW)
        G = G4[:3, :3]
        FX = ms.Rx(math.radians(wf)) @ ms.Ry(math.radians(wy))  # the wrist bend (MeleeMoves wf, wy)
        W = G @ FX @ hold[:3, :3] @ ms.Rz(math.radians(tw))
        tip = float(-(W @ np.array([0, 0, -1.0]))[2])
        fist = G4[:3, 3]
        rate = 0.0
        if prevW is not None:
            dd = prevW.T @ W
            rate = math.degrees(math.acos(max(-1, min(1, (np.trace(dd) - 1) / 2)))) * du_frame / 0.005
        flip = move in VIDEO_FLIPS and rate > MAX_DEG
        # frames where neither the fist nor the weapon's tip is on screen can't be seen: no turn / tip / size rules (a
        # karambit swing turns its claw over while the hand dips below the screen, as in the user's video)
        unseen = not (onscreen(fist, 0.05) or (tp[2] < -0.05 and onscreen(tp, 0.05)))
        flip = flip or unseen
        rates.append((u, rate))
        # the hand's speed on screen (screen heights per frame) while it is on screen at either end of the step
        sp_now = m2.screen(fist) if fist[2] < -0.05 else None
        if sp_now and prev_sp and (onscreen(fist) or prev_on):
            v = math.hypot((sp_now[0] - prev_sp[0]) * m2.ASPECT, sp_now[1] - prev_sp[1]) * du_frame / 0.005
            if v > worst_sp[0]:
                worst_sp = (v, u)
            if v > MAX_SPEED and "Inspect" not in move:
                fails.append("u %.3f hand %.2f screen/frame" % (u, v))
        prev_sp, prev_on = sp_now, onscreen(fist)
        if os.environ.get("GATE_TRACE") == move:  # GATE_TRACE=<move>: per-sample turn and tip
            print("  u %.3f turn %5.1f tip %.2f%s fist %s tipAt %s" % (u, rate, tip, " flip" if flip else "", [round(v, 2) for v in m2.screen(fist)] if fist[2] < 0 else "behind", [round(v, 2) for v in m2.screen(tp)] if tp[2] < 0 else "behind"))
        F4 = np.eye(4)
        F4[:3, :3] = FX
        tp = (G4 @ F4 @ hold @ np.array([*(ms.Rz(math.radians(tw)) @ head[:3]), 1.0]))[:3]
        size = m2.landmarks(fist, tp)["length"] if fist[2] < -0.05 and tp[2] < -0.05 else None
        if rest_len is None:
            rest_len = size
        # (an inspect presents the weapon and spins it off the grip, MeleeMoves.inspectSpin: the in-grip length isn't
        # what shows, so the no-shrinking-follow-through rule is for swings only)
        if size is not None and "Inspect" not in move and not flip and (onscreen(fist) or onscreen(tp)) and size < MIN_SIZE * rest_len:
            fails.append("u %.3f size %.2f of rest" % (u, size / rest_len))
        d = G @ ma.FORE_G
        elbow = fist - d * 0.85
        ex, ey = m2.screen(elbow) if elbow[2] < -0.05 else (0.5, 2.0)
        if -d[2] > MAX_ENDON and ey < 1.0 and elbow[2] < -0.05:  # end-on into the lens with its near end in view
            fails.append("u %.3f forearm end-on %.2f" % (u, -d[2]))
        cov = cover(fist, fist - d * SLEEVE_BACK)
        if cov > worst_cov[0]:
            worst_cov = (cov, u)
        if cov > MAX_COVER:
            fails.append("u %.3f arm cover %.0f%%" % (u, cov * 100))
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
        if tip < MIN_TIP or (tip > MAX_TIP and not flip):
            fails.append("u %.3f tip %.2f" % (u, tip))
        if prevW is not None:
            if rate > worst_rate[0]:
                worst_rate = (rate, u)
            if rate > (FLIP_DEG if move in VIDEO_FLIPS else MAX_DEG) and not unseen:
                fails.append("u %.3f turn %.0f deg/frame" % (u, rate))
        prevW = W
    if move in VIDEO_FLIPS:  # (a spike between the samples next to it, 0.005 u: an even flip ramps through its frames)
        for i in range(1, len(rates) - 1):
            u, r = rates[i]
            if r > MAX_DEG and r > POP * max(rates[i - 1][1], rates[i + 1][1]):
                fails.append("u %.3f pop %.0f deg/frame" % (u, r))
    bad += len(fails)
    print("%-13s %-9s tip %.2f-%.2f  max turn %4.1f deg/frame @%.3f  hand %.2f/frame @%.3f  cover %2.0f%% @%.2f  %s" % (
        move, w, min_tip[0], max_tip[0], worst_rate[0], worst_rate[1], worst_sp[0], worst_sp[1], worst_cov[0] * 100, worst_cov[1], ("FAIL " + "; ".join(fails[:int(os.environ.get("GATE_N", 6))]) + (" ..." if len(fails) > 6 else "")) if fails else "ok"))
sys.exit(1 if bad else 0)
