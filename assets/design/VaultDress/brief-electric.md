Build ONE new file `vault-dress-electric.js`: the ELECTRIC "element dressing" for our upgraded guns. In DAWN (Roblox co-op zombie survival, first person, dark night map) a gun put in the Vault Cell machine gets an element; its look must show it at three tiers WITHOUT hiding the player's weapon skin (skins are seamless textures wrapped over the gun's parts). The dressing is extra 3D pieces sitting ON the gun: charge hardware and live conduits wrapping its edges, more of the gun taken over at each tier.

FORMAT (strict, same as every kit in this project):
- Start with PAL + tools() copied verbatim from outbreak-kit.js, then ADD these PAL slots: Coil [0xb87333, 0.35, 0.7] (copper windings), Insul [0x1e1b2e, 0.8, 0] (dark insulator), Volt [0x9a6bff, 0.3, 0] (EMISSIVE: emissive 0x8a5cff, intensity 1.2: charged conduit glow), VoltHot [0xe9dfff, 0.2, 0] (EMISSIVE: emissive 0xd8c8ff, intensity 1.5: tiny hot nodes). Geometry ONLY BoxGeometry / CylinderGeometry (equal radii) / SphereGeometry via the B/C/S helpers. No other geometry, no CSG, no textures, no mesh scaling.
- 1 unit = 1 stud, Y up, barrel points -Z, origin = the gun's Grip marker: EXACTLY the gun space of the gun kits, so every piece lines up when we weld it onto the gun.
- Import the two reference guns from this project: the Pistol (outbreak-kit.js) and the Patriot (patriot-kit.js). Dress BOTH.
- For each gun a function returning a Group named e.g. "ElectricDress_Pistol" whose children are:
  - "T1", "T2", "T3": each holds ONLY the pieces that tier ADDS (we show T1, then T1+T2, then T1+T2+T3).
  - "MagT1", "MagT2", "MagT3": pieces sitting on the MAGAZINE (they drop out with the mag on reload). Never put mag pieces in T1-T3 and never bridge the mag-well seam.
    - Markers (empty Object3D via X()): "ArcA1"/"ArcB1".."ArcA3"/"ArcB3" (pairs of contact studs a spark jumps between: 1 at T1, 2 at T2, 3 at T3), "Spark1".."Spark3" (tiny crackle points, same order).
- End with: export const KIT = { ElectricDress_Pistol, ElectricDress_Patriot };

THE LOOK (our user is strict: depth, never flat paint, never "AI basic"; match the approved vault-dress-ice.js in placement, tier spread and part budgets):
- Charge grows from the MUZZLE back: copper Coil windings (rings of short rotated boxes or thin cylinders, 3-8 turns, wound around the barrel / handguard), Insul clamps holding them, thin Volt conduit lines running along the gun's edges and seams (chains of tiny boxes, routed like cables, with bends), small capacitor nodes (Insul cylinders with a VoltHot cap) at corners.
- A muzzle choke ring of 3-4 stacked Coil/Insul rings at T1, not covering the bore.
- Arc points: pairs of small VoltHot contact studs where our code throws tiny sparks between them (markers).
- TIER SPREAD: T1 ~20% (muzzle coil ring, a short conduit along the barrel top edge, one node), T2 ~55% (+ handguard windings, conduits along the receiver front edges, 2-3 nodes, MagT2 a conduit on the mag), T3 ~90% (+ receiver, stock / slide rear, grip sides, the most windings and nodes, MagT3 nodes on the mag). At most ~35% of the surface: skin between.
- NEVER cover: the sight line (front sight post, rear sight, top of any rail where an optic mounts: keep a 0.03 clear band), the trigger and the trigger guard inside, the palm side of the grip where the hand closes, the ejection port, the mag-well seam, the bore.
- Budget per gun: T1 <= 25 parts, T2 <= 45 more, T3 <= 70 more (rifle); about 60% of that for the Pistol.

VIEWER SCENE: dark background. A row per gun: the bare gun (Steel/Polymer as is), then T1, T1+T2, T1+T2+T3 side by side, right side to camera, barrels pointing left. Then each fully dressed gun 3/4 from upper right, and one first-person view from behind and above the grip (the player's view of the gun in hand) for T1 and T3. Show part counts per tier. Turntable toggle.

Build in this order: copy PAL/tools + the new slots, import the two guns, the Pistol dressing, the Patriot dressing, then the scenes. Then check your own renders for: pieces floating off the surface, pieces sunk inside the gun, anything on the sight line / bore / trigger / grip palm side, and windings that float off the barrel or cut into it. Fix what you find.
