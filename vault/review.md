# Play-test review (the user's eye)

The `playtest-reviewer` judges a build the way the user does: as a player in Play, first person. Only for BIG / map-wide work, ONE pass (user 2026-12-12: small work gets one quick check and the user checks it): numbers first, scoped to what changed. A FAIL is fixed by the builder and spot-checked once, never another full round.

## Scope: what to check
1. `git diff --name-only origin/main...<branch>` (or the PR's files) + the brief's stated area decide the checklist files:
   | Changed | Checklist |
   |---|---|
   | maps/, Build/, map props, zones, lighting | review/map.md |
   | gun models, AttachModels, Gunsmith, optics, bench | review/weapons.md |
   | Viewmodel, reloads, melee, GRIPS, FX/Others poses | review/anim.md |
   | sounds, camera feel, hits, ragdolls, net, footsteps | review/feel.md |
   | UI, menus, previews, skins, gloves, effects | review/ui.md |
   | FX/, World/*FX, emitters, beams, effect lights | review/vfx.md |
   Read only those (+ the matching vault/lessons/ topics). Never walk a whole map for a non-map change.
2. No re-review rounds: the builder spot-checks its fixes once. No full map walks unless the user asks.

## Order: cheapest first, stop early
1. Studio state; if the user is in Play, wait. TestLock = "R".
2. Scripts (no captures yet): the gates that cover the area: tools/review/sweep.luau + preship (map), tools/gunsmith/attach_scan.luau (attachments), tools/anim/melee_gate.py / handspeed.luau / melee_dotcheck.luau (anim), numeric probes in Play (positions, px offsets, frame counts, Sound logs). Any numeric FAIL = report it now with the number; skip captures for that item.
3. Captures only for what scripts can't judge (looks, mood, readability, refs side by side), only in the changed area. Clean shots per skill dawn-studio-test.
4. A finding = area, position, image path or number, checklist id, the fix, and whether the same class exists elsewhere (list every instance, so one round clears the class).
5. Verdict per area: PASS only with zero findings in the checked lists. Stop Play, clear TestLock. Write findings to maps/<Map>/REVIEW.md (map work) or the PR's notes.

## Map play setup (map reviews)
Play -> Client: `Remotes.Party:FireServer("Solo", "LastStop")`, hide the menu, MaxHealth 1e6, open every zone (Zone attrs Open + sink the buyables like Unlocks), FireRateMult 0.001 + Reserve 0 so captures don't fire. Only after the pre-ship gate (preship.md) and the Studio sweep are clean.

## Adding to the checklist
Every user complaint a reviewer could have caught: one checklist line in the matching review/<area>.md (next free id) + one line in review/log.md.
