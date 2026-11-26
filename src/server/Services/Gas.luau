-- Lingering toxic clouds (user 2026-11-26: the Swell's death cloud and the Bloater's burst "expand slowly, then go
-- away after 10 s", with an effect on the player's screen). The cloud swells from Radius0 to Radius over Grow s and
-- hangs until Time s. A standing player inside takes Dps (quietly: no blood screen, the gas has its own) and gets
-- GasUntil (server time) + GasColor, which client/FX/ToxicCloud turns into the in-gas screen.
-- c = { Radius0, Radius, Grow, Time, Dps }. The client draws it from the ZombieFX "Cloud" event.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)

local Gas = {}

local TICK = 0.5
local THIN = 3 -- the last seconds the cloud is thinning out: it stops hurting

-- radius at `age` seconds (shared with the client's look: an ease-out swell)
function Gas.radius(c, age: number): number
	local k = math.clamp(age / c.Grow, 0, 1)
	k = 1 - (1 - k) ^ 2
	return c.Radius0 + (c.Radius - c.Radius0) * k
end

function Gas.cloud(pos: Vector3, c, color: string?)
	color = color or "Bile"
	Remotes.get("ZombieFX"):FireAllClients({
		kind = "Cloud", pos = pos, r0 = c.Radius0, r1 = c.Radius, grow = c.Grow, time = c.Time, color = color,
	})
	task.spawn(function()
		local start = os.clock()
		while true do
			local dt = task.wait(TICK)
			local age = os.clock() - start
			if age > c.Time - THIN then
				break
			end
			local r = Gas.radius(c, age)
			for _, p in Survivors.list() do
				local _, root = Survivors.standing(p)
				local off = root and root.Position - pos
				if off and (off * Vector3.new(1, 0, 1)).Magnitude < r and off.Y > -4 and off.Y < 10 then
					if (c.Dps or 0) > 0 then
						Survivors.hurt(p, c.Dps * dt, pos, true)
					end
					p:SetAttribute("GasColor", color)
					p:SetAttribute("GasUntil", workspace:GetServerTimeNow() + TICK + 0.3)
				end
			end
		end
	end)
end

return Gas
