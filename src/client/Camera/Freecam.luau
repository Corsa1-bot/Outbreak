-- Admin spectator camera for cinematic shots (user 2026-12-07: "move as a spectator and spawn mobs while ingame so i can
-- get some cinematic content"). Started from the admin menu's CAMERA tab or F3 (UI/Admin; admins only).
-- On: CamOverride (HUD, viewmodel, guns and FirstPerson stand aside), the body held still where it was (anchored on
-- this client, which owns it), the character's movement keys sunk; the camera flies free:
--   WASD move, E / Space up, Q / Ctrl down, Shift fast, wheel = fly speed, Z / X zoom (FOV), mouse = look,
--   R = level the roll, H = hide all UI, G = spawn the admin menu's picked mob at the crosshair.
-- Smooth (default on) eases movement and turning so a slow pan films cleanly.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local StarterGui = game:GetService("StarterGui")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer

local Freecam = {
	on = false,
	smooth = true,
	hideBody = true,
	uiHidden = false,
	speed = 16, -- studs/s
	fov = 70,
	changed = Instance.new("BindableEvent"), -- fires when on / smooth / hideBody / uiHidden change (the menu's toggles)
	onSpawnKey = nil :: (() -> ())?, -- set by UI/Admin: G spawns its picked mob
}

local SINK = {
	Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Space, Enum.KeyCode.LeftShift,
	Enum.KeyCode.LeftControl, Enum.KeyCode.Q, Enum.KeyCode.E, Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.R,
	Enum.KeyCode.G, Enum.KeyCode.H, Enum.KeyCode.C, Enum.KeyCode.F, Enum.KeyCode.One, Enum.KeyCode.Two,
	Enum.KeyCode.Three, Enum.KeyCode.Four,
}

local pos, vel = Vector3.zero, Vector3.zero
local yaw, pitch, roll = 0, 0, 0
local yawTo, pitchTo = 0, 0
local fovNow = 70
local anchored: BasePart? = nil
local hiddenGuis: { [ScreenGui]: boolean } = {}

local function menuOpen(): boolean
	return player:GetAttribute("InAdmin") == true
end

local function setBody(alpha: number)
	local c = player.Character
	for _, d in c and c:GetDescendants() or {} do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = alpha
		end
	end
end

-- H: every ScreenGui but the admin menu itself + the Roblox core UI, for clean frames
function Freecam.setUiHidden(v: boolean)
	if v == Freecam.uiHidden then
		return
	end
	Freecam.uiHidden = v
	local gui = player:FindFirstChildOfClass("PlayerGui")
	if v then
		for _, g in gui and gui:GetChildren() or {} do
			if g:IsA("ScreenGui") and g.Name ~= "AdminPanel" and g.Enabled then
				hiddenGuis[g] = true
				g.Enabled = false
			end
		end
	else
		for g in hiddenGuis do
			if g.Parent then
				g.Enabled = true
			end
		end
		table.clear(hiddenGuis)
	end
	pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.All, not v)
	Freecam.changed:Fire()
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local open = menuOpen()
	if not open then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		UserInputService.MouseIconEnabled = false
		local d = UserInputService:GetMouseDelta()
		local k = 0.0035 * (fovNow / 70) -- slower turning when zoomed in
		yawTo -= d.X * k
		pitchTo = math.clamp(pitchTo - d.Y * k, -1.5, 1.5)
	end
	local key = function(code)
		return not open and UserInputService:IsKeyDown(code)
	end
	local move = Vector3.new(
		(key(Enum.KeyCode.D) and 1 or 0) - (key(Enum.KeyCode.A) and 1 or 0),
		((key(Enum.KeyCode.E) or key(Enum.KeyCode.Space)) and 1 or 0) - ((key(Enum.KeyCode.Q) or key(Enum.KeyCode.LeftControl)) and 1 or 0),
		(key(Enum.KeyCode.S) and 1 or 0) - (key(Enum.KeyCode.W) and 1 or 0)
	)
	if key(Enum.KeyCode.Z) then
		Freecam.fov = math.max(10, Freecam.fov - 40 * dt)
	elseif key(Enum.KeyCode.X) then
		Freecam.fov = math.min(110, Freecam.fov + 40 * dt)
	end
	if key(Enum.KeyCode.R) then
		roll = 0
	end
	local speed = Freecam.speed * (key(Enum.KeyCode.LeftShift) and 3 or 1)
	local ease = Freecam.smooth and 1 - math.exp(-dt * 4) or 1
	local turn = Freecam.smooth and 1 - math.exp(-dt * 7) or 1
	yaw += (yawTo - yaw) * turn
	pitch += (pitchTo - pitch) * turn
	fovNow += (Freecam.fov - fovNow) * (Freecam.smooth and 1 - math.exp(-dt * 5) or 1)
	local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
	local want = move.Magnitude > 0 and rot:VectorToWorldSpace(move.Unit) * speed or Vector3.zero
	vel += (want - vel) * ease
	pos += vel * dt
	camera.FieldOfView = fovNow
	camera.CFrame = CFrame.new(pos) * rot * CFrame.Angles(0, 0, roll)
	if Freecam.hideBody then
		setBody(1)
	end
end

local function sink()
	return Enum.ContextActionResult.Sink
end

function Freecam.set(v: boolean)
	if v == Freecam.on then
		return
	end
	local camera = workspace.CurrentCamera
	if v then
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or player:GetAttribute("CamOverride") then
			return -- dead / another scripted camera (death screen, spawn cam, gunsmith) has it
		end
		Freecam.on = true
		local cf = camera.CFrame
		pos, vel = cf.Position, Vector3.zero
		local look = cf.LookVector
		yaw = math.atan2(-look.X, -look.Z)
		pitch = math.asin(math.clamp(look.Y, -1, 1))
		yawTo, pitchTo, roll = yaw, pitch, 0
		fovNow, Freecam.fov = camera.FieldOfView, camera.FieldOfView
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = true
		anchored = root
		player:SetAttribute("CamOverride", true)
		player:SetAttribute("InFreecam", true)
		ProximityPromptService.Enabled = false -- E (fly up) would trigger the prompt the body stands at (the Vault Cell)
		ContextActionService:BindActionAtPriority("AdminFreecam", sink, false, 3000, table.unpack(SINK))
		RunService:BindToRenderStep("AdminFreecam", 2000, step)
	else
		Freecam.on = false
		RunService:UnbindFromRenderStep("AdminFreecam")
		ContextActionService:UnbindAction("AdminFreecam")
		if anchored and anchored.Parent then
			anchored.Anchored = false
		end
		anchored = nil
		setBody(0)
		Freecam.setUiHidden(false)
		player:SetAttribute("InFreecam", nil)
		player:SetAttribute("CamOverride", nil)
		ProximityPromptService.Enabled = true
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
		UserInputService.MouseIconEnabled = true
	end
	Freecam.changed:Fire()
end

-- MOVE ME HERE: the (held) body to the floor under the camera, so the shot can continue in first person from there
function Freecam.bringBody()
	local root = anchored
	if not (Freecam.on and root and root.Parent) then
		return
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character, workspace:FindFirstChild("Zombies") }
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(pos, Vector3.new(0, -80, 0), params)
	local floor = hit and hit.Position or pos
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	local up = (hum and hum.HipHeight or 2) + root.Size.Y / 2
	root.CFrame = CFrame.new(floor + Vector3.new(0, up, 0)) * CFrame.Angles(0, yaw, 0)
end

-- the floor point under the crosshair (screen centre) and the camera's position: what SPAWN WHERE I LOOK sends
function Freecam.aim(): (Vector3?, Vector3)
	local camera = workspace.CurrentCamera
	local size = camera.ViewportSize
	local ray = camera:ViewportPointToRay(size.X / 2, size.Y / 2)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character, workspace:FindFirstChild("Zombies") }
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	return hit and hit.Position + hit.Normal * 1.5, ray.Origin
end

UserInputService.InputBegan:Connect(function(input, processed)
	if not Freecam.on or menuOpen() or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.H then
		Freecam.setUiHidden(not Freecam.uiHidden)
	elseif input.KeyCode == Enum.KeyCode.G and Freecam.onSpawnKey then
		Freecam.onSpawnKey()
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if Freecam.on and not menuOpen() and input.UserInputType == Enum.UserInputType.MouseWheel then
		Freecam.speed = math.clamp(Freecam.speed * (input.Position.Z > 0 and 1.25 or 0.8), 2, 200)
		Freecam.changed:Fire()
	end
end)

-- off on its own when the match ends or the body dies (the death screen takes the camera then)
workspace:GetAttributeChangedSignal("GameState"):Connect(function()
	if workspace:GetAttribute("GameState") ~= "Playing" then
		Freecam.set(false)
	end
end)
player.CharacterAdded:Connect(function(c)
	Freecam.set(false)
	local hum = c:WaitForChild("Humanoid", 10)
	if hum then
		hum.Died:Connect(function()
			Freecam.set(false)
		end)
	end
end)
if player.Character then
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Died:Connect(function()
			Freecam.set(false)
		end)
	end
end

return Freecam
