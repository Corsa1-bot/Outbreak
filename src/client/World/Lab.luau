-- Map 3 (The Lab) objective chain, client side (server Services/Lab, Config/Lab; the marker, timers + HUD objective line:
-- World/LabGuide; the lift ending: World/LabEnding). Only when ReplicatedStorage.Lab attr On (Level1 Map = "Lab").
--   news (remote "Lab"): toasts / banners + chimes for every step, the per-player "needs" notes;
--   lying items (Level1.LabItems) turn + hum (World/PickupSpin; outlines: World/ItemGlow);
--   CONTAINMENT boards: a SurfaceGui on every Board hook (Level1.LabHooks, Kind "Board"): CONTAINMENT n%, a bar,
--     RESTRAINTS n/6 (attrs Containment / Restraints), cold cyan -> amber -> red as it falls;
--   the heartbeat: a sub-bass lub-dub (Config/Sounds LowHeart) at attr Bpm, louder by round; a spike at the backup
--     switchover (SwitchAt); STOPS after round 24 (HeartStopAt) for Config.Heart.Silence s; round 25 opens on one beat
--     at full volume;
--   breaches (attr Breach = zone, BreachAt): the containment klaxon for Breach.Time s (quieter outside the zone) and an
--     amber pulse on the screen while you stand in that zone (its Structure Bounds box);
--   light groups: Lights under any Level1 instance with attr LightGroup (or attr Group under Level1.Lights, BuildLab) follow attr LabPower (Config.LightGroups).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Lab)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Notice = require(script.Parent.Parent.UI.Notice)
local VaultBanner = require(script.Parent.Parent.UI.VaultBanner)
local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local Net = require(script.Parent.Parent.Net)
local PickupSpin = require(script.Parent.PickupSpin)

local player = Players.LocalPlayer
local RED = Color3.fromRGB(198, 36, 32)
local CYAN = Color3.fromRGB(150, 236, 255)
local AMBER = Color3.fromRGB(255, 176, 84)

local Lab = {}
local state: Folder
local level: Instance

local function inMatch(): boolean
	return not player:GetAttribute("InMenu") and workspace:GetAttribute("GameState") == "Playing"
end

local function itemName(kind: string?): string
	local it = kind and Config.Items[kind]
	return if it then it.Name else "ITEM"
end

local function banner(caption: string, headline: string, byline: string, color: Color3?, sounds: { string }?)
	VaultBanner.show({ caption = caption, headline = headline, byline = byline, color = color or CYAN, sounds = sounds })
end

-- ---------------------------------------------------------------- news
local function onNews(data)
	if type(data) ~= "table" or player:GetAttribute("InMenu") then
		return
	end
	local k = data.kind
	if k == "Need" then
		Notice.toast(tostring(data.text), true)
	elseif k == "HandsFull" then
		Notice.toast("YOUR HANDS ARE FULL", true)
	elseif k == "Picked" then
		local mine = data.by == player.DisplayName
		Notice.toast(if mine and Config.Items[data.item].Carried then ("YOU CARRY THE %s"):format(itemName(data.item))
			else ("%s  ✓  %s"):format(itemName(data.item), tostring(data.by)), false)
		Sfx.play("KeyPickup")
	elseif k == "Dropped" then
		Notice.toast(("%s DROPPED THE %s"):format(tostring(data.by), itemName(data.item)), true)
	elseif k == "Loot" then
		Notice.toast(("THE %s FELL: PICK IT UP"):format(itemName(data.item)), false)
		Sfx.play("PickupDing")
	elseif k == "CellIn" then
		Notice.toast(("COOLANT CELL %d/%d"):format(data.n or 0, Config.Cells.Count), false)
		Sfx.play("KeyPickup")
	elseif k == "Backup" then
		banner("BACKUP POWER", "THE LIGHTS ARE BACK", "THE SERVER ROOM CAN BE OPENED")
	elseif k == "Upload" then
		Notice.toast(("UPLOAD STARTED: %s  ·  STAY CLOSE"):format(tostring(data.id)), false)
	elseif k == "Uploaded" then
		Notice.toast(("UPLOAD %d/3 COMPLETE"):format(data.n or 0), false)
		Sfx.play("KeyPickup")
	elseif k == "Ring" then
		banner("UPLOAD COMPLETE", "THE BLAST DOOR OPENS", "THE EAST LONG HALL CLOSES THE RING")
	elseif k == "RodOpen" then
		Notice.toast("THE ROD BAY IS OPEN", false)
	elseif k == "Lower" then
		Notice.toast("THE ROD IS LOWERING: HOLD THE CORE", false)
	elseif k == "Full" then
		banner("FULL POWER", "THE CORE IS STABLE", "THE VAULT CELL IS ONLINE")
	elseif k == "Obs" then
		banner("SPECIMEN DOWN", "THE OBSERVATORY IS OPEN", "THE STAIR IN THE SERVER ROOM IS UNSEALED")
	elseif k == "Cut" then
		banner("REACTOR CABLES CUT", "THE FIELD IS FAILING", "CONTAINMENT ON BACKUP POWER", RED, { "VaultDoorBoom" })
	elseif k == "Clamp" then
		Notice.toast(("RESTRAINT FAILURE: %d/%d HOLDING"):format(data.left or 0, Config.ClampCount), true)
		Sfx.play("ClubClank")
	elseif k == "Breach" then
		Notice.toast(("CONTAINMENT BREACH: %s"):format(Config.ZoneNames[data.zone or 0] or "THE LAB"), true)
	elseif k == "Lift" then
		banner("SUBJECT ZERO IS DOWN", "THE LIFT HAS POWER", "TAKE THE KEYCARD TO THE FREIGHT LIFT")
	elseif k == "LiftOpen" then
		Notice.toast("KEYCARD ACCEPTED: THE LIFT IS OPEN", false)
		Sfx.play("KeyPickup")
	elseif k == "Retry" then
		banner(("ROUND %d"):format(data.round or Config.FinalRound), "SUBJECT ZERO STANDS", "THE TEAM FELL: THE ROUND STARTS OVER",
			RED, { "VaultDoorBoom" })
	end
end

-- ---------------------------------------------------------------- the containment boards
local boards = {}

local function boardColor(pct: number): Color3
	if pct >= 60 then
		return CYAN
	elseif pct >= 25 then
		return AMBER
	end
	return RED
end

local function makeBoard(hook: BasePart)
	local gui = new("SurfaceGui", {
		Name = "LabBoard", Adornee = hook, Face = Enum.NormalId.Front, LightInfluence = 0, Brightness = 1.6,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, AlwaysOnTop = false, ResetOnSpawn = false,
		ZOffset = 1, Parent = player:WaitForChild("PlayerGui"),
	})
	local bg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 12, 16), BackgroundTransparency = 0.1, BorderSizePixel = 0, Parent = gui })
	local function line(y: number, h: number, font: Font): TextLabel
		return new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromScale(0.06, y), Size = UDim2.fromScale(0.88, h), TextScaled = true,
			FontFace = font, TextColor3 = CYAN, TextXAlignment = Enum.TextXAlignment.Left, Text = "", Parent = bg,
		})
	end
	local title = line(0.06, 0.16, Theme.Body)
	title.Text = "CONTAINMENT"
	local pct = line(0.22, 0.38, Theme.Font)
	local track = new("Frame", { Position = UDim2.fromScale(0.06, 0.64), Size = UDim2.fromScale(0.88, 0.07), BackgroundColor3 = Color3.fromRGB(30, 38, 44), BorderSizePixel = 0, Parent = bg })
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = CYAN, Parent = track })
	local rest = line(0.76, 0.16, Theme.Body)
	table.insert(boards, { gui = gui, pct = pct, fill = fill, rest = rest, title = title })
end

local function drawBoards()
	local c = state:GetAttribute("Containment") or 100
	local r = state:GetAttribute("Restraints") or Config.ClampCount
	local col = boardColor(c)
	for _, b in boards do
		b.pct.Text = ("%d%%"):format(c)
		b.pct.TextColor3 = col
		b.title.TextColor3 = col
		b.fill.Size = UDim2.fromScale(math.clamp(c / 100, 0, 1), 1)
		b.fill.BackgroundColor3 = col
		b.rest.Text = ("RESTRAINTS %d/%d"):format(r, Config.ClampCount)
		b.rest.TextColor3 = if r < Config.ClampCount then RED else col
	end
end

-- ---------------------------------------------------------------- the heartbeat
local function beat(vol: number)
	local lub = Sfx.play(Config.Heart.Sound)
	if lub then
		lub.Volume *= vol
	end
	task.delay(Config.Heart.Dub, function()
		local dub = Sfx.play(Config.Heart.Sound)
		if dub then
			dub.Volume *= vol * 0.7
		end
	end)
end

local function heartLoop()
	local spikeUntil = 0
	state:GetAttributeChangedSignal("SwitchAt"):Connect(function()
		if state:GetAttribute("SwitchAt") then
			spikeUntil = os.clock() + Config.Cells.SwitchDelay + 1.5
		end
	end)
	local lastRound = workspace:GetAttribute("Round") or 0
	workspace:GetAttributeChangedSignal("Round"):Connect(function()
		local r = workspace:GetAttribute("Round") or 0
		if r == Config.FinalRound and lastRound ~= r and inMatch() then
			beat(1.6) -- the silence breaks with one beat at full volume (the breakout; LabCore takes over)
		end
		lastRound = r
	end)
	while true do
		local bpm = state:GetAttribute("Bpm") or 0
		local round = workspace:GetAttribute("Round") or 0
		local stopAt = state:GetAttribute("HeartStopAt")
		local silent = type(stopAt) == "number" and round <= Config.Heart.Stop
		local spike = os.clock() < spikeUntil
		if spike then
			bpm = 132
		end
		if bpm > 0 and inMatch() and not silent then
			local V = Config.Heart.Volume
			local k = math.clamp((round - 1) / (Config.Heart.Stop - 1), 0, 1)
			beat((V.From + (V.To - V.From) * k) * (if spike then 1.4 else 1))
			task.wait(60 / bpm)
		else
			task.wait(0.5)
		end
	end
end

-- ---------------------------------------------------------------- breaches
local tint = new("ColorCorrectionEffect", { Name = "LabBreach", Enabled = false, Parent = Lighting })

local function inZone(zone: number): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local structure = level:FindFirstChild("Structure")
	if not root or not structure then
		return false
	end
	for _, m in structure:GetChildren() do
		local b = m:GetAttribute("Zone") == zone and m:FindFirstChild("Bounds")
		if b and b:IsA("BasePart") then
			local p = b.CFrame:PointToObjectSpace(root.Position)
			if math.abs(p.X) <= b.Size.X / 2 and math.abs(p.Y) <= b.Size.Y / 2 and math.abs(p.Z) <= b.Size.Z / 2 then
				return true
			end
		end
	end
	return false
end

local function onBreach()
	local zone = state:GetAttribute("Breach")
	local at = state:GetAttribute("BreachAt")
	if type(zone) ~= "number" or type(at) ~= "number" then
		return
	end
	task.spawn(function()
		local B = Config.Breach
		local nextAlarm = 0
		while state:GetAttribute("BreachAt") == at and workspace:GetServerTimeNow() - at < B.Time do
			local here = inZone(zone)
			if os.clock() >= nextAlarm and inMatch() then
				local s = Sfx.play(B.Sound)
				if s and not here then
					s.Volume *= 0.35
				end
				nextAlarm = os.clock() + 2.4
			end
			local pulse = 0.5 + 0.5 * math.sin(os.clock() * 5)
			tint.Enabled = here and inMatch()
			tint.TintColor = Color3.new(1, 1, 1):Lerp(B.Tint, 0.25 + 0.2 * pulse)
			RunService.Heartbeat:Wait()
		end
		tint.Enabled = false
	end)
end

-- ---------------------------------------------------------------- light groups
local groups = {} -- [name] = { Light }

local function collectLights()
	table.clear(groups)
	local fixtures = level:FindFirstChild("Lights")
	for _, d in level:GetDescendants() do
		local g = d:GetAttribute("LightGroup") or (fixtures and d:IsDescendantOf(fixtures) and d:GetAttribute("Group"))
		if type(g) == "string" then
			groups[g] = groups[g] or {}
			for _, l in d:GetDescendants() do
				if l:IsA("Light") then
					table.insert(groups[g], l)
				end
			end
			if d:IsA("Light") then
				table.insert(groups[g], d)
			end
		end
	end
end

local function applyPower()
	local p = state:GetAttribute("LabPower") or "off"
	local want = Config.LightGroups[p] or Config.LightGroups.off
	for name, lights in groups do
		for _, l in lights do
			l.Enabled = want[name] == true
		end
	end
end

function Lab.start()
	local s = ReplicatedStorage:WaitForChild("Lab", 30)
	if not s or not s:GetAttribute("On") then
		return -- not Map 3
	end
	state = s :: Folder
	level = workspace:WaitForChild("Map"):WaitForChild("Level1")
	Net.on("Lab", onNews)
	task.spawn(function()
		local items = level:WaitForChild("LabItems", 30)
		if items then
			PickupSpin.watch(items)
		end
	end)
	task.spawn(function()
		local hooks = level:WaitForChild("LabHooks", 30)
		if not hooks then
			return
		end
		local made = {}
		local function add(h: Instance)
			if h:IsA("BasePart") and h:GetAttribute("Kind") == "Board" and not made[h] then
				made[h] = true
				makeBoard(h)
				drawBoards()
			end
		end
		for _, h in hooks:GetDescendants() do
			add(h)
		end
		hooks.DescendantAdded:Connect(add) -- (streamed in late)
		drawBoards()
	end)
	state:GetAttributeChangedSignal("Containment"):Connect(drawBoards)
	state:GetAttributeChangedSignal("Restraints"):Connect(drawBoards)
	state:GetAttributeChangedSignal("BreachAt"):Connect(onBreach)
	collectLights()
	applyPower()
	-- lights that stream in later join their group on the next sweep
	local dirty = false
	level.DescendantAdded:Connect(function(d)
		if d:IsA("Light") or d:GetAttribute("LightGroup") or d:GetAttribute("Group") then
			dirty = true
		end
	end)
	task.spawn(function()
		while true do
			task.wait(2)
			if dirty then
				dirty = false
				collectLights()
				applyPower()
			end
		end
	end)
	state:GetAttributeChangedSignal("LabPower"):Connect(applyPower)
	task.spawn(heartLoop)
end

return Lab
