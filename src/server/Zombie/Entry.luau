-- Story entries: zombies that come in through the map itself instead of a boarded window (Blackwell, maps/Blackwell/
-- PATHING.md). A spawn point with attr Entry gets a short scripted way in, then the normal brain takes over:
--   cell    padded cell (attr Burst): it stands at the back of the cell and charges out through the door to Exit. The
--           cell doors are ~4 wide, too tight for the path agent, so this is a straight run (no path), at sprint pace.
--           Services/Zombies sends one out of every open cell together when a round starts.
--   drawer  morgue body drawer: the drawer front (attr Tray = a Model in Level1.Entries with Front + Slot parts) slides
--           out with the body lying on it, then it rolls off onto its feet at Exit; the drawer slides home again.
--   lift    the wrecked lift car in the stair hall: it hauls itself over the crumpled car front and drops to Exit.
--   hatch   a steam-tunnel hatch in the floor (the asylum's heating tunnels, the "vents"): the iron lid (Tray model's
--           Lid, hinged on its Hinge attachment edge) bangs open and it climbs up out of the hole at Exit; the lid drops.
-- Attrs on the spawn point (Build/BlackwellPathing writes them): Entry, Exit (floor point, Vector3), Burst, Tray.
-- A drawer tray model: every part but Hole slides out by its Reach attr along Slot's LookVector (Hole = the dark
-- opening shown while it is out).
-- One body at a time per way in: each zombie books the next turn (free) and waits for it out of sight (in the drawer, down
-- the tunnel). A short queue per drawer / hatch, none for the lift (it waits in plain view in the car); Services/Zombies
-- skips a point whose queue is full (busy). Without the queue the morgue's 5 ways in were "busy" most of a fast wave and
-- the rest came in upstairs and got leashed back (bench 2026-12-13: 43 leashes in 48).
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Services = script.Parent.Parent.Services
local Physics = require(Services.Physics)

local Entry = {}

local RUN_SPEED = 15 -- cell charge (Config.Zombies.Speeds.Sprint)
local RUN_TIMEOUT = 4
local free = {} -- [spawn point] = os.clock() the next body may start its way in
local turns = {} -- [spawn point] = { booked start times, oldest first }
-- seconds a way in is taken per body (its show + the drawer / lid going home), and how far ahead it may be booked
local CYCLE = { cell = 0, drawer = 3.9, hatch = 2.8, lift = 1.8 }
local QUEUE = { drawer = 6, hatch = 4 }
local homes = setmetatable({}, { __mode = "k" }) -- [drawer part / hatch lid] = its CFrame shut (first seen, before any show)

local KINDS = { cell = true, drawer = true, lift = true, hatch = true }
local HATCH_DEPTH = 5.5 -- starts fully under the floor

-- the entry kind of a spawn point, or nil for a window / plain ground spawn
function Entry.of(point: Instance?): string?
	local k = point and point:GetAttribute("Entry")
	return KINDS[k] and k or nil
end

-- this way in is booked further ahead than its queue allows
function Entry.busy(point: Instance): boolean
	local kind = Entry.of(point)
	return (free[point] or 0) - os.clock() > (kind and QUEUE[kind] or 0)
end

-- where a zombie stands once through (relocations and the boss come straight here, no show)
function Entry.exit(point: BasePart): Vector3
	local e = point:GetAttribute("Exit")
	return typeof(e) == "Vector3" and e or point.Position - Vector3.new(0, 3, 0)
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function facing(from: Vector3, to: Vector3): CFrame
	local d = flat(to - from)
	return CFrame.lookAt(from, from + (d.Magnitude > 0.05 and d or Vector3.zAxis))
end

-- The first frame, before the zombie is parented: anchored at its way in. stand = root height over the floor.
function Entry.start(point: BasePart, stand: number): CFrame
	local kind = Entry.of(point)
	local exit = Entry.exit(point)
	local at = point.Position - Vector3.new(0, 3, 0) -- spawn points sit 3 over their floor
	local turn = math.max(os.clock(), free[point] or 0)
	free[point] = turn + (CYCLE[kind] or 0)
	turns[point] = turns[point] or {}
	table.insert(turns[point], turn)
	if kind == "drawer" then
		local tray = Entry.tray(point)
		local slot = tray and tray:FindFirstChild("Slot")
		if slot then
			-- lying on its back on the drawer's slab inside the bank, head toward the room (Slot LookVector = out of
			-- the bank): face up = LookVector up, the head (UpVector) along `out`
			-- (the slab's home spot: the drawer may still be out with the last body when the next one is booked)
			homes[slot] = homes[slot] or slot.CFrame
			local out = homes[slot].LookVector
			local top = homes[slot].Position + Vector3.new(0, slot.Size.Y / 2 + 0.55, 0)
			return CFrame.lookAt(top, top + Vector3.yAxis, out)
		end
	end
	if kind == "hatch" then
		local face = point:GetAttribute("Face")
		local look = typeof(face) == "Vector3" and face or Vector3.zAxis
		return CFrame.lookAt(exit, exit + look) + Vector3.new(0, stand - HATCH_DEPTH, 0)
	end
	return facing(at, exit) + Vector3.new(0, stand, 0)
end

function Entry.tray(point: BasePart): Model?
	local name = point:GetAttribute("Tray")
	local level = point:FindFirstAncestor("Level1")
	local entries = level and level:FindFirstChild("Entries")
	return name and entries and entries:FindFirstChild(name) or nil
end

local function tween(inst: Instance, t: number, goal, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local tw = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Sine, dir or Enum.EasingDirection.Out), goal)
	tw:Play()
	return tw
end

-- slide a root along a CFrame curve (anchored), a frame at a time; false if the zombie died meanwhile
local function glide(root: BasePart, hum: Humanoid, t: number, fn: (number) -> CFrame): boolean
	local t0 = os.clock()
	while true do
		if hum.Health <= 0 or not root.Parent then
			return false
		end
		local a = math.min(1, (os.clock() - t0) / t)
		root.CFrame = fn(a)
		if a >= 1 then
			return true
		end
		RunService.Heartbeat:Wait()
	end
end

-- The way in. Returns once the zombie stands at its exit, unanchored and owned by the server (false = it died first).
function Entry.emerge(point: BasePart, zombie: Model, hum: Humanoid, root: BasePart, anim): boolean
	local kind = Entry.of(point)
	local stand = hum.HipHeight + root.Size.Y / 2
	local exit = Entry.exit(point)
	local standAt = exit + Vector3.new(0, stand, 0)
	local ok = true
	-- wait for its booked turn, out of sight (Entry.start: in the drawer / under the hatch)
	local turn = turns[point] and table.remove(turns[point], 1) or 0
	while os.clock() < turn do
		if hum.Health <= 0 or not root.Parent then
			return false
		end
		task.wait(0.1)
	end
	if kind == "cell" then
		-- out of the padded cell at a charge: a straight run through the door (no path fits it), then hunting
		root.Anchored = false
		root:SetNetworkOwner(nil)
		local speed = hum.WalkSpeed
		hum.WalkSpeed = math.max(speed, RUN_SPEED)
		local t0 = os.clock()
		while hum.Health > 0 and root.Parent and os.clock() - t0 < RUN_TIMEOUT do
			local d = flat(exit - root.Position)
			if d.Magnitude < 1.5 then
				break
			end
			hum:Move(d.Unit)
			RunService.Heartbeat:Wait()
		end
		hum:Move(Vector3.zero)
		hum.WalkSpeed = speed
		return hum.Health > 0 and root.Parent ~= nil
	end
	Physics.set(zombie, "Climbing") -- nothing to bump into while it is drawn along its way in
	if kind == "drawer" then
		local tray = Entry.tray(point)
		local slot = tray and tray:FindFirstChild("Slot")
		if slot then
			local out = slot.CFrame.LookVector
			local reach = tray:GetAttribute("Reach") or 5
			local hole = tray:FindFirstChild("Hole")
			local parts, home = {}, {}
			for _, p in tray:GetDescendants() do
				if p:IsA("BasePart") and p ~= hole then
					table.insert(parts, p)
					homes[p] = homes[p] or p.CFrame -- (shut, as first seen: never a spot mid-slide)
					home[p] = homes[p]
				end
			end
			local lying = root.CFrame
			if hole then
				hole.Transparency = 0
			end
			-- the drawer rolls out with the body on it (front, handle, label, slab together)
			for _, p in parts do
				tween(p, 0.7, { CFrame = home[p] + out * reach }, Enum.EasingStyle.Quad)
			end
			ok = glide(root, hum, 0.7, function(a)
				local e = 1 - (1 - a) ^ 2
				return lying + out * reach * e
			end)
			if ok then
				task.wait(0.35) -- lies there a beat
				-- sits up and rolls off the side of the tray onto its feet
				anim:climb(true)
				local from = root.CFrame
				ok = glide(root, hum, 0.6, function(a)
					local e = a * a * (3 - 2 * a)
					local up = CFrame.lookAt(standAt, standAt + flat(out))
					return from:Lerp(up, e) + Vector3.new(0, math.sin(e * math.pi) * 0.8, 0)
				end)
				anim:climb(false)
			end
			-- home again soon after (CYCLE.drawer: out 1.65 s + 1.2 s + 0.9 s home)
			task.delay(1.2, function()
				local back
				for _, p in parts do
					back = tween(p, 0.9, { CFrame = home[p] }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
				end
				back.Completed:Once(function()
					if hole then
						hole.Transparency = 1
					end
				end)
			end)
		end
	elseif kind == "lift" then
		-- crouched in the wrecked car: hauls itself up over the crumpled front and drops down into the hall
		anim:climb(true)
		local from = root.CFrame
		local over = (from.Position + standAt) / 2 + Vector3.new(0, 2.2, 0)
		local look = flat(exit - from.Position)
		ok = glide(root, hum, 0.6, function(a)
			local e = math.sin(a * math.pi / 2)
			return CFrame.lookAt(from.Position:Lerp(over, e), from.Position:Lerp(over, e) + look)
		end) and glide(root, hum, 0.45, function(a)
			local e = a * a
			return CFrame.lookAt(over:Lerp(standAt, e), over:Lerp(standAt, e) + look)
		end)
		anim:climb(false)
	elseif kind == "hatch" then
		-- the lid bangs open on its hinge, it climbs up out of the tunnel, the lid drops shut behind it
		local tray = Entry.tray(point)
		local lid = tray and tray:FindFirstChild("Lid")
		local hinge = lid and lid:FindFirstChild("Hinge")
		local hole = tray and tray:FindFirstChild("Hole")
		if lid then
			homes[lid] = homes[lid] or lid.CFrame
		end
		local shut = lid and homes[lid]
		if lid and hinge then
			if hole then
				hole.Transparency = 0
			end
			local pivot = lid.CFrame * hinge.CFrame -- hinge edge, its X axis = the hinge line
			local rel = pivot:Inverse() * lid.CFrame
			local open = pivot * CFrame.Angles(math.rad(-105), 0, 0) * rel
			tween(lid, 0.3, { CFrame = open }, Enum.EasingStyle.Back)
			task.wait(0.15)
		end
		anim:climb(true)
		local from = root.CFrame
		local up = CFrame.lookAt(standAt, standAt + flat(from.LookVector))
		ok = glide(root, hum, 1.0, function(a)
			local e = 1 - (1 - a) ^ 3
			return from:Lerp(up, e)
		end)
		anim:climb(false)
		if lid and shut then
			task.delay(1.2, function()
				local back = tween(lid, 0.25, { CFrame = shut }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				back.Completed:Once(function()
					if hole then
						hole.Transparency = 1
					end
				end)
			end)
		end
	end
	if not ok or hum.Health <= 0 or not root.Parent then
		return false
	end
	root.CFrame = CFrame.lookAt(standAt, standAt + flat(root.CFrame.LookVector).Unit)
	Physics.set(zombie, "Zombies")
	root.Anchored = false
	root:SetNetworkOwner(nil)
	return true
end

return Entry
