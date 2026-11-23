# Last Stop: play-test review (round 6 / fourth map review)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, stops: 31, images: 60)

## How this run was done
- **Setup:** Play, Client `Remotes.Party:FireServer("Solo","LastStop")` -> GameState Playing, `Remotes.Admin:FireServer("god")`, MaxHealth 1e6, FireRateMult 0.001, Reserve 0, every ScreenGui off, the Arms watch SurfaceGui off.
- **Zones:** server set every Zone `Open`; every Door_/Debris_/Shutter_ part and Buy_* part sunk 60 (CanCollide/CanQuery off, Transparency 1). Zombies destroyed every Heartbeat.
- **Walking:** `Humanoid:MoveTo` between waypoints (7-9 s per waypoint, root Y min/max logged). Camera pinned at root + 1.6 by a BindToRenderStep; no teleports, no Edit-mode captures.
- **Power:** server `workspace:SetAttribute("Power", true)` while standing at the fuse box.
- **Cleanup:** TestLock was nil -> "R" -> nil. My own Play was stopped.
- **Sweeps (server, read-only):** float/sink raycast under 330 props; GetPartsInPart prop-vs-prop over every non-static folder; wall-item gap along the thin axis (posters, flyers, clipboards, signs, 35 decals); window planks vs WinFrame; tape end anchors; billboard textures; streetlight vs vacancy sign.
- **Deviations:** not every stop got all 6 directions (shop centre, garage centre, diner centre and storeroom did; the rest 1-4 targeted views). E2/E3 not tested. Window_1_1/1_2/1_3 had Planks=0 at round start (torn before the zombie purge), so their planks were not seen. bb1/bb2 billboards (x -150 / x 250) are past the fog and were not seen.

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\` -- files are `mcp-Roblox_Studio-blob-<id>.jpg`.

## Captures
| id | stop / view | blob id |
|---|---|---|
| Z1_S1_N | shop centre (-0.3,27.8) N | 1795413982771-fhdx8k |
| Z1_S1_E | shop centre E | 1795414000934-o1nuy8 |
| Z1_S1_S | shop centre S (front wall) | 1795414007601-qf2vfj |
| Z1_S1_W | shop centre W | 1795414015517-nh7xwh |
| Z1_S1_D | shop centre down 35 N | 1795414020985-lys73c |
| Z1_S1_UW | shop centre up 30 W (plenum) | 1795414027400-m6j7qm |
| Z1_S2_E_gond | (-8.4,41.9) E, fallen gondola vs cooler door | 1795414044151-vq123m |
| Z1_S2_DE | same, down E | 1795414052367-5abnjo |
| Z1_S3_N | (8,42.5) Hornet board | 1795414064732-big86l |
| Z1_S3_DW | (8,42.5) down W, gondola products | 1795414068850-gosdeo |
| Z1_S4_W | (-18,38) Window_1_4 planks | 1795414179327-10s5vl |
| Z1_S4_N | (-18,38) coolers | 1795414185995-1vi8tt |
| Z1_S4_E | (-18,38) E, gondola across the aisle | 1795414191361-ga1lgj |
| Z1_S5_W | (-18,20) garage door, sun poster | 1795414208927-kc9wh5 |
| Z1_S5_S | (-18,20) S, front windows, mirror | 1795414215692-qfvbbv |
| Z1_S6_N_backdoor | (17,44) back door N | 1795414811651-jwbthp |
| Z2_S1_N | garage (-44,8) N, chests | 1795414225707-18uyte |
| Z2_S1_S | garage S, shutter opening | 1795414230707-tket2n |
| Z2_S1_W | garage W, Breacher, NO FUEL NO HELP | 1795414236890-xnlc9t |
| Z2_S2_DN_chests | (-50,18) down N | 1795414247124-zowuw7 |
| Z2_S2_UN | (-50,18) up N, chest lid, roof | 1795414252407-9p27bc |
| Z3_S1_S | (-30,-26) S road, tree line | 1795414265123-y48c3g |
| Z3_S1_W | (-30,-26) W, semi wreck | 1795414270589-0wvz9z |
| Z3_S2_S | (0,-4) S pumps | 1795414301223-xm7mf1 |
| Z3_S2_E | (0,-4) E shop front | 1795414306055-n0dms7 |
| Z3_S3_DN_shopfront | (12,2) down N, shop base trim | 1795414330538-2kb4j2 |
| Z3_S4_E | (24,-44) E teal car | 1795414342188-j54bbg |
| Z3_S5_carPole | (36,-54) teal car vs street light x 44 | 1795414350303-8c20s0 |
| D_south_treeline | (10,-60) S tree line | 1795414359536-t6kzf4 |
| Z3_S6_roadW | (10,-60) road W | 1795414375235-ouq6qf |
| Z3_S7_roadE | (60,-57) road E fence, Window_3_2 | 1795414391884-rfl51b |
| Z4_S1_E | diner (56,-24) E, Grinder | 1795414413868-qxw1nn |
| Z4_S1_S | diner S booths | 1795414419521-u64prb |
| Z4_S1_W | diner W door | 1795414424150-l102tn |
| Z4_S2_grinder | (71.6,-19.5) Grinder close (wrong storeroom approach) | 1795414444898-paw9df |
| Z4_S2_E_powerOff | storeroom (72,-12) fuse box, power off | 1795414467533-h6keqm |
| Z4_S2_E_powerOn | same, Power=true | 1795414477717-agqyov |
| Z4_S2_N | storeroom N, DAY 9, mop bucket | 1795414483148-hzk0kq |
| Z6_L1_E | laundromat (95,-26) E, THEY HEAR YOU | 1795414494181-0vodw5 |
| Z6_L1_W | laundromat W, tally over the doorway | 1795414498963-muq3dj |
| Z6_C1_N_pool | (100,-2.7) N over the pool | 1795414522579-vkoix4 |
| Z6_C2_E_poolEdge | (93,14) E, pool + tape | 1795414548595-wltip8 |
| Z6_C3_DE_blood | (106,-4) down, Blood_deckDrag + tape end | 1795414572161-jdrsm6 |
| Z6_G1_E | stair A top (88.5,-12) E gallery | 1795414627326-8314o0 |
| Z6_G3_S | E deck (137,27) S | 1795414640391-3pnqtv |
| Z6_G3_N_screen | E deck N, screen powered, menu | 1795414645142-f0hazj |
| Z6_C4_S | (112,42) S, tape + diving board | 1795414657909-5xijoy |
| Z6_C5_S_vend | (128,-6) S, VendPair vs unit door | 1795414934929-zvp73y |
| Z6_C5_S_openUnit | (126,-10) S, vend over the door | 1795414944213-jotcjf |
| Z7_S1_N | lot (108,76) N, screen powered | 1795414669373-vrm442 |
| Z7_S1_E | lot E, bb3 visible | 1795414687906-3oxy96 |
| Z7_S2_N_hut | (72,64) N, hut + menu | 1795414698306-hgdlz8 |
| Z7_S3_E_gate | gate (58,63) E | 1795414717823-0va44k |
| Z5_B1_N | back lot (14,57) N | 1795414737788-fn75bg |
| Z5_B1_W | back lot W, HELP US | 1795414743870-ywacva |
| Z5_B1_E | back lot E, burnt sedan | 1795414750237-tudr9t |
| Z5_S1_S | wash (40,43) S, dryer + brushes | 1795414769620-5aojhv |
| Z5_S2_S_mitter | (40,28) inside the mitter (accepted) | 1795414778601-eqgs43 |
| Z5_S3_N | wash (40,9) N, brushes + "..S IN" | 1795414786803-1r2k74 |
| Z5_S4_W_graffiti | (42,21) W, "DON'T C.." behind arches | 1795414796551-sgtbce |

## Re-checked from round 5 (third review): fixed
- **Shop:**
  - The gondola now clears the cooler door and Gondola2D_s2 (no prop-vs-prop hit).
  - The ceiling hole shows a dark blue plenum, not a black void (Z1_S1_UW).
  - Window_1_4's planks are inside the frame (sweep: 0.00).
  - The blood pools are soft-edged and irregular (Z1_S1_D).
- **Garage:**
  - The tool chest lid is blue (Z2_S2_UN).
  - The "NO FUEL NO HELP" graffiti is clear of Window_2_2 (Z2_S1_W).
- **Forecourt:**
  - The street light at x 44 is clear of the teal car (Z3_S5_carPole, sweep).
  - The vacancy sign (x 152.9-164.6) is clear of the street light at x 150.
- **Diner:**
  - Spool 2 is gone, and nothing clips the mop bucket.
  - The fuse box reads well: breakers plus a teal lower panel, and the lamps light on Power (Z4_S2_E_powerOn).
- **Laundromat:** "THEY HEAR YOU" is fully visible (Z6_L1_E).
- **Pool:**
  - The invisible edge walls hold. I could not walk off the west deck into the pool (Z6_C2_E_poolEdge).
  - The 3-stud walls can be jumped, which is fine for a deliberate jump.
- **Drive-in:**
  - The picnic table, trash can and blood pool are off the gate and hut.
  - The MENU is on the hut.
  - bb3 is visible from the lot (Z7_S1_E).
  - The screen is brighter: a pale-blue frame with a hill silhouette (Z7_S1_N).
- **Back lot:**
  - The dumpster lids are grey and the bags are coloured (Z5_B1_N).
  - The brushes are single shaggy rolls, no longer octagon discs (see the C1 note below).
- **Blood drag:** it no longer reads as a fork. It is a red smear (Z6_C3_DE_blood); see the minor note.

## Findings

### Z1 Shop: FAIL
- [B3/A2] (-0.9,1.0,37.3) `FallenGondola_s11`: the collision is an 8.2 x 8.2 x 2.1 slab, and its top at y 2.09 is walkable.
  - It closes the aisle between `Gondola2D_s2` (z <= 32.7) and the coolers. The gap to the gondola row is 0.45.
  - Walking (2,34) -> (-6,36) climbed onto it (root y 4.5, 7.1 s). (-3,42) -> (4,40) climbed it too (root y 4.1).
  - The only way to the NW coolers / Window_1_4 is a 1.5-stud squeeze at z 41.4-43 past the open cooler door.
  - Fix: CollisionFidelity PreciseConvexDecomposition, or one thin box at the real lying height (CanCollide off on the shelf lips). Rotate it about 20 degrees, or shift it 2 east, so a 4+ stud lane opens between it and Gondola2D_s2.
  - img Z1_S4_E, Z1_S2_DE
- [A1] The products on `FallenGondola_s11` are still placed as if the unit stood upright. Cans and bottles are stuck to the now-vertical shelf boards mid-height (e.g. around (-1,1.5,36)).
  - Fix: lay them in the troughs, or spill them onto the floor beside the unit.
  - img Z1_S3_DW, Z1_S2_DE
- [D2] minor: the three counter recesses on `Checkout_s5` (15.6,2.5,19.5) are still flat black. img Z1_S1_E
- [D2/C1] minor: `ConvexMirror` (-23.3,10.1,9.7) reads as a black blob. Fix: a light-grey reflective face plus a rim highlight. img Z1_S5_S, Z1_S1_UW
- [B4] minor: there is a gap in the inside baseboard under every window. The lintel above Window_1_4 is grey, not wall green, so you can see the seam. img Z1_S4_W, Z1_S5_S
- [verify] (about -2.5,3,30.7): an orange box at the east end of `Gondola2D_s2` hangs half off the shelf end. img Z1_S1_W

### Z2 Garage: FAIL
- [A5] (sweep) Planks still stick past the WinFrame after the 6.4 change, because the random tilt pushes the corners out. `Window_2_1` (-62,6,0) is 0.21 past, and `Window_2_2` (-62,6,20) is 0.28 past. Fix: clamp the plank tilt to about 3 degrees, or use 6.0 planks.
- [D2] minor: the tyre stacks by the north wall (-55..-50, z 25) render as pure black blobs. img Z2_S1_N
- [D2] minor: the roof between the beams is near-black. img Z2_S2_UN

### Z3 Forecourt + road: FAIL
- [D1/D2] South tree line, at eye level from the road at (10,-60):
  - The upper needle tiers of the front pines still render pure black.
  - `Pine_s2/s3` use colours (0.11,0.33,0.33) and (0.11,0.22,0.22). The darker tier reads black at night.
  - The verge is a black band, and the 5 new bushes at z -72 (same colours) barely show.
  - A lit flat-green grass band still shows between the trunks.
  - Fix: needles at about (0.20,0.36,0.28) / (0.15,0.28,0.22); bushes 30% lighter; verge grey 0.3+.
  - img D_south_treeline, Z3_S6_roadW
- [C1] minor: the shop's outside base trim is disconnected maroon patches under the windows (12,0.5,8). Fix: run it continuously or drop it. img Z3_S3_DN_shopfront, Z3_S2_E
- [C1] minor: the back of `SemiWreck_s2` (-72,4,-44) reads as a plain grey box with a teal rectangle. Fix: rear doors, a light bar and rust. img Z3_S1_W
- [D2] minor: the teal and yellow car windows are opaque black (unchanged). img Z3_S4_E
- [A4] minor (sweep): `BarrierBrace` at (-60.6,-45.6) and (78.6,-45.6) floats 0.26 above the ground.

### Z4 Diner: FAIL
- [A2] minor (GetPartsInPart): `Booth_s1` (53,2.2,-35.3) runs into `WinFrame_diner` (52,6,-40) and its shards. The booth back pushes into the frame sill. Fix: move it 0.5 north (+z). img Z4_S1_S
- [Verify] Power by attribute lit the lamps, but the red lever stayed up. Check it with the real prompt. img Z4_S2_E_powerOn
- [C5] minor: the dining room is still pristine: no overturned stool, no broken plates, no cracked pendant. img Z4_S1_S, Z4_S1_W

### Z5 Car wash + back lot: FAIL
- [A3] (33.55,7.5,20) `Graffiti_dont` (10 wide, z 15-25) sits behind the brush arch (z 18) and the mitter (z 25). You read "..S IN" from the south and "DON'T C.." from the middle; the full line is never readable.
  - Fix: move it to a clear bay, for example z 40-44 north of the dryer, or z 2-9, and shorten it to 6 wide.
  - img Z5_S3_N, Z5_S4_W_graffiti
- [C1] minor: the brush rolls are now single shaggy rolls but still read as stacked jagged rings in hard blue/white bands. Fix: a vertical bristle texture and softer colour. img Z5_S1_S, Z5_S3_N
- [D2] minor:
  - The dryer arch nozzles are pure black cones.
  - The floor drains are pure black rectangles (unchanged).
  - img Z5_S1_S, Z5_S3_N
- [C5] minor: the burnt `Car_sedan_red_16_w2_lod` (30,60) still has a white bumper and lavender trims. img Z5_B1_E, Z1_S6_N_backdoor
- (Accepted, not failed: chain-link X lattice Z5_B1_N; the mitter curtain at head height Z5_S2_S_mitter.)

### Z6 Motel (laundromat, courtyard, galleries): FAIL
- [A3] (84.55,6,-26.5) `Graffiti_tally` now runs into the laundromat doorway. Its centre has no wall behind it (sweep: no hit), and the last two tally groups float over the opening to the diner.
  - Fix: z -23.3, y 7.3 (above the ChangeMachine top at y 6), and shorten it to 3.5 wide.
  - img Z6_L1_W
- [A1/A2] The pool police tape (`Pool.Tape14` x6, y 1.7-2.3) hangs in mid-air:
  - It has no posts, and every tape end floats (sweep: end anchors hit only the floor).
  - The two north tapes meet at x 110 and run through `DivingBoard` (prop-vs-prop hit).
  - It covers only parts of each side (west z 13-27, south x 106-120).
  - Fix: stanchions, cones or sawhorses at every end and corner, tied to the ladder or lounger; route the tape around the diving board.
  - img Z6_C4_S, Z6_C3_DE_blood, Z6_C2_E_poolEdge
- [A2/B3] (131.2,3.2,-13.9) `VendPair` overlaps `MotelUnit_0_open_s1` (124.1,-15.2) by about 1.7 x 1. The red machine stands over a third of the unit's door. Fix: move VendPair 2.5 east (x 133.7) or 1 north. img Z6_C5_S_vend, Z6_C5_S_openUnit
- [C1] `VendPair` reads as primitive boxes: one blank white glowing panel, and a navy face with scattered coloured squares. Fix: product rows behind glass, a logo header, a coin slot. img Z6_C5_S_vend
- [A5] (sweep) `Window_6_1` (90,6,-40) planks are 0.26 past the frame. `Washer_s0` (86.5,-38.1) and `Washer_s1` (94.3,-38.1) touch the frame jambs. Fix: clamp the tilt (as in Z2), and move the washers 0.5 outward.
- [B3] minor: the shallow-step gap (x 96-105.5 on the south rim) lies on the natural line from the laundromat to stair A.
  - Walking (106,-4) -> (92,8) dropped the walker to root y 0.7 into the steps. It then pushed against the west edge wall from inside for 18 s.
  - Fix: narrow the gap to the steps (about 4 wide), or add a handrail at the step mouth.
  - (walk log)
- [C1] minor: `Blood_deckDrag` (112,-2) is better but still a uniform red ribbon with straight parallel streaks. img Z6_C3_DE_blood
- [C2] minor: the motel unit windows are flat opaque panels, with no glass tint, reflection or cracks. img Z6_G1_E, Z6_C5_S_vend
- [C5] minor: the galleries are still undamaged and every door is closed. img Z6_G1_E, Z6_G3_S
- [B3] minor: the AC units narrow the upper gallery to about 3.5. img Z6_G1_E

### Z7 Drive-in: FAIL
- [C1] (72,4.6,76) `Decals.Sign_menu` text is `HOT DOG  1.50 / NACHOS  1.25 / SODA  .75`. It wraps, so lines 2 and 3 start with a stray "/". Fix: use newlines (`\n`) instead of " / ". img Z7_S2_N_hut, Z7_S3_E_gate
- [C3] minor: the hut is still a fully closed shutter, with the menu painted on it. Fix: half-open hatch with a counter. img Z7_S2_N_hut
- [A1] minor (sweep): `Chainlink4_np` (84,3.6,48) floats 0.25.
- [C5] minor: the intact cars (yellow pickup, teal wagon, cream pickup) are still pristine. img Z7_S1_N, Z7_S1_E
- Screen power-on: PASS this round (bright frame + silhouette). img Z7_S1_N

### World
- [C1] unverified: all three billboards still use the same texture id `114267176498698`. This is fine if it's an atlas with per-billboard UVs. bb3 shows a single yellow/red design. bb1/bb2 are out of fog range and were not seen.

### E Weapons + feel
- E1: the Hornet, Breacher and Grinder boards are flush, clear of frames, and readable from the zone entry (Z1_S3_N, Z2_S1_W, Z4_S1_E). PASS.
- E2/E3: not tested.

## BLOCKED routes
- **Soft block:** the shop centre to the NW aisle is shut by the fallen gondola. You climb it or squeeze at z 41.4-43 (Z1).
- **Pool steps:** the gap catches diagonal walkers. You can only get back out through the same gap (Z6).
- **Not findings (waypoint errors):**
  - (-12,33) and (-6,-12): gondola edge and pump island.
  - (70,-16): storeroom south wall; the entrance is on the west, x 68, z -16..-8.
  - (68,-56): parked car at the road's east end.
  - (40,48) -> (50,58): car-wash corner / chain-link.
  - (108,52): drive-in chain-link.
