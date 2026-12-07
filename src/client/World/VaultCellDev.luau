-- Studio-only client hooks for the Vault Cell test bench (skill dawn-vaultcell-test; server side Services/DevBench).
--   workspace attr DevVaultCam = "front" | "wide" | "close" | "side" | "high": holds the camera at that preset
--     (Scriptable, BindToRenderStep 2000, the game camera can't grab it back); nil = back to the player's camera.
--   workspace attr DevVaultReport = true: writes one line to workspace attr VaultReport (then clears the request):
--     machine State, the bunker lamps within 22 studs (how many off their base), ClientFX descendant count, sounds
--     playing under ClientFX / the machine, live particles near it (sum Rate x Lifetime), visible beams, lights in
--     ClientFX that are on.
-- (DevVaultT, the effect timeline freeze, lives in World/VaultCell.)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Fx = require(script.Parent.Parent.FX.Fx)

local VaultCellDev = {}

-- machine space (front -Z, floor y 0): eye, look-at
local CAMS = {
	front = { Vector3.new(2.5, 5, -13.5), Vector3.new(0, 2.6, -1) },
	wide = { Vector3.new(-3.5, 8.5, -16), Vector3.new(0, 3, 0) }, -- the room is ~28 wide, ceiling 11, stairs at -22
	close = { Vector3.new(1.4, 3.8, -7.5), Vector3.new(0, 3, -1.5) },
	side = { Vector3.new(-11, 4.5, -7), Vector3.new(0, 3, -1) },
	high = { Vector3.new(0.5, 7.4, -12), Vector3.new(0, 0, -3) },
}

local function machine(): Model?
	local map = workspace:FindFirstChild("Map")
	local level = map and map:FindFirstChild("Level1")
	local s = level and level:FindFirstChild("Structure")
	local bunker = s and s:FindFirstChild("Bunker")
	return bunker and bunker:FindFirstChild("VaultCell") :: Model?
end

local bound = false
local function cam()
	local preset = CAMS[workspace:GetAttribute("DevVaultCam") or ""]
	local m = machine()
	local camera = workspace.CurrentCamera
	if bound then
		RunService:UnbindFromRenderStep("DevVaultCam")
		bound = false
	end
	local player = Players.LocalPlayer
	if not (preset and m) then
		player:SetAttribute("CamOverride", nil)
		camera.CameraType = Enum.CameraType.Custom
		return
	end
	player:SetAttribute("CamOverride", true)
	local at = m.WorldPivot
	local cf = CFrame.lookAt(at * preset[1], at * preset[2])
	RunService:BindToRenderStep("DevVaultCam", 2000, function()
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = cf
	end)
	bound = true
end

local function report()
	if workspace:GetAttribute("DevVaultReport") ~= true then
		return
	end
	workspace:SetAttribute("DevVaultReport", nil)
	local m = machine()
	if not m then
		workspace:SetAttribute("VaultReport", "no machine")
		return
	end
	local at = m.WorldPivot.Position
	local lamps, off = 0, 0
	local folder = m.Parent and m.Parent:FindFirstChild("Lights")
	for _, p in (folder and folder:GetChildren()) or {} do
		local l = p:FindFirstChildWhichIsA("Light")
		if l and p:IsA("BasePart") and (p.Position - at).Magnitude < 22 then
			lamps += 1
			local base = p.Name == "BunkerEmergency" and 0 or 0.8
			if math.abs(l.Brightness - base) > 0.02 then
				off += 1
			end
		end
	end
	local sounds, particles, beams, lights = {}, 0, 0, 0
	local function scan(root: Instance)
		for _, d in root:GetDescendants() do
			if d:IsA("Sound") and d.IsPlaying and d.Volume > 0 then
				table.insert(sounds, string.format("%s%s@%.2f", d.Name, d.Looped and "(loop)" or "", d.Volume))
			elseif d:IsA("ParticleEmitter") and d.Enabled and d.Rate > 0 then
				local holder = d.Parent
				local pos = holder and (holder:IsA("Attachment") and holder.WorldPosition or holder:IsA("BasePart") and holder.Position)
				if pos and (pos - at).Magnitude < 25 then
					particles += d.Rate * (d.Lifetime.Min + d.Lifetime.Max) / 2
				end
			elseif d:IsA("Beam") and d.Width0 + d.Width1 > 0.01 then
				local t = d.Transparency.Keypoints[1].Value
				if t < 0.98 then
					beams += 1
				end
			elseif d:IsA("Light") and d.Enabled and d.Brightness > 0.01 then
				local holder = d.Parent
				local pos = holder and (holder:IsA("Attachment") and holder.WorldPosition or holder:IsA("BasePart") and holder.Position)
				if pos and (pos - at).Magnitude < 25 then -- only the machine's room, not every ClientFX light in the map
					lights += 1
				end
			end
		end
	end
	scan(Fx.folder)
	scan(m)
	workspace:SetAttribute("VaultReport", string.format(
		"State=%s El=%s | lamps %d, %d off base | ClientFX %d | particles~%d beams %d lights %d | sounds: %s",
		tostring(m:GetAttribute("State")), tostring(m:GetAttribute("Element")), lamps, off, #Fx.folder:GetDescendants(),
		particles, beams, lights, #sounds > 0 and table.concat(sounds, ",") or "none"))
end

function VaultCellDev.start()
	if not RunService:IsStudio() then
		return
	end
	workspace:GetAttributeChangedSignal("DevVaultCam"):Connect(cam)
	workspace:GetAttributeChangedSignal("DevVaultReport"):Connect(report)
end

return VaultCellDev
