-- Builds the Vault Cell machine from the Claude Design kit (Config/VaultCellKit, converted from
-- assets/design/VaultCell/vault-cell-kit.js; Claude Design project 7c11edb0). The server builds it once at the bunker
-- (Services/VaultCell); clients only move its pieces (World/VaultCell).
-- Model "VaultCell": the Body parts sit directly in it; Door / Tray / Lamp / FillL / FillR are child Models, each with
-- WorldPivot on its kit group origin (Door = hinge axis, Fill = bottom of the column). Markers become attributes
-- "M_<name>" (Vector3, machine space). One invisible box "Collider" blocks players and bullets; the 200+ detail parts
-- don't collide or take queries.
local VaultCellModel = {}

-- the bunker room's amber lamps turned the kit's neutral steel tan: a touch cooler so it still reads as steel
local COOL = {
	Steel = Color3.fromRGB(104, 112, 122), SteelWorn = Color3.fromRGB(136, 144, 154), SteelDark = Color3.fromRGB(44, 48, 54),
}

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
	m.WorldPivot = at
	return m
end

return VaultCellModel
