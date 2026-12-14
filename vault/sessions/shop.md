# Shop + Customise handoff (from session "shop-redesign", 2026-12-11)
Lane B client UI: the SHOP, the Customise locker, the home mini shop. Read lessons/ui.md + review/ui.md (F8, F10, F12, F13) first.

## Built
- SHOP (UI/SkinShop, config Config/Market): tabs FEATURED / CRATES / GLOVES / XP + PASS / CREDITS, every card from one `offer()`; #540s-#565.
- Effects: shine sweep (Market Shine), stars (Sparkle), hover lift, badge hops, BUY glint (UI/Slant Shimmer), red notify dots, gold SHOP menu button.
- Purchase moment: Credit tokens arc + ink stamp (ACQUIRED / ADDED / SENT / CLAIMED); ACQUIRED stays on owned cards (ownedStamp).
- Crate reveal punch by rarity (UI/CrateRoom PUNCH: flash, FOV kick, shake, hit-stop + shockwave Epic+).
- Customise = LOADOUT locker (UI/Customize): board of 4 slot cards + ARMOURY + GET MORE; pickers (choices left, preview right, slanted EQUIP/BUY), EQUIPPED stamps, frame-built ability glyphs.
- Home mini shop (UI/MiniShop) under the pass box: the Karambit in its foam case -> its shop card (OWNED once yours); FREE CREDITS -> claim.
- Deep links: `Menu.go("SHOP", { tab | item | bundle | claim })` (Menu.go added; SkinShop jumpTo / cardRows / itemCards / claimFree).

- SKILLS page (UI/Skills, 2026-12-14 restyle): same tree + clicks, shop look: a CardKit card per branch (name on the foot strip, n/6), square node tiles (keystone diamond), detail card = the Customise preview card (slanted green LEARN, grey "NEED n SP" / "LOCKED", LEARNED stamp slams on), synergies as item strips (ACTIVE), slanted gold REFUND, points top right. Server: Services/Skills (+ Config/SkillTree).
- UI/CardKit = the shared card look (txt, shadowed, backdrop, lift, stamp, colours); Customise uses it. SkinShop still has its own copies (backdrop takes an image): move them over only with a Play check of every tab.

## User decisions + taste
- "Too complicated, not eye grabbing" -> big cards, few words, slanted buttons, square tabs (no UICorner), crate BUY green.
- Wants draw-in: liked shine (slow it: 6 s / 2.6 s), stars on the first featured + BEST VALUE, the ink stamp ("very good, keep it on owned").
- Effects must fit DAWN's scavenged/military theme and "not look AI": physical things (stamps, tokens, crates), no glow spam.
- Art: the user makes card art from prompts I write (Credit token, pack art ss1-ss4); ids in assets/ids.md.
- Customise: keep how skins/gloves/abilities work, change where you reach them; the mini shop must always show the Karambit.
- Moderation: never red streaks / blood-like art (the stamp red is fine).

## How to work on it
- Branch from origin/main; never push to an old merged branch. Only the lead merges PRs.
- Test in DAWN Studio (not the Blackwell one): TestLock "B" (nil first), Edit attrs DevMockSave + DevAsPlayer (fresh player) or none (admin, owns all). Clear all after.
- Load a branch: `sh scripts/sync_studio.sh <your branch> <lead branches it lists>` (keeps the lead's in; never reset Outbreak-studio); tell the lead.
- Clicks: AbsolutePosition + AbsoluteSize/2 from the Client VM right before each click. Server resets faked attrs; crates need real buys.
- Compile: `lune run tools/anim/luaucheck.luau <files>`; vault: `python tools/vault/size.py`.

## Open issues
- 8 developer products to create (BUY + GIFT per bundle) -> Market Bundles[i].Robux.BuyId / GiftId (all 0 now).
- Not seen in Play: Epic/Legendary crate punch (hit-stop + shockwave), the topup token moment, owned stamp on gloves/passes.
- Once seen: the first PRIMARY picker open previewed the Sovereign, not the equipped Pistol; never again in 5 opens.
- Unique crate reveal washes the room pale blue (the room light); a red blob near the crate room title (unknown).
- Mini shop Karambit reads small/dark in its case at 1080p: enlarge if the user says so.

## Gotchas
- A CanvasGroup made at runtime inside a scaled clipped card never draws: fade plain frames (the backdrop CanvasGroup is fine).
- TextBounds and CanvasPosition are screen px: divide/multiply by AbsoluteSize / Size.Offset.
- `for _, n in gmatch(s, "k=(%d+)")` with one capture -> n nil (broke notify + draw).
- Python writes on Windows: open(..., newline="\n") or the file turns CRLF.
