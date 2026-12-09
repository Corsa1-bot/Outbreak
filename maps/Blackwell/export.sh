#!/bin/sh
# Blackwell export (run from maps/Blackwell): build the .blend, then the skill exporter. Must end EXPORT_OK.
B="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.2/blender.exe}"
SK="${MAPSKILL:-$HOME/.claude/skills/roblox-map-builder}"
"$B" -b --factory-startup --python bw_build.py 2>&1 | grep "STATS\|Error\|Traceback"
"$B" -b bw_map.blend --python "$SK/scripts/roblox_export.py" -- --name Blackwell --materials --budget 230000 --prop-budget 6000 \
  --hero-budget 20000 --hero "ElevShaft|HallWalls" \
  --float-ok "(?i)PendantGlobe|Bulkhead|BareBulb|TubeBatten|Sconce|WorkLight|SurgicalLamp|PipeRun|CableRun|Portrait|Pegboard|Planks|Organ|Typewriter|Bench3|Switchboard|PartsShelf|Bookcase|Lockers|ScrubSink|ControlPanel|OldTV|CellGate|VaultDoor|PharmShelf|Washer|FilingCab|DrawerBank|UprightPiano|Radiator|WallClock|Pigeonholes|BatteryLamp|DoorBoards" \
  > studio/export.log 2>&1
grep "OVER_BUDGET\|EXPORT_" studio/export.log
