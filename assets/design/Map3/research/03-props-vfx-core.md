# Map 3 "THE LAB": props, VFX and the boss containment core (research 03)

Researcher pass, 2026-12-18. Inspiration only: nothing here copies a specific game's assets, names or layouts. The games
were studied for *principles* (how scale, glow and decay read), real facilities for *details* (what the fixtures are).

House rules this catalogue was written against (so builders can take it straight into dawn-build / dawn-vfx):
- Scale: character 5.5 studs ~ 1.8 m, so **1 m ~ 3 studs**. Doors 7-8 tall x 6+ wide, counter 3.5, seat 1.6-1.8,
  ceiling 12-14 (rules.md R1.5). Props <= 6k tris, hero <= 20k, map <= 230k (map-building.md).
- Metal renders near-black at night and the client turns it SmoothPlastic: give steel a palette colour
  (lessons: plate grey 138,145,156). Glass reads near-black at night: use **Ice, T 0.3** (+ a thin frame).
- Neon only on bulbs, beacons, lit sign tubes, screens (R1.6). No red streaks / patches anywhere (moderation): tank fluid,
  spills and stains are green, amber or grey, never red.
- Palette proposal for the map: **one glow family = cold cyan -> sick green** (screens, tank fluid, Cherenkov pool, UV
  reveals drift green), **one accent = hazard amber** (beacons, stripes, cells). UV violet only during a gate sweep.
  The Vault Antechamber's red emergency light stays a zone-1 identity.
- VFX: layers core -> glow -> body -> haze -> particles, rooted in their source (lessons core); grey-on-black textures for
  additive (LightEmission 1); Rate x Lifetime <= ~400 per emitter; <= 3 dynamic lights per effect; skip work past ~80
  studs; sparks are pooled Trail bodies, never a particle shower; cold vapour LightInfluence <= 0.15.
- Library textures already in the repo (Boss/Kit.TEX + lessons/vfx): mist 80766095500800 (Grid2x2, flip it),
  wisps 13013256540 (Grid4x4), flare 10598374841, needle 16171607099 (VelocityParallel + Rotation 90), spark line
  124590371473978 (Rotation 90), ring 139032865080266 (RGBA, SurfaceGui), band 128003806311039, energy 75662060254457
  (grey-on-black filaments), shard 92335526505778, splat 113958952775450, stream 77209575844762 (liquid beam),
  shaft 80374982610574, ash 74722404292384 (tiny = dust), Lightning kit arcs 13780092154 / forks 15742179465.
  Existing modules to reuse: World/Flicker (tag "Flicker"), World/LabZ1FX (zone-1 air: the template for every zone's
  air), FX/ToxicCloud, FX/Lightning, FX/DustPuff, World/Mist.
- Flag for the lead: maps/Lab/DESIGN.md (the user's PDF summary) says rounds 1-20 with The Director at R20; this brief
  says the giant breaks out at **R25**. Section C is written for R25 but every stage table scales (just compress it).

---

## A. Prop catalogue (64 props, by zone)

Format: **Silhouette** | **Size** (studs, W x D x H) | **Materials / colours** | **Sells it** (the 2-3 details that make it
real) | **Build** (low-poly hint: primitives, bevels, what goes in the texture / LookLibrary).

Shared palette names used below: *lab white* (214,216,210, aged toward 196,194,184), *tile grout* (150,152,148),
*plate grey* (138,145,156), *deep steel* (70,76,84), *hazard amber* (214,166,40), *safety yellow* (226,196,60),
*enamel green* (112,140,120, Cold War panels), *rubber black* (34,34,36), *cyan glow* (90,220,230),
*bio green* (120,230,120), *frost* (200,225,235).

### A0. Facility-wide kit (every zone; most-seen, so hero care first - R1.4)

**P01 Caged bulkhead lamp** - Oval dome under a wire cage on a cast base. | 1.2 x 0.6 x 0.8 | Base deep steel, cage
plate grey, lens frosted (Neon bulb inside a T 0.4 lens) | Cage bars cast a slight shadow pattern; a gasket ring between
base and lens; a conduit stub entering the base from the wall. | Cylinder base (8 sides) + hemisphere lens + 4 thin
torus-segment bars as one mesh; bevel the base rim 0.05. Tag Flicker on ~1 in 6.

**P02 Fluorescent strip pendant / troffer** - Long thin box hung on two rods, or a recessed ceiling panel with a
prismatic diffuser. | 8 x 1 x 0.4 (pendant on 2-stud rods) / 4 x 4 troffer | Housing lab white, diffuser frost, end caps
plate grey | One tube visibly dead (dark), diffuser panel hanging open on one hinge in decay areas, cable drooping from
the rod. | Box with inset diffuser (inset 0.05, Neon strip behind a T 0.5 diffuser); rods = thin cylinders into a
ceiling rose (R2.3). Variant "dangling" hangs from one rod at 25 deg.

**P03 Wall-mounted rotating beacon** - Amber dome on a flat wall plate, dome pointing into the room. | 0.9 dia x 1.1 |
Plate deep steel, dome amber glass (T 0.35), inner reflector plate grey | Reflector visible spinning inside the dome;
a cable gland under the plate; a hazard-stripe plate around it. | Lessons: wall-mounted, base flat on a plate, light
spins round the wall normal (never upright on a shelf). Cylinder plate + hemisphere dome + a half-cylinder reflector.

**P04 Hazard sign plates** - Rectangular enamel plates: biohazard trefoil, radiation trefoil, "AUTHORISED PERSONNEL",
sector letters + numbers. | 2 x 0.05 x 1.4 | Lab white / safety yellow enamel, black print, chipped edges | Four
corner rivets, chipped enamel showing grey steel at a corner, slight bend. | One flat plate (bevel 0.03) + atlas decal
(text in texture, never geometry - R1.6). Keep sector codes our own (e.g. "B-3 SPECIMEN").

**P05 Pipe run with flanges + valve wheel** - Paired pipes on wall brackets, bolted flange every ~8 studs, a hand
wheel at junctions. | pipe dia 0.8-1.5, runs any length | Painted service colours: coolant pipes pale cyan-grey, steam
pipes deep steel with insulation lagging (off-white wrap), hazard-amber band at valves | Flanges with 6-8 bolt heads;
lagged sections with a torn lagging flap; flow arrows + band labels. | 8-sided cylinders; flange = short wider cylinder
with bevel; valve wheel = torus + 4 spokes; brackets = U clamps into the wall (R2.3). Steam-vent VFX roots at a torn
lagging gap (V01).

**P06 Cable tray with drooping bundles** - Ladder-style tray under the ceiling, cable bundles sagging out at breaks.
| 2.5 wide x 0.5 deep, runs | Tray plate grey, cables rubber black + one yellow + one blue | A bundle torn loose and hanging
to head height (sparks there, V03); zip-tie rhythm; tray hangers on threaded rods. | Two rails + rungs (one mesh per
8-stud piece); droop = a 6-segment curve mesh. In the server room it is the hero ceiling layer.

**P07 Airtight lab door** - Thick steel leaf in a heavy frame, porthole window, inflatable seal lip around the frame,
interlock light above. | opening 6 x 8, frame 8 x 10 x 1.2 | Leaf lab white, frame plate grey, seal rubber black,
porthole Ice T 0.3 | The black seal bead around the opening (the thing that says "BSL-4"); a two-lamp interlock above
(green / amber); a push-bar or lever handle. | Frame = bevelled box ring; leaf = box with inset panel (0.1) + cylinder
porthole bezel; seal = thin rounded strip. Doors you can't take: jammed half-open, seal deflated and hanging.

**P08 Keycard reader + door status panel** - Small slanted box with slot, two LEDs and a keypad. | 0.7 x 0.3 x 1 |
Deep steel body, amber/green LEDs (tiny Neon), keypad rubber black | Slanted face, card slot recess, worn keys. |
Box + chamfered face (bevel 0.04); used for keycard doors and the Access Code input (puzzle).

**P09 Emergency safety shower + eyewash** - Tall pipe post with an overhead drench head and a pull ring, eyewash bowl
at waist height. | 2.5 x 2.5 x 9 | Safety yellow (pipes + sign), green "EMERGENCY SHOWER" plate | Pull-rod with a
triangle handle; the eyewash bowl with two caps; the floor drain under it. | Cylinders + a flattened sphere head; the
real-world colour code is the read. Seen everywhere in real labs: good repeated dressing.

**P10 Fire hose reel / extinguisher cabinet** - Wall box with a glass front and a coiled hose or two extinguishers.
| 2.5 x 0.8 x 3 | Body safety amber/lab white, glass Ice T 0.3 | Coiled hose drum; "BREAK GLASS" hammer on a chain. |
Box + inset glass (0.05 behind frame - R2.6); hose = torus stack. Avoid all-red bodies (keep amber/white).

**P11 Floor drain grate + sump** - Square grate in the floor, darker stained ring around it. | 2 x 2 (sump 3 x 3) |
Grate deep steel, stain grey-green | A wet sheen ring (Reflectance 0.15 on a thin disc), vapour rising from sumps (V08).
| Flat grid mesh + recessed box; stain = RGBA decal (soft edge, no hard rim).

**P12 HVAC duct + HEPA housing** - Square duct along the ceiling, a boxed filter housing with clamps and a pressure
gauge. | duct 3 x 2; housing 4 x 3 x 3 | Galvanised plate grey with seam lines, gauge face white | Bolted
access door with 4 wing nuts; a differential pressure gauge (round dial); a hand-written "FILTER CHANGED" tag. | Box
duct with seam ridges in the texture; housing = bevelled box + cylinder gauge.

### A1. Decontamination Halls (white tile, UV gates, decon showers, long narrow corridors)

**P13 Decon shower arch (walk-through)** - A rectangular steel arch round the corridor, rows of nozzles on the inner
faces, a slatted floor grate. | inner 7 wide x 9 tall, 2 deep | Stainless plate grey, nozzles brass-grey, grate deep
steel, amber stripe on the frame front | 5-6 nozzles per side angled inward; a status light box on top ("DECON CYCLE");
drip marks under each nozzle. | Bevelled box frame (one mesh) + nozzles as tiny cylinders on a manifold pipe; the
grate is a separate floor mesh. VFX V07 at the nozzles. Corridor stays >= 6 wide (chokepoint rule).

**P14 UV gate** - A slimmer arch lined with vertical tube lamps behind louvres, warning sign "UV - DO NOT LOOK".
| inner 7 x 9, 1 deep | Lab white frame, violet tubes (Neon, off when idle), louvres plate grey | Tubes behind a slatted
guard; a scanner bar across the top; scorch/yellowed tint near the tubes. | Frame box + 6 thin Neon cylinders + a louvre
grid mesh. Sweep VFX V06.

**P15 Chemical shower cubicle** - Stainless booth with doors both ends, a ceiling rose head, side jets and a raised
drain plinth. | 5 x 5 x 9 | Stainless plate grey, door windows Ice, rubber seals | Doors at BOTH ends (in = dirty side,
out = clean side) with a "CYCLE IN PROGRESS" lamp; floor grate over a sump; chemical drum feed pipes on the back. |
Box shell with inset panels (R1.2), two door frames, a shower head cylinder; the back pipes sell it from the side.

**P16 Changing-room lockers + bench** - Bank of tall narrow lockers with louvred doors, a slatted bench in front.
| locker 1.5 x 1.5 x 6 each, bank of 4-6 | Locker enamel green or lab white, bench pale wood | Some doors hanging open
with a lab coat sleeve / boots inside; name tape labels; a dent. | One mesh per bank; louvres in the texture; open doors
as separate leaves (R3.2 back faces). Note: the user removed a SUIT RACK from the Antechamber (PR #709): keep suits
inside lockers, not on a free rack.

**P17 Ceiling air-hose drops** - Coiled curly hoses hanging from ceiling quick-connects, ending in a metal coupling at
chest height. | coil dia 0.5, 5-7 long | Coil safety yellow or amber (not red), coupling plate grey, ceiling manifold
lab white | The tight helical coil (the single most "suit lab" detail - screenshot 01); a manifold valve block; one hose
stretched and snapped. | Pre-built helix mesh (Blender screw modifier, 6 sides), 3 lengths; sway lightly (TreeSway style).

**P18 Pass-through autoclave** - Big steel box built INTO the wall with a round pressure door each side. | 5 wide x
4 tall door face, 6 deep through the wall | Stainless, door wheel deep steel, gauge white | Locking wheel + radial dogs
on the round door; a pressure gauge + temperature chart recorder; a steam weep at the seal. | Box in the wall cut-out,
cylinder door with 6 dogs; the other side shows on the clean room. Natural gate between decon and specimen wing.

**P19 Dunk tank / pass-box** - Low waist-high basin through the wall with a liquid surface, or a small double-door hatch.
| 3 x 3 x 3.5 | Stainless, liquid pale green (SurfaceGui ripple) | Two hatches (one each side), liquid line stain. | Box +
recessed liquid disc (Fountain water lesson: disc rim hidden in wall thickness, two scrolling ripple Textures).

**P20 Decon interlock panel** - Wall panel with big mushroom buttons, cycle lamps, a small mimic of the airlock
sequence. | 2.5 x 0.4 x 3 | Lab white enamel, amber / green / grey buttons | A sequence strip (CHANGE > SUIT > SHOWER > LAB)
with lamps, one stuck lit; a cracked button cover. | Box + inset face + cylinder buttons; the strip is texture.

**P21 Gas-mask filter dispenser (puzzle station)** - Wall box with a hinged lid and rows of round canisters in clips.
| 2 x 0.8 x 2.5 | Safety yellow body, canisters olive / grey with a coloured band | Empty clips (most taken); a
handwritten "LAST 3 - SEE STORES" note; one canister on the floor. | Box + cylinder canisters (8 sides). The pickup
canister = same mesh + ItemGlow.

**P22 White tile wall module** - Floor-to-dado tile with a stainless kick plate, a coved floor joint and a steel
crash rail. | 8-stud wall bays | Lab white tile, grout lines in texture, rail plate grey | The coved corner (no hard
floor/wall line), a crash rail at trolley height (3 studs), missing tiles showing grey render behind. | LookLibrary
tile set (near-white tinted map, R7.1) + a rail cylinder; missing tiles = inset patches. Breaks up the > 10-stud
blank-wall tell (R1.6).

### A2. Specimen Wing (rows of glass specimen tanks that break)

**P23 Specimen tank (HERO, repeated)** - Upright glass cylinder between a heavy plinth and a cap, a spine of pipes up
the back. | 5 dia x 11 tall (fits a 7-8 stud figure) | Plinth + cap deep steel with plate-grey rings, glass Ice T 0.3
with a faint cyan tint, liquid cyan -> bio green (Neon-free: liquid = a slightly smaller cylinder, ForceField or
T 0.5 coloured), cables rubber black | A ring of bolts at both glass joints; the back spine (3 pipes + a cable
loom into the floor) - real tanks are fed, not floating jars (screenshot 06); a plinth readout screen (V12-style). |
8-12-sided cylinders, glass 0.05 inside the collars (R2.6); spine pipes as one mesh; inner figure = blurred
silhouette mesh (cheap, no detail needed behind tinted glass). Lit from BELOW (a PointLight in the plinth): the
single most important read.

**P24 Breached tank variant** - The same tank with the glass gone above a jagged lip, cap hanging on one pipe,
fluid pool on the floor. | as P23 | as P23 + floor puddle decal (green-grey, never red) | Jagged glass teeth around
the lower collar; a feeding tube torn and hanging; shards scattered in a fan. | Lip = low-poly ring with saw-tooth top;
shards = 6-8 small wedge meshes (loose(), 3-point contact - R2.5). Pair with V11 when it breaks live.

**P25 Specimen jar shelving** - Tall steel shelf with rows of jars of different sizes, dark shapes in murky fluid.
| 6 x 2 x 8 | Shelf plate grey, jars Ice T 0.35, fluid amber-olive, lid rubber black | Varied jar heights; a label on
every jar; a gap where a jar fell (glass + puddle below). | One shelf mesh, jars as 3 instanced sizes; the dark shape is
a texture card inside. Keep shapes vague (no gore).

**P26 Biosafety cabinet (Class II hood)** - Tall cabinet with a sloped glass sash, an exhaust stub on top, a work
surface at waist height. | 6 x 3 x 8 | Lab white body, sash Ice, grille plate grey, blue UV tube inside (off) | The
sloped front sash half open; the perforated front grille; a pressure gauge on the top panel. | Bevelled box with a
cut-out + an angled glass plane; exhaust = cylinder into the ceiling duct.

**P27 Glovebox line (Class III)** - Long sealed steel box on legs with a row of round glove ports, long black gloves
hanging in. | 10 x 3 x 7 | Stainless, ports deep steel rings, gloves rubber black, window Ice | The round glove ports
(screenshots 02, 27) - one glove torn, hanging out; an airlock pass-box at one end. | Box + cylinder rings; gloves =
tapered cylinders. Instantly reads "dangerous stuff inside".

**P28 LN2 cryo dewar** - Squat stainless drum with a lid, a digital panel on top, castor base. | 3 dia x 4.5 | Plate
grey (light), lid deep steel, frost white on fittings | Frost on the fill valve and lid seam; a hazard diamond label;
a vapour wisp (V19). Rows of them in a cryo bay (screenshot 05). | 12-sided cylinder + bevelled lid + small box panel;
frost in texture.

**P29 Upright ultra-low freezer** - Tall cabinet with a big door handle, temperature display, door ajar with fog
spill. | 3 x 3 x 7 | Lab white, handle plate grey, display amber digits | The temp display ("-80"), door gasket, frost on
the inner racks when open. | Box + inset door + handle; open variant shows rack boxes.

**P30 Exam / procedure table with restraints** - Stainless table on a central column, padded top, four strap
buckles, overhead surgical lamp. | table 7 x 3 x 3.2; lamp arm to 9 | Stainless, pad dark grey-green, straps rubber
black with plate buckles | Straps snapped open (not cut - no gore); a drain lip round the edge; the lamp's twin dish. |
Box top with bevel + column + base; lamp = 2 shallow cones on an elbow arm (real joints - R1.3).

**P31 IV / feeding drip cluster** - Wheeled pole with 2-3 bags and tubes running into a tank plinth. | pole 1 x 1 x 7
| Plate grey, bags pale green / clear (Ice T 0.4), tubes pale | Tubes actually reach the tank (R2.1); one bag empty and
crumpled. | Thin cylinders + flattened box bags; tube = curve mesh. Ties to the Test Subject's IV bag (zombie list).

**P32 Lab bench with clutter** - Island bench with a reagent shelf, sink, and clutter: centrifuge, microscope, rack
of tubes, sample fridge under. | 10 x 4 x 3.5 (shelf to 7) | Worktop black epoxy (deep steel), carcass lab white /
enamel green, clutter mixed | A gooseneck tap + small sink; the centrifuge lid open; papers + a clipboard; a gas tap.
| Bench carcass one mesh; clutter as a separate 1.5-2k "set" mesh so it varies per bench; texture carries labels.

**P33 Observation window + intercom** - Wide wall window with thick frame, a slanted sill and a push-to-talk box
beside it; a sign band above ("OBSERVATION 2"). | 10 x 1 x 4 window, sill at 3.5 | Frame deep steel, glass Ice
(one cracked: decal), intercom lab white | The sign band over the window (screenshot 15 shows how a label band frames a
cell); a speaker grille; a chair facing the glass on the dark side. | Frame ring mesh + glass 0.05 back; crack = RGBA
decal on a T 0.02 part.

**P34 Biohazard waste bins** - Lidded wheeled bins and sharps boxes with the trefoil. | bin 2 x 2 x 3; sharps 1 x 0.6
x 1 | Bin safety yellow or amber (not red), lid deep steel | Foot-pedal lid; overfilled bag; trefoil label. | Tapered
box + lid + pedal; small, many; good scatter cover in the wing.

### A3. Cafeteria / Break Room (open, the Mystery Box)

**P35 Bolted cafeteria table + fixed stools** - Long table with 4-6 swing-out stools on steel arms from the frame
(institution style). | 10 x 3.5 x 2.6; stools 1.2 dia at 1.7 | Top pale laminate, frame plate grey, stools amber or
teal | Stools on arms (all one piece, so they never "float" - R2.1); trays and cups left mid-meal (screenshot 13); one
stool snapped off its arm. | One mesh per table set (~1.5k); trays a separate scatter set.

**P36 Serving counter + sneeze guard** - Long stainless counter with a bain-marie well row, a tray slide rail and a
glass guard above. | 16 x 3 x 3.5 (guard to 5) | Stainless, guard Ice T 0.3, food pans grey | The tubular tray slide in
front; heat lamps under the guard (dead or flickering amber); a menu board behind ("THURSDAY: ..."). | Box counter +
recessed wells + tube rail + angled glass; menu text in texture.

**P37 Snack vending machine** - Tall box with a big glass front, coil rows, a keypad column, light box header.
| 4 x 3 x 7 | Body deep steel or teal, glass Ice, header light (Neon strip behind T 0.5) | Coils with a few snacks; a
dented front; the header flickering. | Box + inset glass (0.05 back) + coil rows as one card mesh; tipped-over variant
as cover. Glow = cyan family.

**P38 Coffee station / water cooler** - Counter with an urn, mugs, a corkboard above; a water cooler bottle on a
stand. | 6 x 2 x 3.5; cooler 1.5 x 1.5 x 5 | Laminate, urn plate grey, bottle Ice pale blue | "WORLD'S OKAYEST
SCIENTIST" style mug (our own joke), a spilled sugar box, coffee rings. | Simple; the story items sell it.

**P39 Tray return trolley** - Tall wheeled rack with tray slots, half full. | 3 x 2 x 6 | Plate grey, trays amber /
grey | Trays at angles; one fallen. | Frame mesh + tray cards. Good moveable-looking cover in an open room.

**P40 Notice board + shift rota** - Cork board with pinned memos, a shift rota grid, a "MISSING" cat poster and a
facility map. | 5 x 0.2 x 3.5 | Cork, frame pale wood | The facility map is a diegetic map of our zones (helps players);
a memo about "Specimen containment checks every 4 h". | Flat plane + frame; all content in texture; lore tie-in to
Research Logs.

**P41 Break room sofa + TV on bracket** - Low vinyl sofa, a coffee table, a CRT/flat TV on a ceiling bracket.
| sofa 7 x 3 x 2.8 | Vinyl teal-grey, frame plate grey | TV showing a static / emergency card (SurfaceGui, V12); a
newspaper; a cushion on the floor. | Sofa with bevelled cushions (3 boxes + arms); TV = box + bracket arm into ceiling.

### A4. Server Room (tall rack maze + hack terminals)

**P42 Server rack (HERO, repeated)** - Tall black cabinet with a perforated door, LED columns, cable mess behind.
| 2.5 x 4 x 9 (stylised tall: 42U real = 2 m = 6 studs; go 9 for the maze) | Rubber black / deep steel, LEDs
cyan + amber + green dots, door mesh in texture | Perforated door pattern; blinking LED columns (V14); a door left open
with cables spilling. | Box + inset door with bevel; LEDs as 2-3 thin Neon strips or a SurfaceGui with blinking
frames (cheaper, animates). Rows at 2 rotations + a few offset/fallen to avoid copy-paste rows (R1.6).

**P43 Hack terminal (puzzle)** - Slanted console on a pedestal with a big CRT/monitor, keyboard, and a data cable
running into the floor. | 3 x 2.5 x 4.5 | Enamel green or deep steel body, screen cyan (SurfaceGui), keyboard beige
| An upload progress bar on screen; a chunky "TRANSMIT" key; a floor cable to the racks (players see what it
connects to). | Box pedestal + angled top + screen box; screen states drive V12/V13.

**P44 Overhead cable ladder (dense)** - Stacked ladder trays at two heights with colour-coded bundles. | 3 wide,
runs | Tray plate grey, bundles yellow / blue / grey | Bundles dropping into rack tops through brush grommets; label
flags. | P06 variant; the "ceiling layer" that makes the maze feel tall.

**P45 CRAC cooling unit** - Tall wide cabinet against the wall with a louvred top and a big fan grille. | 6 x 3 x 8 |
Lab white, grilles deep steel, display amber | Fan visible behind the grille (spin slowly), condensation drip, a
"HIGH TEMP" alarm lamp. | Box + inset grille + fan disc; drip VFX V24.

**P46 Raised floor tiles** - 2x2 tile grid, some perforated (cold air), one lifted to show cables and the void.
| 2 x 2 tiles | Tile grey with darker edges, perforated in texture | A lifted tile leaning on a rack with a suction
lifter; cables visible below; cold fog through perforated tiles (V14). | Floor texture + one hole module (box void
with cable cards).

**P47 Tape library / reel bank** - Wall of cabinets with glass fronts and reel-to-reel spools. | 3 x 2 x 7 each |
Enamel green / beige, reels plate grey, windows Ice | Reels that turn when the upload runs; a printout spilling from a
line printer. | Box + 2 cylinder reels per unit; retro-lab character that sets us apart from a modern data centre.

**P48 UPS battery cabinet** - Heavy short cabinets with vents and a battery status panel. | 4 x 3 x 5 | Deep steel,
panel amber | "ON BATTERY" lamp lit before power; a scorched vent (grey, not red). | Box + vents in texture.

### A5. Reactor Core (huge chamber, catwalks) - see C for the containment core itself

**P49 Catwalk module (HERO structure)** - Grated floor, double handrail, kick plate, under-trusses, hung on rods or
cantilevered off the wall. | 6 wide, 12-stud modules; rail 3.5 high | Grating deep steel (see-through texture),
rails safety yellow, kick plate amber stripe | The kick plate (real catwalks have one); bolted splice plates every
module; dangling rod hangers. | Grating = flat part with alpha grid texture (T 0.02 trick); rails = cylinders; trusses
one mesh. Players see the pool through the floor: that is the scale cue.

**P50 Caged ladder** - Vertical ladder with a safety cage of hoops and straps. | 2.5 x 2.5 x any | Safety yellow cage,
rungs plate grey | Hoops every 3 studs; a landing gate at the top. | Ladder mesh tile (one 6-stud segment repeated).
Also on the core's clamps (C) as a human-size cue.

**P51 Coolant pump (big)** - Horizontal motor + pump volute on a skid, pipes up into the wall. | 8 x 4 x 5 | Motor
enamel green / teal, volute deep steel, flanges amber | Cooling fins on the motor; a flywheel guard; a gauge. | Cylinder
motor with fin ring texture + snail volute (bevelled torus slice) + skid box.

**P52 Coolant cell + socket (puzzle)** - Cell: a capsule with glass mid-section showing cyan fluid and amber end caps.
Socket: wall-mounted cradle with clamps and a status ring. | cell 1 dia x 2.5; socket 2 x 1 x 3.5 | Caps hazard amber,
glass Ice + cyan core, socket deep steel | The cell's glowing core (only glow on the item - fits "one glow family");
clamps that close on insert; a ring that fills. | Capsule = cylinder + 2 hemispheres; socket = box + two arms.
Carried cell = same mesh, ItemGlow.

**P53 Control rod drive + rod bay (puzzle)** - The reactor rod: a long dark rod with ribbed grip end. The bay: a
gantry hoist over the pool with a rod-guide tube down into the water. | rod 0.6 dia x 6; hoist gantry 6 x 6 x 10 |
Rod deep steel with amber band, gantry safety yellow, guide tube plate grey | Cable drum + hook on the hoist; a
position readout ("ROD 0%"); the guide tube vanishing into blue water. | Rod = cylinder + grip rings; gantry = 4 legs +
beam + drum. Lowering = V16.

**P54 Reactor pool rim + bridge** - Circular or square pool with a raised steel rim, railing, and a traversing
bridge with drive housings (screenshot 04). | pool 30-40 dia, rim 3 high; bridge 6 wide | Rim lab white + amber stripe,
water Cherenkov cyan, bridge plate grey | Vertical tubes going down into the blue; brass-coloured drive housings on the
bridge; depth markers on the pool wall. | Rim ring mesh; water = disc with scrolling ripple textures + under-lights (V15).

**P55 Radial clamp / piston arm** - A heavy hydraulic piston on a pivot mount pointing at the core, rod polished,
cylinder painted. | 4 dia x 14 long | Cylinder hazard amber with black stripe collar, rod plate grey, mount deep steel
| Hydraulic hoses looping off the cylinder; a pressure gauge; maintenance ladder (P50) on the big ones (scale). |
Cylinder + rod + clevis mount; one mesh, placed radially (screenshot 08 is the real-world pattern).

**P56 Polar crane (ring crane)** - A crane bridge running on a circular rail round the top of the chamber, with a big
hook block. | rail ring = chamber dia (60-80); bridge 6 x 6 x 70 | Safety yellow bridge, hook block amber/black stripes,
rail deep steel | The hook block hanging low over the core (a massive human-made object = scale); capacity plate
("250 T"); a cab. | Truss box beam + rail ring segments; parked across the chamber as the hero overhead line.

**P57 Steam manifold + gauge board** - Header pipe with 4-6 branch valves and a row of round gauges on a board.
| 8 x 1.5 x 5 | Pipes deep steel + lagging, gauges white faces, valve wheels amber | Needles at different angles;
handwritten max marks; a steam weep at one valve (V01). | P05 parts + a board with gauge cylinders.

**P58 Area radiation monitor** - Wall box with a dial, a big amber/green lamp, and a probe. | 1.5 x 0.6 x 2 | Lab
white, lamp amber | Clicks faster near hot spots (Geiger, ties to the Irradiated zombie); lamp lit amber after the core
destabilises. | Box + cylinder lamp + dial.

**P59 Capacitor / transformer bank** - Row of tall cylinders with ceramic insulator stacks and bus bars. | each 2 dia
x 6, bank 12 long | Cylinders enamel green / grey, insulators off-white ribbed, bars copper-grey | The ribbed insulator
stacks (instant "high voltage"); a fence with a warning sign; scorch. Arc VFX source (V17). | Cylinders + ribbed
insulator mesh (stacked discs as one lathe mesh).

### A6. Director's Observatory (glass, above the reactor) + Freight Lift

**P60 Director's console / mimic board** - Long curved console under the window with dials, switches and a mimic
diagram of the reactor + containment. | 14 x 3 x 3.5 (board 5 high) | Enamel green panels (screenshot 25), beige
switches, amber lamps | The mimic board with the containment core drawn on it (lamps go red-amber as rounds pass - use
amber, not red); a red-free "SCRAM" mushroom (amber/black); a coffee cup. | Curved box in 3 facets + switch rows as
texture + a few raised knobs.

**P61 Slanted observation glass wall** - Floor-to-ceiling glass tilted outward, thick mullions, a ledge. | bays 6 wide
x 12 tall | Mullions deep steel, glass Ice T 0.3 slight cyan | Tilted glass (the "control tower" read); reflections of
the core's glow; one pane crazed (boss P1 target). | Frame mesh + glass planes 0.05 back; crack decal states.

**P62 Director's desk + personal effects** - Heavy desk, leather chair, a framed photo, a locked drawer, research logs.
| desk 7 x 3.5 x 3 | Dark wood, leather oxblood-free (dark brown / green), brass lamp | A banker's lamp; a model of the
facility under glass; the keycard behind glass (puzzle). | Simple desk mesh + story props.

**P63 Freight lift platform + cage** - Big square platform with mesh gates, guide rails up a shaft, a counterweight
and cable sheaves above (screenshot 26). | platform 14 x 14; shaft 60+ tall | Mesh cage safety yellow, deck chequer
plate grey, rails deep steel | Folding scissor or lift-up mesh gates; the sheave wheel at the top of the shaft; a
"MAX LOAD" plate. | Deck box with chequer texture, gate panels with alpha mesh texture, rails as long boxes; the
moving lift is one anchored model (EvacHeli pattern).

**P64 Lift call panel + master lever** - Pedestal with a big lever, a key switch (Director's Keycard) and lamps.
| 1.5 x 1.5 x 4 | Deep steel, lever safety yellow, lamps amber / green | A chunky lever with a guard; a key slot that
glows once the keycard is in. | Box + lever cylinder + guard ring.

### A7. Puzzle item looks (carried props; one glow each, from the map's glow family)
- **Coolant cell**: P52 capsule, cyan core, amber caps; carried in the hand at the hip.
- **Access code**: a laminated card with a printed code + a thumbprint smudge (green-grey); pickup glow cyan.
- **Reactor rod**: P53 rod, 6 long, carried on the shoulder (reads heavy), amber band glows.
- **Keycards**: lanyard card, colour band per access level (cyan / amber / white "DIRECTOR").
- **Gas mask filter**: P21 canister, olive with a coloured band; snaps onto the mask (UI shows filter %).
- **Cryo grenade**: stubby cylinder with frosted glass windows and a cyan core, a pin ring; frost wisp when held.

---

## B. VFX catalogue (26 effects)

Columns per effect: **What** (the real-world read) | **Layers + Roblox build** | **Texture** | **Light** | **When**.
"Box emitter" = ParticleEmitter on an invisible part with Shape Box. Ranges are starting points for the dawn-vfx
timeline + numbers pass, not final values. All additive layers: LightEmission 1, grey-on-black texture, colour tinted
in code. All smoke/vapour bodies: LightEmission 0-0.15, LightInfluence 0.15-0.4.

**V01 Steam vent jet (torn pipe lagging, valve weep)** - Real steam is clear for the first inch, then a tight jet,
then a billow that slows and rises (screenshot 21).
- Core jet: ParticleEmitter at the leak attachment, Rate 40-60, Lifetime 0.25-0.4, Speed 18-26, SpreadAngle 4-6,
  Size 0.2 -> 0.9, Transparency 0.4 -> 1, Drag 3, Orientation FacingCamera, wisps texture, LightInfluence 0.4.
- Billow: Rate 8-12, Lifetime 1.6-2.4, Speed 6-9, Drag 2.5, Acceleration (0, 1.5, 0), Size 1.5 -> 5, Transparency
  0.6 -> 1, RotSpeed -20..20, mist (flipped Grid2x2), LightInfluence 0.3.
- Start the jet 0.15 studs off the pipe (the clear first inch) so it reads rooted but not painted on.
- Light: none idle; on a "burst" event a 0.4 s white PointLight 1.2 / range 6. Sound: hiss loop at the leak.
- When: idle (periodic: 6 s on, 3-10 s off, random), louder bursts on round start. Cull > 80 studs.

**V02 Coolant leak (cold pour + floor pool)** - A cracked coolant line pours heavy cold vapour that falls and spreads.
- Fall: Rate 10-14, Lifetime 1.5-2, Speed 1-2, Acceleration (0, -3, 0) (cold vapour SINKS), Size 1 -> 3, mist,
  colour frost, LightInfluence 0.12.
- Floor spread: Box emitter on a flat part at the floor, Orientation VelocityPerpendicular, Speed 0.3-0.8 outward,
  Rate 6, Lifetime 4-6, Size 4 -> 8, Transparency 0.75 -> 1, LightInfluence 0.12 (lessons: floor fog recipe).
- Drips: needle texture, VelocityParallel + Rotation 90, Rate 2-4, Speed 10, Acceleration (0,-40,0), width >= 0.13.
- Frost decal ring round the crack (RGBA, soft edge). Light: faint cyan PointLight 0.4 / range 6 at the pool.
- When: idle; a coolant cell inserted = that leak stops (reward feedback).

**V03 Sparking torn cable** - A loose cable end that arcs, spits a few sparks and swings (screenshot 23).
- Sparks: pooled ballistic Trail bodies (VaultCellThemes fling/stepSparks pattern), 3-6 per burst, life 0.5-1 s, cool
  white -> orange -> dark, bounce once on the floor. NOT a particle shower (user hated it twice).
- Arc flash: Lightning kit arcs flipbook (13780092154) as a 0.08-0.15 s ParticleEmitter Emit(1) at the tip, Size 1-1.6.
- Light: PointLight flash 3-4 / range 9 (LabZ1FX conduit numbers), 0.06 s, then a 0.2 s flicker tail.
- Cable sway: the hanging cable mesh tweens a few degrees on each burst.
- When: idle bursts every 2.5-6.5 s; doubled during breaches and boss rounds. LabZ1FX SOURCES table is the template.

**V04 Flickering fluorescent tubes** - Long steady gaps broken by stutters, dropouts, a dim wobble, with a buzz.
- World/Flicker already does exactly this: tag the troffer / pendant "Flicker"; PowerLight fixtures stay dark until
  power. Add: a ceiling dust sift (V24) on a dropout recovery in decay areas.
- When: idle; all fixtures in a zone stutter together for 1.5 s when a zombie breach starts there.

**V05 Rotating amber beacon** - One wall beacon per alarm space, light sweeping the walls.
- Dome: Neon inner + amber T 0.35 shell; reflector spins (tween CFrame).
- Light: SpotLight on the spinning reflector, Angle 40-60, Brightness 3-5, Range 18-24, amber; Shadows off.
- Shafts: 2 Stretch beams on the reflector (shaft texture 80374982610574), Width 0.5 -> 3-5, Transparency 0.65+,
  TextureSpeed 0 (lessons: still light must not scroll).
- Lessons: ONE beacon per space; floor dirt under a sweeping beacon must be dusty grey (58,56,52), never near-black.
- When: off idle; on during breaches, uploads, the core defence and the whole of R24-25.

**V06 UV gate sweep** - A violet curtain of light sweeps down through the gate; under it, hidden fluorescent
handprints / arrows glow on walls (story + the Easter-egg log codes!).
- Sweep plane: 3 parallel FaceCamera = false beams spanning the gate (Attachments on a part that tweens top -> floor
  over 1.2 s), Width 0.3 (core, near white-violet) / 1.2 (body, violet 150,80,255 at sat >= 0.8) / 3 (haze, T 0.85),
  band texture, LightEmission 1.
- Motes: Box emitter in the gate, Rate 20 while sweeping, Lifetime 0.6-1, Size 0.05-0.1, Speed 0.3, violet-white.
- Reveal: SurfaceGui decals (LightInfluence 0, green-white) whose alpha follows the sweep height; fade 1.5 s after.
- Light: SurfaceLight on the sweep part, violet, Brightness 2, Range 8, Face down.
- When: walk-through trigger (player enters: once per 8 s), and every gate sweeps at once on round start.

**V07 Decon shower burst** - Nozzles fire a 2.5 s mist cycle when a player walks through (or randomly as a scare).
- Spray: per nozzle a small emitter, Rate 25, Lifetime 0.4-0.6, Speed 12-16, SpreadAngle 10, Size 0.3 -> 1.2,
  mist, Transparency 0.5 -> 1, Drag 4, LightInfluence 0.3. Group nozzles: ONE emitter on a long thin Box part per
  side (Shape Box, EmissionDirection inward) instead of 12 emitters.
- Hang: a slow haze in the arch, Rate 4, Lifetime 3-4, Size 3 -> 6, T 0.85, floor-fog recipe.
- Drips after: needle drops from the nozzle manifold for 3 s.
- Light: the arch status box turns amber -> green. Sound: hiss + a pump thump start/end.
- When: proximity (debounced 8 s); all arches fire on a "Containment Breach" event (screen haze inside).

**V08 Toxic gas pool** - Heavy yellow-green gas lying in sumps, under grates and in sunken rooms; rises on breaches.
- Ground: floor-fog recipe (Box, VelocityPerpendicular, Rate 4-8, Lifetime 5-7, Size 6 -> 10, T 0.7 -> 1), colour
  (150,170,80) sick green, LightInfluence 0.25, LightEmission 0.08.
- Curls: wisps texture, Rate 3, Speed 0.5-1 up, Lifetime 2-3, RotSpeed.
- Spores: tiny bright motes (LightEmission 1, Size 0.05-0.08, Rate 6, drift up) - reads "toxic" not "fog".
- Light: one breathing PointLight under it, green, 0.6-1.0 / range 10 (sin 0.25 Hz).
- Gameplay: FX/ToxicCloud's screen treatment when inside; Gas Mask Filter negates.
- When: idle in sumps (low); Containment Breach raises it (Size x1.5, rises 2 studs over 4 s); Specimen 13 boss.

**V09 Dripping tanks / ceiling condensation** - Slow drops off tank collars and pipe undersides with a tiny splash.
- Drop: needle 16171607099, VelocityParallel + Rotation 90, Size 0.13-0.18 (thinner vanishes past 6 studs at night),
  Rate 0.3-0.8, Speed 2, Acceleration (0,-50,0), Lifetime matched to the fall height.
- Splash: on a floor part below, Emit 3-4 tiny mist dots + a ring decal pulse (ring texture on SurfaceGui, 0.3 s).
- Puddle: RGBA decal with Reflectance-like sheen (T 0.02 part).
- When: idle everywhere wet; rate x3 on intact tanks during breach rounds (stress).

**V10 Specimen tank life (intact)** - Bubbles rising, a slow churn and under-light caustics.
- Bubbles: Box emitter in the liquid cylinder, Rate 3-6, Lifetime 3-4, Speed 1.5-2.5 up, Size 0.1-0.25, grey-on-black
  ring-dot texture, LightEmission 0.6, LockedToPart true.
- Churn: 1-2 FaceCamera beams inside the tank with the energy texture at T 0.85, TextureSpeed 0.05 (slow), cyan.
- Light: PointLight in the plinth pointing up (cyan-green 1.2-1.8 / range 10); a SpotLight up on hero tanks.
- The silhouette inside sways 1-2 deg; on breach rounds a hand twitches against the glass.
- When: idle; breathe (light 0.8 -> 1.2) faster as the round's breach timer nears.

**V11 Tank breach (event set-piece)** - Glass cracks, bulges, bursts, fluid gushes, the occupant spills out.
Timeline (dawn-vfx 5 stages): anticipation 1.5 s (bubbles x5, light flicker, thud sound, crack decal stage 1 -> 2) >
build 0.8 s (crack stage 3, fluid jets from cracks: stream texture beams, 2-3 short) > climax 0.15 s (glass swaps to
the P24 breached mesh, shard burst, white-cyan flash 3 / range 14) > release 0.6 s (gush: stream-texture beam bending
down + mist burst + floor flood spreading as a growing RGBA disc) > linger 6-8 s (floor fog, drips, broken light
sputtering).
- Shards: 8-12 pooled shard parts (Ice T 0.3) flung with Trails 0.15 s, or shard texture emitter Emit(20) once,
  VelocityParallel, Speed 20-30, Drag 1, Acceleration -60.
- Flood: floor-fog recipe in green, Emit big once + low rate for 6 s.
- Room: the zone's lamps stutter (Room.grab pattern), one beacon (V05) starts.
- When: round events in the Specimen Wing ("tanks break mid-round"); boss R15 for the biggest tank.

**V12 Holographic / CRT terminal screens** - Screens are the light in dark rooms (screenshot 28): scanlines,
flicker, a soft cone of light into the room, data glyph motes.
- Screen: SurfaceGui, LightInfluence 0, Brightness 1.5-2.5, an ImageLabel scanline overlay scrolling (UV offset),
  random 0.05 s brightness dips. States: idle (logo / static), locked (amber), uploading (progress), done (green),
  corrupted (glitch frames).
- Glow: a FaceCamera beam just in front of the screen (band texture, T 0.8) = soft bloom.
- "Holo" variant (hero terminals only): a thin projected plane above the console (Part, ForceField material + texture,
  or 2 stacked SurfaceGuis with Transparency 0.4) + a cone of 2 beams from an emitter lens; glyph motes rising
  (Rate 4, Size 0.1, cyan, LightEmission 1).
- Light: SurfaceLight on the screen face, cyan, Brightness 0.8-1.2, Range 8.
- When: idle; state changes drive the puzzle feedback.

**V13 Hack upload data streams** - While a terminal uploads, data visibly runs from the terminal up the cable to
the racks and ceiling trays.
- 3 Beams along the cable path (Attachments every ~8 studs, CurveSize for sag), energy texture, TextureMode Wrap,
  TextureSpeed 1.5 -> 4 as progress rises (ease-in k), Width 0.15 core / 0.5 glow, cyan.
- Rack LEDs along the path switch to a chase pattern.
- Zombie pressure cue: on damage/interruption the streams stutter amber and freeze.
- When: puzzle event r6-9, per terminal defence (~30-60 s each).

**V14 Server room air (cold aisle fog + hot aisle shimmer + LEDs)** -
- Cold aisle: perforated tiles each a small Box emitter, Speed 1-2 up, Size 1 -> 3, Lifetime 2, T 0.8 -> 1, frost,
  LightInfluence 0.12; only on the tiles near the camera (budget).
- Hot aisle shimmer: Roblox has no refraction; fake with a FaceCamera beam column, a wavy grey texture at T 0.92,
  TextureSpeed 0.6, plus warmer amber dust motes drifting up. Subtle.
- LEDs: rack SurfaceGuis with 2-4 blink frames on random phases (cheaper than lights); only 2-3 real PointLights per
  aisle (cyan 0.5 / range 10).
- When: idle (before power: LEDs dead, fog off - it "boots" on power, a great moment: rows wake aisle by aisle).

**V15 Reactor pool glow (Cherenkov breath)** - The pool's blue light breathes; caustics ripple on the walls above.
- Water: disc with 2 scrolling ripple Textures (Fountain lesson), colour cyan, plus a bright core disc deeper down
  (T 0.4, Neon-free, colour 120,220,255).
- Caustics: Roblox lights can't project textures, so put caustic SurfaceGuis (LightInfluence 0, T 0.85, slow UV
  scroll) on the pool walls and the core's lower body only.
- Light: 2-3 PointLights under the water surface, cyan, 1.5-2.5 / range 30-40, breathing sin 0.2 Hz; one big
  SpotLight up through the core.
- Rising motes: Rate 8, Size 0.06, LightEmission 1, very slow (Speed 0.3) - "ionised air".
- When: dim before power (deep blue 0.4), surges on rod lowered (V16), flickers on boss rounds, goes amber-white
  for the R25 breakout.

**V16 Reactor rod lowering / core start** - The rod is lowered into the guide tube; the pool flares, steam vents
across the chamber fire in sequence, the room lights come on bank by bank.
- Timeline: anticipation 2 s (hoist clanks, pool dims to 0.2, hum low) > build 4 s (rod descends, bubbles boil up
  the guide tube, V01 vents fire left->right) > climax 0.3 s (white-cyan flash 3.2 / range 18 max per lessons, pool
  core whitens) > release 0.8 s (pool settles to its powered level) > linger (lights bank-on 0.5 s apart, hum up).
- Hum PlaybackSpeed rising with k; camera tremble only within 18 studs, <= 0.7 deg.
- When: puzzle event r11-14 start; the ~45 s core defence keeps V05 + V13-style energy beams on the core.

**V17 Electrical arcs on the containment core** - Arcs jump between the core's electrodes / clamp tips / insulator
stacks.
- FX/Lightning.bolt: jagged path pinned at both ends, core + halo beams, forks, re-formed ~22/s; ONE lit arc at a
  time (>= 0.2 s apart); crackle flipbook on each end; lit bolts carry a PointLight >= 0.5 s apart.
- Width at chamber scale: 0.6-1.2 (RadioTower used 1.8-2.6 seen from 60 studs).
- Arc gap shrinks with escalation (k): r1 every 8-12 s, r20 every 1-2 s, R24-25 near-continuous.
- Colour: cyan-white core, cyan body (one hue family with the pool).
- When: idle (rare), boss rounds (frequent), breakout (storm).

**V18 Dust in light shafts** - The underground air: shafts through grates and under the polar crane, motes only
visible inside the light (screenshot 24).
- Shafts: 2 Stretch beams per light (shaft texture), Width 0.5 -> 3-6, T 0.65-0.8, TextureSpeed 0, FaceCamera.
- Motes: Box emitter matching the shaft volume, Rate 6-10, Lifetime 6-8, Size 0.04-0.08, Speed 0.1-0.3, mist
  texture FLIPPED (unflipped Grid2x2 = 4-dot clusters), LightInfluence 1 so they only show where lit, keep a clear
  column round the camera (Blackwell lesson).
- When: idle; shafts strobe with V04 and V05.

**V19 Cryo vapour (dewars, open freezers, cryo grenade)** - Cold vapour that rolls over the lip and falls.
- Lip roll: wisps texture, Rate 4-6, Speed 0.5, Acceleration (0,-2,0), Size 0.8 -> 2.5, frost colour, T 0.6 -> 1,
  LightInfluence 0.12.
- Cryo grenade burst (player item): climax flash (white-cyan 3 / range 14) + a ring shock on the floor (ring texture
  SurfaceGui, 0.4 s) + frost decal disc that fades over the freeze time + floor fog + a Highlight-free ice look on
  zombies (Ice material T 0.3 overlay, lessons).
- When: idle (dewars); player item; the core's cryo vents (C1).

**V20 Radiation hot spot** - Near leaking rods / the Irradiated zombie: green motes, Geiger clicks, screen grain.
- Motes: Rate 10, Size 0.05-0.1, LightEmission 1, bio green, Speed 0.5 random, Lifetime 2.
- Floor: a faint glowing puddle decal (SurfaceGui, green, breathing).
- Screen: light film grain + slight green tint when close (Fx grade, < 0.3 strength), Geiger click rate by distance.
- When: idle in the reactor sub-level; Irradiated death puddles (toxic, ties to V08).

**V21 Containment Breach room state (global event)** - The facility-wide alarm that sells the round event.
- Room: Room.grab the zone's lamps -> dim to 40%, tint amber (lerp >= 0.8 toward deep amber so it beats warm bases),
  stutter -> steady; ONE beacon (V05) per space; a single klaxon blast at the start (a looping klaxon = "too much").
- PA voice line ("Containment breach, Sector B") via dawn-voice-lines.
- Doors: interlock lamps (P07) flip amber; vents fire (V01) once.
- When: round event (gas rises V08, tanks break V11). Restore every light's cached values when over.

**V22 Freight lift ascent + sunrise** - The finale: lift grinds, sparks off the rails, dust falls, a warm shaft of
sunrise pours down the shaft.
- Rail sparks: pooled Trail sparks at the guide shoes every 0.4-0.8 s (V03 system).
- Dust: FX/DustPuff from the shaft walls on start + a constant sift from above (ash texture tiny), Rate 10.
- Sunrise: 3 Stretch shaft beams from the top, warm (255,200,140), Width 6-12, T 0.7, growing as the lift rises;
  Lighting tween toward dawn at the top.
- When: ending only.

**V23 Server overheat smoke** - A rack that takes a zombie hit / overloads during an upload smokes from its vents.
- Wisps texture, dark grey (not black: dark smoke on a lit part reads as a hole), Rate 6, Speed 2-3 up, Size 1 -> 4,
  Lifetime 2-3, LightInfluence 0.6; 1-2 V03 sparks from the vent; amber LED panic blink.
- When: upload defence event, on damage.

**V24 Ceiling dust sift + condensation drips (impact response)** - Big impacts (boss footsteps, breaches, the core
thumping) shake dust and drips loose.
- Sift: ash texture tiny, a short Box emitter on the ceiling above the camera's area, Emit 15-30, Speed 1-2,
  Acceleration (0,-6,0), Lifetime 2.
- Paired with a 0.2-0.4 deg camera shake within 18 studs.
- When: boss steps; the giant's heartbeat thumps in C (R20+); breaches.

**V25 Observation glass cracks (boss P1 / core glass)** - Bullet hits on the special glass make spider cracks that
grow, then shatter.
- Crack states: 3 RGBA decals per pane on a T 0.02 part (soft edges, white-cyan), swapped by damage %.
- Shatter: same as V11 climax (shards + flash) but dry (no fluid), plus falling glass glitter (needle texture, short).
- When: Director P1 (shoot the glass), the core's viewing ports (C1).

**V26 Containment field shimmer (energy barrier)** - A dome / cylinder field that reads as a barrier.
- ForceField material Part + SpecialMesh FileMesh with the energy TextureId (animates by itself), colour via
  SpecialMesh.VertexColor (> 1 = hotter), T 0.3-0.5. FRESNEL: bright on edges, invisible face-on -> pair with
  FaceCamera beams along its rim and a few vertical beams for the front view (VaultCellFX helix lesson).
- Hits: a zombie or bullet touching it = a ring ripple (ring SurfaceGui on a thin part at the contact, 0.3 s) + a
  short arc.
- When: the core's field (C3), and the Observatory's lockdown door before R15.

Budget note: ambient per zone = 1 air module (like LabZ1FX) that only runs while the camera is in that zone; per
module <= ~8 emitters live, <= 3 dynamic lights live, beams fine. Events add their own short-lived layers.

---

## C. The boss containment core (3 concepts)

The core is the centrepiece of the Reactor Core chamber: visible from the catwalks, from the Observatory glass above,
and (briefly) from the Specimen Wing through a viewing port, so players see it EVERY round. The giant inside is the
round-25 boss (working name only; final name the lead/user picks). Target scale: **~45-55 studs tall** (8-10x a
player), the chamber ~80 dia x 60+ tall.

Shared tricks for "HUGE and dangerous" (all three concepts use these):
1. **Never show the whole body clearly until the breakout.** Silhouette only: backlit from below (the pool / cryo
   glow), seen through frost, fog, a field or between clamps. Detail lives in the parts you DO see: a hand the size of
   a car, an eye.
2. **Human-size objects next to it**: a caged maintenance ladder (P50) on a clamp, a catwalk railing (3.5 studs) at its
   knee, a dead hazmat suit / clipboard on a ledge by its hand, a standard door (8 tall) in the chamber wall below its
   chest, the polar crane hook block (P56) dwarfed beside its head. Players read scale from these, not from the model.
3. **Glowing eyes** are the only "light" from the giant: two small Neon slits (cyan-white, later amber) that are
   OFF most of the time, then open. Eyes following the nearest player (head turns 5-15 deg) is the creepiest beat.
4. **Breath + heartbeat**: a slow chest rise (scale tween 1-2%) and a low thump (sound + V24 dust sift + light pulse)
   that speeds up over the rounds. Audio carries scale more than geometry.
5. **Cheap inside, rich at breakout**: the contained giant is a static low-detail "sleeping" mesh (<= 8k tris, a few
   jointed pieces for the twitch beats); at the breakout it is swapped for the boss rig (hero <= 20k, BossMeshKit
   chain, dawn-boss-anim) in the same pose on the swap frame.
6. **The restraint is what tells the story of danger**: the more machinery it takes to hold it, the more dangerous it
   is. Every round some of that machinery visibly fails.

### C1. "THE SPINDLE" - upright cryo cylinder in the reactor pool (RECOMMENDED)

**Look**: a tall frosted glass cylinder (Ice material, T 0.35-0.5, frost texture) rises out of the middle of the
reactor pool, ~24 dia x 60 tall, capped top and bottom by massive steel collars (deep steel + amber stripe rings),
ringed by 4 clamp bands (chest, hips, knees, neck) that bolt THROUGH the glass to a harness on the giant. Coolant
lines (P05, frost-covered, cyan) snake from the pool rim to the collars; cryo vents round the base breathe vapour
(V19) onto the water. The giant hangs upright, arms pinned down by the clamp bands, head bowed - backlit by the
Cherenkov pool (V15) so it reads as a dark silhouette in a glowing column. Inspiration principles: real pool reactors
(screenshots 03/04: glowing water, bridge, tubes into the blue), specimen-tank anatomy at 5x scale (screenshot 06:
plinth + cap + back spine), the giant-in-a-tank composition (screenshot 19) - all rebuilt our own way.

**Restraint**: cryo (frozen asleep) + clamp bands + a top harness on 4 chains to the polar crane. The coolant cells and
the reactor rod the players restore DOUBLE as its cryo supply: the objective that saves the players is what keeps it
frozen - and every boss round drains it.

**Reads huge**: the bridge + catwalk rings sit at its knees and chest (players walk past its kneecap); a caged
ladder runs up the cylinder between bands; the Observatory looks straight at its face; the frost hides detail except
the hands pressed to the glass.

**Escalation (R1 -> R25)**:
| Rounds | State | Cues |
|---|---|---|
| 1-4 (dark, no power) | Deep frozen, frost thick, almost invisible | Pool deep blue, slow thump every 12 s, frost creaks |
| 5-9 | Frost thins after power returns | Silhouette clearer; a finger twitch on boss rounds (R5); arcs on collars rare |
| 10-14 (rod lowered, full power) | Core visibly "healthy": cyan, steady | BUT each core-defence ends with a thump; eyes open for 2 s once (R10), close |
| 15-19 | First clamp band (knee) cracks; a frost-free patch shows skin texture | Breach events also drain the cryo: vents sputter, V02 leaks open on the coolant lines, alarms (V21) start in the chamber; heartbeat every 6 s |
| 20-23 | Chest band warps; glass gets a crack line (V25 decal) that grows each round; the head lifts | Eyes open permanently, dim; head turns to follow the nearest player on catwalks (5-15 deg); arcs every 1-2 s |
| 24 | Glass crack spiderwebs; frost melts to fog in the pool; ONE beacon per catwalk level | Heartbeat every 2 s, PA countdown "cryo integrity 9%" |
| 25 | Breakout at the round start (or after a fixed 20 s countdown) | below |

**Breakout (R25, ~9 s, dawn-vfx stages)**:
- Anticipation 3 s: every light in the chamber dims to 30% and tints amber; the klaxon blasts once; the pool boils
  (bubbles + steam V01 all round the rim); the eyes flare cyan -> amber-white; the hands push on the glass (cracks
  race up, V25 states 1-3).
- Build 2.5 s: clamp bands snap one by one bottom-up (each: a bolt burst of pooled sparks, an arc V17, a metal shriek,
  a 0.3 deg shake); the crane chains pull taut and the crane bridge lurches.
- Climax 0.2 s: the cylinder bursts - glass shard storm (pooled shards with Trails, outward), white-cyan flash (3.2 /
  range 18 cap), a ring shock across the pool water (ring SurfaceGui, 0.4 s), the pool surface heaves (V15 core disc
  whites out).
- Release 0.8 s: swap to the boss rig mid-fall; it lands knee-deep in the pool (water splash: stream beams + mist
  burst), roars (inhale build + blast, never a human yell - lessons).
- Linger 4-6 s: steam fog fills the pool (floor-fog recipe, x2 size), sparks rain from the broken collars, chamber
  lights stutter back to an amber emergency state for the fight; the crane hangs broken over the arena (new landmark).
- Players should see it from the catwalk ring: put the trigger on R25 start and push everyone to the core level
  first (spawn flow), or run it as a short cutscene shot list (VaultCutscene pattern, rays checked).

**Fight hooks**: cryo grenades slow it (the theme it came from); re-inserting coolant cells into the rim sockets
opens a 5 s "cryo vent" freeze window; the broken clamp bands leave weak points glowing on its body.

**Cost**: cylinder + collars + bands ~6-8k, giant sleeping mesh <= 8k, cheap VFX (frost textures, pool already
built). Best value of the three.

### C2. "THE IRON BLOOM" - spherical piston cage

**Look**: a giant sphere (~40 dia) hung at the centre of the chamber on 4 trunnion arms, bristling with ~40 radial
hydraulic pistons (P55) that pin the curled-up giant inside from every side, like a fist made of machines.
Gaps between pistons show glimpses: a shoulder, an eye, a hand gripping a piston rod. Pistons are amber with black
collars, hoses looping off each one; a catwalk ring at the sphere's equator with ladders down. Principle from real
magnetised-target fusion designs (screenshot 08: a sphere ringed by pistons with a person for scale) and the radial
frames of detector caverns (screenshot 09) - translated into a restraint.

**Restraint**: mechanical compression (pistons) + energy arcs jumping piston tip to piston tip (V17) as a "shock
cage". The giant is curled foetal - so it can look even bigger when it unfolds.

**Reads huge**: the pistons are each the size of a bus; the giant's single visible eye in a gap is as big as a
player's torso; its fingers wrap round a piston rod.

**Escalation**: every boss round a piston is pushed OUT (a hydraulic blow-off: steam + sparks + a fluid spray in
amber), the sphere tilts a few degrees on its arms, a gap widens. R15-20 a whole hand forces through a gap and grips
the catwalk railing (changing the walkable route - "a way you can't take" for a few rounds). R24 pistons cycle in
and out in panic rhythm (animated), the eye tracks players.

**Breakout**: pistons blow off in a spiral wave (pooled sparks + steam per piston, 0.08 s apart), the sphere splits
into petals (4-6 shell segments fall open like a flower - the "bloom"), the giant unfolds standing on the open shell.

**Cost**: highest: 40 pistons (instanced, 1 mesh ~600 tris each = 24k -> too much as separate meshes; bake into
2-3 big meshes + only the ~8 that move as separate parts); petal opening needs a moving-prop copy (VaultCutscene
lesson). Most original silhouette; most work.

### C3. "THE ANCHOR" - chained in the pit under a field dome

**Look**: the giant kneels in a circular pit below the catwalk levels, arms spread and pulled back by 8 enormous
cables running out to anchor bollards bolted around the chamber walls (the whole room becomes the restraint). A
head-cage (a ribbed steel muzzle cage) hangs from the polar crane over its head. A containment field dome (V26)
covers the pit; fog fills it, so the giant is a silhouette under a shimmering shell, eyes glowing through the haze.
Principle from chain-restraint concept art (screenshot 18: chains radiating from the limbs to anchors) and the
brutalist "one huge simple mass in a room" scale lesson (screenshot 16).

**Restraint**: cables + bollards (mechanical, tensioned by winches that hum) + the energy field. Players cross over
it on catwalks that pass between the cables.

**Reads huge**: the cables are thicker than a player is tall and pass right beside the catwalks; the bollards are
the size of a car; players can stand on a cable's anchor plate.

**Escalation**: the field flickers more each round (V26 ripples, arcs to the dome base); cables groan; one cable
snaps per boss round from R15 (a whip-crack across the chamber: a telegraphed lane - draped warning decals 1.5 s
before - that damages anyone on it, then it lies on the floor as new cover/obstacle); the head-cage swings.

**Breakout**: the field collapses (dome shatters as V25-style hex shards + flash), remaining cables snap in a
clockwise wave, the giant rises, tears the head-cage off and throws it (landing as debris on the arena).

**Cost**: medium. Cables are simple curve meshes; the field reuses VaultCellFX tech; a cable-snap lane is a fun
mechanic but needs server timing + telegraph work.

### Recommendation

**C1 "The Spindle"** as the base: cheapest, the strongest single image (a dark giant in a glowing frosted column in
the middle of a blue pool), and it ties the whole map's objective (coolant cells + reactor rod) into the boss story.
Borrow from C3 the **chains to the polar crane** (so the breakout yanks the crane - a big moving set-piece) and from C2
**one hand gripping something human-scale** (a hand pressed flat on the inside of the glass, at catwalk height, from
R15). Build the sleeping giant + the cylinder as ONE screenshot-first piece for the user's OK (lessons: visual work is
screenshot-first; redesigns start as 2-3 concepts - this section is those concepts).

---

## Screenshot list (C:\Users\yaq\RobloxProjects\Outbreak-subbend\screens\map3research\props\)

All are browser captures of image-search / gallery result pages (thumbnails, 800x600), for reference only.

| # | File | What to look at |
|---|---|---|
| 01 | 01_bsl4_suits_coiled_air_hoses_bsc_hoods.jpg | Real BSL-4: blue positive-pressure suits, coiled red/yellow ceiling air hoses, stainless biosafety cabinets (P17, P26) |
| 02 | 02_decon_airlock_sequence_shower_cabinet_glovebox.jpg | Entry sequence diagram (change > suit > chem shower > lab), stainless decon cabinet, glovebox line (P15, P20, P27) |
| 03 | 03_reactor_pool_cherenkov_mood_ring_railings.jpg | Pool-reactor mood: glowing blue water, ring railings, central column (V15, C1) - mostly stock/AI renders, mood only |
| 04 | 04_triga_real_pool_grating_bridge_rod_drives.jpg | Real research reactors from above: grated bridge, brass rod-drive housings, tubes into blue water (P53, P54) |
| 05 | 05_cryo_ln2_dewars_biobank_rows.jpg | LN2 dewars and biobank rows: drum shapes, lids, top panels (P28) |
| 06 | 06_specimen_tank_concepts_base_cap_spine.jpg | Specimen tank anatomy: heavy plinth + cap, glass body, back pipe spine, lit from below (P23) |
| 07 | 07_artstation_containment_chamber_observation_windows.jpg | Containment cells, observation windows, hanging cable chambers (P33) |
| 08 | 08_radial_piston_sphere_core_human_scale.jpg | Fusion-reactor sphere ringed by radial pistons, a person for scale (C2, P55) |
| 09 | 09_cern_detector_cavern_radial_scale_yellow_frames.jpg | Detector caverns: radial structure, yellow frames, tiny people = scale (C, P56) |
| 10 | 10_server_aisle_led_racks_cable_trays_raised_floor.jpg | Server aisles: LED racks, overhead trays, raised floor with cables (P42, P44, P46, V14) |
| 11 | 11_abandoned_lab_decay_layers_benches_debris.jpg | Decay layering: fallen ceiling tiles, open cabinets, debris on benches (P32, dressing) |
| 12 | 12_blast_airlock_doors_hazard_stripes_hinges.jpg | Heavy airlock / blast doors, hazard stripes, giant hinges (P07) |
| 13 | 13_cafeteria_rows_trays_strip_lights_control_room.jpg | Abandoned cafeteria: table rows, trays mid-meal, strip lights, serving line; green control room (P35, P36) |
| 14 | 14_game_ref_reactor_chamber_converging_beams_ring_walks.jpg | Game reactor chambers: arms converging beams on a central point, ring walkways (principle: radial focus) |
| 15 | 15_game_ref_containment_cells_round_hatch_striped_arms.jpg | Game lab: containment cell windows with label bands, round hatch, striped manipulator arms |
| 16 | 16_game_ref_brutalist_scale_hanging_mass_red_accents.jpg | Scale from one huge simple mass hanging in a plain room (C3 principle) |
| 17 | 17_game_ref_specimen_tank_rows_amber_green_backlit.jpg | Tank rows backlit amber/green, creature silhouettes behind glass (P23, V10) |
| 18 | 18_boss_restraint_chains_radiating_human_scale_tank.jpg | Restraint concepts: chains radiating from limbs, a scientist dwarfed by a tank (C3) |
| 19 | 19_boss_giant_tank_hall_silhouette_tiny_human.jpg | Giant tank in an industrial hall with scientists; giant silhouette over a tiny human (C1) |
| 20 | 20_uv_gate_tunnel_violet_tubes_walkthrough_arch.jpg | UV tunnels / walk-through gates, violet tube lighting (P14, V06) |
| 21 | 21_vfx_steam_leak_jet_then_billow_valves.jpg | Steam leaks: thin jet at the source then a wide billow (V01) |
| 22 | 22_vfx_cryo_fog_low_floor_spill_cold_blue.jpg | Cryo fog hugging the floor, spilling out of doors and tanks (V02, V19) |
| 23 | 23_vfx_torn_cable_sparks_white_core_orange_tails.jpg | Cable sparks: white-hot core, orange tails, few long streaks (V03) |
| 24 | 24_vfx_dust_light_shafts_pool_on_floor.jpg | Light shafts with dust only visible inside the beam, pools on the floor (V18) |
| 25 | 25_control_room_green_enamel_panels_dials_mimic.jpg | Cold War control rooms: green enamel panels, dials, mimic boards (P60) |
| 26 | 26_freight_lift_yellow_mesh_cage_guide_rails.jpg | Freight / mine lifts: yellow mesh cages, guide rails, gates (P63) |
| 27 | 27_glovebox_fume_hood_round_glove_ports_stainless.jpg | Gloveboxes and fume hoods: round glove ports, sloped sashes (P26, P27) |
| 28 | 28_game_ref_dark_lab_terminal_screens_as_light_round_door.jpg | Dark labs lit mostly by cyan wall screens; round pressure door (V12) |

Not saved on purpose: a classic zombies-map reference search showed period extremist symbols in its thumbnails (not
kept in the repo); YouTube embeds refused to play in the pane (error 153), so game frames came from image search
instead of paused videos.

## Sources (real-world references)
- Positive pressure suits / BSL-4 suit labs: https://en.wikipedia.org/wiki/Positive_pressure_personnel_suit
- BSL-4 operating procedures (JoVE): https://www.jove.com/t/52317
- Reed Research Reactor pictures (TRIGA, Cherenkov): https://reactor.reed.edu/pictures.html
- ORNL HFIR reactor bay + crane: https://www.ornl.gov/?p=105875
- TRIGA core (Wikimedia): https://commons.wikimedia.org/wiki/File:TrigaReactorCore.jpeg
- Image searches (Bing Images, ArtStation search "containment chamber", "reactor core chamber") as listed in the table.
