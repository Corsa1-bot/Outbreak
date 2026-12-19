-- THE DIRECTOR's abilities on the clients (server Zombie/Bosses/Director; design assets/design/Map3/BOSS_ABILITIES.md).
-- Cold reactor cyan + white, never warm or red.
--   Command: the crown flashes, his raised hand lit; the SENTRY LAMPS (server DirectorLamp models in BossProps, attrs
--     Spot / Lock / Seen / Ceiling) unfold from the ceiling: a housing on a drop arm, a light cone to a floor spot that
--     slides after its player, a ring filling with the lock (pale -> white, a ticking that quickens), the burst (cyan
--     tracers), shot down (sparks, it swings dead) or killed by the power cut (flickers out).
--   Grid: the cable into the floor; a faint tile grid on his floor, each beat's cells glowing up over the warn, then
--     DISCHARGING (white-hot tiles, arcs, a crack of sound), the next pattern following.
--   Scan / Ghost: a camera sweep round the room, then a hologram of each player walks their own path a few seconds
--     behind them, freezing the floor where it steps (its reach ringed on the floor).
--   Override: a klaxon, the room lamps turn his cold cyan. Rip: the cables torn from his crown (Services/Lab cuts the power).
local RunService = game:GetService("RunService")

local Kit = require(script.Parent.Kit)
local LabFx = require(script.Parent.LabFx)
local Room = require(script.Parent.Room)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local Director = {}
local TEX = Kit.TEX
local rng = Kit.rng

local CYAN = Color3.fromRGB(110, 180, 255)
local ICE = Color3.fromRGB(176, 214, 255)
local WHITE = Color3.fromRGB(236, 246, 255)
local HOUSING = Color3.fromRGB(44, 48, 54)

local function now(): number
	return workspace:GetServerTimeNow()
end

local function crown(boss): Vector3?
	return LabFx.point(boss, { "CrownTop" }, { "Head" }, Vector3.new(0, 1, 0))
end

-- ============================================================ COMMAND + SENTRY LAMPS
function Director.Command(e)
	local boss = e.boss
	if typeof(boss) ~= "Instance" then
		return
	end
	local lead = math.max(0.3, (e.at or now() + 1.2) - now())
	local c = crown(boss)
	if not c then
		return
	end
	local host = Kit.host(CFrame.new(c), lead + 0.3)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = ICE, 10, 0
	l.Parent = host
	Kit.sound("PowerUpHum", c, 120, 12, 1.6, 0.9)
	Kit.timeline(lead, function(u)
		local p = crown(boss)
		if p then
			host.CFrame = CFrame.new(p)
		end
		l.Brightness = 2.4 * u * (0.75 + 0.25 * math.sin(u * 40))
	end, function()
		local p = crown(boss) or c
		Kit.sound("ElemElecShot", p, 120, 10, 0.8, 2)
		Kit.airRing(p, 0.5, 5, 0.3, WHITE, 0.7)
	end)
end

local lamps = {} -- model -> state
local lit = 0 -- lamps with a light (at most 2)

local function buildLamp(m: Model)
	local hit = m:WaitForChild("Hit", 2)
	if not hit or lamps[m] then
		return
	end
	local pos = hit.Position
	local ceiling = m:GetAttribute("Ceiling")
	local top = typeof(ceiling) == "number" and ceiling or pos.Y + 3
	local st = { m = m, pos = pos, spot = m:GetAttribute("Spot"), lock = 0, born = os.clock() }
	lamps[m] = st
	-- housing: a mount on the ceiling, a drop arm, the lamp head with its lens toward the spot
	st.mount = Kit.part("LampMount", Vector3.new(1.6, 0.3, 1.6), CFrame.new(pos.X, top - 0.15, pos.Z), HOUSING, Enum.Material.Metal)
	st.arm = Kit.part("LampArm", Vector3.new(0.3, 0.1, 0.3), CFrame.new(pos.X, top, pos.Z), HOUSING, Enum.Material.Metal)
	st.head = Kit.part("LampHead", Vector3.new(1.3, 1.1, 1.7), CFrame.new(pos.X, top, pos.Z), HOUSING, Enum.Material.Metal)
	st.lens = Kit.part("LampLens", Vector3.new(0.2, 0.9, 0.9), CFrame.new(pos), ICE, Enum.Material.Neon)
	st.lens.Shape = Enum.PartType.Cylinder
	st.lens.Transparency = 0.3
	-- the cone + the floor ring
	local a0 = Instance.new("Attachment")
	a0.Parent = st.lens
	local tgt = Kit.host(CFrame.new(pos - Vector3.new(0, 8, 0)))
	local a1 = Instance.new("Attachment")
	a1.Parent = tgt
	st.tgt = tgt
	local cone = Instance.new("Beam")
	cone.Attachment0, cone.Attachment1 = a0, a1
	cone.Width0, cone.Width1 = 0.8, 6.4
	cone.Texture = TEX.shaft
	cone.TextureMode = Enum.TextureMode.Stretch
	cone.LightEmission, cone.LightInfluence = 1, 0
	cone.FaceCamera = true
	cone.Color = ColorSequence.new(ICE)
	cone.Transparency = NumberSequence.new(0.86, 0.94)
	cone.Parent = st.lens
	st.cone = cone
	local spot = typeof(st.spot) == "Vector3" and st.spot or pos - Vector3.new(0, 8, 0)
	st.ring, st.ringImg = LabFx.disc(spot, 3.2, ICE, 0.7, TEX.ring, 2)
	st.fill, st.fillImg = LabFx.disc(spot, 0.5, WHITE, 0, TEX.ring, 2.4)
	if lit < 2 then
		lit += 1
		st.lit = true
		local l = Instance.new("SpotLight")
		l.Face = Enum.NormalId.Front
		l.Color, l.Range, l.Brightness, l.Angle, l.Shadows = ICE, 18, 2, 30, false
		l.Parent = st.head
		st.light = l
	end
	Kit.sound("ShutterRoll", pos, 90, 10, 1.5, 0.45)
	Kit.sound("MetalClank", pos, 90, 10, 0.9, 0.6)
	-- the ticking that quickens with the lock
	st.tick = 0
	st.conn = RunService.RenderStepped:Connect(function(dt)
		if not m.Parent then
			return
		end
		local age = os.clock() - st.born
		local drop = math.clamp(age / 0.45, 0, 1)
		local headY = top - 0.3 - (top - 0.3 - pos.Y) * (1 - (1 - drop) ^ 3)
		local want = m:GetAttribute("Spot")
		if typeof(want) == "Vector3" then
			st.spot = st.spot and st.spot:Lerp(want, math.min(1, dt * 12)) or want
		end
		local s = st.spot or pos - Vector3.new(0, 8, 0)
		local lock = m:GetAttribute("Lock") or 0
		st.lock += (lock - st.lock) * math.min(1, dt * 14)
		local headPos = Vector3.new(pos.X, headY, pos.Z)
		local look = CFrame.lookAt(headPos, s + Vector3.new(0, 0.1, 0))
		st.head.CFrame = look
		st.lens.CFrame = look * CFrame.new(0, 0, -0.9) * CFrame.Angles(0, math.rad(90), 0)
		local armLen = math.max(0.1, top - headY)
		st.arm.Size = Vector3.new(0.3, armLen, 0.3)
		st.arm.CFrame = CFrame.new(pos.X, top - armLen / 2, pos.Z)
		tgt.CFrame = CFrame.new(s + Vector3.new(0, 0.1, 0))
		st.ring.CFrame = CFrame.new(s + Vector3.new(0, 0.07, 0))
		st.fill.CFrame = CFrame.new(s + Vector3.new(0, 0.09, 0))
		local r = math.max(0.4, 3.2 * st.lock)
		st.fill.Size = Vector3.new(r * 2, 0.05, r * 2)
		st.fillImg.ImageTransparency = 1 - (0.25 + 0.6 * st.lock)
		local seen = m:GetAttribute("Seen") ~= false
		st.ringImg.ImageTransparency = seen and (1 - (0.55 + 0.35 * st.lock)) or 0.8
		st.ringImg.ImageColor3 = ICE:Lerp(WHITE, st.lock)
		cone.Transparency = NumberSequence.new(0.88 - 0.25 * st.lock * drop, 0.95 - 0.1 * st.lock)
		st.lens.Color = ICE:Lerp(WHITE, st.lock)
		if st.light then
			st.light.Brightness = (1.2 + 1.6 * st.lock) * drop
		end
		-- ticks: faster as it locks on
		if st.lock > 0.05 then
			st.tick -= dt
			if st.tick <= 0 then
				st.tick = 0.5 - 0.4 * st.lock
				Kit.sound("PerkCharge", s, 60, 8, 1 + st.lock, 0.8 + st.lock)
			end
		end
	end)
	LabFx.onHit(m, function(at)
		Kit.sparks(at, 3, Vector3.yAxis, 18, 1, WHITE)
		Kit.sound("MetalClank", at, 70, 8, 1.5, 0.4)
	end)
end

local function removeLamp(m: Model, why: string?)
	local st = lamps[m]
	lamps[m] = nil
	if not st then
		return
	end
	st.conn:Disconnect()
	if st.lit then
		lit -= 1
	end
	local pos = st.head.Position
	local parts = { st.mount, st.arm, st.head, st.lens, st.ring, st.fill, st.tgt }
	if why == "shot" then
		Kit.sound("ElecZap", pos, 120, 10, 1.2, 1)
		Kit.sparks(pos, 8, Vector3.new(0, -1, 0), 22, 1, WHITE)
		Kit.flash(pos, WHITE, 2.4, 12, 0.35)
		Kit.chunks(pos, 4, 14, HOUSING, Enum.Material.Metal, nil, 0.5)
	elseif why == "power" or why == "dead" then
		Kit.sound("LightFlicker", pos, 70, 8, 1, 1.4)
	end
	st.ring:Destroy()
	st.fill:Destroy()
	st.cone.Enabled = false
	-- the dead lamp swings / flickers out, then is gone
	local head0 = st.head.CFrame
	Kit.timeline(0.8, function(u)
		local on = why ~= "shot" and u < 0.5 and math.random() < 0.5
		st.lens.Color = on and ICE or Color3.fromRGB(40, 50, 60)
		if st.light then
			st.light.Enabled = on
		end
		if why == "shot" then
			st.head.CFrame = head0 * CFrame.Angles(math.rad(50) * math.sin(u * 8) * (1 - u), 0, 0)
		end
	end, function()
		task.delay(0.4, function()
			for _, p in parts do
				p:Destroy()
			end
		end)
	end)
end

LabFx.props("DirectorLamp", function(m)
	buildLamp(m)
	m.AncestryChanged:Connect(function(_, parent)
		if not parent then
			-- (LampOff names the reason first; a plain removal fades it)
			task.delay(0.05, removeLamp, m, nil)
		end
	end)
end)

function Director.LampOff(e)
	for m in lamps do
		if m:GetAttribute("LampId") == e.id then
			removeLamp(m, e.why)
			return
		end
	end
end

function Director.Shot(e)
	if typeof(e.from) ~= "Vector3" or typeof(e.to) ~= "Vector3" then
		return
	end
	local beam, _, _, host = LabFx.beam(e.from, e.to, WHITE, 0.25, TEX.band, 0.95)
	beam.TextureSpeed = 0
	Kit.timeline(0.09, function(u)
		beam.Width0, beam.Width1 = 0.25 * (1 - u), 0.15 * (1 - u)
	end, function()
		host:Destroy()
	end)
	Kit.sound("ElemElecShot", e.from, 140, 12, 1.1, 1.8)
	Kit.sparks(e.to, 2, Vector3.yAxis, 14, 1, ICE)
	if e.hit and e.player == LabFx.me() then
		FirstPerson.kick(-2.5, rng:NextNumber(-2, 2), 1.5)
		local edge = LabFx.edges("Sentry", ICE)
		Kit.timeline(0.3, function(u)
			edge(0.4 * (1 - u))
		end)
	end
end

-- ============================================================ GRID OVERLOAD
local grids = {} -- boss -> state

function Director.GridWarn(e)
	local boss = e.boss
	if typeof(boss) ~= "Instance" then
		return
	end
	local lead = math.max(0.2, (e.at or now() + 0.8) - now())
	task.delay(lead, function()
		local tip = LabFx.point(boss, { "KeyTip" }, { "RightHand" }) or boss:GetPivot().Position
		local floor = LabFx.floor(tip, 2, 6) or tip
		Kit.sound("ElecBlast", floor, 160, 14, 1.3, 0.6)
		Kit.sparks(floor + Vector3.new(0, 0.3, 0), 8, Vector3.yAxis, 24, 1, ICE)
		Kit.flash(floor + Vector3.new(0, 1, 0), WHITE, 2.6, 14, 0.4)
		Kit.crackDecal(floor, Vector3.yAxis, 3, Color3.fromRGB(20, 26, 34), 6, 2, 0.8)
	end)
end

local PATTERNS = {
	checker = function(i, j)
		return (i + j) % 2 == 0
	end,
	inverse = function(i, j)
		return (i + j) % 2 ~= 0
	end,
	rings = function(i, j)
		return math.max(math.abs(i), math.abs(j)) % 2 == 0
	end,
	ringsOut = function(i, j)
		return math.max(math.abs(i), math.abs(j)) % 2 == 1
	end,
	cross = function(i, j)
		return i == 0 or j == 0 or math.abs(i) == math.abs(j)
	end,
	stripes = function(i, _j)
		return i % 2 == 0
	end,
	stripesOff = function(i, _j)
		return i % 2 ~= 0
	end,
}

function Director.Grid(e)
	if typeof(e.frame) ~= "CFrame" or type(e.cells) ~= "table" or type(e.beats) ~= "table" then
		return
	end
	local boss = e.boss
	local cell, warn = e.cell or 7, e.warn or 0.9
	local frame = e.frame
	local tiles = {}
	for _, c in e.cells do
		local i, j, y = c[1], c[2], c[3]
		local w = frame * Vector3.new(i * cell, 0, -j * cell)
		local at = Vector3.new(w.X, y, w.Z)
		-- each cell a tile with a dark gap round it: faint from the start (the grid reads before the first beat), the
		-- beat's glow on top
		local fill = Kit.part("GridCell", Vector3.new(cell - 0.6, 0.06, cell - 0.6), CFrame.new(at + Vector3.new(0, 0.05, 0)) * frame.Rotation, ICE, Enum.Material.Neon)
		fill.Transparency = 0.93
		tiles[#tiles + 1] = { i = i, j = j, at = at, fill = fill }
	end
	local st = { tiles = tiles }
	grids[boss] = st
	local buzz = Kit.sound("ElecBuzz", frame.Position, 120, 12, 1, 0.7)
	if buzz then
		buzz.Looped = true
	end
	local glow = Kit.host(CFrame.new(frame.Position + Vector3.new(0, 2, 0)))
	local gl = Instance.new("PointLight")
	gl.Color, gl.Range, gl.Brightness = ICE, 18, 0
	gl.Parent = glow
	local last = e.beats[#e.beats].at
	st.stop = Kit.timeline(math.max(0.2, last - now()) + 0.6, function()
		local t = now()
		local light = 0
		for _, tile in tiles do
			local k = 0
			local hot = false
			for _, b in e.beats do
				local fn = PATTERNS[b.pattern]
				if fn and fn(tile.i, tile.j) then
					local d = t - b.at
					if d > -warn and d <= 0 then
						k = math.max(k, (1 + d / warn) ^ 1.6 * 0.6 + 0.12 * math.sin(t * 30))
					elseif d > 0 and d < 0.22 then
						k = 1
						hot = true
					end
				end
			end
			-- (the warn glows cold blue and stops short of solid; white only on the discharge: lit tiles read as one
			-- white floor in Play otherwise)
			-- (lead 2026-12-19: the lit grid still read as a white floor in the capture: the discharge is ICE at 0.35, the warn
			-- tops out at ~0.5 so the dark gaps between cells always show)
			tile.fill.Transparency = hot and 0.35 or 0.93 - math.clamp(k, 0, 1) * 0.45
			tile.fill.Color = hot and ICE or CYAN
			light = math.max(light, k)
		end
		gl.Brightness = 1.2 * light
	end, function()
		if buzz then
			buzz:Destroy()
		end
		glow:Destroy()
		for _, tile in tiles do
			tile.fill:Destroy()
		end
		if grids[boss] == st then
			grids[boss] = nil
		end
	end)
	-- each discharge: a crack of sound, arcs over a few lit cells
	for _, b in e.beats do
		task.delay(math.max(0, b.at - now()), function()
			if grids[boss] ~= st then
				return
			end
			Kit.sound("TowerZap", frame.Position, 180, 16, 0.85, 1.2)
			Kit.sound("ElecZap", frame.Position, 160, 14, 0.7, 0.9)
			local fn = PATTERNS[b.pattern]
			local n = 0
			for _, tile in tiles do
				if fn and fn(tile.i, tile.j) and n < 6 and rng:NextNumber() < 0.4 then
					n += 1
					Kit.sparks(tile.at + Vector3.new(0, 0.2, 0), 2, Vector3.yAxis, 16, 1, WHITE)
				end
			end
			Room.flicker(frame.Position, 40, 0.25, 0.4)
		end)
	end
end

function Director.GridHit(e)
	if table.find(e.hits or {}, LabFx.me()) then
		FirstPerson.kick(-5, rng:NextNumber(-3, 3), 4)
		local edge = LabFx.edges("Grid", WHITE)
		Kit.timeline(0.4, function(u)
			edge(0.55 * (1 - u))
		end)
		Kit.fov(-3, 0.3)
	end
end

-- ============================================================ SECURITY PLAYBACK
function Director.Scan(e)
	local boss = e.boss
	local root = typeof(boss) == "Instance" and boss:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local lead = math.max(0.3, (e.at or now() + 0.9) - now())
	Kit.sound("PerkStatic", root.Position, 140, 14, 0.8, 2)
	Kit.sound("PowerUpHum", root.Position, 140, 14, 2.2, 0.6)
	-- a scan blade: a tall thin sheet of light turning round him once
	local blade, a0, a1, host = LabFx.beam(root.Position, root.Position, ICE, 7, TEX.shaft, 0.35)
	blade.TextureMode = Enum.TextureMode.Stretch
	blade.FaceCamera = false
	local c = crown(boss)
	Kit.timeline(lead, function(u)
		local p = crown(boss) or c or root.Position
		local ang = u * math.pi * 2
		local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
		a0.WorldPosition = p
		a1.WorldPosition = p + dir * 40 - Vector3.new(0, 4, 0)
		a0.WorldCFrame = CFrame.lookAt(p, p + dir) * CFrame.Angles(0, 0, math.rad(90))
		a1.WorldCFrame = CFrame.new(a1.WorldPosition) * a0.WorldCFrame.Rotation
		blade.Transparency = NumberSequence.new(0.6 + 0.2 * u, 1)
	end, function()
		host:Destroy()
	end)
end

local ghosts = {} -- player -> state

local function ghostFigure(): { BasePart }
	local parts = {}
	local function add(name, size, off)
		local p = Kit.part(name, size, CFrame.new(), ICE, Enum.Material.ForceField)
		p.Transparency = 0.05
		table.insert(parts, { p = p, off = off })
	end
	add("GHead", Vector3.new(1.1, 1.1, 1.1), CFrame.new(0, 1.6, 0))
	add("GTorso", Vector3.new(1.8, 2, 1), CFrame.new(0, 0, 0))
	add("GArmL", Vector3.new(0.7, 1.9, 0.7), CFrame.new(-1.3, 0, 0))
	add("GArmR", Vector3.new(0.7, 1.9, 0.7), CFrame.new(1.3, 0, 0))
	add("GLegL", Vector3.new(0.8, 2, 0.8), CFrame.new(-0.45, -2, 0))
	add("GLegR", Vector3.new(0.8, 2, 0.8), CFrame.new(0.45, -2, 0))
	return parts
end

local function tapeAt(pts, t: number): (Vector3?, Vector3?)
	if #pts == 0 then
		return nil
	end
	if t <= pts[1][1] then
		return pts[1][2], nil
	end
	for k = #pts, 1, -1 do
		if pts[k][1] <= t then
			local a, b = pts[k], pts[k + 1]
			if not b then
				return a[2], nil
			end
			return a[2]:Lerp(b[2], (t - a[1]) / math.max(1e-3, b[1] - a[1])), b[2] - a[2]
		end
	end
	return pts[1][2], nil
end

function Director.Ghost(e)
	local p = e.player
	if typeof(p) ~= "Instance" or type(e.pts) ~= "table" then
		return
	end
	if ghosts[p] then
		ghosts[p].stop()
	end
	local st = { pts = e.pts }
	ghosts[p] = st
	local figure = ghostFigure()
	local ring, ringImg = LabFx.disc(Vector3.zero, 3.2, ICE, 0.5, TEX.ring, 2)
	-- its own cold light: a dim ForceField figure alone was a faint outline in a dark hall (Play capture 2026-12-19)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = ICE, 9, 0, false
	glow.Parent = figure[2].p
	local delay, time, start = e.delay or 2.4, e.time or 4.5, e.at or now()
	local lastFrost = Vector3.new(1e9, 0, 0)
	local look = Vector3.zAxis
	local hum = Kit.sound("VaultHum", Vector3.zero, 60, 8, 1.4, 0.6)
	local mine = p == LabFx.me()
	st.stop = Kit.timeline(time + 0.4, function(u, t)
		local feet, vel = tapeAt(st.pts, now() - delay)
		if not feet then
			return
		end
		if vel and vel.Magnitude > 0.05 then
			local fl = vel * Vector3.new(1, 0, 1)
			if fl.Magnitude > 0.05 then
				look = look:Lerp(fl.Unit, 0.3).Unit
			end
		end
		local body = CFrame.lookAt(feet + Vector3.new(0, 3, 0), feet + Vector3.new(0, 3, 0) + look)
		local fade = math.clamp((t) / 0.3, 0, 1) * math.clamp((time + 0.4 - t) / 0.4, 0, 1)
		local flick = 0.1 + 0.15 * math.sin(t * 40) * math.sin(t * 7)
		for _, f in figure do
			f.p.CFrame = body * f.off
			f.p.Transparency = 1 - (0.95 - flick) * fade
		end
		glow.Brightness = 1.6 * fade
		ring.CFrame = CFrame.new(feet + Vector3.new(0, 0.07, 0))
		ringImg.ImageTransparency = 1 - (mine and 0.75 or 0.45) * fade
		if hum then
			hum.Parent = figure[2].p
		end
		-- the floor freezes where it walks
		if (feet - lastFrost).Magnitude > 1.6 then
			lastFrost = feet
			local d, img = LabFx.disc(feet, 1.6, WHITE, 0.6, TEX.splat, 1)
			img.Rotation = rng:NextNumber(0, 360)
			Kit.timeline(1.6, function(k)
				img.ImageTransparency = 1 - 0.6 * (1 - k)
			end, function()
				d:Destroy()
			end)
			if rng:NextNumber() < 0.4 then
				Kit.sound("IceCrack", feet, 50, 6, 1.3, 0.35)
			end
		end
	end, function()
		for _, f in figure do
			f.p:Destroy()
		end
		ring:Destroy()
		if hum then
			hum:Destroy()
		end
		if ghosts[p] == st then
			ghosts[p] = nil
		end
	end)
end

function Director.GhostMore(e)
	local st = ghosts[e.player]
	if st and type(e.pts) == "table" then
		for _, pt in e.pts do
			table.insert(st.pts, pt)
		end
	end
end

function Director.GhostEnd(_e) end

function Director.Frost(e)
	local pos = typeof(e.pos) == "Vector3" and e.pos
	if pos then
		Kit.sound("IceShatter", pos, 80, 8, 1.2, 0.7)
		Kit.floorRing(pos, 0.5, 3.5, 0.3, WHITE, 0.8)
	end
	if e.player == LabFx.me() then
		FirstPerson.kick(-3, 0, 2.5)
		local edge = LabFx.edges("Frost", ICE)
		Kit.timeline(0.6, function(u)
			edge(0.5 * (1 - u))
		end)
	end
end

-- ============================================================ PHASES
local cold = {} -- boss -> Room handle
function Director.Override(e)
	local boss = e.boss
	local root = typeof(boss) == "Instance" and boss:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local at = root.Position
	Kit.sound("TubeKlaxon", at, 260, 30, 1, 1.2)
	Kit.flash(at + Vector3.new(0, 6, 0), ICE, 2.8, 18, 0.8)
	if not cold[boss] then
		local h = Room.grab(at, 80)
		cold[boss] = h
		local t0 = os.clock()
		Room.drive(h, function(s)
			local k = math.clamp((os.clock() - t0) / 1.0, 0, 1)
			-- a klaxon beat in the first 2.4 s, then they hold cold
			local beat = os.clock() - t0 < 2.4 and (0.7 + 0.3 * math.sin((os.clock() - t0) * 8)) or 1
			s.light.Color = s.color:Lerp(ICE, 0.7 * k)
			s.light.Brightness = s.base * beat
		end)
	end
end

function Director.Rip(e)
	local boss = e.boss
	if typeof(boss) ~= "Instance" then
		return
	end
	-- the tear lands 1.1 s in (BossPose RIP)
	task.delay(1.1, function()
		local c = crown(boss)
		if not c then
			return
		end
		Kit.sound("ElecBlast", c, 260, 20, 0.8, 1.3)
		Kit.sound("PowerArc", c, 200, 16, 0.9, 1)
		Kit.flash(c, WHITE, 3.2, 18, 0.6)
		Kit.sparks(c, 14, Vector3.yAxis, 32, 1.2, WHITE)
		Kit.airRing(c, 1, 16, 0.5, ICE, 0.6)
		Kit.chunks(c, 5, 22, Color3.fromRGB(30, 32, 36), Enum.Material.Rubber, nil, 0.5)
		if Kit.near(c, 50) then
			FirstPerson.kick(-6, 3, 5)
			Kit.grade(0.8, ICE, 0.2, -0.3, 5, 0.06)
		end
	end)
	-- (Services/Lab cuts the power on Phase 3: the room handle lets go so the cut owns the lights)
	if cold[boss] then
		Room.release(cold[boss])
		cold[boss] = nil
	end
end

local function clear(boss)
	if cold[boss] then
		Room.release(cold[boss])
		cold[boss] = nil
	end
	local st = grids[boss]
	if st and st.stop then
		st.stop()
	end
	for p, g in ghosts do
		g.stop()
		ghosts[p] = nil
	end
end
function Director.untrack(model)
	clear(model)
end
function Director.dead(e)
	clear(e.boss)
	for m in lamps do
		removeLamp(m, "dead")
	end
end

return Director
