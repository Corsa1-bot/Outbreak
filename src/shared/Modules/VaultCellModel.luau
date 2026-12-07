-- Builds the Vault Cell machine from the Claude Design kit (Config/VaultCellKit, converted from
-- assets/design/VaultCell/vault-cell-kit.js; Claude Design project 7c11edb0). The server builds it once at the bunker
-- (Services/VaultCell); clients only move its pieces (World/VaultCell).
-- Model "VaultCell": the Body parts sit directly in it; Door / Tray / Lamp / FillL / FillR are child Models, each with
-- WorldPivot on its kit group origin (Door = hinge axis, Fill = bottom of the column). Markers become attributes
-- "M_<name>" (Vector3, machine space). One invisible box "Collider" blocks players and bullets; the 200+ detail parts
-- don't collide or take queries.
local VaultCellModel = {}

-- the bunker room's amber grade + lamps turn neutral grey tan: the steel is pushed blue so it still reads as steel
local COOL = {
	Steel = Color3.fromRGB(88, 104, 128), SteelWorn = Color3.fromRGB(116, 132, 158), SteelDark = Color3.fromRGB(38, 44, 56),
}
local HAZARD = Color3.fromRGB(232, 176, 36)
local RAIL_DARK = Color3.fromRGB(34, 36, 40)

-- the safety rail round the front: the open door swings out to z -5.3 and the gun floats out in front of the bore,
-- so players stand behind it (z < -5.8; the prompt at z -3.3 still reaches). Machine space, floor = y 0.
local APRON = { x0 = -3.0, x1 = 3.7, z0 = -2.0, z1 = -5.8, rails = { 1.3, 2.6 }, top = 2.8 }

VaultCellModel.SIZE = Vector3.new(5.4, 6.0, 3.8)

local function kit()
	local ok, mod = pcall(require, script.Parent.Parent.Config.VaultCellKit)
	return ok and mod.Assets and mod.Assets.VaultCell or nil
end

function VaultCellModel.build(at: CFrame): Model?
	local data = kit()
	if not data then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "VaultCell"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	for _, g in data do
		if g.marker then
			m:SetAttribute("M_" .. g.group, Vector3.new(g.marker[1], g.marker[2], g.marker[3]))
			continue
		end
		local holder = m
		if g.group ~= "Body" then
			holder = Instance.new("Model")
			holder.Name = g.group
			holder.Parent = m
		end
		for _, e in g.parts do
			local p = Instance.new("Part")
			p.Name = e.name
			p.Shape = if e.shape == "Cylinder" then Enum.PartType.Cylinder elseif e.shape == "Ball" then Enum.PartType.Ball else Enum.PartType.Block
			p.Size = Vector3.new(e.size[1], e.size[2], e.size[3])
			p.Color = COOL[e.slot] or Color3.fromHex(e.color)
			p.Material = if e.glow or e.slot == "Glow" then Enum.Material.Neon
				else Enum.Material.SmoothPlastic -- flat 1:1 colours (Metal turned the steel cream under the room's amber)
			if e.slot == "Glass" then
				-- plain see-through plastic, not the Glass material: Glass hides every transparent part and particle
				-- behind it (the coolant column and its bubbles vanished)
				p.Transparency = 0.7
				p.Reflectance = 0.08
			end
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			p.CastShadow = e.slot ~= "Glass" and e.slot ~= "Glow"
			p.CFrame = at * CFrame.new(e.cf[1], e.cf[2], e.cf[3], e.cf[4], e.cf[5], e.cf[6], e.cf[7])
			p:SetAttribute("Slot", e.slot)
			p.Parent = holder
		end
		for _, mk in g.markers or {} do
			m:SetAttribute("M_" .. mk.name, Vector3.new(mk.pos[1], mk.pos[2], mk.pos[3]))
		end
	end
	-- group pivots: on the kit markers when there are ones, else the group's bounds
	local function pivot(name: string, marker: string?, fallback: (Model) -> CFrame)
		local g = m:FindFirstChild(name)
		if g and g:IsA("Model") then
			g.WorldPivot = at -- bounds in the machine's axes (a fresh model takes its first part's turn)
			local v = marker and m:GetAttribute("M_" .. marker)
			g.WorldPivot = if typeof(v) == "Vector3" then at * CFrame.new(v) else fallback(g)
		end
	end
	local function bottom(g: Model): CFrame
		local cf, size = g:GetBoundingBox()
		return cf * CFrame.new(0, -size.Y / 2, 0)
	end
	pivot("Door", "Hinge", function(g)
		local cf, size = g:GetBoundingBox()
		return cf * CFrame.new(size.X / 2, 0, 0) -- the hinge side is +X
	end)
	pivot("Tray", nil, function(g)
		return CFrame.new((g:GetBoundingBox()).Position) * at.Rotation
	end)
	pivot("Lamp", nil, bottom)
	pivot("FillL", nil, bottom)
	pivot("FillR", nil, bottom)

	local size = VaultCellModel.SIZE
	local collider = Instance.new("Part")
	collider.Name = "Collider"
	collider.Size = size
	collider.CFrame = at * CFrame.new(0, size.Y / 2, 0)
	collider.Transparency = 1
	collider.Anchored, collider.CanCollide, collider.CanTouch, collider.CanQuery = true, true, false, true
	collider.Parent = m
	m.PrimaryPart = collider
	collider.PivotOffset = collider.CFrame:ToObjectSpace(at) -- GetPivot() = the floor point, like WorldPivot

	-- the safety apron: floor plate with a hazard border, posts + two rails, and a player-only box over it (bullets pass)
	local apron = Instance.new("Model")
	apron.Name = "Apron"
	local function part(name: string, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType?)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = shape or Enum.PartType.Block
		p.Size = size
		p.CFrame = at * cf
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.Parent = apron
		return p
	end
	local A = APRON
	local w, d = A.x1 - A.x0, A.z0 - A.z1
	local cx, cz = (A.x0 + A.x1) / 2, (A.z0 + A.z1) / 2
	part("Plate", Vector3.new(w, 0.04, d + 0.1), CFrame.new(cx, 0.02, cz - 0.05), COOL.SteelDark)
	local B = 0.28 -- hazard border just inside the rails
	part("LineFront", Vector3.new(w, 0.05, B), CFrame.new(cx, 0.025, A.z1 + B / 2), HAZARD)
	part("LineL", Vector3.new(B, 0.05, d), CFrame.new(A.x0 + B / 2, 0.025, cz), HAZARD)
	part("LineR", Vector3.new(B, 0.05, d), CFrame.new(A.x1 - B / 2, 0.025, cz), HAZARD)
	local posts = { { A.x0, A.z1 }, { cx, A.z1 }, { A.x1, A.z1 }, { A.x0, A.z0 }, { A.x1, A.z0 }, { A.x0, cz }, { A.x1, cz } }
	for i, xz in posts do
		part("Post" .. i, Vector3.new(A.top, 0.3, 0.3), CFrame.new(xz[1], A.top / 2, xz[2]) * CFrame.Angles(0, 0, math.pi / 2),
			RAIL_DARK, Enum.PartType.Cylinder)
		part("Cap" .. i, Vector3.new(0.36, 0.12, 0.36), CFrame.new(xz[1], A.top + 0.06, xz[2]), HAZARD)
	end
	for i, y in A.rails do
		part("RailFront" .. i, Vector3.new(w, 0.16, 0.16), CFrame.new(cx, y, A.z1), HAZARD)
		part("RailL" .. i, Vector3.new(0.16, 0.16, d), CFrame.new(A.x0, y, cz), HAZARD)
		part("RailR" .. i, Vector3.new(0.16, 0.16, d), CFrame.new(A.x1, y, cz), HAZARD)
		-- short back rails close the gaps between the side rails and the body (body half width 2.7)
		part("RailBackL" .. i, Vector3.new(-size.X / 2 - A.x0, 0.16, 0.16), CFrame.new((A.x0 - size.X / 2) / 2, y, A.z0), HAZARD)
		part("RailBackR" .. i, Vector3.new(A.x1 - size.X / 2, 0.16, 0.16), CFrame.new((A.x1 + size.X / 2) / 2, y, A.z0), HAZARD)
	end
	-- 0.2 outside the rail line on the sides + front so a player leaning on it doesn't sink into the rails / posts
	local keep = part("KeepBack", Vector3.new(w + 0.4, 8, -size.Z / 2 - A.z1 + 0.2), CFrame.new(cx, 4, (A.z1 - 0.2 - size.Z / 2) / 2), Color3.new())
	keep.Transparency = 1
	keep.CanCollide = true -- players + zombies only; CanQuery stays off so shots pass over the rail
	apron.Parent = m

	m.WorldPivot = at
	return m
end

return VaultCellModel
