# Last Stop: play-test review (review 12, TARGETED stop after PR #250)

MAP: Last Stop  VERDICT: **FAIL**  (zones: Z1 + Z4 + Z7 stops walked this run, rest carried from review 11; six-view stops: 1 + 3 quick-look stops, images: 13)

Scope (vault/preship.md section 4): the Window_1_4 stop, the pathfinding probe on all 19 windows, and quick looks at the laundry aisle and the back-lot sedan.
**The Window_1_4 landing is fixed.** The run still found 2 FAILs that earlier reviews missed. Both are wall-buy boards that can't be read:
- **Coachgun** is behind cooler bank B.
- **Speakeasy** is covered by graffiti.

There is also one cosmetic FAIL class: the cooler banks have open ends.

| Zone | Verdict |
|---|---|
| Z1 Shop + garage | **FAIL**: the Window_1_4 landing is clear now (PASS). New fails: WallBuy_Coachgun is behind CoolerBank4_s4, and the cooler banks have open ends. |
| Z2 Diner | PASS (carried, review 11) |
| Z3 Car wash | PASS (carried, review 10) |
| Z4 Laundry | **FAIL**: Graffiti_hear covers WallBuy_Speakeasy. The aisle is fixed (6.0). |
| Z5 Motel + pool | PASS (carried, review 11) |
| Z6 Drive-in | PASS (carried, review 11; minor: pickup tail 5.6 off the fence) |
| Z7 Back lot / Street | PASS (sedan square; the strip behind it is now a uniform 4.96 lane, minor) |

## How this run was done
- Studio in Edit, TestLock "A" (kept). Play, then Client `Remotes.Party:FireServer("Solo","LastStop")`, giving GameState Playing.
- Server loop 0.3 s: DevGod, MaxHealth/Health 1e6, Zombies cleared, FireRateMult 0.001.
- The 7 `Structure.Zone<n>_*` models set to Open. 97 `Door_*/Debris_*/Shutter_*/Buy_*` parts sunk 60, with CanCollide/CanQuery off.
- Client: all ScreenGuis off. A RenderStep hid the rig and the camera viewmodel. The camera `Arms` watch SurfaceGui showed in the first 3 images (bottom centre); it is not a map item.
- Walk: `Humanoid:MoveTo`, 6 s per waypoint, no stalls:
  - spawn, (3,40), (-12,40), (-19.8,40), `Inside`
  - then a PathfindingService route to the back lot, the strip (44,67), (53.5,67), (44,67)
  - then a route to the laundry, the aisle (90,-33.2), (95,-33.2), (100,-33.2)
- Teardown: loop off, RenderStep unbound, stopped my own Play. Edit: TestLock nil, camera Fixed.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`, files `mcp-Roblox_Studio-blob-<id>.jpg`.

## Window_1_4 (the review-11 FAIL): PASS
- CoolerBank2_s3 collidable hull `_C2`: x -17.80..-12.20, z 42.98..47.65.
- `Inside` (-21.5, 3, 42) to the nearest cooler collidable is **3.83** (needs 1.8+; the review-11 target of 3.6 is met).
- r1.8 landing cylinder (y 1.1-6.1): **no collidable hits**.
- `Repair` box (x -25.5..-18.5, z 39..45): hits only Wall021 and the floor. **No props.**
- 360 deg ray fan from `Inside` (y 1/3/5): nearest collidable is the window wall at 3.0. Nothing else is within 10 to the east.
- Pathfinding from `Inside`, AgentRadius 1.8, no jump. **Success** to all three goals: 10 in, 6 in, and the map centre (3,3,-12).
- I walked to the landing point (reached -21.0, 41.5) and captured 6 views. The floor in front of the barricade is clear; the cooler sits well off the window.
  - S `1795496237240-2mbs7h`
  - W `1795496241921-j9unvn`
  - N `1795496247988-wua9ov`
  - E `1795496255339-2wy55i`
  - D `1795496264670-jqrcbm`
  - U `1795496269386-qc1pqq`

## Window pathfinding probe (all 19, Play/Server, r1.8, no jump; goals: Inside+10n, Inside+6n, (3,3,-12); any Success = OK)
All 19 OK. In each NoPath case below, the inward goal point lands on a prop (counter, checkout, washer), and the centre goal is Success:

| Window | Inside+10n | Inside+6n | Map centre |
|---|---|---|---|
| Window_1_2 | NoPath | NoPath | Success |
| Window_3_2 | NoPath | NoPath | Success |
| Window_4_3 | Success | NoPath | Success |
| Window_6_1 | Success | NoPath | Success |

The other 15 windows: Success on all three goals.

## FAIL findings

### [A3 / E1] Z1 WallBuy_Coachgun (-8, 5.4, 47.5) sits behind CoolerBank4_s4
- Cooler bank B (4 doors) spans x -11.5..-0.9, z 42.98..47.65. The board is on the back wall at z 47.46, inside the cooler's footprint.
- From the shop floor the board shows through the cooler glass, behind shelves and bottles ("COACHGUN 500" behind doors 2-3). It is unreadable and looks like a bug.
- The player's closest stand is the cooler front (z ~42.4), about 5 from the board. That is inside the prompt's 6 (LineOfSight off), so the buy works, but it reads as hidden.
- Source: `src/shared/Config/WallBuys.luau` line 8. Its comment says "shop back wall, straight ahead from spawn"; that wall is now the cooler run.
- Images: `1795496315969-iu5p1d` (front, from (-8,4.6,37)), `1795496294320-9r9ek2` (from the east end).
- **Fix (pick one):**
  1. Move the Coachgun board to a clear wall. For example, the back wall west of bank A (x -20..-24 is the Window_1_4 span, so no). Better: the back wall between bank B's east end (x -0.9) and the coffee counter. Check that strip is >= 4.6 + 1 wide first.
  2. Or shorten bank B to 2 doors at the west end and put the board in the freed span.
  3. Or move it to another shop wall that is clear and visible from spawn.
- Same class elsewhere: I cast rays out from every wall-buy board face (6 studs, 5x3 grid, both sides). Only Coachgun has a prop in front (CoolerBank4_s4_C7 at 2.11). Ranger's nearest prop is DinerCounter_s3 at 5.32, which is ok.

### [A3 / E1] Z4 Graffiti_hear covers WallBuy_Speakeasy (105.46, 5.4, -23)
- `Map.Level1.Decals.Graffiti_hear` (105.45, 6, -21.5), 7 x 2. It covers z -25..-18, y 5..7, which is the board's top half (board z -25.3..-20.7, y 4.25..6.55).
- The red "THEY HEAR YOU" runs straight through the gun outline and above the name. The board reads as defaced and is hard to read.
- Images: `1795496434697-2p54c5` (close), `1795496416315-w07uhp` (from the aisle).
- **Fix:** move the graffiti clear of the board. For example, z -15 on the same wall, or the opposite wall. Keep >= 1 stud from the board outline.
- Same class elsewhere: I checked every part carrying a Decal/SurfaceGui against all 7 wall-buy boards. **Only Graffiti_hear / Speakeasy** overlaps. Gate gap: add this "decal/poster rect overlaps a wall-buy rect" check to the sweep.

### [B4 / C1] Z1 Cooler banks have open ends (both banks)
- CoolerBank2_s3 west end (x -17.6, right beside the Window_1_4 landing): no end panel. The shelves stick out past the door frame into the air, and the bottles, shelf backs and interior show from the side.
- The same holds at bank B's east end (x -0.9, beside the coffee counter) and the 0.7 gap between the banks (x -12.2..-11.5).
- Images: `1795496276136-4xyso5`, `1795496286203-vmiedh` (bank A west end), `1795496294320-9r9ek2` (bank B east end).
- **Fix:** add end caps to the CoolerBank mesh (a solid side panel, the same depth as the canopy, z 42.95..47.65, floor to the canopy top). Trim the shelf plates to inside the frame. Close the gap between the banks (butt them, or one shared panel).
- Same class elsewhere: these are the only two CoolerBank models. Check any other cut-down "N-door" variants in `ls_map.py` for the same missing caps.

## Quick looks (PR #250 changes)
- **Laundry aisle:** lone Washer_s1 z -38.85..-36.25, island z -30.25..-27.65, so the aisle is **6.0** (was 4.5). Walked end to end, no stalls. OK. `1795496416315-w07uhp`.
- **Back-lot sedan:** square (rot 90), collidable x 35.4..52.6, z 57.46..64.54. Fence015/016 south face is at z 69.5, giving a **uniform 4.96** strip (was 2.0-4.1 tapering).
  - It is open at both ends, reads as a service lane, and was walked end to end (44,67)-(53.5,67) with no stalls.
  - Minor only: still short of the >= 6 target. Push the car 1.1 S (centre z ~59.9) to make it 6.
  - Images: `1795496386783-1asqje` (E), `1795496391732-xb1bhg` (W).

## Minor notes (not blocking)
- Z7 sedan strip 4.96 (above).
- Z1 the skirting stops under the Window_1_4 sill, leaving a black gap strip in the baseboard (`1795496264670-jqrcbm`). This is likely by design for the window socket.
- Carried from review 11 (not re-checked):
  - pickup tail 5.6 off Fence034
  - Z5 SE doubled post
  - Drum_red_2 tangent to ToolChest2
  - DinerPendant2 light at x 60
  - diner black tiles
  - stair B navy stringer
  - the invisible south-road collider Fence002
  - lone washer reads plain

## BLOCKED routes
- None. Every waypoint was reached; there were no stalls on the pathfinding routes (19 and 50 waypoints).

## Captures (blob ids)
| Stop | Position | Views |
|---|---|---|
| Z1_W14 (Window_1_4 landing) | -21.0,41.5 | S 1795496237240-2mbs7h, W 1795496241921-j9unvn, N 1795496247988-wua9ov, E 1795496255339-2wy55i, D 1795496264670-jqrcbm, U 1795496269386-qc1pqq |
| Z1 cooler A west end | from -22.5,38.5 / -21.5,44.5 | 1795496276136-4xyso5, 1795496286203-vmiedh |
| Z1 cooler B east end | from 2.5,44.3 | 1795496294320-9r9ek2 |
| Z1 Coachgun board | from -8,37 | 1795496315969-iu5p1d |
| Z7 strip behind sedan | 44.8,67 | E 1795496386783-1asqje, W 1795496391732-xb1bhg |
| Z4 laundry aisle | 88,-33.2 | E 1795496416315-w07uhp |
| Z4 Speakeasy board | from 101.5,-24 | 1795496434697-2p54c5 |

## To fix (builder)
1. **FAIL Z1:** move WallBuy_Coachgun off the cooler run (`src/shared/Config/WallBuys.luau`), to a clear wall visible from spawn.
2. **FAIL Z4:** move Graffiti_hear clear of WallBuy_Speakeasy.
3. **FAIL Z1:** add end caps to the cooler banks, trim the shelves inside the frame, and close the gap between the banks.
4. Sweep: add a "prop in front of a wall-buy board" check (ray out 4 from the board face) and a "decal/poster overlaps a wall-buy" check.
5. Optional: sedan 1.1 S.

Re-review scope after the fix: Z1 shop (the Coachgun board's new spot, both cooler ends, six views at the board) and Z4 (Speakeasy wall). If those are clean, the verdict is PASS on all 7 zones.
