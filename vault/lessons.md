# Lessons: core (every task reads this; then ONLY the topic files its task row names)

## Studio
- 2026-12-06: never restart rojo (it drops the plugin). Take TestLock BEFORE touching Outbreak-studio, even for a second, and confirm Studio really has the expected code.
- 2026-12-14 (user: "too much usage"): never reset Outbreak-studio under another agent. After a merge or on release run `sync_studio.sh` (no args) only if TestNext is empty and `git -C ../Outbreak-studio log origin/main..HEAD` shows no other lead/* work, then grep the changed line in Studio Edit Source (2026-12-07: a publish shipped the old admin list).
- 2026-12-06: the user plays in Player and Studio: never take Studio focus while they're active, stop only a Play you started, Device Simulator OFF after a phone check. A human may be in YOUR Play: check UIS:GetKeysPressed / an InputBegan log before scripted input, and wait.
- 2026-12-06: every new prompt / ability / swing gets a Studio Dev hook (DevPrompt, DevAbility...). On any "it stopped working" report, read admin /errors <player> first.

## Checks + briefs
- 2026-12-12 (user, 3x): budget by size. SMALL = one quick check + fixes, then the user checks manually; BIG/map-wide = gates + one reviewer pass; never review rounds or Play-after-Play.
- 2026-12-14: pure logic (pickers, rotations, maths, save rules) is checked OFFLINE with a Lune script; Studio only for what needs the engine, once. Before a build/boot change PR: Play once, read the server console, check the menu.
- 2026-12-06: check a merge's FULL output for conflicts (`git diff --name-only --diff-filter=U`), never a tail.
- 2026-12-06: every brief carries the check budget, the worktree path for any file it writes, and a check against the standing rules (rules.md + these lessons).
- 2026-11-30: never hand the user a confirmation mid-task; hold it for the end-of-batch list. 2026-12-11 (user): a flow you worked out or rebuilt becomes a dawn-* skill (+ harness in tools/) in the same PR.

## Design
- 2026-11-30: visual work is screenshot-first: one piece + a screenshot for the user's OK before building the rest. A reviewer FAIL that moves the look away from what the user approved is held for the user (2026-12-06).
- 2026-12-06: our own twist, never a 1:1 copy of another game. Mobile is parked until the user says so (branches lane-a/phone-menu, claude-b/touch-simple).
- 2026-12-14 (user, "ESSENTIAL"): every VFX needs DEPTH + LAYERS: core->glow->body->haze->particles at different speeds, rooted in its source with no gap or poke-through (dawn-vfx 1b).
- 2026-12-06: moderation: no blood/gore-looking uploads or red streaks on props (the account got warned). Never the user's Call of Duty sound rips.

## Routing: one row per task, for EVERY agent + session (builders and reviewers alike)
Read your row in full: build to the same review checklist the reviewer judges by, so quality matches everywhere (user 2026-12-11: "everything linked, even UI"). Any code change also follows dawn-ship.
| Task | Lessons (lessons/) | Skill | Review (review/) | Handoff (sessions/) |
|---|---|---|---|---|
| Studio test / measuring / upload | studio | dawn-studio-test (Map 3 chain: dawn-lab-test) | the area's | smoke |
| Server, data, Robux, net, perf, Luau | code | dawn-ship | feel | - |
| Zombies, bosses, rounds, spawns, ragdolls | zombies, code | dawn-studio-test (tools/review/crowd_test.luau); hits / gore / ping / freeze: dawn-hit-bench; boss poses: dawn-boss-anim; Map 3 core giant: dawn-lab-core | feel, anim (boss poses) | - |
| Map, props, lighting, colliders, bunker, stations | map, studio (+ map-building.md, preship.md) | dawn-build (rules.md first; models via roblox-map-builder) | map | bunker |
| Gun / attachment / optic model or fit | weapons, viewmodel, studio | dawn-design-part, dawn-attachment-check (new guns: gun-designer) | weapons | gunsmith |
| Reloads, arms, viewmodel, melee, poses | viewmodel, melee, studio | dawn-studio-test (tools/anim gates) | anim | anim-lab |
| Camera, movement, abilities | camera, code | dawn-studio-test | feel | - |
| UI, HUD, menus, shop, customise, loading | ui | dawn-studio-test (load stages, skip: dawn-load-test) | ui | shop |
| Sounds, voice | sound | dawn-sound-pick, dawn-voice-lines | feel | - |
| VFX, effects, effect lights | vfx | dawn-vfx, dawn-vaultcell-test, dawn-gun-dress | vfx | - |
| Skins, gloves, cosmetics | cosmetics, ui | dawn-weapon-skins | ui | shop |

## Adding + condensing
- A user correction = one terse line (rule + the key name/number) in its topic file, under the matching heading; a new cross-task rule goes in "Always" above. Also a review.md checklist + log line if a reviewer could have caught it.
- Keep each topic file <= 60 lines and this file <= 40. `python tools/vault/size.py` flags anything over (dawn-ship runs it before every PR). When flagged, or when a feature's last slice merges, condense that file in the same PR: merge lines on the same rule, drop the story and superseded versions, keep every live rule and its numbers.
