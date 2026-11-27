-- Turns an Arms model and weapon models into one Motor6D rig with an anchored Root.
-- Works the same for placeholders and Lane A's imported models (old joints are replaced).
local Rig = {}

local function mainPart(x)
	if not x then
		return nil
	end
	if x:IsA("BasePart") then
		return x
	end
	return (x:IsA("Model") and x.PrimaryPart) or x:FindFirstChildWhichIsA("BasePart", true)
end

local function prep(model, shadows)
	for _, d in model:GetDescendants() do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			-- arms self-shadow (fingers on palm, cuff on glove) or they read flat in first person
			d.CastShadow = shadows == true and d.Transparency < 1
			d.Massless = true
		end
	end
end

local function motor(p0, p1)
	local m = Instance.new("Motor6D")
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = p0.CFrame:ToObjectSpace(p1.CFrame)
	m.Parent = p1
	return m
end

-- Join every other part to its nearest owning ancestor in `owners` (container or part -> part).
local function weldRest(model, fallback, owners)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p ~= fallback and owners[p] ~= p then
			local owner, node = fallback, p.Parent
			while node and node ~= model do
				if owners[node] then
					owner = owners[node]
					break
				end
				node = node.Parent
			end
			motor(owner, p)
		end
	end
end

function Rig.arms(model)
	prep(model, true)
	local root = model:FindFirstChild("Root") or mainPart(model)
	root.Anchored = true
	model.PrimaryPart = root

	local rig = { model = model, root = root, base = {} }
	local owners = {}
	for _, side in { "RightArm", "LeftArm" } do
		local node = model:FindFirstChild(side, true)
		local part = mainPart(node)
		if part and part ~= root then
			rig[side] = motor(root, part)
			rig.base[side] = rig[side].C0
			owners[node], owners[part] = part, part
		end
	end
	weldRest(model, root, owners)

	rig.grip = model:FindFirstChild("RightGrip", true)
	rig.hand = rig.grip and rig.grip.Parent or (rig.RightArm and rig.RightArm.Part1) or root
	rig.rootToGrip = root.CFrame:ToObjectSpace(rig.grip and rig.grip.WorldCFrame or root.CFrame)
	return rig
end

-- Red insert on the very top of the front sight post (like a fibre-optic front sight): a thin neon
-- block the post's width, covering only its top slice, on the face toward the shooter. Part of the gun
-- model. Viewmodel fades it in when aiming (sets Transparency).
local TIP_COVER = 0.25 -- share of the post's height it covers
local TIP_WIDTH = { Warden = 0.75 } -- user 2026-11-25: the Warden's line read too long for its post
local function sightTip(model, origin, rear, front, fallback)
	local post
	for _, p in model:GetDescendants() do
		-- (not the Warden's sloped ramp in front of its post: a tip sized from it ran past the sight)
		if p:IsA("BasePart") and p.Name:sub(1, 10) == "FrontSight" and p.Name ~= "FrontSightRamp" and p.Name ~= "FrontSightPin" then
			post = p
			break
		end
	end
	post = post or fallback
	local frontW, rearW = origin:PointToWorldSpace(front), origin:PointToWorldSpace(rear)
	local fwd = (frontW - rearW).Unit
	local up = (post.CFrame.UpVector - fwd * post.CFrame.UpVector:Dot(fwd)).Unit
	local right = fwd:Cross(up)
	-- the post's extent along a direction
	local cf, size = post.CFrame, post.Size
	local function extent(dir)
		return math.abs(cf.RightVector:Dot(dir)) * size.X + math.abs(cf.UpVector:Dot(dir)) * size.Y
			+ math.abs(cf.LookVector:Dot(dir)) * size.Z
	end
	local width, height, depth = extent(right), extent(up), extent(fwd)
	local h = height * TIP_COVER
	local tip = Instance.new("Part")
	tip.Name = "SightTip"
	tip.Size = Vector3.new((TIP_WIDTH[model.Name] or 1) * width + 0.0005, h, 0.002)
	tip.Material = Enum.Material.Neon
	tip.Color = Color3.fromRGB(255, 30, 20)
	tip.CanCollide, tip.CanQuery, tip.CanTouch, tip.Massless, tip.CastShadow = false, false, false, true, false
	-- top edge flush with the post top, just behind its rear face
	local centre = frontW - up * (h / 2) - fwd * (depth / 2 + 0.0009)
	tip.CFrame = CFrame.fromMatrix(centre, right, up, -fwd)
	-- a fixed-offset Weld: a WeldConstraint snapshots the parts when it first goes live, by which time the motors
	-- have moved a post that rides a moving group (Coachgun barrels) and the tip ended up 28 studs away
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = post, tip
	weld.C0 = post.CFrame:ToObjectSpace(tip.CFrame)
	weld.Parent = tip
	tip.Parent = model
	return tip
end

-- Rig a weapon into the right hand: weapon Grip attachment lands on the arms' RightGrip,
-- turned by `hold` (grip space) so e.g. a knife sits in the fist instead of along the gun axis.
function Rig.weapon(model, arms, hold)
	prep(model)
	local handle = model:FindFirstChild("Handle") or mainPart(model)
	model.PrimaryPart = handle

	local gun = { model = model, handle = handle }
	local owners = {}
	for _, name in { "Slide", "Mag", "Bolt", "Pump", "Barrels", "Rings", "Cylinder", "Loader", "Arrow" } do
		local part = model:FindFirstChild(name, true)
		if part and part:IsA("BasePart") and part ~= handle then
			gun[name] = motor(handle, part)
			owners[part] = part
		end
	end
	-- break-action shells sit in the chambers: they swing open with the barrels
	local barrels = gun.Barrels and gun.Barrels.Part1
	for _, name in { "Shell1", "Shell2" } do
		local part = model:FindFirstChild(name, true)
		if part and part:IsA("BasePart") then
			gun[name] = motor(barrels or handle, part)
			owners[part] = part
		end
	end
	weldRest(model, handle, owners)

	local grip = model:FindFirstChild("Grip", true)
	local joint = Instance.new("Motor6D")
	joint.Part0 = arms.hand
	joint.Part1 = handle
	joint.C0 = arms.hand.CFrame:ToObjectSpace(arms.grip and arms.grip.WorldCFrame or arms.hand.CFrame)
	joint.C1 = (grip and handle.CFrame:ToObjectSpace(grip.WorldCFrame) or CFrame.identity) * (hold or CFrame.identity):Inverse()
	joint.Parent = handle
	gun.hold = joint

	-- sight line in grip space, for aiming down sights: the average top of every part named
	-- RearSight* / FrontSight* (a rear sight can be two posts); falls back to the slide's top edge
	local origin = grip and grip.WorldCFrame or handle.CFrame
	-- top of a part along the GUN's up axis (a rotated cylinder's own UpVector can point sideways)
	local function top(p, along)
		local up, cf, size = origin.UpVector, p.CFrame, p.Size
		local half = (math.abs(cf.RightVector:Dot(up)) * size.X + math.abs(cf.UpVector:Dot(up)) * size.Y
			+ math.abs(cf.LookVector:Dot(up)) * size.Z) / 2
		return origin:PointToObjectSpace(p.Position + up * half + cf.LookVector * along)
	end
	local function average(prefix)
		local sum, n = Vector3.zero, 0
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p.Name:sub(1, #prefix) == prefix then
				sum += top(p, 0)
				n += 1
			end
		end
		return n > 0 and sum / n or nil
	end
	-- the sighting parts themselves first (the line sits on the post / blade / bead tip and the notch tops or
	-- the aperture drum's top); averaging every RearSight*/FrontSight* part pulled in bases, ears, ladders and
	-- drum bottoms and dropped the aim point 0.02 below the tip (review: Patriot / Speakeasy / Coachgun)
	local function pick(sets, prefix)
		for _, set in sets do
			local sum, n = Vector3.zero, 0
			for _, p in model:GetDescendants() do
				if p:IsA("BasePart") and table.find(set, p.Name) then
					sum += top(p, 0)
					n += 1
				end
			end
			if n > 0 then
				return sum / n
			end
		end
		return average(prefix)
	end
	local rear = pick({ { "RearSightLeft", "RearSightRight" }, { "RearSightDrumTop", "RearSightOptic", "RearSightNotch" },
		{ "RearSight", "RearSightDrum" } }, "RearSight")
	local front = pick({ { "FrontSightPost", "FrontSightBlade", "FrontSightBead", "FrontSightDot", "FrontSight" } }, "FrontSight")
	local slide = gun.Slide and gun.Slide.Part1
	if slide and not (rear and front) then
		rear = rear or top(slide, -slide.Size.Z / 2)
		front = front or top(slide, slide.Size.Z / 2)
	end
	if rear and front then
		gun.sight = { rear = rear, front = front }
		gun.sightTip = sightTip(model, origin, rear, front, slide or handle)
	end

	gun.muzzle = model:FindFirstChild("Muzzle", true)
	gun.tip = model:FindFirstChild("Tip", true)
	return gun
end

return Rig
