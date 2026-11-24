# Last Stop: play-test review (review 13, TARGETED stop after PR #258)

MAP: Last Stop  VERDICT: **FAIL**  (zones walked this run: Z1, Z3, Z4; the rest are carried from reviews 10-12. Six-view stops: 3, plus 8 readability shots, 24 images in all)

Scope (vault/preship.md section 4):
- Z1: the new Coachgun spot, the cooler end caps and the seam between the banks, and the Window_1_4 landing.
- Z4: the Speakeasy wall and the raised "THEY HEAR YOU".
- Z3: the Patriot spot past the dryer and the raised "DON'T GO IN".
- Rays out from all 7 boards, and every decal checked against every board.

**The review-12 fails are fixed:**
- Coachgun is no longer inside the cooler footprint.
- The cooler ends are capped and the banks butt together.
- The Speakeasy board is clean.

**Two fails remain.** The first is new: "DON'T GO IN" was raised into the car-wash light strip. The second: Coachgun can't be seen from spawn.

| Zone | Verdict |
|---|---|
| Z1 Shop + garage | **FAIL** (E1). The Coachgun board is flush with nothing in front, and it reads well from the west aisle. It can't be seen from spawn (0 of 15 sight rays). The cooler caps, the bank seam and the Window_1_4 landing all PASS. |
| Z2 Diner | PASS (carried from review 11) |
| Z3 Car wash | **FAIL** (A3/C5). The Glow_wash light strip runs through the middle of Graffiti_dont. The Patriot board PASSes: it reads from the back-lot door and the tunnel. |
| Z4 Laundry | **PASS**. The Speakeasy board is clean, with "THEY HEAR YOU" 1.05 above it. It reads well. |
| Z5 Motel + pool | PASS (carried from review 11) |
| Z6 Drive-in | PASS (carried from review 11) |
| Z7 Back lot / Street | PASS (carried from review 12) |

## How this run was done
**Pre-check in Edit.** I ran `tools/review/sweep.luau` in 3 chunks:
- Float, clip, wallbuy, rail and window: **CLEAN** (838 props).
- Landing paths: all 19 OK. Terrain: 0 hits.
- Routes: 2 hits, `Buy_Door_CarWash` and `Buy_Door_Diner`. Both are noise: they sit behind the closed Forecourt door in Edit. I walked those routes in Play with no stall.

**Play setup.**
- TestLock "A" was kept for the run.
- Client: `Remotes.Party:FireServer("Solo","LastStop")` → Playing.
- Server loop: DevGod, MaxHealth 1e6, FireRateMult 0.001, Zombies cleared.
- All zone Models set to Open. 45 Door/Debris/Shutter/Buy instances sunk 60, with CanCollide/CanQuery off.
- Client: ScreenGuis off. The rig and the camera children are hidden with a RenderStep.

**Walk:** `Humanoid:MoveTo`, 6 s per waypoint, no BLOCKED.
- Shop: (0,34) (-4,40) (-12,40) (-19.8,40.5) (-20.5,41.5), then the west aisle (-20.5,36/30/24) and on to (-11.6,40) (-4,40) (2.5,41).
- Path to the laundry (44 waypoints) → (99.5,-23).
- Path through the forecourt and the tunnel to the car wash (38 waypoints) → (40.5,42.5).
- Then the back-lot door (36,45) (30.5,45), back in, and the tunnel (40,40/34/28/20).

**Teardown:** loop off, RenderStep unbound, my Play stopped. Edit: TestLock nil, camera Fixed.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`, files `mcp-Roblox_Studio-blob-<id>.jpg`.

## Board sweep (Play/Server, all 7 boards)
- 45 rays (9x5 grid on the board face), 6 out along the face normal: **all 7 clear**.
- Wall gap: 0.02 for all 7 (flush).
- Every Decal/SurfaceGui part (38), same side of the wall as the board, against every board rect (needs >= 1.0): only `Graffiti_hear` / Speakeasy is near, at **1.05 (OK)**. `Blood_dinWall` sits behind Ranger on the far side of Wall044, so it's not visible with the board.
- Note for the gate: review 12's "Coachgun only" result and my first pass here both used a ray grid that ran past the board edges. Use offsets of up to W/2 and H/2, not W and H.

## FAIL findings

### [A3 / C5] Z3 Graffiti_dont (46.5, 10.5, 42) has the car-wash light strip through it
- `Decals.Graffiti_dont` spans y 9.6..11.4, z 39..45 on the east wall face (x 46.42).
- `Static_Glow_wash_0` (the wash light strip, CanQuery off) spans y 10.37..10.63 and z 7.5..44.5, at x up to 46.46.
- The white strip crosses "DON'T GO IN" at mid-height for 5.5 studs, so the text reads as struck through. You can see it from the board stop, the back-lot door and the tunnel.
- Images: `1795497468822-ynbha5` (E), `1795497470322-yvi64x` (U), `1795497561501-ehal2q` (from the back-lot door), `1795497580351-ml5jmd` (tunnel).
- **Fix:** keep it between the board and the strip. Centre it at y 9.3 (8.4..10.2): that leaves 1.05 above the Patriot top (7.35) and 0.17 under the strip. Or scale it to 1.5 tall at y 9.2. Or move it to the north wall (z 49.5) of the car wash, above the wainscot.
- Same class elsewhere: I checked all 38 decal parts against every non-collider part, CanQuery-off statics included, by AABB. **This is the only graffiti crossing a strip, trim or glow.**
  - Gate gap: the 'wallbuys' decal check only compares decals against boards. Add "decal rect vs `Static_Glow_*` / trim meshes". These are CanQuery off, so overlap queries miss them: walk the BaseParts by AABB.
- The other AABB hits are by design:
  - aisle signs on their hangers
  - Sign_hut/menu on Concession
  - PowerSpray around PowerBox
  - floor blood under cars and props

### [E1] Z1 WallBuy_Coachgun (-20.5, 5.4, 47.5) can't be seen from spawn
- The spot itself is clean:
  - flush (0.02)
  - nothing within 6 in front
  - 2.2 from the west wall corner
  - outside the Window_1_4 Repair box (z 39..45)
  - CoolerBank2's capped end is 0.7 to the east
- From spawn (0, 4.6, 26) it gets **0 of 15** sight rays; Gondola2D_s2 blocks it. On the visibility grid it reads fully only from x -24..-18 (the west aisle and the corner). It's partly hidden from the centre aisle (x -14..-12, the cooler end covers "CO"). It's hidden everywhere east of x -10.
- Images: `1795497303948-v7z1p2` (from spawn, not visible), `1795497377159-qkpixs` (west aisle from z 26, reads well), `1795497305462-x09w75` (centre aisle, "CO" cut off).
- Spawn already has a readable board: the SMG (8.5, 5.2, 47.5) is 15/15 from spawn. If the lead accepts "the SMG is the spawn gun, the Coachgun is found down the west aisle", this becomes PASS. Your criterion for this stop was "readable from spawn", so I've marked it FAIL.
- **Fix options:**
  - Shop east wall x 24.5, z ~30.5 (Wall024): 15/15 from spawn, clear 6 in front, flat wall. Keep 1+ from the window at z ~35; the gate should confirm the door margin.
  - Or the west wall x -24.5, z ~11 (Wall018): 15/15 from spawn, clear in front. z 8 is blocked, so check the margin.
- Same class: of the other boards, only the SMG (the spawn zone) needs to read from spawn. The others read from their zone entries (Patriot 15/15 from the back-lot door). Ranger and MG weren't re-walked this run; they were carried PASS.

## PASS checks this run
- **Coolers.** Both banks have full-height grey end caps. Bank A's west end and bank B's east end are closed, with no shelves or bottles showing from the side. Images: `1795497288364-yss4un`, `1795497387778-s6nn42`.
  - Banks A and B butt at x -11.62 (gap 0.01). The two end posts meet at door level (`1795497378827-knzsn0`).
- **Window_1_4.**
  - The r1.8 box at `Inside` (-21.5, 3, 42) hits only the floor.
  - The Repair box hits only walls and floors.
  - Pathfinding r1.8 with no jump: Success to (-11.5,3,42), (-15.5,3,42) and (3,3,-12). Image: W `1795497293495-aobfp4`.
- **Speakeasy.** "THEY HEAR YOU" sits above and right of the board, 1.05 clear, well under the ceiling. Both read cleanly (`1795497422041-9unnp5`, `1795497423691-jz3h8w`).
- **Patriot.**
  - From the back-lot door (31,45): 15/15 (`1795497561501-ehal2q`).
  - From the tunnel: the full board reads from the west lane (x 33-38) from z ~30 north. Down the east lane next to the wall (x 41-44, z < 30), the dryer arch's east post hides the left third at a grazing angle (`1795497563035-mfxy2a`).
  - The arch (z 36.8..38.2) is 2 off the board edge (z 40.2) and doesn't cover it from the front (`1795497468822-ynbha5`).

## Minor notes (not blocking)
- Z1: the two cooler canopies are separate boxes, so a narrow V notch of green wall shows between them at the top (`1795497389560-sdlsbm`). A shared top trim would close it.
- Z1: the player who buys the Coachgun stands at about (-20.5, 44), right beside the Window_1_4 landing. That's a fair risk, just be aware of it.
- Z3: the Patriot outline's bottom edge sits about 0.1 above the wainscot cap rail (`1795497535986-mb3oss`). It doesn't clip, but it looks pinched. Raising it to y 6.4 would give it air; recheck the strip gap if the graffiti moves to 8.4..10.2.
- Z1: Blood_shopWall (-24.5, 4.2, 30) and Z-garage Blood_garWall (-40, 4.5, 29.5) are wall smears half behind wall gondolas. They read as smears behind shelving; this is old.
- Sweep: the route check flags Buy_Door_CarWash / Buy_Door_Diner as NoPath in Edit. Both sit past the closed Forecourt door, and `zoneAt` returns nil for them, so the "behind a paid door" skip never applies. Both routes walked fine in Play.
- Carried from reviews 11-12 (not re-checked):
  - sedan strip 4.96
  - pickup tail 5.6 off Fence034
  - Z5 SE doubled post
  - Drum_red_2 tangent to ToolChest2
  - DinerPendant2 light at x 60
  - diner black tiles
  - stair B navy stringer
  - invisible collider Fence002
  - lone washer reads plain
  - the black skirting gap under the Window_1_4 sill

## BLOCKED routes
- None. All MoveTo waypoints were reached in under 1 s, and the two path routes (44 and 38 waypoints) had 0 stalls.

## Captures (blob ids)
| Stop | Position | Views |
|---|---|---|
| Z1 Coachgun / Window_1_4 | -20.5,41.5 | N 1795497283063-qwlq0g, E 1795497288364-yss4un, S 1795497291931-vfvrzc, W 1795497293495-aobfp4, D 1795497296428-c6hy2p, U 1795497298113-2n842d |
| Z1 Coachgun from spawn | 0,26 | 1795497303948-v7z1p2 |
| Z1 Coachgun from centre aisle | -12,38 | 1795497305462-x09w75 |
| Z1 Coachgun from west aisle | -20.5,26 | 1795497377159-qkpixs |
| Z1 cooler seam | -11.6,39.5 | N 1795497378827-knzsn0, U 1795497389560-sdlsbm |
| Z1 cooler B east end | 2.5,41 | 1795497387778-s6nn42 |
| Z4 Speakeasy | 99.5,-23 | E 1795497422041-9unnp5, U 1795497423691-jz3h8w, N 1795497427407-in2sym, S 1795497429174-ntzlvo, W 1795497430923-dq46yg, D 1795497432388-m10aou |
| Z3 Patriot | 40.5,42.5 | E 1795497468822-ynbha5, U 1795497470322-yvi64x, N 1795497530935-fo79g7, S 1795497532653-fmzgzv, W 1795497534301-6zwuwn, D 1795497535986-mb3oss |
| Z3 Patriot from back-lot door | 31,45 | 1795497561501-ehal2q |
| Z3 Patriot from tunnel | 40,28 / 35,26 | 1795497563035-mfxy2a, 1795497580351-ml5jmd |

## To fix (builder)
1. **FAIL Z3:** move Graffiti_dont off the Glow_wash strip: centre y 9.3 (8.4..10.2), or scale it to 1.5 tall, or put it on the north wall.
2. **FAIL Z1 (or the lead waives it):** make the Coachgun readable from spawn, for example on the east wall x 24.5, z ~30.5, or west wall x -24.5, z ~11. Otherwise record "SMG = spawn board" in vault/game.md and this zone flips to PASS.
3. Gate:
   - check decals against `Static_Glow_*` and trim by AABB (they're CanQuery off)
   - limit the ray grid to the board rect
   - route check: treat `zoneAt == nil` targets behind a closed door as skipped
4. Optional: Patriot y 6.4; a shared cooler canopy trim.

Re-review scope: Z3 car-wash east wall (the graffiti), and Z1 the Coachgun's new spot if it moves. If both are clean, the verdict is PASS on all 7 zones.
