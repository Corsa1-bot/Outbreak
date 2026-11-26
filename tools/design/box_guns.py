"""Box guns, art pass 2 (user 2026-11-25): edits on top of the Claude Design kits -> src/server/Build/BoxKit.luau.
python tools/design/box_guns.py   (BuildModels uses BoxKit's version of a gun instead of ArmouryKit's; bump VERSION after a change)
Rules: vault/armoury.md "Model bar": layers, two tones + one accent, real recesses, one sawtooth marking, nothing floating, plain wood."""
import copy, math, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import gunkit
VERSION = "box9"
ROOT = os.path.join(HERE, "..", "..")
src = gunkit.load(os.path.join(ROOT, "src", "server", "Build", "ArmouryKit.luau"))
STEEL, DARK, POLY, GRIP = ("Steel", "7b7e81"), ("SteelDark", "34373a"), ("Polymer", "2a2b29"), ("GripPolymer", "3e4042")
BRASS, BLACK, BONE, RED = ("Brass", "b88e40"), ("Polymer", "17181a"), ("Bone", "b0a68c"), ("ShellRed", "8e2a22")
WALNUT = ("Furniture", "40322a")


def quat(rx=0, ry=0, rz=0):
    def mul(a, b):
        ax, ay, az, aw = a; bx, by, bz, bw = b
        return (aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx, aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz)
    q = (0, 0, 0, 1)
    for ax, d in ((1, ry), (0, rx), (2, rz)):                # Ry * Rx * Rz
        h = math.radians(d) / 2; v = [0, 0, 0, math.cos(h)]; v[ax] = math.sin(h); q = mul(q, v)
    return q


class Gun:
    def __init__(self, name, clean=True):
        self.name, self.g = name, copy.deepcopy(src[name])
        if not clean: return
        self.cut(r"^(SlingStub|SlingFray|.*Sling(Stub|Fray)|.*Swivel.*|SlingLoopStud|.*Worn.*|.*Wear.*|.*Chip.*)$")
        # swivel loops are unnamed wire pieces
        for gr in self.g:
            if "parts" in gr: gr["parts"] = [p for p in gr["parts"] if not (p["name"] in ("Top", "Bottom", "Front", "Back") and max(p["size"]) < .04)]

    def group(self, name):
        for gr in self.g:
            if gr["group"] == name and "parts" in gr: return gr
        gr = {"group": name, "parts": [], "markers": []}; self.g.append(gr); return gr

    def cut(self, rx, group=None, where=None):
        for gr in self.g:
            if "parts" in gr and group in (None, gr["group"]):
                gr["parts"] = [p for p in gr["parts"] if not (re.match(rx, p["name"]) and (where is None or where(p)))]

    def each(self, rx, fn, group=None):
        n = 0
        for gr in self.g:
            if "parts" in gr and group in (None, gr["group"]):
                for p in gr["parts"]:
                    if re.match(rx, p["name"]): fn(p); n += 1
        assert n, (self.name, rx)

    def recolor(self, rx, slot, color, group=None):
        def f(p): p["slot"], p["color"] = slot, color
        self.each(rx, f, group)

    def marker(self, name, pos):
        for gr in self.g:
            if gr.get("marker") and gr["group"] == name: gr["marker"] = list(pos); return
        self.g.append({"group": name, "marker": list(pos)})

    def add(self, group, shape, name, pos, size, mat, q=(0, 0, 0, 1), glow=False):
        self.group(group)["parts"].append({"name": name, "shape": shape, "slot": mat[0], "color": mat[1], "glow": glow, "size": list(size), "cf": list(pos) + list(q)})

    def B(self, name, pos, size, mat, rot=(0, 0, 0), group="Handle", glow=False): self.add(group, "Block", name, pos, size, mat, quat(*rot), glow)
    def Z(self, name, pos, length, d, mat, group="Handle", glow=False): self.add(group, "Cylinder", name, pos, (length, d, d), mat, (.5, -.5, .5, .5), glow)
    def X(self, name, pos, length, d, mat, group="Handle", glow=False): self.add(group, "Cylinder", name, pos, (length, d, d), mat, (0, 0, 1, 0), glow)
    def Y(self, name, pos, length, d, mat, group="Handle", glow=False): self.add(group, "Cylinder", name, pos, (length, d, d), mat, quat(0, 0, 90), glow)
    def O(self, name, pos, d, mat, group="Handle", glow=False): self.add(group, "Ball", name, pos, (d, d, d) if not isinstance(d, tuple) else d, mat, (0, 0, 0, 1), glow)

    def rod(self, name, a, b, d, mat, group="Handle", shape="Block"):
        """straight bar from a to b in the gun's Y-Z plane (or any direction)"""
        v = [b[i] - a[i] for i in range(3)]; L = math.sqrt(sum(x * x for x in v)); m = [(a[i] + b[i]) / 2 for i in range(3)]
        yaw = math.degrees(math.atan2(-v[0], -v[2])); pit = math.degrees(math.asin(v[1] / L))
        self.add(group, "Block", name, m, (d, d, L) if not isinstance(d, tuple) else (d[0], d[1], L), mat, quat(pit, yaw, 0))

    def tube(self, name, pts, d, mat, group="Handle"):
        for i, (a, b) in enumerate(zip(pts, pts[1:])):
            v = [b[k] - a[k] for k in range(3)]; L = math.sqrt(sum(x * x for x in v)); m = [(a[k] + b[k]) / 2 for k in range(3)]
            # cylinder axis (X) onto v
            yaw = math.degrees(math.atan2(-v[2], v[0])); pit = math.degrees(math.asin(v[1] / L))
            self.add(group, "Cylinder", "%s%d" % (name, i + 1), m, (L + d * .5, d, d), mat, quat(0, yaw, pit))

    def ring(self, name, c, r, n, size, mat, group="Handle", start=0):
        """n staves around the bore (Z) at radius r; size = (tangent, radial, along)"""
        for k in range(n):
            a = 2 * math.pi * k / n + start
            self.B("%s%d" % (name, k + 1), (c[0] + math.sin(a) * r, c[1] + math.cos(a) * r, c[2]), size, mat, (0, 0, -math.degrees(a)), group)

    def irons(self, rear, front, gap=.028, post=.013, ears=True, base=.02):
        """notch posts at the rear, a hooded post at the front; rear / front = (y of the sight line, z, y of the rail they stand on)"""
        y, z, y0 = rear
        self.B("RearBase", (0, y0 + .008, z), (.06, .02, .05), DARK)
        self.X("RearHinge", (0, y0 + .014, z + .016), .066, .014, STEEL)
        for s, n in ((-1, "Left"), (1, "Right")):
            x = s * (gap / 2 + .009)
            self.B("RearPost" + n, (x, (y0 + y) / 2, z), (.018, y - y0, .016), POLY)
            self.B("RearSight" + n, (x, y - .006, z - .001), (.018, .012, .02), DARK)
            self.B("RearWing" + n, (s * (gap / 2 + .023), y - .012, z), (.008, .04, .026), STEEL, (0, 0, s * -10))
        self.B("RearBridge", (0, y0 + (y - y0) * .2, z), (gap + .02, (y - y0) * .4, .012), POLY)
        y, z, y0 = front
        h = y - y0
        self.B("FrontBase", (0, y0 + .008, z), (.046, .022, .05), DARK)
        self.B("FrontTower", (0, y0 + h * .35, z), (.024, h * .6, .028), POLY)
        self.B("FrontSightPost", (0, y - h * .25, z), (post, h * .5, .012), STEEL)
        if ears:
            for s in (-1, 1): self.B("FrontEar%d" % (s + 2), (s * .026, y - h * .24, z), (.008, h * .72, .026), DARK, (0, 0, s * -9))

    def saw(self, y, z, w, h, x, mat, teeth=4, flip=1):
        """the one marking per side: a block with a sawtooth top, painted flush on both sides"""
        for s in (-1, 1):
            self.B("Mark%d" % (s + 2), (s * x, y, z), (.004, h, w), mat)
            t = w / teeth
            for k in range(teeth):
                self.B("MarkTooth%d_%d" % (s + 2, k), (s * x, y + h / 2, z - w / 2 + t * (k + .5)), (.004, t * .707, t * .707), mat, (45, 0, 0))

    def slot(self, y, z, h, w, x, sides=(-1, 1), mat=BLACK, rim=DARK):
        """recessed slot: dark floor with a raised rim"""
        for s in sides:
            self.B("Slot", (s * x, y, z), (.003, h, w), mat)
            self.B("SlotRimT", (s * (x + .002), y + h / 2 + .004, z), (.006, .008, w + .016), rim)
            self.B("SlotRimB", (s * (x + .002), y - h / 2 - .004, z), (.006, .008, w + .016), rim)
            self.B("SlotRimF", (s * (x + .002), y, z - w / 2 - .004), (.006, h, .008), rim)
            self.B("SlotRimR", (s * (x + .002), y, z + w / 2 + .004), (.006, h, .008), rim)


out = {}

# ---------------------------------------------------------------- Rattler: irons instead of the optic, aim down the stock
g = Gun("Rattler")
g.cut(r"^(Optic.*|Emitter.*|Hood.*|RearSightOptic|FrontSightDot|SlingLoop.*)$")
g.irons((.288, -.005, .25), (.288, -.6, .2))
g.each("WireCross", lambda p: p["cf"].__setitem__(slice(0, 3), [0, .18, .5]))
g.saw(.185, -.335, .07, .03, .051, ("Accent", "d9a21b"))
g.B("UpperPlateL", (-.051, .175, -.06), (.006, .05, .16), GRIP); g.B("UpperPlateR", (.051, .175, -.06), (.006, .05, .16), GRIP)
out["Rattler"] = g

# ---------------------------------------------------------------- Brigand: irons, the stock joined to its tube
g = Gun("Brigand")
g.cut(r"^(Optic.*|Hood.*|RearSightOptic|FrontSightDot|BUIS.*|Battery.*|Tape.*)$")
g.irons((.285, -.06, .237), (.285, -1.12, .239))
g.cut("BufferTube"); g.Z("BufferTube", (0, .16, .26), .52, .06, STEEL)
for k in range(4): g.Z("TubeRing%d" % k, (0, .16, .08 + k * .07), .012, .066, DARK)
g.B("StockFrontBlock", (0, .16, .34), (.08, .086, .05), POLY)
g.saw(.17, -.42, .1, .03, .051, ("Accent", "b88e40"))
out["Brigand"] = g

# ---------------------------------------------------------------- Warden: a cylinder with real depth
g = Gun("Warden")
g.cut(r"^(CylinderBody|RearBevel|FrontBevel|Flute\d|StopNotch\d|ChamberMouth\d|CaseHead\d|Primer\d)$", "Cylinder")
cy = (0, .15)
g.Z("CylinderBody", (0, cy[1], -.15), .15, .088, DARK, "Cylinder")
g.Z("RearBand", (0, cy[1], -.081), .022, .126, STEEL, "Cylinder"); g.Z("RearBandLip", (0, cy[1], -.096), .008, .118, DARK, "Cylinder")
g.Z("FrontBand", (0, cy[1], -.212), .012, .118, STEEL, "Cylinder"); g.Z("FrontFace", (0, cy[1], -.228), .012, .09, STEEL, "Cylinder")
for k in range(6):
    a = math.radians(60 * k); x, y = math.sin(a) * .038, cy[1] + math.cos(a) * .038
    g.Z("Chamber%d" % (k + 1), (x, y, -.158), .124, .046, STEEL, "Cylinder")           # six tubes: the gaps between them are the flutes
    g.Z("ChamberRim%d" % (k + 1), (x, y, -.224), .01, .05, DARK, "Cylinder")
    g.Z("ChamberMouth%d" % (k + 1), (x, y, -.2295), .004, .034, BLACK, "Cylinder")
    g.Z("BulletTip%d" % (k + 1), (x, y, -.2305), .004, .02, BRASS, "Cylinder")
    g.Z("CaseRim%d" % (k + 1), (x, y, -.0685), .006, .04, BRASS, "Cylinder")
    g.Z("Primer%d" % (k + 1), (x, y, -.065), .003, .014, STEEL, "Cylinder")
    b = math.radians(60 * k + 30)
    g.B("FluteFloor%d" % (k + 1), (math.sin(b) * .047, cy[1] + math.cos(b) * .047, -.155), (.02, .006, .1), BLACK, (0, 0, -math.degrees(b)), "Cylinder")
    g.B("StopNotch%d" % (k + 1), (math.sin(a) * .0625, cy[1] + math.cos(a) * .0625, -.081), (.012, .004, .012), BLACK, (0, 0, -math.degrees(a)), "Cylinder")
g.cut(r"^(Checker.*|.*Grain.*)$")
g.cut(r"^FrontSightInsert$")                                                          # user 2026-11-25: one red mark (the sight tip), not two
for gr in g.g:
    for p in gr.get("parts", []):
        if p["color"] in ("7a5636", "5a4532"): p["slot"], p["color"] = WALNUT
g.slot(.165, -.5, .016, .14, .034)
out["Warden"] = g

# ---------------------------------------------------------------- Mauler: the drum faces down the barrel (user's AA-12 reference)
g = Gun("Mauler")
g.cut(r".*", "Mag")
m = "Mag"; dy, dz = -.145, -.335
g.Z("MagBody", (0, dy, dz), .15, .3, POLY, m)
g.Z("DrumFrontLip", (0, dy, dz - .078), .012, .292, DARK, m)
g.Z("DrumFace", (0, dy, dz - .083), .01, .262, GRIP, m)
g.Z("DrumHub", (0, dy, dz - .089), .012, .074, DARK, m); g.Z("DrumHubHole", (0, dy, dz - .094), .006, .04, BLACK, m)
g.B("DrumKey", (.012, dy + .012, dz - .096), (.012, .012, .004), BLACK, (0, 0, 45), m)
g.Z("DrumStud", (0, dy - .1, dz - .089), .006, .03, STEEL, m)
for k in range(10):                                                                        # knurl spokes on the face
    a = math.radians(36 * k + 18)
    g.B("FaceRib%d" % k, (math.sin(a) * .085, dy + math.cos(a) * .085, dz - .089), (.012, .07, .005), POLY, (0, 0, -math.degrees(a)), m)
g.Z("DrumWindow", (0, dy, dz + .084), .02, .304, ("Glass", "9aa2a0"), m)                # clear rear ring, shells showing in it
for k in range(12):
    a = math.radians(30 * k)
    if abs(math.degrees(a) - 0) < 1: continue
    x, y = math.sin(a) * .122, dy + math.cos(a) * .122
    g.Z("RingShell%d" % k, (x, y, dz + .084), .018, .034, RED, m); g.Z("RingBrass%d" % k, (x, y, dz + .0945), .004, .03, BRASS, m)
g.Z("DrumBack", (0, dy, dz + .1), .012, .292, DARK, m); g.Z("DrumBackCap", (0, dy, dz + .108), .008, .16, STEEL, m)
g.B("FeedTower", (0, .02, dz), (.084, .09, .12), DARK, (0, 0, 0), m); g.B("TowerCollar", (0, -.012, dz), (.11, .03, .146), POLY, (0, 0, 0), m)
g.Z("TopShell", (0, .052, dz), .08, .046, RED, m); g.Z("TopShellBase", (0, .052, dz + .046), .018, .05, BRASS, m)
g.B("DrumLatch", (0, -.004, dz + .09), (.04, .024, .03), STEEL, (0, 0, 0), m)
g.B("MagSkirtL", (-.058, .022, dz), (.012, .05, .15), DARK); g.B("MagSkirtR", (.058, .022, dz), (.012, .05, .15), DARK)
g.cut("StockToe")
g.saw(.165, .12, .08, .03, .051, ("Accent", "5e221e"))
out["Mauler"] = g

# ---------------------------------------------------------------- Longbow: scope on the rail, real lenses, joined stock, more detail
g = Gun("Longbow")
SC = r"^(Ring(Front|Rear)|RingCap.*|RingScrew.*|ScopeTube|TurretSaddle|Elevation.*|Windage.*|Parallax.*|Objective.*|Sunshade|FrontSightDot|Eyepiece.*|Magn.*|MagThrow.*|EyeCup|RearSightOptic)$"
g.each(SC, lambda p: p["cf"].__setitem__(1, p["cf"][1] - .026))
sy = .304
g.cut(r"^(ObjectiveLens|EyepieceLens|Sunshade|EyeCup|RingBase.*|RingClampNut.*|ObjectiveRing)$")
for n, z in (("Front", -.37), ("Rear", -.1)):                                              # one-piece mount down to the rail
    g.B("RingFoot" + n, (0, .25, z), (.064, .028, .06), DARK); g.B("RingNeck" + n, (0, .27, z), (.04, .03, .044), DARK)
    g.X("RingNut" + n, (.04, .25, z), .02, .024, STEEL); g.B("RingLever" + n, (.052, .25, z + .02), (.008, .014, .05), DARK)
g.B("MountBar", (0, .252, -.235), (.044, .02, .3), DARK)
LENS_F, LENS_R = ("Polymer", "16313f"), ("Polymer", "1a2230")
g.Z("SunshadeInner", (0, sy, -.645), .03, .078, BLACK); g.ring("Sunshade", (0, sy, -.665), .043, 14, (.021, .008, .07), POLY); g.ring("SunshadeLip", (0, sy, -.702), .0435, 14, (.022, .011, .01), DARK)
g.Z("LensFront", (0, sy, -.663), .004, .076, LENS_F); g.Z("LensFrontCoat", (.008, sy + .01, -.6655), .002, .044, ("Polymer", "2c5f74")); g.Z("LensFrontGlint", (-.012, sy + .016, -.667), .002, .014, ("Polymer", "8fc3d4"))
g.ring("EyeCup", (0, sy, .168), .0345, 14, (.017, .008, .05), GRIP); g.ring("EyeLip", (0, sy, .195), .036, 14, (.018, .011, .01), POLY)
g.Z("LensRear", (0, sy, .152), .004, .064, ("Polymer", "22383d")); g.Z("LensRearView", (0, sy, .1545), .002, .05, ("Polymer", "35545a"))
g.B("ReticleH", (0, sy, .1562), (.05, .0012, .001), BLACK); g.B("ReticleV", (0, sy, .1562), (.0012, .05, .001), BLACK)
for s in (-1, 1): g.B("ReticlePostH%d" % s, (s * .019, sy, .1563), (.012, .003, .001), BLACK); g.B("ReticlePostV%d" % s, (0, sy + s * .019, .1563), (.003, .012, .001), BLACK)
g.B("ReticleDot", (0, sy, .1566), (.0026, .0026, .001), ("Glow", "c02a1c"), glow=True)
for k in range(12):                                                                        # turret knurls, magnification ring ridges
    a = math.radians(30 * k)
    g.B("TurretKnurl%d" % k, (math.sin(a) * .0205, sy + .058, -.24 + math.cos(a) * .0205), (.004, .022, .005), DARK, (0, math.degrees(a), 0))
    g.B("MagnRidge%d" % k, (math.sin(a) * .0345, sy + math.cos(a) * .0345, .07), (.007, .004, .03), POLY, (0, 0, -math.degrees(a)))
for k in range(5): g.B("ElevTick%d" % k, (-.008 + k * .004, sy + .047, -.2185), (.0015, .006, .002), BONE)
g.Z("TubeBandA", (0, sy, -.31), .01, .056, DARK); g.Z("TubeBandB", (0, sy, -.17), .01, .056, DARK); g.B("AntiCantLevel", (0, sy + .034, -.05), (.03, .012, .018), DARK); g.X("AntiCantVial", (0, sy + .036, -.04), .018, .008, ("Accent", "b8a23c"))
# stock: spine and beam run into the butt
g.B("StockBeam", (0, .13, .36), (.084, .074, .27), ("Furniture", "4f5a34")); g.B("StockBeamPlate", (0, .15, .36), (.09, .02, .2), GRIP)
g.rod("StockLower", (0, -.07, .24), (0, -.05, .5), (.074, .05), ("Furniture", "4f5a34"))
g.B("ButtPlateL", (-.047, .05, .62), (.006, .13, .2), GRIP); g.B("ButtPlateR", (.047, .05, .62), (.006, .13, .2), GRIP)
g.slot(.05, .62, .04, .12, .0505); g.B("ButtScrewL", (-.051, .13, .72), (.006, .016, .016), STEEL, (45, 0, 0)); g.B("ButtScrewR", (.051, .13, .72), (.006, .016, .016), STEEL, (45, 0, 0))
g.cut("^Monopod.*")
# chassis: raised side plates, bridged top rail, barrel steps, bigger brake
for s in (-1, 1):
    g.B("SidePlate%d" % s, (s * .057, .118, -.18), (.008, .05, .26), GRIP); g.B("SidePlateTrim%d" % s, (s * .06, .147, -.18), (.006, .006, .27), DARK)
    g.B("FrontPlate%d" % s, (s * .053, .105, -.62), (.008, .05, .22), POLY)
g.saw(.112, -.22, .09, .026, .0622, ("Accent", "b88e40"))
g.B("BridgeRail", (0, .222, -.78), (.05, .015, .56), STEEL); g.B("BridgeFoot", (0, .2, -.98), (.04, .04, .06), DARK); g.B("BridgeFootB", (0, .2, -.6), (.04, .04, .06), DARK)
for k in range(14): g.B("BridgeRib%d" % k, (0, .234, -.53 - k * .038), (.056, .01, .014), POLY)
g.Z("BarrelStepA", (0, .17, -1.14), .03, .07, DARK); g.Z("BarrelStepB", (0, .17, -1.6), .24, .07, STEEL); g.Z("BarrelStepC", (0, .17, -1.74), .03, .076, DARK)
for k in range(6): g.Z("BarrelGroove%d" % k, (0, .17, -1.51 - k * .035), .008, .0715, BLACK)
g.B("BrakeWingL", (-.05, .17, -1.93), (.03, .06, .13), DARK, (0, 18, 0)); g.B("BrakeWingR", (.05, .17, -1.93), (.03, .06, .13), DARK, (0, -18, 0))
for k in range(5):                                                                         # bolt body flutes + a swept knob arm
    g.B("BoltFlute%d" % k, (.0475, .182, -.26 - k * .02), (.004, .03, .008), BLACK)
k0 = len(g.group("Handle")["parts"]); g.B("MagRibF", (0, .01, -.396), (.05, .09, .006), DARK); g.slot(.01, -.345, .07, .03, .0355, (-1, 1))
g.group("Mag")["parts"] += g.group("Handle")["parts"][k0:]; del g.group("Handle")["parts"][k0:]     # they ride the mag (they hung in the air in the reload)
g.cut(r"^Camo.*$")
for p in [p for gr in g.g for p in gr.get("parts", []) if p["slot"] == "Furniture"]: p["color"] = "3f4532"     # the old olive went lime under the look
out["Longbow"] = g

# ---------------------------------------------------------------- Nova: violet, bone enamel + brass, a caged specimen core on the back
g = Gun("Nova")
VIO, ENAMEL = ("Glow", "7a3fd0"), ("Furniture", "8d8468")
for gr in g.g:
    for p in gr.get("parts", []):
        if p["glow"]: p["color"] = VIO[1]
        if p["slot"] == "Accent": p["color"] = "9a7434"
g.recolor(r"^(SidePanel[LR]|RearCap)$", *ENAMEL)
g.recolor(r"^Tape\d$", "Furniture", "4a3328"); g.recolor("TapeFlap", "Furniture", "4a3328")
g.recolor(r"^(Seg\d+)$", "Brass", "8a6a34")
g.saw(.135, -.2, .09, .024, .0655, ("Accent", "5a2f86"))
jy, jz = .145, .165                                                                        # the specimen jar behind the receiver
g.Z("JarCollar", (0, jy, .105), .026, .124, BRASS); g.Z("JarCollarRim", (0, jy, .118), .01, .134, DARK)
g.Z("JarGlass", (0, jy, jz), .1, .112, ("Glass", "8a6ab0")); g.O("JarDome", (0, jy, jz + .05), .112, ("Glass", "8a6ab0"))
g.O("JarCore", (0, jy, jz), .054, VIO, "Handle", True)
for k, (x, y, z) in enumerate(((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (.6, .6, .5), (-.6, .6, .5), (.6, -.6, .5), (-.6, -.6, .5), (.6, .6, -.5), (-.6, .6, -.5), (.6, -.6, -.5), (-.6, -.6, -.5))):
    L = math.sqrt(x * x + y * y + z * z); d = [x / L, y / L, z / L]
    g.rod("JarSpike%d" % k, [d[0] * .02, jy + d[1] * .02, jz + d[2] * .02], [d[0] * .038, jy + d[1] * .038, jz + d[2] * .038], .006, VIO)
    g.O("JarBud%d" % k, (d[0] * .039, jy + d[1] * .039, jz + d[2] * .039), .011, ("Accent", "c9a0ff"))
for k in range(4):                                                                         # brass cage ribs + back plate
    a = math.radians(45 + 90 * k); x, y = math.sin(a) * .06, jy + math.cos(a) * .06
    g.B("CageRib%d" % k, (x, y, jz + .012), (.014, .008, .13), BRASS, (0, 0, -math.degrees(a)))
g.ring("CageRing", (0, jy, jz + .03), .06, 16, (.026, .006, .012), BRASS)
g.Z("JarCap", (0, jy, jz + .1), .018, .05, BRASS); g.Z("JarCapKnob", (0, jy, jz + .112), .014, .032, DARK)
g.tube("HoseA", [(-.05, jy - .03, .12), (-.085, jy - .035, .06), (-.09, jy - .04, -.12), (-.088, jy - .03, -.3), (-.062, jy - .02, -.37)], .022, ("Polymer", "26272a"))
g.tube("HoseB", [(.05, jy - .03, .12), (.085, jy - .035, .06), (.09, jy - .04, -.12), (.088, jy - .03, -.3), (.062, jy - .02, -.37)], .022, ("Polymer", "26272a"))
for s in (-1, 1):
    for z in (.02, -.12, -.26): g.Z("HoseClamp%d_%d" % (s, int(z * 100)), (s * .089, jy - .038, z), .012, .03, BRASS)
g.marker("Core", (0, jy, jz))
out["Nova"] = g

# ---------------------------------------------------------------- Arc Coil: hazard yellow, brighter blue, a stock that is held on
g = Gun("ArcCoil")
HAZ = ("Furniture", "7a5f26")
for gr in g.g:
    for p in gr.get("parts", []):
        if p["glow"]: p["color"] = "38b4ff"
        if p["slot"] == "Accent": p["color"] = "b8702c"
g.recolor(r"^SidePanel[LR]$", *HAZ)
g.cut(r".*(Slot|Vent|Louv).*", None, lambda p: abs(abs(p["cf"][0]) - .07) < .012 and p["cf"][2] > -.45)
g.each(r"^Toggle.*", lambda p: p["cf"].__setitem__(1, p["cf"][1] - .03))
for s in (-1, 1):                                                                          # hazard stripes on the yellow plate, ceramic insulators
    for k in range(4): g.B("Stripe%d_%d" % (s, k), (s * .0712, .16, -.35 + k * .045), (.003, .09, .018), BLACK, (30, 0, 0))
    for k in range(4): g.X("Insulator%d_%d" % (s, k), (s * .058, .105, -.55 - k * .11), .03, .034, ("Bone", "b9ad90"))
    for k in range(4): g.X("InsulatorCap%d_%d" % (s, k), (s * .074, .105, -.55 - k * .11), .008, .022, BRASS)
g.B("CageBar", (0, .092, -.71), (.07, .016, .46), HAZ); g.B("CageBarTrim", (0, .081, -.71), (.05, .008, .42), DARK)
g.recolor(r"^Cap(Top|Left|Right)EndCap(Rear|Front)$", "Brass", "9a7434")
g.recolor(r"^(StockTopBar|StockBottomBar|StockStrut)$", "SteelDark", "34373a")
g.B("StockBracket", (0, .1, .058), (.06, .24, .022), DARK); g.B("StockKnee", (0, .02, .085), (.036, .05, .05), DARK)
g.recolor(r"^(Cheek.*|.*CheekPad.*)$", *HAZ) if any(re.match("Cheek", p["name"]) for gr in g.g for p in gr.get("parts", [])) else None
g.tube("LeadL", [(-.07, .2, -.46), (-.1, .25, -.4), (-.06, .262, -.32), (.02, .258, -.28)], .014, ("Accent", "a03028"))
g.tube("LeadR", [(.07, .2, -.46), (.1, .25, -.4), (.075, .262, -.33), (.045, .262, -.3)], .014, ("Polymer", "1c1d20"))
g.cut("^StockBrace$"); g.rod("StockBrace", (0, .19, .7), (0, .0, .4), .024, DARK)
out["ArcCoil"] = g

# ---------------------------------------------------------------- Thumper: plain walnut, no slivers, the stock joined
g = Gun("Thumper")
g.cut(r"^(Checker.*|.*Bevel.*|StockLine.*|FrontWear|ForeEndGroove\d|WristWear)$", None, lambda p: p["slot"] == "Wood")
for gr in g.g:
    for p in gr.get("parts", []):
        if p["slot"] in ("Furniture", "Wood"): p["slot"], p["color"] = WALNUT
g.each("Wrist", lambda p: (p["size"].__setitem__(2, .3), p["cf"].__setitem__(2, .15)))
g.B("WristCollar", (0, .17, .012), (.108, .13, .024), DARK)
g.B("StockPlateL", (-.056, .13, .36), (.006, .12, .17), GRIP); g.B("StockPlateR", (.056, .13, .36), (.006, .12, .17), GRIP)
g.saw(.2, -.12, .1, .05, .0715, ("Accent", "c46a22"))
for z in (-.42, -.6, -.8): g.Z("BarrelBand%d" % int(-z * 100), (0, .2, z), .022, .172, DARK, "Barrels")
g.Z("MuzzleLip", (0, .2, -.94), .04, .178, DARK, "Barrels")
g.cut(r"^(Bore|MuzzleFace|BoreDeep|Rifling\d)$", "Barrels"); g.cut("^StockToe$")
g.Z("MuzzleFace", (0, .2, -.961), .004, .176, STEEL, "Barrels"); g.Z("Bore", (0, .2, -.9625), .004, .136, BLACK, "Barrels")
g.ring("MuzzleCrown", (0, .2, -.966), .076, 16, (.032, .016, .014), DARK, "Barrels")
# breech: a real chamber mouth (the round slid into a solid grey disc), rim ring round it; the round's bands stand clear of each other
g.cut("^(BreechRing|Extractor)$", "Barrels"); g.Z("Breech", (0, .2, -.318), .034, .176, DARK, "Barrels"); g.Z("ChamberMouth", (0, .2, -.3005), .003, .152, BLACK, "Barrels")
g.ring("BreechLip", (0, .2, -.301), .083, 16, (.034, .014, .006), STEEL, "Barrels")
g.cut(".*", "Shell1")
g.Z("Shell1Body", (0, .2, -.43), .14, .126, ("Furniture", "3f4632"), "Shell1"); g.Z("Shell1Rim", (0, .2, -.308), .012, .142, ("Brass", "7c6034"), "Shell1")
g.Z("Shell1Brass", (0, .2, -.34), .06, .132, ("Brass", "6e5430"), "Shell1"); g.Z("Shell1Primer", (0, .2, -.3015), .003, .03, DARK, "Shell1"); g.Z("Shell1Band", (0, .2, -.43), .022, .131, ("Accent", "94521f"), "Shell1")
g.O("Shell1Nose", (0, .2, -.5), .126, ("Furniture", "3f4632"), "Shell1"); g.Z("Shell1Fuze", (0, .2, -.562), .02, .05, STEEL, "Shell1")
out["Thumper"] = g

# ---------------------------------------------------------------- Hammer: boxy vented jacket, skeleton stock, open ammo box, moving belt, irons
g = Gun("Hammer")
g.cut(r"^(Optic.*|RearSightOptic|FrontSightDot|BarrelFin\d+|ShroudRing\d|ShroudBar\d|Carry.*|Bipod.*|Stock.*|CheekPad|ShoulderRest.*|Handguard.*|HGVent.*|RailRib\d|RailBase|Rivet[LR][1356]|GasBlock.*|Brake.*)$")
g.cut(r".*", "Mag")
TAN = ("Accent", "a8743a")
# jacket: a square block split by a seam, long cut-outs with the bronze barrel inside them, a fat stepped muzzle
g.cut("^Barrel$"); g.Z("Barrel", (0, .2, -1.0), .94, .062, ("Brass", "6e5430"))
for s in (-1, 1): g.B("JacketSide%d" % s, (s * .062, .2, -.9), (.016, .05, .66), DARK)
g.B("JacketTop", (0, .262, -.9), (.14, .03, .66), STEEL); g.B("JacketBot", (0, .134, -.9), (.14, .04, .66), STEEL)
for k in range(6):
    z = -.585 - k * .126
    for s in (-1, 1): g.B("JacketRib%d_%d" % (s, k), (s * .064, .198, z), (.018, .1, .028), STEEL)
for s in (-1, 1): g.B("JacketShadow%d" % s, (s * .03, .2, -.9), (.004, .096, .64), BLACK); g.B("JacketTrim%d" % s, (s * .071, .281, -.9), (.008, .012, .66), TAN)
g.B("JacketSpine", (0, .284, -.9), (.05, .02, .62), DARK)
for k in range(7): g.B("SpineCut%d" % k, (0, .2945, -.66 - k * .08), (.028, .004, .04), BLACK)
g.B("JacketCollar", (0, .2, -.578), (.156, .18, .03), DARK); g.B("JacketNose", (0, .2, -1.245), (.15, .17, .04), DARK)
g.B("MuzzleBlock", (0, .2, -1.45), (.1, .11, .2), DARK); g.B("MuzzleBlockTop", (0, .258, -1.45), (.07, .012, .16), STEEL); g.Z("MuzzleNeck", (0, .2, -1.31), .1, .078, STEEL)
g.slot(.2, -1.42, .06, .03, .0505); g.slot(.2, -1.49, .06, .03, .0505); g.B("MuzzleTopCut", (0, .265, -1.45), (.04, .003, .1), BLACK)
g.Z("MuzzleRim", (0, .2, -1.555), .02, .084, STEEL); g.Z("MuzzleBore", (0, .2, -1.5665), .004, .044, BLACK)
g.marker("Muzzle", (0, .2, -1.567))
# receiver: raised plates + the mark, an angled top cover with a carry loop
for s in (-1, 1):
    g.B("SidePlate%d" % s, (s * .073, .165, -.1), (.01, .085, .26), GRIP); g.B("SidePlateTrim%d" % s, (s * .076, .212, -.1), (.008, .008, .27), DARK)
g.saw(.16, -.1, .12, .04, .0795, TAN, 5)
g.B("CoverSpine", (0, .316, -.35), (.06, .016, .26), DARK)
for k in range(4): g.B("CoverCut%d" % k, (0, .3245, -.27 - k * .055), (.036, .003, .024), BLACK)
g.B("LoopFoot", (.075, .25, -.545), (.03, .05, .04), DARK); g.rod("LoopArm", (.085, .26, -.545), (.13, .34, -.56), .022, STEEL); g.rod("LoopArmB", (.085, .26, -.7), (.13, .34, -.7), .022, STEEL); g.B("LoopBar", (.133, .345, -.63), (.03, .03, .2), GRIP)
g.B("LoopFootB", (.075, .25, -.7), (.03, .05, .04), DARK)
g.irons((.37, -.2, .31), (.37, -1.2, .292), gap=.034, post=.018)
# fore grip closer in, under the jacket
g.cut(r"^(ForegripMount|ForegripScrew|Body|Cap|Groove\d)$"); g.cut(r"^Insert[LR]$", None, lambda p: p["cf"][2] < -.5)
g.B("ForegripMount", (0, .105, -.78), (.06, .024, .1), DARK); g.B("Foregrip", (0, .02, -.78), (.07, .16, .08), ("Furniture", "3d4045"))
for k in range(3): g.B("ForegripGroove%d" % k, (0, .06 - k * .04, -.823), (.06, .012, .006), BLACK)
g.B("ForegripFoot", (0, -.064, -.78), (.08, .018, .092), DARK); g.marker("LeftGrip", (0, .01, -.78))
# skeleton stock
g.Z("StockTube", (0, .2, .33), .54, .07, STEEL)
for k in range(5): g.Z("StockTubeRing%d" % k, (0, .2, .13 + k * .07), .014, .078, DARK)
g.rod("StockStrut", (0, .14, .085), (0, -.0, .6), (.04, .034), DARK); g.B("StockRib", (0, .13, .42), (.034, .13, .034), DARK)
g.B("StockButt", (0, .1, .615), (.09, .28, .06), ("Furniture", "3d4045")); g.B("StockButtPlate", (0, .1, .65), (.1, .3, .02), DARK); g.B("ButtPadB", (0, .1, .67), (.1, .29, .03), POLY)
for k in range(4): g.B("ButtRidge%d" % k, (0, .01 + k * .06, .672), (.102, .012, .032), GRIP)
g.cut(r"^(ButtPad|PadRidge\d|PadScrew.*)$")
g.B("StockCheek", (0, .243, .4), (.08, .026, .24), GRIP); g.B("StockAdapter", (0, .19, .075), (.12, .13, .03), DARK)
# open steel ammo box: floor, four walls, a hinged lid leaning back, a window; plain painted metal (the old one was cloth)
OD = ("Furniture", "454b38"); m = "Mag"; bx, by, bz, w, h, d = -.02, -.085, -.38, .15, .18, .24
g.B("MagBody", (bx, by - h / 2, bz), (w, .014, d), OD, (0, 0, 0), m)
for s in (-1, 1): g.B("BoxWallX%d" % s, (bx + s * (w / 2 - .006), by, bz), (.012, h, d), OD, (0, 0, 0), m); g.B("BoxWallZ%d" % s, (bx, by, bz + s * (d / 2 - .006)), (w, h, .012), OD, (0, 0, 0), m)
for s in (-1, 1):
    for k in (-1, 0, 1): g.B("BoxRib%d_%d" % (s, k), (bx + s * (w / 2 + .003), by, bz + k * .075), (.008, h * .86, .016), OD, (0, 0, 0), m)
    g.B("BoxRim%d" % s, (bx + s * (w / 2), by + h / 2, bz), (.016, .014, d + .014), DARK, (0, 0, 0), m); g.B("BoxRimZ%d" % s, (bx, by + h / 2, bz + s * d / 2), (w + .014, .014, .016), DARK, (0, 0, 0), m)
g.B("BoxFloorDark", (bx, by - h / 2 + .012, bz), (w - .03, .008, d - .03), BLACK, (0, 0, 0), m)
g.B("BoxWindow", (bx - w / 2 - .004, by - .01, bz), (.004, .1, .05), BLACK, (0, 0, 0), m)
for k in range(4): g.Z("WindowRound%d" % k, (bx - w / 2 - .003, by + .025 - k * .024, bz), .046, .02, BRASS, m)
for k in range(5):                                                                         # the belt folded in the box, seen from above
    g.Z("Folded%d" % k, (bx - .045 + k * .022, by + h / 2 - .028, bz + .01), .1, .022, BRASS, m); g.Z("FoldedTip%d" % k, (bx - .045 + k * .022, by + h / 2 - .028, bz - .06), .04, .014, ("Accent", "8a4a2a"), m)
g.B("BoxLatch", (bx, by + .02, bz - d / 2 - .006), (.034, .06, .012), STEEL, (0, 0, 0), m); g.X("BoxLatchPin", (bx, by + .05, bz - d / 2 - .012), .042, .012, STEEL, m)
g.B("BoxHanger", (bx + .04, by + h / 2 + .03, bz), (.03, .05, .12), DARK, (0, 0, 0), m)
# belt: 8 rounds from the box up the left side into the feed tray (1 = box end), joined by links; Viewmodel feeds it each shot
path = [(-.052, .006), (-.07, .03), (-.084, .057), (-.093, .086), (-.098, .116), (-.1, .146), (-.094, .175), (-.076, .196)]
for k, (x, y) in enumerate(path):
    i = k + 1
    nx, ny = path[min(k + 1, len(path) - 1)]; px, py = path[max(k - 1, 0)]
    tilt = math.degrees(math.atan2(nx - px, ny - py))
    g.Z("Round%dCase" % i, (x, y, -.37), .1, .026, BRASS, m); g.Z("Round%dBullet" % i, (x, y, -.437), .038, .017, ("Accent", "8a4a2a"), m)
    g.B("Link%d" % i, (x - .004, y + .004, -.36), (.012, .03, .034), DARK, (0, 0, -tilt), m)
g.B("FeedGuide", (-.09, .145, -.45), (.05, .12, .012), DARK); g.B("FeedGuideB", (-.09, .145, -.3), (.05, .12, .012), DARK); g.B("FeedRoof", (-.085, .222, -.375), (.05, .014, .16), DARK)
g.cut(r"^FeedTray(Lip)?$")
out["Hammer"] = g

for n in ("Mauler", "Thumper", "ArcCoil", "Nova"):                                          # the notch was narrower than the post looks
    for side, s in (("Left", -1), ("Right", 1)): out[n].each("^RearSight%s$" % side, lambda p: p["cf"].__setitem__(0, p["cf"][0] + s * .007))
def _dot(p): p["size"] = [.002] * 3; p["glow"] = False; p["slot"] = "Polymer"; p["color"] = "17181a"; p["cf"][2] = -.64
out["Longbow"].each("^FrontSightDot$", _dot)
# ---------------------------------------------------------------- Ranger + Patriot: a wide rear ring level with the post tip, so the
# aim is flat and the whole front sight shows through it (user 2026-11-25: only its top showed)
for n, y, wy in (("Ranger", .285, .276), ("Patriot", .3305, .318)):
    g = Gun(n, False); z = next(p["cf"][2] for gr in g.g for p in gr.get("parts", []) if p["name"] == "RearSightAperture")
    g.cut(r"^RearSight(Drum.*|Aperture)$")
    g.ring("RearSightRing", (0, y, z), .033, 14, (.0165, .008, .018), DARK)
    g.B("RearSightAperture", (0, y, z), (.05, .05, .004), BLACK)
    g.each(r"^RearSightWing[LR]$", lambda p: (p["size"].__setitem__(1, .078), p["cf"].__setitem__(1, wy), p["cf"].__setitem__(0, (1 if p["cf"][0] > 0 else -1) * .045)))
    g.B("RearSightFoot", (0, y - .046, z), (.084, .03, .04), DARK)
    out[n] = g

# the starter pistol: the Glock-style rebuild (tools/design/glock_preview.py, user 2026-11-26 "bring the pistol in game")
class _Kit:
    def __init__(self, name, g): self.name, self.g = name, g
out["Pistol"] = _Kit("Pistol", gunkit.load(os.path.join(ROOT, "assets", "design", "OutbreakGuns", "glock-preview.luau"))["Pistol"])

# the night look lifts bright brass to lemon yellow: everything warm one step darker
WARM = {"b88e40": "7c6034", "d9a21b": "8a6420", "9a7434": "6e5430", "8a6a34": "664e2c", "c46a22": "94521f", "a8743a": "855c30"}
for x in out.values():
    if x.name in ("Ranger", "Patriot"): continue
    for gr in x.g:
        for p in gr.get("parts", []):
            p["color"] = WARM.get(p["color"], p["color"])
guns = {n: x.g for n, x in out.items()}
for n, gr in guns.items():
    print(n, sum(len(q.get("parts", [])) for q in gr))
gunkit.dump(guns, os.path.join(ROOT, "src", "server", "Build", "BoxKit.luau"), VERSION,
            "-- generated by tools/design/box_guns.py from the Claude Design box guns: BuildModels takes these instead of ArmouryKit's")
