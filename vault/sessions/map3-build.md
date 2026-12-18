# Session handoff: Map 3 "The Lab" map build (S1, 2026-12-18)

Branch `lead/map3-build`, PR #715 (open, the lead merges). Place: LOCAL file `C:/Users/yaq/RobloxProjects/Outbreak-lab/Lab.rbxl`
(never published). Recipe: `.claude/skills/dawn-build/labplace.md`. Hooks contract: `assets/design/Map3/HOOKS.md` (generated).

## What is where
- `maps/Lab/lab_layout.py` -> `Build/LabLayout` + HOOKS.md: the shell (rooms, holes, stairs, the round core: pit, rings 0/+18/+36,
  bridges, flights, viewports), zones, 4 buy doors, story doors, 83 hooks, 29 ground spawns.
- `maps/Lab/lab_kit.py` (KIT L, LabKitL 122849151958468): 3-band wall bays (A/B/C), WallHi + WallHiPlain, pilaster, ceiling bay
  (girder, ribs, tray, troffer), duct, rail, ring brace, column band, clamp. `lab_kit_preview.py` renders them.
- `maps/Lab/lab_props.py` (KIT M, LabKitM 125065348382722): tanks, broken tank, bench, gurney, lockers, cafe tables, counter,
  vending, rack, console, crates, debris x2, lift cage + platform, decon arch.
- `maps/Lab/lab_dress.py` -> `Build/LabDressLayout`: 1737 placements, column + tank glass, 216 lights (Main/Backup/Accent per
  zone; PowerLight / EmergencyLight / PowerNeon tags), 89 FX anchors, grime areas.
- `Build/BuildLab`: build() shell + contract, antechamber() LabZ1, kits() load + assemble both kits, dress() depth pass + lights
  + FX + GrimePass. In Studio: then LookLibrary.apply(level, "Lab"). `World/LabFX` = the ambient VFX (15 kinds).
- Gates: `tools/review/lab_routes.luau` LAB_ROUTES CLEAN (routes + WALL_LOOSE). One playtest-reviewer pass done (findings
  1-7 fixed by class: stair-shaft bays, backup range, floors, grime, catwalk rail, rack streak, rod-bay coplanar, glass).

## Open (next session)
- Tri budget: ~1M tris if everything were drawn at once (instanced meshes, LOD Automatic); Map 1/2's 230k does not fit a map
  this size. Next: RenderFidelity Performance on WallHiPlain/Pilaster/Rack, StreamingEnabled or zone culling (World/MapCull).
- Not fixed from the review: flat stretches (hub W wall x -106, the cafe kitchen corner, the wing's pier by the S viewport),
  the server stairs are solid stepped masses (no stringers/rails), the lift door reads plain, LabZ1 lights have no groups,
  Observatory glass has no cracks. Core Bounds is a square box round a round room.
- Wall-buys: none placed for the Lab (Config has no WallBuysLab). Windows: none (ground spawns only; the lab has no outside).
- Wing floor stays -66 (the built LabZ1 wing), not research's -8. Map3Lab cloud place left untouched.
- Play in a local file: workspace DevMockSave = true; the merged Main.client requires S2's World/Lab* modules (sync them too).
