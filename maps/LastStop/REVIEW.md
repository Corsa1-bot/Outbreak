# Last Stop: play-test review (review 19, targeted drive-in check, place through PR #267)

MAP: Last Stop  VERDICT: **PASS**  (zones walked this round: 1/1 (Z6 only, preship section 4), six-view stops: 3, images: 27 (19 player-eye, 8 extra/art). Z1-Z5 and Z7 carried as PASS from review 18)

PR #267 changed two things. Both are good in Play, before and after power:
- **Back of the screen (ScreenTower, back face at about z 114.3, lattice to z 119, fence at z 120):** it is a grey weathered concrete panel with a seam grid and a steel perimeter frame. It is no longer a black slab. The lattice stands off the panel, and I saw no clipping between the frame and the lattice.
- **Concession menu lightbox (66.8, 7.8, 88.6):** "HOT FOOD  COLD DRINKS" is sharp from straight on and from an oblique angle, both before and after power. There is no z-fighting or flicker against the glow.

| Zone | Verdict |
|---|---|
| Z1 Shop + garage | PASS (carried from review 18) |
| Z2 Diner + storeroom/power room | PASS (carried from review 17/18) |
| Z3 Car wash | PASS (carried) |
| Z4 Laundry / Lane | PASS (carried from review 17/18) |
| Z5 Motel + pool | PASS (carried from review 18) |
| Z6 Drive-in | PASS (this round): screen back, frame and lattice, and the lightbox sign, before and after power |
| Z7 Back lot / Street + outskirts | PASS (carried from review 18) |

E2 and E3 were skipped as asked. No sweep was re-run, because PR #267 only re-skinned the ScreenTower back and added the lightbox sign. No props moved.

## How this run was done
- **TestLock:** "A" was kept during the run and cleared to nil in Edit at the end. My Play is stopped and Studio is in Edit.
- **Setup:**
  - Client fired `Remotes.Party:FireServer("Solo","LastStop")`.
  - Server set DevGod = true and FireRateMult 0.001. A loop kept Health at 1e6 and cleared Zombies.
  - The 9 Kind=Door/Debris models were sunk, and all zones were set Open.
  - A client RenderStep hid the rig, the viewmodel, the ScreenGuis and the WatchFace.
- **Power:** "after power" is server `workspace:SetAttribute("Power", true)`, the same attribute the lever sets in Unlocks.buy.
- **Walk:** every move was `Humanoid:MoveTo` from the shop spawn, along a PathfindingService route (via (63,68) and (84,78)) into the drive-in, then by hand between stops. Captures were at eye height 4.6: N(-z), E, S, W, down 35 and up 30.

## Z6 stops
| Stop | Position | N | E | S | W | Down | Up |
|---|---|---|---|---|---|---|---|
| Car rows, facing the screen (pre-power) | 118,83.4 | 1795504034193-i1iba5 | 1795504035426-2rnctx | 1795504032776-87mk1m | 1795504036676-v7tw4b | 1795504038179-581pwu | 1795504039125-owy8wg |
| Beside the screen, east end (pre-power) | 152,114 | 1795504083025-9lzm0v | 1795504084658-4e4cpt | 1795504081324-ztc68t | 1795504079658-6b1tuz | 1795504086442-qjgpi6 | 1795504087623-bmbmlq |
| Concession hatch, facing the lightbox (pre-power) | 68,97 | 1795504142657-k7ana4 | 1795504144305-yt1bpc | 1795504145989-ak2rav | 1795504147873-q050e3 | 1795504149655-kl4c4p | 1795504151038-0fkat4 |

Extras:
- **Screen back, player spot (155,118.6), the only place inside the fence where the back is visible:**
  - looking along the back: pre-power `1795504117772-bnfq02`, up `1795504119638-vucv6v`, after power `1795504209586-l2ctpg`.
- **Screen back, art cameras outside the fence (not a player spot):**
  - pre-power `1795504121289-99wjs6`;
  - after power `1795504211352-47b692`;
  - close-up of the frame and lattice `1795504213118-xeibs0`.
- **Lightbox sign:**
  - oblique, pre-power `1795504163487-yto93v`;
  - straight on, after power `1795504176821-6v606s`;
  - oblique, after power `1795504178687-g2dt18`.
- **Powered screen from the hatch:** `1795504180205-bt2bvb`.

Image dir: `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`, files `mcp-Roblox_Studio-blob-<id>.jpg`.

## Minor notes (not blocking)
- **The back is mostly hidden from players.** It sits 1 stud before the z-120 fence, so inside the lot you only see it edge-on from the NE corner lane (x 147-166, z 114-120). There it reads as a grey seamed panel. The full face shows only from outside the fence.
- **Correction to review 18:** its "black screen back from dr2" note was really the screen FRONT with the power off. Before power, the front is a near-black screen with a faint tree silhouette. After power it lights pale blue with the black silhouette (`1795504180205-bt2bvb`). This is intended: the screen is off before power.
- **Concession header:** it now has lettering ("HOT FOOD  COLD DRINKS"), so the review-18 polish item 2 is done for the header.
- **Two MoveTo stalls:** straight-line moves hit the red pickup's tail (144,104) and the SpeakerPost (114,105.4). Both are expected solids, and the next waypoint was reached around them. Neither blocks a route.

## BLOCKED routes
None.

## Carried from review 18 (optional polish, not blocking)
1. The MysteryBox ClientFX pallet renders near-black before power (Lane B). PR #266 changed it to pale pine; the pallet at the concession hatch now reads as wood (`1795504149655-kl4c4p`).
2. Put brand or price text on the starburst and cola ads.
3. Consider a pool-rim rail or warning so players don't drop into the empty pool by accident.

Earlier stops for Z1-Z5 and Z7: see the git history of `maps/LastStop/REVIEW.md` (review 18 at `5e60dad`).
