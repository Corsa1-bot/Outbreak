# Blackwell (Map 2) review record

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
