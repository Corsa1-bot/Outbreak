# Claude Design brief: "Outbreak Map 1 Props"

Paste everything below the line into a new Claude Design project named **Outbreak Map 1 Props**.
Lane A runs it and commits the export (the kit `.js`) to `assets/design/MapProps/props-kit.js`.

---

Build a **low-poly 3D props kit** for a night-time roadside gas station + diner ("Last Stop", a co-op zombie survival map in Roblox). Same technical format as our earlier "Outbreak 3D game asset kit" project, which is already converted to Roblox Parts by a script, so follow these rules exactly.

## Hard format rules (the converter depends on them)
- One JS module: `export const KIT = { PropName: (THREE) => root, ... }` plus `export const PALETTE`. Every prop is a function returning a `THREE.Group` named exactly as the prop.
- Geometry: **BoxGeometry, CylinderGeometry with equal top/bottom radius, SphereGeometry only.** No other geometry, no CSG, no textures, no curves/lathe/extrude.
- **1 unit = 1 Roblox stud.** A player is 5 studs tall, door openings are 6 studs wide x 8 tall. Y up, the prop's **front faces -Z**.
- **Origin = centre of the prop's footprint on the floor** (y = 0 is the floor), so it can be dropped straight onto the map. Wall-mounted props: origin = centre of the back face, front faces -Z.
- Every mesh has a short `name` (e.g. `Leg1`, `Door`, `Screen`). Material = a **palette slot name** (below), never a raw colour.
- Each prop's top-level children are named groups. Use one group `Body` for static parts. Moving or special parts get their own group: `Lever` (power switch handle), `Lid` (mystery box lid), `Blades` (fan). Light-emitting faces go in a group `Glow` and use a `*Glow` slot.
- **Markers** = empty `Object3D` with a name and no children: `Light` (where we put a PointLight/SpotLight), `Prompt` (where the E prompt sits for buyables), `Sound` (hum/buzz source). Put one `Light` marker in every prop that emits light.
- Keep it **cheap**: most props 4-25 meshes; nothing over 60. Chunky, readable silhouettes; no tiny detail that disappears at 20 studs.
- Build in **this order** and don't stop after the first few: go ahead and build all of them now.

## Look
Simplistic, clean low-poly with flat colours, slightly chunky proportions, consistent bevel-free blocks. Desaturated, slightly worn night palette; ONE saturated accent = red, used only on buyables (mystery box trim, power lever, wall-buy chalk, debris tape). Neon/light parts are the only bright colours. Match our zombie/weapon kit (same flat-colour block style). Original designs and names only.

## Palette slots (name: hex, roughness, metalness)
```
Concrete: #6b6a64 0.95 0     ConcreteDark: #44433f 0.95 0   Tile: #8d8b80 0.8 0
MetalPaint: #5d6a6e 0.6 0.3  MetalDark: #2f3437 0.55 0.4    Steel: #8a8d90 0.45 0.4
Rust: #6e4630 0.9 0.1        Wood: #5a4532 0.85 0           WoodDark: #3b2d22 0.9 0
Plastic: #c9c4b4 0.7 0       PlasticDark: #2b2c2a 0.75 0    Rubber: #1d1d1d 0.95 0
Vinyl: #7a2a2a 0.6 0         Chrome: #b8bcc0 0.25 0.8       Glass: #2a3a44 0.1 0.2 (opacity 0.45)
Cardboard: #8b6f4a 1 0       Paper: #b9b39f 1 0             Trash: #1e2221 0.9 0
Red: #a3221c 0.6 0           Yellow: #b8902a 0.6 0          Teal: #3f6b66 0.7 0
Chalk: #d9d4c4 1 0           Tape: #c23b22 0.7 0
LampGlow: #ffd9a0 emissive   TubeGlow: #dff5e8 emissive     NeonPink: #ff4f8b emissive
NeonRed: #ff3b2f emissive    NeonBlue: #4fc3ff emissive     ScreenGlow: #9fe0c0 emissive
```

## Props (build all, in this order)

### Shop (start room)
1. **ShopShelf** - double-sided low shelf unit 8 x 4.5 tall x 2.5 deep, 3 shelves, end caps; filled with blocky products (rows of boxes/cans in Cardboard/Red/Teal/Yellow/Plastic). Must stay below window height.
2. **ShopShelfWall** - wall shelf 8 wide x 7 tall x 2 deep with 4 shelves of products (back-face origin).
3. **DrinksFridge** - 3-door glass fridge 9 x 8 x 3, Glass doors, coloured bottle rows inside, `Glow` strip at the top (TubeGlow), `Light` marker inside, `Sound` marker (hum).
4. **ShopCounter** - L-shaped checkout counter 10 x 3.5 x 3, Wood top, MetalPaint front panels.
5. **Register** - cash register + small screen (ScreenGlow) + card reader, sits on the counter (origin = its own base).
6. **CounterRack** - small candy/gum rack 2 x 2 x 1 for the counter.
7. **CeilingTube** - fluorescent ceiling fixture 6 x 0.4 x 1 with 2 tubes (`Glow` TubeGlow), `Light` marker under it. (origin = top centre, hangs down -Y; say so in a comment).
8. **IceChest** - "ICE" freezer chest 5 x 3.5 x 2.5, Plastic white with a Teal stripe.
9. **Atm** - ATM box 2.5 x 6 x 2 with a ScreenGlow screen and keypad.
10. **MopBucket** - yellow mop bucket + mop, small clutter.

### Garage (service bay)
11. **CarLift** - two-post lift 14 x 9 x 5: posts, arms, Yellow/Red safety stripes.
12. **LiftCar** - boxy original hatchback body 13 x 5 x 6.5 (doors, windows in Glass, wheels as cylinders, headlights), sits on the lift arms (origin = bottom of body, not wheels on floor). Landmark, make it the most detailed prop (<= 60 meshes). Faded Teal paint, one Rust door.
13. **ToolChest** - rolling tool chest 4 x 5 x 2, Red with drawers + Chrome handles.
14. **Workbench** - 8 x 3.5 x 3 bench with vice, pegboard back panel (wall origin) with a few hanging tools.
15. **OilDrum** - 55-gal drum 2.2 dia x 3 tall, ribbed, Rust/MetalPaint; also **OilDrumStack** (3 drums, one on its side).
16. **TireStack** - 3 stacked tires (Rubber cylinders with a hollow look via a dark inner disc).
17. **WorkLamp** - clamp work lamp on a stand 6 tall, `Glow` LampGlow bulb, `Light` marker (aimed down -Y and -Z).
18. **GarageShelf** - metal rack 8 x 7 x 2 with boxes, cans, a battery.
19. **Jack** - floor jack (low, chunky, Red).

### Forecourt (canopy + pumps, training loop)
20. **FuelPump** - original boxy fuel pump 2.5 x 6.5 x 2, ScreenGlow display, nozzle holster + hose (cylinders), Red/Plastic panels, small price strip. Must read as a pump from 30 studs.
21. **PumpIsland** - concrete island 12 x 0.6 x 3 with two yellow bollards at the ends (pumps sit on it).
22. **CanopyLight** - recessed square canopy light 3 x 0.3 x 3 (`Glow` LampGlow), `Light` marker under it (origin = top centre).
23. **StationSign** - tall roadside pole sign 4 x 16 x 1: "LAST STOP GAS" as block lettering (each letter a few boxes, Plastic on a Red panel) + a **PriceBoard** section underneath with 3 rows of flip-digit blocks. `Glow` for the backlit panel (LampGlow, dim), `Light` marker.
24. **TrashCan** - forecourt trash can with a windshield-squeegee bucket on its side.
25. **AirMachine** - small air/water machine 2 x 4 x 1.5, Red.
26. **TrafficCone** - cone (stack of cylinders) with a reflective band.
27. **Bollard** - single yellow bollard 0.8 dia x 3.

### Diner
28. **DinerBooth** - booth pair facing each other 6 x 4 x 7: Vinyl seats + backs, Wood table on a Chrome post.
29. **DinerCounter** - long counter 14 x 3.5 x 3: Tile top edge, Chrome trim, pie display case (Glass dome made of boxes) on top.
30. **BarStool** - chrome stool with a Vinyl round seat (cylinders).
31. **Jukebox** - original rounded-top jukebox 3 x 5.5 x 2 built from boxes + a half-cylinder top, NeonPink/NeonBlue `Glow` strips, `Light` + `Sound` markers. Second landmark indoors.
32. **NeonOwlSign** - roof sign 12 x 7 x 1: "NITE OWL" block letters (NeonPink) + a simple geometric owl head (NeonBlue eyes, NeonRed outline bars) on a MetalDark frame; `Glow` group, `Light` marker. Original design.
33. **DinerPendant** - hanging pendant lamp (cone shade from stacked cylinders), `Glow`, `Light` marker (origin = top).
34. **NapkinSet** - table clutter: napkin box, salt/pepper, ketchup bottle (tiny, 1 x 0.5 x 0.5).
35. **MenuBoard** - wall menu board 6 x 3 (lines of Paper blocks), back-face origin.

### Buyables / shells (gameplay objects; Lane A wires them)
36. **MysteryBox** - wooden crate 5 x 2.5 x 2.5 with Chrome corners, red stencil band (Red), a `Lid` group hinged at the back edge (separate so it can open), a `Glow` strip under the lid (LampGlow, faint), `Prompt` + `Light` markers. Should feel special but fit the style.
37. **PerkMachine** - vending-machine shell 4 x 7.5 x 3: big front panel (`Glow` NeonBlue), coin slot, dispenser tray, round logo plate (blank, we add the logo later), `Prompt` + `Light` + `Sound` markers.
38. **PowerSwitch** - wall-mounted breaker box 3 x 4 x 1 (MetalPaint, warning stripes Yellow), with a `Lever` group (Red handle on a pivot at the box centre, pointing UP = off), `Prompt` + `Light` (small Red indicator) markers. Back-face origin.
39. **WallBuyOutline** - chalk outline of a shotgun on the wall: thin Chalk boxes (0.05 thick) tracing a shotgun silhouette ~5 x 1.5, plus a small Chalk price box underneath. Back-face origin. `Prompt` marker.
40. **DebrisTape** - a strip of red/white Tape boxes and a hanging "KEEP OUT" plate to drape over debris piles (6 wide).

### Outside + clutter
41. **Dumpster** - 7 x 5 x 4 dumpster, Teal, two lids, wheels.
42. **TrashBags** - pile of 3-4 bags (squashed spheres in Trash).
43. **Pallet** - wooden pallet 4 x 0.5 x 4, plus **PalletStack** (3 pallets + a Cardboard box on top).
44. **CardboardBoxes** - stack of 3 boxes of different sizes with tape strips.
45. **WetFloorSign** - yellow A-frame sign.
46. **StreetLight** - roadside street light 16 tall with an arm and a head (`Glow` LampGlow, `Light` marker under the head).
47. **WoodFence** - 8-wide wooden fence section 4 tall (planks + 2 posts) for the back lot.
48. **PhoneBooth** - old payphone on a post with a small hood (landmark at the back lot corner).
49. **Newspaper** - newspaper box (Red) with a Glass window.
50. **WallPoster** - flat poster 2 x 3 (Paper + a few coloured blocks as the "image"), back-face origin, + **WallClock** (round, Plastic, 1.5 dia).

Finish with a short summary listing every prop name and its bounding size in studs.
