-- Hitmarker on HitConfirm: white X on body hits, red and bigger on kills. Headshots (info.head: the SERVER's call that
-- the hit landed on the head box, Zombie/Damage) are bright red (Theme.Headshot), thicker and bigger with a ding on top of the tick; a
-- headshot kill is the biggest and holds longest (user 2026-12-03: "the bullet hitmarker needs to be a different colour
-- than white" for headshots).
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local gui = require(script.Parent.Hud)
local HitPredict = require(script.Parent.Parent.Combat.HitPredict)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Settings = require(script.Parent.Parent.Settings)

local holder = new("Frame", {
	Name = "Hitmarker",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
	Parent = gui,
})
local scale = new("UIScale", { Parent = holder })

-- per look: line size (px), resting scale, hold before the fade (s)
local LOOK = {
	hit = { w = 2, h = 10, size = 1, hold = 0.12 },
	kill = { w = 2, h = 10, size = 1.15, hold = 0.12 },
	head = { w = 3, h = 12, size = 1.3, hold = 0.16 },
	headKill = { w = 3, h = 14, size = 1.55, hold = 0.22 },
}

local CORNERS = { Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(1, 1) }
local lines = {}
for _, corner in CORNERS do
	table.insert(lines, new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(corner.X * 9, corner.Y * 9),
		Size = UDim2.fromOffset(2, 10),
		Rotation = corner.X * corner.Y * -45,
		BackgroundColor3 = Theme.Text,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = holder,
	}))
end
-- a dark edge so the red still reads over fire / bright skies
local strokes = {}
for _, line in lines do
	table.insert(strokes, new("UIStroke", { Color = Theme.Ink, Thickness = 1, Transparency = 1, Parent = line }))
end

local fades = {}

-- zombie death (user 2026-12-11: "on every zombies death but if killing loads then the sounds stop overlapping/are quiet"):
-- at most one per DEATH_GAP, quieter the more kills land inside BURST; body shots at most one per BODY_GAP (fast fire)
local DEATH_GAP, BURST, BODY_GAP = 0.07, 0.5, 0.06
local lastDeath, lastBody, recent = 0, 0, {}
local function deathSound(head: boolean)
	local now = os.clock()
	if now - lastDeath < DEATH_GAP then
		return
	end
	lastDeath = now
	for i = #recent, 1, -1 do
		if now - recent[i] > BURST then
			table.remove(recent, i)
		end
	end
	table.insert(recent, now)
	local s = Sfx.play("ZombieDeath")
	if s then
		s.Volume *= (if #recent >= 4 then 0.4 else 1 - (#recent - 1) * 0.15) * (if head then 0.6 else 1) -- the headshot stays on top
	end
end

-- One marker (+ its ticks unless `quiet`: the predicted one already played them).
local function mark(kind: string, head: boolean, object: boolean?, quiet: boolean?)
	local kill = kind ~= "hit"
	if Settings.get("HitSound") then
		if not quiet then
			Sfx.play("HitTick")
			if head then
				Sfx.play("HeadTick")
			elseif os.clock() - lastBody >= BODY_GAP and not object then -- (a door is no body)
				lastBody = os.clock()
				Sfx.play("BodyHit")
			end
		end
		if kill then
			deathSound(head)
		end
		-- no kill sound (user 2026-12-11: "remove kill sound ding"; the anvil clink was tried and dropped)
	end
	if not Settings.get("Hitmarkers") then
		return
	end
	local look = LOOK[if head and kill then "headKill" elseif head then "head" elseif kill then "kill" else "hit"]
	local color = if head then Theme.Headshot elseif kill then Settings.alertColor() else Theme.Text
	scale.Scale = look.size * 1.6
	TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = look.size }):Play()
	for _, fade in fades do
		fade:Cancel()
	end
	table.clear(fades)
	local reach = 9 + (look.h - 10) * 0.5
	for i, line in lines do
		line.Size = UDim2.fromOffset(look.w, look.h)
		line.Position = UDim2.fromOffset(CORNERS[i].X * reach, CORNERS[i].Y * reach)
		line.BackgroundColor3 = color
		line.BackgroundTransparency = 0
		local stroke = strokes[i]
		stroke.Transparency = if head then 0.35 else 1
		local info2 = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, look.hold)
		local fade = TweenService:Create(line, info2, { BackgroundTransparency = 1 })
		fade:Play()
		table.insert(fades, fade)
		if head then
			local sf = TweenService:Create(stroke, info2, { Transparency = 1 })
			sf:Play()
			table.insert(fades, sf)
		end
	end
end

-- the frame you fire (Combat/HitPredict): a plain or head marker with its ticks, before the server's word
HitPredict.shown:Connect(function(e)
	mark("hit", e.head == true)
end)

-- the server's word (HitConfirm via HitPredict): a hit we already showed stays as it is; a kill, or a head hit we showed
-- as a body hit, redraws it (no second tick); a hit we never predicted (area guns, melee) shows in full
HitPredict.confirmed:Connect(function(info, p)
	local kind = info.kind or "hit"
	local head = info.head == true
	if p and kind == "hit" and (p.head or not head) then
		return -- (a body pellet of a shot we showed as a headshot never downgrades it)
	end
	mark(kind, head, info.object ~= nil, p ~= nil)
end)

return holder
