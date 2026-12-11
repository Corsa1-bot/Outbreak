# Smoke loop handoff (from session "Outbreak smoke loop", 2026-12-11)
Event-driven regression check on main after each merge. Lead messages "smoke <PR> <sha>"; no polling.

## Built
- assets/smoke/baseline/{menu,loadout,hud,kestrel-ads}.jpg + assets/smoke/README.md: baseline shots (main 2130c07, viewport 1914x793) + run recipe (#365).
- vault/studio-mcp.md has the smoke lesson line (#365). tools/anim/handspeed.luau (Anim Lab #400/#402) = reload hand-speed gate: run it unchanged.
- ~50 smoke comments on PRs #362-#411 (sounds, reloads, melee, drops). Issues I filed: #370 (my bad measure), #384 Drops.dropSpot Inside.LookVector (fixed #385), #389 Warden empties in Default group (fixed #390), #397 Kestrel end-of-reload fist snap (fixed #398), #401 hand-speed fails (answered #402).

## User decisions + taste
- "always the empty animation": every tac reload plays the empty one (#392-#395).
- Melee: weapon points OUT, not at the camera; Firebreak two hands ("No, two hands"); Knuckler replaced by Karambit (reverse grip, no left hand); no ZombiePain on hits; plain Knife keeps its old sounds.
- The user plays Studio themselves: never stop their Play, send no input while they're active (GetLastInputInfo idle < 2 min).

## How to work on it
- PASS: `gh pr comment <PR> --body "smoke PASS on <sha>: ..."`. FAIL: `gh issue create --label smoke`, message the lane + lead (<= 5 lines). Then ping "Studio free" to the sessions named. Screenshots go to the shared notes folder `smoke/`.
- Studio: `list_roblox_studios` (id changed to "DAWN" f1d5500a after 12-03). Lock = Workspace attr TestLock "SMOKE" (nil first; in Play read it from the Server datamodel). Never stop rojo.
- Per run: sync checkout, Play, menu/LOADOUT/HUD vs baseline layout (a layout shift = FAIL; viewport size varies, compare layout not pixels), then the PR's checks, console, stop Play, clear lock.
- Hooks: Remotes.Party("Solo","LastStop"), Admin("god"/"give",W), Net.fire("Equip",1|2); player attrs DevShot (CFrame), DevSwing (CFrame), DevReload=true (tac), DevPoseU, FireRateMult.
- Reload audit: give gun, 2 shots (1 for Gale/Quarrel), DevReload = tac; shoot to 0 = empty; compare cue sound names (ignore MagDrop). Fist trace: handspeed.luau (0.15/0.05 s).
- Melee: server hook on Remotes.Knife.OnServerEvent; client DescendantAdded Sound log; park/hold zombies with a server Heartbeat helper + RemoteEvent (anchor, heal).
- Slot 3 (Hawk/Karambit/Knife) needs the key Three, V = quick knife, R = reload, F = inspect; user must be idle.
- Idle check: PowerShell GetLastInputInfo; background watcher (loop until idle >= 120 s) when the user is playing.

## Open follow-ups / known issues
- #378 ArcCoil: Mag stays 1 (never 0) through its empty reload.
- #401 exceptions kept: Coachgun (protected), Quarrel, Warden, Thumper, Vandal tac (hand-speed).
- Not re-run: Longbow empty reload (#394), knife-slot limb aim (#403). #413-#416 melee checks were dropped as stale.

## Gotchas
- Memory now says Outbreak-studio is the lead's merge checkout, never reset it (I used `checkout --detach --force` before): use a test branch on top + tell the lead.
- execute_luau gets its own module instances: use attrs/remotes. Calls past ~25 s can drop the MCP: run in task.spawn and poll.
- `give` on an owned gun only refills, it doesn't equip (use Equip or the slot key). Mouse x/y = GUI AbsolutePosition (screenshots +58).
- DevSwing never releases Hold weapons (Ripsaw keeps grinding); knife-slot server events arrive with weapon = nil.
- Rotation-aware extents for gaps (axis-aligned gave a false #370). Part has no LookVector.
