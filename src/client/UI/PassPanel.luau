-- Battle pass on the menu's right panel (user 2026-12-02: "will be on the right hand side on the empty box we have on
-- menu"): season + countdown, your tier and XP bar, the reward track (FREE row above PREMIUM row, one column per tier,
-- scrolled to where you are), and GET PREMIUM. Rewards are handed out by the server when a tier is reached
-- (Services/Market); XP comes from kills, rounds survived and bosses (Config/Market.Pass.XP).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local commas = require(script.Parent.Commas)
local Menu = require(script.Parent.Menu)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Net = require(script.Parent.Parent.Net)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local CREDIT = Color3.fromRGB(120, 210, 255)
local Pass = Market.Pass
local COL = 112

local SKIN = {}
for _, s in SkinCfg.List do
	SKIN[s.Key] = s
end

local box = Menu.passBox
local function txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end

txt({ Text = "SEASON " .. Pass.Season .. "  ·  " .. Pass.Name, TextSize = 20, TextColor3 = Theme.Alert, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 18), Size = UDim2.fromOffset(400, 24), Parent = box })
local ends = txt({ FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(300, 18), Size = UDim2.fromOffset(236, 24), Parent = box })
txt({ Text = "BATTLE PASS", TextSize = 46, TextXAlignment = LEFT, Position = UDim2.fromOffset(22, 42), Size = UDim2.fromOffset(500, 52), Parent = box })
local tierText = txt({ TextSize = 26, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 100), Size = UDim2.fromOffset(300, 30), Parent = box })
local xpText = txt({ FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(300, 104), Size = UDim2.fromOffset(236, 24), Parent = box })
local bar = new("Frame", { Position = UDim2.fromOffset(24, 136), Size = UDim2.fromOffset(512, 6), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.86, BorderSizePixel = 0, Parent = box })
local fill = new("Frame", { BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = bar })

-- the track
-- row labels in their own column left of the track
txt({ Text = "FREE", TextSize = 16, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 224), Size = UDim2.fromOffset(70, 20), Parent = box })
txt({ Text = "PREMIUM", TextSize = 16, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 344), Size = UDim2.fromOffset(70, 20), Parent = box })
local track = new("ScrollingFrame", {
	Position = UDim2.fromOffset(96, 158), Size = UDim2.fromOffset(440, 296), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Khaki, ScrollingDirection = Enum.ScrollingDirection.X,
	CanvasSize = UDim2.fromOffset(#Pass.Tiers * COL + 6, 0), Parent = box,
})
require(script.Parent.DragScroll).attach(track) -- wheel + click-and-drag

local cells = {}
local function rewardCell(item, x, y, premium)
	local f = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(COL - 8, 112), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = track })
	local stroke = new("UIStroke", { Color = if premium then Theme.Khaki else Theme.Text, Transparency = if premium then 0.5 else 0.85, Parent = f })
	if not item then
		return { f = f, stroke = stroke }
	end
	local kind, key = string.match(item, "^(%a+):(.+)$")
	local label
	if kind == "Credits" then
		txt({ Text = key, TextSize = 34, TextColor3 = CREDIT, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 40), Parent = f })
		label = "CREDITS"
	elseif kind == "Skin" and SKIN[key] then
		local sk = SKIN[key]
		new("ImageLabel", {
			Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 58), BorderSizePixel = 0, Image = if sk.Texture and sk.Texture ~= 0 then "rbxassetid://" .. sk.Texture else "",
			BackgroundColor3 = sk.Glow or sk.Accent or Theme.Panel, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(60, 60), Parent = f,
		})
		new("Frame", { Position = UDim2.fromOffset(8, 64), Size = UDim2.new(1, -16, 0, 3), BackgroundColor3 = SkinCfg.Rarities[sk.Rarity].Color, BorderSizePixel = 0, Parent = f })
		label = sk.Name
	elseif kind == "Glove" and Market.GloveByKey[key] then
		local g = Market.GloveByKey[key]
		local cloth = g.Tones and g.Tones.Fabric -- (the glove's pattern tile, Config/GloveSkins)
		new("ImageLabel", {
			Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 58), BackgroundColor3 = g.Color, BorderSizePixel = 0,
			Image = if cloth and cloth.Tex and cloth.Tex ~= 0 then "rbxassetid://" .. cloth.Tex else "", ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(60, 60), Parent = f,
		})
		label = g.Name .. " GLOVES"
	elseif kind == "Money" then
		txt({ Text = "$" .. commas(tonumber(key) or 0), TextSize = 30, TextColor3 = Theme.Money, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 40), Parent = f })
		label = "MONEY"
	elseif kind == "Boost" then
		txt({ Text = "2x XP", TextSize = 30, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 40), Parent = f })
		label = key .. " MIN BOOST"
	elseif kind == "Crate" and Market.CrateByKey[key] then
		-- a crate in its card colour: body, a dark lid seam and a latch
		local c = Market.CrateByKey[key]
		local body = new("Frame", { Position = UDim2.fromOffset(18, 12), Size = UDim2.new(1, -36, 0, 50), BackgroundColor3 = c.Color, BorderSizePixel = 0, Parent = f })
		new("Frame", { Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.3, BorderSizePixel = 0, Parent = body })
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(10, 12), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = body })
		label = c.Name
	end
	txt({ Text = label or item, FontFace = Theme.Body, TextSize = 14, TextWrapped = true, Position = UDim2.fromOffset(4, 70), Size = UDim2.new(1, -8, 0, 38), Parent = f })
	local mark = txt({ TextSize = 15, ZIndex = 3, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(36, 18), Parent = f })
	local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2, Parent = f })
	return { f = f, stroke = stroke, mark = mark, shade = shade }
end

for t, row in ipairs(Pass.Tiers) do
	local x = (t - 1) * COL + 3 -- (3 px in: the track clipped the first column's outline)
	local num = txt({ Text = tostring(t), TextSize = 18, Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(COL - 8, 20), Parent = track })
	cells[t] = { num = num, free = rewardCell(row.Free, x, 26, false), prem = rewardCell(row.Premium, x, 146, true) }
end

local premium, premiumLabel = W.button({ Text = "", Primary = true, TextSize = 26, Position = UDim2.fromOffset(24, 470), Size = UDim2.fromOffset(300, 56), Parent = box })
txt({ Text = "XP: kills, rounds survived, bosses.", FontFace = Theme.Body, TextSize = 16, TextColor3 = Theme.Dim, TextXAlignment = LEFT, TextWrapped = true, Position = UDim2.fromOffset(340, 470), Size = UDim2.fromOffset(196, 56), Parent = box })

-- the tier you are at (TIER N in the header); before tier 1 it is tier 1, the one you're working on
local function currentTier(): number
	return math.max(1, Market.passTier(player:GetAttribute("PassXP") or 0))
end

-- bring the current tier into view, one column in from the left edge so the tier before it still shows
-- (CanvasPosition is in screen pixels: the menu's UIScale shrinks the columns, so scale COL by the drawn size)
local function scrollToCurrent()
	local k = track.AbsoluteSize.X / track.Size.X.Offset
	local maxX = math.max(0, track.AbsoluteCanvasSize.X - track.AbsoluteWindowSize.X)
	track.CanvasPosition = Vector2.new(math.clamp((currentTier() - 2) * COL * k, 0, maxX), 0)
end

local shownTier
local function draw()
	local xp = player:GetAttribute("PassXP") or 0
	local tier = Market.passTier(xp)
	local cur = currentTier()
	local prem = player:GetAttribute("PassPremium") == true
	local max = #Pass.Tiers
	ends.Text = "ENDS IN " .. math.max(0, (Pass.Until - os.time()) // 86400) .. " DAYS"
	tierText.Text = "TIER " .. tier .. " / " .. max
	local into = if tier >= max then Pass.TierXP else xp - tier * Pass.TierXP
	xpText.Text = if tier >= max then "COMPLETE" else commas(into) .. " / " .. Pass.TierXP .. " XP"
	fill.Size = UDim2.fromScale(math.clamp(into / Pass.TierXP, 0, 1), 1)
	for t, c in cells do
		local got = t <= tier
		local nextUp = t == tier + 1
		local here = t == cur
		c.num.TextColor3 = if here then Theme.Money elseif got then Theme.Khaki elseif nextUp then Theme.Money else Theme.Dim
		c.num.Text = if got then t .. " ✓" elseif nextUp then t .. "  NEXT" else tostring(t)
		for _, cell in { c.free, c.prem } do
			if cell.mark then
				local isPrem = cell == c.prem
				local unlocked = got and (not isPrem or prem)
				-- reached tiers light up (user 2026-12-02): khaki outline + a warm wash + a GOT tag; locked premium dims
				cell.mark.Text = if unlocked then "GOT" else ""
				cell.mark.TextColor3 = Theme.Ink
				cell.mark.BackgroundColor3 = Theme.Khaki
				cell.mark.BackgroundTransparency = if unlocked then 0 else 1
				cell.shade.BackgroundColor3 = if unlocked then Theme.Khaki else Theme.Ink
				cell.shade.BackgroundTransparency = if unlocked then 0.86 elseif isPrem and not prem then 0.5 else 1
				cell.stroke.Color = if unlocked then Theme.Khaki elseif isPrem then Theme.Khaki else Theme.Text
				cell.stroke.Transparency = if unlocked then 0 elseif isPrem then 0.5 else 0.85
				cell.stroke.Thickness = if unlocked then 2 else 1
			end
			-- the tier you're AT: a gold outline that follows your saved pass XP (user 2026-12-03: it sat on tier 1, "you cant
			-- see what level you are actually at"); before tier 1 it marks tier 1
			if here then
				cell.stroke.Color, cell.stroke.Transparency, cell.stroke.Thickness = Theme.Money, 0, 2
			end
		end
	end
	premiumLabel.Text = if prem then "PREMIUM ACTIVE" else "GET PREMIUM  ·  R$ " .. Pass.Premium.Robux
	premium:SetAttribute("Disabled", prem or nil)
	-- a new tier (the save loading in, or a level-up) brings it into view
	if cur ~= shownTier then
		shownTier = cur
		task.defer(scrollToCurrent)
	end
end

premium.Activated:Connect(function()
	if premium:GetAttribute("Disabled") then
		return
	end
	Sfx.play("MenuClick")
	Net.fire("Market", "premium")
end)
for _, attr in { "PassXP", "PassPremium" } do
	player:GetAttributeChangedSignal(attr):Connect(draw)
end
draw()
-- every time the menu opens (match -> lobby, back from a page) the track starts at your tier again. (The old one-off
-- scroll ran before the save's PassXP arrived, so the track always opened on tier 1.)
player:GetAttributeChangedSignal("InMenu"):Connect(function()
	if player:GetAttribute("InMenu") then
		task.defer(scrollToCurrent)
	end
end)
box.Parent:GetPropertyChangedSignal("Visible"):Connect(function()
	if box.Parent.Visible then
		task.defer(scrollToCurrent)
	end
end)
track:GetPropertyChangedSignal("AbsoluteSize"):Connect(scrollToCurrent)

return box
