#!/bin/sh
# Blackwell export (run from maps/Blackwell): build the .blend, then the skill exporter. Must end EXPORT_OK + COLLIDER_GAPS 0.
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.2/blender.exe}"
SK="${MAPSKILL:-$HOME/.claude/skills/roblox-map-builder}"
rm -rf roblox/kit roblox/static   # the exporter never clears them: stale props would ride along in the upload packs
"$B" -b --factory-startup --python bw_build.py 2>&1 | grep "STATS\|REST\|Error\|Traceback"
# shells + ground are render only (collision_rules: none); bw_colliders.py measures box colliders from the build and
# re-checks the exporter's fall-through rule against them, so the exporter is told --no-walk for those names.
"$B" -b bw_map.blend --python "$SK/scripts/roblox_export.py" -- --name Blackwell --materials --budget 230000 --prop-budget 6000 \
  --hero-budget 20000 --hero "ElevShaft|HallWalls" \
  --no-walk "(?i)horizon|sky|backdrop|far|distant|cloud|skirt|backwall|mountain|^Shell_|^Ground|^Puddle|^SubBHatch|^SealTrim" \
  --float-ok "(?i)PendantGlobe|Bulkhead|BareBulb|TubeBatten|Sconce|WorkLight|SurgicalLamp|PipeRun|CableRun|Portrait|Pegboard|Planks|Organ|Typewriter|Bench3|Switchboard|PartsShelf|Bookcase|Lockers|ScrubSink|ControlPanel|OldTV|CellGate|VaultDoor|PharmShelf|Washer|FilingCab|DrawerBank|UprightPiano|Radiator|WallClock|Pigeonholes|BatteryLamp|DoorBoards|SealedDoor|NoticeBoard|SubBWheel" \
  > studio/export.log 2>&1
grep "OVER_BUDGET\|EXPORT_" studio/export.log
"$B" -b bw_map.blend --python bw_colliders.py 2>&1 | grep "COLLIDER"
"$B" -b bw_map.blend --python bw_colours.py 2>&1 | grep "COLOURS"
"$B" -b bw_map.blend --python bw_routes.py 2>&1 | grep "ROUTE"
