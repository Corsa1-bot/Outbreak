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

## Hook contract = S1's assets/design/Map3/HOOKS.md (origin/lead/map3-build), matched after it landed
- Story doors: hook -> `Structure.Story_<hook name>` (attr Target overrides); Unlocks.openDoor rolls its Leaf shutter
  and turns the Seal off. Door hooks face INTO the zone they open: bosses come out 8 studs on the near side; TankBig
  faces where the Overgrown bursts (out past its 20-stud depth).
- Derived when missing (LabHooks, attr Derived): `RodLoad` = the crane controls on the +36 ring walkway (Config
  Rod.LoadRingR 63 on the crane's bearing; the RodCrane head hangs 30 studs over the pit) and `LiftKeySlot`. S1 may add
  real ones. RodLever is S3's r25 drop lever (not used here).
- Lights: `Level1.Lights.Z<n>` parts with attr Group (Backup lit with no power, Main on at backup/full). BoxSpots +
  VaultCellSpot come from BuildLab (LabHooks only makes them when the map has none).
- S3 (LabCore, optional, pcall-required): `setRound(n)`, `breakout()` (may run again on an r25 retry), `onDeath`.

## Numbers (stub run, DevLabFast 0.1): all 25 rounds pass, see the skill. No errors in the console.

## Stubbed / left
- Boss looks + moves = Map 2 stand-ins (TODO real models + BossPose STYLE); Subject Zero stand-in until LabCore lands.
- PA lines are subtitle-only (no voice); the heartbeat uses LowHeart; breach klaxon = TubeKlaxon.
- The lift ride is a first cut (local doors + sunrise card, no lift car model, no giant body below): polish with the user.
- Perks: no perk machines exist, PerkSpot only gets Powered. Box live from the start (no power gate).
- Not yet PLAYED on the real geometry (S1's Lab.rbxl): spots checked offline against HOOKS.md only; first Play on the built map = dawn-lab-test with the real hooks.
- Play.Maps Lab: set MapPlaceId + Locked = false once the user publishes the place.
