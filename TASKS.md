# Who owns what

Full ownership rules + remotes/attributes: `vault/contract.md`. Update this file when you start or finish a task.

## Lanes
| Lane | Owner | Code | Studio |
|---|---|---|---|
| A — server, world, zombies, ALL 3D models | Desktop Claude (main account) | `src/server/`, `src/shared/Config/{Zombies,Rounds,Points,Levels}`, `src/shared/Remotes.luau` | Workspace.Map, Workspace.Zombies, ServerStorage, ReplicatedStorage.Models |
| B — client: menu, HUD, first person, weapons feel, screen FX | Desktop Claude (main account; 2nd account paused 2026-11-21) | `src/client/`, `src/shared/Config/Weapons.luau`, `src/shared/Modules/` | none (UI built in code) |

## Phase 1 — Lane A
- [x] Remotes.luau + Config tables (Zombies, Rounds, Points, Levels) per contract
- [x] Blender starter room script → Workspace.Map.StarterRoom (spawn, 4 windows with 6 planks each, zombie spawn points outside) — built as Parts from the Blender box dump, see report
- [x] Play remote: spawn player in room, GameState, Round loop, ZombiesLeft, Level/Kills/KillsGoal/Points/Money attrs
- [x] Windows: planks break per zombie, hold-E repair (ProximityPrompt), points
- [x] Zombie AI: walk to window → tear planks → climb in → chase → attack; 3 types per Config
- [x] Weapons server: Fire/Knife/Reload/Equip validation, damage by hit part, points, HitConfirm
- [x] Gore: limb sever + crawler + Gore remote
- [x] Claude Design: Pistol, Knife, Arms, Walker, Runner, Brute → ReplicatedStorage.Models (contract shapes) — converted to Parts, no Import 3D
- [x] Zombie animations: walk, run, crawl, attack, climb
- [x] Merge, test round 1-5 end to end

## Phase 1 — Lane B
- [x] Menu (OUTBREAK, PLAY, CUSTOMIZE, SETTINGS, SHOP, QUIT; level bar + kills goal, money, blank bundle box); only PLAY works
- [x] HUD: round + zombies left (top-left), points + health bar (bottom-left), weapon card + slots (bottom-right)
- [x] First-person camera + viewmodel (placeholder until Models land), sway/bob
- [x] Pistol: fire (client raycast → Fire remote), recoil, slide/muzzle flash, reload anim, ammo from attrs
- [x] Knife: slash anim, lunge, Knife remote
- [x] Dynamic crosshair + hitmarkers
- [x] Screen blood on PlayerHurt; blood splatter/decals on Gore + HitConfirm
- [x] Swap placeholders for ReplicatedStorage.Models when A lands them (code ready: `Combat/Models` picks `Models.Weapons.<Name>` / `Models.Arms` by name automatically; verify once A imports)

## Shared file claims
- 2026-11-21 session settings-death: `src/shared/Remotes.luau` (adds Settings/SaveSettings/Quit/RedeemCode/CodeResult/ReturnToLobby), Menu hookups via `Menu.on` + GameOver handoff only (play-flow owns Menu), `src/server/Services/{PlayerData,Survivors,Match}.luau` small stat hooks, `src/server/Zombie/Damage.luau` kill/headshot counters. New files: `src/client/Settings/**`, `src/client/UI/DeathScreen.luau`, `src/server/Services/{Settings,Codes,RunStats}.luau`, `src/shared/Config/{Settings,Codes,Social}.luau`.
- `src/shared/Remotes.luau` (Party, PartyEvent), `src/client/UI/Menu.luau`, `src/server/Services/Match.luau` (Match.join): play-flow session (2026-11-21). Menu hookup for other sessions: `Menu.on("SETTINGS", fn)`, `Menu.show(page)`, `Widgets.page(Menu.root, title)`.
- `src/server/Build/BuildProps.luau` LIGHT table: Lane B tunes light brightness there (the builder is B's, moved into Build/ by A).
- `src/shared/Config/Sounds.luau`: Lane B (round 2), weapon SFX ids.
- `src/shared/Config/init.luau` (moved from Config.luau): Lane A, done.

## Done
- 2026-11-22 wall-guns feedback round (PRs #112-#121, TestLock GUNS released): 1) SMG ADS through the hood ring (sight tops along the gun's up axis); 2) default FOV 75; 3) long-gun reload: left hand pulls the mag, new one rides up, bolt on empty; 4) shotgun hand cups under the pump; 5) SMG hand wraps the foregrip, MG under the handguard (roll/offset per gun, Studio DevRoll/DevLeft); 6) MG belt feeds one link per shot and shortens below 7 rounds. Weapon levels II/III left as they are (user will explain later). Not re-checked by eye: SMG reload after the hold change, shotgun pump with the new hold.
- 2026-11-21 wall-guns session (PRs #102-#108, TestLock GUNS, play-tested): **3 wall guns on LAST STOP.** Hornet SMG 1000 (shop back wall), Breacher pump shotgun 1500 (garage), Grinder MG 2500 (diner); re-buy = ammo at half price. Models from Claude Design project "Outbreak gun kit briefing" (`assets/design/OutbreakGuns`, `Build/GunKit`, 386 parts). 2 gun slots + knife, per-gun ammo attrs, pellets/falloff/head mult/penetration, shell-by-shell reload you can fire out of, weapon levels II/III by kills (camo + dmg + mag), chalk boards, HUD name/level/slots, admin /give /level.
  - Checked live (DevShot through the real client code, dummy zombie): damage at 5-110 studs matches Config for all 4 guns (incl. falloff), heads, shotgun 8 pellets, MG penetration (60% into the 2nd zombie, SMG none), SMG partial reload 27/180 -> 30/177, shotgun 5 shells 1/40 -> 6/35 (client/server drift found + fixed, #108), level II at kill 50 (+1 mag, red camo, BREACHER II), wall buy, refill 750 + refused when full, buying with both slots full replaces the held gun, hip + ADS framing per gun.
  - build-reviewer: Shotgun + MG PASS, SMG FAIL (thin floating stock, all-black) -> fixed in #110 (thicker rails + brace/collar, grey furniture; Breacher gunmetal receiver, Grinder olive cover/bipod). Edit-mode Models rebuilt (Kit ...d2d4631d), TestLock released.
  - Not verified: Full Load drop on all guns (user was playing during the test), reload/pump timings by stopwatch, sounds by ear (licensed picks by title: assets/ids.md), diner buy by E (closed zone pulls you back; same code path as the shop/garage buys), level III, downed -> pistol, phone layout of the prompt/card, 2+ players. HUD ammo can flicker by 1 while auto-firing (server echo of an older Mag).
- 2026-11-21 boss-hits (PRs #99, #100, TestLock BOSS): **Behemoth couldn't be hit** - his body parts are in collision group Ghost (no snagging), Ghost doesn't collide with Default, and the client gun raycast / knife spherecast ran as Default, so shots passed through him (repro: casts at every part hit the road/shop behind). Fix: group `Shot` (no parts; collides like Default + Ghost) = CollisionGroup of both casts. Knife server reach measured to the part's nearest point (12-stud boss). Knife at a window: the 0.9 sphere caught the frame -> thin ray, then the lunge target. Earlier 180/60/38 test fed the hit part to the remote directly (skipped the client cast). Real-path test `tools/tests/hit_matrix.luau` (DevShot/DevSlash hooks, /ammo): boss 0 real misses over walk/close/far/side/behind/under, mid-slam (crouch + air), enraged; Feral/Armoured/Bloater 0 real misses pistol + knife. Every OK shows HitConfirm + health drop + bar drop.
- 2026-11-21 round-fix (PR #97, TestLock BOSS, play-tested): **round stuck on "1 zombie remaining" fixed + admin commands.** Cause: the Brain side-step retry reset the stuck timer to 1.5 s every time, so a wedged zombie never hit its 8 s relocate; GroundSpawn_1/2 sat inside the truck wrecks and wedged them (seen live: Walker frozen in TrailerWest at round 4). Fixes: stuck timer keeps counting; Services/Zombies count = live set (death/removal/destroy each counted once); 1 s watchdog (fell below map / no body / 25 s no progress -> relocate via attr `Unstick`, 3 strikes -> removed, boss only relocated); spawns pick a spot with room; GroundSpawn_1/2 moved to (+-68, 3, -44) on the open road. Admin: `/round N` `/spawn Spec` `/god` `/points N` (TextChatCommands) + ADMIN panel tab (left edge, in a match); server-checked in `Services/Admin` (Studio, place owner, `Config/Admin` UserIds / group rank >= 254). Jump clears zombies + drops and skips the banner/upgrade pick. Not verified: live server admin check (Studio is always admin), panel look on phone.
- 2026-11-21 boss-round session (PRs #87-#96, TestLock BOSS, play-tested): **crawlers, zombie tiers, Behemoth boss.**
  - Crawlers: any leg sever → prone body (server C0, replicated; upright root box stops eating shots), client crawl cycle (arm-over-arm pull, leg drag, lunge swipe, dust + thud) in `client/World/Crawlers`. Per-type `CrawlMult`/`CrawlDamage`. Checked: Walker/Brute/Feral/Armoured/Bloater all go prone, Feral crawls 2x.
  - Tiers (Claude Design project "Outbreak Zombie Kit", `assets/design/OutbreakZombies2`, `ModelKit2`, custom-proportion rigs): Feral r6+ (red eyes, claws, speed 17), Armoured r8+ (helmet eats one head hit then flies off, vest x0.55, sparks), Bloater r11+ (bursts on death, 45 dmg with falloff, gas cloud). Weights ease in over 3 rounds. build-reviewer: Feral/Armoured/Boss PASS, Bloater FAIL → fixed (glow only belly boils + ooze).
  - Boss every 5 rounds (`Config/Boss`, `Zombie/Boss`, `Modules/BossPose`, `client/Boss/*`): BOSS ROUND card + sting, roar intro (invulnerable), breaks through a window, walk/run chase, smash, telegraphed jump-slam every 5 s (3.5 s enraged) with dust shockwave/air ring/debris/cracks/flash + concussion (blur, grade, ringing + muffled SFX, slow, aim drift), ducks under low ceilings, flinch, enrage at 40%, death collapse, weak-spot growth (x3 on the head mult), +1000 kill, guaranteed Legendary boost + power-up, boss music, top bar + overhead bar, BOSS DEFEATED banner. Dev: Workspace attrs `DevRound`=n, `DevSpawn`="Boss" / "Type[:Crawler]", player attr `DevGod` (Studio only).
  - Checked live: card, bars, roar/breach/smash/slam cycle, telegraph, slam VFX, damage numbers (weak spot 180 / head 60 / body 38), enrage, death + 1000 pts, helmet knock-off, burst damage. **Not verified:** the guaranteed drops on the kill (player stood on the corpse, likely auto-picked), BOSS DEFEATED banner + music/stings by ear, 2-4 player balance, crawl cycle filmed on the new rigs (numbers only), boss bar on phone, boss through every window of the map.
- 2026-11-21 map rework session (TestLock MAP; place v74): **Last Stop full rework**, 3 squash PRs: #82 world (terrain/hills, highway into the fog, poles+wires, ~940 pines, skyline, wrecks), #84 shells (facades, REAL storefront windows, parapets, roof kit, signs, wall packs), slice 3 interiors + story (fridge, coffee, fallen stock, garage tire rack/compressor/engine, diner back bar + meals, storeroom, chain-link fences, graffiti/flyers/tape) + terrain-through-floor fix. Builders `tools/map/{world,shells,story}.luau`. Reviewer fixes applied; pathing = pre-rework; zombies reach every zone; render ~5 ms. Report: `assets/refs/map1-rework/REPORT.md`. Open: Window_1_1 crowded by the counter. (GroundSpawn_1/2 moved out of the wrecks, PR #97.)
- 2026-11-21 map detail session (TestLock MAP; place v60): **Last Stop detail pass, same layout.** Agents `roblox-builder` + `build-reviewer`, rules in `vault/building.md`. Pumps/canopy/sign, shop gondolas + drop ceiling, diner booths/counter/menu/checker, garage sedan/lift/shelf, wainscot on all interior walls (`tools/map/*.luau`). Reviewer PASS x4; pathing no regressions; zombies reached the player in every zone; 60 fps. Report: `assets/refs/map1-detail/REPORT.md`.
  - Not done: shop counter/ATM/fridge, exteriors (shop facade, diner roof sign) and outskirts untouched. Pre-existing for Lane A: GroundSpawn_1/2 inside the truck wrecks; Window_1_1/1_3 no path at radius 1.8.
- 2026-11-21 settings-death (PRs #67, #70, #73-#75; play-tested, TestLock SETTINGS):
  - **Settings** (menu button + P in game, opaque full screen): crosshair editor (colour presets/hex, outline, dot, lines with opacity/length/thickness/offset/movement+firing error, knife dot, live preview, share code `OB1;...`; no outer lines per user), controls (sens, ADS sens, invert Y, hold/toggle ADS/sprint/crouch, rebindable keys), video (FOV, shake, bob, motion blur, brightness, blood, fog/dust), audio groups (master/effects/ambience/UI/music), HUD (scale, hitmarkers, hit sound, popups, FPS, colourblind) + COMING SOON rows. DataStore `Settings_v1`.
  - **QUIT**: confirm, then server kick with a goodbye.
  - **Death**: game over = "YOU DIED!" results over a map orbit (run stats tracked on the server, coming soon list, ENTER CODE, JOIN GROUP, RETURN TO LOBBY); dead mid-run = spectate a teammate till next round. Menu also has a small code/group box under the buttons. Zombie counts red (round start bigger).
  - Checked in Studio: settings panel, codes (redeem/once/invalid), results stats + orbit, menu box, red counts. **Not verified:** saving (Studio DataStore API off), invert Y / sensitivity by hand, spectate (needs 2 players), RETURN teleport on a real game server, group prompt (GroupId 0 until the user gives the id).
- 2026-11-21 drops session (PRs #64, #65 + polish; play-tested, TestLock DROPS): **zombie drops are in.**
  - Boosts (picker only, lost on death): 9 stats x 5 rarities via `Upgrades.addBoost`. Power-ups (team): Full Load, One Shot, Blast Wave, Clearance, Double Take, Board Up, Cash Drop. Config `Config/Drops.luau`, contract "Drops".
  - Checked in Play: all 7 power-up effects (points, x2, half-price prompts, all zombies dead with no chain drops, all windows boarded, ammo refilled), Health boost +30 max HP, popup look vs ref, timer row, bob + end blink, natural kill drop on the floor.
  - Models: primitive kits in `Build/BuildDrops` (not Claude Design). Icons = the models in ViewportFrames, no uploaded PNGs.
  - Not checked: boost reset on an actual death (code path only), a 2-player pickup, phone layout, no pickup sound yet (no licensed id picked).
- 2026-11-20 Lane B round 4 (PRs #57, #59-#62 + polish; play-tested, TestLock B):
  - **Upgrades:** mouse freed + shown while choosing (locked after). Each slot shows "?", flickers random names in rarity colours with slowing ticks, lands left to right with flash, pop, burst, shake and glow; rarity name on top + gradient in Common/Uncommon/Rare/Epic/Legendary colours (rarityRank). Picking waits until all three landed.
  - **Money:** yellow (255,208,56), 48px with an ink outline on the menu.
  - **Prompts:** HUD-style rework for repair/doors/debris/box/perk/power/revive: key box that fills while held, LABEL + cost (red when short), small info line (planks / NOT ENOUGH POINTS / HOLD TO REVIVE), progress line. Own revive prompt hidden + disabled.
  - **Movement (Config/Movement):** sprint LeftShift x1.45 with lowered/canted gun (knife low) and stronger bob; firing drops the sprint, 0.28 s raise; crouch C toggle / LeftCtrl hold x0.55, camera 1.6 lower; jump + landing kicks; air shots +4 deg, landing +2.5 fading. Checked: 23.2 sprint / 8.8 crouch.
  - **Downed:** YOU'RE DOWN panel (timer from DownedUntil + draining bar, BEING REVIVED state), blood tint + drained colour, camera 2.6 lower, crawl x0.25, pistol only (knife slot locked red), straight home on GameOver (checked).
  - **Watch:** analog dial (12 ticks, hour/minute hands) on A's square watch.
  - **Arms:** viewmodel keeps every Arms part (see note to Lane A above); added arm self-shadowing + a soft fill light.
  - **Map light:** shop tubes 2.2 -> 1.3 (pale shop was overexposed).
  - Not seen live: the spin itself (capture lag ~2 s only showed the landed cards); revive prompt with a 2nd player (needs two clients).
- 2026-11-20 Lane B -> Lane A (arm detail): the viewmodel keeps every Arms part (checked in Play: all 70 parts, same size/colour/material; only WatchGlass hidden, by B, because Glass renders opaque over the dial). The flat look is framing: palm/fingers/thumb sit around the pistol grip and are hidden behind the gun from the first-person angle, so what shows is the plain sleeve + cuff blocks. Detail that would read: on the visible tops of the forearms/sleeves (seams, rolled cuff folds, wrinkles) and the back of the hands (glove knuckles, strap). B added arm self-shadowing + a soft fill light.
- 2026-11-20 Lane B Map 1 (play-tested, TestLock B):
  - **Lighting:** night look in `client/World/Look` (mirrored to Studio Lighting), per-zone tint; `Level1.Props.Lights` are the light source under A's fixtures (shop tubes, canopy sodium, garage work lamp, diner pendants) + red emergency lights; brightness tested for Future lighting (~3x first guess). Power off = garage/diner emergency red and neon owl/jukebox/perk dark; power on = full (works with streaming).
  - **Ambience:** crickets bed + wind (quieter indoors), fixture hums, flicker (1 tube + 1 canopy), distant groans, dust motes, ground fog (distance-culled).
  - **Buy prompts:** LABEL + cost, red + NOT ENOUGH POINTS when short; A's doors/debris/box/perk/power prompts work as-is.
  - **Props:** A hand-authored the kit to B's brief + PlaceProps. B built it in Studio, tuned self-lit props, dimmed neon glow to 60% (pump screens blew out).
  - **Lane A, please apply to `Build/PlaceProps.luau`** (B's audit; already live in Studio, B doesn't edit src/server): `{ "ShopCounter", -4, 0, 31.5, S }, { "Register", -5.5, 3.5, 32.3, S }, { "CounterRack", -2.5, 3.5, 32.3, S }` and `{ "IceChest", -7, 0, 10.6, S }`. The old counter sat on Window_1_2's zombie landing spot, the ice chest in the Garage doorway; east-wall counter spots hit Window_1_4 or the spawn. With these the audit is clean for every window, buyable and spawn.
  - **Studio order after re-placing props:** BuildProps -> PlaceProps -> hide covered panels (tools/props/place_lights.luau).
  - Not checked by ear: hums/flicker/groan sounds (weak id matches, see assets/ids.md).
- 2026-11-20 Lane B: **MapProps brief ready** -> `assets/design/MapProps/brief.md`. Lane A: run it in Claude Design as "Outbreak Map 1 Props" and commit the kit to `assets/design/MapProps/props-kit.js` + a TASKS line.
- 2026-11-20 Lane B overnight (PRs #2, #3, merged):
  - Menu, HUD, first-person camera + viewmodel, pistol, knife, dynamic crosshair, hitmarkers, screen blood, world blood are all on main.
  - **Not play-tested:** this session had no Studio MCP, so TestLock/Play tests didn't happen. Checks done: luau-compile + luau-analyze clean, `rojo build` OK. First Play test should check: PLAY fades into first person, the viewmodel sits bottom-right, shooting/reloading/knife feel right, and the HUD numbers follow the server attributes.
  - Controls: LMB fire/slash, R reload, V quick knife, 1/3/wheel swap (pad: R2, X, R1, Y).
  - Tuning lives in `Combat/Viewmodel.luau` (HIP offsets, spring values), `Combat/Poses.luau` (reload/slash keyframes), `Config/Weapons.luau` (spread, kick, timings).
  - No sounds yet (no asset ids uploaded). Placeholders swap to Lane A's models automatically once they're in ReplicatedStorage.Models.
- 2026-11-20 Lane A overnight (PRs #1, #5-#13, all merged; place saved to Team Create v13):
  - **Works and play-tested in Studio:** PLAY → spawn in the starter room → rounds with BO counts/health → zombies walk to windows, tear planks, vault in, surround and claw you → pistol/knife damage by hit zone, points, HitConfirm → limbs sever where shot (stump + bone + blood spurts, physics fall), leg loss = crawler, headshot kill = decapitation → corpses ragdoll and clean up → game over pays Money (points/10) → back to the menu. Test bot cleared rounds 1-5 on the real models (51 limbs severed, physics 60 fps, no server errors).
  - **Models:** Claude Design project "Outbreak 3D game asset kit" (claude.ai/design/p/6cfa3488-5fa4-4af4-9750-62b2fe3ee8f7) built all six from primitives. `tools/design/kit_to_parts.mjs` turns the kit into Parts, `src/server/Build/BuildModels` builds `ReplicatedStorage.Models` in Edit. Zombies = R15 Motor6D rig (invisible hitbox parts) with the design welded on. Lane B's viewmodel already picks up Arms/Pistol/Knife.
  - **Why no Import 3D:** computer use couldn't focus Studio (desktop shell in front; the File Explorer grant was declined) and Open Cloud upload needs the folder approved in Assistant Settings → MCP Permissions. The room is built as Parts from the Blender script's box dump (`tools/blender/starter_room.py` → `build_room.luau`); the GLB is in `assets/design/StarterRoom/` if you want a mesh version.
  - **Anims:** idle/walk/run = Roblox zombie anim pack ids; attack swipe, window vault, crawl are posed on the joints by the server (`Zombie/Anim.luau`). Custom uploaded clips would look better (needs Animation Editor publish).
  - **Decisions:** pistol reserve refills each round (no wall buys yet); zombies don't physically collide with players (they climbed onto heads and stalled rounds).
  - **Check in the morning:** (1) feel of the zombie swipe/vault/crawl poses, (2) gore look up close, (3) lighting (dusk + warm lamps), (4) Rojo: `ReplicatedStorage.Shared` dropped after the Config file→folder move; I mirrored it into Studio by hand. Reconnect the Rojo plugin once to resync cleanly.
  - **For Lane B:** viewmodel offsets may need a retune for the new Arms/Pistol sizes; `rbxassetid://203785492` fails to load (wrong asset type) on the client; PLAY via synthetic clicks doesn't fire `Activated` (fine for players).
  - **Not done:** DataStore session lock (simple load/save with Studio NoSave for now); sounds; BO-style body blocking.
- 2026-11-20 Lane A round 2: **new Pistol + Knife models are on main** (PR "Round 2 models"). Pistol is real-size (~0.55 long), origin/`Grip` = centre of the grip body where the right palm closes, bore y=+0.12, `Muzzle` (0,0.12,-0.44), barrel -Z, up +Y. Knife ~0.85 long, `Grip` = handle centre (origin), blade -Z, edge -Y, `Tip` (0,0.005,-0.675). Arms hands re-posed around the new grip. Lane B: retune viewmodel offsets now.
- 2026-11-20 Lane B round 2 (PRs #15 + grips PR, merged):
  - **Not play-tested again:** Studio MCP isn't connected to the terminal session (tester agent confirmed: no Studio tools), so no TestLock/Play/screenshots. Checks: luau-compile, luau-analyze, rojo build all clean.
  - Item 1 (hands): retuned against Lane A's new real-size Pistol/Knife. Pistol needs no grip rotation (new hands close around its grip origin); moved closer: grip at (0.32, -0.36, -0.85) from camera. Knife turned 75 deg onto the fist's grip axis: blade up-forward, edge leading. Slide travel, flash, casings and reload hand moves scaled to the smaller gun. **Needs a close-up look in Play**; numbers are `HIP`/`HOLD` at the top of `Combat/Viewmodel.luau`.
  - Item 2 (knife): wind-up, fast arc, follow-through, recover (0.5 s), alternating forehand/backhand, camera tilt+punch on the strike, lunge lands with the strike, hit sound.
  - Item 3 (gun FX/SFX): smoke puff per shot + wisp after rapid fire; brass casings and the dropped mag are physics parts with clink/clatter (cap 16 / 4, despawn 5 s / 8 s); slide lock on the last round + release sound. Sounds in `Config/Sounds.luau` (ids in `assets/ids.md`, SFX SoundGroup). Unheard picks: Slide is a machine-gun bolt and DryFire a pistol-handling click (no licensed slide rack / dry click found) — swap if they sound off.
  - Item 4: custom repair prompt (E / pad glyph / TAP key box, REPAIR, hold fill, PLANKS N/6, flash per plank). Look logged in `vault/ui.md`.
- 2026-11-20 Lane A round 2 done (PRs #14, #16, #18 + this): 
  - **Spawn outside the box:** root cause was Rojo's old `serve` dropping `ReplicatedStorage.Shared`, so `Main` errored before turning off CharacterAutoLoads and the auto-spawned character landed on the roof. Fixed for good by the serve restart + reconnect; also `Main` now turns autoloads off first, PLAY pivots straight into the room, and an invisible in-room `SafeSpawn` catches anything else. Tested: spawn at (-4.6, 3, 10.4) inside.
  - **Repair:** 0.35 s per plank, keeps repairing while E is held (tested: 4 planks in 1.4 s, +40 pts). Prompt `Style = Custom`, window attrs `Planks` / `MaxPlanks` (contract updated).
  - **Limbs:** fixed limb HP (`Config.Zombies.LimbHealth` 50, Runner ×0.8, Brute ×2): a limb pops on the 3rd pistol hit (tested). Every limb hit jerks that limb and adds a wound patch; Gore payload has `progress` for Lane B's blood.
  - **Models:** real-size Pistol/Knife with palm-centred Grip (Lane B retuned in #17), Walker variants Walker1/2/3 (original, office worker, hoodie) picked at random. The server rebuilds `ReplicatedStorage.Models` at boot if the kit version changes, so Studio never runs stale models.
- 2026-11-20 Lane B Studio play test (PRs #20-#22 fixes, TestLock B set and cleared):
  - **Pass:** PLAY → first person; pistol fire (smoke, casings land and stay 5 s, bullet holes, ammo HUD, LOW + red 0, slide lock on empty, auto reload); dropped mag lands on the floor; all 9 sounds load; knife kills (+130, red hitmarker); screen blood on hits; repair prompt (E box, REPAIR, PLANKS 3/6, hold fill).
  - **Fixed from the test:** muzzle-flash toggle errored every shot; reload left hand and knife slash swung the forearm through the camera (poses now pivot on the elbow; nothing comes closer than ~0.27 studs); knife blade pointed straight up (now leads forward); prompt fill emptied while still repairing; prompt moved off the pistol.
  - **For Lane A:** `Zombie/Brain:71: attempt to index nil with 'Health'` (once, after the player died); `rbxassetid://203785492` still fails to load (not in src/client).
  - Not checked by ear: sound choice/volume (Slide/DryFire are stand-ins).
- 2026-11-20 Lane A round 3: **new Pistol + Arms models are on main.** Pistol: same Grip/Muzzle/Slide/Mag/Handle, now with serrations, ejection port + barrel hood, notched rear sight, extractor, slide stop, takedown lever, stippled grip panels, trigger safety, mag baseplate lip (no size change). Arms: detailed watch under `LeftArm` (case, bezel, glass, crown, lugs, strap with holes + buckle) with a flat Part `WatchFace` (its +Y / Top face points out of the wrist); `Arms.RightFist` (Part + child parts, all Transparency 1) = closed fist around a knife handle at the origin. Lane B: hook up the watch clock + fist toggle.
- 2026-11-20 Lane A round 3 done (PRs #24, #26, #27 + this; place saved):
  - **Barricades:** all 24 planks + the 4 window blockers are tagged `Barricade`; the server's bullet check only collides with room shell parts, so bullets go through planks and hit zombies outside or mid-vault (tested: zombies outside took hits).
  - **Upgrades:** 33 upgrades in `Config/Upgrades.luau` (Weapon, Sight, Melee, Gore, Economy, Survival; tiers up to III; Common to Legendary, rarer cards more likely in later rounds; maxed ones never offered; one sight at a time). Design is in `vault/game.md` "Upgrades". `Services/Upgrades.luau` runs the contract flow, which replaces the old 10 s intermission: Start → round → Survived → 3 cards (15 s, random pick on timeout) → Chosen → next Start. Tested: picks and timeout both work, and attrs `Sight`, `AimSpeedMult`, `Upgrades` JSON update. The server applies damage, fire rate, mag/reserve, reload time, limb break, knife, points, heals, damage taken, Last Stand, regen, max HP and walk speed. Attr meanings are in the contract.
  - **Repair:** `RepairPoints` {pos, points} per plank (tested: four +20 events).
  - **Hit feedback:** HitConfirm adds `normal`, `part`, `zombie`; up to 4 wound patches per hit body part, torso and head included.
  - **Models:** detailed pistol, wrist watch with `WatchFace`, hidden `RightFist`, gunmetal steel tint.
  - **Not tested:** the effect of every single upgrade in play (only the flow and attrs). Worth a bot pass that forces each one.
- 2026-11-20 Lane B round 3 (PRs #25, #26 + watch fix; play-tested with TestLock B):
  - **Pass in Studio:** ADS (sights dead on screen centre, FOV 80 -> 67.7, crosshair fades); hits on zombies (points, hitmarker, blood behind/below); round end SURVIVED -> 3 upgrade cards (khaki hover, click pick sent, AimSpeedMult 1.2 applied) -> UPGRADE banner -> round intro; knife shows RightFist and hides the detailed hand; watch shows real local time; repair "+20" pop-ups; no client errors.
  - **Fixed from the test:** ADS never engaged on the detailed pistol (rear sight is RearSightLeft/Right; now averaged, slide-top fallback); WatchGlass (Glass material) rendered opaque over the time (hidden client-side) and the dial was a quarter turn off; card text bigger; round-end holds shorter so the intro isn't late.
  - Barricade bullets: client ray ignores `Barricade` tags; not separately verified against a climbing zombie.
  - Test note: Studio MCP `execute_luau` resets the client camera to Fixed, which makes the server reject shots (origin too far from the player). Restore CameraType Custom in Play tests.
- 2026-11-20 Lane A Map 1 "Last Stop" (PRs #36, #37 + this; place saved):
  - **Built:** `Workspace.Map.Level1` = Structure (Zone1_Shop/Zone2_Garage/Zone3_Forecourt/Zone4_Diner models with `Zone`/`Open`, Road, Outskirts, Door_Garage, Door_Diner, Debris_Forecourt), Windows (Shop 4, Garage 2, Diner 3, same plank system), Spawns (window spawns + 4 forecourt ground spawns), Buyables (door/debris prompts `Kind`/`Cost`/`Label`, MysteryBox + Perk shells disabled, WallBuy marker, PowerSwitch), PlayerSpawn/SafeSpawn, PlayerWalls. StarterRoom removed. Rebuild with `require(ServerScriptService.Server.Build.BuildLevel).build()` (it keeps `Level1.Props`).
  - **Tested in Play:** spawn inside the Shop; debris 1000 / garage door 750 / diner door 1250 charge the right points and open their zones; walking routes Shop→Forecourt→pump loop→Diner→storeroom all passable; power switch sets `Workspace.Power`; zombies reached the player in the Forecourt (12 s), Garage (15 s), Diner (21 s) and storeroom (5 s); 32 s of kiting round the pump loop with 0 stuck zombies (after a pathing fix: body-width line check + stuck recovery).
  - **Structure is hand-authored, not Claude Design:** the 2nd account hit its 5-hour Claude Design limit. **MapProps brief is NOT run yet for the same reason**; it needs a retry in a new "Outbreak Map 1 Props" project once the limit resets.
  - Lighting is still dark: lamps/lights are Lane B's (props + Lighting).
- 2026-11-20 Lane A Map 1 props + full play-test (PRs #40-#46; place saved). **Covered Lane B's props area because Claude Design was at its limit; B's client code and Lighting untouched.**
  - Props kit (53 props, 575 parts) hand-authored to `assets/design/MapProps/brief.md`; `ReplicatedStorage.Models.Props` built with B's builder (now `src/server/Build/BuildProps.luau`); 85 props placed in `Level1.Props.Dressing` by `Build/PlaceProps` (landmarks: car on the lift, 8 canopy pumps + mystery box, neon owl on the diner roof, station sign, jukebox). B's `Props.Lights`/`Fog` kept; fixtures align with B's lights.
  - Tested in Play with B's lighting: all doors/debris buyable and walkable, power switch turns power on and the lever flips, no props on window landing points/doorways/prompts (overlap check), zombies reached the player in Shop 14 s, Garage 11 s, Diner 15 s, storeroom 4 s; 40 s kiting the pump loop: 0 stuck.
  - Fixed on the way: zombie swings were erroring since #37 (no damage) → #44; diner booth blocked the storeroom route; pump heads blew out; neon owl hidden by the canopy.
- [ ] Claude Design pass for Structure + Props kits when the 2nd account's limit resets (briefs: Map 1 Structure prompt in project "Last Stop Outbreak Map", `assets/design/MapProps/brief.md`); swap `map1-structure.js` / `props-kit.js` and rebuild.

## Play flow (2026-11-21, play-flow session)
- [x] Lobby/game server split (GameServer), Launch (reserved server teleport + retries, Studio = same server), Party service (codes, invites, ready, start)
- [x] Menu: PLAY -> SOLO / CO-OP / PARTY -> party page -> map pick; SKILLS (coming soon) under CUSTOMIZE
- [x] LAST STOP screenshot on the map card (rbxassetid://97978590464766)
- [ ] Live test in a published server (teleports, friends join, codes across servers)
- 2026-11-21 play-flow (PRs #66, #68, #71, #72 + this; play-tested in Studio, TestLock PLAY): PLAY -> mode cards -> CO-OP party page (code, squad, START) -> map pick (LAST STOP screenshot, 1/5 stars, 5 locked "?") -> round starts in the same server (Studio fallback); SOLO the same; SKILLS coming soon. Friends tab lists real online friends. Not testable in Studio: teleports, reserved game servers, codes across servers, friend JOIN, game invites, 2-player ready/invite.

## Round 4 (2026-11-20, user feedback; split by the lead)
### Lane A
- [x] Downed + revive server flow (contract "Round 4"), solo/all-down → GameOver after 2 s
- [x] 5-tier upgrade rarity (Uncommon added), `rarityRank` on cards
- [x] Zombie pathing: no stuck zombies (stuck recovery + respawn if stuck out of sight)
- [x] Zombie glowing eyes
- [x] Headshot hitboxes (bigger head box + neck-line rule)
- [x] Jump height 4, `BaseWalkSpeed` attr, client owns WalkSpeed after spawn
- [x] Claude Design (when the 2nd account's limit resets): knife redesign, square watch with a plain dial face, restore arm detail, knife hand = simple block fist
### Lane B
- [x] Mouse unlocked while choosing an upgrade
- [x] Upgrade RNG: 3 slots spin "?" then land with VFX; rarity name on top + gradient in the 5 rarity colours
- [x] Money ("$") more visible: yellow, bigger
- [x] Rework the buy/repair prompt boxes (current look is poor)
- [x] Sprint (LeftShift) with gun lowered/tilted sprint pose (knife too), crouch (C/LeftCtrl), jump animation, jump/air shots less accurate
- [x] Downed screen (see contract): low POV, crawl, pistol only, timer panel, revive prompt UI; straight to home on GameOver
- [x] Watch: plain analog dial, nicer (model goes square, Lane A)
- [x] Check why the arms look less detailed in the viewmodel (model parts hidden/flattened?)
- 2026-11-20 Lane A round 4: **new Knife + Arms models are on main** (Claude Design): clip-point knife (same Grip/Tip/Handle/Blade), square watch with a flat square `WatchFace` (0.10, +Y out of the wrist; draw the dial on its Top face), detailed gloves/sleeves, `RightFist` = simple block (still Transparency 1). Lane B: hook up as before.
- 2026-11-20 Lane A round 4 done (PRs #51-#53, #56, #57; place saved v42):
  - Downed: tested solo in Play: hit to 1 HP, revive prompt (Kind Revive, 4 s hold), 45 s bleed-out timer, forced pistol, zombies stop attacking, GameOver 2 s later. **Not tested: an actual 2-player revive** (Studio MCP only runs one player); downed players get up at the next round.
  - Rarity: 5 tiers with `rarityRank`; odds round 1 55/25/14/5/1 %, round 10 39/28/21/9/3 %.
  - Zombies: one mover for approach + chase, side-step after 2.5 s stuck, relocate to a spawn after 8 s, stale vaults free the window after 4 s; kiting test: brief pauses near pump islands recover within one 8 s sample; all zones reached (Shop 12 s, Garage 9 s, Diner 16 s, storeroom 4 s). Glowing eyes (neon + small head light). Head hitbox +25% and neck-line headshots.
  - Movement: JumpHeight 4, `BaseWalkSpeed` attr, client owns WalkSpeed after spawn.
  - Models (Claude Design): combat knife, square watch, detailed gloves/sleeves, block fist.
  - Heads-up: the 2nd account's Claude Design shows **80% of the weekly limit used (resets Thu Nov 26)**; Lane B shares that account.
  - Rojo serve had stopped; restarted from the main checkout (background), plugin reconnected by the user.

