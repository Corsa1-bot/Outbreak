# Last Stop: play-test review (review 16, FULL 7-zone walk for the final PASS, place through PR #262)

MAP: Last Stop  VERDICT: **FAIL**  (zones walked: 7/7, six-view stops: 25, images: 161)

Three visual FAILs, one class each. Everything changed since the last full walk was seen in person and passes, except the single laundry washer. The scripts find nothing: no floats, clips, leaks, wedges or blocked routes.

| Zone | Verdict |
|---|---|
| Z1 Shop + garage | **FAIL**: Gondola2D_s1 end-cap art (a placeholder "image" icon and a car picture) |
| Z2 Diner + storeroom/power room | **FAIL**: the checker floor stops 13.5 studs short of the east wall |
| Z3 Car wash | PASS |
| Z4 Laundry / Lane | **FAIL**: the single washer faces the wall |
| Z5 Motel + pool | PASS |
| Z6 Drive-in | PASS |
| Z7 Back lot / Street + outskirts | PASS |

E2 and E3 were skipped as asked.

## Step 0: Studio sweep (Edit, `tools/review/sweep.luau` pasted whole)
`SWEEP HITS: 2 hits (route=2); 836 props, 8 statics, 12 routes`
- `HIT route Buy_Door_CarWash @ (40.0, 0.5, 4.0) no path for agent r1.8 (NoPath)`
- `HIT route Buy_Door_Diner @ (38.0, 0.5, -24.0) no path for agent r1.8 (NoPath)`

Both buyables sit behind closed paid doors in Edit. These are the known false alarms. There are 0 float, clip, wallbuy, rail, window, landing or terrain hits.

## How this run was done
- **TestLock:** "A" was kept for the run and cleared to nil in Edit at the end.
- **Start:** Client fired `Remotes.Party:FireServer("Solo","LastStop")`.
- **Server setup:**
  - DevGod = true. A loop kept MaxHealth/Health at 1e6 and cleared Zombies.
  - FireRateMult 0.001.
  - The 9 Kind=Door/Debris models were sunk with CanCollide/CanQuery off, and every zone was set Open.
- **Client setup:** ScreenGuis were turned off. A RenderStep hid the rig, `Camera.Arms` and the viewmodel SurfaceGuis.
- **Walk:**
  - `Humanoid:MoveTo` with a 6 s limit per waypoint.
  - At each stop: `screen_capture` with camera_position/look_at, eye height 4.6, views N/E/S/W plus down 35° and up 30°.
  - There was one teleport, back into the already-walked shop, for the two gondola close-ups.
- **Route:** shop, garage, forecourt, diner, power room, laundry, motel courtyard and pool (both stair wedge tests), drive-in, gate, back lot, car wash (in through the north door, through the dryer, mitter, brush and spray arches, out the south door), forecourt, street, outskirts.
- **Power:** I pulled the PowerLever myself through the real ProximityPrompt (E), and Power went true.
  - Fuse box lamps lit (`1795499846729-0cb7ff`).
  - Diner pendants on (`1795499848413-oipq6k`).
  - Drive-in screen lit (`1795500296725-wn654r`).
  - Owl neon reads (`1795500666227-tqd6a0`).
- **My own mistake during setup:** restoring the DoorFrame8 frames after a bad sink left them CanCollide=true. That blocked the garage door once. In Edit the frames are CanCollide=false, so I set them back and re-walked the door clean. This is not a map finding.
- **Teardown:** loop off, RenderSteps unbound, my Play stopped, TestLock nil (checked in Edit).

Image dir: `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`, files `mcp-Roblox_Studio-blob-<id>.jpg`.

## FAIL findings (fix by class)

### [C1] Z1 shop: Gondola2D_s1 end-cap header art
- **North end (-17, 5.5, 36.1):** the header shows the generic "image" icon (orange sun over black mountains). It reads as a missing texture or placeholder.
  - img `1795500803524-hpes3z` (close).
  - Also seen in `1795499436678-8cmlyn` (stop (-10,37) W).
- **South end (-17, 5.5, 25.9):** the header is a white car silhouette on navy. That is the "car-picture display" from the r6 feedback log.
  - img `1795500810989-aq8dgq`.
- **Source:** the art comes from `Gondola2D_s1_Glow_print` / `_Glow_label`, atlas `rbxassetid://114267176498698`.
- **Fix:** give both s1 headers real product ads, the way Gondola2D_s2 already has a burger (north) and a starburst SALE (south).
- **Same class elsewhere:** Gondola2D_s2 is fine.
  - The flyer prop with a blue box and a yellow dot reads the same placeholder way. Instances:
    - laundry west wall: `1795499894792-e1hnbg`
    - laundry window wall: `1795499920274-uttyjq`
    - power room north wall (73,-6): `1795499805162-oismzw`
  - Swap that flyer's photo block for a face, pet or "MISSING" print.
  - Check every user of that atlas region.

### [C4 / floor finish] Z2 diner: the checker floor stops mid-room
- **What's wrong:** `Static_Floors_0_C1` (the black tiles) covers only x 40.5..66.5, z -39.5..-7.5 (26 x 32). The diner interior runs to x ≈ 80.
  - Everything east of x 66.5 is plain green: the jukebox, the Grinder board and the laundry door area.
  - The edge shows as a stepped tile line across the open floor. It is visible with power off and on.
- **img:**
  - `1795499754298-wx6zrj` (power off)
  - `1795499856877-n68qo4` (power on)
  - `1795499725698-3y5v5e` (d2 S)
  - `1795499896576-kjlsnb` (seen from the laundry door)
- **Fix:** extend the diner checker to the walls. That means x 40..80, z -40..-6, minus the power room footprint, and cut it at the partition, not mid-floor.
- **Same class:** the shop checker leaves a ~1.5-stud plain strip along the east wall at x 22..25 (`1795499408629-rzgpx8`, bottom). Minor, but fix it in the same pass.
  - The laundry, the car wash tunnel and the garage are fully finished.

### [C1/A3] Z4 laundry: the single washer is backwards
- **What's wrong:** `Washer_s1` at pivot (95.0, -37.5) has LookVector (0,0,-1), so its door faces the wall at z -39.
  - The four island washers face (0,0,+1), and from the room they read fine with portholes.
  - From the room you see a blank box with a teal console.
- **img:** `1795499921908-z8ruxq`; compare the island in `1795499920274-uttyjq`.
- **Fix:** yaw it 180° so the porthole faces +z into the room, with its back about 0.05 off the wall.
- **Same class:** I checked the other wall appliances (DryerStack ×3 facing -x into the room, VendPair, jukebox, lockers, coolers). Only this one is wrong.

## Things changed since the last full walk (all seen in Play)
- **Shop coolers:** PASS.
  - The two banks butt together with end caps, and the top trim is one straight run at a single height.
  - img `1795499433528-nicbgx` and `1795499435112-rzwse9`.
- **Coachgun board (24.5, 5.4, 28):** PASS.
  - It is flush, the rays are 25/25 at 0/±40°, and the buyer spot is clear.
  - img `1795499408629-rzgpx8`.
- **Slush machine:** gone. PASS (`1795499414896-vut5br`, `1795499413296-n3hif0`).
- **Garage blood above the tool chests:** PASS.
  - Rays: 25/25 front, 25/25 at +40°, 5/25 at -40° (the open lid, carried).
  - img `1795499544038-tmk3qq`.
- **Diner blood 0.5 higher:** PASS.
  - Rays are 25/25 at all angles (review 15 had 20/25 front).
  - img `1795499689833-c78n6j`.
- **Car wash:** PASS.
  - The Patriot board (46.5, 6.4, 45) is flush at 25/25.
  - "DON'T GO IN" sits on the north wall above a wainscot that matches the sides.
  - img `1795500528333-g8990x`, `1795500530183-r787y0`, `1795500555081-esgsuu`.
- **Laundry:** the island is PASS (`1795499920274-uttyjq`). The single washer is FAIL (above).
- **Back-lot sedan (44, 61):** PASS.
  - It is a burnt wreck with a smoke column, set square in the lane.
  - The lane is open on both sides: 6.95 studs south and 4.95 north. I walked both.
  - img `1795500423353-uxg0k1`, `1795500494567-kpg0h6`.
- **Blue dumpster (8, 60.5):** PASS. It is grounded, with blood at the base (`1795500489151-umszwk`).
- **Pool lounger along the gallery:**
  - The gallery walkway at z -12.5 is clear from x 96 to 120. Lounger (102,-9) sits poolside between the columns.
  - Lounger (127.2,14.1) leaves the poolside walk passable.
  - PASS. img `1795500138033-mlz0uf`, `1795500161849-qtg5ic`.
- **Motel corner fence panel (≈139, 45.5):** PASS.
  - It closes the nook between the building and the stair end.
  - A doubled post at the building edge reads OK.
  - img `1795500267359-zehw6f`, `1795500273175-t9m8e4`.
- **Drive-in pickup (102, 61.5):** PASS. It is grounded (`1795500298575-2ckrgg`, `1795500304309-ms3jmp`).

## Scripted sweeps (in Play, Server, read-only)
- **Escape flood fill:**
  - Probe: 2x3x2 GetPartsInPart on a 1-stud grid over x -82..182, z -82..132, from the spawn, with all doors open.
  - Result: 19,594 cells reached, all inside x -60..164, z -67..118.
  - **0 leaks** to the border.
  - All 7 zones are reachable: shop, garage, forecourt, diner, laundry, motel/pool, drive-in, back lot, car wash and street.
- **Wall-buy boards (7/7):** every board is flush (0.00 to the wall).
  - Front rays are 25/25 on all seven, and every buyer box is clear.
  - The only miss is the Grinder (MG) at +40°, 0/25: that eye point is inside the power-room partition, so it's room-edge noise.
- **Wall decals (21 + PowerSpray):** every one is 0.06..0.11 off its wall.
  - Front rays are at least 23/25 on all of them, except Sign_aisle0w at 0/25. That is the hanging aisle sign, carried noise.
  - Blood_dinWall is now 25/25.
- **Stair wedge tests:**
  - **Stair A (88.5, -2.5):** the foot is at z +5 and the underside is closed. The south end stops the player at z -10.7 and the east panel at x 91.4.
  - **Stair B (127.5, 41):** it runs along x, foot at the west. It is closed by C7 panels (south side and east end x 134.75) and by Wall120 to the north.
  - No wedge on either. img `1795500068101-glc7af`.
- **Float, clip, rails, windows, landings, terrain:** 0 hits (Edit sweep).

## Minor notes (not blocking)
- **Z2 + Z5, pallets:** the wood pallets go pure black in unlit areas.
  - Places: the diner before power (57,-22), and the courtyard gallery mouth (≈103,-3) and (≈110,-8).
  - They read as a hole or blob (D2). img `1795499691550-lxy19x`, `1795499979722-xzk422`, `1795500134066-4goshy`.
  - Fix: lift their albedo, or move the diner one behind the counter.
- **Z3, floor drains:** the drain grates in the car wash are pure black rectangles, and at grazing angles they shimmer to thin lines (`1795500562549-p0apdk`, `1795500594113-wipwcu`). Give them a dark-grey grate texture.
- **Z3, Patriot board:** the dryer arch still hides part of the Patriot from the middle of the tunnel lane (carried). It reads fully from the side door (`1795500555081-esgsuu`).
- **Z6, drive-in screen:** the screen image is a flat pale-blue field with a black mountain silhouette. It works, but it's the same "mountain" motif as the placeholder icon. A film still would sell it better.
- **Carried from earlier reviews:** the review 11-13 list (the cooler canopy V notch is gone now).

## BLOCKED routes
None. Every stall was a straight-line MoveTo into an expected solid, and I re-routed around each one:
- the pump-island pocket at (0.6,-18.6);
- the teal sedan at (29.6,-36.6);
- the parked wagon at (126,95);
- the north laundry wall when aiming for the window instead of the door at x 92..99.

## Captures (blob ids)
| Stop | Position | N | E | S | W | Down | Up |
|---|---|---|---|---|---|---|---|
| Z1 shop s1 | 17,27.5 | 1795499413296-n3hif0 | 1795499408629-rzgpx8 | 1795499416495-xnseu0 | 1795499414896-vut5br | 1795499418277-p7uqoz | 1795499419912-hd7f8x |
| Z1 shop s2 coolers | -10,37 | 1795499433528-nicbgx | 1795499440195-25uzpn | 1795499438396-ozj0ex | 1795499436678-8cmlyn | 1795499441745-9ekcbs | 1795499435112-rzwse9 |
| Z1 shop s3 west aisle | -20.5,28 | 1795499479493-lqxukb | 1795499482960-nmlfft | 1795499481210-30mqmu | 1795499484725-8kx5jy | 1795499486324-deicbi | 1795499488043-zuv5f3 |
| Z1 garage g1 | -51.5,22 | 1795499544038-tmk3qq | 1795499547755-8o8dil | 1795499549555-snpg6h | 1795499551273-pu0yli | 1795499552905-b05c67 | 1795499545754-u9hcap |
| Z1 garage g2 | -48,2 | 1795499564638-923ail | 1795499569905-d596si | 1795499568104-b8nq2u | 1795499566453-x0mydx | 1795499571904-em8xg1 | 1795499573588-oab62p |
| Forecourt f1 | -6,-21 | 1795499662918-4nhihc | 1795499657368-7rx7mj | 1795499659284-q719qk | 1795499661085-j1x0o1 | 1795499666486-63qqod | 1795499664734-u6pc82 |
| Z2 diner d1 | 50,-24 | 1795499686366-kh20sp | 1795499684617-zpkp0f | 1795499688118-5tlvcv | 1795499689833-c78n6j | 1795499691550-lxy19x | 1795499693283-x3cu03 |
| Z2 diner d2 | 68,-26 | 1795499729147-49az2z | 1795499723865-g3qkss | 1795499725698-3y5v5e | 1795499727433-0kgjco | 1795499730880-0gmzqg | 1795499732782-9ss50o |
| Z2 power room p1 | 73,-12 | 1795499805162-oismzw | 1795499803329-o0vhfg | 1795499806930-0rdupy | 1795499808711-kdxm8m | 1795499810461-gxv7zc | 1795499812179-slld08 |
| Z4 laundry l1 | 86,-33 | 1795499893074-ofzl6c | 1795499891359-qegd09 | 1795499894792-e1hnbg | 1795499896576-kjlsnb | 1795499898409-8j6rpj | 1795499900025-c1qjg9 |
| Z4 laundry l3 | 100,-27 | 1795499936473-vvj2s9 | 1795499932723-8wlq6u | 1795499934641-sjc5jx | 1795499938423-91z1dk | 1795499940205-aqj367 | 1795499941724-o9gm32 |
| Z5 courtyard m1 | 98,-5 | 1795499977805-jyztzd | 1795499979722-xzk422 | 1795499983455-a311wn | 1795499981404-pe8dzh | 1795499985322-stzlnj | 1795499986788-rc24qz |
| Z5 gallery m2 | 108,-12.5 | 1795500134066-4goshy | 1795500132300-vr91zb | 1795500136083-ngl9wq | 1795500130449-5yhvgf | 1795500138033-mlz0uf | 1795500139564-izllkh |
| Z5 pool / stair B m3 | 129,24 | 1795500158015-5lic6k | 1795500163764-3g6pf8 | 1795500161849-qtg5ic | 1795500159798-rfjocl | 1795500165580-h1a5vn | 1795500167080-p2c4yy |
| Z5 corner fence | 137,40 | 1795500267359-zehw6f | 1795500269361-ixtmmg | 1795500276676-i9wtx6 | 1795500271091-phu1x7 | 1795500273175-t9m8e4 | 1795500274992-8h15sd |
| Z6 drive-in dr1 | 108,63 | 1795500296725-wn654r | 1795500300493-u3sppm | 1795500302358-i0dr4w | 1795500298575-2ckrgg | 1795500304309-ms3jmp | 1795500305741-e2g4oa |
| Z6 drive-in dr2 | 139,99 | 1795500326856-ooso23 | 1795500330441-yx2hte | 1795500332373-hwccjm | 1795500328741-u512or | 1795500334443-us7f31 | 1795500335807-qg6mct |
| Z6 snack bar dr3 | 89,80 | 1795500385774-nisun5 | 1795500389522-adsrzl | 1795500387622-p7q0l6 | 1795500383956-2vu8vk | 1795500391506-6hanpt | 1795500393005-7asdxk |
| Z7 back lot b1 (sedan) | 53,62 | 1795500425255-73a951 | 1795500428838-vpkcm6 | 1795500427087-ioosjj | 1795500423353-uxg0k1 | 1795500430805-o38ftw | 1795500432302-40vjwl |
| Z7 back lot b2 (dumpster) | 20,58 | 1795500490902-up6ahc | 1795500494567-kpg0h6 | 1795500492918-tt9brh | 1795500489151-umszwk | 1795500496468-rgd884 | 1795500497950-f9ekrq |
| Z3 car wash c1 (north door) | 40,43 | 1795500530183-r787y0 | 1795500528333-g8990x | 1795500526451-0710e0 | 1795500532050-8socsr | 1795500533983-s07lef | 1795500535601-2ybgnv |
| Z3 car wash c2 (past dryer) | 40,31 | 1795500555081-esgsuu | 1795500556915-cwwxdu | 1795500560663-v554ax | 1795500558764-9uj721 | 1795500562549-p0apdk | 1795500564048-fkq77x |
| Z3 car wash c3 (past spray) | 40,8 | 1795500586664-2qgohg | 1795500590346-gvd0g4 | 1795500588463-99okxp | 1795500592145-0l7q43 | 1795500594113-wipwcu | 1795500595680-s5cio6 |
| Z7 street s1 | -29,-52 | 1795500636712-kq05hl | 1795500634897-armqld | 1795500630979-mbzon1 | 1795500632978-zqbstn | 1795500638730-mi223e | 1795500640193-cnmwrn |
| Z7 street s2 / owl | 52,-60 | 1795500666227-tqd6a0 | 1795500667959-bx32bd | 1795500669759-ymj9wu | 1795500671628-y9wkcn | 1795500673577-bg13ee | 1795500674975-gwcqu4 |

Extras:
- power room approach `1795499790495-5m7tvr`
- diner seam: power off `1795499754298-wx6zrj`, power on `1795499856877-n68qo4`
- power-on: fuse box `1795499846729-0cb7ff`, diner `1795499848413-oipq6k`
- laundry: island `1795499920274-uttyjq`, single washer `1795499921908-z8ruxq`
- laundry north window `1795499960539-ihq3jq`
- stair A underside `1795500068101-glc7af`
- gondola s1: north header `1795500803524-hpes3z`, south ends `1795500810989-aq8dgq`

## To fix (builder, one batch)
1. **Gondola2D_s1:** replace both header prints (the placeholder icon and the car picture) with product ads. Fix the "blue box + yellow dot" flyer photo across the map in the same pass.
2. **Diner checker:** extend `Static_Floors` C1 to x 40..80, z -40..-6, with a clean edge at the power-room partition. Close the 1.5-stud plain strip on the shop's east wall (x 22..25).
3. **Laundry `Washer_s1` at (95,-37.5):** yaw 180° so the porthole faces +z, back 0.05 off the wall.
4. **Optional:** lighten the pallets and the car-wash drain grates so they don't render pure black.
