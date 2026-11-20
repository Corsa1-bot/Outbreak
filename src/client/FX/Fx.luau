-- Small helpers shared by client effects: a local folder, particle bursts, surface discs.
local TweenService = game:GetService("TweenService")

local Fx = {}

local folder = Instance.new("Folder")
folder.Name = "ClientFX"
folder.Parent = workspace
Fx.folder = folder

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

-- One-shot burst of `template` at pos, pointing along normal.
function Fx.burst(template, pos, normal, count)
	local att = Instance.new("Attachment")
	att.Parent = host
	att.WorldCFrame = Fx.facing(pos, normal)
	local e = template:Clone()
	e.Parent = att
	e:Emit(count)
	task.delay(e.Lifetime.Max + 0.2, att.Destroy, att)
	return att
end

local function fadeOut(part, after)
	task.delay(after, function()
		if part.Parent then
			local t = TweenService:Create(part, TweenInfo.new(2), { Transparency = 1 })
			t:Play()
			t.Completed:Wait()
		end
		part:Destroy()
	end)
end

-- Flat disc lying on a surface (bullet hole, blood splat). Welds to `stick` if it moves.
function Fx.disc(pos, normal, diameter, color, life, stick)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(0.02, diameter, diameter)
	p.CFrame = CFrame.fromMatrix(pos + normal * 0.012, normal, perpendicular(normal))
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	if stick and not stick.Anchored then
		p.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = p, stick
		weld.Parent = p
	else
		p.Anchored = true
	end
	p.Parent = folder

	table.insert(discs, p)
	if #discs > MAX_DISCS then
		table.remove(discs, 1):Destroy()
	end
	fadeOut(p, life)
	return p
end

return Fx
