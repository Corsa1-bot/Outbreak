-- Zombies coming over a window sill / out of a floor hatch, drawn every frame from Modules/VaultPath (Zombie/VaultShow runs
-- the same curve on the server; its replicated steps would stutter). Attrs Vault<field>, VaultAt last.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local VaultPath = require(ReplicatedStorage.Shared.Modules.VaultPath)
local DustPuff = require(script.Parent.Parent.FX.DustPuff)

local Vaults = {}
local live = {} -- zombie -> { v, rig, root, at, thud }

local function watch(zombie: Instance)
	if not zombie:IsA("Model") then
		return
	end
	local rig
	task.defer(function()
		rig = VaultPath.rig(zombie)
	end)
	zombie:GetAttributeChangedSignal("VaultAt"):Connect(function()
		local root = zombie:FindFirstChild("HumanoidRootPart")
		local v = {}
		for _, key in { "Kind", "Frame", "Sill", "Stand", "From", "Reach", "Pace", "Mirror" } do
			v[key] = zombie:GetAttribute("Vault" .. key)
		end
		if root and rig and rig.Root and typeof(v.Frame) == "CFrame" and v.Kind then
			live[zombie] = { v = v, rig = rig, root = root, at = zombie:GetAttribute("VaultAt"), thud = VaultPath.thud(v) }
		end
	end)
end

function Vaults.start()
	local folder = workspace:WaitForChild("Zombies")
	for _, z in folder:GetChildren() do
		watch(z)
	end
	folder.ChildAdded:Connect(watch)
	-- a clip still fading (the last swing at the planks) would throw the hands off the sill: cleared after the animator ran
	RunService.PreSimulation:Connect(function()
		local now = workspace:GetServerTimeNow()
		for _, l in live do
			local a = math.clamp((now - l.at) / 0.14, 0, 1)
			for _, j in l.rig do
				j.motor.Transform = j.motor.Transform:Lerp(CFrame.identity, a)
			end
		end
	end)
	RunService.RenderStepped:Connect(function()
		if next(live) == nil then
			return
		end
		local now = workspace:GetServerTimeNow()
		for zombie, l in live do
			local t = now - l.at
			local hum = zombie:FindFirstChildOfClass("Humanoid")
			if not l.root.Parent or not hum or hum.Health <= 0 or zombie:GetAttribute("Crawler") or t > VaultPath.length(l.v) then
				if not zombie:GetAttribute("Crawler") then
					for _, j in l.rig do
						if j.motor.Parent then
							j.motor.C0 = j.c0
						end
					end
				end
				live[zombie] = nil
			elseif t >= 0 then
				local cf = VaultPath.root(l.v, t)
				l.root.CFrame = cf
				for name, c0 in VaultPath.joints(l.v, l.rig, t, cf) do
					local m = l.rig[name].motor
					if m.Parent then
						m.C0 = c0
					end
				end
				if l.thud and t >= l.thud then
					l.thud = nil
					DustPuff.at(Vector3.new(cf.X, l.v.Frame.Y + 0.1, cf.Z), Vector3.yAxis)
				end
			end
		end
	end)
end

return Vaults
