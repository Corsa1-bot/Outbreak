# Map 3 "THE LAB": how the best Roblox facility interiors are built (research 02)

Research date 2026-12-18. These references are for inspiration only. Never copy another game's assets, names, logos or layouts.
Screenshots are in `screens/map3research/roblox/` and are cited as `[NN]` (file prefix). Sources are listed at the end.
Studied: Pressure (Hadal Blacksite wiki shots + walkthrough frames), SCP-style facility builds (DevForum: a Control-inspired containment hub, a containment-facility architecture thread, SCP Facility V2, a facility build, an SCPF hallway), Roblox's own *Beyond the Dark* station (official build docs), Roblox's "Enhancing indoor environments" lighting tutorial, sci-fi interior tutorials and speed builds (BONES "Sci-Fi Interior" / "Unified lighting", Naru, Hibstheribs), lab and abandoned-lab feedback threads, reactor-core showcases, and a few weak examples kept as warnings. Doors, Entry Point and SCP: Roleplay are covered only briefly. Their wikis block automated fetches, and the frames I could get added nothing the others did not show.

How the images were collected: in-browser frame-stepping on YouTube kept failing on mid-roll ads, so video references are YouTube's own full-res auto-frames and thumbnails. DevForum and wiki images are the authors' uploaded originals.

---

## 0. What the good ones have in common (one paragraph)
None of the strong builds is a box with lights in it. Each one has (a) a **repeating structural bay** that you read from far away, (b) **three value bands** on every wall (dark base, mid field, dark top) with real recesses, (c) a ceiling that is never a flat lid: structure, then services (pipes, trays, ducts), then fixtures, (d) **pools of light separated by real darkness**, with some light coming from objects (floors, tanks, screens) and not only the ceiling, (e) a floor that tells you where to walk (curbs, trenches, inlays, hazard edges, stencils), and (f) **one dominant light colour per zone** plus an emergency state. Abandonment shows as *directional* disorder (things fell, leaked, were left open), not as random clutter. The weak builds are flat SmoothPlastic, evenly lit, with Neon used as decoration, no recesses and no ceiling [29][30].

---

## 1. The 12 techniques that most raise quality

Units are studs (1 stud is about 28 cm; an R6 character is about 5 studs tall). Our rules still apply: doorways at least 6 wide, map 230k tris or fewer, props 6k or fewer, no text in geometry, the client Look turns Metal into SmoothPlastic (so metal is a palette colour plus baked texture, never the Metal material).

### T1. Bay rhythm: pilaster + ceiling rib + light every 12-16 studs
**Seen in** [04] (red admin corridor: pilaster, sconce and ceiling fixture per bay), [18] (concrete pilaster frames about every 12 studs, the corridor reads as receding portals), [23][24] (ribbed sci-fi corridor), [26].
**Why it works:** repetition gives scale and speed. You count the bays as you run. The gaps between frames are where the darkness lives.
**Recipe**
- Grid: 16-stud module (Roblox's own *Beyond the Dark* station used a 16-stud grid for its whole kit [21]). Corridor bays of 12 or 16 along the run.
- Corridor section: 12-14 wide clear, 12-14 high to the ceiling grid, plenum above to 18.
- Bay frame (one Blender mesh, about 150-300 tris): pilasters 1.5 wide x 1.0 proud of the wall, a ceiling rib 1.5 deep x 1.0 down, a 45° chamfer where they meet (no hard 90° corner). Bevel all edges 0.08.
- Light per bay: one ceiling fixture centred in the bay, **not on the rib**, so each bay is a pool and each rib casts a shadow band.
- Break the rhythm on purpose every 4-6 bays: a door, a side alcove, a dead fixture, a collapsed ceiling tile. Total regularity looks procedural.

### T2. Three-band walls with real recesses (never a flat wall)
**Seen in** [04] (dark base / dark mid-rail / red panel field / dark top), [26] (dark-blue wainscot about 4 high + concrete block above), [18] (dark wainscot band about 3 high), [27] (sterile white with dark door frames and wall furniture), [19][20] (whole walls made of inset equipment panels).
**Recipe (Blender wall module 16 wide x 14 high, about 300-600 tris, 2-3 variants)**
- Band A, kick/base: 0 to 0.6, dark rubber (#2A2E33), proud 0.15, with a 45° top chamfer.
- Band B, wainscot: 0.6 to 3.5, mid-dark panel (#4A5257 or the zone colour at 40% value), inset 0.25.
- Rail: a 0.3 x 0.25 metal strip at 3.5 (catches specular, wall-wash light reads on it).
- Band C, field: 3.5 to 11, the light panel field (off-white #C5CACB in sterile zones), split into 4 x 7 panels with 0.12-wide seams that are 0.15 deep (modelled grooves on hero walls, atlas lines on background walls).
- Band D, top cove: 11 to 14, dark (#30353A), with a recessed slot 0.6 high for a hidden strip light (see T7).
- Every 2nd-3rd module gets **wall furniture**: vent grille, keypad, fire cabinet, conduit box, cable run with clips every 2 studs, sign anchor (blank face + SurfaceGui). [27] shows how much "lived-in" comes from wall furniture alone.
- Inset depth matters more than detail count. 0.25-0.5 studs of real recess gives a shadow line under Future lighting. Painted-on detail does not.

### T3. The ceiling is three layers: structure, services, fixtures
**Seen in** [03] (arched ribs + one large pipe tucked into the ceiling corner + bulkhead lights), [01] (twin red pipes run along the wall at two heights with clamp collars), [12] (coffered ceiling + exposed truss), [14] (skylight coffers + X-braced walls), [02] (truss grid over the server aisles).
**Recipe**
- Structure: beams/ribs at the bay rhythm (T1). In big rooms, trusses: 2 x 2 box section, chords 0.4, diagonals 0.3, 6-sided members, about 400 tris per 16-stud span. Never hide the structure behind a flat plane.
- Drop-ceiling zones (decon, cafeteria): 4 x 4 tile grid with 0.2 T-bars. **Remove 10-20% of tiles** to expose a black plenum with a duct or cable tray behind. The darkness inside the holes adds depth for free.
- Services: one main run per corridor. Pipes are 1.2-2.0 diameter, 8-12 sided, with clamp collars every 6-8 studs and hangers to the ceiling. Cable trays are 2 wide x 0.4 deep with 3-5 cables sagging between hangers. Ducts are 3 x 2 rectangles with flange rings every 4.
- Colour code services by purpose (water green-grey, steam/coolant pale blue, power black, gas yellow). **Not red: red = buyables in our game.**
- Fixtures: every light has a housing (frame 0.3 proud) and a diffuser. Never a bare Neon slab glued flat to the ceiling.
- Collision none on all ceiling dressing; CastShadow on for structure, off for cables and small clutter.

### T4. Pools of light, real darkness between (not even fill)
**Seen in** [01] (small cold bulkhead sconces, dark between them), [23] (pools under each fixture, black ceiling between), [19] (fixtures spaced, floor stripes of light), [13] (big hall readable only where lit).
**Recipe**
- Space fixtures so pools **just** overlap at 20-30% brightness, never fully. In corridors that means 12-16 studs apart, SurfaceLight Range 14-16.
- Ambient near black but not black: Lighting.Ambient about (14,16,20). Never raise Brightness or Ambient to "fix" a dark room. Add a pool or a bounce light instead (Roblox's own tutorial: ExposureCompensation brightens highlights more than shadows. Brightness only muddies them).
- Every dark area still needs one **readable silhouette light**: a strip at floor level, an exit sign, a lit doorway at the end. The player must always see the walls' outline and the next exit (our "dark but readable" rule).
- Flicker 1 in 8 fixtures (scripted, slow pattern + occasional burst). Kill 1 in 10 entirely (housing stays, diffuser dark grey).

### T5. Objects are the light sources (floors, tanks, screens, racks)
**Seen in** [02] (server aisles lit **from glowing floor grid panels**, racks are black silhouettes with red LED specks), [09] (a whole zone lit green from below), [07] (control room lit by a big screen), [19] (green console glow).
**Why:** light from below or from props looks designed and eerie, and it frees the ceiling to stay dark.
**Recipe**
- Underfloor grid: floor tile mesh with a 1.6 x 1.6 window pattern, emissive diffuser underneath (Neon part, or the emissive mask on a SurfaceAppearance / MaterialVariant, live since 2026, EmissiveStrength 0-40) + SurfaceLight Face Top, Angle 120, Brightness 0.8-1.2, Range 10, **Shadows off**. One light per 8-16 studs of aisle.
- Screens/consoles: emissive face + SurfaceLight Range 6-8, Brightness 1, toward the operator.
- Rack LEDs: baked into the atlas as emissive specks (no light objects).
- Pair every Neon or emissive surface with a real light if it should light its surroundings. Neon blooms but casts no light.

### T6. Big rooms: foreground, mid and background layers + haze
**Seen in** [10][11] (vertical shaft: trusses, stair flights, yellow rails, god-ray haze), [12] (columns in the foreground, gallery and catwalk in the middle, lit door at the back), [13] (truss column foreground, mezzanine catwalk with rail mid, lit wall far), [15] (stacked balconies with lit edges).
**Recipe (reactor core, observatory sightline, big halls)**
- Never one open volume. Stack 3 depth layers on every main view:
  1. Foreground frame (6-20 from the camera): a column, truss, railing or doorframe edge in silhouette.
  2. Mid layer (20-60): catwalks at 2-3 heights (12-16 studs apart vertically), stair flights linking them, cable bundles hanging between.
  3. Background (60+): the lit hero (core) or a lit wall with linear lights.
- Catwalk: 4-6 wide grate floor (atlas grate with alpha, or modelled slats), rail 3.5 high with mid-rail, kick plate 0.4, posts every 4. Hazard yellow on the top rail only (#C9A227), which reads in silhouette.
- Haze: Atmosphere Density 0.35-0.45, Offset 0, Color (38,44,52), Decay (18,22,28), Glare 0, Haze 0.5-1.5. Haze gives the far layer its falloff, so the depth reads even in the dark.
- God rays without a sun: a long thin Beam (or a tapered transparent mesh) from high fixtures, Transparency 0.85-0.92, LightEmission 1, only 2-4 per big room.

### T7. Light the architecture (wall-wash and edge strips)
**Seen in** [15] (linear lights on beam soffits wash the wall, lit balcony edges), [17] (recessed ceiling troffers lined up with the glazing grid), [14] (skylight coffers).
**Recipe**
- Hidden cove strip in the Band D slot (T2): thin emissive strip 0.2 high + SurfaceLight on the strip face, Angle 90-120, Range 8-12, Brightness 0.6-1, Shadows off. It washes the upper wall and outlines the room shape.
- Balcony and catwalk edges: a 0.15 emissive line under the lip, so each level reads as a horizontal stripe from below (the reactor and observatory need this).
- Align every lit line with the architecture grid. A strip that crosses a seam or stops short looks like a mistake.

### T8. The floor tells the route
**Seen in** [01] (raised walkway, dark edge channel, diamond plate), [03] (recessed floor trench with grate running down the corridor), [18] (floor stencil arrow + zone name), [24] (hazard-striped floor edges, panel inlays), [16] (glass/rail edge over a void).
**Recipe**
- Border inlay 1 wide next to every wall in a darker/lighter tone (hides the wall-floor join, frames the walkway).
- Main path: a centre trench 2 wide x 0.5 deep with a grate (sit it **below** the walk surface so zombies path over it; collision box flat at floor level).
- Hazard edges (yellow/black 45° stripes, 0.5 wide) only at real hazards: lift edge, reactor ring, UV gate threshold, open floor hatches.
- Stencils (zone letters/arrows) as Decals on the floor at junctions. No text in geometry. Text via SurfaceGui or Decal only.
- Floor material per zone (T9), never the same tile everywhere.

### T9. One light colour per zone + power states
**Seen in** [05] (maintenance in pure red emergency light), [06] (hot zone in orange haze), [09] (green zone), [04] (red/neutral admin), [01] (cold blue-white heavy containment). Pressure uses this hard: you know where you are from the colour alone.
**Recipe**
- Each zone gets ONE dominant light colour + the shared neutral (cold white). See section 2 for the values.
- Our map has **power states** (backup r1-4 > full power after the reactor > lights-out in the Director fight). Build each zone's lights in 3 tagged groups: `Backup` (dim, red/amber, 30% of fixtures), `Main` (the zone colour), `Accent` (emissives, screens, tanks). The power script toggles groups. Do not build one light set and dim it.
- Per-zone ColorCorrection tint swapped on zone entry (client Look config, Lane B), with a short tween (0.6 s).

### T10. A small modular kit + one trim atlas (our palette-atlas pipeline fits this)
**Seen in** [21] (the *Beyond the Dark* wall kit: a few modules on a 16-stud grid, swappable wall, door and window sections), [22] (one trim sheet: each row a different surface treatment). Roblox's own write-up: about 90% of the architecture used a handful of trim sheets, packaged as shared master materials.
**Recipe (headless Blender)**
- Kit per zone family: wall 16x14 (plain / vent / panel-door / damaged), corner in + out, doorway 8-wide opening (6+ clear), pilaster-rib frame, ceiling tile 16x16 (grid / open-plenum / collapsed), floor 16x16 (tile / grate / trench). That is 12-18 meshes, each reused 20-200 times (same MeshId + texture = cheap repeat draws).
- One **Lab trim atlas** (1024 or 2048) with horizontal rows: white panel + seam, dark rubber base, brushed metal rail, hazard stripe, vent grille, diamond plate, grate (alpha), concrete, rust/grime gradient, wet-floor sheen mask, emissive strip, rack-LED field, sign blanks. UVs snap modules to rows, as in our palette-atlas method.
- Bake into the atlas: AO at wall bases and under rails, edge wear on bevels (pointiness), drip streaks under vents and pipes (brown/grey/green, never red), grime falloff 1.5 studs up from the floor.
- Bevel everything 0.05-0.1 (one segment). A Future-lit bevel catches a highlight line, and that line is half the "quality" look.

### T11. A focal point at the end of every sightline
**Seen in** [07] (a lit screen wall above the console desks), [18] (an emblem on the end wall of the corridor), [12] (a lit doorway framed by columns).
**Recipe**
- Every corridor longer than 3 bays ends on something lit: a door with a lit frame, a sealed blast door with an amber beacon, a window into the next zone, a big blank sign face (SurfaceGui anchor).
- The reactor core is the map hero (spawn-side sightline reserved, per our map rules). Glimpse it early through a window or grate from the decon/server side.
- Keep focal lights 1.5-2x brighter than the corridor pools. The eye goes to the brightest thing.

### T12. Directional abandonment, kept off the nav paths
**Seen in** [08] (a steam leak from a burst line over a floor channel), [28] (drawers left open, a cracked observation window), and the DevForum feedback on abandoned labs: "too intact"; add broken objects, corrosion, holes in ceiling/floor, glass shards under the broken window, hanging torn and sparking wires.
**Recipe**
- Every abandonment prop answers "what happened here": ceiling tiles fallen **under** the open plenum holes, glass shards **under** the broken tank (fan shape away from the impact), cables hanging **from** the open tray, a chair rolled **away** from the desk, papers drifting **toward** a vent.
- Living hazards: 1-2 steam leaks per zone (ParticleEmitter + hiss), sparking cable ends (short bursts every 3-8 s + PointLight flash, Range 6), dripping water (small drip particles + puddle decal).
- Barricades and blast doors half-closed (reads as "they tried to seal it").
- All of it collision none or a flat box; nothing in a doorway or the 6-wide paths; our "zombies walk past = none/box" rule.
- **Moderation:** no blood, gore or red smears (the account was warned). Grime is brown, grey, rust or chemical green. "Outbreak" reads through broken glass, warning lights, hazmat props, quarantine tape and claw marks on metal, not blood.

### Engine settings that sit under all 12 (verified in the Roblox docs + DevForum)
- **Lighting:** Technology Future; **LightingStyle = Realistic** (precise shadows + specular from local lights; Soft is the flat look [25]); ShadowSoftness 0.2-0.3; **PrioritizeLightingQuality = true** (keeps the close-range shadows when quality drops); GlobalShadows on; EnvironmentSpecularScale 0.6-1 (metal and wet floors reflect); **EnvironmentDiffuseScale 0-0.15 underground** (otherwise the skybox tints everything); black or near-black skybox; ClockTime 0 + low Brightness so no sun leaks; shell walls at least 2.5 thick.
- **Shadow budget:** point-light shadows are by far the most expensive; spot shadows are cheapest when the angle is under about 120°, then surface lights (Roblox staff). Keep at most 3-4 shadowed lights in any view, use narrow SpotLights for them, and turn **Shadows off** on fill, strip, underfloor and sconce lights. Aim for 12 or fewer local lights affecting a view. Disable lights in zones that are still closed (our zones are bought: they stay off until opened).
- **SurfaceLight vs SpotLight:** a SurfaceLight emits from the whole face (light strips, panels, screens); a SpotLight only from the part centre. Use SurfaceLights for linear fixtures.
- **Glass trap (critical for the specimen tanks and the observatory):** the Glass *material* hides every non-opaque thing behind it (transparent parts, particles, beams, decals on transparent parts, world GUIs). Tanks and observatory panes must be **SmoothPlastic/Plastic at Transparency 0.55-0.75 with a slight tint + Reflectance 0.05-0.15**, or a MeshPart with SurfaceAppearance AlphaMode Transparency, **not Glass**, so bubbles, liquid and specimens show through. Keep transparent layers at least 0.1 apart (z-fighting/sorting flicker was the main complaint on a DevForum cryo capsule).
- **Post:** Bloom Intensity 0.6-0.9, Size 24-32, Threshold 1.1-1.4 (only emissives bloom); ColorCorrection Contrast 0.08-0.12, Saturation -0.15 to -0.25, zone Tint (section 2); ExposureCompensation -0.2 to 0; SunRays off; no DepthOfField in gameplay.
- **Perf:** CastShadow off on small dressing and cables; RenderFidelity Performance on small or far props; CollisionFidelity Box and CanCollide off on dressing; reuse meshes (one kit); Model StreamingMode / LevelOfDetail StreamingMesh for the huge reactor shell if StreamingEnabled is used.

---

## 2. Palette + lighting recipe per zone (dark and abandoned, still readable)

Rule of thumb: sterile does **not** mean bright. The white panels are off-white (never #FFFFFF, which blows out under Future) and sit in darkness. They only look white inside the pools. Value plan: about 60% of any frame is mid-to-dark; the brightest values are the light sources + the focal point. Glow family for the whole map = **clinical cyan-white**; danger accent = **toxic green** (specimen / irradiated / reactor leak); **red only for emergency/backup state and buyables**; amber/yellow = paint (hazard stripes, rails), never a glow colour except warning beacons. UV violet appears only inside the decon gates.

Colour temperature reference (Roblox Color3): 6500K cold white (205,225,255) | 5000K neutral (235,240,245) | 3500K warm (255,214,170) | 2700K tungsten (255,190,130) | emergency red (255,45,35) | amber beacon (255,150,40) | UV (130,70,255) | toxic green (120,255,90) | coolant cyan (80,210,255).

| Zone | Surfaces (hex) | Main lights | Accent/emissive | Backup state (r1-4) | Atmosphere + CC tint |
|---|---|---|---|---|---|
| **Decon halls** | panels #C5CACB, seams #8E969A, base band #2A2E33, floor epoxy #5B6266 + white tile #A9AFB1, hazard #C9A227/#1E1E1E | ceiling troffers in housings, SurfaceLight (205,225,255) Br 1.4 Rg 15 Angle 100, one per 12-16 bay, shadows on every 3rd; 1 in 8 flickers | UV gates: violet emissive rings + SurfaceLight (130,70,255) Br 3 Rg 10, shadows off, gate pulses on pass; amber beacon at each gate (SpotLight rotating, Br 2, Rg 20, Angle 40) | troffers off, amber wall sconces only, 1 per 2 bays, PointLight Rg 9 Br 0.6 | Density 0.3, Color (38,44,52); CC Tint (232,240,255), Sat -0.2 |
| **Specimen wing** | dark room: walls #2E3438 + #474F53 panels, floor dark wet tile #2A2F31 (high specular), tank frames gunmetal #3B4146 | **tanks are the lamps**: each tank base SurfaceLight up (toxic/teal) Br 1.2 Rg 12 + liquid emissive; ceiling only weak cold spots over the aisle (SpotLight Angle 60, Br 1, Rg 20, shadowed, 1 per 3 tanks) | liquid teal-green (80,220,170) / sick green (140,210,80) variants; broken tanks drained, dark, red-free shard decals | tanks at 40% + flicker; aisle spots off | Density 0.4, Color (30,40,38), Haze 1 (liquid glow haze); CC Tint (225,245,235), Sat -0.15 |
| **Cafeteria / break** | the ONE warm room: wall #8A7D6E lower / #B9B2A6 upper, floor terrazzo #6E6A63, tables #3E6A6E teal + chairs #B5652B rust-orange (desaturated) | pendants 3000K (255,200,150) SpotLight down Angle 110, Br 1.6, Rg 16, shadows on 3 of them; half the pendants dead or hanging by one cable | vending/menu screens cyan emissive, fridge light (opened door) PointLight Rg 6 | 2 pendants on, amber | Density 0.25, Color (44,40,36); CC Tint (255,244,232), Sat -0.1 |
| **Server room** | racks #15181C, floor #1E2226 + **light grid tiles**, walls #2A3036, cable trays #4A4F55 | **underfloor grid** in aisles (205,225,255) or (110,170,255): SurfaceLight Face Top, Br 1, Rg 10, shadows off, every 8-12; ceiling dark, 1 shadowed narrow spot at each aisle end (Angle 50, Br 2, Rg 30) | rack LED specks green/amber/cyan (atlas emissive), failed racks blinking red (1-2 only); terminal screens cyan SurfaceLight Rg 6 | grid at 30% + red failure strobes in a few racks | Density 0.3, Color (20,26,36); CC Tint (225,235,255), Sat -0.25 |
| **Reactor core** | concrete shaft #4C5154 / #3A3F42, steel catwalks #575E63, rails hazard yellow #C9A227, core housing #2B3035 | **the core is the key light**: several SpotLights outward from the core ring (coolant cyan (80,210,255), Br 3-5, Rg 60, Angle 70, 2 shadowed max) + SurfaceLights on the core faces; edge strips under every catwalk level (emissive line + SurfaceLight Rg 8) | core glow cyan when stable, toxic green when leaking (boss phases); amber rotating beacons at lift/rod; god-ray beams from high work lamps | core dim green-grey pulse, red beacons only; lights-out phase: everything off except core veins + muzzle flash | Density 0.45, Color (30,42,50), Decay (18,24,30), Haze 1.5; CC Tint (225,240,250), Sat -0.15 |
| **Director's observatory** | clean, darker luxury: walls #24292E, panel trim #8E969A, floor dark polished #1C1F22 (specular), glass panes tinted (0.65 transp, #9FB8C4) | low: desk lamps 3500K SpotLight down Br 1.2 Rg 10; the view through the glass IS the lighting (reactor below lights the room from underneath) | console screens + one big screen wall cyan; floor edge strip along the glass | screens only | Density 0.2 (room), Color (28,32,38); CC Tint (230,238,250), Sat -0.2 |
| (Vault Antechamber, spawn, built) | as built | red emergency (per design) | | | |

Readability checks per zone: (1) the next exit/door is lit or framed by a strip; (2) the floor edge is visible (inlay or strip) everywhere a player walks; (3) zombie spawn mouths are dark but outlined (a faint rim light or an emissive vent edge) so players can read the threat.

---

## 3. Depth checklist per zone (every wall, ceiling and floor gets these layers)

Common base (every zone): walls = base band + inset field + rail + top band + pilaster/rib per bay + wall furniture every 2-3 modules; ceilings = structure + services + housed fixtures + 10-20% open/broken; floors = border inlay + zone material + route marker + grime falloff at walls; abandonment = at least 3 "what happened" stories per room; lights = pools + one readable silhouette light + backup group tagged.

**Decon halls (long narrow, sterile)**
- Walls: white panels with deep seams (0.15), dark base band, mid stainless rail, **shower/nozzle heads in a row at 9 high**, drain-grate kick vents, glass inspection windows (inset 0.5, frame 0.3) into side rooms.
- Ceiling: drop-tile grid, tiles missing over damaged bays, sprinklers, mist nozzles, a duct running the length.
- Floor: white tile with a darker border, **centre drain channel**, hazard stripes at every gate threshold, puddles (decal + specular).
- Gates: a thick portal frame (2 deep, 1.5 wide jambs) with emissive rings, side control boxes, amber beacon on top, warning-sign blank faces.
- Abandon: a decon suit slumped on a bench, a door jammed half-open, a burst mist line venting.

**Specimen wing (rows of tanks)**
- Walls: dark panels, tank service bays (pipes descending into each tank top, valve wheels), clipboard/status screen per tank.
- Ceiling: pipe manifold above the tank row (one large header pipe + a drop per tank), cable trays, hoist rail.
- Floor: wet dark tile, grated trench in front of the tanks, raised plinths 1.0 high under the tanks, hazard edge on the plinths.
- Tanks: base ring + collar + 0.6-transp tinted shell (not Glass) + inner liquid cylinder (inset 0.15) + bubbles particles + a floating silhouette; **intact + broken variants** (broken = jagged shell mesh, drained, shards fanned out, liquid puddle decal) for the mid-round breaks.
- Abandon: one tank wrapped in quarantine tape, an overturned trolley, a sparking cable at a dead tank.

**Cafeteria (open, the box room)**
- Walls: lower wood or laminate wainscot, upper paint, a serving counter with a tray rail, menu-board blank faces, notice boards.
- Ceiling: acoustic tiles with several fallen, pendant lamps on cables (some swinging or hanging), a ceiling fan or extract hood over the kitchen.
- Floor: terrazzo with a border, food-tray debris, toppled chairs, a dragged table.
- Abandon: barricade of tables at one door (not blocking the nav path), vending machine tipped with a lit screen, a fridge door open (light spill).

**Server room (rack maze)**
- Walls: equipment panels like [19][20], wall-mounted UPS/battery cabinets, cable conduits climbing the walls.
- Ceiling: **dense cable trays** in 2 tiers, ducts, fire-suppression pipe (gas cylinders on one wall), dark truss grid.
- Floor: raised access-floor tiles 2x2, **light-grid aisles**, one or two lifted tiles showing cable chaos below.
- Racks: 2 wide x 3.5 deep x 8 high, doors with perforated atlas, LED emissive field, some doors open with cables spilling.
- Abandon: a rack toppled into the next one (forms a maze wall, collision box), a terminal still running (screen glow), sparking PSU.

**Reactor core (huge, vertical, catwalks)**
- Walls: concrete ring wall in tall panels with buttress ribs every 16, lit level bands (T7), maintenance ladders, warning-sign blank faces at each level.
- "Ceiling": the shaft top, crane/gantry rail ring, radial trusses converging on the core, hanging cable bundles.
- Floors: 3 catwalk levels + core ring platform, grate floors, kick plates, yellow top rails, stair flights linking levels, lift cage at the edge.
- Core: layered housing (base + coolant pipes radiating + coil rings + glow window), with the boss held inside: a cage of vertical bars or clamps, emissive restraint rings.
- Abandon: one catwalk section sagging/broken (blocked with tape + sawhorse, not a fall trap unless designed), cables torn off the core sparking, steam venting from a ruptured coolant line.

**Observatory (glass, above the reactor)**
- Walls: dark luxury panels, angled window mullions (glass from floor to ceiling on the reactor side), desk consoles in tiers facing the glass, a big screen wall behind.
- Ceiling: clean recessed coffers with cove light (T7), one large central fixture dark.
- Floor: polished dark floor with a lit edge strip at the glass, tiered steps (1-stud risers) toward the window.
- Abandon: a cracked pane (decal + a slightly displaced pane mesh), papers on the floor, an office chair against the glass, the freight lift door half-open with an amber light inside.

---

## 4. Common mistakes that make Roblox labs look cheap
1. **Flat SmoothPlastic, untextured, uniform grey** walls and floors [29]. Fix: banded walls, real insets, a textured atlas (concrete, panel, metal), bevels.
2. **Neon as decoration everywhere** [30]: saturated green/red/pink slabs on every surface, no hierarchy. Fix: emissives only where a light physically is; one glow family per zone; pair every glow with a real light or none.
3. **Evenly lit room** (big ambient, Brightness up, ExposureCompensation up). Fix: pools + darkness; brightness from local lights.
4. **CastShadow off on architecture**, so shadows look like an invisible sun (a DevForum critique of a reactor control room). Fix: shadows on for structure, off only for clutter.
5. **Flat ceiling lid** with Neon rectangles stuck on it. Fix: T3 layers + housings.
6. **Lights perpendicular to or misaligned with the corridor grid** (an SCPF hallway critique). Fix: align every fixture to the bay rhythm.
7. **Everything in concrete** or one material for the whole facility (SCP builders' own critique). Fix: a distinct material and colour set per zone.
8. **Glass material on tanks/windows**, so particles, liquid and beams vanish behind it. Fix: transparent SmoothPlastic or SurfaceAppearance alpha.
9. **Too intact for "abandoned"**: everything straight and clean (DevForum abandoned-lab feedback). Fix: T12 directional disorder.
10. **Random clutter** (crates and barrels in every room, toolbox props with mixed styles). Fix: props that belong to the room's function + one style kit.
11. **Big room = empty box with a hero in the middle**. Fix: T6 three layers, catwalk levels, haze.
12. **Hard 90° edges everywhere, no bevels** (a DevForum facility critique). Fix: 0.05-0.1 bevels and chamfered junctions.
13. **Text, logos or numbers modelled in geometry**, or other games' insignia. Fix: blank faces + SurfaceGui, our own iconography.
14. **Red everywhere** (emergency red plus red pipes plus red props): it fights our buyable colour code. Red only for the emergency state and buyables.
15. **Blood decals and red streaks** to sell the outbreak: moderation risk. Use glass, scorch, chemical stains, claw marks and tape.
16. **Too many shadowed PointLights** (forum reports: FPS drops from about 16 shadowed point lights). Fix: the shadow budget above.
17. **Dark for its own sake**: players lose the walls and the exits. Fix: one silhouette light per space + lit exits + floor edge strips.

---

## 5. How this maps onto our pipeline (short)
- Blender: the 16-stud module kit per zone family (T10), one Lab trim atlas, bevels, AO/grime baked; tris per module 300-600, trusses 400 per span, tanks 1.5-2.5k (intact) / 2-3k (broken), the core hero 15-20k.
- Studio: lights as tagged groups (`Backup`/`Main`/`Accent`) per zone for the power script; per-zone ColorCorrection tint + Atmosphere in the Lane B Look config; UV gate, steam, spark and tank-bubble effects follow dawn-vfx (core, glow, body, haze, particles).
- Gates: every corridor passes the T1/T2/T3/T8 checklist before the Play review; a big room passes T6 (3 layers visible from its main entrance) + the shadow budget count.

---

## Screenshot index (`screens/map3research/roblox/`)
01 Pressure heavy containment: pipes at two heights, curb, bulkhead sconces | 02 Pressure server farm: underfloor light grid, black racks | 03 Pressure corridor: ceiling ribs, corner pipe, floor trench | 04 Pressure admin corridor: bay rhythm, banded wall | 05 Pressure maintenance: pure red emergency | 06 Pressure hot zone: orange haze + catwalk | 07 Pressure lockdown control room: screen focal | 08 Pressure steam leak over the floor channel | 09 Pressure green zone tunnel | 10 Control-inspired shaft: trusses, stairs, god rays | 11 the same shaft: ring layers and catwalks | 12 Control-inspired hall: columns, coffers, balcony | 13 facility big hall: truss, mezzanine, fog | 14 skylight coffers + X-braced walls | 15 atrium: wall-wash linear lights + balconies | 16 corridor: glazing and rail over a void | 17 lobby: recessed ceiling + glazing | 18 hallway: pilaster bays, dark wainscot, floor stencil | 19 lab panel-wall corridor, light rhythm | 20 panel wall with gauges, close-up | 21 Beyond the Dark modular wall kit (16-stud) | 22 Beyond the Dark trim sheet | 23 sci-fi corridor ribs + light pools | 24 sci-fi interior: hazard floor + panel walls | 25 LightingStyle Soft vs Realistic | 26 maintenance: two-tone wall + fluorescent rhythm | 27 sterile white medical corridor + wall furniture | 28 abandoned lab: open drawers + cracked glass | 29 CHEAP: flat plastic control room | 30 CHEAP: oversaturated neon everywhere.

## Sources
- Pressure wiki, Hadal Blacksite room gallery: https://urbanshade.org/Hadal_Blacksite
- Pressure walkthrough frames (YouTube auto-frames): https://www.youtube.com/watch?v=BSJMyfPBUOc , https://www.youtube.com/watch?v=iaOVakj47w4 , https://www.youtube.com/watch?v=QwOMCJHNnyo
- Beyond the Dark, building architecture (16-stud grid, trim sheets, SurfaceAppearance, packages): https://create.roblox.com/docs/resources/beyond-the-dark/building-architecture
- Beyond the Dark showcase thread (performance feedback): https://devforum.roblox.com/t/beyond-the-dark-a-vistech-showcase/1517795
- Enhancing indoor environments (LightingStyle Realistic, light types, exposure, CC): https://create.roblox.com/docs/tutorials/building/environments/enhancing-indoor-environments
- Global lighting properties: https://create.roblox.com/docs/environment/lighting
- Future lighting shadow costs (staff): https://devforum.roblox.com/t/future-is-bright-phase-3-released/878634 ; perf reports: https://devforum.roblox.com/t/very-poor-performance-with-future-lighting-technology/1439704
- Emissive masks live: https://devforum.roblox.com/t/emissive-masks-are-now-live-for-published-experiences/4357705
- Glass hides transparent objects: https://devforum.roblox.com/t/make-glass-work-with-transparent-parts/259336
- Control-inspired facility area (30k parts per area, meshes for pipes/ceilings): https://devforum.roblox.com/t/feedback-needed-control-inspired-facility-area/1733151
- Containment facility architecture (neon sign critique): https://devforum.roblox.com/t/containment-facility-architecture/2776493
- SCP Facility V2: https://devforum.roblox.com/t/scp-facility-v2-feedback/1761652 ; Facility build: https://devforum.roblox.com/t/facility-build-feedback/1822393 ; SCPF hallway: https://devforum.roblox.com/t/scpf-hallway-creation/753562
- Lab section build: https://devforum.roblox.com/t/completed-a-section-of-my-lab-build-feedback-always-appreciated/904473 ; Abandoned lab: https://devforum.roblox.com/t/feedback-on-my-abandoned-lab/879489
- Power core control room (CastShadow / env scale tips): https://devforum.roblox.com/t/feedback-on-power-core-and-power-core-control-room/712209
- Tutorials: BONES "Sci-Fi Interior" https://www.youtube.com/watch?v=wgRvZ5M8OnA , "Unified lighting" https://www.youtube.com/watch?v=6zSe8cuBB_I ; Hibstheribs speed build https://www.youtube.com/watch?v=tvfOjJavRX0 ; maintenance sector https://www.youtube.com/watch?v=BMzXtBAXP8k ; Site Sentinel map release https://www.youtube.com/watch?v=R3VF7VLGKq8 ; reactor showcase (cheap example) https://www.youtube.com/watch?v=cy0cGH6P1qU
