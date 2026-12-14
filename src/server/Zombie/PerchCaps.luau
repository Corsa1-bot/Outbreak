-- Invisible caps on the perches players climbed to where no zombie can claw them (user 2026-12-14: "player can jump too
-- high of a place e.g. above the gunsmith", "glitch spots where players cant get hit"). Found by
-- tools/review/safe_spots.luau (skill dawn-studio-test "Safe spots"): a SAFE TOP cluster and the climb that reaches it;
-- the cap goes on the stepping stone or the top itself. Built at server start (Services/Physics) from where the props
-- stand now, nothing saved in the place (the user moves Blackwell props by hand). A cap stops players only (PassAll:
-- bullets and zombies go through) and reaches HEIGHT over the top or just under whatever is above it.
-- Entries per map (Structure child that names the map): { model = "<name pattern>" } caps every matching model's
-- colliding box; { box = { cx, cy, cz, sx, sz } } caps a world rect whose top is cy (a ledge on a big mesh).
local PerchCaps = {}

local HEIGHT = 10 -- a real hop rises ~6.2 and the Humanoid catches an edge ~1.8 under its root (vault/lessons/map.md)

PerchCaps.LIST = {
	LastStop = {
		-- top 6.0, the one step up onto the laundromat awning (9.6) and from there the whole roof (14): 722 safe nodes
		{ model = "^ChangeMachine$" },
	},
	Blackwell = {},
}

local function cap(parent: Instance, cf: CFrame, size: Vector3, ignore: { Instance })
	-- clamp under whatever is over it (centre + corners), never up through a floor above
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ignore
	rp.RespectCanCollide = true
	local bottom = cf.Y - size.Y / 2
	local top = bottom + size.Y
	local hx, hz = size.X / 2 - 0.1, size.Z / 2 - 0.1
	for _, o in { { 0, 0 }, { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local from = (cf * CFrame.new(o[1] * hx, -size.Y / 2 + 0.05, o[2] * hz)).Position
		local hit = workspace:Raycast(from, Vector3.new(0, size.Y, 0), rp)
		if hit then
			top = math.min(top, hit.Position.Y - 0.1)
		end
	end
	if top - bottom < 0.5 then
		return nil
	end
	local p = Instance.new("Part")
	p.Name = "PerchCap"
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, true, false, false
	p.Transparency = 1
	p.CollisionGroup = "PassAll"
	p.Size = Vector3.new(size.X, top - bottom, size.Z)
	p.CFrame = cf * CFrame.new(0, (top - bottom - size.Y) / 2, 0)
	p.Parent = parent
	return p
end

function PerchCaps.build(structure: Instance): number
	local old = structure:FindFirstChild("RuntimeCaps")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "RuntimeCaps"
	local n = 0
	for mapName, list in PerchCaps.LIST do
		local root = structure:FindFirstChild(mapName)
		if root then
			for _, e in list do
				if e.model then
					for _, m in root:GetDescendants() do
						if m:IsA("Model") and m.Name:match(e.model) then
							local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
							for _, p in m:GetDescendants() do
								if p:IsA("BasePart") and p.CanCollide then
									local c, h = p.CFrame, p.Size / 2
									local ex = math.abs(c.XVector.X) * h.X + math.abs(c.YVector.X) * h.Y + math.abs(c.ZVector.X) * h.Z
									local ey = math.abs(c.XVector.Y) * h.X + math.abs(c.YVector.Y) * h.Y + math.abs(c.ZVector.Y) * h.Z
									local ez = math.abs(c.XVector.Z) * h.X + math.abs(c.YVector.Z) * h.Y + math.abs(c.ZVector.Z) * h.Z
									lo = lo:Min(c.Position - Vector3.new(ex, ey, ez))
									hi = hi:Max(c.Position + Vector3.new(ex, ey, ez))
								end
							end
							if hi.Y > lo.Y then
								local size = Vector3.new(hi.X - lo.X, HEIGHT, hi.Z - lo.Z)
								if cap(folder, CFrame.new((lo.X + hi.X) / 2, hi.Y + HEIGHT / 2, (lo.Z + hi.Z) / 2), size, { m, folder }) then
									n += 1
								end
							end
						end
					end
				elseif e.box then
					local b = e.box
					if cap(folder, CFrame.new(b[1], b[2] + HEIGHT / 2, b[3]), Vector3.new(b[4], HEIGHT, b[5]), { folder }) then
						n += 1
					end
				end
			end
		end
	end
	folder.Parent = structure
	return n
end

return PerchCaps
