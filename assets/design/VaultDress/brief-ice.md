Build ONE new file `vault-dress-ice.js`: the ICE "element dressing" for our upgraded guns. In DAWN (Roblox co-op zombie survival, first person, dark night map) a gun put in the Vault Cell machine gets an element; its look must show it at three tiers WITHOUT hiding the player's weapon skin (skins are seamless textures wrapped over the gun's parts). The dressing is extra 3D pieces sitting ON the gun: frost and ice growing over its edges, more of the gun taken over at each tier.

FORMAT (strict, same as every kit in this project):
- Start with PAL + tools() copied verbatim from outbreak-kit.js, then ADD these PAL slots: Frost [0xe6f6ff, 0.55, 0] (matte white rime), Ice [0xa8dcff, 0.12, 0.05] (clear glassy ice: make its material transparent, opacity 0.55), IceDeep [0x4fb0f0, 0.2, 0.05] (deep blue core of thick ice, opacity 0.7), Glint [0xf4fbff, 0.1, 0] (tiny bright highlights). Geometry ONLY BoxGeometry / CylinderGeometry (equal radii) / SphereGeometry via the B/C/S helpers. No other geometry, no CSG, no textures, no mesh scaling.
- 1 unit = 1 stud, Y up, barrel points -Z, origin = the gun's Grip marker: EXACTLY the gun space of the gun kits, so every piece lines up when we weld it onto the gun.
- Import the two reference guns from this project: the Pistol (outbreak-kit.js) and the Patriot (patriot-kit.js). Dress BOTH.
- For each gun a function returning a Group named e.g. "IceDress_Pistol" whose children are:
  - "T1", "T2", "T3": each holds ONLY the pieces that tier ADDS (we show T1, then T1+T2, then T1+T2+T3).
  - "MagT1", "MagT2", "MagT3": pieces sitting on the MAGAZINE (they drop out with the mag on reload). Never put mag pieces in T1-T3 and never bridge the mag-well seam.
  - Markers (empty Object3D via X()): "Vapour1".."Vapour4" (where cold vapour should fall off the gun: barrel underside, muzzle, mag base, each with userData.tier = the tier it starts at) and "Glint1".."Glint3" (small sparkle points, userData.tier).
- End with: export const KIT = { IceDress_Pistol, IceDress_Patriot };

THE LOOK (our user is strict: depth, never flat paint, never "AI basic"):
- Ice grows from the MUZZLE end backwards and from EDGES and CORNERS inwards, like frost creeping over cold steel: rime crust (Frost) that hugs top edges and corners in 2-3 depth steps (0.006-0.03 thick, ragged outlines built from overlapping offset boxes, never one plate), clear ice (Ice) build-ups over the crust, and deep ice (IceDeep) only where it is thickest.
- Crystal clusters: 3-7 thin sharp shards per cluster (long thin boxes rotated at different angles, 2-3 lengths, a Glint sliver on one or two), growing OUT along the surface normal from corners and edges. Never a regular spike row.
- Icicles hanging from undersides (barrel, handguard, trigger guard front, mag base): stacks of 3-5 shrinking boxes, slightly bent, different lengths.
- A frozen rime ring around the muzzle that does NOT cover the bore (the bullet comes out there).
- TIER SPREAD (share of the gun's length from the muzzle, and what it covers):
  - T1 (~20%): muzzle ring + front end of the barrel / front sight area, 2-3 small crystal clusters, 1-2 short icicles, a thin rime on the top edges of the front. Subtle: the gun still reads 90% skin.
  - T2 (~55%): + handguard / slide front half, top edges of the receiver front, a bigger cluster, more icicles, MagT2 rime on the mag base plate.
  - T3 (~90%): + receiver, rear edges, stock / back of the slide, grip SIDES (not the palm side), thick clear ice slabs on two or three corners, the biggest crystal clusters, MagT3 crystals on the mag. Still at most ~35% of the visible surface: the skin must show between.
- NEVER cover: the sight line (front sight post, rear sight, top of any rail where an optic mounts: keep a 0.03 clear band), the trigger and the trigger guard inside, the palm side of the grip where the hand closes, the ejection port, the mag-well seam, the bore.
- Budget per gun: T1 <= 25 parts, T2 <= 45 more, T3 <= 70 more (rifle); about 60% of that for the Pistol.

VIEWER SCENE: dark background. A row per gun: the bare gun (Steel/Polymer as is), then T1, T1+T2, T1+T2+T3 side by side, right side to camera, barrels pointing left. Then each fully dressed gun 3/4 from upper right, and one first-person view from behind and above the grip (the player's view of the gun in hand) for T1 and T3. Show part counts per tier. Turntable toggle.

Build in this order: copy PAL/tools + the new slots, import the two guns, the Pistol dressing, the Patriot dressing, then the scenes. Then check your own renders for: pieces floating off the surface, pieces sunk inside the gun, anything on the sight line / bore / trigger / grip palm side, and flat single-plate crust. Fix what you find.
