-- THE CONTAINMENT CHIEF's abilities on the clients (server Zombie/Bosses/Chief; design assets/design/Map3/BOSS_ABILITIES.md).
-- His palette is decon amber + foam cream, never red. Each ability: a tell you can read in the dark (floor graphic +
-- light beat + rising sound), the hit, a linger.
--   Cell*: three pylons fly from his left hand, the field charges (arcs between their heads, a floor triangle filling),
--     SEALS (amber force walls), ticks, PURGES (a gas burst inside), drops (a shot pylon sparks and topples).
--   Foam*: the aim lane follows his prod, locks; the stream runs out the lane, the foam lies wet (glossy, bubbling) then
--     SETS (matte, swelling into a ridge), crumbles away later. Encase: a foam shell round the caught player's legs.
--   Vent*: the pack's valves glow and suck vapour in while a ring fills the floor out to the blast's reach; the blast.
--   Rupture: the left tank's shell flies off, an amber vapour jet stays on his back for the fight.
local Kit = require(script.Parent.Kit)
local LabFx = require(script.Parent.LabFx)
local Room = require(script.Parent.Room)
local Fx = require(script.Parent.Parent.FX.Fx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local Chief = {}
local TEX = Kit.TEX
local rng = Kit.rng

local AMBER = Color3.fromRGB(255, 176, 60)
local PALE = Color3.fromRGB(255, 232, 186)
local FOAM = Color3.fromRGB(236, 232, 216)
local FOAM_WET = Color3.fromRGB(250, 244, 222)
local STEEL = Color3.fromRGB(58, 60, 64)

local function now(): number
	return workspace:GetServerTimeNow()
end

-- ============================================================ CONTAINMENT CELL
local cells = {} -- id -> state

local function pylonModel(at: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "ChiefPylonFx"
	local base = Kit.part("Base", Vector3.new(1.6, 0.4, 1.6), CFrame.new(at + Vector3.new(0, 0.2, 0)), STEEL, Enum.Material.DiamondPlate)
	base.Parent = m
	local post = Kit.part("Post", Vector3.new(3.2, 0.7, 0.7), CFrame.new(at + Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), STEEL, Enum.Material.Metal)
	post.Shape = Enum.PartType.Cylinder
	post.Parent = m
	-- hazard band + the emitter head (glows as the field charges)
	local band = Kit.part("Band", Vector3.new(0.5, 0.78, 0.78), CFrame.new(at + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), AMBER, Enum.Material.SmoothPlastic)
	band.Shape = Enum.PartType.Cylinder
	band.Parent = m
	local head = Kit.part("Head", Vector3.new(0.9, 0.9, 0.9), CFrame.new(at + Vector3.new(0, 3.6, 0)), PALE, Enum.Material.Neon)
	head.Shape = Enum.PartType.Ball
	head.Transparency = 0.5
	head.Parent = m
	m.PrimaryPart = base
	m.Parent = Fx.folder
	return m
end

-- each pylon's parts as built round its spot: moved as one (pos = the floor point, tilt = a turn about it)
local layouts = setmetatable({}, { __mode = "k" })
local function placeModel(m: Model, at: Vector3, tilt: CFrame?)
	local lay = layouts[m]
	if not lay then
		lay = {}
		local origin = CFrame.new(m.PrimaryPart.Position - Vector3.new(0, 0.2, 0))
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then
				lay[p] = origin:ToObjectSpace(p.CFrame)
			end
		end
		layouts[m] = lay
	end
	local cf = CFrame.new(at) * (tilt or CFrame.identity)
	for p, off in lay do
		p.CFrame = cf * off
	end
end

function Chief.CellWind(e)
	local at = LabFx.point(e.boss, { "LeftHand" }, { "LeftHand" })
	if at then
		Kit.sound("MetalClank", at, 100, 12, 0.85)
		Kit.flash(at, AMBER, 1.2, 8, 0.5)
	end
end

function Chief.Cell(e)
	if type(e.spots) ~= "table" or #e.spots ~= 3 then
		return
	end
	local st = { id = e.id, spots = e.spots, pylons = {}, beams = {}, parts = {} }
	cells[e.id] = st
	local from = typeof(e.from) == "Vector3" and e.from or e.spots[1] + Vector3.new(0, 6, 0)
	local fly = math.max(0.2, e.land - now())
	local charge = math.max(0.3, e.seal - e.land)
	for i, spot in e.spots do
		local m = pylonModel(from)
		st.pylons[i] = m
		-- tumble out of his hand onto its spot
		local spin = rng:NextNumber(4, 7) * (i % 2 == 0 and 1 or -1)
		Kit.timeline(fly, function(u)
			if not m.Parent then
				return
			end
			local p = LabFx.arc(from, spot, u, 3.5)
			placeModel(m, p, u < 1 and CFrame.Angles(spin * u * (1 - u), spin * u, 0) or nil)
		end, function()
			if not m.Parent then
				return
			end
			placeModel(m, spot)
			Kit.sound("MetalClank", spot, 90, 10, 0.75, 0.7)
			Kit.sparks(spot + Vector3.new(0, 0.3, 0), 3, Vector3.yAxis, 18, 0.8, PALE)
			Kit.floorRing(spot, 0.5, 3, 0.4, AMBER, 0.5)
		end)
	end
	-- the field charging: arcs between the heads, a floor triangle filling, a whine rising
	task.delay(fly, function()
		if cells[e.id] ~= st then
			return
		end
		local centre = (e.spots[1] + e.spots[2] + e.spots[3]) / 3
		local edges = {}
		for i = 1, 3 do
			local a, b = e.spots[i], e.spots[i % 3 + 1]
			local beam, a0, a1, host = LabFx.beam(a + Vector3.new(0, 3.6, 0), b + Vector3.new(0, 3.6, 0), PALE, 0.4, TEX.energy, 0.2)
			beam.CurveSize0, beam.CurveSize1 = rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)
			beam.Segments = 10
			table.insert(st.beams, { beam = beam, a0 = a0, a1 = a1, host = host })
			-- the floor edge line (lies flat, fills in)
			local line = Kit.part("CellEdge", Vector3.new(0.35, 0.06, (b - a).Magnitude), CFrame.new(), AMBER, Enum.Material.Neon)
			Kit.segment(line, a, b, 0.35, 0.06)
			line.Transparency = 1
			table.insert(st.parts, line)
			table.insert(edges, line)
		end
		local fill, img = LabFx.disc(centre, 0.1 + math.max((e.spots[1] - centre).Magnitude, (e.spots[2] - centre).Magnitude), AMBER, 0, TEX.ring, 2)
		table.insert(st.parts, fill)
		local light = Kit.host(CFrame.new(centre + Vector3.new(0, 3, 0)))
		table.insert(st.parts, light)
		local pl = Instance.new("PointLight")
		pl.Color, pl.Range, pl.Brightness, pl.Shadows = AMBER, 12, 0, false
		pl.Parent = light
		local whine = Kit.sound("PowerUpHum", centre, 90, 12, 1.5, 1.2)
		Kit.timeline(charge, function(u)
			for _, l in edges do
				l.Transparency = 1 - 0.85 * u
			end
			img.ImageTransparency = 1 - 0.55 * u
			pl.Brightness = 1.6 * u + 0.4 * math.sin(u * 40) * u
			for i, b in st.beams do
				b.beam.Transparency = NumberSequence.new(1 - (0.25 + 0.65 * u) * (0.6 + 0.4 * math.random()))
				b.beam.CurveSize0 = math.sin(os.clock() * 17 + i) * 1.2
				b.beam.CurveSize1 = math.cos(os.clock() * 13 + i) * 1.2
			end
			for _, m in st.pylons do
				local h = m:FindFirstChild("Head")
				if h then
					h.Transparency = 0.5 - 0.5 * u
				end
			end
		end, function()
			if whine then
				whine:Stop()
			end
		end)
	end)
end

function Chief.CellSeal(e)
	local st = cells[e.id]
	if not st then
		return
	end
	local s = st.spots
	local centre = (s[1] + s[2] + s[3]) / 3
	local lo, hi = math.huge, -math.huge
	for _, p in s do
		lo, hi = math.min(lo, p.Y), math.max(hi, p.Y)
	end
	local h = hi - lo + 10
	Kit.sound("SealAir", centre, 120, 14, 1.1)
	Kit.sound("ElecZap", centre, 120, 12, 0.7, 0.8)
	Kit.flash(centre + Vector3.new(0, 4, 0), PALE, 2.4, 16, 0.5)
	-- the walls: amber force-field panels with a hazard bar along the foot
	st.walls = {}
	for i = 1, 3 do
		local a, b = s[i], s[i % 3 + 1]
		local mid = (a + b) / 2
		local len = ((b - a) * Vector3.new(1, 0, 1)).Magnitude
		local cf = CFrame.lookAt(Vector3.new(mid.X, lo + h / 2, mid.Z), Vector3.new(b.X, lo + h / 2, b.Z))
		local w = Kit.part("CellWall", Vector3.new(0.2, h, len), cf, AMBER, Enum.Material.ForceField)
		w.Transparency = 0.15
		table.insert(st.walls, w)
		table.insert(st.parts, w)
		-- (the force field alone read faint in a lit room: a thin glowing sheet behind it, brighter at the foot)
		local sheet = Kit.part("CellSheet", Vector3.new(0.1, h * 0.55, len), cf * CFrame.new(0, -h * 0.225, 0), AMBER, Enum.Material.Neon)
		sheet.Transparency = 0.84
		table.insert(st.parts, sheet)
		local foot = Kit.part("CellFoot", Vector3.new(0.25, 0.3, len), CFrame.new(Vector3.new(mid.X, lo + 0.15, mid.Z)) * cf.Rotation, PALE, Enum.Material.Neon)
		foot.Transparency = 0.3
		table.insert(st.parts, foot)
	end
	if table.find(e.inside or {}, LabFx.me()) then
		local edge = LabFx.edges("Cell", AMBER)
		Kit.timeline(0.8, function(u)
			edge(0.55 * (1 - u))
		end, function()
			edge(0)
		end)
		FirstPerson.kick(-3, 0, 2)
	end
	-- the walls breathe while it holds
	st.stopPulse = Kit.timeline(12, function(_, t)
		for i, w in st.walls do
			if w.Parent then
				w.Transparency = 0.1 + 0.12 * (0.5 + 0.5 * math.sin(t * 6 + i * 2))
			end
		end
	end)
end

function Chief.CellTick(e)
	local st = cells[e.id]
	if not st or not st.walls then
		return
	end
	local s = st.spots
	local centre = (s[1] + s[2] + s[3]) / 3
	Kit.sound("SyringeHiss", centre, 70, 8, 0.8, 0.7)
	Kit.floorRing(centre, 0.5, 5, 0.5, AMBER, 0.45)
end

local purgeMist = Kit.emitter({
	Texture = TEX.mist, Color = ColorSequence.new(PALE, AMBER), LightEmission = 0.35, LightInfluence = 0.6,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 7) }),
	Transparency = Kit.seq(0, 1, 0.15, 0.35, 1, 1), Lifetime = NumberRange.new(0.9, 1.6), Speed = NumberRange.new(4, 12),
	SpreadAngle = Vector2.new(180, 30), Drag = 3, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
}, "2x2")
function Chief.CellPurge(e)
	local st = cells[e.id]
	if not st then
		return
	end
	local s = st.spots
	local centre = (s[1] + s[2] + s[3]) / 3
	Kit.sound("SealGust", centre, 140, 14, 1)
	Kit.sound("GasHiss", centre, 100, 10, 0.9, 1.4)
	Kit.flash(centre + Vector3.new(0, 3, 0), PALE, 3, 16, 0.7)
	Fx.burst(purgeMist, centre + Vector3.new(0, 1, 0), Vector3.yAxis, 26)
	Kit.floorRing(centre, 1, 7, 0.5, PALE, 0.8)
	if table.find(e.hit or {}, LabFx.me()) then
		FirstPerson.kick(-6, 3, 5)
		Kit.grade(0.6, PALE, 0.15, -0.2, 6, 0.08)
	end
end

function Chief.CellDrop(e)
	local st = cells[e.id]
	cells[e.id] = nil
	if not st then
		return
	end
	if st.stopPulse then
		st.stopPulse()
	end
	local s = st.spots
	if e.broken and st.pylons[e.broken] then
		-- the shot pylon blows: sparks, it topples
		local m = st.pylons[e.broken]
		local at = s[e.broken]
		Kit.sound("ElecZap", at, 120, 10, 1.1)
		Kit.sparks(at + Vector3.new(0, 3.4, 0), 7, Vector3.yAxis, 26, 1, PALE)
		Kit.flash(at + Vector3.new(0, 3, 0), PALE, 2.6, 12, 0.4)
		local dir = rng:NextUnitVector() * Vector3.new(1, 0, 1)
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.xAxis
		Kit.timeline(0.5, function(u)
			if m.Parent then
				placeModel(m, at, CFrame.fromAxisAngle(dir:Cross(Vector3.yAxis), -u * u * math.rad(80)))
			end
		end)
	end
	if e.why ~= "purged" then
		Kit.sound("PowerDown", (s[1] + s[2] + s[3]) / 3, 100, 10, 1.4, 0.6)
	end
	for _, b in st.beams do
		b.host:Destroy()
	end
	local parts = st.parts
	Kit.timeline(0.5, function(u)
		for _, p in parts do
			if p.Parent and p.Name ~= "LabDisc" and p.Name ~= "Host" then
				p.Transparency = math.max(p.Transparency, u)
			end
		end
	end, function()
		for _, p in parts do
			p:Destroy()
		end
	end)
	task.delay(0.9, function()
		Kit.timeline(0.5, function(u)
			for _, m in st.pylons do
				for _, p in m:GetChildren() do
					if p:IsA("BasePart") then
						p.Transparency = math.max(p.Transparency, u)
					end
				end
			end
		end, function()
			for _, m in st.pylons do
				m:Destroy()
			end
		end)
	end)
end

-- a shot landing on a pylon: a spark + tick so you know it counts
LabFx.props("ChiefPylon", function(m)
	LabFx.onHit(m, function(at)
		Kit.sparks(at, 2, Vector3.yAxis, 14, 1, PALE)
		Kit.sound("MetalClank", at, 60, 6, 1.4, 0.4)
		local st = cells[m:GetAttribute("CellId") or -1]
		local py = st and st.pylons[m:GetAttribute("Pylon") or 0]
		local head = py and py:FindFirstChild("Head")
		if head then
			local hp = (m:GetAttribute("Health") or 1) / math.max(1, m:GetAttribute("MaxHealth") or 1)
			head.Color = PALE:Lerp(Color3.fromRGB(90, 80, 70), 1 - hp)
		end
	end)
end)

-- ============================================================ DECON FOAM
local function laneStrips(n: number): { BasePart }
	local out = {}
	for i = 1, n do
		local p = Kit.part("FoamAim", Vector3.new(4, 0.05, 1), CFrame.new(), AMBER, Enum.Material.Neon)
		p.Transparency = 1
		out[i] = p
	end
	return out
end

function Chief.FoamAim(e)
	local boss = e.boss
	local root = typeof(boss) == "Instance" and boss:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local lanes = e.lanes or 1
	local strips, lanePts = {}, {}
	for l = 1, lanes do
		strips[l] = laneStrips(12)
	end
	local lead = math.max(0.2, (e.at or now() + 0.75) - now())
	Kit.sound("VaultHiss", root.Position, 100, 10, 1.4, 0.5)
	-- the aim lane follows his prod, then locks bright and holds through the spray
	Kit.timeline(lead + 1.0, function(_, t)
		if not root.Parent then
			return
		end
		local locked = t >= lead
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = look.Magnitude > 0.1 and look.Unit or Vector3.zAxis
		local feet = LabFx.floor(root.Position, 0, 12) or root.Position - Vector3.new(0, 4, 0)
		for l = 1, lanes do
			local dir = look
			if lanes == 2 then
				dir = CFrame.Angles(0, math.rad((l == 1 and 1 or -1) * (e.spread or 24) / 2), 0) * look
			end
			if not locked or not lanePts[l] then
				lanePts[l] = Kit.groundLine(feet + dir * 2.5, dir, 34, 3)
			end
			local pts = lanePts[l]
			for i, s in strips[l] do
				local a, b = pts[i], pts[i + 1]
				if a and b then
					Kit.segment(s, a, b, 5 * (locked and 1 or 0.6), 0.06)
					local flick = locked and 0.55 or (0.25 + 0.15 * math.sin(t * 20 - i))
					s.Transparency = 1 - flick * (1 - (i - 1) / 14)
					s.Color = locked and PALE or AMBER
				else
					s.Transparency = 1
				end
			end
		end
	end, function()
		for l = 1, lanes do
			for _, s in strips[l] do
				s:Destroy()
			end
		end
	end)
end

local foamBubbles = Kit.emitter({
	Texture = TEX.mist, Color = ColorSequence.new(FOAM_WET), LightEmission = 0, LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1.2) }),
	Transparency = Kit.seq(0, 0.3, 1, 1), Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(1, 3),
	SpreadAngle = Vector2.new(60, 60), Rotation = NumberRange.new(0, 360),
}, "2x2")
local sprayMist = Kit.emitter({
	Texture = TEX.mist, Color = ColorSequence.new(FOAM_WET, PALE), LightEmission = 0.2, LightInfluence = 0.8,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.4) }),
	Transparency = Kit.seq(0, 0.4, 1, 1), Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(16, 26),
	SpreadAngle = Vector2.new(8, 8), Drag = 2, Rotation = NumberRange.new(0, 360),
}, "2x2")

function Chief.Foam(e)
	if type(e.lanes) ~= "table" then
		return
	end
	local boss = e.boss
	local start = e.at or now()
	local spray, wet, ridge = e.spray or 0.9, e.wet or 1.1, e.ridge or 7
	local width, height = e.width or 5, e.height or 2.6
	local nozzle = function(): Vector3?
		return LabFx.point(boss, { "ProdTip" }, { "RightHand" })
	end
	local n0 = nozzle() or e.lanes[1].pts[1]
	local hiss = Kit.sound("VaultHiss", n0, 120, 12, 1.1, 1.1)
	-- the nozzle: a stream beam to the travelling front + a mist plume
	for _, lane in e.lanes do
		local pts = lane.pts
		local n = #pts
		local beam, a0, a1, host = LabFx.beam(n0, pts[1], FOAM_WET, 1.1, TEX.stream, 0.85)
		beam.TextureSpeed = 4
		beam.LightEmission = 0.3
		beam.LightInfluence = 0.6
		beam.CurveSize0 = 2
		local att = Instance.new("Attachment")
		att.Parent = host
		local mist = sprayMist:Clone()
		mist.Parent = att
		mist.Enabled = true
		mist.Rate = 50
		Kit.timeline(spray + 0.15, function(u)
			local nz = nozzle()
			if nz then
				a0.WorldPosition = nz
				att.WorldPosition = nz
			end
			local k = math.clamp(u * (spray + 0.15) / spray, 0, 1)
			local front = pts[math.max(1, math.ceil(k * n))]
			a1.WorldPosition = front + Vector3.new(0, 0.6, 0)
			if a0.WorldPosition and front then
				mist.EmissionDirection = Enum.NormalId.Front
				att.WorldCFrame = CFrame.lookAt(a0.WorldPosition, front)
			end
		end, function()
			host:Destroy()
		end)
		-- the foam, laid along the lane as the front passes: wet blobs, then SET into the ridge
		for k = 1, n do
			local layAt = (k - 1) / math.max(1, n - 1) * spray
			local p = pts[k]
			task.delay(math.max(0, start + layAt - now()), function()
				local blobs = {}
				for b = 1, 3 do
					local size = rng:NextNumber(1.6, 2.4)
					local off = Vector3.new(rng:NextNumber(-width / 2.6, width / 2.6), 0, rng:NextNumber(-0.8, 0.8))
					local blob = Kit.part("Foam", Vector3.new(size, size * 0.5, size), CFrame.new(p + off + Vector3.new(0, size * 0.18, 0)), FOAM_WET, Enum.Material.Glass)
					blob.Shape = Enum.PartType.Ball
					blob.Transparency = 0.25
					table.insert(blobs, blob)
					if b == 1 then
						local a = Instance.new("Attachment")
						a.Parent = blob
						local bub = foamBubbles:Clone()
						bub.Parent = a
						bub.Rate = 6
						bub.Enabled = true
					end
				end
				-- SET: matte, swelling up into the ridge
				task.delay(wet, function()
					Kit.sound("IceCrack", p, 70, 6, 0.6, 0.45)
					for i, blob in blobs do
						for _, d in blob:GetDescendants() do
							if d:IsA("ParticleEmitter") then
								d.Enabled = false
							end
						end
						-- set: a matte foam lump (a fat cylinder lying along the lane, Snow) swelling up to the ridge height
						local tall = height * rng:NextNumber(0.85, 1.1)
						local base = blob.Position
						local along = (pts[math.min(n, k + 1)] - pts[math.max(1, k - 1)]) * Vector3.new(1, 0, 1)
						along = along.Magnitude > 0.1 and along.Unit or Vector3.xAxis
						local len = rng:NextNumber(2.6, 3.6)
						blob.Shape = Enum.PartType.Cylinder
						blob.Material = Enum.Material.Snow
						blob.Color = FOAM:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0, 0.4))
						blob.Transparency = 0
						local spin = CFrame.fromMatrix(Vector3.zero, along, Vector3.yAxis) * CFrame.Angles(rng:NextNumber(0, 6), 0, 0)
						Kit.timeline(0.25, function(u)
							if blob.Parent then
								local d = 0.6 + (tall - 0.6) * u
								blob.Size = Vector3.new(len, d * (i == 1 and 1 or 0.8), d * (i == 1 and 1 or 0.8))
								blob.CFrame = CFrame.new(Vector3.new(base.X, p.Y + blob.Size.Y * 0.42, base.Z)) * spin
							end
						end)
					end
					task.delay(ridge - 0.6, function()
						Kit.timeline(0.6, function(u)
							for _, blob in blobs do
								if blob.Parent then
									blob.Transparency = u
								end
							end
						end, function()
							for _, blob in blobs do
								blob:Destroy()
							end
						end)
					end)
				end)
			end)
		end
	end
	task.delay(spray + 0.2, function()
		if hiss then
			hiss:Stop()
		end
	end)
end

function Chief.Encase(e)
	local pos = typeof(e.pos) == "Vector3" and e.pos
	if not pos then
		return
	end
	local shell = {}
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		local blob = Kit.part("Encase", Vector3.new(1.5, 2.2, 1.5), CFrame.new(pos + Vector3.new(math.cos(a) * 0.9, 1.0, math.sin(a) * 0.9)) * CFrame.Angles(0, a, rng:NextNumber(-0.2, 0.2)), FOAM, Enum.Material.Snow)
		table.insert(shell, blob)
	end
	Kit.sound("IceCrack", pos, 80, 8, 0.7, 0.9)
	if e.player == LabFx.me() then
		FirstPerson.kick(-4, 0, 3)
		local edge = LabFx.edges("Foam", FOAM)
		Kit.timeline(e.time or 1.6, function(u)
			edge(0.5 * (1 - u * u))
		end, function()
			edge(0)
		end)
	end
	task.delay(e.time or 1.6, function()
		Kit.chunks(pos + Vector3.new(0, 1, 0), 5, 10, FOAM, Enum.Material.Snow)
		for _, b in shell do
			b:Destroy()
		end
	end)
end

-- ============================================================ DECOMPRESSION
local suck = Kit.emitter({
	Texture = TEX.mist, Color = ColorSequence.new(PALE), LightEmission = 0.4, LightInfluence = 0.5,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.4), NumberSequenceKeypoint.new(1, 0.2) }),
	Transparency = Kit.seq(0, 1, 0.3, 0.5, 1, 0.9), Lifetime = NumberRange.new(0.45, 0.6), Speed = NumberRange.new(-9, -7),
	Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward, Rotation = NumberRange.new(0, 360),
}, "2x2")
local blastDust = Kit.emitter({
	Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(120, 112, 98)), LightEmission = 0, LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 5) }),
	Transparency = Kit.seq(0, 0.4, 1, 1), Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(26, 40),
	SpreadAngle = Vector2.new(5, 180), Drag = 5, Rotation = NumberRange.new(0, 360),
}, "2x2")

local function packPoints(boss: Model): { Vector3 }
	local out = {}
	for _, n in { "LeftTankValve", "RightTankValve" } do
		local p = LabFx.point(boss, { n }, nil)
		local a = boss:FindFirstChild(n, true)
		if a then
			table.insert(out, p)
		end
	end
	if #out == 0 then
		for _, p in LabFx.partsNamed(boss, { "LeftTank", "RightTank" }) do
			if #out < 2 then
				table.insert(out, p.Position)
			end
		end
	end
	if #out == 0 then
		local back = LabFx.point(boss, {}, { "UpperTorso" }, Vector3.new(0, 0.6, 1.4))
		if back then
			table.insert(out, back)
		end
	end
	return out
end

function Chief.VentWarn(e)
	local boss = e.boss
	local root = typeof(boss) == "Instance" and boss:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local lead = math.max(0.3, (e.at or now() + 1) - now())
	local radius = e.radius or 18
	local hosts = {}
	for _, p in packPoints(boss) do
		local h = Kit.host(CFrame.new(p), lead + 0.1)
		local a = Instance.new("Attachment")
		a.Parent = h
		local s = suck:Clone()
		s.Parent = a
		s.Rate = 40
		s.Enabled = true
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = AMBER, 8, 0
		l.Parent = h
		table.insert(hosts, { h = h, l = l })
	end
	local scream = Kit.sound("VaultHiss", root.Position, 140, 14, 1.6, 1.3)
	local feet = LabFx.floor(root.Position, 0, 12) or root.Position
	-- the reach: a ring at the blast's edge, an inner ring filling out to it
	local edge, edgeImg = LabFx.disc(feet, radius, AMBER, 0.0, TEX.ring, 2)
	local fill, fillImg = LabFx.disc(feet, 1, PALE, 0.0, TEX.ring, 2)
	Kit.timeline(lead, function(u)
		local nf = LabFx.floor(root.Position, 0, 12) or feet
		edge.CFrame = CFrame.new(nf + Vector3.new(0, 0.07, 0))
		fill.CFrame = CFrame.new(nf + Vector3.new(0, 0.09, 0))
		edgeImg.ImageTransparency = 1 - (0.35 + 0.2 * math.sin(u * 30))
		local r = math.max(1, radius * u)
		fill.Size = Vector3.new(r * 2, 0.05, r * 2)
		fillImg.ImageTransparency = 1 - 0.6 * u
		local pts = packPoints(boss)
		for i, h in hosts do
			if h.h.Parent then
				h.l.Brightness = 2.4 * u / #hosts
				if pts[i] then
					h.h.CFrame = CFrame.new(pts[i])
				end
			end
		end
	end, function()
		edge:Destroy()
		fill:Destroy()
		if scream then
			scream:Stop()
		end
	end)
end

function Chief.Vent(e)
	local pos = typeof(e.pos) == "Vector3" and e.pos
	if not pos then
		return
	end
	local radius = e.radius or 18
	Kit.sound("SealGust", pos, 180, 16, 0.9, 1.2)
	Kit.sound("IceMist", pos, 160, 14, 0.8)
	Kit.flash(pos + Vector3.new(0, 4, 0), PALE, 3, 18, 0.5)
	Kit.floorRing(pos, 2, radius, 0.4, PALE, 0.9, 2.4)
	Kit.airRing(pos + Vector3.new(0, 4, 0), 2, radius * 0.7, 0.45, PALE, 0.6)
	Fx.burst(blastDust, pos + Vector3.new(0, 0.6, 0), Vector3.yAxis, 30)
	Room.flicker(pos, 30, 0.5, 0.5)
	if Kit.near(pos, radius + 6) then
		Kit.fov(6, 0.5)
	end
	for _, h in e.hits or {} do
		LabFx.push(h, 1)
	end
end

-- ============================================================ RUPTURE (P2)
local jet = Kit.emitter({
	Texture = TEX.mist, Color = ColorSequence.new(PALE, AMBER), LightEmission = 0.5, LightInfluence = 0.4,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 3.2) }),
	Transparency = Kit.seq(0, 0.25, 1, 1), Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(14, 20),
	SpreadAngle = Vector2.new(9, 9), Drag = 3, Rotation = NumberRange.new(0, 360), Rate = 45,
}, "2x2")
local ruptured = {} -- boss -> { parts, conns }

local function addJet(boss: Model)
	if ruptured[boss] then
		return
	end
	local st = { hidden = {} }
	ruptured[boss] = st
	-- the left tank's shell blows off: hide it, fling chunks
	local shell = LabFx.partsNamed(boss, { "LeftTank" })
	local torso = boss:FindFirstChild("UpperTorso")
	local at = shell[1] and shell[1].Position or (torso and torso.CFrame:PointToWorldSpace(Vector3.new(-0.7, 0.5, 1.3)))
	for _, p in shell do
		if not p.Name:find("Valve") then
			table.insert(st.hidden, { p, p.LocalTransparencyModifier })
			p.LocalTransparencyModifier = 1
		end
	end
	if at then
		Kit.chunks(at, 5, 22, Color3.fromRGB(196, 150, 60), Enum.Material.Metal, torso and -torso.CFrame.LookVector or nil, 0.8)
		Kit.sparks(at, 6, Vector3.yAxis, 30, 1, PALE)
	end
	-- the jet, out of the back of the pack, left and up (on the torso so it rides with him)
	if torso then
		local a = Instance.new("Attachment")
		a.Name = "RuptureJet"
		a.CFrame = CFrame.new(-0.7, 0.6, 1.3) * CFrame.Angles(math.rad(40), math.rad(-30), 0)
		a.Parent = torso
		local j = jet:Clone()
		j.EmissionDirection = Enum.NormalId.Back
		j.Parent = a
		j.Enabled = true
		st.att = a
		local hiss = Kit.sound("GasHiss", torso, 80, 8, 1.2, 0.7)
		if hiss then
			hiss.Looped = true
			st.hiss = hiss
		end
	end
end

function Chief.Rupture(e)
	local boss = e.boss
	if typeof(boss) ~= "Instance" then
		return
	end
	local root = boss:FindFirstChild("HumanoidRootPart")
	local at = root and root.Position or Vector3.zero
	Kit.sound("BloaterPop", at, 200, 16, 0.6, 1.2)
	Kit.sound("SealGust", at, 200, 16, 0.7, 1.2)
	Kit.flash(at + Vector3.new(0, 4, 0), PALE, 3.2, 18, 0.7)
	Kit.airRing(at + Vector3.new(0, 4, 0), 2, 14, 0.5, PALE, 0.5)
	Room.flicker(at, 50, 0.8, 0.7)
	if Kit.near(at, 30) then
		FirstPerson.kick(-5, 2, 4)
	end
	addJet(boss)
end

function Chief.track(model: Model)
	if model:GetAttribute("Ruptured") then
		addJet(model)
	end
end

function Chief.untrack(model: Model)
	local st = ruptured[model]
	ruptured[model] = nil
	if st then
		if st.att then
			st.att:Destroy()
		end
		if st.hiss then
			st.hiss:Destroy()
		end
	end
end
Chief.dead = function(e)
	if typeof(e.boss) == "Instance" then
		local st = ruptured[e.boss]
		if st and st.hiss then
			st.hiss:Destroy()
			st.hiss = nil
		end
	end
	for id in cells do
		Chief.CellDrop({ id = id, why = "boss down" })
	end
end

return Chief
