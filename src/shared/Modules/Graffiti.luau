-- Painted wall writing from the glyph atlases in GraffitiData (tools/ui/spray_font.py): one ImageLabel per letter
-- on a SurfaceGui, tinted with ImageColor3. Layout matches tools/ui/graffiti_preview.py (same fit, jitter, drips).
--   Graffiti.write(part, text, style, color, opts) styles: SPRAY, STENCIL, BLOOD, CHALK
--     opts.region {x0, y0, x1, y1} (0-1 of the face), opts.slant (deg, + = clockwise), opts.seed, opts.gui (reuse)
--   Graffiti.hook(part, attrs) picks the style / text by the part's name (Last Stop anchors), else SPRAY
local Data = require(script.Parent.GraffitiData)

local Graffiti = {}

local PPS = 50 -- SurfaceGui pixels per stud
local LIGHT = 0.4 -- lit by the scene, not glowing
local RED, WHITE, YELLOW = Color3.fromRGB(255, 40, 36), Color3.fromRGB(217, 214, 200), Color3.fromRGB(250, 216, 64)
local BLOOD, CHALK = Color3.fromRGB(220, 26, 22), Color3.fromRGB(226, 226, 218)
-- per letter: rotation deg, size, baseline drift (x cap height); stencil words move together with the card
local JITTER = { SPRAY = { 4, 0.06, 0.05 }, BLOOD = { 5, 0.07, 0.06 }, STENCIL = { 0, 0, 0 }, CHALK = { 2, 0.03, 0.03 } }
local LONG_DRIPS = { SPRAY = 1, BLOOD = 0.7 } -- width of the long runs hung under letters

-- anchors that need a bigger wall patch than the map gave them: { size, centre } (Last Stop, checked against the wall:
-- dinner = one line above the diner door (top 9.2), under the ceiling (12.2), clear of the Grinder board at z -24)
local RESIZE = {
	Graffiti_dinner = { Vector3.new(11, 2.4, 0.05), Vector3.new(79.45, 10.75, -31.5) },
}
-- anchor name -> pieces { text (nil = attrs.Text), style, colour, region, slant }
local PRESETS = {
	-- the room's ceiling cuts the part's top 0.7 studs: POWER starts below it; the arrow's tip ends ~0.5 above the fuse
	-- panel (top y 7.45) so it points at it instead of vanishing behind it
	PowerSpray = { { "POWER", "SPRAY", RED, { 0.05, 0.15, 0.95, 0.4 }, -4 }, { "↓", "SPRAY", RED, { 0.22, 0.4, 0.78, 0.8 }, 2 } },
	Graffiti_help = { { nil, "SPRAY", WHITE, { 0, 0, 0.92, 1 }, -3 } }, -- a side wall meets its right end
	Graffiti_noway = { { "NO WAY\nOUT", "SPRAY", RED, nil, 2 } },
	Graffiti_hear = { { nil, "SPRAY", RED, nil, -2 } },
	Graffiti_dont = { { nil, "SPRAY", RED, nil, 3 } },
	Graffiti_helpB = { { nil, "SPRAY", WHITE, nil, 2 } },
	-- two writers: a stencilled sign, a scared question sprayed under it
	Graffiti_arrow = { { "→ MOTEL", "STENCIL", YELLOW, { 0, 0, 1, 0.56 }, -1 }, { "SAFE?", "SPRAY", RED, { 0.38, 0.54, 0.96, 1 }, -6 } },
	Graffiti_garTally = { { nil, "STENCIL", YELLOW, nil, -2 } },
	Graffiti_dinner = { { nil, "BLOOD", BLOOD, nil, -2 } },
	Graffiti_days = { { nil, "BLOOD", BLOOD, nil, -3 } },
	Graffiti_tally = { { nil, "CHALK", CHALK, nil, 0 } },
}

local function seedOf(text)
	local h = 7
	for i = 1, #text do
		h = (h * 31 + string.byte(text, i)) % 2147483647
	end
	return h
end

local function glyphLabel(gui, rect, color)
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Image = Data.sheets[rect[1]]
	l.ImageRectOffset = Vector2.new(rect[2], rect[3])
	l.ImageRectSize = Vector2.new(rect[4], rect[5])
	l.ImageColor3 = color
	l.Parent = gui
	return l
end

function Graffiti.write(part, text, style, color, opts)
	opts = opts or {}
	local st = Data.styles[style]
	local cap, base, cellW, cellH = Data.cap, Data.base, Data.cellW, Data.cellH
	local rng = Random.new(opts.seed or seedOf(part.Name .. text))

	local gui = opts.gui
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Name = "Graffiti"
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = PPS
		gui.LightInfluence = opts.light or LIGHT
		gui.Parent = part
	end
	local W, H = part.Size.X * PPS, part.Size.Y * PPS
	local reg = opts.region or { 0, 0, 1, 1 }
	local rx0, ry0, rw, rh = reg[1] * W, reg[2] * H, (reg[3] - reg[1]) * W, (reg[4] - reg[2]) * H

	if style == "CHALK" then
		text = string.gsub(text, "||||", "#") -- a five-bar gate
	end
	local space, lineH = 0.38 * cap, 1.2 * cap
	local dripRoom = LONG_DRIPS[style] and 0.28 * cap or 0.1 * cap
	local seen, plan = {}, {}
	for line in string.gmatch(text .. "\n", "(.-)\n") do
		local row, w = {}, 0
		for _, code in utf8.codes(line) do
			local ch = utf8.char(code)
			if ch == " " then
				table.insert(row, false)
				w += space
			else
				local n = seen[ch] or 0
				seen[ch] = n + 1
				local cell = st.variants[n % #st.variants + 1][ch] or st.variants[1]["?"]
				table.insert(row, cell)
				w += (cell[5] - cell[4]) + st.track
			end
		end
		table.insert(plan, { row = row, w = w - st.track })
	end
	local blockW = 0
	for _, p in plan do
		blockW = math.max(blockW, p.w)
	end
	local blockH = cap + (#plan - 1) * lineH + dripRoom
	local k = math.min(rw * 0.92 / blockW, rh * 0.88 / blockH)
	local x0 = rx0 + (rw - blockW * k) / 2
	local top = ry0 + (rh - blockH * k) / 2 + 0.04 * cap * k
	local cx, cy = rx0 + rw / 2, top + (cap + (#plan - 1) * lineH) * k / 2
	local slant = opts.slant or 0
	local th = math.rad(slant)
	local jit = JITTER[style]

	local function turn(x, y)
		local dx, dy = x - cx, y - cy
		return cx + dx * math.cos(th) - dy * math.sin(th), cy + dx * math.sin(th) + dy * math.cos(th)
	end

	local anchors, count = {}, 0
	for i, p in plan do
		local pen = x0 + (blockW - p.w) * k / 2
		local baseline = top + (cap + (i - 1) * lineH) * k
		local drift, wordDy, wordRot = 0, 0, 0
		if style == "STENCIL" then
			wordDy, wordRot = rng:NextNumber(-0.07, 0.07) * cap, rng:NextNumber(-3, 3)
		end
		for _, cell in p.row do
			if not cell then
				pen += space * k
				if style == "STENCIL" then -- the card is lifted and set down again for the next word
					wordDy, wordRot = rng:NextNumber(-0.08, 0.08) * cap, rng:NextNumber(-3, 3)
				end
				continue
			end
			local l, r = cell[4], cell[5]
			if jit[3] > 0 then
				drift = math.clamp(drift + rng:NextNumber(-0.025, 0.025), -jit[3], jit[3])
			end
			local sz = 1 + (jit[2] > 0 and rng:NextNumber(-jit[2], jit[2]) or 0)
			local rot = (jit[1] > 0 and rng:NextNumber(-jit[1], jit[1]) or 0) + wordRot
			local mid = (l + r) / 2
			local ax, ay = pen + (r - l) / 2 * k, baseline + (drift * cap + wordDy) * k
			local px, py = turn(ax + (cellW / 2 - mid) * k * sz, ay + (cellH / 2 - base) * k * sz)
			local label = glyphLabel(gui, { cell[1], cell[2], cell[3], cellW, cellH }, color)
			label.Position = UDim2.fromOffset(px, py)
			label.Size = UDim2.fromOffset(cellW * k * sz, cellH * k * sz)
			label.Rotation = slant + rot
			count += 1
			local an = cell[6]
			for j = 1, #an, 2 do
				local qx, qy = turn(ax + (an[j] - mid) * k * sz, ay + (an[j + 1] - base) * k * sz)
				table.insert(anchors, { qx, qy })
			end
			pen += ((r - l) + st.track) * k
		end
	end

	-- long runs: straight down from where paint pooled (gravity ignores the letter's tilt)
	local strips = Data.styles.SPRAY.drips
	if LONG_DRIPS[style] and #anchors > 0 then
		local n = math.clamp(math.round(count / 4), 1, 4)
		for _ = 1, math.min(n, #anchors) do
			local a = table.remove(anchors, rng:NextInteger(1, #anchors))
			local length = math.min(rng:NextNumber(0.6, 2) * cap * k, ry0 + rh - a[2] - 2)
			if length > 0.35 * cap * k then
				local s = strips[rng:NextInteger(1, #strips)]
				local d = glyphLabel(gui, s, color)
				d.AnchorPoint = Vector2.new(0.5, 0)
				d.Position = UDim2.fromOffset(a[1], a[2])
				d.Size = UDim2.fromOffset(s[4] * k * LONG_DRIPS[style], length)
				d.ScaleType = Enum.ScaleType.Slice
				d.SliceCenter = Rect.new(0, 16, s[4], 130) -- neck and bulb keep their shape, the run stretches
				d.SliceScale = k
			end
		end
	end
	return gui
end

function Graffiti.hook(part, attrs)
	local resize = RESIZE[part.Name]
	if resize then
		part.Size = resize[1]
		part.CFrame = part.CFrame.Rotation + resize[2]
	end
	local gui
	local pieces = PRESETS[part.Name] or { { nil, "SPRAY", Color3.fromHex(attrs.Color or "#d9d9d0"), nil, attrs.Rot or 0 } }
	for i, p in pieces do
		gui = Graffiti.write(part, p[1] or attrs.Text, p[2], p[3], {
			region = p[4],
			slant = p[5],
			gui = gui,
			light = part.Name == "PowerSpray" and 0.35 or nil, -- still readable under the red emergency light
			seed = seedOf(part.Name) + i,
		})
	end
	return gui
end

return Graffiti
