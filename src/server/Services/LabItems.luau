-- Map 3 (The Lab) shared items (Config/Lab.Items; models Shared/Modules/LabItemModels): the coolant cells, the access
-- code, the reactor rod, the Director's keycard. Plain helpers driven by Services/Lab (no start of its own).
--   A lying item = a glowing pickup in Level1.LabItems (BossLoot look: light pillar, motes, light pool; the client
--   turns + hums it, World/PickupSpin; outlined by World/ItemGlow), prompt "PICK UP <NAME>" (Kind "LabItem").
--   Carried items (Cell, Rod, Keycard): one per player; a copy rides on the holder's back. The holder down, dead or gone
--     = it drops glowing where they fell (checked every Config.CarryCheck s). A player already carrying one can't take
--     another (a "HANDS FULL" note). Team items (Code): picked up = the team has it for good.
-- State (late joiners + the client guide): ReplicatedStorage.Lab attrs Item_<id> = "" | "World" | "Held" | "Have" |
--   "Used", Item_<id>By = the holder's / finder's name; player attr LabCarry = the id they carry.
-- LabItems.setup(level, state, news, onTaken) / .reset() / .drop(id, kind, pos, why?) / .take(player, kind?) -> id? /
--   .holder(id) -> Player? / .carrying(player) -> id?, kind? / .status(id) -> string / .give(player, id, kind)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Lab)
local Models = require(ReplicatedStorage.Shared.Modules.LabItemModels)
local Survivors = require(script.Parent.Survivors)
local DevPrompt = require(script.Parent.DevPrompt)
local BossLoot = require(script.Parent.BossLoot)

local LabItems = {}
local level: Model
local state: Instance
local folder: Folder
local news: (any, Player?) -> ()
local onTaken: (Player, string, string) -> ()
local lying = {} -- [id] = Model in the world
local kinds = {} -- [id] = kind
local held = {} -- [id] = { player, model (on the back), last = Vector3 }
local gen = 0

local function setStatus(id: string, s: string, who: Player?)
	state:SetAttribute("Item_" .. id, s)
	state:SetAttribute("Item_" .. id .. "By", if who then who.DisplayName else "")
end

function LabItems.status(id: string): string
	return state:GetAttribute("Item_" .. id) or ""
end

function LabItems.holder(id: string): Player?
	local h = held[id]
	return h and h.player
end

function LabItems.carrying(player: Player): (string?, string?)
	for id, h in held do
		if h.player == player then
			return id, kinds[id]
		end
	end
	return nil, nil
end

local pickUp -- (below; prompts call it)

function LabItems.drop(id: string, kind: string, pos: Vector3, why: string?)
	if lying[id] then
		lying[id]:Destroy()
	end
	local cfg = Config.Items[kind]
	kinds[id] = kind
	local m = Models.build(kind, cfg.Color, cfg.Scale)
	m.Name = id
	m:SetAttribute("LabItem", kind)
	BossLoot.place(level, m, pos, Config.PickupHeight)
	local pr = BossLoot.dress(m, Config.PickupHeight, cfg.Color, {
		action = "PICK UP " .. cfg.Name, object = "THE LAB", kind = "LabItem", reach = Config.PickupReach,
	})
	pr.Triggered:Connect(function(player)
		pickUp(player, id)
	end)
	DevPrompt.register(pr, function(player)
		pickUp(player, id)
	end)
	m.Parent = folder
	lying[id] = m
	setStatus(id, "World")
	print(("[LabItems] %s (%s) lies at %s%s"):format(id, kind, tostring(m:GetAttribute("Ground")), if why then " (" .. why .. ")" else ""))
end

-- a copy on the holder's back (welded, massless, no collision)
local function ride(player: Player, kind: string): Model?
	local char = player.Character
	local torso = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")) :: BasePart?
	if not torso then
		return nil
	end
	local cfg = Config.Items[kind]
	local m = Models.build(kind, cfg.Color, (cfg.Scale or 1) * (if kind == "Rod" then 0.8 else 0.75))
	m.Name = "LabCarry"
	local tilt = if kind == "Rod" then CFrame.Angles(0, 0, math.rad(35)) else CFrame.Angles(0, 0, 0)
	m:PivotTo(torso.CFrame * CFrame.new(0, 0.2, torso.Size.Z / 2 + 0.45) * tilt)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.Massless = false, true
			if p ~= m.PrimaryPart then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = m.PrimaryPart, p
				w.Parent = p
			end
		end
	end
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = torso, m.PrimaryPart
	w.Parent = m.PrimaryPart
	m.Parent = char
	return m
end

function LabItems.give(player: Player, id: string, kind: string)
	kinds[id] = kind
	if lying[id] then
		lying[id]:Destroy()
		lying[id] = nil
	end
	if not Config.Items[kind].Carried then
		setStatus(id, "Have", player)
		return
	end
	local _, root = Survivors.standing(player)
	held[id] = { player = player, model = ride(player, kind), last = if root then root.Position else Vector3.zero }
	player:SetAttribute("LabCarry", id)
	setStatus(id, "Held", player)
end

function pickUp(player: Player, id: string)
	local kind = kinds[id]
	if not lying[id] or not kind or not Survivors.standing(player) or workspace:GetAttribute("GameState") ~= "Playing" then
		return
	end
	if Config.Items[kind].Carried and LabItems.carrying(player) then
		news({ kind = "HandsFull" }, player)
		return
	end
	LabItems.give(player, id, kind)
	print(("[LabItems] %s picked up by %s"):format(id, player.Name))
	news({ kind = "Picked", item = kind, id = id, by = player.DisplayName })
	onTaken(player, id, kind)
end

-- a carried item leaves its holder for good (socketed, loaded, inserted): the id, or nil if they hold none of `kind`
function LabItems.take(player: Player, kind: string?): string?
	local id, k = LabItems.carrying(player)
	if not id or (kind and k ~= kind) then
		return nil
	end
	local h = held[id]
	held[id] = nil
	if h.model then
		h.model:Destroy()
	end
	player:SetAttribute("LabCarry", nil)
	setStatus(id, "Used", player)
	return id
end

-- the holder fell / left: it drops where they were
local function dropFrom(id: string, why: string)
	local h = held[id]
	if not h then
		return
	end
	held[id] = nil
	if h.model then
		h.model:Destroy()
	end
	if h.player.Parent then
		h.player:SetAttribute("LabCarry", nil)
	end
	LabItems.drop(id, kinds[id], h.last, why)
	news({ kind = "Dropped", item = kinds[id], id = id, by = h.player.DisplayName })
end

local function watch()
	gen += 1
	local my = gen
	task.spawn(function()
		while my == gen do
			for id, h in held do
				local _, root = Survivors.standing(h.player)
				if root then
					h.last = root.Position
				elseif h.player.Parent == nil or not Survivors.isPlaying(h.player) then
					dropFrom(id, h.player.Name .. " left")
				else
					dropFrom(id, h.player.Name .. " fell")
				end
			end
			task.wait(Config.CarryCheck)
		end
	end)
end

function LabItems.reset()
	for _, m in lying do
		m:Destroy()
	end
	table.clear(lying)
	for id, h in held do
		if h.model then
			h.model:Destroy()
		end
		if h.player.Parent then
			h.player:SetAttribute("LabCarry", nil)
		end
		setStatus(id, "")
	end
	table.clear(held)
	for id in kinds do
		setStatus(id, "")
	end
	table.clear(kinds)
	folder:ClearAllChildren()
	for _, p in Players:GetPlayers() do
		p:SetAttribute("LabCarry", nil)
	end
	watch()
end

function LabItems.setup(lvl: Model, st: Instance, newsFn, takenFn)
	level, state, news, onTaken = lvl, st, newsFn, takenFn
	folder = level:FindFirstChild("LabItems") :: Folder or Instance.new("Folder")
	folder.Name = "LabItems"
	folder.Parent = level
end

return LabItems
