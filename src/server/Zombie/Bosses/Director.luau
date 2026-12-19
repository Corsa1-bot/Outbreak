-- THE DIRECTOR (Map 3 round 20; design assets/design/Map3/BOSS_ABILITIES.md, numbers Config/BossLab). The BUILDING is
-- his weapon, on top of the shared sweep:
--   SENTRY LAMPS: his hand up, security lamps unfold from the ceiling over the players (Shootable models in BossProps,
--     attrs Spot / Lock / Target); each spot slides after its player at Track studs/s while the lamp sees them, a lock fills
--     while it is on them, then a burst. Keep moving, break the line, or shoot the lamp.
--   GRID OVERLOAD: the cable into the floor; 7-stud cells round him light in PATTERNS (checker, inverse, rings, cross),
--     each beat Warn s of glow then damage on every lit cell. Stand on the dark ones.
--   SECURITY PLAYBACK: a camera scan, then a ghost of each player replays their own path Delay s behind them, freezing
--     the floor where it walks. Keep moving, don't double back.
--   P2 OVERRIDE (Marks[1]): a PA klaxon, the lamps go cold: 3 lamps, ring + cross patterns.
--   P3 MELTDOWN (Marks[2]): he rips the reactor cables: model attr Phase = 3 (Services/Lab cuts the power + clamp 2):
--     the lamps die with the power, the grid and the playback speed up.
-- Clients: Boss/Director ("Director.*" events). Dev: workspace DevBossAbility = "Director:Sentry|Grid|Playback|P2|P3".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Survivors = require(script.Parent.Parent.Parent.Services.Survivors)
local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)
local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)
local LabKit = require(script.Parent.LabKit)

local Director = {}
local log = LabKit.logger("Director")
local flat, flatUnit = LabKit.flat, LabKit.flatUnit

-- which cells a pattern lights (i, j = cell steps from his cell along his right / forward)
local PATTERNS = {
	checker = function(i, j)
		return (i + j) % 2 == 0
	end,
	inverse = function(i, j)
		return (i + j) % 2 ~= 0
	end,
	rings = function(i, j)
		return math.max(math.abs(i), math.abs(j)) % 2 == 0
	end,
	ringsOut = function(i, j)
		return math.max(math.abs(i), math.abs(j)) % 2 == 1
	end,
	cross = function(i, j)
		return i == 0 or j == 0 or math.abs(i) == math.abs(j)
	end,
	stripes = function(i, _j)
		return i % 2 == 0
	end,
	stripesOff = function(i, _j)
		return i % 2 ~= 0
	end,
}
-- beat sequences per phase: each pair covers every cell once, so standing still is always hit
local SEQUENCES = {
	[1] = { { "checker", "inverse", "checker" }, { "inverse", "checker", "inverse" }, { "stripes", "stripesOff", "stripes" } },
	[2] = { { "rings", "ringsOut", "cross" }, { "checker", "inverse", "cross" }, { "stripes", "stripesOff", "rings" } },
	[3] = { { "rings", "ringsOut", "checker", "inverse" }, { "checker", "inverse", "cross", "ringsOut" },
		{ "stripes", "stripesOff", "rings", "cross" } },
}

function Director.new(ctx)
	local model, root, hum, cfg = ctx.model, ctx.root, ctx.hum, ctx.cfg
	local S, G, PB, RIP = cfg.Sentry, cfg.Grid, cfg.Playback, cfg.Rip
	local self = {}
	local phase = 1
	model:SetAttribute("Phase", 1)
	local clock = os.clock()
	local lastSentry = clock - S.Every + S.First
	local lastGrid = clock - G.Every + G.First
	local lastPlay = clock - PB.Every + PB.First
	local lamps = {} -- model -> state
	local nextId = 0
	local conns = {}

	local function alive(): boolean
		return hum.Health > 0 and model.Parent ~= nil and root.Parent ~= nil
	end
	local function base(): Vector3
		return root.Position - Vector3.new(0, ctx.standHeight, 0)
	end
	local function params(): RaycastParams
		return ctx.worldParams(model)
	end
	local function spaced(t: number, s: number)
		lastSentry = math.max(lastSentry, t - S.Every + s)
		lastGrid = math.max(lastGrid, t - (phase == 3 and G.EveryP3 or phase == 2 and G.EveryP2 or G.Every) + s)
		lastPlay = math.max(lastPlay, t - (phase == 3 and PB.EveryP3 or PB.Every) + s)
	end

	-- ============================================================ recording (the playback's tape): feet every 0.1 s, 8 s
	local tape = {} -- player -> { { t, pos } }
	local lastRec = 0
	table.insert(conns, RunService.Heartbeat:Connect(function()
		local now = workspace:GetServerTimeNow()
		if now - lastRec < 0.1 then
			return
		end
		lastRec = now
		for _, s in LabKit.players() do
			local list = tape[s.p]
			if not list then
				list = {}
				tape[s.p] = list
			end
			table.insert(list, { now, s.feet })
			while #list > 0 and now - list[1][1] > 8 do
				table.remove(list, 1)
			end
		end
	end))
	local function tapeAt(list, t: number): Vector3?
		if not list or #list == 0 then
			return nil
		end
		if t <= list[1][1] then
			return list[1][2]
		end
		for k = #list, 1, -1 do
			local a = list[k]
			if a[1] <= t then
				local b = list[k + 1]
				if not b then
					return a[2]
				end
				return a[2]:Lerp(b[2], (t - a[1]) / math.max(1e-3, b[1] - a[1]))
			end
		end
		return list[1][2]
	end

	-- ============================================================ SENTRY LAMPS
	local function killLamp(m: Model, why: string, by: Player?)
		local st = lamps[m]
		if not st then
			return
		end
		lamps[m] = nil
		ctx.fire({ kind = "Director.LampOff", boss = model, id = st.id, why = why, by = by, pos = st.pos })
		task.delay(0.1, function()
			m:Destroy()
		end)
		log("lamp %d off (%s)", st.id, why)
	end

	local function lampSpot(feet: Vector3): (Vector3?, number?)
		local p = params()
		for _ = 1, 6 do
			local a = math.random() * math.pi * 2
			local r = 4 + math.random() * 4
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local o = feet + Vector3.new(0, 3, 0)
			local wall = workspace:Raycast(o, dir * (r + 1), p)
			if wall then
				r = wall.Distance - 1.5
			end
			if r >= 1 then
				local at = o + dir * r
				local up = workspace:Raycast(at, Vector3.new(0, S.Height + 10, 0), ctx.worldParams(model, false))
				local h = up and math.min(up.Distance - 1, S.Height - 3) or S.Height - 3
				if h >= 5 then
					local ceiling = up and up.Position.Y or nil
					return at + Vector3.new(0, h, 0), ceiling
				end
			end
		end
		return nil
	end

	local function burstAt(st)
		local p = Players:GetPlayerByUserId(st.target)
		for k = 1, S.Burst do
			task.delay((k - 1) * S.Gap, function()
				if not lamps[st.m] then
					return
				end
				local r = p and select(2, Survivors.standing(p)) -- (not `p and standing(p)` twice-valued: `and` keeps one value)
				local hit = false
				if r then
					local feet = LabKit.feet(r)
					local seen = not workspace:Raycast(st.pos, r.Position - st.pos, params())
					if seen and flat(feet - st.spot).Magnitude < S.Spot * 1.3 then
						Survivors.hurt(p, S.Damage * ctx.hit, st.pos, nil, "boss")
						hit = true
					end
				end
				ctx.fire({ kind = "Director.Shot", boss = model, id = st.id, from = st.pos,
					to = (hit and r and r.Position) or st.spot + Vector3.new(0, 0.2, 0), hit = hit, player = hit and p or nil })
				if k == 1 then
					log("lamp %d BURST at %s (hit %s)", st.id, p and p.Name or "?", tostring(hit))
				end
			end)
		end
	end

	local function sentries()
		ctx.act("Command", Pose.Length.Command)
		ctx.fire({ kind = "Director.Command", boss = model, at = ctx.now() + S.WindUp })
		task.wait(S.WindUp)
		if not alive() or phase == 3 then
			return
		end
		local list = LabKit.players()
		if #list == 0 then
			return
		end
		local count = math.min(S.Max, (phase == 2 and S.CountP2 or S.Count) + (#list >= 3 and 1 or 0))
		for i = 1, count do
			local s = list[(i - 1) % #list + 1]
			local pos, ceiling = lampSpot(s.feet)
			if pos then
				nextId += 1
				-- (two lamps on one player lock in turn, not in one double burst: each later lamp starts 0.8 s behind)
				local st = { id = nextId, pos = pos, target = s.p.UserId, spot = s.feet, lock = 0, cool = (i - 1) * 0.8 / #list,
					born = os.clock() }
				local m
				m = LabKit.shootable("DirectorLamp", Vector3.new(1.8, 1.8, 1.8), CFrame.new(pos), S.Hits, function(_, by)
					killLamp(m, "shot", by)
				end)
				st.m = m
				m:SetAttribute("LampId", st.id)
				m:SetAttribute("Target", s.p.UserId)
				m:SetAttribute("Spot", st.spot)
				m:SetAttribute("Lock", 0)
				m:SetAttribute("Ceiling", ceiling)
				m:SetAttribute("Born", ctx.now())
				lamps[m] = st
			end
		end
		log("sentries: %d", count)
	end

	-- every frame: the spots slide, the locks fill / drain, the lamps age out
	local lastLampTick = os.clock()
	table.insert(conns, RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local dt = math.min(0.1, now - lastLampTick)
		lastLampTick = now
		for m, st in lamps do
			if now - st.born > S.Life then
				killLamp(m, "time")
				continue
			end
			local p = Players:GetPlayerByUserId(st.target)
			local r = p and select(2, Survivors.standing(p)) -- (not `p and standing(p)` twice-valued: `and` keeps one value)
			local seen = false
			if r then
				local feet = LabKit.feet(r)
				seen = not workspace:Raycast(st.pos, r.Position - st.pos, params())
				if seen and st.cool <= 0 then
					local to = flat(feet - st.spot)
					local step = math.min(to.Magnitude, S.Track * dt)
					st.spot = Vector3.new(st.spot.X, feet.Y, st.spot.Z) + (to.Magnitude > 1e-3 and to.Unit * step or Vector3.zero)
				end
				local on = seen and flat(feet - st.spot).Magnitude < S.Spot
				if st.cool > 0 then
					st.cool -= dt
				elseif on then
					st.lock = math.min(1, st.lock + dt / S.Lock)
					if st.lock >= 1 then
						st.lock = 0
						st.cool = S.Cool
						burstAt(st)
					end
				else
					st.lock = math.max(0, st.lock - dt * S.Decay)
				end
			else
				st.lock = math.max(0, st.lock - dt * S.Decay)
			end
			if now - (st.sent or 0) > 0.1 then
				st.sent = now
				m:SetAttribute("Spot", st.spot)
				m:SetAttribute("Lock", math.floor(st.lock * 20 + 0.5) / 20)
				m:SetAttribute("Seen", seen)
			end
		end
	end))

	-- ============================================================ GRID OVERLOAD
	local function grid()
		local G0 = G
		ctx.act("Ground", 30) -- (held planted until the last beat: reset below)
		ctx.fire({ kind = "Director.GridWarn", boss = model, at = ctx.now() + G0.WindUp })
		task.wait(G0.WindUp)
		if not alive() then
			return
		end
		local p = params()
		local floor = base()
		local look = flatUnit(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		local frame = CFrame.lookAt(floor, floor + look) -- right = X, forward = -Z
		local n = math.ceil(G0.Radius / G0.Cell)
		local cells = {} -- "i,j" -> floor y
		local list = {}
		for i = -n, n do
			for j = -n, n do
				local c = frame * Vector3.new(i * G0.Cell, 0, -j * G0.Cell)
				if flat(c - floor).Magnitude <= G0.Radius then
					local f = LabKit.floor(p, Vector3.new(c.X, floor.Y, c.Z), 4, 4)
					if f and math.abs(f.Y - floor.Y) < 3 and not workspace:Raycast(floor + Vector3.new(0, 2, 0), f + Vector3.new(0, 1.5, 0) - (floor + Vector3.new(0, 2, 0)), p) then
						cells[i .. "," .. j] = f.Y
						table.insert(list, { i, j, f.Y })
					end
				end
			end
		end
		local seqs = SEQUENCES[phase]
		local seq = seqs[math.random(1, #seqs)]
		local beats = phase == 3 and G0.BeatsP3 or G0.Beats
		local start = ctx.now()
		local plan = {}
		for k = 1, beats do
			plan[k] = { pattern = seq[(k - 1) % #seq + 1], at = start + (k - 1) * G0.Gap + G0.Warn }
		end
		ctx.fire({ kind = "Director.Grid", boss = model, frame = frame, cell = G0.Cell, cells = list, beats = plan, warn = G0.Warn })
		log("grid: %d cells, %s", #list, table.concat(seq, " "))
		for k = 1, beats do
			task.wait(math.max(0, plan[k].at - ctx.now()))
			if not alive() then
				return
			end
			local lit = PATTERNS[plan[k].pattern]
			local hits = {}
			for _, s in LabKit.players() do
				local loc = frame:PointToObjectSpace(s.feet)
				local i, j = math.floor(loc.X / G0.Cell + 0.5), math.floor(-loc.Z / G0.Cell + 0.5)
				local y = cells[i .. "," .. j]
				if y and lit(i, j) and s.feet.Y - y > -2 and s.feet.Y - y < G0.Up then
					Survivors.hurt(s.p, G0.Damage * ctx.hit, s.feet, nil, "boss")
					table.insert(hits, s.p)
					log("GRID HIT %s (beat %d %s cell %d,%d)", s.p.Name, k, plan[k].pattern, i, j)
				elseif y then
					log("grid safe %s (beat %d cell %d,%d)", s.p.Name, k, i, j)
				end
			end
			ctx.fire({ kind = "Director.GridHit", boss = model, beat = k, hits = hits })
		end
		ctx.act("Rise", Pose.Length.Rise)
		ctx.moved()
	end

	-- ============================================================ SECURITY PLAYBACK
	local function playback()
		ctx.act("Record", Pose.Length.Record)
		ctx.fire({ kind = "Director.Scan", boss = model, at = ctx.now() + PB.Scan })
		task.wait(PB.Scan)
		if not alive() then
			return
		end
		local delay = phase == 3 and PB.DelayP3 or PB.Delay
		local start = ctx.now()
		local ghosts = {}
		for _, s in LabKit.players() do
			local list = tape[s.p]
			if list and #list > 2 then
				local pts = {}
				for _, e in list do
					if e[1] >= start - delay - 0.2 then
						table.insert(pts, { e[1], e[2] })
					end
				end
				table.insert(ghosts, { p = s.p, sent = start })
				ctx.fire({ kind = "Director.Ghost", boss = model, player = s.p, pts = pts, delay = delay, at = start, time = PB.Time })
			end
		end
		log("playback: %d ghosts", #ghosts)
		local rehit = {}
		task.spawn(function()
			local t0 = os.clock()
			local nextSend = t0 + 0.4
			while alive() and os.clock() - t0 < PB.Time do
				task.wait(0.1)
				local now = ctx.now()
				for _, g in ghosts do
					local gp = tapeAt(tape[g.p], now - delay)
					if gp then
						for _, s in LabKit.players() do
							if flat(s.feet - gp).Magnitude < PB.Radius and math.abs(s.feet.Y - gp.Y) < 4 and (rehit[s.p] or 0) < os.clock() then
								rehit[s.p] = os.clock() + PB.Rehit
								Survivors.hurt(s.p, PB.Damage * ctx.hit, gp, nil, "boss")
								ctx.fire({ kind = "Director.Frost", boss = model, player = s.p, pos = gp })
								log("PLAYBACK HIT %s (ghost of %s)", s.p.Name, g.p.Name)
							end
						end
					end
				end
				-- the tape the clients haven't got yet (the ghost walks into time recorded after the scan)
				if os.clock() >= nextSend then
					nextSend += 0.4
					for _, g in ghosts do
						local pts = {}
						for _, e in tape[g.p] or {} do
							if e[1] > g.sent then
								table.insert(pts, { e[1], e[2] })
							end
						end
						if #pts > 0 then
							g.sent = pts[#pts][1]
							ctx.fire({ kind = "Director.GhostMore", boss = model, player = g.p, pts = pts })
						end
					end
				end
			end
			ctx.fire({ kind = "Director.GhostEnd", boss = model })
		end)
	end

	-- ============================================================ phases
	local function toPhase(n: number)
		phase = n
		model:SetAttribute("Phase", n)
		model:SetAttribute("PhaseName", cfg.PhaseNames[n])
		if n == 3 then
			-- MELTDOWN: the cable rip (Services/Lab sees Phase 3 and cuts the power); the lamps die with the power
			ctx.act("Rip", math.max(RIP.Time, Pose.Length.Rip))
			ctx.calm(RIP.Time)
			for m in lamps do
				killLamp(m, "power")
			end
			ctx.fire({ kind = "Director.Rip", boss = model, at = ctx.now() })
			spaced(os.clock(), RIP.Time + 1.5)
		else
			ctx.act("Roar", cfg.PhaseRoar)
			ctx.calm(cfg.PhaseRoar)
			ctx.fire({ kind = "Director.Override", boss = model, at = ctx.now() })
			spaced(os.clock(), cfg.PhaseRoar + 1.5)
		end
		log("phase %d", n)
	end

	local function level(target: BasePart): boolean
		return math.abs(target.Position.Y - root.Position.Y) < 6
	end

	function self.pick(t: number, _player, target: BasePart, dist: number): boolean
		local frac = hum.Health / hum.MaxHealth
		local dev = LabKit.dev("Director")
		if (phase == 1 and frac <= cfg.Marks[1]) or (dev == "P2" and phase == 1) then
			toPhase(2)
			return true
		elseif (phase == 2 and frac <= cfg.Marks[2]) or (dev == "P3" and phase < 3) then
			toPhase(3)
			return true
		end
		if dev == "Sentry" then
			lastSentry = t
			sentries()
			ctx.moved()
			return true
		elseif dev == "Grid" then
			lastGrid = t
			grid()
			return true
		elseif dev == "Playback" then
			lastPlay = t
			playback()
			ctx.moved()
			return true
		end
		if LabKit.quiet() then
			return true
		end
		if phase < 3 and next(lamps) == nil and t - lastSentry >= S.Every then
			lastSentry = t
			spaced(t, 3)
			sentries()
			ctx.moved()
			return true
		end
		if t - lastGrid >= (phase == 3 and G.EveryP3 or phase == 2 and G.EveryP2 or G.Every) and dist <= G.Radius and level(target) then
			lastGrid = t
			spaced(t, 3)
			grid()
			return true
		end
		if t - lastPlay >= (phase == 3 and PB.EveryP3 or PB.Every) then
			lastPlay = t
			spaced(t, 2.5)
			playback()
			ctx.moved()
			return true
		end
		return false
	end

	local function cleanup()
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
		for m in lamps do
			m:Destroy()
		end
		table.clear(lamps)
	end
	function self.died()
		for m in lamps do
			killLamp(m, "dead")
		end
		cleanup()
	end
	model.Destroying:Once(cleanup)

	return self
end

return Director
