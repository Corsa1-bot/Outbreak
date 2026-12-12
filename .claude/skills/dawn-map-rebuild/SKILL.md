---
name: dawn-map-rebuild
description: Ship a Blender map change (Blackwell / Map 2) into the Studio place - export + every gate, mesh pack upload, a fresh kit, re-mesh hull/precise parts, sync, rebuild, Edit sweeps (duplicates, floats), save. Use after any bw_*.py edit, before the playtest-reviewer.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.
# Map rebuild loop (Blackwell; worked out 2026-12-11)

1. `cd maps/Blackwell && sh export.sh` -> RESTS_UNSTABLE 0, EXPORT_OK (budget 230k), COLLIDER_GAPS 0, ROUTES_NARROW 0.
   A REST line = a loose/prop that balances on an edge (loose() settles toppled props; move the spot if none settles).
2. `BW_ROOF=1 blender -b --factory-startup --python bw_check.py -- bw_map` -> no CLIP / FLOAT lines.
3. Full preship from the repo root (no --only, no --allow-over):
   `blender -b maps/Blackwell/bw_map.blend --python maps/_gate/preship.py -- --config maps/Blackwell/preship.json` -> PRESHIP_OK.
   It includes 'zfight' (must be 0): the build already auto-nudges coplanar faces (`ZFIGHT_NUDGED n LEFT 0` in the build log, moves in previews/zfight_moves.json). LEFT > 0 or a zfight hit = a stack the nudge can't separate within .2: space it in the prop script (e.g. desk papers .045 apart). `ZF_OFF=1` builds without the nudge to measure.
4. `cp roblox/BlackwellSetup.lua ../../src/server/Build/BlackwellSetup.luau; python hooks_lua.py`.
5. Mesh changed (any new/changed kit mesh; rows-only moves skip to 7). The z-fight nudge edits kit meshes, so even a
   prop move can change them: re-run pack_upload and compare the .glb md5s with the last upload (the writer is
   deterministic); upload whenever they differ.
   - `blender -b --factory-startup --python pack_upload.py` -> `out/upload/BlackwellPack0/1.glb`.
   - The upload folder must be approved in Assistant Settings -> MCP Permissions: a worktree's `out/upload` is a NEW
     folder, so ask the user to approve it before the run (never copy the packs into an approved folder).
   - Studio MCP `open_cloud_invoke` POST /assets/v1/assets (Model, group 64639297, file contentType model/gltf-binary)
     per pack; poll /assets/v1/operations/<id>; ids -> `roblox/asset_ids.json` + `studio_assemble.luau` IDS.
6. Studio Edit:
   - Rename the old `ServerStorage.BlackwellKit` to `BlackwellKit_old` first (assembling into the old folder doubles every
     mesh). Run the studio_assemble body; it must report the PACK counts.
   - Re-mesh every hull/precise part with `CreateMeshPartAsync` + `ApplyMesh` (setting CollisionFidelity alone is not
     enough). Stop each call at 100 s and mark parts with a `Remeshed` attribute; re-run until left 0 (~1100 parts, 2 calls).
     A part that fails Hull gets Box.
7. Commit + push, `sh <main checkout>/scripts/sync_studio.sh <branches>` (look for CONFLICT), wait 3 s, assert a new string is in the Studio Source,
   then `require(Build.BuildBlackwell:Clone()).build()`.
8. Edit sweeps:
   - Coincident duplicates: MeshId + CFrame key over visible parts -> 0.
   - Floats: lowest part-box corners per floor prop, raycast down excluding the model -> 0 over 0.15. Model:GetBoundingBox
     lies for these kits; use part corners.
   - Thin phantom collision: prop MeshParts under 0.01 thick, non-Box fidelity, still colliding/queryable -> 0 (the
     build ghosts them; tools/review/sweep.luau check 0 'thin').
   - Then save_place, then the playtest-reviewer.
- Signs: a stencil's arrow is read by someone FACING the wall. In Roblox, facing -x, your right is -z; facing +z, your
  right is -x. Check it in a capture.
