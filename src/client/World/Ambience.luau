-- Client ambience for Map 1 (sparse night, nothing loud or repetitive):
--   * beds (2D): crickets + low wind outside, a quiet room tone indoors (zones 1, 2, 4); cross-fade by zone
--   * rare one-shots from a random point around you (SPARSE): owl or crow every 40-90 s, a far dog / car
--     alarm / metal creak every few minutes, zombie groans while a game runs
--   * hums: parts/attachments tagged "Hum" with attr Sound, lit fluorescent fixtures (TUBES, auto) and
--     fires (Fire instances / tag "Fire" / emitters named *Fire* / FX_* parts with a light + emitters,
--     not flares or the siren) -> crackle; only within HUM_RANGE
--   * dust motes floating around the camera, fog patches on parts tagged "FogPatch" (distance-culled)
-- Blackwell (Map 2) swaps in its own set (BLACKWELL below): indoors/outdoors = under a roof rect (Look.inside, set by
-- World/Mist), an asylum air bed under the room tone, and asylum one-shots (far iron doors, chains, knocks in the walls,
-- a far scream while a game runs, loose shutters, the building settling), wind whistling through the broken panes
-- indoors and no crickets inside; anything that comes from inside the building plays muffled.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local Look = require(script.Parent.Look)
local Settings = require(script.Parent.Parent.Settings)

local HUM_RANGE = 45
local FOG_RANGE = 160
local INDOOR = { [1] = true, [2] = true, [4] = true }
-- { sounds (one picked), min gap, max gap, distance range, only while a game runs }
-- (6th field: also plays in the main menu, where the user wants a dark forest with no birds)
local SPARSE = {
	{ { "Owl", "Crow" }, 40, 90, { 35, 70 } },
	{ { "DogBark" }, 150, 300, { 80, 140 } },
	{ { "CarAlarm" }, 200, 400, { 90, 150 } },
	{ { "MetalCreak" }, 120, 240, { 18, 40 } },
	{ { "DistantGroan" }, 30, 60, { 30, 45 }, true },
	{ { "DistantGroan", "MetalCreak" }, 25, 55, { 40, 70 }, false, true },
}
-- Blackwell: { sounds, min gap, max gap, distance range, only while a game runs, menu, muffle ("always" = from inside
-- the building; "indoors" = only when you are) }. Sparse on purpose (user: no loud or repetitive): ~1 cue / 20-30 s.
local BLACKWELL = {
	{ { "Crow", "Owl" }, 50, 110, { 35, 70 }, false, false, "indoors" },
	{ { "AsylumShutter" }, 45, 100, { 25, 60 }, false, false, "always" }, -- a loose shutter / door in the wind
	{ { "AsylumSettle" }, 40, 90, { 12, 30 }, false, false, "always" }, -- the building settling
	{ { "AsylumSlam", "AsylumSlamFar" }, 70, 160, { 35, 80 }, false, false, "always" },
	{ { "AsylumChain" }, 100, 200, { 25, 55 }, false, false, "always" },
	{ { "AsylumKnock", "AsylumPipe" }, 60, 140, { 14, 32 }, false, false, "always" },
	{ { "AsylumCreak", "AsylumBang" }, 120, 240, { 20, 45 }, false, false, "always" },
	{ { "AsylumScream", "AsylumScreamM" }, 240, 480, { 90, 150 }, true, false, "always" },
	{ { "DistantGroan" }, 30, 60, { 30, 45 }, true },
	{ { "DistantGroan", "MetalCreak" }, 25, 55, { 40, 70 }, false, true },
}
local TUBES = { "^ShopTube", "^LaundryTube", "^WashStrip", "^GarageFill", "^Troffer", "^Storeroom" }

local Ambience = {}

local MOTES = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(214, 206, 188)),
	Size = NumberSequence.new(0.06),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.55),
		NumberSequenceKeypoint.new(0.7, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Lifetime = NumberRange.new(6, 10),
	Rate = 14,
	Speed = NumberRange.new(0.05, 0.25),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, 0.03, 0),
	RotSpeed = NumberRange.new(-20, 20),
	LightEmission = 0.2,
	LightInfluence = 1,
	Enabled = true,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})

local FOG = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(70, 84, 86)),
	Size = NumberSequence.new(10, 18),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4, 0.86),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Lifetime = NumberRange.new(12, 18),
	Rate = 0.5,
	Speed = NumberRange.new(0.2, 0.6),
	SpreadAngle = Vector2.new(180, 10),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-4, 4),
	LightInfluence = 1,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})

local hums = {} -- holder -> Sound or false
local humSound = {} -- holder -> sound name (auto-found holders)
local humLight = {} -- holder -> Light that must be lit for the hum to play
local fogs = {} -- part -> emitter

local function holderPos(inst)
	if inst:IsA("Attachment") then
		return inst.WorldPosition
	elseif inst:IsA("BasePart") then
		return inst.Position
	end
	return nil
end

local function addFog(part)
	if part:IsA("BasePart") and not fogs[part] then
		local e = FOG:Clone()
		e.Enabled = false
		e.Parent = part
		fogs[part] = e
	end
end

-- Lane A's FX_* holders: one with a light AND emitters is a fire (FX_semi, FX_wreck0 car fires),
-- unless it is a flare or the siren bar; emitters alone (FX_carF, FX_wreck0s) are just smoke
local function fireFX(holder)
	if not (holder and holder:IsA("BasePart") and holder.Name:match("^FX_")) then
		return false
	end
	local name = holder.Name:lower()
	if name:find("fire") then
		return true
	end
	return not name:find("flare") and not name:find("cruiser") and not holder:GetAttribute("Siren")
		and holder:FindFirstChildWhichIsA("Light") ~= nil and holder:FindFirstChildWhichIsA("ParticleEmitter") ~= nil
end

local function addFire(holder)
	if holder and (holder:IsA("BasePart") or holder:IsA("Attachment")) and hums[holder] == nil then
		hums[holder], humSound[holder] = false, "FireCrackle"
	end
end

-- fluorescent fixtures hum while lit; fires crackle
local function autoHum(d)
	if d:IsA("Light") then
		local holder = d.Parent
		for _, pattern in TUBES do
			if holder and holder.Name:match(pattern) and not hums[holder] then
				hums[holder], humSound[holder], humLight[holder] = false, "FluorescentHum", d
			end
		end
		if fireFX(holder) then
			addFire(holder)
		end
	elseif d:IsA("Fire") or (d:IsA("ParticleEmitter") and (d.Name:lower():find("fire") or fireFX(d.Parent))) then
		addFire(d.Parent)
	end
end

-- through a wall: the highs gone, a touch more body (deep / muffled)
local function muffle(sound)
	local eq = Instance.new("EqualizerSoundEffect")
	eq.HighGain, eq.MidGain, eq.LowGain = -24, -8, 2
	eq.Parent = sound
end

local function lit(light)
	return light == nil or (light.Enabled and light.Brightness > 0.1)
end

function Ambience.start()
	local bed = Sfx.loop("Crickets")
	local wind = Sfx.loop("WindLow")
	local room = Sfx.loop("RoomTone")
	local drone = Sfx.loop("MenuDrone")
	local droneVolume = drone and drone.Volume or 0
	local player = game:GetService("Players").LocalPlayer
	local bedVolume = bed and bed.Volume or 0
	local windVolume = wind and wind.Volume or 0
	local roomVolume = room and room.Volume or 0
	if room then
		room.Volume = 0
	end
	local air, airVolume -- Blackwell's indoor air bed (started once the map is known)
	local whistle, whistleVolume -- + wind whistling through the broken windows
	local crickets = 0.3 -- crickets heard indoors (Last Stop); Blackwell: none inside (user 2026-12-14)
	local sparse = SPARSE
	local mapKnown = false

	-- (the camera dust motes moved to World/Mist: the fallout ash layer replaces them)

	for _, inst in CollectionService:GetTagged("Hum") do
		hums[inst] = false
	end
	CollectionService:GetInstanceAddedSignal("Hum"):Connect(function(inst)
		hums[inst] = false
	end)
	for _, inst in CollectionService:GetTagged("Fire") do
		hums[inst], humSound[inst] = false, "FireCrackle"
	end
	local map = workspace:FindFirstChild("Map")
	if map then
		for _, d in map:GetDescendants() do
			autoHum(d)
		end
		map.DescendantAdded:Connect(autoHum)
	end
	CollectionService:GetInstanceRemovedSignal("Hum"):Connect(function(inst)
		if hums[inst] then
			hums[inst]:Destroy()
		end
		hums[inst] = nil
	end)
	for _, part in CollectionService:GetTagged("FogPatch") do
		addFog(part)
	end
	CollectionService:GetInstanceAddedSignal("FogPatch"):Connect(addFog)

	local nextAt = {}
	for i, slot in SPARSE do
		nextAt[i] = os.clock() + slot[2] * (0.3 + math.random() * 0.7)
	end
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 then
			return
		end
		acc = 0
		local cam = workspace.CurrentCamera.CFrame.Position

		if not mapKnown then
			local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
			if level then
				mapKnown = true
				if level:GetAttribute("Map") == "Blackwell" then
					sparse = BLACKWELL
					for i, slot in sparse do
						nextAt[i] = os.clock() + slot[2] * (0.3 + math.random() * 0.7)
					end
					air = Sfx.loop("AsylumAir")
					airVolume = air and air.Volume or 0
					if air then
						air.Volume = 0
					end
					whistle = Sfx.loop("AsylumWhistle")
					whistleVolume = whistle and whistle.Volume or 0
					if whistle then
						whistle.Volume = 0
					end
					crickets = 0
				end
			end
		end
		local menu = player:GetAttribute("InMenu")
		local inside
		if Look.inside ~= nil then
			inside = not menu and Look.inside
		else
			inside = not menu and INDOOR[Look.zone or 0]
		end
		if air then
			air.Volume += ((inside and airVolume or 0) - air.Volume) * 0.3
		end
		if whistle then
			whistle.Volume += ((inside and whistleVolume or 0) - whistle.Volume) * 0.3
		end
		if bed then -- the crickets read as birds: none in the menu
			bed.Volume += ((menu and 0 or inside and bedVolume * crickets or bedVolume) - bed.Volume) * 0.3
		end
		if wind then
			wind.Volume += ((menu and windVolume * 1.4 or inside and windVolume * 0.35 or windVolume) - wind.Volume) * 0.3
		end
		if room then
			room.Volume += ((inside and roomVolume or 0) - room.Volume) * 0.3
		end
		if drone then
			drone.Volume += ((menu and droneVolume or 0) - drone.Volume) * 0.3
		end

		for inst, sound in hums do
			local pos = holderPos(inst)
			local near = pos and (pos - cam).Magnitude < HUM_RANGE and lit(humLight[inst])
			if near and not sound then
				hums[inst] = Sfx.loop(inst:GetAttribute("Sound") or humSound[inst] or "FluorescentHum", inst) or false
			elseif not near and sound then
				sound:Destroy()
				hums[inst] = false
			end
		end

		for part, e in fogs do
			e.Enabled = Settings.get("Particles") and (part.Position - cam).Magnitude < FOG_RANGE
		end

		local now = os.clock()
		local playing = workspace:GetAttribute("GameState") == "Playing"
		for i, slot in sparse do
			if now > nextAt[i] then
				nextAt[i] = now + slot[2] + math.random() * (slot[3] - slot[2])
				local menu = player:GetAttribute("InMenu")
				if (menu and slot[6]) or (not menu and not slot[6] and (playing or not slot[5])) then
					local names, range = slot[1], slot[4]
					local a = math.random() * math.pi * 2
					local d = range[1] + math.random() * (range[2] - range[1])
					local sound = Sfx.play(names[math.random(#names)], cam + Vector3.new(math.cos(a) * d, 4, math.sin(a) * d))
					if sound and (slot[7] == "always" or (slot[7] == "indoors" and inside)) then
						muffle(sound)
					end
				end
			end
		end
	end)
end

return Ambience
