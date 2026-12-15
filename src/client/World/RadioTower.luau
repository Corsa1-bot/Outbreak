-- Map 1 (Last Stop) radio tower, client side (server Services/RadioTower, Config/RadioTower; HUD UI/KeyTracker; the
-- choice UI/EndChoice). Marker convention in the server file's header (Root attachments + named lamp MeshParts with
-- attr OnColor).
--   Pickups in Level1.TowerParts turn, bob and hum (World/PickupSpin, shared with Map 2's key parts).
--   Remote RadioTower news: a boss drop / a pickup / an install = a toast + chime; "Locked" = the fuse box refused (no
--     power / no parts) for this player only; "Live" = a toast. The ACTIVATION SEQUENCE runs off the replicated state
--     (Stage = "live" + LiveAt, server time), so every player sees the same frame and a late joiner lands mid-way or,
--     past Config.ActivateTime, straight in the ON state.
-- ACTIVATION (dawn-vfx; user 2026-12-15 "lightning all up tower and at the top it sparks and then activates with
-- lights"), seconds from LiveAt; the escape / endless vote opens at Config.ChoiceDelay (5), after the top burst:
--   0.0-0.6 SURGE: socket lamps + the panel lamp strobe white-hot then settle, sparks spit off the sockets, the cut
--     SparkWire arcs violently (short jagged bolts + flipbook arcs), a box flash, a swelling hum.
--   0.6-3.5 CLIMB: a surge HEAD rides the cable path SparkWire -> CableRun1..5 -> TopSpark (accelerating): bolts strike
--     each leg ahead of it (re-strikes, forks), the head is a layered glow (flare core / blue glow / arcs / falling
--     sparks) carrying the one moving PointLight; the cable behind it glows (core / energy body / soft glow / haze
--     beams, decaying to a residue); each Lens pops on as the head passes its height (a bolt jumps to it, sparks fall
--     off the leg); a crackle + zap per leg.
--   3.5-4.6 TOP: flash + big flare + radial sparks + two air rings + boom/thunder at TopSpark, the whole cable flares
--     once and dies, arcs leap between the tips (TopSpark, LightPoint7/8, the Beacon), the Beacon comes on.
--   4.5 on, ON STATE: the Beacon blinks (aviation red, flash + decay every 1.6 s), the lenses steady (glow particles +
--     small lights), a faint corona flickering on the top + a small crackle on a tip every few s, an arc at
--     SparkWire every 4-9 s (both only within 160 studs), a low hum loop at the base (30-stud rolloff).
-- Studio: workspace DevTower = "live" (server) runs it; "reset" darkens it. DevFxFreeze = s holds the timeline there
-- (Boss/Kit.timeline): the head, cable glow and crackles keep living for stills.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.RadioTower)
local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Lightning = require(script.Parent.Parent.FX.Lightning)
local Kit = require(script.Parent.Parent.Boss.Kit)
local Settings = require(script.Parent.Parent.Settings)
local Notice = require(script.Parent.Parent.UI.Notice)
local Net = require(script.Parent.Parent.Net)
local PickupSpin = require(script.Parent.PickupSpin)

local player = Players.LocalPlayer
local rng = Kit.rng

local BOLT = Color3.fromRGB(150, 200, 255)
local HOT = Color3.fromRGB(228, 242, 255)
local BEACON = Color3.fromRGB(255, 42, 32)
local BEACON_DIM = Color3.fromRGB(80, 16, 12)
local LENS = Color3.fromRGB(255, 179, 71)
local PANEL = Color3.fromRGB(255, 217, 160)
local TEX = {
	flare = Kit.TEX.flare,
	energy = Kit.TEX.energy,
	-- soft line glow (FX/Lightning's), Stretch per leg: the box beam textures wrapped on 9-stud legs drew stripes (Play check)
	glow = "rbxassetid://16171607099",
}
local T_CLIMB, T_TOP, T_ON, T_END = 0.6, 3.5, 4.5, 5.2
local ZC = 1.5 -- the tower axis sits ZC studs behind Root (prop space)

local kit = Lightning.kit(BOLT)
local TOPFLARE = Fx.emitter({
	Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 3, Color = ColorSequence.new(HOT, BOLT),
	Size = Kit.seq(0, 6, 0.3, 22, 1, 14), Transparency = Kit.seq(0, 0, 0.5, 0.4, 1, 1),
	Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(0, 0), Rotation = NumberRange.new(0, 360),
	ZOffset = 2,
})
local POP = Fx.emitter({
	Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2.5, Color = ColorSequence.new(HOT, LENS),
	Size = Kit.seq(0, 1, 0.25, 5.5, 1, 2), Transparency = Kit.seq(0, 0, 1, 1),
	Lifetime = NumberRange.new(0.25, 0.32), Speed = NumberRange.new(0, 0), Rotation = NumberRange.new(0, 360), ZOffset = 1,
})

local RadioTower = {}
local level: Model
local state: Folder
local lit = false -- the ON state is built
local running: (() -> ())? = nil -- stop() of the running sequence
local orig = {} -- [lamp] = { Material, Color } before we lit it
local made = {} -- instances the ON state made (lights, glow attachments), gone on a reset
local beacon: { part: BasePart, light: PointLight, core: ParticleEmitter, halo: ParticleEmitter }? = nil
local corona: ParticleEmitter? = nil
local hum: Sound? = nil
local tips: { Vector3 } = {}
local sparkWire: Vector3? = nil
local nextCorona, nextArc = 0, 0
local gen = 0 -- bumped by a reset: a cancelled sequence's done() must not light the tower again

local function particlesOn(): boolean
	return Settings.get("Particles") ~= false
end

local function burst(template, pos: Vector3, dir: Vector3, n: number)
	if particlesOn() then
		Fx.burst(template, pos, dir, n)
	end
end

local function tower(): Model?
	for _, d in level:GetDescendants() do
		if d.Name == "RadioTower" and d:IsA("Model") and not d:GetAttribute("Placeholder") then
			return d
		end
	end
	local ph = level:FindFirstChild("RadioTower")
	return if ph and ph:IsA("Model") then ph else nil
end

local function marker(t: Model, name: string): Vector3?
	local root = t.PrimaryPart or t:FindFirstChild("Root")
	local a = root and root:FindFirstChild(name)
	return if a and a:IsA("Attachment") then a.WorldPosition else nil
end

local function lamp(t: Model, name: string): BasePart?
	for _, d in t:GetDescendants() do
		if d.Name == name and d:IsA("BasePart") then
			return d
		end
	end
	return nil
end

local function onColor(p: BasePart, fallback: Color3): Color3
	local c = p:GetAttribute("OnColor")
	return if typeof(c) == "Color3" then c else fallback
end

-- a glow that stays on a spot: short-lived additive flares re-emitted fast (Transparency set per frame = live control)
local function glow(parent: Instance, color: Color3, size: number, alpha: number, rate: number, z: number?): ParticleEmitter
	local e = Fx.emitter({
		Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(color),
		Size = NumberSequence.new(size), Transparency = NumberSequence.new(alpha), Lifetime = NumberRange.new(0.16, 0.2),
		Rate = rate, Speed = NumberRange.new(0, 0), Rotation = NumberRange.new(0, 360), LockedToPart = true,
		ZOffset = z or 0.6,
	})
	e.Enabled = true
	e.Parent = parent
	return e
end

-- a lamp on: Neon in its OnColor, a small light, a core + halo glow so it reads from across the lot
local function lightUp(p: BasePart?, fallback: Color3, range: number, core: number, halo: number): (PointLight?, ParticleEmitter?, ParticleEmitter?)
	if not p then
		return nil, nil, nil
	end
	if not orig[p] then
		orig[p] = { p.Material, p.Color }
	end
	local color = onColor(p, fallback)
	p.Material = Enum.Material.Neon
	p.Color = color
	local old = p:FindFirstChild("TowerGlow")
	if old then
		old:Destroy()
	end
	local at = Instance.new("Attachment")
	at.Name = "TowerGlow"
	at.Parent = p
	table.insert(made, at)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = color, 1, range, false
	l.Parent = at
	local c = glow(at, color:Lerp(Color3.new(1, 1, 1), 0.5), core, 0.15, 30)
	local h = glow(at, color, halo, 0.62, 20, 0.4)
	return l, c, h
end

local function bolt(a: Vector3, b: Vector3, width: number, time: number, forks: number?)
	Lightning.bolt(function()
		return a, b
	end, { color = BOLT, time = time, width = width, forks = forks })
end

local function findTips(t: Model)
	tips = {}
	for _, name in { "TopSpark", "LightPoint7", "LightPoint8", "Beacon" } do
		local p = marker(t, name)
		if p then
			table.insert(tips, p)
		end
	end
	sparkWire = marker(t, "SparkWire")
end

-- the ON state: lamps, beacon, corona, hum (idempotent)
local function allOn(t: Model)
	if lit then
		return
	end
	lit = true
	lightUp(lamp(t, "PanelLamp"), PANEL, 6, 0.8, 2.6)
	for n = 1, 8 do
		local p = lamp(t, "Lens" .. n)
		if p and not p:FindFirstChild("TowerGlow") then
			lightUp(p, LENS, 7, 1.1, 4)
		end
	end
	local b = lamp(t, "Beacon")
	if b then
		local l, c, h = lightUp(b, BEACON, 26, 2.6, 10)
		if l and c and h then
			beacon = { part = b, light = l, core = c, halo = h }
		end
	end
	local root = t.PrimaryPart or t:FindFirstChild("Root")
	findTips(t)
	local top = root and root:FindFirstChild("TopSpark")
	if top then
		corona = glow(top, BOLT, 3.2, 0.85, 18, 1)
		table.insert(made, corona)
	end
	local base = root and root:FindFirstChild("RepairPanel")
	if base then
		hum = Sfx.loop("TowerHum", base)
	end
	nextCorona, nextArc = os.clock() + rng:NextNumber(1.5, 3), os.clock() + rng:NextNumber(3, 6)
end

local function darken()
	gen += 1
	local stop = running
	running = nil
	if stop then
		stop()
	end
	lit = false
	beacon, corona = nil, nil
	if hum then
		hum:Stop()
		hum:Destroy()
		hum = nil
	end
	for p, look in orig do
		p.Material, p.Color = look[1], look[2]
	end
	table.clear(orig)
	for _, i in made do
		i:Destroy()
	end
	table.clear(made)
end

-- ---------------------------------------------------------------- the sequence

local function play(t: Model, offset: number)
	local root = (t.PrimaryPart or t:FindFirstChild("Root")) :: BasePart?
	if not root then
		return allOn(t)
	end
	findTips(t)
	local my = gen
	local rcf = root.CFrame
	local front = rcf:VectorToWorldSpace(Vector3.new(0, 0, -1))
	local function out(p: Vector3): Vector3 -- away from the tower axis, flat
		local c = rcf * Vector3.new(0, rcf:PointToObjectSpace(p).Y, ZC)
		local d = (p - c) * Vector3.new(1, 0, 1)
		return if d.Magnitude > 0.05 then d.Unit else front
	end

	-- the cable path + its lengths
	local nodes = {}
	for _, name in { "SparkWire", "CableRun1", "CableRun2", "CableRun3", "CableRun4", "CableRun5", "TopSpark" } do
		local p = marker(t, name)
		if p then
			table.insert(nodes, p)
		end
	end
	if #nodes < 2 then
		return allOn(t)
	end
	local cum, L = { 0 }, 0
	for i = 2, #nodes do
		L += (nodes[i] - nodes[i - 1]).Magnitude
		cum[i] = L
	end
	local function along(s: number): (Vector3, number)
		for i = 2, #nodes do
			if s <= cum[i] then
				return nodes[i - 1]:Lerp(nodes[i], (s - cum[i - 1]) / (cum[i] - cum[i - 1])), i - 1
			end
		end
		return nodes[#nodes], #nodes - 1
	end
	local box, top = nodes[1], nodes[#nodes]
	local sockets, socketPos = {}, {}
	for n = 1, 4 do
		local p = lamp(t, "SocketLamp" .. n)
		if p then
			table.insert(sockets, { p, p.Color, p.Material })
		end
		local m = marker(t, "Socket" .. n)
		if m then
			table.insert(socketPos, m)
		end
	end
	local panel = lamp(t, "PanelLamp")
	local lenses = {}
	for n = 1, 8 do
		local p = lamp(t, "Lens" .. n)
		if p then
			table.insert(lenses, { part = p, pos = p.Position, popped = false })
		end
	end
	table.sort(lenses, function(a, b)
		return a.pos.Y < b.pos.Y
	end)

	-- the surge head (moving light + layered glow) and the cable glow behind it
	local holder = Kit.host(CFrame.new(box))
	local head = Instance.new("Attachment")
	head.Parent = holder
	head.WorldPosition = box
	local headLight = Instance.new("PointLight")
	headLight.Color, headLight.Range, headLight.Brightness, headLight.Shadows = BOLT, 16, 2.2, false
	headLight.Parent = head
	local headCore = glow(head, HOT, 1.8, 0.05, 40, 1.2)
	local headGlow = glow(head, BOLT, 5, 0.5, 30, 1)
	local headArcs = kit.arcs:Clone()
	headArcs.Rate, headArcs.LockedToPart, headArcs.ZOffset = 14, true, 1.1
	headArcs.Parent = head
	local headSparks = kit.sparks:Clone()
	headSparks.Rate, headSparks.Speed = 40, NumberRange.new(4, 12)
	headSparks.Parent = head
	local emitters = { headCore, headGlow, headArcs, headSparks }
	for _, e in emitters do
		e.Enabled = false
	end
	local nodeAtt = {}
	for i, p in nodes do
		local a = Instance.new("Attachment")
		a.Parent = holder
		a.WorldPosition = p
		nodeAtt[i] = a
	end
	local function beam(a0, a1, w: number, color: Color3, tex: string?, speed: number, z: number): Beam
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.FaceCamera, b.Segments = true, 12
		b.Width0, b.Width1 = w, w
		b.Color = ColorSequence.new(color)
		b.LightEmission, b.LightInfluence, b.Brightness = 1, 0, 2
		b.Transparency = NumberSequence.new(1)
		if tex then
			local wrap = tex == TEX.energy -- only the energy body scrolls; the glow + haze are one soft stretch per leg
			b.Texture, b.TextureSpeed = tex, speed
			b.TextureMode = if wrap then Enum.TextureMode.Wrap else Enum.TextureMode.Stretch
			b.TextureLength = if wrap then 5 else 1
		end
		b.ZOffset = z
		b.Enabled = false
		b.Parent = holder
		return b
	end
	local segs = {}
	for i = 1, #nodes - 1 do
		segs[i] = {
			e = 0,
			core = beam(nodeAtt[i], nodeAtt[i + 1], 0.2, HOT, nil, 0, 0.06),
			body = beam(nodeAtt[i], nodeAtt[i + 1], 0.9, BOLT, TEX.energy, -3.5, 0.04),
			glow = beam(nodeAtt[i], nodeAtt[i + 1], 2.6, BOLT, TEX.glow, 0, 0.02),
			haze = beam(nodeAtt[i], nodeAtt[i + 1], 6, BOLT, TEX.glow, 0, 0),
		}
	end

	local prev = offset
	local struck = {} -- [segment] = true once its bolt struck
	local lastCrackle, lastSpark, lastTip, lastZap, lastRestrike = 0, 0, 0, 0, 0
	local function crackle(pos: Vector3, name: string, gap: number)
		local now = os.clock()
		if now - lastZap >= gap then
			lastZap = now
			Sfx.play(name, pos)
		end
	end

	local function frame(tt: number, dt: number)
		local now = os.clock()
		local function at(x: number): boolean
			return prev < x and tt >= x
		end

		-- 1. SURGE at the fuse box
		if at(0) then
			Sfx.play("TowerSwell", box)
			Sfx.play("TowerSpit", box)
			Sfx.play("TowerArc", box)
			Kit.flash(box + front * 1.5, HOT, 3, 16, 0.8)
			burst(kit.flare, box, front, 2)
		end
		if tt < T_CLIMB + 0.1 then
			local k = math.clamp(tt / T_CLIMB, 0, 1)
			for _, s in sockets do
				local on = rng:NextNumber() < 0.35 + 0.65 * k
				s[1].Color = if on then HOT else s[2]
				s[1].Material = Enum.Material.Neon
			end
			if panel then
				if not orig[panel] then
					orig[panel] = { panel.Material, panel.Color }
				end
				panel.Material = Enum.Material.Neon
				panel.Color = if rng:NextNumber() < 0.3 + 0.7 * k then HOT else onColor(panel, PANEL)
			end
			-- the cut wire arcs violently: short jagged bolts licking off it, flipbook arcs, spitting sparks
			if now - lastSpark > rng:NextNumber(0.045, 0.09) then
				lastSpark = now
				local to = box + (rng:NextUnitVector() * Vector3.new(1, 0.6, 1) + front * 0.4).Unit * rng:NextNumber(1.2, 2.8)
				bolt(box, to, 0.75, 0.14, 1)
				burst(kit.arcs, box, front, 2)
				if #socketPos > 0 and rng:NextNumber() < 0.45 then
					local sp = socketPos[rng:NextInteger(1, #socketPos)]
					Kit.sparks(sp, 2, front + Vector3.new(0, 0.4, 0), 14, 0.7)
					burst(kit.sparks, sp, front, 6)
				end
				crackle(box, "TowerCrackle", 0.12)
			end
		end
		if at(T_CLIMB) then
			for _, s in sockets do
				s[1].Color, s[1].Material = s[2], s[3]
			end
			if panel then
				lightUp(panel, PANEL, 6, 0.8, 2.6)
			end
			for _, e in emitters do
				e.Enabled = particlesOn() or e == headCore or e == headGlow
			end
			Sfx.play("TowerSpit", box)
		end

		-- 2. CLIMB: the head rides the cable, bolts strike ahead, the cable glows behind, lenses pop
		local w = math.clamp((tt - T_CLIMB) / (T_TOP - T_CLIMB), 0, 1)
		local s = L * w ^ 1.3
		local hp, seg = along(s)
		if tt >= T_CLIMB and tt < T_TOP + 0.05 then
			head.WorldPosition = hp
			headLight.Brightness = 2.2 * rng:NextNumber(0.75, 1.15)
			-- the leg ahead is struck the moment the head reaches its foot (+ re-strikes)
			if not struck[seg] then
				struck[seg] = true
				local a, b = nodes[seg], nodes[seg + 1]
				bolt(a, b, 2.6, 0.5, 4)
				task.delay(0.1, bolt, a, b, 1.8, 0.22, 2)
				if rng:NextNumber() < 0.7 then
					task.delay(0.26, bolt, a, b, 1.5, 0.18, 2)
				end
				Sfx.play("TowerCrackle", a)
				Kit.sound("TowerZap", b, 180, 12, 0.9 + seg * 0.05)
				-- sparks off the leg: a few hot ballistic ones + a needle shower, all falling
				Kit.sparks(a, 5, out(a) + Vector3.new(0, 0.3, 0), 15, 0.8)
				burst(kit.sparks, a, out(a), 12)
				burst(kit.arcs, a, Vector3.yAxis, 3)
				burst(kit.flare, a, Vector3.yAxis, 1)
			end
			-- re-strikes up the cable to the head + tendrils licking up off it (continuous: they live in a freeze still too)
			if now - lastRestrike > rng:NextNumber(0.16, 0.3) and (hp - nodes[seg]).Magnitude > 1.5 then
				lastRestrike = now
				bolt(nodes[seg], hp, 1.9, 0.2, 2)
			end
			if now - lastCrackle > rng:NextNumber(0.06, 0.11) then
				lastCrackle = now
				local to = hp + (Vector3.new(0, 1.2, 0) + rng:NextUnitVector()).Unit * rng:NextNumber(2, 4.5)
				bolt(hp, to, 1.2, 0.14, 1)
				if rng:NextNumber() < 0.35 then
					Kit.sparks(hp, 1, out(hp), 10, 1)
				end
			end
			for _, ln in lenses do
				if not ln.popped and hp.Y >= ln.pos.Y - 0.3 then
					ln.popped = true
					lightUp(ln.part, LENS, 7, 1.1, 4)
					bolt(hp, ln.pos, 1.3, 0.22, 1)
					burst(POP, ln.pos, Vector3.yAxis, 1)
					Kit.sparks(ln.pos, 3, out(ln.pos), 11, 0.8)
					crackle(ln.pos, "TowerCrackle", 0.1)
				end
			end
		end
		-- cable glow: on with the head, a decaying residue behind it, one flare on the top hit, then gone
		for i, g in segs do
			local target
			if tt < T_CLIMB or i > seg then
				target = 0
			elseif i == seg and tt < T_TOP then
				target = 1
			else
				target = 0.55
			end
			if tt >= T_TOP then
				target = math.clamp(1 - (tt - T_TOP) / 1.1, 0, 1) ^ 1.5
			end
			g.e += (target - g.e) * math.min(1, (if target > g.e then 18 else 3.5) * dt)
			if tt >= T_TOP and prev < T_TOP then
				g.e = 1
			end
			local e = g.e * rng:NextNumber(0.8, 1.1)
			local a1 = if i == seg and tt < T_TOP then head else nodeAtt[i + 1]
			for _, b in { g.core, g.body, g.glow, g.haze } do
				b.Attachment1 = a1
				b.Enabled = e > 0.02
			end
			g.core.Transparency = NumberSequence.new(1 - 0.95 * e)
			g.body.Transparency = NumberSequence.new(1 - 0.95 * e)
			g.glow.Transparency = NumberSequence.new(1 - 0.7 * e)
			g.haze.Transparency = NumberSequence.new(1 - 0.3 * e)
			g.body.Width0, g.body.Width1 = 0.9 * rng:NextNumber(0.8, 1.2), 0.9 * rng:NextNumber(0.8, 1.2)
		end

		-- 3. TOP: the burst, then arcs between the tips
		if at(T_TOP) then
			head.WorldPosition = top
			Kit.flash(top, HOT, 3.2, 18, 1)
			burst(TOPFLARE, top, Vector3.yAxis, 2)
			burst(kit.sparks, top, Vector3.yAxis, 40)
			burst(kit.arcs, top, Vector3.yAxis, 6)
			burst(kit.smoke, top, Vector3.yAxis, 5)
			Kit.sparks(top, 16, Vector3.yAxis, 36, 1.3)
			Kit.airRing(top, 1, 18, 0.7, BOLT, 0.85)
			task.delay(0.12, Kit.airRing, top, 0.5, 11, 0.55, HOT, 0.7)
			Sfx.play("TowerBoom", top)
			Sfx.play("TowerThunder", top)
			for _ = 1, 4 do
				bolt(top, top + (rng:NextUnitVector() + Vector3.new(0, 0.5, 0)).Unit * rng:NextNumber(5, 10), 2, 0.35, 3)
			end
			if Kit.near(top, 110) then
				Kit.fov(3, 0.6)
			end
		end
		if tt >= T_TOP then
			local k = math.clamp(1 - (tt - T_TOP) / 0.7, 0, 1)
			headLight.Brightness = 2.6 * k
			for _, e in emitters do
				e.Enabled = k > 0.05 and (particlesOn() or e == headCore or e == headGlow)
			end
			if tt < T_ON + 0.1 and #tips >= 2 and now - lastTip > rng:NextNumber(0.06, 0.13) then
				lastTip = now
				local i = rng:NextInteger(1, #tips)
				local j = (i + rng:NextInteger(0, #tips - 2)) % #tips + 1
				bolt(tips[i], tips[j], 1.6, 0.18, 2)
				burst(kit.arcs, tips[j], Vector3.yAxis, 1)
				crackle(tips[j], "TowerCrackle", 0.16)
			end
		end
		if at(T_TOP + 0.12) then
			allOn(t) -- beacon, lenses, corona, hum (tips filled here)
			local b = marker(t, "Beacon")
			if b then
				burst(POP, b, Vector3.yAxis, 1)
				Kit.sound("TowerZap", b, 180, 12, 0.8)
			end
		end
		prev = tt
	end

	running = Kit.timeline(math.max(0.05, T_END - offset), function(_, t0, dt)
		frame(offset + t0, dt)
	end, function()
		holder:Destroy()
		if my == gen then
			running = nil
			allOn(t)
		end
	end)
end

local function start()
	local t = tower()
	if not t or lit or running then
		return
	end
	local liveAt = state:GetAttribute("LiveAt")
	local elapsed = if type(liveAt) == "number" then workspace:GetServerTimeNow() - liveAt else 0
	if elapsed > Config.ActivateTime then
		return allOn(t) -- a late joiner / a respawn after the sequence
	end
	play(t, math.max(0, elapsed))
end

-- the ON state's living bits: the beacon blink, the corona flicker, crackles on the tips, the odd arc at the cut wire
local function onTick()
	local now = os.clock()
	if beacon then
		local ph = (now % 1.6) / 1.6
		local k = if ph < 0.05 then ph / 0.05 else math.exp(-(ph - 0.05) * 9)
		beacon.part.Color = BEACON_DIM:Lerp(onColor(beacon.part, BEACON), 0.2 + 0.8 * k)
		beacon.light.Brightness = 0.25 + 2.6 * k
		beacon.core.Transparency = NumberSequence.new(0.9 - 0.85 * k)
		beacon.halo.Transparency = NumberSequence.new(1 - 0.5 * k)
		beacon.halo.Size = NumberSequence.new(6 + 6 * k)
	end
	if corona then
		corona.Transparency = NumberSequence.new(0.78 + 0.18 * math.noise(now * 6, 0.3) + rng:NextNumber(0, 0.06))
	end
	if not lit or running or #tips == 0 then
		return
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	if now > nextCorona then
		nextCorona = now + rng:NextNumber(2.5, 5.5)
		local tip = tips[rng:NextInteger(1, #tips)]
		if (cam - tip).Magnitude < 160 then
			for _ = 1, rng:NextInteger(1, 3) do
				bolt(tip, tip + (rng:NextUnitVector() + Vector3.new(0, 0.6, 0)).Unit * rng:NextNumber(1.2, 2.6), 0.4, 0.12, 0)
			end
			burst(kit.arcs, tip, Vector3.yAxis, 1)
			Sfx.play("TowerCorona", tip)
		end
	end
	if sparkWire and now > nextArc then
		nextArc = now + rng:NextNumber(4, 9)
		local p = sparkWire
		if (cam - p).Magnitude < 160 then
			bolt(p, p + rng:NextUnitVector() * rng:NextNumber(0.8, 1.8), 0.45, 0.14, 1)
			burst(kit.arcs, p, Vector3.yAxis, 1)
			Kit.sparks(p, 2, Vector3.new(0, 0.3, 0) + rng:NextUnitVector() * 0.5, 9, 0.8)
			Kit.sound("TowerSpit", p, 60, 6, 1.1, 0.35)
		end
	end
end

local function onNews(data)
	if type(data) ~= "table" or player:GetAttribute("InMenu") then
		return
	end
	local name = Config.Names[data.piece or ""] or ""
	if data.kind == "Loot" then
		Notice.toast(("THE %s FELL: PICK IT UP"):format(name), false)
		Sfx.play("PickupDing")
	elseif data.kind == "Found" then
		Notice.toast(("%s  ✓  %d/4"):format(name, data.n or 0), false)
		Sfx.play("KeyPickup")
	elseif data.kind == "Installed" then
		Notice.toast(("%s INSTALLED  %d/4"):format(name, data.n or 0), false)
		Sfx.play("KeyPickup")
	elseif data.kind == "Locked" then
		Notice.toast(tostring(data.text or ""), true)
	elseif data.kind == "Live" then
		Notice.toast("THE RADIO TOWER IS LIVE", false)
		task.spawn(start)
	elseif data.kind == "Escape" then
		Notice.toast("HELICOPTER INBOUND: HOLD THE LOT", false)
	end
end

function RadioTower.start()
	local s = ReplicatedStorage:WaitForChild("RadioTower", 30)
	if not s or not s:GetAttribute("On") then
		return -- not Last Stop
	end
	state = s :: Folder
	level = workspace:WaitForChild("Map"):WaitForChild("Level1") :: Model
	task.spawn(function()
		local parts = level:WaitForChild("TowerParts", 30)
		if parts then
			PickupSpin.watch(parts)
		end
	end)
	Net.on("RadioTower", onNews)
	-- a late joiner to a live tower: the ON state (or the rest of the sequence when it is still running)
	task.spawn(function()
		task.wait(2)
		if state:GetAttribute("Stage") == "live" then
			start()
		end
	end)
	-- live (the news may come before or after the attrs): start once; a new match (Stage back to "parts") darkens it
	state:GetAttributeChangedSignal("Stage"):Connect(function()
		if state:GetAttribute("Stage") == "live" then
			task.defer(start)
		elseif lit or running then
			darken()
		end
	end)
	RunService.Heartbeat:Connect(onTick)
end

return RadioTower
