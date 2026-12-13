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
- Tuning that isn't a stat goes in the map's config (`Config/Asylum` for Map 2).

## 2. Behaviour (`src/server/Zombie/Kinds.luau`)
- Where it starts: `Kinds.place(kind, zombie, stand)` -> a CFrame (anchored there) or nil (normal spawn). Services/Zombies
  calls it before parenting and skips SetNetworkOwner for placed (anchored) roots.
- Its entrance / idle: `Kinds.prepare` (Brain.run calls it once; may yield): release the root (`Anchored = false`,
  `SetNetworkOwner(nil)`) when done.
- An attack it does mid-chase: return `{ tick = fn(now, target, dist, reach, state) -> acted }` from prepare; Brain runs
  it in its if-chain after the unstick branches. Copy the boss charge pattern: `move.go(root.Position); move.stop()` to
  hand turning back to the Humanoid, then `hum:Move(dir)` per Heartbeat, restore WalkSpeed, `move.reset()`.
- Deaths: `Kinds.onDeath` -> `Kinds.died` callbacks (Services/Pickups drops a nurse's syringe).
- Shoving a player: player attrs `KnockVec / KnockTime / KnockAt` (Kinds.knock); the client drives the root.
- Round mix rules live in `Services/Zombies.pickType`; placed counts at round start in `runRound`.

## 3. Client cue (`src/client/World/AsylumFX.luau` or the map's FX module)
- Server -> `ZombieFX` event `{ kind = "...", pos = Vector3, ... }` (FireAllClients); add a branch to the FX module's own
  `Net.on("ZombieFX")` (several listeners are fine). Rings = ForceField cylinders, beams = Beam between attachments.
- Zombie attrs (Charge, Woke...) for one-off cues; the attack voice plays on attr `Swing` += 1.

## 4. Dev hooks (Studio, every new type / item needs one)
- Spawn by name: `workspace:SetAttribute("DevSpawn", "<Kind>")` (its own entrance: vent, bed) or the admin menu's
  WHERE I LOOK (awake at that point). Boss scripts: `Zombies.spawnKind("<Kind>", at?, face?)` (counted in the round).
- Map 2: `DevWake = true` (every Sleeper), `DevItem = "syringe" | "defib" | "file:<n>" | "files" | "spawn" | "drop"`,
  `DevLightsOut = "on" | "off" | "next"`; workspace `DevAI = true` shows mover state.

## 5. Test (big work: numbers + one capture per type, then one reviewer pass)
- Join Blackwell solo, `DevGod`, `NoSpawns` on, spawn the type near you, log its numbers (heals, charge hits, wake
  cause, drop time), one capture of its look and one of its cue. A stand-in look is fine until its model lands.
