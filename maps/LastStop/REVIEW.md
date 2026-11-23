# Last Stop: play-test review (thirteenth map review, full method, INCOMPLETE)

MAP: Last Stop  VERDICT: FAIL  (zones walked: 7/7, Z5 tunnel only partly; stops: 54, images: 333)

**The run stopped early.** Studio closed during the car-wash leg: both instances reported "Place is not open" and the Play session ended with it.
- **Not done:**
  - Z5 tunnel south of the mitter (brush z 18, spray z 11, Door_CarWash z 6, lane z 1).
  - The owl-neon recheck after power.
  - Scripted sweeps 1-7 as a full pass. The targeted checks below were run instead.
- **TestLock is still "R"** on the Team Create place: I set it in Edit and could not clear it. Clear it (Workspace attr `TestLock` = nil) before the next Play.

| Zone | Verdict |
|---|---|
| Z1 Shop | PASS |
| Z2 Garage | **FAIL** (B4 see-through seams in the closed roll-up door) |
| Z3 Forecourt + road | **FAIL** (D3/B1 the west car-park edge has an invisible wall and no visible fence) |
| Z4 Diner + storeroom (power) | PASS (minor only) |
| Z5 Car wash + back lot | **FAIL** (B3 sedan narrows the back-lot lane to 6.4). The NW fence-corner fix is verified. Tunnel only partly walked. |
| Z6 Motel | **FAIL** (B3 lounger in the pool-deck walkway, 4.1/5.8 clear) |
| Z7 Drive-in | PASS. The north-fence slot fix is verified. |
| World / outskirts | not fully rechecked (see Z3) |
| E1 wall-buys | PASS (visual only, no sweep) |

## How this run was done
- **Setup:**
  - Studio was in Edit and TestLock was nil, so I set it to "R".
  - Started Play. A Client `Remotes.Party:FireServer("Solo","LastStop")` reached `GameState` Playing. The first call timed out and the second worked.
  - Server: DevGod, FireRateMult 0.001, Reserve 0, Mag 0, Points 1e6, `Open` set on the 7 Zone models.
    - My loop also set `Open` on the 19 Window models. I put it back to nil straight away; no code reads it on windows.
  - Sunk 121 parts under `Door_*` / `Debris_*` / `Shutter_*` and the 9 `Buy_*` trigger parts, by 60 with CanCollide and CanQuery off.
  - A server loop kept health at 1e6 and cleared `workspace.Zombies`.
- **Client:** all ScreenGuis were off, and a RenderStep hid the character and the `Arms` viewmodel.
- **Walking:** `Humanoid:MoveTo` only, with a 6 s timeout per waypoint. No teleports, no Edit captures.
- **Captures:** `screen_capture` with camera_position/look_at at eye = root + 1.6 (about 4.6, or 14.6 on the galleries).
  - Views: S (-Z), W (-X), N (+Z), E (+X), D 35 deg down and U 30 deg up.
- **Power:**
  - I pinned the camera on the PowerSwitch from 4.8 studs away and pressed E with `user_keyboard_input`.
  - Result: `Power` = true and `PowerLeverAt` was set. The `PowerLever` pivot rotated to -110 deg and the handle parts dropped to y 3.0-3.9 (down).
  - Fuse box: the indicator row is lit amber/red, the caged lamp is lit white, and the lever is down (PWR_fuse_E, PWR_fuse_U).
  - Storeroom lit warm (PWR_store_N/W/D), diner pendants lit (Z6_L1_W through Door_Motel), drive-in screen lit (Z7_A_N).
  - Not rechecked: the owl neon (Studio closed first).

**Image dir:** `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`. Each file is `mcp-Roblox_Studio-blob-<id>.jpg`.

## Fix verification (the two previous FAILs)
1. **Back-lot NW corner (-26, 70): FIXED.**
   - `Colliders.Fence020` now spans z 58-70 and meets `Fence006` (x -26..-16).
   - Visually, one corner post joins the west and north runs with no slot.
   - img: Z5_B4_NWcorner `1795433904101-odn4bv`, Z5_B4_D `1795433900669-tvp2k5`, Z5_B4_W `1795433895166-n0ee50`
2. **Drive-in north slot (160-162.4, 120): FIXED.**
   - `DriveIn/Chainlink6_nr` spans x 160.00-165.67 and overlaps the `Barrier_s10_v002` end (x 160.10).
   - `Fence066` (x 159.95-166.15) overlaps `Wall125` (ends at x 159.9).
   - Visually, the barricade meets the panel with no gap.
   - img: Z7_E_N `1795433596928-lxbo2p`, Z7_E_NEslot `1795433607411-c44yod`

## Findings (A-E)

### Z2 Garage: FAIL
- **[B4] (-52, y 2.8 and y 5.6, -12.2): the closed roll-up `Garage/Rollup12_0` has see-through seams.**
  - 66 of 4876 horizontal rays through the door at x -57.5..-46.5 passed straight through. Every hole is on the two lines y 2.80 and y 5.60, across the full width.
  - In Z2_C_S they read as thin light slits between slats.
  - Fix: overlap the slat panels (C0/C1/C2) by 0.1 at those joints, or add a solid backing plane behind the slats.
  - img: Z2_C_S `1795432578519-u4usjr`

### Z3 Forecourt + road: FAIL
- **[D3/B1] (x -61, z -45.8 to -11.4): the west edge of the car park has no visible boundary.**
  - The only blocker is the invisible collider `Colliders.Fence003` (2 x 24 x 34.4 at x -62).
  - No visible part sits on that line except a `BarrierBrace` at z -45.6. The asphalt runs straight onto grass and the tree line, and the player stops against nothing.
  - Fix: run chain-link panels with posts (or a barricade wall) along x -61 from `Barrier_s10` (ends about z -45.8) to the garage corner (z -11.4), matching `Fence003`.
  - img: Z3_B_W `1795432666399-u6twmd`, Z3_WEDGE_W `1795432706147-r2qwcv`, Z3_WEDGE_S `1795432707913-qf926w`, Z3_WEDGE_N `1795432709763-ugp1no`
- Note: the MysteryBox buyable at (3, 1.5, -21) has no visible model.
  - Its part is invisible and the prompt is disabled at build time (BuildLevel2:438), so the box feature isn't live yet. Not a map defect.
  - img: Z3_MB_S `1795432785011-wlqs0x`
- [C1] minor (carried over): the verge bushes are faceted, rock-like shapes (Z3_R2_S `1795432902323-r1wlcw`).

### Z4 Diner + storeroom: PASS (minor only)
- The MG board is flush and readable from the zone (Z4_MG_E `1795433020103-qzjaf3`).
- Power worked (see above).
- [C] minor (carried over): the menu board is black with blank stripes (Z4_B_N `1795432983119-1xsf7u`).

### Z5 Car wash + back lot: FAIL
- **[B3] (20.9-39.1, 0-4.2, 55-65): `BackLot/Car_sedan_red_16_w2_lod` lies across the back-lot lane.**
  - Free width measured with point sweeps at y 1 and 2.5:
    - South side: 6.4 at x 34 (`Wall069` z 50.8 to the car at z 57.2) and 6.7 at x 24.
    - North side: 4.7 (car z 64.8 to the fence z 69.5).
  - A straight MoveTo from the gate pocket to Door_ShopBack stalled for 6 s at (37.7, 65.7). The south detour worked in 0.2-0.6 s per leg.
  - Fix: shift the sedan about 2 studs north (toward the fence) so the south lane is 8 or more, or delete it.
  - img: CHK_sedan_squeeze_E `1795433854985-avhn6z`, Z5_B1_W `1795433790853-7zojsl`, Z5_B2_E `1795433861301-5wn3ue`
- [C] minor (carried over): the conveyor rubber pads are pure-black rectangles that read as holes (Z5_DRY_D `1795433976848-phawxb`, Z5_MIT_N `1795433991780-tnqd4t`).
  - Fix: lift the colour to about 55,55,60.
- Walked: back lot -> north bay (x 25.5-32.5) -> tunnel. Dryer z 37.5 -> brush z 31.5 -> mitter z 25, at 0.1-0.2 s per leg, no stall.
  - **Not walked:** brush z 18, spray z 11, Door_CarWash, lane. Studio closed first.
- Accepted limitation: the mitter curtain is at eye height (Z5_MIT_S `1795433988477-efh0da`).

### Z6 Motel: FAIL
- **[B3] (about 128.7-132.6, 1.3, 14): pool `Lounger_s2` sits in the middle of the deck walkway between the pool fence `Fence025` (x 124.6) and the unit fronts (x 138.4).**
  - That leaves 4.1 clear on the west and 5.8 on the east.
  - Walking north along x 131.8 stalled for 6 s at (131.8, 12.3). The detour at x 135 worked.
  - Fix: push the lounger against the pool fence (x about 126), parallel to it, so the unit side has 9 or more.
  - img: CHK_lounger_N `1795433225543-81k8ie`, Z6_C3_N `1795433183278-saef1u`, Z6_C3_W `1795433181594-ym9rdf`
- OK: `Pool/Sawhorse_s2` (93.1, 18) leaves 7.3 clear on the west (Fence034 x 83.5 to the sawhorse x 91.8).
- Stairs:
  - Stair A up: 0.2-0.4 s per leg.
  - Galleries: 0.2-0.8 s per leg.
  - Stair B down: it runs along x, so straight down-south waypoints stalled. Walking west down it took 0.3 s per leg.
- Carried-over minors: VendGlass has no crack; the unit windows are flat panels.

### Z7 Drive-in: PASS
- The screen is lit, a pale projection with a mountain silhouette and no glare-white (Z7_A_N `1795433523464-ag6qk0`, Z7_B_N `1795433540915-opbgzs`).
- The north fence fix is verified (above).
- The NW corner around Window_7_1 looks closed (Z7_NW_N `1795433665058-6ac0do`). The 0.7 slot and the (61-64, 70) stub from review 12 were not re-measured.
- Carried-over minors: the plain condiment table and the shuttered snack hut (Z7_H_W `1795433686475-g04z5a`).

## Targeted checks run (the full sweep pass was not done)
- **Fence/collider continuity at both fixed corners:** OK (above).
- **Rollup12_0 ray grid:** 66 holes at y 2.8 and y 5.6 (finding).
- **Clear width with point sweeps:**
  - Back-lot sedan: 6.4 (finding).
  - Pool-deck lounger: 4.1 / 5.8 (finding).
  - Sawhorse: 7.3 (OK).
- **Car-park west edge:** collider-only boundary (finding).
- **Not run (Studio closed):** loose-item float/sink, wall-item gap, prop clip vs Colliders, wall-buy clearance, full rail/fence gap list, window sockets, doorway clearance.

## BLOCKED routes
- **Hard blocks:** none. Every doorway, stair and gallery leg was reached.
- **Stalls that are findings:**
  - B3 back-lot sedan at (37.7, 65.7).
  - B3 pool-deck lounger at (131.8, 12.3).
- **Waypoint errors (into props, not blocks):**
  - Gondola2D_s2 (-8, 25).
  - Pump islands (13, -15) and (-2, -26).
  - The teal sedan (29, -37) and the red pickup (151, 86).
  - The concession hut and its picnic table / trash can (80-85, 70-77).
  - The teal dumpster (-10, 64).
  - The car-wash north wall (40, 46): the tunnel opens at x 25.5-32.5, not at x 40.

## Captures (blob ids; S/W/N/E/D/U = yaw 0/90/180/270, 35 deg down, 30 deg up)
| Stop | Position | S | W | N | E | D | U |
|---|---|---|---|---|---|---|---|
| Z1_C | 0.2,36.2 | 1795432401217-k0vfy4 | 1795432404911-660mvi | 1795432406228-70qtmv | 1795432407526-3mj48t | 1795432408909-rxe0yf | 1795432410295-0trtar |
| Z1_SMG (wall-buy) | 9.3,42.3 | 1795432430361-kn9hmn | 1795432431843-n3clkh | 1795432433142-wk7tf8 | 1795432434442-x45ws3 | 1795432435876-66irvr | 1795432437262-7xgff9 |
| Z1_E | 15.1,27.3 | 1795432449725-mf5x1q | 1795432451308-z8oet6 | 1795432452908-7amt3j | 1795432454490-acvuf4 | 1795432456173-rd71ow | 1795432457792-jxksrd |
| Z1_F | -2.8,16.6 | 1795432469341-z34ez3 | 1795432470857-638n18 | 1795432472392-hf12me | 1795432473856-ilxnw9 | 1795432475440-ecnbk8 | 1795432477090-ikitsq |
| Z1_W | -14.2,35.6 | 1795432503357-0kzufk | 1795432504922-7eyfuu | 1795432506539-4gnujr | 1795432508158-0qjqte | 1795432509806-wbjlvp | 1795432511473-cdtk0s |
| Z2_A (Door_Garage) | -31.3,20 | 1795432522755-47zai7 | 1795432524321-qsb1ds | 1795432525871-d96iru | 1795432527488-z5lvn5 | 1795432529154-rppvk1 | 1795432530620-tpdlps |
| Z2_B | -42.4,19.2 | 1795432540971-h79j1j | 1795432542554-o4bff1 | 1795432544102-vvkh64 | 1795432545786-n22cvh | 1795432547521-ol35w6 | 1795432549055-39boir |
| Z2_SG (wall-buy) | -56.4,10.8 | 1795432559319-ziopyj | 1795432560968-xf6qwn | 1795432562602-ktxta6 | 1795432564386-wn0vh7 | 1795432566118-bsrl4q | 1795432567702-buixnb |
| Z2_C (rollup) | -49,-4.5 | 1795432578519-u4usjr | 1795432579901-jyaour | 1795432581419-s7oe0y | 1795432582987-50jt36 | 1795432584751-78uygs | 1795432586185-k8yshm |
| Z2_D (Shutter) | -37.4,-7.7 | 1795432628167-uwfkwc | 1795432629916-28i2rw | 1795432631434-s9ad43 | 1795432633098-ij0ga9 | 1795432634984-sbgen8 | 1795432636332-6ipdbz |
| Z3_A | -36.1,-19.4 | 1795432645999-v9jskb | 1795432647617-di2ymm | 1795432649250-h36zh1 | 1795432650916-46zh6k | 1795432652701-fzutl6 | 1795432654099-5v6agw |
| Z3_B | -47.1,-36.6 | 1795432664866-9zv2oc | 1795432666399-u6twmd | 1795432668016-nv9g9n | 1795432669649-4xajj7 | 1795432671401-rs7kag | 1795432672730-mms1uh |
| Z3_WEDGE (west edge) | -59.9,-28.2 | 1795432707913-qf926w | 1795432706147-r2qwcv | 1795432709763-ugp1no | 1795432711513-3ao0kf | 1795432713464-rxj9sj | 1795432714762-mf9dsa |
| Z3_C | -25.5,-39.6 | 1795432745361-5ke2jb | 1795432747062-j8wph3 | 1795432748663-sq4qgx | 1795432750311-bc3fr7 | 1795432752061-jgqtro | 1795432753461-akqv0f |
| Z3_D | 1.8,-34.2 | 1795432765393-83ssob | 1795432766978-mbcsjh | 1795432768612-97ozzg | 1795432770145-a2cx86 | 1795432771928-uagp86 | 1795432773295-f156o3 |
| Z3_MB (mystery box) | 3,-17.6 | 1795432785011-wlqs0x | 1795432786694-5n0o96 | 1795432788193-4nf3zz | 1795432789944-5mbkj8 | 1795432791677-rh6cvx | 1795432793094-x3h7xe |
| Z3_E | 24,-20.5 | 1795432844192-4sd8np | 1795432845776-msj1oc | 1795432847308-499iuh | 1795432848824-eu55y1 | 1795432850507-1kahnv | 1795432851891-aeljay |
| Z3_F (Debris_Forecourt) | 7.2,-1.8 | 1795432862426-kz26px | 1795432864075-qmb4o3 | 1795432865741-hw1tru | 1795432867291-v52tsh | 1795432869140-do4gc7 | 1795432870573-ru5604 |
| Z3_R2 (road) | 6.3,-53.7 | 1795432902323-r1wlcw | 1795432903956-igj5or | 1795432905573-wx8q5c | 1795432907173-oyw430 | 1795432909075-g4qgfd | 1795432910422-08wkwu |
| Z3_R3 (road) | 30.1,-54.1 | 1795432922905-rkyriv | 1795432924505-r29axq | 1795432926172-p81a1c | 1795432927655-tc5isq | 1795432929540-igf0ud | 1795432930955-mpjugq |
| Z4_A (Door_Diner) | 43.6,-24 | 1795432962837-1vujak | 1795432964320-dcjiak | 1795432965954-3jkrrx | 1795432967454-nypsl8 | 1795432969120-rtw6ab | 1795432970703-mrrjwb |
| Z4_B | 54.6,-24.8 | 1795432980069-4yhg21 | 1795432981621-nrw89o | 1795432983119-1xsf7u | 1795432984770-4cf3ln | 1795432986371-x92jlb | 1795432988019-b1bm5c |
| Z4_C | 65.6,-25 | 1795432997602-vcvics | 1795432999102-9plpff | 1795433000668-p0nnf8 | 1795433002318-714bsk | 1795433004085-r38f7v | 1795433005519-uo71a3 |
| Z4_MG (wall-buy) | 74.1,-21.6 | 1795433015302-4u5jhu | 1795433016884-mohisa | 1795433018501-nvxyz5 | 1795433020103-qzjaf3 | 1795433021768-7v96i5 | 1795433023434-ggpr3s |
| Z4_PW (power, before) | 74.1,-12.2 | 1795433036101-n511c7 | 1795433037817-m5hx96 | 1795433039500-dexhmj | 1795433041084-svc9rg | 1795433042784-av4gra | 1795433044451-pfigc4 |
| Z6_L1 (laundry) | 85.5,-27.5 | 1795433085949-x0s4oe | 1795433087448-hotb1h | 1795433088932-57js2i | 1795433090648-j5mco0 | 1795433092314-vh3o27 | 1795433093833-cintn4 |
| Z6_L2 (laundry) | 96.7,-25.2 | 1795433103248-vll43y | 1795433104680-uogjsr | 1795433106147-6ucabf | 1795433107647-c64fyj | 1795433109348-vk30q0 | 1795433110847-7depdo |
| Z6_C1 | 96.9,-10.2 | 1795433121531-vcdw5z | 1795433123130-urw5jk | 1795433124629-tmzvjm | 1795433126263-vhqk8o | 1795433127997-3tljly | 1795433129397-jxa6t3 |
| Z6_C2 | 108.3,-9.2 | 1795433139180-yjmsuv | 1795433140746-a4dwkp | 1795433142429-rmd5ct | 1795433144097-3l6vq3 | 1795433145830-htnykv | 1795433147295-xssrvs |
| Z6_PK (perk) | 125,-7.5 | 1795433157778-acsgao | 1795433159378-sdcb94 | 1795433161028-td9uno | 1795433162795-0exonp | 1795433164595-jij44d | 1795433166045-546lzy |
| Z6_C3 | 131.8,10.3 | 1795433179979-mz4t08 | 1795433181594-ym9rdf | 1795433183278-saef1u | 1795433184894-nvcrdh | 1795433186663-apr4xt | 1795433188212-qogj2v |
| Z6_C4 | 123.5,28.9 | 1795433249925-groji0 | 1795433251525-qcivvb | 1795433253058-a3nlir | 1795433254809-hgad34 | 1795433256576-xy6sti | 1795433257941-4y3h4m |
| Z6_C5 (Debris_DriveIn) | 106.1,38 | 1795433271574-y8obmk | 1795433273090-6wvbss | 1795433274707-dbwj2r | 1795433276442-0uuthj | 1795433278157-xhfvgt | 1795433279557-wcjq6q |
| Z6_C6 | 91.8,25.4 | 1795433294457-bf37s0 | 1795433296106-7sifpy | 1795433297739-uzzm5z | 1795433299422-obg1tu | 1795433301089-eavvar | 1795433302505-tyvey6 |
| Z6_SA (stair A foot) | 89.2,8.6 | 1795433348539-90cugi | 1795433350156-b8pqde | 1795433351821-4qfd02 | 1795433353604-g2sany | 1795433355505-yv973w | 1795433357004-2etrvh |
| Z6_G1 (gallery) | 94.8,-12.8 | 1795433369571-3yvbf5 | 1795433371003-y0ocui | 1795433372635-lk1sun | 1795433374453-a6u39a | 1795433376220-jll8u0 | 1795433377620-2h3nml |
| Z6_G2 | 119.2,-13 | 1795433389770-eqois3 | 1795433391486-9w0u2m | 1795433393119-q9lwlt | 1795433394904-15xavp | 1795433396653-u6sgef | 1795433398169-eabfzf |
| Z6_G3 (east gallery) | 137,0.2 | 1795433409552-j186uc | 1795433411168-g0gjc8 | 1795433412885-290vn5 | 1795433414669-r3br7r | 1795433416436-8tuvfc | 1795433417967-zxmg3m |
| Z6_G4 | 137,24.3 | 1795433430118-g2zz5i | 1795433431602-m1v22f | 1795433433285-ka4bbl | 1795433435135-sjov8y | 1795433436818-0mdd2l | 1795433438383-t8dbj4 |
| Z6_SB (stair B top) | 134.8,40.2 | 1795433451584-2i0ijv | 1795433453217-bbyx23 | 1795433454899-7pipyi | 1795433456900-vt3ri1 | 1795433458601-4fy95p | 1795433459999-pecsdp |
| Z7_A (screen lit) | 109.1,54.2 | 1795433520448-4rptpq | 1795433521913-3rfquy | 1795433523464-ag6qk0 | 1795433525048-j98k77 | 1795433526765-n2559b | 1795433527979-6iuorr |
| Z7_B | 113.9,76.1 | 1795433537980-tb43fc | 1795433539463-oc1rcj | 1795433540915-opbgzs | 1795433542464-e16iqn | 1795433544347-h9xltn | 1795433545562-veg3tj |
| Z7_C | 138.3,78.8 | 1795433555163-rfpv5r | 1795433556597-bdygpd | 1795433557997-3ktsvv | 1795433559479-x2ha6y | 1795433561248-5xvuv5 | 1795433562412-kehfai |
| Z7_E (NE corner, fix 2) | 154,109.4 | 1795433593943-a41x8p | 1795433595395-733fna | 1795433596928-lxbo2p | 1795433598445-2pleeg | 1795433600330-ih1txc | 1795433601627-w4tm9m |
| Z7_D | 121.7,107.9 | 1795433639727-2k75j8 | 1795433641210-o0q66u | 1795433642709-ncrdoc | 1795433644276-5drym6 | 1795433646010-jwtzo5 | 1795433647242-e86dlf |
| Z7_NW | 67.8,111.8 | 1795433661676-f7wl0r | 1795433663309-tw6fp4 | 1795433665058-6ac0do | 1795433666791-ubuvjg | 1795433668826-ikkdtg | 1795433670224-4xajj7 |
| Z7_H (hut) | 88.9,88.1 | 1795433684841-qatqs4 | 1795433686475-g04z5a | 1795433688008-06e8e4 | 1795433689641-tk3yj7 | 1795433691491-05zcwc | 1795433692940-wmiog1 |
| Z7_G (gate pocket) | 67,64.9 | 1795433761305-yyal0b | 1795433762822-3quv0h | 1795433764322-1ckizu | 1795433765738-31uqla | 1795433767657-hdjdfw | 1795433768987-s8damp |
| Z5_B1 (back lot) | 43.7,58.6 | 1795433789472-qghm9s | 1795433790853-7zojsl | 1795433792221-qyi3x0 | 1795433793605-019rxo | 1795433795339-4gkufa | 1795433796436-u3hhov |
| Z5_B2 (Door_ShopBack) | 17.1,56.8 | 1795433856802-qro4r2 | 1795433858167-6ipdbz | 1795433859634-rdd7gg | 1795433861301-5wn3ue | 1795433863236-4hbf27 | 1795433864432-bzbv2s |
| Z5_B3 | -16,59.7 | 1795433876050-v1xtyw | 1795433877533-wuvjkl | 1795433879033-zcoq2u | 1795433880699-h8nz1d | 1795433882517-onds86 | 1795433883948-o4byxh |
| Z5_B4 (NW corner, fix 1) | -21.2,64.9 | 1795433893432-p50xiy | 1795433895166-n0ee50 | 1795433896851-lw5msw | 1795433898615-lcoptk | 1795433900669-tvp2k5 | 1795433902299-fiq15p |
| Z5_DRY (dryer arch) | 39.8,39.3 | 1795433970281-678efm | 1795433971946-88wp7i | 1795433973496-lczurk | 1795433975130-nj9uda | 1795433976848-phawxb | 1795433978197-61t2i1 |
| Z5_MIT (mitter arch) | 40,27.1 | 1795433988477-efh0da | 1795433990261-qkjam7 | 1795433991780-tnqd4t | 1795433993212-9nvz49 | 1795433994844-z6wgs9 | 1795433996194-oeqeke |

Extra captures:
- **Power, after pressing E:**
  - PWR_fuse_E `1795433066418-4zxzbz`
  - PWR_fuse_U `1795433068083-qmln5n`
  - PWR_store_N `1795433069733-zxqyxc`
  - PWR_store_W `1795433071466-f7zmmu`
  - PWR_store_D `1795433072834-z09593`
- **Checks:**
  - CHK_lounger_N `1795433225543-81k8ie`
  - CHK_sedan_squeeze_E `1795433854985-avhn6z`
  - Z7_E_NEslot `1795433607411-c44yod`
  - Z5_B4_NWcorner `1795433904101-odn4bv`

## Accepted limitations (note only)
- Chain-link X lattice; mitter curtain height.

## To finish next run
1. Clear TestLock "R".
2. Walk Z5 from the mitter south: brush z 18, spray z 11, Door_CarWash, lane z 1, all with 6-view stops.
3. Recheck the owl neon after power, then run scripted sweeps 1-7 in full.
4. Re-measure the drive-in NW 0.7 slot and the (61-64, 70) stub.
