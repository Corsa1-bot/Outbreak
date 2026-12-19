-- Last Stop draws only what can be seen (perf pass 2026-12-16; replaces NearOnly); Blackwell: its dirt cards. Looks only, all local:
--   * a room's inside is drawn from in and round that room (Config/LastStopRooms), not from across the map
--   * a prop goes when it is too far away to matter for its size (FAR x its radius, never nearer than NEAREST)
--   * the bunker's underground only from near its box (its outside always: it is a landmark); from deep inside, no outdoors
--   * a lamp casts shadows only with the camera near it
--   * The Lab (Map 3, Config/LabRooms): every dressing model by the same distance rule, and a zone's dressing only from
--     inside a zone that looks into it (Sees) or within its See distance; the shell, glass and the giant are never culled
-- Hiding = LocalTransparencyModifier 1: not drawn, no shadow; collision, prompts and scripts don't notice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Rooms = require(ReplicatedStorage.Shared.Config.LastStopRooms)

local MapCull = {}

local me = game:GetService("Players").LocalPlayer

local STEP = 0.25 -- s between passes; a camera cut (cutscenes, respawn) runs one at once
local CUT = 10 -- studs in one frame
local FAR, NEAREST = 26, 120
local CARD = 75 -- stain and blood cards: see-through layers are dear, and nothing at this range
local BAND = 6 -- studs between hiding and showing again, so nothing flickers on the line
local SHADOW_NEAR = 45
local BUNKER_SEE = 70
local DEEP = -9 -- camera below this in the bunker: no outdoors

type Unit = { root: Instance, at: Vector3, r: number, far: number, room: any?, bunker: boolean?, zone: number?, on: boolean }

local units: { Unit } = {}
local lamps: { { light: any, at: Vector3 } } = {}
local deepX = math.huge -- past the stairs: from the shaft you can still look up and out
local bunker: { c: Vector3, h: Vector3 }? = nil

local function paint(root: Instance, on: boolean)
	local v = on and 0 or 1
	local function one(d: Instance)
		if d:IsA("BasePart") or d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = v
		end
	end
	one(root)
	for _, d in root:GetDescendants() do
		one(d)
	end
end

local function boxDistance(p: Vector3, b: { number }): number
	local dx = math.max(b[1] - p.X, 0, p.X - b[2])
	local dz = math.max(b[3] - p.Z, 0, p.Z - b[4])
	local dy = math.max(-1 - p.Y, 0, p.Y - b[5])
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function add(root: Instance, room: any?, isBunker: boolean?): Unit?
	local c, s
	if root:IsA("Model") then
		local cf, size = root:GetBoundingBox()
		c, s = cf.Position, size
	elseif root:IsA("BasePart") then
		c, s = root.ExtentsCFrame.Position, root.ExtentsSize
	else
		return nil
	end
	if s.Magnitude < 0.05 and not room then
		return nil -- an empty model (or one not streamed in yet)
	end
	local r = s.Magnitude / 2
	local card = root:IsA("BasePart") and root.Transparency == 1 and r < 12
	local u = { root = root, at = c, r = r, far = if card then CARD else math.max(NEAREST, r * FAR), room = room, bunker = isBunker, on = true }
	table.insert(units, u)
	return u
end

local function collect(level: Instance, structure: Instance, stop: Instance)
	local roomOf = {}
	for _, r in Rooms do
		for _, f in r.Folders do
			roomOf[f] = r
		end
		local dress = r.Dress and structure:FindFirstChild(r.Dress)
		for _, m in dress and dress:GetChildren() or {} do
			if m:IsA("Model") then
				add(m, if m.Name:find("Outside") then nil else r)
			elseif m.Name == "Stains" then
				for _, p in m:GetChildren() do
					add(p)
				end
			end
		end
	end
	for _, name in { "PumpsDress", "ShopSidesDress", "MotelDress", "RuinDress", "Ruin", "GrimePass" } do
		local dress = structure:FindFirstChild(name)
		for _, m in dress and dress:GetChildren() or {} do
			if m:IsA("Model") then
				add(m)
			elseif m.Name == "Stains" then
				for _, p in m:GetChildren() do
					add(p)
				end
			end
		end
	end
	for _, f in stop:GetChildren() do
		if f.Name == "Static" then
			continue -- the shell of every building and the ground
		end
		for _, m in f:GetChildren() do
			local room = roomOf[f.Name]
			if room and m:IsA("Model") then -- a folder also holds what stands outside its room
				local at = m:GetBoundingBox().Position
				if boxDistance(at, room.Box) > 0 then
					room = nil
				end
			end
			add(m, room)
		end
	end
	for _, name in { "Decals", "LookDecals" } do
		local f = level:FindFirstChild(name)
		for _, p in f and f:GetChildren() or {} do
			add(p)
		end
	end
	local b = structure:FindFirstChild("Bunker")
	if b and b:IsA("Model") then
		local cf, size = b:GetBoundingBox()
		bunker = { c = cf.Position, h = size / 2 }
		for _, m in b:GetChildren() do
			local top = -math.huge
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					top = math.max(top, p.ExtentsCFrame.Position.Y + p.ExtentsSize.Y / 2)
				end
			end
			if m.Name == "BunkerRoom" then
				local at, s = (m :: Model):GetBoundingBox()
				deepX = at.Position.X - math.max(s.X, s.Z) / 2
			end
			if top > -math.huge and top < 0 then -- all of it below ground
				table.insert(units, { root = m, at = cf.Position, r = 0, far = 0, bunker = true, on = true })
			end
		end
	end
	for _, d in level:GetDescendants() do
		if d:IsA("Light") and (d :: any).Shadows and d.Parent and d.Parent:IsA("BasePart") then
			table.insert(lamps, { light = d, at = d.Parent.Position })
		end
	end
end

-- Blackwell hides nothing but its see-through dirt cards beyond CARD studs (most of them lie behind walls: 27-113 draws a
-- view). That place streams: the cards arrive (and can leave) long after the start, so follow the folders.
local function followCards(structure: Instance)
	for _, name in { "GrimePass", "BlackwellDress", "BlackwellSubB" } do
		task.spawn(function()
			local m = structure:WaitForChild(name, 30)
			local f = m and m:WaitForChild("Stains", 30)
			if not f then
				return
			end
			f.ChildAdded:Connect(function(p)
				add(p)
			end)
			f.ChildRemoved:Connect(function(p)
				for i, u in units do
					if u.root == p then
						units[i] = units[#units]
						units[#units] = nil
						break
					end
				end
			end)
			for _, p in f:GetChildren() do
				add(p)
			end
		end)
	end
end

-- The Lab: units = the dressing's models per zone (LabDress.Z<n>, LabPolish), the zone from attr Zone / the folder name
local labZones: { any }? = nil
local function collectLab(level: Instance, structure: Instance)
	labZones = require(ReplicatedStorage.Shared.Config.LabRooms)
	for _, name in { "LabDress", "LabPolish", "LabRework", "LabExtras", "LabFinish", "LabFit", "LabCoreDress" } do
		local root = structure:FindFirstChild(name)
		for _, z in root and root:GetChildren() or {} do
			local zone = tonumber(string.match(z.Name, "^Z(%d+)$"))
			if z:IsA("Model") and zone then
				for _, m in z:GetChildren() do
					if m:IsA("Model") or m:IsA("BasePart") then
						local u = add(m)
						if u then
							u.zone = m:GetAttribute("Zone") or zone
						end
					end
				end
			end
		end
	end
	for _, name in { "Decals", "LookDecals" } do
		local f = level:FindFirstChild(name)
		for _, p in f and f:GetChildren() or {} do
			add(p)
		end
	end
	for _, d in level:GetDescendants() do
		if d:IsA("Light") and (d :: any).Shadows and d.Parent and d.Parent:IsA("BasePart") then
			table.insert(lamps, { light = d, at = d.Parent.Position })
		end
	end
end

local function labBoxDistance(p: Vector3, b: { number }): number
	local dx = math.max(b[1] - p.X, 0, p.X - b[2])
	local dz = math.max(b[3] - p.Z, 0, p.Z - b[4])
	local dy = math.max(b[5] - p.Y, 0, p.Y - b[6])
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function passLab(at: Vector3)
	local zones = labZones :: { any }
	local inZone = nil
	for _, z in zones do
		if labBoxDistance(at, z.Box) == 0 then
			inZone = z
			break
		end
	end
	local show = {}
	for _, z in zones do
		local seen = inZone == z or (inZone and table.find(inZone.Sees, z.Zone) ~= nil)
		show[z.Zone] = { seen = seen, z = z }
	end
	for _, u in units do
		local band = u.on and BAND or 0
		local on = (u.at - at).Magnitude - u.r < u.far + band
		local s = u.zone and show[u.zone]
		if on and s and not s.seen then
			on = labBoxDistance(at, s.z.Box) < s.z.See + band
		end
		if on ~= u.on then
			u.on = on
			paint(u.root, on)
		end
	end
	if me:GetAttribute("PerfMode") then
		return
	end
	for _, l in lamps do
		local on = (l.at - at).Magnitude < SHADOW_NEAR
		if l.light.Shadows ~= on then
			l.light.Shadows = on
		end
	end
end

local function pass(at: Vector3)
	if labZones then
		return passLab(at)
	end
	local inRoom = nil
	for _, r in Rooms do
		if boxDistance(at, r.Box) == 0 then
			inRoom = r
			break
		end
	end
	local toBunker = math.huge
	if bunker then
		local d = at - bunker.c
		toBunker = Vector3.new(math.max(math.abs(d.X) - bunker.h.X, 0), math.max(math.abs(d.Y) - bunker.h.Y, 0), math.max(math.abs(d.Z) - bunker.h.Z, 0)).Magnitude
	end
	local deep = toBunker == 0 and at.Y < DEEP and at.X > deepX + 4
	for _, u in units do
		local band = u.on and BAND or 0
		local on
		if u.bunker then
			on = toBunker < BUNKER_SEE + band
		elseif deep then
			on = false
		else
			on = (u.at - at).Magnitude - u.r < u.far + band
			if on and u.room and u.room ~= inRoom then
				on = boxDistance(at, u.room.Box) < u.room.See + band
			end
		end
		if on ~= u.on then
			u.on = on
			paint(u.root, on)
		end
	end
	if me:GetAttribute("PerfMode") then
		return -- (FX/PerfMode holds every lamp's shadows off)
	end
	for _, l in lamps do
		local on = (l.at - at).Magnitude < SHADOW_NEAR
		if l.light.Shadows ~= on then
			l.light.Shadows = on
		end
	end
end

function MapCull.start()
	local level = workspace:WaitForChild("Map"):WaitForChild("Level1")
	local structure = level:WaitForChild("Structure")
	local lab = level:GetAttribute("Map") == "Lab"
	local stop = if lab then nil else structure:WaitForChild("LastStop", 10) -- Map 2 has none: only its dirt cards
	task.wait(1) -- client dressing (BodyTidy, Look) settles first
	if lab then
		structure:WaitForChild("LabDress", 10)
		collectLab(level, structure)
		followCards(structure)
	elseif stop then
		collect(level, structure, stop)
	else
		followCards(structure)
	end
	local acc, last = STEP, Vector3.zero
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		local at = workspace.CurrentCamera.CFrame.Position
		if acc < STEP and (at - last).Magnitude < CUT then
			last = at
			return
		end
		acc, last = 0, at
		if workspace:GetAttribute("DevNoCull") then
			at = nil :: any
			for _, u in units do
				if not u.on then
					u.on = true
					paint(u.root, true)
				end
			end
			return
		end
		pass(at)
	end)
end

return MapCull
