-- The Vault Cell (Config/VaultCell; user 2026-12-06): the bunker's weapon upgrade machine. Built at start from the
-- Claude Design kit (Modules/VaultCellModel) on the spot of the old Bunker.PackAPunch placeholder.
-- E with a gun in hand (zone 8 open, Map 2: workspace Power too, standing, under 3 times, enough points, machine idle) -> State "Choosing" and
-- remote VaultCell { kind = "Choose" } to that player (UI/VaultCards shows 4 element cards, or 3 path cards).
-- Client { kind = "Pick", id } -> charged, attrs set (Cell_<Gun> +1, Element_<Gun> or Perk<n>_<Gun>), State "Working"
-- with StartAt: clients run tray in + door shut + ice dust, the timer, door open + gun out (World/VaultCell). The gun
-- is locked meanwhile (player attr InVault = gun; Combat.equip refuses it, the player is switched to their other
-- weapon). Once it has lifted out: "Ready" (ReadyEnds) until the owner presses E -> InVault cleared, the gun back in
-- their hands, "Idle" (untaken after Config.ClaimTime: "Lost", the gun gone for good, then "Idle"; a tier III fires
-- { kind = "Made" } to every client at the blast). { kind = "Cancel" }, a timeout, the chooser
-- leaving or going down -> "Idle", nothing charged.
-- Machine attrs: State, Owner (UserId), Gun, Tier, Element, Pick, StartAt / ChooseEnds / ReadyEnds (server time).
-- Studio hook: workspace attr DevVaultCell = "pick:<id>" (the chooser picks) | "run:<El>[:<tier>[:<perk>]]" (open + pick in one go,
-- Services/DevBench) | "claim" | "lose" (skip the 15 s) | "reset"; DevPrompt = the E press.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.VaultCell)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local VaultCellModel = require(ReplicatedStorage.Shared.Modules.VaultCellModel)
local Survivors = require(script.Parent.Survivors)
local Combat = require(script.Parent.Combat)
local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Unlocks = require(script.Parent.Unlocks)
local DevPrompt = require(script.Parent.DevPrompt)
local Daily = require(script.Parent.Daily)

local ZONE = 8

local VaultCell = {}
local machine: Model?
local promptRef: ProximityPrompt?
-- Map 2 (no bunker: the machine stands in the open morgue) needs workspace Power too; on Last Stop the bunker door
-- only breaks after the power, so the zone check covers it
local needsPower = false

local function unpowered(): boolean
	return needsPower and workspace:GetAttribute("Power") ~= true
end

local function refreshLabel()
	if promptRef then
		promptRef:SetAttribute("Label", if unpowered() then "NEEDS POWER" else "UPGRADE WEAPON")
	end
end
local gen = 0 -- bumped on every state change: a stale timer from an earlier use does nothing

local function now()
	return workspace:GetServerTimeNow()
end

local function setState(state: string, attrs: { [string]: any }?)
	gen += 1
	if not machine then
		return gen
	end
	-- player attr VaultChoosing = their cards are up (Services/Upgrades holds the round-end offer until it clears)
	if machine:GetAttribute("State") == "Choosing" and state ~= "Choosing" then
		local owner = Players:GetPlayerByUserId(machine:GetAttribute("Owner") or 0)
		if owner then
			owner:SetAttribute("VaultChoosing", nil)
		end
	end
	if state == "Idle" then
		for _, k in { "Owner", "Gun", "Tier", "Element", "Pick", "StartAt", "ChooseEnds", "ReadyEnds" } do
			machine:SetAttribute(k, nil)
		end
	end
	for k, v in attrs or {} do
		machine:SetAttribute(k, v)
	end
	machine:SetAttribute("State", state)
	return gen
end

-- `gun` = the weapon's real key: a gun / melee in slot 1 or 2, or the knife slot's pick (Knife / Karambit / Hawk)
local function holding(player: Player, gun: string?): boolean
	return type(gun) == "string" and gun ~= ""
		and (player:GetAttribute("Slot1") == gun or player:GetAttribute("Slot2") == gun or KnifeSlot.key(player) == gun)
end

local function knifeKey(gun: any): boolean
	local c = type(gun) == "string" and Weapons[gun]
	return type(c) == "table" and c.KnifeSlot == true
end

local function filled(v: any): boolean
	return type(v) == "string" and v ~= ""
end

local function open(player: Player)
	if not machine or machine:GetAttribute("State") ~= "Idle" then
		return
	end
	local gun = KnifeSlot.real(player)
	if knifeKey(gun) and not (filled(player:GetAttribute("Slot1")) or filled(player:GetAttribute("Slot2"))) then
		return -- the knife is all they have: nothing to hold meanwhile
	end
	local times = holding(player, gun) and (player:GetAttribute("Cell_" .. gun) or 0)
	local cost = times and Config.Costs[times + 1]
	-- (not while their round-end upgrade cards are up: user 2026-12-09 "dont let round end perks appear at same time")
	if not cost or not Unlocks.isOpen(ZONE) or unpowered() or not Survivors.standing(player) or (player:GetAttribute("Points") or 0) < cost
		or player:GetAttribute("UpgradeOffer") then
		return
	end
	local tier = times + 1
	local element = player:GetAttribute("Element_" .. gun)
	local my = setState("Choosing", {
		Owner = player.UserId, Gun = gun, Tier = tier, Element = element, ChooseEnds = now() + Config.ChooseTime,
	})
	player:SetAttribute("VaultChoosing", true)
	Remotes.get("VaultCell"):FireClient(player, { kind = "Choose", gun = gun, tier = tier, element = element, cost = cost })
	-- give up when the time runs out, or the chooser leaves / goes down / drops the gun
	task.spawn(function()
		local t0 = os.clock()
		while gen == my do
			if os.clock() - t0 > Config.ChooseTime or player.Parent ~= Players or not Survivors.standing(player)
				or not holding(player, gun) then
				setState("Idle")
				Remotes.get("VaultCell"):FireClient(player, { kind = "Close" })
				return
			end
			task.wait(0.25)
		end
	end)
end

local function validPick(element: string?, tier: number, id: any): boolean
	if type(id) ~= "string" then
		return false
	end
	if tier == 1 then
		return Config.Elements[id] ~= nil
	end
	for _, perk in (element and Config.Perks[element] and Config.Perks[element][tier]) or {} do
		if perk.Id == id then
			return true
		end
	end
	return false
end

local function pick(player: Player, id: any)
	if not machine or machine:GetAttribute("State") ~= "Choosing" or machine:GetAttribute("Owner") ~= player.UserId then
		return
	end
	local gun, tier, element = machine:GetAttribute("Gun"), machine:GetAttribute("Tier"), machine:GetAttribute("Element")
	local cost = Config.Costs[tier]
	local points = player:GetAttribute("Points") or 0
	if not holding(player, gun) or (player:GetAttribute("Cell_" .. gun) or 0) ~= tier - 1 or not cost or points < cost
		or not validPick(element, tier, id) then
		setState("Idle")
		Remotes.get("VaultCell"):FireClient(player, { kind = "Close" })
		return
	end
	-- Working before anything is charged / set: the chooser watcher (open) stops on the gen bump, so nothing can idle the
	-- machine between the charge and the start (review U1 2026-12-07: once charged, then Idle, never seen again)
	if tier == 1 then
		element = id
	end
	local my = setState("Working", { Element = element, Pick = id, StartAt = now() })
	player:SetAttribute("Points", points - cost)
	player:SetAttribute("Cell_" .. gun, tier)
	Daily.add(player, "Vault", 1)
	Daily.spend(player, cost)
	-- the gun goes in: out of their hands until they take it back (the other gun, else the knife)
	player:SetAttribute("InVault", gun)
	local a, b = player:GetAttribute("Slot1"), player:GetAttribute("Slot2")
	local other = if filled(a) and a ~= gun then a elseif filled(b) and b ~= gun then b else "Knife"
	if knifeKey(gun) and filled(player:GetAttribute("LastGun")) and Combat.owns(player, player:GetAttribute("LastGun")) then
		other = player:GetAttribute("LastGun")
	end
	Combat.equip(player, other)
	if tier == 1 then
		player:SetAttribute("Element_" .. gun, id)
	else
		player:SetAttribute(("Perk%d_%s"):format(tier, gun), id)
	end
	-- a tier III: every player hears of it the moment the door blows (UI/VaultBanner: top-middle banner + camera shake)
	if tier == 3 then
		task.delay(Config.DoorTime + Config.Work, function()
			if gen == my then
				Remotes.get("VaultCell"):FireAllClients({
					kind = "Made", gun = gun, element = element, tier = tier, by = player.DisplayName, owner = player.UserId,
				})
			end
		end)
	end
	task.delay(Config.DoorTime * 2 + Config.Work + Config.LiftTime, function()
		if gen ~= my then
			return
		end
		local ready = setState("Ready", { ReadyEnds = now() + Config.ClaimTime })
		-- untaken after ClaimTime: LOST for good; the owner leaving frees the machine
		task.spawn(function()
			local t0 = os.clock()
			while gen == ready do
				if player.Parent ~= Players then
					setState("Idle")
					return
				elseif os.clock() - t0 > Config.ClaimTime then
					VaultCell.lose(player)
					return
				end
				task.wait(0.25)
			end
		end)
	end)
end

-- the owner takes the upgraded gun back: unlocked and in their hands (if they still carry it and aren't down)
function VaultCell.claim(player: Player)
	if not machine or machine:GetAttribute("State") ~= "Ready" or machine:GetAttribute("Owner") ~= player.UserId then
		return
	end
	local gun = machine:GetAttribute("Gun")
	if player:GetAttribute("InVault") == gun then
		player:SetAttribute("InVault", nil)
	end
	if holding(player, gun) then
		Combat.fill(player, gun) -- comes out loaded to its new (tier I) mag + reserve
	end
	if holding(player, gun) and not player:GetAttribute("Downed") then
		Combat.equip(player, if knifeKey(gun) then "Knife" else gun)
	end
	setState("Idle")
end

-- not taken in time: the gun dissolves on the tray (State "Lost", World/VaultCell) and leaves their loadout for good
function VaultCell.lose(player: Player)
	if not machine or machine:GetAttribute("State") ~= "Ready" or machine:GetAttribute("Owner") ~= player.UserId then
		return
	end
	local gun = machine:GetAttribute("Gun")
	if knifeKey(gun) then
		-- everyone always carries a knife: an untaken one comes back to its slot, upgraded, instead of being lost
		if player:GetAttribute("InVault") == gun then
			player:SetAttribute("InVault", nil)
		end
		setState("Idle")
		return
	end
	local my = setState("Lost", nil)
	if type(gun) == "string" and player:GetAttribute("InVault") == gun then
		Combat.remove(player, gun)
	end
	Remotes.get("VaultCell"):FireClient(player, { kind = "Lost", gun = gun })
	task.delay(Config.LostTime, function()
		if gen == my then
			setState("Idle")
		end
	end)
end

-- E on the machine: take your gun back when it's waiting for you, else start a use
local function use(player: Player)
	if machine and machine:GetAttribute("State") == "Ready" then
		VaultCell.claim(player)
	else
		open(player)
	end
end

function VaultCell.reset()
	if RunService:IsStudio() and machine and machine:GetAttribute("State") ~= "Idle" then
		warn("[VaultCell] reset from " .. tostring(machine:GetAttribute("State")) .. " " .. debug.traceback())
	end
	setState("Idle")
	for _, p in Players:GetPlayers() do
		p:SetAttribute("InVault", nil)
	end
end

function VaultCell.start()
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local bunker = level and level.Structure:FindFirstChild("Bunker")
	local spot = bunker and (bunker:FindFirstChild("VaultCellSpot") or bunker:FindFirstChild("PackAPunch"))
		or level and level.Structure:FindFirstChild("VaultCellSpot") -- Map 2: a floor-point part (BuildBlackwell)
	if not spot then
		return -- a map without the bunker
	end
	-- the spot: the placeholder's floor point (BunkerBuild: Plinth centre 0.4 above the floor)
	local plinth = spot:IsA("BasePart") and spot or spot:FindFirstChild("Plinth")
	local at = plinth and (spot:IsA("BasePart") and plinth.CFrame or plinth.CFrame * CFrame.new(0, -0.4, 0))
	-- the placeholder faced the back wall: the machine's front (-Z) turns to face the stairs (user 2026-12-07)
	at = at and at * CFrame.Angles(0, math.pi, 0)
	machine = at and VaultCellModel.build(at)
	if not machine then
		warn("[VaultCell] no kit / spot: the placeholder stays")
		return
	end
	if spot:IsA("Model") then
		spot:Destroy()
	end
	-- the old placeholder's yellow floor square (bunker kit mesh) peeked out round the machine's own hazard apron
	local room = bunker and bunker:FindFirstChild("BunkerRoom")
	local square = room and room:FindFirstChild("BunkerRoom_C4")
	if square and square:IsA("BasePart") then
		square:Destroy()
	end
	local promptAt = machine:GetAttribute("M_Prompt") or Vector3.new(0, 3, -3.2)
	local anchor = Instance.new("Part")
	anchor.Name = "PromptAnchor"
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = at * CFrame.new(promptAt)
	anchor.Transparency = 1
	anchor.Anchored, anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = true, false, false, false
	anchor.Parent = machine
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.ObjectText = "Vault Cell"
	prompt:SetAttribute("Kind", "VaultCell")
	prompt:SetAttribute("Label", "UPGRADE WEAPON")
	prompt.Parent = anchor
	machine.Parent = bunker or level.Structure
	setState("Idle")
	needsPower = bunker == nil
	promptRef = prompt
	refreshLabel()
	workspace:GetAttributeChangedSignal("Power"):Connect(refreshLabel)

	prompt.Triggered:Connect(use)
	DevPrompt.register(prompt, use)
	Remotes.get("VaultCell").OnServerEvent:Connect(function(player, data)
		if type(data) ~= "table" then
			return
		end
		if data.kind == "Pick" then
			pick(player, data.id)
		elseif data.kind == "Claim" then
			VaultCell.claim(player)
		elseif data.kind == "Cancel" and machine:GetAttribute("State") == "Choosing" and machine:GetAttribute("Owner") == player.UserId then
			setState("Idle")
		end
	end)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevVaultCell"):Connect(function()
			local cmd = workspace:GetAttribute("DevVaultCell")
			if type(cmd) ~= "string" or cmd == "" then
				return
			end
			workspace:SetAttribute("DevVaultCell", nil)
			local id = cmd:match("^pick:(%w+)$")
			local owner = Players:GetPlayerByUserId(machine:GetAttribute("Owner") or 0)
			if id and owner then
				pick(owner, id)
				Remotes.get("VaultCell"):FireClient(owner, { kind = "Close" }) -- the cards would stay up for 25 s
			elseif cmd:match("^run:") then
				-- the bench's one-step use (Services/DevBench, skill dawn-vaultcell-test): "run:<Element>" = a fresh tier-1
				-- use with that element; "run:<Element>:<tier>[:<perk>]" = the gun already at tier-1 in it, picks that perk (else
				-- the tier's first); a tier-3 run keeps the gun's Perk2
				local el, tier, want = cmd:match("^run:(%w+):?(%d*):?(%w*)$")
				tier = tonumber(tier) or 1
				local p = owner or Players:GetPlayers()[1]
				if not (p and el and Config.Elements[el]) then
					warn("[VaultCell] bad run: " .. cmd)
					return
				end
				setState("Idle")
				p:SetAttribute("InVault", nil)
				local gun = workspace:GetAttribute("DevBenchGun") or "Pistol"
				if knifeKey(gun) then
					p:SetAttribute("StartKnife", gun)
				elseif not Combat.owns(p, gun) then
					Combat.give(p, gun, 1) -- lost to an earlier untaken run (Config.ClaimTime)
				end
				p:SetAttribute("Cell_" .. gun, tier > 1 and tier - 1 or nil)
				p:SetAttribute("Element_" .. gun, tier > 1 and el or nil)
				if (p:GetAttribute("Points") or 0) < 100000 then
					p:SetAttribute("Points", 1000000)
				end
				Combat.equip(p, if knifeKey(gun) then "Knife" else gun)
				task.wait(0.2)
				open(p)
				local perks = Config.Perks[el] and Config.Perks[el][tier]
				local id = perks and perks[1] and perks[1].Id
				for _, pk in perks or {} do
					if pk.Id == want then
						id = pk.Id
					end
				end
				pick(p, tier == 1 and el or id)
				Remotes.get("VaultCell"):FireClient(p, { kind = "Close" })
			elseif cmd == "claim" and owner then
				VaultCell.claim(owner)
			elseif cmd == "lose" and owner then
				VaultCell.lose(owner)
			elseif cmd == "reset" then
				VaultCell.reset()
			end
		end)
	end
end

return VaultCell
