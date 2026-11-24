# Last Stop: play-test review (review 18, final print re-check, place through PR #264, atlas v3)

MAP: Last Stop  VERDICT: **PASS**  (zones walked this round: 3/3 (Z1, Z5, Z7, plus the Z6 drive-in for the billboard sight line), six-view stops: 4, images: 52; Z2/Z3/Z4/Z6 carried from reviews 16/17)

Both print classes that failed review 17 are fixed in Play:
- **Drink fixtures:** the soda shipper header and the motel soda machine now show the cola-bottle ad.
- **Billboards:** Billboard_s1 and Billboard_s3 print all three panels as one ad.

The print sweep covered all 36 atlas parts. None shows a placeholder, a product mismatch or a blank panel. Nothing else around the changed props broke.

| Zone | Verdict |
|---|---|
| Z1 Shop + garage | PASS (this round): the Shipper_s1 header is the cola ad over the soda bottles; gondola end caps, posters, flyers, coolers and labels all fit |
| Z2 Diner + storeroom/power room | PASS (carried from review 17; its prints were re-checked this round: clipboard, power-room flyers, Shelving_s3 labels) |
| Z3 Car wash | PASS (carried; no atlas users) |
| Z4 Laundry / Lane | PASS (carried from review 17; prints re-checked: Flyers_s5, Spill_s3, the cracked north-window pane) |
| Z5 Motel + pool | PASS (this round): the VendPair red machine is a cola machine with the bottle ad |
| Z6 Drive-in | PASS (carried; this round re-checked the six views at dr2 and the concession menu: burger / coffee / cola / hot dog) |
| Z7 Back lot / Street + outskirts | PASS (this round): Billboard_s1 is a burger and Billboard_s3 a cola ad, each across all three panels; Billboard_s2 is still the hot dog |

E2 and E3 were skipped as asked.

## Step 0: Studio sweep (Edit, after Play)
`tools/review/sweep.luau` sections 1, 2, 4 and 6 (float, clip, rail, terrain) gave `CLEAN: 0 hits; 836 props, 8 statics`.

The wall-buy, window, landing and route sections were not re-run: PR #264 changed only print UVs and the atlas. Their last result, from review 17, was 2 known NoPath false alarms behind paid doors.

## How this run was done
- **TestLock:** "A" was kept for the run and cleared to nil in Edit at the end. My Play is stopped and Studio is in Edit.
- **Edit check:** all 36 MeshParts with TextureID 101302557179277 were listed (atlas v3 is live).
- **Setup:**
  - Client fired `Remotes.Party:FireServer("Solo","LastStop")`.
  - Server set DevGod = true and FireRateMult 0.001. A loop kept Health at 1e6 and cleared Zombies.
  - The 9 Kind=Door/Debris models were sunk (CanCollide/CanQuery off), and all zones were set Open.
- **Hiding the player view:** a client RenderStep hid the rig, the camera viewmodel and the ScreenGuis.
- **Walk:** every move was `Humanoid:MoveTo` with a 6 to 8 s limit. At each stop: `screen_capture` at eye height 4.6, views N(-z)/E/S/W, plus down 35° and up 30°.
- **Route:**
  1. Shop: the shipper and the gondolas.
  2. Out the shop front door, to the diner (west door) and the power room.
  3. The laundry, then out its north door (gap x 91-99), to the motel VendPair.
  4. Down the motel gallery to (130,30), through the drive-in gate (gap x 104-114, z 46), to dr2 (139,99).
  5. Back via the courtyard, laundry and diner to the street (-29,-52) and the back lot (-51,-51).
- **Billboards:** I judged each from a player spot (the sight line) and from a camera near the board (the art).

Image dir: `C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak--claude-worktrees-lane-a-phase1-7740ec\e94afac8-1914-4a3b-b615-582fc604d938\tool-results\`, files `mcp-Roblox_Studio-blob-<id>.jpg`.

## Print check: every atlas user (36 parts)

| Zone | Part(s) | Reads as | img |
|---|---|---|---|
| Z1 | Shipper_s1 print (header) + label | Cola bottle ad over a bottle display. PASS | `1795502831892-45n206`, `1795502828525-mcp7mg` |
| Z1 | Gondola2D_s1 / _s2 prints (4 end caps) | S ends: cola (was the starburst) and hot dog. N ends: coffee and burger. PASS | `1795502856459-runkjv`, `1795502857958-omcdlu`, `1795502846992-4w67dw` |
| Z1 | Gondola2D/2W labels (s1, s2, s5, s6) | Shelf-edge price strips. PASS | `1795502837730-oefwww`, `1795502866124-odxct6` |
| Z1 | Poster_s1 / _s3 (SW corner) | Torn cola poster and torn burger poster. PASS | `1795502863190-yeskdf`, `1795502838975-gygbpe` |
| Z1 | Poster_s2 + Flyers_s4 (SE) | Torn hot-dog band poster; missing-person flyers. PASS | `1795502870043-iy61fd` |
| Z1 | Poster_s5 (NE, by the side door) | Torn burger poster. PASS | `1795502866124-odxct6` |
| Z1 | CoolerBank2_s3 / 4_s4 labels + cracks | Drink labels and cracked doors. PASS | `1795502876024-1w47u3` |
| Z1 | BoardedGlass_s1 / _s2 cracks | Cracked boarded front windows. PASS | `1795502835208-x8jcmz` |
| Z1 | Spill_s1 label | Products spilled on the floor by the gondola. PASS | `1795502837730-oefwww` |
| Z1 garage | Flyers_s2, Clipboard_s1, Gondola2W_s9 label | Missing-person flyers, a work clipboard, shelf strips. PASS | `1795502895438-p7q9s4`, `1795502882706-xhhnlk`, `1795502884271-raknip` |
| Z2 | Clipboard_s2, Flyers_s3, Shelving_s3, Pane39_39_s4 | Clipboard; flyers in the power room; box labels; cracked power-room window. PASS | `1795502956987-4bhy4x`, `1795502958636-un63wu`, `1795502962770-fn4w8v` |
| Z4 | Flyers_s5, Spill_s3, Pane46_55_s3 | Flyers on the island wall; a spill; cracked north window. PASS | `1795502964469-0heza7`, `1795502966001-nzi6a5`, `1795503232576-uq76cr` |
| Z5 | VendPair print + label | Red cola machine with the bottle ad; snack machine beside it. PASS | `1795503024684-sozfou`, `1795503029450-njzawe` |
| Z6 | Concession_s1 print | Menu with burger / coffee / cola / hot dog. PASS | `1795503163979-cpt570` |
| Z7 | Billboard_s3 (176,17.4,136) | Cola ad across all three panels; seen from dr2. PASS | `1795503148761-0xhc47`, `1795503145011-l0192i` |
| Z7 | Billboard_s1 (-150,18.7,-36) | Burger across all three panels. PASS | `1795503362286-u259s7` |
| Z7 | Billboard_s2 (250,-80) | Hot dog across all three panels (unchanged). PASS | `1795503382851-uv1glr` |

## Z1 and Z5 around the changed props
- **Shop (-7,17):**
  - The shipper stands on the floor, and the two loose bottles beside it lie flat.
  - The checker floor runs wall to wall, and the ceiling, doors, wall-buys (Coachgun, Hornet) and posters are intact.
- **Motel (131,-6):**
  - The VendPair stands on the walkway against the wall.
  - The gallery, the pool and the barricades are unchanged.
  - The black MysteryBox pallet is visible in the W view (a known Lane B note, below).

## Minor notes (not blocking)
- **Cola ad on wide prints** (gondola s2 south, Billboard_s3): it is cropped to a stubby bottle cut by the blue wave, and is a bit soft up close (`1795502846992-4w67dw`). It still reads as a cola ad.
  - Like the starburst, the ad has no brand or price text.
- **Billboard_s1 is not visible from the playable area.** From the street (-29,-52) and the back lot (-51,-51), the gate, fence and trees hide it (`1795503341387-cr8g9l`, `1795503360820-895d28`). This is fine; it only shows from outside.
- **Empty pool (Z5):** a MoveTo across the pool steps off its low rim and drops the player 3 studs into the pool. The NW steps (99,4) lead back out (`1795503232576-uq76cr`). This is not a block, but a player can fall in by accident.
- **Carried from review 17:**
  - The MysteryBox ClientFX pallet renders near-black before power (Lane B). Seen this round at the motel/pool (`1795503034366-vgzsz7`).
  - The concession header is a blank yellow strip (`1795503163979-cpt570`).
  - The back of the drive-in screen is black from dr2 (`1795503155178-erseby`).

## BLOCKED routes
None. Every stall was a straight-line MoveTo into an expected solid, and I re-routed around each one:
- the shop front wall beside the door (4,9);
- the laundry north-door jamb (99,-17); the door is the gap x 91-99;
- the motel stair at (131.5,38);
- the drive-in fence at z 46 (the gate is the gap x 104-114);
- the courtyard west fence (91,3);
- the diner front wall (41.5,-7); its door is on the west side, toward z -20.

## Captures (blob ids)
| Stop | Position | N | E | S | W | Down | Up |
|---|---|---|---|---|---|---|---|
| Z1 shop, shipper | -7,17 | 1795502835208-x8jcmz | 1795502836476-50noo3 | 1795502837730-oefwww | 1795502838975-gygbpe | 1795502840225-2ankvg | 1795502841560-tqwrjh |
| Z5 motel, VendPair | 131,-6 | 1795503029450-njzawe | 1795503031099-eblyxh | 1795503032750-63l8ts | 1795503034366-vgzsz7 | 1795503036433-9bs9mv | 1795503037984-iib6ur |
| Z6 drive-in dr2 (Billboard_s3 in view) | 139,99 | 1795503151745-7mgd15 | 1795503153478-im9pch | 1795503155178-erseby | 1795503156860-78zalr | 1795503158931-k3jusb | 1795503160243-mdiksk |
| Z7 street / back lot | -44,-51 | 1795503368537-7cvln0 | 1795503370403-exy61z | 1795503371969-pei06q | 1795503373720-rppdy7 | 1795503375605-3negft | 1795503376985-qcqvvj |

Extras:
- shipper `1795502828525-mcp7mg`, `1795502831892-45n206`
- gondola ends: S `1795502856459-runkjv`, N `1795502857958-omcdlu`, s2 S close `1795502846992-4w67dw`
- posters: SW `1795502863190-yeskdf`, SE `1795502870043-iy61fd`, NE `1795502866124-odxct6`
- coolers `1795502876024-1w47u3`
- garage: flyers `1795502895438-p7q9s4`, clipboard `1795502882706-xhhnlk`, shelf `1795502884271-raknip`
- diner: clipboard `1795502956987-4bhy4x`, power-room flyers `1795502958636-un63wu`, shelving `1795502962770-fn4w8v`
- laundry: flyers `1795502964469-0heza7`, spill `1795502966001-nzi6a5`
- VendPair `1795503024684-sozfou`
- pool `1795503232576-uq76cr`
- concession `1795503163979-cpt570`
- billboards: s3 from dr2 `1795503145011-l0192i`, s3 close `1795503148761-0xhc47`, street toward s1 `1795503341387-cr8g9l`, back lot toward s1 `1795503360820-895d28`, s1 close `1795503362286-u259s7`, s2 close `1795503382851-uv1glr`

Carried stops (Z2, Z4 from review 17; Z3, Z6 from review 16): see git history of `maps/LastStop/REVIEW.md` (`a3eef89`, `e40b942`).

## Optional polish (builder / Lane B, not blocking)
1. Brighten the MysteryBox ClientFX pallet (Lane B).
2. Letter the concession header strip, and put brand/price text on the starburst and cola ads.
3. Consider a pool-rim rail or a visible warning so players don't drop into the empty pool by accident.
