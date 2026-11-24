# Last Stop: play-test review (review 17, re-walk of Z1/Z2/Z4 + every print-atlas surface, place through PR #263)

MAP: Last Stop  VERDICT: **FAIL**  (zones walked this round: 3/3 (Z1, Z2, Z4), six-view stops: 11, images: 86; Z3/Z5/Z6/Z7 carried from review 16 and re-checked for atlas prints only)

All three fixes from review 16 are done and look right in Play: the coffee and hot-dog headers, the missing-person flyers, the diner checker running wall to wall, the shop east-wall strip, and the laundry washer.

The FAIL comes from step 2, the atlas sweep. Two print classes still read wrong:
- **Burger art on drink fixtures.** The soda machine and the soda-bottle shipper both show a burger.
- **Two roadside billboards with a blank middle third.** The billboards at (176,136) and (-150,-36) have a bare panel through the middle. The (176,136) one is in plain view from the drive-in. This was already there in review 16 and I passed it then; that was a miss.

| Zone | Verdict |
|---|---|
| Z1 Shop + garage | **FAIL**: Shipper_s1 header is a burger over a soda-bottle display (C1, same class as the VendPair below) |
| Z2 Diner + storeroom/power room | PASS |
| Z3 Car wash | PASS (carried; no atlas users) |
| Z4 Laundry / Lane | PASS |
| Z5 Motel + pool | **FAIL**: VendPair red soda machine shows a burger picture (C1) |
| Z6 Drive-in | PASS (concession menu reads well); the billboard below is visible from here |
| Z7 Back lot / Street + outskirts | **FAIL**: Billboard_s1 and Billboard_s3 prints have a blank middle third (C1) |

E2 and E3 were skipped as asked.

## Step 0: Studio sweep (Edit, `tools/review/sweep.luau` pasted whole)
`SWEEP HITS: 2 hits (route=2); 836 props, 8 statics, 12 routes`. The two hits are `Buy_Door_CarWash` and `Buy_Door_Diner`, both NoPath. These are the known false alarms: both targets sit behind closed paid doors in Edit.

There are 0 float, clip, wallbuy, rail, window, landing or terrain hits.

In Play I also checked every flyer, poster and clipboard for a gap to the wall (`Structure.Colliders`). All ten are flush, at 0.02 to 0.05.

## How this run was done
- **TestLock:** "A" was kept for the run and cleared to nil in Edit at the end. My Play is stopped.
- **Setup:**
  - Client fired `Remotes.Party:FireServer("Solo","LastStop")`.
  - Server set DevGod = true and FireRateMult 0.001. A loop kept Health at 1e6 and cleared Zombies.
  - The 9 Kind=Door/Debris models were sunk with CanCollide/CanQuery off, and all 7 zones were set Open.
- **Hiding the player view:** a client RenderStep hid the rig, the camera viewmodel and the ScreenGuis.
- **Walk:**
  - Every move was `Humanoid:MoveTo` with a 6 to 8 s limit.
  - At each stop: `screen_capture` at eye height 4.6, views N/E/S/W plus down 35° and up 30°.
  - The route: shop, garage, then around the pump islands to the diner, the counter side and the power room, then the laundry and its north door lane. After that the motel gallery to the VendPair, the pool, the drive-in and the concession.
- **Power:** I pulled the PowerSwitch through its real ProximityPrompt (E), and Power went true. Diner power-on: `1795502071474-g096k3`.
- **Billboard prints:** the billboards stand outside the walkable area. I judged their art from a camera placed near each board (`bb*c`), and checked what a player sees from the drive-in dr2 spot (139,99) and the street (-29,-52).

Image dir: `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`, files `mcp-Roblox_Studio-blob-<id>.jpg`.

## FAIL findings (fix by class)

### [C1] Burger art on drink fixtures (Z5 + Z1)
- **Z5, VendPair red machine (132.1, 4.0, -12.6), `VendPair_Glow_print`:** a classic red soda machine (selection buttons, can bin) with a big burger picture. It reads as an unrelated picture.
  - img `1795502165135-ax6twc`.
- **Z1, `Shipper_s1` (-12.8, 3.1, 20.2), `Shipper_s1_Glow_print`:** a cardboard floor display stacked with soda bottles, and its header is the burger.
  - img `1795501582407-kk1xef`.
- **Fix:** atlas v2 has no drink cell. Add a soda/cola cell (a bottle or can ad), and point both prints' UVs at it.
- **Same class, checked and fine:** burger on Gondola2D_s2 north, Poster_s3 and the concession menu (food contexts). Coffee cup on Gondola2D_s1 north and the menu. Hot dog on Gondola2D_s1 south and Billboard_s2. CoolerBank labels show drink labels.

### [C1] Billboard prints with a blank middle third (Z7, seen from Z6)
- **What's wrong:** all three billboards share the same geometry (`*_Glow_print` 23.9 x 10). On `Billboard_s3` (176, 17.4, 136) and `Billboard_s1` (-150, 18.7, -36), the middle third of the print is a flat grey-navy panel.
  - It cuts the starburst (s3) and the burger (s1) exactly in half.
  - It reads as a missing texture or broken print, not as a torn sheet: the edges are straight, with no ragged paper and no backing boards showing.
- **`Billboard_s2` (250, -80)** shows the full hot dog across all three panels. Fine.
- **img:**
  - s3 close `1795502307877-oyc3nw`; s3 from drive-in dr2 (139,99) `1795502328543-x6omqy`, already visible in review 16's `1795500326856-ooso23`.
  - s1 close `1795502309710-0vliyy`; from the street (-29,-52) s1 is hidden behind the gate, trees and moon (`1795502330328-fjd91w`).
  - s2 close `1795502311344-jdxzk9`.
- **Fix:** remap the middle-third UVs of the s1/s3 print meshes onto the ad, the way s2 is mapped. If a torn board is the intent, make it read torn: ragged paper edge, peeled strip, bare boards.

## Checked and passing this round
- **Z1 gondola end caps (both gondolas, both ends):**
  - s1 north is a coffee cup; s1 south is a hot dog; s2 north is a burger; s2 south is a starburst.
  - No placeholder icon, no car picture. img `1795501550394-33tgxs` (N ends), `1795501549478-vq5727` (S ends), `1795501537261-4c2g84`.
- **Z1 posters:**
  - Torn and taped food ads (starburst, burger, maple-leaf/hot-dog band) on the SW, SE and NE walls.
  - img `1795501577124-5zbglx`, `1795501578940-wmwwyp`, `1795501580857-vsb76t`.
- **Flyers:** all four sets are now missing-person notices with a silhouette photo and red header. None reads as a placeholder.
  - shop east wall: `1795501578940-wmwwyp`
  - garage: `1795501632154-583hio`
  - power room north wall (73,-6): `1795502020024-rwgjd0`
  - laundry west wall: `1795502096737-wefnuy`
  - laundry island wall: `1795502118702-962i9q`
- **Other atlas users:** clipboards (garage, diner), Shelving_s3 box labels, cooler labels and cracks, glass cracks, Spill labels, and the concession menu (burger / coffee / starburst / hot dog). All PASS.
  - img `1795502023242-tt3kdv`, `1795501532979-x128gn`, `1795502267663-zwkwsh`.
- **Shop floor:** the checker runs to the east wall at the Coachgun, with no plain strip (`1795501514046-ss171k`, `1795501522144-yq6wam`). It is wall to wall at every stop.
- **Diner floor:**
  - The checker runs to the east wall (jukebox, Grinder, laundry door) with no mid-room edge, power off and on. img `1795501839647-w2e2ir`, `1795501900497-eddr2q`, `1795501905493-swby25`, `1795502071474-g096k3`.
  - The counter-side edge stops on the power-room threshold line at the x 67.5 partition (`1795502035006-4du523`, `1795502036340-s9p9e9`, `1795501935294-8kpm37`).
- **Laundry floor:** the checker covers the whole room (`1795502099403-zd6pd4`, `1795502120070-kxt0k0`).
- **Laundry washer `Washer_s1` (95,-37.5):** it now faces +z, and its porthole reads from the room (`1795502095521-169e7s`, `1795502099403-zd6pd4`).

## Minor notes (not blocking)
- **Z2, mystery-box spot pallet:** before power, the diner pallet at (61.5,-20.5) renders as a near-black blob with jagged edges (`1795501858029-6aq6ms`, `1795501839647-w2e2ir`). After power it reads as a pallet (`1795502071474-g096k3`).
  - Correction to review 16: this is the MysteryBox `ClientFX.MysteryBox.Pallet` at `BoxSpot_Diner` (client, Lane B), not a map pallet at (57,-22).
  - The courtyard one by the laundry north door is the same class (`1795502147119-ibpgo6`).
  - Fix: lift the pallet albedo or give it a little emissive.
- **Starburst ad:** the centre is a blank white oval with no "SALE" or price text (gondola s2 south, Poster_s1, concession menu, Billboard_s3). Adding text would stop it reading as an empty badge.
- **Z6, concession:** the menu-board header strip is a blank orange bar with no lettering (`1795502267663-zwkwsh`).
- **Z6, drive-in screen:** still a pale field with a black mountain silhouette and a sign-pole shape (`1795502302661-nhgrvc`). Carried.
- **Pins:** some red flyer pins sit in the wall between sheets (garage `1795501632154-583hio`). Fine as pins, but they read like stray dots.

## BLOCKED routes
None. Every stall was a straight-line MoveTo into an expected solid, and I re-routed around each one:
- the garage compressor corner (-27,-10.7);
- the pump-island / mystery-box pocket (0.6,-18.6), a known dead-end pocket;
- the power-room south wall (71,-19.5) (its door is on the west side, from the counter);
- the diner east wall beside the laundry door (79,-24);
- the pool edge (125,3);
- a parked car at (105,69) and (110,96);
- the concession wall (81.5,81).

## Captures (blob ids)
| Stop | Position | N | E | S | W | Down | Up |
|---|---|---|---|---|---|---|---|
| Z1 shop s1 | 17,27.5 | 1795501517380-6y4zkp | 1795501514046-ss171k | 1795501518845-p4scd9 | 1795501520413-ok6lsw | 1795501522144-yq6wam | 1795501523778-zf8o2v |
| Z1 shop s2 coolers | -10,37 | 1795501532979-x128gn | 1795501534077-ioe74o | 1795501535677-6lx8od | 1795501537261-4c2g84 | 1795501538860-qz3aaa | 1795501540292-izszuz |
| Z1 shop s4 front | 0,14 | 1795501563060-q9c8qy | 1795501564759-4ie2qj | 1795501566342-7d8jm3 | 1795501567878-x5itg6 | 1795501569508-vj8ex8 | 1795501571227-csm8kn |
| Z1 garage g1 | -51.5,22 | 1795501597140-5epvii | 1795501598857-pi5yov | 1795501600475-rkjs73 | 1795501602057-jomdrj | 1795501603890-9eb4x4 | 1795501605356-lhbjg1 |
| Z1 garage g2 | -48,2 | 1795501612990-qf4iyp | 1795501614590-9jum6g | 1795501616089-1uiv88 | 1795501617672-eoqm0b | 1795501619542-eseita | 1795501620873-h3wc1x |
| Z2 diner d1 | 50,-24 | 1795501838065-y3afy6 | 1795501839647-w2e2ir | 1795501841347-gis8cw | 1795501843197-tim6gv | 1795501844847-k2cawg | 1795501846746-rvqdj6 |
| Z2 diner d2 | 68,-26 | 1795501898711-bmxacd | 1795501900497-eddr2q | 1795501902161-330rdq | 1795501903850-fmfn5f | 1795501905493-swby25 | 1795501907245-9knnj5 |
| Z2 power room p1 | 73,-12 | 1795502020024-rwgjd0 | 1795502014675-33fkfy | 1795502023242-tt3kdv | 1795501933594-f2kgtm | 1795501935294-8kpm37 | 1795501937062-j78jep |
| Z4 laundry l1 | 86,-33 | 1795502094087-y19ui3 | 1795502095521-169e7s | 1795502096737-wefnuy | 1795502098037-pb8v7b | 1795502099403-zd6pd4 | 1795502100693-8ehvex |
| Z4 laundry l3 | 100,-26 | 1795502114752-r7ilqh | 1795502115903-rui4bu | 1795502117405-cwnqmx | 1795502118702-962i9q | 1795502120070-kxt0k0 | 1795502121069-xzetfy |
| Z4 lane (north door) | 99,-14 | 1795502140002-ouhgd2 | 1795502141901-xp0q4o | 1795502143585-wx4iys | 1795502145285-v7xzaq | 1795502147119-ibpgo6 | 1795502148601-p4tnyi |

Extras:
- gondola ends: S `1795501549478-vq5727`, N `1795501550394-33tgxs`
- posters: SW `1795501577124-5zbglx`, SE + flyers `1795501578940-wmwwyp`, NE `1795501580857-vsb76t`
- shipper `1795501582407-kk1xef`
- garage flyers `1795501632154-583hio`
- diner box-spot pallet `1795501858029-6aq6ms`
- partition edge `1795502035006-4du523`, `1795502036340-s9p9e9`
- diner power on `1795502071474-g096k3`
- VendPair `1795502165135-ax6twc`
- concession `1795502267663-zwkwsh`
- drive-in screen `1795502302661-nhgrvc`
- billboards: s3 `1795502307877-oyc3nw`, s1 `1795502309710-0vliyy`, s2 `1795502311344-jdxzk9`, s3 from dr2 `1795502328543-x6omqy`, street toward s1 `1795502330328-fjd91w`

Carried stops (Z3, Z5, Z6, Z7): see review 16 in git history (`a3eef89..8827f67`, `maps/LastStop/REVIEW.md`).

## To fix (builder, one batch)
1. **Atlas:** add a soda/cola cell. Point `VendPair_Glow_print` (red machine) and `Shipper_s1_Glow_print` (header) at it.
2. **`Billboard_s1` / `Billboard_s3` print meshes:** map the middle third onto the ad like `Billboard_s2`, or build a real torn-sheet look.
3. **Optional:** brighten the MysteryBox ClientFX pallet (Lane B), put text in the starburst, and letter the concession header.
