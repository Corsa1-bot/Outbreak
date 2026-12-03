-- Props zombies slip through when they clip them (user 2026-11-26: "zombies get stuck on objects a lot; if just clipping
-- it slightly, have no collision for zombies"). Paths still go round them (PathfindingService ignores collision groups) and
-- the walkers' sight checks still see them (Mover casts in group "ZombieSight"), so a zombie only passes through the edge
-- of a crate, car or shelf it brushes. Players, bullets and gibs meet them as before.
-- Groups: Default -> "ZombiePass", BulletPass -> "PassAll" (bullets and zombies through). Server, at start (Services/Physics).
local ZombiePass = {}

-- whole models that stay solid for zombies: what you walk ON, what bounds the map, what is a wall
ZombiePass.KEEP = {
	"^Static", "^Chainlink", "^Barrier", "^Jersey", "^Rollup", "^Rail", "^Stair", "^Terrace", "^Conveyor", "^MotelUnit",
	"^Concession", "^ScreenTower", "^SemiWreck", "^Billboard", "^SignTower", "^PowerBox", "^Canopy", "^DivingBoard",
	"^BoardedGlass", "^Pane", "^Door", "^Window", "^Debris",
}
ZombiePass.MAX = 20 -- models longer than this (studs) stay solid

local function keep(name: string): boolean
	for _, pattern in ZombiePass.KEEP do
		if name:match(pattern) then
			return true
		end
	end
	return false
end

function ZombiePass.apply(lastStop: Instance): number
	local n = 0
	for _, folder in lastStop:GetChildren() do
		for _, m in folder:GetChildren() do
			if m:IsA("Model") and not keep(m.Name) then
				local _, size = m:GetBoundingBox()
				if math.max(size.X, size.Z) <= ZombiePass.MAX then
					for _, p in m:GetDescendants() do
						if p:IsA("BasePart") and p.CanCollide then
							if p.CollisionGroup == "Default" then
								p.CollisionGroup = "ZombiePass"
								n += 1
							elseif p.CollisionGroup == "BulletPass" then
								p.CollisionGroup = "PassAll"
								n += 1
							end
						end
					end
				end
			end
		end
	end
	return n
end

-- The boss's one colliding box (group BossRoot) already ignores every ZombiePass prop. These solid-for-walkers pieces it
-- ignores too (user 2026-12-02: "the bosses get stuck a lot so give them more collision ignore"): the posts, braces,
-- rails, low road blocks and door frames that caught his box at doorways and corners. Never what he stands on or what
-- bounds a zone (Barrier panels, Chainlink, walls, stairs). Groups: Default -> "BossPass", BulletPass -> "BossPassShot"
-- (each the same as before for everything but BossRoot).
ZombiePass.BOSS = { "^BarrierBrace", "^Jersey", "^Rail", "^DoorFrame", "^BoardedGlass", "^Pane", "^SunBeds" }

function ZombiePass.applyBoss(lastStop: Instance): number
	local n = 0
	for _, folder in lastStop:GetChildren() do
		for _, m in folder:GetChildren() do
			local hit = false
			for _, pattern in ZombiePass.BOSS do
				hit = hit or m.Name:match(pattern) ~= nil
			end
			if hit and m:IsA("Model") then
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") and p.CanCollide then
						if p.CollisionGroup == "Default" then
							p.CollisionGroup = "BossPass"
							n += 1
						elseif p.CollisionGroup == "BulletPass" then
							p.CollisionGroup = "BossPassShot"
							n += 1
						end
					end
				end
			end
		end
	end
	return n
end

return ZombiePass
