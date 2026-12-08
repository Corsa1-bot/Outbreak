# Lessons: map, props, lighting, colliders (map pipeline: map-building.md, preship.md)

- CeilGrid ceilings are lattice MeshParts with no collision: the shop has one invisible solid slab (Services/CeilingCaps, 0.9 under the grid). CanQuery can't be off on a colliding part. Thin roof meshes: client World/CeilingGuard stops upward speed.
- Invisible colliders (Colliders.WallNNN) stand in for mesh walls with no collision; treat them as blocking in raycasts. Every invisible collider must stand behind something visible (the pool ring Fence029-032 had nothing): remove from ls_map.py + anchors.json + LastStopHooks AND the place.
- Climb-over: every edge near a barrier needs player-only cover to y 24 with no gap >= 1 stud (player body 1.46 x 1.0; JumpHeight 4, Ground Slam ~6). Remodel.climbCaps adds SealCaps + edge caps. Scan: Blockcast (CollisionGroup "Players", 0.5-wide box at top+0.2..5) across every thin collider with a top of 4-13 in a Play server.
- Box spots are hand-placed handles (workspace.Map.BoxSpots): moving one = Edit + save_place + the Config/Box fallback.
- A SpotLight under a cabinet lit the walls, never the worktop below: a low PointLight (~0.85 studs over a work surface) makes the pool. Check light pools in a Play capture.
- Blender kit renders seen from the front (-Z): prop +X is screen LEFT. Place left/right details by screen side before modelling (the bunker came out mirrored).
- No red streaks/patches on props (read as blood, moderation history): rust = 'laminate' brown, soft and wide.
- Underground rooms: carve terrain air well above the ceiling (voxel smoothing pulls a box top ~2 studs down); a heightfield mound must not keep faces across a doorway.
- Round 20 'purple sun' = tint the sky's own disc + grade/ambient/fog, never a drawn overlay moon. Boss rain: never switch all rain off on a camera roof check; wrap the drop box round the camera, land per column.
- Glass material hides every transparent part + particle behind it (Vault Cell coolant vanished): see-through tubes = SmoothPlastic + Transparency, the fill opaque Neon.
- A sloped collider box (stair shaft walls/ceiling) pokes its square-cut end past where the slope stops (5 studs into the bunker room = invisible walls at the stair foot): build slopes as upright 1-stud slices that end at the wall, then probe every collider's world AABB against the room it ends in.
- A machine on a placeholder's spot: check which way the placeholder faced before building on it (the Vault Cell faced the back wall: front must face the way players arrive).
- Landmarks that make a station stand out = real hardware (a painted steel sign on chains, a pendant lamp, a roof duct / beacon, cables to a wall box, survivor spray paint), not shapes made of light: neon pylons, neon sign frames and a glowing floor ring "looked wayyyy too AI". Only a bulb or beacon glows; check that nothing hanging in front (a lamp cord) cuts the sign from the entrance.
