# Lead handoff (2026-12-17, main at #703 + the vault hall / grime PR)

Read CLAUDE.md + vault/lessons.md first. The user switches between two Claude accounts on this PC, so catch up with
`git log --oneline <last PR in this note>..origin/main` and update this note at the end of every big batch.

## State
No open PRs, nothing half-done. Both places hold the latest map work in Edit, NOT saved by us: the user saves and publishes.
If a place was closed without saving, re-apply: Blackwell `BlackwellFloors` (asset 85315489395108), `BlackwellSubB` (kit F,
101624620296671), `GrimePass`, `BlackwellShadows`; Last Stop `GrimePass`, `MapShadows`.

## Merged #650-#702, by area
- **Last Stop depth pass** (#678-#687, #701): bunker, spawn shop + its outside walls, garage, pumps, diner, car wash,
  laundromat + motel fronts, then the ruined look (`Build/Ruin`), room dust, black boards behind wall weapons.
- **Blackwell depth pass** (#693, #694, #696): every inside room, garden front, baths, cells, power room, the Vault Cell's
  morgue.
- **Sub-Level B** (map 2's ending, map 3's spawn): round-15 hatch effects `World/SealFX`, new stair, roof, vault wall and dirt
  (`Build/BlackwellSubB`). **Grime on both maps**: `Build/GrimePass`; far dirt cards hide past 75 studs (`World/MapCull`).
- **FPS** (#686, #687, #693, #697, #698): skill dawn-build fps.md. How to dress a room: dawn-build dress.md.
- **Light** (#672, #674, #679, #695): darker before the power, flashlight on both maps, Realistic lighting, soft moon beams.
- **Last Stop ending** (#656-#671, #690, #692): 3 fuses, radio tower from 4 boss drops, escape / endless vote, helicopter
  cutscene, ESCAPED card. Round 20 unlocks Blackwell (#665).
- **Zombies + bosses** (#650-#654, #657, #672, #673, #675-#677, #691): mesh bodies without filler parts, boss clips per boss,
  sweeps, window vaults, hits fixed on Last Stop (never box-test a MeshPart).
- **Melee, skins, feel** (#688-#690, #699, #700): Vault Cell on every melee, 60 fps swings, instant skins, running steps.
- **Windows** (#702): no repairing while a zombie tears at the boards.

## Not checked yet
- #702 in Play. Real FPS in a focused window and in a busy round, on either map (only draw calls were measured).
- The hatch opening in a real round 15 (only by DevSeal), its sounds by ear, zombies on the new vault stair, GPU cost of the grime.
- The Blackwell hatch and lift climbs in a live match (#672).

## Studio / tools
- Rojo serves ../Outbreak-studio on port 34872. It stops when the session that started it ends. Not running?
  `cd ../Outbreak-studio && ~/.tools/bin/rojo.exe serve default.project.json --port 34872` (background), then the user
  clicks Connect in the Rojo plugin in each open Studio. Grep a changed line in Studio before any publish.
- Places: Last Stop / DAWN 133933929729161, Blackwell 101407940904614. Studio ids change: list_roblox_studios.
  Queue via workspace TestLock / TestNext. Never save a place unless asked; the user hand-edits maps.
- Outbreak-studio = plain origin/main after each merge (`sh scripts/sync_studio.sh`, branches as args to test one).

## User to-dos
- Publish BOTH places once Rojo is connected and the code is in.
- Create the Robux products / passes (every id is 0): Config/Market, Config/Revive Products, Config/SkillTree
  RefundProduct, badge Config/Asylum BadgeId.
- Open offer: StreamingEnabled on the DAWN place (off; the lobby downloads the whole Last Stop map).
