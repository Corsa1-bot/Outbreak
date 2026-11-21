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

-- Red chevron tip (apex up) drawn just behind the front sight post, facing the shooter. A SurfaceGui
-- keeps the lines crisp at this size; Brightness makes it glow. Returns the CanvasGroup so the
-- viewmodel can fade it in when aiming (Viewmodel).
local TIP_W, TIP_H, PPS = 0.05, 0.034, 2400 -- studs, pixels per stud
local function sightTip(model, origin, rear, front, fallback)
	local post
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Name:sub(1, 10) == "FrontSight" then
			post = p
			break
		end
	end
	post = post or fallback
	local frontW, rearW = origin:PointToWorldSpace(front), origin:PointToWorldSpace(rear)
	local fwd = (frontW - rearW).Unit
	local up = (post.CFrame.UpVector - fwd * post.CFrame.UpVector:Dot(fwd)).Unit
	-- half the post's depth along the barrel, so the plate sits on its rear face
	local cf, size = post.CFrame, post.Size
	local depth = math.abs(cf.RightVector:Dot(fwd)) * size.X + math.abs(cf.UpVector:Dot(fwd)) * size.Y
		+ math.abs(cf.LookVector:Dot(fwd)) * size.Z
	local apex = frontW - fwd * (depth / 2 + 0.002)
	local plate = Instance.new("Part")
	plate.Name = "SightTip"
	plate.Size = Vector3.new(TIP_W, TIP_H, 0.001)
	plate.Transparency = 1
	plate.CanCollide, plate.CanQuery, plate.CanTouch, plate.Massless, plate.CastShadow = false, false, false, true, false
	-- LookVector forward (away from the shooter), so the Back face shows toward the eye
	plate.CFrame = CFrame.lookAt(apex - up * TIP_H / 2, apex - up * TIP_H / 2 + fwd, up)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = post, plate
	weld.Parent = plate
	plate.Parent = model

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PPS
	gui.LightInfluence = 0
	gui.Brightness = 2.5
	gui.Parent = plate
	local group = Instance.new("CanvasGroup")
	group.Size = UDim2.fromScale(1, 1)
	group.BackgroundTransparency = 1
	group.Parent = gui
	-- two strokes meeting at the top centre: a solid core and a soft wider glow under it
	local w, h = TIP_W * PPS, TIP_H * PPS
	local half = w / 2 - 6
	local len = math.sqrt(half * half + h * h)
	local angle = math.deg(math.atan2(h, half))
	for _, layer in { { 14, 0.75 }, { 6, 0 } } do
		for _, side in { -1, 1 } do
			local bar = Instance.new("Frame")
			bar.AnchorPoint = Vector2.new(0.5, 0.5)
			bar.Size = UDim2.fromOffset(len, layer[1])
			bar.Position = UDim2.fromOffset(w / 2 + side * half / 2, h / 2)
			bar.Rotation = side * angle
			bar.BorderSizePixel = 0
			bar.BackgroundColor3 = Color3.fromRGB(255, 36, 24)
			bar.BackgroundTransparency = layer[2]
			bar.Parent = group
		end
	end
	return group
end

-- Rig a weapon into the right hand: weapon Grip attachment lands on the arms' RightGrip,
-- turned by `hold` (grip space) so e.g. a knife sits in the fist instead of along the gun axis.
function Rig.weapon(model, arms, hold)
	prep(model)
	local handle = model:FindFirstChild("Handle") or mainPart(model)
	model.PrimaryPart = handle

	local gun = { model = model, handle = handle }
	local owners = {}
	for _, name in { "Slide", "Mag" } do
		local part = model:FindFirstChild(name, true)
		if part and part:IsA("BasePart") and part ~= handle then
			gun[name] = motor(handle, part)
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
	local function top(p, along)
		return origin:PointToObjectSpace(p.Position + p.CFrame.UpVector * p.Size.Y / 2 + p.CFrame.LookVector * along)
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
	local rear, front = average("RearSight"), average("FrontSight")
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
