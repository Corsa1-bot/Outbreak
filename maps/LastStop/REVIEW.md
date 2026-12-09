# Last Stop: play-test review (bunker only)

## Re-review B3 (2026-12-06): Z2 rock colliders, after the switch to mesh collision

MAP: Last Stop (bunker)  VERDICT: **PASS**  (re-checked: Z2 A1/F9 + B6 at the rocks; gates run: 3; walks: 23; images: 2)

Only the B2 FAIL item was re-checked, plus what the fix touched (rock collision and the fence beside it). The other zones stay PASS from B2.

| Zone | Verdict |
|---|---|
| Z1, Z3, Z4, Z5 | PASS (from B2, not touched) |
| Z2 Fence notch + rocks | **PASS** (was FAIL A1/F9) |

**What is in the place now (Edit)**
- The old `Bunker.Colliders.Rock` cylinders are gone: `Structure.Bunker.Colliders` has 27 parts (SoffitStep x5, Shaft/Room/Landing walls, Piers, Head, Apron, Wing x2, Stairs), none of them a Rock.
- No other rock-named part is left anywhere at x 150-200.
- `Bunker.BunkerRocks` is 3 MeshParts split by colour (C0 / C1 / C2), all 18 boulders, each covering both clusters. All three are CanCollide and CanQuery, with CollisionFidelity PreciseConvexDecomposition, Transparency 0.
  - C0: 40.32 x 18.61 x 23.70, top 16.77
  - C1: 40.32 x 17.80 x 23.70, top 15.96
  - C2: 37.27 x 17.82 x 22.97, top 16.77
  - The tops are the boulders on the mound and coping, which can't be reached.
- The visible rock on the playable side:
  - North: x 173-176, z 61-66, top 1.22 (the old cylinder topped out at 1.5)
  - South: x 173-177, z 90-95, top 0.78 (the old cylinder topped out at 1.6)

**Static gate (Edit): collision vs the visible mesh**
- Over x 166-184, z 54-70 and z 86-102 on a 0.25 grid (9490 cells, 1565 with rock collision), I compared the rock collision top (workspace ray) against the visible top (EditableMesh ray on the render mesh, plus ground).
- Collision is never more than 0.3 above the visible surface: max 0.11 north, 0.02 south.
- No visible rock lacks collision (0 cells).

**Play walks (Solo LastStop, god, /open, Humanoid:MoveTo)**
- At each grounded frame I took feet height against the highest visible surface under a 2 x 1 body footprint (9 rays, skipping parts with Transparency >= 0.9).
- North: from the west (3 runs, including the B2 failing spot), from the north, from the south, over the top, and 2 diagonals. The jump runs used real jumps (ChangeState, rise 4.01).
- South: from the west (3, including the B2 failing spot), from the north, from the south, over the top, and 2 diagonals.
- Results:
  - The worst grounded sample on a rock was 0.32 at (174.91, 62.00), on a landing frame. At rest on that spot the feet are 0.90 with visible rock at 1.22 under the body (-0.32).
  - The 19 rest positions, checked afterwards in Edit against the visible mesh, all sit at or below it: worst -0.27. At the body centre the feet are within +0.02 of the visible rock.
  - The B2 failing spots are fixed: (172.4, 62.6) now stops at feet -0.00 on asphalt (was 1.47-1.5), and (172.5, 93.7) also at feet -0.00 (was 1.6).
  - Highest float anywhere in the runs: 0.27 at (174.7, 68.0-69.1), and 0.18 at (174.4, 87.4). Both are the edge of the invisible `Apron` collider, not a rock, and under the 0.3 limit.
- img: `1796589040329-zz3a2u` (north), `1796589061687-utczdc` (south). Both show the player from eye height to the west, feet planted on the boulder with no gap.

**B6 climb-over from the rocks**
- `PlayerWalls.Edge_BunkerN/S` and `Edge_BunkerTipN/S` (PlayerWall group) give cover to y 24 over the fence and tips.
- I climbed the rock top and pushed into the fence and tip with jumps, at JumpHeight 4 and at 7.5 (a Ground Slam ~6 stand-in with margin):
  - North: feet reached 8.53, but z never went below 60.94 (the fence face is at 60.5).
  - South: feet reached 7.93, but z never went past 95.08 (the fence face is at 95.5).
- PASS.

**Minor note (not blocking), re-measured:** the south wing foot at (178.04, 89.30) stands at feet -0.40 (was -0.41), and the north foot at (177.41, 66.97) at -0.11. Same as before; it still doesn't read as a hole.

**Console:** only the known lines (NoSave, DetailPlacer, 203785492). No `[BunkerBuild]` CollisionFidelity warning.

---

## Review B2: re-review of kit v6 / place v814, 2026-12-04

MAP: Last Stop (bunker)  VERDICT: **FAIL** (1 finding: rock colliders)  (zones walked: 5/5, stops: 14, images: 24)

Scope is the east-end bunker only: Structure.Bunker, Zone8_Bunker and the fence notch. As in review B1, the greybox room interior, the deferred windows / dressing and the placeholder Pack-a-Punch cabinet were not failed.

| Zone | Verdict |
|---|---|
| Z1 Lot approach, power off / on | PASS |
| Z2 Fence notch + caps | FAIL (A1/F9: the rock colliders are an invisible ledge) |
| Z3 Apron, door, sign, coping, beacons, boulders | PASS |
| Z4 Breach, doorway, stairs, shaft | PASS |
| Z5 Room + Pack-a-Punch (greybox) | PASS |

## Re-check of the B1 findings

| B1 finding | Result | Evidence |
|---|---|---|
| A2 boulders had no collision | **New problem, FAIL.** You can no longer walk into the rocks, but the colliders are too big and too tall (see below). | `1796426263770-ph43ea`, `1796426272436-1bcr7u`, `1796426292301-ployjz` |
| B1/B6 fence slot to the wing | **PASS.** The colliders are now 0.17 from the wing, and tip-to-edge is 0.30. ChainlinkBunkerTip closes the view. Diagonal and straight pushes, with jumps, stopped at z 60.97 / 92.6. | `1796426193821-m41om4`, `1796426195305-0uh8gs` |
| B2 sunken wing feet | **PASS.** The patch is dark earth at grade, and you stand on it at feet -0.06. | `1796426304201-i40l0g` |
| C5 wood streaks | **PASS.** 0 Wood parts are left. The streaks are soft olive-brown drips (113,102,86 / 83,79,63), not red, and fewer. | `1796426171689-vtbbvs`, `1796426332967-65xrn6`, power off `1796426434345-m43lfh` |
| C1 jagged wing base band | **PASS.** It is now a soft grime fade. | `1796426185321-axfrbf`, `1796426304201-i40l0g` |
| A1 downspout | **PASS.** It reads as intentional: the 90-degree elbow runs into the wing wall through a collar. | `1796426298600-3qmmud` |
| Z4 soffit gap on a jump | **PASS.** See the jump measurements below. | `1796426387513-jdmr60`, `1796426394196-p6essp`, `1796426389347-g7usia` |
| Siren after the breach | **PASS.** No siren played in about 55 s after the breach, and both beacon rotors still turn (92 deg / 0.5 s). | client sound log |

Z4 jump measurements: SoffitStep stops the head at every x from 185.4 to 190.4.

| Floor x | Head top at the jump apex |
|---|---|
| 185.4 | 9.40 |
| 186.2 | 8.63 |
| 187.1 | 7.62 |
| 188.5 | 6.82 |
| 190.4 | 5.29 |

The camera at the apex sees only the soffit / plaster ceiling. No sky, mound or boulders show.

## Findings

**Z2: [A1 / F9] (172.4, 1.5, 62.6) and (172.5, 1.6, 93.7): the two big `Bunker.Colliders.Rock` cylinders form an invisible ledge.**
- North cylinder: X 172.0-176.8, Z 60.4-65.2, top 1.5.
- South cylinder: X 172.2-177.4, Z 91.0-96.2, top 1.6.
- Problem: both are wider and taller than the boulders they stand for. The visible rock cluster only spans about x 173-176.4.
- What happens: a MoveTo onto either cylinder's west edge leaves the player standing 1.47-1.6 studs up in the air, over bare asphalt and beside the fence. The top-down and side shots with a body marker show the body floating clear of the rock.
- Fix: shrink both cylinders to the visible rock footprint and keep their tops at or below the rock's own height at the edge (several smaller pieces, or a hull from the rock mesh). Or grow the rocks to fill the collider.
- Not affected: the two small cylinders (0.7 and 0.8 tall, x 172-174.7) only step the player up a little. The two cylinders outside the fence (z 58-61.2 and z 95.1-98.5) cannot be reached.
- img: `1796426263770-ph43ea`, `1796426272436-1bcr7u` (top-down), `1796426292301-ployjz`

**Minor, not blocking:** at the south wing foot, beside the apron edge at (178.1, 89.3), the player stands at feet -0.41. The terrain dips -0.4 to -0.5 at z 88-90 and -0.3 to -0.45 at z 67, which is outside the -0.2..+0.2 brief. It does not read as a hole in Play.

## Checked and fine this round

**Approach and front**
- From the lot, power off and on, the bunker reads clean: fewer, softer marks, a soft wing base, and the fence running into each wing tip.
- The sign is readable. (Its SurfaceGui text only shows once it has streamed in, a few seconds after arrival.)
- The beacons sit on the coping and spin.

**Breach and stairs**
- The breach works: dust, debris, a leaf swung in, a leaf on the stairs.
- MoveTo runs clean down through the doorway, down the stairs and into the room.

**Room**
- The ceiling is solid.
- The DevPrompt `PapPrompt` took the Pistol from level 1 to 2 for 5000 points.

**Reset and console**
- DevBunker "reset" restores power off, the closed door and the Hit collider.
- The console shows only the known lines.

## Sweep

- Edit-mode collider checks: wing to tip gaps 0.17, tip to edge 0.30, 0 Wood parts, and the new Rock / SoffitStep / Tip colliders listed.
- The terrain heights at the wing feet were sampled.
- The float false positives from review B1 are unchanged.

## How this run was done

- **TestLock:** "A" was held by the coordinator. I left it set and did not clear it.
- **Play:** I started my own Play and stopped it at the end. Studio is in Edit.
- **Setup:**
  - Client fired `Party` "Solo", "LastStop".
  - Server set DevGod and FireRateMult 0.001, and a loop kept Health at 1e6.
  - Non-boss zombies were cleared and bosses were parked far off. This avoids review B1's BossPose error, and the console was clean of it this time.
  - Zones 1-7 were opened and the Door/Debris models sunk (the bunker was untouched).
  - A client RenderStep hid the viewmodel and the GUIs.
- **Walk:** Humanoid:MoveTo from (138, 78) to the apron, to both fence tips and rocks, into the doorway, down the stairs and round the room.
- **Measurements:**
  - A jump at 7 points along the soffit.
  - A client sound log across the breach.
- **Captures:** screen_capture with a camera position, at eye height (floor + 4.6).

Image dir: `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-bunker-581ef9\c5c9162c-3d00-4dad-b847-2980a0ce16cd\tool-results\`, files `mcp-Roblox_Studio-blob-<id>.jpg`.

| Stop | Position | Images |
|---|---|---|
| Approach off / on | 151, 78 | `1796426151140-acwd26`, `1796426160439-up5578` |
| 12 studs out | 164, 78 | `1796426164756-hp7597` |
| Apron | 176, 78 | E `1796426171689-vtbbvs`, N `1796426185321-axfrbf`, S `1796426186588-phjyc1`, up `1796426332967-65xrn6`, down `1796426334466-zupt46` |
| Fence tips | 173, 65 / 91 | `1796426193821-m41om4`, `1796426195305-0uh8gs` |
| Rock N stand | 172.4, 62.6 | `1796426263770-ph43ea`, top `1796426272436-1bcr7u` |
| Rock S stand | 172.5, 93.7 | `1796426292301-ployjz` |
| Downspout | 176, 84 | `1796426298600-3qmmud` |
| Wing N base | 174.4, 72.7 | `1796426304201-i40l0g` |
| Breach | 168, 78 | `1796426346682-xqtdor` |
| Jump apex | 186.2 / 187.1 / 188.5 | `1796426387513-jdmr60`, `1796426394196-p6essp`, `1796426389347-g7usia` |
| Landing / shaft | 183.6, 78 | `1796426408429-q9sjlf` |
| Room | 216-222, 72-78 | E `1796426410280-41k4ur`, W `1796426412113-qzdkyw`, up `1796426413645-0zgdhm` |
| After reset (power off) | 174, 78 | `1796426434345-m43lfh` |

## BLOCKED routes

None.

## Vault Cell (bunker room centre), 2026-12-07 — PASS (round 4)
Round 1 FAIL: no door collision / player in the swing, tan steel, warm dust, bore light flooding the room, gun in the rest pads, screen through the cards. Round 2: rest pads, float through the tray, rail box outset, old C4 floor square, dev pick cards. Round 3: tilted pad tops, lift through the bore wall. Round 4 PASS: Pistol/SMG/Ranger rest 0.02-0.04 above the pads, no overlap > 0.01 through lift + float; apron rail keeps players at z < -6, prompt reaches from behind it.
- 2026-12-09 lead/landmarks (Vault Cell hardware landmark + bunker graffiti, Gunsmith graffiti trail + work light, GunsmithGuide banner/marker): playtest-reviewer PASS on round 2 (bunker, Garage, UI).
