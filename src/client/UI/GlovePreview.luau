-- One glove in a ViewportFrame: the SHOP's glove cards, the LOADOUT's gloves, the shop banner when a glove item is
-- clicked. The glove model (Shared/Modules/GloveSkin.hand) lies across, back of the hand up, and the camera is fitted
-- to the model's own parts (Config/GloveModel; emblems and badges don't count) with a margin on every side, so every
-- glove is framed the same and centred, and never runs out of its card (user 2026-12-03: "glove model in here is too
-- large. scale it down").
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GloveSkin = require(ReplicatedStorage.Shared.Modules.GloveSkin)
local GloveModel = require(ReplicatedStorage.Shared.Config.GloveModel)

local POSE = CFrame.Angles(0, 0, -math.pi / 2) * CFrame.Angles(0.5, 0, 0) -- (the shop card's pose since #506)
local VIEW = CFrame.lookAt(Vector3.zero, Vector3.new(0, -1.6, -2.8)) -- looking down onto the back of the hand
local FOV = 30

local BASE = {}
for _, e in GloveModel do
	BASE[e[1]] = true
end

-- the fitted camera for a viewport of this aspect (the same for every glove: only the shared model's parts count)
local fitted = {} -- "aspect|margin" -> CFrame
local function fitCamera(model: Model, aspect: number, margin: number): CFrame
	local id = string.format("%.3f|%.3f", aspect, margin)
	if fitted[id] then
		return fitted[id]
	end
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and BASE[p.Name] then
			local h = p.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local c = VIEW:PointToObjectSpace(p.CFrame:PointToWorldSpace(Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)))
						lo, hi = lo:Min(c), hi:Max(c)
					end
				end
			end
		end
	end
	local mid, half = (lo + hi) / 2, (hi - lo) / 2
	local t = math.tan(math.rad(FOV / 2)) * (1 - margin)
	-- (fitted at the box's nearest face, the widest it can look in perspective)
	local d = math.max(half.X / (t * aspect), half.Y / t) + half.Z
	fitted[id] = VIEW * CFrame.new(mid + Vector3.new(0, 0, d))
	return fitted[id]
end

local GlovePreview = {}

-- put glove g in viewport vp (replacing the glove shown before); margin = the share of the frame kept clear round it
function GlovePreview.show(vp: ViewportFrame, g, margin: number?): Model?
	local old = vp:FindFirstChild("Glove")
	if old then
		old:Destroy()
	end
	if not g then
		return nil
	end
	local cam = vp.CurrentCamera
	if not cam then
		cam = Instance.new("Camera")
		cam.FieldOfView = FOV
		cam.Parent = vp
		vp.CurrentCamera = cam
		vp.Ambient = Color3.fromRGB(150, 150, 156)
		vp.LightColor = Color3.fromRGB(255, 250, 240)
		vp.LightDirection = Vector3.new(-0.5, -1, -0.7)
	end
	local model = GloveSkin.hand(g, POSE, 1, vp)
	local size = vp.Size
	local w = if size.X.Offset > 0 then size.X.Offset else vp.AbsoluteSize.X
	local h = if size.Y.Offset > 0 then size.Y.Offset else vp.AbsoluteSize.Y
	cam.CFrame = fitCamera(model, w / math.max(h, 1), margin or 0.14)
	return model
end

return GlovePreview
