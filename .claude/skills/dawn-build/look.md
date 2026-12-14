# Recipe: the look pass (textured, lit surfaces on every map, memory-safe)

User 2026-12-12: the Warden's office pilot was "great", so the whole map gets it. It has to be "fully optimised to
not use up too much memory on players". The same textures are reused, never duplicated as assets.
Worked example: `Build/LookLibrary.luau` (Blackwell + Last Stop), the pilot `Build/LookPilot.luau`, and the map
`tools/look/make_look_textures.py`.

## Why it works
- A MaterialVariant (MaterialService, StudsPerTile) dresses our kit MeshParts with no re-export and no UV work.
  Roblox projects the maps by StudsPerTile, and the part's Color tints a near-white ColorMap.
- So ONE texture set serves every colour of that surface on every map. One wood set covers oak, walnut and pine,
  on Blackwell and Last Stop alike.
- Variants cost nothing. Only images cost memory, and each image is loaded once however many variants and parts
  use it.

## Steps
1. **Inventory first** (Edit, read only). Count parts and area per base Material and colour family. List what is
   excluded: glass, neon/glow, water, foliage, decals/graffiti/road lines, VFX, parts with a TextureID or
   SurfaceAppearance, parts under 0.5 stud, and stations/Buyables. Stations keep their own kit look.
2. **Reuse before you make.** A new map maps its surfaces onto the existing LookLibrary sets. A new set is made only
   when no set fits, and it is added to the library, never to one map.
3. **Budget before you build** (put it in the PR):
   - ColorMap 1024 only for surfaces seen close; normal, roughness and metalness maps 512.
   - Leave out the MetalnessMap on non-metals and the NormalMap where it adds nothing at play distance.
   - Use flat 4 px images for constant metalness.
   - Whole library: 20 MB or less of GPU texture per place. A 1024 colour map is about 0.7 MB compressed with mips;
     a 512 map is about 0.35 MB.
   - Measure it in a client Play: `Stats:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.GraphicsTexture)` after
     15 s at 3 fixed spots, before and after, and also at quality level 1.
4. **Make and upload once.**
   - Generate the maps from code: near-white colour, grime in the colour map, normal and roughness alongside.
   - Upload through Open Cloud as a Decal, then `InsertService:LoadAsset` gives the image id.
   - Write every id with its size in the assets/ids.md "Look library" table. Every map uses those ids.
   - Never re-upload the same pixels. Exception: a map that shows in an ImageLabel but renders blank on surfaces has
     a bad server-side hash. Fix it with ONE re-upload with ±2 jitter, and drop the old id from use.
5. **Assign by rules, map-wide.** The order is base Material, then the owner name pattern, then the colour family.
   Never assign room by room. The rules for each map live in LookLibrary.
   - Ceilings never get wallpaper: probe the hit normals, and only tall wall shells in the papered rooms qualify.
   - Small warm metal (largest side under 3 studs) becomes brass.
   - Upholstery owners become leather.
5b. **Big vs small.** Walls, shells, ceilings and columns (largest side over about 10 studs) get a calm set: soft tone, no
   recognisable smudges, at 16-24 studs per tile. Chips and stains go only on props and small parts. One stain repeating
   every 4-8 studs across a wall was the user's complaint ("gray smudges too much the same").
5c. **Keep the depth.** Layers of one surface (panel frame vs inset, rail vs wall, door frame vs leaf) get different
   variants of the same images (e.g. LK_Wood 5 vs LK_WoodInset 2.5 studs) and a tone gap: the inset is about 15-20%
   darker. If the grain is louder than that gap, the depth is lost ("blends too much as 1").
5d. **Stains are placed, not tiled.** A stain in a tiled map repeats every tile: the wallpaper's one tide ring
   showed every 8 studs on every wall. Tiled maps stay calm. Stains come from a small varied atlas (6-8 types at 512
   with alpha) on thin flush card parts, placed by seeded rules where stains form: under sills, ceiling corners,
   pipes, lamps, floors. Vary scale, tint and spread; never the same image within about 12 studs; cap the cards per
   wall, per room and per map.
5e. **Blood is shared across maps.** Reuse Last Stop's blood decals with the same ids, no new uploads: splat
   123329288563384, pool 113257650686403, drag 94064921820824. Place them only at story spots: drags toward doors,
   pools where something happened, wall splats by broken doors. About 15-25 per map, varied in yaw, scale and
   transparency, kept 6+ studs from stations and spawns. Blackwell asked for them on 2026-12-12.
6. **Night metal.** A fully metallic surface reflects the dark sky and turns near-black. Big metal (roofs, towers,
   billboards) gets low metalness (about 0.35) or painted metal. Full metalness is only for parts under 3 studs.
   The client Look keeps Metal only on parts that have a variant.
7. **Lights, capped.** Add 1-2 hero shadow lights in key rooms (Look.LIGHTS + Look.HERO), within the map's
   shadow-caster cap. Blackwell allows 4 and Last Stop 4. Window glass that blocks a moon shaft gets CastShadow off.
8. **Wire it, then apply only that.**
   - `LookLibrary.apply(level, map)` runs in the map's build, after UserEdits.
   - A look change runs only apply() in Edit, holding TestLock, and never a full build. Full builds follow the
     rebuild.md diff-first rule.
9. **Check by size.**
   - One room: one before/after capture from the doorway.
   - Map-wide: 4 before/after pairs per map, the memory numbers, and ONE playtest-reviewer pass (review/map.md D-lines).
10. **Gotchas (look roll-out, 2026-12-13).**
   - Memory: Studio's GraphicsTexture tag counts the whole process and keeps its cache; the quality level doesn't move
     it. Budget from the image list (1024 colour ~0.7 MB, 512 ~0.35 MB), confirm on a device's Dev Console.
   - Colour maps stay near-white (mean >= ~0.83): brick at 0.74 darkened every brick wall ~25%.
   - Kit meshes often have CanQuery off and Box shells: raycasts can't place cards. Probe the real triangles
     (EditableMesh, loaded only when the probe crosses the part's box), 3-stud probes (kit walls are up to 2 thick).
     EditableMesh works in Edit only, so apply runs in Edit.
   - A whole-map apply takes ~10 min: task.spawn it, write progress to a _G status, poll with short calls.
   - Wallpaper/stains: decide per chunk by its down-facing area (ceiling beams), not by a vertical-share threshold.
   - Stain/blood cards: all 4 corners on the visible floor, never over Roof/Canopy decks, drags stop 1.5+ studs short
     of doors, cards stepped 0.004 apart (no shared plane), blood tinted dark maroon (~125,80,75, tr .1-.25) so it
     isn't bright red under warm lamps.
- Map air (fog, particles, backdrop, sound bed) is its own pass after the look: skill dawn-vfx "Map ambience layer" (per-map Look.MAPS AIR/GRADE + World/Mist STYLE; data generated from the plan + a read-only place dump).
