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
-- Buying: client Revive:FireServer("buy") -> a saved ReviveToken is used first (free), else Roblox's purchase dialog
-- for this match's price step; Studio / admins revive free while the product id is 0. The receipt (Services/Receipts,
-- once per PurchaseId, saved before PurchaseGranted) checks the state again: dead / held, price step still right ->
-- revive; anything changed (the round respawned them, the match ended, a second purchase) -> one saved ReviveToken
-- (player attr ReviveTokens), used on their next death's REVIVE button (Roblox has no refund from code).
-- Studio hooks (workspace attr DevRevive): "<userId>" = a paid revive through the receipt's grant; "<userId> late" =
-- the state-changed receipt (a token); "<userId> buy" = the button (token / free path). Die: server Humanoid.Health = 0.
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
local PlayerData = require(script.Parent.PlayerData)
local Receipts = require(script.Parent.Receipts)
local Blast = require(script.Parent.Blast)
local SpawnFormation = require(script.Parent.SpawnFormation)

local Revive = {}
local used = {} -- [player] = revives this match
local holdUntil = nil -- the team-wipe hold's end (server time), nil = none
local holdSpent = false -- this wipe's hold ran out: no second one until somebody stands again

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
	return workspace:GetAttribute("GameState") == "Playing" and not WardenKey.won()
end

-- in the run and still has a revive to spend
local function hasRevive(player): boolean
	return Survivors.isPlaying(player) and not player:GetAttribute("RunEnded") and (used[player] or 0) < Config.Max
end

-- the Map 2 final round: a fallen team plays it again for free, so no paid revive while the team is down
local function freeRetry(): boolean
	return WardenKey.canRetry(workspace:GetAttribute("Round") or 0)
end

-- "dead" | "held" (downed while the team-wipe hold runs) | nil = no offer
local function state(player): string?
	if not playing() or not hasRevive(player) then
		return nil
	end
	local hum = Survivors.body(player)
	if not hum then
		if freeRetry() and not Survivors.anyStanding() then
			return nil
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
	if holdUntil and now() >= holdUntil then
		setHold(nil)
		holdSpent = true
	elseif not holdUntil and not holdSpent and not freeRetry() then
		for _, p in Survivors.list() do
			if hasRevive(p) then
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

-- Put them back in the fight. False if they can't be revived now.
local function apply(player): boolean
	local st = state(player)
	if not st then
		return false
	end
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

-- the receipt's grant (also DevRevive): revive if the state still allows this price step, else a saved token. Always
-- true: the purchase is used either way.
local function grantPaid(player, tier: number): boolean
	if tier == step(player) and apply(player) then
		reply(player, true, "REVIVED")
		return true
	end
	player:SetAttribute("ReviveTokens", (player:GetAttribute("ReviveTokens") or 0) + 1)
	reply(player, true, "TOO LATE TO REVIVE: SAVED AS A REVIVE TOKEN FOR YOUR NEXT DEATH")
	print(("[Revive] %s's revive receipt landed late (tier %d): +1 ReviveToken"):format(player.Name, tier))
	return true
end

-- the REVIVE button
local function buy(player)
	if not state(player) then
		return reply(player, false, "CAN'T REVIVE NOW")
	end
	local tokens = player:GetAttribute("ReviveTokens") or 0
	if tokens > 0 then
		if apply(player) then
			player:SetAttribute("ReviveTokens", if tokens > 1 then tokens - 1 else nil)
			task.spawn(PlayerData.save, player)
			reply(player, true, "REVIVED (TOKEN USED)")
		end
		return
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
		if action ~= "buy" or os.clock() - (last[player] or 0) < 1 then
			return
		end
		last[player] = os.clock()
		buy(player)
	end)
	-- a new match: every revive back, the price from the bottom again
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if workspace:GetAttribute("GameState") == "Playing" then
			table.clear(used)
			for _, p in Players:GetPlayers() do
				p:SetAttribute("Revives", nil)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		used[p], last[p] = nil, nil
	end)
	-- the offer state, 5x a second (a handful of players)
	task.spawn(function()
		while true do
			task.wait(0.2)
			tick()
			for _, p in Players:GetPlayers() do
				local offer = if state(p) then Config.Prices[step(p)] else nil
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
			if mode == "late" then
				grantPaid(p, 0)
			elseif mode == "buy" then
				buy(p)
			else
				print(("[Revive] DevRevive %s: paid grant, tier %d (R$ %d), state %s"):format(p.Name, step(p), Config.Prices[step(p)], tostring(state(p))))
				grantPaid(p, step(p))
			end
		end)
	end
end

return Revive
