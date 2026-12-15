-- Zombie pounces drawn smooth (Zombie/Brain pounce, Modules/LeapPath): a stumble that turns into a low dive. The server
-- moves the anchored root along the shared curve; replicated CFrames arrive in steps, so every frame this places the root
-- on the same curve itself and poses the joints from the shared keyframes (C0 = the joint's rest x the key offset).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local LeapPath = require(ReplicatedStorage.Shared.Modules.LeapPath)
local VaultPath = require(ReplicatedStorage.Shared.Modules.VaultPath)

local Leaps = {}

local live = {} -- zombie -> { root, motors, rest, from, to, dir, apex, dive, air, at }

local function motorsOf(zombie: Model)
	local motors = {}
	for _, m in zombie:GetDescendants() do
		if m:IsA("Motor6D") and table.find(LeapPath.JOINTS, m.Name) then
			motors[m.Name] = m
		end
	end
	return motors
end

local function watch(zombie: Instance)
	if not zombie:IsA("Model") then
		return
	end
	local rest -- each joint's C0 at spawn (before any pose)
	task.defer(function()
		rest = VaultPath.rig(zombie) -- (joints can arrive after the model)
	end)
	zombie:GetAttributeChangedSignal("LeapAt"):Connect(function()
		local root = zombie:FindFirstChild("HumanoidRootPart")
		local from, to = zombie:GetAttribute("LeapFrom"), zombie:GetAttribute("LeapTo")
		if not root or not rest or typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
			return
		end
		local run = (to - from) * Vector3.new(1, 0, 1)
		live[zombie] = {
			root = root, motors = motorsOf(zombie), rest = rest, from = from, to = to,
			dir = run.Magnitude > 0.1 and run.Unit or root.CFrame.LookVector,
			apex = zombie:GetAttribute("LeapApex") or 1.6, post = zombie:GetAttribute("LeapPost") or 1,
			air = zombie:GetAttribute("LeapAir") or 0.45, at = zombie:GetAttribute("LeapAt"),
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
		for zombie, l in live do
			local t = now - l.at
			local length = LeapPath.length(l.air)
			local hum = zombie:FindFirstChildOfClass("Humanoid")
			if not l.root.Parent or not hum or hum.Health <= 0 or t > length + 0.1 then
				for name, m in l.motors do
					if m.Parent and l.rest[name] then
						m.C0 = l.rest[name].c0
					end
				end
				live[zombie] = nil
			elseif t >= 0 then
				t = math.min(t, length)
				l.root.CFrame = LeapPath.root(l.from, l.to, l.dir, l.apex, l.air, t, l.post)
				-- the keys take over from the walk over 0.2 s and hand back to it over the last 0.3 s
				local w = math.min(1, t / 0.2, (length - t) / 0.3)
				w = w * w * (3 - 2 * w)
				for name, offset in LeapPath.joints(l.air, t) do
					local m = l.motors[name]
					if m and m.Parent and l.rest[name] then
						m.C0 = l.rest[name].c0 * CFrame.identity:Lerp(offset, w)
					end
				end
			end
		end
	end)
end

return Leaps
