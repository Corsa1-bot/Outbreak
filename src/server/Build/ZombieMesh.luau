-- The upgraded zombies (user 2026-12-15) and bosses (2026-12-16): puts ZombieMeshKit's / BossMeshKit's meshes on a zombie BuildModels just built.
-- Same rig, same names for the body parts (hit boxes), same joints: only what you see changes, so animation, hits, gore
-- and ragdolls work as before. Arms with `armIn` move closer to the body together with their hit boxes and shoulders.
-- Boss parts code looks up by name (Core, WeakSpot*, *Eye, held props) stay parts. A model whose meshes don't load keeps its old look.
local AssetService = game:GetService("AssetService")
local Kit = require(script.Parent.ZombieMeshKit)
local Bosses = require(script.Parent.BossMeshKit)

local LOOSE = 0.35 -- a mesh filling less of its box than this takes no bullet marks on it (Shared/Modules/Surface)

local ZombieMesh = {}
ZombieMesh.Version = Kit.Version .. Bosses.Version

local function cf(t): CFrame
	return CFrame.new(table.unpack(t))
end

-- every mesh of the kit row at once (each one is a fetch), or nil + why
local function fetch(rows): ({ MeshPart }?, string?)
	local made, pending, err = {}, #rows, nil
	local thread = coroutine.running()
	for i, r in rows do
		task.spawn(function()
			local ok, p
			for try = 1, 3 do
				ok, p = pcall(AssetService.CreateMeshPartAsync, AssetService, "rbxassetid://" .. r[3], {
					CollisionFidelity = Enum.CollisionFidelity.Box,
					RenderFidelity = Enum.RenderFidelity.Automatic,
				})
				if ok then
					break
				end
				task.wait(try)
			end
			if ok then
				made[i] = p
			else
				err = err or ("%s %s (%s): %s"):format(r[1], r[2], tostring(r[3]), tostring(p))
			end
			pending -= 1
			if pending == 0 then
				task.defer(thread)
			end
		end)
	end
	coroutine.yield()
	if err then
		return nil, err
	end
	return made
end

local function weld(body: BasePart, p: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = body, p
	w.Parent = p
end

-- move an arm (hit boxes, what hangs on them, the shoulder joint) k studs along X
local function shiftArm(model: Model, side: string, dx: number)
	local by = CFrame.new(dx, 0, 0)
	for _, name in { "UpperArm", "LowerArm", "Hand" } do
		local body = model:FindFirstChild(side .. name) :: BasePart
		body.CFrame = by * body.CFrame
	end
	local torso = model:FindFirstChild("UpperTorso") :: BasePart
	local motor = model:FindFirstChild(side .. "UpperArm"):FindFirstChild(side .. "Shoulder") :: Motor6D
	motor.C0 = by * motor.C0
	local att = torso:FindFirstChild(side .. "ShoulderRigAttachment")
	if att then
		(att :: Attachment).CFrame = by * (att :: Attachment).CFrame
	end
end

-- model: fresh from BuildModels, not in the world yet. Returns true, or false + why (the model is then untouched).
function ZombieMesh.apply(model: Model, name: string): (boolean, string?)
	local row = Kit.Models[name] or Bosses.Models[name]
	if not row then
		return true
	end
	local meshes, err = fetch(row.meshes)
	if not meshes then
		return false, err
	end
	-- the kit's own parts by body part / name / nth
	local old, nth = {}, {}
	for _, body in model:GetChildren() do
		if body:IsA("BasePart") then
			for _, p in body:GetChildren() do
				if p:IsA("BasePart") then
					local key = body.Name .. "/" .. p.Name
					nth[key] = (nth[key] or 0) + 1
					old[key .. "/" .. nth[key]] = p
				end
			end
		end
	end
	for _, k in row.keeps do
		if not old[("%s/%s/%d"):format(k[1], k[2], k[3])] then
			return false, "no part " .. k[1] .. "/" .. k[2]
		end
	end
	if row.armIn ~= 0 then
		shiftArm(model, "Left", row.armIn)
		shiftArm(model, "Right", -row.armIn)
	end
	if row.neck then -- the head, its hit box and its joint (a head that sat too high)
		local by = CFrame.new(table.unpack(row.neck))
		local head, torso = model:FindFirstChild("Head") :: BasePart, model:FindFirstChild("UpperTorso") :: BasePart
		local motor = head:FindFirstChild("Neck") :: Motor6D
		head.CFrame = by * head.CFrame
		motor.C0 = by * motor.C0
		local att = torso:FindFirstChild("NeckRigAttachment")
		if att then
			(att :: Attachment).CFrame = by * (att :: Attachment).CFrame
		end
	end
	for _, k in row.keeps do
		local key = ("%s/%s/%d"):format(k[1], k[2], k[3])
		local p, body = old[key], model:FindFirstChild(k[1]) :: BasePart
		old[key] = nil
		p.Size = Vector3.new(table.unpack(k[4]))
		p.CFrame = body.CFrame * cf(k[5])
		p.Color = Color3.fromHex(k[6])
	end
	for _, p in old do
		p:Destroy()
	end
	for i, r in row.meshes do
		local p, body = meshes[i], model:FindFirstChild(r[1]) :: BasePart
		p.Name = r[2]
		p.Size = Vector3.new(table.unpack(r[4]))
		p.CFrame = body.CFrame * CFrame.new(table.unpack(r[5]))
		p.Color = Color3.fromHex(r[6])
		p.Material = (Enum.Material :: any)[r[7]]
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		p.CastShadow = math.max(p.Size.X, p.Size.Y, p.Size.Z) >= 0.4
		if r[8] < LOOSE and math.min(p.Size.X, p.Size.Y, p.Size.Z) > 0.3 then
			p:SetAttribute("Loose", true)
		end
		if name == "WardenBoss" and r[2]:sub(1, 4) == "Coat" then
			p:SetAttribute("Layer", "Coat") -- (BuildModels LAYERS: the removable coat)
		end
		p.Parent = body
		weld(body, p)
	end
	return true
end

return ZombieMesh
