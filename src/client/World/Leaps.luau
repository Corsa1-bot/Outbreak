-- Zombie pounces drawn smooth (Zombie/Brain pounce): the server moves the anchored root along a known arc and puts it in
-- attrs LeapFrom / LeapTo / LeapApex / LeapTime / LeapAt (server time). Replicated CFrames arrive in steps, so every frame
-- this places the root on the same arc itself; the arc ends where the server's does.
local RunService = game:GetService("RunService")

local Leaps = {}

local live = {} -- root -> { from, to, apex, time, at, dir }

local function watch(zombie: Instance)
	if not zombie:IsA("Model") then
		return
	end
	zombie:GetAttributeChangedSignal("LeapAt"):Connect(function()
		local root = zombie:FindFirstChild("HumanoidRootPart")
		local from, to = zombie:GetAttribute("LeapFrom"), zombie:GetAttribute("LeapTo")
		if not root or typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
			return
		end
		local run = (to - from) * Vector3.new(1, 0, 1)
		live[root] = {
			from = from, to = to, apex = zombie:GetAttribute("LeapApex") or 3, time = zombie:GetAttribute("LeapTime") or 0.5,
			at = zombie:GetAttribute("LeapAt"), dive = math.rad(zombie:GetAttribute("LeapDive") or 0), dir = run.Magnitude > 0.1 and run.Unit or root.CFrame.LookVector,
		}
	end)
end

function Leaps.start()
	local folder = workspace:WaitForChild("Zombies")
	for _, z in folder:GetChildren() do
		watch(z)
	end
	folder.ChildAdded:Connect(watch)
	RunService.RenderStepped:Connect(function()
		if next(live) == nil then
			return
		end
		local now = workspace:GetServerTimeNow()
		for root, l in live do
			local a = (now - l.at) / l.time
			if not root.Parent or a > 1.15 then
				live[root] = nil
			elseif a >= 0 then
				a = math.min(a, 1)
				local pos = l.from:Lerp(l.to, a) + Vector3.new(0, 4 * l.apex * a * (1 - a), 0)
				root.CFrame = CFrame.lookAt(pos, pos + l.dir) * CFrame.Angles(-l.dive * math.sin(math.pi * a), 0, 0)
			end
		end
	end)
end

return Leaps
