-- Invisible fixes for the spots where a player can't be hit or a zombie gets stuck (user 2026-12-14: "glitch spots
-- where players cant get hit", "player can jump too high of a place e.g. above the gunsmith", the chapel pew zombie).
-- Found by tools/review/safe_spots.luau (skill dawn-studio-test "Safe spots"): SAFE TOP / POCKET clusters with their
-- climb chain, STUCK slots. Built at server start (Services/Physics); nothing is saved in the place (the user moves
-- Blackwell props by hand: re-run the scan after a move and update the boxes). Kinds (all Transparency 1):
--   cap     players only (PassAll: bullets + zombies through), from the top up `h`, clamped under what is above
--   fill    a cap on every matching collider part, in <= 6-stud slices along it (wall tops: each slice its own clamp)
--   solid   players + zombies (BulletPass: bullets through), floor up `h`: a pocket zombies can't get into
--   zombie  zombies only (ZombieOnly, Services/Physics), floor up 3.4: a slot zombies walk into and can't path out of;
--           Zombie/Reach counts it as something low, so a player in the slot is clawed over it
-- Entries per map (the Structure child that names it): model = name pattern (cap over its colliding box; below = only
-- its parts topping out under that, over the model's base: a washer, not the pipe stack behind it) or
-- box = { cx, y, cz, sx, sz } (world rect, y = its floor / top; clamp = false: no clamp, `h` as given) or part = name
-- pattern (kind fill).
local PerchCaps = {}

local HEIGHT = 10 -- a real hop rises ~6.2 and the Humanoid catches an edge ~1.8 under its root (vault/lessons/map.md)
local ZOMBIE_H = 3.4 -- over a zombie's step, under the claw line (as Zombie/RowFill)
local GROUP = { cap = "PassAll", fill = "PassAll", solid = "BulletPass", zombie = "ZombieOnly" }

PerchCaps.LIST = {
	LastStop = {
		-- top 6.0: the one step up onto the laundromat awning (9.6) and from there the whole roof (14): 722 safe nodes
		{ kind = "cap", model = "^ChangeMachine$" },
		-- the drive-in screen's base ledge (7.3, a hop off the kerb strip in front of it): 86 safe nodes (the screen mesh
		-- stands over it: no clamp, the cap just fills the ledge)
		{ kind = "cap", box = { 114, 7.3, 115.5, 66, 3 }, h = 4, clamp = false },
		-- slots walkers squeeze into and no path leads out of (scan STUCK): behind the dryer stack, by the pump island
		-- ends, behind the teal dumpster
		{ kind = "zombie", box = { 103.5, 0, -39, 1.5, 1.5 } },
		{ kind = "zombie", box = { 15, 0.5, -16.5, 1.5, 1.5 } },
		{ kind = "zombie", box = { 15, 0.5, -25.5, 1.5, 1.5 } },
		{ kind = "zombie", box = { -6, -0.4, 69, 1.5, 1.5 } },
	},
	Blackwell = {
		-- laundry washers (tops 4.8-5.8, the pipe stack behind them 11.8) behind the carts: 21 safe nodes
		{ kind = "cap", model = "^Washer$", below = 7 },
		-- Sub-Level B wall tops (y -22, 24 over its floor) under the descent: a step off the stair, 118 safe nodes, and
		-- the vault door's tops beyond them (25); fill each wall to what is over it
		{ kind = "fill", part = "^Wall_subb_[NSEW]$", h = 26 },
		-- the chamber A concrete shell outside (2.2-5.1, a hop from the ground): 30 safe nodes
		-- (from 5.2, over its highest top: players can't stand under it, the shell's tops run 2.2-5.1)
		{ kind = "cap", box = { -6.0, 5.2, 119.25, 8.5, 10 }, h = 6, clamp = false },
		-- openings with a 3.0 sill (chapel east wall, ward west wall): stood in, climbed through to the ground outside
		{ kind = "cap", box = { 169.5, 3.0, -9.75, 2.5, 13 } },
		{ kind = "cap", box = { -111.0, 3.0, 33.75, 2.5, 4 } },
		-- chapel pews (user 2026-12-14): the west block's far end against the wall and the east block's end + its 2.5
		-- side aisle are past every claw from the centre aisle (6.2): rows, seats and the aisle blocked (37 + 26 safe
		-- nodes, a zombie stuck in the side aisle)
		{ kind = "solid", box = { 142.7, 0, -12.8, 2.8, 20.6 } },
		{ kind = "solid", box = { 166.15, 0, -12.8, 5.3, 20.6 } },
		-- nooks a player fits in and no zombie does: the Warden's desk / cabinet, the suite couch, two ward beds
		{ kind = "solid", box = { -54.75, 16, 38.25, 3, 3 } },
		{ kind = "solid", box = { -64.5, 0, 78.75, 1.5, 3 } },
		{ kind = "solid", box = { -91.5, 0, -1.5, 1.5, 1.5 } },
		{ kind = "solid", box = { 5.25, 0, 100.5, 6, 1.5 } }, -- the strip between the theatre's north wall and chamber B
		{ kind = "solid", box = { -37.5, 0, -28.5, 1.5, 4.5 } }, -- behind the workshop filing cabinet
		-- slots walkers squeeze into and no path leads out of (scan STUCK, both Mover agents): behind the altar, behind
		-- desks / card tables / carts / cabinets against a wall
		{ kind = "zombie", box = { 154.5, 0, -33, 10.5, 1.5 } },
		{ kind = "zombie", box = { 123, 0, -5.25, 1.5, 3 } },
		{ kind = "zombie", box = { 103.5, 0, -5.25, 1.5, 3 } },
		{ kind = "zombie", box = { -93.75, 0, 73.5, 3, 1.5 } },
		{ kind = "zombie", box = { -108, 0, 57.75, 1.5, 3 } },
		{ kind = "zombie", box = { -38.25, 0, 69, 3, 1.5 } },
		{ kind = "zombie", box = { -108, 0, -1.5, 1.5, 1.5 } },
		{ kind = "zombie", box = { -39.75, 0, 24, 3, 1.5 } },
		{ kind = "zombie", box = { 91.5, 0, 46.5, 1.5, 1.5 } },
		{ kind = "zombie", box = { 69, 0, 54, 1.5, 1.5 } },
	},
}

local function clampTop(cf: CFrame, size: Vector3, ignore: { Instance }): number
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ignore
	rp.RespectCanCollide = true
	local bottom = cf.Y - size.Y / 2
	local top = bottom + size.Y
	-- a ray every <= 1.5 studs over the footprint: a stair step over part of it stops the cap too
	-- (rays miss CanQuery-false props: a cap may pass into one overhead, never through a floor - floors query)
	local hx, hz = size.X / 2 - 0.1, size.Z / 2 - 0.1
	local nx, nz = math.max(1, math.ceil(size.X / 1.5)), math.max(1, math.ceil(size.Z / 1.5))
	for i = 0, nx do
		for j = 0, nz do
			local from = (cf * CFrame.new((i / nx * 2 - 1) * hx, -size.Y / 2 + 0.05, (j / nz * 2 - 1) * hz)).Position
			local hit = workspace:Raycast(from, Vector3.new(0, size.Y, 0), rp)
			if hit then
				top = math.min(top, hit.Position.Y - 0.1)
			end
		end
	end
	return top
end

-- a box over a footprint (cf = its bottom-centre frame, flat) of height h; capped kinds stop under what is above
local function make(parent: Instance, kind: string, bottomCf: CFrame, sx: number, sz: number, h: number, ignore: { Instance }, clamp: boolean?): BasePart?
	local top = bottomCf.Y + h
	if (kind == "cap" or kind == "fill") and clamp ~= false then
		top = clampTop(bottomCf * CFrame.new(0, h / 2, 0), Vector3.new(sx, h, sz), ignore)
	end
	if top - bottomCf.Y < 0.5 then
		return nil
	end
	local p = Instance.new("Part")
	p.Name = kind == "zombie" and "ZombieFill" or "PerchCap"
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, true, false, false
	p.Transparency = 1
	p.CollisionGroup = GROUP[kind]
	p.Size = Vector3.new(sx, top - bottomCf.Y, sz)
	p.CFrame = bottomCf * CFrame.new(0, (top - bottomCf.Y) / 2, 0)
	p.Parent = parent
	return p
end

local function aabb(m: Instance, below: number?): (Vector3, Vector3)
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	local base = math.huge
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide then
			base = math.min(base, p.Position.Y - p.Size.Y / 2)
		end
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and (not below or p.Position.Y + p.Size.Y / 2 <= base + below) then
			local c, h = p.CFrame, p.Size / 2
			local ex = math.abs(c.XVector.X) * h.X + math.abs(c.YVector.X) * h.Y + math.abs(c.ZVector.X) * h.Z
			local ey = math.abs(c.XVector.Y) * h.X + math.abs(c.YVector.Y) * h.Y + math.abs(c.ZVector.Y) * h.Z
			local ez = math.abs(c.XVector.Z) * h.X + math.abs(c.YVector.Z) * h.Y + math.abs(c.ZVector.Z) * h.Z
			lo = lo:Min(c.Position - Vector3.new(ex, ey, ez))
			hi = hi:Max(c.Position + Vector3.new(ex, ey, ez))
		end
	end
	return lo, hi
end

function PerchCaps.build(structure: Instance, parent: Instance?): number
	parent = parent or structure -- (the safe-spot scan builds them into a folder under the Edit camera)
	local old = parent:FindFirstChild("RuntimeCaps")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "RuntimeCaps"
	folder.Parent = parent -- (parented first: each cap's clamp rays skip the folder, caps never stack)
	local n = 0
	for mapName, list in PerchCaps.LIST do
		local root = structure:FindFirstChild(mapName)
		if not root then
			continue
		end
		for _, e in list do
			local kind = e.kind or "cap"
			local h = e.h or (kind == "zombie" and ZOMBIE_H or HEIGHT)
			if e.model then
				for _, m in root:GetDescendants() do
					if m:IsA("Model") and m.Name:match(e.model) then
						local lo, hi = aabb(m, e.below)
						if hi.Y > lo.Y and make(folder, kind, CFrame.new((lo.X + hi.X) / 2, hi.Y, (lo.Z + hi.Z) / 2), hi.X - lo.X, hi.Z - lo.Z, h, { m, folder }) then
							n += 1
						end
					end
				end
			elseif e.part then
				for _, p in structure:GetDescendants() do
					if p:IsA("BasePart") and p.CanCollide and p.Name:match(e.part) then
						-- slices along the part's longer horizontal side, each with its own clamp
						local c, s = p.CFrame, p.Size
						local long = s.X >= s.Z and c.XVector or c.ZVector
						local length, width = math.max(s.X, s.Z), math.min(s.X, s.Z)
						local flatLong = Vector3.new(long.X, 0, long.Z).Unit
						local top = c.Y + math.abs(c.YVector.Y) * s.Y / 2
						local k = math.ceil(length / 6)
						for i = 1, k do
							local at = c.Position + flatLong * ((i - 0.5) / k - 0.5) * length
							local frame = CFrame.lookAt(Vector3.new(at.X, top, at.Z), Vector3.new(at.X, top, at.Z) + flatLong)
							if make(folder, kind, frame, width, length / k, h, { p, folder }) then
								n += 1
							end
						end
					end
				end
			elseif e.box then
				local b = e.box
				if make(folder, kind, CFrame.new(b[1], b[2], b[3]), b[4], b[5], h, { folder }, e.clamp) then
					n += 1
				end
			end
		end
	end
	return n
end

return PerchCaps
