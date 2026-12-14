-- Map 2 Lights-Out rounds, client side (server Services/LightsOut, Config/Asylum.LightsOut / Flashlight).
--   workspace attr LightsOut: the map's lights die one by one over Fade s (a stutter, then off: Light.Enabled = false,
--     which World/Power + World/Flicker never touch while it lasts), the ambient sinks near black, a breaker clunk.
--     Zombie eyes keep glowing. Off again: the lights we switched off come back (World/Power still owns brightness).
--   The flashlight: a SpotLight that follows the camera (on its own part in workspace, like Combat/ViewLight), on by
--     itself when the lights go, toggled with KeyFlashlight (L). Player attr FlashlightGear (the Gunsmith flashlight
--     attachment, when it exists) = the stronger Gear beam, and the key works on any round. Teammates' beams: a
--     SpotLight on their head while it is dark.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Cfg = require(ReplicatedStorage.Shared.Config.Asylum)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Notice = require(script.Parent.Parent.UI.Notice)
local Settings = require(script.Parent.Parent.Settings)

local player = Players.LocalPlayer

local LightsOut = {}
local dark = false
local killed = {} -- [Light] = true: lights we switched off
local saved = nil -- { Ambient, OutdoorAmbient, Brightness }
local beamOn = false
local beamPart, beam
local others = {} -- [Player] = SpotLight
local HUSH = 1 -- s of silence before a fresh lights-out
local pending = false

local function isDark(): boolean
	return workspace:GetAttribute("LightsOut") == true
end

local function cfgBeam()
	return if player:GetAttribute("FlashlightGear") then Cfg.Flashlight.Gear else Cfg.Flashlight.Basic
end

local function makeBeam()
	if beamPart then
		return
	end
	beamPart = Instance.new("Part")
	beamPart.Name = "Flashlight"
	beamPart.Anchored, beamPart.CanCollide, beamPart.CanQuery, beamPart.CanTouch, beamPart.CastShadow = true, false, false, false, false
	beamPart.Transparency = 1
	beamPart.Size = Vector3.one * 0.1
	beam = Instance.new("SpotLight")
	beam.Face = Enum.NormalId.Front
	-- no shadows: the beam starts inside the viewmodel gun, which shadowed the whole pool (2026-12-13 Play capture)
	beam.Shadows = false
	beam.Enabled = false
	beam.Parent = beamPart
	beamPart.Parent = workspace
	RunService:BindToRenderStep("Flashlight", Enum.RenderPriority.Camera.Value + 2, function()
		if beam.Enabled then
			-- low and right of the eye, like a light on the gun: the pool sits under the crosshair
			beamPart.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(0.35, -0.3, -0.4)
		end
	end)
end

local function setBeam(on: boolean)
	makeBeam()
	beamOn = on
	local c = cfgBeam()
	beam.Brightness, beam.Range, beam.Angle, beam.Color = c.Brightness, c.Range, c.Angle, c.Color
	beam.Enabled = on and not player:GetAttribute("InMenu")
end

-- map lights only: the items' own faint glows (Level1.Pickups: files, syringes, defibs) stay findable in the dark
local function mapLight(d: Instance): boolean
	return d:IsA("Light") and not d:FindFirstAncestor("Pickups")
end

local function lightsIn(root: Instance)
	local out = {}
	for _, d in root:GetDescendants() do
		if mapLight(d) then
			table.insert(out, d)
		end
	end
	return out
end

local function kill(light: Light, delay: number)
	if not light.Enabled or killed[light] then
		return
	end
	killed[light] = true
	task.delay(delay, function()
		if not dark or not killed[light] then
			return
		end
		-- a last stutter, then gone
		for _ = 1, math.random(1, 2) do
			light.Enabled = false
			task.wait(0.04 + math.random() * 0.06)
			light.Enabled = true
			task.wait(0.03 + math.random() * 0.05)
		end
		if dark then
			light.Enabled = false
		end
	end)
end

local function goDark(fresh: boolean)
	dark = true
	local map = workspace:FindFirstChild("Map")
	for _, light in map and lightsIn(map) or {} do
		kill(light, fresh and math.random() * Cfg.LightsOut.Fade or 0)
	end
	saved = saved or { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness }
	local a = Cfg.LightsOut.Ambient
	TweenService:Create(Lighting, TweenInfo.new(fresh and Cfg.LightsOut.Fade or 0), { Ambient = a, OutdoorAmbient = a, Brightness = saved.Brightness * 0.25 }):Play()
	if fresh then
		Sfx.play("BreakerClunk")
		task.delay(0.15, Sfx.play, "PowerSparks")
	end
	task.delay(fresh and Cfg.LightsOut.Fade * 0.6 or 0, function()
		if dark then
			setBeam(true)
			if not player:GetAttribute("InMenu") then
				local key = Settings.key("KeyFlashlight").Name
				Notice.toast(("LIGHTS OUT  -  FLASHLIGHT [%s]"):format(key), false)
			end
		end
	end)
end

local function goLight(fresh: boolean)
	dark = false
	for light in killed do
		if light.Parent then
			light.Enabled = true
		end
	end
	table.clear(killed)
	if saved then
		TweenService:Create(Lighting, TweenInfo.new(fresh and 0.8 or 0), saved):Play()
		saved = nil
	end
	if not player:GetAttribute("FlashlightGear") then
		setBeam(false)
	end
	if fresh then
		Sfx.play("BreakerClunk")
	end
end

-- teammates' beams: a head SpotLight while it's dark
local function syncOthers()
	for p, l in others do
		if not dark or not p.Parent or not l.Parent then
			l:Destroy()
			others[p] = nil
		end
	end
	if not dark then
		return
	end
	for _, p in Players:GetPlayers() do
		local head = p ~= player and p.Character and p.Character:FindFirstChild("Head")
		if head and not others[p] then
			local c = Cfg.Flashlight.Basic
			local l = Instance.new("SpotLight")
			l.Name = "TeamFlashlight"
			l.Face = Enum.NormalId.Front
			l.Brightness, l.Range, l.Angle, l.Color, l.Shadows = c.Brightness * 0.8, c.Range * 0.8, c.Angle, c.Color, false
			l.Parent = head
			others[p] = l
		end
	end
end

function LightsOut.start()
	local function changed()
		local want = isDark()
		if want == dark then
			return
		end
		local at = workspace:GetAttribute("LightsOutAt")
		local fresh = type(at) == "number" and workspace:GetServerTimeNow() - at < 3
		if want and fresh then
			-- the world holds its breath first (user pick 2026-12-14): HUSH s of quiet, then the breaker clunk and the
			-- lights die (only the look waits: the server's dark round runs from LightsOutAt)
			if pending then
				return
			end
			pending = true
			Sfx.hush(HUSH)
			task.delay(HUSH, function()
				pending = false
				if isDark() and not dark then
					goDark(true)
					syncOthers()
				end
			end)
			return
		elseif want then
			goDark(fresh)
		else
			goLight(fresh)
		end
		syncOthers()
	end
	workspace:GetAttributeChangedSignal("LightsOut"):Connect(changed)
	changed()
	-- lights streaming in (or a Power cascade striking one on) while it is dark go straight off
	local map = workspace:FindFirstChild("Map")
	if map then
		map.DescendantAdded:Connect(function(d)
			if dark and mapLight(d) then
				task.defer(kill, d, 0)
			end
		end)
	end
	-- Power's strike / cascade sets Enabled = true on its lights: keep them dark
	task.spawn(function()
		while true do
			task.wait(0.5)
			if dark then
				for light in killed do
					if light.Parent and light.Enabled then
						light.Enabled = false
					end
				end
				syncOthers()
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= Settings.key("KeyFlashlight") then
			return
		end
		if dark or player:GetAttribute("FlashlightGear") then
			setBeam(not beamOn)
			Sfx.play("HitTick")
		end
	end)
	player:GetAttributeChangedSignal("InMenu"):Connect(function()
		if beam then
			setBeam(beamOn)
		end
	end)
end

return LightsOut
