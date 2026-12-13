# Gunsmith + optics handoff (from session "gunsmith-d438a7" side session, 2026-12-11)

## Built (#526 bench slice 1, #528 optics slice 2, #530 polish; later touched by Vault Cell #544-#551)
- server/Services/Gunsmith.luau: bench prompt, buy/fit/off (attrs AttOwn_<Gun>, Att_<Gun>_<Slot>), fitMag keeps rounds in a smaller mag.
- shared/Modules/Gunsmith.luau: what fits, what's fitted, Gunsmith.cfg = Weapons cfg with attachment stats applied.
- shared/Config/Attachments.luau: 13 items, 4 slots (Optic/Muzzle/Under/Mag), per-gun fit lists. No power lock (user 2026-12-13; was Holo/Prism4x/Scope6x/Laser/ExtMag).
- shared/Config/OpticKit.luau: 5 Claude Design optic kits (OpticMini/Tube/Holo/Prism/Scope), generated from assets/design/OutbreakGuns/optics-kit.js.
- shared/Modules/AttachModels.luau: builds attachment parts in Grip space; kitOptic seats optics LOW on the receiver rear; OPTIC_EDGE / OPTIC_POLY housing tones.
- shared/Modules/OpticTidy.luau (Vault Cell #546, not mine): build-time ring rebuild + lens z-fight clean-up.
- client/UI/Gunsmith.luau: bench camera over the red mat, per-slot boxes, list/buy. UI/Scope.luau: 4x/6x lens view.
- client/FX/Others.luau: teammates' HeldGun + attachments; ADS arm pose (lens at the eye); attCache strong + pruned.
- client/Combat/Viewmodel.luau + GloveKit.luau: irons + glove hidden in ADS on the HELD gun only; more recoil.
- tools/gunsmith/attach_scan.luau (fit scan), tools/review/optic_fight.luau (z-fight scan); tools/map/gunsmith_bench.luau is history only.
- Bench model (2026-12-11): one kit on every map. Build/GunsmithKit = dump of the Last Stop Garage bench (tools/map/gunsmith_dump.luau, saved with tools/studio/pull_return.py); Build/GunsmithBench.place(frame) builds it; Services/Gunsmith rebuilds every Model "Gunsmith" at start (frame from MatCenter), BuildBlackwell places it at hook Gunsmith. Change the look = edit the place bench, re-dump, tools/map/gunsmith_diff.luau.

## User decisions + taste
- Optics = named CoD optics (MW2019 refs in Attachments `Cod =`), built in Claude Design; low on the rear rail, rail ahead bare.
- Holo: thin roll-bar hood round a wide window, low body ("ADS is too heavy", "side profile is a tall cube" rejected v1).
- "if a bit of the gun is visible through site its fine": never hide gun parts behind a 1x window.
- Housings must not read as a flat black block: lit bevel/rim edges, never a thicker frame.
- Teammates aiming hold the optic at the eye, not the chin. Stock inside the lower head = cheek weld, accepted 2026-12-06 (user may overrule).
- "dont make me confirm anything": decide, then report.

## How to work on it
- Skills: dawn-attachment-check (numbers, then captures), dawn-design-part (new part via Claude Design), dawn-studio-test, dawn-ship.
- Play: Client Party:FireServer("Solo","LastStop"), wait 16 s; Admin ("give","Patriot"). Server: DevGod + workspace Frozen=true in a 0.5 s loop from the start (you die otherwise).
- Swap optics on the server: player attr Att_Patriot_Optic = MiniDot / RedDot / Holo / Prism4x / Scope6x / nil. Client attr DevAim=true holds ADS.
- Teammate stand-in: server clones your character (Archivable on) into workspace.DevMates.Mate1, scripts gone, Dead state off, HRP anchored; attrs Holding, Att_<Gun>_Optic, Pose=8 (AIM), Pitch=0. Others poses DevMates in Studio.
- Captures: hide ScreenGuis except Scope, keep a list to restore; Scriptable camera via BindToRenderStep("ShowCam", 2000).
- Pose solving: FK part1 = part0.CFrame*C0*Transform*C1:Inverse(); coordinate descent on shoulder/elbow/wrist angles.

## Open follow-ups / known issues
- Teammate ADS solved on the Patriot only: other guns on Pose 8 may put the stock further through the head.
- attCache leak fix verified by code reading, no long-session memory measurement.
- Holo hood sides still flat in a side view (only the rear rim + corners are lit).

## Gotchas
- Others writes Motor6D.Transform in PreSimulation: to override in a preview, PreSimulation:Connect(function() task.defer(set) end).
- Attachment/gun parts are CanQuery off: raycasts miss them; compare part boxes for gaps.
- A shared/ module change needs Play restarted (Rojo syncs Edit only).
- Studio blank but HUD drawn = Studio covered by the user's apps: don't bring it forward; do number checks and retry later.
- Bug reports about ammo/stats: replay with attrs logged on server + client before coding (the 210->204 "swap" drop was bursts).
- The _G park/pivot loop spams the fell-out-of-map watchdog: freeze with workspace Frozen instead.
