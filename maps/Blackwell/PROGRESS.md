# Blackwell (Map 2) build progress  (compaction-safe; newest last)
- Tools: bw_kit (palette+kitlib), bw_place (Item/prop/wall/loose), bw_preview.py <zone> <shots>, bw_check.py <zone> (FLOAT/SUNK/CLIP/DOOR/WALK/TRIS/DEGEN).
- Z1 stair hall (bw_z1 = bw_elev + bw_hall + bw_hall_props): DONE, checker CLEAN, stairs fixed (RET 9.8..22, CEN 9.8, solid flights).
- Shells + roofs + ground (bw_shell, bw_map): 40 rooms on 4 levels (F1 0, F2 16, BS -18, SB -46); flat roofs drop their eave/plate where a taller block abuts.
- Zones Z2-Z9 + garden/front drive/exterior (bw_zones): DONE. bw_check CLEAN on the whole map (10 walk routes, 0 clip/float/flip).
- Budget: 415k -> 227k placed tris (bw_kit LOD caps on bevels/sides, _cull hidden faces, cheap balusters, fewer dupes). Never raised.
- Export: `sh export.sh` -> EXPORT_OK 226,873 tris, 297 kit props, 473 rows, 108 static chunks, 252 hooks (doors, debris, zwindows,
  stations, zones, lights). Pre-ship per-prop gate PRESHIP_OK (preship.json). Hooks: `python hooks_lua.py`.
- Left (needs the user / Studio): create the Map 2 place, upload the kit (SETUP.md 5), assemble in Studio, sweep, playtest-reviewer per zone.
