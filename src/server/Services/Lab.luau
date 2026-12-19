-- Map 3 THE LAB objective chain (assets/design/Map3/PLAN.md "Objective chain"; numbers Config/Lab; hooks Services/LabHooks;
-- items Services/LabItems; containment / heartbeat / PA / breaches Services/LabContainment; client World/Lab, LabGuide,
-- LabEnding). Only on Level1 attr Map = "Lab": nothing here runs on another map.
--   r1-4  3 COOLANT CELLS (random 3 of the 4 CoolantSpot hooks) carried to the CoolantRig (one socket each) -> the
--         PowerSwitch -> BACKUP POWER (LabPower "backup": lights 2 s out at the switchover, then the Backup light group;
--         UV gates live; the Server Room door, zone 5, can be bought).
--   R5    the Night Guard drops the ACCESS CODE (a team item).
--   r6-9  3 TERMINALS (T1-T3, any order, one at a time): hold E to hack, then a DEFENDED UPLOAD (pauses while nobody
--         stands within Radius; progress kept server-side; zombie pushes). The 3rd: the ring beat (BlastDoorEast if any).
--   R10   the Containment Chief (out of the Rod Bay) drops the REACTOR ROD; the Rod Bay door opens (zone 6).
--   r11-14 the rod to the crane controls (RodLoad) -> lowered into the RodSlot (LowerTime) -> the CORE DEFENCE (DefendTime, runs while
--         someone stands within Radius of CoreCentre) -> FULL POWER (LabPower "full", workspace Power: the Vault Cell
--         wakes, PerkSpot hooks attr Powered; containment goes UP).
--   R15   the Overgrown bursts from TankBig; its death opens ObsStair (zone 7).
--   R20   the Director (Observatory stair); his phase 3 rips the reactor cables (LabPower "cut", clamp 2); drops the KEYCARD.
--   r25   SUBJECT ZERO: Services/LabCore.breakout() (S3) runs the fight; the round holds while it lives, zombies trickle
--         in. Without LabCore a stand-in boss is spawned. Its death = LIFT POWER (attr LiftPower).
--   Lift  the Keycard at the LiftKeySlot -> the door opens (zone 9) -> the ESCAPE / ENDLESS vote at the round break
--         (Services/EndChoice) -> ESCAPE: everyone standing on the LiftPlatform for BoardHold s -> THE RIDE (client
--         World/LabEnding: up past the core, sunrise, "YOU SURVIVED UNTIL DAWN") -> the run is WON (flags Survivor:Lab,
--         SeenLabLift). ENDLESS: the lift waits, the match goes on.
--   Dying on round 25 restarts it (Match asks Lab.retry; workspace Hardcore = true: game over).
-- State: ReplicatedStorage.Lab attrs On, Stage ("cells" | "switch" | "boss5" | "code" | "hack" | "boss10" | "rod" |
--   "lower" | "defend" | "boss15" | "boss20" | "keycard" | "breakout" | "lift" | "vote" | "board" | "ride" | "endless"),
--   Goal (what the guide points at: "item:<id>,..." | "hook:<Kind>[:<Id>],..." | ""), GoalText, LabPower ("off" |
--   "backup" | "full" | "cut"), SwitchAt, CellsIn, Code, Uploads, T1..T3 (0..1), Uploading (id | nil), UploadPaused,
--   LowerAt, DefendLeft, DefendPaused, LiftPower, Board ("n/m"), RideAt, Won, + LabContainment / LabItems attrs.
--   News: remote "Lab" { kind = "CellIn" | "Backup" | "Uploaded" | "Ring" | "RodOpen" | "Full" | "Obs" | "Cut" | "Lift" |
--   "Retry" | "Need" (to one player: text) | LabItems / LabContainment kinds }.
-- LabCore (S3, Services/LabCore, optional): LabCore.setRound(n) every round start, LabCore.breakout() at r25,
--   LabCore.onDeath (a BindableEvent, a signal, or a function taking a callback) -> lift power.
-- Studio hook: workspace attr DevLab = "cells" | "power" | "code" | "hack:T1" | "hack:all" | "upload:T1" (player 1 starts
--   the real upload) | "rod" | "load" (player 1 loads the rod: the real lower + defence) | "fullpower" | "obs" |
--   "keycard" | "cut" | "breach[:zone]" | "giant" (the r25 breakout now) | "kill" (the giant dies) | "lift" (keycard in:
--   the vote queues) | "board" (the vote skipped: ESCAPE) | "ride" (straight to the ride + win) | "r:<n>" (jump to round
--   n) | "state" | "reset". Each step first runs the ones before it (as the real path would have). workspace attr
--   DevLabFast = k scales upload / lower / defence times by k (a quick numbers run: 0.1).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Lab)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Models = require(ReplicatedStorage.Shared.Modules.LabItemModels)
local LabHooks = require(script.Parent.LabHooks)
local LabItems = require(script.Parent.LabItems)
local LabContainment = require(script.Parent.LabContainment)
local Survivors = require(script.Parent.Survivors)
local Zombies = require(script.Parent.Zombies)
local Unlocks = require(script.Parent.Unlocks)
local Radio = require(script.Parent.Radio)
local EndChoice = require(script.Parent.EndChoice)
local BossLoot = require(script.Parent.BossLoot)
local DevPrompt = require(script.Parent.DevPrompt)
local PlayerData = require(script.Parent.PlayerData)

local Lab = {}
local on = false
local level: Model
local state: Folder -- ReplicatedStorage.Lab
local stage = "cells"
local gen = 0 -- a new match / reset stops every running timer
local given = {} -- [reward] = true: each boss reward once a match
local power = "off"
local cellsIn = 0
local rigCells = {} -- Models sitting in the rig's sockets
local uploads = {} -- [id] = 0..1
local pushed = {} -- [id] = { [k] = true }: upload push k already sent
local uploading: string? = nil
local rodModel: Model? = nil
local giantAlive = false
local liftPower = false
local won = false
local endsAt = 0
local prompts = {} -- [name] = ProximityPrompt
local doorState = {} -- [story door hook] = "sealed" | "ready" | "open" (Config/Lab.StoryDoors)
local serverDoor: { prompt: ProximityPrompt, label: string? }? = nil
local LabCore: any = nil -- Services/LabCore (S3) or false

local function now(): number
	return workspace:GetServerTimeNow()
end

local function playing(): boolean
	return workspace:GetAttribute("GameState") == "Playing"
end

local function fast(): number
	local k = workspace:GetAttribute("DevLabFast")
	return if RunService:IsStudio() and type(k) == "number" and k > 0 then k else 1
end

local function news(data, player: Player?)
	if player then
		Remotes.get("Lab"):FireClient(player, data)
	else
		Remotes.get("Lab"):FireAllClients(data)
	end
end

local function need(player: Player, text: string)
	news({ kind = "Need", text = text }, player)
end

local function say(key: string)
	Radio.say("Lab" .. key)
end

local function team(): number
	return math.max(1, #Survivors.list())
end

local function push(P, why: string)
	local n = P.Base + P.PerPlayer * team()
	print(("[Lab] push (%s): +%d zombies"):format(why, n))
	Zombies.extra(n, P.Gap)
end

-- ---------------------------------------------------------------- LabCore (S3), optional
local function core(): any
	if LabCore == nil then
		local m = script.Parent:FindFirstChild("LabCore")
		local ok, mod = pcall(function()
			return m and require(m)
		end)
		if not ok then
			warn("[Lab] Services/LabCore failed to load: " .. tostring(mod))
		end
		LabCore = if ok and type(mod) == "table" then mod else false
	end
	return LabCore or nil
end

local function coreCall(fn: string, ...)
	local c = core()
	if c and type(c[fn]) == "function" then
		local ok, err = pcall(c[fn], ...)
		if not ok then
			warn(("[Lab] LabCore.%s: %s"):format(fn, tostring(err)))
		end
		return ok
	end
	return false
end

-- ---------------------------------------------------------------- the guide's goal + the stage
local function hookGoals(kind: string, ids: { string }?): string
	if not ids then
		return "hook:" .. kind
	end
	local out = {}
	for _, id in ids do
		table.insert(out, "hook:" .. kind .. ":" .. id)
	end
	return table.concat(out, ",")
end

local function lyingGoals(prefix: string): string
	local out = {}
	for _, it in level:FindFirstChild("LabItems") and level.LabItems:GetChildren() or {} do
		if it.Name:sub(1, #prefix) == prefix then
			table.insert(out, "item:" .. it.Name)
		end
	end
	return table.concat(out, ",")
end

local function refreshGoal()
	local goal, text = "", ""
	if stage == "cells" then
		goal, text = lyingGoals("Cell"), ("FIND THE COOLANT CELLS %d/%d"):format(cellsIn, Config.Cells.Count)
	elseif stage == "switch" then
		goal, text = if LabHooks.one("PowerSwitch") then "hook:PowerSwitch" else "hook:CoolantRig", "RESTORE BACKUP POWER"
	elseif stage == "boss5" then
		text = "THE NIGHT GUARD CARRIES THE ACCESS CODE"
	elseif stage == "code" then
		goal, text = lyingGoals("Code"), "PICK UP THE ACCESS CODE"
	elseif stage == "hack" then
		if uploading then
			goal, text = hookGoals("Terminal", { uploading }), "DEFEND THE UPLOAD"
		else
			local left = {}
			for _, id in Config.Upload.Order do
				if (uploads[id] or 0) < 1 then
					table.insert(left, id)
				end
			end
			goal, text = hookGoals("Terminal", left), ("HACK THE SERVER TERMINALS %d/3"):format(state:GetAttribute("Uploads") or 0)
		end
	elseif stage == "boss10" then
		text = "THE CONTAINMENT CHIEF HOLDS THE REACTOR ROD"
	elseif stage == "rod" then
		local lying = lyingGoals("Rod")
		if doorState.RodBayDoor == "ready" then -- (the Chief is down: the Rod Bay panel first)
			goal, text = if lying ~= "" then lying .. ",hook:RodBayDoor" else "hook:RodBayDoor", "OPEN THE ROD BAY AT ITS PANEL"
		else
			goal, text = lying, "TAKE THE REACTOR ROD TO THE CRANE"
		end
	elseif stage == "lower" or stage == "defend" then
		goal, text = "hook:RodSlot", "HOLD THE CORE"
	elseif stage == "boss15" then
		text = "FULL POWER: THE VAULT CELL IS ONLINE"
	elseif stage == "boss20" then
		goal, text = "hook:ObsStair", if doorState.ObsStair == "ready" then "OPEN THE OBSERVATORY STAIR AT ITS PANEL" else "THE OBSERVATORY IS OPEN"
	elseif stage == "keycard" then
		local lying = lyingGoals("Keycard")
		goal, text = lying, if lying ~= "" then "PICK UP THE DIRECTOR'S KEYCARD" else "KEEP THE KEYCARD: THE LIFT HAS NO POWER"
	elseif stage == "breakout" then
		text = "KILL SUBJECT ZERO"
	elseif stage == "lift" then
		local lying = lyingGoals("Keycard")
		goal, text = if lying ~= "" then lying else "hook:LiftKeySlot", "TAKE THE KEYCARD TO THE LIFT"
	elseif stage == "vote" then
		text = "THE LIFT IS OPEN: HOLD OUT TILL THE ROUND ENDS"
	elseif stage == "board" then
		goal, text = "hook:LiftPlatform", "EVERYONE ON THE LIFT " .. tostring(state:GetAttribute("Board") or "")
	end
	state:SetAttribute("Goal", goal)
	state:SetAttribute("GoalText", text)
end

local function setStage(s: string)
	if stage ~= s then
		print(("[Lab] stage %s -> %s (round %d)"):format(stage, s, workspace:GetAttribute("Round") or 0))
	end
	stage = s
	state:SetAttribute("Stage", s)
	refreshGoal()
end

local function setPower(p: string)
	power = p
	state:SetAttribute("LabPower", p)
end

-- ---------------------------------------------------------------- prompts on hooks
local function prompt(name: string, hook: BasePart?, opts: { action: string, object: string, hold: number?, reach: number? }, fn: (Player) -> ()): ProximityPrompt?
	if not hook then
		return nil
	end
	local old = hook:FindFirstChild("LabPrompt")
	if old then
		old:Destroy()
	end
	local at = Instance.new("Attachment")
	at.Name = "LabPrompt"
	at.Parent = hook
	local pr = Instance.new("ProximityPrompt")
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.ActionText = opts.action
	pr.ObjectText = opts.object
	pr.HoldDuration = opts.hold or 0
	pr.MaxActivationDistance = opts.reach or 9
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr:SetAttribute("Kind", "Lab")
	pr:SetAttribute("Label", opts.action)
	pr.Parent = at
	pr.Triggered:Connect(fn)
	DevPrompt.register(pr, fn)
	prompts[name] = pr
	return pr
end

local function label(name: string, action: string, object: string?, enabled: boolean?)
	local pr = prompts[name]
	if not pr then
		return
	end
	pr.ActionText = action
	pr:SetAttribute("Label", action)
	if object then
		pr.ObjectText = object
	end
	if enabled ~= nil then
		pr.Enabled = enabled
	end
end

-- ---------------------------------------------------------------- r1-4: coolant cells -> backup power
local function backupPower(why: string)
	if power ~= "off" or stage ~= "switch" then
		return
	end
	state:SetAttribute("SwitchAt", now())
	label("Switch", "BACKUP POWER ON", nil, false)
	print("[Lab] backup power: " .. why)
	task.delay(Config.Cells.SwitchDelay * fast(), function()
		if not on or stage ~= "switch" then
			return
		end
		setPower("backup")
		Unlocks.lockZone(Config.ServerZone, false)
		if serverDoor then
			serverDoor.prompt:SetAttribute("Label", serverDoor.label)
		end
		news({ kind = "Backup" })
		say("Backup")
		local codeIn = state:GetAttribute("Code") == true
		setStage(if codeIn then "hack" elseif LabItems.status("Code") == "World" then "code" else "boss5")
	end)
end

local function cellIn(player: Player)
	if stage ~= "cells" then
		return
	end
	if not LabItems.take(player, "Cell") then
		need(player, "YOU NEED A COOLANT CELL")
		return
	end
	cellsIn += 1
	state:SetAttribute("CellsIn", cellsIn)
	local rig = LabHooks.one("CoolantRig")
	local socket = rig and rig:FindFirstChild("Socket" .. cellsIn)
	if rig then
		local cfg = Config.Items.Cell
		local m = Models.build("Cell", cfg.Color, cfg.Scale)
		m.Name = "RigCell" .. cellsIn
		m:PivotTo(if socket and socket:IsA("Attachment") then socket.WorldCFrame else rig.CFrame * CFrame.new((cellsIn - 2) * 1.6, 0, 0))
		m.Parent = rig
		table.insert(rigCells, m)
	end
	news({ kind = "CellIn", n = cellsIn, by = player.DisplayName })
	print(("[Lab] cell %d/%d in, by %s"):format(cellsIn, Config.Cells.Count, player.Name))
	label("Rig", "INSERT COOLANT CELL", ("COOLANT RIG %d/%d"):format(cellsIn, Config.Cells.Count))
	if cellsIn >= Config.Cells.Count then
		label("Rig", "COOLANT RIG FULL", nil, false)
		setStage("switch")
		say("Cells")
		if prompts.Switch then
			label("Switch", "RESTORE BACKUP POWER", nil, true)
		else
			backupPower("the rig is full (no PowerSwitch hook)")
		end
	else
		refreshGoal()
	end
end

-- ---------------------------------------------------------------- r6-9: terminals
local function terminalLabel(id: string)
	local p = uploads[id] or 0
	if p >= 1 then
		label(id, "UPLOAD COMPLETE", nil, false)
	elseif uploading == id then
		label(id, ("UPLOADING %d%%"):format(math.floor(p * 100)), nil, true)
	elseif state:GetAttribute("Code") ~= true then
		label(id, "NEEDS THE ACCESS CODE", nil, true)
	elseif power == "off" then
		label(id, "NEEDS BACKUP POWER", nil, true)
	else
		label(id, if p > 0 then ("RESUME UPLOAD %d%%"):format(math.floor(p * 100)) else "HACK TERMINAL", nil, true)
	end
end

local function refreshTerminals()
	for _, id in Config.Upload.Order do
		terminalLabel(id)
	end
end

local function uploadsDone(): number
	local n = 0
	for _, id in Config.Upload.Order do
		if (uploads[id] or 0) >= 1 then
			n += 1
		end
	end
	return n
end

local function openDoor(kind: string, zone: number?)
	local hook = LabHooks.one(kind)
	local target = hook and LabHooks.target(hook)
	local opens = hook and hook:GetAttribute("Opens") or zone
	Unlocks.openDoor(target, opens, "Door")
	if hook then
		hook:SetAttribute("Open", true)
	end
	print(("[Lab] %s opens zone %s%s"):format(kind, tostring(opens), if target then "" else " (no door geometry found)"))
end

-- ---------------------------------------------------------------- the story doors' panels (Config/Lab.StoryDoors)
-- "sealed" (its boss lives) -> "ready" (amber, the guide marks it, a hold at the panel opens it) -> "open". State attr
-- Door_<hook> = the step (client LabGuide: a carried rod points at a shut Rod Bay first).

local panels: { [string]: BasePart } = {} -- [hook] = its panel's DoorPanel_<hook> part (Lab.start)
local function panelPart(hook: string): BasePart?
	return panels[hook]
end

local SCREEN = {
	sealed = { "SEALED", "OVERRIDE LOCKED", Color3.fromRGB(255, 150, 60) },
	ready = { "READY", "HOLD TO OPEN", Color3.fromRGB(255, 206, 90) },
	open = { "OPEN", "", Color3.fromRGB(110, 236, 150) },
}
local function setDoor(hook: string, s: string)
	doorState[hook] = s
	state:SetAttribute("Door_" .. hook, s)
	local h = LabHooks.one(hook)
	if h then
		h:SetAttribute("Ready", if s == "ready" then true else nil)
	end
	local cfg = Config.StoryDoors[hook]
	local pr = prompts["Door_" .. hook]
	if pr and cfg then
		pr.Enabled = s ~= "open"
		pr.ActionText = if s == "ready" then cfg.Open else "SEALED"
		pr:SetAttribute("Label", pr.ActionText)
		pr.HoldDuration = if s == "ready" then cfg.Hold else 0
	end
	local at = panelPart(hook)
	local panel = at and at.Parent
	local look = SCREEN[s]
	if panel and look then
		local scr = panel:FindFirstChild("DoorScreen")
		local g = scr and scr:FindFirstChild("DoorScreen")
		if g then
			g.State.Text, g.State.TextColor3 = look[1], look[3]
			g.Sub.Text, g.Sub.TextColor3 = look[2], look[3]
		end
		for _, d in panel:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("PanelStrip") then
				d.Color = look[3]
			end
		end
	end
end

-- the door roll: the sounds + dust on every client (World/Lab "DoorRoll")
local function rollNews(hook: string, up: boolean)
	local h = LabHooks.one(hook)
	if h then
		news({ kind = "DoorRoll", at = LabHooks.floor(h).Position, up = up })
	end
end

local function openStory(hook: string, why: string)
	if doorState[hook] == "open" then
		return
	end
	local cfg = Config.StoryDoors[hook]
	openDoor(hook, cfg and cfg.Zone)
	setDoor(hook, "open")
	rollNews(hook, true)
	print(("[Lab] story door %s open: %s"):format(hook, why))
	if hook == "RodBayDoor" then
		news({ kind = "RodOpen" })
		say("RodOpen")
	elseif hook == "ObsStair" then
		news({ kind = "ObsOpen" })
		say("ObsOpen")
	end
	refreshGoal()
end

-- its boss fell: the panel wakes (the guide marks it); nobody opening it by the next round start opens it anyway
local function readyStory(hook: string, why: string)
	if doorState[hook] ~= "sealed" then
		return
	end
	if not panelPart(hook) then -- (a map built before the panels: the boss's death opens it, as it used to)
		openStory(hook, why)
		return
	end
	setDoor(hook, "ready")
	print(("[Lab] story door %s ready: %s"):format(hook, why))
	refreshGoal()
end

local function uploadDone(id: string)
	uploads[id] = 1
	state:SetAttribute(id, 1)
	uploading = nil
	state:SetAttribute("Uploading", nil)
	state:SetAttribute("UploadPaused", nil)
	local n = uploadsDone()
	state:SetAttribute("Uploads", n)
	news({ kind = "Uploaded", id = id, n = n })
	print(("[Lab] upload %s complete (%d/3)"):format(id, n))
	terminalLabel(id)
	if n >= Config.Upload.OpensRing then
		if LabHooks.one("BlastDoorEast") then -- (the published Lab has none: the staff side is a bought door)
			openDoor("BlastDoorEast", 8)
		end
		news({ kind = "Ring" })
		say("Ring")
		setStage(if LabItems.status("Rod") ~= "" then "rod" else "boss10")
	else
		say("Upload" .. n)
		refreshTerminals()
		refreshGoal()
	end
end

local function hack(player: Player, id: string)
	if not on or not playing() or not Survivors.standing(player) or (uploads[id] or 0) >= 1 then
		return
	end
	if state:GetAttribute("Code") ~= true then
		return need(player, "THE TERMINAL NEEDS THE ACCESS CODE")
	elseif power == "off" then
		return need(player, "THE TERMINALS NEED BACKUP POWER")
	elseif uploading and uploading ~= id then
		return need(player, "ANOTHER UPLOAD IS RUNNING")
	elseif uploading == id then
		return
	end
	uploading = id
	state:SetAttribute("Uploading", id)
	pushed[id] = pushed[id] or {}
	news({ kind = "Upload", id = id, by = player.DisplayName })
	print(("[Lab] %s starts the %s upload at %d%%"):format(player.Name, id, math.floor((uploads[id] or 0) * 100)))
	if stage ~= "hack" then
		setStage("hack")
	end
	terminalLabel(id)
	refreshGoal()
end

local function nearAny(pos: Vector3, radius: number, flat: boolean?): boolean
	for _, p in Survivors.list() do
		local _, root = Survivors.standing(p)
		if root then
			local d = root.Position - pos
			if flat then
				d = d * Vector3.new(1, 0, 1)
			end
			if d.Magnitude <= radius then
				return true
			end
		end
	end
	return false
end

local function tickUpload(dt: number)
	local id = uploading
	if not id then
		return
	end
	local hook = LabHooks.one("Terminal", "Id", id)
	local U = Config.Upload
	local here = hook == nil or nearAny(hook.Position, U.Radius)
	state:SetAttribute("UploadPaused", if here then nil else true)
	if not here then
		return
	end
	local p0 = uploads[id] or 0
	local p1 = math.min(1, p0 + dt / (U.Time * fast()))
	uploads[id] = p1
	state:SetAttribute(id, p1)
	for k, at in U.Push.At do
		if p1 >= at and not pushed[id][k] then
			pushed[id][k] = true
			push(U.Push, id .. " upload " .. math.floor(at * 100) .. "%")
		end
	end
	if math.floor(p1 * 10) ~= math.floor(p0 * 10) then
		terminalLabel(id)
	end
	if p1 >= 1 then
		uploadDone(id)
	end
end

-- ---------------------------------------------------------------- r11-14: the rod + the core defence
local fullPower -- (below)

local function rodOpen(why: string)
	openStory("RodBayDoor", why)
end

local function loadRod(player: Player)
	if not on or not playing() or stage ~= "rod" then
		return
	end
	if not LabItems.take(player, "Rod") then
		return need(player, "YOU NEED THE REACTOR ROD")
	end
	local crane = LabHooks.one("RodCrane")
	local slot = LabHooks.one("RodSlot")
	local from = if crane then crane.CFrame else (slot and slot.CFrame * CFrame.new(0, 30, 0) or CFrame.new())
	local to = if slot then LabHooks.floor(slot) * CFrame.new(0, 2.5, 0) else from * CFrame.new(0, -30, 0)
	local cfg = Config.Items.Rod
	rodModel = Models.build("Rod", cfg.Color, (cfg.Scale or 1) * 1.6)
	local m = rodModel :: Model
	m.Name = "LoweredRod"
	m:PivotTo(from)
	m.Parent = level:FindFirstChild("LabItems") or level
	label("Crane", "ROD LOWERING", nil, false)
	local T = Config.Rod.LowerTime * fast()
	state:SetAttribute("LowerAt", now())
	state:SetAttribute("LowerTime", T)
	setStage("lower")
	news({ kind = "Lower", by = player.DisplayName })
	say("Lower")
	print(("[Lab] %s loads the rod: lowering %.1f s"):format(player.Name, T))
	local my = gen
	task.spawn(function()
		local t0 = os.clock()
		while my == gen and m.Parent do
			local a = math.min(1, (os.clock() - t0) / T)
			local e = a * a * (3 - 2 * a)
			m:PivotTo(from:Lerp(to, e))
			if a >= 1 then
				break
			end
			task.wait()
		end
		if my ~= gen or stage ~= "lower" then
			return
		end
		state:SetAttribute("DefendLeft", Config.Rod.DefendTime * fast())
		state:SetAttribute("DefendTime", Config.Rod.DefendTime * fast())
		pushed.Core = {}
		setStage("defend")
		print("[Lab] the rod is in: hold the core")
	end)
end

local function tickDefend(dt: number)
	if stage ~= "defend" then
		return
	end
	local R = Config.Rod
	local centre = LabHooks.one("CoreCentre") or LabHooks.one("RodSlot")
	local here = centre == nil or nearAny(centre.Position, R.Radius, true)
	state:SetAttribute("DefendPaused", if here then nil else true)
	if not here then
		return
	end
	local total = state:GetAttribute("DefendTime") or R.DefendTime
	local left = math.max(0, (state:GetAttribute("DefendLeft") or total) - dt)
	state:SetAttribute("DefendLeft", left)
	local done = 1 - left / total
	for k, at in R.Push.At do
		if done >= at and not pushed.Core[k] then
			pushed.Core[k] = true
			push(R.Push, "core defence " .. math.floor(at * 100) .. "%")
		end
	end
	if left <= 0 then
		fullPower("the core held")
	end
end

function fullPower(why: string)
	if power == "full" or power == "cut" then
		return
	end
	setPower("full")
	workspace:SetAttribute("Power", true) -- (the Vault Cell wakes: Services/VaultCell, Unlocks.refreshPower)
	for _, p in LabHooks.all("PerkSpot") do
		p:SetAttribute("Powered", true)
	end
	state:SetAttribute("DefendLeft", nil)
	LabContainment.calm()
	news({ kind = "Full" })
	say("Full")
	print("[Lab] FULL POWER: " .. why)
	setStage(if given.Obs then "boss20" else "boss15")
end

-- ---------------------------------------------------------------- R20: the Director's cable rip
local function cut(why: string)
	if power == "cut" then
		return
	end
	setPower("cut")
	LabContainment.snap(2)
	news({ kind = "Cut" })
	say("Cut")
	print("[Lab] the reactor cables are cut: " .. why)
end

-- ---------------------------------------------------------------- r25: the giant, the lift
local function giantDown(why: string)
	if liftPower then
		return
	end
	giantAlive = false
	liftPower = true
	state:SetAttribute("LiftPower", true)
	news({ kind = "Lift" })
	say("LiftPower")
	print("[Lab] Subject Zero is down: lift power (" .. why .. ")")
	label("Lift", "INSERT THE KEYCARD", "FREIGHT LIFT", true)
	setStage("lift")
end

local function trickle()
	local my = gen
	task.spawn(function()
		local T = Config.Breakout.Trickle
		while my == gen and giantAlive and playing() do
			task.wait(T.Every)
			if my == gen and giantAlive and playing() then
				Zombies.extra(T.Base + T.PerPlayer * team(), 0.5)
			end
		end
	end)
end

-- Zombies.mapHooks.external: round 25's fight is the giant's (true = LabCore runs it)
local function breakout(): boolean
	if giantAlive then
		return true
	end
	local c = core()
	if not (c and type(c.breakout) == "function") then
		warn("[Lab] no Services/LabCore: round 25 brings the stand-in Subject Zero")
		setStage("breakout")
		return false
	end
	giantAlive = true
	setStage("breakout")
	print("[Lab] BREAKOUT: LabCore.breakout()")
	if not coreCall("breakout") then
		giantAlive = false
		return false
	end
	say("Fight") -- (Evac Command: how to kill it; its Delay lets the PA "Breakout" + the reveal land first)
	trickle()
	return true
end

local function ride(why: string)
	if won then
		return
	end
	won = true
	state:SetAttribute("Won", true)
	setStage("ride")
	endsAt = os.clock() + Config.Lift.RideTime + Config.Lift.EndCardTime
	for _, p in Players:GetPlayers() do
		p:SetAttribute("LabRideSkip", PlayerData.flag(p, "SeenLabLift"))
		PlayerData.setFlag(p, "SeenLabLift")
		if Survivors.isPlaying(p) then
			PlayerData.setFlag(p, "Survivor:Lab")
		end
	end
	state:SetAttribute("RideAt", now() + 0.4)
	EndChoice.win() -- (Match stops the rounds; it waits out the ride in Lab.finish)
	print("[Lab] THE LIFT RISES: match won (" .. why .. ")")
end

local function onPlatform(p: Player, plat: BasePart): boolean
	local _, root = Survivors.standing(p)
	if not root then
		return false
	end
	local loc = plat.CFrame:PointToObjectSpace(root.Position)
	return math.abs(loc.X) <= plat.Size.X / 2 + 1 and math.abs(loc.Z) <= plat.Size.Z / 2 + 1
		and loc.Y >= -plat.Size.Y / 2 - 1 and loc.Y <= plat.Size.Y / 2 + Config.Lift.BoardUp
end

local function board()
	if won or stage == "board" then
		return
	end
	setStage("board")
	local my = gen
	task.spawn(function()
		local since: number? = nil
		while my == gen and stage == "board" and playing() do
			local plat = LabHooks.one("LiftPlatform")
			local n, m = 0, 0
			for _, p in Survivors.list() do
				if Survivors.standing(p) then
					m += 1
					if plat and onPlatform(p, plat) then
						n += 1
					end
				end
			end
			local txt = ("%d/%d"):format(n, m)
			if state:GetAttribute("Board") ~= txt then
				state:SetAttribute("Board", txt)
				refreshGoal()
			end
			if not plat or (m > 0 and n >= m) then
				since = since or os.clock()
				if os.clock() - since >= Config.Lift.BoardHold then
					ride(if plat then "everyone aboard" else "no LiftPlatform hook")
					return
				end
			else
				since = nil
			end
			task.wait(0.2)
		end
	end)
end

local function insertKeycard(player: Player)
	if not on or not playing() or won then
		return
	end
	if not liftPower then
		return need(player, "THE LIFT HAS NO POWER")
	elseif stage ~= "lift" then
		return
	elseif not LabItems.take(player, "Keycard") then
		return need(player, "YOU NEED THE DIRECTOR'S KEYCARD")
	end
	label("Lift", "KEYCARD ACCEPTED", nil, false)
	openDoor("LiftDoor", 9)
	news({ kind = "LiftOpen", by = player.DisplayName })
	print(("[Lab] %s swipes the keycard: the lift door opens"):format(player.Name))
	setStage("vote")
	local queued = EndChoice.queue({
		map = "Lab",
		title = "THE LIFT HAS POWER",
		escapeLabel = "RIDE THE LIFT",
		escapeDesc = "RIDE UP TO THE SURFACE AND END THE RUN",
		endlessDesc = "STAY DOWN HERE FOR MORE XP",
		onEscape = board,
		onEndless = function()
			setStage("endless")
			print("[Lab] ENDLESS: the lift waits")
		end,
	})
	if not queued then
		board() -- (an ENDLESS earlier this match, or the vote is busy: straight to the lift)
	end
end

-- ---------------------------------------------------------------- items + bosses
local function onTaken(_player: Player, id: string, kind: string)
	if kind == "Code" then
		state:SetAttribute("Code", true)
		say("Code")
		refreshTerminals()
		if power ~= "off" and stage ~= "hack" and uploadsDone() < 3 then
			setStage("hack")
		else
			refreshGoal()
		end
	elseif kind == "Keycard" and stage == "keycard" then
		say("Keycard")
		refreshGoal()
	else
		refreshGoal()
	end
	local _ = id
end

local function reward(what: string, pos: Vector3?, why: string)
	if not on or given[what] or not playing() then
		return
	end
	given[what] = true
	local at = pos or (level:FindFirstChild("PlayerSpawn") :: BasePart).Position
	print(("[Lab] %s gives %s"):format(why, what))
	if what == "Code" then
		LabItems.drop("Code", "Code", at, why)
		news({ kind = "Loot", item = "Code" })
		if power ~= "off" then
			setStage("code")
		end
	elseif what == "Rod" then
		LabItems.drop("Rod", "Rod", at, why)
		news({ kind = "Loot", item = "Rod" })
		readyStory("RodBayDoor", why)
		say("Rod")
		if uploadsDone() >= 3 then
			setStage("rod")
		end
	elseif what == "Obs" then
		readyStory("ObsStair", why)
		news({ kind = "Obs" })
		say("Obs")
		if stage == "boss15" then
			setStage("boss20")
		end
	elseif what == "Keycard" then
		cut(why) -- (his phase 3 usually did it already)
		LabItems.drop("Keycard", "Keycard", at, why)
		news({ kind = "Loot", item = "Keycard" })
		setStage(if liftPower then "lift" else "keycard")
	elseif what == "Core" then
		given.Core = nil -- (a retry of r25 brings it back)
		giantDown(why)
	end
end

-- the round 10 entrance (map3 published review: "round 10 boss in lab map doesnt spawn properly"): the Chief used to pop
-- into the Server Room 8 studs off a shut Rod Bay shutter, facing it (Zombies faced every map spot at PlayerSpawn, which
-- lies behind the Rod Bay). Now the shutter rolls up into the wall, he stands in its mouth facing the room, and it rolls
-- back down behind him (the Seal never moves: the Rod Bay stays shut to players until his rod opens it).
local function shutterOf(hook: string): Model?
	local h = LabHooks.one(hook)
	local target = h and LabHooks.target(h)
	local leaf = target and target:FindFirstChild("Leaf")
	local sh = leaf and leaf:FindFirstChild("Shutter")
	return if sh and sh:IsA("Model") then sh else nil
end

local function cycleShutter(hook: string, rise: number, hold: number)
	local sh = shutterOf(hook)
	local h = LabHooks.one(hook)
	if not (sh and h) or doorState[hook] ~= "sealed" then
		return
	end
	local rest = sh:GetPivot()
	local up = h.Size.Y * 0.92
	local function slide(from: number, to: number, T: number)
		local t0 = os.clock()
		while sh.Parent do
			local a = math.min(1, (os.clock() - t0) / T)
			local e = a * a * (3 - 2 * a)
			sh:PivotTo(rest * CFrame.new(0, from + (to - from) * e, 0))
			if a >= 1 then
				break
			end
			task.wait()
		end
	end
	rollNews(hook, true)
	slide(0, up, rise)
	task.wait(hold)
	if doorState[hook] == "sealed" then
		rollNews(hook, false)
		slide(up, 0, rise + 0.4)
	end
	sh:PivotTo(rest) -- (exactly home: Unlocks rolls it from where it rests when the door finally opens)
end

-- Zombies.mapHooks.spot: where a tier's boss comes in (out of the Rod Bay, the biggest tank, the Observatory stair) +
-- the point he faces (nil = PlayerSpawn)
local function bossSpot(tier: number, _kind: string): (Vector3?, Vector3?)
	local kind = Config.BossSpawn[tier]
	local hook = kind and LabHooks.one(kind)
	if not hook then
		return nil, nil
	end
	if kind == "TankBig" then
		hook:SetAttribute("Broken", true) -- (the map / LabCore shatter it)
	end
	-- a story door's LookVector points INTO the zone it opens (HOOKS.md): the boss comes out on the near side; a tank
	-- faces where it bursts. Clear of the hook's own depth (TankBig is 20 deep).
	local base = LabHooks.floor(hook)
	if kind == "RodBayDoor" then
		local E = Config.ChiefEntrance
		if doorState.RodBayDoor == "sealed" and shutterOf(kind) then
			task.spawn(cycleShutter, kind, E.Rise, E.Hold)
			task.wait(E.Rise * 0.85) -- (he appears as the shutter clears his head)
		end
		return (base * CFrame.new(0, 0, E.Out)).Position, (base * CFrame.new(0, 0, E.Out + 30)).Position
	end
	local out = hook.Size.Z / 2 + 7
	return (base * CFrame.new(0, 0, if kind == "TankBig" then -out else out)).Position, nil
end

-- ---------------------------------------------------------------- the round hooks (Match)
function Lab.roundStart(round: number)
	if not on then
		return
	end
	LabContainment.round(round)
	coreCall("setRound", round)
	for hook in Config.StoryDoors do -- (a READY story door nobody opened: it opens now, never a soft lock)
		if doorState[hook] == "ready" then
			openStory(hook, ("round %d start, nobody opened it"):format(round))
		end
	end
	if round == Config.FinalRound and not liftPower and stage ~= "breakout" then
		print("[Lab] round 25: the breakout")
	end
end

function Lab.roundEnd(round: number)
	if not on then
		return
	end
	if round == Config.Heart.Stop then
		state:SetAttribute("HeartStopAt", now()) -- (client: the heartbeat stops, Silence s of nothing)
	end
end

function Lab.on(): boolean
	return on
end

function Lab.won(): boolean
	return won
end

-- Match: wait out the ride + the end card before the results
function Lab.finish()
	while os.clock() < endsAt do
		task.wait(0.2)
	end
end

function Lab.canRetry(round: number): boolean
	return on and not won and round == Config.FinalRound and workspace:GetAttribute("Hardcore") ~= true
end

-- Match: everyone fell on round 25 -> it starts over (the giant's fight with it)
function Lab.retry(round: number): boolean
	if not Lab.canRetry(round) then
		return false
	end
	giantAlive = false
	gen += 1
	news({ kind = "Retry", round = round })
	print("[Lab] the team fell on round 25: it restarts")
	return true
end

-- ---------------------------------------------------------------- reset (Match.runGame)
function Lab.reset()
	if not on then
		return
	end
	gen += 1
	won, giantAlive, liftPower, uploading, cellsIn = false, false, false, nil, 0
	endsAt = 0
	table.clear(given)
	table.clear(uploads)
	table.clear(pushed)
	for _, m in rigCells do
		m:Destroy()
	end
	table.clear(rigCells)
	if rodModel then
		rodModel:Destroy()
		rodModel = nil
	end
	LabItems.reset()
	LabContainment.reset()
	for _, a in { "SwitchAt", "Uploading", "UploadPaused", "LowerAt", "LowerTime", "DefendLeft", "DefendTime", "DefendPaused",
		"Board", "RideAt", "HeartStopAt" } do
		state:SetAttribute(a, nil)
	end
	state:SetAttribute("Won", false)
	state:SetAttribute("LiftPower", false)
	state:SetAttribute("CellsIn", 0)
	state:SetAttribute("Code", false)
	state:SetAttribute("Uploads", 0)
	for _, id in Config.Upload.Order do
		state:SetAttribute(id, 0)
	end
	setPower("off")
	for _, p in LabHooks.all("PerkSpot") do
		p:SetAttribute("Powered", nil)
	end
	for _, k in { "BlastDoorEast", "RodBayDoor", "ObsStair", "LiftDoor", "TankBig" } do
		for _, h in LabHooks.all(k) do
			h:SetAttribute("Open", nil)
			h:SetAttribute("Broken", nil)
		end
	end
	for _, z in Config.Sealed do
		Unlocks.lockZone(z, true)
	end
	for hook in Config.StoryDoors do
		setDoor(hook, "sealed")
	end
	if serverDoor then
		serverDoor.prompt:SetAttribute("Label", "NEEDS BACKUP POWER")
	end
	-- 3 of the 4 cell spots, at random
	local spots = LabHooks.all("CoolantSpot")
	local rng = Random.new()
	for i = #spots, 2, -1 do
		local j = rng:NextInteger(1, i)
		spots[i], spots[j] = spots[j], spots[i]
	end
	for i = 1, math.min(Config.Cells.Count, #spots) do
		LabItems.drop("Cell" .. i, "Cell", LabHooks.floor(spots[i]).Position, "spot " .. tostring(spots[i]:GetAttribute("Spot")))
	end
	if #spots < Config.Cells.Count then
		warn(("[Lab] only %d CoolantSpot hooks: %d cells"):format(#spots, #spots))
	end
	label("Rig", "INSERT COOLANT CELL", ("COOLANT RIG 0/%d"):format(Config.Cells.Count), true)
	label("Switch", "NEEDS 3 COOLANT CELLS", nil, true)
	label("Crane", "LOAD THE REACTOR ROD", nil, true)
	label("Lift", "THE LIFT HAS NO POWER", "FREIGHT LIFT", true)
	refreshTerminals()
	setStage("cells")
end

-- ---------------------------------------------------------------- Dev hooks
local ORDER = { "cells", "power", "code", "hack", "rod", "load", "obs", "keycard", "giant", "lift" }

local function firstPlayer(): Player?
	for _, p in Survivors.list() do
		return p
	end
	return Players:GetPlayers()[1]
end

local function devGive(p: Player, id: string, kind: string)
	local _, root = Survivors.standing(p)
	local at = if root then root.Position + root.CFrame.LookVector * 5 else (level :: any).PlayerSpawn.Position
	if LabItems.status(id) ~= "World" then
		LabItems.drop(id, kind, at, "DevLab")
	end
	local held, _ = LabItems.carrying(p)
	if held and held ~= id then
		LabItems.take(p) -- (dev: hands free)
	end
	LabItems.give(p, id, kind)
	onTaken(p, id, kind)
end

local function devStep(step: string, p: Player)
	if step == "cells" and cellsIn < Config.Cells.Count then
		for i = cellsIn + 1, Config.Cells.Count do
			devGive(p, "Cell" .. i, "Cell")
			cellIn(p)
		end
	elseif step == "power" and power == "off" then
		if stage == "switch" then
			backupPower("DevLab")
		end
		task.wait(Config.Cells.SwitchDelay * fast() + 0.2)
	elseif step == "code" and state:GetAttribute("Code") ~= true then
		given.Code = true
		devGive(p, "Code", "Code")
	elseif step == "hack" and uploadsDone() < 3 then
		for _, id in Config.Upload.Order do
			if (uploads[id] or 0) < 1 then
				uploadDone(id)
			end
		end
	elseif step == "rod" and not given.Rod then
		reward("Rod", nil, "DevLab")
		rodOpen("DevLab")
		devGive(p, "Rod", "Rod")
		if stage ~= "rod" then
			setStage("rod")
		end
	elseif step == "load" and power ~= "full" and power ~= "cut" then
		fullPower("DevLab")
	elseif step == "obs" and not given.Obs then
		reward("Obs", nil, "DevLab")
		openStory("ObsStair", "DevLab")
	elseif step == "keycard" and not given.Keycard then
		reward("Keycard", nil, "DevLab")
		devGive(p, "Keycard", "Keycard")
	elseif step == "giant" and not liftPower and not giantAlive then
		if not breakout() then
			giantDown("DevLab giant (no LabCore)")
		end
	elseif step == "lift" and stage == "lift" then
		local held = LabItems.carrying(p)
		if held ~= "Keycard" then
			devGive(p, "Keycard", "Keycard")
		end
		insertKeycard(p)
	end
end

local function devUpTo(target: string, p: Player)
	for _, step in ORDER do
		if step == target then
			break
		end
		devStep(step, p)
	end
end

local function dump()
	local a = state:GetAttributes()
	local keys = {}
	for k in a do
		table.insert(keys, k)
	end
	table.sort(keys)
	local out = {}
	for _, k in keys do
		table.insert(out, k .. "=" .. tostring(a[k]))
	end
	print("[Lab] STATE " .. table.concat(out, " "))
end

local function devLab(cmd: string)
	local p = firstPlayer()
	if not p then
		return warn("[Lab] DevLab: no player")
	end
	local step, arg = cmd:match("^(%a+):?(.*)$")
	print(("[Lab] DevLab %s (stage %s, round %d)"):format(cmd, stage, workspace:GetAttribute("Round") or 0))
	if step == "cells" or step == "code" or step == "rod" or step == "obs" or step == "keycard" or step == "giant" then
		devUpTo(step, p)
		devStep(step, p)
	elseif step == "power" then
		devUpTo("power", p)
		devStep("power", p)
	elseif step == "hack" then
		devUpTo("hack", p)
		if arg == "all" or arg == "" then
			devStep("hack", p)
		elseif (uploads[arg:upper()] or 0) < 1 then
			uploadDone(arg:upper())
		end
	elseif step == "upload" then
		devUpTo("hack", p)
		hack(p, arg:upper())
	elseif step == "load" then
		devUpTo("load", p)
		if LabItems.carrying(p) ~= "Rod" then
			devGive(p, "Rod", "Rod")
		end
		loadRod(p)
	elseif step == "fullpower" then
		devUpTo("load", p)
		devStep("load", p)
	elseif step == "cut" then
		cut("DevLab")
	elseif step == "breach" then
		LabContainment.breach(tonumber(arg))
	elseif step == "kill" then
		giantDown("DevLab kill")
	elseif step == "lift" then
		devUpTo("lift", p)
		if not liftPower then
			giantDown("DevLab lift")
		end
		devStep("lift", p)
	elseif step == "board" then
		devUpTo("lift", p)
		if not liftPower then
			giantDown("DevLab board")
		end
		if stage == "lift" then
			devStep("lift", p)
		end
		board()
	elseif step == "ride" then
		ride("DevLab ride")
	elseif step == "r" then
		local n = tonumber(arg)
		if n then
			workspace:SetAttribute("DevRound", n)
		end
	elseif step == "state" then
		dump()
		return
	elseif step == "reset" then
		Lab.reset()
	else
		return warn("[Lab] DevLab: unknown " .. cmd)
	end
	dump()
end

-- ---------------------------------------------------------------- start
function Lab.start()
	state = ReplicatedStorage:FindFirstChild("Lab") or Instance.new("Folder")
	state.Name = "Lab"
	on = LabHooks.on()
	state:SetAttribute("On", on)
	state.Parent = ReplicatedStorage
	if not on then
		return
	end
	level = LabHooks.level()
	LabItems.setup(level, state, news, onTaken)
	LabContainment.setup(state, news, say)

	-- prompts on the hooks
	prompt("Rig", LabHooks.one("CoolantRig"), { action = "INSERT COOLANT CELL", object = "COOLANT RIG", hold = Config.Cells.InsertHold }, cellIn)
	prompt("Switch", LabHooks.one("PowerSwitch"), { action = "NEEDS 3 COOLANT CELLS", object = "BACKUP POWER", hold = Config.Cells.SwitchHold }, function(player)
		if stage == "switch" and Survivors.standing(player) and playing() then
			backupPower("switch thrown by " .. player.Name)
		elseif stage == "cells" then
			need(player, ("THE RIG NEEDS %d COOLANT CELLS"):format(Config.Cells.Count))
		end
	end)
	for _, id in Config.Upload.Order do
		prompt(id, LabHooks.one("Terminal", "Id", id), { action = "HACK TERMINAL", object = "SERVER " .. id, hold = Config.Upload.Hack }, function(player)
			hack(player, id)
		end)
	end
	prompt("Crane", LabHooks.one("RodLoad"), { action = "LOAD THE REACTOR ROD", object = "ROD CRANE", hold = Config.Rod.LoadHold }, loadRod)
	prompt("Lift", LabHooks.one("LiftKeySlot"), { action = "THE LIFT HAS NO POWER", object = "FREIGHT LIFT", hold = Config.Lift.InsertHold }, insertKeycard)
	-- the story doors' panels (Build/LabRework doorPanel, attr PanelFor): SEALED says who opens it, READY opens it
	for _, d in level:GetDescendants() do
		local hook = d:IsA("BasePart") and d:GetAttribute("PanelFor")
		if hook and Config.StoryDoors[hook] then
			panels[hook] = d
		end
	end
	for hook, cfg in Config.StoryDoors do
		prompt("Door_" .. hook, panels[hook], { action = "SEALED", object = cfg.Name, reach = 8 }, function(player)
			if not playing() or not Survivors.standing(player) then
				return
			end
			if doorState[hook] == "ready" then
				openStory(hook, "opened at its panel by " .. player.Name)
			elseif doorState[hook] == "sealed" then
				need(player, cfg.Sealed)
			end
		end)
		setDoor(hook, "sealed")
	end

	-- the Server Room door: a normal buyable, sealed (Unlocks.lockZone) until backup power
	local buyables = level:FindFirstChild("Buyables")
	for _, b in buyables and buyables:GetChildren() or {} do
		local pr = b:FindFirstChildOfClass("ProximityPrompt")
		if pr and b:GetAttribute("Opens") == Config.ServerZone then
			serverDoor = { prompt = pr, label = pr:GetAttribute("Label") }
			if not pr:GetAttribute("Cost") then
				pr:SetAttribute("Cost", Config.Costs.ServerDoor)
			end
		end
	end

	-- bosses: named drops, the fight's last kill as a fallback, the Director's phase 3
	BossLoot.defeated().Event:Connect(function(kind, deathCFrame, round)
		local what = Config.Bosses[tostring(kind)]
		local pos = if typeof(deathCFrame) == "CFrame" then deathCFrame.Position elseif typeof(deathCFrame) == "Vector3" then deathCFrame else nil
		if what then
			reward(what, pos, ("%s (round %s)"):format(tostring(kind), tostring(round)))
		end
	end)
	Zombies.onBossDown(function(tier, last, pos)
		local what = Config.Tiers[tier]
		if last and what then
			task.delay(0.5, reward, what, pos, "boss tier " .. tier)
		end
	end)
	Zombies.mapHooks({
		spot = bossSpot,
		external = function(_tier, kind)
			return kind == "SubjectZero" and breakout()
		end,
		hold = function()
			return giantAlive
		end,
	})
	-- LabCore's death signal (any of: BindableEvent, a signal, a function taking a callback)
	local c = core()
	local d = c and c.onDeath
	local function dead()
		giantDown("LabCore.onDeath")
	end
	if typeof(d) == "Instance" and d:IsA("BindableEvent") then
		d.Event:Connect(dead)
	elseif typeof(d) == "RBXScriptSignal" or (type(d) == "table" and type(d.Connect) == "function") then
		d:Connect(dead)
	elseif type(d) == "function" then
		d(dead)
	elseif c then
		warn("[Lab] LabCore has no onDeath: the lift needs DevLab kill")
	end

	-- the clock: uploads, the core defence, the Director's phase 3
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(0.2)
			local t = os.clock()
			local dt = t - last
			last = t
			if playing() then
				tickUpload(dt)
				tickDefend(dt)
				if power ~= "cut" and level:GetAttribute("BossAlive") == "Director" then
					for _, z in workspace.Zombies:GetChildren() do
						if z:GetAttribute("BossKind") == "Director" and (z:GetAttribute("Phase") or 1) >= 3 then
							cut("the Director's phase 3")
						end
					end
				end
			end
		end
	end)

	Lab.reset()

	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevLab"):Connect(function()
			local cmd = workspace:GetAttribute("DevLab")
			if type(cmd) == "string" and cmd ~= "" then
				workspace:SetAttribute("DevLab", nil)
				task.spawn(devLab, cmd:lower())
			end
		end)
	end
end

return Lab
