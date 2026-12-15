# Last Stop (Map 1): Radio Tower (design model, for the user's OK; not placed, not exported)

Derelict emergency radio relay tower in the drive-in lot beside the bunker. Players repair it with 4 boss-dropped parts
at the base FUSE BOX to call the evac helicopter. Script: `tower_props.py` (`radio_tower()`), QA shots:
`tower_shots.py` + the skill's `prop_studio.py`. Renders go to `screens/radio_tower/` (not committed).

## Think-sheet (dawn-build section 0)
1. **Real thing:** a guyed 4-leg steel lattice telecom / emergency-broadcast mast on a concrete pad with an equipment cabinet. Defining shapes: pad + pier footings, tapered X-braced lattice (59 studs to the rod tip), deck with rail + dish, sector panels, whips, dipole, red beacon, caged ladder, 4 guy wires to anchor blocks, base cabinet.
2. **How it's held:** pad -> pier footings -> base plates -> legs; braces/horizontals end on leg centre lines; deck on leg tops; pole on the deck; beacon on the pole; dish/panels on stand-off arms to the face; ladder on stand-offs to the horizontals; guys from leg brackets -> turnbuckles -> anchor plates on concrete blocks; cabinet on a concrete plinth on the pad; flap on a piano hinge + 2 gas struts; cables clamped to the front-right leg every 5 studs.
3. **Seen from:** the lot at eye height (cabinet + panel, 3-6 studs), walking round the pad (back has seams + a vent), 40-60 studs across the drive-in (silhouette + beacon), from under the mast looking up (lattice, cage, deck grating).
4. **What runs:** OFF = dead beacon + lenses (dark glass), a torn coax hanging beside the cabinet with a frayed end (spark VFX at SparkWire), the bay flap propped open. ON = Beacon (red) + Lens1-8 (amber) + SocketLamp1-4 + PanelLamp are separate Neon-ready meshes the game lights; activation lightning crawls CableRun1-5 to TopSpark. Sound: hum/static on repair (dawn-sound-pick, later).
5. **Story:** an abandoned emergency relay; someone already cut the padlock (it lies on the pad), the bay is open with 4 empty sockets, one coax torn off. Fixing it calls the chopper.
6. **Shared?** No: Map 1 only. One model, two states (the game toggles materials; `radio_tower(lit=False)` is a preview of OFF only).
7. **Gate:** prop_studio close-ups + quality_checklist / bug_gallery (this pass); after placement: preship (float/clip/zfight), sweep.luau, a reach walk to the panel, climb scan on the cabinet/pad (cabinet top 6.9 is a perch candidate: cap it).

## r2 (user 2026-12-14: "more like a fuse box", "too high graphically", "depth, cover, stains")
- Repair box = old outdoor fuse/breaker cabinet: grey steel, door hanging open ~165 deg on 2 of 3 hinges (sagging), throw lever down = OFF and a meter on the +X side, conduits + glands top/bottom (one rigid conduit to a junction box on the left leg), knockouts, warning-triangle plates (pictogram only), broken hasp + cut padlock.
- Derelict pass to the Last Stop values: dark galvanised steel, rust bands (laminate brown), straight drip stains on sides/back, oil + damp patches and a crack/broken corner on the pad, faded chipped hazard paint, weed tufts, litter, a tyre.
- Cover + depth: corrugated lean-to on 2 posts over the box (rear beam on the front legs), sandbag half-ring off the back of the pad, crates + cable drum on the back pad corners; the lot side stays open (5.7 between the lean-to posts). The pad is too small for a 4-stud path between the mast footings and the cover: the walk-round path is off the pad.

## Repair panel (r1 notes, sockets kept)
- Inside the fuse box: brown phenolic backboard, 3 busbars, 4 ceramic fuse holders with brass clips, a terminal strip, a work lamp (PanelLamp) under the top.
- Sockets at waist-chest height y 3.85, left -> right as seen from the lot: Socket1 round (+X), Socket2 square, Socket3 hex, Socket4 tall slot (card). Each is an empty cavity in its holder, with a blank label plate below (for a SurfaceGui) and a status lamp above.
- Suggested parts: 1 power cell (round), 2 transmitter module (square), 3 hex crystal oscillator, 4 circuit card (slot).

## Markers (`radio_tower().marks`, Roblox prop-local studs; Blender empties `RadioTower_<name>` via `kit()`)
RepairPanel (plate front centre), Socket1-4 (cavity centres), TopSpark (lightning-rod tip, y 59.5), Beacon, LightPoint1-8 (lens centres, rising y 6.8 -> 53.9), CableRun1-5 (y 9 -> 45 on the coax bundle), SparkWire (frayed end of the torn cable).

## Size, budget, placement
- Pad 12 x 12 (+-6), open door reaches x -6.2, sandbags to z 8.3; guy anchors at (+-8.5, -7) and (+-8.5, 9.5): all within r 12.8, so any yaw fits the 26 x 26 square.
- 15,215 tris (solid 14,671 + 14 glow meshes), under hero 20k (rules R5.4) and the skill's 30k; every mesh < 20k.
- Origin = pad centre on the ground, front -Z = the panel. In game (r3): Model `Level1.RadioTower` at (159.45, 0, 95.5), yaw 0 (fuse box faces north onto the lot aisle). (156, 0, 106) put the pad on a wheel stop, the DriveIn box spot and the pickup. The pad now fills the strip between the pickup (x 153.4) and the east fence (x 165.5); guy anchors are pulled in to x +-4.8. Built by `src/server/Build/RadioTowerBuild.luau` from `ServerStorage.RadioTowerKit` (asset 122621721793160, export `KIT=tower`); `Remodel.apply` re-runs it.
- Collision (for later export): pad, footings, cabinet, anchors = box; lattice, guys, cables, antennas, flap = none (+ an invisible box round the lattice base); cabinet top needs a PerchCap.

## Palette
Galvanised steel (`steel`), rust as soft brown bands at leg feet / low collars / cabinet foot (`laminate`, no streaks), cabinet green-grey (`wall`), hazard `yellow` + `rubber` black, panel `cream`, amber glow accent + red beacon. No text or letters modelled.
