-- REVIVE for Robux (user 2026-12-14: "add a REVIVE option after death for robux"; Config/Revive, client UI/ReviveOffer).
-- Who gets the offer (player attr ReviveOffer = the price in R$, nil = none; Revives = used this match):
--   * dead (bled out / killed) in a running match, while the team plays on: until the next round brings them back.
--   * everyone down or dead (solo death or a team wipe): Match holds the game over for HoldTime s (workspace attr
--     ReviveHold = server time it ends) and every player in the run, downed ones included, can revive. Nobody does =
--     game over as before. No hold: END GAME (nobody left), the Map 2 final round that restarts for free
--     (WardenKey.canRetry), the vault cutscene (WardenKey.won), or nobody has a revive left.
--   Never: lobby / menu, after the match, RunEnded (END GAME), past Max revives, merely downed while a teammate stands
--   (the free teammate revive).
-- Revived = on your feet near a standing teammate (else the map's spawn), full health, every gun you carried refilled
-- (slots, levels, attachments, Vault Cell kept), points kept, drop boosts given back; 3 s ForceField (Survivors.hurt
-- ignores hits) and zombies within PushRadius shoved out + dazed.
-- Buying (user: "we just want the transaction to revive"): client Revive:FireServer("buy") -> the server checks the
-- offer is still on and opens Roblox's purchase dialog for this match's price step; Studio / admins revive free while
-- the product id is 0. The receipt (Services/Receipts: once per PurchaseId, kept in the save record), whatever step it
-- was bought at (user on a late receipt: "Revive them anyway"):
--   * dead or downed in the running match (also just after SKIP / the window ran out, before the game over) -> revived
--     now, PurchaseGranted.
--   * on their feet again in the same match (the round respawned them first) -> PurchaseGranted and one revive held
--     for them in memory for THIS match (never saved, gone at the game over): the next time they die (or are down with
--     nobody standing) it brings them back on its own (toast "REVIVE USED"), no offer shown.
--   * the match is over / not in one -> nothing granted, NotProcessedYet: Roblox delivers it again later / the next time
--     they join a server (docs, MarketplaceService.ProcessReceipt 2026-12) and it is granted then if they are in a match.
--     The Robux are taken at purchase; whether Roblox refunds a receipt never granted is NOT in the docs.
-- Studio hooks (workspace attr DevRevive): "<userId>" = a paid receipt through the receipt's grant (prints its
-- decision); "<userId> buy" = the button (the free Studio path). Die: server Humanoid.Health = 0.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Revive)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Combat = require(script.Parent.Combat)
local Upgrades = require(script.Parent.Upgrades)
local WardenKey = require(script.Parent.WardenKey)
local Lab = require(script.Parent.Lab) -- (Map 3: round 25 restarts free, the lift ride)
local Receipts = require(script.Parent.Receipts)
local Blast = require(script.Parent.Blast)
local SpawnFormation = require(script.Parent.SpawnFormation)
local Kinds = require(script.Parent.Parent.Zombie.Kinds) -- lockedAt: never push a zombie into a shut zone

local Revive = {}
local used = {} -- [player] = revives this match
local holdUntil = nil -- the team-wipe hold's end (server time), nil = none
local holdSpent = false -- this wipe's hold ran out: no second one until somebody stands again
local banked = {} -- [player] = true: a paid revive that landed while they stood (used on their next death, this match)
local skipped = {} -- [player] = true: pressed SKIP (no offer until they stand again; all skipped = the hold ends)

local function now(): number
	return workspace:GetServerTimeNow()
end

local function reply(player, ok: boolean, text: string)
	Remotes.get("Revive"):FireClient(player, { ok = ok, text = text })
end

local function step(player): number
	return math.min((used[player] or 0) + 1, Config.Max)
end

local function playing(): boolean
	return workspace:GetAttribute("GameState") == "Playing" and not WardenKey.won() and not Lab.won()
end

-- in the run and still has a revive to spend
local function hasRevive(player): boolean
	return Survivors.isPlaying(player) and not player:GetAttribute("RunEnded") and (used[player] or 0) < Config.Max
end

-- has a revive and hasn't pressed SKIP
local function wants(player): boolean
	return hasRevive(player) and not skipped[player]
end

-- the Map 2 final round: a fallen team plays it again for free, so no paid revive while the team is down
local function freeRetry(): boolean
	return WardenKey.canRetry(workspace:GetAttribute("Round") or 0) or Lab.canRetry(workspace:GetAttribute("Round") or 0)
end

-- "dead" | "held" (downed while the team-wipe hold runs) | nil = no offer
local function state(player): string?
	if not playing() or not wants(player) then
		return nil
	end
	local hum = Survivors.body(player)
	if not hum then
		if not Survivors.anyStanding() and not holdUntil then
			return nil -- the team is down and no hold runs (ran out, or a free final-round retry): the match is ending
		end
		return "dead"
	end
	if player:GetAttribute("Downed") and holdUntil then
		return "held"
	end
	return nil
end

local function setHold(t: number?)
	if holdUntil ~= t then
		holdUntil = t
		workspace:SetAttribute("ReviveHold", t)
	end
end

-- the team-wipe hold: starts when nobody stands (and someone could revive), ends when someone stands or it runs out
local function tick()
	if not playing() or Survivors.anyStanding() then
		setHold(nil)
		holdSpent = false
		return
	end
	local anyWants = false
	for _, p in Survivors.list() do
		anyWants = anyWants or wants(p)
	end
	if holdUntil and (now() >= holdUntil or not anyWants) then
		-- ran out, or every player who could revive pressed SKIP: the game over comes now
		print("[Revive] hold over: " .. (if anyWants then "time ran out" else "everyone skipped"))
		setHold(nil)
		holdSpent = true
	elseif not holdUntil and not holdSpent and not freeRetry() then
		for _, p in Survivors.list() do
			if wants(p) then
				setHold(now() + Config.HoldTime)
				print(("[Revive] team down: game over held %d s for a revive"):format(Config.HoldTime))
				break
			end
		end
	end
end

-- Match (Zombies.runRound's alive check): nobody stands, but the hold is still running
function Revive.holding(): boolean
	tick()
	return holdUntil ~= nil
end

-- Match: a hold ran (and ended) for this wipe: the game over needs no extra downed beat
function Revive.spent(): boolean
	return holdSpent
end

-- Match, after the round with nobody standing: waits out a hold still running. True = someone stood back up.
function Revive.waitHold(): boolean
	while Revive.holding() do
		task.wait(0.1)
	end
	return Survivors.anyStanding()
end

-- where to stand: beside a standing teammate (a clear floor 5 studs from them), else the map's player spawn
local function spot(player, rootHeight: number): CFrame
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { workspace:FindFirstChild("Zombies") }
	for _, p in Players:GetPlayers() do
		table.insert(ignore, p.Character)
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	for _, p in Survivors.list() do
		local _, root = Survivors.standing(p)
		if p ~= player and root then
			local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
			look = if look.Magnitude > 0.1 then look.Unit else Vector3.zAxis
			for i = 0, 7 do
				-- behind them first, then round them
				local dir = CFrame.Angles(0, math.pi + (if i % 2 == 0 then 1 else -1) * math.ceil(i / 2) * math.pi / 4, 0):VectorToWorldSpace(look)
				if not workspace:Raycast(root.Position, dir * 6, params) then
					local foot = root.Position + dir * 5
					local floor = workspace:Raycast(foot + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), params)
					if floor then
						local pos = floor.Position + Vector3.new(0, rootHeight, 0)
						return CFrame.lookAt(pos, pos + look)
					end
				end
			end
			return root.CFrame * CFrame.new(0, 0, 3) -- (boxed in: right behind them)
		end
	end
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local sp = level and level:FindFirstChild("PlayerSpawn")
	return SpawnFormation.place(if sp then sp.CFrame else CFrame.new(0, 5, 0), 1, 1, rootHeight)
end

-- zombies near the revive spot: shoved out to PushTo (short of any wall) and dazed for a moment
local function pushBack(pos: Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	params.FilterDescendantsInstances = { level and level:FindFirstChild("Structure") or workspace.Terrain, workspace.Terrain }
	local bodyParams = RaycastParams.new()
	bodyParams.FilterType = Enum.RaycastFilterType.Exclude
	local skip = { workspace:FindFirstChild("Zombies") or workspace.Terrain }
	for _, p in Players:GetPlayers() do
		table.insert(skip, p.Character)
	end
	bodyParams.FilterDescendantsInstances = skip
	bodyParams.RespectCanCollide = true
	local pushed = 0
	for _, z in Blast.live() do
		local flat = (z.root.Position - pos) * Vector3.new(1, 0, 1)
		local d = flat.Magnitude
		if d < Config.PushRadius and math.abs(z.root.Position.Y - pos.Y) < 10 then
			z.model:SetAttribute("StunnedUntil", now() + Config.Daze)
			if not z.model:GetAttribute("Boss") and not z.root.Anchored then
				local dir = if d > 0.5 then flat.Unit else Vector3.xAxis
				local hit = workspace:Raycast(pos + Vector3.new(0, 1, 0), dir * Config.PushTo, params)
				local goal = if hit then math.max(d, hit.Distance - 2) else Config.PushTo
				-- (a PivotTo goes through anything: check the zombie's own line at its own height too, and never into a zone
				-- that isn't open; user 2026-12-14 "spawned in a room that wasnt unlocked yet")
				local own = goal > d and workspace:Raycast(z.root.Position, dir * (goal - d + 1.5), bodyParams)
				if own then
					goal = math.max(d, d + own.Distance - 1.5)
				end
				if goal > d and Kinds.lockedAt(z.root.Position + dir * (goal - d)) then
					goal = d
				end
				if goal > d then
					z.model:PivotTo(z.model:GetPivot() + dir * (goal - d))
					z.root.AssemblyLinearVelocity = Vector3.zero
				end
			end
			pushed += 1
		end
	end
	return pushed
end

-- in the running match (the receipt's test: past this point a paid revive is always honoured)
local function inMatch(player): boolean
	return playing() and Survivors.isPlaying(player) and not player:GetAttribute("RunEnded")
end

-- Put them back in the fight. False if they can't be revived now. paid = a receipt / held revive: any dead or downed
-- player in the running match (past SKIP, the hold, Max), not only one the offer is up for.
local function apply(player, paid: boolean?): boolean
	local st = state(player)
	if not st and paid and inMatch(player) then
		st = if not Survivors.body(player) then "dead" elseif player:GetAttribute("Downed") then "held" else nil
	end
	if not st then
		return false
	end
	skipped[player] = nil
	player:SetAttribute("ReviveSkipped", nil)
	used[player] = (used[player] or 0) + 1
	player:SetAttribute("Revives", used[player])
	if st == "held" then
		Survivors.revive(player) -- off the ground (their guns never left)
	else
		require(script.Parent.Match).respawn(player) -- (lazy: Match requires this module) a fresh body; slots, levels,
		-- attachments and Vault Cell attrs live on the player, so every gun is still there (no Restore strip)
	end
	local hum, root = Survivors.body(player)
	if not hum then
		return false
	end
	Upgrades.restoreBoosts(player) -- the drop boosts the death took (it's a paid revive)
	hum.Health = hum.MaxHealth
	local cf = spot(player, hum.HipHeight + root.Size.Y / 2)
	player.Character:PivotTo(cf)
	root.AssemblyLinearVelocity = Vector3.zero
	Combat.fillAmmo(player)
	local ff = Instance.new("ForceField")
	ff.Name = "ReviveShield"
	ff.Parent = player.Character
	task.delay(Config.Protect, function()
		ff:Destroy()
	end)
	local pushed = pushBack(cf.Position)
	player:SetAttribute("ReviveOffer", nil)
	tick() -- someone stands: the hold ends
	print(("[Revive] %s revived (%s, %d/%d this match): %.0f hp, %d zombies pushed back"):format(
		player.Name, st, used[player], Config.Max, hum.Health, pushed))
	return true
end

-- the receipt's grant (also DevRevive): true = revived (PurchaseGranted once saved); false = they can't be revived now:
-- nothing granted, NotProcessedYet (see the top)
local function grantPaid(player, tier: number): boolean
	if not inMatch(player) then
		-- the match is over (or they're not in one): nothing to revive into; Roblox delivers the receipt again later
		print(("[Revive] %s's revive receipt (step %d) arrived outside a match: not granted (NotProcessedYet)"):format(player.Name, tier))
		return false
	end
	if apply(player, true) then
		reply(player, true, "REVIVED")
		return true
	end
	-- on their feet again (the round respawned them first): held for their next death this match
	banked[player] = true
	reply(player, true, "PAID REVIVE HELD: IT BRINGS YOU BACK IF YOU DIE THIS MATCH")
	print(("[Revive] %s's revive receipt (step %d) landed while standing: held for their next death"):format(player.Name, tier))
	return true
end

-- the REVIVE button
local function buy(player)
	if not state(player) then
		return reply(player, false, "CAN'T REVIVE NOW")
	end
	local tier = step(player)
	local id = Config.Products[tier]
	if id ~= 0 then
		MarketplaceService:PromptProductPurchase(player, id)
	elseif RunService:IsStudio() or require(script.Parent.Admin).is(player) then -- (lazy: Admin -> Match -> Revive)
		if apply(player) then
			reply(player, true, "REVIVED (FREE IN STUDIO / ADMIN)")
		end
	else
		reply(player, false, "REVIVE ISN'T ON SALE YET")
	end
end

function Revive.start()
	for tier, id in Config.Products do
		Receipts.on(id, function(player)
			return grantPaid(player, tier)
		end)
	end
	local last = {}
	Remotes.get("Revive").OnServerEvent:Connect(function(player, action)
		if action == "skip" then
			-- SKIP: no offer for them until they stand again; when nobody who could revive is left the hold ends
			if state(player) then
				skipped[player] = true
				player:SetAttribute("ReviveSkipped", true)
				player:SetAttribute("ReviveOffer", nil)
				tick()
			end
			return
		end
		if action ~= "buy" or os.clock() - (last[player] or 0) < 1 then
			return
		end
		last[player] = os.clock()
		buy(player)
	end)
	-- a new match: every revive back, the price from the bottom again
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		table.clear(banked) -- (any change: a held revive never outlives its match)
		if workspace:GetAttribute("GameState") == "Playing" then
			table.clear(used)
			table.clear(skipped)
			for _, p in Players:GetPlayers() do
				p:SetAttribute("Revives", nil)
				p:SetAttribute("ReviveSkipped", nil)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		used[p], last[p], skipped[p], banked[p] = nil, nil, nil, nil
	end)
	-- the offer state, 5x a second (a handful of players)
	task.spawn(function()
		while true do
			task.wait(0.2)
			tick()
			for _, p in Players:GetPlayers() do
				if skipped[p] and (Survivors.standing(p) or not playing()) then
					skipped[p] = nil -- on their feet again (or the match is over): the next death offers again
					p:SetAttribute("ReviveSkipped", nil)
				end
				-- a held paid revive: used the moment they die (or are down with nobody standing), no offer
				if banked[p] and inMatch(p) and (not Survivors.body(p) or (p:GetAttribute("Downed") and not Survivors.anyStanding())) then
					banked[p] = nil
					if apply(p, true) then
						reply(p, true, "REVIVE USED")
					end
				end
				local offer = if state(p) and not banked[p] then Config.Prices[step(p)] else nil
				if p:GetAttribute("ReviveOffer") ~= offer then
					p:SetAttribute("ReviveOffer", offer)
				end
			end
		end
	end)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevRevive"):Connect(function()
			local spec = workspace:GetAttribute("DevRevive")
			if type(spec) ~= "string" or spec == "" then
				return
			end
			workspace:SetAttribute("DevRevive", nil)
			local uid, mode = spec:match("^%s*(%-?%d+)%s*(%a*)")
			local p = uid and Players:GetPlayerByUserId(tonumber(uid))
			if not p then
				return warn("[Revive] DevRevive: no player " .. spec)
			end
			if mode == "buy" then
				buy(p)
			else
				print(("[Revive] DevRevive %s: paid grant, tier %d (R$ %d), state %s"):format(p.Name, step(p), Config.Prices[step(p)], tostring(state(p))))
				print("[Revive] DevRevive receipt decision: " .. (if grantPaid(p, step(p)) then "PurchaseGranted" else "NotProcessedYet"))
			end
		end)
	end
end

return Revive
