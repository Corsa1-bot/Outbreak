# Lessons: core (every task reads this; then ONLY the topic files its task row names)

## Always
- 2026-12-12 (user, 3x): check budget by size. SMALL work = ONE quick check + fixes, then the user checks manually (no reviewer, no gate loops). BIG/map-wide = gates + one reviewer pass. Never review rounds, Play-after-Play or extra probes. Write the budget into every brief.
- Never restart rojo (it drops the Studio plugin); after any Rojo change confirm Studio really has the expected code. Take TestLock BEFORE touching the Outbreak-studio checkout, even for a second.
- 2026-12-14 (user: "too long", "too much usage"): agents kept resetting Outbreak-studio to plain main under each other (box, skills, revive all lost their code mid-test). On release: run `sync_studio.sh` with NO args only when TestNext is empty AND `git -C ../Outbreak-studio log origin/main..HEAD` shows no other lead/* work; otherwise leave the checkout as it is for the next holder. Pure logic (pickers, rotations, maths, save rules) is checked OFFLINE with a Lune script, never a Play session; Studio only for what needs the engine, once.
- 2026-12-07 (user): new admin worked only in Studio, not live: #539 merged but Outbreak-studio was left on #538, so the publish shipped the old list. After EVERY merge sync Outbreak-studio to origin/main and grep the changed line in the Studio Edit Source (dawn-ship 8).
- The user plays in Player and Studio: never take Studio focus while they're active; stop only a Play you started; turn the Device Simulator OFF after a phone check. A human may be in YOUR Play: check UIS:GetKeysPressed / an InputBegan log before scripted measurements or menu clicks, and wait while they play.
- Visual work is screenshot-first: one piece + a screenshot for the user's OK before building the rest.
- Never hand the user a confirmation mid-task: use a path that needs none, or hold it for the end-of-batch list.
- A reviewer FAIL that pushes the look away from what the user approved is held for the user, not shipped one fix at a time.
- Check a merge's FULL output for conflicts (`git diff --name-only --diff-filter=U`), never a tail.
- Don't copy another game 1:1: add our own twist. Mobile is parked until the user says so (branches lane-a/phone-menu, claude-b/touch-simple).
- Check every brief against the user's standing rules (rules.md + these lessons) before building.
- 2026-12-14 (user): every VFX needs DEPTH + LAYERS ("ESSENTIAL"): crossed/soft volume, core->glow->body->haze->particles fading into each other, layers moving at different speeds, rooted in its source with no gap or poke-through (dawn-vfx 1b).
- Every new prompt / ability / swing gets a Studio Dev hook (DevPrompt, DevAbility...), or its real path can't be tested.
- Before any build/boot change PR: Play once, read the server console, check the menu.
- Moderation: no blood/gore-looking uploads or red streaks on props (the account got warned). No Call of Duty sound rips.
- Brief every subagent with the worktree path for any file it writes (a reviewer told just "update REVIEW.md" wrote into the main checkout).
- On any "it stopped working" report, read admin /errors <player> first.
- 2026-12-11 (user): "we want to make skills to use": at every wrap-up, a flow you worked out or rebuilt from an old transcript becomes a dawn-* skill (+ its harness in tools/) in the same PR; brief subagents the same.

## Routing: one row per task, for EVERY agent + session (builders and reviewers alike)
Read your row in full: build to the same review checklist the reviewer judges by, so quality matches everywhere (user 2026-12-11: "everything linked, even UI"). Any code change also follows dawn-ship.
| Task | Lessons (lessons/) | Skill | Review (review/) | Handoff (sessions/) |
|---|---|---|---|---|
| Studio test / measuring / upload | studio | dawn-studio-test | the area's | smoke |
| Server, data, Robux, net, perf, Luau | code | dawn-ship | feel | - |
| Zombies, bosses, rounds, spawns, ragdolls | zombies, code | dawn-studio-test (tools/review/crowd_test.luau) | feel | - |
| Map, props, lighting, colliders, bunker, stations | map, studio (+ map-building.md, preship.md) | dawn-build (rules.md first; models via roblox-map-builder) | map | bunker |
| Gun / attachment / optic model or fit | weapons, viewmodel, studio | dawn-design-part, dawn-attachment-check (new guns: gun-designer) | weapons | gunsmith |
| Reloads, arms, viewmodel, melee, poses | viewmodel, melee, studio | dawn-studio-test (tools/anim gates) | anim | anim-lab |
| Camera, movement, abilities | camera, code | dawn-studio-test | feel | - |
| UI, HUD, menus, shop, customise | ui | dawn-studio-test | ui | shop |
| Sounds, voice | sound | dawn-sound-pick, dawn-voice-lines | feel | - |
| VFX, effects, effect lights | vfx | dawn-vfx, dawn-vaultcell-test, dawn-gun-dress | vfx | - |
| Skins, gloves, cosmetics | cosmetics, ui | dawn-weapon-skins | ui | shop |

## Adding + condensing
- A user correction = one terse line (rule + the key name/number) in its topic file, under the matching heading; a new cross-task rule goes in "Always" above. Also a review.md checklist + log line if a reviewer could have caught it.
- Keep each topic file <= 60 lines and this file <= 40. `python tools/vault/size.py` flags anything over (dawn-ship runs it before every PR). When flagged, or when a feature's last slice merges, condense that file in the same PR: merge lines on the same rule, drop the story and superseded versions, keep every live rule and its numbers.
