---
name: dawn-boss-anim
description: Make or rework a DAWN boss animation (BossPose clips - walk/run, smash, sweep, slam/leap, roar, hit, stun, charge, breach, death - or a new boss's style) so it reads heavy and alive, never rigid or mirror-identical - measure first with the lune bench on every boss's own rig, spline keys + per-boss style, planted-feet knees, server hit timing kept, then one Play hit check and a real-speed video per boss. Use for any boss pose / clip / style change or when the user says a boss moves stiffly, identically or "squats". Also the boss mesh pass (worked meshes from a kit: boss_meshes, upload, BossMeshKit, rig re-extract, section 4b).
---

First: `vault/lessons.md` (core) + the "Zombies, bosses" row (lessons/zombies.md "Bosses", review/anim.md E32-E36).

# DAWN boss animation recipe

Code: `src/shared/Modules/BossPose.luau` (server + client; the driver reads model attrs Anim / AnimAt / Running / DeadAt / BossKind / ModelKey).
Hands off unless asked: Hook, Haul, Recall, Throw (gurney), Quake, Spit/Slash/Summon/Howl, Lunge (other owners).

## 1. Measure before you touch it (offline, no Studio)
```
lune run tools/anim/boss_anim.luau src/shared/Modules/BossPose.luau metrics <Kind> Smash Slam Move Run Death
lune run tools/anim/boss_anim.luau <BossPose> knee <Kind> Move 0 2        # per frame: kneeL/kneeR | pelvis y
lune run tools/anim/boss_anim.luau <BossPose> dump <Kind> Smash out.json  # + tools/anim/boss_strip.py for stick strips
```
- Kinds: Behemoth, Boulder, Bloat, Abom (Last Stop), Orderly, HeadDoctor, Patient, Warden (Map 2). Every kind runs on its
  OWN model's joints (`tools/anim/boss_rigs.luau`, extracted from Blackwell ReplicatedStorage.Models.Zombies; re-extract
  when a model changes). Never judge one boss on another's rig.
- Save `git show origin/main:src/shared/Modules/BossPose.luau` to the scratchpad = the BEFORE numbers.
- Targets: stops <= 2 (moments every joint is still at once), lock <= 1/14 (joints easing in lockstep with the hips),
  asym > 0 and twist > 0 (sides differ, the body turns into it), walk knee maxW ~<= 1100 deg/s, stance knee 0-5 deg.

## 2. Build the clip
- `spline({ hit = <server s>, feet = true, { t, pose, stop? }, ... })`: monotone cubic per channel; poses are offsets on
  BASE + REWORK_BASE + the style's posture. Keys: anticipation (opposite way first), the move, a settle/overshoot, recovery.
- Overlap is automatic (LAG per joint x style.lag; wrists trail the shoulders' swing). Don't add the same lag by hand.
- Legs are IK on planted feet: key `FootL/FootR = { x, y, z, pitch }` (studs, deg) and `Air = { l, r }` (1 = off the
  floor); the pelvis (Root y) height IS the knee bend. Near-straight rest legs: 0.1 stud of drop = ~35 deg of knee.
  Heavy = the pelvis shifts and rolls over the planted foot, not a lower crouch.
- Hit timing: the visual hit must land on the server's (Config WindUp / Pose.Length). Never change the server's waits.
  Smash: fists reach the floor 0.83-0.89 (WindUp 0.85). Slam: take-off 0.6, lands 1.45 (the root rides the server arc).
- Death keeps `noMass = true` and the #640 DeadAt drop (the driver sinks own models taller than 5.25 so the hips land).

## 2b. Sweep (melee past round 5) and held props
- Map 1: the Boulder keeps jump-smash; the Swell + Hollow sweeps are customised per boss via `BossPose.sweepInfo(kind)` (own clip, length, window, cue times) + Config `Sweep.Look` (colours, sounds, Extra bile/void), Hollow `Sweep.Lunge`. A new sweeper = a SWEEPS row + clip + Look, benched with `sweep_bench.luau`.
- SWEEP clip (1.6 s): wind-up back, foot plant 0.64, free arm dead ahead 0.8, follow-through; `sweepLeft` (Warden: club in
  the right hand) or `mirror` swings the left arm; `sweepLow` drops small/hunched rigs. Server: Boss.luau `sweep()` tests
  the arm segment swept frame to frame vs the player's feet-head line inside BossPose.SweepWindow (shares the clip's
  frames via BossPose.sweepArm). Config per kind: `Slam = { On = false }, Sweep = { On = true, Range }`.
- `lune run tools/anim/sweep_bench.luau sweep <Kind>`: tip height / yaw / reach per frame (lowest tip 2.4-4, crosses
  ahead ~0.8). `... iv` = IV stand clearance over every clip (0 touching); `ivdbg <clip> <t>` for one frame.
- A prop held in a fist is solved per frame (BossPose.ivSolve, client driver), never a rigid weld; Studio overlap checks
  need CanQuery on the clone's parts and a control that really reports a hit.
- Map 3 (2026-12-19): a held weapon (baton, prod, cable club) sweeps with the FREE arm (`sweepLeft`, sweepLow follows
  the sweeping side; negative sweepLow lifts a long arm out of the floor). Props vs body + floor offline:
  `lune run tools/anim/prop_bench.luau src/shared/Modules/BossPose.luau <Kind> [clip] [step]` (PROPS / CLIPS tables at its
  top; add a new boss's held parts there) = 0 bad frames on every clip, then one Play scan (review E38). A clash = fix the
  POSE, not the part: a STYLE `holds = { {clip, in0, in1, out0, out1, {RightElbow = {40,0,0}} or {Club = {rx,ry,rz,x,y,z}}} }`
  window adds an offset with smooth in/out (positive elbow x = flex; negative bends it backwards). A club
  frame comes from the kit's KeyGrip/KeyTip/KeyBit markers (`BossPose.clubOf`); keep a tail behind the fist short (the
  overhead raise drives it into the head). A new rig: extract its Motor6Ds into `boss_rigs.luau` (execute_luau over a
  `Build.preview` model) + its SPEED row in boss_anim + its sweeping arm sizes in sweep_bench.

## 3. Per-boss style (STYLE table)
mass (pelvis depth), recover (stays down after the hit), lag (overlap), bend (x forward waist bend so the fists meet the
floor on this rig: measured in Play), posture, gait (cycle, stance, lift, roll, shift, lean, arm swing...), idle, twitch,
mirror (lead with the left). One personality per boss: Orderly lurching pusher, Head Doctor upright stalker, Patient
twitchy limp (mirrored), Warden slow armoured authority; Behemoth lumbering brute, Boulder stiff wide crusted, Bloat
waddle, Abom low forward predator.

## 4. Studio (one Play, TestLock held, never save the place)
1. Merge your branch onto Outbreak-studio (never reset it; tell the lead), take TestLock, grep a new line in the Edit
   Source of ReplicatedStorage.Shared.Modules.BossPose.
2. Start Play, paste `tools/anim/boss_video_bench.luau` into execute_luau (Client). It stages the boss on a lit floor at
   y 3000 (player attr Showroom stops the menu camera; the HUD is hidden).
3. `_G.BB.hitcheck()` = the hit check for all four Map 2 bosses (smash fist floor time, slam landing).
4. Per boss: `_G.BB.spawn(kind, key, -26)`, video_capture start, `_G.BB.timeline()` (walk, smash, leap), stop; optional
   `_G.BB.extras()` (roar, hit, charge run, stun, breach, death). Copy the mp4 from the returned path to
   `screens/bossanim/video/` (untracked).
5. Before/after: record the BEFORE with origin/main in Studio first, then side by side with the imageio ffmpeg:
   `ffmpeg -ss <b> -t 10 -i before.mp4 -ss <a> -t 10 -i after.mp4 -filter_complex "[0:v]fps=30,crop=900:736:134:0,...[a];[1:v]...[b];[a][b]hstack"`
   (trim each to its first walking frame; drawtext fontfile=C\\:/Windows/Fonts/arialbd.ttf for the labels).
6. Contact sheets to judge it yourself: `ffmpeg -i x.mp4 -vf "fps=3,crop=...,scale=300:-1,tile=8x4" -frames:v 1 sheet.jpg`.
7. `_G.BB.stop()`, stop the Play you started, clear TestLock (leave TestNext for the next agent).

## 4b. Mesh pass (worked meshes on a new/redesigned boss kit; Map 3 2026-12-19)
1. Kit -> rows: `sh tools/design/lab_boss_kit.sh`, `lune run tools/design/lab_source.luau boss` (source/joints.txt).
2. `tools/design/boss_meshes.py`: add the model to ARM_IN (pulls wide arms in; hit boxes follow), keep-lists for every
   name an ability/Presence looks up (LAB_KEEP; Neon + prop groups stay by themselves), Lab slots -> LAB_KIND. Run it:
   <=40k tris a boss, <=20k a mesh. Over: LAB_CELL (bigger cells), lite lathe, fewer small kit pieces.
3. Look offline first: `boss_poses.luau` KIND + `boss_view.py` MODELS, then
   `blender -b --factory-startup --python tools/design/boss_view.py -- <abs.png> both|new <Models> Rest|Walk <yaw>`.
4. `MESH=BossMesh python tools/design/zombie_glb.py glb <approved remodel folder>/<x>.glb <Model>` (one GLB per boss,
   only new shapes), Open Cloud upload via open_cloud_invoke from a CLOUD-place Studio (a local file has no asset scope),
   poll the operation. Own place: LoadAsset each id, MeshParts' MeshId -> "name number" lines, PostAsync them to a
   dual-stack (`::`, V6ONLY 0) one-shot python relay on a free port (Studio's "localhost" may hit someone's IPv6 server)
   -> `zombie_glb.py learn ids.txt` -> `zombie_glb.py kit` (BossMeshKit). Ids in assets/ids.md.
5. `place_merge.luau` your code into a copy of the boss place, bake from a Build clone, re-extract the rigs
   (armIn moved the shoulders) into `boss_rigs.luau`, prop_bench 0 (an armIn change can shift a clip: fix the kit).
6. Play: DevSpawn each boss, check names on the client model, DevShot hits (other bosses block shots: move them off),
   lineup = baked clones on a slab with a RenderStepped camera (live bosses get pulled back by the watchdog).

## 5. Ship
luaucheck BossPose, lessons/review lines + log, `python tools/vault/size.py`, merge origin/main, PR (lanes never merge).
