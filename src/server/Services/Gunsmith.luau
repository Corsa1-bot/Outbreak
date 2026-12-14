-- The gunsmith bench (model "Gunsmith" under workspace.Map, rebuilt at start from Build/GunsmithBench so every map has
-- the same bench): an E prompt opens the bench view on the
-- client (remote Gunsmith { open = true }); the client asks to buy / fit / take off attachments and every ask is checked
-- here: standing, at the bench, owns the gun, the item fits it, power for Power items, points. Bought items stay on that
-- gun for the match (attrs AttOwn_<Gun>, Att_<Gun>_<Slot>); Combat clears them with the gun, Restore brings them back.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(ReplicatedStorage.Shared.Config.Attachments)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Combat = require(script.Parent.Combat)
local DevPrompt = require(script.Parent.DevPrompt)
local Daily = require(script.Parent.Daily)
local GunsmithBench = require(script.Parent.Parent.Build.GunsmithBench)

local Service = {}
local REACH = 12 -- studs from the bench's prompt spot (the bench view doesn't move you)

local benches = {} -- PromptSpot parts with a prompt

local function reply(player, ok: boolean, text: string?, extra)
	local msg = extra or {}
	msg.ok, msg.text = ok, text
	Remotes.get("Gunsmith"):FireClient(player, msg)
end

local function atBench(player): boolean
	local _, root = Survivors.standing(player)
	if not root then
		return false
	end
	for spot in benches do
		if spot.Parent and (spot.Position - root.Position).Magnitude <= REACH then
			return true
		end
	end
	return false
end

local function open(player, spot)
	if not Survivors.standing(player) then
		return
	end
	local mat = spot.Parent and spot.Parent:FindFirstChild("MatCenter")
	-- front = where the bench is worked from (the PromptSpot stands out from the mat): the view faces the wall whichever
	-- side the player walked up from (user 2026-12-11: coming from the side bugged the view)
	reply(player, true, nil, { open = true, mat = mat and mat.CFrame or spot.CFrame, front = spot.Position })
end

local function hook(spot: BasePart)
	if benches[spot] or not spot:IsA("BasePart") then
		return
	end
	benches[spot] = true
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.ActionText = "Gunsmith"
	prompt.ObjectText = "Upgrade your guns"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 6
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Kind", "Gunsmith")
	prompt:SetAttribute("Label", "GUNSMITH")
	prompt.Parent = spot
	prompt.Triggered:Connect(function(player)
		open(player, spot)
	end)
	DevPrompt.register(prompt, function(player)
		open(player, spot)
	end)
	spot.AncestryChanged:Connect(function()
		if not spot:IsDescendantOf(workspace) then
			benches[spot] = nil
		end
	end)
end

-- the map's bench(es) -> the kit bench at the same frame (a failure keeps the place's own bench, never stops boot)
local function rebuild(map)
	local ok, err = pcall(GunsmithBench.refresh, map)
	if not ok then
		warn("[Gunsmith] kit bench rebuild failed, keeping the place bench:", err)
	end
end

local function scan(node)
	for _, d in node:GetDescendants() do
		if d.Name == "PromptSpot" and d.Parent and d.Parent.Name == "Gunsmith" then
			hook(d)
		end
	end
end

local function own(player, gun, id)
	local list = player:GetAttribute("AttOwn_" .. gun)
	list = if type(list) == "string" and list ~= "" then list .. "," .. id else id
	player:SetAttribute("AttOwn_" .. gun, list)
end

-- a fitted mag item changes the mag size: keep the loaded rounds inside it (the spare goes back to the reserve)
local function fitMag(player, gun)
	local size = Combat.magSize(player, gun)
	local held = player:GetAttribute("Weapon") == gun
	local magAttr, resAttr = if held then "Mag" else "Mag_" .. gun, if held then "Reserve" else "Reserve_" .. gun
	local mag = player:GetAttribute(magAttr) or 0
	if mag > size then
		player:SetAttribute(magAttr, size)
		player:SetAttribute(resAttr, (player:GetAttribute(resAttr) or 0) + mag - size)
	end
end

-- action: "buy" (buy + fit) | "fit" (an owned item) | "off" (take the slot's item off; it stays owned)
local function onAsk(player, action, gun, slot, id)
	if type(action) ~= "string" or type(gun) ~= "string" or type(slot) ~= "string" or not table.find(A.Slots, slot) then
		return
	end
	if not atBench(player) then
		return reply(player, false, "GET TO THE BENCH")
	end
	if not Combat.owns(player, gun) or not A.Guns[gun] then
		return reply(player, false, "YOU DON'T CARRY THAT GUN")
	end
	local attr = Gunsmith.attr(gun, slot)
	if action == "off" then
		player:SetAttribute(attr, nil)
		fitMag(player, gun)
		return reply(player, true, nil, { gun = gun, slot = slot })
	end
	local item = type(id) == "string" and A.Items[id]
	if not item or item.Slot ~= slot or not Gunsmith.fits(gun, id) then
		return reply(player, false, "DOESN'T FIT THAT GUN")
	end
	local owned = Gunsmith.owned(player, gun, id)
	if action == "buy" and not owned then
		if item.Power and workspace:GetAttribute("Power") ~= true then
			return reply(player, false, "TURN ON THE POWER")
		end
		local points = player:GetAttribute("Points") or 0
		if points < item.Cost then
			return reply(player, false, "NOT ENOUGH POINTS")
		end
		player:SetAttribute("Points", points - item.Cost)
		own(player, gun, id)
		Daily.add(player, "Gunsmith", 1)
		Daily.spend(player, item.Cost)
		owned = true
	end
	if not owned then
		return reply(player, false, "NOT BOUGHT YET")
	end
	player:SetAttribute(attr, id)
	fitMag(player, gun)
	reply(player, true, nil, { gun = gun, slot = slot, id = id, bought = action == "buy" })
end

-- every attachment attr of a gun (Combat clears them with the gun; Restore notes and puts them back)
function Service.read(player, gun: string)
	local out = { own = player:GetAttribute("AttOwn_" .. gun) }
	for _, slot in A.Slots do
		out[slot] = player:GetAttribute(Gunsmith.attr(gun, slot))
	end
	return out
end

function Service.write(player, gun: string, data)
	player:SetAttribute("AttOwn_" .. gun, data and data.own)
	for _, slot in A.Slots do
		player:SetAttribute(Gunsmith.attr(gun, slot), data and data[slot])
	end
end

function Service.start()
	Remotes.get("Gunsmith").OnServerEvent:Connect(onAsk)
	local map = workspace:FindFirstChild("Map")
	if map then
		rebuild(map)
		scan(map)
	end
	workspace.ChildAdded:Connect(function(c)
		if c.Name == "Map" then
			task.wait(1)
			rebuild(c)
			scan(c)
		end
	end)
end

return Service
