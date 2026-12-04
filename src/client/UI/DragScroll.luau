-- Sideways scroll rows you can actually move (user 2026-12-03: "hard to scroll across ... make it so scroll wheel
-- works on it and can also be clicked and dragged across"). DragScroll.attach(scrollingFrame) on any X scroller:
--   * the mouse wheel over the row moves it sideways (eased), and the page scroller under it holds still;
--   * press anywhere on the row and drag: past a small threshold it pans and the cards under the press don't click
--     (their buttons go Interactable = false until the frame after release); let go and it coasts a little;
--   * touch: Roblox's own touch scrolling already pans X scrollers with a fling, so touches are left to it.
-- CanvasPosition is in screen pixels (UI/PassPanel), so drag and wheel work in screen pixels too.
-- One input hook for every row; the per-frame step runs only while a row is easing or coasting.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local DragScroll = {}

local THRESHOLD = 8 -- px of mouse travel before a press becomes a drag
local WHEEL = 160 -- px per wheel notch
local EASE = 16 -- wheel easing rate (1/s)
local FRICTION = 5 -- coast decay rate (1/s)
local MAX_FLING = 4000 -- px/s

local rows = {} -- ScrollingFrame -> state { target, vel }
local moving = {} -- rows being eased / coasting
local press = nil -- { sf, x0, canvas0, lastX, lastT, vel, dragging, off = {buttons} }
local held = {} -- outer page scroller -> { pos, untilT } (kept still while the wheel works a row inside it)
local outerSeen = {} -- outer scroller -> last CanvasPosition before this frame's input
local stepConn = nil
local playerGui = nil

local function maxX(sf: ScrollingFrame): number
	return math.max(0, sf.AbsoluteCanvasSize.X - sf.AbsoluteWindowSize.X)
end

local function setX(sf: ScrollingFrame, x: number)
	sf.CanvasPosition = Vector2.new(math.clamp(x, 0, maxX(sf)), sf.CanvasPosition.Y)
end

-- the registered row under a screen point (the topmost visible one), or nil
local function rowAt(x: number, y: number): ScrollingFrame?
	playerGui = playerGui or Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return nil
	end
	for _, obj in playerGui:GetGuiObjectsAtPosition(x, y) do
		local o = obj
		while o and o ~= playerGui do
			if rows[o] then
				return o
			end
			o = o.Parent
		end
	end
	return nil
end

-- the page scrollers (Y) round a row
local function outers(sf: ScrollingFrame)
	local list = {}
	local o = sf.Parent
	while o do
		if o:IsA("ScrollingFrame") and o.ScrollingDirection ~= Enum.ScrollingDirection.X then
			table.insert(list, o)
		end
		o = o.Parent
	end
	return list
end

local step
local function wake()
	if not stepConn then
		stepConn = RunService.RenderStepped:Connect(step)
	end
end

step = function(dt)
	local now = os.clock()
	for sf, st in moving do
		if not sf.Parent then
			moving[sf] = nil
			continue
		end
		local x = sf.CanvasPosition.X
		if st.vel ~= 0 then
			x += st.vel * dt
			st.vel *= math.exp(-FRICTION * dt)
			local m = maxX(sf)
			if math.abs(st.vel) < 15 or x <= 0 or x >= m then
				st.vel = 0
			end
			setX(sf, x)
		elseif st.target then
			x += (st.target - x) * (1 - math.exp(-EASE * dt))
			if math.abs(st.target - x) < 0.5 then
				x, st.target = st.target, nil
			end
			setX(sf, x)
		end
		if st.vel == 0 and not st.target then
			moving[sf] = nil
		end
	end
	for o, h in held do
		if now > h.untilT or not o.Parent then
			held[o] = nil
		else
			o.CanvasPosition = h.pos
		end
	end
	if next(moving) == nil and next(held) == nil and not press then
		stepConn:Disconnect()
		stepConn = nil
	end
end

-- the cards under a drag stop taking clicks until the frame after release
local function mute(sf: ScrollingFrame)
	local off = {}
	for _, d in sf:GetDescendants() do
		if d:IsA("GuiButton") and d.Interactable then
			d.Interactable = false
			table.insert(off, d)
		end
	end
	return off
end
local function unmute(off)
	task.delay(0.05, function()
		for _, b in off do
			if b.Parent then
				b.Interactable = true
			end
		end
	end)
end

UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
		return
	end
	local sf = rowAt(input.Position.X, input.Position.Y)
	if not sf or maxX(sf) <= 0 then
		return
	end
	local st = rows[sf]
	st.vel, st.target = 0, nil -- a press catches a coasting row
	press = { sf = sf, x0 = input.Position.X, canvas0 = sf.CanvasPosition.X, lastX = input.Position.X, lastT = os.clock(), vel = 0, dragging = false }
	wake()
end)

UserInputService.InputChanged:Connect(function(input)
	local t = input.UserInputType
	if t == Enum.UserInputType.MouseMovement and press then
		local x = input.Position.X
		if not press.dragging and math.abs(x - press.x0) >= THRESHOLD then
			press.dragging = true
			press.off = mute(press.sf)
		end
		if press.dragging then
			setX(press.sf, press.canvas0 - (x - press.x0))
			local now = os.clock()
			local d = now - press.lastT
			if d > 0 then
				-- smoothed pointer speed for the coast
				local v = -(x - press.lastX) / d
				press.vel = press.vel + (v - press.vel) * math.clamp(d / 0.06, 0, 1)
			end
			press.lastX, press.lastT = x, now
		end
	elseif t == Enum.UserInputType.MouseWheel then
		local m = UserInputService:GetMouseLocation()
		local inset = game:GetService("GuiService"):GetGuiInset()
		local sf = rowAt(m.X, m.Y - inset.Y)
		if not sf or maxX(sf) <= 0 then
			return
		end
		local st = rows[sf]
		local from = st.target or sf.CanvasPosition.X
		st.vel = 0
		st.target = math.clamp(from - input.Position.Z * WHEEL, 0, maxX(sf))
		moving[sf] = st
		-- the page under the row stays where it was (the wheel was for the row)
		for _, o in outers(sf) do
			local pos = outerSeen[o] or o.CanvasPosition
			o.CanvasPosition = pos
			held[o] = { pos = pos, untilT = os.clock() + 0.25 }
		end
		wake()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 or not press then
		return
	end
	local p = press
	press = nil
	if p.dragging then
		unmute(p.off)
		-- coast only if the pointer was still moving when it let go
		if os.clock() - p.lastT < 0.08 and math.abs(p.vel) > 60 then
			local st = rows[p.sf]
			st.vel = math.clamp(p.vel, -MAX_FLING, MAX_FLING)
			moving[p.sf] = st
			wake()
		end
	end
end)

-- the page scrollers' positions before this frame's wheel (Roblox may already have scrolled them when our handler runs)
RunService.Heartbeat:Connect(function()
	for o in outerSeen do
		if not o.Parent then
			outerSeen[o] = nil
		elseif not held[o] then
			outerSeen[o] = o.CanvasPosition
		end
	end
end)

function DragScroll.attach(sf: ScrollingFrame)
	if rows[sf] then
		return
	end
	rows[sf] = { target = nil, vel = 0 }
	for _, o in outers(sf) do
		outerSeen[o] = o.CanvasPosition
	end
	sf.Destroying:Connect(function()
		rows[sf] = nil
		moving[sf] = nil
	end)
end

-- true while a mouse drag is panning a row (for code that wants to ignore a release)
function DragScroll.dragging(): boolean
	return press ~= nil and press.dragging
end

return DragScroll
