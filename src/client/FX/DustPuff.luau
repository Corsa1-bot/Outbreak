-- Dust kicked up by events (user pick 2026-12-14): a board torn off a window, a bought door / debris pile opening, a
-- zombie bursting out of a vent, a boss slam shaking the room. Built from World/Mist's dust (#620: the soft fbm puff
-- texture through a random Grid2x2 frame, never the 4-dot atlas): a soft cloud rolling out + fine specks hanging on,
-- and for a slam, plaster sifting off the ceiling above. Warm grey on Blackwell, darker ash-dirt on Last Stop.
-- Pooled bursts (Fx.burst: Quality-scaled counts), off with the Particles setting, nothing past FAR studs.
local Fx = require(script.Parent.Fx)
local Settings = require(script.Parent.Parent.Settings)

local MIST = "rbxassetid://80766095500800" -- World/Mist TEX.mist
local FAR = 90
local COLOURS = {
	Blackwell = { cloud = Color3.fromRGB(176, 168, 152), speck = Color3.fromRGB(214, 204, 184) }, -- plaster dust
	LastStop = { cloud = Color3.fromRGB(104, 98, 90), speck = Color3.fromRGB(150, 144, 134) }, -- ash + dirt
}

local function seq(...)
	local k = { ... }
	local out = {}
	for i = 1, #k, 2 do
		table.insert(out, NumberSequenceKeypoint.new(k[i], k[i + 1]))
	end
	return NumberSequence.new(out)
end

local function flip(e)
	e.Texture = MIST
	e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
	e.FlipbookMode = Enum.ParticleFlipbookMode.Random
	return e
end

-- one template set per size (Fx.burst pools per template); built on first use
local SIZES = { small = 0.85, medium = 1.3, large = 2.2 }
local sets = {}

local function build(scale: number, colours)
	return {
		cloud = flip(Fx.emitter({
			Color = ColorSequence.new(colours.cloud),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9 * scale, 0.3 * scale), NumberSequenceKeypoint.new(1, 3.6 * scale, 0.8 * scale) }),
			-- (Play 2026-12-14: 0.5 -> 0.7 at LightInfluence 0.6 vanished in a dim ward: denser + a touch of its own light)
			Transparency = seq(0, 0.3, 0.4, 0.6, 1, 1),
			Lifetime = NumberRange.new(1.4, 2.6),
			Speed = NumberRange.new(2.5 * scale, 6 * scale),
			SpreadAngle = Vector2.new(70, 70),
			Drag = 2.4,
			Acceleration = Vector3.new(0, -0.3, 0), -- it settles
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-20, 20),
			LightEmission = 0.08,
			LightInfluence = 0.45,
		})),
		speck = flip(Fx.emitter({
			Color = ColorSequence.new(colours.speck),
			Size = NumberSequence.new(0.09, 0.04),
			Transparency = seq(0, 0.3, 0.7, 0.45, 1, 1),
			Lifetime = NumberRange.new(2.5, 4.5),
			Speed = NumberRange.new(1, 4 * scale),
			SpreadAngle = Vector2.new(80, 80),
			Drag = 1.5,
			Acceleration = Vector3.new(0, -0.5, 0),
			RotSpeed = NumberRange.new(-20, 20),
			LightEmission = 0.15,
			LightInfluence = 0.7,
		})),
	}
end

local function sift(colours)
	return {
		fall = flip(Fx.emitter({
			Color = ColorSequence.new(colours.speck),
			Size = NumberSequence.new(0.1, 0.04),
			Transparency = seq(0, 0.15, 0.8, 0.35, 1, 1),
			Lifetime = NumberRange.new(1.4, 2.4),
			Speed = NumberRange.new(0.5, 2.5),
			SpreadAngle = Vector2.new(25, 25),
			Acceleration = Vector3.new(0, -6, 0),
			Drag = 1.2,
			LightEmission = 0.2,
			LightInfluence = 0.7,
		})),
		cloud = flip(Fx.emitter({
			Color = ColorSequence.new(colours.cloud),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2, 0.4), NumberSequenceKeypoint.new(1, 4.5, 1) }),
			Transparency = seq(0, 0.7, 0.3, 0.8, 1, 1),
			Lifetime = NumberRange.new(2.5, 4),
			Speed = NumberRange.new(0.5, 1.5),
			SpreadAngle = Vector2.new(70, 70),
			Acceleration = Vector3.new(0, -0.6, 0),
			Drag = 0.8,
			Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-8, 8),
			LightEmission = 0,
			LightInfluence = 0.6,
		})),
	}
end

local DustPuff = {}

local function mapName(): string
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	return level and level:GetAttribute("Map") == "Blackwell" and "Blackwell" or "LastStop"
end

local function allowed(pos: Vector3): boolean
	local cam = workspace.CurrentCamera
	return Settings.get("Particles") ~= false and cam ~= nil and (cam.CFrame.Position - pos).Magnitude < FAR
end

-- the way into the room from a spot in a wall (a window board): toward the camera, flat, tipped up a little; the puff
-- starts a stud out so it isn't born inside the boards
function DustPuff.inward(pos: Vector3): (Vector3, Vector3)
	local cam = workspace.CurrentCamera
	local d = cam and (cam.CFrame.Position - pos) * Vector3.new(1, 0, 1) or Vector3.zero
	if d.Magnitude < 0.1 then
		return pos, Vector3.yAxis
	end
	d = d.Unit
	return pos + d, (d + Vector3.new(0, 0.5, 0)).Unit
end

-- size: "small" (a board), "medium" (a door, a vent), "large" (a debris pile, a boss slam)
function DustPuff.at(pos: Vector3, normal: Vector3?, size: string?)
	if not allowed(pos) then
		return
	end
	local name = mapName()
	local key = name .. (size or "medium")
	local set = sets[key]
	if not set then
		set = build(SIZES[size or "medium"] or 1.2, COLOURS[name])
		sets[key] = set
	end
	local s = SIZES[size or "medium"] or 1.2
	local up = normal or Vector3.yAxis
	Fx.burst(set.cloud, pos, up, math.ceil(5 * s))
	Fx.burst(set.speck, pos, up, math.ceil(10 * s))
end

-- plaster shaken loose from the ceiling over pos (indoors only: a roof within 30 studs)
local siftParams = RaycastParams.new()
siftParams.FilterType = Enum.RaycastFilterType.Include
siftParams.RespectCanCollide = true
function DustPuff.sift(pos: Vector3)
	local map = workspace:FindFirstChild("Map")
	if not map or not allowed(pos) then
		return
	end
	siftParams.FilterDescendantsInstances = { map }
	local name = mapName()
	local set = sets[name .. "sift"]
	if not set then
		set = sift(COLOURS[name])
		sets[name .. "sift"] = set
	end
	for _ = 1, 3 do
		local at = pos + Vector3.new(math.random() * 12 - 6, 2, math.random() * 12 - 6)
		local hit = workspace:Raycast(at, Vector3.new(0, 30, 0), siftParams)
		if hit then
			local from = hit.Position - Vector3.new(0, 0.3, 0)
			Fx.burst(set.fall, from, -Vector3.yAxis, 18)
			Fx.burst(set.cloud, from, -Vector3.yAxis, 2)
		end
	end
end

return DustPuff
