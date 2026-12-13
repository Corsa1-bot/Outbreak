-- THE LULLABY's sedative (Config/Weapons Lullaby.Sedate), all on the server:
--   Sedate.burst(player, cfg, pos, live, clear): the dart's vial bursts at pos. Every zombie in Radius (line of sight)
--     falls asleep, and the gas cloud lingers Cloud s: anything walking into it falls asleep too (checked every Tick).
--   Asleep: StunnedUntil (Zombie/Brain stands it still, no swings) + SleepUntil (FX/AbilityFX draws sleep motes, not
--     the stun swirl); the Root joint tips the body over onto the floor (the crawler trick: the pose replicates, the
--     hitbox stays), and 0.7 s before it wakes it climbs back up. Damage taken while asleep x Brittle (Zombie/Damage
--     reads BrittleUntil / Brittle, the Deep Freeze attrs; the larger of the two wins).
--   Bosses never sleep: DrowsyUntil / Drowsy slow them (Zombie/Boss multiplies its walk speed).
--   Crawlers already lie down: they sleep where they are (no topple).
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Sedate = {}

local rad = math.rad
local now = function()
	return workspace:GetServerTimeNow()
end

local asleep = {} -- zombie -> { motor, base, wakeAt, tween }
local clouds = {} -- { pos, r, untilT, nextAt, cfg }

local function rootMotor(zombie: Model): Motor6D?
	local lower = zombie:FindFirstChild("LowerTorso")
	local m = lower and lower:FindFirstChild("Root")
	if m and m:IsA("Motor6D") then
		return m
	end
	return nil
end

local function stand(zombie: Model, s)
	if s.tween then
		s.tween:Cancel()
	end
	if s.motor and s.motor.Parent then
		s.tween = TweenService:Create(s.motor, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { C0 = s.base })
		s.tween:Play()
	end
end

-- put one zombie to sleep for `time` s (or keep it asleep that long)
function Sedate.sleep(zombie: Model, time: number, brittle: number)
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	local t = now()
	if zombie:GetAttribute("Boss") ~= nil then
		return
	end
	local wake = t + time
	zombie:SetAttribute("SleepUntil", math.max(zombie:GetAttribute("SleepUntil") or 0, wake))
	zombie:SetAttribute("StunnedUntil", math.max(zombie:GetAttribute("StunnedUntil") or 0, wake))
	-- sedated bodies are soft: the bigger of this and a Deep Freeze already on it
	local cur = (zombie:GetAttribute("BrittleUntil") or 0) > t and (zombie:GetAttribute("Brittle") or 1) or 1
	zombie:SetAttribute("Brittle", math.max(cur, brittle))
	zombie:SetAttribute("BrittleUntil", math.max(zombie:GetAttribute("BrittleUntil") or 0, wake))
	local s = asleep[zombie]
	if s then
		s.wakeAt = math.max(s.wakeAt, wake)
		return
	end
	s = { wakeAt = wake }
	asleep[zombie] = s
	if zombie:GetAttribute("Crawler") then
		return -- already on the floor
	end
	local motor = rootMotor(zombie)
	local root = zombie:FindFirstChild("HumanoidRootPart")
	if motor and root then
		s.motor, s.base = motor, motor.C0
		-- face down on the floor, a little rolled (Zombie/Anim.crawl's prone drop; the root box stays upright: shots land)
		local side = math.random() < 0.5 and 1 or -1
		local chest = zombie:FindFirstChild("UpperTorso") :: BasePart?
		local drop = root.Size.Y / 2 - (chest and chest.Size.Z / 2 or 0.5) - 0.05
		local fallen = s.base * CFrame.new(0, -drop, 0) * CFrame.Angles(rad(-84), 0, rad(14 * side))
		s.tween = TweenService:Create(motor, TweenInfo.new(0.55, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { C0 = fallen })
		s.tween:Play()
	end
end

-- a boss in the gas: slowed, never asleep
function Sedate.drowse(zombie: Model, slow: number, time: number)
	local t = now()
	zombie:SetAttribute("Drowsy", slow)
	zombie:SetAttribute("DrowsyUntil", math.max(zombie:GetAttribute("DrowsyUntil") or 0, t + time))
end

local function gas(cloud, live, clear)
	local c = cloud.cfg
	local n = 0
	for _, z in live() do
		if (z.root.Position - cloud.pos).Magnitude <= cloud.r and clear(cloud.pos, z.root.Position) then
			if z.model:GetAttribute("Boss") ~= nil then
				Sedate.drowse(z.model, c.BossSlow, c.BossTime)
			else
				Sedate.sleep(z.model, c.Sleep, c.Brittle)
			end
			n += 1
		end
	end
	return n
end

-- the vial bursts: everyone in reach sleeps now; the cloud keeps working for Cloud s
function Sedate.burst(player: Player?, cfg, pos: Vector3, live, clear): number
	local c = cfg.Sedate
	if not c then
		return 0
	end
	local cloud = { pos = pos, r = c.Radius, untilT = now() + c.Cloud, nextAt = now() + c.Tick, cfg = c, live = live, clear = clear }
	local n = gas(cloud, live, clear)
	table.insert(clouds, cloud)
	workspace:SetAttribute("SedateLast", n) -- Studio numbers (dawn-studio-test)
	return n
end

function Sedate.reset()
	table.clear(clouds)
	for zombie, s in asleep do
		if zombie.Parent then
			stand(zombie, s)
		end
	end
	table.clear(asleep)
end

function Sedate.start()
	RunService.Heartbeat:Connect(function()
		local t = now()
		for i = #clouds, 1, -1 do
			local cloud = clouds[i]
			if t >= cloud.untilT then
				table.remove(clouds, i)
			elseif t >= cloud.nextAt then
				cloud.nextAt = t + cloud.cfg.Tick
				gas(cloud, cloud.live, cloud.clear)
			end
		end
		for zombie, s in asleep do
			local hum = zombie.Parent and zombie:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then
				asleep[zombie] = nil -- dead asleep: the ragdoll takes it from here
			elseif t >= s.wakeAt - 0.7 then
				asleep[zombie] = nil
				stand(zombie, s) -- climbs up as the stun wears off
			end
		end
	end)
end

return Sedate
