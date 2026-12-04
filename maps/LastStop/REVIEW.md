# Last Stop: play-test review (bunker only, review B1, 2026-12-04)

MAP: Last Stop (bunker)  VERDICT: **FAIL**  (zones walked: 5/5, stops: 17, images: 49)

Scope: only the new east-end bunker (Structure.Bunker, Zone8_Bunker, fence notch). The rest of the map was not reviewed.
The room interior is greybox, and the windows and dressing are deferred on purpose, so they were not failed. The Pack-a-Punch cabinet is a placeholder and was not failed either.

| Zone | Verdict |
|---|---|
| Z1 Lot approach, power off / on | PASS |
| Z2 Fence notch + caps | FAIL (B1/B6, A2, B2) |
| Z3 Apron, door, sign, coping, beacons, boulders | FAIL (C5 rust, C1 base band) |
| Z4 Breach, doorway, stairs, shaft | FAIL (A2/B2: ceiling gap on a jump) |
| Z5 Room + Pack-a-Punch | PASS (greybox) |

## Findings (fix by class, bunker-wide)

**Z2 Fence notch + caps**

- **[A2] (175.1, 0, 63.2) and (175.1, 0, 92.8): the boulders have no collision.**
  - What is wrong: the player walks into the boulders at both wing feet. A marker at the root shows the body half inside the rock.
  - Cause: all 3 `BunkerRocks` meshes are CanCollide false and CanQuery false.
  - Fix: add invisible box or hull colliders for every boulder a player can reach. These are the two wing-foot clusters at about (175.5, 63.5) and (175.5, 92.5). Or make the rock meshes Hull + CanCollide.
  - Same class: `BunkerMound` is also CanCollide false, but it is out of reach (behind the wall, over terrain). No other reachable instance.
  - img: `1796425020736-kxiv5z`, `1796425036785-3idiw7`
- **[B1 / B6] (176.3, 0-12, 61.0) and (176.3, 0-12, 95.0): the fence ends do not meet the wing walls.**
  - What is wrong: from inside the notch you see a slot to the outside between the last fence post and the wing end, with only a boulder in its foot.
  - Measured: the colliders are 1.04 studs apart on both sides (`Edge_BunkerN/S` vs `Colliders.Wing`, and `FenceBunkerN/S` vs the wing 1.36). The B6 rule is no gap of 1 stud or more.
  - Push test: a MoveTo push through the gap stopped at z 60.98 / 94.97, so I did not get through.
  - Fix: extend the chain-link run, `FenceBunkerN/S` and `Edge_BunkerN/S` about 1.5 studs east so they bury into the wing end, or put a post on the wing end.
  - img: `1796424874392-dezfjc`, `1796425036785-3idiw7`
- **[B2] x 175.5-182, z 61-68 and z 88-95: a sunken terrain patch at both wing feet.**
  - Cause: `Static_Ground` ends at about x 175.5. Grass terrain 0.57-0.95 below lot level fills the space up to the wing.
  - What is wrong: the player stands in it (root 2.02 vs 2.66 on the lot). It reads as a hole with grass in the asphalt.
  - Fix: bring the terrain up to grade (y 0), or run the apron / asphalt to the wing foot.
  - img: `1796425394120-78iwm4`

**Z3 Apron, door, sign, coping, beacons, boulders**

- **[C5, lessons "rust = laminate brown, soft and wide" + "no red streaks"] headwall, door, wings and torn leaf: the rust streaks read as wood.**
  - What is wrong: they are hard-edged dark wedges in **Wood material**, so they show wood grain. Up close they read as wooden stakes or splinters hanging from the lintel and across the door. On the torn leaf, under the amber shaft light, they read dark red.
  - Instances (every bunker part in Wood): `BunkerHead_C5`, `BunkerDoorL_C6`, `BunkerDoorR_C4`, `BunkerDoorR_C6`.
  - Fix: use soft, wide, low-contrast brown stains (laminate brown, no Wood), with fewer streaks.
  - img: `1796424916739-ywseab`, `1796424938272-i1h6sy`, `1796425045818-tkrwxw`, `1796425166046-pixajb`
- **[C1 AI-look] base of both wings: the chipped band reads like a painted mountain range.**
  - What is wrong: a jagged dark-grey silhouette band over a pale strip runs along the base of both wing walls.
  - Fix: replace it with a soft dirt splash / grime that fades up from the ground.
  - img: `1796425394120-78iwm4`, `1796424927991-iyy5vz`
- [minor A1] (180.8, ~4, 87): the downspout right of the door ends in an elbow about 3 studs above the apron. Fix: run it down to the apron, or end it at a splash block. img: `1796425422202-pi1uwg`
- Checked and fine:
  - The sign: RESTRICTED AREA / NO TRESPASSING / U.S. GOVERNMENT PROPERTY, upper right, readable and flush.
  - The beacons: they sit on the coping and spin about 210 deg/s with the power on.
  - The siren: PlaybackLoudness 139 at the apron, plays every about 29 s.
  - The red wash with the power on.
  - The door from the lot.

**Z4 Breach, doorway, stairs, shaft**

- **[A2 / B2] (186.5-189.4, 7-9, 78): a jump at the top of the stairs puts the camera through the shaft ceiling.**
  - Cause: there is no ceiling collider between `LandingCeiling` (it ends at x 186.5) and `ShaftCeiling` (it starts at x 189.4). A ray up from the stairs there hits nothing.
  - Measured: a jump at x 188.6 took the head top to 8.38, which puts the eye at about 7.6.
  - What it shows: the mound grass, the trees, the sky and the boulders from above the shaft.
  - Fix: one collider that bridges the two, with its underside on the visual soffit.
  - Same class: no other bunker gap. The landing collider is at 9.2, the shaft slab is continuous from x 189.4, the room is 11 high, and a jump stays under all of them.
  - img: `1796425356771-gajxfa`, `1796425358404-v0ihvd` (walking eye, ceiling present: `1796425372687-wplmtp`)
- Checked and fine:
  - The breach: dust, debris, LeafR swings in (AABB z 73.7-75.4, no clip with the landing wall), LeafL lies on the stairs bridging the step nosings.
  - Doorway clear width with the leaf open: 7.1.
  - The walk: MoveTo down and up the stairs runs clean (about 18 studs/s, no stall).
  - Head clearance walking: 8.2 on the landing.
  - Shaft lamps and handrail.
  - No terrain or mound in the shaft at walking eye height.
  - DevBunker "reset" restores the closed door, power and alarm.
- Note: the siren keeps cycling after the breach. `BunkerAlarm` stays true, and the siren was logged 16 s after the breach. Lead decision.

**Z5 Room + Pack-a-Punch (greybox)**

- No findings.
  - The ceiling is solid in every view.
  - 0 terrain voxels in the room volume.
  - The floor and walls match their colliders (x 211.3-243.3, z 64-92).
- The E prompt shows "UPGRADE WEAPON 5000" ("NOT ENOUGH POINTS" in red when short). DevPrompt `PapPrompt` levelled the Pistol from 1 to 2 and took 5000 points.
- Notes for the interior pass (not failed):
  - The "UPGRADE STATION / PROTOTYPE" plate faces +X, away from the entrance, so the first view from the stairs is the blank west side.
  - The green wainscot is only on the two long walls.

## Sweep

I ran `tools/review/sweep.luau` (float + clip + terrain), filtered to the bunker:
- Float hits: only the known false positives (BunkerHead / Apron / Shaft / Room mesh bottoms over the cavity, and the Beacon pier collider).
- Clip hits: none.
- Terrain inside the shaft / room: none.

Extra scripted checks:
- Collider vs wing gap distances.
- Ray-up ceiling scan along the stairs (found the Z4 gap).
- Room voxel read.
- Boulder walk-through with a marker.

## How this run was done

- **TestLock:** "A" was held by the lead. I left it set and did not clear it.
- **Play:** I started my own Play and stopped it at the end. Studio is in Edit.
- **Setup:**
  - Client fired `Party` "Solo", "LastStop".
  - Server set DevGod and FireRateMult 0.001, and a loop cleared zombies and kept Health at 1e6.
  - Zones 1-7 were set Open and the 9 Door/Debris models were sunk (the bunker was untouched).
  - A client RenderStep hid the rig, the viewmodel and the GUIs.
- **Power:** DevBunker "power", then "breach", then "reset".
- **Walk:** Humanoid:MoveTo from the drive-in (138, 78) to the apron, then the notch on both sides, the doorway, down the stairs, round the room, and back up.
- **Captures:** at eye height (floor + 4.6), using screen_capture with a camera position.
  - Full six views at the apron and in the room.
  - Directional views elsewhere.
- **Console:** `BossPose:253 attempt to index nil with 'Position'` appeared when my zombie-clear loop destroyed a Behemoth mid-track. That is the test harness, not the bunker.

Image dir: `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-bunker-581ef9\c5c9162c-3d00-4dad-b847-2980a0ce16cd\tool-results\`, files `mcp-Roblox_Studio-blob-<id>.jpg`.

| Stop | Position | Images |
|---|---|---|
| Approach, power off | 151, 78 | E `1796424802212-wcjzh6`, N `1796424809944-zkqmqu`, S `1796424811477-e5eh0h` |
| Approach, power on | 151, 78 | E `1796424818811-xampma` |
| 12 studs out | 164, 78 | E `1796424827176-5u5y5s` |
| Notch top-down | 176, 45 up | `1796424847358-mb3qf9` |
| Notch N | 171-173, 65-71 | `1796424864477-msza3v`, joint `1796424874392-dezfjc` |
| Apron centre (6) | 176, 78 | E `1796424916739-ywseab`, N `1796424927991-iyy5vz`, S `1796424929551-ohe2uc`, W `1796424950287-taag1v`, up `1796424938272-i1h6sy`, down `1796424939854-71xiii` |
| Boulder N | 176, 64 | `1796424959670-abi2ho`, `1796424966586-w0yl60`, `1796424974069-6vhals`, `1796424987954-2rrzl4`, `1796424996886-20saj2`, `1796425020736-kxiv5z` |
| Boulder S | 175, 93 | `1796425036785-3idiw7` |
| Beacon / sign | 176, 73 / 83 | `1796425044351-oxem38`, `1796425045818-tkrwxw` |
| Breach | 168, 78 | +1 s `1796425077949-fbyesh`, settled `1796425086848-qf56wk` |
| Landing | 183.6, 78 | E `1796425101697-jwhzo5` |
| Shaft top | 190, 78 | W `1796425137880-h17lca`, up `1796425139563-ttlffj`, down `1796425166046-pixajb`, leaf `1796425465701-5ui9nh` |
| Shaft mid | 197, 78 | E `1796425173961-zj5w4j`, N `1796425175612-k3o6te` |
| Shaft bottom | 205, 78 | E `1796425194861-8blbqe`, W/up `1796425196495-8ta7wk` |
| Room entry / centre (6) | 216-222, 72-78 | E `1796425211743-msleyt`, N `1796425213327-82fvyd`, S `1796425220926-qul90f`, W `1796425222425-59sy9a`, up `1796425232059-u2izw8`, down `1796425233693-z65ax7` |
| Cabinet east | 233, 77 | prompt `1796425260359-inr2jv` (`1796425251191-41akuk` has the upgrade chooser over it), back wall `1796425297557-ud69fx` |
| Stair top, jump | 188.6, 78 | apex E `1796425356771-gajxfa`, apex up `1796425358404-v0ihvd`, walking eye up `1796425372687-wplmtp` |
| Wing N base | 174.4, 72.7 | `1796425394120-78iwm4` |
| Downspout | 176, 84 | `1796425422202-pi1uwg` |
| After reset | 168, 78 | `1796425477749-qj6few` |

## BLOCKED routes

None. Lot to apron, apron to doorway, down the stairs, round the cabinet and back up were all reached.
