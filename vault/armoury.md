# Armoury (weapons, wall-buys, mystery box): design 2026-11-24

Source of truth for the weapons expansion. Stats go into `Config/Weapons.luau` (Lane B), box rules into `Config/Box.luau` (Lane A). Names are our own; take the genre's feel only, never another game's names, models or sounds.

## Research (2026-11-24)
- Genre pattern (CoD zombies, Mortuus):
  - Cheap wall guns near spawn (~500 rifle/shotgun), 1000-1500 SMGs/shotguns, and the strongest conventional guns box-only.
  - Ammo is re-bought at the wall.
  - The box is a points gamble (~950) with a moving location.
  - Wonder weapons are rare box rolls that clear crowds, limited to one per player.
- Mortuus (fan wikis, demo):
  - 30+ guns. The community's best picks are a heavy LMG and a fast SMG ("overtuned", banned in challenges) and a headshot SMG.
  - The box pool spans LMGs, SMGs, ARs, marksman rifles, shotguns and period guns, at a random spot each run.
  - Guide advice: before round 10, a wall gun plus ammo beats spinning the box.
  - The upgrade is a power-gated altar.
  - No official numbers exist.
- Lesson: wall guns must stay worth buying early. The box is the mid/late-game power jump, and wonder weapons are the jackpot.

## Balance basis
- Zombie HP (#481, tapering): 100 + 40/round to r9, then +10%/round easing 0.35 pts a round to a +3% floor (r5 260, r10 462, r15 709, r20 1003, r30 1569, r40 2109). Balance pass 2026-12-03: game.md.
- Head = x4 x gun HeadMult. Torso x1.25.
- Weapon levels (kills) give x1.25 / x1.6 damage; the later upgrade altar takes over past ~r20.
- DPS = Damage x Rate (pellets x damage for shotguns). "Sustained" includes the reload.
- Price follows sustained DPS plus ease of use. Every wall gun has one clear job; no gun beats another at the same price on every axis.
- Refill (ammo re-buy) = half the cost. Box guns come full. Starting pistol reserve tops up each round, as now.

## Roster (Level I numbers)
| Key | Name | Class | Source | Cost | Dmg | Rate/s | Mag | Reserve | Reload (tac/empty) | HeadMult | Falloff {start,end,left} | Notes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Pistol | Pistol | pistol | start | - | 30 | 6 | 8 | 80 | 1.6/2.0 | 1 | 60,160,0.7 | as now |
| Coachgun | Coachgun | sawn-off double barrel | wall Z1 | 500 | 24 x10 pellets | 4 (between barrels) | 2 | 30 | 2.2 (both) | 0.5 | 6,20,0.2 | huge burst, weak sustained, early panic button |
| Ranger | Ranger | semi-auto marksman rifle | wall Z3 | 750 | 75 | 4 | 10 | 80 | 2.2/2.6 | 1.25 | 80,220,0.8 | 1-shot heads to r7; Penetration 1 @0.7 |
| SMG | Hornet | SMG | wall Z1 | 1000 | 22 | 12.5 | 30 | 180 | 2.0/2.5 | 0.8 | 25,70,0.6 | as now |
| Patriot | Patriot | 3-round burst AR | wall Z5 | 1200 | 38 | burst 15, 0.28 s between bursts | 30 | 210 | 2.3/2.8 | 1 | 60,180,0.75 | accurate mid range |
| Shotgun | Breacher | pump shotgun | wall Z2 | 1500 | 26 x8 | 1.25 | 6 | 42 | shell 0.5 | 0.5 | 8,28,0.25 | as now |
| Speakeasy | Speakeasy | drum SMG, period piece | wall Z6 | 1750 | 32 | 11 | 50 | 250 | 3.2/3.6 | 0.9 | 30,90,0.6 | big mag, heavy (MoveMult 0.95) |
| MG | Grinder | belt MG | wall Z4 | 2500 | 40 | 10 | 75 | 300 | 4.6/5.2 | 0.75 | 50,130,0.7 | as now, Pen 1 @0.6 |
| Warden | Warden | .357 revolver | box | - | 120 | 2.8 | 6 | 60 | 2.6 speed loader | 1.3 | 50,140,0.75 | heads 1-shot to r13 |
| Rattler | Rattler | compact high-rate SMG | box | - | 20 | 16 | 40 | 280 | 1.9/2.3 | 0.9 | 20,60,0.55 | MoveMult 1.05, AdsSpeed 1.35 |
| Mauler | Mauler | drum auto shotgun | box | - | 24 x8 | 3.5 | 10 | 70 | 3.0/3.4 | 0.5 | 8,26,0.25 | close-range king |
| Brigand | Brigand | full-auto AR | box | - | 45 | 10 | 30 | 270 | 2.6/3.0 | 1 | 70,200,0.75 | best all-rounder |
| Hammer | Hammer | heavy LMG | box | - | 55 | 11 | 100 | 400 | 5.5/6.0 | 0.8 | 60,180,0.75 | top conventional, Pen 2 @0.65, MoveMult 0.82, AdsSpeed 0.6 |
| Longbow | Longbow | bolt sniper, scope | box | - | 450 | 0.9 | 5 | 40 | 3.2/3.8 | 1.5 | 300,600,0.9 | Pen 4 @0.8, scope overlay, hip spread huge |
| Thumper | Thumper | break-action grenade launcher | box | - | 600 direct, 400 splash r10 (to 30% at edge) | 1.2 | 1 | 24 | 1.6 | 1 | - | arms at 6 studs, self-damage 15 flat |
| Nova | Nova | plasma pistol (wonder-lite) | box | - | 450 direct + 300 splash r6 | 3.5 | 20 | 160 | 2.4 | 1 | none | green bolts, self-damage 10 |
| ArcCoil | Arc Coil | tesla rifle (wonder) | box | - | 1500, chains to 6 more within 12 studs, each x0.8 | 1.0 (0.25 s charge) | 3 | 21 | 3.5 | 1 | none | zombies jitter + smoke, arcs visible |
| Gale | Gale | air cannon (wonder) | box | - | 2500 cone 30 deg to 10 studs, falls to 30% at 30 | 1.2 | 2 | 12 | 3.0 | 1 | cone | launches zombies (ragdoll fling) |

Later (not this pass): Frostbite freeze beam (wonder), alarm-clock lure bomb (tactical slot), upgrade altar tiers.
Sanity check vs HP (r10 = 462):
- Ranger: 7 body shots or 2 heads.
- Brigand: ~1 s of fire. Hammer: ~0.8 s.
- Arc Coil: the primary kills to ~r23, arcs 1-2 to ~r20, the last arc to ~r9.
- Gale: kills point blank to ~r27, and at 30 studs to ~r13.
- Nova: direct plus splash kills to ~r15.
Re-check these in Play with DevShot before shipping.

## Detail tiers (Claude Design, same primitive-kit pipeline as the current guns)
- Wall guns: the current bar (~100-160 parts, real sub-parts, palette slots, lighter grey furniture so nothing reads as a black blob).
- Box guns: more. Optics (red dot / scope with lens tint), rails, sling swivels, wear on edges, two-tone furniture. Hammer, Brigand and Longbow are the showpieces.
- Wonder weapons: hero props (~200-300 parts) with glowing parts (Neon `Glow` slot, cap 0.55 per channel), moving bits the viewmodel can spin/pulse (Arc Coil coils + capacitor tubes, Gale intake fan + pressure gauge, Nova emitter rings + energy cell).
- One gun per Claude Design message (vault: multi-gun briefs stall).

## Gun art rules (2026-11-24, after the user rejected the first armoury pass)
- User: the Coachgun/Ranger/Patriot/Speakeasy look "skinny", the wood is ugly, the reloads look botty. Pistol + MG are the bar.
- Design work goes to the `gun-designer` agent (Fable). Reference concept first, user picks A/B, then build.
- Style: simplistic but detailed, like the MG: chunky clear blocks, readable silhouette, detail from real sub-parts (screws, seams, bands), never fussy or noisy.
- Thickness: scale every gun's receiver/grip/fore-end/mag cross-sections from the Pistol + MG ratios; the brief states the numbers. Chunky and readable in first person beats realistic slimness.
- Wood: modelled in Claude Design (grain bands, two-tone panels, worn edges, inlay/checkering as parts), never a plain part with Roblox Wood material.
- Reloads: real keyframed animations with easing, anticipation and settle (not code tweens between a few poses). Gate adds a "looks alive" check, not just clipping.
- The 10 box/wonder guns shipped from `claude-b/longbow` (user call, 2026-11-24) as first-pass models; each gets the art pass after the Coachgun sets the bar.

## Wall-buys on LAST STOP (one or two per zone, cost rising outward)
| Zone | Gun | Spot (Lane A picks the exact wall; pre-ship gate: flush, off every door incl. the neighbour room's, outline clear) |
|---|---|---|
| Z1 Shop | Hornet 1000 (exists) + Coachgun 500 | Coachgun on the shop front wall by the counter, visible from spawn |
| Z2 Garage | Breacher 1500 (exists) | - |
| Z3 Forecourt | Ranger 750 | outdoor wall facing the pump loop (long sightlines suit it) |
| Z4 Diner | Grinder 2500 (exists) | - |
| Z5 Car Wash | Patriot 1200 | tension lane wall near the blind exit |
| Z6 Motel / Laundromat | Speakeasy 1750 | laundromat or ground-floor wall facing the pool loop |
| Z7 Drive-in | none (box spot + the screen set piece) | - |

## Mystery box
- Cost 950. One box live at a time, marked by a pale light pillar visible over the roofs. The other spots show an empty pallet.
- Spots on Last Stop (5): forecourt (start spot, exists at 3,0,-21), diner storeroom corridor, back lot, motel pool deck, drive-in concession. Each is on clear floor with room to stand at the front.
- Roll:
  1. The lid opens, light spills out, a hum swells.
  2. Gun models rise ~1.5 studs out of the box, floating and slowly spinning. They cycle, swapping fast and then slower (0.08 s up to 0.4 s), for 4.2 s.
  3. The last model bobs and spins for 10 s; only the buyer can take it (prompt "TAKE <NAME>").
  4. If it isn't taken, it sinks back and the lid closes. No refund.
- Weights: wall guns 3 each, Warden/Rattler/Mauler/Brigand/Thumper 6, Hammer/Longbow 4, Nova 3, Arc Coil/Gale 1.5 each.
  - Never roll a gun the buyer holds.
  - Max one wonder weapon (Nova, Arc Coil, Gale) per player, and each wonder only once per match while someone holds it.
- Moving: the first 4 rolls at a spot are safe, then the move chance is 15% + 5% per roll.
  - A move rolls a CROW instead of a gun: it bursts out cawing, the 950 is refunded, then the box lifts on its chains into the dark and bursts into feathers.
  - It lands at a different spot (never the same one) with a thud and the light pillar after ~8 s.
  - Our own beat, not a teddy bear.
- Model ("relatively large and long"): a long weathered weapons crate, ~7 long x 2.6 deep x 2.6 tall studs, on a low pallet.
  - Dark olive wood planks with grain strips, steel edge banding, corner brackets, rivets, rope handles, a hasp + padlock that hangs open, a few stencil-panel blanks.
  - Hinged lid as its own group (pivot on the back edge) for the open anim.
  - Bright "?" marks on the front, back and lid top: a SurfaceGui glyph with LightInfluence 0 and a Neon backing glow, pale gold-white, pulsing slowly. This is the one sanctioned bright glow on the map (the user asked for "shining bright"), with a PointLight.
  - The inside is lit gold when open.
  - Claude Design, hero-prop detail.
- Sounds: lid creak, hum swell, a tick on each model swap, a reveal sting, the crow caw + flap, the chain lift, the landing thud. All licensed, varied per vault rules.

## Animations + feel per new gun (Lane B, existing procedural Viewmodel system)
- Per gun:
  - fire: kick + recoil pattern, slide/bolt/pump/charge motion;
  - reload tac + empty: mag out/in, bolt or charging handle; shells for shotguns; speed loader for the revolver; break-open for the Coachgun/Thumper; cell swap for wonders;
  - ADS: sight alignment, scope overlay for the Longbow;
  - sprint pose, equip/raise.
- Both hands grip (vault lesson: the gun must sit inside the palm-finger opening). Clip check by sampling hand points in gun OBBs every frame for every state, before the reviewer.

- Reloads are keyframe tracks in `Poses` (`keyed(u, {{u, value}})`): gun turned toward the camera so the action reads (not just tipped down), hands never through the gun (clip sweep in Play, DevPoseU), real holes where rounds go in. Coachgun: muzzle-down flip, one shell per chamber from over the top (2026-11-24, user).

## Sound rules (the user: quality only, slight pitch change)
- Licensed Creator Store ProSoundEffects/Roblox only, picked by ear-relevant title and checked in game.
- Per gun: crack layer (3-4 takes, rotate, never the same take twice in a row), mech layer (bolt, action) and a zone tail.
- Pitch +-3-5% and volume +-10% per shot. Never one take at a fixed pitch.
- Each gun class sounds distinct (revolver boom vs AR crack vs LMG thump). Wonder weapons get their own charge/fire/impact set (electric arc, air whoomp, plasma zip).
</content>
</invoke>
## Model bar from the user's reference (2026-11-25, a chunky sci-fi revolver shown in Blender)
Use these for every new gun and when a current gun gets its art pass ("it all comes together"). Take the method, not the gun.
- **Layers:** three depths everywhere: a dark body shell, a raised plate over it (~0.01-0.02 proud), a trim rail proud of the plate. Never one flat face.
- **Two tones + one accent:** near-black gunmetal and a dark grey, then ONE warm accent (brass / tan) on about a fifth of the surface: side plate, grip panel, one block marking. No third colour.
- **Markings are shapes, not texture:** one bold marking per side (a block with a sawtooth top) cut to the panel, sitting across a panel edge; no wood grain, no noise.
- **Cut-outs sell depth:** rounded slots (vertical pairs, one long horizontal), recessed holes with a screw inside, a stepped notch at the front of the plate. Slots are real recesses: darker, 0.005+ deep.
- **Barrel depth:** a heavy barrel block as tall as the receiver, split by a seam line into rear + front sections, bevelled along its top third, muzzle face rounded and slightly proud; the bore is a real hole.
- **Round against flat:** one smooth round form (the cylinder: bands, flutes, a pill-shaped recess) in a square frame cut-out.
- **Bevels on every edge** big enough to catch a highlight line; panel seams are thin dark gaps, not lines on top.
- **Silhouette:** raised rear sight, stepped front sight block, curved hammer spur, beak over the grip, flat grip foot, an angular guard / bar. Readable filled in black.
- **Grip:** curved dark frame with one inset polished panel (gradient catch-light), not checkering.
- Scoped guns (Scope = true): the scope toggle blanket-sets LocalTransparencyModifier on every arms part; anything a gun hides itself (posed hand behind the block fist, a crossbow's bolt) must be re-applied after it. Quarrel showed both hands + a bolt in the lens until fixed (2026-11-27).
- Feel pass (2026-11-27): reloads are keyframe tracks in `Poses.RELOAD[name]` (Hermite: motion flows through keys, `stop = true` = a real beat; overshoot-and-settle written as keys). Pistol / mag-swap guns run them through the old machinery (`arg.track`), others (Quarrel) through `Poses.tracked`. Aim-in = FEEL.aim { roll, dip, settle }.
- The block hand is a 0.17 cube turned with the arm: its corner rides 0.02-0.04 above the hand point. A carried mag needs `magGap` 0.03-0.12 (per gun) or the block sits in it; check with a DevPoseU frame scan (u 0.02..0.98, worst clip > 0.012 per frame), not a live sweep (15 fps unfocused misses frames).
- Kestrel optic: the housing walls inside the tube made a 3.4 cm window (tunnel); walls belong outside the tube radius.

## Gunsmith optics (2026-12-05, user via lead: "make 5 scope types, lock 3 until power is on, copy CoD")
- Set (Config/Attachments, each `Cod` field names its model): Mini Reflex (MW2019 Operator Reflex / DeltaPoint) + Tube Red Dot (Aim-Op Reflex / CompM4 on a riser) free; Holo (Corp Combat Holo / EOTech EXPS3), 4x Combat Scope (Scout Combat Optic / ACOG TA31 chevron), 6x Marksman Scope power-locked.
- Compat is one table: rifles all 5, SMGs no 6x, shotguns the 1x three, pistols only the Mini Reflex, Longbow/Bulwark keep their own scopes.
- Models: kit `assets/design/OutbreakGuns/optics-kit.js` (all 5 are Claude Design builds, project "Outbreak 3D game asset kit"; briefs in brief-optics-v2.md / brief-optic-holo-v2.md; pull a file with the OmeletteService GetFile POST from the page and splice it verbatim) -> `Config/OpticKit` (origin = rail top centre at the base's rear end, markers EyeRear/EyeFront, reticle drawn on part LensFront). Small sights are two parts (rail-clamp base with a knob + body, PF style).
- Seating: low at the back of the top rail over the rear of the receiver (refs/bunker-bench/scopes-2026-12-05); never slid forward onto rail ribs; rides the frame (a pistol's slide), never the bolt.
- Any optic hides the rear irons and every front post/tower reaching within 0.075 of its sight line.
- Kit rules: nothing below y -0.008 (rail-clamp jaw lips only, all at x +-0.033/0.034); side knobs / levers sit up on the base; regenerate with KIT_PREC=4 (3 decimals merged 1 mm details).
- Guns whose top rail is a feed cover (MG, `SEAT_ON` in AttachModels): every optic puts its rear on the cover's rear end, as on an M249; the receiver behind it is not rail.
- Front-post hide is measured from the seat's own sight line (lowest, mount-independent), so the same parts hide with every optic.
- Seat lift: the optic stands on the highest sight-free part under its OWN base length (measured per optic, 5 mm steps): a short sight measured over a long column floated on the MG cover.
- Built-in carry optics come off whole under an optic (Kestrel: bar, posts, bevels, front post plates + screws, the charging handle on the bar): hide everything that rode on a hidden part or it floats.
- Eye relief (Attachments `Eye`): Mini 0.2, Tube 0.26, Holo 0.3, 4x 0.24, 6x 0.3; holo v2 ring circle 0.56 fills its wide window; a bigger holo window with thin walls reads right in ADS, a deep eye made a tunnel.
- Lens SurfaceGuis draw even on parts hidden by LocalTransparencyModifier: switch fitted SurfaceGuis off while scoped (Viewmodel) or the 3D reticle shows in the 4x/6x lens view.
- Gate: tools/gunsmith/attach_scan.luau in a Server task (writes _G) -> 60 sets, 4534 pieces, 0 findings with the 5 Claude Design kits (2026-12-05); side-view sheets per optic in the notes folder.
- Base-on-rail gap checks: compare part boxes (base rear / bottom vs the support part's rear / top in Grip space). Raycasts lie here: attachment and gun parts are CanQuery false, and a base sunk 4 mm into the rail puts the ray origin inside it (ignored).
- 1x optics: a little of the gun showing through the window is fine (user 2026-12-06), so nothing is hidden for it. Optic housings get lit bevels (OPTIC_EDGE) and lifted polymer (OPTIC_POLY), so they don't read as one black block.
- Teammate ADS pose (FX/Others ADS) was solved by forward kinematics on the Operator rig: the holo's rear lens at (0.1, 1.97, -0.62) in root space, level with the eyes. Override a pose in a preview by writing Motor6D.Transform in task.defer from PreSimulation, since Others writes after a plain handler.
- Teammate ADS: on the block head the stock runs ~0.6 studs inside the lower hood/shemagh (cheek weld), accepted 2026-12-06. Clearing it would put the stock top under the shemagh (y 1.66) and the lens back at ~1.75, near the old chin height (1.66) the user flagged. It reads fine from the side and 3/4; only a low front view shows it.
- 4x/6x aim through a lens view (UI/Scope) past 0.85 aim: camera zoom would blow the gun model up, so the model's glass can't be the magnified view.
- Recoil 2026-12-05: camera x1.5 / model x1.3 on all guns (was x1.3 / x1.15); Grip -25% kick/climb, Comp -30% climb -35% side, Suppressor -10%; the model kick takes the parts' Kick too.
