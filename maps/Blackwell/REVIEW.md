# Blackwell (Map 2) review record

## 2026-12-11: Map 2 rework (user list: no Floor 2, Vault Cell in the morgue, raised parts, sealed Sub-Level B), branch lead/bw-roofs
Place Blackwell (101407940904614), packs rework d (asset_ids.json), progression code lead/bw-progress (#572).
- Gates: EXPORT_OK 203,046/230k, RESTS_UNSTABLE 0, COLLIDER_GAPS 0, ROUTES_NARROW 0; bw_check 0; PRESHIP_OK 0 hits (wallbuys
  check now ON for Blackwell); colours 0 without a source. Studio sweeps: 0 coincident duplicates, 0 floats.
- Raised parts kept, each with a purpose + 2 boss-wide ways (boss needs 4.6): grand-stair landing (centre 20 + west 12
  flights; fuse + patient file), theatre gallery (two 12-wide pit stairs; Warden's office power doors on both arms, Patriot
  wall-buy, fuse, file; arms 7.20 clear), Warden's gallery -> office (desk, key part 2, tape recorder; 7.12 clear).
- Anchors: 15 FuseSpot floor points over zones 1-5 (1-3 each, none in morgue/SubB); SubLevelSeal (-24.2,-18,76.7) yaw 180,
  size 11.6x0.5x41.4 (slides west into the pocket housing); power doors Door29_Z6/Door30_Z6 (+-31,16,48) Kind "power";
  VaultCellSpot on the morgue plinth by the seal; Gunsmith (-60.95,0,-18) yaw 270 = floor point at the bench's BACK centre
  on the visible wall face (x -60.96), LookVector (1,0,0): the bench front faces east into the workshop; footprint 7.5 x
  4.5 x 8.5 + 4 in front clear, dado rail + skirting cut behind it (bw_plan.FIXTURE_CUTS).
- Crowds (6 each): LandingUp/East/Down, GalleryUp/Down, DescentUp/Down all 6/6 (max 16.6 s); BlackwellSeal sealed 0/6
  down, after DevSeal 6/6 down (median 9.9 s); reviewer reruns LandingUp/East 6/6 x4, 10/10.
- Rounds: R1 FAIL (heap one hull + striped brick lumps, plain hanging flight, desk-screen + scale-post perches, gallery
  benches under boss width, hatch edge slits, orange-red spray) -> R2 FAIL (heap core flank, fountain dishes a perch,
  barricade bricks striped) -> R3 FAIL (heap core face on the SW flank; render-only fountain dishes let players stand
  inside them) -> R4 FAIL (core face behind the fallen slab; arms swung into the dishes round an r 3.5 column) -> R5:
  core top lowered + 3 lumps, FountainCore fills the basin -> R5 FAIL (phantom Hull collision on 0.001-thick prop caps:
  hedge ledge y 9.05, card tables) -> build ghosts them, sweep 'thin' = 0 -> R6 FAIL (real wall-side jumps ~6 + 1.8 edge
  catch reached the round core's top from the octagon's corner pockets) -> octagonal core to y 14.5, perch_jump tool -> R7
  FAIL (ShaftGap / PanelWall tops at 24 stood on from the F2 gallery balustrade, 19.55; power door tops 1.0 short) ->
  hall blockers to 30.4 under the slab, StubEdge wall, DoorHead fills, PerchCap = max(floor, standable within 6) + 10
  with rails counted; perch_jump casts each start from its own floor and skips starts inside colliders.
- Z-fight (user 2026-12-12: chair seats, window glass, roofs flickered): preship 'zfight' gate (maps/_gate/zfight.py:
  same-facing faces of two primitives, planes < .03 apart, overlap > .02 sq studs, camera-visible) 434 -> 298 with the
  source fixes (overlays lo + .04, grime + .04, inner layers / trims / roof plates offset, desk papers .045 apart) -> 0
  with the build's auto-nudge (thinner face .04 out, glass .04 back; ~2270 moves in previews/zfight_moves.json).
- R8 FAIL: perches fixed, z-fight clean in 27 captures (screens/zfight/), but the +10 PerchCaps poked up through floors
  above (morgue cap 0.9 over the theatre floor, hall cap 1.73 over the F2 gallery), an annex quoin stood in a theatre
  window, facade bands were notched at outer corners, garden wall ends sat 0.3 in the chapel/loggia -> caps clamped under
  what is above them (standables scanned from 12 over the top), bands wrap corners, annex starts outside the skin,
  garden walls stop on the room face; perch_jump probe part + down-ray ground; tools/review/ray_px.py.
- R9 FAIL: r8 offenders pass the feet test, shaft re-run 6.86 margin, B1/B3 fixed; but 4 caps clamped at 8.9 on the
  y-9 seam of split wall colliders, caps stacked +10 on earlier caps, and a 1x1 notch ran up every outer brick corner
  -> clamp skips wall colliders, ring scan skips caps, S/N skin fills the corner square; tools/review/corner_trace.py.
- R10 PASS: caps 13.96-14.90 over the old seam offenders (real-jump margins 5.8+), no cap stacking, all outer corners
  flat (corner_trace at 4 corners x 5 heights; captures r10_* in screens/zfight/). Left: a 0.04 hairline step where the
  corner fill meets the cellS0 W face (only in a brightened crop).
- Patient files: FileSpot_1..7 anchors (kind "file", attrs Zone) are emitted, but no code spawns files yet (neither main
  nor lead/bw-progress consumes kind "file"): the hooks wait for the file feature.
- Other branch (Services/Progress): the slab's DiamondPlate doesn't show (reads plain olive), its pull handle reads as an
  egg, the SUB-LEVEL B SEALED stencil stays after the seal opens.

## 2026-12-11: Play review PASS, round 3 (playtest-reviewer), Map 2 polish (user list)
Place Blackwell v2 (101407940904614) v51, packs r9d 128005288445833 / 106182437536903, branch lead/map2-polish.
- Gates: EXPORT_OK 219,879 tris, RESTS_UNSTABLE 0, COLLIDER_GAPS 0, ROUTES_NARROW 0; bw_check 0; PRESHIP_OK 0 hits (main
  had 18; closure now skips pairs inside one zone). Edit sweeps: 4231 visible parts, 0 coincident duplicates.
- Rounds: R1 PASS on route/doors/zombies -> R2 FAIL (cell hinges on the free edge, barricade read as a black cabinet,
  flat elevator heap, garden lamps in bench ends, card table in a radiator) -> R3 PASS.
- Numbers: Vault Cell route 12/12 walked from spawn, stencils correct; barricades 0 wall hits, read as a bed on its side
  at 14 studs; elevator heap reads as rubble, nobody gets under the car (stops at z -8.07); lamp/bench OBB clear 0.80,
  0 lamp/bench and 0 radiator overlaps; chapel aisle 7.36; zombies 20/20 to F2, landing stall max 0.00 s, chute 8/8.
- Notes: mattress ticking reads a little like slats up close; Hedge10_s11_C1 fails CreateMeshPartAsync (kept as is).

## 2026-12-11: Play review PASS, round 8 (playtest-reviewer)
Place Blackwell v2 (101407940904614) v28, branch lead/map2-hookup.
- Rounds: R1-R3 wall-buys/props -> R4 SMG chalk, ward cages -> R5 elevator wedge, landing jam -> R6 elevator PASS,
  landing FAIL -> R7 FAIL (Mover waypoint join) -> R8 PASS.
- Crowds: 8 of 8 and 20 of 22 Walkers reached F2 (2 late spawns still walking); landing max 2.5 s (was 24.5 s); no zombie
  still 4 s+; watchdog never fired. West stair down 6/6, descent up 6/6. All 11 walk routes arrive, no drop > 3.
- Fixes that mattered: Zombie/Mover joins a new path at the first unpassed leg and only skips to a point with a clear
  straight walk (all maps); invisible BulletPass boxes over lattice meshes (elevator, cages, stair underside).
- Deferred look: R8-1 put a visible prop (rubble/cart/rope) in the ShaftGap at the elevator (x 5.3..10.6, z -2.5..0.5);
  a Blackwell map-card render (card uses the place icon); not toured in first person end to end.

## 2026-12-09: static (Edit) review PASS, round 6 (playtest-reviewer)
Place Map2 (95036964998852) v20, packs r6 96528727082647 / 106103499951167, PRs #553-#560.
- Gates: EXPORT_OK 229.6k/230k, PRESHIP_OK, bw_check 0, COLLIDER_GAPS 0 (659 boxes), ROUTES_NARROW 0.
- Rounds: r2 FAIL (bullets on shells, sealed F2 openings, 5.5 passages) -> r3 FAIL (door kerb, lid strips, roof wedges,
  lintels, 7-rule props) -> r4 FAIL (chute house, wall end, bookcase) -> r5 FAIL (garden slot) -> r6 PASS.
- Enclosure: garden flood-fill sealed; side door 6.00 wide; every route 7+ (nurses' loop 6.99, accepted).
- Accepted minors: chute-house plate over the top 1.5 of the (0,100) debris door (7.45 headroom); thin tree line past
  the garden S wall; flat hedge boxes; west stair brick showing in its half of the (-55,48) reveal.

## Still to do (Play / gameplay hooks, not built yet)
- Zombie windows (76,-36), (-134,-14), (-134,16), (140,70), (-49,-32): open holes until the window hook fills them.
- Buyable doors, rubble, boards, cell doors, chained door (-68,48), IronGate: block until bought (B5).
- Climb scan (B6), runtime lighting + mood, first-person Play walk, spawn/window origins (D3), wall-buy outlines (E1).
