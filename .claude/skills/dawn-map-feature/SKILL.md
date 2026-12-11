---
name: dawn-map-feature
description: Add an interactive map feature to a DAWN map (bunker, shootable door, vault, elevator, new zone room, landmark with power/zone logic) - Blender kit, Open Cloud upload, Build module hooked into Remodel.apply, server service, client effects, gates and review. Use for any new world feature that is both a model and gameplay. Whole new maps: roblox-map-builder + map-building.md.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# Map feature recipe (the #527 bunker is the worked example)

Read first: vault/lessons/map.md, vault/map-building.md, vault/preship.md. Ask for the user's reference image first.

## 1. Model in Blender (skill roblox-map-builder; never copy its files into the repo)
- Script `maps/<Map>/<map>_<feature>.py`, prop-local frame: front -Z, face on z 0, ground y 0. Remember: seen from the
  front, prop +X is screen LEFT. No red streaks (rust = soft wide brown).
- A JOBS list builds each piece (bunker: head, two door leaves, apron, beacon, shaft, room, mound, rocks).
- Preview renders (`blender -b --factory-startup --python <preview>.py -- <shots>`) beside the ref; get the user's OK
  on one screenshot before dressing the rest.

## 2. Export + upload
- `KIT=<feature> OUT_DIR=<approved folder> blender -b --factory-startup --python maps/<Map>/remodel_export.py` -> a GLB +
  `src/server/Build/<Feature>Kit.luau`. OUT_DIR must be an Open Cloud-approved folder (Assistant Settings -> MCP
  Permissions); otherwise hand the user the path.
- Open Cloud: POST /assets/v1/assets (group creator), PATCH /assets/v1/assets/<id> for new versions. Record the id in
  assets/ids.md + map-building.md.

## 3. Build module (place, Edit)
- `Remodel.assemble(imported, require(Build.<Feature>Kit), "<Feature>Kit")` -> ServerStorage.<Feature>Kit.
- `src/server/Build/<Feature>Build.luau` places it from ONE anchor CFrame and adds gameplay instances: tags
  (Shootable, PowerLight, EmergencyLight, PowerNeon), colliders, prompts with Kind attrs, the zone folder
  (`Zone<N>_<Name>` with Zone=N, Open=false, a Bounds part), terrain carve (air well above any ceiling), fence notch.
  `Remodel.apply` calls it last when the kit exists.
- Collision on complex meshes: set CollisionFidelity from the command bar (a module write doesn't stick).
- Run `require(Build.<Feature>Build:Clone()).apply(workspace.Map.Level1)`, save_place.

## 4. Server + client
- Server `Services/<Feature>.luau`: reuse systems, don't fork them: Services/Shootables (Health/MaxHealth/Armed/MaxHit;
  damage, splash, onBroken), Unlocks.openZone(N) + workspace Power, Zombies.rush, RoundIntro.radio(line) for radio
  calls, Match reset hook. A Dev hook for every step (DevBunker = power | near | damage:<n> | breach | reset) and
  DevPrompt for prompts.
- Client `World/<Feature>.luau`: effects only (beacons, siren cycle 20-30 s, health bar near it, breach VFX), sounds in
  Config/Sounds through Sfx, lighting entries in Look for the new zone.

## 5. Gates, then review
- Offline: `blender -b maps/<Map>/<map>.blend --python maps/_gate/preship.py -- --config maps/<Map>/preship.json`.
- Studio: paste tools/review/sweep.luau (Edit) -> `SWEEP CLEAN`. Climb scan on every new standable top near an edge.
- Drive the whole flow by Dev hooks in Play and log numbers (door HP, radio timing, rush counts).
- playtest-reviewer on the feature's zones only (review/map.md), until PASS. Record the PASS in maps/<Map>/REVIEW.md.

## Landmarks + wayfinding for a station (the Vault Cell / Gunsmith pass is the worked example)
- Edit-time builder `tools/map/landmarks.luau`: real hardware only (sign plate on chains, pendant lamp, duct, beacon,
  cables), Neon only on a bulb / beacon (attr LandmarkGlow, coloured by World/Landmarks). Neon shapes = "too AI".
- Graffiti: `require(ReplicatedStorage.Shared.Modules.Graffiti)` directly in Edit (a :Clone() breaks its sibling
  require), `Graffiti.write(part, text, "SPRAY", colour, {slant})` on a transparent 0.05 carrier placed by raycast;
  floor marks = carrier Front up, `up` = the walking direction, glyph "↑". Check every mark from where players stand.
- Getting players there: a door prompt ObjectText ("GUNSMITH INSIDE"), a UI/VaultBanner.show news panel when the
  zone opens and a screen marker (World/GunsmithGuide pattern: middle band, smallest zone box, retires on use).
- Captures: walk the route in Play (DevBench puts you in a match), camera by DevLook from each stop.
