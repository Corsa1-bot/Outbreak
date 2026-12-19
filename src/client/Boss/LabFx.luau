-- Shared client pieces for the Map 3 bosses' own abilities (Boss/Chief, Boss/Overgrown, Boss/Director; design
-- assets/design/Map3/BOSS_ABILITIES.md): named attachment points with fallbacks (the look agent keeps these names),
-- the server's shootable props in workspace.BossProps (hit flashes), the push on me, hiding a model, floor rays, tinted
-- screen edges, a glowing floor disc (SurfaceGui, no light) and a beam between two points.
local Players = game:GetService("Players")

local Kit = require(script.Parent.Kit)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local LabFx = {}
local rng = Random.new()

function LabFx.me(): Player
	return Players.LocalPlayer
end

function LabFx.myRoot(): BasePart?
	local c = Players.LocalPlayer.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- the world point of a named marker on the boss: an Attachment (descendant) or a part of that name; else the first
-- fallback part that exists (+ an offset in its frame)
function LabFx.point(model: Model?, names: { string }, fallbacks: { string }?, offset: Vector3?): Vector3?
	if typeof(model) ~= "Instance" then
		return nil
	end
	for _, n in names do
		local a = model:FindFirstChild(n, true)
		if a and a:IsA("Attachment") then
			return a.WorldPosition
		elseif a and a:IsA("BasePart") then
			return a.Position
		end
	end
	for _, n in fallbacks or {} do
		local p = model:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			return p.CFrame:PointToWorldSpace(offset or Vector3.zero)
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	return root and root.Position or nil
end

-- every part whose name starts with one of prefixes (the Chief's tank shells)
function LabFx.partsNamed(model: Model, prefixes: { string }): { BasePart }
	local out = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			for _, p in prefixes do
				if d.Name:sub(1, #p) == p then
					table.insert(out, d)
					break
				end
			end
		end
	end
	return out
end

-- the server's shootable props (Bosses/LabKit.shootable in workspace.BossProps): fn(model) for each with that name,
-- now and later
function LabFx.props(name: string, fn)
	task.spawn(function()
		local f = workspace:WaitForChild("BossProps", 1e6)
		if not f then
			return
		end
		f.ChildAdded:Connect(function(m)
			if m.Name == name then
				task.defer(fn, m)
			end
		end)
		for _, m in f:GetChildren() do
			if m.Name == name then
				task.spawn(fn, m)
			end
		end
	end)
end

-- a hit on a shootable prop: fn(pos) on every HitAt write
function LabFx.onHit(m: Instance, fn)
	return m:GetAttributeChangedSignal("HitAt"):Connect(function()
		local at = m:GetAttribute("HitAt")
		if typeof(at) == "Vector3" then
			fn(at)
		end
	end)
end

-- the server shoved me (e.push = velocity): the root takes it, the view kicks
function LabFx.push(e, kick: number?)
	if e.player == Players.LocalPlayer and typeof(e.push) == "Vector3" then
		local root = LabFx.myRoot()
		if root then
			root.AssemblyLinearVelocity = e.push
		end
		local k = kick or 1
		FirstPerson.kick(-10 * k, (rng:NextNumber() - 0.5) * 12 * k, (rng:NextNumber() < 0.5 and -1 or 1) * 9 * k)
	end
end

-- hide a model on this client (the Overgrown under the floor); restores what each part showed
local hidden = setmetatable({}, { __mode = "k" })
function LabFx.hide(model: Model, on: boolean)
	if on then
		if hidden[model] then
			return
		end
		local saved = {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				saved[d] = d.LocalTransparencyModifier
				d.LocalTransparencyModifier = 1
			elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail") then
				if d.Enabled then
					saved[d] = true
					d.Enabled = false
				end
			end
		end
		hidden[model] = saved
	else
		local saved = hidden[model]
		hidden[model] = nil
		for d, v in saved or {} do
			if d.Parent then
				if v == true then
					d.Enabled = true
				else
					d.LocalTransparencyModifier = v
				end
			end
		end
	end
end

-- the floor under pos (point or nil)
function LabFx.floor(pos: Vector3, up: number?, down: number?): Vector3?
	local r = workspace:Raycast(pos + Vector3.new(0, up or 3, 0), Vector3.new(0, -((up or 3) + (down or 8)), 0), Kit.params())
	return r and r.Position or nil
end

-- screen edges in one colour per name, eased by the caller (k 0..1)
local edgeSets = {}
function LabFx.edges(name: string, color: Color3)
	local set = edgeSets[name]
	if not set then
		set = Kit.edges("Lab" .. name, color, 0.22)
		edgeSets[name] = set
	end
	return set
end

-- a flat glowing disc on the floor (SurfaceGui ring/fill texture, LightInfluence 0): returns the part + its image
function LabFx.disc(ground: Vector3, radius: number, color: Color3, alpha: number, image: string?, brightness: number?)
	local p = Kit.part("LabDisc", Vector3.new(radius * 2, 0.05, radius * 2), CFrame.new(ground + Vector3.new(0, 0.07, 0)))
	p.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.Brightness = brightness or 1.6
	gui.CanvasSize = Vector2.new(256, 256)
	gui.Parent = p
	local img = Instance.new("ImageLabel")
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.Image = image or Kit.TEX.ring
	img.ImageColor3 = color
	img.ImageTransparency = 1 - alpha
	img.Rotation = rng:NextNumber(0, 360)
	img.Parent = gui
	return p, img, gui
end

-- a beam between two world points (two attachments on one invisible host); returns beam, a0, a1, host
function LabFx.beam(a: Vector3, b: Vector3, color: Color3, width: number, texture: string?, alpha: number?)
	local host = Kit.host(CFrame.new())
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.WorldPosition, a1.WorldPosition = a, b
	a0.Parent, a1.Parent = host, host
	a0.WorldPosition, a1.WorldPosition = a, b
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Width0, beam.Width1 = width, width
	beam.Texture = texture or Kit.TEX.energy
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = 3
	beam.TextureSpeed = 1.5
	beam.LightEmission, beam.LightInfluence = 1, 0
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new(1 - (alpha or 0.6))
	beam.Parent = host
	return beam, a0, a1, host
end

-- a parabola point from a to b at u (apex studs over the higher end)
function LabFx.arc(a: Vector3, b: Vector3, u: number, apex: number): Vector3
	return a:Lerp(b, u) + Vector3.new(0, 4 * apex * u * (1 - u), 0)
end

return LabFx
