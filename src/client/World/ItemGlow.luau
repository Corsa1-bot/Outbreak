-- Item outlines, every map (fuses / files / tapes only exist on Blackwell; Map 3's cells / code / rod / keycard; syringes + defibs everywhere) (user 2026-12-13: "fuse ... highlighted so player can see it in the rooms",
-- "syringes ... needs highlight", files + tapes until discovered). One pool of POOL Highlights (Roblox draws ~31 at once
-- and ElementStatus / LastZombie / VaultCell use some) moved onto the nearest RANGE studs of lying items, every SCAN s.
-- Outline-led in each item's own colour with a faint fill and a slow breath, fading out with distance. Depth Occluded
-- (never through walls) except within XRAY studs, where it shows through what's in the way: a fuse lying under a
-- workbench was invisible Occluded even 13 studs off (Studio 2026-12-13, FuseSpot_1).
--   Fuses: Level1.Fuses (Services/Progress). Syringes, defibs, Patient Files: Level1.Pickups (Services/Pickups); a
--     file only while it isn't in this player's collection (player attr FilesFound "1,4,7": saved, so a read file
--     stays plain in every later match). Tapes: the WardenSecret recorders until one has been pressed this match (attr
--     Found, right or wrong: you know where it is now) and all of them once the secret is Solved.
-- Studio: client attr workspace.ItemGlowDebug = true prints the picks each scan.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Fx = require(script.Parent.Parent.FX.Fx)

local player = Players.LocalPlayer

local POOL = 6
local RANGE = 60 -- studs from the camera
local FADE_FROM = 36 -- outline starts fading here, gone at RANGE
local SCAN = 0.25
local BREATH = 2.6 -- s per pulse
local XRAY = 16 -- closer than this the outline shows through furniture (and a thin wall: fine, it's that close)

-- outline colour per item (a lighter tint of the item, so the line reads on dark wood and tile)
local STYLE = {
	Fuse = Color3.fromRGB(255, 214, 160), -- warm cream (ceramic + the amber glow)
	Syringe = Color3.fromRGB(255, 160, 84), -- adrenaline amber
	Defib = Color3.fromRGB(150, 245, 160), -- its green ready light
	File = Color3.fromRGB(240, 214, 160), -- manila
	Tape = Color3.fromRGB(190, 210, 240), -- cool steel, the egg's own
}
-- Map 3 shared items (Level1.LabItems, Services/LabItems): coolant cells, the access code, the rod, the keycard
for kind, it in require(game:GetService("ReplicatedStorage").Shared.Config.Lab).Items do
	STYLE["Lab" .. kind] = it.Color:Lerp(Color3.new(1, 1, 1), 0.35)
end

local ItemGlow = {}
local level: Instance?
local secret: Instance?
local pool: { Highlight } = {}
local assigned: { [Highlight]: { model: Model, kind: string, dist: number }? } = {}

local function filesRead(): { [number]: boolean }
	local set = {}
	for n in tostring(player:GetAttribute("FilesFound") or ""):gmatch("%d+") do
		set[tonumber(n) :: number] = true
	end
	return set
end

-- every lying item this player should see outlined: { model, kind }
local function candidates(): { any }
	local out = {}
	local lvl = level :: Instance
	local fuses = lvl:FindFirstChild("Fuses")
	for _, m in fuses and fuses:GetChildren() or {} do
		if m:IsA("Model") then
			table.insert(out, { model = m, kind = "Fuse" })
		end
	end
	local pickups = lvl:FindFirstChild("Pickups")
	if pickups then
		local read = filesRead()
		for _, m in pickups:GetChildren() do
			if m:IsA("Model") then
				local n = m:GetAttribute("File")
				if n then
					if not read[n] then
						table.insert(out, { model = m, kind = "File" })
					end
				elseif m.Name == "AdrenalineSyringe" then
					table.insert(out, { model = m, kind = "Syringe" })
				elseif m.Name == "Defibrillator" then
					table.insert(out, { model = m, kind = "Defib" })
				end
			end
		end
	end
	local lab = lvl:FindFirstChild("LabItems")
	for _, m in lab and lab:GetChildren() or {} do
		local kind = m:IsA("Model") and m:GetAttribute("LabItem")
		if kind and STYLE["Lab" .. kind] then
			table.insert(out, { model = m, kind = "Lab" .. kind })
		end
	end
	local s = secret
	if s and type(s:GetAttribute("Solved")) ~= "number" then
		local recs = s:FindFirstChild("Recorders")
		for _, d in recs and recs:GetChildren() or {} do
			local m = if d:IsA("ObjectValue") then d.Value else d
			if m and m:IsA("Model") and not m:GetAttribute("Found") then
				table.insert(out, { model = m, kind = "Tape" })
			end
		end
	end
	return out
end

-- The pool lives in Fx.highlights: a Highlight with no Adornee outlines its parent if that is a Model (Fx.lua).

local function newHighlight(): Highlight
	local h = Instance.new("Highlight")
	h.Name = "ItemGlow"
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Enabled = false
	h.Parent = Fx.highlights
	return h
end

local function scan()
	local cam = workspace.CurrentCamera
	if not level or not cam then
		return
	end
	local picks = {}
	if not player:GetAttribute("InMenu") then
		local eye = cam.CFrame.Position
		for _, c in candidates() do
			if c.model.Parent then
				local d = (c.model:GetPivot().Position - eye).Magnitude
				if d <= RANGE then
					c.dist = d
					table.insert(picks, c)
				end
			end
		end
		table.sort(picks, function(a, b)
			return a.dist < b.dist
		end)
	end
	for i, h in pool do
		local c = picks[i]
		if c then
			if h.Adornee ~= c.model then
				h.Adornee = c.model
				h.OutlineColor = STYLE[c.kind]
				h.FillColor = STYLE[c.kind]
			end
			assigned[h] = c
			h.Enabled = true
		else
			assigned[h] = nil
			h.Enabled = false
			h.Adornee = nil
		end
	end
	if workspace:GetAttribute("ItemGlowDebug") then
		local names = {}
		for i = 1, math.min(#picks, POOL) do
			table.insert(names, ("%s %.0f"):format(picks[i].model.Name, picks[i].dist))
		end
		print("[ItemGlow] " .. #picks .. " in range: " .. table.concat(names, ", "))
	end
end

-- the breath + distance fade, per frame on the few lit ones
local function draw()
	local cam = workspace.CurrentCamera
	local t = os.clock()
	local breath = 0.5 + 0.5 * math.sin(t * math.pi * 2 / BREATH)
	for h, c in assigned do
		if not (c and c.model.Parent and h.Adornee) then
			-- gone between scans: off at once, never a nil-Adornee Highlight left on
			h.Enabled = false
			h.Adornee = nil
			assigned[h] = nil
		elseif cam then
			local d = (c.model:GetPivot().Position - cam.CFrame.Position).Magnitude
			local far = math.clamp((d - FADE_FROM) / (RANGE - FADE_FROM), 0, 1)
			h.OutlineTransparency = 0.12 + 0.3 * breath + 0.55 * far
			h.FillTransparency = 0.8 + 0.1 * (1 - breath) + 0.1 * far
			local mode = if d < XRAY then Enum.HighlightDepthMode.AlwaysOnTop else Enum.HighlightDepthMode.Occluded
			if h.DepthMode ~= mode then
				h.DepthMode = mode
			end
		end
	end
end

function ItemGlow.start()
	task.spawn(function()
		local map = workspace:WaitForChild("Map", 60)
		level = map and map:WaitForChild("Level1", 60)
		if not level then
			return
		end
		for _ = 1, POOL do
			table.insert(pool, newHighlight())
		end
		local bwMap = level:GetAttribute("Map") == "Blackwell"
		task.spawn(function()
			if not bwMap then
				return -- the Warden's Secret tapes: Blackwell only
			end
			local structure = (level :: Instance):WaitForChild("Structure", 30)
			local bw = structure and structure:WaitForChild("Blackwell", 30)
			secret = bw and bw:WaitForChild("WardenSecret", 30)
		end)
		RunService.RenderStepped:Connect(draw)
		while true do
			scan()
			task.wait(SCAN)
		end
	end)
end

return ItemGlow
