-- THE HEAD DOCTOR (Blackwell round 10). Two abilities on top of the scalpel slash + the slam:
--   SYRINGE VOLLEY: a throw (Slash pose); Count syringes fan out on lobbed arcs at where you're heading. Each one shatters
--     where it lands into a sedative cloud: a direct hit hurts and doses you (Sedate: slower legs, stacking to MaxDose),
--     standing in a cloud keeps a dose topped up. Keep moving sideways; the fan has gaps.
--   NURSE CALL: he rings his bell (Summon pose) and Nurses claw up round him. Each nurse within Heal.Range keeps him
--     topped up (a tether shows it); fallback walkers get a heal aura that mends the horde round them. Kill them first.
-- Clients: Boss/HeadDoctor. Events "HeadDoctor.*".
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Survivors = require(script.Parent.Parent.Parent.Services.Survivors)
local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)
local ZombieTypes = require(ReplicatedStorage.Shared.Config.Zombies).Types

local HeadDoctor = {}

local function ring(ctx, count: number, radius: { number }): { Vector3 }
	local params = ctx.worldParams(ctx.model)
	local base = ctx.root.Position - Vector3.new(0, ctx.standHeight, 0)
	local spots, turn = {}, math.random() * math.pi * 2
	for i = 1, count * 4 do
		if #spots >= count then
			break
		end
		local a = turn + (i / count) * math.pi * 2 + (math.random() - 0.5) * 0.4
		local r = radius[1] + math.random() * (radius[2] - radius[1])
		local flat = Vector3.new(math.cos(a), 0, math.sin(a)) * r
		local chest = base + Vector3.new(0, 3, 0)
		if not workspace:Raycast(chest, flat, params) then
			local floor = workspace:Raycast(chest + flat, Vector3.new(0, -8, 0), params)
			local apart = true
			for _, o in spots do
				apart = apart and (o - (floor and floor.Position or o)).Magnitude > 3.5
			end
			if floor and floor.Normal.Y > 0.7 and apart then
				table.insert(spots, floor.Position)
			end
		end
	end
	return spots
end

function HeadDoctor.new(ctx)
	local model, root, hum, cfg = ctx.model, ctx.root, ctx.hum, ctx.cfg
	local S, N = cfg.Syringe, cfg.Nurses
	local self = {}
	local lastVolley = os.clock() - S.Every + (S.First or 2)
	local lastCall = os.clock() - N.Every + (N.First or 8)
	local nurses = {} -- model -> true (alive)
	local doses = {} -- player -> { n, untilAt }
	local lastHeal = 0

	local function sedate(p: Player, dose: boolean)
		local D = S.Sedate
		local now = workspace:GetServerTimeNow()
		local d = doses[p]
		if not d or d.untilAt < now then
			d = { n = 0, untilAt = 0 }
			doses[p] = d
		end
		if dose then
			d.n = math.min(d.n + 1, D.MaxDose)
		elseif d.n > 0 and d.untilAt - now > 1.2 then
			return -- standing in a cloud only tops a dose up when it is running out
		else
			d.n = math.max(d.n, 1)
		end
		d.untilAt = now + (dose and D.Time or 2.2)
		p:SetAttribute("StunnedMult", 1)
		p:SetAttribute("StunnedSlow", D.Slow - D.PerDose * (d.n - 1))
		p:SetAttribute("StunPower", D.Power * d.n)
		p:SetAttribute("StunTint", "Sedate")
		p:SetAttribute("SedateDose", d.n)
		p:SetAttribute("StunnedUntil", math.max(p:GetAttribute("StunnedUntil") or 0, d.untilAt))
	end

	local function land(to: Vector3)
		for _, p in Survivors.list() do
			local _, r = Survivors.standing(p)
			local off = r and (r.Position - to)
			if off and (off * Vector3.new(1, 0, 1)).Magnitude < S.Splash and math.abs(off.Y) < 6
				and not ZombieUtil.blocked(to + Vector3.new(0, 1, 0), r.Position) then
				Survivors.hurt(p, S.Damage * ctx.hit, to, nil, "boss")
				sedate(p, true)
			end
		end
		-- the sedative cloud it bursts into
		local start = os.clock()
		task.spawn(function()
			while os.clock() - start < S.Cloud.Time do
				task.wait(0.4)
				for _, p in Survivors.list() do
					local _, r = Survivors.standing(p)
					local off = r and (r.Position - to)
					if off and (off * Vector3.new(1, 0, 1)).Magnitude < S.Cloud.Radius and off.Y < 6 and off.Y > -1.5 then
						sedate(p, false)
					end
				end
			end
		end)
	end

	local function volley(target: BasePart)
		ctx.face(root, target.Position)
		ctx.act("Slash", 1.0)
		ctx.fire({ kind = "HeadDoctor.Wind", boss = model, at = ctx.now() + S.Release })
		task.delay(S.Release, function()
			if hum.Health <= 0 or not root.Parent or not target.Parent then
				return
			end
			local hand = model:FindFirstChild("RightHand")
			local prod = model:FindFirstChild("Prod") -- (Map 3's Containment Chief: the arc balls leave his prod's tip)
			local mark = prod and prod:FindFirstChild("ProdTip") or hand and hand:FindFirstChild("SyringeThrow") -- (his own model's marker at the syringe tip)
			local from = mark and mark:IsA("Attachment") and mark.WorldPosition + root.CFrame.LookVector * 0.5
				or (hand and hand.Position or root.Position + Vector3.new(0, 3, 0)) + root.CFrame.LookVector * 1.5
			local dist = (target.Position - from).Magnitude
			local time = math.max(dist / S.Speed, 0.3)
			local lead = target.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * time * S.LeadShare
			local aim = target.Position + (lead.Magnitude > 7 and lead.Unit * 7 or lead)
			local count = ctx.enraged() and S.EnragedCount or S.Count
			local params = ctx.worldParams(model)
			for i = 1, count do
				local turn = math.rad((i - (count + 1) / 2) * S.Fan)
				local off = CFrame.Angles(0, turn, 0) * ((aim - from) * Vector3.new(1, 0, 1))
				local a = math.random() * math.pi * 2
				local spot = from + off + Vector3.new(0, aim.Y - from.Y, 0)
					+ Vector3.new(math.cos(a), 0, math.sin(a)) * S.Miss * math.random()
				local floor = workspace:Raycast(spot + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), params)
				local to = floor and floor.Position or spot - Vector3.new(0, 2.5, 0)
				local d = (to - from).Magnitude
				local t = math.max(d / S.Speed, 0.3) * (0.94 + 0.12 * math.random())
				task.delay((i - 1) * 0.05, function()
					ctx.fire({ kind = "HeadDoctor.Syringe", boss = model, from = from, to = to, time = t, lob = math.clamp(d * S.Lob, 1.2, 9),
						cloud = S.Cloud.Radius, linger = S.Cloud.Time })
					task.delay(t, land, to)
				end)
			end
		end)
	end

	local function call()
		local count = math.min(ctx.enraged() and N.EnragedCount or N.Count, N.MaxAlive - self.nurseCount())
		local spots = ring(ctx, count, N.Radius)
		if #spots == 0 then
			return
		end
		ctx.act("Summon", 2.0)
		ctx.fire({ kind = "HeadDoctor.Bell", boss = model, spots = spots, at = ctx.now() + N.Release })
		task.delay(N.Release, function()
			if hum.Health <= 0 or not root.Parent or not ctx.opts.summon then
				return
			end
			ctx.fire({ kind = "HeadDoctor.Nurses", boss = model, spots = spots, rise = N.Rise })
			local kind = ZombieTypes[N.Kind] and N.Kind or N.Fallback
			local base = root.Position
			for _, at in spots do
				local face = CFrame.lookAt(at, at + (at - base) * Vector3.new(1, 0, 1))
				local z = ctx.opts.summon(kind, face, { Rise = N.Rise, Depth = N.Depth })
				if z then
					nurses[z] = true
					z:SetAttribute("BossNurse", true)
					-- real Nurses (Config/Zombies Nurse, Zombie/Kinds) heal the horde themselves (never a boss: our
					-- tether below is his heal); only a fallback walker carries our heal aura
					z:SetAttribute("HealAura", kind ~= N.Kind or nil)
					local zh = z:FindFirstChildOfClass("Humanoid")
					zh.Died:Once(function()
						nurses[z] = nil
					end)
					z.Destroying:Once(function()
						nurses[z] = nil
					end)
				end
			end
		end)
	end

	function self.nurseCount(): number
		local n = 0
		for _ in nurses do
			n += 1
		end
		return n
	end

	-- the nurses' work, twice a second: the doctor mended by every nurse in reach, the aura nurses mend the horde
	function self.tick(t: number)
		if t - lastHeal < 0.5 then
			return
		end
		lastHeal = t
		local H = N.Heal
		for z in nurses do
			local zh = z:FindFirstChildOfClass("Humanoid")
			local zr = z:FindFirstChild("HumanoidRootPart")
			if not zh or zh.Health <= 0 or not zr then
				continue
			end
			local near = (zr.Position - root.Position).Magnitude < H.Range and hum.Health > 0
			z:SetAttribute("Healing", near or nil)
			if near then
				hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * H.Boss * 0.5)
			end
			if z:GetAttribute("HealAura") then
				for _, other in workspace.Zombies:GetChildren() do
					local oh = other ~= z and other ~= model and other:FindFirstChildOfClass("Humanoid")
					local orr = oh and other:FindFirstChild("HumanoidRootPart")
					if orr and oh.Health > 0 and oh.Health < oh.MaxHealth and (orr.Position - zr.Position).Magnitude < H.Aura then
						oh.Health = math.min(oh.MaxHealth, oh.Health + oh.MaxHealth * H.Zombie * 0.5)
					end
				end
			end
		end
	end

	function self.pick(t: number, _player, target: BasePart, dist: number): boolean
		if t - lastCall >= (ctx.enraged() and N.EnragedEvery or N.Every) and self.nurseCount() < N.MaxAlive then
			lastCall = t
			lastVolley = math.max(lastVolley, t - S.Every + 2.5)
			call()
			return true
		end
		if t - lastVolley >= (ctx.enraged() and S.EnragedEvery or S.Every) and dist >= S.Min and dist <= S.Max
			and not ZombieUtil.blocked(root.Position + Vector3.new(0, 3, 0), target.Position) then
			lastVolley = t
			ctx.holdSlam(2)
			volley(target)
			return true
		end
		return false
	end

	function self.died()
		for p in doses do
			if p.Parent then
				p:SetAttribute("SedateDose", nil)
				if p:GetAttribute("StunTint") == "Sedate" then
					p:SetAttribute("StunTint", nil) -- (a later stun from anything else must not read as a dose)
				end
			end
		end
	end

	return self
end

return HeadDoctor
