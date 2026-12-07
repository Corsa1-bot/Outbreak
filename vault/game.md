# Outbreak: game design

## Concept (2026-11-20)
- Co-op round-based zombie survival, 1-4 players, FIRST PERSON. Own take on the CoD Zombies (BO1/BO2) formula, the genre Mortuus (Steam 3680170) also uses. Original name, map, art, UI; never copy Mortuus/CoD names or art.
- Look: super simplistic. Minimal flat UI (dark translucent, off-white/khaki text, one red accent), condensed caps font, dark moody lighting.
- Why: Roblox zombie wave games are old/small; co-op PvE shooters rare on Roblox.

## Genre pillars (to build over time)
- Rounds get harder: more zombies, more health, faster.
- Points from hits/kills/repairs buy doors, debris, wall guns, mystery box, perks, weapon upgrade altar.
- Windows with planks: zombies tear planks off and climb in; players hold to repair for points.
- Gore: limbs come off where you hit; leg loss = crawler.
- Later: procedural/modular rooms, power switch, elements, post-round upgrade pick, run modifiers, special enemies, bosses, easter eggs, perks, skill tree, gun skins, map variants, level progression.

## Phase 1 scope (now)
- Menu: title OUTBREAK; PLAY, CUSTOMIZE, SETTINGS, SHOP, QUIT (only PLAY works). Top right: Level + thin bar "Kills/KillsGoal", Money under it, big blank bundle box under that. Background blank.
- Spawn in a plain starter room (Blender, low detail) with windows + planks.
- Loadout: pistol (slot 1) + knife (slot 3). First-person arms, procedural anims: idle sway, walk bob, fire kick, reload, knife slash.
- Dynamic crosshair (spreads on fire/move, recovers). Recoil + camera kick.
- HUD: top-left round number + "N ZOMBIES LEFT"; bottom-left points + red health bar ("830 POINTS ... 100/100"); bottom-right weapon card (icon, MAG / RESERVE, LOW warning, slots 1 [pistol] 2 3 [knife]).
- Zombies: 3 types, walk/run/attack/climb anims, spawn at windows, tear planks.
- Screen blood when hurt; blood splatter on zombies; limb dismemberment by hit location (high priority, make it look great).

## Zombie types
| Type | Phase | Role | Speed | Health × | Damage |
|---|---|---|---|---|---|
| Walker | 1 (starter) | Shambling base zombie | walk → jog → sprint as rounds rise | 1.0 | 50 |
| Runner | 1 (starter) | Lean, fast, fragile, from round 4 | sprint | 0.6 | 35 |
| Brute | 1 (starter) | Big, slow, tanky, knocks planks fast, from round 6 | walk | 3.0 | 80 |
| Crawler | state | Any zombie that lost both legs/one leg; drags itself | slow | — | 30 |
| Bloater | later | Explodes on death, gas cloud | walk | 1.5 | burst |
| Screamer | later | Scream speeds nearby zombies | jog | 0.8 | 30 |
| Spitter | later | Ranged acid glob | walk | 1.0 | 25 + DoT |
| Hounds | later | Special round every ~5-7 rounds, fast pack | sprint | 0.5 | 30 |
| Boss | later | Every 10 rounds, arena fight | — | huge | — |

## Numbers (BO-style starting values, all in Config)
- Health: 150 at R1, +100 per round to R9 (950), then ×1.1 per round.
- Count per round, solo: 6, 8, 13, 18, 24, 27, 28, 28, 29; R10+ = 24 + floor(0.09·r²) solo, 24 + floor((n−1)·0.18·r²) for n players. Max alive 24. Spawn delay 2 s → down to 0.5 s.
- Speed: walkers walk R1-3, mix jog R4+, sprint R8+.
- Points: 10 per hit, kill 60, headshot kill 100, knife kill 130, plank repaired 10 (cap per round 500).
- Hit multipliers: head 4×, neck 2×, torso 1×, limbs 0.75×.
- Pistol: 8 mag / 80 reserve, 30 dmg, semi-auto max 6 shots/s, reload 1.6 s (empty 2.0 s).
- UI refs: `assets/refs/menu_ref.png`, `hud_ammo_ref.png`, `hud_points_ref.png` (layout/feel reference only).
- Knife: 150 dmg, lunge 1.5 studs within 6 studs, 0.6 s cooldown.
- Player 100 HP, 2-hit-safe at full (50 dmg), regen after 4 s no damage.
- Windows: 6 planks, zombie tears 1 plank per 1.2 s, repair hold 0.75 s per plank.
- Gore: limb takes a share of hit damage; when a limb's damage ≥ 40% of zombie max health OR the killing blow lands on it → sever (detach Motor6D, physics fall, blood spray, stump decal). Both legs/one lower leg gone → Crawler. Head severed = kill.
- Level: KillsGoal = 25 × Level (tunable). Money: earned at match end = points / 10 (placeholder).

## Upgrades (round 3, Lane A) — data in `src/shared/Config/Upgrades.luau`, logic in `Services/Upgrades.luau`
- After every survived round each player gets 3 cards and picks 1 (15 s, random on timeout). Same spirit as a roguelite post-round pick, all our own names.
- Rarity (5 tiers, round 4): Common / Uncommon / Rare / Epic / Legendary (rank 1-5). Roll the rarity first, then an upgrade inside it. Weight at round r = Base × (1 + Grow × (r−1)): Common 55 (−3%/round, floor 12), Uncommon 25 (+2%), Rare 14 (+6%), Epic 5 (+10%), Legendary 1.5 (+15%). Round 1: 55/25/14/5/1 %, round 10: 39/28/21/9/3 %.
- Tiers: most upgrades go I→II→III; an owned one can be offered again to level it; a maxed one is never offered. Sights are one exclusive group (one sight at a time).
- Categories (card icon = category): Weapon, Sight, Melee, Gore, Economy, Survival. Elements come later.
- 33 to start: Weapon (Hot Loads, Hair Trigger, Speed Loader, Deep Pockets, Steady Hands, Extended Mag, Compensator, Scavenger, Last Round, Executioner), Sight (Reflex Sight, Holo Sight, Laser Module, Quick Holster), Melee (Sharp Edge, Long Reach, Butcher, Bone Saw), Gore (Hollow Points, Kneecapper, Splatter, Gutter Rat, Deadeye), Economy (Bounty, Carpenter, Interest, Jackpot), Survival (Thick Skin, Adrenaline, Second Wind, Bloodthirst, Juggernaut, Last Stand).
- Server applies everything (damage, mag, limb break, points, heals, damage taken, regen, walk speed, max HP); feel stats go to client attrs (contract).
- Upgrades reset when a new match starts (PLAY).

## Wall guns + progression (2026-11-21, wall-guns session) — stats in `Config/Weapons.luau`, spots in `Config/WallBuys.luau`
- Research (CoD BO1/BO2): MP5K wall 1000 / ammo half price; Olympia 500, Remington 1200-1500; 2 guns + knife (3 with a perk); Pack-a-Punch 5000 (Cold War tiers 5k/15k/30k), rarity tiers Common..Legendary. Roblox zombie games: wall buys + box, no per-gun XP found.
- LAST STOP: Hornet SMG 1000 (shop back wall, by spawn) -> Breacher pump shotgun 1500 (garage, behind the 750 door) -> Grinder MG 2500 (diner, deepest). Re-buy = ammo at half price (refused when full). Clearance drop halves both.
- Slots: 2 guns + knife (`GunSlots`); buying with both full replaces the gun in your hands. Downed = pistol if you still carry it, else slot 1. Pistol reserve still tops up each round; wall guns only via refill / Full Load.
- Roles: pistol = precise starter; SMG = fast, mobile, best ADS, short falloff; shotgun = 8 pellets, 1-shot body to ~r5 point blank, useless past ~28 studs, shell-by-shell reload you can fire out of; MG = heavy (x0.85 walk, slow ADS), long falloff, punches through 1 zombie at 60%.
- Weapon levels (per match, per gun): kills with that gun -> II at 50 (x1.25 dmg, x1.2 mag, red furniture), III at 150 (x1.6, x1.5, gold). Hooks: attrs `Kills_<Gun>` / `Level_<Gun>`, `Levels` table. Later: a Pack-a-Punch-style machine that buys a level (5000 / 15000) on the same table; saved weapon mastery camos across matches.

## Decisions log
- 2026-11-20 — First person, BO1/BO2 rules as base, Mortuus-style minimal UI direction.
- 2026-11-20 B — Controls: LMB/R2 fire or slash, R/X reload, V/R1 quick knife, 1/3/wheel/Y swap. FOV 80 in game. Pistol is semi-auto (press per shot).
- 2026-11-20 B — Spread is real: crosshair gap = the cone the shot is drawn from (base 0.35°, +1.4° moving, +1° bloom per shot, recovers ×e^-6t). Recoil = 1.6° kick that recovers + 0.35° permanent climb.
- 2026-11-20 B — Client predicts Mag/Reserve/Weapon attrs locally for instant HUD; server values overwrite when they change.
- 2026-11-20 B — Blood: Gore remote → mist, droplets that splat on the map, wound disc welded to the hit part, spray on sever. Local shot on a zombie adds an instant mist before the server confirms.

- 2026-11-20 — Phase 1: pistol reserve refills to 80 at each round start (no wall buys / max-ammo drops yet). Zombie walk/run/idle use Roblox's zombie anim pack (616168032/616163682/616158929); attack/climb/crawl are posed on Motor6Ds by the server.
- 2026-11-20 B (round 2) — Knife alternates forehand/backhand; 0.5 s swing (wind-up 0.15 s, strike at 0.17 s, follow-through, recover), lunge lands with the strike. Shell casings and dropped mags are real physics parts (cap 16 casings / 4 mags, 5 s / 8 s life).
- 2026-11-20 B — Viewmodel for real-size pistol: grip 0.85 studs in front (0.32 right, 0.36 down); knife held hammer-grip, handle on the 15 deg grip rake (HOLD 75 deg).
- 2026-11-20 — Round 3: post-round upgrade pick replaces the 10 s intermission; repair 20 pts/plank; bullets pass barricades.
- 2026-11-20 — Round 4: killing blows down you instead of killing (45 s bleed-out, 4 s teammate revive to 50% HP, downed get up at round end); all down → 2 s → game over. Jump height 4. Client owns WalkSpeed after spawn.
- 2026-11-20 B (round 4) — Movement: client owns WalkSpeed = BaseWalkSpeed x (sprint 1.45 / crouch 0.55 / downed 0.25), tuning in Config/Movement. Sprint = LeftShift (pad L3), forward only, cancels ADS, gun lowered + canted; trigger drops sprint and the gun needs 0.28 s to come up. Crouch = C toggle / LeftCtrl hold (pad B), camera 1.6 lower. Air shots +4 deg spread, landing +2.5 fading over 0.4 s. Jump/land kicks on camera + viewmodel.

- 2026-11-21 — Drops (`Config/Drops.luau`, `Services/Drops.luau`): 3% boost / 2.5% power-up per kill, max 5 per round, 25 s on the ground (blinks last 6 s), pickup radius 4 (server-checked). Boosts = picker only, lost on death, 9 stats x 5 rarities (e.g. Speed +1/2/3/4/6 %), stacked on top of upgrades. Power-ups (team): Full Load, One Shot 20 s, Blast Wave (+400), Clearance (half price 30 s), Double Take 30 s, Board Up (+200), Cash Drop (+500). Zombies killed outside a window drop just inside it. Blast Wave kills drop nothing.
- 2026-11-21 — Settings panel (Valorant-style crosshair editor + share code `OB1;...`, controls/keybinds, video, audio groups, HUD/accessibility) saved per player; QUIT = confirm + server kick (Roblox can't close the client). Death: dead while the team stands = spectate until next round; game over = "YOU DIED!" results over a map orbit (stats, coming soon, codes, group, RETURN TO LOBBY). Starter codes OUTBREAK $250, LASTSTOP $150, RELEASE $500 (till 2027-03-01).
- 2026-11-21 — Roblox group = Modal Studios (64639297), used by JOIN GROUP (Config/Social).
- 2026-11-21 — Zombie health: 100 + 40/round to round 9, then +10%/round (was 150 + 100/round); torso hits x1.25, limbs x0.9. Pistol = 3 body shots / 1 headshot on round 1, 7 / 2 on round 5. No new weapons yet (user). ADS walk x0.7. Glowing red front-sight dot (brighter when aiming).
- 2026-11-21: pistol ADS marker is a thin red neon slice on the top of the front sight post (rear face, post width), never a ball, dot or floating chevron; menu/results force MouseBehavior Default every frame (FirstPerson).
- 2026-11-21 — Boss "Behemoth" every 5 rounds (tier = round/5; HP 2800 x1.8 per tier x (1 + 0.75 per extra player); horde x0.45 alongside). Tiers: Feral r6, Armoured r8, Bloater r11 (Config/Zombies). Any leg loss = crawler for every type.
- 2026-11-21 — Admin test commands in live servers: /round N, /spawn, /god, /points (owner, group rank >= 254, Config/Admin list). A zombie that makes no progress for 25 s is relocated; after 3 tries it is removed so a round can never hang.
- 2026-11-22 — Default FOV 75 (was 80, user). Saved settings keep their own value.
- 2026-11-24 — Armoury expansion (user): 14 new guns (4 more wall-buys on Last Stop: Coachgun 500, Ranger 750, Patriot 1200, Speakeasy 1750; box-only Warden, Rattler, Mauler, Brigand, Hammer, Longbow, Thumper; wonders Nova, Arc Coil, Gale), mystery box 950 with 5 spots + crow move. Numbers + rules: vault/armoury.md.
- 2026-11-25 — Zombie walking (`Zombie/Mover`): brains only set a goal (go / stop / face); every frame `Humanoid:Move` steers along the path toward the furthest point in plain sight (Blockcast, body width), direction smoothed, neighbours pushed 3 studs apart. New path swaps in when ready; unreachable goals use the nearest floor and keep it 3 s; straight-line mode needs 1.5 s since it was last lost. Never MoveTo per waypoint (overshoot = back and forth).
- 2026-11-25 — Crawlers: the lying torso held the root off the floor (Freefall forever): everything but the root goes to group Ghost, HipHeight 0.1. Chest block: `Blocker` column under the root, CanCollide on CLIENTS only (World/ZombieBlock), so players bump, the server is never shoved.
- 2026-11-25 — Boss: forecourt (zone 3) open = runs out of the trees down a clear lane and leaps the roadside fence (the navmesh stops at the map edge); else the nearest unsealed plank window. `/open` opens every zone (admin).
- 2026-11-26 (user): THE HOLLOW (r20) is a necromancer: no acid; raises rings of Skeletons (Claude Design `skeletons-kit.js` -> ModelKit4; MaxAlive 8, counted in the round, die with it, no drops) and roars (Config.Boss Kinds.Abom.Howl: damage + StunnedSlow stun + cold edge vignette, client `Boss/Necro`). Purple TINT.Void kept until the user picks a new colour.
- 2026-11-27 (user): the left hand is ALWAYS the simplified block fist (Viewmodel SIMPLE), melee included (Firebreak, Tsukiyo, Ripsaw); never the posed detailed hand.
- 2026-11-28 (user): reloads: every reload plays the EMPTY reload (all guns); no wide profile turn / extended arm; the Vandal is option C, canted close and low (assets/anim-review/vandal/options.png).
- Melee holds follow the user's screenshots (2026-11-28): Firebreak one-handed at rest and in swings (left arm away); Knuckler shows a left guard fist; katana near-vertical from the bottom edge; Ripsaw bar upright.
- 2026-11-30 (user): the Knuckler is replaced by a KARAMBIT (knife slot, same stats/price/sounds): claw blade, short handle, finger ring at the pommel; key Karambit, old saves map Knuckler -> Karambit (PlayerData RENAMED). Kit: assets/design/Armoury2/karambit-kit.js.
- 2026-11-30 (user): karambit moves (Lane B, from the user's video 3jTjra0vEqM: reverse grip, index finger in the ring, slashes / hooking pulls / stab; no left hand). The Firebreak follows the user's video oxlSfnAg40M (one hand, heavy swings, camera motion).
- Karambit moves copied frame by frame from the user's videos (2026-11-30): swings Cod83-AX3WA with its timing (Slash 0.7/0.11, Hook 0.93/0.38, Stab 0.75/0.17, client feel; Cooldown unchanged, a click after it cuts the swing), F inspect PoLxoSm76P0 (four flips round the ring finger). Its fast flips are allowed past 30 deg/frame (lead).
- Karambit on-screen size stays as is (larger than in the video Cod83-AX3WA); only the moves copy the video (user 2026-11-30).
- 2026-12-02 (user): diner JUKEBOX (Services/Jukebox on Diner.JukeboxB): needs power, 500 points, a random jazz track (never the last one) in 3D from the box; prompt off and neon pulsing while it plays. Round start plays the RoundStart sting; each plank nailed on plays a wood-mallet hit.
- 2026-12-02 (user): admin FREEZE ROUND (/freeze, workspace attr Frozen, Services/Freeze: no spawns, zombie roots anchored + anims paused, no damage, round timers + bleed-out hold, clears when the match ends) and GIVE TO PLAYER (TO: cycles the server's players; gift = skins / gloves / abilities / starter unlocks saved like a purchase, Credits, Money, saved SkillBonus points, a weapon in hand now).
- 2026-12-03 (user: "fix the buffs/nerfs per weapon"): balance pass on the #481 health curve (before/after table in the PR): Hornet 26 dmg / HeadMult 0.9, Breacher 32, Coachgun 21 (still 1-shots to r5), Ranger HeadMult 1.15 (heads 1-shot to r7), Warden 150 (heads 1-shot to r16), Rattler 24, Brigand 50, Kestrel 43. Sovereign kept at 160: a 15k paid unlock stays premium even above the box ARs (lead). Rule: price/tier orders late TTK, box guns beat wall-buys at the same job; Thumper/Nova left as the user set them 2026-12-01.
- 2026-12-03 (user: "see all movement from their teammates including sprint, bullet tracers, crouching, aim in"): teammates are posed in third person by client FX/Others from char attrs Pose (flags Sprint 1 / Crouch 2 / Slide 4 / Aim 8) + Pitch that the owner sends on remote Pose (<= 10/s, on change; Services/HeldGun stores them) and player attr Reloading: hold, ADS, sprint (gun low across + run stride), kneel / crouch-walk, slide, reload, melee swings (OthersShot swing), a kick per shot, upper body pitched to the look. Shots: tracers from their muzzle; area guns draw their round / arc / gust from it (WeaponFX). Studio: workspace.DevMates rigs are posed too (Dev teammate).
- 2026-12-03 (user: "Downed player model needs to be made"): other players see a Downed teammate on the ground (FX/Others): falls in 0.4 s, on their back propped on the left elbow, pistol held out ahead (follows their look pitch), right knee up; moving = feet-first drag crawl (heels pull, elbow pushes); BeingRevived = the pistol arm reaches up; stands up in 0.5 s on revive. Their own view unchanged (camera already drops Movement DownedDrop 2.6).
- 2026-12-03 (user): ROUND-1 INTRO + SPAWN GAP. After the spawn fly-in hands back, ~2.75 s of quiet, then ROUND 1 slams in (metal slam + low boom, flash, shards, jolt), 0.5 s later a RADIO COMM panel (walkie icon, static, speaker waves) captions "Last until dawn..." with a radio voice (tools/vo/radio.py: edge-tts GuyNeural, 300-3400 Hz, soft clip, squelch + static; music ducked via Sfx.duck), then the RoundStart sting. Once per match, round 1 only (UI/RoundIntro). Every round: zombies (and boss summons) wait Rounds.SpawnGap = 4 s after the banner (round 1: after Rounds.IntroTime); Rounds.FirstDelay 3 -> 5.2.
- 2026-12-03 (user: "have radio play before the round 1 appears on screen so its in order"): round-1 intro order is now hand-back -> 1.5 s beat -> radio comm + subtitle (2.1 s) -> ROUND 1 slam 0.4 s after the radio clicks off -> RoundStart sting; FirstDelay 3.9, IntroTime 5.6, FirstSpawnGap 10 after it.
- 2026-12-03 (user: "make it a few seconds longer at the start make a script relevant and end it with the line we have now"): round-1 radio is the Evac Command call (RadioIntro 126198868236970, 9.35 s; 3 subtitle chunks timed to the words), ROUND 1 slams 0.4 s after it; IntroTime 12.95, FirstSpawnGap 10 -> 8.3 (user: "1.7s earlier"), join -> first zombie ~25.3 s. Then "should be 6 s": short call RadioIntro6 113284220955081 (5.97 s voice), IntroTime 10.2, join -> first zombie ~22.4 s.
- 2026-12-03 (user: "add performance mode in settings"): VIDEO > Performance mode (PerfMode, OFF by default, live). Looks only: FX/Quality lowest budget, Bloom/Blur/DOF/SunRays off (map ColorCorrection + Atmosphere kept), motion blur off, no light shadows, zombies/gibs cast no shadows, world particle rates x0.4, corpses hidden locally 3 s after death, gibs 4 s, casings/mags x0.4 life, Quality.distanceScale() 0.6 for detail distances (zombie LOD).
- 2026-12-03 (user): glove skins like CS gloves, each in its theme: every glove has its own pattern family + a leather overlay + accent tones (Config/GloveSkins, Shared/Modules/GloveSkin), emblems after round 2 (user: skins "amazing", emblems "SO bad"): Hazard badge, Crimson simple red spider, Aeri anime-girl sticker, Gilded a raised 3D gold crest (Parts), Dawn none. New gloves VIPER (450 C, Epic) and VOLT (500 C, Epic; replaced the scrapped KOI before it shipped). Gloves now have a Rarity (Config/Skins names). Brief: assets/gloves/BRIEF.md.
- 2026-12-03 (user: "in co-op have players spawn next to each other but not parallel ... 2 back to back, 3 a triangle"): Services/SpawnFormation. 1 = the spawn as is (no random jitter now), 2 = back to back 1.6 apart on the facing axis, 3 = triangle r 2.2 facing out (slot 1 forward), 4 = 2x2 grid (front row forward, back row backward, columns 2.6 (2.2 had the Operators' hands touching), rows 1.6); >4 adds columns, not rows (extra rows would stand face to face). Slots by join order, kept for respawns; spots drop to the floor and pull in toward the centre past walls/props/ledges.
- 2026-12-03 (user: "admins get all skins. make sure all data saves for player even if admins gives them stuff"): admins (Admin.is) own every skin, glove, finisher and Customise item, worked out from the catalogues on join (PlayerData.setAdminAll; never saved per item, so new items count; Studio: DevAsPlayer turns it off for tests). Admin gifts to players are normal saved unlocks. Saves are session-locked (Services/ProfileCore); Robux receipts are granted once per PurchaseId and saved before PurchaseGranted.
- Zombie count per round = solo count x players (duo 2x, trio 3x, quad 4x); max alive 24 +8 per extra player (user 2026-12-03).
- 2026-12-04 (user: "have a distanced shot play so you can hear it from far away"): teammates' shots crossfade from the near fire sound (~50-75 studs) into a distant layer (FX/DistantShot: the same take low-passed + reverb tail, sound-speed delay, per class pistol / rifle / LMG / shotgun / sniper / explosive, audible to 400 studs, pool of Quality.cap(8, 3)). Teammates' Ripsaw: a two-handed chainsaw hold + grind push/shake (FX/Others HELD).
- 2026-12-04 (user): boss health x players (PerPlayer 1: duo x2, quad x4); boss core x5 (was x6), headshot upgrades count 25 % on bosses, core capped at x8 before the skill-tree Deadeye; BLAST WAVE chips bosses 5 % instead of killing them; co-op spawns one zombie per player at once (different spawns), then the round's gap (>= 0.25 s a zombie); mystery box TAKE is the buyer's only (others see NOT YOURS); RESTORE LOADOUT 25 R$ product offered when a round brings you back without guns you had (starter + knife always free; product id still 0 until created).
- 2026-12-04 (user): gunsmith bench in the Last Stop Garage (replaces Workbench_s2). Attachments per gun per match (Config/Attachments: Reflex 750, Holo 1000P, 4x 1750P rifles/DMR/LMG, Compensator 500 / shotgun Choke 500, Suppressor 1000, Grip 500, Laser 750P, Fast Mag 750, Ext Mag 1250P; P = power on to buy). Lost on death, RESTORE LOADOUT brings them back; Longbow/Bulwark keep their own scopes; wonder weapons take none.
- 2026-12-04 (user: Last Stop bunker): a sealed civil-defence bunker at the drive-in's east end (headwall face x 181, aisle z 78, facing west), in an east notch of the fence (x 166 -> 176, z 60..96, player caps to y 24). Power off: inert, dim red emergency lights. Power on: two red beacons spin, a siren wail every 20-30 s, radio call "Power's back ... Get to it." for all; the first survivor within 35 studs plays "That's the one ... Break it open." for all. Door health 5600 x players, bullets / melee / splash only (no hit over 8 % of max), only while powered. Breach: zone 8 (stairs + room) opens and the rest of that round rushes (Rounds.Rush: +6 zombies a player, gaps x0.3, +8 alive). Room centre: Pack-a-Punch PLACEHOLDER buys the held weapon's next level (II 5000, III 15000). Room windows + interior dressing wait for the user's interior reference.
- 2026-12-06 (user): the Vault Cell replaces the bunker Pack-a-Punch placeholder (Config/VaultCell). Round vault door stands open; E with a gun -> card pop-up -> the gun goes in on a tray, the door shuts in cold ice dust, a timer (7 s) runs while the coolant tubes fill, then it comes out. Max 3 uses per gun, 5000 / 15000 / 30000; use 1 = element (Ice / Electric / Fire / Metal), uses 2 + 3 = one of 3 additions on that element path. PROTOTYPE: no effects yet (attrs Cell_ / Element_ / Perk2_ / Perk3_<Gun>, cleared with the gun). Model: Claude Design project 7c11edb0 (assets/design/VaultCell).
