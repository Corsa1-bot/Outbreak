-- The gunsmith bench (Last Stop Garage). The server's E prompt (Services/Gunsmith) answers { open = true, mat = CFrame }:
-- the camera eases to a close bird's-eye view of the red mat, where your two guns lie (local clones with your skins and
-- fitted parts), side by side, framed together. The gun in focus (tabs, 1 / 2, or a click on it) gets a box per part slot (OPTIC / MUZZLE / UNDERBARREL / MAGAZINE) with a leader line
-- to where that part goes: "+" when empty, the part's name when fitted. Click a box (or the gun near it) to list that
-- slot's parts on the right: name, price, stat bars, BUY / EQUIP / REMOVE; power-only parts read TURN ON POWER until
-- workspace Power is on. Every buy / fit is asked of the server. E / Backspace / Esc / LEAVE hands the camera back
-- exactly where it was. You can't move while at the bench, and zombies can still hit you.
-- Scripted camera like Camera/SpawnCam: CamOverride + InGunsmith attrs (HUD, viewmodel and guns stand aside, the mouse
-- is free), CameraType stays Custom underneath, we draw at Camera+25.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local A = require(ReplicatedStorage.Shared.Config.Attachments)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local AttachModels = require(ReplicatedStorage.Shared.Modules.AttachModels)
local Skin = require(ReplicatedStorage.Shared.Modules.Skin)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local W = require(script.Parent.Widgets)
local Notice = require(script.Parent.Notice)
local Commas = require(script.Parent.Commas)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Settings = require(script.Parent.Parent.Settings)
local ViewLight = require(script.Parent.Parent.Combat.ViewLight)

local player = Players.LocalPlayer

local FOV = 50
local PANEL_W = 480 -- panel width at 1080p (the gun is framed in the space left of it)
local GOOD = Color3.fromRGB(122, 204, 112)
local ROW = { Optic = "top", Muzzle = "top", Under = "bottom", Mag = "bottom" }

local Bench = { open = false }

-- overlay ---------------------------------------------------------------------------------------------------------------
local gui = new("ScreenGui", {
	Name = "Gunsmith",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 8, -- over the HUD (hidden anyway under CamOverride), under the toast (40)
	Enabled = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- callouts live in plain screen pixels (they follow the 3D gun); the panel is a 1080p group scaled by fit()
local callouts = new("Frame", { Name = "Callouts", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })

local group = new("Frame", {
	Name = "Panel",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -24, 0.5, 0),
	Size = UDim2.fromOffset(PANEL_W, 940),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(group)
local panel = W.panel({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.12, Parent = group })

W.text({ Text = "GUNSMITH", TextSize = 46, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(24, 14), Size = UDim2.fromOffset(260, 54), Parent = panel })
new("Frame", { Position = UDim2.fromOffset(26, 70), Size = UDim2.fromOffset(60, 4), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = panel })
local pointsText = W.text({ Text = "", TextSize = 32, TextColor3 = Theme.Money, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(250, 18), Size = UDim2.fromOffset(206, 48), Parent = panel })

-- gun tabs
local gunTabs = {}
for i = 1, 2 do
	local b, label = W.button({ Text = "", TextSize = 24, Size = UDim2.fromOffset(212, 46), Position = UDim2.fromOffset(24 + (i - 1) * 220, 92), Parent = panel })
	gunTabs[i] = { button = b, label = label }
end

-- slot tabs
local slotTabs = {}
for i, slot in A.Slots do
	local b, label = W.button({ Text = if slot == "Under" then "UNDER" else A.SlotNames[slot], TextSize = 20, Size = UDim2.fromOffset(102, 40), Position = UDim2.fromOffset(24 + (i - 1) * 108, 152), Parent = panel })
	slotTabs[slot] = { button = b, label = label }
end

local slotTitle = W.text({ Text = "", TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(24, 204), Size = UDim2.fromOffset(432, 28), Parent = panel })

-- item rows (a slot lists 3 at most)
local rows = {}
for i = 1, 3 do
	local b = new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(24, 238 + (i - 1) * 70),
		Size = UDim2.fromOffset(432, 62),
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Parent = panel,
	})
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.85, Parent = b })
	local name = W.text({ Text = "", TextSize = 26, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(250, 62), Parent = b })
	local tag = W.text({ Text = "", TextSize = 22, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(200, 0), Size = UDim2.fromOffset(216, 62), Parent = b })
	rows[i] = { button = b, stroke = stroke, name = name, tag = tag }
end

local detailName = W.text({ Text = "", TextSize = 32, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(24, 456), Size = UDim2.fromOffset(432, 40), Parent = panel })
local detailDesc = W.text({ Text = "", FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(24, 498), Size = UDim2.fromOffset(432, 54), Parent = panel })

-- stat bars: label, a track with a fill (green better / red worse), the change
local bars = {}
for i = 1, 5 do
	local y = 564 + (i - 1) * 34
	local label = W.text({ Text = "", FontFace = Theme.Body, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(24, y), Size = UDim2.fromOffset(170, 26), Parent = panel })
	local track = new("Frame", { Position = UDim2.fromOffset(196, y + 9), Size = UDim2.fromOffset(180, 8), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = panel })
	new("UIStroke", { Color = Theme.Text, Transparency = 0.85, Parent = track })
	local fill = new("Frame", { Size = UDim2.fromScale(0.5, 1), BorderSizePixel = 0, Parent = track })
	local pct = W.text({ Text = "", TextSize = 20, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(380, y), Size = UDim2.fromOffset(76, 26), Parent = panel })
	bars[i] = { label = label, track = track, fill = fill, pct = pct }
end

local action, actionLabel = W.button({ Text = "", Primary = true, TextSize = 28, Size = UDim2.fromOffset(432, 60), Position = UDim2.fromOffset(24, 748), Parent = panel })
local leave = W.button({ Text = "LEAVE  [E]", TextSize = 22, Size = UDim2.fromOffset(180, 46), Position = UDim2.fromOffset(24, 868), Parent = panel })

-- health (the HUD is hidden while you're here, and zombies can still reach you)
W.text({ Text = "HEALTH", TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(232, 866), Size = UDim2.fromOffset(100, 22), Parent = panel })
local hpTrack = new("Frame", { Position = UDim2.fromOffset(232, 894), Size = UDim2.fromOffset(224, 10), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = panel })
local hpFill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Text, BorderSizePixel = 0, Parent = hpTrack })
local powerHint = W.text({ Text = "", TextSize = 19, TextColor3 = Theme.Alert, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(24, 816), Size = UDim2.fromOffset(432, 26), Parent = panel })

-- a callout per slot: box (+ / part name), leader line, ring on the gun
local boxes = {}
for _, slot in A.Slots do
	local b = new("TextButton", {
		Name = slot,
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.18,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 3,
		Parent = callouts,
	})
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.7, Parent = b })
	local plus = new("Frame", { BackgroundColor3 = Theme.Khaki, BackgroundTransparency = 0.85, BorderSizePixel = 0, ZIndex = 3, Parent = b })
	new("UIStroke", { Color = Theme.Khaki, Transparency = 0.2, Parent = plus })
	local plusText = W.text({ Text = "+", TextColor3 = Theme.Khaki, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = plus })
	local small = W.text({ Text = A.SlotNames[slot], TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = b })
	local big = W.text({ Text = "", TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3, Parent = b })
	local line = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Theme.Khaki, BackgroundTransparency = 0.15, BorderSizePixel = 0, Visible = false, ZIndex = 2, Parent = callouts })
	local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = 2, Parent = callouts })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ring })
	local ringStroke = new("UIStroke", { Color = Theme.Khaki, Thickness = 2, Parent = ring })
	local dot = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.36, 0.36), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, ZIndex = 2, Parent = ring })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
	boxes[slot] = { button = b, stroke = stroke, plus = plus, plusText = plusText, small = small, big = big, line = line, ring = ring, ringStroke = ringStroke }
end

-- state -----------------------------------------------------------------------------------------------------------------
local guns = {} -- [i] = { name, model, center (world), len, hgt }
local focus = 1
local slot = "Optic"
local pick = nil -- the item row picked in the panel
local mat: CFrame? = nil
local up, right = -Vector3.xAxis, -Vector3.zAxis -- screen up / right on the mat (set on open)
local closedAt = 0
local session = {} -- per-open connections / state

local function hum()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function gunName(name)
	local w = Weapons[name]
	return string.upper(type(w) == "table" and w.Name or name)
end

local function power(): boolean
	return workspace:GetAttribute("Power") == true
end

local function slotGuns(): { string }
	local out = {}
	for i = 1, 2 do
		local name = player:GetAttribute("Slot" .. i)
		if type(name) == "string" and name ~= "" and type(Weapons[name]) == "table" then
			table.insert(out, name)
		end
	end
	return out
end

-- the bench clones --------------------------------------------------------------------------------------------------------
-- a model's world box (the mat is level: Y is height, `right` / `up` lie in the floor plane)
local function worldBox(model: Model): (Vector3, Vector3)
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local cf, s = p.CFrame, p.Size / 2
			local h = Vector3.new(
				math.abs(cf.XVector.X) * s.X + math.abs(cf.YVector.X) * s.Y + math.abs(cf.ZVector.X) * s.Z,
				math.abs(cf.XVector.Y) * s.X + math.abs(cf.YVector.Y) * s.Y + math.abs(cf.ZVector.Y) * s.Z,
				math.abs(cf.XVector.Z) * s.X + math.abs(cf.YVector.Z) * s.Y + math.abs(cf.ZVector.Z) * s.Z)
			lo, hi = lo:Min(cf.Position - h), hi:Max(cf.Position + h)
		end
	end
	return lo, hi
end

-- fit the player's parts on a laid clone; the parts never move the framing (sized from the bare gun), they only set
-- how far the callout rows sit above / below it (an extended mag hangs lower) and lift the gun so nothing sinks in the mat
local function dressGun(g)
	if g.base then
		g.model:PivotTo(g.base)
	end
	AttachModels.apply(g.model, g.name, Gunsmith.fitted(player, g.name))
	if g.center then
		local lo, hi = worldBox(g.model)
		g.upHi = math.max((hi - g.center):Dot(up), (lo - g.center):Dot(up))
		g.upLo = math.min((hi - g.center):Dot(up), (lo - g.center):Dot(up))
		g.rHi = math.max((hi - g.center):Dot(right), (lo - g.center):Dot(right))
		g.rLo = math.min((hi - g.center):Dot(right), (lo - g.center):Dot(right))
		local sink = mat.Position.Y + 0.004 - lo.Y
		if sink > 0 then
			g.model:PivotTo(g.model:GetPivot() + Vector3.new(0, sink, 0))
		end
	end
end

local function layGun(i, name)
	local src = ReplicatedStorage:FindFirstChild("Models") and ReplicatedStorage.Models:FindFirstChild("Weapons")
	src = src and src:FindFirstChild(name)
	if not src or not mat then
		return nil
	end
	local model = src:Clone()
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanTouch, d.CastShadow = true, false, false, true
		elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Light") then
			d:Destroy()
		end
	end
	local grip = model:FindFirstChild("Grip", true)
	if not grip then
		model:Destroy()
		return nil
	end
	ViewLight.lift(model) -- (like the viewmodel: the kit's dark metal reads near black under the night look)
	Skin.apply(model, player:GetAttribute("Skin_" .. name), name)
	local g = { name = name, model = model }
	-- lie it on its left side: barrel to screen right, top to screen up, its right side to the camera
	local lie = CFrame.fromMatrix(Vector3.zero, Vector3.yAxis, up, -right)
	local gripCF = grip.WorldCFrame
	local toPivot = gripCF:ToObjectSpace(model:GetPivot())
	model:PivotTo(lie * toPivot)
	-- the bare gun's box (framing stays the same whatever is fitted)
	local lo, hi = worldBox(model)
	local mid = (lo + hi) / 2
	-- resting on the mat at its middle (spread() then sets them side by side)
	local spot = mat.Position
	local move = Vector3.new(spot.X - mid.X, mat.Position.Y + 0.004 - lo.Y, spot.Z - mid.Z)
	model:PivotTo(model:GetPivot() + move)
	g.center = mid + move
	g.len = math.abs((hi - lo):Dot(right))
	g.hgt = math.abs((hi - lo):Dot(up))
	g.base = model:GetPivot()
	dressGun(g)
	model.Name = "Gunsmith_" .. name
	model.Parent = workspace.CurrentCamera
	return g
end

-- side by side across the mat (gun 1 left, gun 2 right, a gap between, spaced by what is fitted: a suppressor makes a
-- gun longer), and the view that frames them both: sized from the bare guns plus room for a muzzle device each, so the
-- framing never moves with the kit
local GAP = 0.35
local ALLOW = 0.2 -- (half a suppressor: room for one long device across the pair; the mat margin takes a second)
local overview = nil -- { center, len, hgt, upHi, upLo }
local function spread()
	local total, frameLen = 0, 0
	for _, g in guns do
		total += (g.rHi or g.len / 2) - (g.rLo or -g.len / 2)
		frameLen += g.len + ALLOW
	end
	total += GAP * math.max(#guns - 1, 0)
	frameLen += GAP * math.max(#guns - 1, 0)
	local at = -total / 2
	local hgt, upHi, upLo = 0, 0, 0
	for _, g in guns do
		local lo, hi = g.rLo or -g.len / 2, g.rHi or g.len / 2
		local want = mat.Position + right * (at - lo)
		local shift = Vector3.new(want.X - g.center.X, 0, want.Z - g.center.Z)
		g.model:PivotTo(g.model:GetPivot() + shift)
		g.base += shift
		g.center += shift
		at += hi - lo + GAP
		hgt = math.max(hgt, g.hgt)
		upHi, upLo = math.max(upHi, g.upHi or g.hgt / 2), math.min(upLo, g.upLo or -g.hgt / 2)
	end
	-- (the guns' centres share one line across the mat, so their row offsets add up directly)
	overview = { center = Vector3.new(mat.Position.X, guns[1] and guns[1].center.Y or mat.Position.Y, mat.Position.Z), len = frameLen, hgt = hgt, upHi = upHi, upLo = upLo }
end

local function clearGuns()
	for _, g in guns do
		if g.model then
			g.model:Destroy()
		end
	end
	table.clear(guns)
end

-- panel -----------------------------------------------------------------------------------------------------------------
local function current()
	return guns[focus]
end

local function options(): { string }
	local g = current()
	return g and Gunsmith.options(g.name, slot) or {}
end

local function state(gun, id)
	local item = A.Items[id]
	local fitted = player:GetAttribute(Gunsmith.attr(gun, item.Slot)) == id
	local owned = Gunsmith.owned(player, gun, id)
	local locked = item.Power and not owned and not power()
	return fitted, owned, locked
end

local function refresh()
	if not Bench.open then
		return
	end
	local g = current()
	pointsText.Text = Commas(player:GetAttribute("Points") or 0)
	for i = 1, 2 do
		local t = gunTabs[i]
		local gi = guns[i]
		t.button.Visible = gi ~= nil
		if gi then
			t.label.Text = i .. "   " .. gunName(gi.name)
			t.button.BackgroundTransparency = if i == focus then 0.8 else 1
			t.label.TextColor3 = if i == focus then Theme.Khaki else Theme.Text
		end
	end
	for _, s in A.Slots do
		local t = slotTabs[s]
		local has = g and #Gunsmith.options(g.name, s) > 0
		t.button:SetAttribute("Disabled", not has)
		t.button.BackgroundTransparency = if s == slot and has then 0.8 else 1
		t.label.TextColor3 = if not has then Theme.Dim elseif s == slot then Theme.Khaki else Theme.Text
	end
	local list = options()
	if not g or #list == 0 then
		slotTitle.Text = "NO PARTS FIT THIS GUN"
		for _, r in rows do
			r.button.Visible = false
		end
		detailName.Text, detailDesc.Text, powerHint.Text = "", "", ""
		for _, b in bars do
			b.label.Visible, b.track.Visible, b.pct.Visible = false, false, false
		end
		action.Visible = false
		return
	end
	if not pick or not table.find(list, pick) then
		pick = player:GetAttribute(Gunsmith.attr(g.name, slot))
		if not table.find(list, pick) then
			pick = list[1]
		end
	end
	local fittedId = player:GetAttribute(Gunsmith.attr(g.name, slot))
	slotTitle.Text = A.SlotNames[slot] .. "  ·  " .. (if fittedId and A.Items[fittedId] then string.upper(A.Items[fittedId].Name) else "NOTHING FITTED")
	for i, r in rows do
		local id = list[i]
		r.button.Visible = id ~= nil
		if id then
			local item = A.Items[id]
			local fitted, owned, locked = state(g.name, id)
			r.name.Text = string.upper(item.Name)
			r.name.TextColor3 = if locked then Theme.Dim else Theme.Text
			if fitted then
				r.tag.Text, r.tag.TextColor3 = "FITTED", GOOD
			elseif owned then
				r.tag.Text, r.tag.TextColor3 = "OWNED", Theme.Khaki
			elseif locked then
				r.tag.Text, r.tag.TextColor3 = "TURN ON POWER", Theme.Alert
			else
				r.tag.Text, r.tag.TextColor3 = Commas(item.Cost), Theme.Money
			end
			r.stroke.Color = if id == pick then Theme.Khaki else Theme.Text
			r.stroke.Transparency = if id == pick then 0.1 else 0.85
			r.stroke.Thickness = if id == pick then 2 else 1
		end
	end
	-- the picked part
	local item = A.Items[pick]
	local fitted, owned, locked = state(g.name, pick)
	detailName.Text = string.upper(item.Name)
	detailDesc.Text = item.Desc or ""
	local list2 = Gunsmith.bars(pick, g.name)
	for i, b in bars do
		local row = list2[i]
		b.label.Visible, b.track.Visible, b.pct.Visible = row ~= nil, row ~= nil, row ~= nil
		if row then
			local label, pct, good = row[1], row[2], row[3]
			b.label.Text = label
			b.fill.Size = UDim2.fromScale(math.clamp(math.abs(pct) / 60, 0.06, 1), 1)
			b.fill.BackgroundColor3 = if good then GOOD else Theme.Alert
			b.pct.Text = (if pct > 0 then "+" else "") .. pct .. "%"
			b.pct.TextColor3 = if good then GOOD else Theme.Alert
		end
	end
	action.Visible = true
	powerHint.Text = if locked then "NEEDS THE POWER ON. FIND THE SWITCH." else ""
	if fitted then
		actionLabel.Text = "REMOVE"
		action:SetAttribute("Disabled", false)
	elseif owned then
		actionLabel.Text = "EQUIP"
		action:SetAttribute("Disabled", false)
	elseif locked then
		actionLabel.Text = "TURN ON POWER"
		action:SetAttribute("Disabled", true)
	else
		actionLabel.Text = "BUY   " .. Commas(item.Cost)
		action:SetAttribute("Disabled", (player:GetAttribute("Points") or 0) < item.Cost)
	end
end

local function setSlot(s)
	local g = current()
	if not g or #Gunsmith.options(g.name, s) == 0 then
		return
	end
	if s ~= slot then
		Sfx.play("MenuClick")
	end
	slot, pick = s, nil
	refresh()
end

local function setFocus(i)
	if not guns[i] or i == focus then
		return
	end
	focus = i
	Sfx.play("MenuClick")
	-- keep the slot if the new gun takes it, else its first slot with parts
	local g = current()
	if #Gunsmith.options(g.name, slot) == 0 then
		for _, s in A.Slots do
			if #Gunsmith.options(g.name, s) > 0 then
				slot = s
				break
			end
		end
	end
	pick = nil
	refresh()
end

local function doAction()
	local g = current()
	if not g or not pick or action:GetAttribute("Disabled") then
		if pick and A.Items[pick] and action:GetAttribute("Disabled") then
			Notice.toast(if actionLabel.Text == "TURN ON POWER" then "TURN ON THE POWER FIRST" else "NOT ENOUGH POINTS", true)
		end
		return
	end
	local fitted, owned = state(g.name, pick)
	if fitted then
		Net.fire("Gunsmith", "off", g.name, slot)
	elseif owned then
		Net.fire("Gunsmith", "fit", g.name, slot, pick)
	else
		Net.fire("Gunsmith", "buy", g.name, slot, pick)
	end
end

for i, t in gunTabs do
	t.button.Activated:Connect(function()
		setFocus(i)
	end)
end
for s, t in slotTabs do
	t.button.Activated:Connect(function()
		setSlot(s)
	end)
end
for i, r in rows do
	r.button.Activated:Connect(function()
		local id = options()[i]
		if id and id ~= pick then
			pick = id
			Sfx.play("MenuHover")
			refresh()
		end
	end)
end
for s, b in boxes do
	b.button.Activated:Connect(function()
		setSlot(s)
	end)
end
action.Activated:Connect(doAction)

-- callouts (every frame) --------------------------------------------------------------------------------------------------
local function mountPoint(g, s): Vector3?
	local layout = AttachModels.layout(g.name)
	local m = layout and layout[s]
	if not m then
		return nil
	end
	local owner = if g.model.PrimaryPart and g.model.PrimaryPart.Name == m.owner then g.model.PrimaryPart else g.model:FindFirstChild(m.owner, true)
	if not (owner and owner:IsA("BasePart")) then
		return nil
	end
	local cf = owner.CFrame * m.rel
	-- point at the part's middle, not its foot: up the optic, along the muzzle, down the grip / mag
	local nudge = if s == "Optic" then cf.UpVector * 0.05 elseif s == "Muzzle" then cf.LookVector * 0.05
		elseif s == "Mag" then -cf.UpVector * 0.03 else -cf.UpVector * 0.03
	-- a fitted grip / laser / mag piece hangs below the mount: ring its bottom end, so the leader from the box below
	-- doesn't run through it
	local folder = (s == "Under" or s == "Mag") and g.model:FindFirstChild("Attachments")
	if folder then
		local down, depth = -cf.UpVector, 0.03
		for _, p in folder:GetChildren() do
			if p:IsA("BasePart") then
				local d = p.Position - cf.Position
				local along = d:Dot(down)
				if along > -0.02 and (d - down * along).Magnitude < 0.3 then
					local h = p.Size / 2
					local reach = math.abs(p.CFrame.XVector:Dot(down)) * h.X + math.abs(p.CFrame.YVector:Dot(down)) * h.Y
						+ math.abs(p.CFrame.ZVector:Dot(down)) * h.Z
					depth = math.max(depth, along + reach + 0.02)
				end
			end
		end
		nudge = down * depth
	end
	return cf.Position + nudge
end

local function drawCallouts(camera: Camera)
	local g = current()
	local vp = camera.ViewportSize
	local s = math.min(vp.X / 1920, vp.Y / 1080)
	local regionR = vp.X - (PANEL_W + 48) * s
	local bw, bh = 236 * s, 62 * s
	-- the gun's screen top / bottom (its measured height on the mat: a world bounding box of the tilted model ran wide)
	local top, bottom = math.huge, -math.huge
	-- (rows clear the taller of the two guns: they lie side by side)
	local frame = overview or g
	if frame then
		top = camera:WorldToViewportPoint(frame.center + up * (frame.upHi or frame.hgt / 2)).Y
		bottom = camera:WorldToViewportPoint(frame.center + up * (frame.upLo or -frame.hgt / 2)).Y
	end
	local placed = { top = {}, bottom = {} }
	for _, sl in A.Slots do
		local b = boxes[sl]
		local at = g and #Gunsmith.options(g.name, sl) > 0 and mountPoint(g, sl)
		b.button.Visible, b.line.Visible, b.ring.Visible = at ~= nil, at ~= nil, at ~= nil
		if at then
			local p = camera:WorldToViewportPoint(at)
			local row = ROW[sl]
			local y = if row == "top" then math.max(top - 56 * s - bh, 20 * s) else math.min(bottom + 56 * s, vp.Y - bh - 20 * s)
			local x = math.clamp(p.X - bw / 2, 16 * s, regionR - bw - 16 * s)
			table.insert(placed[row], { slot = sl, x = x, y = y, px = p.X, py = p.Y })
		end
	end
	-- keep boxes in a row apart
	for _, list in placed do
		table.sort(list, function(a, b)
			return a.x < b.x
		end)
		for i = 2, #list do
			local need = list[i - 1].x + bw + 14 * s
			if list[i].x < need then
				list[i].x = need
			end
		end
		local over = #list > 0 and list[#list].x + bw - (regionR - 16 * s) or 0
		if over > 0 then
			for _, e in list do
				e.x -= over
			end
		end
		for _, e in list do
			local b = boxes[e.slot]
			local fittedId = player:GetAttribute(Gunsmith.attr(g.name, e.slot))
			local item = fittedId and A.Items[fittedId]
			b.button.Position = UDim2.fromOffset(e.x, e.y)
			b.button.Size = UDim2.fromOffset(bw, bh)
			b.plus.Position = UDim2.fromOffset(8 * s, 8 * s)
			b.plus.Size = UDim2.fromOffset(bh - 16 * s, bh - 16 * s)
			b.plusText.TextSize = 34 * s
			b.plusText.Text = if item then "✓" else "+"
			b.plus.BackgroundTransparency = if item then 0.25 else 0.85
			b.plusText.TextColor3 = if item then Theme.Ink else Theme.Khaki
			b.small.Position = UDim2.fromOffset(bh, 7 * s)
			b.small.Size = UDim2.fromOffset(bw - bh - 8 * s, 18 * s)
			b.small.TextSize = 16 * s
			b.big.Position = UDim2.fromOffset(bh, 24 * s)
			b.big.Size = UDim2.fromOffset(bw - bh - 8 * s, 32 * s)
			b.big.TextSize = 25 * s
			b.big.Text = if item then string.upper(item.Name) else "+ " .. (if e.slot == "Under" then "UNDERBARREL" else A.SlotNames[e.slot])
			b.big.TextColor3 = if item then Theme.Text else Theme.Khaki
			local sel = e.slot == slot
			b.stroke.Color = if sel then Theme.Khaki else Theme.Text
			b.stroke.Transparency = if sel then 0 else 0.7
			b.stroke.Thickness = if sel then 2 else 1
			-- leader: from the box's edge facing the gun to the ring on the part
			local from = Vector2.new(e.x + bw / 2, if ROW[e.slot] == "top" then e.y + bh else e.y)
			local to = Vector2.new(e.px, e.py)
			local d = to - from
			local len = d.Magnitude
			b.line.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
			b.line.Size = UDim2.fromOffset(math.max(len - 7 * s, 0), math.max(2 * s, 1.5))
			b.line.Rotation = math.deg(math.atan2(d.Y, d.X))
			b.line.BackgroundColor3 = if sel then Theme.Khaki else Theme.Text
			b.line.BackgroundTransparency = if sel then 0.05 else 0.45
			b.ring.Position = UDim2.fromOffset(to.X, to.Y)
			b.ring.Size = UDim2.fromOffset(14 * s, 14 * s)
			b.ringStroke.Color = b.line.BackgroundColor3
		end
	end
end

-- camera ------------------------------------------------------------------------------------------------------------------
local function viewFor(camera: Camera, g): CFrame
	local vp = camera.ViewportSize
	local s = math.min(vp.X / 1920, vp.Y / 1080)
	local regionW = vp.X - (PANEL_W + 48) * s
	local tanV = math.tan(math.rad(FOV / 2))
	-- pixels per stud: the gun fills about half the space left of the panel, a third of the height at most, and the
	-- camera stays 1.5 studs up (a pistol filled the screen and blew the mat's weave up)
	local pps = math.min(regionW * (if #guns > 1 then 0.86 else 0.5) / math.max(g.len, 0.4), vp.Y * 0.32 / math.max(g.hgt, 0.2), (vp.Y / 2) / (tanV * 1.5))
	local h = (vp.Y / 2) / (tanV * pps)
	local dx = regionW / 2 - vp.X / 2 -- the gun's screen x from the middle (negative: left of centre)
	local c = g.center - right * (dx / pps)
	-- tipped 12 degrees toward you, not straight down: a dead-vertical look gives the camera module a NaN pitch
	-- (BaseCamera clamp error every frame) since it reads our CFrame back
	return CFrame.lookAt(c + Vector3.yAxis * h - up * (h * 0.21), c, up)
end

local function close()
	if not Bench.open then
		return
	end
	session.closing = os.clock()
end
Bench.close = close -- (UI/EndGame: off the bench before the run ends, so the camera is handed back first)

-- other screens that draw over the mat while the bench is open (round banners, the Studio admin badge): held off,
-- each put back as it was (or as its owner set it meanwhile) on leaving
local OVERLAYS = { "RoundFlow", "AdminPanel" }
local held = {} -- gui -> { was, conn }
local function holdOverlays()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	for _, name in OVERLAYS do
		local g = pg and pg:FindFirstChild(name)
		if g and g:IsA("ScreenGui") and not held[g] then
			local rec = { was = g.Enabled }
			local busy = true
			g.Enabled = false
			busy = false
			rec.conn = g:GetPropertyChangedSignal("Enabled"):Connect(function()
				if busy then
					return
				end
				rec.was = g.Enabled
				if g.Enabled then
					busy = true
					g.Enabled = false
					busy = false
				end
			end)
			held[g] = rec
		end
	end
end
local function releaseOverlays()
	for g, rec in held do
		rec.conn:Disconnect()
		if g.Parent then
			g.Enabled = rec.was
		end
	end
	table.clear(held)
end

local function finish()
	-- hand the camera back exactly where the first-person camera is
	RunService:UnbindFromRenderStep("Gunsmith")
	local camera = workspace.CurrentCamera
	if session.view then
		camera.CFrame = CFrame.new(camera.CFrame.Position) * session.view.Rotation
	end
	for _, c in session.conns or {} do
		c:Disconnect()
	end
	local root = session.root
	if root and root.Parent then
		root.Anchored = session.wasAnchored
	end
	if session.controls then
		session.controls:Enable()
	end
	if session.light then
		session.light:Destroy()
	end
	clearGuns()
	workspace.CurrentCamera.FieldOfView = Settings.get("Fov")
	gui.Enabled = false
	ProximityPromptService.Enabled = true
	releaseOverlays()
	player:SetAttribute("InGunsmith", nil)
	player:SetAttribute("CamOverride", nil)
	Bench.open = false
	closedAt = os.clock()
	session = {}
end

function Bench.show(matCF: CFrame, front: Vector3?)
	if Bench.open or os.clock() - closedAt < 0.6 or player:GetAttribute("CamOverride") or player:GetAttribute("InMenu") then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local h = hum()
	if not (root and h and h.Health > 0) or player:GetAttribute("Downed") then
		return
	end
	local list = slotGuns()
	if #list == 0 then
		Notice.toast("NO GUN TO WORK ON", true)
		return
	end
	Bench.open = true
	mat = matCF
	-- screen up = toward the wall along the mat's nearest axis, screen right follows. Measured from the bench's front
	-- (its PromptSpot), not from you: walking up from the side turned the view across the bench (user 2026-12-11)
	local away = matCF.Position - (if front and (front - matCF.Position).Magnitude > 0.3 then front else root.Position)
	away = Vector3.new(away.X, 0, away.Z)
	local best, bestDot = -Vector3.xAxis, -math.huge
	for _, v in { matCF.XVector, -matCF.XVector, matCF.ZVector, -matCF.ZVector } do
		local flat = Vector3.new(v.X, 0, v.Z)
		if flat.Magnitude > 0.5 and flat.Unit:Dot(away) > bestDot then
			best, bestDot = flat.Unit, flat.Unit:Dot(away)
		end
	end
	up = best
	right = up:Cross(Vector3.yAxis)
	for i, name in list do
		table.insert(guns, layGun(i, name))
	end
	if #guns == 0 then
		Bench.open = false
		return
	end
	spread()
	focus = 1
	slot = "Optic"
	pick = nil
	local g = current()
	if g and #Gunsmith.options(g.name, slot) == 0 then
		for _, s in A.Slots do
			if #Gunsmith.options(g.name, s) > 0 then
				slot = s
				break
			end
		end
	end

	player:SetAttribute("CamOverride", true)
	player:SetAttribute("InGunsmith", true)
	ProximityPromptService.Enabled = false -- (local only: no prompts while at the bench; back on when you leave)
	holdOverlays()
	-- hold still at the bench
	session.root, session.wasAnchored = root, root.Anchored
	root.Anchored = true
	local scripts = player:FindFirstChild("PlayerScripts")
	local module = scripts and scripts:FindFirstChild("PlayerModule")
	if module then
		pcall(function()
			session.controls = require(module):GetControls()
		end)
	end
	if session.controls then
		session.controls:Disable()
	end
	-- a warm work light over the mat (local)
	local lamp = Instance.new("Part")
	lamp.Name = "GunsmithLamp"
	lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch, lamp.CastShadow = true, false, false, false, false
	lamp.Transparency = 1
	lamp.Size = Vector3.one * 0.2
	lamp.Position = matCF.Position + Vector3.yAxis * 2.2 - up * 0.3
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 226, 190)
	light.Brightness = 1.1 -- (the bench's own GunsmithPool already lights the mat)
	light.Range = 7
	light.Shadows = false
	light.Parent = lamp
	lamp.Parent = workspace.CurrentCamera
	session.light = lamp

	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	session.view = camera.CFrame
	session.fov = camera.FieldOfView
	session.t0 = os.clock()
	gui.Enabled = true
	refresh()
	Sfx.play("MenuClick")

	local conns = {}
	session.conns = conns
	for _, attr in { "Points", "Slot1", "Slot2" } do
		table.insert(conns, player:GetAttributeChangedSignal(attr):Connect(function()
			if attr ~= "Points" then
				close() -- your guns changed under you (box / wall buy can't happen here, but a restore can)
			end
			refresh()
		end))
	end
	table.insert(conns, player.AttributeChanged:Connect(function(name)
		if name:sub(1, 4) == "Att_" or name:sub(1, 7) == "AttOwn_" then
			for _, gi in guns do
				if name:find("_" .. gi.name .. "_", 1, true) or name == "AttOwn_" .. gi.name then
					dressGun(gi)
				end
			end
			spread() -- (callout rows follow what now hangs off the guns; the view itself stays put)
			refresh()
		elseif name == "Downed" and player:GetAttribute("Downed") then
			close()
		end
	end))
	table.insert(conns, workspace:GetAttributeChangedSignal("Power"):Connect(refresh))
	table.insert(conns, player:GetAttributeChangedSignal("InMenu"):Connect(close))
	table.insert(conns, h.Died:Connect(close))
	table.insert(conns, UserInputService.InputBegan:Connect(function(input, processed)
		local k = input.KeyCode
		if k == Enum.KeyCode.E or k == Enum.KeyCode.Escape or k == Enum.KeyCode.Backspace or k == Enum.KeyCode.ButtonB then
			close()
		elseif k == Enum.KeyCode.One or k == Enum.KeyCode.Two then
			setFocus(if k == Enum.KeyCode.One then 1 else 2)
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not processed then
			-- a click on the guns: the other gun takes focus; a click near a part's spot opens that slot
			local pos = UserInputService:GetMouseLocation()
			local ray = camera:ViewportPointToRay(pos.X, pos.Y)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			local models = {}
			for _, gi in guns do
				table.insert(models, gi.model)
			end
			params.FilterDescendantsInstances = models
			local hit = workspace:Raycast(ray.Origin, ray.Direction * 20, params)
			if not hit then
				return
			end
			for i, gi in guns do
				if hit.Instance:IsDescendantOf(gi.model) and i ~= focus then
					setFocus(i)
					return
				end
			end
			local gi = current()
			local best2, bestD = nil, 0.3
			for _, s in A.Slots do
				local at = #Gunsmith.options(gi.name, s) > 0 and mountPoint(gi, s)
				if at and (at - hit.Position).Magnitude < bestD then
					best2, bestD = s, (at - hit.Position).Magnitude
				end
			end
			if best2 then
				setSlot(best2)
			end
		end
	end))
	table.insert(conns, leave.Activated:Connect(close))

	local cur = camera.CFrame
	local hpShown = 1
	RunService:BindToRenderStep("Gunsmith", Enum.RenderPriority.Camera.Value + 25, function(dt)
		local live = camera.CFrame -- the first-person camera underneath (where we hand back)
		local hh = hum()
		if not char.Parent or not hh or hh.Health <= 0 then
			finish()
			return
		end
		local target = if overview then viewFor(camera, overview) else cur
		if session.closing then
			-- ease back to the live first-person view, then let go
			-- (the camera module reads our CFrame back each frame, so the look you had is put back by hand)
			local u = math.clamp((os.clock() - session.closing) / 0.32, 0, 1)
			local e = u * u * (3 - 2 * u)
			camera.CFrame = cur:Lerp(CFrame.new(live.Position) * session.view.Rotation, e)
			camera.FieldOfView = FOV + (Settings.get("Fov") - FOV) * e
			gui.Enabled = u < 0.3
			if u >= 1 then
				finish()
			end
			return
		end
		-- in: eased from where you looked; then a soft follow when the focus changes
		local t = os.clock() - session.t0
		if t < 0.55 then
			local u = t / 0.55
			local e = u * u * (3 - 2 * u)
			cur = session.view:Lerp(target, e)
			camera.FieldOfView = session.fov + (FOV - session.fov) * e
		else
			cur = cur:Lerp(target, 1 - math.exp(-dt * 9))
			camera.FieldOfView = FOV
		end
		camera.CFrame = cur
		-- keep your own body out of the shot
		for _, d in char:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				d.LocalTransparencyModifier = 1
			end
		end
		callouts.Visible = t > 0.35
		drawCallouts(camera)
		hpShown += ((hh.Health / math.max(hh.MaxHealth, 1)) - hpShown) * math.min(dt * 10, 1)
		hpFill.Size = UDim2.fromScale(math.clamp(hpShown, 0, 1), 1)
		hpFill.BackgroundColor3 = if hpShown < 0.35 then Theme.Alert else Theme.Text
	end)
end

Net.on("Gunsmith", function(msg)
	if type(msg) ~= "table" then
		return
	end
	if msg.open then
		if typeof(msg.mat) == "CFrame" then
			Bench.show(msg.mat, if typeof(msg.front) == "Vector3" then msg.front else nil)
		end
	elseif msg.ok == false then
		if msg.text then
			Notice.toast(msg.text, true)
		end
	elseif msg.gun then
		if msg.bought then
			Sfx.play("Purchase")
			Sfx.play("PurchaseCoin")
		else
			Sfx.play("MenuClick")
		end
		refresh()
	end
end)

-- Studio test hook (clicks don't reach a running game): player attr DevGunsmith = "gun:2" | "slot:Muzzle" |
-- "item:Suppressor" | "act" | "close"
if RunService:IsStudio() then
	player:GetAttributeChangedSignal("DevGunsmith"):Connect(function()
		local cmd = player:GetAttribute("DevGunsmith")
		if type(cmd) ~= "string" or cmd == "" then
			return
		end
		player:SetAttribute("DevGunsmith", nil)
		local verb, arg = cmd:match("^(%w+):?(.*)$")
		if verb == "gun" then
			setFocus(tonumber(arg) or 1)
		elseif verb == "slot" then
			setSlot(arg)
		elseif verb == "item" and A.Items[arg] then
			pick = arg
			refresh()
		elseif verb == "act" then
			doAction()
		elseif verb == "close" then
			close()
		end
	end)
end

return Bench
