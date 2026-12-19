-- Boss PRESENCE (user 2026-12-19: "for all other bosses what we lacked was basic vfx e.g. when they walked, movement,
-- when they did something and generic vfx to emphasise them so add that to all ... to be unique"). One shared system for
-- every boss kind (Config/BossFX: one row per kind, a THEME each), four layers, each rooted in the body part it comes from:
--   1 FOOTSTEPS (Presence.step, called from Boss/init on each BossPose foot plant: the gait phase, not a timer): a puff
--     fitted to the floor under the foot (concrete dust, tile grit, dirt clods, wood splinters, metal sparks, a water
--     splash; wet kinds always splash their own liquid), a fading floor mark (crack / scuff / wet / frost / void / drag),
--     the theme's own step bit, a tremble only near (Config Tremble: <= 0.7 deg inside 18 studs, x weight)
--   2 MOVEMENT (one Heartbeat loop): scuffs thrown back when he runs, debris kicked off the outer foot on a hard turn, a
--     dust trail while he charges, breath out of the mouth (faster running), dust off his coat hem, and the gather before
--     a lunge / leap / charge (actions)
--   3 ACTIONS (his Anim / AnimAt attrs, the server's own timing: Config WindUp, BossPose.sweepInfo, HaulHit ...): a gather
--     on the striking limb through the wind-up (core + bloom + motes drawn in), on the hit frame a flash + ring + dust
--     skirt where the ability's own module draws none, then a lingering haze. Nothing here changes timing or damage and
--     nothing lies on the floor before the hit (the telegraphs stay readable).
--   4 PRESENCE: the theme aura, eye trails on fast head turns, the entrance burst (Intro) and the death release (Dead).
--     (No rim light: behind him or side-on it showed no visible change on the dark rigs in a dark room for a light slot,
--     review 2026-12-19; his own CoreLight + the aura carry him.)
-- Budget (lessons/vfx): Rate x Lifetime <= ~400 per emitter, <= 3 lights per boss (his own + the Night Guard's torch),
-- per-frame work + particles off past Config Far (90), rates x Quality.scale(), the Particles setting turns every
-- particle off. Marks only on a level patch, off in perf mode. Studio stills: the action timelines run on Kit.timeline (DevFxFreeze /
-- DevFxHold hold them).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)
local BossConfig = require(ReplicatedStorage.Shared.Config.Boss)
local BossFX = require(ReplicatedStorage.Shared.Config.BossFX)
local Fx = require(script.Parent.Parent.FX.Fx)
local Quality = require(script.Parent.Parent.FX.Quality)
local DustPuff = require(script.Parent.Parent.FX.DustPuff)
local Lightning = require(script.Parent.Parent.FX.Lightning)
local Settings = require(script.Parent.Parent.Settings)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)
local Room = require(script.Parent.Room)

local Presence = {}
local live = {} -- model -> state
local rng = Random.new()
local FAR = BossFX.Far
local UP = Vector3.yAxis
local WHITE = Color3.new(1, 1, 1)
local TEX = Kit.TEX
local GLOW = "rbxassetid://11037544815" -- VFX library Glow5 soft bloom
local STAR = "rbxassetid://11037553791" -- VFX library Flare21 star glint
local DISC = "rbxassetid://139365179517950" -- acid_pool_a: a FILLED greyscale RGBA puddle, tinted (floorFire 114445036245301 is a hollow ring, Glow5 a black square: review 2026-12-19)
local FROST = "rbxassetid://128307078300343" -- ice floor disc, ragged rim

local seq = Kit.seq
local function particlesOn(): boolean
	return Settings.get("Particles") ~= false
end
local function camPos(): Vector3
	return workspace.CurrentCamera.CFrame.Position
end

-- ------------------------------------------------------------------------------------------------ pooled bursts
-- Fx.burst keeps a template's colour; footfalls take the floor's colour, so these pools recolour the slot before each
-- Emit (a slot's particles of 8 bursts ago have long gone)
local pools = {}
local function emit(tpl: ParticleEmitter, pos: Vector3, dir: Vector3, n: number, color: Color3?)
	if not particlesOn() then
		return
	end
	local pool = pools[tpl]
	if not pool then
		pool = { i = 0, list = {} }
		pools[tpl] = pool
	end
	pool.i = pool.i % 8 + 1
	local slot = pool.list[pool.i]
	if not slot or not slot[1].Parent then
		local a = Instance.new("Attachment")
		a.Name = "Presence"
		a.Parent = Fx.host
		local e = tpl:Clone()
		e.Parent = a
		slot = { a, e }
		pool.list[pool.i] = slot
	end
	slot[1].WorldCFrame = Fx.facing(pos, dir.Magnitude > 1e-3 and dir.Unit or UP)
	if color then
		slot[2].Color = ColorSequence.new(color, color:Lerp(Color3.new(0, 0, 0), 0.25))
	end
	slot[2]:Emit(math.max(1, math.floor(n * Quality.scale() + 0.5)))
end

local function tpl(props, grid: string?): ParticleEmitter
	return Kit.emitter(props, grid)
end

-- ------------------------------------------------------------------------------------------------ footfall templates
-- three sizes (light / mid / heavy weight), each a soft cloud rolling out low + fine specks; class extras on top
local CLOUD = {}
for name, s in { s = 0.65, m = 1, l = 1.45 } do
	CLOUD[name] = tpl({
		Texture = TEX.mist,
		LightEmission = 0.12,
		LightInfluence = 0.5,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8 * s, 0.2 * s), NumberSequenceKeypoint.new(1, 3.4 * s, 0.6 * s) }),
		Transparency = seq(0, 0.3, 0.35, 0.55, 1, 1),
		Lifetime = NumberRange.new(0.9, 1.5),
		Speed = NumberRange.new(3 * s, 6.5 * s),
		SpreadAngle = Vector2.new(82, 82),
		Drag = 3.6,
		Acceleration = Vector3.new(0, 0.6, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
	}, "2x2")
end
local SPECK = tpl({
	Texture = TEX.shard,
	LightInfluence = 1,
	Size = seq(0, 0.12, 1, 0.06),
	Lifetime = NumberRange.new(0.4, 0.75),
	Speed = NumberRange.new(5, 10),
	SpreadAngle = Vector2.new(60, 60),
	Acceleration = Vector3.new(0, -60, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-300, 300),
})
local CLOD = tpl({
	Texture = TEX.shard,
	LightInfluence = 1,
	Size = seq(0, 0.26, 1, 0.18),
	Lifetime = NumberRange.new(0.5, 0.8),
	Speed = NumberRange.new(5, 9),
	SpreadAngle = Vector2.new(45, 45),
	Acceleration = Vector3.new(0, -70, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-260, 260),
})
local SPLINTER = tpl({
	Texture = TEX.needle,
	LightInfluence = 1,
	Size = seq(0, 0.14, 1, 0.08),
	Lifetime = NumberRange.new(0.35, 0.6),
	Speed = NumberRange.new(6, 11),
	SpreadAngle = Vector2.new(55, 55),
	Acceleration = Vector3.new(0, -55, 0),
	Rotation = NumberRange.new(90, 90), -- (an upright needle flies along itself only at Rotation 90: lessons/vfx)
	Orientation = Enum.ParticleOrientation.VelocityParallel,
})
local DROPS = tpl({
	Texture = TEX.splat,
	LightEmission = 0.2,
	LightInfluence = 0.7,
	Size = seq(0, 0.2, 0.6, 0.16, 1, 0.08),
	Transparency = seq(0, 0.1, 0.8, 0.25, 1, 1),
	Lifetime = NumberRange.new(0.35, 0.6),
	Speed = NumberRange.new(5, 10),
	SpreadAngle = Vector2.new(50, 50),
	Acceleration = Vector3.new(0, -65, 0),
	Rotation = NumberRange.new(0, 360),
})
local SPRAY = tpl({
	Texture = TEX.mist,
	LightEmission = 0.1,
	LightInfluence = 0.6,
	Size = seq(0, 0.5, 1, 1.8),
	Transparency = seq(0, 0.55, 1, 1),
	Lifetime = NumberRange.new(0.4, 0.7),
	Speed = NumberRange.new(3, 6),
	SpreadAngle = Vector2.new(60, 60),
	Drag = 4,
	Rotation = NumberRange.new(0, 360),
}, "2x2")

-- floor material -> footfall class
local CLASS = {}
for c, list in {
	dust = { "Concrete", "Asphalt", "Brick", "Cobblestone", "Pavement", "Slate", "Rock", "Basalt", "Limestone", "CrackedLava", "Plaster" },
	grit = { "Marble", "Granite", "SmoothPlastic", "Plastic", "Glass", "Neon", "CeramicTiles", "ClayRoofTiles", "RoofShingles", "Ice", "Glacier" },
	dirt = { "Grass", "LeafyGrass", "Ground", "Mud", "Sand", "Sandstone", "Snow", "Salt" },
	wood = { "Wood", "WoodPlanks" },
	metal = { "Metal", "DiamondPlate", "CorrodedMetal", "Foil" },
	water = { "Water" },
	soft = { "Fabric", "Carpet", "Rubber", "Leather", "Cardboard" },
} do
	for _, m in list do
		CLASS[m] = c
	end
end
local CLASS_COLOR = {
	dust = Color3.fromRGB(150, 142, 130), grit = Color3.fromRGB(176, 172, 164), dirt = Color3.fromRGB(110, 92, 70),
	wood = Color3.fromRGB(150, 118, 84), metal = Color3.fromRGB(130, 132, 136), water = Color3.fromRGB(176, 190, 196),
	soft = Color3.fromRGB(140, 134, 128),
}
local function classOf(hit: RaycastResult): string
	local inst = hit.Instance
	local name = inst.Name:lower()
	if hit.Material == Enum.Material.Water or name:find("puddle") or name:find("water") or name:find("spill") or name:find("acid") then
		return "water"
	end
	return CLASS[hit.Material.Name] or "dust"
end

-- ------------------------------------------------------------------------------------------------ floor marks
local function fade(parts: { Instance }, life: number, from: { number })
	-- holds, then fades over the last 40 %
	Kit.timeline(life, function(u)
		local k = math.clamp((u - 0.6) / 0.4, 0, 1)
		for i, p in parts do
			if p:IsA("ImageLabel") then
				p.ImageTransparency = from[i] + (1 - from[i]) * k
			elseif p:IsA("BasePart") then
				p.Transparency = from[i] + (1 - from[i]) * k
			end
		end
	end, function()
		for _, p in parts do
			local host = p:IsA("ImageLabel") and p:FindFirstAncestorWhichIsA("BasePart") or p
			if host and host.Parent then
				host:Destroy()
			end
		end
	end)
end

local function floorDisc(ground: Vector3, normal: Vector3, r: number, image: string, color: Color3, alpha: number, lit: number, brightness: number?): (BasePart, ImageLabel)
	local p = Kit.part("Mark", Vector3.new(r * 2, 0.05, r * 2), Fx.facing(ground + normal * 0.04, normal))
	p.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.Brightness = Enum.NormalId.Top, lit, brightness or 1
	gui.CanvasSize = Vector2.new(128, 128)
	gui.Parent = p
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency, img.Image, img.ImageColor3 = 1, image, color
	img.Size = UDim2.fromScale(1, 1)
	img.Rotation = rng:NextNumber(0, 360)
	img.ImageTransparency = 1 - alpha
	img.Parent = gui
	return p, img
end

local function keepMarks(b, list: { Instance })
	table.insert(b.marks, list)
	while #b.marks > BossFX.Marks do
		for _, p in table.remove(b.marks, 1) do
			local host = p:IsA("ImageLabel") and p:FindFirstAncestorWhichIsA("BasePart") or p
			if host and host.Parent then
				host:Destroy()
			end
		end
	end
end

-- true when the floor is level all round a mark (4 rays at radius r within 0.35 of the centre's height)
local flatParams = RaycastParams.new()
flatParams.FilterType = Enum.RaycastFilterType.Exclude
flatParams.RespectCanCollide = true
local function flatAround(g: Vector3, r: number): boolean
	flatParams.FilterDescendantsInstances = { workspace:FindFirstChild("Zombies"), Fx.folder, workspace.CurrentCamera }
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.4
		local at = g + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local hit = workspace:Raycast(at + UP * 1.2, Vector3.new(0, -2.4, 0), flatParams)
		if not hit or math.abs(hit.Position.Y - g.Y) > 0.35 then
			return false
		end
	end
	return true
end

local function drawMark(b, ground: Vector3, normal: Vector3, floorColor: Color3, side: number)
	local th, s = b.fx, b.scale
	local kind = th.mark
	if kind == "none" or Quality.perf() then
		return
	end
	local dark = floorColor:Lerp(Color3.new(0, 0, 0), 0.78)
	local life = 3.2 + th.weight
	-- (F10) only on a flat patch: a disc / ring laid at the centre's height floats over a stair tread or a ledge
	if not flatAround(ground, 0.8 * s * math.max(1, th.weight)) then
		return
	end
	local list
	if kind == "crack" then
		-- a small crack decal IN the floor under the heel (Kit.crackDecal, shared with Impacts.cracks)
		local p = Kit.crackDecal(ground, normal, 1.15 * s * th.weight, Color3.fromRGB(20, 18, 16):Lerp(floorColor, 0.1), life * 0.6, life * 0.4, 0.85)
		list = p and { p } or nil
	elseif kind == "scuff" then
		local p, img = floorDisc(ground, normal, 0.7 * s, DISC, dark, 0.5, 0.5)
		fade({ img }, life * 0.8, { img.ImageTransparency })
		list = { p }
	elseif kind == "wet" then
		local wet = th.hue:Lerp(Color3.new(0, 0, 0), 0.45)
		local p, img = floorDisc(ground, normal, 0.9 * s, DISC, wet, 0.55, 0.5, 1.2)
		fade({ img }, life, { img.ImageTransparency })
		list = { p }
	elseif kind == "frost" then
		local p, img = floorDisc(ground, normal, 0.95 * s, FROST, th.core, 0.5, 0, 1.1)
		fade({ img }, life, { img.ImageTransparency })
		list = { p }
	elseif kind == "void" then
		local p, img = floorDisc(ground, normal, 0.8 * s, DISC, Color3.fromRGB(34, 12, 56), 0.4, 0.6)
		fade({ img }, life * 0.7, { img.ImageTransparency })
		Kit.floorRing(ground, 0.3 * s, 2.4 * s, 0.7, th.hue, 0.4, 1.4)
		list = { p }
	elseif kind == "drag" then
		-- the dragged (right) foot leaves a scrape behind it
		if side < 0 then
			return
		end
		local back = -(b.root.CFrame.LookVector * Vector3.new(1, 0, 1))
		back = back.Magnitude > 0.1 and back.Unit or Vector3.zAxis
		local len = 1.8 * s
		local mid = ground + back * len * 0.5 + normal * 0.03
		local c = Kit.part("Drag", Vector3.new(0.22 * s, 0.03, len), CFrame.lookAt(mid, mid + back, normal), dark)
		c.Transparency = 0.45
		fade({ c }, life, { 0.45 })
		list = { c }
	end
	if list then
		keepMarks(b, list)
	end
end

-- ------------------------------------------------------------------------------------------------ shared templates
local SKIRT = tpl({
	Texture = TEX.mist,
	LightEmission = 0.06,
	LightInfluence = 0.6,
	Size = seq(0, 1.6, 1, 5.5),
	Transparency = seq(0, 0.5, 0.4, 0.72, 1, 1),
	Lifetime = NumberRange.new(1.2, 2),
	Speed = NumberRange.new(7, 13),
	SpreadAngle = Vector2.new(88, 88),
	Drag = 3.2,
	Acceleration = Vector3.new(0, 0.8, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-25, 25),
}, "2x2")
local HAZE = tpl({
	Texture = TEX.mist,
	LightEmission = 0.18,
	LightInfluence = 0.55,
	Size = seq(0, 2.5, 1, 6),
	Transparency = seq(0, 1, 0.25, 0.8, 1, 1),
	Lifetime = NumberRange.new(2, 3),
	Speed = NumberRange.new(0.5, 1.5),
	SpreadAngle = Vector2.new(180, 180),
	Drag = 1,
	Acceleration = Vector3.new(0, 0.5, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-10, 10),
}, "2x2")
local MOTE = tpl({
	Texture = TEX.flare,
	LightEmission = 1,
	LightInfluence = 0,
	Size = seq(0, 0.22, 0.5, 0.16, 1, 0),
	Transparency = seq(0, 0, 0.7, 0.25, 1, 1),
	Lifetime = NumberRange.new(0.6, 1.2),
	Speed = NumberRange.new(2, 6),
	SpreadAngle = Vector2.new(180, 180),
	Drag = 2,
	Acceleration = Vector3.new(0, 1.5, 0),
})
-- breath out of the mouth, per kind
local BREATH = {
	vapour = tpl({ Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(214, 220, 228)), LightEmission = 0.08, LightInfluence = 0.15,
		Size = seq(0, 0.35, 1, 2.2), Transparency = seq(0, 0.6, 0.3, 0.72, 1, 1), Lifetime = NumberRange.new(0.9, 1.4),
		Speed = NumberRange.new(3, 5), SpreadAngle = Vector2.new(16, 16), Drag = 2.5, Acceleration = Vector3.new(0, 1.2, 0),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30) }, "2x2"),
	dust = tpl({ Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(150, 140, 124)), LightEmission = 0.04, LightInfluence = 0.7,
		Size = seq(0, 0.5, 1, 2.6), Transparency = seq(0, 0.55, 1, 1), Lifetime = NumberRange.new(0.9, 1.3),
		Speed = NumberRange.new(3, 5), SpreadAngle = Vector2.new(20, 20), Drag = 2.5, Acceleration = Vector3.new(0, -1.5, 0),
		Rotation = NumberRange.new(0, 360) }, "2x2"),
	bile = tpl({ Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(176, 226, 90)), LightEmission = 0.15, LightInfluence = 0.4,
		Size = seq(0, 0.5, 1, 2.4), Transparency = seq(0, 0.55, 0.4, 0.75, 1, 1), Lifetime = NumberRange.new(1, 1.6),
		Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(22, 22), Drag = 2, Acceleration = Vector3.new(0, -0.6, 0),
		Rotation = NumberRange.new(0, 360) }, "2x2"),
	void = tpl({ Texture = TEX.wisps, Color = ColorSequence.new(Color3.fromRGB(196, 140, 255), Color3.fromRGB(110, 40, 190)), LightEmission = 0.6,
		LightInfluence = 0.2, Size = seq(0, 0.5, 1, 2), Transparency = seq(0, 0.5, 0.5, 0.7, 1, 1), Lifetime = NumberRange.new(0.8, 1.2),
		Speed = NumberRange.new(3, 5), SpreadAngle = Vector2.new(18, 18), Drag = 2, Rotation = NumberRange.new(0, 360) }, "4x4"),
	spores = tpl({ Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(190, 240, 140)), LightEmission = 0.2, LightInfluence = 0.4,
		Size = seq(0, 0.4, 1, 2.2), Transparency = seq(0, 0.6, 0.4, 0.75, 1, 1), Lifetime = NumberRange.new(1.2, 1.8),
		Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(25, 25), Drag = 2, Acceleration = Vector3.new(0, 0.4, 0),
		Rotation = NumberRange.new(0, 360) }, "2x2"),
	cryo = tpl({ Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(220, 236, 255)), LightEmission = 0.12, LightInfluence = 0.12,
		Size = seq(0, 0.4, 1, 2.4), Transparency = seq(0, 0.5, 0.3, 0.7, 1, 1), Lifetime = NumberRange.new(1.2, 1.7),
		Speed = NumberRange.new(2.5, 4), SpreadAngle = Vector2.new(15, 15), Drag = 2.2, Acceleration = Vector3.new(0, -2.6, 0),
		Rotation = NumberRange.new(0, 360) }, "2x2"),
}

-- ------------------------------------------------------------------------------------------------ helpers on a boss
local function att(part: BasePart?, pos: Vector3, name: string?): Attachment?
	if not part then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name = name or "Presence"
	a.Position = pos
	a.Parent = part
	return a
end

-- a stream on an attachment / a part's surface: registered on b so the loop gates + scales it
local function stream(b, parent: Instance?, props, rate: number, grid: string?, surface: boolean?): ParticleEmitter?
	if not parent then
		return nil
	end
	local e = Kit.emitter(props, grid)
	e.Name = "PresenceFx"
	if surface then
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		e.ZOffset = 0.6
	end
	e.Parent = parent
	table.insert(b.emitters, { e, rate })
	return e
end

local function ground(pos: Vector3, down: number?): (Vector3, Vector3, RaycastResult?)
	local f = Kit.floor(pos, down or 8)
	if f then
		return f.Position, f.Normal, f
	end
	return pos, UP, nil
end

local function tip(part: BasePart): Vector3
	return (part.CFrame * CFrame.new(0, -part.Size.Y / 2, 0)).Position
end

-- a theme that builds on a held prop or worn gear finds the model's own piece by role (kit names: Map 3 kits carry
-- TorchBeam / ProdTip markers and tank valves), first name found wins; nil = the theme's body fallback
local function roleOf(model: Model, names: { string }): Instance?
	for _, n in names do
		local d = model:FindFirstChild(n, true)
		if d and (d:IsA("Attachment") or d:IsA("BasePart")) then
			return d
		end
	end
	return nil
end
local function roleAt(d: Instance): Vector3
	return d:IsA("Attachment") and d.WorldPosition or (d :: BasePart).Position
end

-- a floor host that follows him (pools / hazes on the ground round him)
local function floorHost(b, size: Vector3): BasePart
	local p = Kit.part("PresenceFloor", size, CFrame.new(b.root.Position))
	p.Transparency = 1
	table.insert(b.parts, p)
	table.insert(b.floorHosts, p)
	return p
end

-- a body host: an invisible local part kept on his chest each frame (shaped emitters need a part's size: on an
-- attachment a Sphere / Disc emits from a point). Never welded to him (lessons/zombies: nothing rides his assembly)
local function bodyHost(b, size: Vector3): BasePart
	local p = Kit.part("PresenceBody", size, b.torso.CFrame)
	p.Transparency = 1
	p.Shape = Enum.PartType.Ball
	table.insert(b.parts, p)
	table.insert(b.bodyHosts, p)
	return p
end

local function poisson(mean: number): number
	return -math.log(1 - rng:NextNumber() * 0.95) * mean
end

local function glint(at: Vector3, color: Color3, size: number)
	if not particlesOn() then
		return
	end
	local host = Kit.host(CFrame.new(at), 0.6)
	local e = Kit.emitter({
		Texture = STAR, LightEmission = 1, LightInfluence = 0, Brightness = 2,
		Color = ColorSequence.new(WHITE, color),
		Size = seq(0, 0, 0.25, size, 1, 0),
		Transparency = seq(0, 0.1, 1, 1),
		Lifetime = NumberRange.new(0.35, 0.45), Speed = NumberRange.new(0, 0), Rotation = NumberRange.new(0, 45),
		RotSpeed = NumberRange.new(60, 120), ZOffset = 0.5,
	})
	e.Parent = host
	e:Emit(1)
end

local function arc(a: Vector3, bpos: Vector3, color: Color3, width: number?, time: number?)
	if not particlesOn() then
		return
	end
	Lightning.bolt(function()
		return a, bpos
	end, { color = color, time = time or 0.16, width = width or 0.3, forks = 1, thin = true })
end

-- ------------------------------------------------------------------------------------------------ THEMES
-- aura(b) builds the always-on layers (streams via stream(), Poisson events via b.ticks); step(b, g, n, side) the
-- theme's own footfall bit; enter(b, g) the entrance; release(b, g) the death; burst(b, pos, n) its motes for hits
local THEMES = {}

local function moteTpl(color: Color3, core: Color3, up: number?)
	local e = MOTE:Clone()
	e.Color = ColorSequence.new(core, color)
	e.Acceleration = Vector3.new(0, up or 1.5, 0)
	return e
end
local function themeMotes(b): ParticleEmitter
	if not b.moteTpl then
		b.moteTpl = moteTpl(b.fx.hue, b.fx.core, b.fx.moteUp)
		b.moteTpl.Parent = nil
	end
	return b.moteTpl
end

-- THE BEHEMOTH, a furnace: cinders rising off his shoulders, embers kicked out of each footprint
THEMES.Furnace = {
	aura = function(b)
		local t = b.torso
		for _, x in { -0.32, 0.32 } do
			local a = t and att(t, Vector3.new(x * t.Size.X, t.Size.Y * 0.45, 0.1 * t.Size.Z))
			stream(b, a, {
				Texture = TEX.flare, Color = ColorSequence.new(Color3.fromRGB(255, 226, 160), Color3.fromRGB(255, 110, 36)),
				LightEmission = 1, LightInfluence = 0, Size = seq(0, 0.14, 0.6, 0.1, 1, 0), Transparency = seq(0, 0.1, 0.8, 0.3, 1, 1),
				Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(1.5, 3), SpreadAngle = Vector2.new(35, 35),
				Acceleration = Vector3.new(0, 2.2, 0), Drag = 0.6,
			}, 4)
		end
	end,
	step = function(b, g, n)
		emit(themeMotes(b), g + UP * 0.3, UP, 2 + math.floor(n / 3))
	end,
	enter = function(b, g)
		emit(themeMotes(b), b.torso.Position, UP, 30)
	end,
	release = function(b, g)
		emit(themeMotes(b), b.torso.Position, UP, 40)
		emit(HAZE, g + UP, UP, 6, Color3.fromRGB(120, 108, 98))
	end,
}

-- THE BOULDER, a landslide: pebbles hop round each footfall, chunks fall off him coming in and crumble at the end
local PEBBLE = tpl({
	Texture = TEX.shard, Color = ColorSequence.new(Color3.fromRGB(110, 102, 92)), LightInfluence = 1,
	Size = seq(0, 0.3, 1, 0.22), Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(7, 11),
	SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, -80, 0), Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-300, 300),
})
THEMES.Landslide = {
	step = function(b, g, n)
		emit(PEBBLE, g + UP * 0.2, UP, 3 + math.floor(n / 2))
		if flatAround(g, 2.4 * b.scale) then -- (a flat ring floats over a stair / ledge edge)
			Kit.floorRing(g, 0.5 * b.scale, 3.2 * b.scale, 0.45, Color3.fromRGB(200, 190, 170), 0.28, 1)
		end
	end,
	enter = function(b, g)
		Kit.chunks(b.torso.Position, 8, 0.5, Color3.fromRGB(110, 102, 92), Enum.Material.Slate, UP, 1.2)
	end,
	release = function(b, g)
		Kit.chunks(g + UP * 2, 10, 0.6, Color3.fromRGB(110, 102, 92), Enum.Material.Slate, UP, 1.3)
		emit(CLOUD.l, g + UP * 0.5, UP, 10, Color3.fromRGB(150, 140, 124))
	end,
}

-- THE SWELL, bile: a sour haze pooling on the floor round it (atmosphere), each step a wet splash in its own bile
THEMES.Bile = {
	aura = function(b)
		local host = floorHost(b, Vector3.new(7, 0.3, 7) * b.scale)
		stream(b, host, {
			Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(170, 220, 80), Color3.fromRGB(110, 150, 40)),
			LightEmission = 0.18, LightInfluence = 0.3, Size = seq(0, 2.4, 1, 4.8), Transparency = seq(0, 1, 0.35, 0.84, 1, 1),
			Lifetime = NumberRange.new(2.4, 3.4), Speed = NumberRange.new(0.1, 0.4), Acceleration = Vector3.new(0, 0.25, 0),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-8, 8), Shape = Enum.ParticleEmitterShape.Box,
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		}, 3, "2x2")
	end,
	enter = function(b, g)
		emit(DROPS, b.torso.Position, UP, 24, b.fx.hue)
		emit(BREATH.bile, b.torso.Position, UP, 10)
	end,
	release = function(b, g)
		emit(BREATH.bile, g + UP, UP, 14)
	end,
}

-- THE HOLLOW, the void: motes drawn IN to its chest (it feeds), a deep violet shadow pooled under it, a ripple per step
THEMES.Void = {
	aura = function(b)
		-- motes born on a 7-stud shell round the chest and pulled in (Speed x Lifetime ~ the shell radius)
		stream(b, bodyHost(b, Vector3.one * 7 * b.scale), {
			Texture = TEX.needle, Color = ColorSequence.new(Color3.fromRGB(170, 90, 255), Color3.fromRGB(246, 226, 255)),
			Rotation = NumberRange.new(90, 90), Orientation = Enum.ParticleOrientation.VelocityParallel, -- (streaks: pulled in)
			LightEmission = 1, LightInfluence = 0, Size = seq(0, 0, 0.3, 0.3 * b.scale, 1, 0.1 * b.scale), Transparency = seq(0, 0.3, 0.8, 0.1, 1, 1),
			Lifetime = NumberRange.new(0.7, 0.9), Speed = NumberRange.new(3.5 * b.scale, 4.5 * b.scale), Shape = Enum.ParticleEmitterShape.Sphere,
			ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		}, 20)
		-- the shadow pool: an unlit dark disc under it, following (low alpha: a stain of night, not a hole)
		local pool = floorHost(b, Vector3.new(7, 0.05, 7) * b.scale)
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.LightInfluence, gui.CanvasSize = Enum.NormalId.Top, 0.4, Vector2.new(128, 128)
		gui.Parent = pool
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency, img.Image, img.ImageColor3, img.ImageTransparency = 1, DISC, Color3.fromRGB(30, 10, 52), 0.35
		img.Size = UDim2.fromScale(1, 1)
		img.Parent = gui
		table.insert(b.ticks, function(dt)
			img.Rotation += 6 * dt
		end)
	end,
	enter = function(b, g)
		Kit.floorRing(g, 9 * b.scale, 1, 0.7, b.fx.hue, 0.6, 1.6) -- (closing IN: it arrives by pulling)
		emit(themeMotes(b), b.torso.Position, UP, 26)
	end,
	release = function(b, g)
		emit(themeMotes(b), b.torso.Position, UP, 40)
		Kit.floorRing(g, 1, 8 * b.scale, 1.1, b.fx.hue, 0.5, 1.4)
	end,
}

-- THE ORDERLY, exertion: steam rising off his back and shoulders in the cold ward, plaster grit under each step
THEMES.Exertion = {
	aura = function(b)
		-- heat steam rolling up off both shoulders (one vent at the back with peak 0.18 opacity, lit by the room, was
		-- invisible in the dark room: lead check 2026-12-19; now self-lit pale and on the shoulders, seen from the front)
		local t = b.torso
		for _, x in { -0.36, 0.36 } do
			stream(b, t and att(t, Vector3.new(x * t.Size.X, t.Size.Y * 0.45, 0)), {
				Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(236, 232, 224)), LightEmission = 0.22, LightInfluence = 0.15,
				Size = seq(0, 0.6 * b.scale, 1, 2.4 * b.scale), Transparency = seq(0, 1, 0.25, 0.6, 1, 1), Lifetime = NumberRange.new(1.4, 2.2),
				Speed = NumberRange.new(0.6, 1.4), SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, 2.2, 0),
				Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-15, 15),
			}, 4, "2x2")
		end
	end,
	step = function(b, g, n)
		emit(SPECK, g + UP * 0.2, UP, 2, Color3.fromRGB(214, 204, 184))
	end,
	enter = function(b, g)
		DustPuff.sift(g)
		emit(BREATH.vapour, b.torso.Position + UP * b.torso.Size.Y * 0.4, UP, 12)
	end,
	release = function(b, g)
		emit(BREATH.vapour, b.torso.Position, UP, 16)
	end,
}

-- THE HEAD DOCTOR, sedative: teal mist seeping off his hands and sinking, glints off needle and spectacles, a faint
-- mist ring left by each precise step
THEMES.Sedative = {
	aura = function(b)
		for _, h in { b.hands[1], b.hands[2] } do
			stream(b, h and att(h, Vector3.new(0, -h.Size.Y / 2, 0)), {
				Texture = TEX.wisps, Color = ColorSequence.new(Color3.fromRGB(170, 255, 220), Color3.fromRGB(60, 170, 140)),
				LightEmission = 0.5, LightInfluence = 0.2, Size = seq(0, 0.4 * b.scale, 1, 1.9 * b.scale),
				Transparency = seq(0, 0.45, 0.5, 0.62, 1, 1), -- (0.6 / rate 3 was invisible in the dark room, lead check 2026-12-19)
				Lifetime = NumberRange.new(1.6, 2.4), Speed = NumberRange.new(0.3, 0.8), SpreadAngle = Vector2.new(40, 40),
				Acceleration = Vector3.new(0, -1.4, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20),
				EmissionDirection = Enum.NormalId.Bottom,
			}, 7, "4x4")
		end
		local nextGlint = os.clock() + poisson(4)
		table.insert(b.ticks, function(_, now)
			if now >= nextGlint then
				nextGlint = now + 2 + poisson(3)
				local p = rng:NextNumber() < 0.6 and b.hands[2] or b.head
				if p then
					glint(p == b.head and (p.CFrame * CFrame.new(0, p.Size.Y * 0.1, -p.Size.Z * 0.5)).Position or tip(p), b.fx.core, 1.1 * b.scale)
				end
			end
		end)
	end,
	step = function(b, g, n)
		if flatAround(g, 1.4 * b.scale) then -- (a flat ring floats over a stair / ledge edge)
			Kit.floorRing(g, 0.3, 1.8 * b.scale, 0.8, b.fx.hue, 0.22, 1)
		end
	end,
	enter = function(b, g)
		Kit.floorRing(g, 1, 10 * b.scale, 1.6, b.fx.hue, 0.5, 1.4)
		emit(HAZE, g + UP, UP, 8, b.fx.hue:Lerp(WHITE, 0.4))
	end,
	release = function(b, g)
		emit(HAZE, g + UP, UP, 10, b.fx.hue:Lerp(WHITE, 0.4))
	end,
}

-- THE PATIENT, static: the experiment still twitches with current: small cold arcs crack over its head and spine (more
-- in the dark: how you see it coming), a scrape behind the dragged foot, the lamps flicker when it comes in
THEMES.Static = {
	aura = function(b)
		-- a constant crawl of tiny cold sparks over the spine and shoulders (the arcs alone left it bare between them:
		-- invisible in a still, lead check 2026-12-19)
		local t = b.torso
		stream(b, t, {
			Texture = TEX.spark, Color = ColorSequence.new(b.fx.core, b.fx.hue), LightEmission = 1, LightInfluence = 0,
			Size = seq(0, 0.55 * b.scale, 1, 0.1), Transparency = seq(0, 0, 0.6, 0.3, 1, 1), Lifetime = NumberRange.new(0.08, 0.22),
			Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360),
		}, 36, nil, true) -- (on the torso's surface)
		local nextArc = os.clock() + poisson(2)
		local nextCrackle = 0
		table.insert(b.ticks, function(_, now, near)
			if near and now >= nextCrackle and t then
				-- a short cold crackle hopping over the torso every few frames
				nextCrackle = now + 0.12 + rng:NextNumber() * 0.25
				local c, sz = t.Position, t.Size * 0.55
				local p0 = c + t.CFrame:VectorToWorldSpace(Vector3.new(rng:NextNumber(-1, 1) * sz.X, rng:NextNumber(-1, 1) * sz.Y, sz.Z))
				arc(p0, p0 + rng:NextUnitVector() * 0.9 * b.scale, b.fx.hue, 0.12 * b.scale, 0.1)
			end
			if now < nextArc then
				return
			end
			local dark = type(workspace:GetAttribute("Blackout")) == "number"
			nextArc = now + (dark and 0.5 or 1) + poisson(dark and 1 or 1.6)
			if not near then
				return
			end
			local a = b.head and b.head.Position or b.root.Position
			local t = b.torso and b.torso.Position or a
			local s = b.scale
			arc(a + rng:NextUnitVector() * 0.5 * s, t + rng:NextUnitVector() * 0.6 * s, b.fx.hue, 0.28 * s, 0.14)
			emit(SPLINTER, a, rng:NextUnitVector() + UP, 4, b.fx.core)
			if rng:NextNumber() < 0.5 then
				Kit.sound("ElemArc", a, 50, 6, 1.3, 0.35)
			end
		end)
	end,
	enter = function(b, g)
		Room.flicker(g, 40, 1.2, 0.8)
		for i = 0, 2 do
			task.delay(i * 0.25, function()
				if b.head then
					arc(b.head.Position, b.head.Position + rng:NextUnitVector() * 2 * b.scale, b.fx.hue, 0.35, 0.2)
				end
			end)
		end
	end,
	release = function(b, g)
		Room.flicker(g, 30, 0.8, 0.6)
		arc(b.torso.Position, g, b.fx.hue, 0.4, 0.3)
	end,
}

-- THE WARDEN, keys: glints off the key ring and club, dust shaken off the coat hem as he walks (coat = true)
local function keyParts(model: Model): { BasePart }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name:lower():find("key") and d.Transparency < 0.9 then
			table.insert(out, d)
		end
	end
	return out
end
THEMES.Keys = {
	aura = function(b)
		-- steady layer: old dust specks sifting off the coat, caught warm in his light (glints alone left him bare between
		-- them, lead check 2026-12-19)
		stream(b, b.torso, {
			Texture = TEX.flare, Color = ColorSequence.new(b.fx.core, b.fx.hue), LightEmission = 1, LightInfluence = 0,
			Size = seq(0, 0.24 * b.scale, 0.5, 0.18 * b.scale, 1, 0), Transparency = seq(0, 0.15, 0.7, 0.35, 1, 1),
			Lifetime = NumberRange.new(2, 3.2), Speed = NumberRange.new(0.4, 0.9), SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -0.4, 0), Drag = 0.6, Rotation = NumberRange.new(0, 360),
		}, 8, nil, true)
		local keys = keyParts(b.model)
		local nextGlint = os.clock() + poisson(3)
		table.insert(b.ticks, function(_, now, near)
			if now >= nextGlint then
				nextGlint = now + 0.9 + poisson(1.5)
				if not near then
					return
				end
				local k = keys[rng:NextInteger(1, math.max(1, #keys))]
				local at = k and k.Parent and k.Position or (b.lower and (b.lower.CFrame * CFrame.new(b.lower.Size.X * 0.5, 0, 0)).Position)
				if at then
					glint(at + rng:NextUnitVector() * 0.2, b.fx.core, 1.2 * b.scale)
				end
			end
		end)
	end,
	enter = function(b, g)
		for i = 0, 2 do
			task.delay(i * 0.18, function()
				if b.torso then
					glint(b.torso.Position + rng:NextUnitVector() * 1.5 * b.scale, b.fx.core, 1.6 * b.scale)
				end
			end)
		end
	end,
	release = function(b, g)
		emit(CLOUD.l, g + UP * 0.4, UP, 8, Color3.fromRGB(120, 112, 100))
	end,
}

-- THE NIGHT GUARD, the torch: a hand torch beam out of his chest (light + soft shaft + dust motes caught in it), the
-- battery stutters now and then; it stutters on at the entrance and dies with him
THEMES.Torch = {
	aura = function(b)
		local t = b.torso
		if not t then
			return
		end
		local s = b.scale
		-- his own hand torch when the model has one (Night Guard kit: TorchBeam marker + its SpotLight "Spot", aimed by
		-- Boss/Orderly in the throw warn): the shaft comes out of its lens and follows its aim, no second light;
		-- otherwise a chest torch of our own
		local own = roleOf(b.model, { "TorchBeam" })
		own = own and own:IsA("Attachment") and own or nil
		local a0, a1, light, base
		if own then
			a0 = own
			a1 = att(own.Parent :: BasePart, own.Position, "TorchEnd")
			light = own:FindFirstChildOfClass("SpotLight")
			base = light and light.Brightness or 0
		else
			a0 = att(t, Vector3.new(t.Size.X * 0.22, t.Size.Y * 0.1, -t.Size.Z * 0.55), "Torch")
			a0.Orientation = Vector3.new(-16, 0, 0) -- aimed down the corridor floor: the pool of light ahead is what reads
			a1 = att(t, Vector3.new(t.Size.X * 0.22, -t.Size.Y * 0.9, -t.Size.Z * 0.55 - 12 * s), "TorchEnd")
			light = Instance.new("SpotLight")
			light.Name = "PresenceTorch"
			light.Face, light.Angle, light.Range, light.Brightness, light.Shadows = Enum.NormalId.Front, 40, 30, 2.4, false
			light.Color = b.fx.core
			light.Parent = a0
			base = 2.4
		end
		-- the shaft: two soft layers (core + haze), still (TextureSpeed 0), fading out along the throw (Segments for the keys)
		local beams = {}
		for i, w in { { 0.35, 2.6, 0.72 }, { 0.8, 5.5, 0.88 } } do
			local bm = Instance.new("Beam")
			bm.Attachment0, bm.Attachment1 = a0, a1
			bm.Texture, bm.TextureMode, bm.TextureSpeed = TEX.shaft, Enum.TextureMode.Stretch, 0
			bm.Width0, bm.Width1 = w[1] * s, w[2] * s
			bm.FaceCamera, bm.Segments = true, 24
			bm.LightEmission, bm.LightInfluence, bm.Brightness = 1, 0, 2
			bm.Color = ColorSequence.new(b.fx.core)
			bm.Transparency = seq(0, w[3], 0.35, w[3] + (1 - w[3]) * 0.3, 1, 1)
			bm.ZOffset = i == 1 and 0.05 or 0
			bm.Parent = t
			beams[i] = { bm, w[3] }
		end
		stream(b, a0, {
			Texture = TEX.flare, Color = ColorSequence.new(b.fx.core), LightEmission = 0.7, LightInfluence = 0.3,
			Size = seq(0, 0.06, 1, 0.04), Transparency = seq(0, 1, 0.2, 0.3, 0.8, 0.4, 1, 1), Lifetime = NumberRange.new(2, 3),
			Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(12, 12), Drag = 0.6, EmissionDirection = Enum.NormalId.Front,
		}, 8)
		b.torch = { light = light, beams = beams, a1 = a1, len = 12 * s, on = 1, own = own ~= nil }
		local nextFlick = os.clock() + 5 + poisson(6)
		local flickUntil = 0
		local params = Kit.params()
		table.insert(b.ticks, function(dt, now, near)
			local tor = b.torch
			if not tor then
				return
			end
			if now >= nextFlick then
				nextFlick = now + 6 + poisson(7)
				flickUntil = now + rng:NextNumber(0.25, 0.45)
			end
			local k = tor.on * ((now < flickUntil and rng:NextNumber() < 0.55) and rng:NextNumber(0.05, 0.4) or 1)
			if light and (not own or k < 1 or tor.dim) then
				-- (his own light: touched only while it stutters, then handed back, so Orderly's warn can drive it)
				light.Brightness = base * k
				tor.dim = own and k < 1 or nil
			end
			for _, x in tor.beams do
				x[1].Transparency = seq(0, 1 - (1 - x[2]) * k, 0.35, 1 - (1 - x[2]) * 0.7 * k, 1, 1)
			end
			if near then
				-- the shaft stops at the first wall it meets (one ray a frame)
				local from = a0.WorldPosition
				local dir = (a1.WorldPosition - from)
				local hit = workspace:Raycast(from, dir.Unit * 12 * s, params)
				local len = hit and math.max(1.5, (hit.Position - from).Magnitude) or 12 * s
				tor.len += (len - tor.len) * math.min(1, dt * 12)
				if own then
					a1.WorldPosition = from + a0.WorldCFrame.LookVector * tor.len
				else
					a1.Position = Vector3.new(t.Size.X * 0.22, t.Size.Y * 0.1, -t.Size.Z * 0.55)
						+ (a0.CFrame.Rotation * Vector3.new(0, 0, -1)) * tor.len
				end
			end
		end)
	end,
	enter = function(b, g)
		local tor = b.torch
		if tor then
			tor.on = 0
			Kit.timeline(0.9, function(u)
				tor.on = (u > 0.15 and u < 0.25 or u > 0.4 and u < 0.48 or u > 0.62) and 1 or 0.05
			end, function()
				tor.on = 1
			end)
		end
	end,
	release = function(b, g)
		local tor = b.torch
		if tor then
			Kit.timeline(1.6, function(u)
				tor.on = (u < 0.3 or (u > 0.45 and u < 0.55) or (u > 0.7 and u < 0.74)) and (1 - u) or 0
			end, function()
				tor.on = 0
			end)
		end
	end,
}

-- THE CONTAINMENT CHIEF, decon: his sealed suit's air pack vents white vapour in hissing puffs, his cattle prod
-- crackles at its head (hazmat amber)
THEMES.Decon = {
	aura = function(b)
		local t = b.torso
		local vents = {}
		for i, x in { -0.28, 0.28 } do
			-- out of his air pack's valves (Chief kit: Left/RightTankValve, else the tank domes); a suit without tanks
			-- vents from the torso back
			local side = i == 1 and "Left" or "Right"
			local gear = roleOf(b.model, { side .. "TankValve", side .. "Valve", side .. "TankDome" })
			local a
			if gear and gear:IsA("BasePart") and t then
				a = att(gear, Vector3.new(0, gear.Size.Y * 0.5, 0), "PresenceVent")
				local p = a.WorldPosition
				a.WorldCFrame = CFrame.lookAt(p, p - (t.CFrame.UpVector * 0.8 - t.CFrame.LookVector * 0.6)) -- (Back = up + back)
			else
				a = t and att(t, Vector3.new(x * t.Size.X, t.Size.Y * 0.3, t.Size.Z * 0.5))
			end
			local e = stream(b, a, {
				Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(238, 240, 236), Color3.fromRGB(178, 182, 178)),
				LightEmission = 0.2, LightInfluence = 0.15, Size = seq(0, 0.3, 1, 1.8), Transparency = seq(0, 0.55, 0.4, 0.75, 1, 1),
				Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(14, 14), Drag = 3,
				Acceleration = Vector3.new(0, 1.5, 0), EmissionDirection = Enum.NormalId.Back, Rotation = NumberRange.new(0, 360),
			}, 1.5, "2x2")
			table.insert(vents, e)
		end
		local nextVent, nextProd = os.clock() + poisson(3), os.clock() + poisson(2)
		local hand = b.hands[2] or b.hands[1]
		local prod = roleOf(b.model, { "ProdTip", "ProdHead" }) -- (the prod's head: arcs leap off its prongs)
		table.insert(b.ticks, function(_, now, near)
			if now >= nextVent then
				nextVent = now + 2.5 + poisson(3)
				if near then
					for _, e in vents do
						if particlesOn() then
							e:Emit(math.max(1, math.floor(8 * Quality.scale())))
						end
					end
					Kit.sound("GasHiss", t, 60, 6, 1.3, 0.35)
				end
			end
			if now >= nextProd and (prod or hand) then
				nextProd = now + 1 + poisson(2)
				if near then
					local p = prod and roleAt(prod) or tip(hand)
					arc(p, p + rng:NextUnitVector() * 1.1 * b.scale, b.fx.hue, 0.32 * b.scale, 0.14)
					if rng:NextNumber() < 0.5 then
						Kit.sound("ElemArc", p, 50, 6, 1.2, 0.3)
					end
				end
			end
		end)
		b.vents = vents
	end,
	enter = function(b, g)
		for _, e in b.vents or {} do
			e:Emit(20)
		end
		Kit.floorRing(g, 1, 9 * b.scale, 0.9, b.fx.hue, 0.5, 1.6)
		Kit.sound("GasHiss", b.torso, 80, 8, 1, 0.6)
	end,
	release = function(b, g)
		for _, e in b.vents or {} do
			e:Emit(30)
		end
		Kit.sound("GasHiss", g, 80, 8, 0.8, 0.6)
	end,
}

-- THE OVERGROWN, gas: green wisps curling off its body and trailing behind, spores hanging round it, wet steps
THEMES.Gas = {
	aura = function(b)
		stream(b, b.torso, {
			Texture = TEX.wisps, Color = ColorSequence.new(Color3.fromRGB(190, 255, 150), Color3.fromRGB(90, 160, 60)),
			LightEmission = 0.35, LightInfluence = 0.35, Size = seq(0, 0.8, 1, 2.8), Transparency = seq(0, 0.7, 0.4, 0.8, 1, 1),
			Lifetime = NumberRange.new(1.6, 2.4), Speed = NumberRange.new(0.4, 1.2), Acceleration = Vector3.new(0, 0.9, 0),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20),
		}, 4, "4x4", true)
		-- spores hanging in a ~7-stud ball round it
		stream(b, bodyHost(b, Vector3.one * 7 * b.scale), {
			Texture = TEX.flare, Color = ColorSequence.new(Color3.fromRGB(230, 255, 190)), LightEmission = 1, LightInfluence = 0,
			Size = seq(0, 0, 0.2, 0.12, 0.8, 0.1, 1, 0), Lifetime = NumberRange.new(2.5, 3.5), Speed = NumberRange.new(0.2, 0.6),
			Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, Drag = 0.5,
			Acceleration = Vector3.new(0, 0.2, 0),
		}, 4)
	end,
	enter = function(b, g)
		emit(BREATH.spores, b.torso.Position, UP, 16)
		emit(themeMotes(b), b.torso.Position, UP, 16)
	end,
	release = function(b, g)
		emit(BREATH.spores, g + UP * 1.5, UP, 20)
	end,
}

-- THE DIRECTOR, cryo: cold vapour rolling DOWN off him (the chilled lab), frost blooming under his steps; in his last
-- phase (attr Phase 3, the reactor cables ripped) arcs crawl over his hands
THEMES.Cryo = {
	aura = function(b)
		stream(b, b.torso, {
			Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(226, 238, 255)), LightEmission = 0.12, LightInfluence = 0.12,
			Size = seq(0, 0.6 * b.scale, 1, 2.6 * b.scale), Transparency = seq(0, 1, 0.3, 0.5, 1, 1), Lifetime = NumberRange.new(1.6, 2.2),
			Speed = NumberRange.new(0.2, 0.6), Acceleration = Vector3.new(0, -2.4, 0), Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-12, 12),
		}, 12, "2x2", true)
		-- the cold pool it stands in: flat vapour rolling out low round the boots (a floor host, like the Bile haze)
		stream(b, floorHost(b, Vector3.new(6, 0.2, 6) * b.scale), {
			Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(214, 230, 255)), LightEmission = 0.1, LightInfluence = 0.12,
			Size = seq(0, 1.2 * b.scale, 1, 3.4 * b.scale), Transparency = seq(0, 1, 0.3, 0.62, 1, 1), Lifetime = NumberRange.new(2, 2.8),
			Speed = NumberRange.new(0.4, 1), SpreadAngle = Vector2.new(80, 80), Acceleration = Vector3.new(0, -0.2, 0),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-8, 8), Drag = 0.8,
		}, 3, "2x2", true)
		local nextArc = os.clock() + 1
		table.insert(b.ticks, function(_, now, near)
			if now < nextArc then
				return
			end
			nextArc = now + 0.7 + poisson(1.2)
			if near and b.model:GetAttribute("Phase") == 3 then
				local h = b.hands[rng:NextInteger(1, 2)]
				if h then
					local p = tip(h)
					local to = rng:NextNumber() < 0.4 and (ground(p, 12)) or p + rng:NextUnitVector() * 1.6 * b.scale
					arc(p, to, b.fx.hue, 0.4 * b.scale, 0.18)
					if rng:NextNumber() < 0.5 then
						Kit.sound("ElemArc", p, 60, 8, 1, 0.4)
					end
				end
			end
		end)
	end,
	enter = function(b, g)
		emit(BREATH.cryo, b.torso.Position, UP, 18)
		Kit.floorRing(g, 1, 9 * b.scale, 1.2, b.fx.core, 0.5, 1.2)
	end,
	release = function(b, g)
		emit(BREATH.cryo, b.torso.Position + UP, UP, 20)
	end,
}

-- SUBJECT ZERO (the r25 stand-in only): the weight and a cold core flash; the real giant is World/LabCore's
THEMES.Core = {
	enter = function(b, g)
		emit(CLOUD.l, g + UP * 0.5, UP, 14, Color3.fromRGB(150, 156, 160))
	end,
}

-- ------------------------------------------------------------------------------------------------ FOOTSTEPS
function Presence.step(model: Model, side: number, at: Vector3): boolean
	local b = live[model]
	if not b or b.dead then
		return false
	end
	local d = (camPos() - at).Magnitude
	local th = b.fx
	local w = th.weight
	if d < FAR and particlesOn() then
		local g, n, hit = ground(at + UP * 0.5, 4)
		local class = hit and classOf(hit) or "dust"
		if th.wet then
			class = "theme"
		end
		local floorColor = hit and hit.Instance:IsA("BasePart") and (hit.Instance :: BasePart).Color or CLASS_COLOR.dust
		local tier = w < 0.7 and CLOUD.s or w < 1.2 and CLOUD.m or CLOUD.l
		local run = math.clamp((b.speed - 10) / 12, 0, 1)
		local count = (2 + 5 * w) * (1 + 0.6 * run)
		local base = CLASS_COLOR[class] or th.hue
		local dust = base:Lerp(floorColor, 0.35)
		-- a pale floor (marble, white tile, lab epoxy) swallows pale dust: push it darker so the puff reads (review F3)
		local lum = 0.3 * floorColor.R + 0.59 * floorColor.G + 0.11 * floorColor.B
		if lum > 0.55 then
			dust = dust:Lerp(Color3.fromRGB(96, 90, 82), math.clamp((lum - 0.55) * 2.5, 0.3, 0.6))
		end
		local up = (n + UP) / 2
		if class == "dust" or class == "grit" or class == "soft" then
			emit(tier, g + UP * 0.25, up, count * (class == "grit" and 0.6 or class == "soft" and 0.4 or 1), dust)
			if w >= 1 or class == "grit" then
				emit(SPECK, g + UP * 0.15, up, 2 + 3 * w, dust:Lerp(WHITE, class == "grit" and 0.3 or 0))
			end
		elseif class == "dirt" then
			emit(tier, g + UP * 0.25, up, count * 0.8, dust)
			emit(CLOD, g + UP * 0.15, up, 2 + 3 * w, floorColor:Lerp(Color3.fromRGB(70, 56, 40), 0.5))
		elseif class == "wood" then
			emit(tier, g + UP * 0.25, up, count * 0.6, dust)
			emit(SPLINTER, g + UP * 0.15, up, 2 + 2 * w, Color3.fromRGB(170, 136, 96))
		elseif class == "metal" then
			emit(tier, g + UP * 0.25, up, count * 0.35, dust)
			if w >= 1.1 and rng:NextNumber() < 0.5 then
				Kit.sparks(g + UP * 0.2, 2, UP, 14, 0.9)
			end
		elseif class == "water" then
			emit(DROPS, g + UP * 0.2, UP, 5 + 6 * w, CLASS_COLOR.water)
			emit(SPRAY, g + UP * 0.2, UP, 2 + 2 * w, CLASS_COLOR.water)
			if flatAround(g, 1.8 * b.scale * math.max(0.6, w)) then -- (a flat ring floats over a stair / ledge edge)
				Kit.floorRing(g, 0.3, 2.6 * b.scale * math.max(0.6, w), 0.6, Color3.fromRGB(200, 214, 220), 0.35, 1)
			end
			if d < 60 then
				Kit.sound("BossStepWet", g, 70, 8, 1.1, 0.6)
			end
		else -- "theme": the boss's own wet (bile, slime)
			emit(DROPS, g + UP * 0.2, UP, 5 + 5 * w, th.hue)
			emit(SPRAY, g + UP * 0.2, UP, 2 + 2 * w, th.hue:Lerp(WHITE, 0.2))
		end
		-- running: a scuff thrown back off the foot
		if run > 0 then
			local back = -(b.root.CFrame.LookVector * Vector3.new(1, 0, 1))
			back = back.Magnitude > 0.1 and back.Unit or Vector3.zAxis
			emit(tier, g + UP * 0.3, (back * 0.9 + UP * 0.5).Unit, 2 + 4 * run * w, dust)
		end
		if class ~= "water" then
			drawMark(b, g, n, floorColor, side)
		end
		local theme = THEMES[th.theme]
		if theme and theme.step then
			theme.step(b, g, count, side)
		end
	end
	-- the tremble: only near, by weight, never past Config Max (lessons/vfx: <= ~0.7 deg inside 18 studs)
	local T = BossFX.Tremble
	if d < T.Range then
		local k = (1 - d / T.Range) * math.min(1, w / 1.6)
		local amp = math.min(T.Max, 0.75 * k) -- (FirstPerson.kick peaks below its pitch arg: measured in Play)
		if amp > 0.03 then
			FirstPerson.kick(-amp, 0, side * amp * 0.6)
		end
	end
	return true
end

-- ------------------------------------------------------------------------------------------------ ACTIONS
-- anim -> what it does: limbs (role names) that gather in the wind-up, hit (s from AnimAt), feet = the gather is dust
-- drawn in to the feet (a leap / lunge / charge), hitFx = what the hit frame adds ("air" / "ground" / "sweep" / "launch"
-- / "roar" / "mouth" / "daze" / "theme" = the ability's own module draws the big hit: only the theme + linger)
local function act(anim: string, kind: string, cfg, model: Model)
	if anim == "Smash" then
		return { limbs = { "RightHand", "LeftHand" }, hit = cfg.Smash.WindUp or 0.85, hitFx = "theme", gather = true }
	elseif anim == "Slash" then
		local hit = (cfg.Syringe and cfg.Syringe.Release) or (cfg.Smash and cfg.Smash.WindUp) or 0.45
		return { limbs = { "RightHand" }, hit = hit, hitFx = "air", gather = true }
	elseif anim == "Slam" then
		return { limbs = { "LeftFoot", "RightFoot" }, hit = (cfg.Slam.Crouch or 0.6) + (cfg.Slam.Air or 0.85), gatherTo = cfg.Slam.Crouch or 0.6, feet = true, hitFx = "theme" }
	elseif anim == "Sweep" or anim == "SweepSwell" or anim == "SweepHollow" then
		local info = Pose.sweepInfo(kind)
		local hand = Pose.sweepSide(kind) < 0 and "LeftHand" or "RightHand"
		return { limbs = { hand }, hit = info.cross, gatherTo = info.w0, hitFx = "sweep", gather = true, plant = info.plant }
	elseif anim == "Spit" then
		return { limbs = { "Head" }, hit = cfg.Spit and cfg.Spit.Release or 0.62, hitFx = "mouth" } -- (Acid.charge = the wind-up)
	elseif anim == "Summon" then
		local hit = (cfg.Nurses and cfg.Nurses.Release) or (cfg.Summon and cfg.Summon.Release) or 1.1
		return { limbs = { "RightHand", "LeftHand" }, hit = hit, hitFx = "ground", gather = true }
	elseif anim == "Howl" then
		return { limbs = { "Head" }, hit = 0.75 + (model:GetAttribute("HowlLead") or 0), hitFx = "breath",
			hold = model:GetAttribute("HowlHold") or 0 }
	elseif anim == "Roar" then
		return { limbs = { "Head" }, hit = 0.35, hitFx = "roar" }
	elseif anim == "Throw" then
		return { limbs = { "RightHand", "LeftHand" }, hit = cfg.Throw and cfg.Throw.WindUp or Pose.ThrowRelease, hitFx = "air", gather = true }
	elseif anim == "Lunge" then
		local L = cfg.Throw and cfg.Throw.Lunge or {}
		return { limbs = { "LeftFoot", "RightFoot" }, hit = (L.Crouch or 0.45) + (L.Air or 0.6), gatherTo = L.Crouch or 0.45, feet = true, hitFx = "theme" }
	elseif anim == "Charge" then
		return { limbs = { "LeftFoot", "RightFoot" }, hit = cfg.Charge and cfg.Charge.WindUp or 0.85, feet = true, hitFx = "launch" }
	elseif anim == "Hook" then
		return { limbs = { "LeftHand" }, hit = Pose.HookRelease or 2.6, hitFx = "air", gather = true }
	elseif anim == "Haul" then
		return { limbs = { "RightHand" }, hit = Pose.HaulHit or 1.35, hitFx = "ground", gather = true }
	elseif anim == "Quake" then
		return { limbs = { "RightHand" }, hit = Pose.QuakeSlam or 1.2, hitFx = "theme" } -- (WardenQuake's charge head is the gather)
	elseif anim == "Stun" then
		return { limbs = { "Head" }, hit = 0.05, hitFx = "daze" }
	end
	return nil
end

-- the gather on a limb: a hot core + a wide soft bloom (k = w^1.6) + motes drawn in to it; glow discipline: one core and
-- a few echoes, never a particle wall, never red (theme colours)
-- returns the emitter list ({ e, rate, _, size0, size1 }), the host to destroy, and fn() -> where it sits now
local function gatherOn(b, part: BasePart, isFoot: boolean)
	local th, s = b.fx, b.scale
	local hot = th.charge or th.hue -- (a saturated charge colour: a pale hue gathers as a beige haze, review F4)
	local list = {}
	if isFoot then
		-- dust drawn in along the floor to the feet (the crouch before a leap / lunge / charge): a Disc host round him
		local g = Kit.host(CFrame.new((ground(b.root.Position, 12))), nil, Vector3.new(9 * s, 0.2, 9 * s))
		local e = Kit.emitter({
			Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(150, 142, 130):Lerp(th.hue, 0.15)), LightEmission = 0.05,
			LightInfluence = 0.6, Size = seq(0, 1.8, 1, 0.6), Transparency = seq(0, 1, 0.3, 0.66, 1, 1),
			Lifetime = NumberRange.new(0.5, 0.6), Speed = NumberRange.new(7 * s, 8 * s), Shape = Enum.ParticleEmitterShape.Disc,
			ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
		}, "2x2")
		e.Parent = g
		table.insert(list, { e, 30 })
		return list, g, function()
			return (ground(b.root.Position, 12)) + Vector3.new(0, 0.3, 0)
		end
	end
	local a = Instance.new("Attachment")
	a.Name = "PresenceGather"
	-- the fist / mouth itself (a tip attachment sits under a knuckle-walker's hand, in the floor: Play 2026-12-19)
	a.Position = part.Name == "Head" and Vector3.new(0, -part.Size.Y * 0.2, -part.Size.Z * 0.5) or Vector3.zero
	a.Parent = part
	-- the motes come in off a ~5-stud shell: a local ball host moved onto the limb every frame
	local shell = Kit.host(CFrame.new(a.WorldPosition), nil, Vector3.one * 5 * s)
	shell.Shape = Enum.PartType.Ball
	local core = Kit.emitter({
		Texture = TEX.flare, Color = ColorSequence.new(WHITE:Lerp(th.core, 0.5), hot), LightEmission = 1, LightInfluence = 0,
		Size = seq(0, 0.5 * s, 1, 0.3 * s), Transparency = seq(0, 0.2, 1, 1), Lifetime = NumberRange.new(0.12, 0.18),
		Speed = NumberRange.new(0, 0), LockedToPart = true, ZOffset = 1.5,
	})
	core.Parent = a
	local bloom = Kit.emitter({
		Texture = GLOW, Color = ColorSequence.new(hot), LightEmission = 1, LightInfluence = 0,
		Size = seq(0, 2.2 * s, 1, 2.6 * s), Transparency = seq(0, 0.3, 1, 1), Lifetime = NumberRange.new(0.2, 0.3),
		Speed = NumberRange.new(0, 0), LockedToPart = true, ZOffset = 1.2,
	})
	bloom.Parent = a
	local motes = Kit.emitter({
		Texture = TEX.needle, Color = ColorSequence.new(hot, th.core), LightEmission = 1, LightInfluence = 0,
		Size = seq(0, 0.05, 0.6, 0.22 * s, 1, 0), Transparency = seq(0, 0.6, 0.5, 0.05, 1, 0.4),
		Rotation = NumberRange.new(90, 90), Orientation = Enum.ParticleOrientation.VelocityParallel,
		Lifetime = NumberRange.new(0.32, 0.42), Speed = NumberRange.new(6 * s, 8 * s), Shape = Enum.ParticleEmitterShape.Sphere,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	})
	motes.Parent = shell
	table.insert(list, { core, 30, false, 0.25 * s, 1.1 * s })
	table.insert(list, { bloom, 12, false, 1.6 * s, 4.5 * s })
	table.insert(list, { motes, 34 })
	return list, { a, shell }, function()
		return a.WorldPosition
	end
end

local function linger(b, pos: Vector3, n: number)
	emit(HAZE, pos, UP, n, Color3.fromRGB(150, 144, 136):Lerp(b.fx.hue, 0.35))
end

local function hitFx(b, spec, limbs: { BasePart })
	local th, s = b.fx, b.scale
	local p = limbs[1] and (limbs[1].Name == "Head" and b.mouth and b.mouth.WorldPosition or tip(limbs[1])) or b.root.Position
	local g, n, hit = ground(p, 14)
	local fxk = spec.hitFx
	local felt = Kit.felt(p, 22)
	if fxk == "air" then
		Kit.flash(p, th.hue, 1.6, 11, 0.28)
		Kit.airRing(p, 0.4 * s, 3.6 * s, 0.3, th.core, 0.35)
		emit(themeMotes(b), p, b.root.CFrame.LookVector, 10)
		linger(b, p, 3)
	elseif fxk == "ground" then
		Kit.flash(g + UP, th.hue, 2, 13, 0.32)
		Kit.floorRing(g, 0.8, 6 * s, 0.5, th.core, 0.5, 1.6)
		emit(SKIRT, g + UP * 0.4, n, 8, Color3.fromRGB(140, 132, 120):Lerp(th.hue, 0.15))
		if hit and hit.Instance:IsA("BasePart") then
			Kit.chunks(g + UP * 0.3, 4, 0.55, (hit.Instance :: BasePart).Color, (hit.Instance :: BasePart).Material, UP)
		end
		emit(themeMotes(b), g + UP, UP, 10)
		linger(b, g + UP * 1.2, 5)
		if felt > 0 then
			FirstPerson.kick(-0.6 * felt, 0, 0)
		end
	elseif fxk == "sweep" then
		-- Boss/Sweep draws the trails + the ripple at the cross: add the flash on the hand, the skirt off his feet, the haze
		local extra = b.cfg.Sweep and b.cfg.Sweep.Look and b.cfg.Sweep.Look.Extra
		if not extra then
			Kit.flash(p, th.hue, 1.5, 10, 0.24)
		end
		local rg = ground(b.root.Position, 12)
		emit(SKIRT, rg + UP * 0.4, UP, 6, Color3.fromRGB(140, 132, 120):Lerp(th.hue, 0.15))
		emit(themeMotes(b), p, b.root.CFrame.LookVector, 8)
		linger(b, p, 3)
	elseif fxk == "launch" then
		local back = -(b.root.CFrame.LookVector * Vector3.new(1, 0, 1))
		back = back.Magnitude > 0.1 and back.Unit or Vector3.zAxis
		local rg = ground(b.root.Position, 12)
		emit(SKIRT, rg + UP * 0.4, (back + UP * 0.4).Unit, 10, Color3.fromRGB(140, 132, 120))
		Kit.floorRing(rg, 0.6, 5 * s, 0.4, Color3.fromRGB(210, 200, 184), 0.4, 1)
		emit(PEBBLE, rg + UP * 0.3, (back + UP).Unit, 6)
	elseif fxk == "roar" then
		-- the roar: a breath blast pushed FORWARD out of the mouth for ~1.3 s (a world host aimed along his facing, not the
		-- head's look: the roar pose tips the head up and sprayed it over his back), body-sized; a shock ring off the mouth,
		-- a dust ring rolling out on the floor and a light pulse. (Was a faint puff: lead check 2026-12-19.)
		local br = BREATH[th.breath or "vapour"] or BREATH.vapour
		local fwd = b.root.CFrame.LookVector
		fwd = (Vector3.new(fwd.X, 0, fwd.Z).Unit + UP * 0.12).Unit
		if b.mouth and particlesOn() then
			local host = Kit.host(Fx.facing(b.mouth.WorldPosition, fwd), 4)
			local e = br:Clone()
			e.Speed = NumberRange.new(12, 18)
			e.SpreadAngle = Vector2.new(14, 14)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5 * s), NumberSequenceKeypoint.new(1, 3.2 * s) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(0.4, 0.6),
				NumberSequenceKeypoint.new(1, 1) })
			e.Drag = 2
			e.EmissionDirection = Enum.NormalId.Top
			e.Parent = host
			e.Rate = 34 * Quality.scale()
			e.Enabled = true
			if th.breath == nil and b.kind == "Behemoth" then
				e.Color = ColorSequence.new(Color3.fromRGB(196, 190, 182))
			end
			local follow = RunService.Heartbeat:Connect(function()
				if b.mouth and b.mouth.Parent then
					host.CFrame = Fx.facing(b.mouth.WorldPosition, fwd)
				end
			end)
			task.delay(1.3, function()
				e.Enabled = false
				follow:Disconnect()
			end)
			Kit.airRing(b.mouth.WorldPosition + fwd * 1.5 * s, 0.6 * s, 4.5 * s, 0.4, th.core, 0.4)
		end
		local rg = ground(b.root.Position, 12)
		emit(SKIRT, rg + UP * 0.4, UP, 14, Color3.fromRGB(140, 132, 120))
		Kit.floorRing(rg, 1.5 * s, 9 * s, 0.7, Color3.fromRGB(150, 142, 128):Lerp(th.hue, 0.2), 0.4, 1)
		if b.head then
			Kit.flash(b.head.Position, th.hue, 1.8, 16, 0.9)
		end
	elseif fxk == "breath" then
		if b.mouth then
			local br = BREATH[th.breath or "vapour"] or BREATH.vapour
			emit(br, b.mouth.WorldPosition, b.head and b.head.CFrame.LookVector or UP, 10)
		end
	elseif fxk == "mouth" then
		-- the spit pop: a ring + a puff out of the mouth along his facing (the head's look tips with the pose)
		local fwd = b.root.CFrame.LookVector
		Kit.flash(p, th.hue, 1.4, 10, 0.25)
		Kit.airRing(p + fwd * 0.8 * s, 0.3 * s, 2.4 * s, 0.28, th.core, 0.4)
		emit(BREATH[th.breath or "bile"] or BREATH.bile, p, fwd, 14)
	elseif fxk == "daze" then
		if b.head then
			local e = moteTpl(th.hue, th.core, 0)
			e.Speed = NumberRange.new(1, 2)
			e.SpreadAngle = Vector2.new(180, 30)
			e.Parent = att(b.head, Vector3.new(0, b.head.Size.Y * 0.7, 0))
			e.Rate = 14 * Quality.scale()
			e.Enabled = particlesOn()
			task.delay(1.5, function()
				e.Enabled = false
				task.delay(1.5, function()
					local a = e.Parent
					e:Destroy()
					if a then
						a:Destroy()
					end
				end)
			end)
		end
	else -- "theme": the ability's own module drew the hit; his theme's motes + a lingering haze
		emit(themeMotes(b), g + UP, UP, 12)
		linger(b, g + UP * 1.2, 5)
	end
end

local function onAction(b)
	local model = b.model
	if b.actStop then
		b.actStop()
		b.actStop = nil
	end
	local anim = model:GetAttribute("Anim")
	local at = model:GetAttribute("AnimAt")
	if type(anim) ~= "string" or type(at) ~= "number" or b.dead then
		return
	end
	local spec = act(anim, b.kind, b.cfg, model)
	if not spec or not Kit.near(b.root.Position, FAR) then
		return
	end
	local offset = math.max(0, workspace:GetServerTimeNow() - at)
	if offset > spec.hit + 0.5 then
		return -- (joined late: the moment has passed)
	end
	local limbs = {}
	for _, n in spec.limbs do
		local p = model:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			table.insert(limbs, p)
		end
	end
	local gathers = {}
	if (spec.gather or spec.feet) and particlesOn() then
		for i, p in limbs do
			if spec.feet and i > 1 then
				break -- (one floor gather under both feet)
			end
			local list, host, where = gatherOn(b, p, spec.feet == true)
			table.insert(gathers, { list = list, host = host, where = where })
		end
	end
	local gatherEnd = spec.gatherTo or spec.hit
	local fired = false
	local function cleanup()
		for _, g in gathers do
			for _, x in g.list do
				x[1].Enabled = false
			end
			local hosts = typeof(g.host) == "Instance" and { g.host } or g.host
			task.delay(0.6, function()
				for _, h in hosts do
					if h.Parent then
						h:Destroy()
					end
				end
			end)
		end
		gathers = {}
	end
	b.actStop = Kit.timeline(spec.hit + 0.3 - offset, function(_, tl)
		local t = offset + tl
		if not model.Parent or model:GetAttribute("AnimAt") ~= at or model:GetAttribute("DeadAt") then
			cleanup()
			return
		end
		local w = math.clamp(t / math.max(gatherEnd, 0.05), 0, 1)
		local k = w ^ 1.6
		local live = t < gatherEnd - 0.04
		local scale = Quality.scale()
		for _, g in gathers do
			-- the shell / floor disc rides the limb (or sits under him while he crouches)
			local host = typeof(g.host) == "Instance" and g.host or g.host[2]
			if live and host and host.Parent then
				host.CFrame = CFrame.new(g.where())
			end
			for _, x in g.list do
				local e = x[1]
				e.Enabled = live
				e.Rate = x[2] * (0.25 + 0.75 * k) * scale
				if x[4] then
					local sz = x[4] + (x[5] - x[4]) * k
					e.Size = seq(0, sz, 1, sz * 0.7)
				end
			end
		end
		if not fired and t >= spec.hit then
			fired = true
			cleanup()
			hitFx(b, spec, limbs)
		end
	end, cleanup)
end

-- ------------------------------------------------------------------------------------------------ PRESENCE: build
local function findEyes(b): { Vector3 }
	-- designed eyes (any part named *Eye*, Patient's PatientEyes too) else two spots on the head's front
	local head = b.head
	local found = {}
	for _, d in b.model:GetDescendants() do
		if d:IsA("BasePart") and d.Name:find("Eye") and #found < 2 then
			table.insert(found, d)
		end
	end
	return found
end

local function eyeTrails(b)
	local head = b.head
	if not head then
		return
	end
	local s = b.scale
	local spots = {}
	local eyes = findEyes(b)
	if #eyes >= 1 then
		for _, e in eyes do
			table.insert(spots, { e, Vector3.zero })
		end
	else
		for _, x in { -0.22, 0.22 } do
			table.insert(spots, { head, Vector3.new(x * head.Size.X, head.Size.Y * 0.08, -head.Size.Z * 0.49) })
		end
	end
	for _, sp in spots do
		local a0 = att(sp[1], sp[2] + Vector3.new(0, 0.06 * s, 0), "EyeTrail")
		local a1 = att(sp[1], sp[2] - Vector3.new(0, 0.06 * s, 0), "EyeTrail")
		local t = Instance.new("Trail")
		t.Name = "PresenceEye"
		t.Attachment0, t.Attachment1 = a0, a1
		t.Lifetime, t.MinLength, t.FaceCamera = 0.22, 0.03, true
		t.LightEmission, t.LightInfluence, t.Brightness = 1, 0, 2
		t.Color = ColorSequence.new(WHITE:Lerp(b.fx.eye, 0.6), b.fx.eye)
		t.Transparency = seq(0, 0.15, 1, 1)
		t.WidthScale = seq(0, 1, 1, 0.25)
		t.Enabled = false
		t.Parent = sp[1]
		table.insert(b.eyes, t)
	end
end

local function coatEmitters(b)
	-- the hem: the lowest coat parts (attr Layer "Coat" or *coat* in the name), else the hips
	local coat = {}
	for _, d in b.model:GetDescendants() do
		if d:IsA("BasePart") and (d:GetAttribute("Layer") == "Coat" or d.Name:lower():find("coat")) then
			table.insert(coat, d)
		end
	end
	table.sort(coat, function(x, y)
		return x.Position.Y < y.Position.Y
	end)
	if #coat == 0 and b.lower then
		coat = { b.lower }
	end
	for i = 1, math.min(2, #coat) do
		local e = stream(b, coat[i], {
			Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(150, 140, 126)), LightEmission = 0.05, LightInfluence = 0.7,
			Size = seq(0, 0.4, 1, 1.8), Transparency = seq(0, 0.6, 1, 1), Lifetime = NumberRange.new(0.8, 1.2),
			Speed = NumberRange.new(0.5, 1.5), Acceleration = Vector3.new(0, -1, 0), Drag = 1.5, Rotation = NumberRange.new(0, 360),
		}, 0, "2x2", true)
		if e then
			table.insert(b.coat, e)
		end
	end
end

function Presence.track(model: Model, cfg)
	local kind = model:GetAttribute("BossKind")
	local fx = BossFX.kind(kind)
	if not fx or live[model] then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local head = model:FindFirstChild("Head")
	local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
	local b = {
		model = model, kind = kind, cfg = cfg or BossConfig.kind(kind), fx = fx, root = root, head = head,
		torso = torso or root, lower = model:FindFirstChild("LowerTorso"),
		hands = { model:FindFirstChild("LeftHand"), model:FindFirstChild("RightHand") },
		scale = math.clamp(model:GetExtentsSize().Y / 6, 0.8, 2.4), --[[ body size, not GetScale: the rigs are built big at scale 1 ]] emitters = {}, ticks = {}, parts = {}, floorHosts = {}, bodyHosts = {}, eyes = {}, coat = {}, marks = {},
		conns = {}, speed = 0, lastPos = root.Position, lastLook = head and head.CFrame.LookVector or root.CFrame.LookVector,
		lastYaw = root.CFrame.LookVector, eyeOn = false, nextBreath = os.clock() + 1, nextTurn = 0,
	}
	live[model] = b
	b.mouth = head and att(head, Vector3.new(0, -head.Size.Y * 0.22, -head.Size.Z * 0.5), "PresenceMouth")
	local theme = THEMES[fx.theme]
	if theme and theme.aura then
		local ok, err = pcall(theme.aura, b)
		if not ok then
			warn("[Presence] " .. tostring(kind) .. " aura: " .. tostring(err))
		end
	end
	eyeTrails(b)
	if fx.coat then
		coatEmitters(b)
	end
	-- a charge: a dust trail off his feet while the Charging attr is on
	b.trail = stream(b, floorHost(b, Vector3.new(2.5, 0.3, 2.5) * b.scale), {
		Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(140, 132, 120)), LightEmission = 0.05, LightInfluence = 0.65,
		Size = seq(0, 1.2, 1, 4), Transparency = seq(0, 0.55, 0.5, 0.75, 1, 1), Lifetime = NumberRange.new(0.9, 1.4),
		Speed = NumberRange.new(1, 3), Acceleration = Vector3.new(0, 0.8, 0), Drag = 2, Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-20, 20), Shape = Enum.ParticleEmitterShape.Box,
	}, 0, "2x2")
	local function act()
		local ok, err = pcall(onAction, b)
		if not ok then
			warn("[Presence] action: " .. tostring(err))
		end
	end
	table.insert(b.conns, model:GetAttributeChangedSignal("AnimAt"):Connect(act))
	act() -- (the intro roar is set before tracking starts: catch an action already under way; onAction skips a late one)
end

-- ------------------------------------------------------------------------------------------------ PRESENCE: the loop
local floorTick = 0
local function frame(dt: number)
	if not next(live) then
		return
	end
	local cam = camPos()
	local now = os.clock()
	local parts = particlesOn()
	local q = Quality.scale()
	floorTick += dt
	local floorNow = floorTick > 0.1
	if floorNow then
		floorTick = 0
	end
	for model, b in live do
		local root = b.root
		if not root.Parent then
			continue
		end
		local pos = root.Position
		local flat = (pos - b.lastPos) * Vector3.new(1, 0, 1)
		b.lastPos = pos
		b.speed += (flat.Magnitude / math.max(dt, 1e-3) - b.speed) * math.min(1, dt * 6)
		local d = (cam - pos).Magnitude
		local near = d < FAR and not b.dead
		local rage = model:GetAttribute("Rage") == true
		-- streams on / off + their rates
		local on = near and parts
		for _, x in b.emitters do
			local e = x[1]
			if x[2] > 0 then
				e.Enabled = on
				e.Rate = x[2] * q * (rage and 1.5 or 1)
			end
		end
		if not near then
			for _, t in b.eyes do
				t.Enabled = false
			end
			for _, e in b.coat do
				e.Enabled = false
			end
			if b.trail then
				b.trail.Enabled = false
			end
			for _, fn in b.ticks do
				fn(dt, now, false)
			end
			continue
		end
		-- eye trails: fast head turns (+ fast lunges)
		local look = b.head and b.head.CFrame.LookVector or root.CFrame.LookVector
		local turn = math.deg(math.acos(math.clamp(look:Dot(b.lastLook), -1, 1))) / math.max(dt, 1e-3)
		b.lastLook = look
		b.headTurn = (b.headTurn or 0) + (turn - (b.headTurn or 0)) * math.min(1, dt * 12)
		local E = BossFX.EyeTurn
		if b.eyeOn then
			b.eyeOn = b.headTurn > E.Off or b.speed > 20
		else
			b.eyeOn = b.headTurn > E.On or b.speed > 24
		end
		for _, t in b.eyes do
			t.Enabled = b.eyeOn
		end
		-- turn debris: a hard turn on the move kicks grit off the outer foot
		local yawLook = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		if yawLook.Magnitude > 0.1 then
			yawLook = yawLook.Unit
			local yr = math.deg(math.asin(math.clamp(b.lastYaw:Cross(yawLook).Y, -1, 1))) / math.max(dt, 1e-3)
			b.lastYaw = yawLook
			if math.abs(yr) > 110 and b.speed > 4 and now > b.nextTurn and parts then
				b.nextTurn = now + 0.35
				local foot = model:FindFirstChild(yr > 0 and "RightFoot" or "LeftFoot")
				if foot then
					local g = ground(foot.Position, 6)
					local out = (root.CFrame.RightVector * (yr > 0 and 1 or -1) + UP * 0.6).Unit
					emit(CLOUD.m, g + UP * 0.3, out, 3 + 3 * b.fx.weight, CLASS_COLOR.dust)
					emit(SPECK, g + UP * 0.2, out, 4, CLASS_COLOR.dust)
				end
			end
		end
		-- shaped-emitter hosts ride his chest; the charge trail + floor hosts follow him on the floor
		for _, h in b.bodyHosts do
			h.CFrame = b.torso.CFrame
		end
		if floorNow then
			local g = ground(pos, 14)
			for _, h in b.floorHosts do
				h.CFrame = CFrame.new(g + Vector3.new(0, h.Size.Y / 2, 0))
			end
		end
		if b.trail then
			local charging = model:GetAttribute("Charging") == true
			b.trail.Enabled = parts and (charging or b.speed > 20)
			b.trail.Rate = (charging and 38 or 14) * q
		end
		-- coat hem dust: by speed
		local ck = math.clamp((b.speed - 4) / 10, 0, 1)
		for _, e in b.coat do
			e.Enabled = parts and ck > 0
			e.Rate = 12 * ck * q
		end
		-- breath: an exhale out of the mouth, faster running, faster raging
		local br = b.fx.breath and BREATH[b.fx.breath]
		if br and b.mouth and now >= b.nextBreath then
			local running = model:GetAttribute("Running") == true or b.speed > 12
			b.nextBreath = now + (running and 1.05 or 2.5) * (rage and 0.8 or 1) + rng:NextNumber() * 0.5
			emit(br, b.mouth.WorldPosition, (look + Vector3.new(0, -0.25, 0)).Unit, running and 5 or 4)
		end
		for _, fn in b.ticks do
			fn(dt, now, true)
		end
	end
end

-- ------------------------------------------------------------------------------------------------ ENTRANCE / DEATH
local function waitFor(model: Model)
	local t0 = os.clock()
	while not live[model] and os.clock() - t0 < 3 and model.Parent do
		task.wait(0.1)
	end
	return live[model]
end

-- Intro: a dust cloud rolling out of his feet, a light pulse in his colour, his theme's own arrival (the roar breath
-- comes from his Roar clip through the actions)
function Presence.entrance(model: Model)
	local b = waitFor(model)
	if not b or not Kit.near(b.root.Position, 140) then
		return
	end
	local g = ground(b.root.Position, 14)
	local s = b.scale
	DustPuff.at(g + UP * 0.6, UP, "large")
	emit(SKIRT, g + UP * 0.5, UP, 14, Color3.fromRGB(140, 132, 120):Lerp(b.fx.hue, 0.1))
	Kit.flash(b.torso.Position + UP * 2 * s, b.fx.hue, 2.6, 18, 1.1)
	local theme = THEMES[b.fx.theme]
	if theme and theme.enter then
		local ok, err = pcall(theme.enter, b, g)
		if not ok then
			warn("[Presence] enter: " .. tostring(err))
		end
	end
end

-- Dead: his aura lets go (a last burst rising, every stream off, the eyes out), then at the fall (2.2 s, the
-- server's Fall dust) his theme's own release on the floor where he lands
function Presence.dead(model: Model)
	local b = live[model]
	if not b or b.dead then
		return
	end
	b.dead = true
	if b.actStop then
		b.actStop()
		b.actStop = nil
	end
	for _, x in b.emitters do
		x[1].Enabled = false
	end
	for _, t in b.eyes do
		t.Enabled = false
	end
	local near = Kit.near(b.root.Position, FAR)
	if near then
		emit(themeMotes(b), b.torso.Position, UP, 16)
	end
	local theme = THEMES[b.fx.theme]
	task.delay(2.2, function()
		if not near or not b.root.Parent then
			return
		end
		local g = ground(b.root.Position + b.root.CFrame.LookVector * 2, 14)
		emit(HAZE, g + UP, UP, 6, Color3.fromRGB(150, 144, 136):Lerp(b.fx.hue, 0.3))
		if theme and theme.release then
			local ok, err = pcall(theme.release, b, g)
			if not ok then
				warn("[Presence] release: " .. tostring(err))
			end
		end
	end)
end

function Presence.untrack(model: Model)
	local b = live[model]
	live[model] = nil
	if not b then
		return
	end
	if b.actStop then
		b.actStop()
	end
	for _, c in b.conns do
		c:Disconnect()
	end
	for _, x in b.emitters do
		local e = x[1]
		e.Enabled = false
		task.delay(3, function()
			local a = e.Parent
			e:Destroy()
			if a and a:IsA("Attachment") and a.Name ~= "Attachment" then
				a:Destroy()
			end
		end)
	end
	for _, t in b.eyes do
		t:Destroy()
	end
	if b.torch then
		for _, x in b.torch.beams do
			x[1]:Destroy()
		end
		if b.torch.own then
			b.torch.a1:Destroy() -- (his own torch light stays his)
		elseif b.torch.light then
			b.torch.light:Destroy()
		end
		b.torch = nil
	end
	task.delay(3, function()
		for _, p in b.parts do
			if p.Parent then
				p:Destroy()
			end
		end
	end)
	for _, list in b.marks do
		for _, p in list do
			local host = p:IsA("ImageLabel") and p:FindFirstAncestorWhichIsA("BasePart") or p
			if host and host.Parent then
				task.delay(2, host.Destroy, host)
			end
		end
	end
	if b.mouth then
		b.mouth:Destroy()
	end
	if b.moteTpl then
		-- (its emit pool is keyed by this template: free the slots too, or 8 attachments a boss stay on Fx.host)
		local pool = pools[b.moteTpl]
		if pool then
			pools[b.moteTpl] = nil
			task.delay(3, function()
				for _, slot in pool.list do
					slot[1]:Destroy()
				end
			end)
		end
		b.moteTpl:Destroy()
	end
end

-- Studio numbers (the command bar's _G is not the client's): workspace attr DevPresence on this client, once a
-- second: per boss emitters / alive particles / lights, + the loop's own cost in ms a frame
local STUDIO = RunService:IsStudio()
local cost, frames, lastReport = 0, 0, 0
RunService.Heartbeat:Connect(function(dt)
	if not STUDIO then
		frame(dt)
		return
	end
	local t0 = os.clock()
	frame(dt)
	cost += os.clock() - t0
	frames += 1
	local now = os.clock()
	if now - lastReport < 1 then
		return
	end
	local out = { string.format("loop %.3f ms/frame", cost / math.max(frames, 1) * 1000) }
	cost, frames, lastReport = 0, 0, now
	for model, b in live do
		local rate = 0
		for _, x in b.emitters do
			if x[1].Enabled then
				rate += x[1].Rate * x[1].Lifetime.Max
			end
		end
		local lights = 0
		for _, d in model:GetDescendants() do
			if d:IsA("Light") and d.Enabled then
				lights += 1
			end
		end
		table.insert(out, string.format("%s emitters=%d alive~%d lights(model)=%d eyes=%s speed=%.1f marks=%d",
			b.kind, #b.emitters, rate, lights, tostring(b.eyeOn), b.speed, #b.marks))
	end
	workspace:SetAttribute("DevPresence", table.concat(out, "\n"))
end)

return Presence
