# Who owns what

Full ownership rules + remotes/attributes: `vault/contract.md`. Update this file when you start or finish a task.

## Lanes
| Lane | Owner | Code | Studio |
|---|---|---|---|
| A — server, world, zombies, ALL 3D models | Desktop Claude (main account) | `src/server/`, `src/shared/Config/{Zombies,Rounds,Points,Levels}`, `src/shared/Remotes.luau` | Workspace.Map, Workspace.Zombies, ServerStorage, ReplicatedStorage.Models |
| B — client: menu, HUD, first person, weapons feel, screen FX | Terminal Claude (2nd account) | `src/client/`, `src/shared/Config/Weapons.luau`, `src/shared/Modules/` | none (UI built in code) |

## Phase 1 — Lane A
- [x] Remotes.luau + Config tables (Zombies, Rounds, Points, Levels) per contract
- [ ] Blender starter room script → import → Workspace.Map.StarterRoom (spawn, 4 windows with 6 planks each, zombie spawn points outside)
- [ ] Play remote: spawn player in room, GameState, Round loop, ZombiesLeft, Level/Kills/KillsGoal/Points/Money attrs
- [ ] Windows: planks break per zombie, hold-E repair (ProximityPrompt), points
- [ ] Zombie AI: pathfind to window → tear planks → climb in → chase → attack; 3 types per Config
- [ ] Weapons server: Fire/Knife/Reload/Equip validation, damage by hit part, points, HitConfirm
- [ ] Gore: limb sever + crawler + Gore remote
- [ ] Claude Design: Pistol, Knife, Arms, Walker, Runner, Brute → Import 3D → ReplicatedStorage.Models (contract shapes)
- [ ] Zombie animations: walk, run, crawl, attack, climb
- [ ] Merge, test round 1-5 end to end

## Phase 1 — Lane B
- [x] Menu (OUTBREAK, PLAY, CUSTOMIZE, SETTINGS, SHOP, QUIT; level bar + kills goal, money, blank bundle box); only PLAY works
- [x] HUD: round + zombies left (top-left), points + health bar (bottom-left), weapon card + slots (bottom-right)
- [x] First-person camera + viewmodel (placeholder until Models land), sway/bob
- [x] Pistol: fire (client raycast → Fire remote), recoil, slide/muzzle flash, reload anim, ammo from attrs
- [x] Knife: slash anim, lunge, Knife remote
- [x] Dynamic crosshair + hitmarkers
- [x] Screen blood on PlayerHurt; blood splatter/decals on Gore + HitConfirm
- [ ] Swap placeholders for ReplicatedStorage.Models when A lands them (code ready: `Combat/Models` picks `Models.Weapons.<Name>` / `Models.Arms` by name automatically; verify once A imports)

## Shared file claims
- `src/shared/Config/init.luau` (moved from Config.luau): Lane A, done.

## Done
- 2026-11-20 Lane B overnight (PRs #2, #3, merged):
  - Menu, HUD, first-person camera + viewmodel, pistol, knife, dynamic crosshair, hitmarkers, screen blood, world blood are all on main.
  - **Not play-tested:** this session had no Studio MCP, so TestLock/Play tests didn't happen. Checks done: luau-compile + luau-analyze clean, `rojo build` OK. First Play test should check: PLAY fades into first person, the viewmodel sits bottom-right, shooting/reloading/knife feel right, and the HUD numbers follow the server attributes.
  - Controls: LMB fire/slash, R reload, V quick knife, 1/3/wheel swap (pad: R2, X, R1, Y).
  - Tuning lives in `Combat/Viewmodel.luau` (HIP offsets, spring values), `Combat/Poses.luau` (reload/slash keyframes), `Config/Weapons.luau` (spread, kick, timings).
  - No sounds yet (no asset ids uploaded). Placeholders swap to Lane A's models automatically once they're in ReplicatedStorage.Models.
