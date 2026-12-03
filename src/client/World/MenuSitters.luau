-- The two survivors at the menu campfire (user 2026-12-02: "2 players nicely animated sitting down in the dark, 1 with a
-- cigarette smoking and the other cleaning a gun, back POV of the gun player"). Both are the Operator rig
-- (ReplicatedStorage.Models.Characters.Operator, from the Claude Design kit), anchored, posed by setting the R15
-- Motor6D Transforms every frame (no animation assets):
--   gun player  back to the camera on the near log, the Brigand across his knees, head down, a rag in his right hand
--               working along the barrel, the left hand steadying the handguard
--   smoker      across the fire facing the camera, elbows on knees; every few seconds the cigarette comes up, the tip
--               glows, the hand drops and a thin breath of smoke rolls out
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MenuSitters = {}

local rad = math.rad
local A = CFrame.Angles
local SEEN = 150 -- studs from the camera: further off nobody sees them, so they are not posed

local function motors(model)
	local m = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			m[d.Name] = d
		end
	end
	return m
end

local function prep(model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d.Name == "HumanoidRootPart"
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.PlatformStand = true
		hum:ChangeState(Enum.HumanoidStateType.Physics)
	end
end

-- put the model so its hips (between the hip joints) sit at `seat`, facing `look` (flat)
local function seatAt(model, seat: Vector3, look: Vector3)
	local root = model.HumanoidRootPart
	local m = motors(model)
	local hipL = m.LeftHip and (m.LeftHip.Part0.CFrame * m.LeftHip.C0).Position or root.Position
	local hipR = m.RightHip and (m.RightHip.Part0.CFrame * m.RightHip.C0).Position or root.Position
	local hip = (hipL + hipR) / 2
	local offset = root.CFrame:PointToObjectSpace(hip)
	local face = CFrame.lookAt(seat, Vector3.new(look.X, seat.Y, look.Z))
	root.CFrame = face * CFrame.new(-offset)
end

local SIT = {
	LeftHip = A(rad(88), 0, rad(-6)), RightHip = A(rad(88), 0, rad(6)),
	LeftKnee = A(rad(-95), 0, 0), RightKnee = A(rad(-95), 0, 0),
	LeftAnkle = A(rad(8), 0, 0), RightAnkle = A(rad(8), 0, 0),
}

local function pose(m, set)
	for name, cf in set do
		local mo = m[name]
		if mo then
			mo.Transform = cf
		end
	end
end

local function prop(props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false, false
	p.Massless = true
	for k, v in props do
		p[k] = v
	end
	return p
end

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = a, b
	w.Parent = b
end

function MenuSitters.build(folder, Scene)
	local models = ReplicatedStorage:WaitForChild("Models", 30)
	local chars = models and models:WaitForChild("Characters", 30)
	local src = chars and chars:FindFirstChild("Operator")
	if not src then
		return
	end
	local fire = Scene.marker("Fire").Position
	-- ── the gun player
	local gunner = src:Clone()
	gunner.Name = "Gunner"
	prep(gunner)
	gunner.Parent = folder
	seatAt(gunner, Scene.marker("GunSeat").Position + Vector3.new(0, 0.35, 0), fire)
	local gm = motors(gunner)
	-- the Brigand across his knees (barrel to his left), and a rag in his right hand
	local gun, gunLocal
	local w = models:FindFirstChild("Weapons")
	if w and w:FindFirstChild("Brigand") then
		gun = w.Brigand:Clone()
		for _, d in gun:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			end
		end
		gun:ScaleTo(1.25)
		-- held up across his chest (user 2026-12-02: "so you can see the person brandishing the gun"): muzzle up past
		-- his left shoulder, the right hand at the receiver. In UpperTorso space: from the right hand's spot (solved
		-- arm pose below) toward the left hand's on the handguard, centred a little past halfway.
		local R, L = Vector3.new(0.25, -0.35, -0.85), Vector3.new(-0.75, 0.35, -1.0)
		local center, size = gun:GetBoundingBox()
		local toPivot = center:ToObjectSpace(gun:GetPivot())
		local aim = CFrame.lookAt(R + (L - R) * 0.45, L + (L - R))
		gunLocal = aim * toPivot
		local _ = size
		gun.Parent = folder
	end
	local rag = prop({ Name = "Rag", Size = Vector3.new(0.34, 0.12, 0.3), Color = Color3.fromRGB(120, 112, 92), Material = Enum.Material.Fabric })
	local rh = gunner:FindFirstChild("RightHand")
	if rh then
		rag.CFrame = rh.CFrame * CFrame.new(0, -0.15, -0.1)
		rag.Parent = gunner
		weld(rh, rag)
	end

	-- ── the smoker
	local smoker = src:Clone()
	smoker.Name = "Smoker"
	prep(smoker)
	smoker.Parent = folder
	seatAt(smoker, Scene.marker("SmokeSeat").Position + Vector3.new(0, 0.35, 0), fire)
	local sm = motors(smoker)
	local hand = smoker:FindFirstChild("RightHand")
	local cig, tip, glow, puff
	if hand then
		cig = prop({ Name = "Cigarette", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.32, 0.05, 0.05), Color = Color3.fromRGB(230, 226, 214), Material = Enum.Material.SmoothPlastic })
		cig.CFrame = hand.CFrame * CFrame.new(0.05, -0.2, -0.18) * A(0, rad(70), 0)
		cig.Parent = smoker
		weld(hand, cig)
		tip = prop({ Name = "Ember", Shape = Enum.PartType.Ball, Size = Vector3.new(0.07, 0.07, 0.07), Color = Color3.fromRGB(255, 90, 30), Material = Enum.Material.Neon })
		tip.CFrame = cig.CFrame * CFrame.new(0.17, 0, 0)
		tip.Parent = smoker
		weld(cig, tip)
		glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = Color3.fromRGB(255, 110, 40), 3, 0.6
		glow.Parent = tip
		local wisp = Instance.new("ParticleEmitter")
		wisp.Color = ColorSequence.new(Color3.fromRGB(170, 170, 168))
		wisp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(1, 0.6) })
		wisp.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
		wisp.Lifetime, wisp.Rate, wisp.Speed = NumberRange.new(1.5, 2.5), 4, NumberRange.new(0.6, 1)
		wisp.EmissionDirection = Enum.NormalId.Top
		wisp.Acceleration = Vector3.new(0.2, 0.5, 0)
		wisp.Parent = tip
	end
	local head = smoker:FindFirstChild("Head")
	if head then
		puff = Instance.new("ParticleEmitter")
		puff.Color = ColorSequence.new(Color3.fromRGB(180, 180, 178))
		puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1.6) })
		puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		puff.Lifetime, puff.Rate, puff.Speed = NumberRange.new(1.6, 2.4), 0, NumberRange.new(1.2, 2)
		puff.EmissionDirection = Enum.NormalId.Front
		puff.SpreadAngle = Vector2.new(12, 12)
		puff.Acceleration = Vector3.new(0, 0.8, 0)
		local at = Instance.new("Attachment")
		at.Position = Vector3.new(0, -0.15, -head.Size.Z / 2)
		at.Parent = head
		puff.Parent = at
	end

	-- ── the loop
	local t = 0
	local puffed = 0
	local conn = RunService.PreSimulation:Connect(function(dt)
		if not gunner.Parent then
			return
		end
		t += dt
		-- (perf pass 2026-12-03: the two sitters were posed every frame of a match too, ~0.23 ms a frame; only when the
		-- camera is near the menu scene now)
		local seat = gunner.PrimaryPart or gunner:FindFirstChild("HumanoidRootPart")
		if seat and (seat.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > SEEN then
			return
		end
		local breathe = math.sin(t * 1.6)
		if gun and gunLocal then
			gun:PivotTo(gunner.UpperTorso.CFrame * gunLocal)
		end
		-- gunner: hunched over the rifle, the rag sweeping along the barrel and back
		local sweep = math.sin(t * 1.4)
		pose(gm, SIT)
		pose(gm, {
			Waist = A(rad(8 + breathe), 0, 0),
			Neck = A(rad(-18), rad(-14 + 4 * math.sin(t * 0.3)), 0),
			-- (Angles(pitch, yaw, roll) rolls first: the roll brings the kit's A-pose arm in to the body and across the lap,
			-- then the pitch swings it forward)
			-- arm angles solved on the rig so the hands land on the rifle (left on the handguard, right at the receiver,
			-- the rag working a little)
			LeftShoulder = A(rad(12), rad(-20), rad(60)), LeftElbow = A(rad(126), 0, 0), LeftWrist = A(rad(-10), 0, 0),
			RightShoulder = A(rad(2 * sweep), rad(50 + 6 * sweep), rad(-24)), RightElbow = A(rad(102 - 6 * sweep), 0, 0),
			RightWrist = A(rad(-16), rad(10 * sweep), 0),
		})
		-- smoker: a drag every ~7 s: the hand comes up to the mouth, holds, drops; the smoke rolls out after
		local c = (t % 7) / 7
		local lift = if c < 0.12 then c / 0.12 elseif c < 0.3 then 1 elseif c < 0.42 then 1 - (c - 0.3) / 0.12 else 0
		lift = lift * lift * (3 - 2 * lift)
		pose(sm, SIT)
		pose(sm, {
			Waist = A(rad(14 + breathe * 0.8), 0, 0),
			Neck = A(rad(-6 + 8 * lift), rad(6 * math.sin(t * 0.25)), 0),
			LeftShoulder = A(rad(28), 0, rad(18)), LeftElbow = A(rad(58), 0, 0),
			-- up to the mouth: the end pose solved on the rig so the cigarette meets the mouth (user: "isn't actually
			-- smoking, it's missing the mouth")
			RightShoulder = A(rad(28 + 22 * lift), rad(80 * lift), rad(-18 + 38 * lift)), RightElbow = A(rad(58 + 57 * lift), 0, 0),
			RightWrist = A(rad(-20 * lift), 0, 0),
		})
		if glow then
			glow.Brightness = 0.6 + 2.2 * (if c > 0.14 and c < 0.3 then 1 else 0)
			tip.Color = if c > 0.14 and c < 0.3 then Color3.fromRGB(255, 150, 60) else Color3.fromRGB(255, 90, 30)
		end
		if puff and c > 0.46 and c < 0.5 and t - puffed > 3 then
			puffed = t
			puff:Emit(14)
		end
	end)
	folder.Destroying:Connect(function()
		conn:Disconnect()
	end)
end

return MenuSitters
