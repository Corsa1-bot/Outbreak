-- The global ESCAPE / ENDLESS choice, map-agnostic (Config/EndChoice: the vote rule + numbers; client UI/EndChoice).
-- A map opens it when its way out is ready:
--   EndChoice.open({ map = "LastStop", title?, escapeLabel?, escapeDesc?, endlessLabel?, endlessDesc?,
--     lines = { open = <Config/Radio key>?, endless = <key>? }, onEscape = fn(), onEndless = fn()? }) -> bool
-- Every player in the match gets the screen and votes; after Config.VoteTime s (or once all voted) the rule picks:
--   ESCAPE  -> ServerStorage.Signals.EscapeCalled:Fire(map) + opts.onEscape() (the map's own escape sequence, e.g. Last
--              Stop's helicopter: Services/RadioTower). The sequence calls EndChoice.win() when it is over: Match ends
--              the run as a WIN (MatchWon, "ESCAPED!") exactly like Blackwell's vault.
--   ENDLESS -> the match goes on; rounds cleared after it pay battle pass XP x Config.EndlessXPMult (EndChoice.xpMult).
-- The horde holds still while the screen is up (Services/Freeze; an admin freeze already on is left alone).
-- State (late joiners, the UI): ReplicatedStorage.EndChoice attrs Open, EndsAt (server time), Map, Title, EscapeLabel,
--   EscapeDesc, EndlessLabel, EndlessDesc, Escape / Endless (vote counts), Voters, Result ("" | "escape" | "endless"),
--   EndlessFrom (the round the choice was made on). Player attr EndVote = "escape" | "endless" while open.
-- Remote EndChoice: client -> { vote = "escape" | "endless" }; server -> { kind = "Open" | "Result", result? }.
-- Blackwell (Map 2) still ends on its own vault cutscene (Services/WardenKey). To adopt this: in WardenKey.completeKey
--   call EndChoice.open({ map = "Blackwell", escapeDesc = "OPEN THE VAULT AND END THE RUN", onEscape = beginEnding })
--   instead of beginEnding(), and let Match stop on EndChoice.won() as it does for Last Stop.
-- Studio: driven through workspace DevTower "choice" | "escape" | "endless" (Services/RadioTower) on Last Stop, or
--   workspace attr DevChoice = "open" | "escape" | "endless" on any map (open = a test screen, no escape sequence).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config.EndChoice)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Freeze = require(script.Parent.Freeze)
local Radio = require(script.Parent.Radio)

local EndChoice = {}
local state: Folder
local current = nil -- the open choice's opts
local gen = 0
local froze = false -- we turned the freeze on (so we turn it off)
local won = false
local endlessFrom: number? = nil

local function playing(): boolean
	return workspace:GetAttribute("GameState") == "Playing"
end

local function signal(name: string): BindableEvent
	local signals = ServerStorage:FindFirstChild("Signals") or Instance.new("Folder")
	signals.Name = "Signals"
	signals.Parent = ServerStorage
	local e = signals:FindFirstChild(name) or Instance.new("BindableEvent")
	e.Name = name
	e.Parent = signals
	return e :: BindableEvent
end

local function voters(): { Player }
	return Survivors.list()
end

local function count(): (number, number, number)
	local esc, endl = 0, 0
	local list = voters()
	for _, p in list do
		local v = p:GetAttribute("EndVote")
		if v == "escape" then
			esc += 1
		elseif v == "endless" then
			endl += 1
		end
	end
	return esc, endl, #list
end

local function recount(): boolean
	local esc, endl, n = count()
	state:SetAttribute("Escape", esc)
	state:SetAttribute("Endless", endl)
	state:SetAttribute("Voters", n)
	return n > 0 and esc + endl >= n
end

local function clearVotes()
	for _, p in Players:GetPlayers() do
		p:SetAttribute("EndVote", nil)
	end
end

local function unfreeze()
	if froze then
		froze = false
		Freeze.set(false)
	end
end

local function close(my: number)
	if my ~= gen or not current then
		return
	end
	local opts = current
	current = nil
	gen += 1
	local esc, endl = count()
	local result = Config.result(esc, endl)
	state:SetAttribute("Open", false)
	state:SetAttribute("Result", result)
	clearVotes()
	unfreeze()
	Remotes.get("EndChoice"):FireAllClients({ kind = "Result", result = result, escape = esc, endless = endl })
	print(("[EndChoice] %s: escape %d, endless %d -> %s"):format(tostring(opts.map), esc, endl, result:upper()))
	if not playing() then
		return
	end
	if result == "escape" then
		signal("EscapeCalled"):Fire(opts.map)
		if opts.onEscape then
			task.spawn(opts.onEscape)
		end
	else
		endlessFrom = workspace:GetAttribute("Round") or 0
		state:SetAttribute("EndlessFrom", endlessFrom)
		if opts.lines and opts.lines.endless then
			Radio.say(opts.lines.endless)
		end
		if opts.onEndless then
			task.spawn(opts.onEndless)
		end
	end
end

-- open the choice for everyone in the match (false: not playing, already open, or already decided this match)
function EndChoice.open(opts): boolean
	if not playing() or current or won or (state:GetAttribute("Result") or "") ~= "" then
		return false
	end
	current = opts
	gen += 1
	local my = gen
	local d = Config.Defaults
	clearVotes()
	state:SetAttribute("Map", opts.map or "")
	state:SetAttribute("Title", opts.title or d.Title)
	state:SetAttribute("EscapeLabel", opts.escapeLabel or d.EscapeLabel)
	state:SetAttribute("EscapeDesc", opts.escapeDesc or d.EscapeDesc)
	state:SetAttribute("EndlessLabel", opts.endlessLabel or d.EndlessLabel)
	state:SetAttribute("EndlessDesc", opts.endlessDesc or d.EndlessDesc)
	state:SetAttribute("Result", "")
	recount()
	state:SetAttribute("EndsAt", workspace:GetServerTimeNow() + Config.VoteTime)
	state:SetAttribute("Open", true)
	if not workspace:GetAttribute("Frozen") then
		froze = Freeze.set(true) ~= false
	end
	Remotes.get("EndChoice"):FireAllClients({ kind = "Open" })
	if opts.lines and opts.lines.open then
		Radio.say(opts.lines.open)
	end
	print(("[EndChoice] open (%s): %d s to vote"):format(tostring(opts.map), Config.VoteTime))
	task.delay(Config.VoteTime, close, my)
	return true
end

function EndChoice.isOpen(): boolean
	return current ~= nil
end

-- a vote (the remote, or a Dev hook for player 1); everyone in = it closes after a beat
function EndChoice.vote(player: Player, vote: string)
	if not current or (vote ~= "escape" and vote ~= "endless") or not Survivors.isPlaying(player) then
		return
	end
	player:SetAttribute("EndVote", vote)
	if recount() then
		local my = gen
		task.delay(0.8, close, my)
	end
end

-- force the result now (Dev hooks): everyone's vote set to `vote`, then it closes
function EndChoice.force(vote: string)
	if not current then
		return
	end
	for _, p in voters() do
		p:SetAttribute("EndVote", vote)
	end
	close(gen)
end

-- the map's escape sequence is over: the run is won (Match stops the rounds and ends it as a WIN)
function EndChoice.win()
	if won or not playing() then
		return
	end
	won = true
	-- (required here, not at the top: Zombie/Damage asks EndChoice.xpMult and Zombies -> ... -> Damage would loop)
	require(script.Parent.Zombies).skipRound()
	print("[EndChoice] escaped: match won")
end

-- Match: the run was won by an escape
function EndChoice.won(): boolean
	return won
end

-- Match: before the results (nothing left to wait for: the escape sequence ran before win())
function EndChoice.finish() end

-- battle pass XP multiplier for the round being played (ENDLESS chosen and this round started after the choice)
function EndChoice.xpMult(): number
	if endlessFrom and (workspace:GetAttribute("Round") or 0) > endlessFrom then
		return Config.EndlessXPMult
	end
	return 1
end

-- New match (Match.runGame)
function EndChoice.reset()
	gen += 1
	current = nil
	won = false
	endlessFrom = nil
	unfreeze()
	clearVotes()
	state:SetAttribute("Open", false)
	state:SetAttribute("Result", "")
	state:SetAttribute("EndlessFrom", nil)
	state:SetAttribute("EndsAt", nil)
end

function EndChoice.start()
	state = ReplicatedStorage:FindFirstChild("EndChoice") or Instance.new("Folder")
	state.Name = "EndChoice"
	state.Parent = ReplicatedStorage
	EndChoice.reset()
	Remotes.get("EndChoice").OnServerEvent:Connect(function(player, data)
		if type(data) == "table" and type(data.vote) == "string" then
			EndChoice.vote(player, data.vote)
		end
	end)
	Players.PlayerRemoving:Connect(function()
		if current then
			task.defer(function()
				if current and recount() then
					local my = gen
					task.delay(0.8, close, my)
				end
			end)
		end
	end)
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if not playing() and current then
			gen += 1
			current = nil
			state:SetAttribute("Open", false)
			clearVotes()
			froze = false -- (Freeze clears itself when the match leaves Playing)
		end
	end)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevChoice"):Connect(function()
			local cmd = workspace:GetAttribute("DevChoice")
			if type(cmd) ~= "string" or cmd == "" then
				return
			end
			workspace:SetAttribute("DevChoice", nil)
			if cmd == "open" then
				EndChoice.open({ map = "Dev", onEscape = function()
					print("[EndChoice] DevChoice: escape picked (no escape sequence in a dev open)")
				end })
			elseif cmd == "escape" or cmd == "endless" then
				EndChoice.force(cmd)
			else
				warn("[EndChoice] DevChoice: unknown " .. cmd)
			end
		end)
	end
end

return EndChoice
