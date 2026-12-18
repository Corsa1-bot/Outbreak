-- Map 3 (The Lab) station bits built by Build/LabRework, live only when LabHooks.on():
--   * the VAULT CELL LIFT: Structure.VaultLiftCar (built anchored at the top) is unanchored, welded to its Floor and
--     ridden on a PrismaticConstraint servo between attrs Top / Bottom (players stand on it and ride with it). Prompts:
--     Structure.LiftCallTop, Structure.LiftCallBottom (call it to you), the car's LiftCarPanel (send it). A ride takes
--     ~RIDE s; it waits DWELL s before it answers again.
--   * the door status lamps (tag LabDoorLamp, attr Target = a buy door's Structure model, or Hook = a story door's hook):
--     red while shut, green once its Seal stops colliding / the hook's attr Open.
--   * the backup-power lever (Structure.LabRework.Z10.BreakerWall.PowerLever): its Arm swings down once
--     ReplicatedStorage.Lab attr LabPower leaves "off".
-- Studio: workspace attr DevLabLift = "up" | "down" sends the car (cleared after).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LabHooks = require(script.Parent.LabHooks)

local LabLift = {}

local RIDE, DWELL = 6, 1.5
local GREEN, RED = Color3.fromRGB(70, 230, 110), Color3.fromRGB(220, 50, 36)

local level: Model
local car: Model?
local prism: PrismaticConstraint?
local atTop = true
local busy = false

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
	task.spawn(function() -- the hoist ropes follow the car (drum -> its crosshead)
		local base = car and car.PrimaryPart
		local cables = CollectionService:GetTagged("LabLiftCable")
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
			RunService.Heartbeat:Wait()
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

local function prompt(parent: BasePart, action: string, onUse: () -> ())
	local p = Instance.new("ProximityPrompt")
	p.ActionText, p.ObjectText = action, "VAULT CELL LIFT"
	p.HoldDuration, p.MaxActivationDistance, p.RequiresLineOfSight = 0.3, 9, false
	p.Triggered:Connect(onUse)
	p.Parent = parent
	return p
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
			pp.ActionText = if car and car:GetAttribute("AtTop") then "GO DOWN" else "GO UP"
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

local function lever()
	local state = ReplicatedStorage:WaitForChild("Lab", 30)
	local rework = level:FindFirstChild("Structure") and level.Structure:FindFirstChild("LabRework")
	local m = rework and rework:FindFirstChild("PowerLever", true)
	local arm = m and m:FindFirstChild("Arm") :: Model?
	local pivot = m and m:GetAttribute("Pivot") :: CFrame?
	if not (state and arm and pivot) then
		return
	end
	local function set()
		local on = state:GetAttribute("LabPower")
		if on and on ~= "off" then
			local v = Instance.new("CFrameValue")
			v.Value = CFrame.identity
			v.Changed:Connect(function(cf)
				local rel = pivot * cf
				arm:PivotTo(rel)
			end)
			arm:PivotTo(pivot)
			TweenService:Create(v, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Value = CFrame.Angles(0, 0, math.rad(-150)) }):Play()
			return true
		end
		return false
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
	task.spawn(lamps)
	task.spawn(lever)
	workspace:GetAttributeChangedSignal("DevLabLift"):Connect(function()
		local v = workspace:GetAttribute("DevLabLift")
		if v == "up" or v == "down" then
			busy = false
			send(v == "up")
			workspace:SetAttribute("DevLabLift", nil)
		end
	end)
end

return LabLift
