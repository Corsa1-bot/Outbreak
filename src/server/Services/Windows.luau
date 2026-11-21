-- Boarded windows: zombies tear planks off, players hold E to nail them back for points.
-- UI reads window model attrs Planks / MaxPlanks; the prompt is Style Custom (lane B draws it).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Points = require(ReplicatedStorage.Shared.Config.Points)
local Config = require(ReplicatedStorage.Shared.Config.Windows)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Upgrades = require(script.Parent.Upgrades)

local MAX = Config.Planks
local rng = Random.new()

local Windows = {}
local byName = {}
local repaired = {}
local holding = {}

local function showPlank(plank: BasePart, on: boolean)
	local home = plank:GetAttribute("Home")
	if on then
		plank.CFrame = home * CFrame.new(0, 0, -2) * CFrame.Angles(0.5, 0, 0)
		plank.Transparency = 0
		TweenService:Create(plank, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = home }):Play()
	else
		local away = home
			* CFrame.new(rng:NextNumber(-1.5, 1.5), -2.5, -3.5)
			* CFrame.Angles(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-2, 2))
		TweenService:Create(plank, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			CFrame = away,
			Transparency = 1,
		}):Play()
	end
end

local function refresh(w)
	w.prompt.Enabled = w.count < MAX
	w.model:SetAttribute("Planks", w.count)
end

local function repair(player, w)
	if w.count >= MAX or not Survivors.standing(player) then
		return
	end
	w.count += 1
	showPlank(w.planks[w.count], true)
	refresh(w)
	local earned = repaired[player] or 0
	if earned < Points.RepairCap then
		local points = math.floor(Points.Repair * Upgrades.stat(player, "RepairPointsMult"))
		repaired[player] = earned + points
		Survivors.addPoints(player, points)
		Remotes.get("RepairPoints"):FireClient(player, { pos = w.planks[w.count]:GetAttribute("Home").Position, points = points })
	end
end

-- One plank on trigger, then one more every RepairTime while E stays down and you stay close.
local function startRepair(player, w)
	holding[player] = w
	repair(player, w)
	task.spawn(function()
		while true do
			task.wait(Config.RepairTime * Upgrades.stat(player, "RepairTimeMult"))
			local _, root = Survivors.standing(player)
			if holding[player] ~= w or w.count >= MAX or not root then
				break
			end
			if (root.Position - w.prompt.Parent.Position).Magnitude > w.prompt.MaxActivationDistance + 2 then
				break
			end
			repair(player, w)
		end
		if holding[player] == w then
			holding[player] = nil
		end
	end)
end

-- Pull one plank off. Returns false if the window is already open.
function Windows.tear(w): boolean
	if w.count <= 0 then
		return false
	end
	showPlank(w.planks[w.count], false)
	w.count -= 1
	refresh(w)
	return true
end

function Windows.get(name: string)
	return byName[name]
end

function Windows.reset()
	for _, w in byName do
		w.count = MAX
		w.climbing = false
		for _, plank in w.planks do
			plank.CFrame = plank:GetAttribute("Home")
			plank.Transparency = 0
		end
		refresh(w)
	end
end

-- Board Up drop: every window back to full.
function Windows.repairAll()
	for _, w in byName do
		while w.count < MAX do
			w.count += 1
			showPlank(w.planks[w.count], true)
		end
		refresh(w)
	end
end

function Windows.newRound()
	table.clear(repaired)
end

function Windows.start()
	for _, model in workspace.Map.Level1.Windows:GetChildren() do
		local planks = {}
		for i = 1, MAX do
			planks[i] = model.Planks["Plank" .. i]
			planks[i].CanQuery = false
			CollectionService:AddTag(planks[i], "Barricade") -- bullets pass through (contract)
		end
		local w = {
			name = model.Name,
			model = model,
			planks = planks,
			count = MAX,
			climbing = false,
			outside = model.Outside.CFrame,
			inside = model.Inside.CFrame,
			prompt = model.Repair.ProximityPrompt,
		}
		byName[model.Name] = w
		CollectionService:AddTag(model.Block, "Barricade")
		local prompt = w.prompt
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt.ActionText = "Repair"
		prompt.ObjectText = "Window"
		prompt.HoldDuration = Config.RepairTime
		model:SetAttribute("MaxPlanks", MAX)
		prompt.Triggered:Connect(function(player)
			startRepair(player, w)
		end)
		prompt.TriggerEnded:Connect(function(player)
			holding[player] = nil
		end)
		prompt.PromptButtonHoldEnded:Connect(function(player)
			if holding[player] == w then
				holding[player] = nil
			end
		end)
		refresh(w)
	end
end

return Windows
