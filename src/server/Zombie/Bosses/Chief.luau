-- THE CONTAINMENT CHIEF (Map 3 round 10; design assets/design/Map3/BOSS_ABILITIES.md, numbers Config/BossLab). He
-- CONTAINS you, on top of the shared sweep:
--   CONTAINMENT CELL: his left hand flings 3 pylons round one player; the field charges on the floor, then SEALS (player-
--     only walls between the pylons): a tick inside every Tick s, a PURGE at the end. Step out before it seals, or shoot
--     ONE pylon (Hits) and the whole cell drops.
--   DECON FOAM: the prod levelled like a nozzle, the lane follows his aim then locks; the stream lays a foam strip that
--     SETS after Wet s: anyone in it is encased (hit + legs stuck); the set foam stands as a ridge (players only) for a while.
--   DECOMPRESSION: when someone hugs him, the air pack's valves scream and blow everyone round him away.
--   P2 RUPTURE (Marks[1]): the left tank bursts (attr Ruptured): faster cells, a V of foam, sooner blasts.
-- Clients: Boss/Chief ("Chief.*" events). Dev: workspace DevBossAbility = "Chief:Cell|Foam|Vent|Rupture".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Survivors = require(script.Parent.Parent.Parent.Services.Survivors)
local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)
local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)
local LabKit = require(script.Parent.LabKit)

local Chief = {}
local log = LabKit.logger("Chief")
local flat, flatUnit = LabKit.flat, LabKit.flatUnit

function Chief.new(ctx)
	local model, root, hum, cfg = ctx.model, ctx.root, ctx.hum, ctx.cfg
	local C, F, V, R = cfg.Cell, cfg.Foam, cfg.Vent, cfg.Rupture
	local self = {}
	local phase = 1
	model:SetAttribute("Phase", 1)
	local clock = os.clock()
	local lastCell = clock - C.Every + C.First
	local lastFoam = clock - F.Every + F.First
	local lastVent = clock - V.Every + V.First
	local hug, lastTick = 0, clock
	local cells = {} -- id -> { pylons, walls }
	local ridges = {} -- part -> true
	local nextId = 0

	local function alive(): boolean
		return hum.Health > 0 and model.Parent ~= nil and root.Parent ~= nil
	end
	local function base(): Vector3
		return root.Position - Vector3.new(0, ctx.standHeight, 0)
	end
	local function params(): RaycastParams
		return ctx.worldParams(model)
	end
	-- hold the other abilities off for a beat after one (never two tells on top of each other)
	local function spaced(t: number, s: number)
		lastCell = math.max(lastCell, t - (phase == 2 and C.EveryP2 or C.Every) + s)
		lastFoam = math.max(lastFoam, t - (phase == 2 and F.EveryP2 or F.Every) + s)
		lastVent = math.max(lastVent, t - (phase == 2 and V.EveryP2 or V.Every) + s)
	end

	-- ============================================================ CONTAINMENT CELL
	-- 3 floor spots round `centre` on its floor: each along its own bearing up to Radius, pulled in short of a wall
	local function pylonSpots(centre: Vector3, floorY: number): { Vector3 }?
		local p = params()
		local turn = math.random() * math.pi * 2
		local spots = {}
		for i = 1, 3 do
			local a = turn + (i - 1) * math.pi * 2 / 3
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			local o = Vector3.new(centre.X, floorY + 2.5, centre.Z)
			local r = C.Radius
			local wall = workspace:Raycast(o, d * (r + 1.2), p)
			if wall then
				r = wall.Distance - 1.2
			end
			local found
			while r >= 2.2 do
				local f = LabKit.floor(p, o + d * r - Vector3.new(0, 2.5, 0), 3, 5)
				if f and math.abs(f.Y - floorY) < 3 then
					found = f
					break
				end
				r -= 0.8
			end
			if not found then
				return nil
			end
			table.insert(spots, found)
		end
		return spots
	end

	local function dropCell(id: number, why: string, by: Player?)
		local c = cells[id]
		if not c then
			return
		end
		cells[id] = nil
		for _, w in c.walls do
			w:Destroy()
		end
		ctx.fire({ kind = "Chief.CellDrop", boss = model, id = id, why = why, by = by, broken = c.brokenAt })
		task.delay(0.6, function()
			for _, m in c.pylons do
				m:Destroy()
			end
		end)
		log("cell %d dropped (%s)", id, why)
	end

	local function cell(target: BasePart)
		nextId += 1
		local id = nextId
		local hand = model:FindFirstChild("LeftHand")
		ctx.face(root, target.Position)
		ctx.act("ChiefDeploy", Pose.Length.ChiefDeploy)
		ctx.fire({ kind = "Chief.CellWind", boss = model, at = ctx.now() + C.Throw })
		task.wait(C.Throw)
		if not alive() or not target.Parent then
			return
		end
		local feet = LabKit.feet(target)
		local f = LabKit.floor(params(), feet, 2, 20) -- (a jumping player still gets the cell round the floor under them)
		local spots = f and pylonSpots(feet, f.Y)
		if not spots then
			log("cell %d: no room round the target", id)
			return
		end
		local from = hand and hand.Position or root.Position + Vector3.new(0, 3, 0)
		local charge = phase == 2 and C.ChargeP2 or C.Charge
		local land = ctx.now() + C.Fly
		local seal = land + charge
		ctx.fire({ kind = "Chief.Cell", boss = model, id = id, from = from, spots = spots, land = land, seal = seal, hold = C.Hold,
			height = C.Height })
		local c = { pylons = {}, walls = {}, spots = spots }
		cells[id] = c
		task.delay(C.Fly, function()
			if cells[id] ~= c then
				return
			end
			for i, s in spots do
				c.pylons[i] = LabKit.shootable("ChiefPylon", Vector3.new(1.6, 3.4, 1.6), CFrame.new(s + Vector3.new(0, 1.7, 0)), C.Hits,
					function(_, player)
						if cells[id] == c then
							c.brokenAt = i
							dropCell(id, "pylon " .. i .. " shot", player)
						end
					end)
				c.pylons[i]:SetAttribute("CellId", id)
				c.pylons[i]:SetAttribute("Pylon", i)
			end
		end)
		task.delay(C.Fly + charge, function()
			if cells[id] ~= c or not alive() then
				if cells[id] == c then
					dropCell(id, "boss down")
				end
				return
			end
			-- SEAL: the walls between the pylons (players only), from the lowest floor up Height over the highest
			local lo, hi = math.huge, -math.huge
			for _, s in spots do
				lo, hi = math.min(lo, s.Y), math.max(hi, s.Y)
			end
			for i = 1, 3 do
				local a, b = spots[i], spots[i % 3 + 1]
				local mid = (a + b) / 2
				local len = flat(b - a).Magnitude
				local h = hi - lo + C.Height
				local cf = CFrame.lookAt(Vector3.new(mid.X, lo + h / 2, mid.Z), Vector3.new(b.X, lo + h / 2, b.Z))
				table.insert(c.walls, LabKit.playerWall("ChiefCellWall", Vector3.new(0.8, h, len + 0.6), cf))
			end
			-- who is caught (feet inside the triangle, on its floor); one standing ON a wall line is nudged inward
			local inside = {}
			for _, s in LabKit.players() do
				if s.feet.Y > lo - 2 and s.feet.Y < hi + 4 and LabKit.inTriangle(s.feet, spots[1], spots[2], spots[3]) then
					table.insert(inside, s.p)
				end
			end
			c.sealed = true
			ctx.fire({ kind = "Chief.CellSeal", boss = model, id = id, inside = inside, at = ctx.now() })
			log("cell %d SEALED: %d inside", id, #inside)
			local t0 = os.clock()
			local nextTick = t0 + C.Tick
			while cells[id] == c and alive() and os.clock() - t0 < C.Hold do
				if os.clock() >= nextTick then
					nextTick += C.Tick
					for _, s in LabKit.players() do
						if s.feet.Y > lo - 2 and s.feet.Y < hi + 6 and LabKit.inTriangle(s.feet, spots[1], spots[2], spots[3]) then
							Survivors.hurt(s.p, C.TickDamage * ctx.hit, s.feet, nil, "boss")
						end
					end
					ctx.fire({ kind = "Chief.CellTick", boss = model, id = id })
				end
				RunService.Heartbeat:Wait()
			end
			if cells[id] ~= c then
				return -- broken out (dropCell ran)
			end
			if not alive() then
				dropCell(id, "boss down")
				return
			end
			-- PURGE
			local hit = {}
			for _, s in LabKit.players() do
				if s.feet.Y > lo - 2 and s.feet.Y < hi + 6 and LabKit.inTriangle(s.feet, spots[1], spots[2], spots[3]) then
					Survivors.hurt(s.p, C.Purge * ctx.hit, s.feet, nil, "boss")
					table.insert(hit, s.p)
					log("PURGE HIT %s", s.p.Name)
				end
			end
			ctx.fire({ kind = "Chief.CellPurge", boss = model, id = id, hit = hit })
			task.wait(0.35)
			dropCell(id, "purged")
		end)
	end

	-- ============================================================ DECON FOAM
	-- the lane's floor points every Step studs from `from` along dir: stops at a wall (knee + chest rays), a ledge (no
	-- floor within 3.5 of the last point) or Length
	local STEP = 2
	local function lanePoints(from: Vector3, dir: Vector3): { Vector3 }
		local p = params()
		local pts = {}
		local last = from
		local wallAt = F.Length
		for _, y in { 1.2, 3.2 } do
			local hit = workspace:Raycast(from + Vector3.new(0, y, 0), dir * F.Length, p)
			if hit then
				wallAt = math.min(wallAt, hit.Distance - 1)
			end
		end
		local d = 0
		while d <= wallAt do
			local f = LabKit.floor(p, Vector3.new(from.X, last.Y, from.Z) + dir * d, 3.5, 3.5)
			if not f or math.abs(f.Y - last.Y) > 2.6 then
				break
			end
			table.insert(pts, f)
			last = f
			d += STEP
		end
		return pts
	end

	local function foam(target: BasePart)
		ctx.face(root, target.Position)
		local len = F.Aim + F.Spray + F.Wet + 0.4
		ctx.act("ChiefSpray", math.max(len, Pose.Length.ChiefSpray))
		ctx.fire({ kind = "Chief.FoamAim", boss = model, at = ctx.now() + F.Aim, lanes = phase == 2 and 2 or 1, spread = F.SpreadP2 })
		local t0 = os.clock()
		while os.clock() - t0 < F.Aim and alive() do
			if target.Parent then
				-- he tracks you while he levels the prod (turning at most ~200 deg/s, so a sidestep at the end still beats it)
				local want = flatUnit(target.Position - root.Position)
				local look = flatUnit(root.CFrame.LookVector)
				if want and look then
					local ang = math.atan2(look:Cross(want).Y, look:Dot(want))
					local step = math.clamp(ang, -math.rad(200) * 0.05, math.rad(200) * 0.05)
					root.CFrame = CFrame.lookAt(root.Position, root.Position + CFrame.Angles(0, step, 0) * look)
				end
			end
			task.wait(0.05)
		end
		if not alive() then
			return
		end
		local dir0 = flatUnit(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		local dirs = phase == 2 and { CFrame.Angles(0, math.rad(F.SpreadP2 / 2), 0) * dir0, CFrame.Angles(0, -math.rad(F.SpreadP2 / 2), 0) * dir0 }
			or { dir0 }
		local start = ctx.now()
		local lanes = {}
		for _, dir in dirs do
			local from = base() + dir * 2.5
			local pts = lanePoints(from, dir)
			if #pts >= 2 then
				table.insert(lanes, { pts = pts, dir = dir })
			end
		end
		if #lanes == 0 then
			log("foam: no lane")
			return
		end
		local tip = model:FindFirstChild("ProdTip", true)
		ctx.fire({ kind = "Chief.Foam", boss = model, lanes = lanes, at = start, spray = F.Spray, wet = F.Wet, ridge = F.Ridge,
			width = F.Width, height = F.RidgeHeight, from = tip and tip:IsA("Attachment") and tip.WorldPosition or nil })
		-- each point is coated at start + Spray x its share of the lane and SETS Wet s later
		local caught = {}
		for _, lane in lanes do
			local n = #lane.pts
			for k = 1, n do
				local setAt = (k - 1) / math.max(1, n - 1) * F.Spray + F.Wet
				task.delay(setAt, function()
					if not model.Parent then
						return
					end
					local a = lane.pts[k]
					local b = lane.pts[math.min(n, k + 1)]
					local stuck = false
					for _, s in LabKit.players() do
						if math.abs(s.feet.Y - a.Y) < 3 and LabKit.segFlat(s.feet, a, b) < F.Width / 2 then
							stuck = true
							if not caught[s.p] then
								caught[s.p] = true
								Survivors.hurt(s.p, F.Damage * ctx.hit, a, nil, "boss")
								LabKit.legs(s.p, F.Root, F.RootSlow)
								ctx.fire({ kind = "Chief.Encase", boss = model, player = s.p, pos = s.feet, time = F.Root })
								log("FOAM ENCASED %s", s.p.Name)
							end
						end
					end
					-- the ridge: one block per stretch, left open where someone is stuck (no wall through a body)
					if not stuck and k < n then
						local mid = (a + b) / 2
						local cf = CFrame.lookAt(mid + Vector3.new(0, F.RidgeHeight / 2, 0), b + Vector3.new(0, F.RidgeHeight / 2, 0))
						local part = LabKit.playerWall("ChiefFoamRidge", Vector3.new(F.Width * 0.7, F.RidgeHeight, (b - a).Magnitude + 0.3), cf)
						ridges[part] = true
						task.delay(F.Ridge, function()
							ridges[part] = nil
							part:Destroy()
						end)
					end
				end)
			end
		end
	end

	-- ============================================================ DECOMPRESSION
	local function vent()
		ctx.act("ChiefVent", Pose.Length.ChiefVent)
		ctx.fire({ kind = "Chief.VentWarn", boss = model, at = ctx.now() + V.WindUp, radius = V.Radius })
		task.wait(V.WindUp)
		if not alive() then
			return
		end
		local at = base()
		local hits = {}
		for _, s in LabKit.players() do
			local off = flat(s.feet - at)
			local d = off.Magnitude
			if d < V.Radius and math.abs(s.feet.Y - at.Y) < 7 and not ZombieUtil.blocked(at + Vector3.new(0, 2, 0), s.root.Position) then
				Survivors.hurt(s.p, (d < V.Close and V.DamageClose or V.Damage) * ctx.hit, at, nil, "boss")
				local away = d > 0.2 and off.Unit or flatUnit(s.root.Position - root.Position) or root.CFrame.LookVector
				local push = away * V.Push * (1 - 0.45 * d / V.Radius) + Vector3.new(0, V.Lift, 0)
				table.insert(hits, { player = s.p, push = push })
				log("VENT HIT %s at %.1f", s.p.Name, d)
			end
		end
		ctx.fire({ kind = "Chief.Vent", boss = model, pos = at, radius = V.Radius, hits = hits })
		hug = 0
	end

	-- ============================================================ P2 RUPTURE
	local function rupture()
		phase = 2
		model:SetAttribute("Phase", 2)
		model:SetAttribute("PhaseName", cfg.PhaseNames[2])
		model:SetAttribute("Ruptured", true)
		ctx.act("ChiefRupture", math.max(R.Stun, Pose.Length.ChiefRupture))
		ctx.calm(R.Stun)
		ctx.fire({ kind = "Chief.Rupture", boss = model, at = ctx.now() })
		log("RUPTURE")
		spaced(os.clock(), R.Stun + 1.5)
	end

	-- someone hugging him (the blast's trigger), measured every loop tick
	function self.tick(t: number)
		local dt = math.min(0.5, t - lastTick)
		lastTick = t
		local near = false
		local at = root.Position
		for _, s in LabKit.players() do
			if flat(s.root.Position - at).Magnitude < V.Near and math.abs(s.root.Position.Y - at.Y) < 6 then
				near = true
				break
			end
		end
		hug = near and hug + dt or math.max(0, hug - dt * 2)
	end

	local function level(target: BasePart): boolean
		return math.abs(target.Position.Y - root.Position.Y) < 6
			and not ZombieUtil.blocked(root.Position + Vector3.new(0, 2, 0), target.Position)
	end

	function self.pick(t: number, _player, target: BasePart, dist: number): boolean
		if phase == 1 and hum.Health <= hum.MaxHealth * cfg.Marks[1] then
			rupture()
			return true
		end
		local dev = LabKit.dev("Chief")
		if dev == "Rupture" and phase == 1 then
			rupture()
			return true
		elseif dev == "Cell" then
			lastCell = t
			cell(target)
			ctx.moved()
			return true
		elseif dev == "Foam" then
			lastFoam = t
			foam(target)
			ctx.moved()
			return true
		elseif dev == "Vent" then
			lastVent = t
			vent()
			ctx.moved()
			return true
		end
		if LabKit.quiet() then
			return true
		end
		local p2 = phase == 2
		if hug >= V.Hug and t - lastVent >= (p2 and V.EveryP2 or V.Every) then
			lastVent = t
			spaced(t, 2.5)
			vent()
			ctx.moved()
			return true
		end
		if next(cells) == nil and t - lastCell >= (p2 and C.EveryP2 or C.Every) and dist >= C.Min and dist <= C.Max and level(target) then
			lastCell = t
			spaced(t, 3)
			cell(target)
			ctx.moved()
			return true
		end
		if t - lastFoam >= (p2 and F.EveryP2 or F.Every) and dist >= F.Min and dist <= F.Max and level(target) then
			lastFoam = t
			spaced(t, 2.5)
			foam(target)
			ctx.moved()
			return true
		end
		return false
	end

	local function cleanup()
		for id in cells do
			dropCell(id, "boss gone")
		end
		for part in ridges do
			part:Destroy()
		end
		table.clear(ridges)
	end
	function self.died()
		cleanup()
	end
	model.Destroying:Once(cleanup)

	return self
end

return Chief
