-- Map 2 Warden's Key, client side (server Services/WardenKey, Config/WardenKey; HUD UI/KeyTracker; door World/VaultCutscene):
--   pickups in Level1.KeyParts turn slowly and bob over their spot (local only: the server never moves them) and hum;
--   the jig (Level1 ... KeyJig): its lamp lights with power; while it assembles the key the weld arcs jump on it with a
--     hiss, a grinder scrape now and then; a zombie claw on it (JamAt) = a metal clank + a big arc; done = the key glows;
--   remote WardenKey news: banners for everyone (UI/VaultBanner), toasts (UI/Notice), radio lines (UI/RoundIntro).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.WardenKey)
local KeyParts = require(ReplicatedStorage.Shared.Modules.KeyParts)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Lightning = require(script.Parent.Parent.FX.Lightning)
local Notice = require(script.Parent.Parent.UI.Notice)
local VaultBanner = require(script.Parent.Parent.UI.VaultBanner)
local RoundIntro = require(script.Parent.Parent.UI.RoundIntro)
local Net = require(script.Parent.Parent.Net)

local player = Players.LocalPlayer
local GLOW = KeyParts.GLOW
local RED = Color3.fromRGB(198, 36, 32)

-- radio lines: no voice clip yet (RoundIntro plays the squelch + subtitles, like the seal's line)
local LINES = {
	Assembling = {
		Sound = "RadioKeyJig",
		Chunks = { { 0.2, "The jig's taking it... hold that workshop." }, { 3.0, "Every hit on that bench sets us back. Keep them off it." } },
		Words = { { 0.2, 2.7 }, { 3.0, 6.0 } },
		VoiceEnd = 6.0,
	},
	Incomplete = {
		Sound = "RadioKeyCore",
		Chunks = {
			{ 0.2, "Three of four. There's a hollow where its heart should be." },
			{ 3.6, "The Warden keeps the core on him..." },
			{ 5.8, "Down in Sub-Level B. Make him give it up." },
		},
		Words = { { 0.2, 3.3 }, { 3.6, 5.5 }, { 5.8, 8.6 } },
		VoiceEnd = 8.6,
	},
}

local WardenKey = {}
local state: Folder?
local spinning = {} -- [model] = { base = CFrame, phase = number, hum = Sound? }

local function inMatch(): boolean
	return not player:GetAttribute("InMenu")
end

-- ---------------------------------------------------------------- pickups

local function addPickup(m: Instance)
	if not m:IsA("Model") or spinning[m] then
		return
	end
	local root = m:WaitForChild("Root", 5)
	if not root or not m.Parent then
		return
	end
	spinning[m] = { base = m:GetPivot(), phase = math.random() * 6, hum = Sfx.loop("KeyHum", root) }
	m.AncestryChanged:Connect(function()
		if not m:IsDescendantOf(workspace) then
			local s = spinning[m]
			spinning[m] = nil
			if s and s.hum then
				s.hum:Destroy()
			end
		end
	end)
end

local function stepPickups()
	local cam = workspace.CurrentCamera
	local t = os.clock()
	for m, s in spinning do
		if not m.Parent then
			spinning[m] = nil
		elseif (s.base.Position - cam.CFrame.Position).Magnitude < 110 then
			local bob = math.sin(t * 1.6 + s.phase) * 0.18
			m:PivotTo(s.base * CFrame.new(0, bob, 0) * CFrame.Angles(0, t * 0.9 + s.phase, 0) * CFrame.Angles(0, 0, math.sin(t * 0.7 + s.phase) * 0.12))
		end
	end
end

-- ---------------------------------------------------------------- the jig

local jig: Model?
local weld: Sound?
local lastArc, lastGrind, lastJam = 0, 0, 0

local function findJig(): Model?
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local m = level and level:FindFirstChild("Structure") and level.Structure:FindFirstChild("KeyJig", true)
	return if m and m:IsA("Model") then m else nil
end

local function lamp()
	local m = jig
	local bulb = m and m:FindFirstChild("Lamp") :: BasePart?
	if not bulb then
		return
	end
	local power = workspace:GetAttribute("Power") == true
	bulb.Material = if power then Enum.Material.Neon else Enum.Material.Glass
	bulb.Color = if power then Color3.fromRGB(255, 170, 96) else Color3.fromRGB(60, 54, 44)
	local light = bulb:FindFirstChildOfClass("SpotLight")
	if light then
		light.Brightness = if power then 1.6 else 0
	end
end

-- a weld arc between two random points along the key in the jig (short, thin, the jig lamp flickers with it)
local function arc(big: boolean?)
	local at = jig and jig:FindFirstChild("KeyAt") :: BasePart?
	if not at then
		return
	end
	local cf = at.CFrame
	local x0 = math.random() * 3
	local a = cf * Vector3.new(x0, math.random() * 0.4 - 0.2, 0.15)
	local b = cf * Vector3.new(math.clamp(x0 + (math.random() - 0.5) * (if big then 2.4 else 1.1), -0.4, 3.3), math.random() * 0.6 - 0.3, 0.5 + math.random() * 0.4)
	Lightning.bolt(function()
		return a, b
	end, { color = if big then RED else Color3.fromRGB(255, 190, 120), time = if big then 0.3 else 0.16, width = if big then 0.45 else 0.25, forks = if big then 2 else 0, thin = not big, lamp = big, lampRange = 8 })
end

local function stepJig()
	if not jig or not jig.Parent then
		jig = findJig()
		if jig then
			lamp()
		end
		return
	end
	local assembling = state and state:GetAttribute("Stage") == "assembling"
	local running = assembling and (state :: Folder):GetAttribute("Paused") == ""
	local cam = workspace.CurrentCamera
	local near = (jig:GetPivot().Position - cam.CFrame.Position).Magnitude < 90
	if running and near then
		if not weld then
			local at = jig:FindFirstChild("KeyAt")
			weld = Sfx.loop("KeyWeld", at)
		end
		local t = os.clock()
		if t - lastArc > 0.12 + math.random() * 0.25 then
			lastArc = t
			arc(false)
		end
		if t - lastGrind > 2.2 + math.random() * 2 then
			lastGrind = t
			Sfx.play("KeyGrind", (jig:FindFirstChild("KeyAt") :: BasePart).Position)
		end
	elseif weld then
		weld:Destroy()
		weld = nil
	end
end

-- ---------------------------------------------------------------- news

local function onNews(data)
	if type(data) ~= "table" or not inMatch() then
		return
	end
	local name = Config.Names[data.piece or ""] or ""
	if data.kind == "Found" then
		VaultBanner.show({
			caption = ("THE WARDEN'S KEY  %d/4"):format(data.n or 0),
			headline = name .. " FOUND",
			byline = "BY " .. tostring(data.by or ""):upper(),
			color = GLOW,
			sounds = { "KeyPickup" },
		})
	elseif data.kind == "Loot" then
		Notice.toast(("THE %s FELL: PICK IT UP"):format(name), false)
		Sfx.play("PickupDing")
	elseif data.kind == "Dropped" then
		Notice.toast(("%s DROPPED THE %s"):format(tostring(data.by or ""):upper(), name), true)
	elseif data.kind == "Assembling" then
		VaultBanner.show({
			caption = "THE KEY JIG IS RUNNING",
			headline = "DEFEND THE WORKBENCH",
			byline = ("%d SECONDS OF WORK  ·  THEY'RE COMING FOR IT"):format(Config.AssembleTime),
			color = GLOW,
			sounds = { "VaultDoorBoom" },
			shake = true,
		})
		task.delay(4.6, RoundIntro.radio, LINES.Assembling)
	elseif data.kind == "Incomplete" then
		local at = jig and jig:FindFirstChild("KeyAt") :: BasePart?
		Sfx.play("KeyDone", at and at.Position)
		VaultBanner.show({
			caption = "THE WARDEN'S KEY  3/4",
			headline = "INCOMPLETE KEY: MISSING CORE",
			byline = "THE WARDEN CARRIES THE CORE",
			color = GLOW,
		})
		task.delay(4.8, RoundIntro.radio, LINES.Incomplete)
	elseif data.kind == "Retry" then
		VaultBanner.show({
			caption = ("ROUND %d"):format(data.round or Config.FinalRound),
			headline = "THE WARDEN STANDS",
			byline = "THE TEAM FELL: THE ROUND STARTS OVER",
			color = RED,
			sounds = { "VaultDoorBoom" },
			shake = true,
		})
	end
end

function WardenKey.start()
	state = ReplicatedStorage:WaitForChild("WardenKey", 30) :: Folder?
	if not state or not state:GetAttribute("On") then
		return -- not Map 2
	end
	local level = workspace:WaitForChild("Map"):WaitForChild("Level1")
	task.spawn(function()
		local parts = level:WaitForChild("KeyParts", 30)
		if not parts then
			return
		end
		for _, m in parts:GetChildren() do
			task.spawn(addPickup, m)
		end
		parts.ChildAdded:Connect(addPickup)
	end)
	workspace:GetAttributeChangedSignal("Power"):Connect(lamp)
	state:GetAttributeChangedSignal("JamAt"):Connect(function()
		local at = jig and jig:FindFirstChild("KeyAt") :: BasePart?
		if at and os.clock() - lastJam > 0.25 then
			lastJam = os.clock()
			Sfx.play("KeyJam", at.Position)
			arc(true)
		end
	end)
	Net.on("WardenKey", onNews)
	RunService.Heartbeat:Connect(function()
		stepPickups()
		stepJig()
	end)
end

return WardenKey
