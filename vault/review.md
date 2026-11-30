# Play-test review (the user's eye)

The `playtest-reviewer` agent judges a build the way the user does: as a player in Play, first person, walking every route.
Edit-mode captures from floating cameras missed most of the user's complaints in rounds 5-6. Nothing visual is "done" until this review PASSes.

## Method
0. Only after the pre-ship gate (`vault/preship.md`) and the Studio sweep are clean. Re-review rounds walk the changed + failed zones; the full walk is for the final PASS. Report each finding's CLASS (checklist id) so the builder fixes it map-wide.
1. Studio state first; if the user is in Play, wait. TestLock = "R".
2. Play → Client: `Remotes.Party:FireServer("Solo", "LastStop")`, hide the menu (studio-mcp.md), MaxHealth 1e6, open every zone (Zone attrs Open + sink the buyables like Unlocks does), FireRateMult 0.001 + Reserve 0 so captures don't fire.
3. Walk, don't teleport: `Humanoid:MoveTo` between route waypoints (every doorway, stair, gallery, aisle, alley). A waypoint not reached in 6 s = BLOCKED finding (doorway, seat, prop, rail).
4. At every stop (≈ every 12 studs + every room centre + every buyable/wall-buy/power): capture eye height, 4 yaws (0/90/180/270) + 1 looking DOWN 35° (floor items) + 1 UP 30° (ceiling, roof, rails). Pin the camera with a BindToRenderStep (studio-mcp.md), RequestStreamAroundAsync first. Save every image path.
5. Scripted sweeps (Server context, read-only):
   - loose items (Spill*, Prop parts < 3 studs, posters, flyers, bins, chairs): raycast down from the bottom face; gap > 0.05 = FLOAT, sunk > 0.15 = SUNK. Wall items: gap to wall > 0.05 = OFF-WALL.
   - GetPartsInPart of every prop against wall/floor/ceiling parts = CLIP.
   - wall-buy boards: distance + overlap vs wall, door frames, other props (board or outline in a doorway = FAIL).
   - rails/fences: gaps > 0.5 between runs, posts not touching the floor/stair, rails cutting a walkway.
   - window sockets: frame centred on the opening, bottom on the sill, planks inside the frame.
6. Judge every image against the checklist below. A finding = zone, position, image path, checklist id, the fix.
7. Verdict per zone: PASS only with zero findings in A-E. Then stop Play, clear TestLock.

## Checklist (from the user's own feedback; append every new round)
A. Placement
- A1 Nothing floats, nothing sunk: floor items rest ON the floor, lying on a side at believable angles, near where they fell (a shelf, a counter), not scattered randomly.
- A2 Nothing clips through walls/floors/ceilings; no part of one prop through another (car in a building, plank through a wall, hood through a booth).
- A3 Wall items flush on the wall (posters, wall-buys, signs, panels), never in a doorway or over a frame.
- A4 Cars, wrecks, barriers grounded: wheels on the ground, no sinking.
- A5 Window frames fitted: centred on the opening, sill level, planks inside.
B. Structure
- B1 Rails/fences continuous: no gaps, posts on the floor/stairs, never cutting off a walkway or landing.
- B2 Every opened door leads into a walkable room; floor under every door; no grass/terrain showing through floors.
- B3 No doorway or route blocked by a seat, table, prop or collider (7+ wide clear).
- B4 No single-sided / see-through meshes (roller doors, roofs), no z-fighting.
- B5 Buyables fully block until bought (no walking through, no jumping over); visible door that opens.
C. Detail
- C1 Real-object meshes for small things (products, spills, posters, flyers): no bare boxes/cylinders, no stacked primitive "AI" displays.
- C2 Glass is visible: tint + reflection, cracks on many panes, some smashed with jagged edges, shards on the floor below. Fridges included.
- C3 Hero props read at a glance (compressor, fuse box, concession hut); the fuel pumps are the bar.
- C4 Rooms not overcrowded: one story per corner, clear floor around the player path; remove filler that doesn't belong (random kiosks, extra displays, stray tables).
- C5 Apocalypse feel everywhere: blood smears, graffiti, damaged cars (doors open, smashed glass, smoke/fire on some, a few headlights on), flickering lights even after power, debris, police tape.
D. World
- D1 Outside the playable area is never flat empty land: tree line has depth (layers, undergrowth, fog), roadside dressing, wrecks, fences, terrain shape, distant lights.
- D2 Lighting: dark mood but readable, never pure black areas; no glare-white neon.
- D3 Zombie origins make sense: plank windows / forest edge / fences, never an open gap a player can walk out of.
E. Weapons + feel
- E1 Wall-buy outlines don't clip into walls, frames or props; readable from the zone entry; eye height.
- E2 Viewmodel: stocks shown, no fingers through the gun, nothing oversized.
- E3 Sounds: iconic per gun, pitch/volume varied per shot, ambient sparse and not annoying. Melee: each weapon its own miss whoosh, flesh hit, hard-surface hit and head/lodge hit, layered with a zombie reaction, onset exactly at contact (default knife unchanged).
- E4 Left hand is the simple block fist on every weapon, melee too (no posed fingers); the plain knife shows NO left hand (user 2026-11-30); the Knuckler shows no left hand at all (user 2026-11-29).
- E5 (2026-11-30: the Knife, Firebreak, Hawk and Karambit now hold with their custom closed grips, Viewmodel GRIPS: no loose fingers; the older wording below is history) Right hand on the Knife, Firebreak, Hawk and Knuckler is the posed, detailed gripping hand wrapped round the handle (like the pistol grip; handle along the hand's pistol-grip line, HOLD Rx 75-90, no wrist bend); the Tsukiyo and Ripsaw keep the block fist (user 2026-11-29). The detailed hand reads the same size on screen as the block fists / pistol hand (Viewmodel HAND_SCALE: Firebreak 1.35); the Knuckler's D-guard wraps the fingers with the blade out past the thumb; a long haft at rest stands up (Hawk ~75 deg, head up) unless the user's reference shows otherwise; each weapon's combo cycles 3 distinct swing directions (diagonal, overhead vertical, backhand), not variants of one (user 2026-11-29). Since 2026-11-30 the Firebreak is one-handed (the user's video) with no HAND_SCALE (its fist is close); its and the Hawk's rests come from the user's video / screenshot (fist low right, haft near vertical, head at the top); heavy swings show a held wind-up and a held follow-through, and the view moves with each swing (MeleeCam) (user 2026-11-30). Heads face like the user's refs measured against the view ray (edge receding into the scene, not the cheek square to the eye); the right hand on the Firebreak / Hawk / Karambit is its custom closed grip (Viewmodel GRIPS): nothing sticks out of the fist (user 2026-11-30).
- E6 Mag reloads: the new mag reads as a SEPARATE part (lighter body, baseplate lip outside), lines up under the well with a gap, then goes straight up the well axis; it never slides through the grip or frame (clip-scan the mag vs every gun part, not just the hand).
- E7 Sights: guns ship on iron sights you can aim through (front post inside the rear aperture/notch); optics only as upgrades. Scopes (Longbow, Bulwark) are smooth circles: no block segments with gaps.
- E8 Melee read: the head/blade faces the way it cuts, edge forward; no haft that reads too long or head too small (Firebreak, Hawk). Firebreak rests upright: haft vertical, head up.
- E9 Longbow: after every shot the RIGHT hand visibly cycles the bolt on the right side (the hand must actually show).
- E10 Clip scans cover the whole visible arm (fist, cuff, watch, sleeve), the resting hold included, not just the fist (the Mauler's wrist sat 0.10 inside its drum while every fist scan was clean).
- E11 Judge reload timing from a real-time video (video_capture of each reload at full speed), not frozen frames: frozen DevPoseU frames converge and hide sequencing bugs (the Shotgun's end pump racked before the hand reached it).
- E12 Reloads keep the gun close: small turns, no wide profile swing, the right (gun) arm never extends out; compare against the user-approved version side by side (pistol v5-vs-v8 sheet).
- E13 Improve, don't remake: a reload change keeps the original structure; the PR shows a before/after sheet at the same u values (old main vs new) so a structural replacement is visible.
- E14 A reviewer fix that moves the look far from the user-approved one is held for the user, not shipped (the pistol drifted v5 -> v8 one FAIL at a time).
- E15 A local reload tweak (one beat) is diffed against the previous version of the SAME gun over the whole reload (Lune samples): only the intended u-range may change (Kestrel #396 meant to change u<0.12 and silently dropped its bolt charge, #397).
- E16 Melee rest holds read like a Dead Island 2 viewmodel: fist low right with its forearm in from the bottom right, the weapon side-on with the edge in; one hand leans up and in (head upper right), two-handers stand upright with the hands apart, the katana runs up and across, the chainsaw low with the bar out ahead. A stick held straight up, or one big forearm with the hand off screen, is a FAIL.
- E17 Melee/weapon front points away from the camera, into the world: tools/anim/melee_dotcheck.luau (in Play) or melee.py tipDot / edgeDot, tip . look 0.1-0.5 at rest and at swing start / end (never <= 0, never into the screen), edge . look > 0; and the review sheet puts each weapon beside a real first-person reference frame of the same weapon type (side by side, not from memory).
- E18 Melee poses are a 2D landmark match per key to ONE time-aligned reference frame: grip x/y, tip x/y, haft / blade angle and visible length (% of screen height) within ~5 %, printed on the sheet, with our render overlaid at 50 % on the reference (same aspect) for rest + contact; the weapon lies across the view at the reference scale (rig closer, arms not shrunk).
- E19 Melee holds are checked against the user's own reference screenshots (vault/anim-study.md 'user melee refs') by 2D landmarks: grip, tip, angle, length, hands shown; the user's refs beat any other reference.
- E20 Melee frame gate (hard): `python tools/anim/melee_gate.py` passes - every move at u step 0.005 (the game's own sampler via Lune): 0.05 <= tip . look <= 0.5 and <= 30 deg turn per frame at full speed; no forearm / sleeve end floating mid-view (the melee sleeves run past the elbow; the arm rises from below the screen).
- E21 Melee follow-throughs stay near (hard, in melee_gate.py): the hand keeps the rest's distance (+-20 %), the weapon's visible length stays >= 0.6 x the rest's while on screen (it never shrinks off into the distance), follow-throughs sweep off a screen edge and recover from below; whenever the right fist is on screen its forearm + melee sleeve reach past a screen edge and the forearm never hangs from above. The forearm is never seen end-on into the lens (axis . look <= 0.7 while its near end is in view) and the arm covers <= 20 % of the screen; edge-led sideways cuts use the per-key wrist bend (MeleeMoves wf, wy) instead of hanging the arm (lead 2026-11-28).
- E22 Hand-speed gate on every reload change: tools/anim/handspeed.luau in Play (tac + empty, each run 3x and gated on the worst run, from the reload start to 0.5 s after it ends, so the blend back to the hold counts): no visible left hand moves more than 0.15 of the screen in any 0.05 s. Moves and jumps between two frames where the hand is off screen at both ends do not count (the fist handing over to the posed hand below the frame); a fixed gun is tuned to <= 0.12 for margin (one run varies +-0.03-0.05, #401). (#397: the Kestrel fist snapped 0.76 studs in one frame as the action ended.)
- E23 Weapon meshes (2026-11-29, user screenshots of 12 guns/melees): no thin trim (bevel, edge, spine, rail) ends past the part it sits on, no two parts share a same-facing face plane (z-fighting), pointed tips are wedges, not crossing bars poking past each other. Build/WeaponTidy does the first two at build; check close-ups of the tips and backs of each weapon.
- E24 Melee hand seating (in Play, every frame of each swing): in the weapon's Grip frame the right fist's blocks touch or wrap the handle on all four sides, worst gap <= 0.01 (fingers, palm, heel, fingertips); the Karambit's index finger through the ring. Video-copied moves (Karambit, melee_gate VIDEO_FLIPS) are exempt from E20's 30 deg/frame: <= 135 deg/frame, no sample spiking past 1.8x both neighbours, mid-flip frames skip tip <= 0.5 / size; side-by-side sheet (video frame | ours at the same time) before PR. The fist is straight in line with the forearm (no wrist bend, user 2026-11-30).

F. UI
- F1 A UI change leaves the PC layout unchanged: home columns, title and pages sit fully on screen at 1080p and smaller windows (#355 shifted the menu 120 px up-left).
- F2 Every list scrolls to its last item (mouse wheel + drag), e.g. the admin panel.
- F3 Effects: each kind of effect reads as its own thing (gun wisps vs rolling gas vs steam vs dust); no one flipbook reused where it looks wrong.

## Feedback log (one line per round: what the user caught that review missed)
- 2026-11-23 r5: floating spills, crude shop stacks, missing glass, compressor unreadable, see-through roller doors, doors into unwalkable rooms, grass under floors, car in a building, grass bumps, floating barriers, rails cutting the gallery, bullets stopped by decor.
- 2026-11-23 r6: floor items still floating/random, fridge glass + cracks still missing, Hornet board off-wall and in a door, window frames dropped, overcrowded shop (car-picture display, blue kiosk), empty land past the car park, flat tree line, diner booth hood glitch, seat blocking the diner door by the Grinder, stray laundromat table, rail gaps, boring outskirts, wall-buy outlines clipping, not enough apocalypse dressing, weak power-on moment, gun sounds repetitive, birds annoying.
- 2026-11-23 r7 (process): reviewing takes too long and delays maps. ~19 rounds, mostly script-findable classes, so the pre-ship gate (preship.md) now catches them before upload.
- 2026-11-27 melee feel: left hand must be the simplified block fist on melee too (Tsukiyo / Ripsaw had the posed hand).
- 2026-11-27 bug list: Bulwark scope blocky with gaps, Kestrel had an optic (iron-sight rule), Firebreak facing wrong + too long / small head, Longbow needs a right-hand bolt per shot, Quarrel reload redo, admin panel wouldn't scroll, PC menu shifted after #355, one smoke flipbook reused everywhere, knife right hand over-simplified by #349. → E5-E9, F1-F3.
- 2026-11-28 pistol reload v4: the new mag looked like a mesh clipping into the gun, not a separate mag going in. → E6.
- 2026-11-28 specials review (lead relay): the Mauler's left wrist (GloveCuff) sat inside its drum at the resting hold and on the tac return; only the fist had been scanned. → E10.
- 2026-11-28 rest-layer review (lead relay): the Shotgun's end pump racked with no hand on it, visible only in real time; every PR had said "not checked: full speed". → E11.
- 2026-11-28 user tested the reloads (lead relay): Pistol + Sovereign angles too wide, the arm extends out too much, wanted the empty-mag drop + slide-release reload; no real Desert Eagle research; Kestrel arm in the way; reloads were remade, not improved. → E12-E14.
- 2026-11-28 melee holds (user, lead relay): every melee but the knife was held "super awkward" (Firebreak: only the left forearm on screen; Hawk: a stick held straight up; Ripsaw one-handed). → E16.
- 2026-11-28 melee holds pass 2 (user, lead relay): "why is the front of the weapons facing the player instead of outward": the rests stood the weapons up (Firebreak head tilted back at the lens, tip . look -0.14); no dot check, no reference frame beside them. → E17.
- 2026-11-28 melee blender-v1 (lead review): tip . look 0.7-0.9 pointed the weapons into the screen (katana a needle, axe tiny over the crosshair), weapons half the reference size, half the reference strip blank. → E18, E17 range 0.1-0.5.
- 2026-11-28 melee holds (user screenshots via Anim Lab): axe one-handed mid-haft at ~40 deg, katana near-vertical out past the top, knuckler blade up-left + left guard hand, chainsaw bar upright right of centre: our holds followed lead/DI2 picks instead. → E19.
- 2026-11-28 melee gate v3 (reviewer FAIL 0/5): floating forearm boxes, one-frame flips (KatanaFlat 159 deg, HawkChop 105 deg) a 0.02-step scan missed, grips under the pommel, no Ripsaw left hand. → E20.
- 2026-11-28 melee v4 (lead review): after contact the weapons flew away and shrank (AxeOverhead u .50-.75 a tiny axe with no arm; KatanaDiag a small sword mid-screen) and the forearm's back end showed mid-view. → E21.
- 2026-11-28 melee v5 (lead review): AxeOverhead wind-up peak showed the forearm end-on, a box face filling the top-right quarter; sideways cuts could not lead with the edge on a rigid wrist. → E21 (end-on, cover, wrist bend).
- 2026-11-29 melee v6 (reviewer): the posed left arm of a one-handed melee rode the swing up into view (Firebreak wind-up); KatanaDiag slid along its blade (a pull-back, not a cut) and let go before the cut; KatanaThrust pointed straight up; Ripsaw dead centre and small. → E21, E19.
- 2026-11-29 melee v7 (reviewer): hiding the one-handed melee's left arm by LocalTransparencyModifier left its watch dial (a SurfaceGui) floating alone in the wind-up; part-count scans missed it. → E10 (hide / scan SurfaceGuis + Decals with the arm).
- 2026-11-29 weapon meshes (user): extended edges on the knife tip + Firebreak edge, z-fighting / poking parts on the backs of the Sovereign, Pistol, Vandal, Warden, Knuckler handle, Ripsaw blade joint, Rattler sight, Grinder (MG), Hammer; no review looked at the weapon models close up. → E23.
- 2026-11-29 melee tweaks (user via lead): the Firebreak wanted two hands (right detailed, left block), a natural second swing instead of the level sweep left; the Hawk angle was off; the Knuckler showed a left hand; the right hand on the Firebreak / Hawk / Knuckler should be the detailed gripping hand; the Ripsaw chain should run while held. → E4, E5.
- 2026-11-29 melee tweaks 2 (user via lead): the Firebreak rest angle drifted from the user's axe shot, its detailed right hand looked too small, its swings all came from the right (wanted an overhead etc.); the Knuckler was held the wrong way round; the Hawk was held awkwardly low. → E5.
- 2026-11-30 melee video round (user via lead): the Firebreak swings felt light (no held wind-up / follow-through, no camera motion) and its hold angle wasn't the user's video; the Hawk sat low and awkward vs the user's screenshot; the Knuckler is replaced by a karambit. -> E5.
- 2026-11-30 Firebreak hands (user via lead): "No, two hands": the one-handed video hold dropped the left fist; the video's angle and swings stay with the left block fist riding the haft. -> E4 (the left block fist is on every two-hand melee, the video ref included).
- 2026-11-30 facing + grips (user via lead): the Firebreak / Hawk heads still faced wrong (the cheek square to the eye: offline edge.look was judged on the camera axis, not the view ray); the Hawk too big; the detailed right hand's pistol fingers stuck out on the melees. -> E5.
- 2026-11-30 plain knife (user via lead): two hands and the posed pistol hand read messy on the knife: one hand, a simple closed grip. -> E4, E5.
- 2026-11-30 knife / karambit round 3 (user via lead): the knife grip too thin, a left-arm part at the far right of the knife swing (the LeftArm part wasn't in the hide list: scan ALL non-right parts per frame), swing 2 not a turning backhand, the combo didn't reset after a pause; karambit hold not ss2, moves not like the video, inspect pops. -> E4, E5.
- 2026-11-30 karambit video round (user via lead): the swings / inspect weren't the video's and the hand floated beside the knife (in-game the whole closed grip sat 0.17 off the handle: anchored on the left arm's Palm; Blender renders looked fine). → E24.
- 2026-11-30 simple hand (user via lead): the closed fists followed each handle's angle and read as a bent wrist (knife 27 deg off the forearm); the karambit inspect too fast, a glitch at its end (the arm reversed on the catch while the spin finished), the karambit too close. → E24 (straight fist), inspect settle.
