-- Map 2 (Blackwell) objective radio: the Evac Command calls that tie a run together (user 2026-12-14), script in
-- Config/Radio (readable copy maps/Blackwell/RADIO_SCRIPT.md). Watches the run's own state, so every path (the real
-- pickups, boss drops, the lever, the Dev hooks) gets the same calls:
--   workspace FusesFound reaches FusesNeed      -> Fuses   ("get to the generator room, throw the switch")
--   workspace Power turns on                     -> Power   (the office opens, the seal, the bosses carry the rest)
--   ReplicatedStorage.WardenKey <Piece> = World  -> LootBlade / LootChip / LootCore (a boss dropped its part)
--   <Piece> = Have (counted once per frame)      -> 4/4 Whole; 3/4 Last<missing piece>; the Seal at 1-2/4 Seal
--   workspace SealOpenAt (fresh)                 -> SubB    (the Patient died, Sub-Level B is open)
-- Remote "Radio" { key } to everyone in the match; the client (World/Radio -> UI/RoundIntro.radio) queues them so two
-- never overlap. Each call plays once a match (GameState leaving Playing clears the list). The round-1 intro
-- is the client's own (UI/RoundIntro, Config/Radio Lines.Intro). The watchers above: only on Level1 attr Map =
-- "Blackwell". Radio.say(key) works on every map: Map 1's radio tower calls (Ls*) come from Services/RadioTower and
-- Services/EndChoice.
-- Studio hook: workspace attr DevRadio = "<key>" plays that call for everyone now (no once-a-match check).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Radio)
local KeyConfig = require(ReplicatedStorage.Shared.Config.WardenKey)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Radio = {}
local said = {} -- [key] = true once played this match
local had = {} -- [piece] = last seen state ("" | "World" | "Have")

local function playing(): boolean
	return workspace:GetAttribute("GameState") == "Playing"
end

local function send(key: string)
	print(("[Radio] %s"):format(key))
	Remotes.get("Radio"):FireAllClients({ key = key })
end

-- a call, once a match, after its Delay (still in a running match then)
function Radio.say(key: string)
	local line = Config.Lines[key]
	if not line or said[key] or not playing() then
		return
	end
	said[key] = true
	task.delay(line.Delay or 0, function()
		if playing() then
			send(key)
		end
	end)
end

-- pickups counted after the frame's changes settle (a Dev "win" ticks several at once: one call, not three)
local countQueued = false
local function countParts(state: Folder, newly: { [string]: boolean })
	local n, missing = 0, nil
	for _, piece in KeyConfig.Parts do
		if state:GetAttribute(piece) == "Have" then
			n += 1
		else
			missing = piece
		end
	end
	if n >= #KeyConfig.Parts then
		Radio.say("Whole")
	elseif n == #KeyConfig.Parts - 1 then
		Radio.say(Config.LastBy[missing] or "LastPart")
	elseif newly.Seal then
		Radio.say("Seal")
	end
end

local function watchKey(state: Folder)
	local newly = {}
	for _, piece in KeyConfig.Parts do
		had[piece] = state:GetAttribute(piece) or ""
		state:GetAttributeChangedSignal(piece):Connect(function()
			local now = state:GetAttribute(piece) or ""
			local before = had[piece]
			had[piece] = now
			if now == "World" and before == "" and Config.LootBy[piece] then
				Radio.say(Config.LootBy[piece]) -- a boss drop (the Seal lies on the desk from the start: no call)
			elseif now == "Have" and before ~= "Have" then
				newly[piece] = true
				if not countQueued then
					countQueued = true
					task.defer(function()
						countQueued = false
						countParts(state, newly)
						table.clear(newly)
					end)
				end
			end
		end)
	end
end

-- Map 2's own watchers (fuses, power, key parts, the seal)
local function watchBlackwell()
	local fuses = workspace:GetAttribute("FusesFound") or 0
	workspace:GetAttributeChangedSignal("FusesFound"):Connect(function()
		local n = workspace:GetAttribute("FusesFound") or 0
		local need = workspace:GetAttribute("FusesNeed") or 0
		if need > 0 and n >= need and fuses < need then
			Radio.say("Fuses")
		end
		fuses = n
	end)
	workspace:GetAttributeChangedSignal("Power"):Connect(function()
		if workspace:GetAttribute("Power") == true then
			Radio.say("Power")
		end
	end)
	workspace:GetAttributeChangedSignal("SealOpenAt"):Connect(function()
		local at = workspace:GetAttribute("SealOpenAt")
		if type(at) == "number" and workspace:GetServerTimeNow() - at < 3 then
			Radio.say("SubB")
		end
	end)
	task.spawn(function()
		local state = ReplicatedStorage:WaitForChild("WardenKey", 30)
		if state then
			watchKey(state :: Folder)
		end
	end)
end

function Radio.start()
	local level = workspace:WaitForChild("Map"):WaitForChild("Level1")
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if workspace:GetAttribute("GameState") ~= "Playing" then
			table.clear(said) -- the match is over: the next one hears every call again
		end
	end)
	if level:GetAttribute("Map") == "Blackwell" then
		watchBlackwell()
	end
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevRadio"):Connect(function()
			local key = workspace:GetAttribute("DevRadio")
			if type(key) == "string" and key ~= "" then
				workspace:SetAttribute("DevRadio", nil)
				if Config.Lines[key] then
					send(key)
				else
					warn("[Radio] DevRadio: no line " .. key)
				end
			end
		end)
	end
end

return Radio
