"""Lane B melee 2D landmark match (review E18, lead 2026-11-28): a pose is matched to ONE reference frame by screen
landmarks: the grip (the right hand's centre) and the tip (head centre / blade tip) as fractions of a 16:9 frame (0,0 =
top left), which also fix the haft angle and the visible length. The weapon lies ACROSS the view: tip . look = td in
0.1-0.5 (the head a little further away than the hand), so the length on screen sets how near the rig is.
solve2d(grip, tip, L, td) -> (fist, tip) camera-space points (Roblox: -Z ahead, vertical FOV 75, 16:9).
HEAD = the tip point in each weapon's Grip-attachment frame (built model, tools/anim/melee_dump)."""
import math
import numpy as np

TAN_V = math.tan(math.radians(75) / 2)
ASPECT = 16 / 9
HEAD = {
    "Firebreak": (0, -0.085, -1.527),  # between the Tip (edge) and Pick markers: the head's centre
    "Hawk": (0, -0.047, -0.685),
    "Tsukiyo": (0, 0.164, -2.55),  # the blade tip
    "Karambit": (0, -0.271, -0.404),
    "Knife": (0, 0, -0.675),  # the plain knife's Tip  # the claw's Tip attachment
    "Ripsaw": (0, -0.02, -1.75),  # the bar's nose
}


def ray(s):
    """screen fraction -> camera-space direction with z = -1"""
    return np.array([(2 * s[0] - 1) * TAN_V * ASPECT, (1 - 2 * s[1]) * TAN_V, -1.0])


def screen(p):
    return ((p[0] / -p[2]) / (TAN_V * ASPECT) * 0.5 + 0.5, 0.5 - (p[1] / -p[2]) / TAN_V * 0.5)


def solve2d(grip, tip, L, td):
    """fist at depth d on the grip ray, tip at depth d + td * L on the tip ray, |tip - fist| = L"""
    rg, rt = ray(grip), ray(tip)
    # |rt (d + td L) - rg d| = L  ->  |(rt - rg) d + rt td L|^2 = L^2
    a = rt - rg
    b = rt * td * L
    A, B, C = a.dot(a), 2 * a.dot(b), b.dot(b) - L * L
    disc = B * B - 4 * A * C
    if disc < 0 or A < 1e-9:
        return None
    roots = [(-B + s * math.sqrt(disc)) / (2 * A) for s in (1, -1)]
    roots = [d for d in roots if d > 0.3]
    if not roots:
        return None
    d = min(roots)
    return rg * d, rt * (d + td * L)


def landmarks(fist, tipp):
    g, t = screen(fist), screen(tipp)
    dx, dy = (t[0] - g[0]) * ASPECT, (t[1] - g[1])
    return {"grip": [round(g[0], 3), round(g[1], 3)], "tip": [round(t[0], 3), round(t[1], 3)],
            "angle": round(math.degrees(math.atan2(-dy, dx)), 1), "length": round(math.hypot(dx, dy), 3)}


def ref_landmarks(grip, tip):
    dx, dy = (tip[0] - grip[0]) * ASPECT, (tip[1] - grip[1])
    return {"grip": list(grip), "tip": list(tip), "angle": round(math.degrees(math.atan2(-dy, dx)), 1),
            "length": round(math.hypot(dx, dy), 3)}
