# Lessons: VFX (effects, emitters, beams, VFX lights). Older rules: models-vfx.md "## VFX". Steps: skill dawn-vfx.

## Method (every effect)
- Write the timeline first: anticipation -> build -> climax -> release -> linger, seconds + layers per phase. Climax = most elements + highest contrast; release short (< 1 s), no long tail.
- Intensity on an ease-in curve (k = w^1.5-2): tension keeps rising, never plateaus. Pure-white flash only on the hit frame / first 25 % of a particle's life; bodies stay mid value.
- Layer stack per moment, each its own emitter / beam / part so it times on its own: core (thin, hot, near white), body (element colour), glow (wide soft additive), secondary (arcs, swirls, sparks), atmosphere (fog, smoke, motes, low contrast), light on the surroundings, sound, camera.
- One hue family per effect: white core -> saturated element -> darker edge. Grey textures tinted in code: one texture serves every element.
- A big moment moves the ROOM, not just the prop: dim + tint the room's lamps, stutter -> strobe toward the climax, surge then settle. Cache each light's Brightness/Color/Range at the start, restore on stop (World/VaultCellFX grabLights/restoreLights).
- Build-up cues stack: alarm for the last ~3 s, hum/field PlaybackSpeed rising with k, camera tremble only near (< 18 studs, <= ~0.7 deg), a final converge on the focal point just before the release.
- An effect with variants (elements, rarities, teams) gets a THEME per variant, not just a recolour: its own texture pattern, secondary layer, atmosphere, room-light behaviour, release + sounds on one shared base (user 2026-12-07: Electric volts spark out, Ice chills flood the floor; World/VaultCellThemes).
- A theme's room tint must beat the warm base lamps: lerp >= 0.8 toward a deep hue (0.55 to a pale cyan read as grey), on the release surge too; an effect PointLight near walls (range 12) floods the room in its colour, keep it <= ~6. Cold vapour LightInfluence <= 0.15 or warm lamps turn it beige.
- Room alarm on a machine run = ONE red rotating beacon (back wall, WALL-MOUNTED: base flat on a plate, dome into the room, light spinning round the wall normal; an upright beacon on a shelf read as "straight up", user 2026-12-07) + every lamp flickering + one klaxon blast at the end; 4 wall beacons + a looping klaxon was "too much" (user 2026-12-07).
- Releases run their own course after the blast (theme after()): Electric room discharge 1.1 s, Ice mist explosion + floor mist 3.5 s, Fire ring of fire rolling out ~3 s.

## Textures + meshes
- Grey-on-black textures for additive (LightEmission 1) beams / particles and ForceField patterns. Generate tileable ones in code (tools/fx/vault_tex.py: periodic sine noise -> filaments, ring band) and LOOK at them before upload (the first energy sheet was too faint: x1.7).
- Scrolling energy = Beam Wrap + TextureSpeed, or ForceField material on a Part + SpecialMesh FileMesh with TextureId (animates by itself, fade = Transparency). Not particle spam.
- ForceField on a SpecialMesh takes its colour from SpecialMesh.VertexColor (Vector3, > 1 = hotter), NOT Part.Color: untinted it reads as grey haze.
- Floor discs fade alpha to 0 over a ragged outer ~15 % (a hard rim reads as a decal). A looping Sound at Volume 0 still plays: Stop it.
- Glowing floor graphics (rings, discs, decals that must glow): RGBA image on a SurfaceGui (Face Top, LightInfluence 0, Brightness, ImageLabel.Rotation to spin) on an invisible flat part. A flat ForceField ring rendered the frost as dark twigs on a cyan disc.
- ForceField is FRESNEL: bright on grazing edges, near-invisible where it faces the camera (a coil round a machine vanished across its front even at Transparency 0.1). Pair it with FaceCamera beams along the same path (VaultCellFX helix) for front views. Sparse thin-line textures (frost, flux) also vanish on it: dense patterns only.
- Gun element dressing (FX/ElementLook, Claude Design kits): white SmoothPlastic frost read as paint strips; pale-blue Ice material (12-35% see-through, Reflectance) reads as frost. Pieces under 0.012 thick vanish in first person at normal FOV, and tier III must cover the WHOLE gun (v1 ~front half barely read; user 2026-12-07 "push it further").
- Pale element colours (Electric 176,146,255) burn to white under additive + Brightness: bodies use the hue at >= 0.8 saturation (VaultCellFX body()), only the thin core goes pale.
- Custom VFX meshes from code: tools/fx/vault_meshes.py (Blender: coil ribbon, flat ring; U along the flow, both faces) -> GLB in an approved upload folder -> Open Cloud Model -> InsertService:LoadAsset on the Server reads MeshId + MeshSize -> SpecialMesh.Scale = wanted / MeshSize (FileMesh ignores Part.Size).
- Flipbooks: fewest frames for the life, <= 30 fps, FlipbookStartRandom. Library first: FX/Lightning kit (arcs 13780092154, forks 15742179465, flare 10598374841), wisps 13013256540, light shaft 80374982610574, streak 16171607099 (a vertical needle despite the 'glow' name: VelocityParallel or Beam texture only; round flash = flare 10598374841).
- Sparks = pooled ballistic bodies drawing thin Trails (raycast bounce, skip on the floor, cool white -> orange -> red), a few per hit, fast + wide so they cross the room with gaps (VaultCellThemes fling/stepSparks). Dense particle showers (even with a real spark line texture) were "terrible" twice (user 2026-12-07).
- Light shafts = 2 Stretch beams on a spinning lamp (shaft texture), Width 0.5 -> 3-6, Transparency 0.65+.
- Floor fog = Box emitter on a flat part, Orientation VelocityPerpendicular + tiny up speed, LightInfluence ~0.15.

## Electricity
- FX/Lightning.bolt: jagged path pinned at both ends, core + halo beams, forks, re-formed ~22/s; ONE lamp at a time (>= 0.2 s apart); sparks + crackle flipbook on the end; arc gap shrinks with k (1.4 s -> 0.05 s); zaps throttled >= 0.1 s.

## Budget + culling
- Status on a body (burning, frost): emit from the part's SURFACE (Shape Box, ShapeStyle Surface, Outward) + ZOffset ~0.6-0.8; from an attachment at the torso centre the body hid the flames. Firelight goes on an attachment IN FRONT of the torso.
- Night scenes: Glass material reads near black (use Ice, T 0.3 + a Highlight for frozen); a LightInfluence 1 vapour trail vanishes (give it ~0.4 emission).
- Own-shot trails start at the viewmodel Muzzle (GunFX.muzzleAt can be nil: fall back to Camera.Arms.<gun> Muzzle, then low right of the eye); a beam from the eye is seen end-on. Halo Width0 thin at the muzzle end.
- Captures: the game camera grabs CameraType back mid-effect; hold it with BindToRenderStep (priority 2000) and unbind after. The server clock keeps running under DevVaultT (ClaimTime auto-returns the gun).
- Cold themes under a red alarm: beacon light ~ alarm^2 with a short reach (6+20*alarm), emergency pulse alarm^2, and hold the theme tint through the WHOLE release surge (fade colour only at base brightness); a multiplier applied in work() must be re-applied in after() if the step resets it per frame.
- Lit bolts (Lightning lamp) each carry a PointLight: gate them >= 0.5 s apart, the first after the beacon light is out.
- Rate x Lifetime per emitter <= ~400 desktop; <= 3 dynamic lights per effect; skip per-frame VFX work past ~80 studs (camera distance); FaceCamera beams for round shapes seen from the front.
- 2026-12-07 (user): element tracers "last way too long in the air", "thin out": trails <= ~0.2 s, streak width <= ~0.065, halo far end <= ~0.3; muzzle bits tiny glints ('not noticeable'); grey-on-black textures (snowflake.png) need LightEmission 1 or a black square shows. Ice freeze 1.5 -> 3 s ("last a bit longer").
- 2026-12-07 (user): Fire hit "just a still image" -> every hit layer a PLAYING flipbook: flare flash (16924518099 2x2 showed its cell square) + explosion3 8x8 fireball (10762392932, ~1.2-1.7 size = bullet hit) + fire_1_sheet puffs (15810777518) + streak embers + light flash; toon sheets (AmazingFlameImpact) read as cartoon swirls; dark smoke on a body = a black hole. Check an inline `-- comment` never swallows the next prop (Lifetime vanished -> 5 s stills).
- Hit sprites on a wall / floor sit off it by ~their radius (normal*0.6) or the surface cuts a flat edge; per-element muzzle bits get their own tiny template (size ~0.05, 0.12-0.25 s), never an impact kit's sparks. Sheets whose bg isn't pure black: Brightness <= ~0.8 or the square shows.
- 2026-12-07 (user): Patriot burst drew 3 element tracers "in random directions" -> ONE tracer per trigger pull (the round nearest the crosshair, >= 0.25 s apart); spread / recoil bent extra lines read as random.
- Gun dressing (skill dawn-gun-dress): check pieces against the AS-BUILT gun (BuildModels BoxKit / ArmouryKit / OVERRIDE differ from the kit file: Speakeasy box mag, Hammer, Coachgun floated up to 0.36) -> send Claude Design `game-<Gun>.js` from tools/design/game_guns.py. Armour/char colours darker than the gunmetal vanish: Metal plates (138,145,156), char soot-brown (64,40,28).
