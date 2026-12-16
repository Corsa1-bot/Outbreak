-- The Behemoth, boss of every 5th round: roars in, breaks through a window, chases, smashes whoever is in
-- reach, and every few seconds leaps onto someone close and slams the floor (damage + concussion). Enrages at
-- low health. His animation is Modules/BossPose: the server holds the same pose so hits land on what players see.
-- Model attrs for clients: Boss (tier), Title, Anim + AnimAt (server time it started), Running, Rage, Duck.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Boss)
local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)
local Rig = require(script.Parent.Rig)
local Brain = require(script.Parent.Brain)
local Services = script.Parent.Parent.Services
local Survivors = require(Services.Survivors)
local Gas = require(Services.Gas)
local Windows = require(Services.Windows)

local TICK = 0.1
local flat = Brain.flat

local Boss = {}

local function now()
	return workspace:GetServerTimeNow()
end

local function fire(data)
	Remotes.get("Boss"):FireAllClients(data)
end

local function play(model: Model, anim: string)
	if model:GetAttribute("DeadAt") and anim ~= "Death" then
		return -- dead: no late ability / loop write takes him off the fall (BossPose.driver plays Death from DeadAt anyway)
	end
	model:SetAttribute("Anim", anim)
	model:SetAttribute("AnimAt", now())
end

-- solid = only parts that block movement; false also counts trim/soffits he'd visibly clip through
local function worldParams(model: Model, solid: boolean?): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { model, workspace.Zombies }
	for _, name in { "Gibs", "Drops", "ClientFX" } do
		table.insert(ignore, workspace:FindFirstChild(name))
	end
	for _, p in Survivors.list() do
		table.insert(ignore, p.Character)
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = solid ~= false
	return params
end

-- Everyone standing within radius takes damage, down to 30% at the edge.
local function hurtAround(pos: Vector3, radius: number, damage: number)
	for _, p in Survivors.list() do
		local _, root = Survivors.standing(p)
		if root then
			local d = (root.Position - pos).Magnitude
			if d < radius and not ZombieUtil.blocked(pos, root.Position) then
				Survivors.hurt(p, damage * math.max(0.3, 1 - d / radius), pos, nil, "boss")
			end
		end
	end
end

local LIGHT = { Behemoth = Color3.fromRGB(255, 96, 40), Boulder = Color3.fromRGB(255, 110, 40), Bloat = Color3.fromRGB(150, 235, 70),
	Abom = Color3.fromRGB(180, 90, 255) }

local function setup(model: Model, tier: number, players: number, cfg, kind: string)
	local glow = cfg.Light or LIGHT[kind] or LIGHT.Behemoth
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local h = cfg.Health
	local hp = math.floor(h.Base * h.Grow ^ (tier - 1) * (1 + h.PerPlayer * (players - 1)) * (cfg.HealthMult or 1))
	hum.MaxHealth, hum.Health = hp, hp
	hum.WalkSpeed = cfg.Speed.Walk
	model:SetAttribute("MaxHealth", hp)
	model:SetAttribute("Boss", tier)
	model:SetAttribute("BossKind", kind)
	model:SetAttribute("Title", cfg.Titles[math.min(tier, #cfg.Titles)])
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = d == root and "BossRoot" or d.Name == "Blocker" and "ZombieBlock" or "Ghost"
			if d.Name:sub(1, 8) == "WeakSpot" then
				d.CanQuery = true -- the growth is its own hit box (x WeakMult)
			elseif d.Name:match("Eye$") and kind == "Behemoth" then
				d.Color = Color3.fromRGB(255, 110, 50)
			end
		elseif d:IsA("PointLight") then
			d.Color = glow
			d.Range = 9
		end
	end
	root.CanCollide = true
	-- warm glow out of the open ribcage
	local chest = model:FindFirstChild("UpperTorso")
	if chest then
		local core = Instance.new("PointLight")
		core.Name = "CoreLight"
		core.Color = glow
		core.Range = 14
		core.Brightness = kind == "Behemoth" and 1.6 or 0.6
		core.Parent = chest
	end
end

-- The other kinds wear Blender meshes on the Behemoth's rig (ReplicatedStorage.BossMeshes.<Kind>, from Build/Remodel):
-- every piece was modelled in root space with the rig at rest, so it goes on at root * its offset, welded to its body part.
-- Names drive hit zones (Zombie/Damage): a piece's glow on the chest becomes "Core" (counts as a headshot), the rest
-- take their body part's name.
local KEEP = { HumanoidRootPart = true, Blocker = true, Head = true, UpperTorso = true, LowerTorso = true }
for _, side in { "Left", "Right" } do
	for _, part in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do
		KEEP[side .. part] = true
	end
end
local function dress(model: Model, kind: string): boolean
	local meshes = ReplicatedStorage:FindFirstChild("BossMeshes")
	meshes = meshes and meshes:FindFirstChild(kind)
	if not meshes then
		return false
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not KEEP[d.Name] then
			d:Destroy()
		elseif d:IsA("Decal") or d:IsA("PointLight") then
			d:Destroy()
		end
	end
	for _, piece in meshes:GetChildren() do
		local partName = piece.Name:match("^Boss%a+_(%a+)$")
		local body = partName and model:FindFirstChild(partName)
		if body then
			local pivot = piece:GetPivot()
			for _, mp in piece:GetChildren() do
				if mp:IsA("BasePart") then
					local c = mp:Clone()
					c.CFrame = root.CFrame * pivot:ToObjectSpace(mp.CFrame)
					c.Anchored, c.CanCollide, c.CanTouch, c.Massless, c.CanQuery = false, false, false, true, true
					c.CastShadow = c.Size.Magnitude > 2
					local glow = c.Material == Enum.Material.Neon
					c.Name = glow and partName == "UpperTorso" and "Core" or partName
					local weld = Instance.new("WeldConstraint")
					weld.Part0, weld.Part1 = body, c
					weld.Parent = c
					c.Parent = body
				end
			end
		end
	end
	return true
end

-- Where a slam would land on `target` (led: where it is running to), or nil if he can't see/reach it in one leap.
local function slamSpot(model: Model, root: BasePart, target: BasePart, height: number)
	local params = worldParams(model)
	local lead = target.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * (Config.Slam.Lead or 0)
	lead = lead.Magnitude > 9 and lead.Unit * 9 or lead
	if lead.Magnitude > 1 and workspace:Raycast(target.Position, lead, params) then
		lead = Vector3.zero
	end
	local floor = workspace:Raycast(target.Position + lead, Vector3.new(0, -16, 0), params)
	if not floor then
		return nil
	end
	local landing = floor.Position
	local chest = Vector3.new(0, 3, 0)
	local from = root.Position - Vector3.new(0, root.Position.Y - landing.Y, 0) + chest
	if workspace:Raycast(from, landing + chest - from, params) then
		return nil -- a wall in the way
	end
	-- arc height: as high as the ceiling allows
	local mid = (root.Position + landing) / 2
	local up = workspace:Raycast(Vector3.new(mid.X, landing.Y + 1, mid.Z), Vector3.new(0, 40, 0), worldParams(model, false))
	local room = up and up.Distance + 1 - height or 8
	return landing, math.clamp(room, 1.2, 8)
end

-- One arc, on the server clock. Clients draw the root on the same curve every frame from the BossLeap* attrs
-- (World/ZombieSmooth): the anchored root's replicated CFrames arrive in steps, so leaps, hops and window breaches juddered.
local function leap(root: BasePart, to: Vector3, apex: number, time: number)
	local model = root.Parent
	local from = root.Position
	local dir = (to - from) * Vector3.new(1, 0, 1)
	local look = dir.Magnitude > 0.1 and dir.Unit or root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	root.Anchored = true
	local start = workspace:GetServerTimeNow()
	if model then
		model:SetAttribute("BossLeapFrom", from)
		model:SetAttribute("BossLeapTo", to)
		model:SetAttribute("BossLeapLook", look)
		model:SetAttribute("BossLeapApex", apex)
		model:SetAttribute("BossLeapTime", time)
		model:SetAttribute("BossLeapAt", start)
	end
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	while root.Parent and not (hum and hum.Health <= 0) do
		local a = math.min(1, (workspace:GetServerTimeNow() - start) / time)
		local pos = from:Lerp(to, a) + Vector3.new(0, 4 * apex * a * (1 - a), 0)
		root.CFrame = CFrame.lookAt(pos, pos + look)
		if a >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	-- killed mid-leap: he stays anchored for the death (Boss.spawn settles him on the floor). Letting go here dropped a
	-- dead body into physics, the boss "glitching when ragdolling" (user 2026-12-04).
	if not (hum and hum.Health <= 0) then
		root.Anchored = false
	end
	if model then
		model:SetAttribute("BossLeapAt", nil)
	end
end

local function face(root: BasePart, pos: Vector3)
	local look = (pos - root.Position) * Vector3.new(1, 0, 1)
	if look.Magnitude > 0.1 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
	end
end

-- Wedged: hop 4-10 studs along the path (or toward the goal) onto open floor he can see from above. True if he went.
local function hop(model: Model, root: BasePart, move, goal: Vector3, standHeight: number): boolean
	local params = worldParams(model)
	local aimAt = goal
	if move.way and move.way[math.min(move.index + 1, #move.way)] then
		aimAt = move.way[math.min(move.index + 1, #move.way)].Position
	end
	local dir = (aimAt - root.Position) * Vector3.new(1, 0, 1)
	if dir.Magnitude < 0.5 then
		dir = (goal - root.Position) * Vector3.new(1, 0, 1)
		if dir.Magnitude < 0.5 then
			return false
		end
	end
	dir = dir.Unit
	for _, k in { 9, 7, 5, 4 } do
		for _, turn in { 0, 30, -30, 60, -60 } do
			local d = CFrame.Angles(0, math.rad(turn), 0) * dir
			local over = root.Position + Vector3.new(0, 6, 0)
			if not workspace:Raycast(over, d * k, params) then
				local floor = workspace:Raycast(over + d * k, Vector3.new(0, -20, 0), params)
				if floor and floor.Normal.Y > 0.7 and math.abs(floor.Position.Y - (root.Position.Y - standHeight)) < 6 then
					play(model, "Breach")
					task.wait(0.2)
					leap(root, floor.Position + Vector3.new(0, standHeight, 0), math.clamp(k * 0.4, 2, 3.5), 0.55)
					fire({ kind = "Smash", pos = floor.Position, power = 0.45 })
					move.reset()
					return true
				end
			end
		end
	end
	return false
end

-- Rip every plank off a window and squeeze through it.
local function breach(model: Model, root: BasePart, w, standHeight: number)
	face(root, root.Position + w.outside.LookVector)
	Windows.tearing(w)
	play(model, "Smash")
	task.wait(0.85)
	while Windows.tear(w) do
	end
	fire({ kind = "Smash", pos = w.outside.Position + w.outside.LookVector * 2, power = 0.6 })
	task.wait(0.8)
	w.climbing, w.climbStarted = true, os.clock()
	play(model, "Breach")
	local inside = w.inside.Position + w.inside.LookVector * 3
	local floor = workspace:Raycast(inside + Vector3.new(0, 3, 0), Vector3.new(0, -15, 0), worldParams(model))
	local ground = floor and floor.Position or inside - Vector3.new(0, 2.5, 0)
	leap(root, ground + Vector3.new(0, standHeight, 0), 0.8, 1.1)
	w.climbing = false
	fire({ kind = "Smash", pos = ground, power = 0.5 })
end

-- closest distance between segments a0-a1 and b0-b1
local function segDist(a0: Vector3, a1: Vector3, b0: Vector3, b1: Vector3): number
	local d1, d2, r = a1 - a0, b1 - b0, a0 - b0
	local a, e, f = d1:Dot(d1), d2:Dot(d2), d2:Dot(r)
	local sP, tP
	if a < 1e-6 and e < 1e-6 then
		return r.Magnitude
	elseif a < 1e-6 then
		sP, tP = 0, math.clamp(f / e, 0, 1)
	else
		local c = d1:Dot(r)
		if e < 1e-6 then
			sP, tP = math.clamp(-c / a, 0, 1), 0
		else
			local b = d1:Dot(d2)
			local den = a * e - b * b
			sP = den > 1e-6 and math.clamp((b * f - c * e) / den, 0, 1) or 0
			tP = (b * sP + f) / e
			if tP < 0 then
				sP, tP = math.clamp(-c / a, 0, 1), 0
			elseif tP > 1 then
				sP, tP = math.clamp((b - c) / a, 0, 1), 1
			end
		end
	end
	return ((a0 + d1 * sP) - (b0 + d2 * tP)).Magnitude
end

local function stagger(p: Player, S)
	p:SetAttribute("StunPower", S.Power or 0.5)
	p:SetAttribute("StunTint", nil)
	p:SetAttribute("StunnedMult", S.DamageMult)
	p:SetAttribute("StunnedSlow", S.Slow)
	p:SetAttribute("StunnedUntil", workspace:GetServerTimeNow() + S.Time)
end

local function run(model: Model, w, opts)
	local Config = opts.cfg -- the kind's merged numbers (Config/Boss.kind)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local tier = opts.tier
	local hit = 1 + 0.25 * (tier - 1)
	local standHeight = hum.HipHeight + root.Size.Y / 2
	local tall = model:GetExtentsSize().Y
	-- the path agent fits his one colliding box (BossRoot): as wide, and as tall as its top stands over the floor, so a
	-- path never leads under something that box catches; the shared door-sized agent is the fallback. solo: the walkers
	-- crowding round him never push him off his line
	local move = Brain.mover(hum, root, 2, {
		agent = { AgentRadius = math.max(root.Size.X, root.Size.Z) / 2 + 0.3, AgentHeight = math.max(5, hum.HipHeight + root.Size.Y + 0.3) },
		solo = true,
		-- heavier than a walker's 9 / 720: a turn-round takes him ~0.6 s (the server root turned up
		-- to 1400 deg/s on a direction change, measured 2026-12-11)
		turn = 5.5,
		maxTurn = 300,
		slowest = 0.25,
	})
	hum.MaxSlopeAngle = 60
	local state = opts.march and "March" or w and "Approach" or "Chase"
	local busyUntil, lastSmash, lastSlam, flinchAt, lastDuck = 0, 0, os.clock(), 0, 0
	local flinchHp = hum.Health
	local lastSide = 0
	local enraged = false
	local lastCharge = os.clock() - 3 -- the first charge comes early
	local lastSpit = os.clock() - 1
	local lastSummon = os.clock() - (Config.Summon and Config.Summon.Every or 0) + 4 -- the first raise comes early
	local lastHowl = os.clock() - 3
	local raised = {} -- its standing skeletons: they fall apart when it dies
	hum.Died:Once(function()
		for z in raised do
			local zh = z:FindFirstChildOfClass("Humanoid")
			if zh and zh.Health > 0 then
				task.delay(0.3 + math.random() * 0.8, function()
					zh.Health = 0
				end)
			end
		end
	end)
	local prey, preyUntil = nil, 0
	local orbit, orbitFlip = math.random() < 0.5 and 1 or -1, 0
	local orbitNow, ringIn = 0, 0 -- the prowl offset glides between sides and in/out of the ring (no jumps of the goal)
	local lastPos, lastMoved = root.Position, os.clock()

	local function act(anim: string, length: number)
		move.stop()
		play(model, anim)
		busyUntil = os.clock() + length
	end

	-- THE SWEEP (Map 2 rounds 10-20 + the Swell and the Hollow, each its own clip, user 2026-12-14: no slam / jump, "an arm sweep across with the free arm to hit
	-- the player, with a leg movement as it happens"). Hits come from the arm itself: every frame of BossPose.SweepWindow
	-- the free arm's segment (shoulder -> the far end of forearm or hand, Pose.sweepArm on the Transforms this server is
	-- showing) is swept from last frame's to this one in sub-steps against each player's body line (feet -> head); a
	-- player hugging him (Close, under the arm) is hit when the arm's bearing passes theirs. Never through a wall.
	-- rush = a spot to dash to along the floor during the gather (the Patient's pounce, no hop).
	local kindName = model:GetAttribute("BossKind")
	local motors = {}
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") then
			motors[m.Name] = m
		end
	end
	local armSizes
	do
		local n = Pose.sweepSide(kindName) < 0 and "Left" or "Right"
		local up, lo, hd = model:FindFirstChild(n .. "UpperArm"), model:FindFirstChild(n .. "LowerArm"), model:FindFirstChild(n .. "Hand")
		if up and lo and hd then
			armSizes = { upper = up.Size, lower = lo.Size, hand = hd.Size }
		end
	end
	-- each boss's own sweep (Pose.sweepInfo: clip, length, live window; user 2026-12-14 "customise it to fit them")
	local sweepInfo = Pose.sweepInfo(kindName)
	local function sweep(target: BasePart, rush: Vector3?)
		local S = Config.Sweep
		face(root, rush or target.Position)
		act("Sweep", sweepInfo.len)
		local at = model:GetAttribute("AnimAt")
		fire({ kind = "SweepWarn", boss = model, side = Pose.sweepSide(kindName), at = at })
		if rush then
			task.delay(S.RushAt or 0.15, function()
				if hum.Health > 0 and root.Parent and model:GetAttribute("AnimAt") == at then
					leap(root, rush + Vector3.new(0, standHeight, 0), 0, S.RushTime or 0.45)
					move.reset()
					lastPos, lastMoved = root.Position, os.clock()
				end
			end)
		end
		if not armSizes then
			return
		end
		task.spawn(function()
			local struck, prev = {}, nil
			local damage = (S.Damage or Config.Smash.Damage) * hit
			local close = (S.Close or 4.5) * (model:GetScale())
			local w0, w1 = sweepInfo.w0, sweepInfo.w1
			while hum.Health > 0 and model.Parent and model:GetAttribute("AnimAt") == at do
				local t = now() - at
				if t > w1 then
					break
				end
				if t >= w0 then
					local up, lo, hd = Pose.sweepArm(motors, kindName)
					if up and lo and hd then
						local from, tip, thick = Pose.sweepSegment(up, lo, hd, armSizes)
						local rcf = root.CFrame
						from, tip = rcf * from, rcf * tip
						if prev then
							local yaw0 = math.atan2(-(prev[2] - prev[1]).X, -(prev[2] - prev[1]).Z)
							local yaw1 = math.atan2(-(tip - from).X, -(tip - from).Z)
							for _, p in Survivors.list() do
								local _, r = Survivors.standing(p)
								if r and not struck[p] then
									local feet, head = r.Position - Vector3.new(0, 2.7, 0), r.Position + Vector3.new(0, 2.3, 0)
									local touched = false
									for k = 0, 4 do
										local u = k / 4
										if segDist(prev[1]:Lerp(from, u), prev[2]:Lerp(tip, u), feet, head) < thick + 1.1 then
											touched = true
											break
										end
									end
									local off = (r.Position - root.Position) * Vector3.new(1, 0, 1)
									if not touched and off.Magnitude < close and math.abs(r.Position.Y - root.Position.Y) < 6 then
										-- under the arm: hit when its bearing sweeps past yours
										local b = math.atan2(-off.X, -off.Z)
										local d0 = (yaw0 - b + math.pi) % (2 * math.pi) - math.pi
										local d1 = (yaw1 - b + math.pi) % (2 * math.pi) - math.pi
										touched = (d0 <= 0) ~= (d1 <= 0) and math.abs(d0 - d1) < math.pi
									end
									if touched and not ZombieUtil.blocked(root.Position + Vector3.new(0, 2, 0), r.Position) then
										struck[p] = true
										Survivors.hurt(p, damage, tip, nil, "boss")
										if S.Stagger then
											stagger(p, S.Stagger)
										end
										fire({ kind = "SweepHit", boss = model, pos = r.Position, dir = (tip - from) * Vector3.new(1, 0, 1), player = p })
									end
								end
							end
						end
						prev = { from, tip }
					end
				end
				RunService.Heartbeat:Wait()
			end
		end)
	end

	-- Map 2 bosses bring their own abilities (Zombie/Bosses/<Module>): ext.tick(t) every loop, ext.target(t) may pick who
	-- he hunts, ext.pick(t, player, target, dist) may start an ability (true = it did), ext.speed() scales his chase.
	-- ctx is everything they may use from in here.
	local ext
	if Config.Module then
		local modules = script.Parent:FindFirstChild("Bosses")
		local mod = modules and modules:FindFirstChild(Config.Module)
		if mod then
			ext = require(mod).new({
				model = model, root = root, hum = hum, cfg = Config, tier = tier, hit = hit, standHeight = standHeight, tall = tall,
				opts = opts, move = move, act = act, play = play, fire = fire, face = face, leap = leap, now = now, sweep = sweep,
				calm = function(after: number)
					Boss.calm(model, after)
				end,
				worldParams = worldParams, hurtAround = hurtAround, slamSpot = slamSpot,
				busy = function(): boolean
					return os.clock() < busyUntil
				end,
				enraged = function(): boolean
					return enraged
				end,
				enrage = function()
					enraged = true
					model:SetAttribute("Rage", true)
				end,
				-- something it did moved him (a ram, a pounce): the stall clock and his path start over
				moved = function()
					move.reset()
					lastPos, lastMoved = root.Position, os.clock()
				end,
				-- the shared slam cadence (an ability can push the next slam back)
				holdSlam = function(s: number)
					lastSlam = math.max(lastSlam, os.clock() - (enraged and Config.Slam.EnragedEvery or Config.Slam.Every) + s)
				end,
			})
			hum.Died:Once(function()
				if ext.died then
					ext.died()
				end
			end)
		end
	end

	-- ENRAGING: from the moment his health crosses a mark (EnrageAt, or a Warden phase Mark) his damage taken is cut
	-- (Zombie/Damage, Config Enraging) until the roar that follows it ends (Boss.calm, called after it; 10 s at most)
	local passed = {}
	hum.HealthChanged:Connect(function(h)
		if h <= 0 then
			model:SetAttribute("Enraging", nil)
			return
		end
		local marks = Config.Marks or { Config.EnrageAt }
		for i, mark in marks do
			if mark > 0 and not passed[i] and h <= hum.MaxHealth * mark then
				passed[i] = true
				model:SetAttribute("Enraging", true)
				local at = os.clock()
				model:SetAttribute("EnragingAt", at)
				task.delay(10, function()
					if model:GetAttribute("EnragingAt") == at then
						model:SetAttribute("Enraging", nil)
					end
				end)
			end
		end
	end)

	-- Stalled (under 1 stud in STALL s while he means to walk): user 2026-12-02 "bosses get stuck a lot". Each step a bit
	-- sooner than a player notices: at 1 s a fresh path and a slide off sideways, at 1.6 s a short hop along the path
	-- over whatever holds him (again every 0.8 s while it fails, sliding the other way between), from a spawn at 6 s.
	-- True when it did something.
	local function unwedge(t: number, goal: Vector3): boolean
		local still = t - lastMoved
		if still > 6 and opts.relocate then
			model:SetAttribute("Relocs", (model:GetAttribute("Relocs") or 0) + 1) -- (Studio numbers: dawn-studio-test "Boss spawns")
			model:SetAttribute("RelocWhy", "stalled")
			local cf, window = opts.relocate()
			root.CFrame = cf
			root.AssemblyLinearVelocity = Vector3.zero
			w, state = window, window and "Approach" or "Chase"
			move.reset()
			lastPos, lastMoved = root.Position, t
			return true
		end
		if still > 1.6 and t - lastSide > 0.8 then
			lastSide = t
			if hop(model, root, move, goal, standHeight) then
				lastPos, lastMoved = root.Position, os.clock()
			else
				move.unstick()
			end
			return true
		end
		if still > 1 and t - lastSide > 0.8 then
			lastSide = t
			move.unstick()
			return true
		end
		return false
	end

	-- a straight run down a telegraphed lane; hurts everyone he runs through once, a wall at the end dazes him
	local function charge(target: BasePart)
		local c = Config.Charge
		move.stop()
		face(root, target.Position)
		local dir = (target.Position - root.Position) * Vector3.new(1, 0, 1)
		dir = dir.Unit
		play(model, "Charge")
		fire({ kind = "ChargeWarn", boss = model, from = root.Position - Vector3.new(0, standHeight, 0), dir = dir, length = c.Speed * c.Time, width = c.Width, time = c.WindUp })
		local start = os.clock()
		while os.clock() - start < c.WindUp and hum.Health > 0 do
			if os.clock() - start < c.WindUp * 0.5 then -- follows you for the first half, then he is committed
				face(root, target.Position)
				dir = root.CFrame.LookVector * Vector3.new(1, 0, 1)
			end
			RunService.Heartbeat:Wait()
		end
		if hum.Health <= 0 then
			return
		end
		play(model, "Move")
		model:SetAttribute("Running", true)
		model:SetAttribute("Charging", true)
		hum.WalkSpeed = c.Speed
		local struck, rammed = {}, false
		start = os.clock()
		while hum.Health > 0 and root.Parent do
			local t = os.clock() - start
			if t > c.Time then
				break
			end
			local dt = RunService.Heartbeat:Wait()
			local want = (target.Position - root.Position) * Vector3.new(1, 0, 1)
			if target.Parent and want.Magnitude > 6 and want.Unit:Dot(dir) > 0.5 then
				local cross = dir:Cross(want.Unit).Y
				dir = CFrame.Angles(0, math.clamp(cross, -1, 1) * math.rad(c.Turn) * dt, 0) * dir
			end
			hum:Move(dir)
			for _, p in Survivors.list() do
				local _, r = Survivors.standing(p)
				local off = r and r.Position - root.Position
				if off and not struck[p] and math.abs(off.Y) < Config.Smash.ReachUp and (off * Vector3.new(1, 0, 1)).Magnitude < c.Width and off:Dot(dir) > -1.5 then
					struck[p] = true
					Survivors.hurt(p, c.Damage * hit, root.Position, nil, "boss")
					if c.Stagger then
						-- run down: stunned (crawling pace, blurred, ears ringing) and takes extra damage until it wears off
						p:SetAttribute("StunPower", nil)
						p:SetAttribute("StunTint", nil)
						p:SetAttribute("StunnedMult", c.Stagger.DamageMult)
						p:SetAttribute("StunnedSlow", c.Stagger.Slow)
						p:SetAttribute("StunnedUntil", workspace:GetServerTimeNow() + c.Stagger.Time)
					end
				end
			end
			local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
			if t > 0.3 and (speed < c.Speed * 0.3 or workspace:Raycast(root.Position, dir * 4.5, worldParams(model))) then
				rammed = true
				break
			end
			if want.Magnitude > 10 and want.Unit:Dot(dir) < -0.2 then
				break -- past you: turn round
			end
		end
		hum:Move(Vector3.zero)
		model:SetAttribute("Charging", nil)
		if hum.Health <= 0 then
			return
		end
		local front = root.Position + dir * 4 - Vector3.new(0, standHeight - 0.2, 0)
		fire({ kind = "Smash", pos = front, power = rammed and 1 or 0.5 })
		if rammed then
			act("Stun", c.Stun)
		end
		move.reset()
		lastPos, lastMoved = root.Position, os.clock()
	end

	-- acid: rears back, lobs a glob where you are heading; a hit melts you for a few seconds, the splash leaves a burning puddle
	local function spit(target: BasePart)
		local S = Config.Spit
		face(root, target.Position)
		act("Spit", Pose.Length.Spit)
		task.delay(S.Release, function()
			if hum.Health <= 0 or not root.Parent then
				return
			end
			local head = model:FindFirstChild("Head")
			local from = (head and head.Position or root.Position + Vector3.new(0, 4, 0)) + root.CFrame.LookVector * 2
			local dist = (target.Position - from).Magnitude
			local time = math.max(dist / S.Speed, 0.25)
			-- not a sniper (user 2026-11-26: "super accurate, impossible"): half-hearted lead, then a miss that grows with range,
			-- so a player who keeps moving usually only catches the edge of the puddle
			local lead = target.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * time * (S.LeadShare or 0.6)
			local aim = target.Position + (lead.Magnitude > 6 and lead.Unit * 6 or lead)
			local miss = S.Miss or 0
			if miss > 0 then
				local a = math.random() * math.pi * 2
				local r = miss * (0.35 + 0.65 * math.sqrt(math.random())) * math.clamp(dist / 30, 0.6, 1.4)
				aim += Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			end
			local floor = workspace:Raycast(aim + Vector3.new(0, 3, 0), Vector3.new(0, -12, 0), worldParams(model))
			local to = floor and floor.Position or aim - Vector3.new(0, 2.5, 0)
			local P = S.Puddle
			fire({ kind = "Spit", from = from, to = to, time = time, lob = math.clamp(dist * S.Lob, 2, 14), color = S.Color, radius = P.Radius, puddle = P.Time })
			task.wait(time)
			for _, p in Survivors.list() do
				local _, r = Survivors.standing(p)
				local off = r and (r.Position - to)
				if off and (off * Vector3.new(1, 0, 1)).Magnitude < S.Splash and math.abs(off.Y) < 6 and not ZombieUtil.blocked(to + Vector3.new(0, 1, 0), r.Position) then
					Survivors.hurt(p, S.Damage * hit, to, nil, "boss")
					Boss.melt(p, S.Melt, S.Color)
				end
			end
			-- the puddle burns whoever stands in it
			local start = os.clock()
			while os.clock() - start < P.Time do
				task.wait(0.5)
				for _, p in Survivors.list() do
					local _, r = Survivors.standing(p)
					local off = r and (r.Position - to)
					if off and (off * Vector3.new(1, 0, 1)).Magnitude < P.Radius and off.Y < 6 and off.Y > -1 then
						Survivors.hurt(p, P.Dps * 0.5, r.Position, nil, "boss") -- (a boss attack: Bulwark counts it)
						p:SetAttribute("Melting", workspace:GetServerTimeNow() + 0.7)
						p:SetAttribute("MeltColor", S.Color)
					end
				end
			end
		end)
	end

	-- necromancer (Hollow): rears up and drives its scythes into the ground; a ring of skeletons claws up round it
	local function summon(count: number)
		local S = Config.Summon
		local params = worldParams(model)
		local base = root.Position - Vector3.new(0, standHeight, 0)
		local spots, turn = {}, math.random() * math.pi * 2
		for i = 1, count * 3 do
			if #spots >= count then
				break
			end
			-- first pass evenly round the circle, retries between them (a wall can block some directions)
			local k = (i - 1) % count + ((i - 1) // count) / 3
			local a = turn + (k / count) * math.pi * 2 + (math.random() - 0.5) * 0.3
			local r = S.Radius[1] + math.random() * (S.Radius[2] - S.Radius[1])
			local flat = Vector3.new(math.cos(a), 0, math.sin(a)) * r
			local chest = base + Vector3.new(0, 3, 0)
			if not workspace:Raycast(chest, flat, params) then
				local floor = workspace:Raycast(chest + flat, Vector3.new(0, -8, 0), params)
				local apart = true
				for _, o in spots do
					apart = apart and (o - (floor and floor.Position or o)).Magnitude > 3.5
				end
				-- room for a body: a block dropped from head height lands on this floor, not on a prop (a cart hid one).
				-- (an overlap test hits the floor mesh's own bounding box)
				local drop = floor and workspace:Blockcast(CFrame.new(floor.Position + Vector3.new(0, 5, 0)), Vector3.new(2.2, 0.4, 2.2), Vector3.new(0, -5.2, 0), params)
				local room = floor and (not drop or drop.Position.Y <= floor.Position.Y + 0.4)
				if floor and floor.Normal.Y > 0.7 and apart and room then
					table.insert(spots, floor.Position)
				end
			end
		end
		if #spots == 0 then
			return
		end
		-- (review 2026-11-26: against a wall the scythes went through it) face the most open way unless the way he faces is
		-- open, and step off any wall closer than 3.5 studs
		local chest = root.Position
		local best, bestD, push = nil, -1, Vector3.zero
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local hit = workspace:Raycast(chest, dir * 10, params)
			local d = hit and (hit.Position - chest).Magnitude or 10
			if d > bestD then
				best, bestD = dir, d
			end
			if d < 3.5 then
				push -= dir * (3.5 - d)
			end
		end
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		local ahead = look.Magnitude > 0.1 and workspace:Raycast(chest, look.Unit * 10, params)
		local facing = (look.Magnitude > 0.1 and not (ahead and (ahead.Position - chest).Magnitude < 7)) and look.Unit or best
		if push.Magnitude > 3 then
			push = push.Unit * 3
		end
		if push.Magnitude > 0.05 and workspace:Raycast(chest, push + push.Unit * 1.5, params) then
			push = Vector3.zero
		end
		local at = chest + push
		root.CFrame = CFrame.lookAt(at, at + facing)
		act("Summon", Pose.Length.Summon)
		fire({ kind = "SummonWarn", boss = model, spots = spots, at = now() + S.Release })
		task.delay(S.Release, function()
			if hum.Health <= 0 or not root.Parent or not opts.summon then
				return
			end
			fire({ kind = "Summon", boss = model, spots = spots, rise = S.Rise })
			for _, at in spots do
				local face = CFrame.lookAt(at, at + (at - base) * Vector3.new(1, 0, 1))
				local z = opts.summon(S.Kind, face, S)
				if z then
					raised[z] = true
					z.Destroying:Once(function()
						raised[z] = nil
					end)
					local zh = z:FindFirstChildOfClass("Humanoid")
					zh.Died:Once(function()
						raised[z] = nil
					end)
				end
			end
		end)
	end

	-- the roar: breath drawn in, then a blast. Whoever it reaches (in range, in sight) is hurt, slowed and stunned
	local function howl()
		local H = Config.Howl
		local hold = H.Hold or 0
		local lead = H.Lead or 0 -- extra seconds of drawn-in breath before the blast (BossPose stretches the rear-back)
		model:SetAttribute("HowlHold", hold) -- (BossPose holds the scream pose this long)
		model:SetAttribute("HowlLead", lead)
		act("Howl", Pose.Length.Howl + hold + lead)
		fire({ kind = "HowlWarn", boss = model, at = now() + H.Release + lead, lead = lead })
		task.delay(H.Release + lead, function()
			if hum.Health <= 0 or not root.Parent then
				return
			end
			local head = model:FindFirstChild("Head")
			local mouth = head and head.Position or root.Position + Vector3.new(0, 4, 0)
			fire({ kind = "Howl", boss = model, pos = mouth, radius = H.Range, hold = hold })
			if hold > 0 then
				-- held: she stays where she is, turning toward her target only by TurnRate deg/s, and the scream keeps
				-- catching whoever is still in Range (stun only; the damage was the blast)
				task.spawn(function()
					local t0, lastPulse = os.clock(), os.clock()
					while os.clock() - t0 < hold and hum.Health > 0 and root.Parent do
						local dt = task.wait(0.05)
						local _, target = Brain.nearest(root.Position)
						if target then
							local want = (target.Position - root.Position) * Vector3.new(1, 0, 1)
							local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
							if want.Magnitude > 0.5 and look.Magnitude > 0.1 then
								local a = math.atan2(-want.X, -want.Z) - math.atan2(-look.X, -look.Z)
								a = (a + math.pi) % (2 * math.pi) - math.pi
								local step = math.clamp(a, -math.rad(H.TurnRate or 8) * dt, math.rad(H.TurnRate or 8) * dt)
								root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, step, 0) * root.CFrame.Rotation
							end
						end
						root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
						if os.clock() - lastPulse >= (H.Pulse or 1) then
							lastPulse = os.clock()
							local h2 = model:FindFirstChild("Head")
							local m2 = h2 and h2.Position or mouth
							fire({ kind = "HowlPulse", boss = model, pos = m2, radius = H.Range })
							for _, p in Survivors.list() do
								local _, r = Survivors.standing(p)
								local d = r and (r.Position - m2).Magnitude
								if d and d < H.Range and not ZombieUtil.blocked(m2, r.Position) then
									p:SetAttribute("StunnedMult", 1)
									p:SetAttribute("StunnedSlow", H.Slow)
									p:SetAttribute("StunPower", H.StunPower * 0.7)
									p:SetAttribute("StunTint", "Cold")
									p:SetAttribute("StunnedUntil", math.max(p:GetAttribute("StunnedUntil") or 0, workspace:GetServerTimeNow() + 1.4))
									p:SetAttribute("HowlHit", workspace:GetServerTimeNow())
								end
							end
						end
					end
				end)
			end
			for _, p in Survivors.list() do
				local _, r = Survivors.standing(p)
				local d = r and (r.Position - mouth).Magnitude
				if d and d < H.Range and not ZombieUtil.blocked(mouth, r.Position) then
					Survivors.hurt(p, H.Damage * hit * (1 - 0.5 * d / H.Range), mouth, nil, "boss")
					-- the stun lands a beat after the blast so the roar itself is seen; softer and colder than a run-down
					task.delay(H.StunDelay or 0.25, function()
						p:SetAttribute("StunnedMult", 1)
						p:SetAttribute("StunnedSlow", H.Slow)
						p:SetAttribute("StunPower", H.StunPower)
						p:SetAttribute("StunTint", "Cold")
						p:SetAttribute("StunnedUntil", workspace:GetServerTimeNow() + H.Time)
						p:SetAttribute("HowlHit", workspace:GetServerTimeNow())
					end)
				end
			end
		end)
	end

	local function standing(): number
		local n = 0
		for _ in raised do
			n += 1
		end
		return n
	end

	-- the entrance: roar, nobody can hurt him until it's done
	model:SetAttribute("Invulnerable", true)
	act("Roar", Config.Roar)
	fire({ kind = "Intro", boss = model, tier = tier })
	task.wait(Config.Roar)
	model:SetAttribute("Invulnerable", nil)

	while model.Parent and hum.Health > 0 do
		local t = os.clock()
		if t - lastDuck > 0.3 then
			-- duck under low ceilings (the pose bends knees and back)
			lastDuck = t
			local up = workspace:Raycast(root.Position, Vector3.new(0, 14, 0), worldParams(model, false))
			local clear = up and up.Position.Y - (root.Position.Y - standHeight) or 99
			model:SetAttribute("Duck", math.floor(math.clamp((tall + 0.4 - clear) / 2.5, 0, 1) * 10) / 10)
			-- arms over the head need ~4 more studs: under a lower roof the overhead poses keep them down (BossPose)
			model:SetAttribute("Roof", math.floor(math.clamp((tall + 4 - clear) / 4, 0, 1) * 10) / 10)
		end
		if workspace:GetAttribute("Frozen") then -- admin FREEZE ROUND (Services/Freeze): stands where he is
			move.stop()
			lastMoved = t
			busyUntil += task.wait(TICK) -- an action under way keeps its remaining time
			continue
		end
		if t < busyUntil then
			-- standing through an attack is not being stuck: without this, every spit / howl / summon / flinch / roar /
			-- stun ended with the stall clock already past 1-1.6 s, so he slid off sideways or hopped the moment it
			-- finished (measured 2026-12-11: the Bloat slid 90 deg off course for 0.7 s after a spit) = the "random
			-- movements" (user 2026-12-11)
			lastPos, lastMoved = root.Position, t
			task.wait(TICK)
			continue
		end
		if model:GetAttribute("Anim") ~= "Move" then
			play(model, "Move")
		end

		if ext and ext.tick then
			ext.tick(t)
		end
		if workspace:GetAttribute("DevAI") then -- Studio: the mover's state on the model (dawn-studio-test)
			model:SetAttribute("AI", move.debug())
		end
		local player, target, dist = Brain.nearest(root.Position)
		-- he sticks with one victim for a few seconds (no twitching between two players)
		local _, preyRoot = nil, nil
		if prey and t < preyUntil and prey.Parent then
			_, preyRoot = Survivors.standing(prey)
		end
		local chosen = ext and ext.target and { ext.target(t) }
		if chosen and chosen[2] then
			player, target, dist = chosen[1], chosen[2], chosen[3]
			prey, preyUntil = player, t + Config.Commit
		elseif preyRoot and flat(preyRoot.Position, root.Position) < dist * 1.8 + 6 then
			player, target, dist = prey, preyRoot, flat(preyRoot.Position, root.Position)
		else
			prey, preyUntil = player, t + Config.Commit
		end
		local weak = model:GetAttribute("LastHit") == "Weak"
		model:SetAttribute("LastHit", nil)
		-- a Vault Cell tier III Tesla Core arc jolts him (Services/ElementPerks3): a hit reaction like a weak-spot hit
		local jolt = model:GetAttribute("Jolt") == true
		model:SetAttribute("Jolt", nil)
		if (root.Position - lastPos).Magnitude > 1 then
			lastPos, lastMoved = root.Position, t
		end

		if model:GetAttribute("Unstick") and opts.relocate then
			-- the round watchdog saw no progress for a long while (or he fell out of the map)
			model:SetAttribute("Unstick", nil)
			model:SetAttribute("Relocs", (model:GetAttribute("Relocs") or 0) + 1)
			model:SetAttribute("RelocWhy", "watchdog")
			local cf, window = opts.relocate()
			root.CFrame = cf
			root.AssemblyLinearVelocity = Vector3.zero
			w, state = window, window and "Approach" or "Chase"
			move.reset()
			lastPos, lastMoved = root.Position, t
		elseif not enraged and hum.Health <= hum.MaxHealth * Config.EnrageAt then
			enraged = true
			model:SetAttribute("Rage", true)
			fire({ kind = "Enrage", boss = model })
			act("Roar", Config.Roar)
			Boss.calm(model, Config.Roar)
		elseif flinchHp - hum.Health >= hum.MaxHealth * Config.HitReactEvery or ((weak or jolt) and t - flinchAt > Config.WeakFlinch) then
			flinchHp, flinchAt = hum.Health, t
			act("Hit", Pose.Length.Hit)
		elseif state == "March" then
			-- out of the trees, straight to the road
			hum.WalkSpeed = Config.Speed.Run
			model:SetAttribute("Running", true)
			move.go(opts.march)
			if flat(root.Position, opts.march) < 3 or t - lastMoved > 4 then
				-- over the fence, landing on the road
				move.stop()
				face(root, opts.landing)
				play(model, "Breach")
				task.wait(0.25)
				local floor = workspace:Raycast(opts.landing + Vector3.new(0, 6, 0), Vector3.new(0, -20, 0), worldParams(model))
				local ground = floor and floor.Position or opts.landing
				leap(root, ground + Vector3.new(0, standHeight, 0), 7, 1)
				fire({ kind = "Smash", pos = ground, power = 0.9 })
				state = "Chase"
				lastPos, lastMoved = root.Position, os.clock()
			end
		elseif state == "Approach" then
			move.go(w.outside.Position)
			local near = flat(root.Position, w.outside.Position)
			if near < 4 or (near < 8 and t - lastMoved > 1.6) or t - lastMoved > 6 then
				move.stop()
				breach(model, root, w, standHeight)
				state = "Chase"
				lastPos, lastMoved = root.Position, os.clock()
			elseif t - lastMoved < 6 then
				unwedge(t, w.outside.Position)
			end
		elseif not target then
			lastMoved = t
			move.stop()
		elseif ext and ext.pick and ext.pick(t, player, target, dist) then
			lastPos, lastMoved = root.Position, os.clock()
		elseif Config.Charge.On and dist >= Config.Charge.Min and dist <= Config.Charge.Max and t - lastCharge >= (enraged and Config.Charge.EnragedEvery or Config.Charge.Every)
			and math.abs(target.Position.Y - root.Position.Y) < 5 and Brain.clear(root.Position, target.Position + Vector3.new(0, root.Position.Y - target.Position.Y, 0), standHeight, 1.8) then
			lastCharge = t
			lastSlam = math.max(lastSlam, t - 2)
			charge(target)
		elseif Config.Summon and Config.Summon.On and t - lastSummon >= (enraged and Config.Summon.EnragedEvery or Config.Summon.Every)
			and standing() < Config.Summon.MaxAlive then
			lastSummon = t
			lastHowl = math.max(lastHowl, t - Config.Howl.Every + 3)
			summon(math.min(enraged and Config.Summon.EnragedCount or Config.Summon.Count, Config.Summon.MaxAlive - standing()))
		elseif Config.Howl and Config.Howl.On and dist <= Config.Howl.Max and t - lastHowl >= (enraged and Config.Howl.EnragedEvery or Config.Howl.Every)
			and not ZombieUtil.blocked(root.Position + Vector3.new(0, 3, 0), target.Position) then
			lastHowl = t
			lastSlam = math.max(lastSlam, t - 2)
			howl()
		elseif Config.Spit and Config.Spit.On and dist >= Config.Spit.Min and dist <= Config.Spit.Max
			and t - lastSpit >= (enraged and Config.Spit.EnragedEvery or Config.Spit.Every)
			and not ZombieUtil.blocked(root.Position + Vector3.new(0, 3, 0), target.Position) then
			lastSpit = t
			lastSlam = math.max(lastSlam, t - 2)
			spit(target)
		elseif Config.Slam.On ~= false and dist <= Config.Slam.Trigger and dist >= Config.Slam.MinRange
			and t - lastSlam >= (enraged and Config.Slam.EnragedEvery or Config.Slam.Every) then
			local landing, apex = slamSpot(model, root, target, tall)
			lastSlam = landing and t or t - 2 -- no clear leap: try again shortly
			if landing then
				local s = Config.Slam
				face(root, landing)
				act("Slam", Pose.Length.Slam)
				fire({ kind = "SlamWarn", pos = landing, radius = s.Radius, at = now() + s.Crouch + s.Air })
				task.wait(s.Crouch)
				if hum.Health > 0 then
					leap(root, landing + Vector3.new(0, standHeight, 0), apex, s.Air)
					fire({ kind = "Slam", boss = model, pos = landing, radius = s.Radius, concuss = s.ConcussRadius, time = s.ConcussTime, power = 1 })
					hurtAround(landing, s.Radius, s.Damage * hit)
				end
				move.reset() -- the old path is behind him now
				lastPos, lastMoved = root.Position, os.clock()
			end
		elseif Config.Sweep.On and dist <= Config.Sweep.Range and t - lastSmash >= Config.Sweep.Cooldown / (enraged and 1.3 or 1) then
			lastSmash, lastMoved = t, t
			-- a lunger (the Hollow, Sweep.Lunge) slides in along the floor first, never past ~4.5 studs short of you and
			-- never through a wall (slamSpot's line check), landing on the clip's foot plant
			local lunge
			local L = Config.Sweep.Lunge
			if L and dist > 6 then
				local landing = slamSpot(model, root, target, tall)
				local flat = landing and (landing - root.Position) * Vector3.new(1, 0, 1)
				local go = flat and math.min(L, flat.Magnitude - 4.5) or 0
				if go >= 1.5 then
					local p = Vector3.new(root.Position.X, landing.Y, root.Position.Z) + flat.Unit * go
					local f = workspace:Raycast(p + Vector3.new(0, 3, 0), Vector3.new(0, -10, 0), worldParams(model))
					lunge = f and f.Position or nil
				end
			end
			sweep(target, lunge)
		elseif not Config.Sweep.On and dist <= Config.Smash.Range and t - lastSmash >= Config.Smash.Cooldown / (enraged and 1.4 or 1) then
			lastSmash, lastMoved = t, t
			face(root, target.Position)
			act(Config.Smash.Anim or "Smash", Config.Smash.Length)
			task.delay(Config.Smash.WindUp, function()
				if hum.Health <= 0 or not root.Parent then
					return
				end
				local fwd = root.CFrame.LookVector
				local impact = root.Position + fwd * 5 - Vector3.new(0, standHeight - 0.2, 0)
				for _, p in Survivors.list() do
					local _, r = Survivors.standing(p)
					local off = r and (r.Position - root.Position) * Vector3.new(1, 0, 1)
					if off and off.Magnitude <= Config.Smash.Range and math.abs(r.Position.Y - root.Position.Y) < Config.Smash.ReachUp and (off.Magnitude < 3 or fwd:Dot(off.Unit) > Config.Smash.Cone)
						and not ZombieUtil.blocked(root.Position + Vector3.new(0, 2, 0), r.Position) then -- never through a wall
						Survivors.hurt(p, Config.Smash.Damage * hit, root.Position, nil, "boss")
					end
				end
				fire({ kind = "Smash", boss = model, pos = impact, power = 1 })
			end)
		else
			local speed = (dist > Config.RunFrom or enraged) and Config.Speed.Run or Config.Speed.Walk
			-- THE LULLABY's gas slows a boss (Services/Sedate: DrowsyUntil / Drowsy)
			local drowsy = (model:GetAttribute("DrowsyUntil") or 0) > workspace:GetServerTimeNow() and (model:GetAttribute("Drowsy") or 1) or 1
			hum.WalkSpeed = speed * (enraged and Config.EnrageSpeed or 1) * (ext and ext.speed and ext.speed() or 1) * drowsy
			model:SetAttribute("Running", speed == Config.Speed.Run)
			local goal = target.Position
			local ring = Config.Circle
			-- prowling: curves in from a side, swapping sides every few seconds. The offset glides (it used to jump 6
			-- studs to the other side every ~1.8 s and on every step in or out of the ring: a sharp turn each time)
			local inRing = dist > ring.From and dist < ring.To and Brain.clear(root.Position, Vector3.new(goal.X, root.Position.Y, goal.Z), standHeight, 1.8)
			if t > orbitFlip then
				orbit, orbitFlip = -orbit, t + ring.Flip * (1.4 + math.random() * 1.2)
			end
			local glide = 1 - math.exp(-TICK * 1.6)
			orbitNow += (orbit - orbitNow) * glide
			ringIn += ((inRing and 1 or 0) - ringIn) * glide
			if ringIn > 0.02 then
				local to = (goal - root.Position) * Vector3.new(1, 0, 1)
				if to.Magnitude > 0.5 then
					to = to.Unit
					goal += Vector3.new(-to.Z, 0, to.X) * orbitNow * ringIn * ring.Offset
				end
			end
			move.go(goal)
			if dist <= (Config.Sweep.On and Config.Sweep.Range or Config.Smash.Range) * 1.5 then
				lastMoved = t -- in reach, waiting on the smash cooldown: not stuck
			else
				unwedge(t, target.Position)
			end
		end
		task.wait(TICK)
	end
end

-- Acid melt on a player: Dps for Time seconds (a new hit extends it, never stacks). Melting / MeltColor attrs for the client.
local melting = {}
function Boss.melt(player: Player, melt, color: string?)
	local untilAt = os.clock() + melt.Time
	player:SetAttribute("Melting", workspace:GetServerTimeNow() + melt.Time)
	player:SetAttribute("MeltColor", color)
	if melting[player] then
		melting[player] = math.max(melting[player], untilAt)
		return
	end
	melting[player] = untilAt
	task.spawn(function()
		while melting[player] and os.clock() < melting[player] and player.Parent do
			task.wait(0.5)
			local _, r = Survivors.standing(player)
			if r then
				Survivors.hurt(player, melt.Dps * 0.5, r.Position, nil, "boss")
			end
		end
		melting[player] = nil
	end)
end

-- the roar after a crossed mark is over in `after` s: his damage taken goes back to normal (attr Enraging)
function Boss.calm(model: Model, after: number)
	local at = model:GetAttribute("EnragingAt")
	task.delay(after, function()
		if model:GetAttribute("EnragingAt") == at then
			model:SetAttribute("Enraging", nil)
		end
	end)
end

-- ServerStorage.Signals.BossDefeated (made once, found again after a reload): (kind, deathCFrame, round) on every boss death
function Boss.defeated(): BindableEvent
	local storage = game:GetService("ServerStorage")
	local signals = storage:FindFirstChild("Signals")
	if not signals then
		signals = Instance.new("Folder")
		signals.Name = "Signals"
		signals.Parent = storage
	end
	local event = signals:FindFirstChild("BossDefeated")
	if not event then
		event = Instance.new("BindableEvent")
		event.Name = "BossDefeated"
		event.Parent = signals
	end
	return event
end

-- opts = { tier, players, at: CFrame?, window?, relocate, onDead(model) }. Returns the model.
function Boss.spawn(opts)
	local kind = opts.kind or "Behemoth"
	opts.cfg = Config.kind(kind)
	-- the Claude Design model (ModelKit3: Boss<Kind>, its own proportions) when it is there, else the Behemoth rig dressed
	-- Map 2 kinds: ModelKey = their own model once the boss-models agent has built it, else they stand in as Stand
	local models = ReplicatedStorage:FindFirstChild("Models")
	local zombies = models and models:FindFirstChild("Zombies")
	local key = opts.cfg.ModelKey
	local look = (key and zombies and zombies:FindFirstChild(key)) and key or nil
	local stand = look and kind or (opts.cfg.Stand or kind)
	local own = not look and stand ~= "Behemoth" and zombies and zombies:FindFirstChild("Boss" .. stand)
	local model = Rig.make(look or (own and "Boss" .. stand) or "Boss")
	model.Name = "Boss"
	if look then
		-- (their own model is designed at its size: Scale is the stand-in's; ModelScale tunes the real one)
		if opts.cfg.ModelScale and opts.cfg.ModelScale ~= 1 then
			model:ScaleTo(opts.cfg.ModelScale)
		end
	elseif stand ~= "Behemoth" and not own then
		if dress(model, stand) and opts.cfg.Scale and opts.cfg.Scale ~= 1 then
			model:ScaleTo(opts.cfg.Scale)
		end
	elseif opts.cfg.Stand and opts.cfg.Scale and opts.cfg.Scale ~= 1 then -- a Map 2 stand-in (own model or the Behemoth)
		model:ScaleTo(opts.cfg.Scale)
	end
	model:SetAttribute("ModelKey", look or ("stand:" .. stand))
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	setup(model, opts.tier, opts.players, opts.cfg, kind)
	model:PivotTo(opts.at(hum.HipHeight + root.Size.Y / 2, model))
	play(model, "Move")
	model.Parent = workspace.Zombies
	root:SetNetworkOwner(nil)
	local driver = Pose.driver(model)
	local conn = RunService.PreSimulation:Connect(driver)
	-- the warden-key agent's contract: Level1 attr BossAlive = the kind while he lives
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	if level then
		level:SetAttribute("BossAlive", kind)
	end

	hum.Died:Once(function()
		-- (user 2026-12-04: "bosses sometimes glitch when ragdolling, just make them ragdoll and have no collision") the
		-- death is the posed fall (BossPose Death) on an anchored root, with nothing on the body colliding or touching any
		-- more, so players, zombies and props can't shove or fling it; a boss killed in the air or over a ledge settles
		-- onto the floor under him first.
		root.Anchored = true
		root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		-- the fall's clock: both drivers (here + every client) play Death from it whatever Anim says after
		model:SetAttribute("DeadAt", now())
		model:SetAttribute("BossLeapAt", nil)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide, d.CanTouch, d.CanQuery = false, false, false -- (shots pass the corpse too)
				d.CollisionGroup = "Ghost"
			end
		end
		local stand = hum.HipHeight + root.Size.Y / 2
		local floor = workspace:Raycast(root.Position + Vector3.new(0, 1, 0), Vector3.new(0, -60, 0), worldParams(model))
		if floor then
			local drop = root.Position.Y - (floor.Position.Y + stand)
			if math.abs(drop) > 0.3 then
				local goal = root.CFrame - Vector3.new(0, drop, 0)
				game:GetService("TweenService"):Create(root, TweenInfo.new(math.clamp(math.abs(drop) / 40, 0.12, 0.5), Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = goal }):Play()
			end
		end
		play(model, "Death")
		fire({ kind = "Dead", boss = model, pos = root.Position })
		-- ServerStorage.Signals.BossDefeated:Fire(kind, deathCFrame, round) (the warden-key agent: key parts, Sub-Level B)
		if level and level:GetAttribute("BossAlive") == kind then
			level:SetAttribute("BossAlive", nil)
		end
		Boss.defeated():Fire(kind, root.CFrame, workspace:GetAttribute("Round") or 0)
		if opts.cfg.DeathCloud then
			Gas.cloud(root.Position - Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0), opts.cfg.DeathCloud, opts.cfg.Spit and opts.cfg.Spit.Color)
		end
		task.delay(2.2, function()
			fire({ kind = "Fall", pos = root.Position + root.CFrame.LookVector * 4 - Vector3.new(0, hum.HipHeight, 0) })
		end)
		task.delay(Pose.Length.Death, opts.onDead, model)
		task.delay(14, function()
			conn:Disconnect()
			model:Destroy()
		end)
	end)
	model.Destroying:Once(function()
		conn:Disconnect()
	end)
	task.spawn(run, model, opts.window, opts)
	return model
end

return Boss
