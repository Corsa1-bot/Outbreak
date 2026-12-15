-- Last Stop (Map 1) evac helicopter sequence (user 2026-12-15; Config/EvacHeli, path Shared/Modules/HeliPath, model
-- Shared/Modules/HeliModel, client World/EvacHeli; research + design assets/design/EvacHeli/research.md).
-- Only on Last Stop (Level1 has no Map attr there, or "LastStop").
--   EvacHeli.call() (once a match): ESCAPE won the vote (Services/RadioTower -> here, and ServerStorage.Signals
--     EscapeCalled as a fallback). The anchored, no-collide heli is built here so every client sees it; the server only
--     pivots it at stage keys, the clients draw it per frame from HeliPath off T0.
--   Stages (ReplicatedStorage.EvacHeli attrs): Stage = "" | "inbound" | "hover" | "ladder" | "gone", T0 (server time of
--     the call), Hover (the Root CFrame at the hover), LadderAt (server time the ladder starts to unroll), DownAt (fully
--     down: the prompt is live), GoneAt (the climb-out). News: remote EvacHeli { kind = "Board", name, userId }.
--   The ladder: a prompt at its foot "CLIMB TO ESCAPE"; a standing player who uses it is aboard (attr Aboard, the body
--     hidden + anchored in the cabin, a ForceField) -> EvacHeli.onBoard(player). Everyone standing aboard = the heli
--     leaves (Config.LeaveTime) and the run is WON (EndChoice.win -> Match, "ESCAPED!"). Nobody aboard within
--     Config.BoardWait s of the ladder being down = won anyway (safety).
--   Radio LsHeli1-5 (Config/Radio) at Config.RadioAt: inbound, over the screen, ladder down, then the Blackwell link.
-- Studio hook: workspace attr DevHeli = "call" (the real call) | "ladder" (skip to the hover, ladder now) | "board"
--   (player 1 climbs: the real prompt path) | "reset". The prompt also answers DevPrompt = "EvacLadder".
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
local aboard: { [Player]: boolean } = {}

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
	if heli then
		heli:Destroy()
		heli = nil
	end
	if foot then
		foot:Destroy()
		foot = nil
	end
	for p in aboard do
		p:SetAttribute("Aboard", nil)
	end
	table.clear(aboard)
	called = false
	stage = ""
	for _, k in { "Stage", "T0", "Hover", "LadderAt", "DownAt", "GoneAt" } do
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

-- everyone still on their feet is aboard (downed / dead players are left behind)
local function allAboard(): boolean
	local any = false
	for _, p in Survivors.list() do
		if Survivors.standing(p) and not aboard[p] then
			return false
		end
		any = any or aboard[p] == true
	end
	return any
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
	task.delay(Config.LeaveTime, function()
		if my == gen then
			win(why)
		end
	end)
end

-- ---------------------------------------------------------------- boarding

-- THE CUTSCENE HOOK: a player is aboard (the body hidden in the cabin). The boarding cutscene goes HERE later.
function EvacHeli.onBoard(player: Player)
	-- TODO(cutscene): the climb-in shot for `player` (and the team's climb-out shot from leave())
	local _ = player
end

local function board(player: Player)
	if not on or stage ~= "ladder" or aboard[player] or not playing() then
		return
	end
	local hum, root = Survivors.standing(player)
	if not hum or not root then
		return
	end
	aboard[player] = true
	player:SetAttribute("Aboard", true)
	-- into the cabin by the right door, hidden, anchored, out of reach
	local seat = hover * marker(heli :: Model, "DoorR") * CFrame.new(-2.4, 3, 0)
	local char = player.Character :: Model
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = 1
		elseif d:IsA("Decal") then
			d.Transparency = 1
		end
	end
	if not char:FindFirstChildOfClass("ForceField") then
		local ff = Instance.new("ForceField")
		ff.Visible = false
		ff.Parent = char
	end
	char:PivotTo(seat)
	root.Anchored = true
	Remotes.get("EvacHeli"):FireAllClients({ kind = "Board", name = player.DisplayName, userId = player.UserId })
	print(("[EvacHeli] %s climbed aboard"):format(player.Name))
	EvacHeli.onBoard(player)
	if allAboard() then
		leave("everyone standing is aboard")
	end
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
		if my == gen and stage == "ladder" then
			if next(aboard) then
				leave("board wait over")
			else
				win("nobody boarded within " .. Config.BoardWait .. " s (safety)")
			end
		end
	end)
end

local function run(my: number, startAt: number)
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
	setStage(if (skip or 0) >= Config.FlyTime then "hover" else "inbound")
	run(my, now())
	print(("[EvacHeli] called: inbound from %d studs"):format(math.floor(Config.From.Magnitude)))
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
	if cmd == "call" then
		print("[EvacHeli] DevHeli call -> " .. tostring(EvacHeli.call()))
	elseif cmd == "ladder" then
		if called then
			clear()
		end
		print("[EvacHeli] DevHeli ladder -> " .. tostring(EvacHeli.call(Config.FlyTime + Config.LadderAt - 0.2)))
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
		aboard[p] = nil
		if stage == "ladder" and allAboard() then
			leave("the last one left behind quit")
		end
	end)
	if RunService:IsStudio() then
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
