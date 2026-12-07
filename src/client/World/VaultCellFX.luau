-- The Vault Cell's build-up, release and ready VFX (user 2026-12-07: "more lighting and effects as it's progressing
-- through the countdown ... alarms as it's almost done, flickering lights more intense, voltage"). World/VaultCell runs
-- the machine's moves and calls in here; everything is in machine space (front -Z, floor y 0) off m.at.
--
-- One timeline, w = 0..1 over the timer, on an ease-in curve k = w^1.6 (tension builds, never plateaus):
--   ANTICIPATION (w < 0.35): the room dims to 45 % and takes the element's tint, the door seam's energy ring wakes
--     (scrolling filaments), coolant boils, rare small arcs tube -> seam, cold fog creeps over the floor, motes rise.
--   BUILD (0.35 - 0.75): arcs come faster and longer (tube -> tube, lamp -> tube), the vents blow steam at 0.35 and
--     0.65, the seam swirl (Blender coil, ForceField) spins up, the room lamps start to stutter, the beacon speeds up.
--   ALARM (whole run, user 2026-12-07 "room alarms going off, spinning red, room keeps flickering", then "too much alarm
--     noise and red spinning, only 1 at the back wall"): ONE red rotating beacon high on the back wall (a clone of the
--     bunker's Beacon, a SpotLight + two light shafts) spins up as the door shuts, faster as it builds; every lamp
--     flickers on its own + whole-room blinks; one klaxon blast for the last ~3 s (no loop).
--   CLIMAX (last CLIMAX s): the emergency light pulses, every lamp strobes irregularly, two big counter-
--     rotating energy coils wrap the machine, beacon light shafts sweep the walls, arcs nearly continuous with
--     crackle flipbooks + sparks on their ends, the camera trembles near it; the last 0.35 s every arc converges on
--     the bore.
--   RELEASE (World/VaultCell blast): two shock rings (Blender ring mesh, floor + door), a light surge on every lamp, vent
--     blasts, then everything bleeds off in ~1 s while the gun lifts out.
--   READY: three light trails orbit the upgraded gun, motes drift off it, a soft shaft holds it up.
-- Per element (World/VaultCellThemes): each theme swaps the textures, colours, room-lamp behaviour, floor ring, living
-- layers, secondary bursts, converge and release on this same base (Electric volts, Ice frost + floor flood, Fire
-- flames + embers + smoke, Metal grinder sparks + magnet shards + brownouts).
-- Arcs reuse FX/Lightning (jagged core + halo + forks, re-formed 22x/s, one lamp only). Textures: tools/fx/vault_tex.py,
-- meshes: tools/fx/vault_meshes.py (assets/ids.md). All of it skips while the camera is > CULL studs away.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Lightning = require(script.Parent.Parent.FX.Lightning)
local Themes = require(script.Parent.VaultCellThemes)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local VaultCellFX = {}

local player = Players.LocalPlayer
local rng = Random.new()

local TEX = {
	energy = "rbxassetid://75662060254457", -- flowing filaments, grey on black (vault_tex.py)
	shock = "rbxassetid://128003806311039", -- ring cross-section, hot outer rim
	glow = "rbxassetid://16171607099",
	shaft = "rbxassetid://80374982610574", -- soft light shaft (World/Mist lamps)
	wisps = "rbxassetid://13013256540", -- 4x4 curling smoke (gun smoke)
}
-- the meshes' own size in mesh units (MeshPart.MeshSize after import): SpecialMesh.Scale = wanted size / this
local MESH = {
	coil = { id = "rbxassetid://71144458555000", size = Vector3.new(2, 1.008, 2) }, -- VaultCoil: 2.5-turn ribbon, r 1, h 1
	ring = { id = "rbxassetid://75153176834513", size = Vector3.new(2, 0.001, 2) }, -- VaultRing: flat ring, r 1, inner 0.62
}
local CULL = 80
local CLIMAX = 3.6 -- s: the climax is the timer's last CLIMAX s (the run is 11 s since 2026-12-07)
local CONVERGE = 0.5 -- s: everything pulls onto the door hub for the last CONVERGE s
local RED = Color3.fromRGB(255, 34, 22)
local AMBER = Color3.fromRGB(255, 160, 48) -- the top lamp's own colour (World/VaultCell)
local SEAM_N = 36
-- per upgrade tier: drama = intensity multiplier on k (arcs, particles, rings, coils, sound), climax = x CLIMAX,
-- shake = x the camera tremble (and its reach), blast = x the release's bursts / rings / surge
local TIER = {
	{ drama = 1, climax = 1, shake = 1, reach = 18, blast = 1 },
	{ drama = 1.25, climax = 1.35, shake = 1.3, reach = 24, blast = 1.35 },
	{ drama = 1.55, climax = 1.75, shake = 1.7, reach = 32, blast = 1.8 },
}
-- the visible seam: just outside the shut door's edge (r ~2.0), in front of the body's collar (z -2.0..-2.13); the door
-- itself covers r < 2 down to z -2.62 and its hub sticks out to z -3.6 (measured in Play: a ring at the SealRing
-- marker, r 1.58 z -2.22, sat inside the door)
local SEAM_R, SEAM_DZ = 2.08, -0.45 -- radius; z offset from the bore centre
local HUB_DZ = -1.75 -- the door hub's front (converge target)
local ICE = Color3.fromRGB(143, 227, 255)
local WHITE = Color3.new(1, 1, 1)

-- the energy's body colour: the element hue pushed to >= 0.8 saturation. Pale element colours (Electric 176,146,255)
-- burn to white under additive blending + ForceField glow, so bodies use this and only the thin core goes pale.
local function body(col: Color3): Color3
	local h, s, v = col:ToHSV()
	return Color3.fromHSV(h, math.max(s, 0.8), math.max(v, 0.9))
end

local function keys(...)
	local list = {}
	for i = 1, select("#", ...), 2 do
		table.insert(list, NumberSequenceKeypoint.new((select(i, ...)), (select(i + 1, ...))))
	end
	return NumberSequence.new(list)
end

-- the shared emitters' look before a theme touches it: each begin resets to this, then applies its theme
local DEFAULT_KEYS = {
	"Texture", "FlipbookLayout", "FlipbookMode", "Color", "LightEmission", "LightInfluence", "Brightness", "Size",
	"Transparency", "Acceleration",
}
local function snapshot(e: ParticleEmitter)
	local d = {}
	for _, key in DEFAULT_KEYS do
		d[key] = (e :: any)[key]
	end
	return d
end
local function apply(e: ParticleEmitter, base, over)
	for key, value in base do
		(e :: any)[key] = value
	end
	for key, value in over or {} do
		(e :: any)[key] = value
	end
end

local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

local function near(m, dist: number): boolean
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - m.at.Position).Magnitude < dist
end

-- BUILD ----------------------------------------------------------------------------------------------------------------
local function att(m, local_: Vector3, dir: Vector3?): Attachment
	local a = Instance.new("Attachment")
	a.Parent = Fx.host
	if dir then
		a.WorldCFrame = Fx.facing(m.at * local_, m.at:VectorToWorldSpace(dir))
	else
		a.WorldPosition = m.at * local_
	end
	table.insert(m.fx.atts, a)
	return a
end

local function beam(a0, a1, texture: string?, parent: Instance): Beam
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.FaceCamera, b.Segments = true, 1
	b.LightEmission, b.LightInfluence = 1, 0
	b.Width0, b.Width1 = 0, 0
	b.Transparency = NumberSequence.new(1)
	if texture then
		b.Texture, b.TextureMode, b.TextureLength = texture, Enum.TextureMode.Wrap, 1.2
	end
	b.Parent = parent
	return b
end

-- a ForceField-material mesh: the material animates the texture by itself, so energy flows over it for free
local function fieldMesh(m, mesh, texture: string): Part
	local p = Instance.new("Part")
	p.Size = Vector3.one * 0.2
	p.Material = Enum.Material.ForceField
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	local sm = Instance.new("SpecialMesh")
	sm.MeshType = Enum.MeshType.FileMesh
	sm.MeshId, sm.TextureId = mesh.id, texture
	p:SetAttribute("Natural", mesh.size)
	sm.Parent = p
	p.Parent = Fx.folder
	table.insert(m.fx.parts, p)
	return p
end

-- tint a field mesh: ForceField on a SpecialMesh takes its colour from SpecialMesh.VertexColor (Part.Color is ignored ->
-- grey haze); values above 1 make it glow hotter
local function tint(p: Part, col: Color3, gain: number)
	local sm = p:FindFirstChildOfClass("SpecialMesh")
	if sm then
		sm.VertexColor = Vector3.new(col.R, col.G, col.B) * gain
	end
end

-- size a field mesh: radius across (X/Z) and height (Y), in studs
local function shape(p: Part, radius: number, height: number)
	local n = p:GetAttribute("Natural")
	local sm = p:FindFirstChildOfClass("SpecialMesh")
	if sm and typeof(n) == "Vector3" then
		sm.Scale = Vector3.new(radius * 2 / n.X, height / math.max(n.Y, 0.01), radius * 2 / n.Z)
	end
end

-- a beam helix round the up axis on its own carrier part (move the part, the attachments ride along): ForceField is a
-- fresnel material, bright on its grazing edges and nearly invisible where it faces the camera, so the coils seen
-- from the front need beams (FaceCamera, additive) along the same path
local function helix(m, radius: number, height: number, turns: number, segs: number)
	local carrier = Instance.new("Part")
	carrier.Anchored, carrier.CanCollide, carrier.CanTouch, carrier.CanQuery, carrier.Transparency = true, false, false, false, 1
	carrier.Size = Vector3.one * 0.2
	carrier.Parent = Fx.folder
	table.insert(m.fx.parts, carrier)
	local atts, beams = {}, {}
	for i = 0, segs do
		local t = i / segs
		local a = t * turns * math.pi * 2
		local at = Instance.new("Attachment")
		at.Position = Vector3.new(math.cos(a) * radius, (t - 0.5) * height, math.sin(a) * radius)
		at.Parent = carrier
		atts[i] = at
	end
	for i = 1, segs do
		local b = beam(atts[i - 1], atts[i], TEX.energy, carrier)
		b.TextureLength = 2.4
		b:SetAttribute("Taper", math.sin(math.pi * (i - 0.5) / segs) ^ 0.6)
		table.insert(beams, b)
	end
	return { part = carrier, beams = beams }
end

-- the room's alarm beacons: the bunker's red Beacon model cloned onto brackets high on the room's walls (found by
-- raycasts out of the machine), each with a rotating SpotLight and two light shafts (one each way, like a mirror
-- beacon). Built once, dark until a run.
local function alarmBeacons(m)
	local f = m.fx
	f.beacons = {}
	local bunker = m.model.Parent
	local src
	for _, c in (bunker and bunker:GetChildren()) or {} do
		if c.Name == "Beacon" and c:IsA("Model") then
			src = c
			break
		end
	end
	if not src then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = { m.model, Fx.folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	local zombies = workspace:FindFirstChild("Zombies")
	if zombies then
		table.insert(skip, zombies)
	end
	params.FilterDescendantsInstances = skip
	local up = workspace:Raycast(m.at * Vector3.new(0, 1, -6), m.at.UpVector * 25, params)
	local ceil = up and m.at:PointToObjectSpace(up.Position).Y or 8
	local y = ceil - 1.7 -- the beacon's axis (it lies on its side, ~1.5 across after the scale)
	-- ONE beacon, high on the back wall behind the machine (user 2026-12-07: four spinning on the side walls was "too
	-- much red lights spinning ... only 1 at the back wall is fine"). Mounted ON the wall (user 2026-12-07: "needs to
	-- actually be attached to the wall, right now it's straight up"): base flat on a steel wall plate, dome pointing
	-- into the room, the light spinning round the wall's normal.
	for _, spec in { { Vector3.new(0, y, 0), Vector3.zAxis } } do
		local hit = workspace:Raycast(m.at * spec[1], m.at:VectorToWorldSpace(spec[2]) * 30, params)
		if hit and hit.Distance > 1.5 then
			local n = Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
			n = n.Magnitude > 0.1 and n.Unit or -m.at:VectorToWorldSpace(spec[2])
			local right = Vector3.yAxis:Cross(n).Unit
			local plateT = 0.16
			local mount = CFrame.fromMatrix(hit.Position + n * plateT, right, n) -- Y = out of the wall
			local b = src:Clone()
			b.Name = "VaultAlarm"
			b:ScaleTo(1.35)
			b:PivotTo(mount)
			local glow
			for _, d in b:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
					if d.Material == Enum.Material.Neon then
						glow = d
					end
				elseif d:IsA("Light") or d:IsA("Script") or d:IsA("LocalScript") then
					d:Destroy()
				end
			end
			-- the wall plate + four bolt heads, flush on the wall
			local function piece(size: Vector3, cf: CFrame, col: Color3)
				local p = Instance.new("Part")
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.Material, p.Color, p.Size, p.CFrame = Enum.Material.Metal, col, size, cf
				p.Parent = b
			end
			piece(Vector3.new(1.9, plateT, 1.9), mount * CFrame.new(0, -plateT / 2 + 0.005, 0), Color3.fromRGB(58, 58, 62))
			for _, c in { Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(1, 1) } do
				piece(Vector3.new(0.16, 0.08, 0.16), mount * CFrame.new(c.X * 0.72, 0.04, c.Y * 0.72), Color3.fromRGB(96, 96, 100))
			end
			b.Parent = Fx.folder
			table.insert(f.parts, b)
			if glow then
				local spin = Instance.new("Attachment")
				spin.Parent = Fx.host
				spin.WorldPosition = glow.Position
				table.insert(f.atts, spin)
				local light = Instance.new("SpotLight")
				light.Color, light.Brightness, light.Range, light.Angle, light.Face, light.Shadows =
					RED, 0, 26, 30, Enum.NormalId.Front, false
				light.Parent = spin
				local shafts = {}
				for _ = 1, 2 do
					local a1 = Instance.new("Attachment")
					a1.Parent = Fx.host
					table.insert(f.atts, a1)
					local sh = beam(spin, a1, TEX.shaft, Fx.host)
					sh.TextureMode, sh.Segments = Enum.TextureMode.Stretch, 4
					sh.Color = ColorSequence.new(RED)
					sh.Width0, sh.Width1 = 0.5, 4
					table.insert(shafts, { beam = sh, tip = a1 })
				end
				table.insert(f.beacons, {
					model = b, glow = glow, home = glow.Color, homeMat = glow.Material, spin = spin, light = light, mount = mount.Rotation,
					shafts = shafts, angle = rng:NextNumber(0, math.pi * 2),
				})
				glow.Material, glow.Color = Enum.Material.SmoothPlastic, Color3.fromRGB(70, 12, 10)
			end
		end
	end
end

-- drive the beacons: on = 0..1 (fade), speed in turns/s, power scales the light
local TILT = math.rad(58) -- out from the wall into the room (35 hugged the wall, review B1)
local function runBeacons(m, on: number, speed: number, power: number, dt: number, reach: number?)
	local f = m.fx
	local cam = workspace.CurrentCamera
	for i, b in f.beacons or {} do
		b.angle += dt * speed * math.pi * 2
		local at = b.glow.Position
		-- the mirror turns round the beacon's own axis (the wall's normal), its beam tilted 35 deg out into the room
		local axis = CFrame.new(at) * b.mount
		local cf = axis * CFrame.Angles(0, b.angle + i * 0.9, 0) * CFrame.Angles(TILT, 0, 0)
		local back = axis * CFrame.Angles(0, b.angle + i * 0.9 + math.pi, 0) * CFrame.Angles(TILT, 0, 0)
		b.spin.WorldCFrame = cf
		b.light.Brightness = on * power
		b.light.Range = reach or 26
		b.light.Enabled = on > 0.01
		for j, s in b.shafts do
			-- 13 long into the room, but an upward shaft stops ~1.2 over the dome (it sits just under the ceiling)
			local d = j == 1 and cf.LookVector or back.LookVector
			s.tip.WorldPosition = at + d * (if d.Y > 0.05 then math.min(13, 1.2 / d.Y) else 13)
			s.beam.Transparency = NumberSequence.new(1 - on * (j == 1 and 0.3 or 0.18), 1)
		end
		if on > 0.01 then
			-- the dome flashes as the mirror sweeps past the viewer
			local face = cam and math.max(0, cf.LookVector:Dot((cam.CFrame.Position - at).Unit)) or 0
			b.glow.Material = Enum.Material.Neon
			b.glow.Color = Color3.fromRGB(110, 14, 10):Lerp(Color3.fromRGB(255, 70, 50), on * (0.45 + 0.55 * face ^ 2))
		else
			b.glow.Material, b.glow.Color = Enum.Material.SmoothPlastic, Color3.fromRGB(70, 12, 10)
		end
	end
end

function VaultCellFX.setup(m)
	local f = { atts = {}, parts = {}, lights = {}, arcAt = 0, zapAt = 0, shakeAt = 0, flickAt = 0, vents = {} }
	m.fx = f
	local B = m.bore.centre
	local R = SEAM_R
	-- the seam ring: filaments flowing round the door's seam, a hot thin core over a wide soft band
	f.ring, f.core = {}, {}
	local ringAtts = {}
	for i = 1, SEAM_N do
		local a = (i - 1) / SEAM_N * math.pi * 2
		ringAtts[i] = att(m, B + Vector3.new(math.cos(a) * R, math.sin(a) * R, SEAM_DZ))
	end
	for i = 1, SEAM_N do
		local a0, a1 = ringAtts[i], ringAtts[i % SEAM_N + 1]
		table.insert(f.ring, beam(a0, a1, TEX.energy, Fx.host))
		local c = beam(a0, a1, nil, Fx.host)
		c.ZOffset = 0.05
		table.insert(f.core, c)
	end
	-- the energy coils: a fast swirl just in front of the seam, two big ones round the whole machine for the climax
	f.swirl = fieldMesh(m, MESH.coil, TEX.energy)
	f.coilA = fieldMesh(m, MESH.coil, TEX.energy)
	f.coilB = fieldMesh(m, MESH.coil, TEX.energy)
	shape(f.swirl, R + 0.15, 1.1)
	shape(f.coilA, 3.3, 6.6)
	shape(f.coilB, 2.9, 5.6)
	f.helixA = helix(m, 3.3, 6.6, 2.5, 50)
	f.helixB = helix(m, 2.9, 5.6, 2.5, 50)
	-- shock rings for the release
	f.floorRing = fieldMesh(m, MESH.ring, TEX.shock)
	f.doorRing = fieldMesh(m, MESH.ring, TEX.shock)
	-- the theme's floor disc under the machine through the build (static / frost front / scorch / flux): an image on a
	-- SurfaceGui (LightInfluence 0 = it glows, alpha-blended, spins by ImageLabel.Rotation). A ForceField ring rendered
	-- the frost as dark twigs on a flat cyan disc.
	local floor = Instance.new("Part")
	floor.Anchored, floor.CanCollide, floor.CanTouch, floor.CanQuery, floor.CastShadow = true, false, false, false, false
	floor.Transparency, floor.Size = 1, Vector3.new(1, 0.05, 1)
	floor.CFrame = m.at * CFrame.new(0, 0.06, -1.2)
	floor.Parent = Fx.folder
	table.insert(f.parts, floor)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.CanvasSize = Enum.NormalId.Top, 0, Vector2.new(512, 512)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.Parent = floor
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency, img.ImageTransparency = 1, 1
	img.AnchorPoint, img.Position, img.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	img.Parent = gui
	f.floorPart, f.floorGui, f.floorImg = floor, gui, img
	-- motes rising through the machine's volume
	local vol = Instance.new("Part")
	vol.Anchored, vol.CanCollide, vol.CanTouch, vol.CanQuery, vol.Transparency = true, false, false, false, 1
	vol.Size = Vector3.new(6.4, 5.5, 5.2)
	vol.CFrame = m.at * CFrame.new(0, 3, -0.6)
	vol.Parent = Fx.folder
	table.insert(f.parts, vol)
	f.motes = Fx.emitter({
		Texture = TEX.glow, Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		LightEmission = 1, LightInfluence = 0, Brightness = 2, Size = keys(0, 0, 0.2, 0.12, 1, 0),
		Transparency = keys(0, 0.2, 1, 1), Lifetime = NumberRange.new(1.4, 2.8), Speed = NumberRange.new(0.3, 1.2),
		SpreadAngle = Vector2.new(30, 30), Acceleration = Vector3.new(0, 1.2, 0), Drag = 0.6,
	})
	f.motes.Parent = vol
	-- cold fog lying on the floor round the base (flat sheets: perpendicular to an up velocity)
	local base = Instance.new("Part")
	base.Anchored, base.CanCollide, base.CanTouch, base.CanQuery, base.Transparency = true, false, false, false, 1
	base.Size = Vector3.new(7, 0.1, 6.5)
	base.CFrame = m.at * CFrame.new(0, 0.12, -1.4)
	base.Parent = Fx.folder
	table.insert(f.parts, base)
	f.fog = Fx.emitter({
		Texture = TEX.wisps, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Shape = Enum.ParticleEmitterShape.Box,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Color = ColorSequence.new(Color3.fromRGB(206, 232, 255)),
		LightEmission = 0.25, LightInfluence = 0.15, Size = keys(0, 1.4, 1, 4.2), Transparency = keys(0, 1, 0.25, 0.72, 1, 1),
		Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(0.05, 0.2), Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-12, 12),
	})
	f.fog.Parent = base
	f.fogBase, f.fogSize = base, base.Size
	-- vents on both sides
	for _, s in { -1, 1 } do
		local a = att(m, Vector3.new(s * 2.75, 4.3, -0.2), Vector3.new(s, 0.25, -0.15))
		local e = Fx.emitter({
			Texture = TEX.wisps, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot, Color = ColorSequence.new(Color3.fromRGB(232, 244, 255)),
			LightEmission = 0.1, LightInfluence = 0.6, Size = keys(0, 0.5, 1, 2.6), Transparency = keys(0, 0.4, 1, 1),
			Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(7, 12), Drag = 4, SpreadAngle = Vector2.new(12, 12),
			Acceleration = Vector3.new(0, 2, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60),
		})
		e.Parent = a
		table.insert(f.vents, e)
	end
	f.defaults = { motes = snapshot(f.motes), fog = snapshot(f.fog), vent = snapshot(f.vents[1]) }
	-- beacon shafts riding the spinning lamp
	local lampPart = m.lamp and m.lamp:FindFirstChildWhichIsA("BasePart")
	if lampPart then
		f.shafts = {}
		for _, s in { -1, 1 } do
			local a0 = Instance.new("Attachment")
			a0.Parent = lampPart
			local a1 = Instance.new("Attachment")
			a1.Position = lampPart.CFrame:VectorToObjectSpace(m.at:VectorToWorldSpace(Vector3.new(s * 11, -3.5, 0)))
			a1.Parent = lampPart
			table.insert(f.atts, a0)
			table.insert(f.atts, a1)
			local b = beam(a0, a1, TEX.shaft, lampPart)
			b.TextureMode, b.Segments = Enum.TextureMode.Stretch, 4
			b.Color = ColorSequence.new(Color3.fromRGB(255, 170, 70))
			table.insert(f.shafts, b)
		end
	end
	-- electrodes the arcs jump between (machine space): coolant tube tops, the lamp's foot, the body's front corners
	f.tubeTops = {}
	for _, t in m.fills or {} do
		table.insert(f.tubeTops, m.at:PointToObjectSpace(t.home.Position + t.up * (t.len / 2 + 0.1)))
	end
	f.lampFoot = m.lampHome and m.at:PointToObjectSpace(m.lampHome.Position) or Vector3.new(0, 6.1, -1.3)
	f.corners = {
		Vector3.new(-2.6, 5.9, -1.8), Vector3.new(2.6, 5.9, -1.8), Vector3.new(-2.6, 0.7, -1.8), Vector3.new(2.6, 0.7, -1.8),
	}
	-- the orbit trails for the ready gun
	f.orbits = {}
	for i = 1, 3 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = Fx.host, Fx.host
		table.insert(f.atts, a0)
		table.insert(f.atts, a1)
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime, tr.MinLength = 0.45, 0.02
		tr.LightEmission, tr.LightInfluence, tr.FaceCamera = 1, 0, true
		tr.Texture = TEX.glow
		tr.WidthScale = keys(0, 1, 1, 0)
		tr.Transparency = keys(0, 0.1, 1, 1)
		tr.Enabled = false
		tr.Parent = Fx.host
		f.orbits[i] = { a0 = a0, a1 = a1, trail = tr, tilt = (i - 1) * 2.1, speed = 3.2 + i * 0.7 }
	end
	f.holdAt = att(m, B)
	f.hold = Fx.emitter({
		Texture = "rbxasset://textures/particles/sparkles_main.dds", LightEmission = 1, LightInfluence = 0,
		Size = keys(0, 0.16, 1, 0), Transparency = keys(0, 0.1, 1, 1), Lifetime = NumberRange.new(0.6, 1.2),
		Speed = NumberRange.new(0.4, 1.4), SpreadAngle = Vector2.new(180, 180), Drag = 1.5,
	})
	f.hold.Parent = f.holdAt
	alarmBeacons(m)
end

-- the bunker room's lamps (+ its emergency light) round the machine, so the build-up can drive them
local function grabLights(m)
	local f = m.fx
	f.lights = {}
	local bunker = m.model.Parent
	local folder = bunker and bunker:FindFirstChild("Lights")
	for _, p in (folder and folder:GetChildren()) or {} do
		local l = p:FindFirstChildWhichIsA("Light")
		if l and p:IsA("BasePart") and (p.Position - m.at.Position).Magnitude < 22 then
			table.insert(f.lights, {
				light = l, base = l.Brightness, color = l.Color, range = l.Range, dip = 0,
				emergency = CollectionService:HasTag(p, "EmergencyLight"),
			})
		end
	end
end

local function restoreLights(m)
	for _, s in m.fx.lights do
		s.light.Brightness, s.light.Color, s.light.Range = s.base, s.color, s.range
	end
	m.fx.lights = {}
end

-- ARCS -----------------------------------------------------------------------------------------------------------------
local function rim(m, a: number?): Vector3
	a = a or rng:NextNumber(0, math.pi * 2)
	return m.bore.centre + Vector3.new(math.cos(a) * SEAM_R, math.sin(a) * SEAM_R, SEAM_DZ)
end

local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

-- one arc between two machine-space points, with sparks + crackle on its ends
local function arc(m, from: Vector3, to: Vector3, k: number, col: Color3, lamp: boolean)
	local a, b = m.at * from, m.at * to
	Lightning.bolt(function()
		return a, b
	end, {
		color = col, time = 0.12 + 0.18 * rng:NextNumber() + 0.1 * k, width = 0.35 + 0.55 * k,
		forks = k > 0.5 and rng:NextInteger(1, 2) or 0, lamp = lamp,
	})
	local kit = m.fx.kit
	if kit then
		Fx.burst(kit.sparks, b, (b - a).Unit, 2 + math.floor(4 * k))
		if k > 0.55 then
			Fx.burst(kit.arcs, b, Vector3.yAxis, 1)
			Fx.burst(kit.flare, a, Vector3.yAxis, 1)
		end
	end
	local now = os.clock()
	if now - m.fx.zapAt > 0.11 then
		m.fx.zapAt = now
		Sfx.play("VaultArc", m.bore.att)
	end
end

-- a random arc for this moment of the build-up: short tube -> seam early, longer and wilder later
local function randomArc(m, k: number, col: Color3)
	local f = m.fx
	local tops = f.tubeTops
	local roll = rng:NextNumber()
	local from, to
	if #tops == 0 then
		from, to = pick(f.corners), rim(m)
	elseif k < 0.3 or roll < 0.45 then
		from, to = pick(tops), rim(m)
	elseif roll < 0.65 and #tops >= 2 then
		from, to = tops[1], tops[2]
	elseif roll < 0.82 then
		from, to = f.lampFoot, pick(tops)
	else
		from, to = pick(f.corners), rim(m)
	end
	if rng:NextNumber() < 0.5 then
		from, to = to, from
	end
	local now = os.clock()
	local lamp = now - (f.lampAt or 0) > 0.22
	if lamp then
		f.lampAt = now
	end
	arc(m, from, to, k, col, lamp)
end

-- what a theme may call back into
local api = {
	att = att, rim = rim, arc = arc, randomArc = randomArc, pick = pick,
	hub = function(m)
		return m.bore.centre + Vector3.new(0, 0, HUB_DZ)
	end,
}

-- RUN ------------------------------------------------------------------------------------------------------------------
-- the use starts (the door has slammed): element kit, the room's lamps, everything at its quiet start
function VaultCellFX.begin(m, col: Color3)
	local f = m.fx
	local element = m.model:GetAttribute("Element")
	local th = Themes.get(element)
	f.th, f.own = th, {}
	f.col = col
	-- tiers II and III run the same effect, harder (user 2026-12-07: "the effects need to be the same just more
	-- dramatic ... tier 3 even more so"): f.drama scales the build's intensity, the climax starts earlier, the camera
	-- shakes harder from further, the release is bigger (TIER below)
	f.tier = math.clamp(m.model:GetAttribute("Tier") or 1, 1, 3)
	f.drama = TIER[f.tier].drama
	f.body = th.body or body(col)
	f.kit = Themes.kit(element or "Electric", col)
	f.ventsDone = {}
	f.arcAt = 0
	grabLights(m)
	local deep = f.body
	apply(f.motes, f.defaults.motes, th.motes)
	apply(f.fog, f.defaults.fog, th.fog)
	for _, e in f.vents do
		apply(e, f.defaults.vent, th.vent)
	end
	f.fog.Rate, f.fog.Enabled = 4, true
	f.motes.Rate, f.motes.Enabled = 4, true
	for _, p in { f.swirl, f.coilA, f.coilB, f.floorRing, f.doorRing } do
		p.Color = deep
		tint(p, deep, th.gain or 2.5)
	end
	for _, p in { f.swirl, f.coilA, f.coilB } do
		p:FindFirstChildOfClass("SpecialMesh").TextureId = th.coilTex or th.tex
	end
	f.floorImg.Image, f.floorImg.ImageColor3 = th.floorImg, th.floorCol or deep
	f.floorGui.Brightness = th.floorGlow or 1.5
	for _, b in f.ring do
		b.Color = ColorSequence.new(th.ringCol or deep)
		b.Texture = th.tex
	end
	for _, h in { f.helixA, f.helixB } do
		for _, b in h.beams do
			b.Color = ColorSequence.new(th.helixCol or deep:Lerp(WHITE, 0.15))
			b.Texture = th.coilTex or th.tex
		end
	end
	for _, b in f.core do
		b.Color = ColorSequence.new(th.core)
	end
	th.begin(m, f, api)
	-- the sound bed: the shared power drone + the theme's own loops, each fading up with the build (user 2026-12-07:
	-- "louder, more relevant, overlapping sfx depending on the upgrade")
	f.loops = {}
	for _, l in { { "VaultDrone", 0.35, 1, 0.25 }, table.unpack(th.loops or {}) } do
		local snd = Sfx.loop(l[1], m.bore.att)
		if snd then
			snd:SetAttribute("Base", snd.Volume)
			snd.Volume = 0
			table.insert(f.own, snd)
			table.insert(f.loops, { sound = snd, from = l[2], to = l[3], climax = l[4] or 0 })
		end
	end
	f.klaxon = nil
	f.blinkAt, f.blinkUntil = os.clock() + 1.5, 0
	-- the theme's screen effect (Ice: frost creeping in from the screen's edges + a cold grade), by distance
	if th.screen then
		local gui = Instance.new("ScreenGui")
		gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "VaultScreen", true, false, -5
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency, img.ImageTransparency = 1, 1
		img.Size, img.Image, img.ImageColor3 = UDim2.fromScale(1, 1), th.screen.image, th.screen.color
		img.Parent = gui
		gui.Parent = player:WaitForChild("PlayerGui")
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "VaultScreen"
		cc.Parent = game:GetService("Lighting")
		f.screen = { gui = gui, img = img, cc = cc, level = 0 }
		table.insert(f.own, gui)
		table.insert(f.own, cc)
	end
end

-- the screen effect's strength 0..1 x how close the camera is
local function screenFx(m, strength: number)
	local f = m.fx
	local sc, th = f.screen, f.th
	if not (sc and th and th.screen) then
		return
	end
	local cam = workspace.CurrentCamera
	local dist = cam and (cam.CFrame.Position - m.at.Position).Magnitude or 99
	local prox = math.clamp((th.screen.reach - dist) / (th.screen.reach - 9), 0, 1)
	local v = math.clamp(strength, 0, 1) * prox
	sc.level = v
	sc.img.ImageTransparency = 1 - 0.95 * v
	sc.cc.TintColor = WHITE:Lerp(th.screen.tint, 0.55 * v)
	sc.cc.Saturation = -0.25 * v
	sc.cc.Brightness = 0.04 * v
end

-- per frame while the door is shut: w = 0..1 of the timer, left = s to go
function VaultCellFX.work(m, w: number, left: number, dt: number, now: number, elapsed: number)
	local f = m.fx
	local col = f.col or ICE
	local tier = TIER[f.tier or 1]
	local k = math.clamp(w, 0, 1) ^ 1.6 * tier.drama
	local span = CLIMAX * tier.climax
	local climax = math.clamp((span - left) / span, 0, 1)
	local B = m.bore.centre

	-- the room: dims + tints in the first 1.2 s, stutters through the build, strobes in the climax
	local dim = 1 - 0.55 * ease(elapsed / 1.2)
	local t = os.clock()
	local tick = t - f.flickAt > 0.05
	if tick then
		f.flickAt = t
	end
	-- the whole room blinks out now and then, more often near the end
	if t >= f.blinkAt then
		f.blinkUntil = t + rng:NextNumber(0.05, 0.1 + 0.06 * climax)
		f.blinkAt = t + rng:NextNumber(1.4, 3) * (1 - 0.7 * math.min(k, 1)) -- tier drama never blinks more (red flashes in cold rooms)
	end
	local blink = t < f.blinkUntil
	local alarmOn = climax
	for i, s in f.lights do
		if s.emergency then
			local pulse = alarmOn > 0 and (0.5 + 0.5 * math.sin(now * math.pi * 2 * 2.2)) or 0
			-- a dim cold room (Ice, Metal) keeps its hue between and through the pulses
			s.light.Brightness = s.base + pulse * 3 * alarmOn * (0.45 + 0.55 * climax) * (f.th.alarm or 1) ^ 2
			s.light.Range = s.range + 8 * climax
		else
			-- the room lamps see k capped at 1: a cold theme's lamps sinking further under tier drama let the red alarm
			-- take the room (review T1: Ice III lamp R/B 5.5)
			local kl = math.min(k, 1)
			local level, tintBy = f.th.lamp(s, i, f, dim, kl, climax, now, dt, tick)
			-- every lamp also flickers on its own, more often as it builds (user 2026-12-07 "room keeps flickering")
			if tick and (s.fl or 0) <= 0 and rng:NextNumber() < 0.02 + 0.07 * kl + 0.12 * climax then
				s.fl = rng:NextNumber(0.04, 0.1 + 0.08 * climax)
				s.flTo = rng:NextNumber(0.05, 0.45)
			end
			if (s.fl or 0) > 0 then
				s.fl -= dt
				level *= s.flTo
			end
			if blink then
				level *= 0.08
			end
			s.light.Brightness = s.base * level
			s.light.Color = s.color:Lerp(f.th.lampTint, tintBy * ease(w * 4))
		end
	end
	-- the red alarm beacons: on as the door shuts, spinning faster as it builds
	-- (its light scaled by the theme's alarm level: a cold Ice / steel Metal room keeps its hue under it, review F3)
	-- (light ~ alarm^2 and a short reach: the dome + shafts still spin red, the cold room keeps its hue - review F3 x2)
	local alarm = f.th.alarm or 1
	runBeacons(m, ease(elapsed / 0.8), 0.9 + 1.4 * k + 0.4 * climax, (1.8 + 2 * k + 1.2 * climax) * alarm ^ 2, dt, 6 + 20 * alarm)
	-- the machine's own top lamp takes the theme's tint and level too (amber + 8 brightness washed Ice / Metal warm)
	if m.lampLight then
		m.lampLight.Brightness *= f.th.topLamp or 1
		m.lampLight.Color = AMBER:Lerp(f.th.lampTint, f.th.topTint or 0)
	end

	-- the seam ring: wakes, then flows faster and burns hotter
	local ringW = 0.1 + 0.45 * k + 0.25 * climax
	local ringT = 1 - (0.25 + 0.65 * ease(w * 2.5))
	for i, b in f.ring do
		local flick = 0.85 + 0.15 * math.noise(i * 0.37, now * 3)
		b.Width0, b.Width1 = ringW * flick, ringW * flick
		b.Transparency = NumberSequence.new(ringT)
		b.TextureSpeed = 0.6 + 3.5 * k
		b.Brightness = 1 + 1.2 * climax
	end
	for _, b in f.core do
		b.Width0, b.Width1 = 0.03 + 0.07 * k, 0.03 + 0.07 * k
		b.Transparency = NumberSequence.new(1 - 0.8 * ease(w * 3))
	end

	-- the swirl in front of the seam (BUILD on), the big coils (CLIMAX)
	local swirlOn = ease((w - 0.3) / 0.2)
	f.spin = (f.spin or 0) + dt * (1.5 + 9 * k)
	f.swirl.CFrame = m.at * CFrame.new(B + Vector3.new(0, 0, -1.1)) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, f.spin, 0)
	f.swirl.Transparency = 1 - 0.85 * swirlOn
	tint(f.swirl, f.body or col, (f.th.gain or 2.5) * (0.7 + 0.8 * k))
	local coilOn = ease(climax * 1.6)
	f.coilA.CFrame = m.at * CFrame.new(0, 3.2, -0.3) * CFrame.Angles(0, f.spin * 0.45, 0)
	f.coilB.CFrame = m.at * CFrame.new(0, 3, -0.3) * CFrame.Angles(0, -f.spin * 0.6 + 1.3, 0)
	f.coilA.Transparency = 1 - 0.72 * coilOn
	f.coilB.Transparency = 1 - 0.55 * coilOn
	f.helixA.part.CFrame, f.helixB.part.CFrame = f.coilA.CFrame, f.coilB.CFrame
	for i, h in { f.helixA, f.helixB } do
		local width = (i == 1 and 0.9 or 0.7) * coilOn
		local tr = NumberSequence.new(1 - (i == 1 and 0.8 or 0.65) * coilOn)
		for _, b in h.beams do
			local w0 = width * b:GetAttribute("Taper")
			b.Width0, b.Width1, b.Transparency = w0, w0, tr
			b.TextureSpeed = (i == 1 and 1 or -1) * (1 + 3 * k)
		end
	end

	-- particles
	f.motes.Rate = 4 + 40 * k
	f.fog.Rate = 4 + 8 * k
	-- the theme's floor ring grows out under the machine; Ice floods the floor with its fog
	local th = f.th
	local grow = ease(k * 1.1)
	local fr = th.floorR[1] + (th.floorR[2] - th.floorR[1]) * grow
	f.floorPart.Size = Vector3.new(fr * 2, 0.05, fr * 2)
	f.floorImg.Rotation = ((th.floorSpin or 10) * now) % 360
	f.floorImg.ImageTransparency = 1 - th.floorOn * ease(w * 2.5) * (0.85 + 0.15 * math.noise(now * 2, 0.5))
	if th.flood then
		f.fogBase.Size = f.fogSize + Vector3.new(16, 0, 14) * grow
		f.fogBase.CFrame = m.at * CFrame.new(0, 0.12, -1.4 - 4 * grow)
		f.fog.Rate = 4 + 30 * k + 10 * climax
	end
	-- steam out of the vents at 35 % and 65 %, and on the way out
	for _, at in { 0.35, 0.65 } do
		if w >= at and not f.ventsDone[at] then
			f.ventsDone[at] = true
			for _, e in f.vents do
				e:Emit(26)
			end
			Sfx.play("VaultHiss", m.bore.att)
		end
	end

	-- the theme's secondary layer (arcs / frost / flame licks / grinder sparks); all of it converges on the hub in the
	-- last 0.35 s
	if left <= CONVERGE then
		th.converge(m, f, api, now, dt)
	else
		th.work(m, f, api, k, climax, now, dt)
	end

	-- the beacon shafts sweep in the climax
	for _, b in f.shafts or {} do
		b.Width0, b.Width1 = 0.5, 3 + 3 * climax
		b.Transparency = NumberSequence.new(1 - 0.35 * climax, 1)
		b.Brightness = 1.5
	end

	-- sound: the hum + field rise, the klaxon for the last stretch
	if m.hum then
		m.hum.PlaybackSpeed = 0.8 + 0.6 * k
	end
	if m.field then
		m.field.PlaybackSpeed = 0.9 + 0.8 * k
		m.field.Volume = 0.3 + 0.5 * k
	end
	for _, l in f.loops or {} do
		l.sound.Volume = l.sound:GetAttribute("Base") * math.clamp(l.from + (l.to - l.from) * k + l.climax * climax, 0, 1.6)
	end
	-- one klaxon blast for the last stretch (a looping klaxon was "too much alarm noise", user 2026-12-07)
	if left <= 3.05 and not f.klaxon then
		f.klaxon = Sfx.play("VaultAlarm", m.bore.att) or true
	end
	screenFx(m, 0.12 + 0.7 * k + 0.18 * climax)

	-- camera tremble for anyone close, growing through the climax; a theme may start it earlier and harder (Ice)
	local amp = climax > 0 and 0.25 + 0.45 * climax or 0
	local sh = th.shake
	if sh and w >= sh.from then
		amp = math.max(amp, sh.gain * (0.1 + 0.3 * k + 0.4 * climax))
	end
	amp = math.min(amp * tier.shake, 0.85 * tier.shake ^ 0.5) -- tier III tremble <= ~1.1 deg
	if amp > 0 and now - f.shakeAt > 0.09 and near(m, tier.reach) then
		f.shakeAt = now
		FirstPerson.kick(rng:NextNumber(-amp, amp), rng:NextNumber(-amp, amp) * 0.7, rng:NextNumber(-amp, amp) * 0.4)
	end
end

-- a tier III's release whites out the screen of anyone in the room for a blink, in the element's colour as it fades
local function flash(col: Color3)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "VaultFlash", true, false, 20
	local fr = Instance.new("Frame")
	fr.Size, fr.BorderSizePixel, fr.BackgroundColor3, fr.BackgroundTransparency = UDim2.fromScale(1, 1), 0, Color3.new(1, 1, 1), 0.25
	fr.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	local t0 = os.clock()
	local conn
	conn = game:GetService("RunService").RenderStepped:Connect(function()
		local u = (os.clock() - t0) / 0.55
		if u >= 1 then
			conn:Disconnect()
			gui:Destroy()
			return
		end
		fr.BackgroundColor3 = Color3.new(1, 1, 1):Lerp(col, math.min(u * 2, 1))
		fr.BackgroundTransparency = 0.25 + 0.75 * u
	end)
end

-- the door blows open
function VaultCellFX.blast(m)
	local f = m.fx
	local col = f.col or ICE
	if typeof(f.klaxon) == "Instance" then
		f.klaxon:Destroy()
	end
	-- the loops fade out from where they are over the theme's tail (World/VaultCellFX.after)
	for _, d in f.own or {} do
		if d:IsA("Sound") then
			d:SetAttribute("AtBlast", d.Volume)
		end
	end
	local tier = TIER[f.tier or 1]
	Sfx.play("VaultSurge", m.bore.att)
	if (f.tier or 1) >= 2 then
		-- a second, deeper boom under the first
		local boom = Sfx.play("VaultSurge", m.bore.att)
		if typeof(boom) == "Instance" and boom:IsA("Sound") then
			boom.PlaybackSpeed *= 0.7
			boom.Volume *= 0.8 + 0.4 * (f.tier - 2)
		end
	end
	local a = math.min((f.th and f.th.blastKick or 0.6) * tier.blast, 1.4)
	if near(m, tier.reach) then
		FirstPerson.kick(rng:NextNumber(-a, a), a * 0.8, rng:NextNumber(-a, a) * 0.5)
	end
	if (f.tier or 1) >= 3 and near(m, 40) then
		flash(f.col or ICE)
	end
	for _, e in f.vents do
		e:Emit(math.round(40 * tier.blast))
	end
	if f.th then
		f.th.blast(m, f, api)
	end
	f.blastAt = os.clock()
	f.motes:Emit(math.round(60 * tier.blast))
	-- the lamps surge white-hot and settle
	for _, s in f.lights do
		s.surge = true
	end
end

-- after the door opens (Working tail + Ready): the build-up bleeds off, the shock rings run, the gun's aura holds.
-- gunAt = the gun's centre (world) once it's out, else nil
function VaultCellFX.after(m, dt: number, now: number, gunAt: Vector3?)
	local f = m.fx
	local col = f.col or ICE
	local since = os.clock() - (f.blastAt or -10)
	local fade = 1 - math.clamp(since / 1, 0, 1)
	for _, b in f.ring do
		b.Transparency = NumberSequence.new(1 - 0.7 * fade)
		b.Width0, b.Width1 = 0.6 * fade, 0.6 * fade
	end
	for _, b in f.core do
		b.Transparency = NumberSequence.new(1)
	end
	f.spin = (f.spin or 0) + dt * 10 * fade
	f.swirl.Transparency = 1 - 0.85 * fade
	f.coilA.Transparency, f.coilB.Transparency = 1 - 0.8 * fade, 1 - 0.6 * fade
	f.coilA.CFrame = m.at * CFrame.new(0, 3.2 + 2 * (1 - fade), -0.3) * CFrame.Angles(0, f.spin * 0.45, 0)
	f.coilB.CFrame = m.at * CFrame.new(0, 3 + 2.5 * (1 - fade), -0.3) * CFrame.Angles(0, -f.spin * 0.6 + 1.3, 0)
	f.helixA.part.CFrame, f.helixB.part.CFrame = f.coilA.CFrame, f.coilB.CFrame
	for i, h in { f.helixA, f.helixB } do
		local tr = NumberSequence.new(1 - (i == 1 and 0.8 or 0.65) * fade)
		for _, b in h.beams do
			local w0 = (i == 1 and 0.9 or 0.7) * fade * b:GetAttribute("Taper")
			b.Width0, b.Width1, b.Transparency = w0, w0, tr
		end
	end
	for _, b in f.shafts or {} do
		b.Transparency = NumberSequence.new(1 - 0.35 * fade, 1)
	end
	f.motes.Rate = 40 * fade
	f.fog.Rate = 8 * fade
	-- the floor ring melts / cools off over 2 s; the theme's living layers stop
	local slow = 1 - math.clamp(since / 2, 0, 1)
	if f.th then
		f.floorImg.ImageTransparency = 1 - f.th.floorOn * slow
		local sfade = 1 - math.clamp(since / (f.th.tail or 1), 0, 1)
		for _, d in f.own or {} do
			if d:IsA("Sound") then
				d.Volume = (d:GetAttribute("AtBlast") or 0.4) * sfade
				if d.Volume <= 0 and d.Playing then
					d:Stop() -- a loop at Volume 0 still plays through Ready (review F1)
				end
			end
			-- (a theme's release layers marked Late run their own course in th.after)
			for _, c in d:GetChildren() do
				if c:GetAttribute("Late") then
					continue
				elseif c:IsA("ParticleEmitter") then
					c.Rate = 0
				elseif c:IsA("PointLight") then
					c.Brightness = 0
				end
			end
		end
	end
	-- shock rings: along the floor and out of the door
	local u = math.clamp(since / 0.7, 0, 1)
	local e = 1 - (1 - u) ^ 3
	if since < 0.75 then
		local r = 1.5 + 15 * e * (TIER[f.tier or 1].blast ^ 0.6)
		f.floorRing.CFrame = m.at * CFrame.new(0, 0.15, -1.4)
		shape(f.floorRing, r, 0.05)
		f.floorRing.Transparency = 0.1 + 0.9 * u
		local rd = 1.6 + 6 * TIER[f.tier or 1].blast ^ 0.6 * math.clamp(since / 0.45, 0, 1) ^ 0.6
		f.doorRing.CFrame = m.at * CFrame.new(m.bore.centre + Vector3.new(0, 0, -0.5 - 1.5 * e)) * CFrame.Angles(math.pi / 2, 0, 0)
		shape(f.doorRing, rd, 0.05)
		f.doorRing.Transparency = math.clamp(since / 0.45, 0, 1)
	else
		f.floorRing.Transparency, f.doorRing.Transparency = 1, 1
	end
	-- the lamps: surge to 2.4x, then back to normal (+ the emergency light off the alarm)
	for _, s in f.lights do
		if s.surge then
			local peak = 2.4 * TIER[f.tier or 1].blast ^ 0.5
			local level = since < 0.12 and peak or 1 + (peak - 1) * math.max(0, 1 - (since - 0.12) / 0.9)
			-- the full theme tint for the whole surge, then back to the base colour at base brightness (bright = themed, review F3)
			local surge = math.clamp(1 - (since - 1.05) / 1.5, 0, 1)
			local strobe = f.th and f.th.strobeTail
			if strobe and since < strobe then
				-- the room stutters with the discharge
				if os.clock() - (s.sAt or 0) > 0.05 then
					s.sAt, s.sTo = os.clock(), rng:NextNumber() < 0.45 and 0.12 or rng:NextNumber(1, 1.8)
				end
				level *= s.sTo or 1
			end
			s.light.Brightness = s.base * level
			s.light.Color = s.color:Lerp(f.th and f.th.lampTint or col, (f.th and f.th.surgeTint or 0.35) * surge)
			s.light.Range = s.range
		end
	end
	-- the alarms wind down over 2.5 s; the screen effect spikes on the release, then thaws
	local alarm = f.th and f.th.alarm or 1
	runBeacons(m, 1 - math.clamp(since / 0.3, 0, 1), 2.4, 4.5 * alarm ^ 2, dt, 6 + 20 * alarm) -- off fast: <= 4 lights at the release
	if m.lampLight and f.th then
		m.lampLight.Brightness *= f.th.topLamp or 1 -- the step resets it to 4+4k every frame (review N1)
	end
	screenFx(m, since < 0.25 and 1 or math.max(0, 1 - (since - 0.25) / 3))
	if f.th and f.th.after then
		f.th.after(m, f, api, since, dt)
	end
	-- the ready gun: trails orbiting it on three tilted rings, sparkles drifting off
	if gunAt then
		f.holdAt.WorldPosition = gunAt
		f.hold.Color = ColorSequence.new(col:Lerp(WHITE, 0.5), f.body or col)
		f.hold.Rate, f.hold.Enabled = 10, true
		for i, o in f.orbits do
			local a = now * o.speed + i * 2.1
			local tilt = CFrame.Angles(o.tilt * 0.5, o.tilt, 0.6)
			local p = gunAt + (m.at.Rotation * tilt):VectorToWorldSpace(Vector3.new(math.cos(a) * 1.5, 0, math.sin(a) * 1.5))
			local up = (m.at.Rotation * tilt).UpVector * 0.16 -- the trail's width = the pair's gap (0.1 didn't show)
			o.a0.WorldPosition, o.a1.WorldPosition = p + up, p - up
			o.trail.Color = ColorSequence.new(col:Lerp(WHITE, 0.4), f.body or col)
			o.trail.Enabled = true
		end
	else
		f.hold.Enabled = false
		for _, o in f.orbits do
			o.trail.Enabled = false
		end
	end
end

-- back to rest: lamps as they were, everything off
function VaultCellFX.stop(m)
	local f = m.fx
	if not f then
		return
	end
	restoreLights(m)
	if typeof(f.klaxon) == "Instance" then
		f.klaxon:Destroy()
	end
	f.blastAt, f.kit, f.klaxon, f.loops, f.screen = nil, nil, nil, nil, nil
	runBeacons(m, 0, 0, 0, 0)
	if m.lampLight then
		m.lampLight.Color = AMBER
	end
	for _, d in f.own or {} do
		d:Destroy()
	end
	f.floorImg.ImageTransparency = 1
	f.own, f.th, f.tongues, f.pour, f.brown = {}, nil, nil, nil, nil
	f.steam, f.fireRing, f.voltParams, f.voltAt, f.dripAt, f.sparks = nil, nil, nil, nil, nil, nil
	f.voltLampAt = nil
	if f.fogBase then
		f.fogBase.Size = f.fogSize
		f.fogBase.CFrame = m.at * CFrame.new(0, 0.12, -1.4)
	end
	for _, b in f.ring do
		b.Transparency = NumberSequence.new(1)
	end
	for _, b in f.core do
		b.Transparency = NumberSequence.new(1)
	end
	for _, b in f.shafts or {} do
		b.Transparency = NumberSequence.new(1)
	end
	for _, h in { f.helixA, f.helixB } do
		for _, b in h.beams do
			b.Transparency = NumberSequence.new(1)
		end
	end
	for _, p in f.parts do
		if p:IsA("Part") and p:FindFirstChildOfClass("SpecialMesh") then
			p.Transparency = 1
		end
	end
	f.motes.Enabled, f.fog.Enabled, f.hold.Enabled = false, false, false
	for _, o in f.orbits do
		o.trail.Enabled = false
	end
end

-- whether this client should run the frame's effects at all (far away = nothing)
function VaultCellFX.active(m): boolean
	return m.fx ~= nil and near(m, CULL)
end

function VaultCellFX.release(m)
	local f = m.fx
	if not f then
		return
	end
	VaultCellFX.stop(m)
	for _, a in f.atts do
		a:Destroy()
	end
	for _, p in f.parts do
		p:Destroy()
	end
	for _, b in f.ring do
		b:Destroy()
	end
	for _, b in f.core do
		b:Destroy()
	end
	for _, o in f.orbits do
		o.trail:Destroy()
	end
	m.fx = nil
end

return VaultCellFX
