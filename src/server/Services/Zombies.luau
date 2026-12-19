-- Zombie spawning and the per-round count (ZombiesLeft).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Zombies)
local Rounds = require(ReplicatedStorage.Shared.Config.Rounds)
local ZombieFolder = script.Parent.Parent.Zombie
local Rig = require(ZombieFolder.Rig)
local Anim = require(ZombieFolder.Anim)
local Brain = require(ZombieFolder.Brain)
local Mover = require(ZombieFolder.Mover)
local Pits = require(ZombieFolder.Pits)
local Gore = require(ZombieFolder.Gore)
local Entry = require(ZombieFolder.Entry) -- story ways in (Blackwell cells, drawers, the lift): maps/Blackwell/PATHING.md
local Travel = require(ZombieFolder.Travel) -- walked distance spawn -> player (maps whose Spawns folder has attr Walk)
local BossBrain = require(ZombieFolder.Boss)
local Kinds = require(ZombieFolder.Kinds) -- Map 2 types: where they start, their deaths (bw-items)
local Asylum = require(ReplicatedStorage.Shared.Config.Asylum)
local BossConfig = require(ReplicatedStorage.Shared.Config.Boss)
local Survivors = require(script.Parent.Survivors)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)
local Windows = require(script.Parent.Windows)
local Physics = require(script.Parent.Physics)
local Unlocks = require(script.Parent.Unlocks)
local Drops = require(script.Parent.Drops)
local Gas = require(script.Parent.Gas)
local Freeze = require(script.Parent.Freeze)

local rng = Random.new()

local Zombies = {}
-- live: every zombie still counted this round -> watchdog record. A zombie leaves it exactly once (death,
-- removal, or being destroyed some other way), so ZombiesLeft and the round loop can't drift out of step.
local live = {}
local left = 0
local skipping = false
local folder
local rushing = false -- the bunker breach rush is on for the rest of this round (Zombies.rush)
local rushAdd = 0 -- rush zombies not yet added to this round's count
local bossDown = {} -- fn(tier, last, pos): a boss died (last = the final one of its fight's lineup; Services/Progress)
-- a map's own boss rules (Map 3 Services/Lab, Zombies.mapHooks): spot(tier, kind) -> a floor point the fight's first boss
-- bursts up at (nil = the usual entry); external(tier, kind) -> true = the map runs this fight itself (Subject Zero:
-- Services/LabCore), nothing spawns; hold() -> true while the round must not end (the giant still lives)
local mapHooks: { spot: ((number, string) -> (Vector3?, Vector3?))?, external: ((number, string) -> boolean)?, hold: (() -> boolean)? } = {}

local STUCK_TIME = 25 -- seconds with no progress toward anyone before the watchdog steps in
local STRIKES = 3 -- relocations without progress before a (non-boss) zombie is removed

local function setLeft(n: number)
	left = n
	workspace:SetAttribute("ZombiesLeft", n)
end

local function aliveCount(): number
	local n = 0
	for _ in live do
		n += 1
	end
	return n
end

-- Takes a zombie off the count; true if it was still on it.
local function gone(model: Model): boolean
	if not live[model] then
		return false
	end
	live[model] = nil
	setLeft(math.max(0, left - 1))
	return true
end

local function track(model: Model, boss: boolean?)
	live[model] = { boss = boss, since = os.clock(), best = nil, origin = nil, strikes = 0 }
	model.Destroying:Once(function()
		gone(model)
	end)
end

local function pickType(round: number): string
	local total, pool = 0, {}
	local map = workspace.Map.Level1:GetAttribute("Map")
	local late = round >= Asylum.Late.From and round <= Asylum.Late.To -- PDF rounds 16-19: every type spawns
	for kind, t in Config.Types do
		-- Map 2 types (t.Map): only on their map; Placed ones (Sleepers) never come through a spawn point
		if round >= t.FromRound and (not t.Map or t.Map == map) and not t.Placed then
			-- a new type eases in over its first three rounds, Grow = a bigger share every round after
			local weight = t.Weight * math.min(1, (round - t.FromRound + 1) / 3) * (1 + (t.Grow or 0) / t.Weight * (round - t.FromRound))
			if late and t.Map then
				weight = math.max(weight, Asylum.Late.MinShare)
			end
			total += weight
			table.insert(pool, { kind, weight })
		end
	end
	local roll = rng:NextNumber(0, total)
	for _, entry in pool do
		roll -= entry[2]
		if roll <= 0 then
			return entry[1]
		end
	end
	return "Walker"
end

-- Bloater: swells for a beat, then bursts; everyone close takes damage (less toward the edge).
local function burst(zombie: Model, b)
	local root = zombie:FindFirstChild("UpperTorso") or zombie:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local pos = root.Position
	Remotes.get("ZombieFX"):FireAllClients({ kind = "Burst", pos = pos, radius = b.Radius, zombie = zombie })
	for _, p in Survivors.list() do
		local _, r = Survivors.standing(p)
		local d = r and (r.Position - pos).Magnitude
		if d and d < b.Radius and not ZombieUtil.blocked(pos, r.Position) then
			Survivors.hurt(p, b.Damage * math.max(0.3, 1 - d / b.Radius), pos)
		end
	end
	if b.Cloud then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { workspace.Zombies }
		local floor = workspace:Raycast(pos, Vector3.new(0, -8, 0), params)
		Gas.cloud(floor and floor.Position or pos - Vector3.new(0, 2.5, 0), b.Cloud, "Bile")
	end
end

-- each death step on its own: one that errors is logged and the rest still run (a drop error once skipped the
-- burst, the corpse cleanup and the ragdoll, #384)
local function step(what: string, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[Zombies] onDeath " .. what .. " failed:", err)
	end
end

-- Death (user 2026-12-03: "when killing zombies they dont ragdoll instantly, we want that natural gritty flow with
-- ragdoll as zombie dies"): the body goes limp this very step, thrown by the killing blow (KillDir / KillPart /
-- KillKnock / KillHead, set by Zombie/Damage). No stagger before it any more: #442's 0.32 s anchored buckle was the
-- delay players saw, plus the replication wait that the killer's own instant copy (client World/Ragdolls) now covers.
-- The corpse belongs to the killer's client (KillerId), so it carries on from that copy.
-- Bodies on the ground: piles go sooner (Config.CorpsePile): a heap of ragdolls is what dropped the frame rate.
local corpses = {} -- { model, pos, dieAt }, oldest first
local function trackCorpse(zombie: Model)
	local cfg = Config.CorpsePile
	local now = os.clock()
	local pos = zombie:GetPivot().Position
	local near = {}
	for _, c in corpses do
		if (c.pos - pos).Magnitude <= cfg.Radius then
			table.insert(near, c)
		end
	end
	local life = Config.CorpseTime
	local extra = #near - cfg.Start
	if extra > 0 then
		life = math.max(cfg.Min, life - extra * cfg.PerBody)
		for _, c in near do -- the pile already there goes no later than the new body
			c.dieAt = math.min(c.dieAt, now + life)
		end
	end
	table.insert(corpses, { model = zombie, pos = pos, dieAt = now + life })
	-- too many bodies map-wide: the oldest go now
	local over = #corpses - cfg.Cap
	for i = 1, math.max(0, over) do
		corpses[i].dieAt = math.min(corpses[i].dieAt, now)
	end
end

task.spawn(function()
	while true do
		task.wait(0.25)
		local now = os.clock()
		for i = #corpses, 1, -1 do
			local c = corpses[i]
			if now >= c.dieAt or not c.model.Parent then
				table.remove(corpses, i)
				c.model:Destroy()
			end
		end
	end
end)

local function onDeath(zombie: Model)
	step("corpse", trackCorpse, zombie)
	task.delay(Config.CorpseTime + 1, function() -- backstop if the tracker ever failed
		zombie:Destroy()
	end)
	step("ragdoll", function()
		local dir = zombie:GetAttribute("KillDir")
		local part = zombie:FindFirstChild(zombie:GetAttribute("KillPart") or "")
		local killer = game:GetService("Players"):GetPlayerByUserId(zombie:GetAttribute("KillerId") or 0)
		local head = zombie:GetAttribute("KillHead") == true
		Gore.ragdoll(zombie, typeof(dir) == "Vector3" and dir or nil, part, zombie:GetAttribute("KillKnock"), head, killer)
	end)
	step("gone", gone, zombie)
	step("drop", Drops.onKill, zombie)
	step("kinds", Kinds.onDeath, zombie) -- Map 2 types: free a Sleeper's bed, a Nurse may leave a syringe
	local t = Config.Types[zombie.Name]
	if t and t.Burst then
		task.delay(t.Burst.Delay, burst, zombie, t.Burst)
	end
end

-- A spawn point in a zone the players have opened (window zombies + the forecourt road/tree-line edges).
-- Spawn weight by distance to the nearest standing player: most zombies come in from 25-90 studs away
-- (close enough to arrive in 10-25 s on a big map, not on top of you); far spawns stay rare.
local function spawnWeight(d: number): number
	if d < 20 then
		return 0.15
	elseif d < 90 then
		return 1
	elseif d < 140 then
		return 0.3
	end
	return 0.05
end

local function nearestPlayerDist(pos: Vector3): number
	local best = math.huge
	for _, p in Survivors.list() do
		local _, r = Survivors.standing(p)
		if r then
			best = math.min(best, (r.Position - pos).Magnitude)
		end
	end
	return best
end
Zombies.nearestPlayerDist = nearestPlayerDist

-- Via: a zone the way out passes (Blackwell Sub-Level B -> the morgue): the seal opens on a boss kill even with the
-- morgue still shut, and zombies spawned below could never reach anyone. A drawer / the lift still letting the last body
-- through is skipped (Zombie/Entry).
-- PlayerBelow (Map 3's lift-only Vault Cell pit): only while a standing player is below that height (down there).
local function someoneBelow(y: number): boolean
	for _, p in Survivors.list() do
		local _, r = Survivors.standing(p)
		if r and r.Position.Y < y then
			return true
		end
	end
	return false
end
local function usable(s: BasePart): boolean
	local w = s:GetAttribute("Window") and Windows.get(s:GetAttribute("Window"))
	local via = s:GetAttribute("Via")
	local below = s:GetAttribute("PlayerBelow")
	return Unlocks.isOpen(s:GetAttribute("Zone")) and (not via or Unlocks.isOpen(via)) and not (w and w.sealed) and not Entry.busy(s)
		and (below == nil or someoneBelow(below))
end

-- Spawns attr Walk (Blackwell): weigh a spawn by how far its zombies really WALK to the nearest player (Zombie/Travel),
-- not the straight line: floors and long corridors made a morgue drawer under the stair hall look "near". Still never
-- within 20 straight studs of anyone.
local function nearestPlayerWalk(s: BasePart): number
	local best = math.huge
	for _, p in Survivors.list() do
		local _, r = Survivors.standing(p)
		if r then
			best = math.min(best, Travel.dist(s, r.Position))
		end
	end
	return best
end

local function pickSpawn(used)
	local spawns, weights, total = {}, {}, 0
	local walk = workspace.Map.Level1.Spawns:GetAttribute("Walk")
	for _, s in workspace.Map.Level1.Spawns:GetChildren() do
		if usable(s) then
			local d = nearestPlayerDist(s.Position)
			local wgt = d == math.huge and 1 or spawnWeight(d)
			if walk and d < math.huge then
				wgt = math.min(spawnWeight(nearestPlayerWalk(s)), if d < 20 then 0.15 else 1)
			end
			if used and used[s] then
				wgt *= 0.05 -- already taken by this group: somewhere else if there is anywhere
			end
			table.insert(spawns, s)
			table.insert(weights, wgt)
			total += wgt
		end
	end
	assert(#spawns > 0, "no open zombie spawns") -- zone 1 always has window spawns
	local pick, acc = rng:NextNumber(0, total), 0
	local point = spawns[#spawns]
	for i, s in spawns do
		acc += weights[i]
		if pick <= acc then
			point = s
			break
		end
	end
	return point, point:GetAttribute("Window") and Windows.get(point:GetAttribute("Window"))
end

-- Is there room for a body here (no solid map part in the way)?
local function roomAt(at: Vector3): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder, workspace.Map.Level1.Spawns }
	params.RespectCanCollide = true
	return #workspace:GetPartBoundsInBox(CFrame.new(at + Vector3.new(0, 3, 0)), Vector3.new(3, 4.5, 3), params) == 0
end

-- Where a zombie stands at a spawn point: on the ground, facing its window (or the map). Tries a few
-- spots around the point so nobody starts wedged in a wreck or a wall.
local function standAt(point: BasePart, w, height: number): CFrame
	-- a story entry (cell, drawer, lift) without its show (relocations, the boss): straight to where it comes out
	local base = if Entry.of(point) then Entry.exit(point) + Vector3.new(0, 3, 0) else point.Position
	local at = base
	for _ = 1, 8 do
		local try = base + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
		if roomAt(try) then
			at = try
			break
		end
	end
	-- on the floor under the point, not at world y 0: Blackwell's zone 8 / 9 ground spawns (morgue -18, Sub-Level B -46)
	-- put their zombies on the theatre floor overhead, in a locked zone, wedged on its wall until the watchdog sent them
	-- back to the same spot (2026-12-12). Spawn points sit 3 over their floor.
	local down = RaycastParams.new()
	down.CollisionGroup = "ZombieSight" -- the map only
	local hit = workspace:Raycast(at + Vector3.new(0, 1, 0), Vector3.new(0, -8, 0), down)
	local floor = hit and hit.Position.Y or base.Y - 3
	local facing = w and w.outside.Position or workspace.Map.Level1.PlayerSpawn.Position
	return CFrame.lookAt(at, Vector3.new(facing.X, at.Y, facing.Z)) + Vector3.new(0, floor + height - at.Y, 0)
end

-- rise = { at: CFrame on the floor, Rise: seconds, Depth: studs } for a boss's summon: it claws up out of the ground
-- there (anchored meanwhile) and only then starts hunting
-- used = { [spawn point] = true } shared by a co-op group, so its zombies come in at different windows
-- at = this spawn point, not a picked one (the round-start cell burst)
local function spawnOne(round: number, kind: string?, rise, used, at: BasePart?)
	kind = kind or pickType(round)
	local t = Config.Types[kind]
	local point, w
	if at then
		point = at
		w = at:GetAttribute("Window") and Windows.get(at:GetAttribute("Window"))
	elseif not rise then
		point, w = pickSpawn(used)
		if used then
			used[point] = true
		end
	end
	local entry = not rise and Entry.of(point) -- a story way in: drawn in by Zombie/Entry before the brain starts

	local zombie = Rig.make(kind)
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local root = zombie:FindFirstChild("HumanoidRootPart")
	local health = Rounds.health(round) * t.HealthMult
	hum.MaxHealth = health
	hum.Health = health
	zombie:SetAttribute("MaxHealth", health)
	local speed = t.Speed or Rounds.speed(round)
	hum.WalkSpeed = Config.Speeds[speed]

	if t.Helmet then
		zombie:SetAttribute("Helmet", true)
	end
	local stand = hum.HipHeight + root.Size.Y / 2
	-- Map 2 types start on a bed (Sleeper) or in a ceiling vent (Vent Crawler), anchored until Brain/Kinds lets go
	local placed = not rise and Kinds.place(kind, zombie, stand)
	if placed then
		w, entry = nil, nil
		root.Anchored = true
		zombie:PivotTo(placed)
	elseif rise then
		zombie:SetAttribute("Summoned", true)
		root.Anchored = true
		zombie:PivotTo(rise.at + Vector3.new(0, stand - rise.Depth, 0))
	elseif entry then
		root.Anchored = true
		zombie:PivotTo(Entry.start(point, stand))
	else
		zombie:PivotTo(standAt(point, w, stand))
	end
	-- where it came in (the locked-zone guard's log)
	zombie:SetAttribute("From", if placed then (zombie:GetAttribute("Vent") or "bed") elseif rise then "rise" elseif point then point.Name else nil)
	Physics.set(zombie, "Zombies")
	zombie.Parent = folder
	if not rise and not placed and not entry then
		root:SetNetworkOwner(nil)
	end
	track(zombie)

	local anim = Anim.new(zombie, speed ~= "Walk")
	hum.Died:Once(function()
		onDeath(zombie)
	end)
	local function relocate()
		local p, win = pickSpawn()
		return standAt(p, win, hum.HipHeight + root.Size.Y / 2), win
	end
	local stats = {
		damage = t.Damage,
		tearTime = t.TearTime or Config.TearTime,
		reach = t.Reach,
		crawlSpeed = Config.Speeds.Crawl * (t.CrawlMult or 1),
		crawlDamage = t.CrawlDamage,
		relocate = relocate,
		leaper = workspace:GetAttribute("DevLeap") and Config.Leap.Types[kind] or round >= Config.Leap.FromRound and Config.Leap.Types[kind] and rng:NextNumber()
			< math.min(Config.Leap.ShareMax, Config.Leap.Share + Config.Leap.ShareGrow * (round - Config.Leap.FromRound)),
	}
	task.spawn(function()
		if rise then
			zombie:SetAttribute("Rising", true)
			local from, start = zombie:GetPivot(), os.clock()
			while hum.Health > 0 and zombie.Parent do
				local a = math.min(1, (os.clock() - start) / rise.Rise)
				-- jerky climb: fast, a stall, fast again (dragging itself out), pitched forward over the edge of the hole and
				-- lurching side to side, straightening up as it gets its feet out
				local k = a < 0.5 and a * 1.4 or 0.7 + (a - 0.5) * 0.6
				local lean = (1 - a) ^ 1.5
				local tilt = CFrame.Angles(math.rad(-38 * lean), 0, math.rad(14 * lean * math.sin(a * 19)))
				zombie:PivotTo((from + Vector3.new(0, rise.Depth * math.min(k, 1), 0)) * tilt)
				if a >= 1 then
					break
				end
				task.wait()
			end
			zombie:SetAttribute("Rising", nil)
			if hum.Health <= 0 or not zombie.Parent then
				return
			end
			root.Anchored = false
			root:SetNetworkOwner(nil)
		elseif entry and not Entry.emerge(point, zombie, hum, root, anim) then
			return -- died on its way in
		end
		Brain.run(zombie, w, stats, anim)
	end)
	return zombie
end

-- Boss tier for a round (1 at round 5, 2 at 10...), nil on normal rounds.
function Zombies.bossTier(round: number): number?
	return round % BossConfig.Every == 0 and round // BossConfig.Every or nil
end

-- Where the boss comes from: out of the forest across the road once the forecourt is open (he runs through the
-- trees down a clear lane and leaps the roadside fence: the navmesh stops at the map edge), else up to a plank window near a player, which he breaks through.
local FOREST_Z, FENCE_Z, ROAD_Z = -96, -76, -62
local function forestLane()
	local target
	for _, p in Survivors.list() do
		local _, r = Survivors.standing(p)
		target = target or r
	end
	local best, entry, bestD = nil, nil, math.huge
	for x = -50, 76, 2 do
		local from, to = Vector3.new(x, 5, FOREST_Z), Vector3.new(x, 5, FENCE_Z)
		if Mover.clear(from, to, 5, 2.2) and Mover.clear(Vector3.new(x, 5, ROAD_Z), Vector3.new(x, 5, ROAD_Z + 4), 5, 2.2) then
			local d = target and math.abs(target.Position.X - x) or 0
			d += rng:NextNumber(0, 30)
			if d < bestD then
				best, entry, bestD = from, to, d
			end
		end
	end
	return best, entry
end

local function bossWindow()
	local best, bestD
	for _, s in workspace.Map.Level1.Spawns:GetChildren() do
		local w = s:GetAttribute("Window") and Windows.get(s:GetAttribute("Window"))
		if w and not w.sealed and not s:GetAttribute("Forest") and Unlocks.isOpen(s:GetAttribute("Zone")) then
			local d = nearestPlayerDist(s.Position)
			if not best or d < bestD then
				best, bestD = { s, w }, d
			end
		end
	end
	if best then
		return best[1], best[2]
	end
	return pickSpawn()
end

-- Maps whose zombies come in through story ways in (Spawns with attr Entry: Blackwell's cells, drawers, lift, hatches) bring
-- their bosses in INSIDE too: on Blackwell the window spawns stand outside the walls and the forest lane is Last Stop's
-- (z -96: past Blackwell's garden wall), so every boss started outside the building and the Orderly wedged in a wall
-- (user 2026-12-13). The boss stands at an open way in's exit (or a spot round it) with room for his size, the nearest
-- one by WALK (Zombie/Travel) that is still >= BOSS_MIN_WALK from everyone.
local BOSS_MIN_WALK, BOSS_MIN_STRAIGHT = 30, 20
local function hasAttr(attr: string): boolean
	for _, s in workspace.Map.Level1.Spawns:GetChildren() do
		if s:GetAttribute(attr) then
			return true
		end
	end
	return false
end

-- room for a body this size at a floor point: head room up, clear all round at knee and chest height, the long way
-- along `face` (or any way when nil). Returns the clear facing (toward `toward` if it is clear) or nil.
local sightParams = RaycastParams.new()
sightParams.CollisionGroup = "ZombieSight" -- the map only
local function roomFor(ground: Vector3, radius: number, long: number, tall: number, toward: Vector3?): Vector3?
	if workspace:Raycast(ground + Vector3.new(0, 0.5, 0), Vector3.new(0, tall - 0.5, 0), sightParams) then
		return nil
	end
	local best, bestScore
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local clear = math.huge
		for _, y in { 1.2, 3.5 } do
			local hit = workspace:Raycast(ground + Vector3.new(0, y, 0), d * long, sightParams)
			clear = math.min(clear, hit and hit.Distance or long)
		end
		if clear < radius then
			return nil
		end
		if clear >= long then
			local score = toward and d:Dot(toward) or 0
			if not best or score > bestScore then
				best, bestScore = d, score
			end
		end
	end
	return best or (toward or Vector3.new(0, 0, -1))
end

local function bossInside(model: Model?, height: number): CFrame?
	-- (round the body box + arms; the extents would count the Orderly's gurney, taken off him once he runs)
	local radius, long = 3.5, 10
	local tall = math.clamp((model and model:GetExtentsSize().Y or 12) * 0.75, 8, 12) -- (a head may brush a low ceiling; the body box must not)
	local options = {}
	for _, s in workspace.Map.Level1.Spawns:GetChildren() do
		local via = s:GetAttribute("Via")
		-- a story way in, or a plain ground spawn inside the map (Sub-Level B's two, Via 8: it has no way in of its own and
		-- the round 20 Warden is fought there); never a window (outside the walls) or a forest lane
		local inMap = Entry.of(s) or not (s:GetAttribute("Window") or s:GetAttribute("Forest"))
		if inMap and Unlocks.isOpen(s:GetAttribute("Zone")) and (not via or Unlocks.isOpen(via)) then
			local walk = nearestPlayerWalk(s)
			local exit = Entry.exit(s)
			if walk < 1e4 then
				local ok = walk >= BOSS_MIN_WALK and nearestPlayerDist(exit) >= BOSS_MIN_STRAIGHT
				table.insert(options, { s = s, exit = exit, ok = ok, walk = walk + rng:NextNumber(0, 12) })
			end
		end
	end
	-- the nearest far-enough way in first, then (everyone close to every way in) the farthest first
	table.sort(options, function(a, b)
		if a.ok ~= b.ok then
			return a.ok
		end
		return if a.ok then a.walk < b.walk else a.walk > b.walk
	end)
	local target
	for _, p in Survivors.list() do
		local _, r = Survivors.standing(p)
		target = target or r
	end
	for _, o in options do
		for ring = 0, 2 do
			for i = 0, ring == 0 and 0 or 7 do
				local a = i / 8 * math.pi * 2
				local try = o.exit + Vector3.new(math.cos(a), 0, math.sin(a)) * ring * 3.5
				local hit = workspace:Raycast(try + Vector3.new(0, 4, 0), Vector3.new(0, -9, 0), sightParams)
				if hit and math.abs(hit.Position.Y - o.exit.Y) < 2.5 then
					local toward = target and (target.Position - hit.Position) * Vector3.new(1, 0, 1)
					toward = toward and toward.Magnitude > 0.1 and toward.Unit or nil
					local face = roomFor(hit.Position, radius, long, tall, toward)
					if face then
						local at = hit.Position + Vector3.new(0, height, 0)
						if model then
							model:SetAttribute("SpawnedAt", o.s.Name)
						end
						return CFrame.lookAt(at, at + face)
					end
				end
			end
		end
	end
	if options[1] then -- no room anywhere: the best exit as it is
		local at = options[1].exit + Vector3.new(0, height, 0)
		return CFrame.new(at)
	end
	return nil
end

-- lineup = the kinds this fight brings in order (Config/Boss.lineup); the next one bursts up where the last one fell
local function spawnBoss(tier: number, players: number, lineup: { string }?, at: number?, fellAt: Vector3?)
	lineup = lineup or BossConfig.lineup(tier)
	at = at or 1
	local inside = hasAttr("Entry")
	local faceAt: Vector3? = nil -- (Map 3: a spot may say where he faces; the Rod Bay's is the room, not PlayerSpawn)
	if not fellAt and at == 1 and mapHooks.spot then
		fellAt, faceAt = mapHooks.spot(tier, lineup[at]) -- (Map 3: out of the Rod Bay, the biggest tank, the Observatory stair)
	end
	local from, entry
	if not fellAt and not inside and hasAttr("Forest") and Unlocks.isOpen(3) then
		from, entry = forestLane()
	end
	local point, w
	if not from and not fellAt and not inside then
		point, w = bossWindow()
	end
	local boss
	boss = BossBrain.spawn({
		kind = lineup[at],
		tier = tier,
		players = players,
		window = w,
		march = entry,
		landing = entry and Vector3.new(entry.X, 0, ROAD_Z),
		at = function(height, model)
			if inside and not fellAt then
				local cf = bossInside(model, height)
				if cf then
					return cf
				end
				local spawn = workspace.Map.Level1.PlayerSpawn.Position -- (no way in open at all)
				return CFrame.new(spawn + Vector3.new(0, height - 3, 0))
			end
			if fellAt then
				local look = faceAt or workspace.Map.Level1.PlayerSpawn.Position
				local pos = fellAt + Vector3.new(0, height, 0)
				return CFrame.lookAt(pos, Vector3.new(look.X, pos.Y, look.Z))
			end
			if from then
				local at = Vector3.new(from.X, height, from.Z)
				return CFrame.lookAt(at, Vector3.new(entry.X, height, entry.Z))
			end
			return standAt(point, w, height)
		end,
		relocate = function()
			if inside then
				local hum = boss and boss:FindFirstChildOfClass("Humanoid")
				local root = boss and boss:FindFirstChild("HumanoidRootPart")
				local cf = hum and root and bossInside(boss, hum.HipHeight + root.Size.Y / 2)
				if cf then
					return cf, nil
				end
			end
			local p, win = pickSpawn()
			return standAt(p, win, 0) + Vector3.new(0, 6, 0), win
		end,
		-- a necromancer's summon: counted like any zombie this round (the round waits for it; it dies with the boss)
		summon = function(kind, cf, S)
			if workspace:GetAttribute("GameState") ~= "Playing" or Freeze.on() or Kinds.lockedAt(cf.Position + Vector3.new(0, 3, 0)) then
				return nil -- (a ring spot past a rail or a shut door's frame: never rise in a zone that isn't open)
			end
			setLeft(left + 1)
			return spawnOne(math.max(1, workspace:GetAttribute("Round") or 1), kind, { at = cf, Rise = S.Rise, Depth = S.Depth })
		end,
		onDead = function(model)
			local root = model:FindFirstChild("HumanoidRootPart")
			local last = lineup[at + 1] == nil
			for _, fn in bossDown do
				task.spawn(fn, tier, last, root and root.Position)
			end
			if lineup[at + 1] and workspace:GetAttribute("GameState") == "Playing" then
				-- the next one first, so the round never sees an empty field in between
				local floor = root and root.Position - Vector3.new(0, model:FindFirstChildOfClass("Humanoid").HipHeight + root.Size.Y / 2, 0)
				spawnBoss(tier, players, lineup, at + 1, floor or workspace.Map.Level1.PlayerSpawn.Position)
			end
			if gone(model) then
				local root = model:FindFirstChild("HumanoidRootPart")
				Drops.reward(root and root.Position or workspace.Map.Level1.PlayerSpawn.Position)
			end
		end,
	})
	track(boss, true)
end

-- A boss died: fn(tier, last, pos) (Map 2's Sub-Level B seal opens on the round 15 fight's last kill).
function Zombies.onBossDown(fn)
	table.insert(bossDown, fn)
end

-- Map 3 (Services/Lab): { spot, external, hold } (see mapHooks above)
function Zombies.mapHooks(hooks)
	mapHooks = hooks
end

-- Spawns this round's horde; returns once it's all dead or nobody is left alive.
-- gap = quiet seconds before the first spawn (boss included); ZombiesLeft already shows the round's count meanwhile.
function Zombies.runRound(round: number, players: number, anyAlive: () -> boolean, gap: number?)
	local toSpawn = Rounds.count(round, players)
	Travel.clear() -- doors bought last round changed the walks
	local tier = Zombies.bossTier(round)
	if tier then
		toSpawn = math.floor(toSpawn * BossConfig.HordeMult)
		setLeft(toSpawn + #BossConfig.lineup(tier))
	else
		setLeft(toSpawn)
	end
	-- Map 2 Sleepers (Zombie/Kinds): already lying on the ward beds as the round starts (before the quiet gap, away from players), part of its count
	if not tier and not skipping and not workspace:GetAttribute("NoSpawns") then
		for _ = 1, math.min(toSpawn, Kinds.sleeperCount(round)) do
			toSpawn -= 1
			spawnOne(round, "Sleeper")
		end
	end
	-- (a dev skip or everyone down ends the wait; a freeze holds it)
	local quiet = gap or 0
	while quiet > 0 and not skipping and anyAlive() do
		local dt = task.wait(math.min(quiet, 0.1))
		if not Freeze.on() then
			quiet -= dt
		end
	end
	if tier and not skipping and anyAlive() and not workspace:GetAttribute("NoSpawns") then
		if mapHooks.external and mapHooks.external(tier, BossConfig.lineup(tier)[1]) then
			setLeft(math.max(0, left - 1)) -- (the map's own fight: not a zombie in the count; hold() keeps the round)
		else
			spawnBoss(tier, players)
			Freeze.wait(BossConfig.Roar + 1) -- let the entrance land before the horde
		end
	end
	-- Blackwell padded cells (spawn attr Burst, Zombie/Entry): the round opens with one zombie charging out of every open
	-- cell at once (maps/Blackwell/PATHING.md)
	if not skipping and anyAlive() and not workspace:GetAttribute("NoSpawns") and not Freeze.on() then
		for _, s in workspace.Map.Level1.Spawns:GetChildren() do
			if toSpawn > 0 and s:GetAttribute("Burst") and usable(s) and Rounds.maxAlive(players) - aliveCount() > 0 then
				toSpawn -= 1
				spawnOne(round, nil, nil, nil, s)
			end
		end
	end
	while (toSpawn > 0 or next(live) ~= nil or (not skipping and mapHooks.hold ~= nil and mapHooks.hold())) and anyAlive() do
		if skipping then
			toSpawn = 0
			if next(live) ~= nil then
				Zombies.clear()
			end
		end
		if rushAdd > 0 then
			toSpawn += rushAdd
			setLeft(left + rushAdd)
			rushAdd = 0
		end
		local room = Rounds.maxAlive(players) + (rushing and Rounds.Rush.AliveAdd or 0) - aliveCount()
		-- (admin STOP SPAWNS, workspace NoSpawns: the round holds with only the zombies an admin places)
		if toSpawn > 0 and room > 0 and not Freeze.on() and not workspace:GetAttribute("NoSpawns") then
			-- co-op swarms (user 2026-12-04: "zombies don't spawn in fast enough when playing quads"): a group of up to
			-- one per player comes in at once, each at a different spawn, then the round's usual gap (at least
			-- Rounds.GroupGap a zombie). Solo = one at a time, as before.
			local group = math.min(Rounds.groupSize(players), toSpawn, room)
			local used = {}
			for k = 1, group do
				toSpawn -= 1
				spawnOne(round, nil, nil, used)
				if k < group then
					task.wait() -- spread the rig builds over frames
				end
			end
			Freeze.wait(Rounds.groupDelay(round, group) * (rushing and Rounds.Rush.DelayMult or 1))
		else
			task.wait(0.25)
		end
	end
	skipping = false -- a dev skip asked for during the round-start card ends this round too
	rushing, rushAdd = false, 0
end

-- The bunker door broke: Rounds.Rush more zombies (x players) come in fast for the rest of this round.
function Zombies.rush(players: number)
	rushing = true
	rushAdd += Rounds.Rush.Extra * math.max(1, players)
end

-- n zombies on top of the round's own count, one every `gap` s through the normal spawn picker (room permitting, a few
-- over the alive cap): the Last Stop evac heli's boarding horde (Services/EvacHeli, Config/EvacHeli.Horde). They count
-- in ZombiesLeft and the round waits for them like any other. Spawning goes on through a freeze (the arrival
-- cinematic): they rise and hold still, then come as it lets go.
function Zombies.extra(n: number, gap: number)
	if workspace:GetAttribute("GameState") ~= "Playing" or workspace:GetAttribute("NoSpawns") or n <= 0 then
		return
	end
	setLeft(left + n)
	task.spawn(function()
		local round = math.max(1, workspace:GetAttribute("Round") or 1)
		local players = math.max(1, #Survivors.list())
		local used = {}
		local k = 0
		while n > 0 and workspace:GetAttribute("GameState") == "Playing" do
			if Rounds.maxAlive(players) + 8 - aliveCount() > 0 then
				n -= 1
				k += 1
				spawnOne(round, nil, nil, used)
				if k % players == 0 then
					table.clear(used) -- (a group of one per player at different spawns, then any spawn again)
				end
				task.wait(gap)
			else
				task.wait(0.25)
			end
		end
	end)
end

function Zombies.clear()
	rushing, rushAdd = false, 0
	table.clear(live)
	folder:ClearAllChildren()
	setLeft(0)
end

-- A round jump (admin /round, Workspace attr DevRound, see Match): end this round now.
function Zombies.skipRound()
	skipping = true
	Zombies.clear()
end

-- A new round starts: a skip asked for before it (during the upgrade pick) is already spent.
function Zombies.resetSkip()
	skipping = false
end

-- Admin/dev spawn: "<Type>", "<Type>:Crawler" or "Boss[:tier]". False for an unknown spec or no match on.
-- at (admin SPAWN WHERE I LOOK, cinematics): stand it on that floor point facing `face`, hunting at once (no window)
function Zombies.devSpawn(spec: string, at: Vector3?, face: Vector3?): boolean
	local kind, extra = string.match(spec or "", "^(%a+):?(%w*)$")
	if workspace:GetAttribute("GameState") ~= "Playing" then
		return false
	elseif kind == "Boss" then
		setLeft(left + 1)
		if BossConfig.Kinds[extra] then -- "Boss:Boulder" etc.: that kind alone
			spawnBoss(1, #Survivors.list(), { extra }, nil, at)
		else
			spawnBoss(tonumber(extra) or 1, #Survivors.list(), nil, nil, at)
		end
		return true
	elseif not kind or not Config.Types[kind] then
		return false
	end
	setLeft(left + 1)
	local rise
	if at then
		local look = face or workspace.Map.Level1.PlayerSpawn.Position
		-- the summon path with no hole: Depth 0, a 0.05 s "rise" (Summoned: no power-up drops, fine for a shot)
		rise = { at = CFrame.lookAt(at, Vector3.new(look.X, at.Y, look.Z)), Rise = 0.05, Depth = 0 }
	end
	local zombie = spawnOne(math.max(1, workspace:GetAttribute("Round") or 1), kind, rise)
	if extra == "Crawler" then
		task.delay(0.5, Gore.sever, zombie, math.random() < 0.5 and "LeftLowerLeg" or "RightUpperLeg", -zombie:GetPivot().LookVector)
	end
	return true
end

-- Spawn one zombie of a kind by name, counted in this round like any other (boss scripts: "Nurse" for the Head
-- Doctor's call). at/face as devSpawn; without at it comes in its own way (a spawn point, a vent, a bed). False when
-- the kind is unknown or no match is on.
function Zombies.spawnKind(kind: string, at: Vector3?, face: Vector3?): boolean
	if not Config.Types[kind] then
		return false
	end
	return Zombies.devSpawn(kind, at, face)
end

-- Round watchdog, once a second. A zombie that lost its body is removed; one that fell out of the map, or
-- made no progress toward anyone for STUCK_TIME (no closer, not travelling, not tearing a window), is sent
-- back to a spawn; after STRIKES of those without progress it is removed. The count is fixed either way.
-- The boss is only ever relocated.
-- "fell out of the map" = 40 under the spawn, or 20 under the lowest zone box (Map 2's Sub-Level B floor is at
-- y -46, under the old spawn - 40 line: its zombies would be sent back every second)
local fallY
local function floorY(): number
	if not fallY then
		local level = workspace.Map.Level1
		fallY = level.PlayerSpawn.Position.Y - 40
		for _, m in level.Structure:GetChildren() do
			local b = m:GetAttribute("Zone") and m:FindFirstChild("Bounds")
			if b and b:IsA("BasePart") then
				fallY = math.min(fallY, b.Position.Y - b.Size.Y / 2 - 20)
			end
		end
	end
	return fallY
end

-- Locked-zone guard (user 2026-12-14, live Blackwell: "the last one spawned in a room that wasnt unlocked yet"): a zombie
-- whose root stands in a zone the players have not opened (Kinds.lockedAt: the zone's Structure Bounds box; Sub-Level B
-- also needs the morgue) is sent back in at a usable spawn by its own brain (Unstick, why "locked"), health kept. It
-- can never reach anyone from there, and within 12 studs of a player behind a shut door the watchdog counted it as
-- "progress" forever (the round's last zombie never came out). Every catch is a warn with how it got there (From =
-- its spawn / bed / vent / rise, State, AIReloc, seconds since a leap). Skipped: anchored bodies (ways in, beds, vents,
-- leaps, summons rising: all placed in open zones) and window zombies still outside (Approach / Tear).
-- Blackwell only (its boxes hold no window outsides; Last Stop's forecourt box holds its zone 1 window outsides).
local guard = false
local function lockedGuard(model: Model, rec, pos: Vector3, now: number)
	rec.since, rec.best, rec.origin = now, nil, nil -- (the stuck clock is not the judge here)
	rec.lockedSince = rec.lockedSince or now
	if model:GetAttribute("Unstick") then
		if now - rec.lockedSince > 5 and not rec.lockedWarned then
			rec.lockedWarned = true
			warn("[Zombies] locked-zone guard: still in a shut zone after 5 s", model.Name, pos)
		end
		return
	end
	rec.lockedCount = (rec.lockedCount or 0) + 1
	local leap = model:GetAttribute("LeapAt")
	warn(("[Zombies] locked-zone guard: %s in shut zone %s at (%.0f, %.0f, %.0f), from %s, state %s, leap %s s ago, reloc %s"):format(
		model.Name, tostring(Kinds.zoneAt(pos)), pos.X, pos.Y, pos.Z, tostring(model:GetAttribute("From")), tostring(model:GetAttribute("State")),
		if leap then ("%.1f"):format(workspace:GetServerTimeNow() - leap) else "-", tostring(model:GetAttribute("AIReloc"))))
	workspace:SetAttribute("LockedGuard", (workspace:GetAttribute("LockedGuard") or 0) + 1) -- (Studio tests read it)
	model:SetAttribute("UnstickWhy", "locked")
	model:SetAttribute("Unstick", true)
end

local function watchdog()
	local floor = floorY()
	guard = Kinds.onMap()
	local now = os.clock()
	if Freeze.on() then
		for _, rec in live do
			rec.since = now -- frozen (admin): standing still is not being stuck
			rec.origin = nil
			rec.best = nil
		end
		return
	end
	for model, rec in live do
		local hum = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart")
		if not model:IsDescendantOf(workspace) or not hum or not root or not root:IsDescendantOf(workspace) then
			warn("[Zombies] watchdog: removed a zombie with no body", model.Name)
			gone(model)
			model:Destroy()
			continue
		elseif hum.Health <= 0 then
			continue
		end
		local pos = root.Position
		if guard and not root.Anchored and Kinds.lockedAt(pos) and model:GetAttribute("State") ~= "Approach" and model:GetAttribute("State") ~= "Tear" then
			lockedGuard(model, rec, pos, now)
			continue
		end
		rec.lockedSince = nil
		if pos.Y < floor then
			warn("[Zombies] watchdog: fell out of the map", model.Name)
			model:SetAttribute("Unstick", true)
			rec.since, rec.best, rec.origin = now, nil, nil
			continue
		end
		local _, target, dist = Brain.nearest(pos)
		rec.origin, rec.best = rec.origin or pos, rec.best or dist
		-- a boss fights from further off (Smash range 13, prowling 14-26 round you): standing there smashing / spitting
		-- is not being stuck (measured 2026-12-11: a Bloat spitting from 12.6 studs was sent back to a spawn mid-fight)
		local closer = target and (dist < (rec.boss and 28 or 12) or rec.best - dist > 4)
		if closer then
			rec.strikes = 0
		end
		if closer or not target or root.Anchored or model:GetAttribute("State") == "Tear" or (pos - rec.origin).Magnitude > 20 then
			rec.since, rec.best, rec.origin = now, dist, pos -- progress (or nothing to chase): a fresh window
		elseif now - rec.since > STUCK_TIME then
			rec.strikes += 1
			rec.since, rec.best, rec.origin = now, nil, nil
			if rec.strikes >= STRIKES and not rec.boss then
				warn("[Zombies] watchdog: removed a zombie that never got anywhere", model.Name, pos)
				gone(model)
				model:Destroy()
			else
				warn("[Zombies] watchdog: relocating a stuck zombie", model.Name, pos)
				model:SetAttribute("Unstick", true)
			end
		end
	end
end

function Zombies.start()
	Pits.setup() -- the drained pool: costly for paths, known to the movers and brains
	Kinds.start() -- Map 2 types: sleepers hear shots
	Travel.start() -- background spawn -> player walk lengths (pickSpawn on maps with Spawns attr Walk)
	-- Workspace attr DevSpawn = spec (Studio command bar; the admin /spawn command calls devSpawn directly)
	workspace:GetAttributeChangedSignal("DevSpawn"):Connect(function()
		local spec = workspace:GetAttribute("DevSpawn")
		if spec then
			workspace:SetAttribute("DevSpawn", nil)
			task.spawn(Zombies.devSpawn, spec)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(watchdog)
			if not ok then
				warn("[Zombies] watchdog error:", err)
			end
		end
	end)
	folder = workspace:FindFirstChild("Zombies") or Instance.new("Folder")
	folder.Name = "Zombies"
	folder.Parent = workspace
	Rig.start()
end

return Zombies
