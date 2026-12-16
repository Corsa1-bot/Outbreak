-- Last Stop (Map 1) evac helicopter sequence (user 2026-12-15; Config/EvacHeli, path Shared/Modules/HeliPath, model
-- Shared/Modules/HeliModel, client World/EvacHeli; research + design assets/design/EvacHeli/research.md).
-- Only on Last Stop (Level1 has no Map attr there, or "LastStop").
--   EvacHeli.call() (once a match): ESCAPE won the vote (Services/RadioTower -> here, and ServerStorage.Signals
--     EscapeCalled as a fallback). The anchored, no-collide heli is built here so every client sees it; the server only
--     pivots it at stage keys, the clients draw it per frame from HeliPath off T0.
--   The ARRIVAL is a cinematic for everyone (client World/EvacArrival, T0 -> T0 + Config.ArrivalTime): the round is
--     FROZEN meanwhile (Services/Freeze: no zombie moves or hurts, nobody can be targeted; an admin freeze already on is
--     left alone), the radio LsHeli1-3 play over it, the boarding HORDE (Config.Horde, scaled by players) starts
--     spawning at Config.HordeAt and comes at the team as control returns. The ladder can't be used before the end.
--   Stages (ReplicatedStorage.EvacHeli attrs): Stage = "" | "inbound" | "hover" | "ladder" | "gone", T0 (server time of
--     the call), Hover (the Root CFrame at the hover), LadderAt (server time the ladder starts to unroll), DownAt (fully
--     down: the prompt is live), GoneAt (the climb-out). News: remote EvacHeli { kind = "Board", name, userId }.
--   The ladder: a prompt at its foot "CLIMB TO ESCAPE". ONE climb a match (user 2026-12-15: "just have the single
--     cutscene when 1 player gets on helicopter and its just 1 players pov on the ladder not all"; state
--     Services/EvacClimb): the FIRST standing player to use it is the climber, the prompt goes off, and EVERY player in
--     the match (alive, downed, spectating) plays that one climb from the climber's POV (player attrs EvacCut = server
--     start time, EvacCutBy = the climber's name, EvacCutGlove = the climber's glove, EvacCutSkip = the climber only,
--     seen it before; client World/EvacCutscene). From the press everyone is safe + still like the arrival: the round
--     FROZEN (Services/Freeze), attr Aboard + a ForceField (zombies skip them), bodies anchored, then hidden in the
--     cabin CutHide s later. When it ends (Config.CutTime) or the climber skips it (remote EvacHeli "CutDone", the
--     climber's only) EVERYONE counts as boarded: the heli leaves (Config.LeaveTime) and the run is WON once
--     (EndChoice.win -> Match, "ESCAPED!"). The climber leaving mid-climb changes nothing. Nobody climbed within
--     Config.BoardWait s of the ladder being down = won anyway.
--   Radio LsHeli1-3 (Config/Radio) at Config.RadioAt: inbound, over the screen, ladder down. The Blackwell link plays on the
--   ESCAPED card (client). SKIP on that card (remote "CardSkip"): once everyone watching has pressed it, the win comes now.
-- Studio hook: workspace attr DevHeli = "call" (the real call + arrival cinematic) | "ladder" (from the hover: the
--   cinematic's ladder shot on) | "here" (the arrival over: ladder down, horde called, play) | "board"
--   (player 1 climbs: the real prompt path) | "reset". The prompt also answers DevPrompt = "EvacLadder".
--   DevCutscene = "play" (heli to the hover if needed, then player 1 boards: the real path + cutscene) | "preview"
--   (the cutscene only, nobody boards: rerun it as often as you like) | "viewer" (as preview, but as a NON-climber
--   sees another player's climb: their glove HazardOrange, no skip) | "skip" (as play, already seen = skippable).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config.EvacHeli)
local HeliModel = require(ReplicatedStorage.Shared.Modules.HeliModel)
local HeliPath = require(ReplicatedStorage.Shared.Modules.HeliPath)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Radio = require(script.Parent.Radio)
local DevPrompt = require(script.Parent.DevPrompt)
local PlayerData = require(script.Parent.PlayerData)
local Freeze = require(script.Parent.Freeze)
local Climb = require(script.Parent.EvacClimb)

local EvacHeli = {}
local on = false
local level: Model
local state: Folder
local heli: Model? = nil
local foot: BasePart? = nil -- the ladder's foot: the prompt
local hover: CFrame = CFrame.new()
local t0 = 0
local stage = ""
local gen = 0
local called = false
local aboard: { [Player]: boolean } = {} -- safe in the climb (Aboard attr set by us: cleared by us)
local climb = Climb.new() -- the ONE shared climb (Services/EvacClimb)
local cardSkips: { [Player]: boolean } = {} -- pressed SKIP on the ESCAPED card
local froze = false -- the arrival cinematic turned the freeze on (so it turns it off)

local function unfreeze()
	if froze then
		froze = false
		Freeze.set(false)
	end
end

local function now(): number
	return workspace:GetServerTimeNow()
end

local function playing(): boolean
	return workspace:GetAttribute("GameState") == "Playing"
end

local function setStage(s: string)
	stage = s
	state:SetAttribute("Stage", s)
	print(("[EvacHeli] stage %s at +%.1f s"):format(s, now() - t0))
end

-- marker offset (Root space) from the kit, without building a model
local function marker(m: Model, name: string): CFrame
	local a = (m.PrimaryPart :: BasePart):FindFirstChild(name) :: Attachment
	return a.CFrame
end

-- the hover Root CFrame: XZ + yaw from Config, height so the bottom rung sits LadderClear over the lot floor
local function findHover(probe: Model): CFrame
	local rot = CFrame.Angles(0, math.rad(Config.Yaw), 0)
	local base = CFrame.new(Config.Hover.X, 0, Config.Hover.Z) * rot
	local bottom = marker(probe, "LadderBottom").Position
	local spot = (base * CFrame.new(bottom)).Position
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { level:FindFirstChild("Structure") or level, workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(spot.X, 200, spot.Z), Vector3.new(0, -400, 0), rp)
	local floorY = hit and hit.Position.Y or 0
	local cf = CFrame.new(Config.Hover.X, floorY - bottom.Y + Config.LadderClear, Config.Hover.Z) * rot
	-- nothing visible may poke through the rotor disc (warn only: the spot is picked by hand in Config)
	local hub = (cf * marker(probe, "RotorHub")).Position
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { level:FindFirstChild("Structure") or level, level:FindFirstChild("RadioTower") }
	local blocked = {}
	for _, p in workspace:GetPartBoundsInBox(CFrame.new(hub), Vector3.new(Config.RotorR * 2, 3, Config.RotorR * 2), op) do
		if p.Transparency < 1 and (Vector3.new(p.Position.X, 0, p.Position.Z) - Vector3.new(hub.X, 0, hub.Z)).Magnitude < Config.RotorR + p.Size.Magnitude / 2 then
			table.insert(blocked, p:GetFullName())
		end
	end
	if #blocked > 0 then
		warn("[EvacHeli] the rotor disc meets map parts: " .. table.concat(blocked, ", ", 1, math.min(#blocked, 4)))
	end
	print(("[EvacHeli] hover %s, floor %.2f (%s)"):format(tostring(cf.Position), floorY, hit and hit.Instance:GetFullName() or "no floor hit"))
	return cf
end

local function clear()
	gen += 1
	unfreeze()
	if heli then
		heli:Destroy()
		heli = nil
	end
	if foot then
		foot:Destroy()
		foot = nil
	end
	for p in aboard do
		for _, k in { "Aboard", "EvacCut", "EvacCutBy", "EvacCutGlove" } do
			p:SetAttribute(k, nil)
		end
	end
	table.clear(aboard)
	climb = Climb.new()
	table.clear(cardSkips)
	called = false
	stage = ""
	for _, k in { "Stage", "T0", "Hover", "LadderAt", "DownAt", "GoneAt", "ArriveEnd", "CardSkips", "CardNeed" } do
		state:SetAttribute(k, nil)
	end
	state:SetAttribute("Stage", "")
end

local function pivotAt(t: number)
	if heli then
		local goneAt = state:GetAttribute("GoneAt")
		heli:PivotTo(HeliPath.pose(hover, t, if goneAt then goneAt - t0 else nil))
	end
end

local function win(why: string)
	if not playing() then
		return
	end
	print("[EvacHeli] escaped: " .. why)
	require(script.Parent.EndChoice).win() -- (lazy: EndChoice's own requires never loop back here)
end

local function leave(why: string)
	if stage == "gone" or stage == "" then
		return
	end
	local my = gen
	if foot then
		local pr = foot:FindFirstChildOfClass("ProximityPrompt")
		if pr then
			pr.Enabled = false
		end
	end
	state:SetAttribute("GoneAt", now() + 0.6)
	setStage("gone")
	print("[EvacHeli] leaving: " .. why)
	-- (a climber's skip never cuts the others' climb short: they watch theirs to its end)
	local wait = Config.LeaveTime
	if #climb.viewers > 1 and climb.start then
		wait = math.max(wait, climb.start + Config.CutTime + Config.LeaveTime - now())
	end
	task.delay(wait, function()
		if my == gen then
			win(why)
		end
	end)
end

-- ---------------------------------------------------------------- boarding

-- the ONE climb is over (its end, or the climber's skip): EVERYONE counts as boarded, once -> the leave -> the win
local function cutDone(why: string)
	if not Climb.finish(climb) then
		return
	end
	print(("[EvacHeli] climb over (%s): everyone is aboard"):format(why))
	leave("everyone is aboard (" .. why .. ")")
end

-- SKIP on the ESCAPED card: everyone watching has to press it (a solo player's press is enough), then the run is won now
local function cardSkip(p: Player?)
	if not climb.start or not playing() or not (climb.done or now() >= climb.start + Config.CardAt) then
		return
	end
	local need, have = 0, 0
	if p and table.find(climb.viewers, p) then
		cardSkips[p] = true
	end
	for _, v in climb.viewers do
		if v.Parent == Players then
			need += 1
			have += if cardSkips[v] then 1 else 0
		end
	end
	state:SetAttribute("CardNeed", need)
	state:SetAttribute("CardSkips", have)
	if have > 0 and have >= need then
		cutDone("card skipped")
		win("the ESCAPED card was skipped")
	end
end

local function promptOff()
	local pr = foot and foot:FindFirstChildOfClass("ProximityPrompt")
	if pr then
		pr.Enabled = false
	end
end

-- safe + still like the arrival: Aboard (zombies skip them), a ForceField, the body anchored (downed ones too)
local function makeSafe(p: Player)
	aboard[p] = true
	p:SetAttribute("Aboard", true)
	local char = p.Character
	local hum, root = Survivors.body(p)
	if char and hum and root then
		if not char:FindFirstChildOfClass("ForceField") then
			local ff = Instance.new("ForceField")
			ff.Visible = false
			ff.Parent = char
		end
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = true
	end
end

-- into the cabin by the right door, hidden, anchored, out of reach
local function stowBody(p: Player, char: Model?)
	if not char or p.Character ~= char or not heli or not aboard[p] then
		return
	end
	local seat = hover * marker(heli :: Model, "DoorR") * CFrame.new(-2.4, 3, 0)
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.Transparency = 1
		end
	end
	char:PivotTo(seat)
end

-- THE CUTSCENE HOOK: the first player used the ladder. Everyone in the match plays World/EvacCutscene off their attr
-- EvacCut from the climber's POV; only the climber may skip (seen it before).
function EvacHeli.onBoard(player: Player)
	local my = gen
	local start = now() + 0.15
	-- skippable once seen (saved flag; Studio never saves, so it is always fresh there unless DevCutscene skip)
	local seen = PlayerData.flag(player, "SeenEvacCut") or player:GetAttribute("EvacCutSkip") == true
	if not Climb.begin(climb, player, Survivors.list(), start, seen) then
		return
	end
	promptOff()
	-- the round holds still (an admin / arrival freeze already on is left alone; clear() lets ours go)
	if not workspace:GetAttribute("Frozen") then
		froze = Freeze.set(true) ~= false
	end
	PlayerData.setFlag(player, "SeenEvacCut")
	local glove = player:GetAttribute("Gloves")
	local chars = {}
	for _, p in climb.viewers do
		makeSafe(p)
		chars[p] = p.Character
		p:SetAttribute("EvacCutSkip", p == player and seen)
		p:SetAttribute("EvacCutPreview", nil)
		p:SetAttribute("EvacCutBy", player.DisplayName)
		p:SetAttribute("EvacCutGlove", glove)
		p:SetAttribute("EvacCut", start)
	end
	print(("[EvacHeli] %s climbs: the climb plays for %d player(s)"):format(player.Name, #climb.viewers))
	task.delay(Config.CutTime + 0.15, function()
		if my == gen then
			cutDone("cutscene over")
		end
	end)
	-- the bodies into the cabin a beat later
	task.delay(Config.CutHide, function()
		if my == gen then
			for p, char in chars do
				stowBody(p, char)
			end
		end
	end)
end

local function board(player: Player)
	if not on or stage ~= "ladder" or not Climb.canBoard(climb) or not playing() then
		return
	end
	if now() < t0 + Config.ArrivalTime - 0.3 then
		return -- (the arrival cinematic is still running)
	end
	if not Survivors.standing(player) then
		return
	end
	Remotes.get("EvacHeli"):FireAllClients({ kind = "Board", name = player.DisplayName, userId = player.UserId })
	print(("[EvacHeli] %s climbed aboard"):format(player.Name))
	EvacHeli.onBoard(player)
end

local function makeFoot()
	local bottom = (hover * marker(heli :: Model, "LadderBottom")).Position
	local p = Instance.new("Part")
	p.Name = "EvacLadder"
	p.Size = Vector3.new(2, 1, 2)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CFrame = CFrame.new(bottom + Vector3.new(0, 2.4 - Config.LadderClear, 0))
	local pr = Instance.new("ProximityPrompt")
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.ActionText = "CLIMB TO ESCAPE"
	pr.ObjectText = "EVAC HELICOPTER"
	pr.HoldDuration = 0.5
	pr.MaxActivationDistance = Config.PromptReach
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.Enabled = false
	pr:SetAttribute("Kind", "EvacLadder")
	pr:SetAttribute("Label", "CLIMB TO ESCAPE")
	pr.Parent = p
	pr.Triggered:Connect(board)
	DevPrompt.register(pr, board)
	-- (its own part in the workspace, never in the heli model: a PivotTo of the model carried it 550 studs off the lot)
	p.Parent = workspace
	foot = p
end

-- ---------------------------------------------------------------- the sequence

local function ladderDown(my: number)
	if my ~= gen then
		return
	end
	state:SetAttribute("DownAt", now())
	if foot then
		(foot:FindFirstChildOfClass("ProximityPrompt") :: ProximityPrompt).Enabled = true
	end
	if (Config.RadioAt.LsHeli3 or 0) < 0 then
		Radio.say("LsHeli3")
	end
	task.delay(Config.BoardWait, function()
		if my == gen and stage == "ladder" and not (RunService:IsStudio() and workspace:GetAttribute("DevNoSafety")) then
			if Climb.safety(climb) == "win" then
				promptOff()
				win("nobody boarded within " .. Config.BoardWait .. " s (safety)")
			end -- (a climb under way leaves at its own end)
		end
	end)
end

-- the boarding horde (Config.Horde): spawned through the round's spawner as part of this round's count
local function horde(my: number)
	if my ~= gen or not playing() then
		return
	end
	local n = Config.Horde.Base + Config.Horde.PerPlayer * #Survivors.list()
	print(("[EvacHeli] boarding horde: %d zombies"):format(n))
	require(script.Parent.Zombies).extra(n, Config.Horde.Gap) -- (lazy: Zombies' own requires never loop back here)
end

local function run(my: number, startAt: number)
	-- the arrival cinematic: the round holds still until it hands back; the horde spawns just before that
	local endAt = t0 + Config.ArrivalTime
	if endAt - now() > 0.5 then
		if not workspace:GetAttribute("Frozen") then
			froze = Freeze.set(true) ~= false
		end
		task.delay(math.max(endAt - now(), 0), function()
			if my == gen and Climb.canBoard(climb) then -- (a climb started on its last beat keeps the freeze)
				unfreeze()
				print("[EvacHeli] arrival over: the round runs again")
			end
		end)
	end
	task.delay(math.max(t0 + Config.HordeAt - now(), 0), horde, my) -- (a dev skip past it calls it at once)
	-- the ladder: hover + LadderAt, fully down UnrollTime later (the client unrolls it off LadderAt)
	local hoverAt = t0 + Config.FlyTime
	local ladderAt = hoverAt + Config.LadderAt
	task.delay(math.max(hoverAt - now(), 0), function()
		if my ~= gen or stage == "gone" then
			return
		end
		pivotAt(Config.FlyTime)
		setStage("hover")
	end)
	task.delay(math.max(ladderAt - now(), 0), function()
		if my ~= gen or stage == "gone" then
			return
		end
		state:SetAttribute("LadderAt", ladderAt)
		setStage("ladder")
		task.delay(Config.UnrollTime, ladderDown, my)
	end)
	for key, at in Config.RadioAt do
		if at >= 0 and t0 + at >= startAt - 0.5 then
			task.delay(math.max(t0 + at - now(), 0), function()
				if my == gen and playing() then
					Radio.say(key)
				end
			end)
		end
	end
end

-- start the sequence (once a match). `skip` = s into it (Dev: straight to the hover). True when it started.
function EvacHeli.call(skip: number?): boolean
	if not on or called or not playing() then
		return false
	end
	called = true
	gen += 1
	local my = gen
	local probe = HeliModel.build(CFrame.new(0, -500, 0))
	hover = findHover(probe)
	probe:Destroy()
	t0 = now() - (skip or 0)
	heli = HeliModel.build(HeliPath.pose(hover, skip or 0))
	local m = heli :: Model
	m:SetAttribute("EvacHeli", true)
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- (seen from 600 studs: never streamed out)
	local n = 0
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	m:SetAttribute("Parts", n)
	makeFoot()
	m.Parent = workspace
	state:SetAttribute("Hover", hover)
	state:SetAttribute("T0", t0)
	state:SetAttribute("ArriveEnd", t0 + Config.ArrivalTime)
	setStage(if (skip or 0) >= Config.FlyTime then "hover" else "inbound")
	run(my, now())
	print(("[EvacHeli] called: inbound from %d studs (the arrival cinematic)"):format(math.floor(Config.Keys[2][2].Magnitude)))
	return true
end

function EvacHeli.stage(): string
	return stage
end

-- New match (Match.runGame)
function EvacHeli.reset()
	if on then
		clear()
	end
end

local function firstPlayer(): Player?
	for _, p in Survivors.list() do
		return p
	end
	return Players:GetPlayers()[1]
end

local function dev(cmd: string)
	local at = tonumber(cmd:match("^call%s+([%d%.]+)$"))
	if at then
		if called then
			clear()
		end
		print("[EvacHeli] DevHeli call " .. at .. " -> " .. tostring(EvacHeli.call(at)))
	elseif cmd == "call" then
		print("[EvacHeli] DevHeli call -> " .. tostring(EvacHeli.call()))
	elseif cmd == "ladder" then
		if called then
			clear()
		end
		print("[EvacHeli] DevHeli ladder -> " .. tostring(EvacHeli.call(Config.FlyTime + Config.LadderAt - 0.2)))
	elseif cmd == "here" then
		if called then
			clear()
		end
		print("[EvacHeli] DevHeli here -> " .. tostring(EvacHeli.call(Config.ArrivalTime + 0.2)))
	elseif cmd == "board" then
		local p = firstPlayer()
		if p then
			board(p)
		end
	elseif cmd == "reset" then
		clear()
		print("[EvacHeli] reset")
	else
		warn("[EvacHeli] DevHeli: unknown " .. cmd)
	end
end

-- DevCutscene: play | skip (the real boarding path: heli to the hover first if needed) | preview | viewer (cutscene only)
local function devCut(cmd: string)
	local p = firstPlayer()
	if not p then
		return
	end
	if cmd == "preview" or cmd == "viewer" then
		if stage == "" then
			dev("here")
		end
		-- viewer = the climb as a NON-climber sees it (another player's climb: their glove, no skip)
		local viewer = cmd == "viewer"
		p:SetAttribute("EvacCutSkip", not viewer)
		p:SetAttribute("EvacCutPreview", true)
		p:SetAttribute("EvacCutBy", if viewer then "DevClimber" else p.DisplayName)
		p:SetAttribute("EvacCutGlove", if viewer then "HazardOrange" else p:GetAttribute("Gloves"))
		p:SetAttribute("EvacCut", now() + 0.3)
		print("[EvacHeli] DevCutscene " .. cmd .. " for " .. p.Name)
		return
	end
	if cmd == "skip" then
		p:SetAttribute("EvacCutSkip", true)
	end
	p:SetAttribute("EvacCutPreview", nil)
	if stage ~= "ladder" then
		dev("here")
	end
	-- wait for the ladder to be down (the prompt live), then the real board
	task.spawn(function()
		for _ = 1, 100 do
			if stage == "ladder" and state:GetAttribute("DownAt") and now() >= t0 + Config.ArrivalTime then
				break
			end
			task.wait(0.1)
		end
		print("[EvacHeli] DevCutscene " .. cmd .. ": " .. p.Name .. " boards")
		board(p)
	end)
end

function EvacHeli.start()
	level = workspace.Map.Level1
	on = (level:GetAttribute("Map") or "LastStop") == "LastStop"
	state = ReplicatedStorage:FindFirstChild("EvacHeli") or Instance.new("Folder")
	state.Name = "EvacHeli"
	state:SetAttribute("On", on)
	state:SetAttribute("Stage", "")
	state.Parent = ReplicatedStorage
	if not on then
		return
	end
	-- the escape vote's signal (Services/EndChoice fires it; RadioTower also calls EvacHeli.call directly: once a match)
	local signals = ServerStorage:FindFirstChild("Signals") or Instance.new("Folder")
	signals.Name = "Signals"
	signals.Parent = ServerStorage
	local called_ = signals:FindFirstChild("EscapeCalled") or Instance.new("BindableEvent")
	called_.Name = "EscapeCalled"
	called_.Parent = signals
	;(called_ :: BindableEvent).Event:Connect(function(map)
		if map == nil or map == "LastStop" then
			EvacHeli.call()
		end
	end)
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if not playing() and called then
			task.delay(2, function()
				if not playing() then
					clear()
				end
			end)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		aboard[p] = nil -- (the climber leaving mid-climb: the climb still ends on its timer and the win stands)
		if next(cardSkips) then
			cardSkips[p] = nil
			task.defer(cardSkip, nil) -- (the one the others were waiting for)
		end
	end)
	-- the climber's client: the climb skipped (seen before). Nobody else's "CutDone" counts
	Remotes.get("EvacHeli").OnServerEvent:Connect(function(p, what)
		if what == "CutDone" and Climb.canSkip(climb, p, now(), Config.CutMinSkip) then
			cutDone("skipped by " .. p.Name)
		elseif what == "CardSkip" then
			cardSkip(p)
		end
	end)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevCutscene"):Connect(function()
			local cmd = workspace:GetAttribute("DevCutscene")
			if type(cmd) == "string" and cmd ~= "" then
				workspace:SetAttribute("DevCutscene", nil)
				devCut(cmd:lower())
			end
		end)
		workspace:GetAttributeChangedSignal("DevHeli"):Connect(function()
			local cmd = workspace:GetAttribute("DevHeli")
			if type(cmd) == "string" and cmd ~= "" then
				workspace:SetAttribute("DevHeli", nil)
				dev(cmd:lower())
			end
		end)
	end
end

return EvacHeli
