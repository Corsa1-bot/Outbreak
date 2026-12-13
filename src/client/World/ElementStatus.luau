-- Vault Cell element status on zombie bodies (user 2026-12-07, tier I), from the attrs Services/Elements sets:
--   ChillUntil + Chill (stacks 1-3): frost breath + falling flakes off the torso, thicker per stack; a cold tint
--     at 2+ stacks. Bosses get the look too (they're never slowed).
--   FrozenUntil: encased: jagged glass-ice crystals welded over the torso, head and limbs, an icy highlight, every
--     animation stopped; a crackle + mist burst going in, a shatter of shards + a crack sound coming out.
--   BurnUntil: flames licking up the torso and head, embers, a thin smoke; firelight on the nearest 3, a crackle loop
--     on the nearest 2.
-- Tier II (user 2026-12-08, Services/Elements): DeepUntil (Deep Freeze) = a thicker, deeper-blue shell with ice spikes
-- jutting out of it and a frost patch on the floor under it; ShatterUntil (Shatter, while frozen) = cold glints
-- sparkling off it (it is primed to burst); Heat 0-1 (Scorch) = the flames grow taller and hotter, a flame pillar, more
-- embers, brighter firelight.
-- Ten times a second over the zombies near the camera (CULL studs): everything is local and pooled per zombie, and
-- torn down when the state ends, the zombie dies or it leaves the cull range.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Vault = require(ReplicatedStorage.Shared.Config.VaultCell)
local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Quality = require(script.Parent.Parent.FX.Quality)

local ElementStatus = {}
local rng = Random.new()

local CULL = 110
local MAX_HIGHLIGHTS = 8 -- Roblox draws ~31 Highlights at once: frozen ones share a small budget
local WHITE = Color3.new(1, 1, 1)
local ICE = Vault.Elements.Ice.Color
local FIRE_HOT, FIRE = Color3.fromRGB(255, 220, 150), Color3.fromRGB(255, 112, 30)
local ANY = NumberRange.new(0, 360)
local GRID4, ONESHOT = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot

local function keys(...)
	local list = {}
	for i = 1, select("#", ...), 2 do
		table.insert(list, NumberSequenceKeypoint.new((select(i, ...)), (select(i + 1, ...))))
	end
	return NumberSequence.new(list)
end

-- living emitters (Enabled, Rate set per zombie), cloned per body
local LIVE = {
	frost = Fx.emitter({ Texture = "rbxassetid://13013256540", FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.25,
		LightInfluence = 0.12, Color = ColorSequence.new(Color3.fromRGB(220, 244, 255)), Size = keys(0, 0.8, 1, 2.6),
		Transparency = keys(0, 1, 0.25, 0.4, 1, 1), Lifetime = NumberRange.new(0.9, 1.4), Speed = NumberRange.new(0.4, 1.2),
		SpreadAngle = Vector2.new(180, 180), Drag = 1.5, Acceleration = Vector3.new(0, -2.2, 0), Rotation = ANY,
		RotSpeed = NumberRange.new(-30, 30), ZOffset = 0.6 }),
	flakes = Fx.emitter({ Texture = "rbxassetid://109953014584937", LightEmission = 1, LightInfluence = 0, Brightness = 1.4, -- (grey on black)
		Color = ColorSequence.new(WHITE, ICE), Size = keys(0, 0.05, 0.2, 0.16, 1, 0.04), Transparency = keys(0, 1, 0.15, 0.1, 1, 1),
		Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(0.5, 1.6), SpreadAngle = Vector2.new(180, 180), Drag = 1.5,
		Acceleration = Vector3.new(0, -3, 0), Rotation = ANY, RotSpeed = NumberRange.new(-120, 120), ZOffset = 0.6 }),
	flame = Fx.emitter({ Texture = "rbxassetid://13344777062", FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.8,
		LightInfluence = 0, Brightness = 1.5, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, FIRE_HOT),
			ColorSequenceKeypoint.new(0.45, FIRE), ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 40, 30)) }),
		Size = keys(0, 0.9, 0.4, 1.9, 1, 0.7), Transparency = keys(0, 0.3, 0.15, 0.05, 0.6, 0.4, 0.85, 1, 1, 1),
		Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(0.3, 1), SpreadAngle = Vector2.new(10, 10),
		Acceleration = Vector3.new(0, 9, 0), Drag = 1, ZOffset = 0.8, -- (drawn toward the camera: over the body, not in it)
		Rotation = NumberRange.new(-20, 20), RotSpeed = NumberRange.new(-30, 30) }),
	embers = Fx.emitter({ Texture = "rbxasset://textures/particles/sparkles_main.dds", LightEmission = 1, LightInfluence = 0,
		Brightness = 2, Color = ColorSequence.new(Color3.fromRGB(255, 210, 120), Color3.fromRGB(220, 60, 14)), Size = keys(0, 0.12, 1, 0),
		Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(40, 40), Drag = 1.5,
		Acceleration = Vector3.new(0, 4, 0) }),
	smoke = Fx.emitter({ Texture = "rbxassetid://126533699507957", FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 1,
		Color = ColorSequence.new(Color3.fromRGB(80, 64, 54), Color3.fromRGB(44, 42, 42)), Size = keys(0, 1, 1, 3),
		Transparency = keys(0, 1, 0.2, 0.7, 1, 1), Lifetime = NumberRange.new(1.2, 1.8), Speed = NumberRange.new(2, 3.5),
		SpreadAngle = Vector2.new(15, 15), Acceleration = Vector3.new(0, 2, 0), Rotation = ANY, RotSpeed = NumberRange.new(-20, 20) }),
}
LIVE.glint = Fx.emitter({ Texture = "rbxasset://textures/particles/sparkles_main.dds", LightEmission = 1, LightInfluence = 0,
	Brightness = 2.2, Color = ColorSequence.new(WHITE, ICE), Size = keys(0, 0, 0.3, 0.6, 1, 0), Lifetime = NumberRange.new(0.3, 0.6),
	Speed = NumberRange.new(0, 0.4), SpreadAngle = Vector2.new(180, 180), Rotation = ANY, ZOffset = 0.8 })
LIVE.pillar = Fx.emitter({ Texture = "rbxassetid://15810777518", FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 1,
	LightInfluence = 0, Brightness = 2.2, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 200)),
		ColorSequenceKeypoint.new(0.35, FIRE_HOT), ColorSequenceKeypoint.new(0.7, FIRE), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 30, 10)) }),
	Size = keys(0, 1.2, 0.5, 2.6, 1, 1.2), Transparency = keys(0, 0.5, 0.2, 0.1, 0.7, 0.45, 1, 1), Lifetime = NumberRange.new(0.6, 0.9),
	Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(8, 8), Acceleration = Vector3.new(0, 10, 0), Drag = 1, ZOffset = 0.9,
	Rotation = NumberRange.new(-20, 20), RotSpeed = NumberRange.new(-40, 40) })
local FLAME_SIZE = LIVE.flame.Size

-- one-shot bursts
local BURST = {
	mist = Fx.emitter({ Texture = "rbxassetid://13013256540", FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.35,
		LightInfluence = 0.1, Color = ColorSequence.new(Color3.fromRGB(228, 246, 255)), Size = keys(0, 1.2, 1, 4),
		Transparency = keys(0, 0.35, 1, 1), Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(3, 7),
		SpreadAngle = Vector2.new(180, 180), Drag = 3, Rotation = ANY, RotSpeed = NumberRange.new(-40, 40) }),
	glints = Fx.emitter({ Texture = "rbxasset://textures/particles/sparkles_main.dds", LightEmission = 1, LightInfluence = 0,
		Color = ColorSequence.new(WHITE), Size = keys(0, 0.25, 1, 0), Lifetime = NumberRange.new(0.25, 0.5),
		Speed = NumberRange.new(3, 8), SpreadAngle = Vector2.new(180, 180), Drag = 4 }),
	shards = Fx.emitter({ Texture = "rbxassetid://92335526505778", LightEmission = 0.4, LightInfluence = 0.6, Brightness = 1.6,
		Color = ColorSequence.new(Color3.fromRGB(200, 236, 255)), Size = keys(0, 0.35, 1, 0.2), Lifetime = NumberRange.new(0.6, 1.1),
		Speed = NumberRange.new(10, 20), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -50, 0), Drag = 0.5,
		Rotation = ANY, RotSpeed = NumberRange.new(-400, 400) }),
}

local SHELL_PARTS = { "UpperTorso", "LowerTorso", "Head", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg",
	"LeftLowerLeg", "RightLowerLeg", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

local states = {} -- zombie -> { att, emit = {}, shell = {}, hl, light, loop, chill, frozen, burning, tracks }
local highlights = 0

local function body(z: Model): BasePart?
	return z:FindFirstChild("UpperTorso") or z:FindFirstChild("Torso") or z:FindFirstChild("HumanoidRootPart")
end

-- surface = emit from the part's whole surface (flames lick up the body; from its centre the body hid them)
local function emitter(st, key: string, part: BasePart, offset: Vector3?, surface: boolean?)
	local e = st.emit[key]
	if e and e.Parent then
		return e
	end
	e = LIVE[key == "flameHead" and "flame" or key]:Clone()
	e.Enabled = true
	if surface then
		e.Name = "ElementStatus"
		e.Shape, e.ShapeStyle, e.ShapeInOut = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Outward
		e.Parent = part
	else
		local att = Instance.new("Attachment")
		att.Name = "ElementStatus"
		att.Position = offset or Vector3.zero
		att.Parent = part
		e.Parent = att
	end
	st.emit[key] = e
	return e
end

local function dropEmitter(st, key: string)
	local e = st.emit[key]
	st.emit[key] = nil
	if e and e.Parent then
		e.Enabled = false -- let what's in the air finish
		local att = if e.Parent:IsA("Attachment") then e.Parent else e
		task.delay(e.Lifetime.Max + 0.1, att.Destroy, att)
	end
end

-- animations stop while frozen (re-applied each tick: the server's tracks replicate their speed)
local function holdTracks(z: Model, on: boolean, st)
	local hum = z:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	for _, t in animator:GetPlayingAnimationTracks() do
		if on then
			if t.Speed ~= 0 then
				st.tracks = st.tracks or {}
				st.tracks[t] = t.Speed
				t:AdjustSpeed(0)
			end
		elseif st.tracks and st.tracks[t] then
			t:AdjustSpeed(st.tracks[t])
		end
	end
	if not on then
		st.tracks = nil
	end
end

local function freeze(z: Model, st, deep: boolean)
	st.frozen, st.deep = true, deep
	local root = body(z)
	for _, name in SHELL_PARTS do
		local p = z:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			-- a jagged crystal over the part: bigger than it, tilted a little, glassy ice
			local c = Instance.new("Part")
			c.Name = "IceShell"
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow, c.Massless = false, false, false, false, false, true
			c.Material = Enum.Material.Ice -- (Glass rendered near black at night)
			c.Color = deep and Color3.fromRGB(150, 208, 255) or Color3.fromRGB(196, 236, 255)
			c.Transparency = deep and 0.18 or 0.3
			local k = deep and 1.25 or 1 -- (Deep Freeze: a thicker block of ice)
			c.Size = p.Size * Vector3.new(rng:NextNumber(1.2, 1.4), rng:NextNumber(1.05, 1.2), rng:NextNumber(1.2, 1.4)) * k + Vector3.one * 0.12 * k
			c.CFrame = p.CFrame * CFrame.Angles(rng:NextNumber(-0.25, 0.25), rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.25, 0.25))
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = c, p
			w.Parent = c
			c.Parent = Fx.folder
			table.insert(st.shell, c)
		end
	end
	if root and deep then
		-- ice spikes jutting out of the shell (tall corner wedges, welded, pointing up and out)
		for i = 1, 6 do
			local sp = Instance.new("CornerWedgePart")
			sp.Name = "IceShell"
			sp.Anchored, sp.CanCollide, sp.CanQuery, sp.CanTouch, sp.CastShadow, sp.Massless = false, false, false, false, false, true
			-- (on the shell surface, deeper blue: inside the shell in its colour they didn't read, review 2026-12-08)
			sp.Material, sp.Color, sp.Transparency, sp.Reflectance = Enum.Material.Ice, Color3.fromRGB(110, 190, 255), 0.1, 0.1
			local h = rng:NextNumber(2.2, 3.2)
			sp.Size = Vector3.new(h * 0.35, h, h * 0.35)
			local a = i / 6 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
			local y = rng:NextNumber(-0.6, 0.9)
			sp.CFrame = root.CFrame * CFrame.new(math.cos(a) * 1.8, y, math.sin(a) * 1.4)
				* CFrame.Angles(math.sin(a) * 0.7, rng:NextNumber(0, 6), -math.cos(a) * 0.7)
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = sp, root
			w.Parent = sp
			sp.Parent = Fx.folder
			table.insert(st.shell, sp)
		end
		-- a frost patch on the floor under it
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { z, Fx.folder, workspace.CurrentCamera }
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
		if hit then
			local patch = Instance.new("Part")
			patch.Name = "IceShell"
			patch.Anchored, patch.CanCollide, patch.CanQuery, patch.CanTouch, patch.CastShadow = true, false, false, false, false
			patch.Transparency, patch.Size = 1, Vector3.new(7, 0.05, 7)
			patch.CFrame = Fx.facing(hit.Position + hit.Normal * 0.05, hit.Normal)
			local gui = Instance.new("SurfaceGui")
			gui.Face, gui.LightInfluence, gui.Brightness, gui.CanvasSize = Enum.NormalId.Top, 0, 1.6, Vector2.new(256, 256)
			gui.Parent = patch
			local img = Instance.new("ImageLabel")
			img.BackgroundTransparency, img.Image, img.ImageColor3 = 1, "rbxassetid://128307078300343", ICE:Lerp(WHITE, 0.3)
			img.Size, img.Rotation = UDim2.fromScale(1, 1), rng:NextNumber(0, 360)
			img.Parent = gui
			patch.Parent = Fx.folder
			table.insert(st.shell, patch)
		end
	end
	if root then
		Fx.burst(BURST.mist, root.Position, Vector3.yAxis, deep and 7 or 4)
		Fx.burst(BURST.glints, root.Position, Vector3.yAxis, deep and 14 or 8)
		Sfx.play("ElemFreeze", root.Position)
	end
end

-- the cold tint (one Highlight from a small shared budget): "chill" = a faint blue fill, "frozen" = solid ice
local TINT = {
	chill = { fill = 0.72, outline = 1, color = Color3.fromRGB(150, 215, 255) },
	frozen = { fill = 0.4, outline = 0.25, color = Color3.fromRGB(150, 215, 255) },
	-- (fill 0.28 painted the body a flat blue blob over the ice; the spikes + floor patch carry Deep Freeze)
	deep = { fill = 0.5, outline = 0, color = Color3.fromRGB(130, 200, 255) },
}
local function tint(z: Model, st, mode: string?)
	if st.tint == mode then
		return
	end
	if not mode then
		if st.hl then
			st.hl:Destroy()
			st.hl = nil
			highlights -= 1
		end
		st.tint = nil
		return
	end
	if not st.hl then
		if highlights >= Quality.cap(MAX_HIGHLIGHTS, 3) then
			return -- over budget: the emitters carry it
		end
		highlights += 1
		local hl = Instance.new("Highlight")
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.FillColor, hl.OutlineColor = Color3.fromRGB(150, 215, 255), Color3.fromRGB(225, 246, 255)
		hl.Adornee = z
		hl.Parent = Fx.highlights -- (never ClientFX: a nil Adornee outlines the parent, Fx.highlights)
		st.hl = hl
	end
	st.hl.FillTransparency, st.hl.OutlineTransparency = TINT[mode].fill, TINT[mode].outline
	st.hl.FillColor = TINT[mode].color
	st.tint = mode
end

local function thaw(z: Model, st, shatter: boolean)
	st.frozen, st.deep = false, false
	for _, c in st.shell do
		c:Destroy()
	end
	table.clear(st.shell)
	holdTracks(z, false, st)
	local root = body(z)
	if shatter and root then
		Fx.burst(BURST.shards, root.Position, Vector3.yAxis, 12)
		Fx.burst(BURST.mist, root.Position, Vector3.yAxis, 2)
		Sfx.play("ElemThaw", root.Position)
	end
end

local function clear(z: Model, st, shatter: boolean)
	if st.frozen then
		thaw(z, st, shatter)
	end
	tint(z, st, nil)
	for key in st.emit do
		dropEmitter(st, key)
	end
	if st.light then
		st.light:Destroy()
		st.light = nil
	end
	if st.loop then
		st.loop:Stop()
		st.loop:Destroy()
		st.loop = nil
	end
	states[z] = nil
end

local function step()
	local folder = workspace:FindFirstChild("Zombies")
	local cam = workspace.CurrentCamera
	if not folder or not cam then
		return
	end
	local at = cam.CFrame.Position
	local now = workspace:GetServerTimeNow()
	local burners = {}
	local seen = {}
	for _, z in folder:GetChildren() do
		if not z:IsA("Model") then
			continue
		end
		local chillUntil, frozenUntil, burnUntil = z:GetAttribute("ChillUntil"), z:GetAttribute("FrozenUntil"), z:GetAttribute("BurnUntil")
		local st = states[z]
		if not (chillUntil or frozenUntil or burnUntil or st) then
			continue
		end
		local root = body(z)
		local hum = z:FindFirstChildOfClass("Humanoid")
		local dead = not hum or hum.Health <= 0
		local dist = root and (root.Position - at).Magnitude or math.huge
		local chill = not dead and (chillUntil or 0) > now
		local frozen = not dead and (frozenUntil or 0) > now
		local burning = (burnUntil or 0) > now and (not dead or (st and st.burning))
		if not root or dist > CULL or not (chill or frozen or burning) then
			if st then
				clear(z, st, st.frozen and dist <= CULL) -- killed / thawed in view: it shatters
			end
			continue
		end
		seen[z] = true
		if not st then
			st = { emit = {}, shell = {} }
			states[z] = st
		end
		-- frost
		local stacks = z:GetAttribute("Chill") or 0
		if chill or frozen then
			local k = frozen and 3 or math.clamp(stacks, 1, 3)
			emitter(st, "frost", root, nil, true).Rate = Quality.cap(3 + 3 * k, 1)
			emitter(st, "flakes", root, nil, true).Rate = Quality.cap(4 + 4 * k, 1)
		else
			dropEmitter(st, "frost")
			dropEmitter(st, "flakes")
		end
		local deep = frozen and (z:GetAttribute("DeepUntil") or 0) > now
		if frozen and st.frozen and deep ~= st.deep then
			thaw(z, st, false) -- (a Deep Freeze landing on a plain freeze: rebuild the shell thicker)
		end
		if frozen and not st.frozen then
			freeze(z, st, deep)
		elseif not frozen and st.frozen then
			thaw(z, st, true)
		end
		if st.frozen then
			holdTracks(z, true, st)
		end
		tint(z, st, st.frozen and (st.deep and "deep" or "frozen") or (chill and stacks >= 2) and "chill" or nil)
		-- primed to Shatter: cold glints sparkle off the ice
		if st.frozen and (z:GetAttribute("ShatterUntil") or 0) > now then
			emitter(st, "glint", root, nil, true).Rate = Quality.cap(18, 5)
		else
			dropEmitter(st, "glint")
		end
		-- fire
		if burning then
			-- Scorch: Heat 0-1 grows the fire (taller, more of it, a pillar of flame at 0.4+)
			local heat = not dead and (z:GetAttribute("Heat") or 0) or 0
			local fl = emitter(st, "flame", root, nil, true)
			fl.Rate = Quality.cap(24 * (1 + 1.2 * heat), 8)
			if st.heat ~= heat then
				st.heat = heat
				local k = 1 + 0.6 * heat
				local pts = {}
				for _, kp in FLAME_SIZE.Keypoints do
					table.insert(pts, NumberSequenceKeypoint.new(kp.Time, kp.Value * k))
				end
				fl.Size = NumberSequence.new(pts)
			end
			if heat >= 0.4 then
				emitter(st, "pillar", root, Vector3.new(0, root.Size.Y * 0.3, 0)).Rate = Quality.cap(4 + 10 * heat, 2)
			else
				dropEmitter(st, "pillar")
			end
			emitter(st, "embers", root, nil, true).Rate = Quality.cap(7 * (1 + 2 * heat), 2)
			emitter(st, "smoke", root, Vector3.new(0, root.Size.Y / 2 + 0.6, 0)).Rate = Quality.cap(2.5, 1)
			local head = z:FindFirstChild("Head")
			if head and head:IsA("BasePart") then
				emitter(st, "flameHead", head, nil, true).Rate = Quality.cap(9, 3)
			end
			st.burning = true
			table.insert(burners, { z = z, st = st, d = dist, root = root })
		elseif st.burning then
			st.burning = false
			st.heat = nil
			for _, key in { "flame", "embers", "smoke", "flameHead", "pillar" } do
				dropEmitter(st, key)
			end
		end
	end
	for z, st in states do
		if not seen[z] then
			clear(z, st, false)
		end
	end
	-- firelight on the nearest 3 burning, the crackle on the nearest 2
	table.sort(burners, function(a, b)
		return a.d < b.d
	end)
	for i, b in burners do
		local st = b.st
		if i <= Quality.cap(3, 1) and b.d < 70 then
			if not st.light then
				-- in front of the body (a light inside the torso can't light its own front)
				local att = Instance.new("Attachment")
				att.Name = "ElementStatus"
				att.Position = Vector3.new(0, 0.4, -(b.root.Size.Z / 2 + 1.4))
				att.Parent = b.root
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Shadows = Color3.fromRGB(255, 140, 60), 9, false
				l.Parent = att
				st.light = att
			end
			local heat = st.heat or 0
			st.light.PointLight.Brightness = (1.4 + 0.6 * math.noise(i * 3.3, os.clock() * 7)) * (1 + 0.8 * heat)
			st.light.PointLight.Range = 9 + 6 * heat
		elseif st.light then
			st.light:Destroy()
			st.light = nil
		end
		if i <= 2 and b.d < 50 then
			if not st.loop then
				st.loop = Sfx.loop("ElemBurnLoop", b.root)
			end
		elseif st.loop then
			st.loop:Stop()
			st.loop:Destroy()
			st.loop = nil
		end
	end
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc >= 0.1 then
		acc = 0
		step()
	end
end)

return ElementStatus
