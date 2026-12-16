-- Boarded windows: zombies tear planks off, players hold E to nail them back for points.
-- UI reads window model attrs Planks / MaxPlanks; the prompt is Style Custom (lane B draws it).
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Points = require(ReplicatedStorage.Shared.Config.Points)
local Config = require(ReplicatedStorage.Shared.Config.Windows)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Daily = require(script.Parent.Daily)
local Upgrades = require(script.Parent.Upgrades)
local DevPrompt = require(script.Parent.DevPrompt)

local MAX = Config.Planks
local rng = Random.new()

local Windows = {}
local byName = {}
local repaired = {}
local holding = {}

-- one tween per plank at a time: a plank nailed back while it was still flying off kept fading out (counted, but invisible)
local moving = {} -- [plank] = Tween
local function still(plank: BasePart)
	if moving[plank] then
		moving[plank]:Cancel()
		moving[plank] = nil
	end
end

local function showPlank(plank: BasePart, on: boolean)
	local home = plank:GetAttribute("Home")
	still(plank)
	local info, goal
	if on then
		plank.CFrame = home * CFrame.new(0, 0, -2) * CFrame.Angles(0.5, 0, 0)
		plank.Transparency = 0
		info, goal = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = home }
	else
		local away = home
			* CFrame.new(rng:NextNumber(-1.5, 1.5), -2.5, -3.5)
			* CFrame.Angles(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-2, 2))
		info, goal = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = away, Transparency = 1 }
	end
	moving[plank] = TweenService:Create(plank, info, goal)
	moving[plank]:Play()
end

-- Plank sounds play on every client at the plank (client World/BarrierSounds, Config.Sounds Barrier*):
-- on = nailed back, off = torn off by a zombie
local function plankSound(w, plank: BasePart, on: boolean)
	Remotes.get("Plank"):FireAllClients({ pos = plank:GetAttribute("Home").Position, on = on, window = w.name })
end

local function refresh(w)
	w.prompt.Enabled = w.count < MAX and not w.sealed and not w.blocked
	w.model:SetAttribute("Planks", w.count)
end

local function repair(player, w)
	if w.sealed or w.count >= MAX or not Survivors.standing(player) then
		return
	end
	if w.climbing and os.clock() - (w.climbStarted or 0) < 4 then
		return -- no boards nailed through a zombie halfway over the sill
	end
	if w.blocked then
		return -- a zombie is tearing at it (user 2026-12-16: no spamming E while it breaks it): kill it first
	end
	w.count += 1
	showPlank(w.planks[w.count], true)
	refresh(w)
	plankSound(w, w.planks[w.count], true)
	Daily.add(player, "Repair", 1)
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

-- A zombie is at this window tearing planks: repair is locked (prompt hidden) until none has torn at it for
-- TEAR_HOLD s. Brain calls it every tick in its Tear state, the boss breach once.
local TEAR_HOLD = 0.6
local blocked = {}
function Windows.tearing(w)
	w.tearAt = os.clock()
	if not w.blocked then
		w.blocked = true
		blocked[w] = true
		refresh(w)
	end
end

task.spawn(function()
	while true do
		task.wait(0.15)
		for w in blocked do
			if os.clock() - (w.tearAt or 0) > TEAR_HOLD then
				w.blocked, blocked[w] = false, nil
				refresh(w)
			end
		end
	end
end)

-- Pull one plank off. Returns false if the window is already open.
function Windows.tear(w): boolean
	if w.count <= 0 or w.sealed then
		return false
	end
	showPlank(w.planks[w.count], false)
	plankSound(w, w.planks[w.count], false)
	w.count -= 1
	refresh(w)
	return true
end

function Windows.get(name: string)
	return byName[name]
end

-- Sheet a window over for good: two bolted metal sheets slam onto its inside. Bullets stop at them (no Barricade tag).
local SHEETS = { { 1.75, Color3.fromRGB(88, 92, 96), 2 }, { -1.55, Color3.fromRGB(104, 100, 94), -3 } }
function Windows.seal(name: string)
	local w = byName[name]
	if not w or w.sealed then
		return
	end
	w.sealed = true
	refresh(w)
	local block = w.model.Block
	local into = (w.inside.Position - w.outside.Position) * Vector3.new(1, 0, 1)
	local face = CFrame.lookAt(block.Position + into.Unit * 0.75, block.Position + into)
	local sheets = Instance.new("Model")
	sheets.Name = "Sheets"
	for i, s in SHEETS do
		local sheet = Instance.new("Part")
		sheet.Name = "Sheet"
		sheet.Anchored, sheet.CanTouch = true, false
		sheet.Size = Vector3.new(7, 3.5, 0.16)
		sheet.Material, sheet.Color = Enum.Material.CorrodedMetal, s[2]
		local home = face * CFrame.new(0, s[1], -i * 0.12) * CFrame.Angles(0, 0, math.rad(s[3]))
		sheet.CFrame = home * CFrame.new(0, 0, -1.6) * CFrame.Angles(math.rad(-25), 0, 0)
		sheet.Parent = sheets
		for _, x in { -3.1, 0, 3.1 } do
			for _, y in { -1.4, 1.4 } do
				local bolt = Instance.new("Part")
				bolt.Shape = Enum.PartType.Cylinder
				bolt.Size = Vector3.new(0.14, 0.26, 0.26)
				bolt.Color, bolt.Material = Color3.fromRGB(58, 58, 60), Enum.Material.SmoothPlastic
				bolt.CanCollide, bolt.CanQuery, bolt.CanTouch, bolt.Massless = false, false, false, true
				bolt.CFrame = sheet.CFrame * CFrame.new(x, y, -0.1) * CFrame.Angles(0, math.rad(90), 0)
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = sheet, bolt
				weld.Parent = bolt
				bolt.Parent = sheets
			end
		end
		TweenService:Create(sheet, TweenInfo.new(0.3 + i * 0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = home }):Play()
	end
	sheets.Parent = w.model
	w.model:SetAttribute("Sealed", true)
end

function Windows.reset()
	for _, w in byName do
		w.sealed = false
		w.model:SetAttribute("Sealed", nil)
		local sheets = w.model:FindFirstChild("Sheets")
		if sheets then
			sheets:Destroy()
		end
		w.count = MAX
		w.climbing = false
		for _, plank in w.planks do
			still(plank)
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
		-- Studio: workspace DevPrompt = "<window name>" nails one plank back on for the first player (if one is off)
		DevPrompt.register(prompt, function(player)
			repair(player, w)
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
