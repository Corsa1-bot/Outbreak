-- Reverb by space (user pick 2026-12-14): the world's sounds (SFX + Ambience groups; never UI, Music or our own Body)
-- ring like the place the camera is in. One ReverbSoundEffect per world group, its settings eased toward the space's
-- preset (no pops: wet level, decay and density glide over ~0.6 s).
--   Outdoor  open air: barely any tail
--   Room     corridors + small rooms: a tight, short slap
--   Hall     big rooms (Blackwell's main hall, chapel, theatre; Last Stop's big interiors): a long hall echo
--   Cave     underground (Blackwell's basement + Sub-Level B, Last Stop's bunker): a long boomy tail
-- The space is read every 0.4 s (never per frame): indoors = World/Mist's roof rects (Look.inside, Blackwell) or a
-- roof ray + walls on most sides (Last Stop); room size = the ceiling height + 8 flat rays at eye height.
-- SoundService attr ReverbSpace = the preset in use (Studio checks).
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Sfx = require(script.Parent.Sfx)
local Look = require(script.Parent.Parent.World.Look)

local PRESETS = {
	-- { DecayTime, Density, Diffusion, WetLevel dB, DryLevel dB }
	Outdoor = { 1.0, 0.4, 0.6, -34, 0 },
	Room = { 0.55, 1, 1, -15, 0 },
	Hall = { 2.3, 0.85, 0.85, -11, 0 },
	Cave = { 3.4, 1, 0.5, -8, -1 },
}
local EVERY = 0.4
local GLIDE = 0.6 -- seconds to (about) reach a new preset
local REACH = 60 -- flat ray length
local ROOF = 45 -- a roof within this is a roof (Last Stop)
local BUNKER_ZONE = 8 -- Last Stop's bunker (Look.TINT [8])
local OPEN_ZONES = { [0] = true, [3] = true, [7] = true } -- Last Stop: outside, the forecourt canopy, the drive-in
local UNDERGROUND = -5 -- Blackwell: below this is the basement / Sub-Level B (World/Mist STYLE.underground)

local player = Players.LocalPlayer
local Space = {}
Space.preset = "Outdoor"

local effects = {}
local now = table.clone(PRESETS.Outdoor)

local function classify(map: string, params: RaycastParams): string
	if player:GetAttribute("InMenu") then
		return "Outdoor"
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	if (map == "Blackwell" and cam.Y < UNDERGROUND) or (map ~= "Blackwell" and Look.zone == BUNKER_ZONE) then
		return "Cave"
	end
	local up = workspace:Raycast(cam, Vector3.new(0, ROOF, 0), params)
	local height = up and up.Distance or ROOF
	local sum, hits = 0, 0
	for i = 0, 7 do
		local a = i * math.pi / 4
		local hit = workspace:Raycast(cam, Vector3.new(math.cos(a), 0, math.sin(a)) * REACH, params)
		sum += hit and hit.Distance or REACH
		hits += hit and 1 or 0
	end
	local inside
	if Look.inside ~= nil then
		inside = Look.inside -- the same roof test the sound beds + dust use
	else
		-- Last Stop: a roof + walls on most sides, outside the open-air zones (Play 2026-12-14: the forecourt canopy's
		-- pumps and posts stopped 6 of 8 rays, so the zone decides there)
		inside = up ~= nil and hits >= 5 and not OPEN_ZONES[Look.zone or 0]
	end
	if not inside then
		return "Outdoor"
	end
	local mean = sum / 8
	-- Play 2026-12-14: main hall roof 42 / chapel 26 / rec hall mean 44 / ward mean 36 -> Hall; corridor 19, cell 15 -> Room
	if height >= 18 or mean >= 30 then
		return "Hall"
	end
	return "Room"
end

function Space.start()
	for _, name in { "SFX", "Ambience" } do
		local e = Instance.new("ReverbSoundEffect")
		e.Name = "Space"
		e.Priority = 10 -- first (higher runs first): the muffles (Concussion, LowHealth) then dull its tail too
		e.Parent = Sfx.groups[name]
		table.insert(effects, e)
	end
	local function apply()
		for _, e in effects do
			e.DecayTime, e.Density, e.Diffusion, e.WetLevel, e.DryLevel = now[1], now[2], now[3], now[4], now[5]
		end
	end
	apply()

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.RespectCanCollide = true -- zone boxes, light holders, glass-less frames: skip anything you walk through
	local map = "LastStop"
	task.spawn(function()
		local m = workspace:WaitForChild("Map")
		local level = m:WaitForChild("Level1")
		params.FilterDescendantsInstances = { m }
		map = level:GetAttribute("Map") or "LastStop"
	end)

	local acc, target = EVERY, PRESETS.Outdoor
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= EVERY then
			acc = 0
			if #params.FilterDescendantsInstances > 0 then
				local name = classify(map, params)
				if name ~= Space.preset then
					Space.preset = name
					SoundService:SetAttribute("ReverbSpace", name)
				end
				target = PRESETS[name]
			end
		end
		local moved = false
		local k = 1 - math.exp(-dt * 3 / GLIDE)
		for i = 1, 5 do
			local d = target[i] - now[i]
			if math.abs(d) > 0.005 then
				now[i] += d * k
				moved = true
			end
		end
		if moved then
			apply()
		end
	end)
end

return Space
