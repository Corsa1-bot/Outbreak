# THE LAB playtest (haiku agent 2, 2026-12-18), read-only, not committed

Place: local file Lab.rbxl (cff48a56), one Play, 16 captures (1 lost to the GAME OVER screen), about 12 numeric scans.
Route walked: spawn -> Decon hall (west) -> Power door -> Power Station -> Staff Hall -> Staff Quarters -> Vault Cell lift room + pit -> Cafeteria (MENU, trolleys) -> Server Room door -> Specimen Wing entrance -> Core pit rim. Died at the core pit (fell into it), so Observatory and the core ring were not reached.

## Verdict: FAIL (3 high, 4 med, 2 low)

| # | Spot (area, coords, facing) | What confuses or bores | Sev | Altering idea |
|---|---|---|---|---|
| 1 | Core pit rim, (36..44, z 411..426), walk +z from (40,-43,396) | Open drop to y -70 with no rail or lip. Rail runs x 12..22 at z 406..409, then stops; nothing at x 24..56. A walker dies here. C16 is the death screen. | high | Continue the kit rail from x 22 round the rim to z 411 and across the pit mouth. Add a low lip/invisible wall so a fall is not the only stop. Check the rest of the core rim the same way. |
| 2 | Specimen Wing entrance (-22..0, z 197), facing +z from (-16,-43,190) (C15) | Wall DeconC1_WN_0 is solid x -80..-24 at z 197, so the Wing door at (-40,202) is hidden from the hall. The only opening is x -22..0, 6 studs from the spawn-side Decon door (-25,191). The entrance is a pale corner, a striped post and a keypad; only "OPEN DOOR 750" shows. The frame sign and "SPECIMEN WING >" (-34,-31,191) are not in view from the opening. | high | Put a lit door frame and area sign on the opening (same kit as Door_Cafe), a floor stripe into it, and a "DOWN" arrow beside it. Move the arrow to the spawn-side wall. Name the room "SPECIMEN WING" on the opening, not only the frame. |
| 3 | Power Station, (-146,-43,236), facing (-178,-41,251) (C05) | Floor reads near-black. Only the MAIN BREAKER sign is clear. Lever (-177,-38.3,251) sits 7.7 above the floor (prompt hook at -45). Power is a round-5 must, and the room is the darkest interior tested. | high | Floor light strip or lamps under the breaker, a warm pool of light on the lever, a pale stripe to the lever, and the POWER arrow lit at the door. |
| 4 | Staff Hall, notice board (-110.2,-38,236), read from (-121,-41,236) (C07) | Two pillars cut the board's text (STAFF NOTICES, SHIFT ROTA, BUNKS, SHOWERS, VAULT CELL LIFT). A pipe, a gauge box and two monitors cover the rest. The board is the brightest panel in a dark hall, so it reads as a blank panel. VAULT CELL LIFT AUTHORISED reads only in part. | high | Move the board onto the wall bay between the pillars, remove the gauge box and monitors over it, cut the text to three lines, and light it. |
| 5 | Decon hall, x -24 to -128 at z ~191, facing west from (-26,-41,191) (C02, C03) | 104 studs straight with no side opening, no landmark until the Hornet wall-buy board. Signs at x -34 and -108 are overhead. The far end is dark and purple. A new player cannot see POWER on the -108 sign (only STAFF QUARTERS). | med | Add a junction or a bulkhead landmark at about x -66 (a lit frame, a colour band, a pillar with a stripe), a floor line from the hall to the Power door, and both destinations on one readable face. |
| 6 | Overhead arrows: Z8 (-117,-28,254), Staff Hall, facing +z (C08); Z2 (-34,-31,191); Z5 (-52,-19.4,453) | Arrows hang 11 to 27 studs above the floor, in a dark tall shaft. Readable only when you look up. Z8 POWER > is correct (points west). The Z5 arrow at -19.4 is 27 above the deck (numbers only). | med | Hang arrows at head height (about -38 to -36) on walls at junctions, lit, one destination per face. |
| 7 | Vault Cell lift room + pit, (-117,398) facing (-112,-52,428) (C10) | Strong landmark: lift cage at top, rails, stair. Pit floor is near-black. No sign says LIFT from the deck. | med | Lighten the pit floor, add a lit VAULT CELL LIFT sign at the shaft top, and light the call panel. |
| 8 | Staff Quarters, (-117,318) facing +z (C09) | Long dim hall, one light-grey centre stripe, few landmarks. No room name sign inside. | med | Add a lit landmark mid-hall (the showers or a bunk bay), room name on the entry walls, warmer lights along the walls. |
| 9 | Cafeteria MENU board (163.8,-36,314), read from (148,-41,314) (C11) | Pillar cuts MENU and the ration rows. A ceiling beam crosses the lower half. An orange tank hides the counter front. QUEUE HERE reads. | med | Move the board off the pillar line, clear the beam, and put the tank behind the counter. |
| 10 | Cafeteria YOU ARE HERE plan (163.8,-35,300) (C11) | The plan is a good colour key (green SPECIMEN, amber CAFE, blue SERVER, purple VAULT CELL, orange POWER) but a pillar hides its centre and the YOU marker. | med | Move the plan to a clear wall segment, and light the marker. |
| 11 | Tipped trolleys (96,-44.6,373) and serving line (149,-43,353), facing (96,-44,373) (C12) | Trolleys read as blue-grey slabs and debris on the floor, not carts. The counter is grey on grey and dark. | low | Taller upright carts in a contrast colour, and a TRAYS sign on the counter. |
| 12 | Server Room door (118,391) from the cafe side (110,-41,384) (C13) | Clear neon SERVER ROOM sign with a closed grate. Good. But the arrow "VAULT CELL > OBSERVATORY >" at (118,-34.5,398) is beyond the door, so nothing on the cafe side tells you the Vault or Observatory route. | low | A small route sign on the cafe side of the door (or a plan) naming the Vault Cell and Observatory. |
| 13 | Z8 arrow "POWER ^" (-111,-28,388), Staff Quarters | Points north to Power, but ^ means forward, which depends on the sign's facing. Not captured. | low | Check the sign facing and move it to head height. |

## Signage consistency
- Floor stripes by zone (13 total, all at doors) agree with the door frames and the plan colours: teal Decon, orange Power, light grey Staff Quarters, blue Server, purple Vault Cell, amber Cafe, green Specimen Wing, magenta Rod Bay, khaki Observatory.
- Gap: stripes only sit at doorways. Long halls (Decon, Staff Quarters) have no floor trail between doors, only a thin centre line.
- Conflict: Z2 arrow (-108,191) carries "< POWER" and "< STAFF QUARTERS" on one post. A player sees only STAFF QUARTERS (C03).
- Specimen Wing entrance: the frame and arrow do not line up with the opening (row 2).
- Door faces: the Server door's cafe face reads SERVER ROOM (correct, walk-into rule). The Cafe door's faces were not captured.

## Top 5 changes (in order)
1. Core pit rim: rail from x 22 to the rim at z 411, plus a lip (row 1). It kills.
2. Specimen Wing entrance: lit frame, sign and floor stripe on the x -22..0 opening, arrow moved beside it (row 2).
3. Power Station light: floor strip under the breaker and a warm pool on the lever (row 3).
4. Staff Hall notice board, MENU board and plan boards: off the pillars, cleared of pipes and monitors (rows 4, 9, 10).
5. Decon hall: landmark junction near x -66, floor line to Power, and head-height arrows (rows 5, 6).

## Captures (folder C:\Users\yaq\.claude\projects\C--Users-yaq-RobloxProjects-Outbreak\6f5a949f-8e9f-45cb-a0c8-d6a2950182ba\tool-results\)
- C01 spawn view, toward the first hazard door: clear sightline, good start (mcp-Roblox_Studio-blob-1797604268155-ooo4ln.jpg)
- C02 Decon hall junction facing west: 100-stud straight hall, Hornet board, STAFF QUARTERS overhead (…-1797604289121-smiyce.jpg)
- C03 Staff Quarters arrow at x -108: only STAFF QUARTERS visible (…-1797604300587-rgagu1.jpg)
- C04 Power door from Decon Control: clear POWER STATION sign and stripes (…-1797604310304-dgv4bc.jpg)
- C05 Power Station interior: near-black floor, MAIN BREAKER only (…-1797604318370-s10c9q.jpg)
- C06 Staff notices from 6 studs: too close, cropped (…-1797604327519-44u394.jpg)
- C07 Staff notices from 11 studs: text cut by pillars and gauge box (…-1797604332169-jkitlt.jpg)
- C08 Staff Hall overhead arrows from below: POWER > and VAULT CELL ^ readable, dim (…-1797604337202-nhe3pm.jpg)
- C09 Staff Quarters entrance: long dim hall, centre stripe (…-1797604346968-jcb6qx.jpg)
- C10 Vault Cell lift room: good landmark, pit floor dark (…-1797604355285-uomsmo.jpg)
- C11 MENU board + YOU ARE HERE plan in the cafe: pillars cut both (…-1797604367851-nyij41.jpg)
- C12 Trolleys + serving line: trolleys read as slabs (…-1797604373367-19rxdi.jpg)
- C13 Server Room door from the cafe: clear sign, closed grate (…-1797604377334-57ca9u.jpg)
- C14 Decon hall aimed at the Wing door: solid wall, door hidden (…-1797604386116-1x4o17.jpg)
- C15 Specimen Wing opening from the hall: pale corner, striped post, OPEN DOOR 750 prompt, no frame sign (…-1797604414716-698okz.jpg)
- C16 Core pit rim: GAME OVER screen (dead from the fall), no scene (…-1797604447697-e9jsnj.jpg)

## NOT CHECKED
- Observatory, Observatory stair, Specimen Wing interior and pit, core ring and bridges, Rod Bay, Decon Control plan board (-125.9,-33,172), Z3 "CORE ^" arrow (-40,-37,214), Cafe door's faces, the Z8 POWER ^ arrow facing. Why: the fall killed the character and the round ended, so the GAME OVER UI covered the rest of the captures; there was no budget for a second Play.
- Light levels: "near-black" is by eye, not measured.
- Objective HUD route (Coolant Cells first): not followed.
- Server interior, Freight Lift, Decon hub board.

Lessons for the lead:
- execute_luau Server: NoSpawns and DevGod are attributes (SetAttribute); `workspace.NoSpawns = true` errors.
- A fall into an open pit kills the round; LoadCharacter does not clear the GAME OVER UI, so later captures show it. Raycast the drop spot before a teleport.
- Boards need 10+ studs for the capture: 6 studs crops the text.
- Raycast the camera's forward ray before a capture: the 66-stud DeconC1 wall hid the Wing door.
