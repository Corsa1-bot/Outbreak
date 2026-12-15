-- Shared by the boss-drop objectives (Map 2 Services/WardenKey, Map 1 Services/RadioTower): a piece built from Parts
-- lying where a boss fell, with the glowing-pickup look (a light pillar, motes, a warm light pool, an E prompt). The
-- client turns + hums it (World/PickupSpin). Not a service (no start): plain helpers.
--   BossLoot.defeated() -> ServerStorage.Signals.BossDefeated (found or made; Zombie/Boss fires (kind, deathCFrame, round))
--   BossLoot.floorUnder(level, pos) -> the floor (or desk) under a point (Level1.Structure only), or nil
--   BossLoot.place(level, model, pos, height) -> ground: floors it, pushes its turning sweep off walls within reach,
--     pivots it `height` over the ground at a random turn; sets attr Ground. Fallen out of the world -> the PlayerSpawn.
--   BossLoot.dress(model, height, glow, prompt) -> ProximityPrompt: pillar + motes + light on its PrimaryPart and the
--     prompt { action, object, kind, reach } (Custom style, E, no hold, attr Label = action).
local ServerStorage = game:GetService("ServerStorage")

local SHAFT = "rbxassetid://80374982610574" -- library light shaft (lessons/vfx)
local MOTE = "rbxasset://textures/particles/sparkles_main.dds"

local BossLoot = {}
local rng = Random.new()

function BossLoot.defeated(): BindableEvent
	local signals = ServerStorage:FindFirstChild("Signals") or Instance.new("Folder")
	signals.Name = "Signals"
	signals.Parent = ServerStorage
	local event = signals:FindFirstChild("BossDefeated") or Instance.new("BindableEvent")
	event.Name = "BossDefeated"
	event.Parent = signals
	return event :: BindableEvent
end

-- the floor (or desk) under a point; characters, zombies and pickups are skipped
function BossLoot.floorUnder(level: Model, pos: Vector3): Vector3?
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { level:FindFirstChild("Structure") or level }
	rp.RespectCanCollide = true
	local hit = workspace:Raycast(pos + Vector3.new(0, 2.5, 0), Vector3.new(0, -40, 0), rp)
	return hit and hit.Position
end

function BossLoot.place(level: Model, m: Model, pos: Vector3, h: number): Vector3
	local spawnAt = level:FindFirstChild("PlayerSpawn")
	if pos.Y < -70 and spawnAt then -- fell out of the world: back at the spawn
		pos = (spawnAt :: BasePart).Position
	end
	-- keep its turning sweep out of walls (a boss can fall against one): push off whatever is within reach, then floor it
	local _, box = m:GetBoundingBox()
	local reach = math.sqrt(box.X * box.X + box.Z * box.Z) / 2 + 0.3
	local first = BossLoot.floorUnder(level, pos) or pos
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { level:FindFirstChild("Structure") or level }
	rp.RespectCanCollide = true
	local mid = first + Vector3.new(0, h, 0)
	local push = Vector3.zero
	for k = 0, 7 do
		local d = Vector3.new(math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4))
		local hit = workspace:Raycast(mid, d * reach, rp)
		if hit then
			push -= d * (reach - hit.Distance)
		end
	end
	local ground = if push.Magnitude > 0.01 then BossLoot.floorUnder(level, first + push) or first else first
	m:SetAttribute("Ground", ground)
	m:PivotTo(CFrame.new(ground + Vector3.new(0, h, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	return ground
end

function BossLoot.dress(m: Model, h: number, glow: Color3, prompt): ProximityPrompt
	local r = m.PrimaryPart :: BasePart
	local a0 = Instance.new("Attachment")
	a0.Name = "Foot"
	a0.Position = Vector3.new(0, -h + 0.1, 0)
	a0.Parent = r
	local a1 = Instance.new("Attachment")
	a1.Name = "Top"
	a1.Position = Vector3.new(0, 10, 0)
	a1.Parent = r
	for _, b in { { 1.6, 0.7, 0.62 }, { 0.45, 0.2, 0.35 } } do -- wide soft shaft + a thin hot core
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Texture = SHAFT
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.Width0, beam.Width1 = b[1], b[2]
		beam.FaceCamera = true
		beam.LightEmission, beam.LightInfluence = 1, 0
		beam.Color = ColorSequence.new(glow)
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, b[3]), NumberSequenceKeypoint.new(0.6, 0.85), NumberSequenceKeypoint.new(1, 1) })
		beam.Segments = 1
		beam.Parent = r
	end
	local motes = Instance.new("ParticleEmitter")
	motes.Texture = MOTE
	motes.Rate = 5
	motes.Lifetime = NumberRange.new(1.4, 2.4)
	motes.Speed = NumberRange.new(0.5, 1.2)
	motes.SpreadAngle = Vector2.new(25, 25)
	motes.EmissionDirection = Enum.NormalId.Top
	motes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0) })
	motes.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	motes.Color = ColorSequence.new(glow)
	motes.LightEmission, motes.LightInfluence = 1, 0
	motes.Parent = a0
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = glow, 1.3, 11, false
	light.Parent = r
	local pr = Instance.new("ProximityPrompt")
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.ActionText = prompt.action
	pr.ObjectText = prompt.object
	pr.HoldDuration = 0
	pr.MaxActivationDistance = prompt.reach
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr:SetAttribute("Kind", prompt.kind)
	pr:SetAttribute("Label", prompt.action)
	pr.Parent = r
	return pr
end

return BossLoot
