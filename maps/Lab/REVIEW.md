# Map 3 "The Lab": review record

## 2026-12-18 map3-polish (branch lead/map3-polish): ONE playtest-reviewer pass, whole map
Captures: `C:/Users/yaq/RobloxProjects/Outbreak-lab/screens/map3-polish/review_*.jpg` (the fixes: `fix_*.jpg`).
Gates: `tools/review/lab_routes.luau` LAB_ROUTES CLEAN (51 lines: ring, core levels, Observatory climb, 10 window legs,
WIN_LANDING); integration run r1-25 on the real map passed (chain_*.jpg).

| Area | Verdict | Findings -> fix |
|---|---|---|
| Spawn / decon | PASS | (SMG board later found under the Z2 containment Board + behind a decon arch leg -> moved to bay -39..-26; layout asserts no wall-buy within 6 of a Board hook) |
| Wing | PASS | minor: the same twin-gauge device repeats on every upper wall panel (kit L WallHi) - LEFT |
| Cafeteria + kitchen | FAIL -> fixed | well strips coplanar with the roof underside (wells +.04); under-door strips on the floor plane (map-wide: holes_cut sinks them .04); tipped table into the vending + chair, debris into a chair (moved); pale 23-tall partition (cafe_wall palette darker, steel frame round the pass, dado band over the lintel) |
| Server room | FAIL -> fixed | T2 console hung over the catwalk edge (now on the deck against the back wall, route point moved); console + rack steel read white (finish(): rack steel 98 -> 66, console's pale cool parts dark metal) |
| Core room | FAIL -> fixed | 4 floor-level bridges had no rails (LabPolish.bridgeRails: posts + hazard handrail + mid-rail, CanQuery on so LabCore's smash drops them with the deck) |
| East halls | PASS | minor: blank pale stretch on HallB near (-84, 322) - LEFT |
| Observatory + lift | PASS | watch: Obs wall edges vs roof edge strip at y 14.5 |
| Windows | PASS | plate ends coplanar with the sill/head ends (plates .08 narrower) |
| Wall-buys | FAIL -> fixed | all 7 chalks 0.65 behind the kit panels (client raycast hit the shell behind CanQuery-off panels): Lab branch in World/WallBuys draws on the board plane, fixed size, black steel-framed backing |

Not checked by the reviewer: MeshPart-to-MeshPart z-fighting (no maps/Lab/preship.json yet), seat/roof close-ups.

## 2026-12-18 map3-leftovers + rework (branch lead/map3-leftovers): ONE playtest-reviewer pass, changed areas
Captures: `C:/Users/yaq/RobloxProjects/Outbreak-lab/screens/map3-leftovers/review_01..14_*.jpg` (lead checks: `*_play.jpg`).
Gates: lab_routes LAB_ROUTES CLEAN (+ staff hall, quarters, canteen, bunks, showers, power, lever, vault link, pit by stair,
car top / foot, Vault Cell); preship zfight on the Studio dump 3488 -> 1519 (left: kit-mesh internals, see preship.json
_notes.known); sweep 45 = the known Lab false positives (room joins, Map 1 wall-buys, y-0 route) + 10 RailLamp rail ends
(renamed DeckLamp: lamps, not rails).

| Area | Verdict | Findings -> fix (by class) |
|---|---|---|
| Power Station | FAIL -> fixed | seen from the hub window, breaker wall reads; dark + not amber before power -> amber Backup pools on both turbines + the breaker wall; MAIN BREAKER plate over the cabinet tops -> raised .55. LEFT: turbines are primitive (no gauges / catwalk) |
| Staff Quarters | FAIL -> fixed | a dark hangar before power -> warm Backup pools per canteen table row, dorm bay, showers, the staff hall; (lead check) the dorm partitions bare grey: dress_wall's even 14-bay split put a door hole in every bay -> dress_wall2 (bays fitted between openings); bunk cloth read as gravel (Fabric under the Look) -> SmoothPlastic pale cloth, curtains too |
| Vault Cell lift + pit | FAIL -> fixed | ride OK (rider stays on, flush at the deck); the car a bare plate + cables ending in the air -> a cage (posts, crosshead, mesh sides +-X, kick plates), hoist ropes drum -> crosshead resized by LabLift while it rides; floor .55 over the pit floor at the bottom -> a .3 floor resting on it; pit black from the deck -> a work spot on the Vault Cell + 4 pit wall lamps; full-height neon strips + neon ring glare -> short lit tubes, a painted ring |
| Doors + wayfinding | FAIL -> fixed | frames, signs (35 studs), arrows, red -> green lamps all read; RodBayDoor face with no name (no zone box) -> the door's own AREA name + an assert (no empty face); Door_Cafe both faces CAFETERIA -> the cafe stair side names SPECIMEN WING; threshold bands now the colour of the floor they lie on; arrows to a target behind turn < / >; lamps .85 + range 10 |
| Stair wells | FAIL -> fixed | Decon stair's upper flight walls bare -> wall bays from the wing floor to its roof + a cage lamp; Obs tower near black -> landing lamps. Cafe stair mostly fine |
| Orientation pass (LabExtras, Haiku 1) | plan boards read at Decon hub + cafe (north up, area colours, labels); serving line reads; notice + menu text NOT confirmed in capture (budget used), SurfaceGui content present (6 + 7 children) | YOU ARE HERE plans at 2 walls, canteen serving line + menu + tipped trolleys, STAFF NOTICES board, 7 door-frame lights in area colour; the Decon board moved to y -33 to clear the locker fins |
- Haiku 1 orientation pass (2026-12-18): research in maps/Lab/RESEARCH.md; LabExtras (plan boards, canteen landmark, staff notices, door lights) built and applied to Lab.rbxl; LAB_ROUTES CLEAN.
