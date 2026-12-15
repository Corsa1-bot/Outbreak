-- Map 2 Lights-Out rounds, client side (server Services/LightsOut, Config/Asylum.LightsOut / Flashlight), and the
-- flashlight itself, which Last Stop also has until its power is on (World/Look darkens that map; nothing else here runs).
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
local Quality = require(script.Parent.Parent.FX.Quality)
local Notice = require(script.Parent.Parent.UI.Notice)
local Settings = require(script.Parent.Parent.Settings)

local player = Players.LocalPlayer

local LightsOut = {}
local dark = false
local killed = {} -- [Light] = true: lights we switched off
local saved = nil -- { Ambient, OutdoorAmbient, Brightness }
local beamOn = false
local beamPart, beam -- the cone from the eye
local poolPart, pool -- the bright spot where you aim
local real = false -- Realistic lighting is on (setReal)
local aim = RaycastParams.new()
aim.FilterType = Enum.RaycastFilterType.Exclude
aim.CollisionGroup = "Shot"
local level = 0 -- 0 off .. 1 on, eased
local unpowered = false -- Last Stop, in a match, power still off
local others = {} -- [Player] = SpotLight
local HUSH = 1 -- s of silence before a fresh lights-out
local pending = false

local function isDark(): boolean
	return workspace:GetAttribute("LightsOut") == true
end

local function noPower(): boolean
	local map = workspace:FindFirstChild("Map")
	local l = map and map:FindFirstChild("Level1")
	return l ~= nil and (l:GetAttribute("Map") or "LastStop") == "LastStop" and workspace:GetAttribute("Power") ~= true
		and workspace:GetAttribute("GameState") == "Playing" and not player:GetAttribute("InMenu")
end

-- the flashlight can be used now
local function allowed(): boolean
	return dark or unpowered or player:GetAttribute("FlashlightGear") == true
end

local function cfgBeam()
	return if player:GetAttribute("FlashlightGear") then Cfg.Flashlight.Gear else Cfg.Flashlight.Basic
end

-- Realistic lighting while a flashlight is what you see by, the place's own style (Soft) otherwise: the lit maps were all
-- tuned in Soft. Lighting attr RealLight tells Combat/ViewLight.
local ownStyle
local function setReal()
	local want = (dark or unpowered) and not Quality.low()
	if want == real then
		return
	end
	ownStyle = ownStyle or Lighting.LightingStyle
	local ok, err = pcall(function()
		Lighting.LightingStyle = want and Enum.LightingStyle.Realistic or ownStyle
	end)
	if not ok then
		warn("[LightsOut] lighting style", err)
		return
	end
	real = want
	Lighting:SetAttribute("RealLight", want or nil)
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
	-- (shadows only from the muzzle, setBeam: from the eye the viewmodel gun shadowed the whole pool, 2026-12-13)
	beam.Shadows = false
	beam.Enabled = false
	beam.Parent = beamPart
	poolPart = beamPart:Clone()
	poolPart.Name = "FlashlightPool"
	pool = poolPart:FindFirstChildOfClass("SpotLight")
	poolPart.Parent = workspace
	beamPart.Parent = workspace
	RunService:BindToRenderStep("Flashlight", Enum.RenderPriority.Camera.Value + 2, function(dt)
		local F, c = Cfg.Flashlight, cfgBeam()
		local want = beamOn and not player:GetAttribute("InMenu")
		if not want and level == 0 then
			return
		end
		level = math.clamp(level + (want and dt or -dt) / F.Fade, 0, 1)
		local k = level * level * (3 - 2 * level)
		if real then
			local gear = c.Brightness / F.Basic.Brightness
			beam.Brightness, pool.Brightness = F.Real.Wide.Brightness * gear * k, F.Real.Hot.Brightness * gear * k
		else
			beam.Brightness, pool.Brightness = c.Brightness * k, c.Brightness * F.Pool.Gain * k
		end
		beam.Enabled, pool.Enabled = level > 0, level > 0
		-- low and right of the eye, like a light on the gun, locked to the view
		local to = workspace.CurrentCamera.CFrame * CFrame.new(0.35, -0.3, -0.4)
		aim.FilterDescendantsInstances = { workspace.CurrentCamera, player.Character }
		if real then
			-- at the muzzle, so the gun itself is neither lit nor in the way; pulled back when a wall is that close
			local wall = workspace:Raycast(to.Position, to.LookVector * (F.Real.Out + 0.6), aim)
			beamPart.CFrame = to * CFrame.new(0, 0, -(wall and math.max(wall.Distance - 0.6, 0) or F.Real.Out))
			poolPart.CFrame = beamPart.CFrame
			return
		end
		beamPart.CFrame = to
		local far = c.Range * F.Pool.Far
		local hit = workspace:Raycast(to.Position, beamPart.CFrame.LookVector * far, aim)
		poolPart.CFrame = beamPart.CFrame * CFrame.new(0, 0, -math.max((hit and hit.Distance or far) - F.Pool.Back, 0))
	end)
end

local function setBeam(on: boolean)
	setReal()
	makeBeam()
	beamOn = on
	local c = cfgBeam()
	local R, P = Cfg.Flashlight.Real, Cfg.Flashlight.Pool
	beam.Shadows = real
	if real then
		local far = R.Range * c.Range / Cfg.Flashlight.Basic.Range
		beam.Range, beam.Angle, beam.Color = far, R.Wide.Angle, R.Color
		pool.Range, pool.Angle, pool.Color = far, R.Hot.Angle, R.Color
	else
		beam.Range, beam.Angle, beam.Color = c.Range, c.Angle, c.Color
		pool.Range, pool.Angle, pool.Color = P.Range, P.Angle, c.Color
	end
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
	setReal()
	if saved then
		TweenService:Create(Lighting, TweenInfo.new(fresh and 0.8 or 0), saved):Play()
		saved = nil
	end
	if not allowed() then
		setBeam(false)
	end
	if fresh then
		Sfx.play("BreakerClunk")
	end
end

-- teammates' beams: a head SpotLight while it's dark / the power is out
local function syncOthers()
	for p, l in others do
		if not (dark or unpowered) or not p.Parent or not l.Parent then
			l:Destroy()
			others[p] = nil
		end
	end
	if not (dark or unpowered) then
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
			end
			if dark or unpowered then
				syncOthers()
			end
		end
	end)
	-- Last Stop: on by itself when the match starts in the dark, off for good when the power comes on
	local function power()
		local want = noPower()
		if want == unpowered then
			return
		end
		unpowered = want
		setBeam(allowed())
		syncOthers()
		if want then
			task.delay(3, function()
				if unpowered then
					Notice.toast(("POWER IS OUT  -  FLASHLIGHT [%s]"):format(Settings.key("KeyFlashlight").Name), false)
				end
			end)
		end
	end
	for _, attr in { "Power", "GameState" } do
		workspace:GetAttributeChangedSignal(attr):Connect(power)
	end
	player:GetAttributeChangedSignal("InMenu"):Connect(power)
	power()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= Settings.key("KeyFlashlight") then
			return
		end
		if allowed() then
			setBeam(not beamOn)
			Sfx.play("HitTick")
		end
	end)
end

return LightsOut
