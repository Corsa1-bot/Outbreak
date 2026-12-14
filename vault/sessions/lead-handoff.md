# Lead handoff (2026-12-14)

Read CLAUDE.md + vault/lessons.md first. Everything below is the live state when the first account ran out.

## In flight / open choices (2026-12-14, after #651)
Nothing half-done. #648 (Warden quake), #650 (boss anim rework) and #651 (boss sweep) are merged.
Not checked live yet:
- a real server sweep hit on a player (DevRound 10/15/20, both maps): stagger, SweepHit kick, no hit through walls;
- the Enraging x0.25 damage during a real enrage (bar ENRAGING -> ENRAGED, attr clears);
- Map 1 Brutes VFX + growls in Last Stop Play.
Choices for the user:
- the round 5 bosses (Behemoth, Orderly) still slam/leap + smash (the user only named rounds 10-20);
- the Patient pounce is now a floor rush into a sweep;
- the Warden's lockdown plays the sweep gesture; his Quake slam and the hook's club smash were kept;
- the enrage damage multiplier is 0.25 (Config/Boss Enraging.Mult).
Tools: tools/anim/sweep_bench.luau (sweep <Kind> / iv), skill dawn-boss-anim section 2b.

## Studio / tools
- Rojo serves ../Outbreak-studio on port 34872 (default.project.json now has ReplicatedFirst.Loader -> src/first).
  If it's not running: `cd ../Outbreak-studio && ~/.tools/bin/rojo.exe serve default.project.json --port 34872`
  (background), then the user clicks Connect in the Rojo plugin in BOTH Studios.
- Studios: Last Stop/DAWN d6d642c6 (place 133933929729161), Blackwell 07d25490 (place 101407940904614).
  Queue via workspace TestLock/TestNext. Never save a place unless asked; the user hand-edits Blackwell.
- Outbreak-studio is plain origin/main after each merge (`sh scripts/sync_studio.sh`, branches as args to test one).

## Merged today (#637-#651), for context
Locked-room zombies (#642 leap landing + guard), zombie reach/perch caps/pew fillers (#644), boss death fall (#640),
glove grip + karambit flip (#638), skin trim tier + Brigand ADS (#639), syringe/defib on Last Stop (#641), floating
patient file (#643), stair telegraph drape (#645), Blackwell spawn yaw + card (#637, #646 card 81033220736115),
join loading screen + ClientReady gate (#647), Warden quake (#648), boss anim rework (#650), boss sweep + IV pole +
enrage damage cut + Map 1 boss polish (#651).

## User to-dos
- Publish BOTH places after the next merges (Blackwell also has the unsaved PlayerSpawn 180 turn: publishing saves it).
- Create dev products/passes (all ids are 0): Config/Market (premium, XP pass, XP boost, restore loadout, 4 credit
  packs, 4 bundles + gift versions), Config/Revive Products (49/99/149), Config/SkillTree RefundProduct, badge
  Config/Asylum BadgeId.
- Option offered, not decided: StreamingEnabled on the DAWN place (lobby downloads the whole Last Stop map).
