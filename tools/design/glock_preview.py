"""Starter pistol rebuilt as a Glock-style striker pistol, Warden-level detail (user 2026-11-25: "the Warden's depth
outshines the starter pistol"). IN GAME since 2026-11-26 (tools/design/box_guns.py copies it into BoxKit). Writes assets/design/OutbreakGuns/glock-preview.luau (kit format, same
anchors as ModelKit's Pistol: Grip at the origin, Muzzle at (0, .12, -.44), groups Handle / Slide / Mag), not wired in.
python tools/design/glock_preview.py ; then gun_sheet.py renders it."""
import math, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import gunkit
ROOT = os.path.join(HERE, "..", "..")

SLIDE, SLIDE_D = ("Steel", "4a4d52"), ("SteelDark", "2c2e31")
STEEL, DARK, BLACK = ("Steel", "7b7e81"), ("SteelDark", "34373a"), ("Polymer", "17181a")
FRAME, FRAME_D, STIP = ("GripPolymer", "3c3f42"), ("Polymer", "2a2b29"), ("GripPolymer", "323437")
WHITE, BRASS = ("Bone", "d6d0be"), ("Brass", "b88e40")
TILT = -15                                                                  # grip rake (ModelKit's GripBody)


def quat(rx=0, ry=0, rz=0):
    def mul(a, b):
        ax, ay, az, aw = a; bx, by, bz, bw = b
        return (aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz)
    q = (0, 0, 0, 1)
    for ax, d in ((1, ry), (0, rx), (2, rz)):
        h = math.radians(d) / 2; v = [0, 0, 0, math.cos(h)]; v[ax] = math.sin(h); q = mul(q, v)
    return q


def G(x, y, z):
    """grip space (raked) -> gun space"""
    t = math.radians(TILT)
    return (x, y * math.cos(t) - z * math.sin(t), y * math.sin(t) + z * math.cos(t))


groups = {n: {"group": n, "parts": [], "markers": []} for n in ("Handle", "Slide", "Mag")}


def add(group, shape, name, pos, size, mat, q):
    groups[group]["parts"].append({"name": name, "shape": shape, "slot": mat[0], "color": mat[1], "glow": False, "size": list(size), "cf": list(pos) + list(q)})


def B(name, pos, size, mat, rot=(0, 0, 0), group="Handle"): add(group, "Block", name, pos, size, mat, quat(*rot))
def Z(name, pos, L, d, mat, group="Handle"): add(group, "Cylinder", name, pos, (L, d, d), mat, (.5, -.5, .5, .5))
def X(name, pos, L, d, mat, group="Handle"): add(group, "Cylinder", name, pos, (L, d, d), mat, (0, 0, 0, 1))
def Gb(name, p, size, mat, group="Handle", extra=0): B(name, G(*p), size, mat, (TILT + extra, 0, 0), group)


# ------------------------------------------------------------------ slide (moves): flat sides, chamfered top, serrations front + rear
S = "Slide"; Z0, Z1, YB, YT = .1, -.43, .088, .19                         # rear, front, bottom, top of the slide
zc, L = (Z0 + Z1) / 2, Z0 - Z1
B("SlideBody", (0, .133, zc), (.098, .09, L), SLIDE, group=S)
B("SlideTop", (0, .184, zc), (.068, .016, L), SLIDE, group=S)
for s in (-1, 1): B("SlideChamfer", (s * .0405, .1775, zc), (.022, .022, L), SLIDE, (0, 0, 45), S)
B("SlideNose", (0, .16, Z1 + .006), (.07, .05, .012), SLIDE, (35, 0, 0), S)         # the slanted nose
B("SlideLip", (0, .09, zc + .01), (.1, .006, L - .02), SLIDE_D, group=S)           # under-edge where it rides the frame
for s in (-1, 1):
    for k in range(7): B("RearSerration", (s * .0495, .128, .035 + k * .0095), (.003, .062, .004), SLIDE_D, group=S)
    for k in range(5): B("FrontSerration", (s * .0495, .128, -.3 - k * .0095), (.003, .062, .004), SLIDE_D, group=S)
    B("SlideFlatSeam", (s * .0495, .171, zc), (.002, .003, L - .02), SLIDE_D, group=S)
B("RollMark", (-.0495, .135, -.19), (.002, .022, .1), SLIDE_D, group=S)
# ejection port (right), barrel hood showing in it, extractor
B("EjectionPort", (.014, .1925, -.17), (.05, .004, .118), BLACK, group=S)
B("EjectionPortSide", (.0495, .175, -.17), (.003, .02, .118), BLACK, group=S)
B("BarrelHood", (.012, .1935, -.175), (.042, .006, .098), STEEL, group=S)
B("ChamberFace", (.012, .1935, -.124), (.042, .006, .004), DARK, group=S)
B("Extractor", (.051, .158, -.168), (.006, .014, .052), STEEL, group=S)
B("ExtractorBump", (.0535, .158, -.15), (.004, .008, .012), STEEL, group=S)
# sights: U-notch rear with a white outline, post front with a white dot
B("RearSightBase", (0, .1985, .07), (.058, .014, .03), DARK, group=S)
for s in (-1, 1):
    B("RearSightLeft" if s < 0 else "RearSightRight", (s * .021, .214, .07), (.018, .022, .028), DARK, group=S)   # Rig aims over these two
    B("RearSightOutline", (s * .0115, .214, .0555), (.004, .016, .002), WHITE, group=S)
B("RearSightOutlineBase", (0, .2045, .0555), (.027, .003, .002), WHITE, group=S)
B("FrontSightPost", (0, .21, -.405), (.013, .022, .012), DARK, group=S)
B("FrontSightBase", (0, .195, -.405), (.02, .01, .02), DARK, group=S)
Z("FrontDot", (0, .214, -.3985), .002, .008, WHITE, S)
# rear plate, striker, muzzle
B("CoverPlate", (0, .132, Z0 + .002), (.07, .07, .004), FRAME_D, group=S)
Z("StrikerHole", (0, .118, Z0 + .0045), .002, .014, BLACK, S)
Z("Barrel", (0, .125, Z1 - .002), .024, .048, DARK, S)
Z("Crown", (0, .125, Z1 - .0145), .002, .04, STEEL, S)
Z("Bore", (0, .125, Z1 - .0155), .002, .026, BLACK, S)
Z("GuideRod", (0, .099, Z1 + .004), .012, .02, BLACK, S)

# ------------------------------------------------------------------ frame (polymer): dust cover + rail, guard, pins, levers
B("DustCover", (0, .066, -.205), (.09, .044, .41), FRAME)
B("FrameRailSeat", (0, .086, -.18), (.094, .006, .46), FRAME_D)
B("Rail", (0, .036, -.335), (.072, .018, .135), FRAME)
for k in range(3): B("RailSlot", (0, .0265, -.29 - k * .038), (.074, .006, .012), FRAME_D)
B("FrameNose", (0, .058, -.41), (.09, .03, .02), FRAME, (25, 0, 0))
B("Tang", (0, .079, .073), (.086, .028, .075), FRAME, (10, 0, 0))
B("TakedownLever", (0, .074, -.215), (.097, .009, .022), DARK)
for k in range(3): B("TakedownRidge", (0, .0795, -.222 + k * .007), (.098, .002, .002), STEEL)
for s in (-1, 1):
    X("TriggerPin", (s * .0462, .046, -.088), .004, .009, STEEL)
    X("BlockPin", (s * .0462, .07, -.165), .004, .009, STEEL)
B("SlideStop", (-.0475, .081, -.122), (.006, .012, .072), DARK)
B("SlideStopPad", (-.049, .078, -.088), (.006, .02, .022), DARK)
B("ThumbRest", (-.0455, .055, -.04), (.002, .022, .06), FRAME_D)
B("SerialPlate", (.0457, .048, -.215), (.002, .012, .032), STEEL)
# square guard with front checkering, two-piece trigger with the safety blade
B("GuardBottom", (0, -.027, -.128), (.032, .016, .14), FRAME)
B("GuardFront", (0, .012, -.2), (.032, .07, .016), FRAME)
X("GuardCorner", (0, -.02, -.194), .032, .03, FRAME)
for k in range(4): B("GuardCheck", (0, -.004 + k * .012, -.2085), (.026, .005, .003), FRAME_D)
B("GuardUndercut", G(0, .085, -.06), (.078, .016, .03), FRAME, (TILT, 0, 0))
B("TriggerTop", (0, .034, -.098), (.018, .034, .015), DARK, (12, 0, 0))
B("TriggerBottom", (0, .004, -.104), (.018, .03, .015), DARK, (-18, 0, 0))
B("TriggerSafety", (0, .015, -.111), (.006, .038, .006), STEEL, (-4, 0, 0))
B("MagRelease", (-.046, .04, -.066), (.012, .024, .028), FRAME_D)
# grip: body, finger grooves, stippled panels, backstrap, flared mag well
Gb("GripBody", (0, 0, 0), (.088, .28, .118), FRAME)
for y in (.035, -.03, -.09): X("FingerRidge", G(0, y, -.058), .084, .022, FRAME)
Gb("FrontStrapTexture", (0, -.03, -.0595), (.06, .16, .004), STIP)
for s in (-1, 1):
    Gb("StipplePanel", (s * .0445, -.025, .0), (.003, .17, .092), STIP)
    for i in range(5):
        for j in range(9): Gb("Stipple", (s * .0462, -.1 + j * .019 + (i % 2) * .0095, -.036 + i * .018), (.002, .0045, .0045), FRAME_D, extra=45)
Gb("Backstrap", (0, -.01, .0605), (.072, .24, .006), FRAME_D)
for k in range(5): Gb("BackstrapRidge", (0, -.08 + k * .035, .064), (.07, .004, .003), STIP)
Gb("MagWell", (0, -.134, .0), (.094, .022, .124), FRAME)

# ------------------------------------------------------------------ magazine (drops on reload): steel body, polymer floor plate
M = "Mag"
Gb("MagBody", (0, 0, 0), (.07, .26, .1), DARK, M)
Gb("MagBase", (0, -.149, .002), (.094, .03, .122), FRAME_D, M)
Gb("MagBaseLip", (0, -.168, .004), (.1, .01, .13), FRAME_D, M)
X("MagBaseNose", G(0, -.149, -.058), .094, .03, FRAME_D, M)
for k in range(4): Gb("WitnessHole", (0, -.07 + k * .03, .0505), (.012, .012, .002), BLACK, M)
Gb("Follower", (0, .131, .0), (.06, .004, .09), BLACK, M)
Z("TopRound", G(0, .14, -.005), .07, .03, BRASS, M)

kit = [groups["Handle"], groups["Slide"], groups["Mag"], {"group": "Grip", "marker": [0, 0, 0]}, {"group": "Muzzle", "marker": [0, .125, -.445]}]
out = os.path.join(ROOT, "assets", "design", "OutbreakGuns", "glock-preview.luau")
gunkit.dump({"Pistol": kit}, out, "glock1", "-- generated by tools/design/glock_preview.py: PREVIEW of the new starter pistol (not wired in)")
print("parts", sum(len(groups[g]["parts"]) for g in groups), "->", out)
