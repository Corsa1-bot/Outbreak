# Lessons: core (every task reads this; then ONLY the topic files its task row names)

## Always
- Never restart rojo (it drops the Studio plugin); after any Rojo change confirm Studio really has the expected code. Take TestLock BEFORE touching the Outbreak-studio checkout, even for a second.
- 2026-12-07 (user): new admin worked only in Studio, not live: #539 merged but Outbreak-studio was left on #538, so the publish shipped the old list. After EVERY merge sync Outbreak-studio to origin/main and grep the changed line in the Studio Edit Source (dawn-ship 8).
- The user plays in Player and Studio: never take Studio focus while they're active; stop only a Play you started; turn the Device Simulator OFF after a phone check. A human may be in YOUR Play: check UIS:GetKeysPressed / an InputBegan log before scripted measurements or menu clicks, and wait while they play.
- Visual work is screenshot-first: one piece + a screenshot for the user's OK before building the rest.
- Never hand the user a confirmation mid-task: use a path that needs none, or hold it for the end-of-batch list.
- A reviewer FAIL that pushes the look away from what the user approved is held for the user, not shipped one fix at a time.
- Check a merge's FULL output for conflicts (`git diff --name-only --diff-filter=U`), never a tail.
- Don't copy another game 1:1: add our own twist. Mobile is parked until the user says so (branches lane-a/phone-menu, claude-b/touch-simple).
- Check every brief against the user's standing rules (rules.md + these lessons) before building.
- Every new prompt / ability / swing gets a Studio Dev hook (DevPrompt, DevAbility...), or its real path can't be tested.
- Before any build/boot change PR: Play once, read the server console, check the menu.
- Moderation: no blood/gore-looking uploads or red streaks on props (the account got warned). No Call of Duty sound rips.
- Brief every subagent with the worktree path for any file it writes (a reviewer told just "update REVIEW.md" wrote into the main checkout).
- On any "it stopped working" report, read admin /errors <player> first.
- 2026-12-11 (user): "we want to make skills to use": at every wrap-up, a flow you worked out or rebuilt from an old transcript becomes a dawn-* skill (+ its harness in tools/) in the same PR; brief subagents the same.

## Read only what your task needs
| Task | Topic files (vault/lessons/) |
|---|---|
| Any Studio test / measuring / upload | studio |
| Server, data, Robux, net, perf, Luau | code |
| Zombies, bosses, rounds, spawns, ragdolls | zombies, code |
| Map, props, lighting, colliders, bunker | map, studio (+ map-building.md, preship.md) |
| Gun / attachment / optic model or fit | weapons, viewmodel, studio |
| Reloads, arms, viewmodel, teammate poses | viewmodel, studio |
| Melee holds / swings / knife | melee, viewmodel |
| Camera, movement, abilities | camera, code |
| UI, HUD, menus, shop | ui |
| Sounds, voice | sound |
| VFX, effects, effect lights | vfx (+ skill dawn-vfx; Vault Cell tests: skill dawn-vaultcell-test; gun element dressing: skill dawn-gun-dress) |
| Skins, gloves, cosmetics | cosmetics, ui |
Reviewers read the topics of the area under review, not all of them.

## Adding + condensing
- A user correction = one terse line (rule + the key name/number) in its topic file, under the matching heading; a new cross-task rule goes in "Always" above. Also a review.md checklist + log line if a reviewer could have caught it.
- Keep each topic file <= 60 lines and this file <= 40. `python tools/vault/size.py` flags anything over (dawn-ship runs it before every PR). When flagged, or when a feature's last slice merges, condense that file in the same PR: merge lines on the same rule, drop the story and superseded versions, keep every live rule and its numbers.
