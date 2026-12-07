Build ONE new file `vault-dress-fire.js`: the FIRE "element dressing" for our upgraded guns. In DAWN (Roblox co-op zombie survival, first person, dark night map) a gun put in the Vault Cell machine gets an element; its look must show it at three tiers WITHOUT hiding the player's weapon skin (skins are seamless textures wrapped over the gun's parts). The dressing is extra 3D pieces sitting ON the gun: heat and fire eating into its edges, more of the gun taken over at each tier.

FORMAT (strict, same as every kit in this project):
- Start with PAL + tools() copied verbatim from outbreak-kit.js, then ADD these PAL slots: Char [0x241c18, 0.95, 0] (soot-black scorched crust), Ember [0xff6a1a, 0.4, 0] (EMISSIVE: emissive 0xff5a10, intensity 1: glowing molten seams), Heat [0xffc25a, 0.3, 0] (EMISSIVE: emissive 0xffb040, intensity 1.2: white-hot cores, tiny), Temper [0x3b4a8a, 0.35, 0.6] (heat-tempered blue steel), Gold [0xc8a24a, 0.35, 0.6] (heat-tempered straw gold). Geometry ONLY BoxGeometry / CylinderGeometry (equal radii) / SphereGeometry via the B/C/S helpers. No other geometry, no CSG, no textures, no mesh scaling.
- 1 unit = 1 stud, Y up, barrel points -Z, origin = the gun's Grip marker: EXACTLY the gun space of the gun kits, so every piece lines up when we weld it onto the gun.
- Import the two reference guns from this project: the Pistol (outbreak-kit.js) and the Patriot (patriot-kit.js). Dress BOTH.
- For each gun a function returning a Group named e.g. "FireDress_Pistol" whose children are:
  - "T1", "T2", "T3": each holds ONLY the pieces that tier ADDS (we show T1, then T1+T2, then T1+T2+T3).
  - "MagT1", "MagT2", "MagT3": pieces sitting on the MAGAZINE (they drop out with the mag on reload). Never put mag pieces in T1-T3 and never bridge the mag-well seam.
    - Markers (empty Object3D via X()): "Flame1".."Flame4" (small licking flames: muzzle top, vents, the hottest seam), "Ember1".."Ember3" (rising sparks), "Smoke1".."Smoke2" (thin heat smoke). The number = order of appearance: 1-2 at T1, the next at T2, the rest at T3.
- End with: export const KIT = { FireDress_Pistol, FireDress_Patriot };

THE LOOK (our user is strict: depth, never flat paint, never "AI basic"; match the approved vault-dress-ice.js in placement, tier spread and part budgets):
- Heat starts at the MUZZLE and the hottest parts and spreads back: heat-tempered bands (Gold -> Temper, 2-3 thin overlapping steps) on the barrel and muzzle end, then scorched Char crust over edges and corners (ragged, 2-3 depths, flaking: overlapping offset boxes, never one plate).
- Molten seams: thin Ember cracks running along panel edges and through the char (zig-zag chains of tiny boxes, a few branching), with Heat cores only at the hottest junctions.
- Blistered / bubbled steel at the muzzle: small clusters of squashed spheres (Char with an Ember one inside).
- Heat vents: 1-3 small slotted fins on the barrel / handguard at T2+ where flames lick out (markers there).
- TIER SPREAD: T1 ~20% (muzzle tempering ring, a few Ember seams at the front, light char on front top edges), T2 ~55% (+ handguard / slide front, more seams, char corners, vents, MagT2 scorch on the mag base), T3 ~90% (+ receiver, stock / slide rear, grip sides, the heaviest char + seams, MagT3 seams on the mag). At most ~35% of the surface: skin between.
- NEVER cover: the sight line (front sight post, rear sight, top of any rail where an optic mounts: keep a 0.03 clear band), the trigger and the trigger guard inside, the palm side of the grip where the hand closes, the ejection port, the mag-well seam, the bore.
- Budget per gun: T1 <= 25 parts, T2 <= 45 more, T3 <= 70 more (rifle); about 60% of that for the Pistol.

VIEWER SCENE: dark background. A row per gun: the bare gun (Steel/Polymer as is), then T1, T1+T2, T1+T2+T3 side by side, right side to camera, barrels pointing left. Then each fully dressed gun 3/4 from upper right, and one first-person view from behind and above the grip (the player's view of the gun in hand) for T1 and T3. Show part counts per tier. Turntable toggle.

Build in this order: copy PAL/tools + the new slots, import the two guns, the Pistol dressing, the Patriot dressing, then the scenes. Then check your own renders for: pieces floating off the surface, pieces sunk inside the gun, anything on the sight line / bore / trigger / grip palm side, and Ember seams that float off the surface or run as straight stripes. Fix what you find.
