-- Map unlocks: buyable doors and debris open zones; the power switch turns Workspace.Power on.
-- Prompts live in Level1.Buyables with attrs Kind/Cost/Label (lane B draws them).
-- Gates (Map 2, Services/Progress sets them): a buyable with attr NeedsPower refuses until workspace Power (label
-- "NEEDS POWER"); the power prompt's attr FusesNeed refuses until workspace FusesFound reaches it; a locked zone
-- (Unlocks.lockZone) can't be bought, /open skips it and openZone ignores it.
local TweenService = game:GetService("TweenService")

local Windows = require(script.Parent.Windows)
local WindowConfig = require(game:GetService("ReplicatedStorage").Shared.Config.Windows)
local DevPrompt = require(script.Parent.DevPrompt)
local Survivors = require(script.Parent.Survivors)
local Daily = require(script.Parent.Daily)
local PowerBox = require(script.Parent.Parent.Build.PowerBox)

local rng = Random.new()

local Unlocks = {}
local level
local saved = {} -- [part] = { CFrame, Transparency, CanCollide, CanQuery, Size }
local leverHome -- the power lever's resting pivot (Props.Dressing.PowerSwitch.Lever)
local baseCost = {} -- [prompt] = full price (Clearance drop discounts the Cost attr)
local baseRefill = {} -- wall buys: [prompt] = full ammo price
local baseLabel = {} -- [prompt] = its own Label (a power-locked door shows "NEEDS POWER" until the power is on)
local locked = {} -- [zone] = true: only Unlocks.lockZone(n, false) lets it open (Sub-Level B's seal)

local gen = 0 -- bumped by reset(): running swing loops stop
local active = {} -- tweens started by clear(), cancelled by reset()

local function lever()
	-- v2: the throw handle is its own Model "PowerLever" (pivot = hinge on the box), built in the UP pose
	local m = level:FindFirstChild("PowerLever", true)
	return m, m
end

-- Throw the breaker: the handle is pulled DOWN round its hinge (0.4 s, eases in, a small bounce at the bottom).
-- Contract with lane B (client VFX + sound): workspace attr PowerLeverAt = server time when the pull starts
-- (sparks + clunk at the PowerLever pivot), then Power = true when it lands (lights, hum).
local PULL = math.rad(-110) -- about the lever's local Z (the wall normal): from 35 deg up-right to pointing down
local function flipLever(done: () -> ())
	local _, handle = lever()
	workspace:SetAttribute("PowerLeverAt", workspace:GetServerTimeNow())
	if not handle then
		done()
		return
	end
	leverHome = leverHome or handle:GetPivot()
	local my = gen
	task.spawn(function()
		local t0 = os.clock()
		while gen == my do
			local a = math.min(1, (os.clock() - t0) / 0.4)
			local e = a * a * (3 - 2 * a) -- smoothstep
			local bounce = a >= 1 and 0 or math.sin(a * math.pi) * 0.04
			handle:PivotTo(leverHome * CFrame.Angles(0, 0, PULL * e - bounce))
			if a >= 1 then
				break
			end
			task.wait()
		end
		if gen == my then
			done()
		end
	end)
end

local function zoneModel(n: number): Model?
	for _, m in level.Structure:GetChildren() do
		if m:GetAttribute("Zone") == n then
			return m
		end
	end
	return nil
end

function Unlocks.isOpen(n: number): boolean
	local m = zoneModel(n)
	return m ~= nil and m:GetAttribute("Open") == true
end

-- Opening a bought blocker, by how the map built it (BuildLevel2 sets attrs on the leaf models):
--   Open="Swing" (+ SwingDir +-1, SwingAngle deg, default 100): the leaf swings round its pivot (the hinge edge)
--   Open="Roll": a roller door rolls up into its header (panels shrink to a coil at RollTop)
--   anything else in a Door: sinks into the floor; Debris: thrown aside and fades.
-- Every part stops colliding and stops eating bullets; reset() puts them all back.

-- An open leaf is solid to players (user 2026-12-15: "make it so player cant run in them"): one clean invisible slab in
-- the PlayerWall group (zombies, shots and loose parts pass as before; PassThrough keeps their paths the same), added
-- once the leaf stands open so the swing never shoves anyone. reset() clears them.
local slabs = {}

-- a leaf's bounds in `frame`, as if its parts stood at `move` * where they are
local function bounds(leaf: Model, frame: CFrame, move: CFrame): (Vector3, Vector3)
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, p in leaf:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local cf, h = frame:ToObjectSpace(move * p.CFrame), p.Size / 2
			local e = Vector3.new(
				math.abs(cf.XVector.X) * h.X + math.abs(cf.YVector.X) * h.Y + math.abs(cf.ZVector.X) * h.Z,
				math.abs(cf.XVector.Y) * h.X + math.abs(cf.YVector.Y) * h.Y + math.abs(cf.ZVector.Y) * h.Z,
				math.abs(cf.XVector.Z) * h.X + math.abs(cf.YVector.Z) * h.Y + math.abs(cf.ZVector.Z) * h.Z
			)
			lo, hi = lo:Min(cf.Position - e), hi:Max(cf.Position + e)
		end
	end
	return lo, hi
end

local function block(leaf: Model, open: CFrame)
	local lo, hi = bounds(leaf, open, CFrame.identity)
	if lo.X > hi.X then
		return
	end
	local s = Instance.new("Part")
	s.Name = "OpenLeafWall"
	s.Anchored, s.CanQuery, s.CanTouch, s.CastShadow, s.Transparency = true, false, false, false, 1
	s.CollisionGroup = "PlayerWall"
	s.Size = hi - lo
	s.CFrame = open * CFrame.new((lo + hi) / 2)
	local mod = Instance.new("PathfindingModifier")
	mod.PassThrough = true
	mod.Parent = s
	s.Parent = level.PlayerWalls
	table.insert(slabs, s)
end

-- Blackwell's leaves hang off the face of the wall, so open ones stood clear of the frame with daylight down the hinge
-- side (and the grand gate cut through the corner of its reveal), user 2026-12-15 "have no gaps in the door when they
-- are open": square to the wall, back against the jamb, the hinge edge SEAT studs off the wall's middle (inside the reveal).
local SEAT = 0.3
local function seated(leaf: Model, hinge: CFrame, open: CFrame, seal: BasePart): Vector3
	local frame, half = seal.CFrame, seal.Size.X / 2 -- (Seal: X = the opening's width, Z = the wall's thickness)
	local lo, hi = bounds(leaf, frame, open * hinge:Inverse())
	local side = if frame:PointToObjectSpace(hinge.Position).X > 0 then 1 else -1
	local into = if lo.Z + hi.Z > 0 then 1 else -1
	local outer = if side > 0 then hi.X else -lo.X
	local near = if into > 0 then lo.Z else -hi.Z
	return frame:VectorToWorldSpace(Vector3.new(side * (half + 0.04 - outer), 0, into * (SEAT - near)))
end

local function swing(leaf: Model, dir: number, seal: BasePart?)
	local my = gen
	local hinge = leaf:GetPivot()
	local parts = {}
	local seat = seal ~= nil and level:GetAttribute("Map") == "Blackwell"
	local angle = math.rad(if seat then 90 else leaf:GetAttribute("SwingAngle") or 100) * dir
	local opened = hinge * CFrame.Angles(0, angle, 0)
	local shift = if seat then seated(leaf, hinge, opened, seal :: BasePart) else Vector3.zero
	opened += shift
	for _, p in leaf:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, { p, hinge:ToObjectSpace(p.CFrame) })
		end
	end
	task.spawn(function()
		local t0 = os.clock()
		while gen == my do
			local a = math.min(1, (os.clock() - t0) / 0.9)
			local e = 1 - (1 - a) ^ 3
			local cf = hinge * CFrame.Angles(0, angle * e, 0) + shift * e
			for _, it in parts do
				it[1].CFrame = cf * it[2]
			end
			if a >= 1 then
				block(leaf, opened)
				break
			end
			task.wait()
		end
	end)
end

local function clear(model: Instance, kind: string)
	local done = {}
	for _, leaf in model:GetChildren() do
		local mode = leaf:IsA("Model") and leaf:GetAttribute("Open")
		if mode == "Swing" then
			swing(leaf, leaf:GetAttribute("SwingDir") or 1, model:FindFirstChild("Seal") :: BasePart?)
		elseif mode == "Roll" then
			local top = leaf:GetAttribute("RollTop") or 10
			-- the coil: the highest panel + the bottom rail stay; the rest fold into them and fade (stacked on one spot they
			-- z-fought in the header: map3 round 3 "part glitch at the door frames")
			local keep, best = nil, -math.huge
			for _, p in leaf:GetDescendants() do
				if p:IsA("BasePart") and p.Position.Y > best and not string.find(p.Name, "Rail") then
					keep, best = p, p.Position.Y
				end
			end
			for _, p in leaf:GetDescendants() do
				if p:IsA("BasePart") then
					local pos = p.Position
					local goalPos = Vector3.new(pos.X, top, pos.Z)
					local goal: { [string]: any } = {
						CFrame = p.CFrame.Rotation + goalPos, Size = Vector3.new(p.Size.X, math.min(p.Size.Y, 0.8), p.Size.Z),
					}
					if p ~= keep and not string.find(p.Name, "Rail") then
						goal.Transparency = 1
					end
					local tw = TweenService:Create(p, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), goal)
					table.insert(active, tw)
					tw:Play()
				end
			end
		end
		if mode then
			for _, p in leaf:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide = false
					p.CanQuery = false
					done[p] = true
				end
			end
		end
	end
	local all = model:GetDescendants()
	if model:IsA("BasePart") then
		table.insert(all, model) -- (Map 3 objective doors may be one part: Unlocks.openDoor)
	end
	for _, p in all do
		if p:IsA("BasePart") and not done[p] then
			p.CanCollide = false
			p.CanQuery = false
			local goal, info
			if kind == "Door" then
				goal = { CFrame = p.CFrame - Vector3.new(0, 12, 0) }
				info = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
			else
				local fling = CFrame.new(rng:NextNumber(-4, 4), rng:NextNumber(1, 3), rng:NextNumber(-4, 4))
					* CFrame.Angles(rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1.5, 1.5))
				goal = { CFrame = p.CFrame * fling, Transparency = 1 }
				info = TweenInfo.new(rng:NextNumber(0.5, 0.9), Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			end
			local tw = TweenService:Create(p, info, goal)
			table.insert(active, tw)
			tw:Play()
		end
	end
end

local function open(buyable: BasePart, prompt: ProximityPrompt)
	prompt.Enabled = false
	local kind = prompt:GetAttribute("Kind")
	if kind == "Power" then
		Daily.team("Power", Survivors.list())
		flipLever(function()
			workspace:SetAttribute("Power", true)
		end)
		return
	end
	clear(level.Structure[buyable:GetAttribute("Target")], kind)
	Unlocks.openZone(buyable:GetAttribute("Opens"))
end

-- A zone becomes player space (a bought door, the bunker breach): zombies may spawn there, and windows whose outside
-- it is get sealed.
function Unlocks.openZone(n: number?)
	local zone = n and not locked[n] and zoneModel(n)
	if zone then
		for _, m in level.Structure:GetChildren() do -- every room of the zone (Map 2 has several per zone)
			if m:GetAttribute("Zone") == n then
				m:SetAttribute("Open", true)
			end
		end
		for name, opened in WindowConfig.Seals do
			if opened == n then
				Windows.seal(name)
			end
		end
	end
end

-- Map 3 objective doors (Services/Lab: the blast door, the Rod Bay, the Observatory stair, the lift): no buyable owns
-- them. target = a Structure model / part to clear like a bought door (saved first, so reset() puts it back); zone =
-- unsealed (lockZone off) and opened.
function Unlocks.openDoor(target: Instance?, zone: number?, kind: string?)
	if target then
		local all = target:GetDescendants()
		table.insert(all, target)
		for _, p in all do
			if p:IsA("BasePart") and not saved[p] then
				saved[p] = { p.CFrame, p.Transparency, p.CanCollide, p.CanQuery, p.Size }
			end
		end
		local leaf = target:FindFirstChild("Leaf")
		local seal = target:FindFirstChild("Seal")
		if leaf and leaf:IsA("Model") then
			-- a Map 3 story door (BuildLab Story_<hook>): its Leaf's shutter rolls up, the Seal stops blocking
			clear(leaf, kind or "Door")
			if seal and seal:IsA("BasePart") then
				seal.CanCollide, seal.CanQuery = false, false
			end
		else
			clear(target, kind or "Door")
		end
	end
	if zone then
		locked[zone] = nil
		Unlocks.openZone(zone)
	end
end

local function needsPower(buyable: Instance, prompt: ProximityPrompt): boolean
	return (buyable:GetAttribute("NeedsPower") == true or prompt:GetAttribute("NeedsPower") == true)
		and workspace:GetAttribute("Power") ~= true
end

-- why a buy is refused by a gate (nil = no gate in the way)
function Unlocks.gate(buyable: Instance, prompt: ProximityPrompt): string?
	if needsPower(buyable, prompt) then
		return "power"
	elseif prompt:GetAttribute("Kind") == "Power" and (prompt:GetAttribute("FusesNeed") or 0) > (workspace:GetAttribute("FusesFound") or 0) then
		return "fuses"
	elseif buyable:GetAttribute("Opens") and locked[buyable:GetAttribute("Opens")] then
		return "sealed"
	end
	return nil
end

local function buy(player, buyable: BasePart, prompt: ProximityPrompt)
	local cost = prompt:GetAttribute("Cost") or 0
	local points = player:GetAttribute("Points") or 0
	if not Survivors.standing(player) or not prompt.Enabled or points < cost or Unlocks.gate(buyable, prompt) then
		return
	end
	player:SetAttribute("Points", points - cost)
	if prompt:GetAttribute("Kind") ~= "Power" then
		Daily.add(player, "Open", 1)
	end
	Daily.spend(player, cost)
	open(buyable, prompt)
end

-- Admin /open: every door, the debris and the power, free.
function Unlocks.openAll()
	for _, b in level.Buyables:GetChildren() do
		local prompt = b:FindFirstChildOfClass("ProximityPrompt")
		local kind = prompt and prompt.Enabled and prompt:GetAttribute("Kind")
		local sealed = b:GetAttribute("Opens") and locked[b:GetAttribute("Opens")]
		if kind == "Power" or kind and b:GetAttribute("Target") and not sealed then
			open(b, prompt)
		end
	end
end

-- New match: everything closed again except the Shop, power off.
-- Clearance drop: every buy costs mult × its price (1 = back to full).
function Unlocks.setSale(mult: number)
	for prompt, cost in baseCost do
		prompt:SetAttribute("Cost", math.floor(cost * mult / 10 + 0.5) * 10)
	end
	for prompt, cost in baseRefill do
		prompt:SetAttribute("Refill", math.floor(cost * mult / 10 + 0.5) * 10)
	end
end

-- power-locked buyables: "NEEDS POWER" until the power is on, then their own label
function Unlocks.refreshPower()
	local on = workspace:GetAttribute("Power") == true
	for _, b in level.Buyables:GetChildren() do
		local prompt = b:FindFirstChildOfClass("ProximityPrompt")
		if prompt and (b:GetAttribute("NeedsPower") or prompt:GetAttribute("NeedsPower")) then
			prompt:SetAttribute("Label", if on then baseLabel[prompt] else "NEEDS POWER")
		elseif prompt and prompt:GetAttribute("Label") == "NEEDS POWER" then
			prompt:SetAttribute("Label", baseLabel[prompt]) -- the flag was taken off (a Dev test)
		end
	end
end

function Unlocks.lockZone(n: number, on: boolean)
	locked[n] = on or nil
end

function Unlocks.isLocked(n: number): boolean
	return locked[n] == true
end

-- power off again, the lever up, the power prompt live (DevFuse "reset"; a new match does it in reset())
function Unlocks.resetPower()
	gen += 1
	workspace:SetAttribute("Power", false)
	for _, b in level.Buyables:GetChildren() do
		local prompt = b:FindFirstChildOfClass("ProximityPrompt")
		if prompt and prompt:GetAttribute("Kind") == "Power" then
			prompt.Enabled = true
		end
	end
	local _, handle = lever()
	if handle and leverHome then
		handle:PivotTo(leverHome)
	end
end

function Unlocks.reset()
	gen += 1
	for _, tw in active do
		tw:Cancel()
	end
	table.clear(active)
	for _, s in slabs do
		s:Destroy()
	end
	table.clear(slabs)
	for p, s in saved do
		p.Size, p.CFrame, p.Transparency, p.CanCollide, p.CanQuery = s[5] or p.Size, s[1], s[2], s[3], s[4]
	end
	for _, m in level.Structure:GetChildren() do
		local zone = m:GetAttribute("Zone")
		if zone then
			m:SetAttribute("Open", zone == 1)
		end
	end
	for _, b in level.Buyables:GetChildren() do
		local prompt = b:FindFirstChildOfClass("ProximityPrompt")
		local kind = prompt and prompt:GetAttribute("Kind")
		if prompt and kind ~= "Box" and kind ~= "Perk" then
			prompt.Enabled = true
		end
	end
	workspace:SetAttribute("Power", false)
	local _, handle = lever()
	if handle and leverHome then
		handle:PivotTo(leverHome)
	end
	Unlocks.refreshPower()
end

function Unlocks.start()
	level = workspace.Map.Level1
	-- the shared power box (Build/PowerBox): rebuilt from the kit in the background (the meshes are fetched); a failed
	-- build keeps the place's box. The lever and prompt are found by name, so nothing below waits for it.
	task.spawn(function()
		local ok, err = pcall(PowerBox.refresh, level.Structure)
		if not ok then
			warn("[Unlocks] power box kit rebuild failed, keeping the place box:", err)
		end
	end)
	for _, b in level.Buyables:GetChildren() do
		local target = b:GetAttribute("Target") and level.Structure:FindFirstChild(b:GetAttribute("Target"))
		if target then
			for _, p in target:GetDescendants() do
				if p:IsA("BasePart") then
					saved[p] = { p.CFrame, p.Transparency, p.CanCollide, p.CanQuery, p.Size }
				end
			end
		end
		local prompt = b:FindFirstChildOfClass("ProximityPrompt")
		if prompt and prompt:GetAttribute("Cost") then
			baseCost[prompt] = prompt:GetAttribute("Cost")
		end
		if prompt then
			baseLabel[prompt] = prompt:GetAttribute("Label")
			b:GetAttributeChangedSignal("NeedsPower"):Connect(Unlocks.refreshPower)
			prompt.Triggered:Connect(function(player)
				buy(player, b, prompt)
			end)
			DevPrompt.register(prompt, function(player) -- Studio test hook: workspace attr DevPrompt = "<buyable name>"
				buy(player, b, prompt)
			end)
		end
	end
	-- wall buys (WallBuys service) take the Clearance discount too
	for _, prompt in level.WallBuys:GetDescendants() do
		if prompt:IsA("ProximityPrompt") then
			baseCost[prompt] = prompt:GetAttribute("Cost")
			baseRefill[prompt] = prompt:GetAttribute("Refill")
		end
	end
	workspace:GetAttributeChangedSignal("Power"):Connect(Unlocks.refreshPower)
	Unlocks.reset()
end

return Unlocks
