-- Map 3 "The Lab": the core giant (SUBJECT ZERO). Server side: the per-round state of the held giant (r1-24) and the
-- r25 breakout fight. The look is all client (World/LabCore): this module owns the state folder, the timing, the hits.
--
-- API (S2's objective systems call these; all safe to call any time, on any map):
--   LabCore.setRound(n)        apply round n's row (Config/LabCore.Rounds); auto from workspace attr Round on the Lab
--   LabCore.roundEnd(n?)       round-end beats (tremor, false alarm, the r24 heartbeat stop); auto from attr Cleared
--   LabCore.sweep(on, speed?)  the eye sweep through the N viewport during uploads (speed 1, 1.4, 1.8 ...)
--   LabCore.cue(name)          one-shots S2 times: "strobe" (r5 boss spawn), "switchover" (backup power), "lightsOut"
--                              (r20 Director P3: eyes wide + clamp 2), "pulse", "tremor", "falseAlarm", "growl", "bump"
--   LabCore.breakout()         r25: the breakout + the fight; LabCore.onDeath (RBXScriptSignal) fires when it is dead
--   LabCore.state              ReplicatedStorage.LabCore (Folder): every attr the clients draw from (late joiners land right)
-- Dev (Studio): workspace attr DevCore = "r:<n>" | "sweep" | "breakout" | "p2" | "p3" | "kill" | "freeze" | "end" |
--   "cue:<name>" | "reset" | "stub" (skill dawn-lab-core). No CoreCentre hook in Studio = a stub core is built first.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")

local Config = require(ReplicatedStorage.Shared.Config.LabCore)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Shootables = require(script.Parent.Shootables)
local DevPrompt = require(script.Parent.DevPrompt)

local LabCore = {}
local died = Instance.new("BindableEvent")
LabCore.died = died
LabCore.onDeath = died.Event

local state = ReplicatedStorage:FindFirstChild("LabCore") or Instance.new("Folder")
state.Name = "LabCore"
state.Parent = ReplicatedStorage
LabCore.state = state

local F = Config.Fight
local S = Config.Giant.Scale
local function now(): number
	return workspace:GetServerTimeNow()
end
local function cue(data)
	Remotes.get("LabCore"):FireAllClients(data)
end

-- ============================================================ hooks + geometry
local function level1(): Instance?
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("Level1")
end
local function hooksOf(kind: string): { BasePart }
	local out = {}
	local l1 = level1()
	local folder = l1 and l1:FindFirstChild("LabHooks")
	if folder then
		for _, p in folder:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("Kind") == kind then
				table.insert(out, p)
			end
		end
	end
	table.sort(out, function(a, b) -- (same order on every client: by Id)
		return tostring(a:GetAttribute("Id") or a.Name) < tostring(b:GetAttribute("Id") or b.Name)
	end)
	return out
end
local function hook(kind: string, id: any?): BasePart?
	for _, p in hooksOf(kind) do
		if id == nil or p:GetAttribute("Id") == id or p:GetAttribute("Dir") == id or p:GetAttribute("Spot") == id then
			return p
		end
	end
	return nil
end
LabCore.hook, LabCore.hooksOf = hook, hooksOf

local G = { C = Config.Geo.Centre, colR = Config.Geo.ColumnR, F = Config.Geo.F, R = Config.Geo.Radius, rings = {} }
local function resolve()
	local c = hook("CoreCentre")
	local pos = c and c.Position or Config.Geo.Centre
	if c and c:GetAttribute("PitY") then
		pos = Vector3.new(pos.X, c:GetAttribute("PitY"), pos.Z)
	end
	G.C = pos
	G.colR = c and c:GetAttribute("Radius") or Config.Geo.ColumnR
	G.F = c and c:GetAttribute("F") or pos.Y + 24
	G.R = c and c:GetAttribute("CoreRadius") or Config.Geo.Radius
	G.rings = {}
	for i, h in Config.Geo.Rings do
		G.rings[i] = G.F + h
	end
	state:SetAttribute("C", G.C)
	state:SetAttribute("ColR", G.colR)
	state:SetAttribute("F", G.F)
	state:SetAttribute("R", G.R)
end

-- yaw (deg, 0 = +Z north, 90 = +X) from the centre toward a viewport (hook if present, else the PLAN compass)
local COMPASS = { N = 0, W = 90, S = 180, E = -90 } -- (PLAN: east = right walking in = -X)
local function yawTo(p: Vector3): number
	local d = p - G.C
	return math.deg(math.atan2(d.X, d.Z))
end
local function faceYaw(dir: string?): number
	dir = dir or "S"
	local v = hook("Viewport", dir)
	if v then
		return yawTo(v.Position)
	end
	return COMPASS[dir] or 180
end
local function dirOf(yaw: number): Vector3
	return Vector3.new(math.sin(math.rad(yaw)), 0, math.cos(math.rad(yaw)))
end
local function standY(): number
	return G.C.Y + Config.Giant.SoleBelowPelvis * S
end
local function eyePos(yaw: number): Vector3
	return Vector3.new(G.C.X, G.C.Y + Config.Giant.HangLift + (Config.Giant.SoleBelowPelvis + Config.Giant.EyeUp) * S, G.C.Z) + dirOf(yaw) * 0.9 * S
end

-- ============================================================ players
local function bodies(): { { p: Player, root: BasePart, hum: Humanoid } }
	local out = {}
	for _, p in Players:GetPlayers() do
		local hum, root = Survivors.standing(p)
		if hum and root then
			table.insert(out, { p = p, root = root, hum = hum })
		end
	end
	return out
end
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function inCore(pos: Vector3): boolean
	return flat(pos - G.C).Magnitude <= G.R + 4 and pos.Y > G.C.Y - 6 and pos.Y < G.F + Config.Geo.Roof
end
local function stagger(p: Player, s)
	p:SetAttribute("StunPower", s.Power or 0.5)
	p:SetAttribute("StunTint", nil)
	p:SetAttribute("StunnedMult", s.DamageMult)
	p:SetAttribute("StunnedSlow", s.Slow)
	p:SetAttribute("StunnedUntil", now() + s.Time)
end

-- ============================================================ the held giant: rounds 1-24
local gen = 0 -- bumps when the round changes: the old round's timers stop
local applied, ended = 0, 0
local sweepOn = false

local function setAnim(name: string, len: number, target: Vector3?, side: string?)
	state:SetAttribute("Anim", name)
	state:SetAttribute("AnimLen", len)
	state:SetAttribute("AnimTarget", target)
	state:SetAttribute("AnimSide", side)
	state:SetAttribute("AnimAt", now())
end

local function snapClamp(n: number)
	if (state:GetAttribute("Clamps") or 0) >= n then
		return
	end
	state:SetAttribute("Clamps", n)
	cue({ k = "snap", id = n })
end
local function crack(dir: string, level: number)
	if (state:GetAttribute("Crack" .. dir) or 0) >= level then
		return
	end
	state:SetAttribute("Crack" .. dir, level)
	cue({ k = "crack", dir = dir, level = level })
end

-- the r12 column slam: a ring shockwave over the bridges + rings (1.5 s warning glow)
local function columnSlam()
	local c = Config.ColumnSlam
	setAnim("ColumnSlam", c.Warn + 1.4)
	cue({ k = "columnSlam", hit = now() + c.Warn })
	task.delay(c.Warn, function()
		for _, b in bodies() do
			if inCore(b.root.Position) and flat(b.root.Position - G.C).Magnitude <= c.Radius then
				Survivors.hurt(b.p, c.Damage, G.C + Vector3.new(0, 30, 0), nil, "boss")
				stagger(b.p, c.Stagger)
			end
		end
	end)
end

-- r22-24: the hand out of the S column breach sweeps across the S bridge (warning glow along the arc first)
local function reachOut()
	local r = Config.Reach
	local base = faceYaw("S")
	local y0, y1 = base - r.Arc / 2, base + r.Arc / 2
	if math.random() < 0.5 then
		y0, y1 = y1, y0
	end
	local t0 = now() + r.Warn
	setAnim("Reach", r.Warn + r.Sweep + 1.2, nil, if y0 < y1 then "L" else "R")
	cue({ k = "reach", hit = t0, len = r.Sweep, yaw0 = y0, yaw1 = y1, reach = r.Reach, y = G.F })
	task.spawn(function()
		local hitSet = {}
		while now() < t0 + r.Sweep do
			task.wait(0.05)
			local u = math.clamp((now() - t0) / r.Sweep, 0, 1)
			if u > 0 then
				local yaw = y0 + (y1 - y0) * u
				for _, b in bodies() do
					local d = b.root.Position - G.C
					local dist = flat(d).Magnitude
					local ang = math.deg(math.atan2(d.X, d.Z))
					local off = ((ang - yaw + 180) % 360) - 180
					if not hitSet[b.p] and dist > G.colR and dist < r.Reach and math.abs(off) < 9 and math.abs(b.root.Position.Y - G.F) < r.Band then
						hitSet[b.p] = true
						Survivors.hurt(b.p, r.Damage, G.C + dirOf(yaw) * dist, nil, "boss")
						stagger(b.p, Config.ColumnSlam.Stagger)
					end
				end
			end
		end
	end)
end

-- the eye beam's yaw/pitch at server time t (the client draws the same function: World/LabCore beamDir)
local function beamYaw(t: number): number?
	if state:GetAttribute("Sweep") then
		local w = (t - (state:GetAttribute("SweepAt") or t)) * (state:GetAttribute("SweepSpeed") or 1)
		return (state:GetAttribute("SweepYaw") or 0) + Config.Sweep.Amp * math.sin(w * 2 * math.pi / Config.Sweep.Period)
	end
	local at = state:GetAttribute("SearchAt")
	if at and t >= at and t <= at + Config.Search.Turn then
		return (state:GetAttribute("SearchYaw") or 0) + 360 * (t - at) / Config.Search.Turn
	end
	return nil
end

-- standing in the beam MARKS you (player attr CoreMarkedUntil); racks / walls between = safe
local markParams = RaycastParams.new()
markParams.FilterType = Enum.RaycastFilterType.Exclude
local function markLoop()
	while true do
		task.wait(0.2)
		local yaw = state:GetAttribute("Phase") == "held" and beamYaw(now())
		if yaw then
			local fwd = dirOf(yaw)
			local eye = eyePos(yaw)
			for _, b in bodies() do
				local to = b.root.Position - eye
				local h = flat(to)
				if h.Magnitude > G.colR and h.Magnitude < 220 then
					local off = math.deg(math.acos(math.clamp(h.Unit:Dot(fwd), -1, 1)))
					if off < Config.Sweep.Width then
						-- clear line: skip glass (transparent) and other bodies
						local ignore = { b.p.Character }
						local origin = eye
						local clear = true
						for _ = 1, 6 do
							markParams.FilterDescendantsInstances = ignore
							local hit = workspace:Raycast(origin, b.root.Position - origin, markParams)
							if not hit then
								break
							end
							if hit.Instance.Transparency > 0.25 or not hit.Instance.CanCollide or (hit.Instance.Parent and hit.Instance.Parent:FindFirstChildOfClass("Humanoid")) then
								table.insert(ignore, hit.Instance)
							else
								clear = false
								break
							end
						end
						if clear then
							local was = b.p:GetAttribute("CoreMarkedUntil") or 0
							b.p:SetAttribute("CoreMarkedUntil", now() + Config.Sweep.Mark)
							if was < now() then
								Remotes.get("LabCore"):FireClient(b.p, { k = "marked", len = Config.Sweep.Mark })
							end
						end
					end
				end
			end
		end
	end
end

function LabCore.setRound(n: number)
	if state:GetAttribute("Phase") ~= "held" and state:GetAttribute("Phase") ~= nil and n < 25 then
		LabCore.reset()
	end
	if state:GetAttribute("Phase") ~= "held" and state:GetAttribute("Phase") ~= nil then
		return -- the fight owns it
	end
	n = math.clamp(math.floor(n), 1, 25)
	applied = n
	gen += 1
	local my = gen
	resolve()
	local row = Config.row(n)
	state:SetAttribute("Phase", "held")
	state:SetAttribute("Round", n)
	state:SetAttribute("Pose", row.Pose)
	state:SetAttribute("Face", faceYaw(row.Face))
	state:SetAttribute("Glow", row.Glow)
	state:SetAttribute("Bpm", row.Bpm)
	state:SetAttribute("Pct", row.Pct)
	state:SetAttribute("Eyes", row.Eyes)
	state:SetAttribute("Frost", row.Frost or 0)
	state:SetAttribute("Vapour", row.Vapour == true)
	state:SetAttribute("Flicker", row.Flicker == true)
	state:SetAttribute("Alarm", row.Alarm == true)
	state:SetAttribute("Hand", row.Hand == true)
	state:SetAttribute("Sag", row.Sag == true)
	state:SetAttribute("Stir", row.Stir == true)
	state:SetAttribute("Search", row.Search or 0)
	-- (never below what Services/LabContainment already snapped: its Clamp hooks carry Snapped = true)
	local held = 0
	for _, h in hooksOf("Clamp") do
		if h:GetAttribute("Snapped") then
			held = math.max(held, h:GetAttribute("Id") or 0)
		end
	end
	state:SetAttribute("Clamps", math.max(held, if row.SnapAt then (row.Clamps or 1) - 1 else (row.Clamps or 0)))
	for _, d in { "N", "E", "S", "W" } do
		state:SetAttribute("Crack" .. d, row.Cracks and row.Cracks[d] or 0)
	end
	state:SetAttribute("Anim", nil)
	if row.Sag then
		LabCore.sag()
	end
	-- the round's timed beats
	local function every(s: number?, first: number, fn)
		if not s then
			return
		end
		task.spawn(function()
			task.wait(first)
			while gen == my do
				fn()
				task.wait(s * (0.8 + 0.4 * math.random()))
			end
		end)
	end
	every(row.Bumps, 12, function()
		setAnim("Bump", 2.4, nil, if math.random() < 0.5 then "L" else "R")
		cue({ k = "bump", hit = now() + 1.0 })
	end)
	every(row.Slams, 10, columnSlam)
	every(row.Reach, 8, reachOut)
	every(row.Search, 6, function()
		state:SetAttribute("SearchYaw", state:GetAttribute("Face"))
		state:SetAttribute("SearchAt", now())
	end)
	if row.Pulse then
		task.delay(2, function()
			if gen == my then
				cue({ k = "pulse" })
			end
		end)
	end
	if row.SnapAt and row.SnapAt >= 0 then
		task.delay(row.SnapAt, function()
			if gen == my then
				snapClamp(row.Clamps)
			end
		end)
	end
end

function LabCore.roundEnd(n: number?)
	n = n or applied
	if ended == n or state:GetAttribute("Phase") ~= "held" then
		return
	end
	ended = n
	local row = Config.row(n)
	if row.Tremor then
		cue({ k = "tremor" })
	end
	if row.FalseAlarm then
		cue({ k = "falseAlarm" })
	end
	if row.SnapAt == -1 then
		snapClamp(row.Clamps)
	end
	if row.HeartStop then
		state:SetAttribute("Bpm", 0)
		state:SetAttribute("Glow", "Off")
		state:SetAttribute("Eyes", 0)
		cue({ k = "heartStop", len = 5 })
	end
end

function LabCore.sweep(on: boolean, speed: number?)
	sweepOn = on
	if on then
		state:SetAttribute("SweepYaw", faceYaw("N"))
		state:SetAttribute("SweepSpeed", speed or 1)
		state:SetAttribute("SweepAt", now())
		state:SetAttribute("Sweep", true)
		local row = Config.row(applied)
		if row.CrackOnSweep then
			local my = gen
			task.delay(Config.Sweep.CrackAfter, function()
				if gen == my and sweepOn then
					crack(row.CrackOnSweep, 1)
				end
			end)
		end
	else
		state:SetAttribute("Sweep", false)
	end
end

function LabCore.cue(name: string)
	if name == "lightsOut" then
		state:SetAttribute("Eyes", 2)
		snapClamp(math.max(2, state:GetAttribute("Clamps") or 0))
	elseif name == "bump" then
		setAnim("Bump", 2.4, nil, "R")
		cue({ k = "bump", hit = now() + 1.0 })
		return
	elseif name == "slam" then
		columnSlam()
		return
	elseif name == "reach" then
		reachOut()
		return
	end
	cue({ k = name })
end

-- r17+: one catwalk section sags (Catwalk hook Id 1, if the map has one): tilted 6 deg about its inner edge, once
local sagged = false
function LabCore.sag()
	if sagged then
		return
	end
	local h = hook("Catwalk", 1)
	if not h then
		return
	end
	sagged = true
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { h.Parent }
	local pivot = h.CFrame * CFrame.new(0, -h.Size.Y / 2, -h.Size.Z / 2)
	local turn = pivot * CFrame.Angles(math.rad(-6), 0, 0) * pivot:Inverse()
	for _, p in workspace:GetPartBoundsInBox(h.CFrame, h.Size + Vector3.new(0.5, 4, 0.5), params) do
		if p.Anchored and p:IsDescendantOf(level1() :: Instance) and p.Size.Magnitude < h.Size.Magnitude + 6 then
			p.CFrame = turn * p.CFrame
		end
	end
	cue({ k = "sag", pos = h.Position })
end

-- ============================================================ the fight (r25)
local fight: any = nil

local function scaleOf(): number
	return 1 + F.Health.PerPlayer * math.max(0, #Survivors.list() - 1)
end

local function hitbox(name: string, size: Vector3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, true, false
	p.Transparency = 1
	p.CollisionGroup = "Ghost" -- (only player shots see it: Services/Physics)
	p.Parent = parent
	return p
end

local function setRoot(cf: CFrame)
	fight.root = cf
	state:SetAttribute("Root", cf)
	if fight.torso then
		fight.torso.CFrame = cf * CFrame.new(0, 2.6 * S, 0)
		fight.head.CFrame = cf * CFrame.new(0, 6.2 * S, -0.6 * S)
	end
end

local function phaseName(i: number)
	local names = { "CHAINED", "FREE", "THE CLIMB" }
	fight.model:SetAttribute("PhaseName", names[i])
end

-- player damage taken off the giant goes through here: head x, enraging x, the floors (anchors, the lever)
local function onHealth()
	if fight.busy then
		return
	end
	local m = fight.model
	local raw = m:GetAttribute("Health") or 0
	local delta = fight.hp - raw
	if delta <= 0 then
		return
	end
	local at = m:GetAttribute("HitAt")
	if typeof(at) == "Vector3" and (at - fight.head.Position).Magnitude < 3.2 * S then
		delta *= F.HeadMult
	end
	if m:GetAttribute("Enraging") then
		delta *= F.Enraging
	end
	fight.hp = math.max(fight.floor * fight.max, fight.hp - delta)
	fight.busy = true
	m:SetAttribute("Health", fight.hp)
	m:SetAttribute("Armed", fight.phase ~= "dying")
	fight.busy = false
	fight.hum.Health = math.max(1, fight.hp)
	state:SetAttribute("Hp", fight.hp / fight.max)
end

local function buildModel()
	local m = Instance.new("Model")
	m.Name = "SubjectZero"
	local torso = hitbox("Torso", Vector3.new(4.4, 6.4, 2.8) * S, m)
	local head = hitbox("Head", Vector3.new(2.6, 2.6, 2.6) * S, m)
	m.PrimaryPart = torso
	local hum = Instance.new("Humanoid")
	hum.RequiresNeck, hum.BreakJointsOnDeath = false, false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.MaxHealth = fight.max
	hum.Health = fight.max
	hum.Parent = m
	m:SetAttribute("BossKind", Config.Kind)
	m:SetAttribute("Title", Config.Name)
	m:SetAttribute("MaxHealth", fight.max)
	m:SetAttribute("Health", fight.max)
	m:SetAttribute("Armed", false)
	CollectionService:AddTag(m, "Shootable")
	m.Parent = workspace
	fight.model, fight.torso, fight.head, fight.hum = m, torso, head, hum
	m:GetAttributeChangedSignal("Health"):Connect(onHealth)
	state:SetAttribute("Model", m.Name)
end

-- the 2 chain anchors on the +18 ring: Shootables; each one breaking staggers it + takes a chunk
local function buildAnchors()
	fight.anchors = {}
	local list = hooksOf("ChainAnchor")
	for i, h in list do
		local m = Instance.new("Model")
		m.Name = "CoreAnchor" .. i
		local box = hitbox("Box", Vector3.new(7, 7, 7), m)
		box.CFrame = h.CFrame
		m.PrimaryPart = box
		local hp = F.P1.AnchorHealth * scaleOf()
		m:SetAttribute("Health", hp)
		m:SetAttribute("MaxHealth", hp)
		m:SetAttribute("Armed", true)
		m:SetAttribute("Anchor", i)
		CollectionService:AddTag(m, "Shootable")
		m.Parent = fight.model
		fight.anchors[i] = m
		Shootables.onBroken(m, function()
			if not fight or fight.phase == "dying" then
				return
			end
			local n = (state:GetAttribute("Anchors") or 0) + 1
			state:SetAttribute("Anchors", n)
			cue({ k = "anchor", id = i, pos = h.Position })
			fight.hp = math.max(F.Marks[1] * fight.max, fight.hp - F.P1.AnchorChunk * fight.max)
			fight.busy = true
			fight.model:SetAttribute("Health", fight.hp)
			fight.busy = false
			fight.hum.Health = fight.hp
			fight.stun = now() + 1.8
			setAnim("Stagger", 1.8, nil, if i % 2 == 0 then "L" else "R")
			m:Destroy()
		end)
	end
	if #list == 0 then
		state:SetAttribute("Anchors", 2) -- no anchors on this map: P1 is the health mark alone
	end
end

-- a telegraphed fist (slam) at `at` (a point ON a deck): the client draws the glow under it, the hit lands after Warn
local function slam(at: Vector3, opts)
	local s = F.Slam
	local warn = opts and opts.warn or s.Warn
	local radius = opts and opts.radius or s.Radius
	local side = if math.random() < 0.5 then "L" else "R"
	setAnim(opts and opts.anim or "Slam", warn + 1.2, at, side)
	cue({ k = "tele", kind = "slam", pos = at, radius = radius, hit = now() + warn })
	task.delay(warn, function()
		if not fight or fight.phase == "dying" then
			return
		end
		cue({ k = "impact", kind = "slam", pos = at, radius = radius })
		local n = 0
		for _, b in bodies() do
			local d = b.root.Position - at
			local hd = flat(d).Magnitude
			if hd <= radius and d.Y > -4 and d.Y < 10 then
				n += 1
				Survivors.hurt(b.p, s.Damage * (1 - 0.45 * hd / radius), at, nil, "boss")
				stagger(b.p, s.Stagger)
			end
		end
		state:SetAttribute("LastHit", ("slam %d @%.0f,%.0f,%.0f"):format(n, at.X, at.Y, at.Z)) -- (Dev numbers)
	end)
end

-- a sideways swipe across a ring band (players at that height inside the arc and reach)
local function swipe(yaw: number, y: number, reach: number)
	local s = F.Swipe
	local y0, y1 = yaw - s.Arc / 2, yaw + s.Arc / 2
	if math.random() < 0.5 then
		y0, y1 = y1, y0
	end
	local origin = Vector3.new(fight.root.X, y, fight.root.Z)
	setAnim("Swipe", s.Warn + 1.3, origin + dirOf(yaw) * reach * 0.7, if y0 < y1 then "R" else "L")
	cue({ k = "tele", kind = "swipe", pos = origin, yaw0 = y0, yaw1 = y1, reach = reach, hit = now() + s.Warn, len = 0.45 })
	task.delay(s.Warn, function()
		if not fight or fight.phase == "dying" then
			return
		end
		cue({ k = "impact", kind = "swipe", pos = origin + dirOf(yaw) * reach * 0.6, radius = 8 })
		state:SetAttribute("LastHit", ("swipe yaw %.0f y %.0f"):format(yaw, y))
		for _, b in bodies() do
			local d = b.root.Position - origin
			local ang = math.deg(math.atan2(d.X, d.Z))
			local lo, hi = math.min(y0, y1), math.max(y0, y1)
			local off = ((ang - lo) % 360)
			if off <= hi - lo and flat(d).Magnitude <= reach and math.abs(d.Y) < s.Band then
				Survivors.hurt(b.p, s.Damage, origin, nil, "boss")
				stagger(b.p, F.Slam.Stagger)
			end
		end
	end)
end

-- a bridge goes: both fists on it, the deck + everything on it falls into the pit
local function smashBridge(h: BasePart)
	local s = F.Smash
	local id = h:GetAttribute("Id")
	setAnim("Smash", s.Warn + 1.5, h.Position, "B")
	cue({ k = "tele", kind = "smash", cf = h.CFrame, size = h.Size, hit = now() + s.Warn })
	task.delay(s.Warn, function()
		if not fight or fight.phase == "dying" or not h.Parent then
			return
		end
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local skip = { h }
		for _, b in bodies() do
			table.insert(skip, b.p.Character)
		end
		params.FilterDescendantsInstances = skip
		local l1 = level1()
		local fall = {}
		for _, p in workspace:GetPartBoundsInBox(h.CFrame, h.Size + Vector3.new(1, 6, 1), params) do
			if p.Anchored and l1 and p:IsDescendantOf(l1) and not p:IsDescendantOf(l1:FindFirstChild("LabHooks") or h)
				and p.Size.Magnitude <= h.Size.Magnitude + 6 then
				table.insert(fall, p)
			end
		end
		for _, b in bodies() do
			local o = h.CFrame:PointToObjectSpace(b.root.Position)
			if math.abs(o.X) < h.Size.X / 2 + 2 and math.abs(o.Z) < h.Size.Z / 2 + 2 and o.Y > -2 and o.Y < 10 then
				Survivors.hurt(b.p, s.Damage, h.Position, nil, "boss")
			end
		end
		cue({ k = "bridge", id = id, cf = h.CFrame, size = h.Size })
		h:Destroy()
		local broken = (state:GetAttribute("Bridges") or "") .. tostring(id) .. ","
		state:SetAttribute("Bridges", broken)
		-- the deck tips and drops into the pit (server-moved: everyone sees the same debris), then lies there
		local t0 = os.clock()
		local start = {}
		for i, p in fall do
			start[i] = p.CFrame
			p.CanCollide = false
		end
		local pivot = (h.CFrame.Position)
		local drop = math.max(10, pivot.Y - G.C.Y - 2)
		while os.clock() - t0 < s.Fall do
			local u = (os.clock() - t0) / s.Fall
			local k = u * u
			for i, p in fall do
				local rel = start[i].Position - pivot
				local turn = CFrame.Angles(math.rad(25) * k, 0, math.rad(12) * k * (if i % 2 == 0 then 1 else -1))
				p.CFrame = CFrame.new(pivot - Vector3.new(0, drop * k, 0)) * turn * CFrame.new(rel) * start[i].Rotation
			end
			task.wait()
		end
		for _, p in fall do
			p.CanCollide = true
		end
		cue({ k = "impact", kind = "debris", pos = pivot - Vector3.new(0, drop, 0), radius = 18 })
	end)
end

local function targets(): { any }
	local out = {}
	for _, b in bodies() do
		if inCore(b.root.Position) then
			table.insert(out, b)
		end
	end
	return out
end

-- the ring height a position stands on (nil = the pit floor)
local function ringOf(y: number): number?
	for i, ry in G.rings do
		if math.abs(y - ry) < 6 then
			return i
		end
	end
	return nil
end

local function standCF(pos: Vector3, yaw: number): CFrame
	local p = Vector3.new(pos.X, standY(), pos.Z)
	return CFrame.new(p) * CFrame.Angles(0, math.rad(yaw) + math.pi, 0) -- (the rig faces -Z: yaw + 180 puts its face on dirOf(yaw))
end

local function enterPhase(i: number)
	fight.phase = "P" .. i
	state:SetAttribute("Phase", fight.phase)
	state:SetAttribute("PhaseAt", now())
	phaseName(i)
	fight.model:SetAttribute("Enraging", true)
	setAnim("Roar", 3.2)
	cue({ k = "roar", phase = i })
	fight.stun = now() + 3.2
	task.delay(3.2, function()
		if fight then
			fight.model:SetAttribute("Enraging", nil)
		end
	end)
	fight.floor = if i == 1 then F.Marks[1] elseif i == 2 then F.Marks[2] else F.P3.Floor
	if i == 3 then
		fight.climbAt = nil
	end
end

local function finish()
	local fight = fight
	if not fight or fight.phase == "dying" or fight.phase == "dead" then
		return
	end
	fight.phase = "dying"
	state:SetAttribute("Lever", false)
	local slot = hook("RodSlot") or hook("RodCrane")
	local head = fight.head.Position
	local from = slot and Vector3.new(head.X, math.max(slot.Position.Y, head.Y + 40), head.Z) or head + Vector3.new(0, 50, 0)
	cue({ k = "rod", from = from, to = head, hit = now() + F.Death.Rod })
	task.wait(F.Death.Rod)
	fight.hp = 0
	fight.busy = true
	fight.model:SetAttribute("Health", 0)
	fight.model:SetAttribute("Armed", false)
	fight.busy = false
	fight.hum.Health = 0
	state:SetAttribute("Hp", 0)
	state:SetAttribute("Phase", "dying")
	state:SetAttribute("PhaseAt", now())
	-- the fall: off the wall (or where it stands) onto its back in the pit, toward the centre
	local p = fight.root.Position
	local inward = flat(G.C - p)
	inward = if inward.Magnitude > 1 then inward.Unit else Vector3.new(0, 0, 1)
	local land = Vector3.new(p.X, G.C.Y + 0.9 * S, p.Z) + inward * 12
	local yaw = math.deg(math.atan2(-inward.X, -inward.Z)) -- its back to the centre: it falls backward inward
	local lie = CFrame.new(land) * CFrame.Angles(0, math.rad(yaw) + math.pi, 0) * CFrame.Angles(math.rad(90), 0, 0)
	state:SetAttribute("RootTo", lie)
	setAnim("Death", F.Death.Fall)
	task.wait(F.Death.Fall)
	setRoot(lie)
	cue({ k = "impact", kind = "fall", pos = land, radius = 30 })
	task.wait(F.Death.Signal)
	fight.phase = "dead"
	state:SetAttribute("Phase", "dead")
	for _, a in fight.anchors or {} do
		a:Destroy()
	end
	fight.model:Destroy()
	died:Fire()
	local signals = ServerStorage:FindFirstChild("Signals")
	local ev = signals and signals:FindFirstChild("BossDefeated")
	if ev and ev:IsA("BindableEvent") then
		ev:Fire(Config.Kind, lie, 25)
	end
end
LabCore.finish = finish

-- the RodLever prompt (live in P3 once its health is under LeverAt)
local function leverPrompt()
	local h = hook("RodLever")
	if not h then
		return
	end
	local prompt = h:FindFirstChild("LabCoreLever") or Instance.new("ProximityPrompt")
	prompt.Name = "LabCoreLever"
	prompt.ActionText = "DROP THE ROD"
	prompt.ObjectText = "Reactor rod"
	prompt.HoldDuration = F.P3.LeverHold
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = h
	fight.prompt = prompt
	prompt.Triggered:Connect(function()
		if fight and state:GetAttribute("Lever") then
			task.spawn(finish)
		end
	end)
	DevPrompt.register(prompt, function()
		if fight and state:GetAttribute("Lever") then
			task.spawn(finish)
		end
	end)
end

local function fightLoop(my: number)
	local nextAttack = now() + 2
	local nextSmash = now() + 6
	local angle = math.rad(180)
	while fight and fight.gen == my and fight.phase ~= "dying" and fight.phase ~= "dead" do
		local dt = task.wait(0.1)
		if state:GetAttribute("Freeze") then
			continue
		end
		local hpk = fight.hp / fight.max
		local t = now()
		-- phase gates
		if fight.phase == "P1" and (state:GetAttribute("Anchors") or 0) >= 2 then
			fight.hp = math.min(fight.hp, F.Marks[1] * fight.max)
			enterPhase(2)
			nextSmash = t + 8
		elseif fight.phase == "P2" and hpk <= F.Marks[2] + 1e-3 then
			enterPhase(3)
		end
		if fight.phase == "P3" then
			local live = hpk <= F.P3.LeverAt + 1e-3
			if state:GetAttribute("Lever") ~= live then
				state:SetAttribute("Lever", live)
				if fight.prompt then
					fight.prompt.Enabled = live
				end
			end
		end
		if t < (fight.stun or 0) or t < (fight.busyUntil or 0) then
			continue
		end
		local list = targets()
		if fight.phase == "P1" then
			-- chained at the column: turns to face, hits what it can reach
			local best, bd = nil, math.huge
			for _, b in list do
				local d = flat(b.root.Position - G.C).Magnitude
				if d < bd then
					best, bd = b, d
				end
			end
			if best then
				local yaw = yawTo(best.root.Position)
				setRoot(standCF(G.C, yaw))
				if t >= nextAttack then
					nextAttack = t + F.P1.Every
					if bd <= F.P1.Reach then
						local ring = ringOf(best.root.Position.Y)
						if ring and ring >= 2 or math.random() < 0.35 then
							swipe(yaw, best.root.Position.Y, F.P1.Reach)
							fight.busyUntil = t + F.Swipe.Warn + 1
						else
							local dist = math.clamp(bd, G.colR + 4, F.P1.Reach - 2)
							local at = G.C + dirOf(yaw) * dist
							at = Vector3.new(at.X, best.root.Position.Y - 3, at.Z)
							slam(at)
							fight.busyUntil = t + F.Slam.Warn + 1
						end
					else
						setAnim("Pull", 2.6, nil, if math.random() < 0.5 then "L" else "R")
						cue({ k = "pull" })
						fight.busyUntil = t + 2.6
					end
				end
			end
		elseif fight.phase == "P2" then
			-- free: walks the pit ring, smashes bridges, slams who it reaches
			local bridges = hooksOf("Bridge")
			local goal: number? = nil
			local smashing: BasePart? = nil
			if #bridges > 0 and t >= nextSmash then
				local cur = angle
				local bb, ba = nil, math.huge
				for _, h in bridges do
					local a = math.atan2(h.Position.X - G.C.X, h.Position.Z - G.C.Z)
					local da = math.abs(((a - cur + math.pi) % (2 * math.pi)) - math.pi)
					if da < ba then
						bb, ba = h, da
					end
				end
				smashing = bb
				goal = bb and math.atan2(bb.Position.X - G.C.X, bb.Position.Z - G.C.Z) + math.rad(14)
			end
			local best, bd = nil, math.huge
			for _, b in list do
				local d = (b.root.Position - fight.root.Position).Magnitude
				if d < bd then
					best, bd = b, d
				end
			end
			if not goal and best then
				goal = math.atan2(best.root.Position.X - G.C.X, best.root.Position.Z - G.C.Z)
			end
			local orbit = math.clamp(F.P2.Orbit, G.colR + F.P2.Margin, G.R - F.P2.Margin)
			if goal then
				local da = ((goal - angle + math.pi) % (2 * math.pi)) - math.pi
				local step = (F.P2.Walk / orbit) * dt
				local moving = math.abs(da) > math.rad(4)
				if moving then
					angle += math.clamp(da, -step, step)
					local pos = G.C + Vector3.new(math.sin(angle), 0, math.cos(angle)) * orbit
					local heading = math.deg(angle) + (if da > 0 then 90 else -90)
					setRoot(standCF(pos, heading))
					if state:GetAttribute("Anim") ~= "Walk" then
						setAnim("Walk", 0)
					end
				end
				if smashing and math.abs(da) < math.rad(8) then
					local pos = fight.root.Position
					setRoot(standCF(pos, math.deg(math.atan2(smashing.Position.X - pos.X, smashing.Position.Z - pos.Z))))
					smashBridge(smashing)
					nextSmash = t + F.P2.SmashEvery
					fight.busyUntil = t + F.Smash.Warn + 1.6
				elseif best and t >= nextAttack then
					local d = best.root.Position - fight.root.Position
					if flat(d).Magnitude < 30 then
						local yaw = math.deg(math.atan2(d.X, d.Z))
						setRoot(standCF(fight.root.Position, yaw))
						nextAttack = t + F.P2.Every
						if (ringOf(best.root.Position.Y) or 0) >= 2 then
							swipe(yaw, best.root.Position.Y, 34)
							fight.busyUntil = t + F.Swipe.Warn + 1
						else
							local at = best.root.Position - Vector3.new(0, 3, 0)
							slam(at)
							fight.busyUntil = t + F.Slam.Warn + 1
						end
					end
				end
			end
		elseif fight.phase == "P3" then
			-- the climb: to the north wall (toward the Observatory / lift), up it, slapping the +36 ring
			local goalP = hook("LiftPlatform") or hook("Viewport", "N")
			local goalYaw = goalP and yawTo(goalP.Position) or 0
			local wallR = G.R - 9
			local base = G.C + dirOf(goalYaw) * wallR
			if not fight.climbAt then
				local cur = fight.root.Position
				local to = flat(base - cur)
				if to.Magnitude > 2 then
					local step = math.min(to.Magnitude, F.P2.Walk * 1.2 * dt)
					local pos = cur + to.Unit * step
					setRoot(standCF(pos, math.deg(math.atan2(to.X, to.Z))))
					if state:GetAttribute("Anim") ~= "Walk" then
						setAnim("Walk", 0)
					end
				else
					fight.climbAt = t
					setAnim("Climb", 0)
				end
			else
				local u = math.clamp((t - fight.climbAt) / F.P3.Climb, 0, 1)
				local top = G.rings[3] - 6 - Config.Giant.SoleBelowPelvis * S * 0.3
				local y = standY() + (top - standY()) * (u * u * (3 - 2 * u))
				local p = Vector3.new(base.X, y, base.Z)
				setRoot(CFrame.new(p) * CFrame.Angles(0, math.rad(goalYaw) + math.pi, 0))
				if u < 1 and state:GetAttribute("Anim") ~= "Climb" then
					setAnim("Climb", 0)
				end
				if t >= nextAttack then
					nextAttack = t + F.P3.Every
					-- slap the nearest player on the +36 ring (or the +18 one while low on the wall)
					local best, bd = nil, math.huge
					for _, b in list do
						local d = (b.root.Position - fight.head.Position).Magnitude
						if d < bd and (ringOf(b.root.Position.Y) or 0) >= 2 then
							best, bd = b, d
						end
					end
					if best and bd < 42 then
						slam(best.root.Position - Vector3.new(0, 3, 0), { anim = "ClimbSlap", radius = 11, warn = F.Slam.Warn })
						fight.busyUntil = t + F.Slam.Warn + 1
					end
				end
			end
		end
	end
end

local runBreakout
function LabCore.breakout(opts: { skip: boolean?, phase: number? }?)
	if fight and fight.phase ~= "dead" then
		return
	end
	resolve()
	gen += 1
	sweepOn = false
	state:SetAttribute("Sweep", false)
	state:SetAttribute("SearchAt", nil)
	local my = gen
	local max = F.Health.Base * scaleOf()
	fight = { gen = my, max = max, hp = max, floor = F.Marks[1], phase = "breakout" }
	task.spawn(runBreakout, opts, my, max)
end

function runBreakout(opts: { skip: boolean?, phase: number? }?, my: number, max: number)
	buildModel()
	buildAnchors()
	leverPrompt()
	state:SetAttribute("Anchors", if #hooksOf("ChainAnchor") > 0 then 0 else 2)
	state:SetAttribute("Bridges", "")
	state:SetAttribute("Lever", false)
	state:SetAttribute("Hp", 1)
	state:SetAttribute("Clamps", 6)
	setRoot(standCF(G.C, state:GetAttribute("Face") or 180))
	local skip = opts and opts.skip
	if not skip then
		state:SetAttribute("Phase", "breakout")
		state:SetAttribute("PhaseAt", now())
		state:SetAttribute("Glow", "Off")
		state:SetAttribute("Bpm", 0)
		setAnim("Breakout", F.Breakout.Fight)
		cue({ k = "breakout", at = now() })
		task.wait(F.Breakout.Blow)
		if fight.gen ~= my then
			return
		end
		LabCore.shatterColumn()
		task.wait(F.Breakout.Fight - F.Breakout.Blow)
		if not fight or fight.gen ~= my then
			return
		end
	else
		LabCore.shatterColumn()
	end
	fight.model:SetAttribute("Armed", true)
	state:SetAttribute("Bpm", 0)
	state:SetAttribute("Eyes", 2)
	local ph = opts and opts.phase or 1
	if ph >= 2 then
		state:SetAttribute("Anchors", 2)
		for _, a in fight.anchors do
			a:Destroy()
		end
		fight.hp = F.Marks[1] * max
	end
	if ph >= 3 then
		fight.hp = F.Marks[2] * max
	end
	fight.busy = true
	fight.model:SetAttribute("Health", fight.hp)
	fight.busy = false
	fight.hum.Health = fight.hp
	state:SetAttribute("Hp", fight.hp / max)
	enterPhase(ph)
	task.spawn(fightLoop, my)
end

-- the column glass goes (server: no collision/queries so shots and players pass; the client draws the shards)
function LabCore.shatterColumn()
	local l1 = level1()
	if not l1 then
		return
	end
	for _, p in l1:GetDescendants() do
		if p:IsA("BasePart") and not p:IsDescendantOf(l1:FindFirstChild("LabHooks") or p) then
			local d = flat(p.Position - G.C).Magnitude
			local glassy = p.Transparency > 0.2 or p.Material == Enum.Material.Glass or string.find(p.Name, "Glass") ~= nil
			-- (a ring of panes at the radius, or one cylinder on the axis as wide as the column)
			local column = (d > G.colR - 4 and d < G.colR + 4) or (d < 2 and math.max(p.Size.Y, p.Size.Z) >= 2 * G.colR - 2)
			if glassy and column and p.Position.Y > G.C.Y and p.Position.Y < G.F + 60 then
				p:SetAttribute("CoreShattered", true)
				p.Transparency = 1
				p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			end
		end
	end
	for _, h in hooksOf("Clamp") do
		h:SetAttribute("Snapped", true)
	end
end

function LabCore.reset()
	if fight then
		fight.gen = -1
		if fight.model then
			fight.model:Destroy()
		end
		if fight.prompt then
			fight.prompt:Destroy()
		end
		fight = nil
	end
	state:SetAttribute("Phase", "held")
	state:SetAttribute("Root", nil)
	state:SetAttribute("RootTo", nil)
	state:SetAttribute("Model", nil)
	state:SetAttribute("Hp", nil)
end

function LabCore.kill()
	if fight and fight.phase ~= "dying" and fight.phase ~= "dead" then
		task.spawn(finish)
	end
end

-- ============================================================ start + Dev
local function isLab(): boolean
	local l1 = level1()
	return l1 ~= nil and l1:GetAttribute("Map") == "Lab"
end

local function dev(cmd: string)
	if cmd == "stub" or (not hook("CoreCentre") and RunService:IsStudio()) then
		require(script.Parent.Parent.Build.LabCoreStub).build()
		resolve()
	end
	local n = string.match(cmd, "^r:(%d+)$")
	if n then
		LabCore.setRound(tonumber(n) :: number)
	elseif cmd == "sweep" then
		LabCore.sweep(not sweepOn, 1)
	elseif cmd == "breakout" then
		LabCore.reset()
		task.spawn(LabCore.breakout)
	elseif cmd == "p1" or cmd == "p2" or cmd == "p3" then
		LabCore.reset()
		task.spawn(LabCore.breakout, { skip = true, phase = tonumber(string.sub(cmd, 2)) })
	elseif cmd == "kill" then
		if not fight then
			LabCore.breakout({ skip = true, phase = 3 })
		end
		LabCore.kill()
	elseif cmd == "freeze" then
		state:SetAttribute("Freeze", not state:GetAttribute("Freeze"))
	elseif cmd == "end" then
		ended = 0
		LabCore.roundEnd()
	elseif cmd == "reset" then
		LabCore.reset()
		LabCore.setRound(1)
	else
		local c = string.match(cmd, "^cue:(%w+)$")
		if c then
			LabCore.cue(c)
		end
	end
end

function LabCore.start()
	resolve()
	state:SetAttribute("Phase", "held")
	task.spawn(markLoop)
	-- S2's containment clock snaps clamps on its own schedule (attr Snapped on the Clamp hook): show it at once
	local watched = {}
	local function watchClamps()
		for _, h in hooksOf("Clamp") do
			if not watched[h] then
				watched[h] = true
				h:GetAttributeChangedSignal("Snapped"):Connect(function()
					if h:GetAttribute("Snapped") and state:GetAttribute("Phase") == "held" then
						snapClamp(h:GetAttribute("Id") or 0)
					end
				end)
			end
		end
	end
	watchClamps()
	workspace:GetAttributeChangedSignal("Round"):Connect(watchClamps) -- (the map may be laid after start)
	-- follow the match on the Lab map (S2 may also call setRound/roundEnd: both are idempotent)
	workspace:GetAttributeChangedSignal("Round"):Connect(function()
		local r = workspace:GetAttribute("Round") or 0
		if r >= 1 and isLab() and r ~= applied then
			LabCore.setRound(r)
		end
	end)
	workspace:GetAttributeChangedSignal("Cleared"):Connect(function()
		local r = workspace:GetAttribute("Cleared") or 0
		if r >= 1 and isLab() then
			LabCore.roundEnd(r)
		end
	end)
	if isLab() then
		LabCore.setRound(math.max(1, workspace:GetAttribute("Round") or 1))
	end
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevCore"):Connect(function()
			local cmd = workspace:GetAttribute("DevCore")
			if type(cmd) ~= "string" or cmd == "" then
				return
			end
			workspace:SetAttribute("DevCore", nil)
			local ok, err = pcall(dev, cmd)
			workspace:SetAttribute("DevCoreResult", if ok then "ran " .. cmd else tostring(err))
		end)
	end
end

return LabCore
