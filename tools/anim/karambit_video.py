"""Lane B: the Karambit's moves copied frame by frame from the user's videos (user 2026-11-30: "seems the inspect animation
and swings of karambit arent like in the video? fix this").
Swings: Cod83-AX3WA (30 fps) 10.20 / 11.20 / 12.27 s. Inspect: PoLxoSm76P0, one cycle 0.5-4.3 s.
Each table row = one video frame: (video time s, fist (g2), tip (t2)) as screen fractions on the 16:9 frame, read off a
red 10 % grid (window.sheet), one key each; off-screen spans get one key each end. Keys keep the video's timing
(keepTime) and take any roll about the haft (rollRange 180): the claw turns over by the wrist, the arm still rising from
below; a one-frame flip is filled as an even roll of the wrist (melee_author fore_turn; melee_gate VIDEO_FLIPS).
python tools/anim/karambit_video.py  -> tools/anim/melee_clips/Karambit.json (then melee_author.py Karambit --write)"""
import os, json

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
CLIP = os.path.join(ROOT, "tools", "anim", "melee_clips", "Karambit.json")

# name: (start s, Time s, Hit s, ref, rows); a row's g2 / t2 None = the rest pose
SWINGS = {
    "KarambitSlash": (10.20, 0.70, 0.11, "Cod83-AX3WA 10.20-10.90 s: dips below the screen, comes up low left with the claw out left, rises across to the right and off, back up from the bottom right", [
        (10.200, None, None, "rest"),
        (10.237, (0.45, 1.06), (0.30, 1.00), "dipped below the screen"),
        (10.271, (0.27, 0.88), (0.06, 0.90), "low left, the claw out left", {"r2": [0.30, 0.83]}),
        (10.304, (0.55, 0.68), (0.40, 0.68), "rising, claw left", {"r2": [0.59, 0.65]}),
        (10.337, (0.77, 0.58), (0.68, 0.52), "up right, claw left"),
        (10.367, (1.15, 0.55), (1.05, 0.50), "off right"),
        (10.667, (1.08, 1.12), (1.18, 1.02), "off bottom right"),
        (10.700, (0.85, 1.06), (0.96, 0.94), "enters bottom right"),
        (10.771, (0.63, 0.90), (0.80, 0.80), "back up", {"r2": [0.595, 0.85]}),
        (10.837, (0.60, 0.91), (0.80, 0.78), "settling", {"r2": [0.565, 0.86]}),
        (10.900, None, None, "rest"),
    ]),
    "KarambitStab": (11.20, 0.75, 0.17, "Cod83-AX3WA 11.20-11.95 s: dips below the screen, rises at the centre, a big cut up past the top left and out the left, back from the bottom right", [
        (11.200, None, None, "rest"),
        (11.237, (0.70, 1.10), (0.82, 1.00), "dipped below the screen"),
        (11.304, (0.46, 0.58), (0.56, 0.44), "up at the centre"),
        (11.337, (0.12, 0.35), (0.05, 0.25), "raised high left", {"td": 0.12}),
        (11.371, (-0.10, 0.10), (-0.20, 0.05), "out past the top left", {"td": 0.12}),
        (11.404, (-0.15, 0.85), (-0.25, 0.80), "off left"),
        (11.560, (0.45, 1.40), (0.45, 1.25), "under the screen"),
        (11.717, (1.10, 1.18), (1.20, 1.06), "off bottom right"),
        (11.767, (0.85, 1.06), (0.96, 0.94), "back from the bottom right"),
        (11.854, (0.56, 0.92), (0.78, 0.79), "settling", {"r2": [0.53, 0.88]}),
        (11.950, None, None, "rest"),
    ]),
    "KarambitHook": (12.267, 0.93, 0.38, "Cod83-AX3WA 12.27-13.20 s: raised centre right, the ring on top and the claw hanging down left, hooking with a small wobble, turned over and pulled down off the bottom, back from the bottom right", [
        (12.267, None, None, "rest"),
        (12.337, (0.68, 0.80), (0.76, 0.67), "rising", {"r2": [0.67, 0.72]}),
        (12.371, (0.665, 0.66), (0.54, 0.82), "ring up, claw down left", {"r2": [0.66, 0.59]}),
        (12.437, (0.665, 0.62), (0.52, 0.68), "hooking", {"r2": [0.66, 0.54]}),
        (12.504, (0.66, 0.62), (0.52, 0.67), "wobble", {"r2": [0.66, 0.55]}),
        (12.571, (0.665, 0.58), (0.52, 0.65), "wobble", {"r2": [0.66, 0.50]}),
        (12.604, (0.67, 0.57), (0.53, 0.65), "held", {"r2": [0.67, 0.48]}),
        (12.637, (0.72, 0.62), (0.55, 0.72), "pulled", {"r2": [0.72, 0.54]}),
        (12.671, (0.84, 0.95), (0.60, 0.93), "turned over, ring to the view", {"r2": [0.85, 0.78]}),
        (12.700, (0.80, 1.18), (0.62, 1.15), "off the bottom"),
        (13.033, (0.84, 1.14), (0.95, 1.02), "off bottom right"),
        (13.071, (0.60, 0.93), (0.80, 0.84), "back up", {"r2": [0.565, 0.86]}),
        (13.137, (0.59, 0.92), (0.79, 0.80), "settling", {"r2": [0.56, 0.86]}),
        (13.200, None, None, "rest"),
    ]),
}

SWING_SLOW = 1.2  # the swings play 1.2x the video (user 2026-11-30: "slightly too fast")
INSPECT_SLOW = 1.35  # the inspect plays 1.35x the video's cycle (user 2026-11-30: "just slow it down"; Knife INSPECT_TIME)

# the swings as played (user 2026-11-30: "when swinging the animations bug a little"): the video's key poses above (its
# wind-up, contact, follow-through and recovery, read off the frames), as smooth arcs: no one-video-frame claw flips
# (they turned 80-350 deg a frame), the solver's own in-betweens and timing (<= 30 deg / frame, contact at Hit / Time).
# u: fraction of the move; g2 / t2 / r2 as above
SMOOTH = {
    "KarambitSlash": [
        (0.0, None, None, "rest"),
        (0.11, (0.62, 1.50), (0.74, 1.40), "dipped below the screen (lowered over ~6 frames, not dropped)"),
        (0.145, (0.54, 1.52), (0.54, 1.70), "below: the claw turning through down (unseen)"),
        (0.18, (0.45, 1.50), (0.27, 1.47), "below: the claw turned over to the left (unseen)"),
        (0.285, (0.52, 0.78), (0.36, 0.74), "contact: rising across, the claw out left", {"r2": [0.56, 0.73]}),
        (0.36, (0.78, 0.60), (0.68, 0.54), "up right, the claw trailing"),
        (0.47, (1.62, 0.72), (1.48, 0.64), "off right, the claw still trailing", {"rollRange": 20}),
        (0.53, (1.65, 1.10), (1.65, 1.28), "off right, the claw turning through down (unseen)"),
        (0.58, (1.15, 1.50), (1.25, 1.40), "off bottom right, the claw back right (unseen)"),
        (0.74, (0.80, 1.02), (0.92, 0.90), "back up"),
        (0.87, (0.70, 0.94), (0.82, 0.80), "settling"),
        (1.0, None, None, "rest"),
    ],
    "KarambitStab": [
        (0.0, None, None, "rest"),
        (0.06, (0.66, 1.05), (0.78, 0.95), "dipped"),
        (0.15, (0.50, 0.62), (0.58, 0.46), "up at the centre"),
        (0.22, (0.44, 0.56), (0.52, 0.40), "contact: the big cut up left"),
        (0.27, (0.20, 0.70), (0.28, 0.55), "across to the left"),
        (0.34, (-0.15, 0.75), (-0.07, 0.60), "off left"),
        (0.55, (0.45, 1.50), (0.55, 1.38), "under the screen"),
        (0.75, (0.80, 1.04), (0.92, 0.92), "back from the bottom right"),
        (1.0, None, None, "rest"),
    ],
    "KarambitHook": [
        (0.0, None, None, "rest"),
        (0.09, (0.70, 1.50), (0.82, 1.40), "dipped below the screen (lowered over ~6 frames, not dropped)"),
        (0.13, (0.68, 1.52), (0.68, 1.70), "below: the claw turning through down (unseen)"),
        (0.17, (0.66, 1.48), (0.54, 1.58), "below: the claw turned down left (unseen)"),
        (0.24, (0.665, 0.66), (0.54, 0.80), "risen: ring up, claw down left", {"r2": [0.66, 0.59]}),
        (0.31, (0.66, 0.60), (0.52, 0.67), "hooking", {"r2": [0.66, 0.52]}),
        (0.36, (0.67, 0.58), (0.53, 0.65), "held", {"r2": [0.67, 0.49]}),
        (0.41, (0.72, 0.66), (0.56, 0.74), "contact: pulled", {"r2": [0.72, 0.57]}),
        (0.50, (0.78, 1.50), (0.62, 1.47), "off the bottom"),
        (0.56, (0.81, 1.52), (0.81, 1.70), "below: the claw turning through down (unseen)"),
        (0.62, (0.84, 1.50), (0.96, 1.40), "below: the claw back right (unseen)"),
        (0.78, (0.80, 1.04), (0.92, 0.92), "back from the bottom right"),
        (1.0, None, None, "rest"),
    ],
}

# the inspect: the arm's path (the knife's flips round the ring are MeleeMoves.inspectSpin); t2 sets the hand's turn
INSPECT = (0.5, 3.8, "PoLxoSm76P0 0.5-4.3 s (Blender): up with a flip, a flip at the top, sways right and down, back up, a flip, presented, the wrist turns it over for a long look (handle up, claw lower left), turned away, swung low left with a spin, caught claw up, back to rest", [
    (0.50, None, None, "rest", {}),
    (0.60, (0.62, 0.76), (0.80, 0.84), "rising", {}),
    (0.70, (0.66, 0.52), (0.84, 0.60), "up, flip", {}),
    (0.80, (0.70, 0.58), (0.88, 0.50), "flip", {}),
    (1.00, (0.62, 0.62), (0.80, 0.70), "at the top", {}),
    (1.10, (0.68, 0.42), (0.86, 0.40), "flip", {}),
    (1.25, (0.66, 0.86), (0.84, 0.92), "sways right and down", {}),
    (1.40, (0.63, 0.48), (0.81, 0.50), "back up", {}),
    (1.50, (0.70, 0.50), (0.88, 0.58), "flip", {}),
    (1.60, (0.70, 0.52), (0.90, 0.80), "presented, claw down right", {}),
    (1.80, (0.64, 0.72), (0.54, 0.84), "turned over for a look (handle up, claw down left)", {"roll": -110, "td": 0.3, "rollRange": 180, "r2": [0.66, 0.50]}),
    (2.40, (0.62, 0.71), (0.52, 0.83), "look", {"roll": -110, "td": 0.3, "rollRange": 180, "r2": [0.66, 0.50]}),
    (3.00, (0.63, 0.73), (0.53, 0.85), "look", {"roll": -110, "td": 0.3, "rollRange": 180, "r2": [0.66, 0.50]}),
    (3.53, (0.60, 0.72), (0.50, 0.88), "look", {"roll": -110, "td": 0.3, "rollRange": 180, "r2": [0.66, 0.50]}),
    (3.87, (0.48, 0.70), (0.47, 0.95), "swung low left, spinning", {}),
    (4.04, (0.70, 0.62), (0.73, 0.42), "caught, claw up", {}),
    (4.06, (0.70, 0.63), (0.73, 0.43), "settles on the catch, then eases out into the exact rest (0.32 s, smoothstep)", {}),
    (4.30, None, None, "rest", {}),
])

def keys_of(t0, T, rows):
    """one key per video frame (u = video time over Time); melee_author fills between them (noMid: a one-frame flip as
    the wrist's even roll, fore_turn)"""
    keys = []
    for row in rows:
        t, g, tp, note = row[:4]
        if g is None:
            keys.append({"u": round((t - t0) / T, 4), "rest": True})
        else:
            k = {"u": round((t - t0) / T, 4), "g2": list(g), "t2": list(tp), "note": "video %.2f s: %s" % (t, note)}
            k.update(row[4] if len(row) > 4 else {})
            keys.append(k)
    keys[-1]["u"] = 1
    return keys


def main():
    clip = json.load(open(CLIP, encoding="utf-8"))
    for name, (t0, T, hit, ref, rows) in SWINGS.items():
        keys = keys_of(0.0, 1.0, SMOOTH[name])
        for k in keys:  # the claw turns by the forearm's roll (the arm still rises from below): any roll about the haft
            if "g2" in k:
                k.setdefault("rollRange", 180)
        clip["moves"][name] = {"time": T * SWING_SLOW, "hit": hit * SWING_SLOW, "keepTime": True, "noMid": True, "bestFill": True, "ref": "the user's video " + ref + " (its key poses, smooth)", "keys": keys}
    t0, T, ref, rows = INSPECT
    clip["moves"]["KarambitInspect"] = {"time": T * INSPECT_SLOW, "hit": 0, "keepTime": True, "noMid": True, "easeEnd": True, "ref": "the user's inspect video " + ref, "keys": keys_of(t0, T, rows)}
    json.dump(clip, open(CLIP, "w", encoding="utf-8", newline="\n"), indent=1)
    print("Karambit.json:", ", ".join("%s %d keys" % (n, len(m["keys"])) for n, m in clip["moves"].items()))


if __name__ == "__main__":
    main()
