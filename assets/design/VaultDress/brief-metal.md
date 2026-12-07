Build ONE new file `vault-dress-metal.js`: the METAL "element dressing" for our upgraded guns. In DAWN (Roblox co-op zombie survival, first person, dark night map) a gun put in the Vault Cell machine gets an element; its look must show it at three tiers WITHOUT hiding the player's weapon skin (skins are seamless textures wrapped over the gun's parts). The dressing is extra 3D pieces sitting ON the gun: heavy metal plating bolted over its edges, more of the gun taken over at each tier.

FORMAT (strict, same as every kit in this project):
- Start with PAL + tools() copied verbatim from outbreak-kit.js, then ADD these PAL slots: Chrome [0xd8dde4, 0.12, 0.95] (polished chrome plate), Plate [0x5d636c, 0.35, 0.85] (heavy brushed steel armour plate), Rivet [0x9aa1ab, 0.3, 0.9], Mag [0x2d3138, 0.5, 0.7] (dark magnetised steel), Edge [0xf4f7fa, 0.05, 1] (bright polished bevel). Geometry ONLY BoxGeometry / CylinderGeometry (equal radii) / SphereGeometry via the B/C/S helpers. No other geometry, no CSG, no textures, no mesh scaling.
- 1 unit = 1 stud, Y up, barrel points -Z, origin = the gun's Grip marker: EXACTLY the gun space of the gun kits, so every piece lines up when we weld it onto the gun.
- Import the two reference guns from this project: the Pistol (outbreak-kit.js) and the Patriot (patriot-kit.js). Dress BOTH.
- For each gun a function returning a Group named e.g. "MetalDress_Pistol" whose children are:
  - "T1", "T2", "T3": each holds ONLY the pieces that tier ADDS (we show T1, then T1+T2, then T1+T2+T3).
  - "MagT1", "MagT2", "MagT3": pieces sitting on the MAGAZINE (they drop out with the mag on reload). Never put mag pieces in T1-T3 and never bridge the mag-well seam.
    - Markers (empty Object3D via X()): "Filings1".."Filings3" (where dark steel filings drift and cling: 1 at T1, 2 at T2, 3 at T3), "Shine1".."Shine3" (polished glint points, same order).
- End with: export const KIT = { MetalDress_Pistol, MetalDress_Patriot };

THE LOOK (our user is strict: depth, never flat paint, never "AI basic"; match the approved vault-dress-ice.js in placement, tier spread and part budgets):
- Armour grows from the MUZZLE back: a reinforced muzzle collar, then bolted Plate armour strips over edges and corners (2-3 depths: plate, a Chrome bevel strip on it, Rivet heads), polished Edge bevels on corners, cut-out lightening holes in bigger plates (real recesses).
- Magnetised filaments: thin dark Mag spikes standing on a few edges like iron filings on a magnet (short, in tight fans), at T2+.
- TIER SPREAD: T1 ~20% (muzzle collar, a riveted strip on the barrel top front, Edge bevels at the front), T2 ~55% (+ handguard / slide front plates, more rivets, filings, MagT2 a plate on the mag base), T3 ~90% (+ receiver, stock / slide rear, grip sides, the heaviest plating, MagT3 riveted mag plates). At most ~35% of the surface: skin between.
- NEVER cover: the sight line (front sight post, rear sight, top of any rail where an optic mounts: keep a 0.03 clear band), the trigger and the trigger guard inside, the palm side of the grip where the hand closes, the ejection port, the mag-well seam, the bore.
- Budget per gun: T1 <= 25 parts, T2 <= 45 more, T3 <= 70 more (rifle); about 60% of that for the Pistol.

VIEWER SCENE: dark background. A row per gun: the bare gun (Steel/Polymer as is), then T1, T1+T2, T1+T2+T3 side by side, right side to camera, barrels pointing left. Then each fully dressed gun 3/4 from upper right, and one first-person view from behind and above the grip (the player's view of the gun in hand) for T1 and T3. Show part counts per tier. Turntable toggle.

Build in this order: copy PAL/tools + the new slots, import the two guns, the Pistol dressing, the Patriot dressing, then the scenes. Then check your own renders for: pieces floating off the surface, pieces sunk inside the gun, anything on the sight line / bore / trigger / grip palm side, and plates that float off the surface or sink into it. Fix what you find.
