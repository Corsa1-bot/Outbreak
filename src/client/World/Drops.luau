-- Drops on the ground (workspace.Drops, placed by the server): spin + bob locally, blink before they vanish.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Drops)

local SPIN = 1.4 -- rad/s
local BOB = 0.25 -- studs
local FAR = 150 -- don't animate past this

local Drops = {}
local live = {} -- [model] = { home, phase, parts }

local function add(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			table.insert(parts, d)
		end
	end
	live[model] = { home = model:GetPivot(), phase = math.random() * math.pi * 2, parts = parts, hidden = false }
end

local function setHidden(d, hidden: boolean)
	if d.hidden == hidden then
		return
	end
	d.hidden = hidden
	for _, p in d.parts do
		p.LocalTransparencyModifier = hidden and 1 or 0
	end
end

function Drops.start()
	local folder = workspace:WaitForChild("Drops")
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(function(m)
		live[m] = nil
	end)
	for _, m in folder:GetChildren() do
		add(m)
	end
	RunService.RenderStepped:Connect(function()
		if not next(live) then
			return
		end
		local t = os.clock()
		local cam = workspace.CurrentCamera.CFrame.Position
		local now = workspace:GetServerTimeNow()
		for model, d in live do
			if (d.home.Position - cam).Magnitude < FAR then
				local y = math.sin(t * 2 + d.phase) * BOB
				model:PivotTo(d.home * CFrame.new(0, y, 0) * CFrame.Angles(0, t * SPIN + d.phase, 0))
				local left = (model:GetAttribute("Expires") or math.huge) - now
				-- blink faster as it runs out
				local rate = left < 2 and 8 or 4
				setHidden(d, left < Config.BlinkAt and (left * rate) % 1 < 0.3)
			end
		end
	end)
end

return Drops
