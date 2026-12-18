---
name: dawn-build
description: The ONE DAWN building skill set - every map, prop, structure, map feature, shared station kit (gunsmith, power box), the look pass (textured surfaces + lights, memory budget), the depth pass (room wall detail + furniture), map FPS (shadows, culling, draw calls), map rebuild into Studio and map review follows it. Thinking structure (what is it, how is it held, where is it seen from, what moves/sounds), the building rules, the recipe per job (prop, feature, station kit, look, rebuild, check) and the 1-2 quick checks (user rule). Uses the installed roblox-map-builder skill for Blender modelling. Use for ANY build, fix or polish of a map, prop or world feature, even a one-prop fix.
---

First: `vault/lessons.md` (core) + the Map row (lessons/map.md + studio.md, review/map.md). Build to the checklist the
reviewer uses. Then [rules.md](rules.md): the building rules. Every builder AND reviewer reads it.

# DAWN building (one set: think, model, ship, check)

## 0. Think before you build (write the answers in your brief or PR, 1 line each)
1. **What real thing is it?** Name it and 1-2 references. List its 3-5 defining shapes (a tap = base plate, body,
   spout, two handles). If you can't name it, it reads as AI shapes.
2. **How is it held?** Every piece rests on, hangs from or is fixed to something: arm -> back post, book -> shelf,
   lamp -> wall, pillar -> beam above + floor below, door leaf -> its frame. Write the support chain.
3. **Where is it seen from?** Eye height walking past, close (4-6 studs), far (40), from BELOW (anything you can stand
   under) and from the sides you can walk round. Every one of those views must be finished.
4. **What moves, runs or sounds?** Doors swing and fill their frame; water runs; machines hum; lights flicker. A
   feature that should be alive and isn't reads as unfinished.
5. **Does it make sense in the story?** A stair goes somewhere or is visibly wrecked; a sealed way reads as a sealed
   hatch/lift/shutter; nothing is blocked by an invisible wall with nothing visible to explain it.
6. **Is it shared?** A station that exists on another map (gunsmith, power box, box, Vault Cell) is the same kit
   ([station-kit.md](station-kit.md)), never a second model.
7. **Which gate proves it?** Name the check (preship, bw_check, sweep, perch_jump, crowd_test) before building. A
   class without a gate gets one in the same PR.

## 1. Pick the recipe
| Job | Recipe | Worked example |
|---|---|---|
| New or improved prop (lamp, bench, tap, shelf) | [prop.md](prop.md) | Blackwell bw_props_a/b/c.py |
| Interactive feature (bunker, door, vault, hatch, elevator, zone room) | [feature.md](feature.md) | #527 bunker, #572 Sub-Level B seal |
| Station shared by every map (gunsmith, power box) | [station-kit.md](station-kit.md) | #577 GunsmithKit |
| Ship a Blender map change into the place | [rebuild.md](rebuild.md) | Blackwell export.sh loop |
| The 1-2 quick checks | [check.md](check.md) | - |
| Whole new map | skill `roblox-map-builder` + vault/map-building.md, then this set | Blackwell BRIEF.md |
| A map in its OWN local place (no Rojo): one layout .py -> shell + hooks + instanced kits | [labplace.md](labplace.md) | Map 3 maps/Lab/lab_layout.py + lab_dress.py |
| VFX on a feature (water, sparks) | skill dawn-vfx (+ dawn-sound-pick) | World/VaultCellFX |
| Depth pass: wall detail, furniture and wear for a finished room | [dress.md](dress.md) | Build/SpawnDress, Build/BlackwellDress |
| FPS: shadows, culling, draw calls; read it after adding props to a map | [fps.md](fps.md) | Build/MapShadows, World/Shadows |
| Look pass: textured PBR surfaces + hero lights, map-wide or one room, memory-safe | [look.md](look.md) | Build/LookLibrary.luau, LookPilot (Warden's office) |

## 2. The installed Blender skill (roblox-map-builder) is the modelling engine
- PC `C:\Users\yaq\.claude\skills\roblox-map-builder`, Mac `~/.claude/skills/roblox-map-builder`. Never copy its files
  into the repo; import its scripts by path.
- Read for the step you're on: `references/prop_cookbook.md` (recipes, bevels, joints), `quality_checklist.md` +
  `bug_gallery.md` (every render review), `palette_and_look.md`, `roblox_pipeline.md` (export, collision).
- `scripts/prop_studio.py` close-ups (front + back, 700-900 px, one prop per image) are the model quality gate.

## 3. Who does what (CLAUDE.md order)
- Lead: the think-sheet (section 0), design picks with the user (one screenshot first), reviewing every result.
- The session/agent that built the area first (Blackwell: the map agent; benches/kits: the gunsmith-kit agent).
- `roblox-builder` builds, `tester` measures, `playtest-reviewer` judges in Play (one pass), `build-reviewer`
  quick Edit-mode area check. All read rules.md + review/map.md first.

## 4. Done means
CHECK BUDGET (user rule): small work = one quick check + fixes, the user checks manually; big/map-wide = build gates + one playtest-reviewer pass ->
each user complaint as a lessons line + review/map.md checklist line + review/log.md line -> a new flow you worked
out added to this skill (the recipe file it belongs to) in the same PR.
