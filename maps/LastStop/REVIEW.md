# Last Stop: play-test review (review 11, TARGETED re-walk after PR #229, Level1 rebuilt + saved)

MAP: Last Stop  VERDICT: **FAIL**  (zones walked: 6/6 targeted + Z3 carried, six-view stops: 13, images: 79)

Scope (vault/preship.md section 4): re-walk the zones PR #229 touched plus the failed zones. Z3 Car wash untouched, carried.
One FAIL left, same class as review 10 (C1, window landing blocked by a prop): **Window_1_4 / CoolerBank3_s3**. The zombie landing point has no path out at the brain's agent radius.

| Zone | Verdict |
|---|---|
| Z1 Shop + garage | **FAIL**: CoolerBank3_s3 still inside the Window_1_4 landing / Repair box (PathfindingService NoPath from `Inside`) |
| Z2 Diner | PASS (booths off Window_4_1/4_2, pendants moved with them) |
| Z3 Car wash | PASS (previous full walk, review 10) |
| Z4 Laundry | PASS (minor: window-aisle pinch 4.5 at the new washer) |
| Z5 Motel + pool | PASS (lounger along the gallery edge; SE corner slot closed) |
| Z6 Drive-in (pickup stop only) | PASS (minor: pickup tail 5.6 off the fence) |
| Z7 Back lot / Street | PASS (both review-10 pockets fixed; minor: 2.0-4.1 squeeze strip behind the moved sedan) |

## How this run was done
- Studio in Edit, TestLock already "A" (kept for the run). Play, then Client `Remotes.Party:FireServer("Solo","LastStop")` -> GameState Playing.
- Server loop 0.3 s: DevGod, MaxHealth/Health 1e6, Zombies cleared, FireRateMult 0.001, Reserve/Mag 0. All 26 `Zone` models `Open`; 130 `Door_*/Debris_*/Shutter_*/Buy_*` parts sunk 60 with CanCollide/CanQuery off.
- Client: ScreenGuis off, RenderStep hid rig + camera viewmodel. Character never moved on its own.
- Walk: `Humanoid:MoveTo`, 6 s per waypoint, positions read back from the root. Captures at eye height (root + 1.6), S/W/N/E/D(35 down)/U(30 up).
- Window-approach check on all 19 windows (Edit, static): rays from each `Block` inner face along the inward normal, lateral -2.9..2.9 step 0.5, y 0.6/1.5/3/4.5, plus a r1.8 cylinder at `Inside`. Then in Play (Server): `PathfindingService` path from every `Inside` to (3,3,-12), AgentRadius 1.8, no jump.
- Teardown: loop off, RenderStep unbound, stopped my own Play; Edit: TestLock nil, camera Fixed.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`, files `mcp-Roblox_Studio-blob-<id>.jpg`.

## FAIL findings

### [C1 / D3] Window_1_4 (-25, 42) landing blocked by CoolerBank3_s3 (Z1 shop)
- `Shop/CoolerBank3_s3` collidable hull `_C2` spans x -20.45..-12.35, z 42.98..47.64.
- `Window_1_4.Inside` = (-21.5, 3, 42). Cooler corner (-20.45, 42.98) is **1.44** from it (agent radius 1.8).
- `Repair` box (x -25.5..-18.5, z 38.5..45.5) overlaps the cooler by 1.95 x 2.5.
- Clear depth in front of the barricade: 8 for z 39-43, **4.05** for z 43.1-45 (the north third of the opening).
- **Pathfinding: `Inside` -> (3,3,-12), r1.8: NoPath** (r1.2 Success; start 1 stud south at (-21.5,41): Success). Every other window: Success.
- The PR #229 note "clear of Window_1_4" is not true under the C1 rule; the 3-door trim only moved the corner from 0.9 to 1.44 off the landing.
- Images: N view `1795485463868-lq399w` (cooler bank beside the window), W `1795485462535-3136lp`, U `1795485468234-p1i1fp`.
- **Fix (pick one), then re-run the pathfinding probe:**
  1. Shift both banks east ~2.6: CoolerBank3_s3 to x -13.8 (west edge -17.85), CoolerBank4_s4 to x -3.6 (x -8.9..+1.7). The SMG board at (8.5, 47.5) stays clear (about 4 studs).
  2. Or make bank A 2 doors with its west edge >= x -18.0 (e.g. x -17.75..-12.35).
  Target: `Inside` >= 3.6 from any collidable prop, `Repair` box free, PathfindingService Success at r1.8.
- **Same class elsewhere:** none. All 19 windows probed: only Window_1_4 fails pathfinding or the landing cylinder. Window_6_2 has DryerStack_s1 at the extreme span edge (2.28 at lateral -2.9, x 102.9), carried minor, path Success.
- **Gate gap:** the Studio sweep and preship.py both passed this. Add the pathfinding probe (`Inside` -> map centre, AgentRadius 1.8, AgentCanJump false; NoPath = FAIL) to `tools/review/sweep.luau`. Make the landing clearance radius 1.8 + margin, not "point not inside a prop".

## Per-change check (PR #229)
| Change | In person | Result |
|---|---|---|
| Shop gondola by Window_1_3 moved 0.8 S | Gondola2W_s5 now z 40.13..48.27, 1.1 past the window span (33-39). Depth 8 across the span. | ok (`1795485501383-0a0ioz`) |
| Cooler bank A 3 doors at x -16.4 | Still in the Window_1_4 landing / Repair box | **FAIL** (above) |
| Garage red drum beside the blue (-57.4, 26.5) | Both grounded, 2.5 N of the Window_2_2 span; red drum front tangent to ToolChest2_s1 drawers (0.00 overlap, reads as stacked tight) | ok, minor (`1795485539063-cqr7rm`) |
| Workbench 7 long | Runs z -11.2..-3.8, 0.76 short of the Window_2_1 span; boxes under, pegboard on the wall | ok (`1795485571529-r773ub`) |
| Diner booths x 45.5 / 58.5, z -34.8 | Flank Window_4_1, 8 clear between them, depth 8 at 4_1 and 4_2; pendants above each booth | ok (`1795485592695-xp5uo3`, `1795485601112-py9sz2`) |
| Laundry: one washer x 95 on the window wall | Between 6_1 and 6_2, outside both Repair boxes, paths 6_1->6_2 Success | ok, minor (aisle pinch below) |
| North pool lounger along the gallery (102, -9) | z -10.07..-7.93, just outside the pillar line (pillar face -11.65), grounded, clear of the laundry exit lane x 91-99 | ok (`1795485742873-aebn2c`) |
| 1.6 chain-link at motel SE corner (140.2, 45.25) | Slot closed: rays N from the pocket all hit Fence037/Fence028; no gap | ok, minor (double posts) (`1795485787489-giawg1`) |
| Red sedan to (44, 63.2) | Window_5_2 approach depth 8, path Success; south lane 8.4-10.5 wide to the DriveInGate | ok, minor (strip behind it) |
| Blue dumpster to (8, 60.5) | North face z 63.3-63.9, 5.6-6.2 to the fence; 1.65 E of the Window_5_1 span, depth 8 | ok (`1795485983329-0oimvs`) |
| Cream wagon to x 63.5 | East face x 71.5-72.5; Window_3_2 depth 6.95-7.9, path Success; door open, grounded | ok (`1795486062210-8sq96i`, `1795486067710-j1lupn`) |
| Semi wreck sunk 0.3 | Bottom -0.30 vs ground 0.00 (beyond the x -61 slot wall, not visible from inside: `1795486126259-gl0e5e`) | ok, minor |
| Drive-in pickup 1.5 S (102, 61.5) | Grounded; tail z 52.15, 5.6 off Fence034; 1.25 over the west edge of the Debris_DriveIn opening, 2.9 N of it | ok, minor |

## Minor notes (not blocking)
- Z4 [B3] Laundry window aisle pinches to **4.5** (z -36.25..-31.75) between the new Washer_s1 (95, -37.5) and the washer island (z -30.5). It is 7.75 elsewhere. Players and agents still pass. To restore >= 6: move the island 1.5 N (z -29), or put the lone washer in a corner. `1795485658042-wlqcpl`, `1795485665194-0pgmie`.
- Z4 [C1] The lone washer reads as a plain cream block with a teal top from the room. No visible lid or door at eye height. `1795485658042-wlqcpl`.
- Z7 [B3 odd gap] Behind the moved sedan there is a squeeze strip, 4.1 wide at x 36 narrowing to 2.0 at x 48, between the car and Fence016 (z 69.5). I walked it end to end, (34.5,66.9) to (54.3,68.2). Pathfinding r1.8 reaches it, so it is not a camp spot, but it reads as an odd slot. Push the car's north face to <= 0.5 off the fence (centre about z 65.0) or >= 6 off it. `1795485950449-cvp0kd`, `1795485944898-k3gv8f`.
- Z6 Pickup tail to Fence034 is 5.6 (was 7.1). Not a needed route (the lot is open north of it); 0.5 N (z 62) restores 6.1.
- Z5 SE corner: the new 1.5 panel and the Chainlink6_np end post stand side by side, so the corner reads as a doubled post. The pocket between stair B and the east wing (x 134.75-140, z 37-45.5, 5.25 wide, dead end) is pre-existing.
- Z1 garage: Drum_red_2 touches ToolChest2_s1 drawer fronts (tangent, 0.00).
- Z2: DinerPendant2 light source (invisible) sits at x 60 while the shade moved to 58.5 (cosmetic, light only).
- Carried from review 10 (seen again this walk): diner black tiles render pure black; stair B side stringer is a flat navy slab (`1795485781536-yyawf6`, `1795485737371-fxvv01`); south road edge at z -69.3 is an invisible collider (Fence002) with open land behind it (`1795486092726-9vynar`, `1795486060427-ybps82`).

## BLOCKED routes
- None. Stalls were all straight-line MoveTo into a prop and cleared by walking round:
  - shop gondolas at (-7,31)
  - booth 58.5 when going diagonally
  - laundry washer island (go round the east end)
  - drive-in pickup tail
  - forecourt pump island / teal sedan (carried)
  - the wagon from the north-west (reached the Window_3_2 pocket via (74.5,-50.5))

## Captures (blob ids; S/W/N/E/D/U = -Z/-X/+Z/+X/35 down/30 up)
| Stop | Position | S | W | N | E | D | U |
|---|---|---|---|---|---|---|---|
| Z1_W14 (Window_1_4 / cooler) | -19.8,40 | 1795485461003-aqfx58 | 1795485462535-3136lp | 1795485463868-lq399w | 1795485465321-0tycne | 1795485466801-xp6vei | 1795485468234-p1i1fp |
| Z1_W13 (Window_1_3 / gondola) | 18.3,37.3 | 1795485496484-d5troe | 1795485498100-jlh2kh | 1795485499683-xge77s | 1795485501383-0a0ioz | 1795485503100-exz3a2 | 1795485504815-ij9n87 |
| Z1G_D (garage drums) | -53.2,21.2 | 1795485532449-30naa5 | 1795485534065-mh51kq | 1795485535730-t2rdwg | 1795485537248-wur4xf | 1795485539063-cqr7rm | 1795485540762-7bvw0z |
| Z1G_WB (workbench / Window_2_1) | -55,1.3 | 1795485564828-6bhqbp | 1795485566362-7dw4bv | 1795485568064-vhiqrc | 1795485569713-k7k1y5 | 1795485571529-r773ub | 1795485573028-938jwi |
| Z2_B (booths / Window_4_1) | 51.3,-28.6 | 1795485592695-xp5uo3 | 1795485594378-6kyt2b | 1795485595979-hqy5pp | 1795485597712-z8jxf0 | 1795485599362-5ym7lg | 1795485601112-py9sz2 |
| Z4_L (laundry washer) | 94.5,-32 | 1795485658042-wlqcpl | 1795485659908-wjx80l | 1795485661559-l2328g | 1795485663376-pm725m | 1795485665194-0pgmie | 1795485666893-j2x25y |
| Z5_L (pool lounger) | 97.8,-4.6 | 1795485735858-tna25a | 1795485737371-fxvv01 | 1795485739172-708d4z | 1795485740956-215hc8 | 1795485742873-aebn2c | 1795485744405-xfynhy |
| Z5_SE (motel SE slot) | 136,39.2 | 1795485779754-43em5c | 1795485781536-yyawf6 | 1795485783470-y04pmm | 1795485785622-geytk8 | 1795485787489-giawg1 | 1795485789087-q067om |
| Z6_PK (pickup) | 108,56 | 1795485829187-f0f4ew | 1795485830768-vc6196 | 1795485832668-y23gx2 | 1795485834519-5jfubu | 1795485836335-edh3il | 1795485837650-s7jth7 |
| Z7_BS (strip behind sedan) | 46.9,68.7 | 1795485943064-w7ecqy | 1795485944898-k3gv8f | 1795485946750-hz9j2l | 1795485948465-cfb9sd | 1795485950449-cvp0kd | 1795485951931-43iz99 |
| Z7_BC (dumpster / Window_5_1) | 0.4,59.5 | 1795485980013-aeha94 | 1795485981564-35755g | 1795485983329-0oimvs | 1795485985051-2lsqh9 | 1795485987030-3h7afj | 1795485988477-2sq1df |
| Z7_W32 (wagon / Window_3_2 pocket) | 75.2,-55.8 | 1795486060427-ybps82 | 1795486062210-8sq96i | 1795486064161-sbrx3i | 1795486065993-8564me | 1795486067710-j1lupn | 1795486069291-359iu8 |
| Z7_SW (street W slot) | -48.8,-55.9 | 1795486092726-9vynar | 1795486094709-o2xulf | 1795486096560-hfuunl | 1795486098425-gtsgb2 | 1795486100461-ae844p | 1795486101874-c2n6x9 |

Extra: semi wreck sight line from inside (-57,-63) -> 1795486126259-gl0e5e.

## Window approach table (all 19)
| Window | Min clear depth (span) | Landing r1.8 | Path r1.8 |
|---|---|---|---|
| Window_1_4 | **4.05** (CoolerBank3_s3) | **hit** | **NoPath** |
| Window_6_2 | 2.28 at lateral -2.9 only (DryerStack_s1, span edge) | clear | Success |
| Window_1_2 | 6.35 (Checkout_s5) | clear | Success |
| Window_4_3 | 6.29 (DinerCounter_s3) | clear | Success |
| Window_3_2 | 6.95 (wagon, one edge) | clear | Success |
| Window_6_1 | 7.75 | clear | Success |
| other 13 | 8 | clear | Success |

## To fix (builder)
1. **FAIL:** move or trim CoolerBank3_s3 so Window_1_4 `Inside` is >= 3.6 from it and the `Repair` box is free (see the fix options above). Re-run the pathfinding probe on all windows.
2. Add the pathfinding probe to `tools/review/sweep.luau` (gate gap).
3. Minors, optional:
   - laundry aisle 4.5: island 1.5 N
   - sedan strip: push to the fence or 6 off it
   - pickup 0.5 N
   - lone washer detail

Re-review scope after the fix: Z1 shop only (Window_1_4 stop, six views), plus the pathfinding probe on all 19 windows. If clean, the verdict is PASS on all 7 zones.
