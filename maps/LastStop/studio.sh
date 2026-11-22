#!/bin/sh
# close-up QA renders: ./studio.sh "gondola()" "cooler_bank()" ... -> studio/<Prop>_front|back.png + contact.png
cd "$(dirname "$0")"; SK="${MAPSKILL:-$HOME/.claude/skills/roblox-map-builder}"
BL="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.2/blender.exe}"
"$BL" -b --factory-startup --python "$SK/scripts/prop_studio.py" -- --module "${MOD:-ls_props}" --out studio --res 800 "$@" 2>&1 | grep -E "STUDIO|CONTACT|Error|Traceback|line [0-9]+"
