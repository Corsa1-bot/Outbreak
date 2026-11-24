# Claude Design briefs for the armoury box guns (vault/armoury.md), one file per gun in assets/design/OutbreakGuns.
# Shares the rules block of brief-ranger.md (primitive kit, palette slots, grip origin, markers).
# Run: python tools/design/box_gun_briefs.py
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "design", "OutbreakGuns")
base = open(os.path.join(OUT, "brief-ranger.md"), encoding="utf-8").read()
RULES = base[: base.index("- Top-level groups")].replace(
    "Build ONE new wall-buy gun", "Build ONE new BOX gun (rare, from the mystery box: MORE detail than our wall guns)")
STYLE = base[base.index("- Style:"): base.index("RANGER (")]

OPTIC = ("- Sights: an OPTIC. Inside it put two tiny marker parts on its centre line: RearSightOptic (a 0.01 x 0.01 x 0.004 "
         "plate, Glass slot, at the rear lens centre) and FrontSightDot (a 0.006 sphere, Glow slot, at the front lens centre). "
         "Our aim-down-sights line runs through the TOPS of these, so keep them exactly on the optic axis, x = 0. Give the "
         "optic real lens tint (Glass) front and rear, a hood and mount screws.\n")
SCOPE = ("- Sights: a long SNIPER SCOPE. Inside it put two tiny marker parts on its centre line: RearSightOptic (a 0.01 x 0.01 x "
         "0.004 plate, Glass slot, at the rear lens centre) and FrontSightDot (a 0.006 sphere, Glow slot, at the front lens "
         "centre). Our aim line runs through the TOPS of these, keep them exactly on the scope axis, x = 0. The scope: big "
         "objective bell, turrets (elevation on top, windage on the right, parallax on the left), eyepiece with a rubber cup, "
         "2 rings on a rail, lens tint (Glass) front and rear.\n")
IRONS = ("- Sights: a front post named FrontSight* (~0.016 wide) and a rear notch: two posts named RearSightLeft / RearSightRight "
         "either side of x=0. Tops of the rear posts and of the front post = the sight line.\n")
LADDER = ("- Sights: a flip-up LADDER sight on top: its notched top bar named RearSight* (two posts either side of x=0) and a "
          "front blade named FrontSight* near the muzzle. Tops of these = the sight line.\n")
MARK = ("Markers (empty Object3D via X): Grip (0,0,0); Muzzle (end of the muzzle device on the bore line); LeftGrip ({lg}); "
        "EjectionPort (right side of the receiver where casings fly out).")


def brief(key, groups, sights, body, glow=True):
    r = RULES.replace("`ranger-kit.js`", "`" + key.lower() + "-kit.js`")
    if glow:
        r = r.replace("ShellRed [0x8e2a22, 0.6, 0] (Accent/Furniture", "ShellRed [0x8e2a22, 0.6, 0], Glow [0x8c1e1e, 0.4, 0] (Accent/Furniture")
        r = r.replace("Add `const PI = Math.PI;",
                      "In tools().M give Glow an emissive: `if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 1; }`. Add `const PI = Math.PI;")
    g = "- Top-level groups (the converter keys on these names; contents in gun space):\n" + "".join("  - " + l + "\n" for l in groups)
    tail = ("\nAfter building, show it next to the Pistol (barrel pointing left, right side facing camera) on a dark background "
            "with a turntable, plus 2 close-ups of its most detailed parts.\n\n"
            f"Go ahead and build it now, in this order: copy PAL/tools + new slots + PI/RAKE, {key}, then the scenes. End the file "
            f"with `export const KIT = {{ {key} }};`. Don't stop after copying the starter.\n")
    text = r + g + sights + STYLE + body + tail
    with open(os.path.join(OUT, "brief-" + key.lower() + ".md"), "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(key, len(text))


brief("Hammer", [
    "Handle: everything fixed (receiver, barrel, shroud, stock, grips, bipod, rail, optic).",
    "Mag: the 100-round box (drops out on reload) under the receiver with a short visible belt of 5-6 brass rounds going up into the feed tray.",
    "Bolt: the side charging handle (snaps back on an empty reload).",
    MARK.format(lg="centre of the LEFT palm on a vertical foregrip under the handguard front")], OPTIC,
    """HAMMER (~200-260 parts, SHOWPIECE): a heavy general-purpose machine gun, the top conventional gun in the game, our own design (no real brand). Overall ~2.8 long, massive.
- Big squared receiver with a hinged feed cover (latch, rivets, seams), a long finned heavy barrel inside a ventilated shroud, a big slotted muzzle brake, a carry handle over the barrel, FOLDED bipod legs along the shroud, a picatinny rail on top with a compact red-dot OPTIC (see sights).
- Two-tone furniture: stock + grips Furniture = dark grey 0x3d4045, inserts and a cheek pad GripPolymer; a vertical foregrip under the handguard front (LeftGrip on it).
- 100-round box (Mag): olive steel (Sleeve slot), ribbed, latch, carry strap stub, brass belt rounds (Brass) + steel links.
- Wear: chipped paint plates on the edges (lighter Steel), sling swivels + a stub of sling.
- Accent = 0xb88e40 brass (trigger, a few rivets), Glow (red 0x8c1e1e) ONLY on the optic dot.
""")
brief("Brigand", [
    "Handle: everything fixed (receiver, barrel, handguard, stock, grips, rails, optic).",
    "Mag: the curved 30-round magazine (drops out on reload).",
    "Bolt: the charging handle (pulls back on an empty reload).",
    MARK.format(lg="centre of the LEFT palm under the handguard, under the bore, about 0.5 ahead of the grip")], OPTIC,
    """BRIGAND (~180-230 parts, SHOWPIECE): a modern full-auto assault rifle, the best all-rounder, our own design (no real brand). Overall ~2.3 long.
- Upper + lower receiver with seams, takedown pins, a forward assist bump, ejection port with cover; a long free-float slotted handguard (rail sections, a handstop under it near the LeftGrip), a 3-prong flash hider.
- A HOLOGRAPHIC sight OPTIC (boxy window housing, hood, two lens plates, battery cap) on the top rail + a folded-down back-up iron sight behind it.
- Adjustable stock with a cheek riser; two-tone: Furniture = coyote tan 0x8f7a55 on stock/grip/handstop, receiver + handguard dark (SteelDark / Polymer).
- Curved 30-round magazine (Mag, polymer with ribs + a brass round at the top).
- Wear: worn edges (lighter Steel strips), sling swivel + sling stub, a strip of tape on the stock.
- Accent = 0xb88e40 brass, Glow (red 0x8c1e1e) ONLY on the optic dot.
""")
brief("Longbow", [
    "Handle: everything fixed (receiver, barrel, brake, stock, bipod, scope).",
    "Mag: the 5-round detachable box (drops out on reload).",
    "Bolt: the BOLT HANDLE + knob (bolt-action: it rotates up and pulls back after each shot).",
    MARK.format(lg="centre of the LEFT palm under the fore-end, about 0.55 ahead of the grip")], SCOPE,
    """LONGBOW (~180-240 parts, SHOWPIECE): a heavy bolt-action sniper rifle, our own design (no real brand). Overall ~2.9 long.
- Long fluted heavy barrel (SteelDark with lighter flute strips) ending in a big muzzle brake with side ports; a chassis-style receiver with a rail; the bolt-action (Bolt group: handle + knob on the right).
- Precision stock: Furniture = olive drab 0x4f5a34, adjustable cheek riser + butt pad (Polymer), a thumbhole-style pistol grip (GripPolymer).
- A FOLDED bipod under the fore-end, a monopod spike under the butt, sling swivels.
- 5-round box (Mag) under the receiver.
- Wear: chipped edges, a strip of camo tape on the barrel (Cloth/ClothDark wraps).
- Accent = 0xb88e40 brass (screws, trigger), Glow ONLY on the tiny scope dot (0x8c1e1e).
""")
brief("Warden", [
    "Handle: everything fixed (frame, barrel + under-lug, grip, hammer, sights).",
    "Cylinder: the CYLINDER + crane + ejector rod as one group (it swings out to the LEFT on reload about the crane pivot).",
    "Loader: a SPEED LOADER holding 6 rounds (brass bodies + lead tips), placed just behind where the swung-out cylinder sits; we keep it hidden until the reload.",
    "Markers (empty Object3D via X): Grip (0,0,0); Muzzle (end of the barrel on the bore line); Crane (on the crane pivot axis at the front-bottom of the cylinder window, the axis runs along Z). NO LeftGrip (one-handed)."], IRONS,
    """WARDEN (~150-200 parts, box gun): a heavy .357 double-action REVOLVER, 6-shot, our own design (no real brand). Overall ~0.75 long (bigger than our Pistol), same grip size and rake.
- Frame (Steel), a 4-5 inch barrel with a full under-lug and a ventilated top rib (front ramp post FrontSight*, rear adjustable notch RearSightLeft/Right on the top strap).
- Fluted 6-shot cylinder (Cylinder group: body, 6 flutes, 6 chamber mouths + 6 brass case heads at the back, the crane arm, the ejector rod + star).
- Exposed HAMMER with a checkered spur, a cylinder release latch on the left, trigger guard + trigger (Accent).
- Grip: wooden panels (Furniture = walnut 0x7a5636) with checkering + a brass medallion (Accent).
- Speed loader (Loader group): black knurled body (Polymer) with 6 rounds.
- Wear: holster wear on the muzzle and cylinder edges (lighter Steel strips). Accent = 0xb88e40 brass. No Glow.
""", glow=False)
brief("Mauler", [
    "Handle: everything fixed (receiver, barrel, handguard, stock, grips, rail, sights).",
    "Mag: the 10-round DRUM magazine (drops out on reload) under the receiver.",
    "Bolt: the charging handle on the left (snaps back on an empty reload).",
    MARK.format(lg="centre of the LEFT palm on the handguard under the barrel, about 0.45 ahead of the grip")], IRONS,
    """MAULER (~170-220 parts, box gun): a drum-fed fully automatic COMBAT SHOTGUN, brutal and chunky, our own design (no real brand). Overall ~2.2 long.
- Bulky ribbed receiver with rivets, a thick barrel under a heat shield (rows of holes), a toothed breaching muzzle, a top carry rail with flip-up irons.
- 10-round DRUM (Mag): a fat round drum with a window strip showing red shells (ShellRed + Brass bases), ribs, a latch.
- Two-tone polymer: Furniture = dark green-grey 0x3c463c, GripPolymer inserts; a fixed stock with a thick recoil pad.
- Wear + a red warning stripe plate near the safety. Accent = 0x8e2a22 shell red. No Glow.
""", glow=False)
brief("Rattler", [
    "Handle: everything fixed (receiver, barrel, shroud, stock, grips, rail, optic).",
    "Mag: the straight 40-round magazine (drops out on reload), just ahead of the trigger guard.",
    "Bolt: the charging handle (pulls back on an empty reload).",
    MARK.format(lg="centre of the LEFT palm on the short angled foregrip / handstop under the front")], OPTIC,
    """RATTLER (~150-200 parts, box gun): a compact very-high-rate submachine gun, light and fast, our own design (no real brand). Overall ~1.4 long with the stock extended.
- Compact boxy receiver with seams and pins, a short barrel inside a slotted shroud, a compensator, a short top rail with a mini red-dot OPTIC (open reflex).
- A folding wire stock (extended), a pistol grip, an angled foregrip / handstop under the front (LeftGrip on it), a sling loop.
- 40-round straight mag (Mag).
- Two-tone: Furniture = olive drab 0x4f5a34 on grip + foregrip + mag base, receiver SteelDark, hazard-yellow details (Accent 0xd9a21b) on the charging handle tip + selector.
- Wear on the edges. Glow (red 0x8c1e1e) ONLY on the optic dot.
""")
brief("Thumper", [
    "Handle: everything fixed (frame, stock, grips, ladder sight, top lever).",
    "Barrels: the single fat 40mm BARREL (+ its fore-end) that swings down when the launcher breaks open; its pivot is the hinge pin.",
    "Shells: one sub-group named Shell1 = the 40mm GRENADE sitting in the chamber (Body olive 0x4a5236 via Sleeve slot, Brass case base, a yellow Accent band).",
    "Markers (empty Object3D via X): Grip (0,0,0); Hinge (on the hinge-pin axis, x = 0, front-bottom of the frame where the barrel pivots); Muzzle (barrel mouth centre); LeftGrip (centre of the LEFT palm on the fore-end under the barrel); EjectionPort (just behind the breech face, top centre)."],
    LADDER,
    """THUMPER (~150-200 parts, box gun): a single-shot BREAK-ACTION 40mm GRENADE LAUNCHER, stubby classic launcher feel, our own design (no real brand). Overall ~1.5 long.
- A fat short barrel (SteelDark, ~0.16 diameter, rifling rings at the mouth) on a steel frame, a top-lever latch, a big folding ladder sight, trigger guard + trigger.
- WOOD furniture (Furniture = walnut 0x7a5636): a short stock with a thick rubber butt pad (Polymer) and a fore-end under the barrel (LeftGrip on it).
- Sling swivels, blank stamped plates (no text), wear on the edges. Accent = 0xd9a21b yellow (the grenade band only), brass elsewhere via Brass. No Glow.
""", glow=False)
