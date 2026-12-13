-- Small helpers shared by client effects: a local folder, particle bursts, surface discs.
local TweenService = game:GetService("TweenService")

local Quality = require(script.Parent.Quality)

local Fx = {}

local folder = Instance.new("Folder")
folder.Name = "ClientFX"
folder.Parent = workspace
Fx.folder = folder

-- Highlights go HERE, never in ClientFX: a Highlight whose Adornee turns nil (its model destroyed: Roblox clears it)
-- outlines its PARENT, and ClientFX holds the Blackwell backdrop, so it drew a giant pale building through the walls
-- (user 2026-12-13). This folder holds nothing but Highlights, so a stray one outlines nothing.
local highlights = Instance.new("Folder")
highlights.Name = "ClientHighlights"
highlights.Parent = workspace
Fx.highlights = highlights

local host = Instance.new("Part")
host.Name = "Host"
host.Anchored = true
host.CanCollide, host.CanQuery, host.CanTouch = false, false, false
host.Transparency = 1
host.Size = Vector3.one * 0.2
host.Parent = folder
Fx.host = host

local MAX_DISCS = 90
local discs = {}

local function perpendicular(normal)
	local side = math.abs(normal.Y) < 0.99 and Vector3.yAxis or Vector3.xAxis
	return normal:Cross(side).Unit
end

-- CFrame at pos whose UpVector is `normal`.
function Fx.facing(pos, normal)
	return CFrame.fromMatrix(pos, perpendicular(normal), normal)
end

function Fx.emitter(props)
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.EmissionDirection = Enum.NormalId.Top
	for key, value in props do
		e[key] = value
	end
	return e
end

-- One-shot burst of `template` at pos, pointing along normal. Pooled (perf pass 2026-12-03): each template keeps a few
-- attachments with its emitter clone, used in turn, instead of a new attachment + clone + destroy per burst (a shotgun
-- volley on a wall made 16 of each). Particles live in world space, so reusing an attachment never moves the old ones;
-- emitters locked to their part still get their own. A low device budget throws fewer particles (FX/Quality).
local POOL = 16 -- attachments per template (a boss slam bursts the same dust 22 times in one frame)
local pools = {} -- template -> { list = { {att, e} }, next = i, used = t }

function Fx.burst(template, pos, normal, count)
	local scale = Quality.scale()
	if scale < 1 then
		count = math.max(1, math.ceil(count * scale))
	end
	if template.LockedToPart then
		local att = Instance.new("Attachment")
		att.Parent = host
		att.WorldCFrame = Fx.facing(pos, normal)
		local e = template:Clone()
		e.Parent = att
		e:Emit(count)
		task.delay(e.Lifetime.Max + 0.2, att.Destroy, att)
		return att
	end
	local pool = pools[template]
	if not pool then
		pool = { list = {}, next = 1 }
		pools[template] = pool
	end
	pool.used = os.clock()
	local slot = pool.list[pool.next]
	if not slot then
		local att = Instance.new("Attachment")
		att.Name = "Burst"
		att.Parent = host
		local e = template:Clone()
		e.Parent = att
		slot = { att, e }
		pool.list[pool.next] = slot
	end
	pool.next = pool.next % POOL + 1
	slot[1].WorldCFrame = Fx.facing(pos, normal)
	slot[2]:Emit(count)
	return slot[1]
end

-- pools nobody used for a while go (their particles are long gone): one-off templates don't pile up
task.spawn(function()
	while true do
		task.wait(5)
		local now = os.clock()
		for template, pool in pools do
			if now - pool.used > 15 then
				pools[template] = nil
				for _, slot in pool.list do
					slot[1]:Destroy()
				end
			end
		end
	end
end)

-- Discs are pooled: a recycled part goes back to `free`; `uses` stops a stale fade timer
-- from recycling a part that has since been reused.
local free, uses = {}, {}
local watch = {} -- disc -> connection hiding it with its stick part

local function recycle(p)
	local i = table.find(discs, p)
	if i then
		table.remove(discs, i)
	end
	for _, c in p:GetChildren() do
		c:Destroy()
	end
	if watch[p] then
		for _, c in watch[p] do
			c:Disconnect()
		end
		watch[p] = nil
	end
	p.Parent = nil
	table.insert(free, p)
end

local function fadeOut(p, after)
	local use = uses[p]
	task.delay(after, function()
		if uses[p] ~= use or not p.Parent then
			return
		end
		local t = TweenService:Create(p, TweenInfo.new(2), { Transparency = 1 })
		t:Play()
		t.Completed:Wait()
		if uses[p] == use then
			recycle(p)
		end
	end)
end

local function blank()
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Massless = true
	return p
end

-- Flat disc lying on a surface (bullet hole, blood splat). Welds to `stick` so it follows it
-- (torn planks, ragdolls) and goes when the stick is hidden or removed.
function Fx.disc(pos, normal, diameter, color, life, stick)
	-- (fewer kept on a low device budget: each one is a part, and many weld to a zombie and ride along)
	local max = Quality.cap(MAX_DISCS, 30)
	while #discs >= max do
		recycle(discs[1])
	end
	local p = table.remove(free) or blank()
	uses[p] = (uses[p] or 0) + 1
	p.Size = Vector3.new(0.02, diameter, diameter)
	p.CFrame = CFrame.fromMatrix(pos + normal * 0.012, normal, perpendicular(normal))
	p.Color = color
	p.Transparency = 0
	local follow = stick and stick:IsA("BasePart") and not stick:IsA("Terrain")
	p.Anchored = not follow
	if follow then
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = p, stick
		weld.Parent = p
		local use = uses[p]
		local function check()
			if uses[p] == use and p.Parent and (not stick.Parent or stick.Transparency > 0.5) then
				recycle(p)
			end
		end
		-- every move, not just the first: a severed limb goes into a gib before it is removed
		watch[p] = { stick:GetPropertyChangedSignal("Transparency"):Connect(check), stick.AncestryChanged:Connect(check) }
	end
	p.Parent = folder
	table.insert(discs, p)
	fadeOut(p, life)
	return p
end

return Fx
