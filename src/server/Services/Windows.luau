-- Boarded windows: zombies tear planks off, players hold E to nail them back for points.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Points = require(ReplicatedStorage.Shared.Config.Points)
local Survivors = require(script.Parent.Survivors)

local MAX = 6
local rng = Random.new()

local Windows = {}
local byName = {}
local repaired = {}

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
	if w.count >= MAX or not Survivors.body(player) then
		return
	end
	w.count += 1
	showPlank(w.planks[w.count], true)
	refresh(w)
	local earned = repaired[player] or 0
	if earned < Points.RepairCap then
		repaired[player] = earned + Points.Repair
		Survivors.addPoints(player, Points.Repair)
	end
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

function Windows.newRound()
	table.clear(repaired)
end

function Windows.start()
	for _, model in workspace.Map.StarterRoom.Windows:GetChildren() do
		local planks = {}
		for i = 1, MAX do
			planks[i] = model.Planks["Plank" .. i]
			planks[i].CanQuery = false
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
		w.prompt.Triggered:Connect(function(player)
			repair(player, w)
		end)
		refresh(w)
	end
end

return Windows
