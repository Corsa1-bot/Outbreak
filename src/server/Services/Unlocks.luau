-- Map unlocks: buyable doors and debris open zones; the power switch turns Workspace.Power on.
-- Prompts live in Level1.Buyables with attrs Kind/Cost/Label (lane B draws them).
local TweenService = game:GetService("TweenService")

local Survivors = require(script.Parent.Survivors)

local rng = Random.new()

local Unlocks = {}
local level
local saved = {} -- [part] = { CFrame, Transparency, CanCollide }
local leverHome -- the power lever's resting pivot (Props.Dressing.PowerSwitch.Lever)
local baseCost = {} -- [prompt] = full price (Clearance drop discounts the Cost attr)
local baseRefill = {} -- wall buys: [prompt] = full ammo price

local function lever()
	local sw = level:FindFirstChild("Props") and level.Props:FindFirstChild("PowerSwitch", true)
	return sw, sw and sw:FindFirstChild("Lever")
end

-- Throw the breaker: the handle swings from up (off) to down (on) around the box centre.
local function flipLever()
	local sw, handle = lever()
	if not handle then
		return
	end
	local hinge = sw:GetPivot() * CFrame.new(0, 0, -1.15)
	leverHome = leverHome or handle:GetPivot()
	task.spawn(function()
		for i = 1, 12 do
			handle:PivotTo(hinge * CFrame.Angles(-math.pi * i / 12, 0, 0) * hinge:Inverse() * leverHome)
			task.wait(1 / 30)
		end
	end)
end

local function zoneModel(n: number): Model?
	for _, m in level.Structure:GetChildren() do
		if m:GetAttribute("Zone") == n then
			return m
		end
	end
	return nil
end

function Unlocks.isOpen(n: number): boolean
	local m = zoneModel(n)
	return m ~= nil and m:GetAttribute("Open") == true
end

-- Door panels sink into the floor; debris gets thrown aside and fades.
local function clear(model: Model, kind: string)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanQuery = false
			local goal, info
			if kind == "Door" then
				goal = { CFrame = p.CFrame - Vector3.new(0, 9.8, 0) }
				info = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			else
				local fling = CFrame.new(rng:NextNumber(-4, 4), rng:NextNumber(1, 3), rng:NextNumber(-4, 4))
					* CFrame.Angles(rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1.5, 1.5))
				goal = { CFrame = p.CFrame * fling, Transparency = 1 }
				info = TweenInfo.new(rng:NextNumber(0.5, 0.9), Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			end
			TweenService:Create(p, info, goal):Play()
		end
	end
end

local function buy(player, buyable: BasePart, prompt: ProximityPrompt)
	local cost = prompt:GetAttribute("Cost") or 0
	local points = player:GetAttribute("Points") or 0
	if not Survivors.standing(player) or not prompt.Enabled or points < cost then
		return
	end
	player:SetAttribute("Points", points - cost)
	prompt.Enabled = false
	local kind = prompt:GetAttribute("Kind")
	if kind == "Power" then
		workspace:SetAttribute("Power", true)
		flipLever()
		return
	end
	clear(level.Structure[buyable:GetAttribute("Target")], kind)
	local zone = zoneModel(buyable:GetAttribute("Opens"))
	if zone then
		zone:SetAttribute("Open", true)
	end
end

-- New match: everything closed again except the Shop, power off.
-- Clearance drop: every buy costs mult × its price (1 = back to full).
function Unlocks.setSale(mult: number)
	for prompt, cost in baseCost do
		prompt:SetAttribute("Cost", math.floor(cost * mult / 10 + 0.5) * 10)
	end
	for prompt, cost in baseRefill do
		prompt:SetAttribute("Refill", math.floor(cost * mult / 10 + 0.5) * 10)
	end
end

function Unlocks.reset()
	for p, s in saved do
		p.CFrame, p.Transparency, p.CanCollide, p.CanQuery = s[1], s[2], s[3], s[4]
	end
	for _, m in level.Structure:GetChildren() do
		local zone = m:GetAttribute("Zone")
		if zone then
			m:SetAttribute("Open", zone == 1)
		end
	end
	for _, b in level.Buyables:GetChildren() do
		local prompt = b:FindFirstChildOfClass("ProximityPrompt")
		local kind = prompt and prompt:GetAttribute("Kind")
		if prompt and kind ~= "Box" and kind ~= "Perk" then
			prompt.Enabled = true
		end
	end
	workspace:SetAttribute("Power", false)
	local _, handle = lever()
	if handle and leverHome then
		handle:PivotTo(leverHome)
	end
end

function Unlocks.start()
	level = workspace.Map.Level1
	for _, b in level.Buyables:GetChildren() do
		local target = b:GetAttribute("Target") and level.Structure:FindFirstChild(b:GetAttribute("Target"))
		if target then
			for _, p in target:GetDescendants() do
				if p:IsA("BasePart") then
					saved[p] = { p.CFrame, p.Transparency, p.CanCollide, p.CanQuery }
				end
			end
		end
		local prompt = b:FindFirstChildOfClass("ProximityPrompt")
		if prompt and prompt:GetAttribute("Cost") then
			baseCost[prompt] = prompt:GetAttribute("Cost")
		end
		if prompt then
			prompt.Triggered:Connect(function(player)
				buy(player, b, prompt)
			end)
		end
	end
	-- wall buys (WallBuys service) take the Clearance discount too
	for _, prompt in level.WallBuys:GetDescendants() do
		if prompt:IsA("ProximityPrompt") then
			baseCost[prompt] = prompt:GetAttribute("Cost")
			baseRefill[prompt] = prompt:GetAttribute("Refill")
		end
	end
	Unlocks.reset()
end

return Unlocks
