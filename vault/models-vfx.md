# Models, VFX, animation, sound, map

## Claude Design models (all 3D comes from here)
- Brief the Claude Design project with our palette slot names as material names; ask it to build in an explicit order ("go ahead and build it now, in this order...") or it stops after copying its starter.
- Export zip → `assets/design/<Pack>/src` → serve `python -I -m http.server <port> --bind 127.0.0.1` → `tools/design/export_kit.mjs` writes GLBs + Data.lua from empty Object3D markers (name/anchor attrs).
- Import 3D (File > Import, multi-select GLBs). Modules as `.rbxmx` via Import Roblox Model (execute_luau can't fetch localhost).
- ⚠️ IMPORT_TURN: Import 3D bakes a 180° Y turn → apply `CFrame.Angles(0, math.pi, 0)`; check on an asymmetric part.
- GLB/vertex colours are sRGB (else dark). Blender kits come in at 2x → scale 0.5 once.
- Keep raw imports in ServerStorage (e.g. `Imports.<Pack>`); an edit-time builder `ServerStorage._<Name>Build` places them; run `require(X:Clone())()`.
- Decor CollisionFidelity Box; destroy empty `*_Node` holders; read part.Color back before comparing (8-bit).
- Quality bar: AI reference image first, then the model must match it. "simple shapes" / "super low quality" = rejected. ONE consistent style.
- A 2nd Claude account can run a Claude Design project in parallel.

- Custom-proportion zombies (2026-11-21): kit_to_parts emits each body group's A-pose `at`; `BuildModels.buildCustom` builds parts where the design put them + world-aligned Motor6Ds at the seams (no stretch onto a stock R15). `GROW` scales a group (boss head x1.3), `REV` forces a rebuild. Pull a kit via the project's `OmeletteService/GetFile` (POST JSON {projectId, path} -> base64 `content`); fetch to localhost is CSP-blocked; text goes into the prompt with `document.execCommand('insertText')`.
- Kit2 reviewer lessons: Neon on every boil/drip reads AI -> glow only the focal ones; Glass visor renders pale -> dark SmoothPlastic + Reflectance; no shadows on parts < 0.4.

## VFX
- Bar: LAYERS (body, detail, glow, wake of sparks/smoke/dust, light on surroundings), photographic flipbooks with size/rotation/colour variance, continuous emission, locked to moving parts, partial LightEmission for daylight. Check a zoomed crop before showing. Flat single sprites = "basic / AI looking".
- `FX` module: `FX.sound(name, at?, vol?)` (≤3 starts / 0.1 s), `FX.burst(name, at, tint?, k?)`, `FX.steady(name, parent)`, `FX.loop(name)`. Emitter presets built edit-time by `_FXBuild` into ReplicatedStorage.FXAssets.
- Claude Design VFX json → `tools/design/vfx_json_to_lua.py` → `_FXBuild` (FX.burst timelines). Nested attachments: emitters must sit on a Part/Attachment directly.
- Flipbooks: framePixel = sheet ÷ grid (1024: Grid4x4 256, Grid8x8 128). Loop+fps; OneShot freezes last frame. Black-backed sheets ok in 3D at LightEmission 1, boxes in UI → alpha copies (`tools/design/make_fx_alpha.py`). Fix additive blowout with Brightness/Rate, not LightEmission.
- Volume spawn needs emitter on a Part. Fast movers: VelocityInheritance 0.5-0.9. Kill with Rate 0 when a culler toggles Enabled.
- Perf: EmitterCuller (distance-cull emitters + lights), throttle per-hit pops (e.g. ≤1 per 0.25 s), QualityTier per platform.
- Library: VFX Studio plugin rbxm (path in resources.md) → `tools/fx/rbxm_dump.py`.

- Boss slam recipe: 22 outward dust bursts in a ring + slow skirt + grit, ForceField shock ring tween (x2), floor-coloured chunks (client physics, Gibs group), jagged crack segments fading at 5-6 s, short PointLight flash, distance-scaled camera kick. Telegraph = dark pool + 40 Neon edge segments + growing ForceField fill (a solid Neon disc looked flat). Client floor raycasts must exclude player characters.

## Animation
- Long-gun viewmodels (wall guns): the stock always hits the near plane, so first person hides everything behind the rear sight (wall chalk + HUD icon keep it); left forearm is rigid, so aim it from below-left (elbow dir (-0.35,-0.85,0.45)) or its cut end floats mid-screen; drum/peep rear sights fade on ADS; tune live with Studio attrs DevHip/DevElbow/DevLeft/DevSight. Horizontal handguard (MG): roll alone can't turn the finger row along the barrel; LEFT.<gun> takes yaw/tilt too (Ry(yaw)·Rx(tilt)·Rz(roll), live via DevYaw/DevTilt). Find the pose by an offline client search (snapshot hand parts in guard space, rotate about the hand pivot, score overlap + finger gaps + row along -Z), then check clipping vs ALL gun parts (thumb hit the bipod) and eye visibility (belt links) live. From the eye the MG guard centre sits behind the receiver + belt and a rigid wrist makes a palm-up clasp lay the sleeve flat across the screen: the pose that PASSes grips the guard's FRONT from the left with the wrist rising from below. Search the WHOLE arm (sleeve/strap/watch hit the ammo pouch), score eye visibility (ray vs gun boxes) and require the forearm's far end off-screen. Still FAILs (2026-11-23): a no-clip pose isn't a grip - the gun must sit INSIDE the palm-finger opening (check it), and with the index to the muzzle + wrist from below-left the palm faces away from the guard; transplanting the SMG foregrip relation hides the hand behind the receiver. Articulation (LEFT.<gun>.wrist/curl/thumb, #206) can't fix it either: the heat-shield cage leaves no room over the guard, a wrist from below can't put fingers under it, and an articulated palm-under clasp is <=11% visible from the eye at any hold tilt (+-8 deg). Rig fingers stand 90 deg off the palm: curl about the knuckle line. Edit-mode rebuild: clone the whole Build folder (plugin require caches GunKit/ModelKit) and require the clone's BuildModels. Reviewer: all-black guns read as blobs; give the furniture a lighter grey. Claude Design: ask for ONE gun per message (a 3-gun brief thought for 10+ min and wrote nothing, twice).
- MG left hand PASSES (2026-11-23, #209/#211-213): a vertical foregrip (GunKit) + the SMG hold, 0.03 further left (thumb off the guard). From the eye the belt/box hide the grip; the back of the glove still reads as a grip. Reload: per-gun LEFT.<gun>.magDrop puts the hand on the box's side, not its centre, and the sideways move comes back LAST (reloadLong `side` window) or the fingers cut the box. Check clipping by sampling hand points inside gun OBBs every frame: GetPartsInPart missed it (viewmodel parts don't query). Rojo stops syncing after a Studio reopen until the user accepts its dialog.
- Armoury guns (2026-11-24): Claude Design guns now go in "Outbreak 3D game asset kit" (6cfa3488, main account; the old guns project 586cfd5b is not visible there). ONE gun per message, brief points at its outbreak-kit.js PAL/tools (no pasted kit); pull with GetFile, save `assets/design/OutbreakGuns/<gun>-kit.js`, merge in `armoury-kit.js` (lifts Shell<i> sub-groups to top level) -> `Build/ArmouryKit.luau`.
- Viewmodel gates: Studio attr DevPoseU freezes any action at u (set it BEFORE the action starts); a Dev refresh resets hand articulation (re-apply per-pose hand turns); left-hand OBB point sweep at u step 0.01; DevBreech/DevLoadThumb/DevLoadCurl tune a break-action loading hand live. Pick reload poses by a scripted screen-projection search (score on-screen barrel length, both ends on screen), not by guessing angles. A WeldConstraint snapshots offsets when it goes live: anything riding a moving group (sight tip on the Coachgun barrels) needs a Weld with C0.
- R15 clips built in code (`_AnimBuild`: key poses → 30 fps Linear KeyframeSequences, KSP fallback until uploaded). Motor6D C0 rotations identity.
- Angles: x+ arm forward / waist back; y+ turn left; z+ right arm out.
- Publish: stage in a rig (not all anchored) → Animation Editor > Load > Publish as group; verify with GetKeyframeSequenceAsync.
- AnimationConstraint rigs: no Motor6D; Clone copies current Transforms; equal priorities blend.
- Weapon swaps >3000°/s: PreSimulation per-Motor6D offset decaying at 14/s.
- Long-gun stocks (2026-11-23): draw them at the hip (they leave the screen at the bottom-right corner by themselves, more with a wider FOV); hide them while aimed (they fill the bottom of the screen) and any piece inside a small box right in front of the eye (`STOCK_EYE`). A plain near-distance cull (0.2) hid most of the stock and left it cut off mid-air. Shotgun hip (0.36,-0.5,-0.72) + own sprint pose; side-saddle shells x0.85 before rigging; left IndexFinger hidden on the shotgun (`LEFT_HIDE`).

## Sound
- Licensed: Creator Store ProSoundEffects + Roblox (SFX), APMOfficial / DistrokidOfficial (music). Query the toolbox API with `tools/fx/sfx.py` / `music.py` (cheaper than MCP search).
- PlaybackLoudness ignores Volume/SoundGroup: measure at group vol 0, normalise per id (raw peaks vary 46x).
- Variant folders + `Wobble` attr = random pitch. Every Sound in SFX or Music SoundGroup. Empty `StarterPlayerScripts.RbxCharacterSounds` mutes default sounds.

## Map, lighting, perf
- Terrain: SURFACE_LIFT 2; Read/WriteVoxels (FillBlock can silently fill one block).
- Lighting: tune per map; start from ClockTime 13.6, Brightness 2.5, Exposure −0.05, Bloom 0.3/24/2.0; user called heavy lighting "toned down" later — keep it restrained. Neon > 0.75 value → 60% RGB.
- Lights parented inside the Camera (viewmodel) light nothing: put them on invisible Workspace parts that follow the camera (`Combat/ViewLight`: key 2/4 warm at cam (0.35,-0.1,0.15), rim 1.2/4 cool at (-0.6,0.3,1)). Viewmodel copies: Metal → SmoothPlastic (Metal renders black at night) and colours ×1.3. Muzzle flash the same way: `ViewLight.flash(cf)`, Range 10, Brightness 3, warm, on while the flash shows (~0.045 s).
- Invisible walls = Hull collision → PreciseConvexDecomposition. No CSG on big scenery.
- Streaming: hubs/sky/distant bits `Persistent`.
- Profile p95/p99/worst frame. Decor lights ~1 in 7, delete don't disable.
- No Import 3D/upload needed for primitive kits: brief Claude Design for Box/Cylinder/Sphere only with palette-slot material names, pull the file through the project's GetFile API (JSON), then `tools/design/kit_to_parts.mjs` → `src/server/Build/ModelKit.luau` → run `Build/BuildModels` in Studio (Edit).
- Zombie models = R15 Motor6D rig with invisible body parts (hitboxes) + kit parts welded on, fitted per body part, so default R15 anims and gore still work.
- Drop pickups (2026-11-21): hand-authored primitive kits in `Build/BuildDrops` (boost canister + glowing stat emblem front/back, 7 power-up shapes), Neon `Glow` parts + PointLight + sparkles, ~1.3 studs. Claude Design skipped (limit near; tiny glowing pickups read fine as primitives). Light colours (bone/white) blow out under shop tubes: keep them ≤ ~190.
- Raycasts obey collision groups (RaycastParams.CollisionGroup, default "Default"): a body in a group that doesn't collide with Default is invisible to player shots. Player casts use group `Shot`. Test hits through the real client cast (tools/tests/hit_matrix.luau), never by firing the remote with a hand-picked part.
- Gun sound = layers, not one clip (r6): crack (3-4 takes, Sfx rotates + never repeats, pitch ±5%, vol ±10%) + a mech/body layer + an indoor/outdoor tail picked by zone (throttled 0.22 s so the MG doesn't stack tails).
- Night ambience: a quiet bed (crickets + wind, room tone indoors) + SPARSE one-shots (owl/crow 40-90 s, dog/alarm/creak minutes apart). Listen to every bed clip whole: PSE "Crickets Night 3" had birds in it.
- Power moment: key it on the lever's own event (PowerLeverAt), not on Power; lights cascade zone by zone from the panel over ~2.4 s; neon strikes with failed flickers first.
- Flicker reads real only when irregular: long random gaps (3 + r²·22 s) broken by stutter/dropout/dim-wobble bursts, each with a buzz at the fixture. FX_* fires wobble continuously and ignore Power.
- Fire detection by name misses Lane A's car fires (FX_semi, FX_wreck0): an FX_ part holding a light + emitters is a fire; emitters alone = smoke.
- Wall-buy boards: probe the clear wall with LATERAL rays along the face (depth probes start inside perpendicular walls and miss them), slide the board into the clear span, shrink only if needed, sit it 0.045 off the wall.
