---
name: dawn-hit-bench
description: Measure DAWN zombie hit feel under simulated ping - hitreg (shots the client showed vs the server confirmed / refused), the "freeze on hit" (zombie root client-owned frames), hitmarker + damage number latency, severed-limb flight stalls, walk-clip restarts / phase jumps - in your OWN place file merged with your branch's code, at lag 0 / 0.075 / 0.15. Use for any change to zombie damage, gore, flinch, Rewind, HitPredict, Mover ownership or zombie Anim, or when the user says zombies freeze, hits don't register or limbs fly badly.
---

First: `vault/lessons.md` (core) + your row of its routing table (zombies + weapons lessons, review/feel F33).

# Hit bench (tools/review/hit_bench.luau)

## 1. Own place with your code (never the 34872 serve, never the user's Studios)
1. `rojo build default.project.json -o <scratch>/code.rbxl` in your worktree.
2. `lune run tools/studio/place_merge.luau ../Outbreak-lab/Lab.rbxl <scratch>/code.rbxl ../Outbreak-lab/<Yours>.rbxl`
   (swaps ReplicatedFirst.Loader, ReplicatedStorage.Shared, ServerScriptService.Server, StarterPlayerScripts.Client into
   the map place). Re-merging over an open place: save + close_place first, then open_place again.
3. open_place on a free Studio ("Place is not open"); Edit: workspace `TestLock` = your lane, `DevMockSave` = true,
   `DevHit` = true (Combat writes workspace `HitStats` "ok= aim= far= wall= maxAgo= maxMiss="). A one-line fix later: patch the
   Edit Source by string replace and compare `#Source` with the repo file's byte count (no full re-merge).

## 2. Run (Play)
- start_stop_play; Client: `Remotes.get("Party"):FireServer("Solo","LastStop")`, wait ~26 s for the character.
  A "team down" in the log = you died before god: rejoin, set DevGod first.
- Server: `settings().Network.IncomingReplicationLag = L` (EACH way: 0.075 ~ 150 ms RTT, 0.15 ~ 350 ms measured).
- Paste the file with MODE "server" (Server), then MODE "client" (Client, timeout 60), then MODE "read" (Server).
  execute_luau `require` gives fresh module copies: time client modules off real instances (the bench times the
  damage number off the PlayerGui labels), never by requiring the module.
- Refusal path: a server-only wall in `workspace.Map.Level1.Structure` (Combat's wall ray sees only that), the client
  `:Destroy()`s its replica, a DevShot through it -> HitReject + the predicted number hides.
- Crowd no-worse: crowd_test's spawnChasers/place with a preset at your spot (12 Walker/Runner, 30 s) + server Heartbeat
  median / p95; ownership probe over the crowd (client-owned zombie-frames must be 0).

## 3. Numbers (2026-12-19, Walker hp 1e6, GAP 0.6, 20 s, 33 shots)
| | lag 0 before | lag 0 after | lag 0.075 after | lag 0.15 before | lag 0.15 after |
|---|---|---|---|---|---|
| lost / rejected | 0 / - | 0 / 0 | 0 / 0 | 0 / - | 0 / 0 |
| server ownedFrames (spells) | 174 (9) | 0 | 0 | 119 (8) | 0 |
| hitch (post-shot frames) | 64/900 | 6/752 | - | 144/717 | 4/606 |
| hitmarker / number after shot | RTT | 0 ms | 0 ms (confirm 199) | 333-366 ms | 0 ms (confirm 349) |
| walkStarts / phaseJumps | 1 / 0 | 0 / 0 | - | 9 / 0 | 2 / 0 (5 swings) |
Crowd (Lab, 12): 12/12 reached, longest still 0, watchdog 0, server step median 16.9 ms p95 18.0.

## 4. Video (one, real speed)
Scriptable camera from a BindToRenderStep at 3000 (lower priorities lose to the game camera), at the head looking at the
zombie, `Arms` unparented for the clip; the spot = the longest clear ray from you (rooms here are tight: a side camera
lands inside lockers). video_capture start -> shots -> stop; contact sheet with imageio_ffmpeg's ffmpeg (`fps=2,tile=5x4`).

## After
Lag 0, TestLock nil, DevHit nil, stop only your Play, save + close_place.
