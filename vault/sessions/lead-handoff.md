# Lead handoff (2026-12-14, account switch mid-work)

Read CLAUDE.md + vault/lessons.md first. Everything below is the live state when the first account ran out.

## In flight (finish these)
1. PR #648 `lead/warden-quake` (worktree ../Outbreak-quake): Warden round-20 slam rework (WindUp 2.4 -> 1.2, layered charge
   VFX in src/client/Boss/WardenQuake.luau, impact + fissures). Captures in ../Outbreak-quake/screens/ (user liked the
   direction: "Bright, and push it more"). BEFORE MERGE: one real `DevWarden="quake"` run on Blackwell: server slam time
   vs client impact frame within ~0.05 s; standing on a line = hit, between lines past ~15 studs = no hit, jumping the
   crack front avoids it; floor lines must not be lime-yellow. Then merge (squash), pull main, sync Studio.
2. Branch `lead/boss-anim` (worktree ../Outbreak-bossanim), no PR yet: boss animation rework in
   src/shared/Modules/BossPose.luau (per-boss style table, joint lag/overshoot, new Move walk, Smash, Slam/leap; bench
   tools tools/anim/boss_anim.luau + boss_strip.py). User said "Yes, continue". Remaining: pose + judge on EACH boss's
   own model (first pass used the Last Stop rig by mistake), short videos per boss (walk/smash/jump) + an Orderly
   before/after video, fix the bent stance knee (straight stance leg mid-stance), then Roar/Hit/Stun/Charge/Breach/Death
   (keep #640 DeadAt floor landing), one Play check per boss that the visual hit matches the server hit, lessons + a
   .claude/skills/dawn-boss-anim skill, size.py, merge origin/main (QUAKE clip belongs to #648: keep it), PR, show the
   user the videos, merge.
   User quality bar: the Warden chain HOOK and the Orderly gurney THROW ("AMAZING"); general moves were "way too rigid
   and identical".

## Studio / tools
- Rojo serves ../Outbreak-studio on port 34872 (default.project.json now has ReplicatedFirst.Loader -> src/first).
  If it's not running: `cd ../Outbreak-studio && ~/.tools/bin/rojo.exe serve default.project.json --port 34872`
  (background), then the user clicks Connect in the Rojo plugin in BOTH Studios.
- Studios: Last Stop/DAWN d6d642c6 (place 133933929729161), Blackwell 07d25490 (place 101407940904614).
  Queue via workspace TestLock/TestNext. Never save a place unless asked; the user hand-edits Blackwell.
- Outbreak-studio may hold lead/warden-quake on top of main: `sh scripts/sync_studio.sh <branches>` to re-sync.

## Merged today (#637-#647), for context
Locked-room zombies (#642 leap landing + guard), zombie reach/perch caps/pew fillers (#644), boss death fall (#640),
glove grip + karambit flip (#638), skin trim tier + Brigand ADS (#639), syringe/defib on Last Stop (#641), floating
patient file (#643), stair telegraph drape (#645), Blackwell spawn yaw + card (#637, #646 card 81033220736115),
join loading screen + ClientReady gate (#647).

## User to-dos
- Publish BOTH places after the next merges (Blackwell also has the unsaved PlayerSpawn 180 turn: publishing saves it).
- Create dev products/passes (all ids are 0): Config/Market (premium, XP pass, XP boost, restore loadout, 4 credit
  packs, 4 bundles + gift versions), Config/Revive Products (49/99/149), Config/SkillTree RefundProduct, badge
  Config/Asylum BadgeId.
- Option offered, not decided: StreamingEnabled on the DAWN place (lobby downloads the whole Last Stop map).
