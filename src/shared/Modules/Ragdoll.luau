-- Zombie ragdolls, the same on both sides: the server's corpse (Zombie/Gore) and the killer's own instant copy
-- (client World/Ragdolls) loosen the joints with these limits and take the same shove from the killing blow.
--
-- Limits (user 2026-12-03: "natural gritty flow with ragdoll as zombie dies"): a BallSocketConstraint's cone limits how
-- far the limb's side axis (the rig attachment's X) swings off its parent's, which is abduction plus twist along the
-- limb; its twist limits are the bend ABOUT that axis, i.e. elbows, knees, hips, nods. Knees and elbows bend one way only,
-- so limbs drop and fold like a body instead of a puppet (the old 70 deg cone / +-30 twist on every joint locked knees
-- straight and let elbows fold backwards).
local Ragdoll = {}

-- { cone, bend min, bend max } in degrees; bend in Motor6D terms (C0 * CFrame.Angles(x, 0, 0)): + = elbow / hip flex
-- forward, head tipped back; - = knee bend
local LIMITS = {
	Root = { 5, -5, 5 },
	Waist = { 15, -20, 30 },
	Neck = { 25, -35, 60 },
	LeftShoulder = { 70, -50, 120 },
	RightShoulder = { 70, -50, 120 },
	LeftElbow = { 8, 0, 135 },
	RightElbow = { 8, 0, 135 },
	LeftWrist = { 20, -35, 35 },
	RightWrist = { 20, -35, 35 },
	LeftHip = { 30, -25, 100 },
	RightHip = { 30, -25, 100 },
	LeftKnee = { 6, -130, 0 },
	RightKnee = { 6, -130, 0 },
	LeftAnkle = { 15, -30, 30 },
	RightAnkle = { 15, -30, 30 },
}
local DEFAULT = { 30, -30, 30 }
-- a socket's twist reads the motor's x rotation with this sign (measured in Studio: twist limits 0..60 kept a part turned
-- +30 deg about the attachments' X and pushed one at -30 back to 0)
local TWIST = 1

local FLESH = Color3.fromRGB(96, 14, 12)
local BONE = Color3.fromRGB(214, 204, 178)
local CUBES = { Color3.fromRGB(150, 22, 20), Color3.fromRGB(184, 34, 28), Color3.fromRGB(118, 14, 14) }

-- A loose socket standing in for `motor` (not destroyed here). Uses the R15 rig attachments; nil without them.
function Ragdoll.socket(motor: Motor6D): BallSocketConstraint?
	local a0 = motor.Part0 and motor.Part0:FindFirstChild(motor.Name .. "RigAttachment")
	local a1 = motor.Part1 and motor.Part1:FindFirstChild(motor.Name .. "RigAttachment")
	if not (a0 and a1) then
		return nil
	end
	local lim = LIMITS[motor.Name] or DEFAULT
	local socket = Instance.new("BallSocketConstraint")
	socket.Name = motor.Name
	socket.Attachment0, socket.Attachment1 = a0, a1
	socket.LimitsEnabled = true
	socket.UpperAngle = lim[1]
	socket.TwistLimitsEnabled = true
	local lo, hi = lim[2] * TWIST, lim[3] * TWIST
	socket.TwistLowerAngle, socket.TwistUpperAngle = math.min(lo, hi), math.max(lo, hi)
	-- a touch of joint friction: limbs settle instead of swinging on forever
	socket.MaxFrictionTorque = 8
	socket.Parent = motor.Part1
	return socket
end

-- Blocky stump (user 2026-12-16: "more blocky and a party look", "right now its just a dome"): a square cap, cubes and a bone, facing `out` from the joint (a severed limb's end, either side of the cut).
function Ragdoll.stump(on: BasePart, at: Vector3, out: Vector3, width: number)
	-- square to the limb, like the rest of the body (not a round dome); frame X points out of the cut
	local side = math.abs(out:Dot(on.CFrame.LookVector)) < 0.9 and on.CFrame.LookVector or on.CFrame.UpVector
	side = (side - out * side:Dot(out)).Unit
	local frame = CFrame.fromMatrix(at, out, side)
	local cap = Instance.new("Part")
	cap.Name = "Stump"
	cap.Size = Vector3.new(0.18, width * 0.96, width * 0.96)
	cap.CFrame = frame
	cap.Color = FLESH
	cap.Material = Enum.Material.SmoothPlastic
	cap.Reflectance = 0.08
	cap.CanCollide, cap.CanQuery, cap.CanTouch, cap.Massless = false, false, false, true
	local bone = cap:Clone()
	bone.Name = "Bone"
	bone.Size = Vector3.new(0.5, width * 0.26, width * 0.26)
	bone.CFrame = frame * CFrame.new(0.2, 0, 0)
	bone.Color = BONE
	bone.Reflectance = 0
	local all = { cap, bone }
	-- chunky cubes of different heights round the bone
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2 + math.random() * 0.4
		local cube = cap:Clone()
		cube.Name = "StumpCube"
		cube.Size = Vector3.one * width * (0.24 + math.random() * 0.14)
		cube.Color = CUBES[i % #CUBES + 1]
		cube.Reflectance = 0
		cube.CastShadow = false
		cube.CFrame = frame * CFrame.new(0.06 + math.random() * 0.16, math.cos(a) * width * 0.32, math.sin(a) * width * 0.32)
			* CFrame.Angles(math.random(0, 3) * 0.26, 0, 0)
		table.insert(all, cube)
	end
	for _, p in all do
		p.Parent = on
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = on, p
		w.Parent = p
	end
end

-- The killing blow's shove on a freshly loosened body (each part its own assembly now). `knock` = Kill.knock (1 = a
-- pistol); `snap` = a head kill with the head still on: it whips back. The rest is gravity on loose joints.
function Ragdoll.push(model: Model, hit: BasePart?, dir: Vector3, knock: number, snap: boolean?)
	if typeof(dir) ~= "Vector3" or dir.Magnitude < 0.05 then
		return
	end
	dir = dir.Unit
	local flat = Vector3.new(dir.X, 0, dir.Z)
	flat = flat.Magnitude > 0.05 and flat.Unit or dir
	local up = Vector3.yAxis
	-- the blow cuts the walk short (a zombie walking into a shotgun blast still went forward): 40% of its stride is
	-- left in every part, and the whole body takes a share of the shove; a hard one (knock > 1) lifts the feet a
	-- little so the floor doesn't eat it (measured, shotgun at 9 studs: the body goes 1.5 studs back off a walking
	-- zombie, 3.4 off a standing one; it slid 0.7 before; a pistol 2.0 standing)
	local whole = flat * 3 * knock + up * math.max(0, knock - 1) * 2
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local v = p.AssemblyLinearVelocity
			p.AssemblyLinearVelocity = Vector3.new(v.X * 0.4, v.Y, v.Z * 0.4) + whole
		end
	end
	-- the trunk goes further with the shot than the limbs, so it folds at the hips and the knees give
	for _, name in { "UpperTorso", "LowerTorso" } do
		local p = model:FindFirstChild(name)
		if p and p:IsA("BasePart") then
			p.AssemblyLinearVelocity += flat * (name == "UpperTorso" and 4 or 2) * knock + up * 0.5
		end
	end
	if hit and hit.Parent == model and hit.Name ~= "UpperTorso" and hit.Name ~= "LowerTorso" and hit.Name ~= "HumanoidRootPart" then
		hit.AssemblyLinearVelocity += dir * 9 * knock + up * 2.5 * knock
	end
	local head = snap and model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		-- the head whips back: thrown along the shot and spun face-up about the axis across the shot
		head.AssemblyLinearVelocity += flat * 9 * knock + up * 4
		local axis = up:Cross(flat)
		if axis.Magnitude > 0.05 then
			head.AssemblyAngularVelocity += axis.Unit * 16 * math.min(knock, 1.6)
		end
	end
end

return Ragdoll
