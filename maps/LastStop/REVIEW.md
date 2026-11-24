# Last Stop: play-test review (review 14, TARGETED final re-check after PR #259)

MAP: Last Stop  VERDICT: **FAIL**  (walked this run: Z1 shop + garage, Z3 car wash; the other zones are carried. Six-view stops: 4, plus 5 readability shots, 30 images)

Scope (vault/preship.md section 4):
- Z1 shop: the Coachgun on the east wall, read from spawn; the moved Blood_shopWall.
- Z1 garage: the moved Blood_garWall.
- Z3: the Patriot board (y 6.4) and the resized "DON'T GO IN".
- The 7-board ray check and the decal-vs-geometry check.
- E2/E3 skipped as asked.

**The review-13 fails are fixed:**
- Coachgun now reads from spawn: 15/15 sight rays.
- "DON'T GO IN" is clear of the light strip.

**One new fail:** Blood_garWall was moved onto the garage back wall, but it is half behind ToolChest2_s2.

| Zone | Verdict |
|---|---|
| Z1 Shop + garage | **FAIL** (C5/A3). The garage blood splat is cut by the blue tool chest, and it can't be seen at all from the garage entrance side. The shop passes: the Coachgun reads from spawn, and Blood_shopWall is clean. |
| Z2 Diner | PASS (carried from review 11) |
| Z3 Car wash | **PASS**. The Patriot board and "DON'T GO IN" both read from the back-lot door and from the board. No strip crosses either one. |
| Z4 Laundry | PASS (carried from review 13) |
| Z5 Motel + pool | PASS (carried from review 11) |
| Z6 Drive-in | PASS (carried from review 11) |
| Z7 Back lot / Street | PASS (carried from review 12) |

## How this run was done
**Edit pre-check.** I ran `tools/review/sweep.luau` sections 1-5:
- float, clip, wallbuy, rail and window: **CLEAN** (837 props; Poster_s4 is gone)
- Sections 5b-7 (landing, terrain, routes) weren't re-run because no structure moved.

**Play setup.**
- TestLock "A" was kept for the run.
- Client: `Remotes.Party:FireServer("Solo","LastStop")` → Playing.
- Server loop: DevGod, MaxHealth 1e6, FireRateMult 0.001, Zombies cleared.
- All 7 zone Models set to Open. 21 Door/Debris/Shutter models and the Buyables were sunk, with CanCollide/CanQuery off.
- Client: ScreenGuis off. The rig and the camera children were hidden by a RenderStep.

**Walk:** `Humanoid:MoveTo`, with a 6 s limit per waypoint.
- Shop: (0,26) (10,27) (18.5,27) (8,30) (0,34) (-4,40) (-12,40) (-20,40.5) (-20.5,34) (-20.5,27).
- Garage: (-21,23) (-27,23) (-34,22) (-42,21) (-50,22).
- Car wash: a Pathfinding route with 21 waypoints to (40.5,42.5), then (36,45) and (31,45).
- No stalls.

**Teardown:** loop off, RenderStep unbound, my Play stopped. Edit: TestLock nil.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`, files `mcp-Roblox_Studio-blob-<id>.jpg`.

## Board sweep (Play/Server, all 7 boards)
- Rays out from each board: a 9x5 grid inside the board rect, 6 studs along the face normal. **0/45 blocked on all 7.**
- Wall gap: 0.01 on six boards, 0.02 on the Coachgun (flush).
- Coachgun (24.46, 5.4, 28):
  - CigWall_s6 ends at z 24.65: 1.05 clear of the board's south edge (z 25.7).
  - Window_1_3 Block/Repair starts at z 33: 2.7 clear of the north edge (z 30.3).
- Seen from spawn (0, 4.6, 26): **Coachgun 15/15**, SMG 15/15.
- Decal vs board (coplanar, nearest edge):
  - Patriot / Graffiti_dont: 1.02
  - Speakeasy / Graffiti_hear: 1.05
  - MG / PowerSpray: 3.5
  - all others: 11.8 or more, or none on that wall
- Decal vs geometry (AABB on all 38 decal parts against every visible part, CanQuery-off statics and glows included):
  - **No graffiti or decal touches a Static_Glow strip or trim.**
  - Graffiti_dont only hits the Static_Roofs AABB, which is noise from the combined mesh; it reads clean on screen.
  - The remaining hits are the by-design ones from review 13: aisle signs on hangers, Concession signs, PowerSpray around PowerBox, floor blood under props.
- New check, wall decal occlusion: rays from 7 studs out at eye height, at 0° and ±40°, on 21 wall decals.
  - **Blood_garWall fails:** 15/25 visible from the front, 20/25 at +40°, 0/25 at -40° (from the entrance side).
  - Blood_dinWall: 20/25 from the front (DinerCounter_s3 covers its bottom edge). Minor, see below.
  - All other hits are eye points that land outside the room (Colliders) or under hanging aisle signs: noise.

## FAIL findings

### [C5/A3] Z1 garage: Blood_garWall (-50, 4.5, 29.45) is half behind ToolChest2_s2
- The splat spans x -52..-48 and y 2.5..6.5 on the back wall.
- ToolChest2_s2 (blue, lid open) spans x -49.25..-45.75, y 0..6.59, z 25.95..28.91. It stands in front of the splat's east 1.25 studs for its full height.
- From the garage stop (-50,22) the splat's left side is cut by the chest. From the shop door side (-40,22) it can't be seen at all (0/25 rays).
- Images:
  - `1795498292671-pn0snb` (N, cut by the chest)
  - `1795498343820-nmc55a` (from the east, hidden)
  - `1795498338504-arwoto` (D), `1795498339970-tq9jd0` (U)
- **Fix:** move it into the open bay between the chests, or above them:
  - Option 1: centre (-51.5, 4.5, 29.45) at 3.5 x 3.5. That spans x -53.25..-49.75, with 0.5 clear of each chest. It will still be hidden from the far east angle.
  - Option 2 (better, reads from the entrance): raise it above the chest line. Centre (-51.5, 8.7, 29.45) at 3.5 x 3.5, so y 6.95..10.45, clear of the s2 lid top (6.59). Check the GarageRibs crossbeam height first.
- Same class elsewhere (wall decal half behind a prop): only Blood_dinWall (40.5, 4.5, -16), where DinerCounter_s3 covers its bottom fifth from the front. That one reads as a smear behind a counter. It's a minor note, not a fail.
- Gate gap: the 'wallbuys' decal check tests decals against boards, strips and trim, but not props standing in front. Add: rays from 7 studs out at 0° and ±40° on every wall decal, with FAIL below 90% from the front.

## PASS checks this run
- **Coachgun from spawn.** The eye-height capture `1795498200727-liq8dw` shows the board fully readable across the shop. It sits between the CigWall and Window_1_3 with clear wall on both sides.
- **Coachgun stop (18.5,28).**
  - E `1795498213244-95cuq2`: flush, nothing over the board.
  - N `1795498214993-i0w5v8`, S `1795498216445-9qfkr7`, W `1795498222943-fkcb19`
  - D `1795498224726-i6d1fv`, U `1795498226409-tg5tbd`: ceiling trim clean above the board.
- **Blood_shopWall (-24.45, 4.2, 27).** Fully visible: 25/25 from the front, 21/25 at the gondola angle. It's flush, beside the gondola end, not behind it.
  - W `1795498270557-umue9h`, N `1795498272342-pdm76w`, S `1795498273840-0q75kc`
  - E `1795498277640-b8a758`, D `1795498279274-1753oz`, U `1795498281007-y80mtp`
- **Z3 Patriot + "DON'T GO IN".**
  - Graffiti y 8.57..10.07. Board top 7.55 (1.02 clear). Strip bottom 10.37 (0.30 clear).
  - Both 15/15 from the back-lot door (31,45), from the board stop (40.5,42.5) and from the west tunnel lane (36,30).
  - The Patriot now has air above the wainscot cap.
  - E `1795498361536-939yni`, U `1795498363253-o2nlbe`, N `1795498364851-l8r888`, S `1795498374903-aratbj`, W `1795498376552-378unj`, D `1795498378135-hj9k9o`
  - back-lot door `1795498386885-iv713d`

## Minor notes (not blocking)
- Z1: the countertop Slush machine stands on the floor right under the Coachgun's north half: (21.3..23.3, z 28.95..31.05), 2.84 tall, about 1.2 off the wall.
  - It doesn't cover the board (the board bottom is at 4.25), but it's a countertop machine on bare floor in the buyer's spot (`1795498224726-i6d1fv`).
  - Suggest moving it 3+ studs north or onto a counter.
- Z3: the light strip sits 0.30 above "DON'T GO IN". From the back-lot door it reads as a bar capping the text (`1795498386885-iv713d`). It doesn't cross, but 8.4..9.9 would give it more air.
- Z3: down the east tunnel lane (42,28), the dryer arch still hides part of both the board (6/15) and the graffiti (4/15). Same as review 13; the west lane reads fully.
- Z3: the car-wash north wall (z 49.5) has no wainscot band, while the side walls do (`1795498364851-l8r888`). Carried, cosmetic.
- Z2: Blood_dinWall's bottom fifth is behind DinerCounter_s3 (see the class note above).
- Carried from review 13: the cooler canopy V notch, the Coachgun-buyer / Window_1_4 note (now moot), the route-check noise on Buy_Door_CarWash/Diner, and the review 11-12 list.

## BLOCKED routes
- None. All MoveTo waypoints were reached in under 1 s, and the 21-waypoint car-wash route had 0 stalls.

## Captures (blob ids)
| Stop | Position | Views |
|---|---|---|
| Z1 Coachgun from spawn | 0,26 | 1795498200727-liq8dw |
| Z1 Coachgun | 18.5,28 | E 1795498213244-95cuq2, N 1795498214993-i0w5v8, S 1795498216445-9qfkr7, W 1795498222943-fkcb19, D 1795498224726-i6d1fv, U 1795498226409-tg5tbd |
| Z1 floor blood drag check | 18.5,29 | 1795498257341-huvpl1 |
| Z1 Blood_shopWall | -20.5,27 | W 1795498270557-umue9h, N 1795498272342-pdm76w, S 1795498273840-0q75kc, E 1795498277640-b8a758, D 1795498279274-1753oz, U 1795498281007-y80mtp |
| Z1 garage Blood_garWall | -50,22 | N 1795498292671-pn0snb, E 1795498294389-6l1rhb, S 1795498295856-7lwcq0, W 1795498336688-ip577z, D 1795498338504-arwoto, U 1795498339970-tq9jd0 |
| Z1 garage from the east | -40,22 | 1795498343820-nmc55a |
| Z3 Patriot | 40.5,42.5 | E 1795498361536-939yni, U 1795498363253-o2nlbe, N 1795498364851-l8r888, S 1795498374903-aratbj, W 1795498376552-378unj, D 1795498378135-hj9k9o |
| Z3 from the back-lot door | 31,45 | 1795498386885-iv713d |
| Z3 from the tunnel (camera inside the curtains, not useful) | 36,26 | 1795498388402-511cxa |

## To fix (builder)
1. **FAIL Z1 garage:** move Blood_garWall clear of ToolChest2_s2. Best: centre (-51.5, 8.7, 29.45) at 3.5 x 3.5, above the chests. Or (-51.5, 4.5, 29.45) at 3.5 x 3.5 in the bay.
2. Gate: add a wall-decal occlusion check (rays from 7 out at 0°/±40°, at least 90% visible from the front).
3. Optional: move the Slush off the floor under the Coachgun; lower "DON'T GO IN" to 8.4..9.9; nudge Blood_dinWall up 0.5.

Re-review scope: the Z1 garage back wall (Blood_garWall) only. If it's clean, the verdict is PASS on all 7 zones.
