# Blackwell (Map 2) review record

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
