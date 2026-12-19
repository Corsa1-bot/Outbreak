---
name: dawn-zombie-type
description: Add or change a DAWN zombie type (a new enemy with its own behaviour, look, spawn rule or round share - e.g. Map 2's Straitjacket, Nurse, Vent Crawler, Sleeper), or a map-only pickup / hazard round next to it. Config entry, stand-in look until its model is baked, behaviour hooks, client cue, Dev hooks, test. Use for any new zombie kind or zombie behaviour, before touching Brain.
---

First: `vault/lessons.md` (core) + the Zombies row (lessons/zombies.md + code.md, review/feel.md). Code changes follow dawn-ship.

# Adding a zombie type

## 1. Config (`src/shared/Config/Zombies.luau` Types)
- Stats: `HealthMult, Damage, FromRound, Weight, Speed, LimbMult, EyeColor` (Speed = a Config.Speeds key).
- `Grow` = weight added per round past FromRound (a bigger share each round). `Map = "Blackwell"` = only on that map.
- `Placed = true` = never from a spawn point (it is put somewhere at round start, e.g. Sleepers on beds).
- Look: `Model = "<Key>Zombie"` (its Claude Design model in ReplicatedStorage.Models.Zombies, baked by BuildModels),
  `Base` (the body cloned until that exists) + `Dress` (a function in Zombie/Rig `DRESS`: welded add-on parts on the
  hit boxes, CanQuery/CanCollide off; `bind()` turns a joint into a fixed Weld so the walk clip can't swing it).
  Baked bodies are invisible hit boxes with the clothes as children (Shirt / Sleeve / Trousers): `recolour()` those for
  a uniform; a thin add-on sized to the hit box hides inside the body. `bind()` turns are in the joint frame: Rx(+) swings
  a limb forward/up, elbow Rz(-90 * side) folds a forearm across the chest. Check the dress with ONE front capture.
  When the model is baked nothing else changes: Rig.template prefers it automatically.
  Worked look (folds, rags, torn edges): name the kit for tools/design/zombie_upgrade.luau (lessons/zombies "Zombie looks"),
  then the vault/game.md "Zombie looks are meshes" chain; a new kit's rows: copy tools/design/lab_source.luau (offline).
- Tuning that isn't a stat goes in the map's config (`Config/Asylum` for Map 2).

## 2. Behaviour (`src/server/Zombie/Kinds.luau`)
- Where it starts: `Kinds.place(kind, zombie, stand)` -> a CFrame (anchored there) or nil (normal spawn). Services/Zombies
  calls it before parenting and skips SetNetworkOwner for placed (anchored) roots.
- Its entrance / idle: `Kinds.prepare` (Brain.run calls it once; may yield): release the root (`Anchored = false`,
  `SetNetworkOwner(nil)`) when done.
- An attack it does mid-chase: return `{ tick = fn(now, target, dist, reach, state) -> acted }` from prepare; Brain runs
  it in its if-chain after the unstick branches. Copy the boss charge pattern: `move.go(root.Position); move.stop()` to
  hand turning back to the Humanoid, then `hum:Move(dir)` per Heartbeat, restore WalkSpeed, `move.reset()`.
- Deaths: `Kinds.onDeath` -> `Kinds.died` callbacks for EVERY Blackwell death (Services/Pickups: a nurse's syringe, the
  rare item drops); a callback skips attrs `Boss` / `Summoned` itself.
- Shoving a player: player attrs `KnockVec / KnockTime / KnockAt` (Kinds.knock); the client drives the root.
- Round mix rules live in `Services/Zombies.pickType`; placed counts at round start in `runRound`.

## 3. Client cue (`src/client/World/AsylumFX.luau` or the map's FX module)
- Server -> `ZombieFX` event `{ kind = "...", pos = Vector3, ... }` (FireAllClients); add a branch to the FX module's own
  `Net.on("ZombieFX")` (several listeners are fine). Rings = ForceField cylinders, beams = Beam between attachments.
- Zombie attrs (Charge, Woke...) for one-off cues; the attack voice plays on attr `Swing` += 1.

## 4. Dev hooks (Studio, every new type / item needs one)
- Spawn by name: `workspace:SetAttribute("DevSpawn", "<Kind>")` (its own entrance: vent, bed) or the admin menu's
  WHERE I LOOK (awake at that point). Boss scripts: `Zombies.spawnKind("<Kind>", at?, face?)` (counted in the round).
- Map 2: `DevWake = true` (every Sleeper), `DevItem = "syringe" | "defib" | "file:<n>" | "files" | "spawn" | "drop" |
  "loot:syringe|defib|file" | "spots"`, `DevSeal = "open" | "reset"`, `DevKey = "blade" ... | "take"`,
  `DevLightsOut = "on" | "off" | "next"`; workspace `DevAI = true` shows mover state.

## 4b. Map items (pickups, kill drops, outlines, locked gates)
- Syringe + defib are on EVERY map (`Config/Items`, 2026-12-14); files / tapes / Nurse stay Blackwell (`Config/Asylum`).
  An item on a prop: add the prop's name pattern to `Config/Items.<Item>.Props[<map>]` (Level1 attr Map, Last Stop =
  "LastStop"); `Pickups.topSpot` keeps only a free, flat, visible top inside `Config/Items.Spots[<map>].Top` (Blackwell
  2-4.3, Last Stop 2-4.0: its eye is 4.3) in a zone, the whole item footprint at its yaw on that prop, and `roomFor` (item
  box + a 2.5 column vs every small map part's OBB, CanQuery-false ones too). New item kind = a `SIZE` entry in Pickups.
  A map whose props are CanQuery-false meshes + invisible boxes (Last Stop: CarBox, DinerBox) sets `Spots.Hidden`: the
  prop's meshes answer rays only for its test and the boxes count in `roomFor`. Hidden meshes hit their collision HULL
  (cups + machines on the coffee counter read as one top: a syringe floated over them), so first sweep candidates in
  Edit (copy findTop into execute_luau, flip CanQuery, 6 calls per prop), then ONE Play: client-only neon markers at a
  few DevItem "spots" points per hidden prop + a capture each; keep only one-piece flat tops.
  Check: DevItem "spots", then paste `tools/review/item_overlap.luau` (Server) after a few DevItem "spawn": it must
  read overlapping 0; ONE capture of one laid item.
- A kill drop: a `Config/Items.Drops` entry (Chance, FromRound, PerRound, Alive, Life) + a branch in `Pickups.lootDrop`;
  it lands via `floorSpot` (clear floor under/near the death point, through furniture, else none); models carry attr
  `Dropped`. Force one: DevItem "loot:<kind>" (4 ahead of you, caps kept) or workspace DevItemAt = a point + DevItem
  "lootat:<kind>" (caps skipped; DevItemResult = why it found no floor). 20 by furniture -> item_overlap.luau = 0.
- Outline: a new findable item goes into `World/ItemGlow.candidates` + `STYLE` (one pooled Highlight set, nearest 6
  within 60 studs, Occluded; never one Highlight per item: Roblox draws ~31). Stop it once found (file read, tape played).
- A locked thing that looks usable (wheel, vault door) gets a Custom prompt with attr Kind + Label = what it needs and
  ObjectText = how to get it; client World/Progress answers E with a rattle + toast. Check: the prompt text in Play.

## 5. Test (big work: numbers + one capture per type, then one reviewer pass)
- Join Blackwell solo, `DevGod`, `NoSpawns` on, spawn the type near you, log its numbers (heals, charge hits, wake
  cause, drop time), one capture of its look and one of its cue. A stand-in look is fine until its model lands.
- A map BOSS on an existing brain (Map 3 Night Guard only, Config/BossLab `from(base, over)`): own `ModelKey`, own BossPose
  STYLE, client looks branched on `BossKind` in the base's client module, the base's timings + damage untouched. Any
  other new boss gets its OWN brain (user 2026-12-19: re-skins read as "low quality copied abilities"), next section. A thrown held prop instead of the gurney = `Throw.Prop / Clip / Half /
  Height` (server Orderly; the Throw event carries `back` for when the held one reappears). Test in your OWN rojo-built
  place: `tools/tests/lab_stub_rig.luau` (+ a lit room), player parts in CollisionGroup "Players" (else the throw's
  clear-path cast hits your own torso), a server "keeper" that resets range for ranged moves; screen captures lag
  ~0.7-1 s, so fast moves = video_capture + imageio ffmpeg contact sheets.

## 6. A boss's own abilities (Map 3: Chief, Overgrown, Director)
- Design first: `assets/design/Map3/BOSS_ABILITIES.md` = the 12-boss overlap table + per boss 3 abilities + a phase
  change (tell >= 0.6 s, dark-readable, never red; counterplay; damage in the old band). No move another boss has.
- Server `Zombie/Bosses/<Kind>.luau` (`new(ctx)` -> tick / target / pick / died; `pick` runs only when not busy and
  blocks while it runs: spawn long channels in a task and hold busy with `ctx.act`). Shared: `Bosses/LabKit` (floor,
  `feet` by ray, players, legs root, shootable props, PlayerWall walls, glide, dev hook, logger). Config row
  `Module = "<Kind>"` in Config/BossLab; clips in BossPose (`prop_bench` every prop x clip).
- Client `Boss/<Kind>.luau` routed by Boss/init ("<Kind>.<Event>"), telegraphs in Boss/init TELLS, helpers in
  `Boss/LabFx` (named attachment points with fallbacks, discs on the floor, beams, edges). Props live in
  workspace.BossProps (server = hit volumes/attrs, client builds the look from attrs).
- Dev: workspace `DevBossAbility = "<Kind>:<Ability>"`; `DevBossQuiet = true` stops his own casts + chase for a clean
  capture. Server prints `[<Kind>] ... HIT <player>` for numbers (get_console_output; _G is not shared with execute_luau).
- Test cycle without touching the map files: own place built from the worktree, then per code change: stop Play ->
  save -> close_place -> `lune run tools/tests/place_inject.luau <place> <worktree>` (existing scripts only; new files = rebuild) -> open_place (new
  studio id) -> Play -> Party Solo -> a client RenderStep eye cam from workspace `EyeCam = "x,y,z|x,y,z"` (HUD +
  viewmodel off). Stub spaces: an 8-wide hall, a stair to a landing, a raised ring. Count hits per player per cast.
