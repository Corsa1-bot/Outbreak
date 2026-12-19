# Session handoff: Map 3 "The Lab" map build (S1, 2026-12-18)

Place: LOCAL file `C:/Users/yaq/RobloxProjects/Outbreak-lab/Lab.rbxl`. Recipe: `.claude/skills/dawn-build/labplace.md`.
Hooks contract: `assets/design/Map3/HOOKS.md` (generated). Review record maps/Lab/REVIEW.md.

## What is where
- `maps/Lab/lab_layout.py` -> `Build/LabLayout` + HOOKS.md: shell (rooms, holes, stairs, the core: pit, rings 0/+18/+36,
  bridges, flights, viewports), zones, buy + story doors, hooks, spawns. `lab_kit.py` = KIT L (LabKitL 122849151958468: wall
  bays, WallHi, pilaster, ceiling bay, duct, rail); `lab_props.py` = KIT M (LabKitM 125065348382722: tanks, bench, lockers,
  tables, vending, rack, console, crates, lift cage, decon arch); `lab_dress.py` -> `Build/LabDressLayout` (placements,
  lights with PowerLight / EmergencyLight tags, FX anchors, grime areas).
- `Build/BuildLab`: build() shell, antechamber() LabZ1 (kit H), dress() kits + lights + FX + GrimePass + LabPolish +
  LabRework; then LookLibrary.apply(level, "Lab"). `World/LabFX` = ambient VFX.
- map3-polish (PR #718): Lab cull (World/MapCull + Config/LabRooms), windows + wall-buys from lab_layout (WIN_SPEC /
  WB_SPEC), LabPolish (stairs, lift gate, cracks, services, fixtures, kitchen, bridge rails). Rebuild ~5 min: task.spawn + poll.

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
- Gates: lab_routes (staff block, pit by stair, car top/foot, power, lever); sweep = only known Lab false positives.

## map3 review 2 + round 3 (2026-12-19, branch lead/map3-review2)
Where things are: kit H (`maps/Lab/lab_z1.py`, BlackwellDressH 128704030913430) = the spawn console + chairs, panes that fill
their frames, slabs under the bays. `Build/LabZ1Colliders` (from `maps/Lab/lab_z1_colliders.py` on the Studio dump) +
chair boxes = LabRework.propColliders (none on a spawn). `lab_layout._coplanar_pass` steps coplanar shell faces back.
LabPolish: hallTroffers (lights on the hall centre line), stairWalls (cafe + decon flights: wainscot, panels, rail), one
hose cabinet per room, wall devices never the neighbour's variant. lab_dress.dress_wall2 = one joint grid per wall (door
walls, Wing S under the window). Gates: lab_sky, lab_props, lab_signs, lab_doorleaf, lab_drops, lab_routes + the dump
zfight (labplace 11). Left: kit L/M internal zfight (WallLo/WallHi/CeilBay/Rack/Tank) = a kit re-export.

## Open (next session; Map3Lab 70810823156477 published 2026-12-18 with #721 + #722, reports maps/Lab/RESEARCH|PLAYTEST|DETAIL.md)
- Kit-mesh zfight (kit L/M internals) needs a kit re-export + upload via a cloud-place Studio. Unchecked: Server corridor ->
  lift with doors shut.
- Lab.rbxl stays the build file (DevMockSave true); re-transfer = labplace step 10.
