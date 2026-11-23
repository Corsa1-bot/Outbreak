-- Which map parts bullets fly through. They go in collision group "BulletPass", which the "Shot"
-- group (client gun/knife casts + the server's line-of-sight check) does not collide with; players and
-- zombies still bump into them as before (BulletPass collides like Default).
-- Pass: fences, rails, posts/poles, trees, glass, tiny dressing, and the v2 walls MESH (its Default
-- collision fills the window/door openings; the exact box Colliders in Structure.Colliders are the
-- bullet walls). Stops: Colliders, floors, roofs, big props (cars, shelves, counters, machines).
local BulletPass = {}

BulletPass.GROUP = "BulletPass"

-- prop names (the part name before "_C<n>" / "_Glow_", kit naming from LastStopSetup)
BulletPass.PROPS = {
	"^Static_Walls", "^Chainlink", "^Rail", "^SpeakerPost", "^StreetLight", "^PowerPole", "^PricePylon",
	"^VacancySign", "^Pine", "^Bollard", "^Lounger", "^FoldTable", "^Bags", "^DivingBoard", "^Fence",
	-- Last Stop v2 polish (Lane A): thin dressing + glass (NOT ^Barrier: the plywood hoarding stops bullets)
	"^Sawhorse", "^Cone", "^Tape", "^WheelStop", "^ParkLine", "^Pane", "^Shards", "^Spill", "^Poster", "^Flyers",
	"^Clipboard", "^Picnic", "^TrashCan", "^Condiments", "^WheelieBin", "^WinFrame", "^CeilGrid", "^Troffer", "^ShopLight",
}
BulletPass.TINY = 1.5 -- parts whose longest side is under this many studs (cans, bottles, litter)

local function propName(part)
	return part.Name:match("^(.-)_C%d+$") or part.Name:match("^(.-)_Glow_") or part.Name
end

function BulletPass.passes(part: BasePart): boolean
	if part.Material == Enum.Material.Glass or part:HasTag(BulletPass.GROUP) then
		return true
	end
	local s = part.Size
	if math.max(s.X, s.Y, s.Z) < BulletPass.TINY then
		return true
	end
	local name = propName(part)
	for _, pattern in BulletPass.PROPS do
		if name:match(pattern) then
			return true
		end
	end
	return false
end

-- Server: put every passing Default-group part of the level in the group. Returns how many.
function BulletPass.apply(root: Instance): number
	local n = 0
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and p.CollisionGroup == "Default" and p.CanQuery and BulletPass.passes(p) then
			p.CollisionGroup = BulletPass.GROUP
			n += 1
		end
	end
	return n
end

return BulletPass
