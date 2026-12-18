# Session handoff: Map 3 "The Lab" map build (S1, 2026-12-18)

Branch `lead/map3-build`, PR #715 (open, the lead merges). Place: LOCAL file `C:/Users/yaq/RobloxProjects/Outbreak-lab/Lab.rbxl`
(never published). Recipe: `.claude/skills/dawn-build/labplace.md`. Hooks contract: `assets/design/Map3/HOOKS.md` (generated).

## What is where
- `maps/Lab/lab_layout.py` -> `Build/LabLayout` + HOOKS.md: the shell (rooms, holes, stairs, the round core: pit, rings 0/+18/+36,
  bridges, flights, viewports), zones, 4 buy doors, story doors, 83 hooks, 29 ground spawns.
- `maps/Lab/lab_kit.py` (KIT L, LabKitL 122849151958468): wall bays, WallHi(+Plain), pilaster, ceiling bay, duct, rail, braces.
- `maps/Lab/lab_props.py` (KIT M, LabKitM 125065348382722): tanks, broken tank, bench, gurney, lockers, cafe tables, counter,
  vending, rack, console, crates, debris x2, lift cage + platform, decon arch.
- `maps/Lab/lab_dress.py` -> `Build/LabDressLayout`: 1737 placements, column + tank glass, 216 lights (Main/Backup/Accent per
  zone; PowerLight / EmergencyLight / PowerNeon tags), 89 FX anchors, grime areas.
- `Build/BuildLab`: build() shell + contract, antechamber() LabZ1, kits() load + assemble both kits, dress() depth pass + lights
  + FX + GrimePass. In Studio: then LookLibrary.apply(level, "Lab"). `World/LabFX` = the ambient VFX (15 kinds).
- Gates: `tools/review/lab_routes.luau` LAB_ROUTES CLEAN (routes + WALL_LOOSE); review record maps/Lab/REVIEW.md.

## map3-polish (S4, PR #718): rack v2 568 tris, Lab cull (World/MapCull + Config/LabRooms, probe lab_tris.luau), 10 windows
+ 7 wall-buys generated from lab_layout (WIN_SPEC / WB_SPEC), LabPolish (stairs, lift gate, cracks, services, fixtures,
kitchen, bridge rails). Rebuild: sync src (http.server 34991), BuildLab:Clone() build() -> dress() -> LookLibrary:Clone()
.apply(level, "Lab") (~4 min, task.spawn + poll), then lab_routes. Review record maps/Lab/REVIEW.md.

## map3-leftovers + rework (S4, 2026-12-18, branch lead/map3-leftovers)
Where things are (for the next agents):
- Layout `maps/Lab/lab_layout.py` (regenerates Build/LabLayout, HOOKS.md, Config/WallBuysLab, data/, anchors.json). HallJ/B/C
  are gone. Zone 8 = Staff Hall (HallA x -124..-110 z 219..300) -> STAFF QUARTERS (x -180..-82 z 300..392: canteen west by
  the core window, DORM x -180..-130 z 300..362 behind partitions, SHOWERS x -180..-160 z 364..392) -> VAULT CELL LIFT room
  (x -140..-82 z 394..460, deck -46, pit x -134..-100 z 400..440 floor -66, back stair up its E side, VaultCellSpot
  (-114,-66,410)) -> link x -80..-62 z 446..460 -> Server (Door_VaultLink 1000). Zone 10 = POWER STATION (x -180..-126 z
  190..298, roof -6): Door_Power 750 from Decon Control's E wall (+ a window there), Door_PowerHall 1000 into the Staff
  Hall; the PowerSwitch hook (-176.6,-46,250.75) on the breaker wall.
- Build: `Build/LabRework` (run at the end of BuildLab.dress after LabPolish): door frames + lit signs + status lamps,
  stripes, hanging arrows, turbines, breaker wall + PowerLever, bunks, showers, the lift shaft + Structure.VaultLiftCar +
  call panels, pit rails, the Vault Cell ring, Map 1 suits (ServerStorage.LabExtra.HazmatSuits, from
  LastStopBunkerDress 112388764811131; the Lockers stand-in suit _C2 is hidden). `Services/LabLift`: the lift ride
  (prismatic servo, prompts, DevLabLift up/down), door lamps red -> green, the lever throw on LabPower.
- Leftovers done: wall devices varied (LabPolish.wallDevices covers, seeded per bay), viewport reveals dark + liners,
  bridge rail lamps (CanQuery: fall with the deck), walls stop under roof slabs (Obs edge), Lab preship route (labplace 11).
- Gates: lab_routes CLEAN (staff block, pit by stair, car top/foot, power, lever); preship zfight on the dump (classes
  left = kit-mesh internals, need a kit re-export: see REVIEW.md); sweep = only the known Lab false positives.

## Open (next session)
- Kit-mesh zfight classes (WallLo/WallHi/CeilBay/Rack/Tank... internals + abutting ends) need a kit re-export + upload
  through a cloud-place Studio. LabZ1 (approved) is the spawn view's 117k. LabDressLayout is ~193k chars (Source cap 200k).
- Map3Lab cloud place untouched; Lab.rbxl stays the local file (DevMockSave true).

## Published (lead, 2026-12-18)
Lab.rbxl after #721 + #722 (orientation pass + Haiku playtest/detail fixes) re-transferred into Map3Lab (70810823156477) and
published (Alt+P). Reports: maps/Lab/RESEARCH.md, PLAYTEST.md, DETAIL.md. Left open: the Server corridor -> lift with doors
shut, a SERVER ROOM sign at (-54,-34,466) maybe inside the dressing, kit-mesh zfight (needs a kit re-export).
