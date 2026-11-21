# Systems: data, security, store, economy

## Structure
- Config modules in ReplicatedStorage.Shared.Config, each `List` + `ById`. Services in ServerScriptService.Server. `PlayerData` module: get / push / give. `Remotes` folder.
- One RemoteFunction per area with an action dispatch table: `Shop:InvokeServer(action, id, count)`.
- Forward-declare locals; keep state in tables (200-local limit).

## Data
- Session lock: store `{data, lockJob, lockAt}` via UpdateAsync; abort if a live server holds a fresh lock, steal after ~3 min; refresh on save; release on leave + BindToClose; bypass in Studio.
- Failed load: retry 4× with backoff, then kick. NEVER hand out defaults and save them.
- Join race: wait for a Loaded signal/attr before trusting join reads.
- Commit important changes right away (debounce ~3 s), don't rely on PlayerRemoving.
- String keys in saved tables (sparse numeric keys drop over remotes). Cooldowns = end-epoch timestamps.
- Dev: `NoSave` test sessions (tell the user when they're in one), test-grant remote, guard Studio double-join.

## Security
- Every OnServerEvent: rate limit, type/range checks, ownership/cooldown before consuming. Server computes damage, kills, rewards, wave state.
- Never trust a client "purchased" flag: UserOwnsGamePassAsync with retry.
- Anti-teleport: displacement vs sampled positions with slack; stamp server moves with an excuse attr. Characters in a non-colliding group (anti-fling).
- Toolbox: scan for require(id), loadstring, getfenv, InsertService, GetObjects, string-attribute payloads; keep a blocklist. Never insert unvetted models.

## Store
- `Config.Store` entries {Id, Grant, Worth} + ByKey/ByPassId/ByProductId; ids 0 until created (user creates products). Studio test-buy through a remote.
- Receipts: capped list of processed PurchaseIds, grant once, save before PurchaseGranted.
- One gamepass→reward map used by self-buy AND gifts; gifted passes need a data-flag fallback.
- Bundles: only passes carry upward; each bundle has its own unique item, once per key; show "Worth". Starter pack cheap, once via data flag.
- Shop tile keys must match the Name exactly; gate on the id that unlocks the content. Display prices = dashboard prices.

## Economy (lessons)
- Hits per kill for an on-tier target 2-4, retune the whole table together. Crits ~10% scaling with luck, never one-shot bosses.
- Timed bonus windows (e.g. x5 for 15 s every 150 s) add excitement.
- One multiplier for all coin sources. Check chest EV ≈ price (simulate 200k rolls). One cumulative roll so listed odds are real.

## Admin / badges / boards / rewards
- Admin grants via math.max on join; `!normal` toggle persists a flag. Test chat commands by firing the command remote from a Client execute_luau.
- `Config.Badges` ids checked with GetBadgeInfoAsync; evaluate from save every 15 s + at events.
- Global top-N in one JSON key via UpdateAsync, overlay live players, push every 5 s, server values only.
- Daily/playtime rewards: one reward source module; start-time attr + claimed list via RemoteFunction.

## Ownership gotchas
- Group-owned place can't load personal anims/sounds: grant Use permission or re-upload to the group. Images uploaded to the user's account loaded fine in a group place.
- Old group id 64639297 only applies if Outbreak moves into that group.

## Outbreak lessons (Lane A)
- Avatar rigs from CreateHumanoidModelFromDescription use AnimationConstraints: convert to Motor6Ds (C0/C1 = attachment CFrames) before animating or severing limbs.
- Zombies colliding with players climb onto heads and stall the round: Zombies/Players non-collidable; zombies hold position at reach; reach uses flat distance.
- SetNetworkOwner can throw on a dying humanoid; schedule cleanup before ragdoll work and pcall ownership calls.
- Rojo dropped ReplicatedStorage.Shared when Config.luau became Config/init.luau; mirrored it with tools/studio/mirror_shared.py. Avoid file→folder renames while serve runs.
- 2026-11-20 — Lesson: scripted find/replace edits must anchor on a unique string; a duplicate `nearest(root.Position)` line put the stuck check inside swing() and silently broke zombie damage (#37 → fixed #43).

## Lobby -> party -> game server (2026-11-21, play-flow research)
- One place: public servers = lobby, reserved = game. Reserve with `TeleportOptions.ReservedServerId = HttpService:GenerateGUID(false)` (ReserveServer/ReservedServerAccessCode are deprecated; same GUID routes to the same server). Set only ONE of ReservedServerId / ServerInstanceId / ForcePublicServer / VipServerId or TeleportAsync errors.
- Game server check: `game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0`. TeleportData via `player:GetJoinData().TeleportData`: not secure, never put currency in it.
- Retries (Roblox SafeTeleport sample): pcall TeleportAsync a few times; `TeleportInitFailed(player, result, msg, placeId, options)`: Flooded wait 15 s, Failure wait 1 s, others give up. Back to lobby = TeleportAsync(placeId, players) with no options; save data first.
- MemoryStore: 1000 + 120 x CCU req/min, TTL max 45 days, 32 KB value. Party codes live in HashMap `PartyCodes` code -> {placeId, jobId}; joining hops to that JobId (`ServerInstanceId`).
- Friends: `GetFriendsOnlineAsync` (old `GetFriendsOnline` deprecated) on the client; same place + other JobId = JOIN, else `SocialService:PromptGameInvite` with `ExperienceInviteOptions.InviteUser` after `CanSendGameInviteAsync`. Reserved game servers can't be followed into.
- Studio can't teleport: Launch falls back to `Match.join` in the same server.
