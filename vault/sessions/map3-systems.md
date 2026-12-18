# Map 3 objective systems handoff (S2 "Objective systems", 2026-12-18, branch lead/map3-systems)
The whole THE LAB chain from assets/design/Map3/PLAN.md, all gated on Level1 attr Map = "Lab". Test: skill dawn-lab-test.

## Built
- Config: `Config/Lab` (every number: containment / bpm / clamps per round, PA lines, items, upload + rod + lift times,
  breaches), `Config/BossLab` (stand-in bosses NightGuard / ContainmentChief / Overgrown / Director / SubjectZero cloned
  from Map 2 kinds, merged in Config/Boss, `MapOrder.Lab`), Play map entry (Locked, MapPlaceId nil), Radio lines `Lab<key>`.
- Server: `LabHooks` (hook lookup, BoxSpots + VaultCellSpot from hooks), `LabItems` (shared carried items: drop on down,
  back weld, attrs Item_<id>), `LabContainment` (% / restraints / bpm per round, clamp snaps, PA, breaches r16-24),
  `Lab` (the chain, prompts on hooks, DevLab), `Zombies.mapHooks` (boss spot / external r25 / hold round),
  `Unlocks.openDoor`, Match/Revive wiring (r25 retry, won/finish), Settings no longer errors without a DataStore.
- Client: `World/Lab` (news toasts + banners, containment boards, heartbeat, breach klaxon + tint, light groups),
  `World/LabGuide` (objective line, chevrons, floor ring, timers), `World/LabEnding` (the lift ride), ItemGlow Lab items.
- Tests: `tools/tests/lab_config.luau` (lune, offline), `tools/tests/lab_stub_rig.luau` (Studio stub map).

## Hook contract I read (S1 must match; no HOOKS.md was pushed when this was built)
Parts under `Level1.LabHooks` with attr `Kind`: CoolantSpot (Spot A-D) x4, CoolantRig (Attachments Socket1..3),
PowerSwitch, Terminal (Id T1-T3), BlastDoorEast / RodBayDoor / ObsStair / LiftDoor (attr Target = the Structure model
to clear, or a Structure child named like the Kind; attr Opens = zone), RodCrane, RodSlot, CoreCentre (Radius),
Clamp (Id 1-6), Board (Zone), BoxSpot (Start), VaultCellSpot, PerkSpot, LiftPlatform, LiftTop (LookVector = out of the
doors), TankBig, Tank (Zone). Floor point = the part's bottom face; door / tank / stair hooks FACE where the boss comes
out (8 studs along LookVector). Lights: any model/light with attr LightGroup = Emergency | Backup | Main | Accent.
S3 (LabCore, optional, pcall-required): `setRound(n)`, `breakout()` (may run again on an r25 retry), `onDeath`.

## Numbers (stub run, DevLabFast 0.1): all 25 rounds pass, see the skill. No errors in the console.

## Stubbed / left
- Boss looks + moves = Map 2 stand-ins (TODO real models + BossPose STYLE); Subject Zero stand-in until LabCore lands.
- PA lines are subtitle-only (no voice); the heartbeat uses LowHeart; breach klaxon = TubeKlaxon.
- The lift ride is a first cut (local doors + sunrise card, no lift car model, no giant body below): polish with the user.
- Perks: no perk machines exist, PerkSpot only gets Powered. Box live from the start (no power gate).
- Not yet run on the real map geometry (S1's Lab.rbxl): hook positions / door targets / LightGroup tags to verify there.
- Play.Maps Lab: set MapPlaceId + Locked = false once the user publishes the place.
