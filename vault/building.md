# Building (map + props)

Agents: `roblox-builder` builds, `build-reviewer` passes/fails each area. Claude Design is NOT used for map detail (too much usage, weak detail).

## Style: simplistic, hand-made
- Simple ≠ blocky. A prop reads from its 3-5 defining real-world shapes (pump: plinth, body with chamfered top, display window, nozzle holster + hose, price panel). Get those right, skip the rest.
- Every box gets an edge story: trim/cap strip, chamfer (wedge), inset panel, kick plate or plinth. 0.2-0.4 stud trims, not 1-stud slabs.
- Real proportions vs a 5-stud player: door 7-8 tall, counter 3.5, shelf 6, pump 6-7, booth back 4.5, ceiling 12-14.
- Flat colours, SmoothPlastic/Plastic; Metal/Concrete/Wood only where real. Desaturated base, red accent = buyables/branding only.
- Source order: Creator Store model (cleaned) → hand parts → Blender mesh for curves.

## "Looks AI" tells (avoid)
- Stacked cubes of one size; everything axis-aligned with no bevels; perfect symmetry everywhere.
- Random noise clutter, the same prop copy-pasted in rows at identical rotation.
- Saturated rainbow colours, glowing Neon everywhere, text that's gibberish.
- Floating props, props clipping into walls, z-fighting stripes.
- Scale drift (a giant can next to a tiny shelf).

## Checklist (build-reviewer)
1. Scale vs player (5 studs) matches real proportions.
2. Silhouette reads at 40 studs and from eye height.
3. Matches its reference's defining shapes.
4. Nothing floating (>0.05) or z-fighting; nothing clipping walls.
5. Palette/material consistent with the zone.
6. Budget: ≤40 parts or ≤3k tris per prop, small bits CastShadow off, all Anchored, decor CanCollide off unless walked into.
7. No scripts/sounds inside imported props.
8. Gameplay intact: tags (`Barricade`, `PowerLight`, `EmergencyLight`, `PowerNeon`, `Flicker`, `Hum`, `FogPatch`), prompts, attrs (`Zone`, `Open`, `Kind`, `Cost`, `Label`), windows/doors/spawns unmoved, zombie paths clear.
9. No "looks AI" tells.

## Log
- 2026-11-21 — Map 1 detail pass: props hand-detailed in Studio; `Build/PlaceProps` re-run would overwrite them (don't re-run on Level1).
