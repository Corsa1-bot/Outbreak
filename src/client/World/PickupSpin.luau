-- Boss-drop pickups (Map 2 key parts in Level1.KeyParts, Map 1 tower parts in Level1.TowerParts; server
-- Services/BossLoot): each turns slowly and bobs over its spot and hums (local only: the server never moves them).
-- PickupSpin.watch(folder) once per folder; one Heartbeat drives them all.
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Parent.FX.Sfx)

local PickupSpin = {}
local spinning = {} -- [model] = { base = CFrame, phase = number, hum = Sound? }
local stepping = false

local function add(m: Instance)
	if not m:IsA("Model") or spinning[m] then
		return
	end
	local root = m:WaitForChild("Root", 5)
	if not root or not m.Parent then
		return
	end
	spinning[m] = { base = m:GetPivot(), phase = math.random() * 6, hum = Sfx.loop("KeyHum", root) }
	m.AncestryChanged:Connect(function()
		if not m:IsDescendantOf(workspace) then
			local s = spinning[m]
			spinning[m] = nil
			if s and s.hum then
				s.hum:Destroy()
			end
		end
	end)
end

local function step()
	local cam = workspace.CurrentCamera
	local t = os.clock()
	for m, s in spinning do
		if not m.Parent then
			spinning[m] = nil
		elseif (s.base.Position - cam.CFrame.Position).Magnitude < 110 then
			local bob = math.sin(t * 1.6 + s.phase) * 0.18
			m:PivotTo(s.base * CFrame.new(0, bob, 0) * CFrame.Angles(0, t * 0.9 + s.phase, 0))
		end
	end
end

function PickupSpin.watch(folder: Instance)
	for _, m in folder:GetChildren() do
		task.spawn(add, m)
	end
	folder.ChildAdded:Connect(add)
	if not stepping then
		stepping = true
		RunService.Heartbeat:Connect(step)
	end
end

return PickupSpin
