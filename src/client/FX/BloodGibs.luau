-- Flying limbs, drawn by each client on its own (user 2026-12-19: "taking one of their limbs off and the limb flying
-- isnt always smooth"). The server only takes the piece away (Zombie/Gore.sever) and sends ZombieFX "Sever" with the
-- throw (kick, spin) BEFORE the parts go; here the piece is cloned from this client's own view of the body that same
-- moment (no pop: it leaves from exactly where you saw it), loosened at its inner joints, thrown and simulated locally
-- (smooth at the frame rate, no network). It settles, then fades. The killer's instant copy (World/Ragdolls) already
-- threw its own piece: Ragdolls answers `claim` for it and that piece is kept here instead of a second one.
local TweenService = game:GetService("TweenService")

local Ragdoll = require(game:GetService("ReplicatedStorage").Shared.Modules.Ragdoll)
local Quality = require(script.Parent.Quality)

local BloodGibs = {}

local LIFE = 9 -- s on the floor before the fade
local FADE = 1
local MAX = 24 -- flying / lying at once (a low device budget keeps fewer)
-- set by World/Ragdolls: (zombie, limb) -> its own flying piece (a Model) if this client already threw it, else nil;
-- source(zombie) -> the model to clone from (the killer's ragdoll copy while it is the one on screen), else nil
BloodGibs.claim = nil :: ((Model, string) -> Model?)?
BloodGibs.source = nil :: ((Model) -> Model?)?

local live = {} -- models, oldest first
local folder: Folder? = nil

local function getFolder(): Folder
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "LocalGibs"
		folder.Parent = workspace
	end
	return folder :: Folder
end

local function retire(model: Model)
	local i = table.find(live, model)
	if i then
		table.remove(live, i)
	end
	if not model.Parent then
		return
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true -- settled: stop simulating while it fades
			TweenService:Create(p, TweenInfo.new(FADE), { Transparency = 1 }):Play()
		end
	end
	task.delay(FADE, model.Destroy, model)
end

-- keep a piece that was already flying (the killer's own copy, World/Ragdolls): same life and cap as ours
function BloodGibs.keep(model: Model)
	model.Parent = getFolder()
	table.insert(live, model)
	while #live > Quality.cap(MAX, 8) do
		local old = live[1]
		table.remove(live, 1)
		old:Destroy()
	end
	task.delay(LIFE, retire, model)
end

local STRIP = { "Humanoid", "Sound", "BaseScript", "ParticleEmitter", "Beam", "Trail", "AlignOrientation", "LinearVelocity",
	"AngularVelocity", "BodyMover", "ProximityPrompt", "BillboardGui", "ClickDetector", "Light" }

-- info = the server's Sever event: { zombie, limb, parts = { names }, part = body, pos = joint, normal = out, kick, spin }
function BloodGibs.fly(info)
	local zombie = info.zombie
	if typeof(zombie) ~= "Instance" or not zombie:IsA("Model") or type(info.limb) ~= "string" or type(info.parts) ~= "table" then
		return
	end
	local mine = BloodGibs.claim and BloodGibs.claim(zombie, info.limb)
	if mine then
		return -- the killer's copy threw it already (World/Ragdolls keeps it via BloodGibs.keep)
	end
	local from = BloodGibs.source and BloodGibs.source(zombie) or zombie
	local first = from:FindFirstChild(info.limb)
	if not (first and first:IsA("BasePart")) then
		return -- already gone here (the event came after the removal): nothing to throw
	end
	-- the cut, where THIS client draws it (the server's joint point is a round trip old here)
	local cutAt = typeof(info.pos) == "Vector3" and info.pos or first.Position
	for _, m in first:GetChildren() do
		if m:IsA("Motor6D") and m.Part1 == first then
			cutAt = (first.CFrame * m.C1).Position
		end
	end
	local gib = Instance.new("Model")
	gib.Name = zombie.Name .. "_" .. info.limb
	local copies, byName = {}, {}
	for _, n in info.parts do
		local p = type(n) == "string" and from:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			local archivable = p.Archivable
			p.Archivable = true
			local c = p:Clone()
			p.Archivable = archivable
			if c then
				c.Parent = gib
				byName[n] = c
				table.insert(copies, c)
			end
		end
	end
	-- accessories riding on these parts
	for _, acc in from:GetChildren() do
		local handle = acc:IsA("Accessory") and acc:FindFirstChild("Handle")
		local weld = handle and handle:FindFirstChildWhichIsA("JointInstance")
		local on = weld and ((weld.Part0 and byName[weld.Part0.Name] and weld.Part0.Parent == from) or (weld.Part1 and byName[weld.Part1.Name] and weld.Part1.Parent == from))
		if on then
			acc.Archivable = true
			local c = acc:Clone()
			if c then
				local h = c:FindFirstChild("Handle")
				local w = h and h:FindFirstChildWhichIsA("JointInstance")
				if w then
					w.Part0 = w.Part0 and (byName[w.Part0.Name] or w.Part0)
					w.Part1 = w.Part1 and (byName[w.Part1.Name] or w.Part1)
				end
				c.Parent = gib
			end
		end
	end
	if #copies == 0 then
		gib:Destroy()
		return
	end
	for _, d in gib:GetDescendants() do
		for _, cls in STRIP do
			if d:IsA(cls) then
				d:Destroy()
				break
			end
		end
	end
	-- joints inside the piece: re-aimed at the copies, then loosened like a ragdoll; the cut one (Part0 outside) goes
	for _, d in gib:GetDescendants() do
		if d:IsA("Motor6D") then
			local p0 = d.Part0 and byName[d.Part0.Name]
			local p1 = d.Part1 and byName[d.Part1.Name]
			if p0 and p1 then
				d.Part0, d.Part1 = p0, p1
				Ragdoll.socket(d)
			end
			d:Destroy()
		elseif d:IsA("WeldConstraint") or d:IsA("Weld") then
			-- skin parts welded to a body part we copied follow it (Clone keeps welds inside a part's own children)
			if d.Part0 and d.Part0:IsDescendantOf(from) and byName[d.Part0.Name] then
				d.Part0 = byName[d.Part0.Name]
			end
			if d.Part1 and d.Part1:IsDescendantOf(from) and byName[d.Part1.Name] then
				d.Part1 = byName[d.Part1.Name]
			end
		end
	end
	for _, d in gib:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanQuery, d.CanTouch = false, false
			d.CollisionGroup = "Gibs"
			d.CanCollide = d.Parent == gib -- the limb pieces bounce; their skin bits ride along
			d.LocalTransparencyModifier = 0
		end
	end
	local piece = copies[1]
	local out = (piece.Position - cutAt).Magnitude > 0.05 and (piece.Position - cutAt).Unit or Vector3.yAxis
	Ragdoll.stump(piece, cutAt, -out, math.min(piece.Size.X, piece.Size.Z) * 0.9)
	local root = zombie:FindFirstChild("HumanoidRootPart")
	local v = (root and root:IsA("BasePart") and root.AssemblyLinearVelocity or Vector3.zero)
		+ (typeof(info.kick) == "Vector3" and info.kick or Vector3.new(0, 15, 0))
	local spin = typeof(info.spin) == "Vector3" and info.spin or Vector3.zero
	gib.Parent = getFolder()
	for _, c in copies do
		c.AssemblyLinearVelocity = v
		c.AssemblyAngularVelocity = spin
	end
	BloodGibs.keep(gib)
end

return BloodGibs
