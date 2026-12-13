-- THE WARDEN'S SECRET (Blackwell easter egg, maps/Blackwell/EASTER_EGG.md), server half. The build is
-- Build/BlackwellSecret (Level1.Structure.Blackwell.WardenSecret); the client half is World/WardenEgg.
--   Three tape recorders (attr EggOrder 1..3). Play them in the order of their dates: each right one plays its log
--   (~15 s; the others wait), a wrong one chews the tape (static) and the order starts over.
--   The third log ends -> the bookcase grinds back and slides aside (the clients animate it from attr Solved; the
--   server snaps it open when they are done), a banner for everyone, a short camera shot for anyone in the office.
--   On the pedestal: THE LULLABY (Config/Weapons Lullaby). One per match: the first to take it; back on the pedestal
--   if its holder leaves the game.
-- State for the clients on the WardenSecret folder: Step (0..3), Play = "order|kind|serverTime" (kind tape / static),
-- Solved = serverTime, Taken = player name. Each recorder model gets attr Found = true once anyone has pressed it this
-- match (right or wrong): client World/ItemGlow stops outlining it then (and all of them once Solved).
-- Studio hook: workspace attr DevEgg = tape1 | tape2 | tape3 | solve | reset | weapon (dawn-studio-test).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Combat = require(script.Parent.Combat)
local Survivors = require(script.Parent.Survivors)
local DevPrompt = require(script.Parent.DevPrompt)

local WardenEgg = {}

local GUN = "Lullaby"
local OPEN_TIME = 3.7 -- s the clients' grind-back-and-slide takes (World/WardenEgg), then the server snaps it open
local SOLVE_DELAY = 0.6 -- s after the last log ends

local folder: Folder?
local door: Model?
local recorders = {} -- order -> model
local step = 0
local busyUntil = 0
local solved = false
local takenBy: number? -- UserId
local gen = 0 -- bumps on reset: pending timers from an old run stand down
local pedestalPrompt: ProximityPrompt?

local function now()
	return workspace:GetServerTimeNow()
end

local function mainPart(m: Model): BasePart?
	local best, size = nil, 0
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local s = p.Size.X * p.Size.Y * p.Size.Z
			if s > size then
				best, size = p, s
			end
		end
	end
	return best
end

local function signal(order: number, kind: string)
	if folder then
		folder:SetAttribute("Play", ("%d|%s|%.3f"):format(order, kind, now()))
	end
end

local function setPrompts()
	for _, rec in recorders do
		local prompt = rec:FindFirstChild("EggPrompt", true) :: ProximityPrompt?
		if prompt then
			prompt.Enabled = not solved
		end
	end
	if pedestalPrompt then
		pedestalPrompt.Enabled = solved and takenBy == nil
	end
end

local function slotFor(player: Player): number
	for i = 1, Weapons.GunSlots do
		local n = player:GetAttribute("Slot" .. i)
		if not n or n == "" then
			return i
		end
	end
	return Combat.owns(player, player:GetAttribute("Weapon")) or Combat.owns(player, player:GetAttribute("LastGun")) or 1
end

-- the gun on the pedestal's cloth (a scaled, anchored copy of Models.Weapons.Lullaby, its left side to the door)
local function showGun(on: boolean)
	local f = folder
	if not f then
		return
	end
	f:SetAttribute("GunShown", on)
	local old = f:FindFirstChild("DisplayGun")
	if old then
		old:Destroy()
	end
	local spot = f:FindFirstChild("GunSpot") :: BasePart?
	local models = ReplicatedStorage:FindFirstChild("Models")
	local src = models and models:FindFirstChild("Weapons") and models.Weapons:FindFirstChild(GUN) :: Model?
	if not on or not spot or not src then
		return
	end
	local m = src:Clone()
	m.Name = "DisplayGun"
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		end
	end
	m:ScaleTo(1.6)
	m:PivotTo(spot.CFrame)
	local cf, size = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + Vector3.new(spot.Position.X - cf.X, spot.Position.Y - (cf.Y - size.Y / 2) + 0.01, spot.Position.Z - cf.Z))
	local dose = m:FindFirstChild("VialDose", true)
	if dose and dose:IsA("BasePart") then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(150, 205, 165), 6, 0.7, false
		l.Parent = dose
	end
	m.Parent = f
end

-- the bookcase grinds open (instant: straight to the open pose, for a late reset / the dev weapon shortcut)
local function solve(instant: boolean?)
	if solved or not folder then
		return
	end
	solved = true
	step = 3
	folder:SetAttribute("Step", 3)
	folder:SetAttribute("Solved", if instant then now() - 60 else now())
	setPrompts()
	local my = gen
	local function snap()
		if my == gen and door and folder then
			door:PivotTo(folder:GetAttribute("DoorOpen"))
		end
	end
	if instant then
		snap()
	else
		task.delay(OPEN_TIME, snap)
	end
	print(("[WardenEgg] the Warden's secret is open%s"):format(if instant then " (dev, instant)" else ""))
end

local function press(player: Player?, rec: Model)
	if solved or now() < busyUntil then
		return
	end
	local order = rec:GetAttribute("EggOrder")
	if type(order) ~= "number" then
		return
	end
	rec:SetAttribute("Found", true)
	if order == step + 1 then
		local tape = rec:GetAttribute("EggTape")
		local length = (Sounds[tape] and Sounds[tape].Length or 15) + 0.3
		busyUntil = now() + length
		signal(order, "tape")
		local my = gen
		task.delay(length, function()
			if my ~= gen or solved then
				return
			end
			step = order
			if folder then
				folder:SetAttribute("Step", step)
			end
			if step >= 3 then
				task.delay(SOLVE_DELAY, function()
					if my == gen then
						solve(false)
					end
				end)
			end
		end)
	else
		-- out of order: the tape chews, the order starts over
		busyUntil = now() + 1.4
		step = 0
		if folder then
			folder:SetAttribute("Step", 0)
		end
		signal(order, "static")
	end
end

local function take(player: Player)
	if not solved or takenBy ~= nil or not Survivors.standing(player) then
		return
	end
	takenBy = player.UserId
	if folder then
		folder:SetAttribute("Taken", player.Name)
	end
	showGun(false)
	setPrompts()
	Combat.give(player, GUN, slotFor(player))
	print(("[WardenEgg] %s took the %s"):format(player.Name, GUN))
end

-- fresh match: tapes from the start, the bookcase shut, the gun on its pedestal
function WardenEgg.reset()
	if not folder then
		return
	end
	gen += 1
	step, busyUntil, solved, takenBy = 0, 0, false, nil
	for _, a in { "Play", "Solved", "Taken" } do
		folder:SetAttribute(a, nil)
	end
	folder:SetAttribute("Step", 0)
	for _, rec in recorders do
		rec:SetAttribute("Found", nil)
	end
	if door then
		door:PivotTo(folder:GetAttribute("DoorClosed"))
	end
	showGun(true)
	setPrompts()
end

local function firstPlayer(): Player?
	for _, p in Survivors.list() do
		return p
	end
	return Players:GetPlayers()[1]
end

local function prompt(parent: BasePart, name: string, action: string, object: string, label: string, fn)
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.Style = Enum.ProximityPromptStyle.Custom
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = 0.2
	p.MaxActivationDistance = 6
	p.RequiresLineOfSight = false
	p:SetAttribute("Label", label)
	p.Parent = parent
	p.Triggered:Connect(fn)
	DevPrompt.register(p, fn)
	return p
end

function WardenEgg.start()
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	if not level or level:GetAttribute("Map") ~= "Blackwell" then
		return
	end
	local found = level:FindFirstChild("WardenSecret", true)
	if not found then
		warn("[WardenEgg] no WardenSecret in the map: run Build/BlackwellSecret.apply in Edit")
		return
	end
	folder = found :: Folder
	local f = folder :: Folder
	local ref = f:FindFirstChild("Door") :: ObjectValue?
	door = ref and ref.Value :: Model?
	local recs = f:FindFirstChild("Recorders")
	for _, d in recs and recs:GetChildren() or {} do
		local m = if d:IsA("ObjectValue") then d.Value else d
		if m and m:IsA("Model") and type(m:GetAttribute("EggOrder")) == "number" then
			recorders[m:GetAttribute("EggOrder")] = m
			local part = mainPart(m)
			if part then
				prompt(part, "EggPrompt", "Play tape", m:GetAttribute("EggDate") or "", "PLAY TAPE", function(player)
					press(player, m)
				end)
			end
		end
	end
	local column = f:FindFirstChild("Pedestal") :: BasePart?
	if column then
		pedestalPrompt = prompt(column, "TakePrompt", "Take", "THE LULLABY", "TAKE THE LULLABY", take)
	end
	-- its holder left: it waits on the pedestal again
	Players.PlayerRemoving:Connect(function(player)
		if takenBy == player.UserId then
			takenBy = nil
			f:SetAttribute("Taken", nil)
			showGun(true)
			setPrompts()
		end
	end)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevEgg"):Connect(function()
			local cmd = workspace:GetAttribute("DevEgg")
			if type(cmd) ~= "string" or cmd == "" then
				return
			end
			workspace:SetAttribute("DevEgg", nil)
			local n = tonumber(cmd:match("^tape(%d)$"))
			if n and recorders[n] then
				busyUntil = 0 -- dev: no waiting out a log
				press(firstPlayer(), recorders[n])
			elseif cmd == "solve" then
				solve(false)
			elseif cmd == "reset" then
				WardenEgg.reset()
			elseif cmd == "weapon" then
				solve(true)
				local p = firstPlayer()
				if p then
					take(p)
				end
			end
			workspace:SetAttribute("DevEggResult", ("%s: step %d solved %s taken %s"):format(cmd, step, tostring(solved), tostring(takenBy)))
		end)
	end
	WardenEgg.reset()
end

return WardenEgg
