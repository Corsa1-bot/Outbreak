# Lessons: UI, HUD, menus (kit + ideas: ui.md)

- A UI change leaves the PC layout unchanged: Play the PC menu + HUD before the PR (#355 shifted the menu 120 px). Open AND close a new UI in Play before calling it done (leaving the bench crashed).
- Before building a new UI piece, restyle the one that already shows that text (the radio caption became the subtitle).
- Damage / points fly-offs share FX/DamageNumbers' HUD pool (STYLE body/head/points): small, Theme font, head red, body white with outline, points gold a step above.
- Teammate health bars: UI/TeamBar panels 0.9 x PointsBar's 440 width.
- Horizontal ScrollingFrames clip outer UIStrokes: every scroll row gets UIPadding >= the thickest stroke (~4 px real at the menu's 0.7 scale) + HorizontalScrollBarInset Always. Size the row chip + padding + bar. X-only rows ignore the wheel: every sideways row goes through UI/DragScroll.attach (wheel = sideways with the page held still, click-drag past 8 px with buttons Interactable = false, coast on release, touch left to Roblox).
- 3D previews go through UI/GlovePreview (camera fitted to the model's box, same framing for every item), never a hand-placed camera per card.
- Shop: bundle-only items go FIRST (grouped, BUNDLE tag, SEE BUNDLE jumps); buy = filled primary button, VIEW = outline.
- Shop (2026-12-10 redesign, "too complicated, not eye grabbing"): tab row + one big card per bundle (Config/Market Featured/Tabs); SALE % only from Was vs Credits (Market.salePct); backdrop = Bundles[i].Image (the user makes them); slanted buttons = UI/Slant gradient caps (UIGradient runs in 0-1 frame space: Rotation 45 = the cap's corner diagonal); rotated stripes need a CanvasGroup to clip. Round 2 (user): every tab is built from the same offer card (SkinShop offer/pack), tabs square (no UICorner), crate BUY stays green (the CONFIRM says when short), a bundle BUY asks Credits OR Robux.
- Battle pass: the gold box sits on the CURRENT tier and the track re-scrolls on tier change / menu open; free row blank only at 5/11/17; kinds Money:N / Boost:min drawn by PassPanel.
- Loadout skin picker has EQUIP ON ALL (Shop "skinAll").
- user_mouse_input x/y = the Menu gui's AbsolutePosition (screen_capture y = that + 58). Log InputBegan ~10 s before driving menus: a human may be clicking.
- Admin menu (UI/Admin): add new tools as a button in a tab section, never a new floating panel; a scripted camera mode turns ProximityPromptService.Enabled off (E fly-up opened the Vault Cell).
- Never two pick pop-ups at once (user 2026-12-09): the round-end upgrade offer waits while the player's Vault Cell cards are up (Services/Upgrades on attr VaultChoosing, +1.2 s for the close), the Vault Cell won't open during an offer (attr UpgradeOffer).
- Screen-edge markers keep to a middle band (30-70% of the height, the whole marker) so they never land on the round counter or the points / gun HUD. Zone Bounds boxes overlap (Forecourt takes in the Garage bench corner): find a point's zone by the smallest box holding it.
- Menu 3D rooms (crate, bundle): close the box (side walls + ceiling + back wall wider than the view); a lone back wall shows the sky past its ends on wide screens. Show the item close (user: bundle room "too far").
- A CanvasGroup made at runtime inside a scaled, clipped card never drew (2026-12-11 shop stamp): fade plain frames one by one instead. TextBounds is screen px: divide by the UI scale before using it as an offset.
- `for _, n in gmatch(s, "k=(%d+)")` with ONE capture gives n = nil: one capture means one loop var.
