# Lessons: Luau + engine gotchas, replication, data, perf

## Luau
- `cond and a or b` with a nil/false `a` falls to `b` (a Credits-only skin sold for Money): use if-then-else.
- luaucheck passes a call to a local function defined further down (nil at call time): helpers go ABOVE their callers.
- Viewmodel.luau is at Luau's 200 top-level locals: new constants go inside functions or tables.
- Never key a cache by Instance in a weak-keyed table (__mode "k"): entries vanish while the Instance lives (FX/Others rigs reset ~2x / 8 s). Strong table + prune when Parent is nil.
- Our place has NO PlayerModule under PlayerScripts: FindFirstChild for optional default scripts (a WaitForChild stalled every spawn 2 s).

## Engine
- Sound:Stop() never fires Ended: anything cleaned up in Ended needs its own stop path.
- Humanoid.Health is clamped to MaxHealth: set MaxHealth first.
- FindFirstChild(joint, true) finds the Operator kit's PARTS named Waist / Neck / RightElbow...: find joints with IsA("Motor6D") over GetDescendants (a BallSocketConstraint of the same name answers too).
- Motor6D.Transform read back is re-orthonormalised: compare with FuzzyEq, never ==.
- A joint no Animator track drives keeps our last write: when blending against "the Animator's value", treat Transform == our last write as rest.
- LinearVelocity Plane mode + PerAxis reads MaxPlanarAxesForce (Vector2), not MaxAxesForce. Fast ground moves (slide ~34, dash ~90 studs/s) clamp the root's up-speed while grounded.
- GetPartBoundsInBox tests bounding boxes (the floor mesh "overlapped" every spawn box): clearance checks use GetPartsInPart or a Blockcast. GetPartsInPart misses welded pieces in Edit: fit checks use exact box overlap (tools/gunsmith/attach_scan.luau).
- Reading an attachment's WorldPosition right after setting its root's CFrame gives LAST frame's value: compute from the root just placed (root.CFrame * offset).
- Neon cylinders are solid discs; rings = ForceField cylinders. Pale amber neon reads lime under the grading: deep orange (235,70,15)/(255,130,40).
- TextLabel.TextSize stops at 100: draw at 100 and UIScale the frame up.
- UIStroke Thickness is NOT scaled by UIScale.

## Replication + server authority
- Movement / aim state lives only on the owner's client: send it (remote Pose -> char attrs); a client SetAttribute doesn't replicate.
- Client local attribute writes (Mag / Reserve / Weapon prediction) stick until the server's value CHANGES: every refusal sends the server's values back (Combat resync -> Equip remote).
- Never gate a server-driven prompt with a client Enabled toggle (the server's Enabled = true wins): draw the state instead (UI/ActionPrompt NOT YOURS).
- Never replicate big cosmetic models from the server: clients build held guns from char attr Holding (Shared/Modules/HeldGun).
- Rate gates are schedules (Combat.fireGate books slots, due += gap, JITTER 0.6 s; long-run cap exactly Rate), never per-shot spacing (a laggy link's clumps got thrown away).
- A client can't see network ownership (ReceiveAge reads 0): hand-overs check themselves (drift > 0.8 stud / 15 deg = take it back).
- Diagnostics: client errors reach the server (Client/Diag -> Services/ClientLog), refused shots counted by reason; admin /errors <player>. Read it first on any "it stopped working".

## Data + Robux
- PlayerData takes a session lock on load (Services/ProfileCore: waits for release, steals a dead lock after 150 s or a live one after 30 s) and stops writing once lost; without it lobby -> game teleports saved stale copies.
- Robux: grant once per PurchaseId (kept in the record), return PurchaseGranted only after the save holding it landed (PlayerData.receipt); snapshots are deep copies.
- Skills save OVERWRITES (no union) or a respec comes back.
- Survivors.hurt takes a source ("boss") so boss-only modifiers work.
- Restore Loadout: player attrs (Slot1/2, levels, held gun) survive LoadCharacter, so dying must strip guns to the starter (Combat.loadout) or nothing is missing and the offer (Services/Restore, only for guns noted at death) never shows.

## Perf
- Gate every per-frame visual on distance / screen (menu sitters posed every frame of a match = 0.23 ms).
- Short-lived FX go through pools + FX/Quality caps (Fx.burst, blood, discs, casings, tracers, Sfx voices).
- ReplicatedStorage.Models built in Play is never saved: bake in Edit (`require(game.ServerScriptService.Server.Build.BuildModels).bake()`), save_place, user publishes. Any REV / kit bump = bake again on main after merge.
- Sfx templates load as a background job after Client/Preload's priority set (workspace PreloadOff = true = old order for A/B).
- ContentProvider:PreloadAsync with a bare image id STRING can read Failure (an uncached card did): pass an instance (ImageLabel / Decal; Preload.preload wraps strings in Decals). ImageLabel.IsLoaded stayed false on a drawn card: fade on PreloadAsync's status. The map's meshes are the slow part of a join: ~1000 unique ids round each spawn (LastStop 1030, Blackwell 1704), 13 s cold in Studio, and Roblox fetches them after the match starts unless something waits (ReplicatedFirst.Loader).
- A build-time model fix must never stop server boot (#414 crashed it): before any build/boot PR, Play once, read the server console, check the menu.
- Our own body can linger CLIENT-ONLY after the server destroys it (2026-12-06, never reproduced: menu Play / game over / round change clean). World/StaleBody sweeps a non-current model named after us after 3 s and logs "stale own body removed" (admin /errors): read that note for the cause.
- `Model:GetBoundingBox()` returns (CFrame, size Vector3), not (box, pivot): take the pivot from GetPivot(). A fresh Model's bounds take its first part's turn: set WorldPivot to the intended frame before reading them.
- `local a, b = cond and s:match(...)` keeps only ONE value (`and`/`or` truncate multi-returns): b is always nil. Use an if block (Boss/init routed no Map 2 event for a night, 2026-12-13).
- An effect that depends on live state (Lone Wolf party size, Adrenaline health) must re-apply when that state changes (Services/Skills 0.25 s loop, attr LoneWolfSolo), not only at spawn: the first spawner in a squad kept the solo bonus. Admin-only perks go through Admin.perksOn (Studio DevAsPlayer), not Admin.is, or the plain-player path can't be tested.
- `Character:Destroy()` never fires Humanoid.Died: a UI that closes on Died (Gunsmith bench owns the camera) must be closed by the client BEFORE the server removes the body (UI/EndGame closes the bench, then fires EndGame).
- 2026-12-14 Robux receipts that depend on live state (paid REVIVE): only prompt while eligible; a receipt that lands late is still honoured while it can be (user: "Revive them anyway": revive now, or hold it in memory for the match), NotProcessedYet only when there's nothing left to grant into (match over). Roblox charges at purchase; the docs only promise redelivery on a later join (refund after N days is forum lore, not docs).
- 2026-12-14 Robux receipts that depend on live state (paid REVIVE): only prompt while eligible, re-check in the receipt, grant nothing + NotProcessedYet when the state is gone (user: no tokens / no extras). Roblox charges at purchase; the docs only promise redelivery on a later join (refund after N days is forum lore, not docs).
- A challenge / quest template is only real once its event is reported where the game pays or counts it (server) AND that path was played once (daily pool 2026-12-14: each event type proven via the probe attr DailyProbe from the real action; DevDaily sets progress and skips the hook, so it proves nothing about wiring).
- Multi-place maps: every Config/Play map names its own MapPlaceId. nil ("this place") made LAST STOP send players to Blackwell when picked from Blackwell's menu (live bug 2026-12-14). Teleports only run live, so test map routing in a published game.
- 2026-12-14 Server require cycles: Zombie/Damage -> a service that requires Services/Zombies loops (Zombies -> Drops -> Combat -> Damage). A service Damage needs (EndChoice.xpMult) requires Zombies lazily inside the function. Check a new require graph with a quick DFS over `require(script.Parent...)` before Play.
- 2026-12-19 Python text-mode writes on Windows turn LF files into CRLF (whole-file diffs): open(p, newline='') to read + write, or sed 's/\r$//' after.
- 2026-12-19 (user: map3 r25 boss 'doesnt work/exist'): splitting an `if` block in two moved its locals out of scope; the second block read a nil global every frame (World/LabCore `chest`: no boss bar, frozen giant) and luaucheck (parse only) passed it. After any block split, grep each local it declared; Play-check the Client error count.
