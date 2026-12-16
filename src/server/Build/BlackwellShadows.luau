-- Blackwell: who casts a shadow (user 2026-12-16: "remember we do want to save frames on this map aswell"). Measured in
-- Play over ten views: shadows were 4,100-6,700 of the draw calls beside 200-1,250 for the picture itself; after this
-- 1,300-2,000. Kept: the walls, roofs, cages and hall columns (they stop the moon) and the garden, where the moon falls.
-- Off: everything under a roof, which only the moon's light could have cast and the roof already does. Nothing is hidden
-- by distance here: the picture itself is cheap and pop-in is worse. Run by hand in Edit after adding props:
--   require(Build.BlackwellShadows).apply(workspace.Map.Level1)  -- only writes CastShadow
local BlackwellShadows = {}

local GARDEN = { 36, 141, -93, -35 } -- x0, x1, z0, z1
local LOGGIA = { 36, 140, -36, -10 } -- open arches: the moon reaches in
local SHELL = { "brick", "plaster", "concrete", "paint", "tile" }

local function within(c: Vector3, b: { number }): boolean
	return c.X > b[1] and c.X < b[2] and c.Z > b[3] and c.Z < b[4]
end

local function keeps(p: BasePart, path: string): boolean
	local c, s = p.ExtentsCFrame.Position, p.ExtentsSize
	if path:find("BlackwellDress") then
		return path:find("Facade") ~= nil and s.Magnitude > 8
	elseif c.Y + s.Y / 2 < 0.3 then
		return false -- floors and everything underground
	elseif path:find("Roof_") then
		return true
	elseif path:find("Shell_") or path:find("HallWalls") then
		if c.Y < -3 or math.max(s.X, s.Z) <= 6 then
			return false
		end
		for _, m in SHELL do
			if p.Name:find(m) then
				return true
			end
		end
		return false
	elseif path:find("CageBay") or path:find("Columns_iron") then
		return true
	elseif within(c, GARDEN) and c.Z < LOGGIA[3] then
		return math.max(s.X, s.Y, s.Z) > 3
	elseif within(c, LOGGIA) and c.Y < 14 then
		return s.Magnitude > 3 and not path:find("Pendant")
	end
	return false
end

function BlackwellShadows.apply(level: Instance): string
	local off, on = 0, 0
	for _, p in level:GetDescendants() do
		if p:IsA("BasePart") and p.CastShadow then
			if keeps(p, p:GetFullName()) then
				on += 1
			else
				p.CastShadow = false
				off += 1
			end
		end
	end
	return ("%d parts stop casting, %d still cast"):format(off, on)
end

return BlackwellShadows
