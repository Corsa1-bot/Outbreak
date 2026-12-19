---
name: dawn-vfx
description: Make a DAWN visual effect the methodical way - timeline (anticipation/build/climax/release/linger), layer stack, library vs generated textures, Blender VFX meshes with ForceField, lightning arcs, room lights, sound/camera sync, culling, then numbers + phase captures and review. Use for any new or reworked effect (machine, ability, boss attack, pickup, reveal, weather), or when the user says an effect looks basic.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# DAWN VFX recipe (World/VaultCellFX is the worked example)

Read first: vault/lessons/vfx.md, models-vfx.md "## VFX", review/vfx.md.

## 1. Design on paper (before any code)
- Timeline in seconds: anticipation -> build -> climax -> release -> linger. Write which layers run in each and how
  intensity grows (k = w^1.6). The climax has the most elements; the release is short.
- Layer stack per phase: core / body / glow / secondary / atmosphere / light on the room / sound / camera.
- Pick the room-scale beats: lamps dim + tint, stutter -> strobe, alarm, beacon, surge on release.
- Element colour = a parameter: grey textures, tinted in code.
- Variants (elements, rarities): one shared base + a THEME table per variant (World/VaultCellThemes): look (body /
  core colour, VertexColor gain, coil / seam / floor textures, lamp tint), room(lamp fn), begin (own living layers ->
  f.own, destroyed on stop), work (secondary bursts), converge, blast, sounds. Shared emitters: snapshot defaults at
  setup, reset + apply the theme each begin. Burst templates built ONCE per theme (Fx.burst pools per template).

## 1b. Depth + layers: ESSENTIAL, every effect (user 2026-12-14, the box beam: "too square", "depth and layers are ESSENTIAL")
An effect that is one flat beam / one emitter / one hard-edged card fails, however good its colour. Before any code,
write its layer stack and build every one of these:
- **Volume, not a card.** No single flat ribbon or square sprite: 3+ beams crossed around the axis (0/60/120 deg) or
  FaceCamera, soft textures with FEATHERED sides (bright centre -> transparent edges; generate one if the library has
  none), width tapering along the length. Look at it from the side, from above and at 45 deg: it must read round.
- **Layers inside out, fading into each other:** core (brightest, thinnest) -> inner glow -> body (wider, fainter,
  moving) -> outer haze (widest, faintest, slowest) -> particles living in the volume (motes, wisps, embers). Each
  layer's Transparency sequence overlaps the next: no visible step between layers, brightness falls off smoothly from
  the core out and from the source along the length (soft end, never a hard cut-off).
- **Motion with parallax:** layers move at different speeds (scroll, drift, rise), plus a slow breathing pulse
  (2-3 s) and a faint core shimmer. Still on purpose only (window/lamp light shafts: TextureSpeed 0).
- **Rooted in its source, no gap, no poke-through:** the effect starts INSIDE the mouth it comes from and a glow hides
  the join (an additive light pool / flare at the opening + a light inside lighting the source's walls + a short
  spill emitter). Never floating above it, never drawn through the prop's body. Prove it with a close capture at the
  join and a side-on capture at eye height.
- **Light on the world:** a PointLight / SurfaceLight in the effect's colour on the nearby surfaces, so it sits in
  the scene instead of on top of it.
Capture far + close (the join) for the screenshot-first check; the reviewer judges with review/vfx.md's depth line.

## 2. Assets
- Library first (lessons/vfx.md ids, the VFX Studio plugin rbxm via tools/fx/rbxm_dump.py).
- Missing texture: generate it (tools/fx/vault_tex.py pattern: tileable, grey on black), look at it, copy into the
  served folder and `upload_image` 2 at a time (http://localhost:8777/<file>). Record ids in assets/ids.md.
- Missing shape (coil, ring, slash, cone): Blender from code (tools/fx/vault_meshes.py pattern):
  `"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python <script> -- <approved folder>/<name>.glb`,
  `open_cloud_invoke` POST /assets/v1/assets (assetType Model, group 64639297, file contentType model/gltf-binary),
  poll the operation, then on the Server `InsertService:LoadAsset(id)` -> each MeshPart's MeshId + MeshSize.
  Use as Part (ForceField material) + SpecialMesh FileMesh, Scale = wanted / MeshSize.

## 3. Build
- One client module per effect: `setup` (persistent pieces, hidden), `begin(col)` (per use: kit, grab room lights),
  `work(w, left, dt, now, elapsed)` per frame, `blast`, `after(dt, now, focus)`, `stop` (restore lights, hide all),
  `release` (destroy), `active` (camera within the cull distance). Everything in the prop's own space off one CFrame.
- Drive it from replicated attrs (State + StartAt server time), so late joiners land on the right frame.
- Arcs: FX/Lightning.bolt + its kit; one lamp at a time; throttle zaps.
- Each independently-timed layer is its own emitter / beam / part; ZOffset to order beams (core above halo).

## 4. Check, then review
- Compile: `~/.tools/bin/lune.exe run tools/anim/luaucheck.luau <files>`.
- Studio (skill dawn-studio-test): drive it with the Dev hook, log numbers per phase (particles, lights, the room
  lights before/after, ClientFX count before/after), then captures at each phase key time from StartAt.
- Show the user ONE phase capture before polishing the rest (screenshot-first rule).
- Variants: capture each at the climax from the same camera (review V9).
- Check budget (user 2026-12-12, the fountain took ~40 min of rounds): one effect = ONE quick capture + fixes, then the user checks it; no playtest-reviewer unless it is a big multi-area effect pass.

## Boss abilities (worked example: Map 2 bosses, assets/design/Map2Bosses/abilities.md)
- Server: `src/server/Zombie/Bosses/<Module>.luau` returns `new(ctx)` -> hooks `tick(t)`, `target(t)` (prey override),
  `pick(t, player, target, dist)` (start an ability; return true = it took the turn), `speed()` (chase mult), `died()`.
  ctx = model/root/hum/cfg + act/play/fire/face/leap/hurtAround/slamSpot/busy/enraged/enrage. Config kind:
  `Module = "<Name>"`, `ModelKey` (real model, else `Stand` placeholder rig x `Scale`), `Light`, `Step`, `Music`, `Growl`.
  Long abilities guard on Destroying + GameState (a world attr like Blackout must never stick).
- Events: `fire({ kind = "<Module>.<Event>", boss = model, at = now() + windUp, ... })`; client Boss/init routes them to
  `Boss/<Module>.<Event>(e)`, plus `track / untrack / dead / start` and `impact(e)` for his Slam / Smash.
- Client kit: `Boss/Kit` (timeline, flash <=3.2/18, floorRing / airRing, sparks, chunks, fov (FirstPerson.bossFov),
  grade, edges, emitter) + `Boss/Room` (grab lights in a radius, drive per lamp, ref-counted release restores them;
  never drop entries from h.lights, mark and skip instead, or the count never balances).
- Each ability: write the 5-stage table first (abilities.md), then one handler per stage; the warning (anticipation)
  is a floor graphic + a light beat + a rising sound, readable 1+ s before damage.
- Real model extras (BuildModels LAYERS / PROP_PARENT): the extra group is a direct child BasePart (`model:FindFirstChild("Gurney")`,
  not recursive: its Motor6D has the same name), markers are Attachments (GurneyRam, SyringeThrow, IVBag, KeyTip),
  Layer = "Coat" parts are torn off server-side (Warden tearLayer). Code every extra with a stand-in fallback.
- Boss props are NEVER welded on while he walks (user 2026-12-13, the Orderly's gurney: "dont like how this part is
  attached"): take the group off at spawn as a template; for the attack clone it onto a Motor6D off his root named in
  BossPose JOINTS and key it in the clip next to the arms (root space; the driver picks up motors added later); at the
  release fire `{ from = CFrame, at = now(), ... }` with NO instance in it (an instance ref waits for replication: the
  flight started ~0.4 s late) and drop the server copy 0.1 s later; each client clones the held copy (else the
  ReplicatedStorage template), hides the held one, draws it on a shared path function (BossPose.thrown) while the
  server hit-tests the same path; break it into local scraps. A clone with WeldConstraints: PARENT IT FIRST, then set
  its CFrame (moved outside the workspace, its parts stay behind and the welds lock the gap = an invisible prop).
- The hold before the release (user 2026-12-13: the Orderly throw "terrible and too fast"): >= 2 s of eased beats with
  the weight in the hips, the prop keyed by its GRIP (a `<Prop>Bar` key: get() turns it into the joint, so the hands'
  path is what eases) and the arms solved onto the grip each frame (BossPose armIK); release key = Config WindUp.
  Numbers first with a lune bench (tools/anim/boss_throw_bench.luau: rig C0/C1 pasted from the model; hand-to-grip, feet vs floor, prop vs torso/head
  boxes per 0.05 s), then a client bench: clone the model, drive `BossPose.driver` with AnimAt held at `_G.T` from a
  RenderStep, Scriptable camera, stills per key, then run `_G.T` 0 -> end once under video_capture (contact sheet:
  python `imageio_ffmpeg.get_ffmpeg_exe()` tile=6x4).
- Stills through the command bar: a module you `require` there is a SEPARATE copy (its own ClientFX folder, its threads
  die with the command) - to drive the real handler, FireAllClients the event from the Server context with a stand-in
  Model (ModelKey attr + root) as `boss`.
- Test through the REAL server event (Dev spawn), never only a direct module call. Stills: workspace attr
  `DevFxFreeze = N` (Studio, client-side) holds every Kit.timeline AND the boss's BossPose clip at N s; clear it after. It never holds a
  death: model attr DeadAt (set on Died) makes BossPose.driver play Death whatever Anim says (play() is locked after it).
  Raise N step by step in one run for the wind-up keys (the pose jumps, the timelines carry on); unfreeze ~3 s between
  runs. Clean stills on the real model: workspace `Frozen` (AI still, root anchored), PivotTo him, set Anim + AnimAt,
  FireAllClients the boss's events from the Server VM; the same script at real speed under video_capture = the video.
- Keyed hands / held weapon (worked example the Warden, Shared/Modules/BossPose): channels `HandL` (left fist target,
  root space), `IKL` (weight), `Club` (euler + pos of the prop's grip frame), `ClubW`; get() returns them as `_handL` /
  `_club`, `BossPose.solve` puts both arms on them (2-pass IK: fist error ~0.3) and turns the prop's own Motor6D (add
  its name to JOINTS). A whirled prop runs on a shared path (BossPose.hookRing / hookAt) the server uses for its release
  point + hit test. Bench: `lune run tools/anim/warden_bench.luau src/shared/Modules/BossPose.luau <Clip> [t...]`
  (fists, club tip, feet, ring vs head/torso, `top`); `ROOF=1` = a 14-stud room: overhead keys compress (ROOF_HAND /
  ROOF_CLUB), `top` must stay < 14 (lessons zombies.md).
- Stills AFTER an event (impact, mid-crack; DevFxFreeze can't: it clamps the earlier wind-up timeline + the pose back):
  fire the real events from the Server VM (warn, wait WindUp, the hit), and in the Client VM hook the Boss remote's
  OnClientEvent; `delay` s after the hit set workspace `DevFxHold = true` (Kit.timeline pauses in place), every
  ParticleEmitter.TimeScale = 0, anchor loose ClientFX parts, and `DevFxFreeze = now - boss.AnimAt` (holds the pose
  there; younger timelines are under it). Unpause = clear both + TimeScale 1. Pick a camera between pillars: one inside
  a pillar renders black. Numbers in the same run: sample ClientFX parts (Y > -400: pools park at -500) / lights /
  emitters / beams + the lamp brightness sum at each phase via task.delay, and 6 s after the hit = the baseline.
- A charge on a held prop (worked example Boss/WardenQuake charge, user 2026-12-14 "Bright, and push it more"): the
  head is a 5-layer volume on the tip attachment (flare core, SMOKE inner, SMOKE halo 10-15 studs, slow-turning flare
  star, wisps haze) sized by a `swell` from the charge k; arcs pooled (<= 5) and 30% of them leap to the floor (spark +
  small flash where they land), the belt keys, or hanging pebbles; embers on a turning Cylinder host (LockedToPart =
  a spiral); dust + grit off a wide Cylinder host, ShapeInOut Inward; the room in BEATS (n gulps over the build at
  phase = n * u^1.5: every lamp drops together, the club light + heat ring flare, a floor ring per beat, capped 0.1 s).
- A hit the player dodges by jumping/stepping: judge on the server with a grace for the late body (Warden quake: each
  front judges a player once, airborne within Grace + 2x ping = dodged), and log HIT / JUMPED / MISSED lines so the
  quick check reads numbers. A shootable part of an attack (the Warden's chain): a Model tagged Shootable (Health,
  MaxHealth, MaxHit = 1 / hits, Armed) around a Ghost-group CanQuery box in workspace.BossProps; Shootables.damage sets
  attr HitAt so the client sparks where it was hit.

## Boss presence (every boss: walk, move, act, aura; Boss/Presence + Config/BossFX, user 2026-12-19)
- New boss kind = ONE Config/BossFX row (theme, hue / core / eye / charge, weight, mark, breath, wet, coat), keyed by KIND
  (Map 3 kinds wear stand-in rigs: find parts by role - Head, UpperTorso, *Hand, *Eye*, Layer "Coat" - never by mesh).
  A new look = a new THEMES entry in Presence (aura / step / enter / release), not a recolour of an old one.
- Layers: footfall = Presence.step from BossPose.driver's onStep (Boss/init keeps the step sounds + Weather.step; a kind
  with no row keeps the old puff + kick); actions = the AnimAt attr + the server's hit time (Config WindUp,
  BossPose.sweepInfo, Pose.*Release) - read only, never change timing, nothing on the floor before the hit.
- Size every effect by body height (GetExtentsSize.Y / 6, clamp 0.8-2.4), not GetScale. Pale floors: darken the dust.
  Gather colour = row.charge when hue saturation < 0.3. No rim light (no visible change). Marks: crack = Kit.crackDecal
  (one fitted decal, also Impacts.cracks), stain = acid_pool_a; only where 4 rays find level floor; capped; off in perf mode.
  Every aura needs a STEADY layer that shows in a random dark-room still; Poisson arcs / glints ride on top.
- Test in your OWN rojo-built place (stub rig + material strips + a dark box room): S.spawn / S.walk / S.dark helpers
  (server ModuleScript) + a client cap module (fixed camera, HUD off, freeze at an anim time). Freeze = DevFxHold +
  TimeScale 0.01 on EVERY workspace.ClientFX copy. Numbers: client workspace attr DevPresence (loop ms + per boss
  emitters / alive / lights) - one run spawning all kinds, kill each, read the console for [Presence] warnings.

## Flying props (worked example: Last Stop evac heli, Services/EvacHeli + World/EvacHeli + Modules/HeliPath)
- Research the real thing first (assets/design/<Prop>/research.md): what it looks / sounds like, how game VFX fake it.
- Server builds the anchored, no-collide model (ModelStreamingMode Persistent, attr Parts = count) and pivots it only
  at stage keys; stage + T0 + the end CFrame as attrs; ONE shared pose(t) both sides use (offline Lune bench: speed,
  pitch, jumps per 0.1 s). Client: BulkMoveTo the body off precomputed offsets, moving groups by their anchored Pivot.
- Prompts / ground parts live OUTSIDE the model. Bench the stages through a Dev hook (DevHeli call | ladder | board).

## Looping ambient prop effects (fountain, fire, steam; worked example World/Fountain)
- No timeline: one persistent build per map, found by model name (gate on Level1 attr Map, re-find after a rebuild).
- Measure the prop first: Edit execute_luau, `AssetService:CreateEditableMeshAsync(Content.fromUri(MeshId))`, scale
  verts by Size / raw extent (guard flat meshes: extent 0 -> NaN), bucket by height -> radius = lips, rims, floor.
  Store them as offsets from the model pivot so a rebuild that keeps the prop keeps the effect on it.
- Cull in tiers on a 0.25 s tick: per-frame work (texture scroll) < 80, particles < 90, beams < 160; rates x
  Quality.scale(); the Particles setting turns particles off. A positional loop: Sfx.loop on a part +
  RollOffMode InverseTapered (silent at Config Far), started/stopped with hysteresis (55 / 65).
- Numbers: a tools/review/<effect>_check.luau harness (camera sweep -> counts per distance), then eye-height
  captures at ~6 and ~20 studs.

## Map ambience layer (fog, particles, backdrop, sound bed; worked example Blackwell: World/Mist + Look + Ambience + Backdrop)
- Mood first: ask what the map's air is (Blackwell = abandoned + dusty, Last Stop = burning night) and pick layers for it;
  never copy another map's particles. One STYLE entry per map in World/Mist (config name + knobs), gated on Level1 attr
  Map; the other map must stay byte-identical (diff its code path; Play check Atmosphere, emitter count, panels).
- Data: a generator (maps/<Map>/<x>_atmos.py) from the plan + a READ-ONLY place dump (lamps, spawns) -> Config/<Map>Mist
  (tiles, ground, forest ring, spawns, lamps, windows with inward normal + floor y, ceilings, roofs, backdrop shape).
- Air: Look.MAPS.<Map> EFFECTS + AIR {indoor, outdoor} (Density, Haze, Color, Decay tweened on the indoor flip) + GRADE
  per zone; keep pilot zones (Warden office) on their own grade; skip colour tweens while Boss/Weather owns Lighting.
- Indoor dust: TEX.mist through flip() at ~0.1 studs in 4 boxes round the camera with a clear column; moon shafts from
  moon-side windows (inward . moon > 0.25), ray/floor-capped, TEX.shaft Transparency ~0 at the top, Brightness ~6;
  ceiling sift every 7-16 s off to one side. Outside: dark grey specks (not white: snow), sheets transparency ~0.8.
- Budget: outdoor layers capped indoors (indoorCap) and off underground; distance culls; Particles setting off = none.
  Numbers per view: enabled emitters + Rate x avg Lifetime (Blackwell: hall ~1.4k, drive ~3k, Sub-B ~1.4k).
- Backdrop: painted strip (tools/fx/make_backdrop*.py, 2048x512 -> two 1024 halves), panels ~40 studs (ImageRect
  slices), far ground strips under it; check every joint from 2 sides for mist-sort seams.
- Sound bed: per-map loops + sparse one-shots table (Ambience), indoor/outdoor cross-fade on Look.inside, EQ muffle
  for sounds from inside the building; envelope-check every take (dawn-sound-pick).
- Event dust (FX/DustPuff): `DustPuff.at(pos, normal, "small"|"medium"|"large")` (cloud + lingering specks, map colour,
  Particles setting + 90-stud cull, pooled), `DustPuff.inward(pos)` for a spot in a wall (1 stud toward the camera),
  `DustPuff.sift(pos)` = plaster off the ceiling over a slam (3 up-rays <= 30). Hooks: BarrierSounds (board torn off),
  BuySounds (door / debris opened, at the Structure model's foot), AsylumFX vent drop, boss slams (Impacts, Orderly.Land,
  Patient.Pounce, Warden.Slam). One check: fire the hook 5x ~1 s apart from the Server (Plank FireAllClients) and
  capture during it (a single burst is gone by the time screen_capture lands).
- Sky: per-map Look.MAPS.<Map>.SKY props on the place's Sky (MoonTextureId, MoonAngularSize, StarCount); our moon
  texture from tools/fx/moon_tex.py (upload_image off a local http.server). The moon direction comes from ClockTime:
  change it only with World/Mist's shafts in mind. Capture from the lawn looking along GetMoonDirection (flattened).

## Rarity reveals on a prop (worked example: the mystery box, World/BoxFX + World/BoxThemes)
- The prop keeps ONE identity layer that is always on and readable from across the map (the box: a 90-stud beam =
  core / body / halo / slow energy flow, LightInfluence 0, a ~5 s breathing pulse, motes rising in it) + a near layer
  culled by distance (floor pool of flat soft blobs, embers, seam light, a quiet loop with on/off hysteresis 24 / 30).
  The Particles setting turns the ambient emitters off, never the identity beam.
- Use = anticipation (lid rattle 0.22 s) -> kick (back-out ease past the stop + light burst, dust, sparks, motes up the
  beam) -> build (k = w^1.6 drives light, seams, embers, motes, beam, lamp tint; every swap = a light dip + flicker) ->
  a tier's charged pause (light drawn in, converge motes off a sphere surface Inward, lamps dim, riser, tremble) timed
  to end exactly on the server's roll time -> the tier's climax -> linger (Highlight Occluded in Fx.highlights, motes,
  circling trails, beam held in the hue until taken).
- Tiers = data rows on one base (BoxThemes): col, pause, flash / erupt / hold, light, burst counts, ribbons / climb /
  orbit, ring / air / dust / sparks / chunks, shake { me, near, reach }, fov, grade, room { dim, surge, tint, keep },
  glow, the gun's own move (spin / lift), sounds + a charge riser. Burst templates built once per tier.
- Shake is per player (the buyer heavy, others light within reach); everything else is seen by everyone near.
- Room beats reuse Boss/Room (grab within ~26 studs only while open + near, ref-counted release) and Boss/Kit
  (flash, floorRing, airRing, sparks, chunks, fov, grade, timeline): no new light beyond the prop's own + one flash.
- Test: `DevBench = "Box:<Gun>"` (+ TestLock; Solo match, god, frozen, in front of the live box) or Server
  `workspace:SetAttribute("DevBoxRoll", "<GunKey>" | "Crow")` = the real roll path with a forced result (result in
  DevBoxResult). Captures: the reveal lands RollTime (4.2 s) after the roll; capture each tier at +0.15 s from the
  same camera (review V9 / V35). Freeze rig: tools/review/box_cam.luau (holds mid-spin, the gun cycle and live bolts; frame probe).
