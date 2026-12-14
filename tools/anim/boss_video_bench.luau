-- Boss video bench (dawn-boss-anim): paste into execute_luau, datamodel Client, during a Play you started (TestLock held).
-- Builds a lit stage at y 3000, hides the HUD (player attr Showroom stops the menu camera), clones a boss's OWN model from
-- ReplicatedStorage.Models.Zombies and drives it with the live BossPose.driver. Then, one execute_luau each:
--   _G.BB.spawn("Patient", "PatientBoss", -26)   -- BossKind, model key, start x (walks +x)
--   _G.BB.timeline()                             -- walk 3.2 s, Smash, Slam (the server's leap arc)  ~10 s
--   _G.BB.extras()                               -- Roar, Hit x2, Charge -> run, Stun, Breach vault, Death (DeadAt)
--   _G.BB.hitcheck()                             -- per Map 2 boss: when the fists reach the floor vs the server's hits
--   _G.BB.stop()                                 -- removes everything, restores the HUD + camera
-- Wrap timeline / extras in video_capture is_start true / false. Set _G.BBKIND / BBKEY / BBX before pasting to change the
-- first boss.
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local BossPose = require(RS.Shared.Modules.BossPose)
if _G.BB and _G.BB.stop then
	_G.BB.stop()
end
local BB = {}
_G.BB = BB
local O = Vector3.new(0, 3000, 0)
local folder = Instance.new("Folder")
folder.Name = "BossAnimBenchC"
local function part(size, pos, color, mat)
	local p = Instance.new("Part")
	p.Anchored, p.Size, p.Position, p.Color = true, size, pos, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = folder
	return p
end
part(Vector3.new(160, 2, 70), O + Vector3.new(0, -1, 0), Color3.fromRGB(62, 64, 70), Enum.Material.Concrete)
part(Vector3.new(160, 60, 2), O + Vector3.new(0, 28, 30), Color3.fromRGB(120, 128, 140))
-- floor grid lines (read the feet sliding / planting)
for i = -16, 16 do
	local l = part(Vector3.new(0.15, 0.05, 70), O + Vector3.new(i * 5, 0.02, 0), Color3.fromRGB(90, 92, 100))
	l.CanCollide = false
end
for i = -5, 5 do
	local l = part(Vector3.new(160, 0.05, 0.15), O + Vector3.new(0, 0.02, i * 5), Color3.fromRGB(90, 92, 100))
	l.CanCollide = false
end
for i = -3, 3 do
	local a = part(Vector3.new(1, 1, 1), O + Vector3.new(i * 22, 22, -22), Color3.new())
	a.Transparency, a.CanCollide = 1, false
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Shadows = 60, 0.45, i == 0
	l.Parent = a
end
for _, x in { -60, -30, 0, 30, 60 } do
	local a = part(Vector3.new(1, 1, 1), O + Vector3.new(x, 12, -26), Color3.new())
	a.Transparency, a.CanCollide = 1, false
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color = 45, 0.25, Color3.fromRGB(255, 236, 210)
	l.Parent = a
end
Players.LocalPlayer:SetAttribute("Showroom", true)
folder.Parent = workspace
-- hide the HUD
local hidden = {}
for _, g in Players.LocalPlayer.PlayerGui:GetChildren() do
	if g:IsA("ScreenGui") and g.Enabled then
		g.Enabled = false
		table.insert(hidden, g)
	end
end
local conns = {}
local model, root, hum
function BB.spawn(kind, key, x)
	if model then
		model:Destroy()
	end
	model = RS.Models.Zombies[key]:Clone()
	local g = model:FindFirstChild("Gurney", true)
	if g then
		g:Destroy()
	end
	model:SetAttribute("BossKind", kind)
	model:SetAttribute("ModelKey", key)
	model:SetAttribute("Anim", "Move")
	model:SetAttribute("AnimAt", workspace:GetServerTimeNow())
	root = model:FindFirstChild("HumanoidRootPart")
	hum = model:FindFirstChildOfClass("Humanoid")
	local stand = hum.HipHeight + root.Size.Y / 2
	model:PivotTo(CFrame.new(O + Vector3.new(x, stand + 0.05, 0)) * CFrame.Angles(0, -math.pi / 2, 0))
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = false
		end
	end
	root.Anchored = false
	model.Parent = folder
	hum.WalkSpeed = 8
	hum.AutoRotate = false
	BB.stand, BB.model = stand, model
	local step = BossPose.driver(model)
	table.insert(conns, Run.RenderStepped:Connect(function(dt)
		if model and model.Parent then
			step(dt)
		end
	end))
	return stand
end
-- the camera: a 3/4 front view following the boss along X
BB.cam = { off = Vector3.new(14, 4, -26), look = Vector3.new(0, 4.5, 0), fov = 45 }
local camX = nil
game:GetService("RunService"):BindToRenderStep("BossBenchCam", 3000, function(dt)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = BB.cam.fov
	local x = root and root.Parent and root.Position.X or O.X
	camX = camX and camX + (x - camX) * math.min(1, dt * 3) or x
	local at = Vector3.new(camX, O.Y, O.Z) + BB.cam.look
	cam.CFrame = CFrame.lookAt(at + BB.cam.off, at)
end)
function BB.play(anim)
	model:SetAttribute("Anim", anim)
	model:SetAttribute("AnimAt", workspace:GetServerTimeNow())
end
-- the server's leap arc (Boss.leap): root anchored, lerp + 4 * apex * a * (1 - a)
function BB.leap(dx, apex, time)
	local from = root.CFrame
	local to = from + Vector3.new(dx, 0, 0)
	root.Anchored = true
	local t0 = os.clock()
	while true do
		local a = math.min(1, (os.clock() - t0) / time)
		root.CFrame = from:Lerp(to, a) + Vector3.new(0, 4 * apex * a * (1 - a), 0)
		if a >= 1 then
			break
		end
		Run.RenderStepped:Wait()
	end
	root.Anchored = false
end
-- walk, smash, leap (Slam: take-off 0.6, Air 0.85, lands 1.45, Length 2.35)
function BB.timeline(walk)
	walk = walk or 3.2
	BB.play("Move")
	local x0 = root.Position.X
	hum:MoveTo(root.Position + Vector3.new(hum.WalkSpeed * walk, 0, 0))
	task.wait(walk)
	hum:MoveTo(root.Position)
	task.wait(0.7)
	BB.play("Smash")
	task.wait(1.7 + 0.4)
	BB.play("Slam")
	task.wait(0.6)
	BB.leap(10, 5, 0.85)
	task.wait(2.35 - 1.45 + 0.6)
	BB.play("Move")
	return x0
end
-- the other clips: roar, two flinches, the charge wind-up into a short run, dazed, a vault, the fall
function BB.extras()
	BB.play("Roar")
	task.wait(2.4)
	BB.play("Hit")
	task.wait(0.55)
	BB.play("Hit")
	task.wait(0.9)
	BB.play("Charge")
	task.wait(0.9)
	BB.play("Move")
	model:SetAttribute("Running", true)
	hum.WalkSpeed = 24
	hum:MoveTo(root.Position + Vector3.new(24, 0, 0))
	task.wait(1.0)
	hum:MoveTo(root.Position)
	model:SetAttribute("Running", nil)
	BB.play("Stun")
	task.wait(2.0)
	BB.play("Breach")
	task.wait(0.2)
	BB.leap(7, 2.5, 0.55)
	task.wait(1.0)
	model:SetAttribute("DeadAt", workspace:GetServerTimeNow())
	task.wait(3.8)
end
-- the visual hit vs the server's: Smash fists reach the floor (0.5 over it) vs WindUp 0.85; Slam lands 1.45
function BB.hitcheck()
	local function low(m)
		local y = math.huge
		for _, n in { "LeftHand", "RightHand" } do
			local p = m:FindFirstChild(n, true)
			if p then
				local cf, s = p.CFrame, p.Size
				for _, sx in { -1, 1 } do
					for _, sy in { -1, 1 } do
						for _, sz in { -1, 1 } do
							y = math.min(y, (cf * Vector3.new(sx * s.X / 2, sy * s.Y / 2, sz * s.Z / 2)).Y)
						end
					end
				end
			end
		end
		return y - O.Y
	end
	local out = {}
	for _, k in { { "Orderly", "OrderlyBoss" }, { "HeadDoctor", "HeadDoctorBoss" }, { "Patient", "PatientBoss" }, { "Warden", "WardenBoss" } } do
		BB.spawn(k[1], k[2], -10)
		local m = BB.model
		task.wait(1.2)
		BB.play("Smash")
		local t0 = m:GetAttribute("AnimAt")
		local prev, tc, minY = nil, nil, math.huge
		while true do
			Run.RenderStepped:Wait()
			local t = workspace:GetServerTimeNow() - t0
			local y = low(m)
			minY = math.min(minY, y)
			if not tc and prev and y <= 0.5 and t > 0.6 then
				tc = prev[1] + (t - prev[1]) * (prev[2] - 0.5) / math.max(1e-3, prev[2] - y)
			end
			prev = { t, y }
			if t > 1.3 then
				break
			end
		end
		task.wait(0.4)
		BB.play("Slam")
		local t1 = m:GetAttribute("AnimAt")
		task.wait(0.6 - (workspace:GetServerTimeNow() - t1))
		BB.leap(0, 5, 0.85)
		local tl = workspace:GetServerTimeNow() - t1
		table.insert(out, string.format("%s smash fists on the floor %s (server 0.85), lowest %.2f | slam lands %.2f (server 1.45)",
			k[1], tc and string.format("%.2f", tc) or "never", minY, tl))
		task.wait(1)
	end
	return table.concat(out, "\n")
end
function BB.stop()
	for _, c in conns do
		c:Disconnect()
	end
	game:GetService("RunService"):UnbindFromRenderStep("BossBenchCam")
	folder:Destroy()
	for _, g in hidden do
		g.Enabled = true
	end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	Players.LocalPlayer:SetAttribute("Showroom", nil)
	_G.BB = nil
end
return BB.spawn(_G.BBKIND or "Orderly", _G.BBKEY or "OrderlyBoss", _G.BBX or -26)
