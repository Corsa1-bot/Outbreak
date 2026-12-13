# Blackwell easter egg: THE WARDEN'S SECRET (map 2 PDF p.5)

"Find the Warden's office and play 3 hidden tape recorders in the right order. That unlocks a secret room with a wonder
weapon." Code: `Build/BlackwellSecret` (build, called from BuildBlackwell after UserEdits + LookPilot), `Services/WardenEgg`
(server), `World/WardenEgg` (client), `Services/Sedate` + `Config/Weapons Lullaby` + `Build/LullabyKit` (the weapon).

## The tapes (play in date order: WHEN, NOT WHERE)
| # | Date tag | Where | Voice | Log (original lore) |
|---|---|---|---|---|
| 1 | 3 OCT | Electrotherapy suite, on the doctor's desk in the far (west) corner (~-106, 3.3, 61) | Dr Hollis | jars from under the morgue; patient eleven's first dose, slept nine days |
| 2 | 21 OCT | Warden's office, on his desk (the kit recorder) | the Warden | eleven woke, won't stay down; vault bricked shut; the doctor's sleeping gun locked away |
| 3 | 9 NOV | Morgue, on the instrument trolley by the autopsy tables (~19, -14.3, 82) | Dr Hollis | the drawers knock; the vault predates the asylum; "the Warden's wall. Behind the books." |

- Fair to find: each recorder hisses faintly (heard within ~10 studs) until the secret opens; prompt "PLAY TAPE" + its date.
- The office recorder is #2: the natural first press chews the tape (static), which teaches that order matters.
- Hint in the office: chalk on the false wall's wainscot, "WHEN, NOT WHERE"; the dates are on paper tags on each recorder.
- Right next tape: its ~15 s log plays (positional, subtitles within 45 studs); the others wait. Wrong: static, order resets.
- Third log ends: grind, the bookcase shudders, grinds straight back through the wall, clunks, slides aside (3.6 s,
  client-animated, server snaps it open), dust; banner "THE WARDEN'S SECRET FOUND" for everyone; a 4.8 s camera
  shot of the wall for anyone in the office (CamOverride: HUD and gun stand aside).

## The secret room
- The office shell walls are one combined mesh per material for the whole room (CSG subtract fails: non-manifold), so
  the room is the office's west end behind a false wall (x -56.2..-55.6, z 37..47, floor to ceiling), its office face
  finished like the real walls (LK_ variants: oak wainscot + inset, dado, wallpaper, cornice), boards on the room side.
- Room: x -60.84..-56.2, z 37..46.68. The Warden's bookcase (Bookcase_s95) is the door; the old north-west sconce and
  its light moved inside (they stood in the false wall). Pedestal + a shelf of sedative jars + dust in the air.
- The desk group moved 1.5 south (the desk left 1.6 / 1.9 studs either side: the west end was unreachable); the
  north side is now a 3.1-stud walk to the door. LookPilot's desk lamp stood in the air over the chair (it took the
  desk as running along x): it now sits on the desk's north end.

## THE LULLABY (wonder weapon)
- Dr Hollis's tranquilliser cannon. Thumper frame (its break-open reload, one dart), interim Parts-code model in ONE
  file (`Build/LullabyKit`): gunmetal + grey, brass accent (gauge, vial bands, CO2 valve), a glowing sedative vial on
  the barrel's left side, a CO2 bottle under its front. A Claude Design version replaces the file whole.
- Numbers (lead 2026-12-13: a TRANQUILLISER, the sleep is the weapon): dart 150 direct, splash r6 120 (edge 0.5), Mag 1, Reserve 16, Reload 2.4, 150 studs/s, gravity 16.
- Sedate: burst r12 puts every zombie to sleep 6 s (face down, StunnedUntil; x1.5 damage while asleep: dart, then gun them down), the cloud
  lingers 5 s and gasses anything walking in (every 0.25 s). Bosses only slow to 55% for 4 s. VaultCell: x1.3 dmg, x0.8 reload.
- One per match, first to take it from the pedestal; back on the pedestal if its holder leaves. Never in the box.
- Badge: no badge system exists; a badge needs an id (BadgeService:AwardBadge on solve, in Services/WardenEgg.solve).

## Dev
- Workspace attr `DevEgg` = tape1 | tape2 | tape3 | solve | reset | weapon (Studio only; result in DevEggResult).
- Rebuild the room alone in Edit: `require(game.ServerScriptService.Server.Build.BlackwellSecret).apply(workspace.Map.Level1.Structure.Blackwell)`.

## Tested (Studio Play, 2026-12-13)
- apply() alone in Edit: door found, recorders on Desk_s31 (suite, y 3.07) and InstrTrolley_s8 (morgue, y -14.34).
- tape2 first -> static, step 0; tape1 -> plays; solve -> room open (bookcase slid, pedestal + gun, chalk); weapon -> taken, equipped.
- Dart at a ring 10 out (outside the r9 splash): SedateLast 3, sleepers SleepUntil +5, Brittle 1.5, Root C0 y -1.00 -> -1.45 (prone);
  all stood and chased again after 5 s. Inside r9 walkers just died (500 splash) -> lead retuned: 150 dart, r6 120 splash, 6 s sleep,
  a denser greener cloud for the first 1.5 s (code + config only, compile-checked; not re-run in Studio).
- Not tested: viewmodel hold/reload look, sounds/tape audio in Play, the cutscene frame, banner, boss slow, Match reset, third person.
