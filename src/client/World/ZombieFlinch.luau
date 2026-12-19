-- A hit zombie's flinch, drawn here on top of whatever it is doing (user 2026-12-19: "when shooting the zombie ... the
-- zombie freezes for a split second"). The server used to tween the hit joint's C0 (and weld a wound part on, which
-- handed the zombie to the shooter's client: Zombie/Gore). Now each client kicks the joint's Transform AFTER the
-- Animator has posed it (PreSimulation), so the walk clip and the movement go on underneath and nothing replicates.
-- The shooter flinches it the frame they fire (Combat/Gun); everyone else on the Gore event (FX/Blood, by ~= me).
local RunService = game:GetService("RunService")

local ZombieFlinch = {}

local LIFE = 0.24 -- s back to rest (an ease-out with a small overshoot, like the old Back tween)
local active = {} -- [Motor6D] = { kick: CFrame (full strength), at, last: CFrame? (our last write), base: CFrame? }
local rng = Random.new()

-- the Motor6D holding `part` to its parent part
local function jointOf(part: BasePart): Motor6D?
	for _, c in part:GetChildren() do
		if c:IsA("Motor6D") and c.Part1 == part then
			return c
		end
	end
	return nil
end

-- hit part -> the joint that kicks (a hit box / skin part rides on its body part)
local function jointFor(part: BasePart): Motor6D?
	local j = jointOf(part)
	if not j and part.Parent and part.Parent:IsA("BasePart") then
		j = jointOf(part.Parent)
	end
	return j
end

function ZombieFlinch.hit(zombie: Model?, part: Instance?, dir: Vector3?, strength: number?)
	if not (zombie and typeof(part) == "Instance" and part:IsA("BasePart") and typeof(dir) == "Vector3") then
		return
	end
	if zombie:GetAttribute("Boss") ~= nil or zombie:GetAttribute("Crawler") then
		return -- bosses pose as a whole (Modules/BossPose); crawlers are posed by World/Crawlers
	end
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local motor = hum and hum.Health > 0 and jointFor(part)
	if not motor or not motor.Part0 then
		return
	end
	strength = strength or (if part.Name == "Head" then 0.5 elseif part.Name:find("Torso") then 0.35 else 0.9)
	local away = motor.Part0.CFrame:VectorToObjectSpace(dir.Magnitude > 0 and dir.Unit or dir)
	local kick = CFrame.Angles(-away.Z * strength, rng:NextNumber(-0.25, 0.25), away.X * strength)
	local cur = active[motor]
	active[motor] = { kick = kick, at = os.clock(), last = cur and cur.last, base = cur and cur.base }
end

-- 1 -> 0 over LIFE with a little overshoot past rest
local function amount(t: number): number
	local k = math.clamp(t / LIFE, 0, 1)
	return (1 - k) ^ 2 - 0.12 * math.sin(k * math.pi) * k
end

RunService.PreSimulation:Connect(function()
	if next(active) == nil then
		return
	end
	local now = os.clock()
	for motor, f in active do
		if not motor.Parent or not motor.Part0 then
			active[motor] = nil
			continue
		end
		local base = motor.Transform
		-- a joint no clip drives this frame keeps OUR last write (vault/lessons/code.md): don't stack on top of it
		if f.last and f.base and base:FuzzyEq(f.last, 1e-4) then
			base = f.base
		end
		local t = now - f.at
		if t >= LIFE then
			motor.Transform = base
			active[motor] = nil
			continue
		end
		local a = amount(t)
		local out = base * CFrame.new():Lerp(f.kick, a)
		motor.Transform = out
		f.last, f.base = out, base
	end
end)

return ZombieFlinch
