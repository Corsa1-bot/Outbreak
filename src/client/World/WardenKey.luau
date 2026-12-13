-- Map 2 Warden's Key, client side (server Services/WardenKey, Config/WardenKey; HUD UI/KeyTracker; door World/VaultCutscene):
--   pickups in Level1.KeyParts turn slowly and bob over their spot (local only: the server never moves them) and hum;
--   remote WardenKey news: a part ticked off = a toast + chime for everyone (the HUD checklist pulses its row:
--     UI/KeyTracker); a boss drop = a toast; three in with only the core left = the radio line (UI/RoundIntro); the
--     final-round retry = a banner (UI/VaultBanner).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.WardenKey)
local KeyParts = require(ReplicatedStorage.Shared.Modules.KeyParts)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Notice = require(script.Parent.Parent.UI.Notice)
local VaultBanner = require(script.Parent.Parent.UI.VaultBanner)
local RoundIntro = require(script.Parent.Parent.UI.RoundIntro)
local Net = require(script.Parent.Parent.Net)

local player = Players.LocalPlayer
local GLOW = KeyParts.GLOW
local RED = Color3.fromRGB(198, 36, 32)

-- radio lines: no voice clip yet (RoundIntro plays the squelch + subtitles, like the seal's line)
local LINES = {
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
			m:PivotTo(s.base * CFrame.new(0, bob, 0) * CFrame.Angles(0, t * 0.9 + s.phase, 0))
		end
	end
end

-- ---------------------------------------------------------------- news

local function onNews(data)
	if type(data) ~= "table" or not inMatch() then
		return
	end
	local name = Config.Names[data.piece or ""] or ""
	if data.kind == "Found" then
		local n = data.n or 0
		Notice.toast(("%s  ✓  %d/4"):format(name, n), false)
		Sfx.play("KeyPickup")
		-- three in and only the core left: the radio points at the Warden
		if n == #Config.Parts - 1 and state and state:GetAttribute("Core") ~= "Have" then
			task.delay(2.8, function()
				if state and state:GetAttribute("Core") ~= "Have" then -- not if the core came in meanwhile (cutscene)
					RoundIntro.radio(LINES.Incomplete)
				end
			end)
		end
	elseif data.kind == "Loot" then
		Notice.toast(("THE %s FELL: PICK IT UP"):format(name), false)
		Sfx.play("PickupDing")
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
	Net.on("WardenKey", onNews)
	RunService.Heartbeat:Connect(function()
		stepPickups()
	end)
end

return WardenKey
