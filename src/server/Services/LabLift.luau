-- Map 3 (The Lab) station bits built by Build/LabRework, live only when LabHooks.on():
--   * the VAULT CELL LIFT (the only way into the pit since the map3 published review): Structure.VaultLiftCar (built
--     anchored at the top) is unanchored, welded to its Floor and ridden on a PrismaticConstraint servo between attrs
--     Top / Bottom (players stand on it and ride with it). Prompts: LiftCallTop, LiftCallBottom (call it to you), the
--     car's LiftCarPanel (send it). A ride takes ~RIDE s; it waits DWELL s before it answers again. Its gates (tag
--     LabLiftCarGate: Shut / Open sets) shut while it rides; the landing face's gate opens at each stop. The
--     counterweight (tag LabLiftCounterweight) rides opposite the car.
--   * LOCKED until the backup power is on (ReplicatedStorage.Lab LabPower ~= "off") AND the HOIST BRAKES are released:
--     three brake stands round the pit deck (tag LabLiftBrake, a "RELEASE BRAKE" prompt each); the first throw starts a
--     BRAKE_WINDOW s clock; all three in time = unlocked (the call buttons + ready lamps go green, for good); the clock
--     runs out = every brake clamps back on (model attr Thrown false, ResetAt = server time: client World/Lab hisses).
--     Each throw: the lever swings down, its lamps (tag LabLiftBrakeLamp, attr Brake) go green, attr Thrown = true
--     (client clunk).
--   * the door status lamps (tag LabDoorLamp, attr Target = a buy door's Structure model, or Hook = a story door's hook):
--     red while shut, green once its Seal stops colliding / the hook's attr Open.
--   * the backup-power lever: the shared Build/PowerBox's "PowerLever" on the Power Station wall swings down (and
--     workspace attr PowerLeverAt is stamped: client World/PowerOn clunk + sparks) once LabPower leaves "off".
-- Studio: workspace attr DevLabLift = "up" | "down" sends the car, "unlock" skips the power + brakes (cleared after).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LabHooks = require(script.Parent.LabHooks)
local DevPrompt = require(script.Parent.DevPrompt)

local LabLift = {}

local RIDE, DWELL = 6, 1.5
local BRAKE_WINDOW = 20
local GREEN, RED, AMBER = Color3.fromRGB(70, 230, 110), Color3.fromRGB(220, 50, 36), Color3.fromRGB(255, 160, 40)

local level: Model
local car: Model?
local prism: PrismaticConstraint?
local atTop = true
local busy = false
local unlocked = false
local powered = false
local onUnlock: { () -> () } = {}
local liftPrompts: { ProximityPrompt } = {}

local function setLamp(p: Instance, c: Color3)
	if p:IsA("BasePart") then
		p.Color = c
		local l = p:FindFirstChildOfClass("PointLight")
		if l then
			l.Color = c
		end
	end
end

-- the car's gates: shut (riding / locked) or the face toward the landing open (+1: the deck side at the top, -1: the
-- pit side at the bottom)
local function carGates(openFace: number?)
	for _, g in CollectionService:GetTagged("LabLiftCarGate") do
		if not (car and g:IsDescendantOf(car)) then
			continue
		end
		local open = openFace ~= nil and g:GetAttribute("Face") == openFace
		for _, set in g:GetChildren() do
			local show = (set.Name == "Open") == open
			for _, p in set:GetDescendants() do
				if p:IsA("BasePart") then
					if p.Name == "GateCol" then
						p.CanCollide = show
					else
						p.Transparency = if show then 0 else 1
					end
				end
			end
		end
	end
end

-- the top landing's gate (Build/LabRework: tag LabLiftLandingGate): open only while the car stands at the top
local function landing(open: boolean)
	for _, g in CollectionService:GetTagged("LabLiftLandingGate") do
		for _, p in g:GetChildren() do
			if p:IsA("BasePart") then
				if p.Name == "GateCol" then
					p.CanCollide = not open
				else
					p.Transparency = if open then 1 else 0
				end
			end
		end
	end
end

local function send(top: boolean)
	if busy or not prism or not car or top == atTop then
		return
	end
	busy = true
	atTop = top
	prism.TargetPosition = if top then 0 else -((car:GetAttribute("Top") :: number) - (car:GetAttribute("Bottom") :: number))
	car:SetAttribute("Moving", true)
	landing(false) -- (the car leaves the top or is called away: the landing gate shuts first)
	carGates(nil)
	task.spawn(function() -- the hoist ropes follow the car (drum -> its crosshead), the counterweight rides opposite
		local base = car and car.PrimaryPart
		local cables = CollectionService:GetTagged("LabLiftCable")
		local cws = CollectionService:GetTagged("LabLiftCounterweight")
		local cwRopes = CollectionService:GetTagged("LabLiftCwRope")
		local topY, botY = (car :: Model):GetAttribute("Top") :: number, (car :: Model):GetAttribute("Bottom") :: number
		local t0 = os.clock()
		while base and os.clock() - t0 < RIDE + DWELL do
			local foot = base.Position.Y + 0.15 + 7.6
			for _, c in cables do
				local top = c:GetAttribute("Top") :: number?
				if top and c:IsA("BasePart") then
					local l = math.max(0.2, top - foot)
					c.Size = Vector3.new(c.Size.X, l, c.Size.Z)
					c.CFrame = CFrame.new(c.Position.X, foot + l / 2, c.Position.Z)
				end
			end
			local f = math.clamp((base.Position.Y + 0.15 - botY) / math.max(1, topY - botY), 0, 1)
			for _, w in cws do
				local lo, hi = w:GetAttribute("Low") :: number?, w:GetAttribute("High") :: number?
				if w:IsA("Model") and lo and hi then
					local p = w:GetPivot()
					local y = lo + (1 - f) * (hi - lo)
					w:PivotTo(CFrame.new(p.X, y, p.Z) * p.Rotation)
					for _, r in cwRopes do
						local top = r:GetAttribute("Top") :: number?
						if top and r:IsA("BasePart") then
							local l = math.max(0.2, top - (y + 2.2))
							r.Size = Vector3.new(r.Size.X, l, r.Size.Z)
							r.CFrame = CFrame.new(r.Position.X, y + 2.2 + l / 2, r.Position.Z)
						end
					end
				end
			end
			RunService.Heartbeat:Wait()
		end
	end)
	task.delay(RIDE, function()
		if car then
			carGates(if atTop then 1 else -1)
		end
	end)
	task.delay(RIDE + DWELL, function()
		busy = false
		if car then
			car:SetAttribute("Moving", false)
			car:SetAttribute("AtTop", atTop)
			landing(atTop)
		end
	end)
end

local function lockText(): string
	return if powered then "RELEASE THE 3 HOIST BRAKES" else "NEEDS BACKUP POWER"
end
local function prompt(parent: BasePart, action: string, onUse: () -> ())
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText = if unlocked then action else lockText(), "VAULT CELL LIFT"
	p.HoldDuration, p.MaxActivationDistance, p.RequiresLineOfSight = 0.3, 9, false
	p:SetAttribute("Action", action)
	p.Triggered:Connect(function()
		if unlocked then
			onUse()
		end
	end)
	p.Parent = parent
	table.insert(liftPrompts, p)
	table.insert(onUnlock, function()
		p.ActionText = p:GetAttribute("Action") :: string
	end)
	return p
end

local function unlock(why: string)
	if unlocked then
		return
	end
	unlocked = true
	for _, l in CollectionService:GetTagged("LabLiftReadyLamp") do
		setLamp(l, GREEN)
	end
	for _, l in CollectionService:GetTagged("LabLiftBrakeLamp") do
		setLamp(l, GREEN)
	end
	for _, f in onUnlock do
		f()
	end
	print("[LabLift] unlocked (" .. why .. ")")
end

-- the HOIST BRAKES (tag LabLiftBrake: Arm model pivoted at its hinge, BrakeHandle part, attr Brake = 1..3)
local function brakes()
	local list = CollectionService:GetTagged("LabLiftBrake")
	local thrown: { [number]: boolean } = {}
	local deadline: number? = nil
	local home: { [Model]: CFrame } = {}
	local prompts: { ProximityPrompt } = {}
	local function swing(m: Model, down: boolean)
		local arm = m:FindFirstChild("Arm") :: Model?
		if not arm then
			return
		end
		home[m] = home[m] or arm:GetPivot()
		local from = arm:GetPivot()
		local to = if down then home[m] * CFrame.Angles(math.rad(-100), 0, 0) else home[m]
		task.spawn(function()
			local t0 = os.clock()
			while true do
				local a = math.min(1, (os.clock() - t0) / (if down then 0.3 else 0.6))
				arm:PivotTo(from:Lerp(to, a * a * (3 - 2 * a)))
				if a >= 1 then
					break
				end
				task.wait()
			end
		end)
	end
	local function lamps(k: number, on: boolean)
		for _, l in CollectionService:GetTagged("LabLiftBrakeLamp") do
			if l:GetAttribute("Brake") == k then
				setLamp(l, if on then GREEN else RED)
			end
		end
	end
	local function text()
		local n = 0
		for _, v in thrown do
			if v then
				n += 1
			end
		end
		for _, p in prompts do
			p.Enabled = powered and not unlocked and not thrown[p:GetAttribute("Brake") :: number]
			p.ObjectText = if deadline then ("HOIST BRAKE  %d/3  %ds"):format(n, math.max(0, math.ceil(deadline - os.clock()))) else "HOIST BRAKE  (ALL 3 IN 20 s)"
		end
		return n
	end
	for _, m in list do
		local k = m:GetAttribute("Brake") :: number
		local h = m:FindFirstChild("BrakeHandle") :: BasePart?
		if not (h and k) then
			continue
		end
		local p = Instance.new("ProximityPrompt")
		p.ActionText, p.ObjectText = "RELEASE BRAKE", "HOIST BRAKE"
		p.HoldDuration, p.MaxActivationDistance, p.RequiresLineOfSight = 0.2, 8, false
		p:SetAttribute("Brake", k)
		p.Enabled = false
		p.Parent = h
		table.insert(prompts, p)
		local function throw()
			if unlocked or not powered or thrown[k] then
				return
			end
			thrown[k] = true
			m:SetAttribute("Thrown", true)
			swing(m, true)
			lamps(k, true)
			if not deadline then
				deadline = os.clock() + BRAKE_WINDOW
				local my = deadline
				task.spawn(function()
					while deadline == my and not unlocked do
						text()
						if os.clock() >= my then -- out of time: every brake clamps back on with a hiss
							deadline = nil
							for _, mm in list do
								local kk = mm:GetAttribute("Brake") :: number
								if thrown[kk] then
									thrown[kk] = false
									swing(mm, false)
									lamps(kk, false)
								end
								mm:SetAttribute("Thrown", false)
								mm:SetAttribute("ResetAt", workspace:GetServerTimeNow())
							end
							text()
							break
						end
						task.wait(0.25)
					end
				end)
			end
			if text() >= #prompts then
				deadline = nil
				unlock("hoist brakes released")
				text()
			end
		end
		p.Triggered:Connect(throw)
		DevPrompt.register(p, throw) -- (Studio: workspace DevPrompt = "HoistBrake<k>")
	end
	table.insert(onUnlock, function()
		for _, m in list do
			if not m:GetAttribute("Thrown") then
				m:SetAttribute("Thrown", true)
				swing(m, true)
			end
		end
		text()
	end)
	local state = ReplicatedStorage:WaitForChild("Lab", 30)
	local function power()
		local on = state and state:GetAttribute("LabPower")
		powered = on ~= nil and on ~= "off"
		text()
		if not unlocked then
			for _, p in liftPrompts do
				p.ActionText = lockText()
			end
		end
	end
	if state then
		state:GetAttributeChangedSignal("LabPower"):Connect(power)
	end
	power()
	return function()
		return #prompts
	end
end

local function rig()
	local structure = level:FindFirstChild("Structure")
	car = structure and structure:FindFirstChild("VaultLiftCar") :: Model?
	if not car then
		warn("[LabLift] no Structure.VaultLiftCar: the lift stays put")
		return
	end
	local base = car.PrimaryPart or car:FindFirstChild("Floor") :: BasePart
	local top, bottom = car:GetAttribute("Top") :: number, car:GetAttribute("Bottom") :: number
	-- the rail: an anchored anchor part at the car's top position, the constraint's axis = world down (its -Y)
	local anchor = Instance.new("Part")
	anchor.Name = "VaultLiftRail"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.Transparency = true, false, false, false, 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.CFrame = CFrame.new(base.Position) * CFrame.Angles(0, 0, math.rad(90)) -- local X = world +Y
	anchor.Parent = car
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = anchor, base
	a1.CFrame = base.CFrame:ToObjectSpace(anchor.CFrame)
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") and p ~= base and p ~= anchor then
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = base, p
			w.Parent = p
			p.Anchored = false
			p.Massless = true
		end
	end
	local c = Instance.new("PrismaticConstraint")
	c.Attachment0, c.Attachment1 = a0, a1
	c.ActuatorType = Enum.ActuatorType.Servo
	c.LimitsEnabled = true
	c.LowerLimit, c.UpperLimit = -(top - bottom) - 0.05, 0.05
	c.Speed = (top - bottom) / RIDE
	c.ServoMaxForce = 4e6
	c.LinearResponsiveness = 45
	c.TargetPosition = 0
	c.Parent = car
	prism = c
	base.Anchored = false
	base:SetNetworkOwner(nil)
	car:SetAttribute("AtTop", true)
	carGates(1)
	landing(true)
	for _, l in CollectionService:GetTagged("LabLiftReadyLamp") do
		setLamp(l, RED)
	end
	local function call(top: boolean): () -> ()
		return function()
			send(top)
		end
	end
	local t = structure:FindFirstChild("LiftCallTop", true)
	if t and t:IsA("BasePart") then
		prompt(t, "CALL LIFT", call(true))
	end
	local b = structure:FindFirstChild("LiftCallBottom", true)
	if b and b:IsA("BasePart") then
		prompt(b, "CALL LIFT", call(false))
	end
	local panel = car:FindFirstChild("LiftCarPanel", true)
	if panel and panel:IsA("BasePart") then
		local pp = prompt(panel, "GO DOWN", function()
			send(not atTop)
		end)
		car:GetAttributeChangedSignal("AtTop"):Connect(function()
			pp:SetAttribute("Action", if car and car:GetAttribute("AtTop") then "GO DOWN" else "GO UP")
			if unlocked then
				pp.ActionText = pp:GetAttribute("Action") :: string
			end
		end)
	end
	print(("[LabLift] the Vault Cell lift is live (%g -> %g)"):format(top, bottom))
end

-- the door lamps: poll (doors open rarely; ~40 lamps)
local function lamps()
	local structure = level:FindFirstChild("Structure")
	local hooks = level:FindFirstChild("LabHooks")
	local done = {}
	while true do
		for _, lamp in CollectionService:GetTagged("LabDoorLamp") do
			if done[lamp] or not lamp:IsDescendantOf(level) then
				continue
			end
			local open = false
			local target = lamp:GetAttribute("Target")
			local hook = lamp:GetAttribute("Hook")
			if target and structure then
				local m = structure:FindFirstChild(target)
				local seal = m and m:FindFirstChild("Seal")
				open = m == nil or (seal ~= nil and seal:IsA("BasePart") and not seal.CanCollide)
			elseif hook and hooks then
				local h = hooks:FindFirstChild(hook)
				open = h ~= nil and h:GetAttribute("Open") == true
				-- a story door its boss has unlocked (Services/Lab Ready): amber until someone opens it at its panel
				local tint = if h ~= nil and h:GetAttribute("Ready") == true and not open then AMBER else RED
				if lamp.Color ~= tint and not open then
					lamp.Color = tint
					local l = lamp:FindFirstChildOfClass("PointLight")
					if l then
						l.Color = tint
					end
				end
			end
			if open then
				done[lamp] = true
				lamp.Color = GREEN
				local l = lamp:FindFirstChildOfClass("PointLight")
				if l then
					l.Color = GREEN
				end
			end
		end
		task.wait(1)
	end
end

-- the backup-power lever: the shared PowerBox's "PowerLever" (pivot = its hinge; rebuilt from the kit by Unlocks at the
-- start, so it is looked up when the power comes on), pulled down like Services/Unlocks.flipLever (0.4 s, smoothstep,
-- -110 deg about its local Z) with PowerLeverAt stamped for the client's clunk + sparks
local function lever()
	local state = ReplicatedStorage:WaitForChild("Lab", 30)
	if not state then
		return
	end
	local function set(): boolean
		local on = state:GetAttribute("LabPower")
		if not (on and on ~= "off") then
			return false
		end
		local m = level:FindFirstChild("PowerLever", true) :: Model?
		workspace:SetAttribute("PowerLeverAt", workspace:GetServerTimeNow())
		if m and m:IsA("Model") then
			local home = m:GetPivot()
			task.spawn(function()
				local t0 = os.clock()
				while true do
					local a = math.min(1, (os.clock() - t0) / 0.4)
					local e = a * a * (3 - 2 * a)
					local bounce = if a >= 1 then 0 else math.sin(a * math.pi) * 0.04
					m:PivotTo(home * CFrame.Angles(0, 0, math.rad(-110) * e - bounce))
					if a >= 1 then
						break
					end
					task.wait()
				end
			end)
		end
		return true
	end
	if not set() then
		local c
		c = state:GetAttributeChangedSignal("LabPower"):Connect(function()
			if set() then
				c:Disconnect()
			end
		end)
	end
end

function LabLift.start()
	if not LabHooks.on() then
		return
	end
	level = LabHooks.level()
	rig()
	task.spawn(brakes)
	task.spawn(lamps)
	task.spawn(lever)
	workspace:GetAttributeChangedSignal("DevLabLift"):Connect(function()
		local v = workspace:GetAttribute("DevLabLift")
		if v == "up" or v == "down" then
			busy = false
			send(v == "up")
			workspace:SetAttribute("DevLabLift", nil)
		elseif v == "unlock" then
			unlock("DevLabLift")
			workspace:SetAttribute("DevLabLift", nil)
		end
	end)
end

return LabLift
