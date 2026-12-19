#!/bin/sh
# Render one kit asset (front + back 3/4, + extra views) with Blender: sh tools/design/kit_look.sh <kit.js> <Asset> <out_prefix> [face,side,dark]
# (skill dawn-design-part "Boss + zombie models"; out_prefix = an absolute C:/ path)
cd "$(dirname "$0")/../.." || exit 1
tmp="${TMPDIR:-/tmp}/kit_look_$2.json"
node tools/design/kit_dump.mjs "$1" "$2" > "$tmp" || exit 1
blender="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.2/blender.exe}"
"$blender" -b --factory-startup --python tools/design/kit_render.py -- "$(cygpath -m "$tmp" 2>/dev/null || echo "$tmp")" "$3" "$4" 2>&1 | grep -E "Error|Traceback|done" | head -5
