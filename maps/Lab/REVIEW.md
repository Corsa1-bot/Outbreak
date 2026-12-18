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
