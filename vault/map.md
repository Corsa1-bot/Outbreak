# Map 1 — "Last Stop" (1-star starter map)

Small, clean, easy to remember. Low-poly, simplistic, dark night with strong light pools. Footprint ~130 x 100 studs. Original names only.

## Why (research, 2026-11-20)
- Best-loved CoD maps (Kino, Der Riese, Nacht) are compact: a start room with windows, a few paid doors into 3-5 short distinct zones, one training loop, a landmark per zone, power off the main path, perks on the loop. Atmosphere over size.
- Low-poly readability: desaturated environment, ONE saturated accent for buyables (red), distinct zone silhouettes, 3-4 light pools, fog for depth, never pure black, spawns out of sightlines.

## Theme
Night roadside stop on an empty highway: gas station shop + service garage + pump forecourt + diner next door. Fog beyond the road; tree-line silhouettes; dead highway with a jackknifed truck closing each road end (map edge).

## Layout (zones, entry costs)
```
          [ ROAD — truck wreck west ]  ~~~~~~  [ truck wreck east ]
   +-----------+   +-------------------------------+   +-------------+
   |  GARAGE   |   |   FORECOURT (canopy, 4 pumps) |   |   DINER     |
   |  (Z2)     |===|   training loop (Z3)          |===|   (Z4)      |
   |  car lift |   +---------------+---------------+   |  booths,    |
   +-----+-----+                   |                   |  counter    |
         | door 750          debris 1000               +------+------+
   +-----+-------------------------+-------+                  | door 1250
   |        SHOP (Z1, start room)          |------------------+
   |  4 windows, counter, shelves          |
   +---------------------------------------+
              back lot + dumpsters (Z4 storeroom: POWER)
```
- **Z1 Shop (start):** existing start room re-dressed as a gas-station shop. 4 boarded windows. Counter, 3 shelf rows (low, never blocking windows), drinks fridge wall, register. Spawn inside.
- **Z2 Garage (door 750 from Shop):** service bay, car on a raised lift = landmark, tool walls, oil drums, 2 windows. Future wall-buy outline (shotgun) on the wall.
- **Z3 Forecourt (debris 1000 from Shop):** open canopy over 4 pump islands = the TRAINING LOOP (circle the pumps). Zombies ground-spawn from both road ends behind the truck wrecks and from the tree line (no windows). Canopy lights = the big orange light pool. Mystery box spot under the canopy (centre).
- **Z4 Diner (door 1250 from Forecourt OR Shop back corridor):** booths, counter with stools, jukebox, neon sign on the roof = second landmark. 3 windows. Perk machine shell by the counter. Back storeroom with the POWER switch (off the main path).
- Chokepoints: each doorway 6 studs wide. Every zone has one clear sightline back to the canopy.

## Palette + lighting pools
- Night sky blue-black, fog dark teal-grey (never pure black).
- Shop: cold white-green fluorescent (flicker 1-2 tubes).
- Garage: dim yellow work lamp + red tool chests.
- Forecourt: warm sodium orange from the canopy; canopy stripe washed red/white.
- Diner: warm amber inside; pink/red neon sign outside.
- Buyables accent: red (door cost labels, debris tape, power lever).
- Materials: 2-3 wall materials max (painted concrete block, corrugated metal, tile floor), chunky blocks, flat colours.
- Power: before power the Diner/Garage are dim (emergency red); `Workspace.Power = true` turns on the full lights + neon sign.

## Signage (original)
- Station: "LAST STOP GAS". Diner: "NITE OWL DINER" (neon owl). Price board with flipped digits.

## Kits (Claude Design)
- **Structure kit (Lane A):** wall/floor/ceiling modules, window frame (fits the plank window system), door (buyable, slides/swings open), debris pile (clears), canopy + pillars, pump island base, garage shutter + car lift, diner shell + booth bench base, roof parts, road, curb, truck wreck, fence, tree-line cards.
- **Props kit (Lane B brief, Lane A runs it):** shelves + products, drinks fridge, counter + register, oil drums, tool chests, tires, car on lift (body), pumps, stools, booths, jukebox, neon owl sign, station sign, price board, lamps/light fixtures, mystery box, perk machine shell, power switch box + lever, wall-buy chalk outline, dumpsters, trash bags, cones, clutter.

## Map design log
<!-- date — change — why -->
- 2026-11-20 — Lane B night look in `src/client/World/Look.luau` (source of truth, mirrored into Studio Lighting): ClockTime 0.2, Brightness 1.2, Ambient 34/40/46, OutdoorAmbient 46/56/62, Atmosphere density 0.36 teal-grey (52/66/68) haze 1.4, CC contrast 0.12 sat -0.12, Bloom 0.55/24/1.5. Per-zone CC tint (shop green-white, garage yellow, forecourt sodium, diner amber) tweens as you walk. Why: one readable night with light pools doing the work, never pure black.
- 2026-11-20 — Ambience: crickets bed + low wind (quieter indoors), hums on `Hum`-tagged fixtures within 45 studs, distant groans every 18-42 s while Playing, camera-following dust motes, `FogPatch` ground fog culled past 160 studs.
- 2026-11-20 — Night look retuned after play test: Ambient 96/104/112, Outdoor 100/112/120, EnvDiffuse 0.6, Exposure 0.6, Brightness 2 (Ambient ~35 rendered the room pure black).
- 2026-11-20 — Lane A built Level1 from `assets/design/Map1Structure/map1-structure.js` (279 parts) → `Build/BuildLevel`. Claude Design hit the account's 5-hour limit, so the kit is hand-authored in the same primitives format; re-run the brief in project "Last Stop Outbreak Map" and swap the file when it resets.
- 2026-11-20 — Zone graph: Shop → Garage (door 750), Shop → Forecourt (debris 1000) → Diner (door 1250). The garage shutter facing the forecourt is decor (closed) and there is no Shop→Diner corridor, so each zone has one entry (keeps Open logic simple).
- 2026-11-20 — Players only move in the buildings + forecourt + road; back lots are fenced and invisible PlayerWall parts (collide with players only, PathfindingModifier PassThrough) close the road ends and tree line. Window zombies spawn in the fenced back lots, forecourt zombies on the road behind the trucks (5-stud north-lane gap) and in tree-line gaps.
- 2026-11-20 — Doors sink into the floor, debris flings and fades; both stop blocking bullets once open (bullet check respects CanCollide).
- 2026-11-20 — Light pools placed under Level1.Props.Lights (tools/props/place_lights.luau) before the props kit, because Level1 had zero lights: shop 4 cold tubes (1 flicker, 2 hum), garage work lamp (only shadow caster indoors) + fill, canopy 4 sodium spots (1 shadow), diner 4 amber pendants; garage/diner power-gated with a red emergency light before power. Future lighting needs ~3x the first-guess brightness (canopy 5, tubes 2.2, work lamp 4, pendants 3.2); emergency red stays 0.9 or the room goes solid red. Fog volumes outside on 4 sides.
- 2026-11-20 — Props landed (Lane A hand-authored the kit to B's brief; PlaceProps -> Props.Dressing). Lighting order in Studio: BuildProps -> PlaceProps -> tools/props/place_lights.luau. B's Props.Lights stay the light source for tubes/canopy/pendants (panels hidden under the real fixtures); self-lit dressing props tuned in the pass (street light 5, owl 3, perk 2.4, jukebox/box/sign 2, fridge 1.6).
- 2026-11-20 — Props (Lane A covering for B while Claude Design is limited): 53-prop kit hand-authored to B's brief (`assets/design/MapProps/props-kit.js`), built with B's builder (moved to `src/server/Build/BuildProps.luau` so Rojo syncs it) and placed by `Build/PlaceProps` into `Level1.Props.Dressing` (85 placements). B's `Props.Lights` stay the light source: fixture props sit on B's light spots with their own lights stripped and B's placeholder panels hidden; neon owl, jukebox, perk machine, diner pendants and the work lamp carry B's PowerLight/PowerNeon tags.
- 2026-11-20 — Placement rules that mattered: second diner booth moved off the door→storeroom line; garage car lift runs along Z on the south half (window inside points + door path stay clear); pump heads grey (white blew out under the canopy spots); neon owl raised above the canopy line.
- 2026-11-20 — Collision audit (solid props within 5 studs of window inside points, buy spots, spawns): shop counter -> central island at (-4, 31.5) facing +Z (was on window 1_2's landing spot), ice chest off the garage doorway. Live in Studio; PlaceProps rows handed to Lane A. Neon glow parts at 60% in BuildProps, bloom 0.4/1.8.
- 2026-11-21 — Detail pass (same layout, nothing gameplay moved): one dispenser per pump island + bollards + pill islands, clad canopy pillars + fascia trims + soffit, station sign with real text; shop gondolas with themed stock + drop ceiling; diner tufted booths, ribbed counter, real menu, checker floor; garage sedan rebuilt + lift details + shelf restock; wainscot/rail/skirting on all interior walls. Style rules: `vault/building.md`.

- 2026-11-22 — "Too bright" fix (PRs #123, #124), all in `World/Look.luau`: Brightness 1.2, Exposure 0.35, Ambient 72/80/86, Outdoor 84/98/104, EnvDiffuse 0.45, Bloom 0.15/16/2.4, Atmosphere 0.32 (44/58/60) haze 1.1, CC contrast 0.16. Map lights graded by fixture name in `Look.LIGHTS` {brightness, range} (all ≤ 1, range 8-16; unlisted lights capped 0.8 / 8-16), shadows only `Look.HERO` (work lamp, canopy 1, 2 street lights = 4), emergency red 0.35, neon faces > 12 sq studs go plain. Power/Flicker take their "on" level from `Look.grade`. Exposure 0.1 made the road pure black; 0.35 keeps it dark teal. v2: add its fixture names to `Look.LIGHTS`/`HERO`.

## v2 rebuild (2026-11-22)
- Brief: `maps/LastStop/BRIEF.md` (2x area, 7 zones: + Car Wash tension lane, Motel + Laundromat pool loop, Drive-in joy set piece; dimmer light; real-scale c-store detail). Built with the `roblox-map-builder` skill; replaces Level1 in place.
- v1 audit (from Level1 source + log; Studio had another place open): every piece a Part box (279 structure + 53 hand props), no bevels, one colour per prop -> "AI shapes".
- v1: shop 40x30 with a counter island + 3 gondolas in the middle -> spawn room cramped; no clear entry zone.
- v1: every zone has ONE entry (garage, diner dead ends); the garage shutter to the forecourt is closed decor.
- v1: too bright because lights were tripled to beat a black ambient (Ambient ~100, Exposure 0.6, Brightness 2) -> flat, no pools. v2: low ambient + few dim lights.
- v1: forecourt open to the road + tree line -> long sightlines to every ground spawn; fences + invisible PlayerWalls are the border, back lots unused.
- v1: text in geometry (station sign, menu) -> v2 blank faces + SurfaceGui anchors only.
- v2 orientation kept from v1: road along the north (z ~ -48), forecourt between road and shop, spawn (0,0,26) facing -Z (north) toward the shop door.
- 2026-11-22 — v2 live (place v118): BuildLevel2 + LastStopHooks; play-test lessons: v1 terrain sat 1.6 studs over the new footprint (FillRegion air from y -4); thin precise wall meshes leak the navmesh at corners -> exact invisible box colliders from the layout; zombies need a path (not a straight chase) when the target is >4 studs higher; stair tops need a landing collider to join the gallery navmesh; Studio `require` caches modules, rebuild with fresh clones.
- 2026-11-23 Lane B: v2 read pure black outside -> `World/Look`: ClockTime 5.0 (pre-dawn: deep blue sky, stars) so the tree line/roofs are silhouettes (at 0.2 the sky was black and nothing read), Brightness 1.3, Ambient 86/94/104, OutdoorAmbient 108/124/140, fog 0.36 / 88,108,124 / haze 2, exposure per zone (`Look.EXPOSURE`: out 0.4, rooms 0.3). Map Metal -> SmoothPlastic on the client (914 parts rendered near black). Lamps unchanged (<= 1). Burnt wrecks (`*_w2`) are 28-grey rubber: dark by design.
- 2026-11-23 bullets: the v2 walls mesh (`Static_Walls_0`, Default fidelity) fills window/door openings -> shots died in 9/11 windows. `Modules/BulletPass` puts it + fences/rails/posts/poles/pines/glass/<1.5-stud parts in group BulletPass (Shot ignores it, server + client); `Structure.Colliders` are the bullet walls. Gap sweeps must probe `Structure.Colliders`, never the walls mesh: its Default hull fills openings, so a mesh-vs-collider sweep reports false "walls without colliders" (my 36/13-cell lists were all openings). Colliders come from every wall() in ls_map.py. Window probes: aim at y 4-8 (y 0-3 is the sill collider). New props that should pass: add to `BulletPass.PROPS` or tag `BulletPass`.
- 2026-11-23 streaming: client code that scans the map once misses what hasn't streamed in. Look's zone boxes were cached before their Bounds parts arrived (zero size), so the zone tint/exposure never switched; rescan when a zone model OR its part lands, skip part-less models and Level1.Windows (they carry Zone too), and let overlapping boxes pick the smallest. Roofs (`Static_Roofs_0`) are single-sided: sky shows from inside the garage/diner (Lane A).
- 2026-11-23 Neon clips to white when its colour is bright (concession lightbox 255,204,136 read pure white; the 62x28 drive-in screen glared). `Look.glowColor` caps every Neon part's brightest channel at `NEON_PEAK` 0.55 (`NEON_KEEP` ScreenGlow 0.3), authored colour kept in attr GlowBase; Power lights PowerNeon with the same capped colour. Car-wash zone (back lot + alley) exposure 0.42.
- 2026-11-23 Lane B r6 forest fog (#183): Atmosphere 0.55 / offset 0.15 / colour 60,74,88 / decay 44,54,66 / haze 2.6. The tree line fades from ~60-80 studs and haze swallows the far rows and the horizon (no hard card edges); the lots stay readable. Density alone left tips cut out against the sky: haze does the horizon blend. Neon peak for the drive-in screen 0.48 (0.3 read as a dim grey panel). `Look.LIGHTS` matches the exact fixture name before the digit-stripped kit name (WallPack3 has its own grade).
- 2026-11-24 (user): no open car doors, no mop bucket / wet-floor sign anywhere on the map.
- 2026-11-25 windows vs open ground: only Window_1_1, 1_2, 4_1, 4_2, 4_3 (outside = forecourt, zone 3) and 1_3 (zone 5) have outsides players can walk to; they get sealed when that zone opens (zombies then come from the other windows and the open ground; floor / ceiling breakouts were removed, user 2026-11-25).
- Street lamps (2026-11-27): the heads hang 21 studs up (glow y 22.08); a light under them needs range ~27 to pool on the road. StreetLight1/2 were 13 studs out in the road (z -51 vs -38).
- Drive-in lot fill lights (StreetLight3/4, 18 up, no fixture): own Look entries { 0.75, 22 }; the street-lamp 27 flooded the lot (2026-11-27).
