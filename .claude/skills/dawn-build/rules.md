# Building rules (every builder + reviewer; ids are what review/map.md and PRs cite)

## R1 Read as a real object (hand-made, never "AI")
- R1.1 A prop reads from its 3-5 defining real shapes; get those right, skip the rest. Simple != blocky.
- R1.2 Every box gets an edge story: bevel/chamfer, trim or cap strip 0.2-0.4, inset panel, plinth or kick plate.
- R1.3 Layered silhouette (base + body + top detail), real joints (collars, elbows, sockets, hinges), 3+ palette
  materials, secondary detail (rivets, planks, grain). Reject bare boxes, single cylinders, one colour per prop.
- R1.4 Repeated props are the most seen (lamps, benches, taps, sinks, shelves, bulkheads): they get hero care and a
  prop_studio close-up pass before they are placed even once.
- R1.5 Real proportions vs the 5-stud player: door 7-8 x 6+, counter 3.5, seat 1.6-1.8, bench back 3, shelf 6,
  lamp post 10-12, ceiling 12-14.
- R1.6 "Looks AI" tells: stacked same-size cubes, everything axis-aligned and perfectly symmetric, copy-paste rows at
  one rotation, saturated rainbow, Neon shapes (only bulbs, beacons and lit sign tubes glow), text in geometry,
  big blank flat panels (> ~10 studs with no break-up: seams, ribs, grime, fixtures).
- R1.7 Flat palette colours; Metal reads near-black at night (client turns it SmoothPlastic): use the palette colour.
  No red streaks or patches (moderation); graffiti never red/orange; no Brick on lumps.

## R2 Held together (support chain from section 0.2 of SKILL.md)
- R2.1 Every sub-piece touches what holds it, gap <= 0.05: chair/bench arms reach the back post, book tops sit on
  the books, a shelf rests on its brackets, decorative balls sit on their bowl, a lamp head on its arm.
- R2.2 Panels and slats are straight and parallel unless broken on purpose (then visibly broken: a splinter, a gap).
- R2.3 Wall fixtures (bulkheads, boxes, signs, posters, pipes) have their back flush on the VISIBLE wall face (ray
  it, not the collider) and face out along the wall normal. Ceiling fixtures reach the ceiling (rod, chain, rose).
- R2.4 Structure lines up: a pillar stands under the beam / gallery edge it carries (centre within 0.1), its foot
  on the floor, its cap meeting the beam; nothing pokes past the edge it supports. Repeated members on one grid.
- R2.5 Floor items rest on 3+ points round their centre; toppled props settle (loose()), never balance on an edge.
- R2.6 No two coplanar faces (z-fight gate = 0; never stack primitives with a shared face; glass .05 behind frame).

## R3 Finished from every view
- R3.1 Anything you can stand under is closed from below: soffits, roof undersides, ceilings, beam ends; no sky
  or light through gaps. Check with up-looking captures (30-60 deg up) under every roofed walkable spot.
- R3.2 No single-sided or inside-out faces where a player can see the back (doors, frames, roofs, free-standing
  walls). Back faces of wall-backed props may be skipped only when the back is inside the wall.
- R3.3 Moving parts fill their frames: door leaves gap <= 0.1 at sides and top, closed AND open; no light through.
- R3.4 Wall trims (dado, skirting) cut behind wall-hugging fixtures; base courses cut at door openings.

## R4 Alive and believable
- R4.1 Features that run in real life run in game: fountains (water VFX + loop SFX), machines (hum), fires, sparks,
  flickering lamps. Effects follow skill dawn-vfx; sounds dawn-sound-pick.
- R4.2 Every route element makes sense: a way you can't take is visibly closed (collapsed, burnt, chained,
  barricaded) so nobody wants to try it; invisible colliders always stand behind something visible.
- R4.3 A locked way forward reads as its object at 15 studs: a hatch, a lift cage, a shutter, a blast door, with
  wear and stencils, never a giant blank panel.
- R4.4 Apocalypse wear everywhere but readable: grime on floors only (no lobed wall stains: they read as bats),
  cracks, debris near where it fell.
- R4.5 Shared stations are ONE kit on every map (gunsmith, power box, box, Vault Cell): station-kit.md.

## R5 Play first
- R5.1 Gameplay instances never move or lose tags/attrs (Barricade, PowerLight, Zone, Open, Kind, Cost, prompts).
- R5.2 Doors >= 6 x 8.5, routes >= 7 x 9 clear, boss lanes 4.6; nothing in a window's 4-stud landing.
- R5.3 Perches: blocked tops 8+ over anything standable near (real Space-jump test, tools/review/perch_jump.luau).
- R5.4 Budgets (map-building.md): map <= 230k tris, prop <= 6k, hero <= 20k; small bits CastShadow off.

## R6 Process
- R6.1 Fix by class, map-wide; every class gets a gate (preship/bw_check/sweep) so it can't come back.
- R6.2 Screenshot first: one piece for the user's OK before dressing the rest; redesigns start as 2-3 concepts.
- R6.3 The map is built from code: the user's hand edits live in Build/BlackwellUserEdits (re-applied every build); diff
  the newest place version before ANY full build (rebuild.md step 7). Look tweaks run only LookLibrary.apply().

## R7 Look + memory (look.md)
- R7.1 Surfaces are textured through the ONE shared LookLibrary (MaterialVariants, near-white maps tinted by part Color),
  never per-prop textures; a new map reuses its sets, a new set joins the library.
- R7.2 Each image uploaded once, used by every map; no duplicate pixels as new assets; ids in assets/ids.md.
- R7.3 Budget: library <= 20 MB GPU texture per place, measured in Play (also quality 1); 1024 colour only where seen
  close, 512 normal/rough/metal, no maps that add nothing at play distance.
- R7.5 Big surfaces (walls, shells, ceilings, columns: largest side > ~10) get a CALM set (soft large-scale tone, no smudges/chips/blobs) at 16-24 studs/tile; detailed wear (chips, stains) only on props and small parts. Recognisable marks repeating every few studs read fake (user 2026-12-12).
- R7.6 Texture never erases modelled depth: layered pieces (panel frame vs inset, rail vs wall, door frame vs leaf) keep a tone gap (inset ~15-20% darker) + a different variant/scale of the same images; grain contrast stays below the tone gap (user 2026-12-12: "blends too much as 1").
- R7.7 Stains are never baked into tiled maps (they repeat with every tile): tiled maps stay calm; stains are PLACED cards from a small varied set (tide mark, damp streak, mould bloom, soot fan, rust drip, scuffs, dirt fade), where stains really form, random scale/tint/spread, no same image within ~12 studs, a cap per wall/room/map (user 2026-12-12: "same stain pattern ... wall circle stains wayy to many").
- R7.4 Night: no full metalness on big surfaces (they go black); wallpaper never on ceilings; shadow lights within the cap.
