-- Map 1 (Last Stop) radio tower, client side (server Services/RadioTower, Config/RadioTower; HUD UI/KeyTracker; the
-- choice UI/EndChoice). Marker convention in the server file's header (Root attachments + named lamp MeshParts).
--   Pickups in Level1.TowerParts turn, bob and hum (World/PickupSpin, shared with Map 2's key parts).
--   Remote RadioTower news: a boss drop / a pickup / an install = a toast + chime; "Locked" = the fuse box refused (no
--     power / no parts) for this player only; "Live" = the ACTIVATION SEQUENCE (Config.ActivateTime s); a late joiner
--     to a live tower gets its lights on straight away.
--   ACTIVATION (minimal stub): a spark + zap at SparkWire, then CableRun1..5 -> TopSpark light up one after another
--     (a short-lived Neon bolt segment each), then PanelLamp, Lens1..8 bottom to top and the Beacon come on (Neon +
--     PointLight, the beacon pulsing).
--   TODO(vfx): the big pass with the dawn-vfx skill (layered lightning climbing the cable runs: core -> glow -> body ->
--     haze -> particles, spark showers at SparkWire + TopSpark, the beacon's flare + light sweep, sound bed). Replace
--     bolt() / lightUp() below; keep the timing contract (sequence <= Config.ActivateTime s, lamps stay on after).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.RadioTower)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Notice = require(script.Parent.Parent.UI.Notice)
local Net = require(script.Parent.Parent.Net)
local PickupSpin = require(script.Parent.PickupSpin)

local player = Players.LocalPlayer
local BOLT = Color3.fromRGB(170, 215, 255)
local BEACON = Color3.fromRGB(255, 40, 30)
local LENS = Color3.fromRGB(255, 70, 50)
local PANEL = Color3.fromRGB(255, 176, 90)

local RadioTower = {}
local level: Model
local state: Folder
local lit = false
local beacon: BasePart?
local orig = {} -- [lamp] = { Material, Color } before it was lit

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

local function lightUp(p: BasePart?, color: Color3, range: number)
	if not p then
		return
	end
	if not orig[p] then
		orig[p] = { p.Material, p.Color }
	end
	p.Material = Enum.Material.Neon
	p.Color = color
	if not p:FindFirstChild("TowerLight") then
		local l = Instance.new("PointLight")
		l.Name = "TowerLight"
		l.Color, l.Brightness, l.Range, l.Shadows = color, 1.2, range, false
		l.Parent = p
	end
end

-- a short-lived bolt segment between two points
local function bolt(a: Vector3, b: Vector3)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = BOLT
	p.Size = Vector3.new(0.12, 0.12, len)
	p.CFrame = CFrame.lookAt(mid, b)
	p.Parent = workspace
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = BOLT, 2, 10, false
	l.Parent = p
	task.delay(0.35, function()
		p:Destroy()
	end)
end

local function allOn(t: Model)
	lit = true
	lightUp(lamp(t, "PanelLamp"), PANEL, 6)
	for n = 1, 8 do
		lightUp(lamp(t, "Lens" .. n), LENS, 8)
	end
	beacon = lamp(t, "Beacon")
	lightUp(beacon, BEACON, 22)
end

local function activate()
	local t = tower()
	if not t or lit then
		return
	end
	local spark = marker(t, "SparkWire")
	if spark then
		Sfx.play("PowerSparks", spark)
		Sfx.play("ElecZap", spark)
	end
	-- the climb: the box -> CableRun1..5 -> TopSpark, ~0.5 s a leg
	local path = { spark }
	for n = 1, 5 do
		table.insert(path, marker(t, "CableRun" .. n))
	end
	table.insert(path, marker(t, "TopSpark"))
	local legs = {}
	for i = 1, #path - 1 do
		if path[i] and path[i + 1] then
			table.insert(legs, { path[i], path[i + 1] })
		end
	end
	for _, leg in legs do
		bolt(leg[1], leg[2])
		Sfx.play("ArcZap", leg[2])
		task.wait(0.5)
	end
	local top = marker(t, "TopSpark")
	if top then
		Sfx.play("ElecZap", top)
	end
	lightUp(lamp(t, "PanelLamp"), PANEL, 6)
	for n = 1, 8 do
		lightUp(lamp(t, "Lens" .. n), LENS, 8)
		task.wait(0.15)
	end
	allOn(t)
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
		task.spawn(activate)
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
	-- a late joiner to a live tower: the lights are already on
	task.spawn(function()
		task.wait(2)
		local t = tower()
		if t and state:GetAttribute("Stage") == "live" and not lit then
			allOn(t)
		end
	end)
	-- a new match darkens it again (the server resets Stage to "parts")
	state:GetAttributeChangedSignal("Stage"):Connect(function()
		local t = tower()
		if state:GetAttribute("Stage") ~= "live" and lit and t then
			lit = false
			beacon = nil
			for p, look in orig do
				p.Material, p.Color = look[1], look[2]
				local l = p:FindFirstChild("TowerLight")
				if l then
					l:Destroy()
				end
			end
			table.clear(orig)
		end
	end)
	RunService.Heartbeat:Connect(function()
		if beacon then
			local l = beacon:FindFirstChild("TowerLight") :: PointLight?
			if l then
				l.Brightness = 0.6 + 1.4 * (0.5 + 0.5 * math.sin(os.clock() * 4))
			end
		end
	end)
end

return RadioTower
