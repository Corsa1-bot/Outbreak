-- Mystery box (vault/armoury.md, Config/Box). One live box at a time on one of the map's spots.
--   Idle --buy 950--> Rolling (RollTime) --> Offer (OfferTime, only the buyer can take) --> Idle
--   a roll past SafeRolls can roll the CROW instead: refund, Moving (MoveTime) --> Idle at another spot
-- Level1.Box holds one anchor Part per spot (BoxSpot_<Name>, at floor level, front = -Z) with attrs
-- Active / State / Buyer / Gun, and on the live spot an invisible crate collider + the prompt.
-- Client events on Remotes "Box" (FireAllClients):
--   { kind = "Open",   spot, buyer, cycle = {gun keys}, final, time }   lid opens, guns cycle, `final` is the last
--   { kind = "Offer",  spot, buyer, gun, time }                         final gun bobs; prompt "TAKE <NAME>"
--   { kind = "Take",   spot, player, gun }                              taken (lid closes)
--   { kind = "Expire", spot, gun }                                      not taken: sinks back, lid closes
--   { kind = "Crow",   spot, buyer, refund }                            crow bursts out, money back
--   { kind = "Move",   from, to, time }                                 box lifts on its chains, lands at `to`
--   { kind = "Land",   spot }                                           thud + light pillar at the new spot
-- workspace attrs BoxSpot / BoxState mirror the live state for late joiners.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Cfg = require(ReplicatedStorage.Shared.Config.Box)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Combat = require(script.Parent.Combat)
local DevPrompt = require(script.Parent.DevPrompt)
local Daily = require(script.Parent.Daily)

local Box = {}

local folder, spots = nil, {} -- spots[i] = { name, part }
local live -- index into spots
local state = "Idle"
local rolls = 0 -- rolls at the current spot
local gen = 0 -- bumps on reset / move: stale timers stop
local prompt, collider
local offer -- { buyer, gun, gen }
local rng = Random.new()
local forced -- Studio DevBoxRoll: the next roll's result (a gun key or "Crow")

local function event(t)
	Remotes.get("Box"):FireAllClients(t)
end

local function setState(s)
	state = s
	workspace:SetAttribute("BoxState", s)
	local sp = spots[live]
	if sp then
		sp.part:SetAttribute("State", s)
	end
end

local function isWonder(name)
	local cfg = Weapons[name]
	return type(cfg) == "table" and cfg.Wonder == true
end

local function held(player)
	local t = {}
	for i = 1, Weapons.GunSlots do
		local n = player:GetAttribute("Slot" .. i)
		if n and n ~= "" then
			t[n] = true
		end
	end
	return t
end

-- shipped = in Config/Box.Ready and its model is built (a box gun with no model would hand out a placeholder)
local ready = {}
for _, k in Cfg.Ready or {} do
	ready[k] = true
end
local function shipped(name)
	local models = ReplicatedStorage:FindFirstChild("Models")
	local weapons = models and models:FindFirstChild("Weapons")
	return ready[name] == true and weapons ~= nil and weapons:FindFirstChild(name) ~= nil
end
Box.shipped = shipped

-- the pool for this buyer: never a gun they hold; at most one wonder per player; a wonder someone holds is out
local function pool(buyer)
	local mine = held(buyer)
	local hasWonder = false
	for n in mine do
		if isWonder(n) then
			hasWonder = true
		end
	end
	local taken = {}
	for _, p in Players:GetPlayers() do
		for n in held(p) do
			if isWonder(n) then
				taken[n] = true
			end
		end
	end
	if offer and offer.gun and isWonder(offer.gun) then
		taken[offer.gun] = true -- on offer right now
	end
	local list, total = {}, 0
	for name, w in Cfg.Weights do
		if type(Weapons[name]) == "table" and (Weapons[name].Mag or Weapons[name].Melee) and shipped(name) and not mine[name] and not (isWonder(name) and (hasWonder or taken[name])) then
			table.insert(list, { name, w })
			total += w
		end
	end
	return list, total
end

local function pick(list, total)
	local r = rng:NextNumber(0, total)
	for _, e in list do
		r -= e[2]
		if r <= 0 then
			return e[1]
		end
	end
	return list[#list] and list[#list][1]
end

-- spot -> prompt + collider
local function attach(i)
	live = i
	local sp = spots[i]
	for j, s in spots do
		s.part:SetAttribute("Active", j == i)
	end
	collider.CFrame = sp.part.CFrame * CFrame.new(0, Cfg.Size.Y / 2, 0)
	collider.Parent = folder
	prompt.Parent = sp.part:FindFirstChild("PromptAt")
	workspace:SetAttribute("BoxSpot", sp.name)
end

local function promptIdle()
	prompt.ActionText = "MYSTERY BOX"
	prompt.ObjectText = ""
	prompt:SetAttribute("Kind", "Box")
	prompt:SetAttribute("Label", "MYSTERY BOX")
	prompt:SetAttribute("Cost", Cfg.Cost)
	prompt:SetAttribute("Buyer", nil)
	prompt.Enabled = true
end

local function emptySlot(player)
	for i = 1, Weapons.GunSlots do
		local n = player:GetAttribute("Slot" .. i)
		if not n or n == "" then
			return i
		end
	end
	return Combat.owns(player, player:GetAttribute("Weapon")) or Combat.owns(player, player:GetAttribute("LastGun")) or 1
end

local function moveBox(from, myGen)
	setState("Moving")
	prompt.Enabled = false
	collider.Parent = nil
	local choices = {}
	for j in spots do
		if j ~= from then
			table.insert(choices, j)
		end
	end
	local to = choices[rng:NextInteger(1, #choices)]
	event({ kind = "Move", from = spots[from].name, to = spots[to].name, time = Cfg.MoveTime })
	spots[from].part:SetAttribute("Active", false)
	task.delay(Cfg.MoveTime, function()
		if gen ~= myGen then
			return
		end
		rolls = 0
		attach(to)
		setState("Idle")
		promptIdle()
		event({ kind = "Land", spot = spots[to].name })
	end)
end

local function roll(player)
	if state ~= "Idle" or not Survivors.standing(player) then
		return
	end
	local cost = prompt:GetAttribute("Cost") or Cfg.Cost
	local points = player:GetAttribute("Points") or 0
	if points < cost then
		return
	end
	local list, total = pool(player)
	if #list == 0 then
		return
	end
	player:SetAttribute("Points", points - cost)
	rolls += 1
	gen += 1
	local myGen = gen
	local sp = spots[live]
	prompt.Enabled = false
	setState("Rolling")
	sp.part:SetAttribute("Buyer", player.UserId)
	local crow = #spots > 1 and rolls > Cfg.SafeRolls and rng:NextNumber() < Cfg.MoveBase + Cfg.MoveStep * (rolls - Cfg.SafeRolls - 1)
	local final = crow and "Crow" or pick(list, total)
	if forced then
		crow = forced == "Crow" and #spots > 1
		final = crow and "Crow" or (forced ~= "Crow" and forced or final)
		forced = nil
	end
	local cycle = {}
	for k = 1, 24 do
		cycle[k] = pick(list, total) -- what the client spins through (any eligible gun)
	end
	event({ kind = "Open", spot = sp.name, buyer = player, cycle = cycle, final = final, time = Cfg.RollTime })
	task.delay(Cfg.RollTime, function()
		if gen ~= myGen then
			return
		end
		if crow then
			player:SetAttribute("Points", (player:GetAttribute("Points") or 0) + cost) -- the crow pays you back
			event({ kind = "Crow", spot = sp.name, buyer = player, refund = cost })
			sp.part:SetAttribute("Buyer", nil)
			moveBox(live, myGen)
			return
		end
		offer = { buyer = player, gun = final, gen = myGen }
		Daily.add(player, "Box", 1) -- (a roll that gave a gun: the crow's refund above doesn't count)
		Daily.spend(player, cost)
		sp.part:SetAttribute("Gun", final)
		setState("Offer")
		local cfg = Weapons[final]
		prompt.ActionText = "TAKE " .. string.upper(cfg.Name or final)
		prompt:SetAttribute("Kind", "BoxTake")
		prompt:SetAttribute("Label", prompt.ActionText)
		prompt:SetAttribute("Cost", 0)
		prompt:SetAttribute("Buyer", player.UserId) -- the client shows the prompt to the buyer only
		prompt.Enabled = true
		event({ kind = "Offer", spot = sp.name, buyer = player, gun = final, time = Cfg.OfferTime })
		task.delay(Cfg.OfferTime, function()
			if offer and offer.gen == myGen then
				offer = nil
				sp.part:SetAttribute("Gun", nil)
				sp.part:SetAttribute("Buyer", nil)
				event({ kind = "Expire", spot = sp.name, gun = final })
				setState("Idle")
				promptIdle()
			end
		end)
	end)
end

local function take(player)
	if state ~= "Offer" or not offer or offer.buyer ~= player or not Survivors.standing(player) then
		return
	end
	local gun = offer.gun
	local sp = spots[live]
	offer = nil
	Combat.give(player, gun, emptySlot(player)) -- full ammo, level 1, in your hands (replaces the held gun when full)
	sp.part:SetAttribute("Gun", nil)
	sp.part:SetAttribute("Buyer", nil)
	event({ kind = "Take", spot = sp.name, player = player, gun = gun })
	setState("Idle")
	promptIdle()
end

-- New match: the box back at its start spot, counts cleared.
function Box.reset()
	gen += 1
	offer = nil
	rolls = 0
	local start = 1
	for i, s in spots do
		s.part:SetAttribute("Gun", nil)
		s.part:SetAttribute("Buyer", nil)
		if s.start then
			start = i
		end
	end
	attach(start)
	setState("Idle")
	promptIdle()
end

-- The handles in workspace.Map.BoxSpots (move, turn, copy or delete them in Studio); Config/Box.Spots if there are none.
-- They are for editing only, so they go away when the game runs.
local function spotList()
	local handles = workspace.Map:FindFirstChild("BoxSpots")
	local list, used = {}, {}
	for _, m in handles and handles:GetChildren() or {} do
		local base = m:IsA("Model") and m:FindFirstChild("Handle")
		if base then
			local name = m.Name:gsub("%W", "")
			while used[name] do -- a copied handle keeps its name
				name ..= "2"
			end
			used[name] = true
			local look = base.CFrame.LookVector
			table.insert(list, {
				Name = name, Pos = base.Position - Vector3.new(0, base.Size.Y / 2, 0),
				Yaw = math.deg(math.atan2(-look.X, -look.Z)), Start = m:GetAttribute("Start") == true,
			})
		end
	end
	if handles then
		handles:Destroy()
	end
	return #list > 0 and list or Cfg.Spots
end

function Box.start()
	local level = workspace.Map.Level1
	-- the build's old single box prompt is replaced by the spots below
	local old = level.Buyables:FindFirstChild("MysteryBox")
	local oldPrompt = old and old:FindFirstChildOfClass("ProximityPrompt")
	if oldPrompt then
		oldPrompt:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Box"
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { level.Structure, workspace.Terrain }
	params.RespectCanCollide = true
	for i, s in spotList() do
		local hit = workspace:Raycast(s.Pos + Vector3.new(0, 4, 0), Vector3.new(0, -10, 0), params)
		local y = hit and hit.Position.Y or s.Pos.Y
		local p = Instance.new("Part")
		p.Name = "BoxSpot_" .. s.Name
		p.Size = Vector3.new(Cfg.Size.X, 0.2, Cfg.Size.Z)
		p.CFrame = CFrame.new(s.Pos.X, y, s.Pos.Z) * CFrame.Angles(0, math.rad(s.Yaw), 0)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p:SetAttribute("Spot", s.Name)
		local at = Instance.new("Attachment") -- prompt at the crate's front, waist high
		at.Name = "PromptAt"
		at.Position = Vector3.new(0, 2.2, -Cfg.Size.Z / 2 - 0.4)
		at.Parent = p
		p.Parent = folder
		spots[i] = { name = s.Name, part = p, start = s.Start }
	end
	collider = Instance.new("Part")
	collider.Name = "BoxCollider"
	collider.Size = Cfg.Size
	collider.Anchored, collider.CanCollide, collider.CanQuery, collider.CanTouch = true, true, true, false
	collider.Transparency = 1
	prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Cfg.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	local function trigger(player)
		if state == "Offer" then
			take(player)
		else
			roll(player)
		end
	end
	prompt.Triggered:Connect(trigger)
	DevPrompt.register(prompt, trigger) -- DevPrompt = "PromptAt" (the live spot's prompt holder)
	folder.Parent = level
	Box.reset()
	-- Studio test hook (World/BoxFX reveal tiers): workspace attr DevBoxRoll = "<GunKey>" | "Crow" rolls the box for the
	-- first player (or DevPromptPlayer) with that result, through the real roll path (an offer on the box expires first;
	-- points topped up to the cost). Result in workspace attr DevBoxResult.
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevBoxRoll"):Connect(function()
			local want = workspace:GetAttribute("DevBoxRoll")
			if type(want) ~= "string" or want == "" then
				return
			end
			workspace:SetAttribute("DevBoxRoll", nil)
			if want ~= "Crow" and not (type(Weapons[want]) == "table" and shipped(want)) then
				workspace:SetAttribute("DevBoxResult", "not a shipped box gun: " .. want)
				return
			end
			local who = workspace:GetAttribute("DevPromptPlayer")
			local player = who and Players:FindFirstChild(who) or Players:GetPlayers()[1]
			if not player then
				return
			end
			if state == "Offer" and offer then
				local sp = spots[live]
				event({ kind = "Expire", spot = sp.name, gun = offer.gun })
				offer = nil
				gen += 1
				sp.part:SetAttribute("Gun", nil)
				sp.part:SetAttribute("Buyer", nil)
				setState("Idle")
				promptIdle()
			end
			if state ~= "Idle" then
				workspace:SetAttribute("DevBoxResult", "busy: " .. state)
				return
			end
			local cost = prompt:GetAttribute("Cost") or Cfg.Cost
			if (player:GetAttribute("Points") or 0) < cost then
				player:SetAttribute("Points", cost)
			end
			forced = want
			roll(player)
			workspace:SetAttribute("DevBoxResult", (forced == nil and "rolled " or "refused ") .. want .. " at " .. tostring(spots[live] and spots[live].name))
			forced = nil
		end)
	end
end

return Box
