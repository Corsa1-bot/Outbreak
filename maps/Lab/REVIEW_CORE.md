# Map 3 THE LAB: inner core rework review (PR #727, 9b52f7d9)

Studio cff48a56 (Lab.rbxl), read-only. TestLock REVIEW was set for one Play and cleared after. BwDress CanQuery is restored (0 on).
Captures are in `screens/map3-core/` (12).

## Verdict: FAIL

The core reads much better: arms land on flanges and sockets, bridges have frames, and the decks have edges and soffits (c01, c02, c03).
It fails on one gameplay seam on ring +36, and on small connection gaps and clashes of exactly the kind the user complained about.

## Gates (Edit)
| gate | result |
|---|---|
| lab_core | CLEAN: 86 members, 172 ends |
| lab_lights | CLEAN: 100 fixtures |
| lab_drops | CLEAN: 19408 points |
| lab_routes | CLEAN. The 6 core flights all STAIR ok at a ratio of 1.0: 18N, 18S, 36E, 36W, PitE, PitW |
| own: float scan (visible LabCoreDress parts touching anything within 0.1) | 195 assemblies, 8 float (all Beacons) |
| own: handrail open ends (177 core handrails) | 0 |
| own: LabCoreDress parts crossing rails (> 0.15 deep) | 3 classes (stringers) |
| own: coplanar same-facing faces on LabCoreDress | 11 classes, 85 pairs |
| own: ring pathing, agent r 1.8, no jump, 60-degree legs | ring0 ok, ring18 ok, pit ok, ring36 FAIL on 1 leg |
| own: viewport sight rays to the column (4 viewports, 1044 rays) | only ColFlange, Bolt, soffit and underglow hits. No new member on an axis (clamp yaws are 45+k60, all >= 15 deg off) |
| hooks | Clamp1-6 are 0.00 from the clamp parts and 0.3 from a ColFlange. Bridge1-4, RodSlot and RodLever are unchanged |

## Findings (located)
1. **[C1] HIGH: zombie route seam on ring +36.** Between angle 140 and 160 (x 20-40, z 290-305, y -10), the path is 381 studs against a 22 straight chord (17x). The rest of the ring is 1.0-1.2x.
   - Play pathing is 120->180: 337 against 62.
   - It is not a physical block: floor is continuous (-10.00/-10.04) from r 61 to 69, and there is nothing collidable from r 60.5 to the wall at r 70.1, y -10 to -4.
   - Switching LabCoreDress collision off (play copy) changed nothing: 387.
   - Switching the ring-36 LabDress.Z6.Rail Collider parts off (r 60.30, y -10.08..-6.36) fixed it: 23.
   - So it is a navmesh seam set off by the rail colliders, the same class as the pass-2 cafe-stair seam.
   - Fix: check the rail colliders in this sector against the ring36 inner edge (e.g. lift the bottom to -9.9, or end them at the deck edge), or add a PathfindingModifier/NavRamp strip. Add ring-circumference legs (60-degree steps on each ring) to lab_routes so the gate catches it.
   - Class elsewhere: cafe stair seam (pass 2).
2. **[C2] Beacons float 0.12 off the shaft wall.** All 8 BeaconBase parts (0.6 deep) sit 0.42 from Core_Wall_13/31/49/67 at y -19 and -37, at (+-64.3, z 380.6/327.4) and (+-26.6, z 289.7/418.3). Fix: back face onto the wall (embed 0.05). Class elsewhere: C3.
3. **[C3] Clamp wall sockets stand off the wall.** All 6 ClampMounts BasePlate parts (10.6x11.8x0.6) are 0.10-0.16 off the shaft wall, at (+-49.2,-56,403.2/304.8), (+-67.2,-40,336/372) and (+-18,-24,286.8/421.2). This is the exact "beams not connected" complaint, at the wall end. Fix: push the plates out to r 70.1 (flush) or 0.05 into the wall.
4. **[C4] Flight stringer through a bridge rail.** The FlightStringers stringer at (20.9,-37.6,309.4) on flight 18S passes through BridgeRail2.MidRail (25.6,-44.5,323), see c12. The ring18 EdgeGuards.MidRail passes through the flight 36W stringer at (40.4,-19.6,388). 8 EdgeGuards posts also go through the 18S stringer. Fix: stop the bridge midrail and the guard midrail at the stringer face (or cut the rail opening where the flight leaves), and seat the posts on top of the stringer.
5. **[C5] EdgeBand z-fight on flight landings.** The DeckEdges.EdgeBand top is coplanar with the landing tops at 6 flight ends: 18S_L1 (2.7,-27.9,293.1), 18N_L0 (-51.4,-27.9,386.8), 36W_L0 (28.2,-27.9,408.1), 36E_L0 (-28.2,-9.9,299.9), 36E_L1 (-58.2,-27.9,335.7) and 36W_L1 (58.2,-9.9,372.3). Each is 1.5-2.1 sq, on a walked surface. Fix: stop the band at the landing, or drop it 0.02 below the landing top.
6. **[C6] Small coplanar faces inside new assemblies.** BridgeFrame Stringer/CrossTie: 48 pairs, 9.6 sq in total. Supports KneeArm/KneePlate: 22 pairs, 5.9 sq. ClampMounts BasePlate/Shaft.PipeClip: 2 pairs. Fix: inset the ties and arms 0.02.
7. **[C7] Red wash in the end game (r24, c08-c11).** The deck, pit floor and every viewport read red/purple. The source is not the new beacons (8x B0.8 R16). It is LabCoreFX: 1 red PointLight at R60 and 4 red SpotLights at B5.0 R60. This is the LabCore owner's call, but the brief asked for "no red wash". Fix: halve the range of the red spots, or aim them at the column only.
8. **[C8] Bare stretches left.**
   - The Wing and Server viewports still show a large plain grey underside band, the ring0 and ring18 undersides (c06, c07), over the top third of the glass. The new soffits are on +18 and +36 only.
   - The pit floor is a large flat dark-green disc around the skids (c05).
   - Fix: a lit soffit or panel grid under ring0 in the S and N sectors. Pit floor plates, drains and grates.
9. **[C9] Cover is thin and only at the wall.** Ring +36 has 0 cover props. Ring0 has 2 (a console at (25.7,-44.4,416.1) and a tank at (56.7,-43.5,317.9)). Ring18 has 5. The pit has 8 tanks in 4 wall pairs. Every piece sits at r 65-67 against the wall, none at mid-deck. The routes are clear (ring paths 1.0-1.2x, RodSlot path 93/53). A18 asks for cover on each level: add 2-3 pieces on ring36 and 1-2 on ring0, kept off the bridges, the flight feet and the RodSlot (r 21).
10. **[C10] Route leg at the limit.** Ring18 (r 62, 270 deg) to the ring0 collar (r 21, 300 deg) is 150 against 49 (3.06x). The rule is a 3x route leg. It goes over by 0.06; flag it, don't fix it, unless the collar is a defend spot.

## Other notes
- ChainAnchor1/2 are invisible 2-stud hooks on the ring18 rail at x +-61.5, z 354. No visible anchor fixture is within 17 studs. If LabCore draws chains to them, the chain ends on a bare rail. Not checked at runtime.
- Giant at DevCore r:24: Phase=held, Clamps=4, visible in the column (c08, c09). The clamp hooks match the clamp parts (0.00).
- Readability with power up (r1): dark but readable. The hazard bands and the cyan collar underglow give the decks their edges (c01, c02). Not messy.

## Performance
- LabCoreDress adds 948 parts and 12 PointLights (8 red beacons, 4 others), with no shadows.
- Enabled lights inside the core: 126 in Edit (6 shadowed, in Lights.Z6/Z7) and 97-101 on the client at r1/r24 (0 shadowed).
- Biggest group: LabFinish, 40 PointLights.
- No numeric light budget is in the lessons. map-building.md says "few PointLights", so ~100 in one shaft is worth a perf look (rbx-perf-profiling) before ship.

## Captures (screens/map3-core/)
c01_high_r1, c02_ring0_r1, c03_clamp_column, c04_ring18 (a flight underside in the foreground), c05_pit, c06_vp_wing, c07_vp_server, c08_high_r24, c09_ring0_r24, c10_vp_cafe_r24, c11_vp_hall_r24, c12_stringer_bridgerail_r24.

## Not checked
- The full DevLab rod sequence (rod/load) with the defence radius live. Cover is 44+ studs from the RodSlot, so it cannot block it.
- The power-off state lighting of the core.
- Chains drawn at runtime to the ChainAnchors.
- z-fight of LabCoreDress against kit meshes (the coplanar scan covers Part blocks only).
