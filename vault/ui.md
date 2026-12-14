# UI (the Berg Breakers system, carried over)

## Taste (user's words)
- Frame-built only: Frames/ImageLabels with our own 9-slice kit art + UIGradient/UIStroke. No flat mockups ("souless... use the same resources, details as we have"); pitch changes as in-game before/after screenshots.
- Rejected: "not complex, no gradients/patterns", "lines off", "icons too AI", stock icon packs ("still bad"), a font that "looks AI", buttons touching, text merging into frames, cramped/busy dock, everywhere-blue, too round, icicles/ornaments everywhere.
- Liked: chunky ink outlines, halftone dots, diagonal sheen, honeycomb grids, diamond slots, a themed title sign, baked panel pattern, distinct dock tile colours.
- Shapes: cut 45° corners ONLY on slots/cards/panel bg ("only the slots"); buttons/tabs/close/dock = square kit with small rounded corners. Never lay a UICorner over kit art.
- Change only what was asked ("you changed shop too much"). Labels state the state (AUTO ON green / AUTO OFF navy). Shelved = hidden behind one flag. Fill the screen, no top gaps.
- Panels: no subtitle, no corner badge, short header.

## Files (rebuild with Outbreak names)
- `ReplicatedStorage.UI.Theme`: colours, `Font`/`Body` (Montserrat), `Tex` ids, `Slice` rects, `Icon`, `Dock`, `Tier` tints, tweens Pop/Fade/Quick.
- `ServerStorage._UIBuild` (edit-time): `Build` loads `Kit`, `Hud`, `Fit`, `Panels/<Name>` via `require(m:Clone())`; run `loadstring(Build.Source)()()`. Rebuild one panel: destroy it, `fresh(Panels.X)(Kit, Theme, menus, {})`, `fresh(Fit)(panel)`.
- `Kit`: `panel(name, title, icon, height)`, `button`, `selected` (PickedRing image), `burst` (rotating rays in a CanvasGroup "BurstClip"), `new` (refuses UICorner on Theme.Tex art).
- `Fit`: UIAspectRatioConstraint "Aspect" on fixed-shape objects; skips text labels, *Fill bars, AutomaticSize, `Flexible` attr.
- Client `StarterPlayerScripts.UI`, one job each: `Layout` (only UIScale writer + device layouts), `Buttons` (hover 1.05, Chunky press face onto lip, switches via `On` attr), `Menus` (one panel, pop 0.7→1 Back, shut 0.1 s, `UIBlur` 18, close on respawn/B, sets Menus attr "Open"), `Hud` (counters roll via NumberValue), `Spin` (tagged rays/gradients), `Gamepad`, `PocketDock`, `ActionButton`, `Toast`, one `<Name>Panel` script per menu.
- Data contract: HUD reads player attributes only (e.g. Coins, Wave, Ammo); scripts write Text/Visible/values, the builder owns layout.
- Backups before redoing a panel: `ServerStorage._Backups.<Panel>_v1_<date>`.

## Kit art recipe
- Python kit script (`ui_kit3/4.py` in `Documents\BergBreakers\UI`) → PNG set: Btn<Colour>/Down 9-slice ×7, Close, Dock, Card<Tier> ×6, Slot/SlotOn/SlotGlow/SlotRing, Chip, Box, Pill, PillDark, Toggle+Knob, Hex, Drawer, FocusRing, HintBar.
- Outline + lip baked in ONE 9-slice shape (the "lines off" fix). Greyscale tintable cards/rows.
- Panel bg baked 1024 px: gradient + pattern lattice fading top/bottom + grain (PanelBG5 = plain, no header band).
- Panel top art: `UI/tools/panel_top.py` (4x supersampled PIL, ink outline, cel shade; draw details on own layer).
- Effects: sunbursts/halftones/stars → `UI/fx` via `tools/prep_fx.py` → `Theme.Fx`.
- Claude Design for UI art: "export every element as 2x PNG into exports/ + slices.json" → 2x = 1920 design px (SliceScale 1).
- Upload: `python -m http.server 8931` in the art folder + `upload_image` ~10 per call; keep ids in `assets/ids.md` and Theme.

## Font
- Bitmap font module (`BergFont` pattern): Back atlas (white outline + depth, tinted Ink) + Face atlas (bevel greyscale, tinted / `Gradient` attr). API `new(props)`, `set(label, text)`, `width(text, size)`, `hydrate`, `strip`, `wordPop`. Built by `UI/tools/font_atlas.py` (Bungee OFL, 78 px, caps-only, CELL_H 122, TRACK 0). Size = line height; caps ≈ 0.74×size.
- After an atlas swap also swap Image ids on already-baked glyphs.
- Outbreak needs its own display font pick (offer A/B/C options in-game).

## Icons
- Generate 3x3 sheets on flat #FF00FF → `UI/tools/cut_icons.py` (chroma key + 3 px ink rim + shadow) → 256 px.
- Approved prompt template: "Cartoon game icon of a SUBJECT for a <theme> Roblox game. Chunky 3D cel-shaded style, thick dark navy (#0B1630) outline, glossy highlights, slight 3/4 view, bright saturated colours. Centred, isolated on a plain solid magenta #FF00FF background, no text, no ground shadow."
- Dock icons can be the user's own PNGs (`Theme.Dock` preferred over `Theme.Icon`).

## Layout + devices
- Device from `UserInputService.PreferredInput` (Gamepad→Console, Touch→Phone/Tablet by viewport, else Desktop; IsTenFootInterface→Console). Change tweens 0.3 s Quad out. HUD attrs Device/Input/Pocket. Test: player attrs `UIDevice`, `UIInput`.
- Scale = min(vp.X/1920, vp.Y/1080) × device mult (Desktop 1, Tablet 1.15, Phone 1.45, Console 1.15 + 5% safe area); menus ×1.15, capped ~1100x700; phone `fitMenus` sizes the open panel to its own height.
- `Layouts` entries: `at(...)`, `{ Bar = "Left"/"Right", Far, X }` (top bar via TopbarInset), `{ Edge = "Right", X, Y|Top, Scale }`, `{ Hide = true }`. `Layout.spot()` = (abs px − GetGuiInset − hud.AbsolutePosition) / scale.
- Phone: Pocket dock (arrow tab → drawer 2×4, closes on pick/tap outside/4 s idle, badges counted on the arrow, all-or-nothing). ActionButton up-left of jump (1.4× jump, mode = newest ProximityPrompt else main action). Hotbar chevron fan.
- Console (`UI.Gamepad`): glyph chips via `GetImageForKeyCode` on a PadChip plate; own focus ring (Frame + 2 UIStrokes, lerped; SelectionImageObject = empty Frame); manual NextSelection on dock + AddSelectionParent; DockTip pill; hint bar hugging content (A Select / B Back / LB RB Tabs) parented into the open panel's ScreenGui; PadLegend bottom-right; LB/RB → `GoTab` attr; Y opens dock. Gamepad is the only writer of HUD.Bottom.Visible.
- Phone audit: real pt = AbsoluteSize × 390 / vp.Y; tap targets ≥ ~38 pt.

## Gotchas
- UIGradient MULTIPLIES BackgroundColor3 → white base.
- Authored UITextSizeConstraint clamps even with TextScaled=false.
- CanvasGroup: 1024 texture cap (Roblox downscales >1024 images), small use only; doesn't clip in BillboardGui; ViewportFrame inside one shows nothing (clip with UICorner).
- Rotated images ignore ClipsDescendants → BurstClip CanvasGroup; then find children with `FindFirstChild(name, true)`.
- Don't name a child "Name"/"Selected" (property clash) — use "Picked".
- New ScreenGuis: ZIndexBehavior Sibling. Full-screen overlays: ScreenInsets None. IgnoreGuiInset guis: AbsolutePosition offset by −58.
- UIStroke < 300 on screen. Fresh uploads blank for seconds in first test.
- BillboardGuis are pixel-sized: scale by ViewportSize.Y/1080 (min 0.3) or they cover phones.
- Tool.Deactivated is lost when release lands on GUI: re-check input each loop.

## Menus, HUD, blur safety
- `CloseOtherMenus(except)` first in every open; closes idempotent, restore HUD synchronously; hide siblings from live children, never name lists. New menu → gate + panel map + gamepad blocker list.
- One `UIBlur` on CurrentCamera; every close path sets 0. Watchdogs: blur >0.5 with no panel 1.5 s → fade; HUD element hidden 1.5 s with no blocker → force-show. Snap-close on proximity exit. Restore from current reality, never a stash.
- Panel perf: Visible is cheap; fingerprint-cache refreshes, defer one frame; redraw only while open.

## Tutorial + misc
- Spotlight = 4 dim frames around a gap on the REAL clickable; advance on game state, save step immediately; off-screen target edge arrow; Beam chevron trail toward Attachment1. Guide character in a ViewportFrame (WorldModel, looks at you + blinks).
- Count badges/notif chips: authored clone, script writes Text+Visible. Toast drops to bottom while a menu is open.
- Loading: real Play screenshot blurred ~4.5 px, slow drift, kit pill bar, tip plate, MIN 3 / MAX 30 s.
- Every runtime Sound joins SFX or Music SoundGroup.
- Press GUI in Play tests: Studio MCP `user_mouse_input` by instance path (VirtualInputManager blocked).

## Outbreak UI ideas log
- 2026-12-04 gunsmith bench (`UI/Gunsmith`): E at the Garage bench eases the camera to a 12-deg-tilted bird's-eye view of the red mat; guns lie right side up, gun 1 toward the wall. A callout per part slot (box with + / tick, slot name, part name) with a leader line to a ring on the gun: OPTIC + MUZZLE above, UNDERBARREL + MAGAZINE below. Right panel: gun tabs (1/2), slot tabs, up to 3 part rows (price gold / OWNED khaki / FITTED green / TURN ON POWER red), desc, +/- stat bars, BUY / EQUIP / REMOVE, LEAVE [E], a health bar (the HUD is off while here). Clicking the gun near a slot opens it.
<!-- Append design ideas, refs, approved/rejected looks here, newest last. -->
- 2026-11-20 B: Phase 1 look = flat frames, Oswald Bold/Regular (Theme.Font/Body), Ink bg, off-white text, khaki accent, one red (health bar, round flash, short underline under OUTBREAK). Layout in 1920x1080 px per corner group + UIScale (`UI/Scale`).
- 2026-11-20 B: Weapon icons = flat silhouettes in ViewportFrames (Ambient white, LightColor black) from the same model the viewmodel uses, so icons swap automatically when Models land.
- Idea: offer A/B/C display font picks in-game (Oswald now; try Bebas-like condensed, Teko) before art pass.
- Idea: points '+N' pop-ups khaki, spends red; round number flashes red then fades to off-white.
- 2026-11-20 B: Repair prompt (Custom style) = dark panel 260x64 under the crosshair: 44px key box (khaki stroke, E / pad glyph / TAP) that fills bottom-up over HoldDuration, REPAIR in Oswald Bold, PLANKS N/6 dim below, 3px khaki progress line along the bottom; panel flashes khaki per plank repaired. Touch: the key box itself is the hold button.
- 2026-11-20 B (round 3): Round-end flow, all frames, Oswald, fade per element (no CanvasGroup):
  - ROUND N SURVIVED: 54px off-white caps, centre-right (0.62, 0.42), 1.6 s hold.
  - CHOOSE AN UPGRADE: 45% black dim; 68px title, khaki 54px countdown; 3 cards 400x580 Panel grey: rarity 18px dim top-left, name 38px, icon (image id, or flat weapon silhouette), description 24px with numbers in khaki. Hover/selected card fills khaki with ink text (accent numbers go dark brown). 1/2/3, click or pad A picks; the other cards dim.
  - UPGRADE banner: Ink bar 820x120 at y 0.2, "UPGRADE" 20px khaki over the name 48px.
  - Round intro: "N ZOMBIES" 22px dim over "ROUND N" 62px, centred at y 0.3.
- 2026-11-20 B: "+20" world pop-ups = pooled BillboardGuis, Oswald 30px khaki with ink stroke, rise 1.6 studs and fade in 0.9 s; kill points use off-white.
- 2026-11-20 B: Watch face = Ink square, dim rim, khaki 12 o'clock tick, HH:MM in Oswald (real local time).
- 2026-11-20 B (Map 1): Buy prompts reuse the repair box: key box | LABEL (Oswald 24) | cost right-aligned khaki 24; box widens 260 -> 330 when there's a cost. Can't afford: cost and line 2 turn red ("NOT ENOUGH POINTS"); otherwise line 2 = ObjectText dim.
- 2026-11-20 B (round 4): Prompt boxes reworked to HUD style, no panel: 42px key box (ink 25%, khaki stroke) that fills from the bottom while held | LABEL 24 + cost 24 on one line (khaki, red when short) | 14px dim line (PLANKS n/6, NOT ENOUGH POINTS in red, HOLD TO REVIVE, object name) | 2px progress line. Text has a soft ink outline instead of a box. Pop on trigger/plank.
- 2026-11-20 B (round 4): Upgrade cards: each slot shows "?" then flickers names in random rarity colours with ticks that slow down, lands left to right (1.0/1.5/2.0 s) with white flash, scale pop, rarity-coloured burst squares, short shake, glow stroke (stays for Rare+); rarity name centred on top in its colour + a top-down gradient wash. Colours: Common #9A9A9A, Uncommon #4CAF50, Rare #3D8BFF, Epic #A64DFF, Legendary #FFB52E.
- 2026-11-20 B (round 4): Money = Theme.Money yellow (255,208,56), 40px with an ink outline (menu).
- 2026-11-20 B (round 4): Watch = analog dial: Ink face, dim rim, 12 ticks (quarters long khaki, others short dim), off-white hour (short, thick) + minute (long, thin) hands, small khaki centre cap; real local time. Downed panel: Ink 85% bottom-centre 560x132, red strip on the left edge, "YOU'RE DOWN" 44 off-white, hint 20 dim, seconds 56 red right + "SECONDS" 14, 6px red draining bar; BEING REVIVED switches the title to khaki; screen gets a pulsing blood tint and drained colour (CC saturation -0.7).

- 2026-11-21 play-flow: menu pages = full screen on the menu bg, 96px title + red underline (like OUTBREAK), BACK bottom-left. `Widgets` (text/button/page/panel/avatar). Mode cards 500x520 Panel, hover fills khaki with ink text (same as upgrade cards), player figures (round head + shoulders) show the cap. Party page: code box + COPY (selects the code; Roblox has no clipboard API), squad rows with headshot/HOST tag/READY, START (host) or READY, FRIENDS / IN THIS SERVER tabs. Map cards 540x330: screenshot, ink fade, name 48, DIFFICULTY + 5 stars (khaki filled); locked = black + big "?". Toasts top-centre with red/khaki strip; teleport cover with a sweeping khaki bar. Invite card top-right with ACCEPT/DECLINE + draining line.
- 2026-11-21 drops: pickup popup top-left under the round counter (y +168): 96px drop icon (the drop model in a ViewportFrame, 3/4 view, slow spin), NAME Oswald Bold 50 in its rarity colour (white flash first), effect line Oswald 22 off-white, soft ink outline; slides in from the left with a Back ease, holds 3.4 s (1.8 s while more are queued). Timed power-ups: top-centre row of 72px model icons + seconds + a rarity-coloured draining line, icon blinks under 5 s. Ref: Outbreak-refs/drop-popup-ref.png.
- 2026-11-21 settings-death: SETTINGS = full-screen overlay (Ink 94%), 96px title + red bar, tabs CROSSHAIR/CONTROLS/VIDEO/AUDIO/HUD (active = off-white + 3px khaki underline), rows 54px: label left, control from x=560 (slider 360 + khaki fill/square knob + value box; OFF/ON segment pair; < VALUE > choice; 8 colour swatches + hex; key button "PRESS A KEY" khaki while listening, duplicates swap), khaki section heads, COMING SOON = khaki outlined tag. Crosshair tab: 584x400 live preview (DARK/LIGHT bg, simulated move/fire error), share code row. Death results (ref Outbreak-refs/death-screen-ref.webp, made ours): left-aligned "GAME OVER" khaki tag + "YOU DIED!" 150 + red bar, 5 stat blocks (72px number over 20px dim label, money yellow "+$"), COMING TO OUTBREAK 2-col list 34px, right panels ENTER CODE + JOIN THE GROUP, primary RETURN TO LOBBY bottom-left; ink gradient left→right over a slow map orbit (110 s/lap, FOV 55). Spectate: top-centre "YOU DIED!" + SPECTATING NAME khaki, chase cam behind the teammate.
- 2026-11-21 user: crosshair editor has no outer lines (removed).
- 2026-11-21 user: settings background is fully opaque (no menu/HUD showing through).
- 2026-11-21 user: menu gets a small ENTER CODE + JOIN GROUP box under the buttons (bottom-left, Panel 65%, 470x116; logic shared with the death screen in UI/Redeem). Zombie counts are red (`Theme.Alert` 236,54,46 + ink stroke): round-start "N ZOMBIES" 34 bold (was 22 dim), HUD "N ZOMBIES LEFT" 24.
- 2026-11-21 user round: drops show their name above in the rarity colour (Oswald Bold 26, ink stroke, 70 studs); HUD top-right hint [P] OPEN SETTINGS (key box Ink 65% + outline, 16px label).
- 2026-11-21 boss-round: boss UI = top bar (BOSS · ROUND N kicker, big name w/ ink stroke, 10-segment red gradient bar, khaki lagging trail, khaki enrage notch at 40%, ENRAGED chip, white hit flash + jolt) + compact 5-segment overhead billboard; BOSS ROUND card = dark full-width band fading at the edges, red rules racing out, 156 px title with a red offset copy, red pulse over the screen.
- 2026-11-23 wall-buys: client chalk canvas 6x3.8 over the server board (name 92 px / cost 84 px @100 PPS = readable at 25 studs), double hand-drawn outline, warm SpotLight pool (0.3 short / 0.45-0.85 pulse when affordable / 0.95 when the prompt is up), chalk shine sweep every 3.2 s when affordable, cost chalk-yellow / chalk-red, AMMO price once owned, prompt info "BUY WEAPON"; prompt only from the board side of the wall.
- 2026-11-24: bullet upgrades use the frames-only cartridge (`UI/BulletIcon`); a weapon icon must be viewed along the model's THIN axis (the knife was seen tip-on). Last zombie = red Highlight + small bobbing red chevron.
- Phone pass (2026-11-27): touch layer `UI/TouchControls` (FIRE hold, AIM, RELOAD, KNIFE, SWAP, RUN, CROUCH, SETTINGS) laid out around Roblox's jump button in real px; `UI/Device` (touch / phone); `Scale` grows each group to its visible content inside the safe area on phones (menus <= 1.6x, HUD 1.35x). Full 1080p pages (LOADOUT, PLAY, Settings, death) only reach ~0.39x on a phone: they need their own phone layouts.
- Ideas log (mobile research 2026-11-27, Epic mobile guidelines + CoD Mobile / Fortnite / PUBG / Free Fire): auto-fire on target as an option; 5-6 visible controls (fold knife/swap/run/crouch into a group, auto-sprint on stick push); 44 pt targets, 18 pt text; layout editor (move / resize / opacity / presets); strong aim assist on touch; optional left fire button.
- 2026-12-03 shop/loadout: glove previews = `UI/GlovePreview.show(vp, glove, margin)` (fitted camera); LOADOUT has a GLOVES section (owned pairs, click = Market wearGlove); shop banner BUY BUNDLE (filled, CONFIRM popup) next to VIEW BUNDLE (outline); bundle item cells show that item on the showcase (6 s pause); shop glove list: bundle-only first with a BUNDLE tag, SEE BUNDLE jumps to it.
- 2026-12-03 team HUD (user: "show the teammates' points + health identical to ours, just above and slightly smaller with their name"): `UI/TeamBar` = PointsBar's layout at 0.78x per teammate (name khaki top-left, state top-right: DOWN Ns red / BEING REVIVED khaki / DEAD dimmed / LEFT faded), stacked above our widget (100 px clear for its +N pop-ups), first SquadSlot nearest ours; scaled by PointsBar's own UIScale (phone fit included). Hidden in solo / outside a match. Server sets player attr SquadSlot (Match spawn slot, cleared at game over).
- Studio Device Simulator: user_mouse_input does not move the in-game mouse there (GetMouseLocation stays put), so touch buttons can't be tapped by the tools; it also reports KeyboardEnabled = true (Device treats Studio + touch as touch).
- 2026-12-03 skins-ui: every sideways row (shop bundles/tabs, Loadout skin picker, pass track) uses UI/DragScroll (wheel + click-drag + coast); Loadout skin picker = scroll row + EQUIP ON ALL column on the right (outline button, skin name under it).
- 2026-12-10 shop redesign: tabs w/ icon thumbs + gold underline, big bundle cards (picture slot, name huge top-left, item strips w/ rarity tick, SALE % over struck price, slanted green BUY + gold GIFT), free daily CLAIM card. Finishers moved under XP + PASS as COMING SOON.
- 2026-12-10 shop round 2: Karambit as a Wide featured card (its own model, $ price); CRATES = full-height cards (turning crate, odds strips, TOP DROPS tiles, OPEN xN + BUY); GLOVES = 4-wide grid (bundle gloves first under FROM BUNDLES); XP + PASS = pass Wide (premium skin fan) + 2x Side + boost/finishers Halves; CREDITS = 4 tall cards, coin pile grows per pack, BEST VALUE ribbon.
- 2026-12-11 shop draw-in (user picked A on all featured + Elite + high value, B on the first featured + BEST VALUE; config Shine/Sparkle) from: A shine sweep (UIGradient Offset tween), B twinkling 4-point stars (ImageLabels scale/rotate/fade), C slow sunburst rays behind the item (rotating ImageLabel), D BUY pulse + rising embers. Crates show TOP DROPS from Crates[i].Show; Credit icon = the user's image 133400428581208.
- 2026-12-11 shop round 4: shine slowed (6 s / 2.6 s sweep), Credit icon v2 = steel token 112143607841674; hover lift (Back ease, <=12 px growth so wide cards never touch), badge hops, BUY glint (Slant Shimmer), purchase = ink stamp ACQUIRED + Credit tokens arcing + wallet count (arm() on the tapped card, plays on the server OK), crate punch by tier (hit-stop Epic+, flash, FOV kick, shake, name slam, floor shockwave), red pulsing dots (free claim / crates / gift) on SHOP + tabs, gold SHOP menu button (Menu.buttons).
- 2026-12-11 the ACQUIRED stamp stays on owned cards (bundles, items, bought gloves, Battle Pass, 2x XP): ownedStamp(card, own) in each refresh; the purchase one slams on and stays.
- 2026-12-11 Credit packs use the user's card art (crate lid / pouch / ammo can / supply drop) instead of coin pyramids; generated art with letterbox bars gets its seams faded before upload.
- 2026-12-11 Customise locker (slot cards + pickers + ARMOURY tabs + EQUIPPED stamps + frame-built ability glyphs) and the home mini shop under the pass (Karambit in its foam case -> its shop card; FREE CREDITS -> claim). Shop deep links: Menu.go("SHOP", { tab | item | bundle | claim }).
- 2026-12-14 join loader (ReplicatedFirst.Loader + Screen): ink, the map card full-bleed dimmed (ImageColor3 120) with a 30 s drift, ink gradients bottom + left, DAWN wordmark + red bar top-left, ENTERING / map name 100 px / red bar bottom-left, step + n / total over an 860x6 khaki bar, JOINING · LOADING MAP · LOADING TEXTURES · READY under it (done khaki, now white), outline SKIP bottom-right after 10 s; lobby = SURVIVE UNTIL / DAWN, no card. Same Screen is the TeleportGui (static, card drawn at once).
