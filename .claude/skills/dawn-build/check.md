# Recipe: check a build - budget by size (user 2026-12-12, said 3x)

SMALL work (one prop, an effect, a station, a tweak): ONE quick check (a capture or a number) + fixes, then the user
checks it manually. Skip sections 2-5. BIG / map-wide work: the rest of this file, one reviewer pass.

The limit: the automatic gates inside the build/export scripts + ONE Play pass (a few captures of what changed, or
one playtest-reviewer pass). Sections 1-3 below are the menu of tools: pick only the ONE that proves the change
(a perch change -> perch_jump; a route change -> crowd_test), never all of them. A finding = fix + spot-check once.

Background: vault/preship.md (why + every offline check), vault/review.md (reviewer scope + order),
review/map.md (the checklist both builder and reviewer use).

## 1. Offline (Blender, before any upload)
- `sh maps/<Map>/export.sh` (Blackwell): RESTS_UNSTABLE 0, EXPORT_OK, COLLIDER_GAPS 0, ROUTES_NARROW 0.
- `bw_check.py -- <zone>`: no FLOAT / SUNK / CLIP / DOOR / WALK / FLIP / COLUMN lines (COLUMN: abacus covered + plinth on
  a floor within 0.1, own static skipped: keep columns in their own static).
- Full preship (`maps/_gate/preship.py --config maps/<Map>/preship.json`, no --only): PRESHIP_OK, zfight 0;
  'assembly' (floating sub-piece groups, wall/hang props must touch the world) and 'undersides' (up-looks under
  CFG.shelters see front faces only) are part of it.
- New defect class from the user or a reviewer = a new check in preship or bw_check in the same PR (R6.1); write
  its before/after count in the PR.

## 2. Studio Edit (after the rebuild)
- `tools/review/sweep.luau` (Edit, read-only) -> `SWEEP CLEAN` (floats, clips, thin phantom collision, invisible
  colliders with nothing visible behind them, rails, windows, wall-buys).
- Duplicates (MeshId + CFrame key) 0; floats by part corners (Model:GetBoundingBox lies for kits) 0 over 0.15.
- Stairs: `tools/review/stair_overlay.luau` -> STAIR CLEAN (nothing visible 0.15-2.5 over any flight's treads; run it
  once more in a Play Client while a boss telegraph runs on a stair).

## 3. Studio Play numbers
- Perches: `tools/review/perch_jump.luau` (real held Space via user_keyboard_input, 2.5 deg steps, start 1.3 outside
  the collider). Never ChangeState / h.Jump (false perches).
- Zombie routes: `tools/review/crowd_test.luau` presets (watchdog relocations 0), `tools/review/nav_scan.luau` (no
  waypoint inside a prop body). Spawns stand on their own floor (down-ray).
- Doors/hatches: frame gaps closed + open (R3.3); stations: diff tool 0.0006 (station-kit.md).

## 4. Captures (only what numbers can't judge, only the changed area)
- Eye height (~5) walking past, close 4-6 studs, far 40, and for anything you can stand under: UP 30-60 deg from
  under it (R3.1). Seats, glass, roofs: close + far (z-fight). Wall fixtures from the side (flush?).
- Clean shots per skill dawn-studio-test (TestLock, god mode, menu hidden, camera pinned).
- Look at every image yourself before calling the reviewer; a capture you didn't open proves nothing.

## 5. Reviewer (one pass)
- `playtest-reviewer` with the branch, the area, the changed list and (re-runs) the previous findings. It runs the
  numbers again, then captures. FAIL = fix the class map-wide, spot-check once; no second review round.
- PASS -> record it in maps/<Map>/REVIEW.md; a fix that moves the look away from what the user approved is held for
  the user, not shipped (lessons core).
- Hand the user ONE before/after capture per item they reported.
