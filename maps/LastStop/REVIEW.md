# Last Stop: play-test review (review 15, TARGETED final re-check after PR #260)

MAP: Last Stop  VERDICT: **PASS**  (walked this run: Z1 shop + garage; the other zones are carried. Six-view stops: 1, plus 5 readability shots, 13 images)

Scope (vault/preship.md section 4):
- Z1 garage back wall: Blood_garWall, moved to (-51.5, 8.7, 29.45) at 3.5 x 3.5.
- Z1 shop: the slush machine, moved from (22.5, 30) to (19, 30).
- The wall-decal occlusion check on all wall decals.
- E2/E3 skipped as asked.

**The review-14 fail is fixed.** Blood_garWall now sits above the tool chest line, in the bay between them. It reads as a splat from the front, the garage centre and the shop-door side.

| Zone | Verdict |
|---|---|
| Z1 Shop + garage | **PASS**. Blood_garWall is clean. The slush machine is grounded and clear of the Coachgun buyer's spot and the Window_1_3 approach. The Coachgun and Blood_shopWall carry from review 14. |
| Z2 Diner | PASS (carried from review 11) |
| Z3 Car wash | PASS (carried from review 14) |
| Z4 Laundry | PASS (carried from review 13) |
| Z5 Motel + pool | PASS (carried from review 11) |
| Z6 Drive-in | PASS (carried from review 11) |
| Z7 Back lot / Street | PASS (carried from review 12) |

## How this run was done
**Edit pre-check.**
- Blood_garWall: (-51.5, 8.7, 29.45), size 3.5 x 3.5 x 0.05. That spans x -53.25..-49.75 and y 6.95..10.45.
- The chests:
  - ToolChest2_s1: x -58.25..-53.75 (0.5 clear).
  - ToolChest2_s2: x -49.25..-45.75 (0.5 clear), lid top y 6.59 (0.36 below the splat).
- Slush model: bounding box centre (18.8, 1.42, 30), size 2 x 2.84 x 2.1. Bottom y 0.0, on the floor (floor top 0.02).

**Play setup.**
- TestLock "A" was kept for the run.
- Client: `Remotes.Party:FireServer("Solo","LastStop")` → Playing.
- Server loop: DevGod, MaxHealth 1e6, Zombies cleared.
- 28 Door/Debris/Shutter/Buy_Door models were sunk, with CanCollide/CanQuery off.
- Client:
  - ScreenGuis off.
  - The rig and the viewmodel parts were hidden by a RenderStep.
  - The viewmodel Watch SurfaceGui was disabled. It was the clock face that shows in the garage shots; it's part of the viewmodel, not the map.

**Walk:** `Humanoid:MoveTo`, with a 6 s limit per waypoint.
- Shop to garage: (10,27) (18,27.5) (8,30) (0,34) (-4,40) (-12,40) (-20,40.5) (-20.5,34) (-20.5,27) (-21,23) (-27,23) (-34,22) (-42,21) (-51.5,22).
- The same route back to (14,27).
- 0 stalls. Every waypoint was reached in under 1 s.

**Teardown:** loop off, RenderStep unbound, my Play stopped. Edit: TestLock nil.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`, files `mcp-Roblox_Studio-blob-<id>.jpg`.

## Z1 garage: Blood_garWall (PASS)
- **Front, stop (-51.5,22):** a clean splat in the open bay between the blue and red chests (N `1795498695156-r0vi8k`).
  - Nothing overlaps it, and it doesn't read as a sheet.
- **Up `1795498700088-h8je8m`:** the splat top is at y 10.45. The first roof/joist hit above it is at y 14.6 (4.1 clear). No crossbeam or joist touches it.
- **From the shop-door side (-40,22) `1795498711757-9v2rw8`:** it reads.
  - The open s2 lid sits just under it. In the zoom on the same line (`1795498794836-e7180n`) the lid doesn't cover any paint.
  - The ray grid is 15/25. The 10 blocked rays hit the lid at the transparent lower corner of the decal rect, not the paint.
- **From the garage centre (-46,15) `1795498712922-r3qnyu`:** 25/25. It reads clearly above the blue chest.
- **Gate rays (7 studs out at eye height):**
  - Front 25/25. +40° 25/25.
  - -40° 5/25. That eye point is (-47, 24.1), 1.9 studs in front of the s2 chest face, looking up past the lid. This is a pressed-against-the-chest angle; the front is at 100%, so it passes the ≥90% gate.
  - From (-44,24) it is also 5/25 (same lid).
- Other views at the stop:
  - E `1795498701589-4fylld`: garage to shop door, clean.
  - S `1795498702940-huc5g8`: Breacher board, lift, floor blood, clean.
  - W `1795498704106-pof714`: "NO FUEL NO HELP", boarded window, Breacher, clean.
  - D `1795498705339-jovwlv`: chests grounded, clean.

## Z1 shop: slush machine (PASS)
- **Grounded:** bottom y 0.0 on floor 0.02.
- **Buyer's spot:** it spans x 17.8..19.8, z 28.95..31.05, with 4.7 studs of clear floor between it and the east wall (Wall024).
  - The Coachgun buyer's spot (x ~22-24, z 25.7-30.3) is empty.
  - Nothing stands in front of the board (`1795498735155-8gq765`).
- **Window_1_3 approach:** Window_1_3 is at x 18.5..29, z 33..39, so the slush is 1.95 studs south of it. The approach lane from the shop floor (from the west, at z 33-39) is open (`1795498736772-hg0haw`).
- **Aisles:** 23 studs of open floor west of it to Gondola2D_s2, and nothing north for 30. It doesn't sit in a gondola aisle.

## Wall-decal occlusion check (21 wall decals, rays from 7 studs out at y 4.6, at 0° and ±40°, 5x5 grid)
- **Front (0°) at 90% or more on every decal except two by-design or carried cases:**
  - Blood_dinWall: 20/25. DinerCounter_s3 covers its bottom fifth. This is the minor note carried from review 14.
  - Sign_aisle0w: 0/25 from 7 studs at eye height, through the top of Gondola2W_s6. It's a hanging aisle sign read from down the aisle. This is the noise class from review 14.
- **Angle-only misses** (front 25/25 on all of these):
  - Blood_garWall -40°: lid, see above.
  - Graffiti_garTally -40°: Wall033 collider, so the eye is outside the room. Noise.
  - Graffiti_help +40°: Wall041 collider, so the eye is outside the room. Noise.
  - Graffiti_days +40°: 20/25 at Wall064. That is the room edge.
- **All the others are 25/25 at all three angles:** Blood_shopWall, Graffiti_arrow/dinner/dont/hear/helpB/noway/tally, Sign_aisle0e/1e/1w, Sign_gas±1, Sign_hut, Sign_menu.

## FAIL findings
- None.

## Minor notes (not blocking)
- **Z1 shop:** the slush machine is a countertop machine standing alone on bare floor, 4.7 studs off the wall, in the open between the checkout and the east wall (`1795498735155-8gq765`). It meets the scope criteria, but it's the "prop dropped on the floor" look.
  - Best: put it on the north coffee counter beside the coffee machines (`1795498736772-hg0haw`, right side).
  - Or put it on a small stand/cart.
- **Z1 garage:** ToolChest2_s2's open lid top (6.59) is 0.36 under Blood_garWall's rect bottom. It reads fine. Lowering the lid or closing it would give more air from the entrance angle.
- **Z2:** Blood_dinWall's bottom fifth is behind DinerCounter_s3. Nudge it up 0.5 (carried).
- **Z3:** carried from review 14:
  - "DON'T GO IN" sits 0.30 under the light strip.
  - The dryer arch hides part of the Patriot from the east tunnel lane.
  - The car-wash north wall has no wainscot.
- Carried from review 13: the cooler canopy V notch, and the review 11-12 list.

## BLOCKED routes
- None.

## Captures (blob ids)
| Stop | Position | Views |
|---|---|---|
| Z1 garage Blood_garWall | -51.5,22 | N 1795498695156-r0vi8k, U 1795498700088-h8je8m, E 1795498701589-4fylld, S 1795498702940-huc5g8, W 1795498704106-pof714, D 1795498705339-jovwlv |
| Z1 garage from the shop-door side | -40,22 | 1795498711757-9v2rw8 |
| Z1 garage from the centre | -46,15 | 1795498712922-r3qnyu |
| Z1 garage, zoom on the -40,22 line | -44.6,6,25 | 1795498794836-e7180n |
| Z1 shop slush + Coachgun | 13,26 | 1795498735155-8gq765 |
| Z1 shop slush, looking N | 19,22 | 1795498736772-hg0haw |

## To fix (builder, optional)
1. Move the slush machine onto the north coffee counter, or onto a stand.
2. Nudge Blood_dinWall up 0.5. Lower "DON'T GO IN" to 8.4..9.9.
