# Claude Design briefs for Armoury II (assets/design/Armoury2/RESEARCH.md): 5 guns + 5 melee, one file per weapon.
# Each brief is pasted as ONE Claude Design message (vault: one model per message). The project's first message creates
# armoury2-base.js (PAL + tools) from base.js here; every kit copies it verbatim so tools/design/kit_to_parts.mjs reads it.
# Run: python tools/design/armoury2_briefs.py
import os

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "design", "Armoury2")
os.makedirs(OUT, exist_ok=True)

BASE = r"""// Outbreak Armoury II base: palette + tools shared by every kit in this project. 1 unit = 1 stud, Y up, forward = -Z.
const PAL = {
  Skin: [0x6c7862, 0.9, 0], Cloth: [0x69665a, 1, 0], ClothDark: [0x393a33, 1, 0], Leather: [0x3d3026, 0.8, 0],
  Steel: [0x7b7e81, 0.45, 0.35], SteelDark: [0x34373a, 0.5, 0.3], SteelWorn: [0x9a9c9e, 0.35, 0.55],
  Polymer: [0x2a2b29, 0.75, 0], GripPolymer: [0x3e4042, 0.8, 0], Furniture: [0x4a5236, 0.75, 0], Accent: [0xb88e40, 0.45, 0.5],
  Wood: [0x6e5038, 0.8, 0], WoodLight: [0x8a6a46, 0.75, 0], WoodDark: [0x4a3424, 0.85, 0],
  Glass: [0x1b2632, 0.08, 0.3], MagPolymer: [0x5a4a32, 0.35, 0], Brass: [0xb88e40, 0.35, 0.6], Glow: [0xffd27a, 0.5, 0],
  Rubber: [0x1b1b1c, 0.95, 0], Paracord: [0x4d5a3a, 1, 0], Tape: [0x1f1f1f, 0.9, 0], Hazard: [0xd9b21b, 0.6, 0],
  RedPaint: [0x9a1e18, 0.5, 0.1], Orange: [0xd8661c, 0.55, 0], Blood: [0x3a1110, 0.55, 0],
  BladeSteel: [0xaeb4ba, 0.22, 0.9], BladeEdge: [0xe4e8ec, 0.12, 0.95], Hamon: [0xd2d6d8, 0.4, 0.7],
  Ito: [0x1d2230, 0.9, 0], Same: [0xe3dcc6, 0.7, 0], Lacquer: [0x1c1312, 0.25, 0.1], Gold: [0xc49a3a, 0.3, 0.8],
  Silver: [0xc8ccd0, 0.25, 0.85],
};

function tools(THREE, over = {}) {
  const mats = {};
  const M = (n) => {
    if (!mats[n]) {
      const [c0, roughness, metalness] = PAL[n]; const color = over[n] ?? c0;
      const o = { name: n, color, roughness, metalness };
      if (n === 'Glass' || n === 'MagPolymer') { o.transparent = true; o.opacity = n === 'Glass' ? 0.45 : 0.6; }
      if (n === 'Glow') { o.emissive = color; o.emissiveIntensity = 0.8; }
      mats[n] = new THREE.MeshStandardMaterial(o);
    }
    return mats[n];
  };
  const place = (o, p, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) => {
    o.position.set(x, y, z); o.rotation.set(rx, ry, rz); if (p) p.add(o); return o;
  };
  const mesh = (geo, name, m) => {
    const o = new THREE.Mesh(geo, M(m)); o.name = name; o.castShadow = o.receiveShadow = true; return o;
  };
  const B = (p, name, m, w, h, d, ...t) => place(mesh(new THREE.BoxGeometry(w, h, d), name, m), p, ...t);
  const C = (p, name, m, r, h, ...t) => place(mesh(new THREE.CylinderGeometry(r, r, h, 20), name, m), p, ...t);
  const S = (p, name, m, r, ...t) => place(mesh(new THREE.SphereGeometry(r, 16, 12), name, m), p, ...t);
  const G = (p, name, ...t) => { const g = new THREE.Group(); g.name = name; return place(g, p, ...t); };
  const X = (p, name, x, y, z) => { const o = new THREE.Object3D(); o.name = name; return place(o, p, x, y, z); };
  return { THREE, M, B, C, S, G, X };
}

const PI = Math.PI;
const RAKE = -0.26; // pistol-grip rake about X, same as our Pistol
"""

SETUP = ("Outbreak is a Roblox co-op first-person zombie wave game on a dark night gas-station map (rural America, late 80s / "
         "early 90s feel). This project holds Armoury II: 10 new weapons, built as primitive kits our converter turns into "
         "Roblox Parts. First, create the file `armoury2-base.js` with EXACTLY this content and nothing else (no scene yet):\n\n"
         "```js\n" + BASE + "```\n\nJust create that file now; I'll send the weapons one per message after.")

GUN_RULES = """Outbreak (Roblox co-op first-person zombie wave game, dark night gas station, late 80s / early 90s feel). Build ONE new {kind} as a 3D primitive kit in a NEW file `{file}`. Format: copy the whole of `armoury2-base.js` (PAL, tools(), PI, RAKE) verbatim at the top, then one function `{key}(THREE)` that returns the root Group named '{key}', then a scene. Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: ONLY the B / C / S helpers (Box, Cylinder with equal radii, Sphere). No other geometry, no CSG, no textures, no mesh scaling (sizes go in the geometry). Materials ONLY by PAL slot name (override colours with tools(THREE, {{Slot: 0x...}})).
- 1 unit = 1 stud, Y up, muzzle points -Z. Origin = centre of the PISTOL GRIP (0.09 wide x 0.28 tall x 0.12 deep, raked with RAKE about X): the same right hand as our Pistol. Trigger guard just ahead of it.
- Never skinny: our approved bar is the Pistol (grip 0.09 x 0.28 x 0.12) and the belt MG (receiver 0.15 x 0.2, barrel radius 0.03). Use the cross-sections given below; chunky and readable in first person beats realistic slimness.
- Art rules (the user's bar): three depths everywhere (a dark body shell, a raised plate ~0.01-0.02 proud, a trim rail proud of the plate; never one flat face). Two tones + ONE warm accent on about a fifth of the surface, no third colour. Markings are shapes (one bold block marking per side, a sawtooth or chevron cut), not text or noise. Cut-outs sell depth: rounded slots, recessed holes with a screw inside, stepped notches (recesses darker, 0.005+ deep). Bevel strips on edges so they catch a highlight line; panel seams are thin dark gaps. A readable silhouette filled in black. Detail from real sub-parts (screws, pins, springs, seams), never fussy noise. Worn but loved: a few lighter SteelWorn edge-wear strips where hands rub.
"""

MELEE_RULES = """Outbreak (Roblox co-op first-person zombie wave game, dark night gas station, late 80s / early 90s feel). Build ONE new MELEE weapon as a 3D primitive kit in a NEW file `{file}`. Format: copy the whole of `armoury2-base.js` (PAL, tools(), PI, RAKE) verbatim at the top, then one function `{key}(THREE)` that returns the root Group named '{key}', then a scene. Our converter turns every Box/Cylinder/Sphere into a Roblox Part, so:
- Geometry: ONLY the B / C / S helpers (Box, Cylinder with equal radii, Sphere). No other geometry, no CSG, no textures, no mesh scaling. Curves are built from short rotated segments. Materials ONLY by PAL slot name.
- 1 unit = 1 stud, Y up. Origin = centre of the RIGHT hand's grip on the handle; the handle runs along Z and the business end points -Z; the cutting edge faces -Y (down) and the spine/back +Y. Our current knife for scale: handle 0.27 long, radius 0.038-0.046, blade 0.09 tall x 0.02 thick, tip at z = -0.675.
- Art rules (the user's bar): chunky and readable in first person, never skinny. Three depths (body, raised plate, trim). Two tones + ONE accent. Detail from real sub-parts (rivets, pins, wraps, bevels, an edge bevel strip in a lighter slot so the edge catches light), never noise. Worn but loved: a little edge wear, one or two small Blood spatters at most.
"""

SCENE_GUN = ("After building, add a scene: dark background, slow turntable, the gun side-on (right side to camera, muzzle left), "
             "a 1-stud grid floor and a grey reference block 0.09 x 0.28 x 0.12 at the grip origin for scale; plus two close-ups of "
             "{close}.\n\nGo ahead and build it now, in this order: copy the base, {key}(), then the scene. End the file with "
             "`export const KIT = {{ {key} }};`. Don't stop after copying the base.")
SCENE_MELEE = ("After building, add a scene: dark background, slow turntable, the weapon side-on (edge down, tip left), a 1-stud "
               "grid floor and our knife's size as a grey reference bar (0.85 long) beside it; plus two close-ups of {close}.\n\n"
               "Go ahead and build it now, in this order: copy the base, {key}(), then the scene. End the file with "
               "`export const KIT = {{ {key} }};`. Don't stop after copying the base.")

GUN_GROUPS = ("- Top-level groups (the converter keys on these names; contents in gun space): Handle (everything fixed), {groups}. "
              "Markers (empty Object3D via X): Grip (0,0,0); Muzzle (end of the muzzle device on the bore line); LeftGrip ({lg}); "
              "EjectionPort ({ej}).\n")

WEAPONS = [
    dict(key="Kestrel", file="kestrel-kit.js", kind="BOX assault rifle (rare, from the mystery box: more detail than wall guns)",
         groups="Mag (the magazine, BEHIND the grip in the bullpup stock), Bolt (the charging handle)",
         lg="centre of the LEFT palm on the folding foregrip, ~0.42 ahead of the grip, under the bore",
         ej="right side of the stock just behind the grip",
         close="the built-in optic and the see-through magazine",
         body="""KESTREL (~150-200 parts): a BULLPUP assault rifle, our own design (no real brand), compact and futuristic for 1991. Overall ~1.95 long: muzzle z = -1.15, butt plate z = +0.80.
- Shape that reads at a glance: one long sculpted polymer shell from butt to the front of the grip, the action and magazine BEHIND the pistol grip, a built-in carry-handle optic on top, a short barrel sticking out the front with a big flash hider, a big full-hand trigger guard.
- Shell (Furniture override 0x4e5638 olive drab) 0.11 wide x 0.22 tall from z = -0.30 to +0.80, with a raised side plate (Polymer, near-black) over the rear half carrying one bold chevron marking (Accent 0xb88e40 tan), a rubber butt pad (Rubber) with two screws, a cheek-rest ridge on top, sling loops front and rear.
- Magazine (Mag group): curved 30-round mag in SMOKY TRANSLUCENT polymer (MagPolymer) seated in a well at z = +0.18..+0.40, ~0.07 wide x 0.30 tall, with brass rounds (Brass cylinders, stacked in two staggered rows) visible inside it, a steel feed lip and a base plate. Mag release button just behind the well.
- Built-in optic: a long carry-handle body (Polymer) along the top from z = -0.55 to +0.05, ~0.07 wide, the scope tube radius 0.045 through it, front + rear Glass lenses, a rubber eyecup at the rear, a backup notch on top. Inside the tube put two markers: RearSightOptic (a 0.01 x 0.01 x 0.004 plate, Glass slot, at the rear lens centre) and FrontSightDot (a 0.006 sphere, Glow slot, at the front lens centre), both on x = 0: our aim line runs through their tops.
- Barrel (SteelDark radius 0.026) from z = -0.30 to -1.02 with a gas block and a 3-prong flash hider (radius 0.035, 0.13 long) to z = -1.15. Bore y = 0.15.
- Folding vertical foregrip (GripPolymer, ~0.06 x 0.18 x 0.07) hinged under the front of the shell at z = -0.42, folded down, with finger grooves.
- Charging handle (Bolt group): a cocking lever in a slot on the LEFT side of the optic body near z = -0.35.
- Big trigger guard (one moulded loop in front of AND around the grip, like a bullpup), trigger Accent, ambidextrous selector button above the grip.
""" ),
    dict(key="Bulwark", file="bulwark-kit.js", kind="WALL-BUY battle rifle (heavy 7.62)",
         groups="Mag (the 20-round box magazine), Bolt (the charging handle on the LEFT)",
         lg="centre of the LEFT palm under the wooden handguard, ~0.62 ahead of the grip, under the bore",
         ej="right side of the receiver",
         close="the receiver with the charging handle and the folded bipod",
         body="""BULWARK (~150-190 parts): a heavy select-fire BATTLE RIFLE, our own design in the late-70s/80s service-rifle style (no real brand). Overall ~2.65 long: muzzle z = -1.75, butt z = +0.90. It must read HEAVY.
- Receiver (SteelDark) 0.115 wide x 0.20 tall from z = -0.32 to +0.18, bore y = 0.17, with a raised top cover (Steel) 0.105 wide, a bold block marking (Accent brass) on the left magazine-well flank, the ejection port with a spring dust cover on the right, rear aperture sight: ring parts named RearSightDrum* around an empty hole plus a small dark plate named RearSightAperture* in the hole, with an elevation knob. Front sight: a hooded post named FrontSight* (~0.016 wide) on the gas block. Rear ring top and front post top = the sight line, both x = 0.
- Barrel (SteelDark radius 0.03) to z = -1.55, a gas tube above it, a big slotted flash hider (radius 0.042, 0.2 long) to z = -1.75.
- Wood furniture, MODELLED (not a plain part): stock (WoodLight walnut 0x8a6a46) 0.10 wide tapering to a 0.16 tall butt with a steel butt plate + trap door, a cheek swell, two-tone grain bands (thin WoodDark strips along the length), checkering panels on the wrist as small alternating raised squares; a handguard (WoodLight) 0.12 wide x 0.11 tall from z = -0.40 to -0.95 with a row of vent slots (dark recesses) and a steel band at each end.
- Folding bipod (SteelDark) folded under the handguard front: two legs 0.40 long, clamp, spring, rubber feet.
- 20-round straight box magazine (Mag group, Steel) 0.075 wide x 0.32 tall x 0.13 deep, ribbed sides, a slightly wider base plate, seated at z = -0.20.
- Charging handle (Bolt group) on the LEFT side of the receiver front, folded flat. Pistol grip (GripPolymer) with a steel cap, trigger guard + trigger (Accent), selector lever on the left with three detent markings as tiny raised dots. Sling swivels under the butt and the front band.
"""),
    dict(key="Spool", file="spool-kit.js", kind="BOX personal defence weapon (PDW)",
         groups="Mag (the whole helical magazine on top), Bolt (the cocking knob on the left)",
         lg="centre of the LEFT palm on the integrated vertical foregrip, ~0.36 ahead of the grip",
         ej="underside/right of the receiver",
         close="the helical magazine (window + winding key) and the grip/foregrip",
         body="""SPOOL (~150-190 parts): a compact PDW fed by a 100-round HELICAL magazine lying on top of the receiver, our own retro-future 1980s design (no real brand). The helical top magazine is the signature: rare in games.
- Overall ~1.45 long with the stock out: muzzle z = -0.95, butt z = +0.50. Bore y = 0.12.
- Receiver (Steel light grey, a raised SteelDark side plate over it) 0.085 wide x 0.15 tall from z = -0.55 to +0.12, with the trigger group housing in GripPolymer, a cocking knob in a slot on the LEFT (Bolt group), the ejection port underneath, a bold sawtooth marking (Accent brass) on each side plate.
- Integrated vertical foregrip (GripPolymer 0.065 x 0.20 x 0.075) under the front at z = -0.36 with three finger grooves.
- Barrel shroud (SteelDark) ~0.06 square with round cooling holes (dark recesses with no screw) to z = -0.85, a short ported compensator (radius 0.03) to z = -0.95.
- HELICAL MAGAZINE (Mag group): a long cylinder (Polymer, radius 0.085) lying on top of the receiver along Z from z = -0.62 to +0.02, its axis at y = 0.30. Around it: 8 spiral ribs (thin rings, each tilted ~0.12 about X so they read as a helix), a long glass window strip (Glass) on the right side with a stagger of brass rounds (small Brass cylinders lying along Z) visible through it, a front cap with a latch, a rear cap with a big winding key (a T-shaped key on a hub) and a round-count dial (Accent).
- Sights sit on the magazine's top: a rear notch (two posts named RearSightLeft / RearSightRight either side of x = 0) at the rear cap and a front post named FrontSight* at the front cap. Their tops = the sight line.
- Collapsing stock: two round steel rods (radius 0.012) from the receiver back to a rubber-padded butt plate (Rubber + SteelDark) at z = +0.50, a release button.
"""),
    dict(key="Vandal", file="vandal-kit.js", kind="WALL-BUY machine pistol (full auto)",
         groups="Slide (the slide: moves back on every shot), Mag (the 33-round extended magazine), Stock (the folding wire stock, shown UNFOLDED behind the grip)",
         lg="centre of the LEFT palm on the small folding front grip under the frame, ~0.30 ahead of the grip",
         ej="right side of the slide",
         close="the slide with the big fire selector and compensator, and the folding stock hinge",
         body="""VANDAL (~120-160 parts): a full-auto MACHINE PISTOL, our own design (no real brand), a handgun turned into a bullet hose. Same hand and scale as our Pistol: grip 0.09 x 0.28 x 0.12 raked with RAKE.
- Frame (GripPolymer) with a light-rail dust cover, a big squared trigger guard, a small FOLDING FRONT GRIP (SteelDark, 0.05 x 0.15 x 0.05) under the dust cover at z = -0.30, hinged, folded down.
- Slide (Slide group, SteelDark with a raised Steel top plate) 0.075 wide x 0.10 tall from z = +0.12 to -0.52, bore y = 0.11, front + rear cocking serrations (dark recesses), the ejection port on the right, a fixed rear notch (two posts RearSightLeft / RearSightRight either side of x = 0) and a front post FrontSight*; tops = the sight line.
- A big 3-position FIRE SELECTOR on the left of the slide (Accent 0xd9a21b), the one accent colour, with a bold matching block marking.
- Compensator (SteelDark, 0.08 x 0.08 x 0.12) on the muzzle with three top ports (dark recesses), to z = -0.66.
- 33-round extended stick magazine (Mag group, SteelDark with a Polymer base pad) through the grip, sticking ~0.30 out under it, witness holes down its back (recessed dots).
- Folding wire stock (Stock group): two bent steel wire struts (chains of thin cylinders radius 0.009) hinged on the back of the grip, unfolded behind it to a flat butt pad (Rubber 0.04 x 0.16 x 0.05) at z = +0.58, y = 0.02.
"""),
    dict(key="Quarrel", file="quarrel-kit.js", kind="BOX special weapon: a compound hunting CROSSBOW",
         groups="String (the bow string + cables), Arrow (the loaded bolt on the rail), Quiver (4 spare bolts)",
         lg="centre of the LEFT palm under the fore-end of the stock, ~0.55 ahead of the grip",
         ej="the string latch on top of the trigger box (no casing; marks where the string sits drawn)",
         close="the cams/limbs and the loaded bolt's broadhead",
         body="""QUARREL (~170-220 parts): a COMPOUND HUNTING CROSSBOW, our own design (no real brand), rural hunting gear turned zombie killer. Silent; its bolts stick in zombies and burst. Muzzle marker = the bolt tip at rest.
- Stock (Furniture override 0x3f4632 dark olive, a near-black Polymer raised plate) like a rifle stock: pistol grip at the origin, a thumbhole-free butt 0.10 wide to z = +0.75 with a Rubber pad, a cheek riser, a cocking-crank socket at the butt (a steel knob).
- Trigger box (SteelDark) above the grip with the string latch, a safety slider (Accent 0xc8862a burnt orange) on top. Barrel/flight rail (Polymer) 0.07 wide from z = -0.05 to -1.20 with a centre groove for the bolt, a fore-end grip area underneath with grooves.
- Riser (SteelDark, 0.38 wide x 0.10 tall x 0.08) across the front at z = -1.05, a foot stirrup loop (Steel tube chain) in front of it.
- Split limbs: on EACH side two parallel flat bars (Polymer 0.03 thick x 0.05 tall x 0.42 long) swept back and out from the riser to the cams at x = +-0.42, z = -0.80; limb pockets at the riser; the outer limb ends with an Accent cap.
- Cams: at each limb tip a pair of thick wheels (SteelDark, radius 0.07, 0.025 thick, flat disc lying in the XZ plane) with an axle and an offset idler hole.
- String group: the drawn string (thin dark cylinders radius 0.006) from each cam to the latch at z = -0.12, and the crossing cables from cam to cam.
- Arrow group: the loaded bolt in the rail groove: carbon shaft (Polymer radius 0.012) z = -0.12 to -1.25, three vanes (Accent) at the back, a steel broadhead with three blades (BladeSteel) at the front, a small red Glow band behind the head (the explosive charge).
- Quiver group: a 4-bolt quiver clipped under the front of the rail (a Polymer hood holding 4 broadheads, two clips around the shafts).
- Scope on a rail over the trigger box: tube radius 0.04, front/rear Glass, an eyecup, turrets; markers RearSightOptic (0.01 x 0.01 x 0.004 plate, Glass) at the rear lens centre and FrontSightDot (0.006 sphere, Glow) at the front lens centre, both on x = 0.
"""),
]

MELEE = [
    dict(key="Knuckler", file="knuckler-kit.js", slot="KNIFE-SLOT replacement (one-handed, quick)",
         close="the knuckle guard with its studs and the diamond-section blade",
         body="""KNUCKLER (~70-100 parts): a TRENCH KNIFE with a knuckle-duster guard, our own design: stab AND punch. Overall ~0.95 long, tip at z = -0.66, pommel at z = +0.24.
- Handle (WoodDark with raised grip rings in WoodLight) 0.24 long, ~0.045 radius feel (build from boxes/cylinders), 3 finger grooves on the -Y side.
- Knuckle guard (Accent brass 0xb88e40): a D-shaped bow on the -Y side from the crossguard to the pommel (a chain of short boxes ~0.03 thick following a rounded D at y = -0.10), with 4 pyramid studs on its outer face (small boxes rotated 45 deg), bevel strips on its edges.
- Crossguard (brass) short and thick; a skull-crusher pommel nut (SteelDark) with a spike.
- Blade (BladeSteel, blackened ricasso in SteelDark) 0.42 long, double-edged dagger with a DIAMOND cross-section: build it from a central spine ridge plus two bevelled flats each side (boxes rotated about Z), tapering to a sharp point; an edge bevel strip (BladeEdge) along both edges; a fuller near the ricasso.
- Groups: Handle (handle, guard, pommel) and Blade. Markers: Grip (0,0,0), Tip (the point), Knuckles (front face of the stud row: punch hit point).
"""),
    dict(key="Hawk", file="hawk-kit.js", slot="KNIFE-SLOT replacement (one-handed, quick chops)",
         close="the head (edge bevel, spike, lashing) and the paracord wrap",
         body="""HAWK (~70-100 parts): a TACTICAL TOMAHAWK, our own design: chop and hook. Overall ~1.05 long. Here the handle runs from the grip toward -Z and the head sits at the far end: handle end (knob) at z = +0.18, head at z = -0.80.
- Handle (Polymer, ~0.06 x 0.08 oval section built from boxes + cylinders) with a paracord wrap (Paracord, a run of thin tilted rings) over the grip half z = -0.20..+0.15, a flared knob (SteelDark) at the end with a lanyard hole.
- Head (SteelDark body with a raised Steel cheek plate, one bold sawtooth marking in Accent 0xd9a21b): a bearded axe blade on the -Y side (~0.30 tall from the handle, 0.24 long edge along Z, built from stepped boxes so the beard sweeps back), the edge as a BladeEdge bevel strip; a back spike on the +Y side (~0.20 long, tapering, built from 3 stepped boxes); three bolts through the head into the handle; two cut-out lightening holes (dark recesses) in the head.
- Groups: Handle and Head. Markers: Grip (0,0,0), Tip (middle of the edge), Spike (the spike point).
"""),
    dict(key="Tsukiyo", file="tsukiyo-kit.js", slot="MAIN-SLOT melee (two-handed, very strong): the user's HERO piece, it must be stunning",
         close="the tsuba (guard) + habaki + the wrap, and the kissaki (tip) with the hamon",
         body="""TSUKIYO ("moonlit night", ~250-350 parts): a LONG Japanese KATANA, beautifully made, our own design. Overall ~3.25 long: blade 2.35 (tip at z = -2.55), handle 0.85 (kashira end at z = +0.70). Two hands: right hand at the origin just behind the tsuba, left hand near the end.
- Blade (BladeSteel, 0.024 thick at the spine, 0.11 tall at the habaki tapering to 0.08 near the tip) with a gentle SORI curve: build it from ~14 segments along Z, each rotated a little more about X so the tip rises ~0.12 in Y (edge -Y, spine +Y). Each segment: the body, a raised SHINOGI ridge line (a thin Steel strip), a polished EDGE band (BladeEdge) and a wavy HAMON (temper line): a row of small Hamon boxes of alternating heights just above the edge so the line undulates. A proper angled KISSAKI tip (two or three angled boxes + a yokote line). A groove (bo-hi) along the upper blade as a dark recess strip.
- Habaki (Gold) collar at the blade base, with fine diagonal file lines.
- Tsuba (guard): a round plate (SteelDark, radius 0.15, 0.025 thick) lying across the blade, pierced with a CRESCENT MOON and two cloud shapes (Silver inlays + dark recesses so the openwork reads), a raised rim, seppa washers (Gold) either side.
- Tsuka (handle) 0.85 long, oval ~0.075 x 0.09: white SAME (ray skin) underneath, ITO wrap over it (Ito, deep indigo) as the classic diamond pattern: pairs of thin crossed boxes so white diamonds (Same) show between them along the whole handle; menuki ornaments (Gold) under the wrap mid-handle on both sides; fuchi collar (Gold) at the front and a KASHIRA end cap (SteelDark with a Silver moon) at the back; a mekugi peg.
- Saya group (the scabbard, shown BESIDE the sword in the scene, not on it): black LACQUER with a crescent-moon inlay (Silver) and a sageo cord (Ito) tied at the koiguchi, koiguchi + kojiri fittings (Gold).
- Groups: Handle (tsuka + tsuba + habaki), Blade, Saya. Markers: Grip (0,0,0), LeftGrip (on the handle 0.55 behind the origin), Tip (the point), EdgeMid (middle of the edge).
"""),
    dict(key="Firebreak", file="firebreak-kit.js", slot="MAIN-SLOT melee (two-handed, very strong, heavy cleave)",
         close="the head (paint chips, polished edge, pick) and the handle's grip tape + label",
         body="""FIREBREAK (~120-170 parts): the gas station's EMERGENCY FIRE AXE, ripped out of the fire cabinet. Overall ~2.75 long. Two hands: the RIGHT hand at the origin near the bottom of the handle, the left hand 0.65 up the handle; the handle runs toward -Z and the head sits at z = -2.35.
- Handle (WoodLight ash 0x9a7a52 with long WoodDark grain bands, modelled) ~0.075 x 0.10 oval, swelling to a knob at z = +0.30; black grip tape (Tape, a run of thin tilted rings) over z = -0.25..+0.20; a yellow-and-black hazard band (Hazard + Tape alternating blocks) under the head; a cracked red paint sleeve (RedPaint) on the upper third with a few chips showing wood.
- Head (RedPaint body, a raised steel CHEEK plate, two-tone with a polished BladeEdge bevel along the whole cutting edge so it catches light): a big axe blade on the -Y side (edge ~0.42 long along Z, 0.40 deep from the handle), and a PICK on the +Y side (~0.30 long, square section tapering to a point); an eye collar with a steel wedge; the marking is a raised RedPaint plate with a sawtooth top on each cheek (no third colour: red + steel only on the head).
- Groups: Handle and Head. Markers: Grip (0,0,0), LeftGrip (0, 0, -0.65), Tip (the middle of the edge), Pick (the pick point).
"""),
    dict(key="Ripsaw", file="ripsaw-kit.js", slot="MAIN-SLOT melee (two-handed, held to grind: continuous damage)",
         close="the chain bar nose (teeth + sprocket) and the engine side (pull start, muffler)",
         body="""RIPSAW (~200-280 parts): a PETROL CHAINSAW, our own design (no real brand), loud and heavy. The RIGHT hand on the rear trigger handle at the origin, the left hand on the wrap-around top handle; the bar points -Z.
- Engine body (Orange 0xd8661c shell over a Polymer charcoal base; two tones + steel) ~0.34 wide x 0.36 tall x 0.62 long from z = +0.10 to -0.52, centre y = 0.05: a top cover with a raised plate and vent slots (dark recesses), an air-filter cover with a twist knob, a fuel cap (Polymer, knurled ring) and an oil cap, a bold sawtooth marking (Polymer) on each side.
- Rear handle: a closed loop (Polymer) around the origin with a throttle trigger (Orange) and a throttle lockout lever on top; the right hand closes around it like our Pistol grip (0.09 x 0.28 x 0.12 area).
- Wrap-around front handle (SteelDark tube radius 0.022, built from segments) arching over the body at z = -0.30 and down the left side; a CHAIN BRAKE hand guard (Polymer plate) standing in front of it.
- Pull-start on the right side: recoil housing with a T-handle (Rubber) on a short cord.
- Muffler (SteelDark) on the front-right with a perforated heat shield (rows of dark recesses), a spark-arrestor screen.
- Bar (Steel, 0.022 thick x 0.15 tall) from z = -0.52 to -1.75, with two rivets, a lighter wear strip along the edge, a rounded nose with a sprocket (SteelDark cylinder + small teeth).
- Chain group: the chain running around the bar: alternating cutter teeth (SteelWorn, small L-shaped boxes) and tie straps along the top and bottom runs (~2 per 0.1) and around the nose; a few teeth with Blood.
- Groups: Handle (everything fixed), Chain (moves), Brake (the chain-brake guard). Markers: Grip (0,0,0), LeftGrip (on the front handle top centre), Tip (bar nose), Exhaust (muffler outlet).
"""),
]


def main():
    open(os.path.join(OUT, "base.js"), "w", encoding="utf-8").write(BASE)
    open(os.path.join(OUT, "msg-00-setup.md"), "w", encoding="utf-8").write(SETUP)
    for i, w in enumerate(WEAPONS, 1):
        text = (GUN_RULES.format(kind=w["kind"], file=w["file"], key=w["key"])
                + GUN_GROUPS.format(groups=w["groups"], lg=w["lg"], ej=w["ej"])
                + "\n" + w["body"] + "\n" + SCENE_GUN.format(close=w["close"], key=w["key"]))
        open(os.path.join(OUT, f"brief-{i:02d}-{w['key'].lower()}.md"), "w", encoding="utf-8").write(text)
    for i, w in enumerate(MELEE, 6):
        text = (MELEE_RULES.format(file=w["file"], key=w["key"])
                + f"- Slot: {w['slot']}.\n\n" + w["body"] + "\n" + SCENE_MELEE.format(close=w["close"], key=w["key"]))
        open(os.path.join(OUT, f"brief-{i:02d}-{w['key'].lower()}.md"), "w", encoding="utf-8").write(text)
    print("wrote", len(WEAPONS) + len(MELEE), "briefs")


if __name__ == "__main__":
    main()
